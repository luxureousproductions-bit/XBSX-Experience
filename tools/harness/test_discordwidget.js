// node tools/harness/test_discordwidget.js
// A Discord server widget's answer and the server-ID setting
// (RetroAchievements/discordwidget.js), outside QML.
const fs = require("fs"), path = require("path"), vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../RetroAchievements/discordwidget.js"), "utf8").replace(/^\.pragma library\s*$/m, "");
const W = {}; vm.createContext(W); vm.runInContext(src, W);
let bad = 0, n = 0;
function eq(what, got, want) { n++; got = JSON.stringify(got); want = JSON.stringify(want); if (got !== want) { bad++; console.log("FAIL " + what + ": got " + got + ", want " + want); } }
function member(i, extra) { return Object.assign({ id: String(i), username: "user" + i, discriminator: "0000", avatar: null, status: "online", avatar_url: "https://cdn.discordapp.com/widget-avatars/a" + i }, extra || {}); }

// ── A normal answer ──
const normal = { id: "111", name: "Retro Corner", instant_invite: "https://discord.com/invite/abc",
    channels: [{ id: "20", name: "Lounge", position: 2 }, { id: "10", name: "Game night", position: 1 }],
    members: [member(0, { game: { name: "Halo Infinite" } }), member(1, { status: "idle" }), member(2, { status: "dnd", channel_id: "10" })], presence_count: 3 };
let r = W.parseWidget(200, JSON.stringify(normal));
eq("normal: state", r.state, "ok");
eq("normal: name", r.name, "Retro Corner");
eq("normal: invite", r.invite, "https://discord.com/invite/abc");
eq("normal: count", r.count, 3);
eq("normal: not capped", r.capped, false);
eq("normal: members", r.members.map(m => m.name), ["user0", "user1", "user2"]);
eq("normal: statuses", r.members.map(m => m.status), ["online", "idle", "dnd"]);
eq("normal: avatar", r.members[0].avatar, "https://cdn.discordapp.com/widget-avatars/a0");
// game or not
eq("game", r.members[0].game, "Halo Infinite");
eq("no game", r.members[1].game, "");
// channels by position; a member only under the channel their channel_id names
eq("channels by position", r.channels.map(c => c.name), ["Game night", "Lounge"]);
eq("channel_id match", r.channels[0].members, ["user2"]);
eq("channel_id no match", r.channels[1].members, []);
eq("online text", W.onlineText(r), "3 online");
eq("capped text (not capped)", W.cappedText(r), "");
eq("state line (people)", W.stateLine(r, false), "");
let rows = W.rowsFor("111", r, r, false);
eq("rows: kinds", rows.map(x => x.kind), ["head", "chan", "chan", "mem", "mem", "mem"]);
eq("rows: header", [rows[0].title, rows[0].sub, rows[0].url], ["Retro Corner", "3 online", "https://discord.com/invite/abc"]);
eq("rows: channel with someone", [rows[1].title, rows[1].sub], ["Game night", "user2"]);
eq("rows: channel alone", [rows[2].title, rows[2].sub], ["Lounge", ""]);
eq("rows: member with a game", [rows[3].title, rows[3].sub], ["user0", "Playing Halo Infinite"]);
eq("rows: member without", [rows[4].title, rows[4].sub], ["user1", ""]);

// ── Capped: 100 listed of 13,755 (as a live answer: ids "0", "1", ..., no channel_id) ──
const big = { id: "222", name: "Huge", instant_invite: null, channels: [{ id: "30", name: "Voice", position: 0 }], members: [], presence_count: 13755 };
for (let i = 0; i < 100; i++) big.members.push(member(i));
r = W.parseWidget(200, JSON.stringify(big));
eq("capped: count from presence_count", r.count, 13755);
eq("capped: listed", r.members.length, 100);
eq("capped", r.capped, true);
eq("capped text", W.cappedText(r), "Showing 100 of 13,755 online");
eq("capped: online text", W.onlineText(r), "13,755 online");
eq("null invite", r.invite, "");
eq("capped: nobody guessed into a channel", r.channels[0].members, []);
rows = W.rowsFor("222", r, r, false);
eq("capped rows: start", rows.slice(0, 4).map(x => x.kind), ["head", "chan", "note", "mem"]);
eq("capped rows: the line", rows[2].title, "Showing 100 of 13,755 online");
eq("capped rows: no link", rows[0].url, "");
eq("capped rows: count", rows.length, 103);
// more than 100 sent: 100 kept
big.members.push(member(100)); big.members.push(member(101));
eq("over 100 listed", W.parseWidget(200, JSON.stringify(big)).members.length, 100);

