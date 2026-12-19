.pragma library
// XBSX-Experience – streamplan.js
// "Play with streaming": a Steam or Xbox game you have no copy of, played
// through a streaming app this device has (the single achievement view's
// main action). What is offered and what a row opens is decided here, apart
// from QML, so it can be tested (tools/harness/test_streamplan.js).
//
// The services, and how far each can be sent (checked Nov 20, 2026):
//   bxc   Better xCloud (com.redphx.betterxc). Its manifest takes a view
//         link, bxc://play/<product id> (the path is from a community setup,
//         not from documentation), so an Xbox game that Xbox Cloud Gaming
//         has can be opened as that game. Nothing took the link: the app.
//   pass  Xbox Game Pass (com.gamepass; com.microsoft.xcloud, the older
//         cloud app): the Game Pass catalogue and cloud play. Its own row
//         since build 487. No link is known for one game: the app's home.
//   xbox  The Xbox app (com.microsoft.xboxone.smartglass and its beta):
//         remote play from your console, and cloud play. No link is known
//         that opens one game in it: the app's home.
//   gfn   GeForce NOW (com.nvidia.geforcenow; com.nvidia.tegrazone3 on
//         Shield). Its game links need an id NVIDIA's public list doesn't
//         have: the app's home.
//   slink Steam Link (com.valvesoftware.steamlink), Steam games only (build
//         486). No documented link opens one game in it: the app's home.
//   steam Steam (com.valvesoftware.android.steam.community), Steam games
//         only (build 486): the app's home, for the same reason.
// A row says what it does: "Better xCloud: play <title>" only when it opens
// that game; otherwise "Open <the app>", with "Find <title> there" under it.

var BXC_PKGS  = ["com.redphx.betterxc"];
var PASS_PKGS = ["com.gamepass", "com.microsoft.xcloud"];
var XBOX_PKGS = ["com.microsoft.xboxone.smartglass", "com.microsoft.xboxone.smartglass.beta"];
var GFN_PKGS  = ["com.nvidia.geforcenow", "com.nvidia.tegrazone3"];
var SLINK_PKGS = ["com.valvesoftware.steamlink"];
var STEAM_PKGS = ["com.valvesoftware.android.steam.community"];
var NAMES = { bxc: "Better xCloud", pass: "Xbox Game Pass", xbox: "the Xbox app", gfn: "GeForce NOW", slink: "Steam Link", steam: "Steam" };

// One imported app ({ pkg, title }) -> "bxc" | "pass" | "xbox" | "gfn" | "slink" | "steam" | "".
// (Better xCloud also by its name, as theme.qml betterXcloudEntry has found it since the Game Pass tile.)
function serviceOf(app) {
    var pkg = String(app && app.pkg || "").toLowerCase(), title = String(app && app.title || "");
    if (BXC_PKGS.indexOf(pkg) >= 0 || /betterxcloud|better_xcloud|better\.xcloud/.test(pkg) || /better\s*x\s*cloud/i.test(title)) return "bxc";
    if (PASS_PKGS.indexOf(pkg) >= 0) return "pass";
    if (XBOX_PKGS.indexOf(pkg) >= 0) return "xbox";
    if (GFN_PKGS.indexOf(pkg) >= 0) return "gfn";
    if (SLINK_PKGS.indexOf(pkg) >= 0) return "slink";
    if (STEAM_PKGS.indexOf(pkg) >= 0) return "steam";
    return "";
}
// The apps this device has -> { bxc, pass, xbox, gfn, slink, steam } (each the index of the first such app, or -1).
function found(apps) {
    var out = { bxc: -1, pass: -1, xbox: -1, gfn: -1, slink: -1, steam: -1 };
    for (var i = 0; apps && i < apps.length; i++) { var s = serviceOf(apps[i]); if (s !== "" && out[s] < 0) out[s] = i; }
    return out;
}
function any(f) { return !!f && (f.bxc >= 0 || f.pass >= 0 || f.xbox >= 0 || f.gfn >= 0 || f.slink >= 0 || f.steam >= 0); }
// (Build 486/487) Any app that can play a game from this source ("xbox" |
// "steam"): exactly when rows() has a row for it.
var ORDER = { xbox: ["bxc", "pass", "xbox", "gfn"], steam: ["slink", "steam", "gfn"] };
function anyFor(source, f) {
    var o = ORDER[source === "xbox" ? "xbox" : "steam"];
    for (var i = 0; f && i < o.length; i++) if (f[o[i]] >= 0) return true;
    return false;
}

function validProductId(pid) { return /^[0-9A-Za-z]{12}$/.test(String(pid || "")); }
function bxcLink(pid) { return "bxc://play/" + encodeURIComponent(String(pid).toUpperCase()); }

// The cloud list's answer (catalog.gamepass.com/sigls/v2): an array, a
// header then one { id } per game -> the ids, upper case. Not that: [].
function parseCloudList(text) {
    var j = null, out = [];
    try { j = typeof text === "string" ? JSON.parse(text) : text; } catch (e) { j = null; }
    if (!j || j.length === undefined || typeof j === "string") return out;
    for (var i = 0; i < j.length; i++) if (j[i] && validProductId(j[i].id)) out.push(String(j[i].id).toUpperCase());
    return out;
}
function inCloudList(ids, pid) { return validProductId(pid) && !!ids && ids.indexOf(String(pid).toUpperCase()) >= 0; }

// The pop-up's rows for a game, for the services found.
//   game: { source: "xbox" | "steam", title, productId, inCloud }
//   inCloud: true (its product is in Xbox Cloud Gaming's list), false (it
//   isn't, or that couldn't be read), null (still being checked).
// Rows: { service, kind: "game" | "app", text, sub }. An Xbox game: Better
// xCloud, Xbox Game Pass, the Xbox app, GeForce NOW. A Steam game: Steam
// Link, Steam, GeForce NOW (it plays Steam libraries); every row the app
// only. (Build 487: only the apps that can play it; the Xbox apps were
// offered for Steam games too.)
function rows(game, f) {
    var out = [], title = String(game && game.title || "").trim() || "this game", xbox = !!game && game.source === "xbox";
    var order = ORDER[xbox ? "xbox" : "steam"];
    for (var i = 0; f && i < order.length; i++) {
        var s = order[i];
        if (!(f[s] >= 0)) continue;
        if (s === "bxc" && xbox && game.inCloud === true && validProductId(game.productId))
            out.push({ service: s, kind: "game", text: "Better xCloud: play " + title, sub: "" });
        else
            out.push({ service: s, kind: "app", text: "Open " + NAMES[s],
                       sub: s === "bxc" && xbox && game.inCloud === null ? "Checking Xbox Cloud Gaming…" : "Find " + title + " there" });
    }
    return out;
}
// What a row opens, in order: { link } (a view link) or { app: service }
// (that app's home). linkTaken: whether the link was taken (ask with true
// first to learn the link; false adds what follows when nothing took it).
function plan(row, game, linkTaken) {
    if (!row) return [];
    if (row.kind === "game" && row.service === "bxc" && game && validProductId(game.productId)) {
        var out = [{ link: bxcLink(game.productId) }];
        if (!linkTaken) out.push({ app: "bxc" });
        return out;
    }
    return [{ app: row.service }];
}
// "[stream] <service> <game|app> <title>"
function logLine(row, game) { return "[stream] " + (row ? row.service + " " + row.kind : "none") + " " + String(game && game.title || ""); }
