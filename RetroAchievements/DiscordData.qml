// XBSX-Experience – DiscordData.qml
// Posts to a Discord channel of yours through a webhook: plain HTTPS POSTs,
// no sign-in (Discord has no sign-in a Pegasus theme could use, and Rich
// Presence needs the Discord app on the same machine: docs/HUB_PLAN.md).
//
// Settings › Account › Discord: the webhook's URL (in your server: Edit
// channel › Integrations › Webhooks › New webhook › Copy webhook URL), two
// switches, both off until you turn them on, and Send a test message.
//
//   Post achievements   when the theme sees an achievement of yours it
//                       hasn't posted: on RetroAchievements from Social's
//                       feed, and on any source when you open the game's
//                       page. Only unlocks from after you turned this on.
//   Post what you play  when you launch a game from the theme.
//
// The theme isn't running while you play, so an unlock is posted when it
// next sees it, not the moment it happens.
//
// Never spam: one post every three seconds at most; a burst of unlocks goes
// out as one message (the first five named, the rest counted); nothing is
// posted twice (the last 400 posted are remembered in api.memory); Discord's
// own "slow down" (429, retry_after) is obeyed. Mentions are switched off
// (allowed_mentions), so a title with an @ in it pings nobody.
//
// The URL is a secret (anyone holding it can post to your channel): it is
// kept masked in Settings and never written to the log. Logged:
// "[discord] post -> <status>" and what was queued.

//
// Server widgets (build 254): apart from the webhook, and read-only. Settings
// › Account › Discord › Server widgets: up to five server IDs. Social's
// Discord view shows each server's public widget (its name, how many are
// online, its voice channels, who is online):
//   GET https://discord.com/api/guilds/<id>/widget.json
// No token, bot or sign-in; it answers only where the server's admin turned
// Server Widget on. One request per server when the view first shows, then
// at most every five minutes while it is shown (Discord keeps an answer that
// long), none while it is hidden; requests go out a second apart; the last
// good answer stays through a failed read; a 429 waits what Discord says and
// asks once more. Logged: "[discord] widget <n of N> -> <status>". What an
// answer means is discordwidget.js's (tested outside QML).

import QtQuick 2.15
import "discordwidget.js" as Widget

