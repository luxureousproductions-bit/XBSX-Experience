.pragma library
// XBSX-Experience – discordwidget.js
// A Discord server's public widget, read (Social's Discord view): the
// setting's server IDs, and what one answer of
//   GET https://discord.com/api/guilds/<id>/widget.json
// says. Kept apart from QML so it can be tested
// (tools/harness/test_discordwidget.js).
//
// The widget needs no token. It answers only when the server's admin has
// turned Server Widget on, and lists who is online (100 at most, their ids
// made up per answer) and the voice channels.

var MAX_SERVERS = 5;

// "123, 456 ,abc" -> { ids: ["123", "456"], bad: ["abc"], extra: [] }.
// Digits only; an entry twice counts once; past five, the rest are extra.
function parseIds(text) {
    var out = { ids: [], bad: [], extra: [] }, parts = String(text === undefined || text === null ? "" : text).split(",");
    for (var i = 0; i < parts.length; i++) {
        var p = parts[i].trim();
        if (p === "") continue;
        if (!/^[0-9]+$/.test(p)) { if (out.bad.indexOf(p) < 0) out.bad.push(p); continue; }
        if (out.ids.indexOf(p) >= 0) continue;
        if (out.ids.length >= MAX_SERVERS) { out.extra.push(p); continue; }
        out.ids.push(p);
    }
    return out;
}
// The line under the setting: what is set, and what was left out.
function idsNote(text) {
    var r = parseIds(text), s = "";
    if (String(text || "").trim() === "") return "Up to 5 server IDs, comma separated. The server's admin must turn on Server Widget.";
    s = r.ids.length === 0 ? "No server ID here" : r.ids.length === 1 ? "1 server" : r.ids.length + " servers";
    if (r.bad.length > 0) s += "  ·  ignored (not a server ID): " + r.bad.join(", ");
    if (r.extra.length > 0) s += "  ·  ignored (5 at most): " + r.extra.join(", ");
    return s;
}

// 13755 -> "13,755". (By hand: QML's engine put two commas in with the usual
// look-ahead pattern, where Node put one.)
function fmt(n) {
    var d = String(Math.max(0, Math.round(Number(n) || 0))), out = "";
    for (var i = 0; i < d.length; i++) { if (i > 0 && (d.length - i) % 3 === 0) out += ","; out += d.charAt(i); }
    return out;
}

// One answer. state: "ok" | "off" (403, code 50004: the widget is turned
// off) | "unknown" (404, code 10004: no such server) | "limited" (429:
// retryAfter seconds) | "error" (anything else, a body that isn't the
// widget's included).
//   ok: name, invite ("" when there is none), count (presence_count),
//       members [{ name, avatar, status, game, channelId }], capped (fewer
//       listed than are online), channels by position [{ id, name, members:
//       the names whose channel_id is this channel's }]
function parseWidget(status, body) {
    var j = null;
    try { j = typeof body === "string" ? JSON.parse(body) : body; } catch (e) { j = null; }
    var obj = j !== null && typeof j === "object" && j.length === undefined;
    var code = obj ? parseInt(j.code) || 0 : 0;
    if (status === 429) {
        var ra = obj ? Number(j.retry_after) : NaN;
        return { state: "limited", retryAfter: isNaN(ra) || ra <= 0 ? 5 : Math.min(60, ra) };
    }
    if (status === 403 && code === 50004) return { state: "off" };
    if (status === 404 && code === 10004) return { state: "unknown" };
    if (status !== 200 || !obj || typeof j.name !== "string") return { state: "error", status: status };
    var ml = j.members && j.members.length !== undefined ? j.members : [], members = [], i;
    for (i = 0; i < ml.length && members.length < 100; i++) {
        var m = ml[i];
        if (!m || typeof m !== "object") continue;
        members.push({ name: String(m.username || ""), avatar: String(m.avatar_url || ""), status: String(m.status || "online"),
                       game: m.game && typeof m.game === "object" && m.game.name ? String(m.game.name) : "",
                       channelId: m.channel_id !== undefined && m.channel_id !== null ? String(m.channel_id) : "" });
    }
    var cl = j.channels && j.channels.length !== undefined ? j.channels.slice(0) : [], channels = [];
    cl = cl.filter(function(c) { return c && typeof c === "object" && c.id !== undefined; });
    cl.sort(function(a, b) { return (Number(a.position) || 0) - (Number(b.position) || 0); });
    for (i = 0; i < cl.length; i++) {
        var id = String(cl[i].id), inIt = [];
        // (only a member whose channel_id says so: never guessed)
        for (var k = 0; k < members.length; k++) if (members[k].channelId !== "" && members[k].channelId === id) inIt.push(members[k].name);
        channels.push({ id: id, name: String(cl[i].name || ""), members: inIt });
    }
    var pc = Number(j.presence_count), count = isNaN(pc) || pc < 0 ? members.length : Math.max(pc, members.length);
    return { state: "ok", name: j.name, invite: typeof j.instant_invite === "string" ? j.instant_invite : "",
             count: count, members: members, capped: members.length < count, channels: channels };
}
// The one line a server shows in place of its people ("" when it has some).
function stateLine(w, loading) {
    if (!w) return loading ? "Loading…" : "";
    if (w.state === "off") return "This server's widget is off.";
    if (w.state === "unknown") return "Discord doesn't know this server ID.";
    if (w.state === "ok") return w.members.length === 0 && w.count === 0 ? "Nobody is online right now." : "";
    return "Discord didn't answer: X tries again";
}
function onlineText(w) { return fmt(w.count) + " online"; }
function cappedText(w) { return w.capped && w.members.length > 0 ? "Showing " + fmt(w.members.length) + " of " + fmt(w.count) + " online" : ""; }

// A server's rows for the list: its header, then one line or its voice
// channels and people. good: the last good answer (kept through a failed
// read); last: the latest answer; loading: a read is under way.
function rowsFor(id, good, last, loading) {
    var out = [], w = good || null, i;
    out.push({ kind: "head", id: id, title: w ? w.name : "Server " + id, sub: w ? onlineText(w) : "", url: w ? w.invite : "" });
    if (!w) { out.push({ kind: "note", title: stateLine(last, loading || !last) }); return out; }
    for (i = 0; i < w.channels.length; i++) out.push({ kind: "chan", title: w.channels[i].name, sub: w.channels[i].members.join(", ") });
    if (stateLine(w, false) !== "") out.push({ kind: "note", title: stateLine(w, false) });
    if (cappedText(w) !== "") out.push({ kind: "note", title: cappedText(w) });
    for (i = 0; i < w.members.length; i++)
        out.push({ kind: "mem", title: w.members[i].name, sub: w.members[i].game !== "" ? "Playing " + w.members[i].game : "", avatar: w.members[i].avatar, status: w.members[i].status });
    return out;
}
