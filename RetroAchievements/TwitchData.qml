// XBSX-Experience – TwitchData.qml
// Twitch, for a game's Watch tab and Social: who you follow that's live, and
// who's streaming a game. Plain XMLHttpRequest and api.memory, so it works
// on stock Pegasus.
//
// Settings › Account › Twitch: your own app's Client ID (dev.twitch.tv ›
// Applications › Register: any name, OAuth Redirect URL http://localhost,
// Client Type Public) and Sign in.
//
// Sign-in is Twitch's Device Code Grant (no browser on the device, no
// secret for a public client):
//   POST id.twitch.tv/oauth2/device   client_id, scopes
//        -> device_code, user_code, verification_uri, expires_in, interval
//   POST id.twitch.tv/oauth2/token    client_id, scopes, device_code,
//        grant_type=urn:ietf:params:oauth:grant-type:device_code
//        -> 400 "authorization_pending" until you enter the code at
//           twitch.tv/activate, then access_token (about 4 hours) and a
//           single-use refresh_token
// The access token is refreshed when it's about to run out or a call
// answers 401. Kept in api.memory ("Twitch: auth"); Sign out forgets it.
//
// Data (Helix, with Client-Id and Authorization: Bearer):
//   users                              your id and name (once, at sign-in)
//   streams/followed?user_id=<you>     followed channels that are live
//                                      (scope user:read:follows), at most
//                                      every two minutes
//   games?name=<title>                 a game's id by its exact name, kept
//   streams?game_id=<id>&first=12      who's streaming it, kept five minutes
// Logged as "[twitch] <call> -> <status>"; tokens and codes never appear.

import QtQuick 2.15

