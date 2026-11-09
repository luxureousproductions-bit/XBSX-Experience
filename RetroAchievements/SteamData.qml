// XBSX-Experience – SteamData.qml
// Your Steam achievements, beside RetroAchievements: the Steam Web API, read
// with XMLHttpRequest and kept in api.memory, so it works on stock Pegasus.
//
// Settings › Account › Steam: a Web API key (steamcommunity.com/dev/apikey)
// and your profile (a SteamID64, a profile URL or a custom URL name, which
// ResolveVanityURL turns into the ID). "Test connection" checks all three
// calls a profile needs and says what failed: the key, a private profile or
// private game details, the network.
//
// Data, read lazily:
//   overview  GetOwnedGames (names, icons, playtime), then for each game with
//             community stats you've played, GetPlayerAchievements for its
//             counts. Kept per game with when it was read: a game is read
//             again only when you've played it since. The whole overview at
//             most every 15 minutes.
//   one game  when opened: GetSchemaForGame (names, descriptions, icons,
//             hidden flags), GetPlayerAchievements (yours) and
//             GetGlobalAchievementPercentagesForApp (rarity), into the same
//             model the RA Progress page reads (cheevosData.raGameCheevos).
// One request at a time, a short gap between them: libraries can be huge.
// Logged as "[steam] GET <call> -> <status> <note>", the key never shown.

import QtQuick 2.15