// ── No channels, nobody online ──
r = W.parseWidget(200, JSON.stringify({ id: "333", name: "Quiet", instant_invite: null, channels: [], members: [], presence_count: 0 }));
eq("no channels", r.channels, []);
eq("nobody line", W.stateLine(r, false), "Nobody is online right now.");
eq("nobody rows", W.rowsFor("333", r, r, false).map(x => x.kind + ":" + x.title), ["head:Quiet", "note:Nobody is online right now."]);
// channels and members missing altogether
r = W.parseWidget(200, JSON.stringify({ id: "334", name: "Bare" }));
eq("bare: ok", [r.state, r.count, r.members.length, r.channels.length], ["ok", 0, 0, 0]);
// presence_count missing: what is listed
r = W.parseWidget(200, JSON.stringify({ id: "335", name: "NoCount", members: [member(0), member(1)] }));
eq("no presence_count", [r.count, r.capped], [2, false]);

// ── 403 (50004), 404 (10004), 429, other, bad JSON ──
eq("403 widget off", W.parseWidget(403, '{"message": "Widget Disabled", "code": 50004}').state, "off");
eq("403 line", W.stateLine({ state: "off" }, false), "This server's widget is off.");
eq("404 unknown", W.parseWidget(404, '{"message": "Unknown Guild", "code": 10004}').state, "unknown");
eq("404 line", W.stateLine({ state: "unknown" }, false), "Discord doesn't know this server ID.");
eq("403 with another code", W.parseWidget(403, '{"message": "Missing Access", "code": 50001}').state, "error");
eq("404 with another code", W.parseWidget(404, '{"message": "404: Not Found", "code": 0}').state, "error");
r = W.parseWidget(429, '{"message": "You are being rate limited.", "retry_after": 1.5, "global": false}');
eq("429", [r.state, r.retryAfter], ["limited", 1.5]);
eq("429 with no body", W.parseWidget(429, "").retryAfter, 5);
eq("429 with a long wait", W.parseWidget(429, '{"retry_after": 900}').retryAfter, 60);
eq("500", W.parseWidget(500, "oops").state, "error");
eq("no answer", W.parseWidget(0, "").state, "error");
eq("bad JSON", W.parseWidget(200, "<html>not json").state, "error");
eq("JSON, not the widget", W.parseWidget(200, "[1,2,3]").state, "error");
eq("JSON null", W.parseWidget(200, "null").state, "error");
eq("error line", W.stateLine({ state: "error" }, false), "Discord didn't answer: X tries again");
eq("loading line", W.stateLine(null, true), "Loading…");
eq("rows while loading", W.rowsFor("999", null, null, true).map(x => x.kind + ":" + x.title), ["head:Server 999", "note:Loading…"]);
eq("rows, widget off", W.rowsFor("999", null, { state: "off" }, false).map(x => x.title), ["Server 999", "This server's widget is off."]);
// the last good answer stays through a failed read
const good = W.parseWidget(200, JSON.stringify(normal));
eq("kept through a failed read", W.rowsFor("111", good, { state: "error" }, false).length, 6);

eq("fmt", [0, 7, 999, 1000, 13755, 100000, 1234567].map(W.fmt), ["0", "7", "999", "1,000", "13,755", "100,000", "1,234,567"]);
// ── The setting ──
eq("ids", W.parseIds("123, 456").ids, ["123", "456"]);
eq("ids trimmed", W.parseIds("  123 ,\t456\n").ids, ["123", "456"]);
eq("bad entries named", W.parseIds("123, abc, 45x6, 789"), { ids: ["123", "789"], bad: ["abc", "45x6"], extra: [] });
eq("empty entries skipped", W.parseIds("123,,  ,456,").ids, ["123", "456"]);
eq("twice counts once", W.parseIds("123,123,456").ids, ["123", "456"]);
eq("five at most", W.parseIds("1,2,3,4,5,6,7"), { ids: ["1", "2", "3", "4", "5"], bad: [], extra: ["6", "7"] });
eq("nothing", W.parseIds(""), { ids: [], bad: [], extra: [] });
eq("undefined", W.parseIds(undefined).ids, []);
eq("a link is not an ID", W.parseIds("https://discord.gg/abc").bad, ["https://discord.gg/abc"]);
eq("note, empty", W.idsNote(""), "Up to 5 server IDs, comma separated. The server's admin must turn on Server Widget.");
eq("note, two", W.idsNote("123,456"), "2 servers");
eq("note, bad", W.idsNote("123, abc"), "1 server  ·  ignored (not a server ID): abc");
eq("note, too many", W.idsNote("1,2,3,4,5,6"), "5 servers  ·  ignored (5 at most): 6");
if (bad) { console.log(bad + " of " + n + " failed"); process.exit(1); }
console.log("discordwidget ok (" + n + " checks)");
