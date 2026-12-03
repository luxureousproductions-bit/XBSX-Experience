// XBSX-Experience – GuideActivityData.qml (build 350)
// The Guide's Game activity tab: the achievement data for one game (the
// most recently played), read the first time the tab is opened and kept
// for the session (cache, by game).
//
// It reuses what is there, and asks only what the theme already asks:
// - RetroAchievements: the game's id the way the game card finds it
//   (cheevosData.quickGameId, with prefetchList when the console's list
//   isn't in yet), then GetGameInfoAndUserProgress through cheevosData's
//   request queue, each achievement read by cheevosData._achItem (the
//   achievements page's own reading). This is the request the game card
//   makes for its Achievements panel (GameView loadRaCard). The page's
//   loader (loadGameAchievements) isn't used: it replaces what the
//   achievements page shows.
// - Steam: the app id by title (steamData.appIdForTitle, after
//   steamData.loadOverview, as the card does), then the three requests the
//   Steam page makes (schema, your unlocks, global percentages) through
//   steamData's queue, read as steamData.loadGame reads them. Its schema
//   cache is shared.
// Numbers follow RAProgressTab: percent = earned / total rounded down;
// Mythic = RA's "mastered" award (not a subset), Steam: every achievement.

import QtQuick 2.15

Item {
id: ad
    visible: false

    property var game: null
    // "" (none) | "ra" | "steam"
    property string source: ""
    // 0 idle, 1 loading, 2 loaded, 3 failed / slow (>3 s with nothing)
    property int phase: 0
    property bool slow: false
    property int raId: 0
    property int steamAppId: 0
    // { earned, total, score, scoreTotal, pct, mythic, list: [ach], gameTitle }
    property var info: null
    readonly property bool has: !!info && info.total > 0
    readonly property bool hasScore: source === "ra"        // Steam has no points
    readonly property var locked: {
        var out = [];
        if (!info) return out;
        for (var i = 0; i < info.list.length; i++) if (!(info.list[i].DateEarned > 0)) out.push(info.list[i]);
        return out;
    }
    // The unlocked ones, in the game's order (build 351: the pop-out's lock).
    readonly property var unlocked: {
        var out = [];
        if (!info) return out;
        for (var i = 0; i < info.list.length; i++) if (info.list[i].DateEarned > 0) out.push(info.list[i]);
        return out;
    }
    // The last recentDays days' unlocks, newest first.
    readonly property int recentDays: 30
    readonly property var recent: {
        var out = [];
        if (!info) return out;
        var since = Date.now() - recentDays * 86400000;
        for (var i = 0; i < info.list.length; i++) if (info.list[i].DateEarned >= since) out.push(info.list[i]);
        out.sort(function(a, b) { return b.DateEarned - a.DateEarned; });
        return out;
    }

    property var cache: ({})
    property int gen: 0

    // The tab was opened: the game is (re)decided and read if it isn't yet.
    function open(g) {
        if (g !== game) {
            game = g; source = ""; raId = 0; steamAppId = 0; info = null; phase = 0; slow = false;
        }
        if (!game) return;
        if (phase === 1 || phase === 2) return;
        resolve();
    }
    function resolve() {
        if (!game) return;
        var g = game;
        // RetroAchievements first, as the card does.
        var id = 0;
        try { id = cheevosData.quickGameId(g.title, systemShortOf(g), g); } catch (e) { id = 0; }
        if (id < 0) {                       // the console's list isn't in yet
            cheevosData.prefetchList(systemShortOf(g), g);
            waitRa = true;
            startLoading();
            return;
        }
        if (id > 0) { source = "ra"; raId = id; loadRa(id); return; }
        // Steam.
        if (steamData.configured) {
            var app = steamData.appIdForTitle(g.title);
            if (app > 0) { source = "steam"; steamAppId = app; loadSteam(app); return; }
            if (!steamWaited) { steamWaited = true; steamData.loadOverview(); waitSteam = true; startLoading(); return; }
        }
        source = ""; phase = 2; info = null; slowTimer.stop();
    }
    property bool waitRa: false
    property bool waitSteam: false
    property bool steamWaited: false
    Connections {
        target: cheevosData
        onListsEpochChanged: if (ad.waitRa) { ad.waitRa = false; ad.phase = 0; ad.resolve(); }
    }
    Connections {
        target: steamData
        onGamesRevChanged: if (ad.waitSteam) { ad.waitSteam = false; ad.phase = 0; ad.resolve(); }
    }

    function startLoading() { phase = 1; slow = false; slowTimer.restart(); }
    // Nothing after 3 s: "Couldn't load achievements" (filled in anyway if
    // it arrives later).
    Timer { id: slowTimer; interval: 3000; onTriggered: if (ad.phase === 1) ad.slow = true }

    function finish(key, inf) {
        var c = cache; c[key] = inf; cache = c;
        info = inf; phase = 2; slow = false; slowTimer.stop();
    }

    function loadRa(id) {
        var key = "ra:" + id;
        if (cache[key]) { info = cache[key]; phase = 2; return; }
        // The achievements page already has this game: no request.
        if (cheevosData.pageKey === key && cheevosData.currentGameDetails.Loaded) {
            var l0 = [];
            for (var i = 0; i < cheevosData.raGameCheevos.count; i++) {
                var r = cheevosData.raGameCheevos.get(i);
                if (r.Set === "") { var c0 = JSON.parse(JSON.stringify(r)); c0.HasRate = (cheevosData.currentGameDetails.Players || 0) > 0; l0.push(c0); }
            }
            var d0 = cheevosData.currentGameDetails;
            finish(key, build(l0, d0.Award === "mastered" && !cheevosData.isSubset(d0.Title), d0.PossibleScore || 0, d0.Title));
            return;
        }
        startLoading();
        var myGen = ++gen;
        cheevosData.raRequest("GetGameInfoAndUserProgress",
            "u=" + encodeURIComponent(cheevosData.raUserName) + "&g=" + id + "&a=1",
            function(resp) {
                var list = [], a = resp.Achievements || {};
                // The unlock rate: NumAwarded (every unlock, softcore and
                // hardcore) over NumDistinctPlayersCasual (everyone who has
                // played it, either mode), as the achievements page reads
                // it. No player count: no rate (HasRate, build 351).
                var players = parseInt(resp.NumDistinctPlayersCasual) || 0;
                for (var k in a) { var it = cheevosData._achItem(a[k], players, ""); it.HasRate = players > 0; list.push(it); }
                var inf = build(list, (resp.HighestAwardKind || "") === "mastered" && !cheevosData.isSubset(resp.Title || ""),
                                parseInt(resp.PossibleScore) || 0, resp.Title || "");
                var c = cache; c[key] = inf; cache = c;
                if (myGen === gen && raId === id) finish(key, inf);
            });
    }

    function loadSteam(app) {
        var key = "steam:" + app;
        if (cache[key]) { info = cache[key]; phase = 2; return; }
        startLoading();
        var myGen = ++gen, schema = steamData._schema[app] || null, mine = null, pct = null, failed = false;
        function done() {
            if (failed) { if (myGen === gen) { phase = 3; slowTimer.stop(); slow = true; } return; }
            if (schema === null || mine === null || pct === null) return;
            var byName = {}, i;
            for (i = 0; i < mine.length; i++) byName[mine[i].apiname] = mine[i];
            var list = [];
            for (var j = 0; j < schema.length; j++) {
                var s = schema[j], m = byName[s.name] || {};
                var earned = m.achieved ? (m.unlocktime || 0) * 1000 : 0;
                var hidden = s.hidden === 1 && !earned;
                var r = Math.round((parseFloat(pct[s.name]) || 0) * 10) / 10;
                list.push({ "Title": hidden ? "Secret achievement" : (s.displayName || s.name),
                            "Description": hidden ? "Keep playing to unlock this secret achievement." : (s.description || ""),
                            "Points": 0, "BadgeName": "", "Icon": s.icon || "", "IconLocked": s.icongray || s.icon || "",
                            "DisplayOrder": j, "DateEarned": earned, "Rarity": r > 0 ? r : 0, "ID": 0, "Source": "steam",
                            // Steam's global percentage, when it has one for it (build 351).
                            "HasRate": pct.hasOwnProperty(s.name) });
            }
            var earnedN = 0; for (i = 0; i < list.length; i++) if (list[i].DateEarned > 0) earnedN++;
            var inf = build(list, list.length > 0 && earnedN >= list.length, 0, "");
            var c = cache; c[key] = inf; cache = c;
            if (myGen === gen && steamAppId === app) finish(key, inf);
        }
        steamData.resolveId(function(sid) {
            if (sid === "") { failed = true; done(); return; }
            if (schema === null) steamData.request("ISteamUserStats/GetSchemaForGame/v2/", "appid=" + app + "&l=english", function(status, json) {
                var gs = (json && json.game) || {};
                schema = (gs.availableGameStats && gs.availableGameStats.achievements) || [];
                if (status === 200) { var sc = steamData._schema; sc[app] = schema; steamData._schema = sc; }
                done();
            }, true);
            steamData.request("ISteamUserStats/GetPlayerAchievements/v1/", "steamid=" + sid + "&appid=" + app + "&l=english", function(status, json) {
                var ps = json && json.playerstats;
                mine = (ps && ps.success && ps.achievements) ? ps.achievements : [];
                done();
            }, true);
            steamData.request("ISteamUserStats/GetGlobalAchievementPercentagesForApp/v2/", "gameid=" + app, function(status, json) {
                pct = {};
                var a = json && json.achievementpercentages && json.achievementpercentages.achievements;
                if (a) for (var i = 0; i < a.length; i++) pct[a[i].name] = a[i].percent;
                done();
            }, true);
        });
    }

    // The game's achievements in its own (default) order, and its numbers.
    function build(list, mythic, possible, title) {
        list.sort(function(a, b) { return (a.DisplayOrder || 0) - (b.DisplayOrder || 0); });
        var earned = 0, score = 0, total = 0;
        for (var i = 0; i < list.length; i++) {
            total += list[i].Points || 0;
            if (list[i].DateEarned > 0) { earned++; score += list[i].Points || 0; }
        }
        return { earned: earned, total: list.length, score: score, scoreTotal: possible > 0 ? possible : total,
                 pct: list.length > 0 ? Math.floor(earned * 100 / list.length) : 0,
                 mythic: mythic, list: list, gameTitle: title };
    }
}