Item {
id: discord

    property string url: ""
    readonly property bool configured: /^https:\/\/(ptb\.|canary\.)?discord(app)?\.com\/api\/webhooks\/[0-9]+\/[A-Za-z0-9._-]+$/.test(url)
    readonly property bool postUnlocks: { var e = settingsEpoch; return configured && settingsStore.get("Discord: post achievements", "No") === "Yes"; }
    readonly property bool postPlaying: { var e = settingsEpoch; return configured && settingsStore.get("Discord: post what you play", "No") === "Yes"; }
    // testState: "" not run, "sending", "ok", "fail"; testText says what.
    property string testState: ""
    property string testText: ""

    Component.onCompleted: reload()
    function memGet(k, fallback) {
        if (!api.memory.has(k)) return fallback;
        var v = api.memory.get(k);
        if (typeof v === "string") { try { return JSON.parse(v); } catch (e) { return fallback; } }
        return v === undefined || v === null ? fallback : v;
    }
    function memSet(k, v) { api.memory.set(k, JSON.stringify(v)); }
    function reload() {
        url = String(api.memory.has("Discord webhook") ? api.memory.get("Discord webhook") : "").replace(/\s+/g, "").replace(/[?#].*$/, "");
        syncSince();
        reloadWidgets();
    }

    // ── Server widgets (read-only) ───────────────────────────────────────
    readonly property string widgetBase: "https://discord.com/api/guilds/"
    readonly property int widgetMs: 5 * 60 * 1000
    property var widgetIds: []
    // Per server id: { good: the last good answer or null, last: the latest
    // answer, at: when it was last asked (ms), loading }. widgetRev counts
    // changes (the object itself is changed in place).
    property var _w: ({})
    property int widgetRev: 0
    function widgetNote(text) { return Widget.idsNote(text); }
    function reloadWidgets() {
        var ids = Widget.parseIds(api.memory.has("Discord server widgets") ? api.memory.get("Discord server widgets") : "").ids;
        if (ids.join(",") === widgetIds.join(",")) return;
        var keep = {};
        for (var i = 0; i < ids.length; i++) if (_w[ids[i]]) keep[ids[i]] = _w[ids[i]];
        _w = keep; _wq = []; widgetIds = ids; widgetRev++;
    }
    // The list's rows: every server's header, then its line or its voice
    // channels and people.
    readonly property var widgetRows: {
        var r = widgetRev, out = [];
        for (var i = 0; i < widgetIds.length; i++) {
            var e = _w[widgetIds[i]] || {};
            out = out.concat(Widget.rowsFor(widgetIds[i], e.good || null, e.last || null, e.loading === true));
        }
        return out;
    }
    // Ask for what is due: a server never asked, or last asked five minutes
    // ago or more. again (X): one whose last read failed is asked now too.
    property var _wq: []                   // ids waiting their turn
    property bool _wBusy: false
    Timer { id: widgetGap; interval: 1000; onTriggered: discord._widgetNext() }
    Timer { id: widgetWait; property string id: ""; onTriggered: discord._widgetGet(id, true) }
    function loadWidgets(again) {
        var now = Date.now(), q = _wq.slice(), changed = false;
        for (var i = 0; i < widgetIds.length; i++) {
            var id = widgetIds[i], e = _w[id] || { good: null, last: null, at: 0, loading: false };
            _w[id] = e;
            var failed = e.last && e.last.state !== "ok";
            if (e.loading || q.indexOf(id) >= 0) continue;
            if (e.at > 0 && now - e.at < widgetMs && !(again && failed)) continue;
            e.loading = true; q.push(id); changed = true;
        }
        _wq = q;
        if (changed) widgetRev++;
        if (!_wBusy && !widgetGap.running && !widgetWait.running) _widgetNext();
    }
    function _widgetNext() {
        if (_wBusy || _wq.length === 0) return;
        var q = _wq.slice(), id = q.shift(); _wq = q;
        if (widgetIds.indexOf(id) < 0) { _widgetNext(); return; }
        _widgetGet(id, false);
    }
    function _widgetGet(id, second) {
        var e = _w[id];
        if (!e || widgetIds.indexOf(id) < 0) { _wBusy = false; _widgetNext(); return; }
        _wBusy = true; e.at = Date.now();
        var xhr = new XMLHttpRequest();
        xhr.open("GET", widgetBase + id + "/widget.json", true);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            console.log("[discord] widget " + (widgetIds.indexOf(id) + 1) + " of " + widgetIds.length + " -> " + xhr.status);
            var r = Widget.parseWidget(xhr.status, xhr.responseText || "");
            // Slow down: wait what Discord says, and ask this one once more.
            if (r.state === "limited" && !second) { widgetWait.id = id; widgetWait.interval = Math.ceil(r.retryAfter * 1000) + 200; widgetWait.restart(); return; }
            e.last = r; e.loading = false;
            if (r.state === "ok") e.good = r;
            else if (r.state === "off" || r.state === "unknown") e.good = null;       // (Discord's own answer, not a failed read)
            _wBusy = false; widgetRev++;
            if (_wq.length > 0) widgetGap.restart();
        };
        xhr.send();
    }
    // Unlocks count from when "Post achievements" was turned on (kept, so
    // a restart doesn't move it).
    property real since: Date.now()
    function syncSince() {
        if (postUnlocks) { if (!api.memory.has("Discord: since")) api.memory.set("Discord: since", String(Date.now())); since = Number(api.memory.get("Discord: since")) || Date.now(); }
        else { if (api.memory.has("Discord: since")) api.memory.unset("Discord: since"); since = Date.now(); }
    }
    onPostUnlocksChanged: syncSince()

    // ── Sending ──────────────────────────────────────────────────────────
    property var _queue: []                // [{ text, done }]
    property bool _busy: false
    Timer { id: gap; interval: 3000; onTriggered: discord._next() }
    function plain(s) { return String(s || "").replace(/[`*_~|>]/g, "").replace(/@/g, "@​").replace(/\s+/g, " ").trim(); }
    function send(text, done) {
        if (!configured) { if (done) done(false, "No webhook URL yet."); return; }
        var q = _queue; q.push({ text: String(text).slice(0, 1800), done: done }); _queue = q;
        if (!_busy) _next();
    }
    function _next() {
        if (_queue.length === 0) { _busy = false; return; }
        _busy = true;
        var q = _queue, job = q.shift(); _queue = q;
        var xhr = new XMLHttpRequest();
        xhr.open("POST", url, true);
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            var s = xhr.status, j = null;
            try { j = JSON.parse(xhr.responseText || ""); } catch (e) { j = null; }
            console.log("[discord] post -> " + s);
            if (s === 429) {
                // Told to slow down: wait as long as it says, then send this one again.
                var wait = Math.min(60, Math.max(1, Math.ceil(Number(j && j.retry_after) || 5)));
                var qq = _queue; qq.unshift(job); _queue = qq;
                gap.interval = wait * 1000; gap.restart();
                return;
            }
            var ok = s >= 200 && s < 300;
            if (job.done) job.done(ok, ok ? "" : s === 0 ? "No answer from Discord (no connection?)"
                                         : s === 404 || s === 401 ? "Discord doesn't know this webhook (deleted, or the URL is incomplete)."
                                         : "Discord answered " + s + (j && j.message ? ": " + j.message : ""));
            gap.interval = 3000; gap.restart();
        };
        xhr.send(JSON.stringify({ username: "XBSX|Experience", content: job.text, allowed_mentions: { parse: [] } }));
    }
    function sendTest() {
        reload();
        if (!configured) { testState = "fail"; testText = url === "" ? "Paste the webhook URL first." : "That doesn't look like a webhook URL (https://discord.com/api/webhooks/<id>/<token>)."; return; }
        testState = "sending"; testText = "Sending…";
        send("Test message from XBSX|Experience: the webhook works.", function(ok, why) { testState = ok ? "ok" : "fail"; testText = ok ? "Sent: look in your channel" : why; });
    }

    // ── Achievements ─────────────────────────────────────────────────────
    // Collected for a moment (a game's page gives them all at once), then
    // sent as one message.
    property var _pending: []              // [{ key, who, title, game, worth, ms }]
    Timer { id: collect; interval: 1500; onTriggered: discord._flush() }
    function sentKeys() { return memGet("Discord: sent", []) || []; }
    function noteUnlock(source, id, who, title, game, worth, ms) {
        if (!postUnlocks || !ms || ms <= since || !title) return;
        var key = source + ":" + id;
        if (sentKeys().indexOf(key) >= 0) return;
        for (var i = 0; i < _pending.length; i++) if (_pending[i].key === key) return;
        var p = _pending; p.push({ key: key, who: who, title: title, game: game, worth: worth, ms: ms }); _pending = p;
        collect.restart();
    }
    function _flush() {
        var p = _pending.slice(0).sort(function(a, b) { return a.ms - b.ms; });
        _pending = [];
        if (p.length === 0 || !postUnlocks) return;
        var lines = [];
        for (var i = 0; i < p.length && i < 5; i++)
            lines.push("🏆 **" + plain(p[i].who || "Someone") + "** unlocked **" + plain(p[i].title) + "**" + (p[i].game ? " in " + plain(p[i].game) : "") + (p[i].worth ? " (" + plain(p[i].worth) + ")" : ""));
        if (p.length > 5) lines.push("…and " + (p.length - 5) + " more.");
        // Remembered before sending: a failed post isn't tried again later (never twice).
        var sent = sentKeys();
        for (var k = 0; k < p.length; k++) sent.push(p[k].key);
        memSet("Discord: sent", sent.slice(-400));
        console.log("[discord] queued " + p.length + " achievement" + (p.length === 1 ? "" : "s") + " in one message");
        send(lines.join("\n"));
    }
    // RetroAchievements: your unlocks in Social's feed.
    Connections {
        target: cheevosData
        onFeedChanged: {
            if (!discord.postUnlocks) return;
            var f = cheevosData.feed, me = String(cheevosData.raUserName).toLowerCase();
            for (var i = 0; i < f.length; i++)
                if (String(f[i].user).toLowerCase() === me)
                    discord.noteUnlock("ra", f[i].gameId + "/" + f[i].title, f[i].user, f[i].title, f[i].game, f[i].points + (f[i].points === 1 ? " point" : " points"), f[i].ms);
        }
        // Any source: the open game's list, once it has loaded.
        onFilteredCheevosChanged: discord.scan.restart()
    }
    property Timer scan: Timer {
        interval: 800
        onTriggered: {
            if (!discord.postUnlocks) return;
            var d = cheevosData.currentGameDetails, m = cheevosData.raGameCheevos;
            if (!d || !d.Loaded) return;
            var src = d.Source === "steam" ? "steam" : d.Source === "xbox" ? "xbox" : "ra";
            var who = src === "steam" ? steamData.persona : src === "xbox" ? xboxData.gamertag : cheevosData.raUserName;
            var gid = src === "steam" ? d.AppID : src === "xbox" ? d.TitleID : cheevosData.currentGameID;
            for (var i = 0; i < m.count; i++) {
                var a = m.get(i);
                if (!(a.DateEarned > discord.since)) continue;
                discord.noteUnlock(src, gid + "/" + a.Title, who, a.Title, d.Title, src === "xbox" ? (a.Points > 0 ? a.Points + " G" : "") : src === "ra" ? (a.Points > 0 ? a.Points + (a.Points === 1 ? " point" : " points") : "") : "", a.DateEarned);
            }
        }
    }

    // ── What you play ────────────────────────────────────────────────────
    property string _lastPlayed: ""
    property real _lastPlayedAt: 0
    function nowPlaying(game) {
        if (!postPlaying || !game || !game.title) return;
        // (the same game again within ten minutes: a relaunch, not news)
        if (game.title === _lastPlayed && Date.now() - _lastPlayedAt < 10 * 60 * 1000) return;
        _lastPlayed = game.title; _lastPlayedAt = Date.now();
        var who = xboxData.gamertag || steamData.persona || cheevosData.raUserName || "";
        var sys = game.collections && game.collections.count > 0 ? game.collections.get(0).name : "";
        console.log("[discord] queued: now playing");
        send("🎮 " + (who !== "" ? "**" + plain(who) + "** started playing " : "Now playing ") + "**" + plain(game.title) + "**" + (sys !== "" ? " (" + plain(sys) + ")" : ""));
    }
}
