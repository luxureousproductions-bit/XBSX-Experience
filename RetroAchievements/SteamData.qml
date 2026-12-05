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
    // Your Steam Level (IPlayerService/GetSteamLevel), -1 until known: one
    // of the things the header's first tile can show.
    // Read with the overview and kept for the session, like the overview:
    // again when it has never been read, when the page's Refresh asks
    // (force), or when the last good reading is older than refreshMs. (It
    // was read once and never again, so a new level only showed after the
    // theme was restarted.) One request at a time; a failed one keeps the
    // level you had and leaves the next call free to try again.
    property int steamLevel: -1
    property real levelAt: 0
    property bool levelBusy: false
    function loadLevel(force) {
        if (!configured || levelBusy) return;
        if (!force && steamLevel >= 0 && Date.now() - levelAt < refreshMs) return;
        levelBusy = true;
        var forKey = apiKey, forProfile = profileInput;
        resolveId(function(id) {
            if (id === "") { levelBusy = false; return; }
            request("IPlayerService/GetSteamLevel/v1/", "steamid=" + id, function(status, json) {
                levelBusy = false;
                if (forKey !== apiKey || forProfile !== profileInput) return;       // the account changed meanwhile
                var r = json && json.response;
                if (status === 200 && r && r.player_level !== undefined) { steamLevel = parseInt(r.player_level) || 0; levelAt = Date.now(); }
            });
        });
    }
    // Portal 2 (app 620) only: its achievement replies written whole to the
    // log, to see whether Steam sends any set or group information. Just
    // logged; nothing is built on it.
    function logRaw(appid, what, text) {
        if (parseInt(appid) !== 620) return;
        var t = String(text || "");
        if (apiKey !== "") t = t.split(apiKey).join("<key>");
        var size = 900, parts = Math.max(1, Math.ceil(t.length / size));
        for (var i = 0; i < parts; i++)
            console.log("[steam] raw 620 " + what + " [" + (i + 1) + "/" + parts + "] " + t.substr(i * size, size));
    }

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
        var k = normKey(api.memory.has("Steam Web API key") ? api.memory.get("Steam Web API key") : "");
        var p = normProfile(api.memory.has("Steam profile") ? api.memory.get("Steam profile") : "");
        if (k !== apiKey || p !== profileInput) {
            apiKey = k; profileInput = p;
            var saved = memGet("Steam: id", null);
            steamId = (saved && saved.input === p) ? String(saved.id) : directId(p);
            persona = saved && saved.input === p ? (saved.persona || "") : "";
            avatar = saved && saved.input === p ? (saved.avatar || "") : "";
            steamLevel = -1; levelAt = 0;        // another account (or none): its level isn't this one's
            loadCache();
        }
    }
    // A pasted key often brings a space, a newline or an invisible
    // character along: all of it goes. A real key is 32 hex characters.
    function normKey(k) { return String(k || "").replace(/[\s\u200B-\u200D\uFEFF]+/g, ""); }
    readonly property bool keyLooksRight: /^[0-9A-Fa-f]{32}$/.test(apiKey)
    // The profile as typed or pasted: no spaces, no query string or
    // anchor, no trailing slash; a link without https:// is fine too.
    function normProfile(p) {
        var s = String(p || "").replace(/[\u200B-\u200D\uFEFF]/g, "").trim();
        s = s.replace(/[?#].*$/, "").replace(/\/+$/, "");
        if (!/steamcommunity\.com/i.test(s)) s = s.replace(/\s+/g, "");
        return s;
    }

    // ── Requests ─────────────────────────────────────────────────────────
    // Always https (Qt's XMLHttpRequest doesn't follow an http -> https
    // redirect). Every reply is logged: the call, the status, the size,
    // and when it isn't a JSON 200 the start of the body. The key never
    // appears (it's only ever in the URL, and the URL isn't logged with it).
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
    // The first ~120 characters of a body, on one line, the key redacted.
    function snippet(text) {
        var t = String(text || "").replace(/\s+/g, " ").trim();
        if (apiKey !== "") t = t.split(apiKey).join("<key>");
        t = t.replace(/key=[0-9A-Fa-f]{8,}/g, "key=<key>");
        return t.length > 120 ? t.slice(0, 120) + "…" : t;
    }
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
            var json = null, text = xhr.responseText || "";
            try { json = JSON.parse(text); } catch (e) { json = null; }
            var note = xhr.status === 0 ? " no connection" : json === null ? " not JSON" : "";
            var body = (xhr.status !== 200 || json === null || text.length < 40) ? "  body: " + snippet(text) : "";
            console.log("[steam] GET " + shown + " -> " + xhr.status + note + " (" + text.length + " bytes)" + body);
            try { job.done(xhr.status, json, text); }
            catch (e) { console.log("[steam] handler error: " + e); }
            gap.restart();
        };
        xhr.send();
    }
    // Why a call failed, in words.
    function failText(status, json, text) {
        if (status === 0) return "Couldn't reach Steam: no network connection (or this Pegasus can't make HTTPS requests).";
        if ((status === 401 || status === 403) && json === null)
            return "Steam turned the Web API key down. Check the key in Settings › Account › Steam.";
        if (json && json.playerstats && json.playerstats.error) {
            var e = String(json.playerstats.error);
            if (/not public/i.test(e)) return "Steam says your game details aren't public. On Steam: Privacy settings › Game details: Public, and untick “Always keep my total playtime private”.";
            return "Steam: " + e;
        }
        if (status === 429) return "Steam is limiting requests (429). Wait a few minutes and try again.";
        if (status >= 500) return "Steam's servers had a problem (" + status + "). Try again later.";
        if (status === 200 && json === null) return "Steam answered with a web page instead of data.";
        return "Steam answered " + status + ".";
    }
    // The playtime-private case: Game details public, but "Always keep my
    // total playtime private" ticked; GetOwnedGames then sends {"response":{}}.
    readonly property string emptyGamesText: "Steam sent an empty game list. Either Game details is private, or “Always keep my total playtime private” is ticked. On Steam: Edit Profile › Privacy settings › Game details: Public, and untick that box."

    // ── Your profile: ID, URL or custom URL name ─────────────────────────
    function directId(input) {
        var s = String(input || "").trim();
        if (/^\d{17}$/.test(s)) return s;
        var m = s.match(/\/profiles\/(\d{17})/);
        return m ? m[1] : "";
    }
    function vanityOf(input) {
        var s = normProfile(input);
        var m = s.match(/\/id\/([^\/?#]+)/i);
        if (m) return decodeURIComponent(m[1]).toLowerCase();
        return /^[A-Za-z0-9_-]{2,32}$/.test(s) ? s.toLowerCase() : "";
    }
    // cb(id) or cb("", reason, detail).
    function resolveId(cb, urgent) {
        if (steamId !== "") { cb(steamId); return; }
        var v = vanityOf(profileInput);
        if (v === "") { cb("", "“" + profileInput + "” isn't a SteamID64, a profile link or a custom URL name.", ""); return; }
        request("ISteamUser/ResolveVanityURL/v1/", "vanityurl=" + encodeURIComponent(v), function(status, json, text) {
            if (status !== 200 || !json || !json.response) { cb("", failText(status, json, text), stepDetail(status, text)); return; }
            if (json.response.success === 1 && json.response.steamid) { steamId = String(json.response.steamid); saveId(); cb(steamId); }
            else cb("", "No Steam profile has the custom URL “" + v + "”. Use the name after /id/ in your profile's link, or your SteamID64.", stepDetail(status, text));
        }, urgent);
    }
    function saveId() { memSet("Steam: id", { input: profileInput, id: steamId, persona: persona, avatar: avatar }); }
    function stepDetail(status, text) { return "HTTP " + status + (text !== undefined ? "  ·  " + (snippet(text) || "(empty)") : ""); }

    // ── Test connection ──────────────────────────────────────────────────
    // Step by step, each one written down (testDetail, shown on the
    // right in Settings, and logged): the key alone, the name, your
    // summary, your games, one game's achievements. The first that fails
    // stops it and says why, with Steam's status and the start of its reply.
    property string testDetail: ""
    property var _lines: []
    function _step(n, name, ok, info) {
        var l = n + ". " + name + ": " + (ok ? "OK" : "FAILED") + (info ? "  —  " + info : "");
        _lines.push(l); testDetail = _lines.join("\n");
        console.log("[steam] test " + l);
    }
    function _fail(n, name, why, detail) {
        _step(n, name, false, detail || "");
        testState = "fail"; testText = name + ": " + why;
        testDetail = testText + "\n\n" + _lines.join("\n");
    }
    function testConnection() {
        reload();
        _lines = []; testDetail = "";
        if (apiKey === "") { testState = "fail"; testText = "Enter your Steam Web API key first."; return; }
        if (profileInput === "") { testState = "fail"; testText = "Enter your Steam profile first."; return; }
        if (!keyLooksRight) {
            testState = "fail";
            testText = "Key: a Steam Web API key is 32 letters and digits (0-9, A-F); this one is " + apiKey.length + " characters. Copy it again from steamcommunity.com/dev/apikey.";
            testDetail = testText; console.log("[steam] test key: not 32 hex characters (" + apiKey.length + ")");
            return;
        }
        testState = "testing"; testText = "Testing…";
        steamId = directId(profileInput);
        // 1. The key alone (no profile involved).
        request("ISteamWebAPIUtil/GetSupportedAPIList/v1/", "", function(st0, j0, t0) {
            if (st0 !== 200 || !j0 || !j0.apilist) { _fail(1, "Key", failText(st0, j0, t0), stepDetail(st0, t0)); return; }
            _step(1, "Key", true, "Steam accepts it");
            // 2. The profile's ID.
            var typed = steamId !== "";
            resolveId(function(id, why, det) {
                if (id === "") { _fail(2, "Resolve name", why, det); return; }
                _step(2, "Resolve name", true, typed ? "SteamID64 " + id : "“" + vanityOf(profileInput) + "” is " + id);
                // 3. Your summary.
                request("ISteamUser/GetPlayerSummaries/v2/", "steamids=" + id, function(st1, j1, t1) {
                    if (st1 !== 200 || !j1) { _fail(3, "Player summary", failText(st1, j1, t1), stepDetail(st1, t1)); return; }
                    var p = j1.response && j1.response.players ? j1.response.players[0] : null;
                    if (!p) { _fail(3, "Player summary", "No Steam profile has the ID " + id + ".", stepDetail(st1, t1)); return; }
                    persona = p.personaname || ""; avatar = p.avatarfull || p.avatarmedium || p.avatar || ""; saveId();
                    if (p.communityvisibilitystate !== 3) { _fail(3, "Player summary", persona + "'s profile is private. On Steam: Privacy settings › My profile: Public, and Game details: Public.", "communityvisibilitystate " + p.communityvisibilitystate); return; }
                    _step(3, "Player summary", true, persona + ", public profile");
                    // 4. Your games.
                    request("IPlayerService/GetOwnedGames/v1/", "steamid=" + id + "&include_appinfo=1&include_played_free_games=1", function(st2, j2, t2) {
                        if (st2 !== 200 || !j2) { _fail(4, "Owned games", failText(st2, j2, t2), stepDetail(st2, t2)); return; }
                        var r = j2.response || {};
                        if (r.game_count === undefined) { _fail(4, "Owned games", emptyGamesText, stepDetail(st2, t2)); return; }
                        gameCount = r.game_count;
                        _step(4, "Owned games", true, gameCount + (gameCount === 1 ? " game" : " games"));
                        // 5. One game's achievements: the most played with stats.
                        var best = null, gs = r.games || [];
                        for (var i = 0; i < gs.length; i++)
                            if (gs[i].has_community_visible_stats && gs[i].playtime_forever > 0 && (!best || gs[i].playtime_forever > best.playtime_forever)) best = gs[i];
                        function done() {
                            testState = "ok";
                            testText = persona + "  ·  " + gameCount + (gameCount === 1 ? " game" : " games");
                            testDetail = "Connected as " + testText + ".\n\n" + _lines.join("\n");
                            overviewAt = 0;             // read it all again next time
                        }
                        if (!best) { _step(5, "Achievements", true, "no played game with achievements to try"); done(); return; }
                        request("ISteamUserStats/GetPlayerAchievements/v1/", "steamid=" + id + "&appid=" + best.appid, function(st3, j3, t3) {
                            var ps = j3 && j3.playerstats;
                            if (!(ps && ps.success)) { _fail(5, "Achievements", failText(st3, j3, t3) + " (" + (best.name || best.appid) + ")", stepDetail(st3, t3)); return; }
                            _step(5, "Achievements", true, (best.name || best.appid) + ": " + (ps.achievements ? ps.achievements.length : 0) + " achievements");
                            done();
                        }, true);
                    }, true);
                }, true);
            }, true);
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
            if (p.communityvisibilitystate !== 3) { cb(false, persona + "'s profile is private. On Steam: Privacy settings › My profile and Game details: Public."); return; }
            cb(true);
        }, true);
    }

    // ── Friends (Social) ─────────────────────────────────────────────────
    // GetFriendList (yours must be public: a private one answers 401), kept
    // an hour; then GetPlayerSummaries, 100 people a call, for names,
    // pictures and what they're doing now (read again when Social is shown
    // or refreshed, at most every two minutes). Steam has no friends'
    // activity feed: recent unlocks are read only for the game a friend is
    // in right now (one GetPlayerAchievements each, at most eight friends,
    // kept ten minutes).
    //   friends: [{ id, name, avatar, state, online, gameId, game, lastSeen (ms), priv }]
    //   friendFeed: [{ source: "steam", user, avatar, ms, title, game, appid, pic }]
    property var friends: []
    property int friendsState: 0          // 0 not asked, 1 loading, 2 loaded, 3 failed
    property string friendsNote: ""
    property real presenceAt: 0
    property var friendFeed: []
    property var _unlockCache: ({})       // "id:appid" -> { at, list }
    readonly property int friendsPlaying: { var n = 0; for (var i = 0; i < friends.length; i++) if (friends[i].gameId) n++; return n; }
    function loadFriends(force) {
        reload();
        if (!configured || friendsState === 1) return;
        var now = Date.now();
        if (!force && friendsState === 2 && now - presenceAt < 2 * 60 * 1000) return;
        friendsState = 1;
        function withIds() {
            var saved = memGet("Steam: friends", null);
            if (!force && saved && saved.owner === steamId && saved.ids && now - (saved.at || 0) < 60 * 60 * 1000) { presence(saved.ids); return; }
            request("ISteamUser/GetFriendList/v1/", "steamid=" + steamId + "&relationship=friend", function(status, json, text) {
                if (status === 401) { friends = []; friendFeed = []; friendsState = 3; friendsNote = "Your Steam friends list is private. On Steam: Privacy settings \u203A Friends list: Public."; return; }
                var l = json && json.friendslist && json.friendslist.friends;
                if (status !== 200 || !l) { friendsState = 3; friendsNote = failText(status, json, text); return; }
                var ids = [];
                for (var i = 0; i < l.length; i++) if (l[i].steamid) ids.push(String(l[i].steamid));
                memSet("Steam: friends", { owner: steamId, at: Date.now(), ids: ids });
                console.log("[steam] friends: " + ids.length);
                presence(ids);
            }, true);
        }
        function presence(ids) {
            if (ids.length === 0) { friends = []; friendFeed = []; friendsState = 2; friendsNote = ""; presenceAt = Date.now(); return; }
            var out = [], left = Math.ceil(ids.length / 100), bad = "";
            for (var b = 0; b < ids.length; b += 100) {
                request("ISteamUser/GetPlayerSummaries/v2/", "steamids=" + ids.slice(b, b + 100).join(","), function(status, json, text) {
                    var pl = json && json.response && json.response.players;
                    if (status !== 200 || !pl) bad = failText(status, json, text);
                    else for (var i = 0; i < pl.length; i++) {
                        var p = pl[i];
                        out.push({ id: String(p.steamid), name: p.personaname || "", avatar: p.avatarmedium || p.avatar || "",
                                   state: p.personastate || 0, online: (p.personastate || 0) > 0,
                                   gameId: p.gameid ? String(p.gameid) : "", game: p.gameextrainfo || "",
                                   lastSeen: (p.lastlogoff || 0) * 1000, priv: p.communityvisibilitystate !== 3,
                                   // (for a friend's profile, from this same answer: the large picture, and real name and country where they are public)
                                   avatarFull: p.avatarfull || "", real: p.realname || "", country: p.loccountrycode || "" });
                    }
                    if (--left > 0) return;
                    if (out.length === 0 && bad !== "") { friendsState = 3; friendsNote = bad; return; }
                    // In a game first, then online, then most recently seen.
                    out.sort(function(a, b) {
                        var ra = a.gameId ? 0 : a.online ? 1 : 2, rb = b.gameId ? 0 : b.online ? 1 : 2;
                        if (ra !== rb) return ra - rb;
                        if (ra === 2 && a.lastSeen !== b.lastSeen) return b.lastSeen - a.lastSeen;
                        return a.name.toLowerCase().localeCompare(b.name.toLowerCase());
                    });
                    friends = out; friendsState = 2; friendsNote = ""; presenceAt = Date.now();
                    loadFriendFeed();
                }, true);
            }
        }
        if (steamId === "") resolveId(function(id, why) { if (id) withIds(); else { friendsState = 3; friendsNote = why || ""; } }, true);
        else withIds();
    }
    // What friends unlocked in the last 7 days in the game they're in now.
    function loadFriendFeed() {
        var playing = friends.filter(function(f) { return f.gameId !== "" && !f.priv && /^[0-9]+$/.test(f.gameId); }).slice(0, 8);
        var out = [], left = playing.length, now = Date.now(), week = 7 * 24 * 3600 * 1000;
        function done() {
            if (--left > 0) return;
            out.sort(function(a, b) { return b.ms - a.ms; });
            friendFeed = out.slice(0, 40);
        }
        if (left === 0) { friendFeed = []; return; }
        playing.forEach(function(f) {
            var k = f.id + ":" + f.gameId, c = _unlockCache[k];
            function take(list) { for (var i = 0; i < list.length; i++) out.push(list[i]); done(); }
            if (c && now - c.at < 10 * 60 * 1000) { take(c.list); return; }
            request("ISteamUserStats/GetPlayerAchievements/v1/", "steamid=" + f.id + "&appid=" + f.gameId + "&l=english", function(status, json) {
                var a = json && json.playerstats && json.playerstats.achievements, list = [];
                if (status === 200 && a) for (var i = 0; i < a.length; i++) {
                    var ms = (a[i].unlocktime || 0) * 1000;
                    if (a[i].achieved && ms > 0 && now - ms < week)
                        // (apiname, steamId: which achievement and whose, so A on the card can open it)
                        list.push({ source: "steam", user: f.name, avatar: f.avatar, ms: ms, title: a[i].name || a[i].apiname || "",
                                    apiname: String(a[i].apiname || ""), steamId: String(f.id),
                                    game: f.game || json.playerstats.gameName || "", appid: f.gameId,
                                    pic: "https://cdn.cloudflare.steamstatic.com/steam/apps/" + f.gameId + "/header.jpg" });
                }
                list.sort(function(x, y) { return y.ms - x.ms; });
                list = list.slice(0, 5);
                var uc = _unlockCache; uc[k] = { at: Date.now(), list: list }; _unlockCache = uc;
                take(list);
            });
        });
    }

    // ── Friends who play a game (a game's Social tab) ────────────────────
    // Each friend's library (GetOwnedGames: public profiles only), one
    // request a second, at most 150 friends, once a day. Only the games you
    // have too are kept: { friend id: { appid: [minutes, last played (s)] } }.
    property var friendGames: ({})
    property int friendGamesRev: 0
    property bool friendGamesBusy: false
    Timer { id: fgTimer; interval: 1000; property var next: null; onTriggered: if (next) next() }
    function loadFriendGames() {
        if (friendGamesBusy || friendsState !== 2 || friends.length === 0) return;
        var saved = memGet("Steam: friend games", null);
        if (saved && saved.owner === steamId && saved.by && Date.now() - (saved.at || 0) < 24 * 3600 * 1000) {
            if (friendGamesRev === 0) { friendGames = saved.by; friendGamesRev++; }
            return;
        }
        var mine = {}, list = friends.filter(function(f) { return !f.priv; }).slice(0, 150), by = {}, i = 0, got = 0;
        for (var g = 0; g < games.length; g++) mine[games[g].appid] = true;
        if (list.length === 0) return;
        friendGamesBusy = true;
        function step() {
            if (i >= list.length) {
                friendGamesBusy = false;
                friendGames = by; friendGamesRev++;
                memSet("Steam: friend games", { owner: steamId, at: Date.now(), by: by });
                console.log("[steam] friends' games: " + got + " of " + list.length + " friends have a public library");
                return;
            }
            var f = list[i++];
            request("IPlayerService/GetOwnedGames/v1/", "steamid=" + f.id + "&include_played_free_games=1", function(status, json) {
                var l = json && json.response && json.response.games, m = {};
                if (status === 200 && l) {
                    got++;
                    for (var k = 0; k < l.length; k++) if (mine[l[k].appid]) m[l[k].appid] = [l[k].playtime_forever || 0, l[k].rtime_last_played || 0];
                }
                by[f.id] = m;
                fgTimer.next = step; fgTimer.restart();
            });
        }
        step();
    }
    // Your friends with this game: in it now first, then by when they last played.
    function friendsWithGame(appid) {
        var r = friendGamesRev, out = [], id = String(appid);
        for (var i = 0; i < friends.length; i++) {
            var f = friends[i], g = (friendGames[f.id] || {})[id], playing = f.gameId === id;
            if (!g && !playing) continue;
            out.push({ name: f.name, avatar: f.avatar, playing: playing, minutes: g ? g[0] : 0, last: g ? g[1] * 1000 : 0 });
        }
        out.sort(function(a, b) { return a.playing !== b.playing ? (a.playing ? -1 : 1) : (b.last - a.last) || (b.minutes - a.minutes); });
        return out;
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
        loadLevel();
        if (overviewState === 1) return;
        if (!force && overviewState === 2 && Date.now() - overviewAt < refreshMs) return;
        overviewState = 1; overviewNote = "";
        resolveId(function(id, why) {
            if (id === "") { overviewState = 3; overviewNote = why; return; }
            summary(function() {});          // your name and avatar, fresh with the overview
            request("IPlayerService/GetOwnedGames/v1/", "steamid=" + id + "&include_appinfo=1&include_played_free_games=1", function(status, json, text) {
                if (status !== 200 || !json) { overviewState = 3; overviewNote = "Owned games: " + failText(status, json, text) + "  (" + stepDetail(status, text) + ")"; return; }
                var r = json.response || {};
                if (r.game_count === undefined) { overviewState = 3; overviewNote = emptyGamesText; return; }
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
    // `single` (build 324): one game read on its own, ahead of the queue (a
    // game card's game whose count isn't in yet), outside the overview's
    // batch: the list and the saved counts update at once.
    function readCounts(appid, single) {
        request("ISteamUserStats/GetPlayerAchievements/v1/", "steamid=" + steamId + "&appid=" + appid, function(status, json, text) {
            logRaw(appid, "GetPlayerAchievements", text);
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
            if (single) { games = withCounts(memGet("Steam: games", [])); gamesRev++; memSet("Steam: progress", progress); return; }
            pendingCounts = Math.max(0, pendingCounts - 1);
            // The list updates every few games and at the end, not per
            // request. The counts are saved then too (build 324: only at the
            // very end before, so a batch cut short, e.g. Pegasus closed
            // while it was reading, kept none of them, and those games
            // matched nothing on their cards next time).
            if (pendingCounts % 8 === 0) { games = withCounts(memGet("Steam: games", [])); gamesRev++; memSet("Steam: progress", progress); }
        }, single);
    }
    // A game card's game (build 324): your Steam game with this title whose
    // count hasn't been read yet, else 0. The card reads it at once.
    function unreadAppIdForTitle(t) {
        if (!configured || !t) return 0;
        var k = cheevosData.titleKey(t);
        for (var i = 0; i < games.length; i++)
            if (!games[i].known && cheevosData.titleKey(games[i].name) === k) return games[i].appid;
        return 0;
    }
    // Your Steam game with achievements with this title (Game details'
    // Steam button), else 0. Titles compared as RA's matching does.
    // (a holder, not properties: it's built inside bindings, and writing a
    // property a binding has just read is a binding loop)
    property var _ti: ({ rev: -1, map: {} })
    function appIdForTitle(t) {
        if (!configured || !t || games.length === 0) return 0;
        if (_ti.rev !== gamesRev) {
            var m = {};
            for (var i = 0; i < games.length; i++) if (games[i].total > 0) m[cheevosData.titleKey(games[i].name)] = games[i].appid;
            _ti.map = m; _ti.rev = gamesRev;
        }
        return _ti.map[cheevosData.titleKey(t)] || 0;
    }
    function gameOf(appid) {
        for (var i = 0; i < games.length; i++) if (games[i].appid === appid) return games[i];
        return null;
    }

    // ── One game, for the Progress page ──────────────────────────────────
    // Fills cheevosData's game model in the RA shape, with Source "steam".
    property var _schema: ({})            // appid -> schema achievements (this session)

    // ── What a game is (its Welcome tab's About) ─────────────────────────
    // The Store's own description: store.steampowered.com/api/appdetails,
    // which needs no key and isn't the Web API. Kept per game (the last 60);
    // a miss is asked again after a week.
    readonly property string storeApi: "https://store.steampowered.com/api/"
    property var gameAbout: null          // { desc, dev, pub, rel, genre } or null
    function loadAbout(appid) {
        gameAbout = null;
        var m = memGet("Steam: about", {}) || {}, c = m[appid];
        if (c && (c.about || Date.now() - c.at < 7 * 86400000)) { gameAbout = c.about || null; return; }
        var xhr = new XMLHttpRequest();
        xhr.open("GET", storeApi + "appdetails?appids=" + appid + "&l=english", true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            var text = xhr.responseText || "", about = null;
            try {
                var d = JSON.parse(text)[String(appid)];
                if (d && d.success && d.data) {
                    var x = d.data;
                    about = { desc: String(x.short_description || "").replace(/<[^>]*>/g, "").replace(/&quot;/g, "\"").replace(/&amp;/g, "&").slice(0, 900),
                              dev: (x.developers || []).join(", "), pub: (x.publishers || []).join(", "),
                              rel: x.release_date && !x.release_date.coming_soon ? String(x.release_date.date || "") : "",
                              genre: (x.genres || []).map(function(g) { return g.description; }).slice(0, 3).join(", ") };
                }
            } catch (e) { about = null; }
            console.log("[steam] GET store appdetails " + appid + " -> " + xhr.status + " (" + text.length + " bytes)" + (about ? "" : "  no details"));
            var mm = memGet("Steam: about", {}) || {};
            mm[appid] = { at: Date.now(), about: about };
            var keys = Object.keys(mm).sort(function(a, b) { return mm[b].at - mm[a].at; });
            for (var i = 60; i < keys.length; i++) delete mm[keys[i]];
            memSet("Steam: about", mm);
            if (gameAppId === appid && cheevosData.pageKey === "steam:" + appid) gameAbout = about;
        };
        xhr.send();
    }
    // ── A game's Store header, where the usual address has none ──────────
    // (build 364) Newer games' art lives under a hashed address, so the
    // CDN's steam/apps/<appid>/header.jpg and library_600x900_2x.jpg answer
    // "Not Found" (the Gaming list then fell back to the 32 px icon). The
    // Store's appdetails (as loadAbout) gives that game's header_image.
    // Asked only after both usual pictures failed, once per game, kept (the
    // last 200; a miss is asked again after a week).
    property int storeArtRev: 0
    property var _storeArtAsked: ({})
    property var _storeArt: memGet("Steam: store art", {}) || {}      // the kept list
    function storeArtFor(appid) {
        var r = storeArtRev, c = _storeArt[appid];
        return c && c.url ? c.url : "";
    }
    function loadStoreArt(appid) {
        if (!appid || _storeArtAsked[appid]) return;
        _storeArtAsked[appid] = true;
        var c = _storeArt[appid];
        if (c && (c.url || Date.now() - c.at < 7 * 86400000)) return;
        var xhr = new XMLHttpRequest();
        xhr.open("GET", storeApi + "appdetails?appids=" + appid, true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            var url = "";
            try {
                var d = JSON.parse(xhr.responseText || "")[String(appid)];
                if (d && d.success && d.data && /^https?:\/\//.test(String(d.data.header_image || ""))) url = String(d.data.header_image);
            } catch (e) { url = ""; }
            console.log("[steam] GET store appdetails (art) " + appid + " -> " + xhr.status + (url ? "" : "  no header"));
            var mm = memGet("Steam: store art", {}) || {};
            mm[appid] = { at: Date.now(), url: url };
            var keys = Object.keys(mm).sort(function(a, b) { return mm[b].at - mm[a].at; });
            for (var i = 200; i < keys.length; i++) delete mm[keys[i]];
            memSet("Steam: store art", mm);
            _storeArt = mm;
            if (url !== "") storeArtRev++;
        };
        xhr.send();
    }
    // ── A game's own stats (its Stats tab) ───────────────────────────────
    // ISteamUserStats/GetUserStatsForGame: the numbers the game itself keeps
    // (kills, distance…), named by the game's schema. One request, the first
    // time the Stats tab is opened for a game; only stats the schema gives a
    // display name are shown (the rest are the game's internals), up to 8.
    property var _statNames: ({})         // appid -> schema stats (this session)
    property var gameStats: []            // [{ label, value }]
    property int gameStatsFor: 0
    function loadStats(appid) {
        if (gameStatsFor === appid) return;
        gameStatsFor = appid; gameStats = [];
        resolveId(function(id, why) {
            if (id === "") return;
            request("ISteamUserStats/GetUserStatsForGame/v2/", "steamid=" + id + "&appid=" + appid, function(status, json, text) {
                if (gameStatsFor !== appid) return;
                var mine = (json && json.playerstats && json.playerstats.stats) || [], names = _statNames[appid] || [], byName = {}, out = [];
                for (var i = 0; i < names.length; i++) if (names[i].displayName) byName[names[i].name] = names[i].displayName;
                for (i = 0; i < mine.length && out.length < 8; i++)
                    if (byName[mine[i].name]) out.push({ label: byName[mine[i].name], value: Math.round(Number(mine[i].value) * 100) / 100 });
                gameStats = out;
                console.log("[steam] stats for " + appid + ": " + mine.length + " kept by the game, " + out.length + " with a name");
            });
        });
    }
    // name: the game's name when it isn't one of yours (opened from a
    // friend's unlock).
    // A game card's Recent Achievements tiles (build 330): your newest
    // unlocks in one game, with their icons, newest first:
    // done([{ title, badge, when }]) (empty when there are none or a read
    // failed). The schema (names, icons) is the Progress page's cache when
    // it has it; nothing here touches that page's state.
    function loadRecent(appid, done) {
        if (!configured) { done([]); return; }
        var schema = _schema[appid] || null, mine = null, over = false;
        function finish() {
            if (over || schema === null || mine === null) return;
            over = true;
            var icon = {}, title = {};
            for (var i = 0; i < schema.length; i++) { icon[schema[i].name] = schema[i].icon || ""; title[schema[i].name] = schema[i].displayName || schema[i].name; }
            var list = [];
            for (var j = 0; j < mine.length; j++) {
                var m = mine[j];
                if (!m.achieved) continue;
                list.push({ title: title[m.apiname] || m.apiname, badge: icon[m.apiname] || "", when: (m.unlocktime || 0) * 1000 });
            }
            list.sort(function(a, b) { return b.when - a.when; });
            done(list.slice(0, 3));
        }
        resolveId(function(id) {
            if (id === "") { over = true; done([]); return; }
            if (schema === null) request("ISteamUserStats/GetSchemaForGame/v2/", "appid=" + appid + "&l=english", function(status, json) {
                var gs = (json && json.game) || {};
                schema = (gs.availableGameStats && gs.availableGameStats.achievements) || [];
                if (status === 200) { var s = _schema; s[appid] = schema; _schema = s; }
                finish();
            }, true);
            request("ISteamUserStats/GetPlayerAchievements/v1/", "steamid=" + id + "&appid=" + appid, function(status, json) {
                var ps = json && json.playerstats;
                mine = (ps && ps.success && ps.achievements) ? ps.achievements : [];
                finish();
            }, true);
        });
    }
    function loadGame(appid, name) {
        reload();
        gameAppId = appid; gameState = 1;
        cheevosData.pageKey = "steam:" + appid;
        loadAbout(appid);
        var cd = cheevosData, g = gameOf(appid);
        cd.currentGameID = 0;
        cd.filterMode = "all"; cd.typeFilter = "all"; cd.setFilter = "all"; cd.sortMode = "default"; cd.sortReverse = false;
        cd.subsetNames = []; cd.unofficialState = 0; cd.unofficialCount = 0;
        cd.statusText = "Loading…";
        cd.raGameCheevos.clear(); cd.filteredCheevos = [];
        var det = { "Source": "steam", "AppID": appid, "ID": "steam:" + appid,
                    "Title": g ? g.name : (name || ""), "ImageIcon": "", "ConsoleName": "Steam",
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
                if (failed !== "" && gameAppId === appid && cd.pageKey === "steam:" + appid) { gameState = 3; cd.statusText = failed; }
                return;
            }
            if (gameAppId !== appid || cd.pageKey !== "steam:" + appid) { console.log("[steam] dropped a late reply for app " + appid + " (the page shows " + cd.pageKey + ")"); return; }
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
                            "Points": 0, "TrueRatio": 0, "BadgeName": "", "Key": String(a.name || ""),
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
                logRaw(appid, "GetSchemaForGame", text);
                if (status !== 200 || !json) { failed = failText(status, json, text); finish(); return; }
                var gs = json.game || {};
                if (det.Title === "" && gs.gameName) det.Title = gs.gameName;
                schema = (gs.availableGameStats && gs.availableGameStats.achievements) || [];
                var s = _schema; s[appid] = schema; _schema = s;
                // The game's own stats' names, for the Stats tab (loadStats).
                var sn = _statNames; sn[appid] = (gs.availableGameStats && gs.availableGameStats.stats) || []; _statNames = sn;
                finish();
            }, true);
            request("ISteamUserStats/GetPlayerAchievements/v1/", "steamid=" + id + "&appid=" + appid + "&l=english", function(status, json, text) {
                logRaw(appid, "GetPlayerAchievements (l=english)", text);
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