Item {
id: twitch

    readonly property string idBase: "https://id.twitch.tv/oauth2/"
    readonly property string apiBase: "https://api.twitch.tv/helix/"
    readonly property string scopes: "user:read:follows"

    property string clientId: ""
    readonly property bool configured: clientId !== ""
    // { access, refresh, exp (ms), userId, login, name, client }
    property var auth: ({})
    readonly property bool signedIn: configured && !!auth.access && !!auth.userId

    Component.onCompleted: reload()
    function memGet(k, fallback) {
        if (!api.memory.has(k)) return fallback;
        var v = api.memory.get(k);
        if (typeof v === "string") { try { return JSON.parse(v); } catch (e) { return fallback; } }
        return v === undefined || v === null ? fallback : v;
    }
    function memSet(k, v) { api.memory.set(k, JSON.stringify(v)); }
    function reload() {
        var c = String(api.memory.has("Twitch client ID") ? api.memory.get("Twitch client ID") : "").replace(/[^0-9A-Za-z]/g, "");
        var a = memGet("Twitch: auth", {}) || {};
        if (a.client && a.client !== c) a = {};             // another app's token
        if (c !== clientId) { followed = []; followedState = 0; followedAt = 0; }
        clientId = c; auth = a;
    }
    function saveAuth() { memSet("Twitch: auth", auth); }

    // ── Requests ─────────────────────────────────────────────────────────
    function form(o) { var p = []; for (var k in o) p.push(encodeURIComponent(k) + "=" + encodeURIComponent(o[k])); return p.join("&"); }
    function post(path, fields, done) {
        var xhr = new XMLHttpRequest();
        xhr.open("POST", idBase + path, true);
        xhr.setRequestHeader("Content-Type", "application/x-www-form-urlencoded");
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            var j = null; try { j = JSON.parse(xhr.responseText || ""); } catch (e) { j = null; }
            done(xhr.status, j);
        };
        xhr.send(form(fields));
    }
    function why(status, j) {
        if (status === 0) return "No answer from Twitch (no connection?)";
        var m = j && (j.message || j.error) ? String(j.message || j.error) : "";
        return "Twitch answered " + status + (m !== "" ? ": " + m : "");
    }
    // A Helix GET; a 401 refreshes the token once and asks again.
    function get(path, done, retried) {
        function send() {
            var xhr = new XMLHttpRequest();
            xhr.open("GET", apiBase + path, true);
            xhr.setRequestHeader("Client-Id", clientId);
            xhr.setRequestHeader("Authorization", "Bearer " + auth.access);
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== XMLHttpRequest.DONE) return;
                var j = null; try { j = JSON.parse(xhr.responseText || ""); } catch (e) { j = null; }
                console.log("[twitch] " + path.replace(/user_id=[0-9]+/, "user_id=<you>") + " -> " + xhr.status);
                if (xhr.status === 401 && !retried) { auth.exp = 0; refresh(function(ok) { if (ok) get(path, done, true); else done(401, j); }); return; }
                done(xhr.status, j);
            };
            xhr.send();
        }
        if (!signedIn && !auth.access) { done(-1, null); return; }
        if (auth.exp && Date.now() > auth.exp - 60000) refresh(function(ok) { if (ok) send(); else done(401, null); });
        else send();
    }
    function refresh(cb) {
        if (!auth.refresh) { cb(false); return; }
        post("token", { client_id: clientId, grant_type: "refresh_token", refresh_token: auth.refresh }, function(s, j) {
            console.log("[twitch] token refresh -> " + s);
            if (s === 200 && j && j.access_token) {
                var a = auth; a.access = j.access_token; a.refresh = j.refresh_token || a.refresh; a.exp = Date.now() + (j.expires_in || 3600) * 1000;
                auth = a; saveAuth(); cb(true);
            } else {
                // The refresh token is single-use and lapses after 30 days unused: sign in again.
                if (s === 400 || s === 401) { var b = auth; b.access = ""; b.refresh = ""; auth = b; saveAuth(); signState = "fail"; signText = "Your Twitch sign-in has lapsed: sign in again."; }
                cb(false);
            }
        });
    }

    // ── Sign in (device code) ────────────────────────────────────────────
    // signState: "" idle, "starting", "code" (showing the code, polling),
    // "ok", "fail"; signText says what.
    property string signState: ""
    property string signText: ""
    property string userCode: ""
    property string verifyUrl: ""
    property var _dev: ({})
    Timer { id: poll; repeat: true; onTriggered: twitch._poll() }
    function startSignIn() {
        reload();
        if (!configured) { signState = "fail"; signText = "Enter your Twitch app's Client ID first."; return; }
        poll.stop();
        signState = "starting"; signText = "Asking Twitch for a code…"; userCode = ""; verifyUrl = "";
        post("device", { client_id: clientId, scopes: scopes }, function(s, j) {
            console.log("[twitch] device code -> " + s);
            if (s !== 200 || !j || !j.device_code) { signState = "fail"; signText = why(s, j) + (s === 400 ? ". Check the Client ID, and that the app's Client Type is Public." : ""); return; }
            _dev = { code: j.device_code, until: Date.now() + (j.expires_in || 1800) * 1000 };
            userCode = String(j.user_code || "");
            verifyUrl = String(j.verification_uri || "https://www.twitch.tv/activate").replace(/[?&](public=true&)?device-code=.*$/, "").replace(/^https?:\/\/(www\.)?/, "");
            signState = "code"; signText = "Enter the code " + userCode + " at " + verifyUrl;
            poll.interval = Math.max(3, j.interval || 5) * 1000; poll.start();
        });
    }
    function _poll() {
        if (signState !== "code") { poll.stop(); return; }
        if (Date.now() > _dev.until) { poll.stop(); signState = "fail"; signText = "The code ran out. Choose Sign in again for a new one."; return; }
        post("token", { client_id: clientId, scopes: scopes, device_code: _dev.code, grant_type: "urn:ietf:params:oauth:grant-type:device_code" }, function(s, j) {
            if (signState !== "code") return;
            if (s === 200 && j && j.access_token) {
                poll.stop();
                auth = { access: j.access_token, refresh: j.refresh_token || "", exp: Date.now() + (j.expires_in || 3600) * 1000, client: clientId };
                console.log("[twitch] signed in; asking who you are");
                get("users", function(s2, j2) {
                    var u = j2 && j2.data && j2.data[0];
                    if (s2 !== 200 || !u) { signState = "fail"; signText = why(s2, j2); return; }
                    var a = auth; a.userId = String(u.id); a.login = String(u.login || ""); a.name = String(u.display_name || u.login || "");
                    auth = a; saveAuth();
                    signState = "ok"; signText = "Signed in as " + a.name;
                    loadFollowed(true);
                });
                return;
            }
            var m = j && j.message ? String(j.message) : "";
            if (s === 400 && (m.indexOf("pending") >= 0 || m === "")) return;        // not entered yet
            if (s === 400 && m.indexOf("slow") >= 0) { poll.interval += 2000; return; }
            poll.stop(); signState = "fail"; signText = why(s, j);
        });
    }
    function cancelSignIn() { poll.stop(); if (signState === "code" || signState === "starting") { signState = ""; signText = ""; } userCode = ""; }
    function signOut() {
        poll.stop();
        auth = {}; if (api.memory.has("Twitch: auth")) api.memory.unset("Twitch: auth");
        signState = ""; signText = ""; userCode = "";
        followed = []; followedState = 0; followedAt = 0; _streams = ({}); streamsRev++;
    }

    // ── Streams ──────────────────────────────────────────────────────────
    // A stream: { login, name, title, game, gameId, viewers, thumb, url }
    function stream(s) {
        return { login: String(s.user_login || ""), name: String(s.user_name || s.user_login || ""), title: String(s.title || ""),
                 game: String(s.game_name || ""), gameId: String(s.game_id || ""), viewers: parseInt(s.viewer_count) || 0,
                 thumb: String(s.thumbnail_url || "").replace("{width}", "640").replace("{height}", "360"),
                 url: "https://www.twitch.tv/" + String(s.user_login || "") };
    }
    property var followed: []
    property int followedState: 0          // 0 not asked, 1 loading, 2 loaded, 3 failed
    property real followedAt: 0
    function loadFollowed(force) {
        if (!signedIn || followedState === 1) return;
        if (followedState === 2 && Date.now() - followedAt < (force ? 20 * 1000 : 2 * 60 * 1000)) return;
        followedState = 1;
        get("streams/followed?user_id=" + auth.userId + "&first=50", function(s, j) {
            if (s !== 200 || !j || !j.data) { followedState = 3; return; }
            followed = j.data.map(stream).sort(function(a, b) { return b.viewers - a.viewers; });
            followedState = 2; followedAt = Date.now();
            console.log("[twitch] followed and live: " + followed.length);
        });
    }
    // Who's streaming a game, by its exact name (Twitch's own spelling):
    // a title Twitch doesn't know has no streams here.
    property var _streams: ({})            // name -> { at, list }
    property int streamsRev: 0
    function streamsFor(title) { var r = streamsRev, c = _streams[String(title || "").toLowerCase()]; return c ? c.list : []; }
    function loadGameStreams(title) {
        var name = String(title || "").replace(/\s*\([^)]*\)\s*$/, "").trim(), key = String(title || "").toLowerCase();
        if (!signedIn || name === "") return;
        var c = _streams[key];
        if (c && (c.busy || Date.now() - c.at < 5 * 60 * 1000)) return;
        function put(list, busy) { var m = _streams; m[key] = { at: Date.now(), list: list, busy: busy === true }; _streams = m; streamsRev++; }
        put(c ? c.list : [], true);
        var ids = memGet("Twitch: game ids", {}) || {};
        function streamsOf(id) {
            if (!id) { put([]); return; }
            get("streams?game_id=" + id + "&first=12", function(s, j) { put(s === 200 && j && j.data ? j.data.map(stream) : []); });
        }
        if (ids[key] !== undefined) { streamsOf(ids[key]); return; }
        get("games?name=" + encodeURIComponent(name), function(s, j) {
            if (s !== 200 || !j || !j.data) { put([]); return; }
            var id = j.data.length > 0 ? String(j.data[0].id) : "";
            var m = memGet("Twitch: game ids", {}) || {}; m[key] = id;
            var keys = Object.keys(m); if (keys.length > 300) delete m[keys[0]];
            memSet("Twitch: game ids", m);
            console.log("[twitch] game \"" + name + "\": " + (id !== "" ? "id " + id : "not a Twitch category"));
            streamsOf(id);
        });
    }
}