Item {
id: steam

    // Where the API lives (the harness points it at its fake server).
    readonly property string apiBase: "https://api.steampowered.com/"
    readonly property string mediaBase: "https://media.steampowered.com/steamcommunity/public/images/apps/"

    // ── Settings ─────────────────────────────────────────────────────────
    property string apiKey: ""
    property string profileInput: ""
    readonly property bool configured: apiKey !== "" && profileInput !== ""
    property string steamId: ""            // resolved SteamID64

    // ── You ──────────────────────────────────────────────────────────────
    property string persona: ""
    property string avatar: ""
    property int gameCount: -1

    // ── Test connection ──────────────────────────────────────────────────
    // testState: "" not run, "testing", "ok", "fail"; testText says what.
    property string testState: ""
    property string testText: ""

    // ── Overview ─────────────────────────────────────────────────────────
    // games: [{ appid, name, icon, playtime (min), lastPlayed (ms),
    //           unlocked, total, lastUnlock (ms) }] — games with achievements.
    property var games: []
    property int gamesRev: 0
    property int overviewState: 0         // 0 not asked, 1 loading, 2 loaded, 3 failed
    property string overviewNote: ""
    property real overviewAt: 0
    readonly property int refreshMs: 15 * 60 * 1000
    property int pendingCounts: 0         // games whose counts are still being read
    readonly property int totalUnlocked: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) n += games[i].unlocked; return n; }
    readonly property int totalPossible: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) n += games[i].total; return n; }
    readonly property int perfectGames: { var r = gamesRev, n = 0; for (var i = 0; i < games.length; i++) if (games[i].total > 0 && games[i].unlocked >= games[i].total) n++; return n; }
    readonly property int percentComplete: totalPossible > 0 ? Math.floor(totalUnlocked * 100 / totalPossible) : 0

    // ── One game ─────────────────────────────────────────────────────────
    property int gameAppId: 0
    property int gameState: 0             // 0 none, 1 loading, 2 loaded, 3 failed

    Component.onCompleted: reload()
    // api.memory holds these as JSON text (lists of objects, kept whole).
    function memGet(k, fallback) {
        if (!api.memory.has(k)) return fallback;
        var v = api.memory.get(k);
        if (typeof v === "string") { try { return JSON.parse(v); } catch (e) { return fallback; } }
        return v === undefined || v === null ? fallback : v;
    }
    function memSet(k, v) { api.memory.set(k, JSON.stringify(v)); }
    function reload() {
        var k = api.memory.has("Steam Web API key") ? String(api.memory.get("Steam Web API key")).trim() : "";
        var p = api.memory.has("Steam profile") ? String(api.memory.get("Steam profile")).trim() : "";
        if (k !== apiKey || p !== profileInput) {
            apiKey = k; profileInput = p;
            var saved = memGet("Steam: id", null);
            steamId = (saved && saved.input === p) ? String(saved.id) : directId(p);
            persona = saved && saved.input === p ? (saved.persona || "") : "";
            avatar = saved && saved.input === p ? (saved.avatar || "") : "";
            loadCache();
        }
    }

    // ── Requests ─────────────────────────────────────────────────────────
    property var _queue: []
    property bool _busy: false
    // path: "ISteamUser/GetPlayerSummaries/v2/"; args: "steamids=…".
    // done(status, json-or-null, text); urgent jobs go to the front.
    function request(path, args, done, urgent) {
        var job = { path: path, args: args, done: done };
        if (urgent) _queue.unshift(job); else _queue.push(job);
        if (!_busy) _next();
    }
    Timer { id: gap; interval: 120; onTriggered: steam._next() }
    function _next() {
        if (_queue.length === 0) { _busy = false; return; }
        _busy = true;
        var job = _queue.shift();
        var url = apiBase + job.path + "?key=" + encodeURIComponent(apiKey) + "&format=json" + (job.args ? "&" + job.args : "");
        var shown = job.path + (job.args ? "?" + job.args : "");
        var xhr = new XMLHttpRequest();
        xhr.open("GET", url, true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            var json = null;
            try { json = JSON.parse(xhr.responseText); } catch (e) { json = null; }
            var note = xhr.status === 0 ? "no connection" : json === null ? "not JSON" : "";
            console.log("[steam] GET " + shown + " -> " + xhr.status + (note ? " " + note : ""));
            try { job.done(xhr.status, json, xhr.responseText); }
            catch (e) { console.log("[steam] handler error: " + e); }
            gap.restart();
        };
        xhr.send();
    }
    // Why a call failed, in words.
    function failText(status, json, text) {
        if (status === 0) return "Couldn't reach Steam: no network connection.";
        if ((status === 401 || status === 403) && json === null)
            return "Steam turned the Web API key down. Check the key in Settings › Account › Steam.";
        if (json && json.playerstats && json.playerstats.error) {
            var e = String(json.playerstats.error);
            if (/not public/i.test(e)) return "Your profile's game details are private. On Steam, set Privacy › Game details to Public.";
            return "Steam: " + e;
        }
        if (status === 429) return "Steam is busy (too many requests). Try again in a minute.";
        if (status >= 500) return "Steam's servers had a problem (" + status + "). Try again later.";
        return "Steam answered " + status + ".";
    }

    // ── Your profile: ID, URL or custom URL name ─────────────────────────
    function directId(input) {
        var s = String(input || "").trim();
        if (/^\d{17}$/.test(s)) return s;
        var m = s.match(/\/profiles\/(\d{17})/);
        return m ? m[1] : "";
    }
    function vanityOf(input) {
        var s = String(input || "").trim().replace(/\/+$/, "");
        var m = s.match(/\/id\/([^\/?#]+)/);
        if (m) return decodeURIComponent(m[1]);
        return /^[A-Za-z0-9_-]{2,32}$/.test(s) ? s : "";
    }
    // cb(id) or cb("", reason).
    function resolveId(cb, urgent) {
        if (steamId !== "") { cb(steamId); return; }
        var v = vanityOf(profileInput);
        if (v === "") { cb("", "That isn't a SteamID64, a profile link or a custom URL name."); return; }
        request("ISteamUser/ResolveVanityURL/v1/", "vanityurl=" + encodeURIComponent(v), function(status, json, text) {
            if (status !== 200 || !json || !json.response) { cb("", failText(status, json, text)); return; }
            if (json.response.success === 1 && json.response.steamid) { steamId = String(json.response.steamid); saveId(); cb(steamId); }
            else cb("", "No Steam profile has the custom URL “" + v + "”.");
        }, urgent);
    }
    function saveId() { memSet("Steam: id", { input: profileInput, id: steamId, persona: persona, avatar: avatar }); }

    // ── Test connection ──────────────────────────────────────────────────
    function testConnection() {
        reload();
        if (apiKey === "") { testState = "fail"; testText = "Enter your Steam Web API key first."; return; }
        if (profileInput === "") { testState = "fail"; testText = "Enter your Steam profile first."; return; }
        testState = "testing"; testText = "Testing…";
        steamId = directId(profileInput);
        resolveId(function(id, why) {
            if (id === "") { testState = "fail"; testText = why; return; }
            summary(function(ok, why2) {
                if (!ok) { testState = "fail"; testText = why2; return; }
                request("IPlayerService/GetOwnedGames/v1/", "steamid=" + id + "&include_played_free_games=1", function(status, json, text) {
                    if (status !== 200 || !json) { testState = "fail"; testText = failText(status, json, text); return; }
                    var r = json.response || {};
                    if (r.game_count === undefined) {
                        testState = "fail";
                        testText = persona + ": your game details are private. On Steam, set Privacy › Game details to Public.";
                        return;
                    }
                    gameCount = r.game_count;
                    testState = "ok";
                    testText = persona + "  ·  " + gameCount + (gameCount === 1 ? " game" : " games");
                    overviewAt = 0;             // read it all again next time
                }, true);
            });
        }, true);
    }
    // GetPlayerSummaries: your name and avatar. cb(ok, reason).
    function summary(cb) {
        request("ISteamUser/GetPlayerSummaries/v2/", "steamids=" + steamId, function(status, json, text) {
            if (status !== 200 || !json) { cb(false, failText(status, json, text)); return; }
            var p = json.response && json.response.players ? json.response.players[0] : null;
            if (!p) { cb(false, "No Steam profile has the ID " + steamId + "."); return; }
            persona = p.personaname || "";
            avatar = p.avatarfull || p.avatarmedium || p.avatar || "";
            saveId();
            if (p.communityvisibilitystate !== 3) { cb(false, persona + ": this profile is private. On Steam, set Privacy › My profile and Game details to Public."); return; }
            cb(true);
        }, true);
    }

    // ── Overview ─────────────────────────────────────────────────────────
    // Per game: "unlocked|total|lastUnlock|readAt" by appid ("Steam: progress").
    property var progress: ({})
    function loadCache() {
        var g = memGet("Steam: games", null);
        progress = memGet("Steam: progress", {}) || {};
        overviewAt = api.memory.has("Steam: games at") ? Number(api.memory.get("Steam: games at")) || 0 : 0;
        var owner = api.memory.has("Steam: games for") ? String(api.memory.get("Steam: games for")) : "";
        if (g && g.length !== undefined && owner === profileInput) { games = withCounts(g); gamesRev++; overviewState = 2; }
        else { games = []; gamesRev++; overviewState = 0; overviewAt = 0; progress = {}; }
    }
    function withCounts(list) {
        var out = [];
        for (var i = 0; i < list.length; i++) {
            var g = list[i], p = String(progress[g.appid] || "").split("|");
            if (p.length >= 4 && (parseInt(p[1]) || 0) === 0) continue;     // read: no achievements
            out.push({ appid: g.appid, name: g.name, icon: g.icon, playtime: g.playtime, lastPlayed: g.lastPlayed,
                       unlocked: parseInt(p[0]) || 0, total: parseInt(p[1]) || 0, lastUnlock: (parseInt(p[2]) || 0) * 1000,
                       known: p.length >= 4 });
        }
        return out;
    }
    // At most every 15 minutes, unless force.
    function loadOverview(force) {
        reload();
        if (!configured) return;
        if (overviewState === 1) return;
        if (!force && overviewState === 2 && Date.now() - overviewAt < refreshMs) return;
        overviewState = 1; overviewNote = "";
        resolveId(function(id, why) {
            if (id === "") { overviewState = 3; overviewNote = why; return; }
            summary(function() {});          // your name and avatar, fresh with the overview
            request("IPlayerService/GetOwnedGames/v1/", "steamid=" + id + "&include_appinfo=1&include_played_free_games=1", function(status, json, text) {
                if (status !== 200 || !json) { overviewState = 3; overviewNote = failText(status, json, text); return; }
                var r = json.response || {};
                if (r.game_count === undefined) { overviewState = 3; overviewNote = "Your profile's game details are private. On Steam, set Privacy › Game details to Public."; return; }
                gameCount = r.game_count;
                // Games with community stats you've played: the ones that can have achievements.
                var list = [], src = r.games || [];
                for (var i = 0; i < src.length; i++) {
                    var g = src[i];
                    if (!g.has_community_visible_stats || !(g.playtime_forever > 0)) continue;
                    list.push({ appid: g.appid, name: g.name || ("App " + g.appid),
                                icon: g.img_icon_url ? mediaBase + g.appid + "/" + g.img_icon_url + ".jpg" : "",
                                playtime: g.playtime_forever || 0, lastPlayed: (g.rtime_last_played || 0) * 1000 });
                }
                list.sort(function(a, b) { return b.lastPlayed - a.lastPlayed; });
                memSet("Steam: games", list);
                api.memory.set("Steam: games for", profileInput);
                overviewAt = Date.now();
                api.memory.set("Steam: games at", overviewAt);
                games = withCounts(list); gamesRev++;
                overviewState = 2;
                // Counts: a game not read yet, or played since it was read.
                var todo = [];
                for (var j = 0; j < list.length; j++) {
                    var p = String(progress[list[j].appid] || "").split("|");
                    var readAt = p.length >= 4 ? (parseInt(p[3]) || 0) : 0;
                    if (readAt === 0 || list[j].lastPlayed > readAt) todo.push(list[j]);
                }
                console.log("[steam] overview: " + list.length + " games with stats, " + todo.length + " to read");
                pendingCounts = todo.length;
                for (var t = 0; t < todo.length; t++) readCounts(todo[t].appid);
            });
        });
    }
    property int _saveCountdown: 0
    function readCounts(appid) {
        request("ISteamUserStats/GetPlayerAchievements/v1/", "steamid=" + steamId + "&appid=" + appid, function(status, json) {
            var n = 0, t = 0, last = 0;
            var ps = json && json.playerstats;
            if (ps && ps.success && ps.achievements) {
                t = ps.achievements.length;
                for (var i = 0; i < t; i++) if (ps.achievements[i].achieved) { n++; last = Math.max(last, ps.achievements[i].unlocktime || 0); }
            }
            // A game with no stats ("Requested app has no stats") is kept as
            // 0 of 0 and left out; a failed read (network) is left unread.
            if (status === 200 || (ps && ps.error && !/not public/i.test(ps.error))) {
                var p = progress; p[appid] = n + "|" + t + "|" + last + "|" + Date.now(); progress = p;
            }
            pendingCounts = Math.max(0, pendingCounts - 1);
            // The list updates every few games and at the end, not per request.
            if (pendingCounts % 8 === 0) { games = withCounts(memGet("Steam: games", [])); gamesRev++; }
            if (pendingCounts === 0) memSet("Steam: progress", progress);
        });
    }
    // Your Steam game with achievements with this title (Game details'
    // Steam button), else 0. Titles compared as RA's matching does.
    property var _titleIndex: ({})
    property int _titleRev: -1
    function appIdForTitle(t) {
        if (!configured || !t || games.length === 0) return 0;
        if (_titleRev !== gamesRev) {
            var m = {};
            for (var i = 0; i < games.length; i++) if (games[i].total > 0) m[cheevosData.titleKey(games[i].name)] = games[i].appid;
            _titleIndex = m; _titleRev = gamesRev;
        }
        return _titleIndex[cheevosData.titleKey(t)] || 0;
    }
    function gameOf(appid) {
        for (var i = 0; i < games.length; i++) if (games[i].appid === appid) return games[i];
        return null;
    }

    // ── One game, for the Progress page ──────────────────────────────────
    // Fills cheevosData's game model in the RA shape, with Source "steam".
    property var _schema: ({})            // appid -> schema achievements (this session)
    function loadGame(appid) {
        reload();
        gameAppId = appid; gameState = 1;
        var cd = cheevosData, g = gameOf(appid);
        cd.currentGameID = 0;
        cd.filterMode = "all"; cd.typeFilter = "all"; cd.setFilter = "all"; cd.sortMode = "default"; cd.sortReverse = false;
        cd.subsetNames = []; cd.unofficialState = 0; cd.unofficialCount = 0;
        cd.statusText = "Loading…";
        cd.raGameCheevos.clear(); cd.filteredCheevos = [];
        var det = { "Source": "steam", "AppID": appid, "ID": "steam:" + appid,
                    "Title": g ? g.name : "", "ImageIcon": "", "ConsoleName": "Steam",
                    "Icon": g ? g.icon : "", "Header": "https://cdn.cloudflare.steamstatic.com/steam/apps/" + appid + "/header.jpg",
                    "Hero": "https://cdn.cloudflare.steamstatic.com/steam/apps/" + appid + "/library_hero.jpg",
                    "Playtime": g ? g.playtime : 0, "LastPlayed": g ? g.lastPlayed : 0,
                    "NumAchievements": g ? g.total : 0, "NumAwardedToUser": g ? g.unlocked : 0, "NumAwardedToUserHardcore": 0,
                    "PossibleScore": 0, "ScoreAchieved": 0, "Award": "", "AwardDate": "",
                    "FirstUnlock": 0, "LatestUnlock": 0, "RarestPct": 0, "RarestTitle": "", "Loaded": false };
        cd.currentGameDetails = det;
        var schema = null, mine = null, pct = null, failed = "";
        function finish() {
            if (failed !== "" || schema === null || mine === null || pct === null) {
                if (failed !== "" && gameAppId === appid) { gameState = 3; cd.statusText = failed; }
                return;
            }
            if (gameAppId !== appid) return;
            var byName = {};
            for (var i = 0; i < mine.length; i++) byName[mine[i].apiname] = mine[i];
            var list = [], first = 0, latest = 0, rarest = 101, rarestTitle = "", n = 0;
            for (var j = 0; j < schema.length; j++) {
                var a = schema[j], m = byName[a.name] || {};
                var earned = m.achieved ? (m.unlocktime || 0) * 1000 : 0;
                var hidden = a.hidden === 1 && !earned;
                var r = Math.round((parseFloat(pct[a.name]) || 0) * 10) / 10;
                // A secret one you haven't unlocked shows as the console shows
                // it: no name, no description (Steam leaves those empty or
                // spoilers in; either way, hidden).
                list.push({ "Title": hidden ? "Secret achievement" : (a.displayName || a.name),
                            "Description": hidden ? "Keep playing to unlock this secret achievement." : (a.description || ""),
                            "Points": 0, "TrueRatio": 0, "BadgeName": "",
                            "Icon": a.icon || "", "IconLocked": a.icongray || a.icon || "",
                            "DisplayOrder": j, "DateEarned": earned, "Hardcore": false,
                            "Rarity": r > 0 ? r : 0, "Type": "", "Set": "", "Hidden": a.hidden === 1, "Secret": hidden, "Source": "steam" });
                if (earned) {
                    n++;
                    if (first === 0 || earned < first) first = earned;
                    if (earned > latest) latest = earned;
                    if (r > 0 && r < rarest) { rarest = r; rarestTitle = a.displayName || a.name; }
                }
            }
            list.sort(function(a, b) {
                if (a.DateEarned > 0 && b.DateEarned === 0) return -1;
                if (a.DateEarned === 0 && b.DateEarned > 0) return 1;
                if (a.DateEarned > 0 && b.DateEarned > 0) return b.DateEarned - a.DateEarned;
                return a.DisplayOrder - b.DisplayOrder;
            });
            var d = det;
            d.NumAchievements = list.length; d.NumAwardedToUser = n;
            d.FirstUnlock = first; d.LatestUnlock = latest;
            d.RarestPct = rarest <= 100 ? rarest : 0; d.RarestTitle = rarestTitle;
            d.Loaded = true;
            cd.currentGameDetails = JSON.parse(JSON.stringify(d));
            cd.raGameCheevos.append(list);
            cd.statusText = list.length === 0 ? "No achievements for this game" : "";
            cd.rebuildFilteredCheevos();
            gameState = 2;
            // The overview's counts follow what was just read.
            var p = progress; p[appid] = n + "|" + list.length + "|" + Math.floor(latest / 1000) + "|" + Date.now(); progress = p;
            memSet("Steam: progress", progress);
            games = withCounts(memGet("Steam: games", [])); gamesRev++;
        }
        resolveId(function(id, why) {
            if (id === "") { failed = why; finish(); return; }
            if (_schema[appid]) schema = _schema[appid];
            else request("ISteamUserStats/GetSchemaForGame/v2/", "appid=" + appid + "&l=english", function(status, json, text) {
                if (status !== 200 || !json) { failed = failText(status, json, text); finish(); return; }
                var gs = json.game || {};
                if (det.Title === "" && gs.gameName) det.Title = gs.gameName;
                schema = (gs.availableGameStats && gs.availableGameStats.achievements) || [];
                var s = _schema; s[appid] = schema; _schema = s;
                finish();
            }, true);
            request("ISteamUserStats/GetPlayerAchievements/v1/", "steamid=" + id + "&appid=" + appid + "&l=english", function(status, json, text) {
                var ps = json && json.playerstats;
                if (ps && ps.success) { mine = ps.achievements || []; if (ps.gameName && det.Title === "") det.Title = ps.gameName; }
                else if (ps && ps.error && /no stats/i.test(ps.error)) mine = [];
                else failed = failText(status, json, text);
                finish();
            }, true);
            request("ISteamUserStats/GetGlobalAchievementPercentagesForApp/v2/", "gameid=" + appid, function(status, json) {
                // Rarity is a nice-to-have: without it the page still opens.
                pct = {};
                var a = json && json.achievementpercentages && json.achievementpercentages.achievements;
                if (a) for (var i = 0; i < a.length; i++) pct[a[i].name] = a[i].percent;
                finish();
            }, true);
            if (schema !== null) finish();
        });
    }
}
