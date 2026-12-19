// node tools/harness/test_streamplan.js
// "Play with streaming" (RetroAchievements/streamplan.js), outside QML.
const fs = require("fs"), path = require("path"), vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../RetroAchievements/streamplan.js"), "utf8").replace(/^\.pragma library\s*$/m, "");
const S = {}; vm.createContext(S); vm.runInContext(src, S);
let bad = 0, n = 0;
function eq(what, got, want) { n++; got = JSON.stringify(got); want = JSON.stringify(want); if (got !== want) { bad++; console.log("FAIL " + what + ": got " + got + ", want " + want); } }
const BXC = { pkg: "com.redphx.betterxc", title: "Better xCloud" }, XBOX = { pkg: "com.microsoft.xboxone.smartglass", title: "Xbox" },
      PASS = { pkg: "com.gamepass", title: "Xbox Game Pass" }, GFN = { pkg: "com.nvidia.geforcenow", title: "GeForce NOW" },
      SHIELD = { pkg: "com.nvidia.tegrazone3", title: "NVIDIA Games" }, OTHER = { pkg: "org.retroarch", title: "RetroArch" };
const all = S.found([OTHER, XBOX, BXC, GFN]), none = S.found([OTHER]);
const FH5 = "9NNX1VVR3KNQ";

// ── Which apps are which ──
eq("bxc by package", S.serviceOf(BXC), "bxc");
eq("bxc by name (another build's package)", S.serviceOf({ pkg: "app.something.else", title: "Better  xCloud" }), "bxc");
eq("bxc by an older package", S.serviceOf({ pkg: "com.id.betterxcloud", title: "BX" }), "bxc");
eq("xbox app", S.serviceOf(XBOX), "xbox");
eq("game pass app (its own row since build 487)", S.serviceOf(PASS), "pass");
eq("older cloud app", S.serviceOf({ pkg: "com.microsoft.xcloud", title: "Xbox Cloud Gaming" }), "pass");
eq("gfn", S.serviceOf(GFN), "gfn");
eq("gfn on Shield", S.serviceOf(SHIELD), "gfn");
eq("package case", S.serviceOf({ pkg: "COM.NVIDIA.GEFORCENOW", title: "" }), "gfn");
eq("another app", S.serviceOf(OTHER), "");
eq("nothing", S.serviceOf(null), "");
eq("found: indexes", all, { bxc: 2, pass: -1, xbox: 1, gfn: 3, slink: -1, steam: -1 });
eq("found: Game Pass and the Xbox app apart", [S.found([PASS, XBOX]).pass, S.found([PASS, XBOX]).xbox], [0, 1]);
eq("found: the first of two", S.found([XBOX, { pkg: "com.microsoft.xboxone.smartglass.beta", title: "Xbox beta" }]).xbox, 0);
eq("found: none", none, { bxc: -1, pass: -1, xbox: -1, gfn: -1, slink: -1, steam: -1 });
eq("any", [S.any(all), S.any(none), S.any(S.found([])), S.any(null), S.any(S.found([GFN]))], [true, false, false, false, true]);

// ── The cloud list ──
const list = S.parseCloudList(JSON.stringify([{ siglId: "29a81209-df6f-41fd-a528-2ae6b91f719c", title: "Cloud" }, { id: "9NNX1VVR3KNQ" }, { id: "9nblggh4x7h5" }, { id: "bad" }, {}, null]));
eq("list ids", list, ["9NNX1VVR3KNQ", "9NBLGGH4X7H5"]);
eq("list: not JSON", S.parseCloudList("<html>"), []);
eq("list: not a list", S.parseCloudList('{"id":"9NNX1VVR3KNQ"}'), []);
eq("list: empty", S.parseCloudList(""), []);
eq("in list", S.inCloudList(list, FH5), true);
eq("in list, lower case", S.inCloudList(list, "9nnx1vvr3knq"), true);
eq("not in list", S.inCloudList(list, "9ZZZZZZZZZZZ"), false);
eq("no product id", [S.inCloudList(list, ""), S.inCloudList(list, undefined), S.inCloudList(null, FH5)], [false, false, false]);

// ── Rows ──
function T(r) { return r.map(x => x.service + ":" + x.kind + ":" + x.text + (x.sub ? " / " + x.sub : "")); }
// An Xbox game in the cloud list: Better xCloud opens the game; the others their home.
eq("xbox, in the list", T(S.rows({ source: "xbox", title: "Forza Horizon 5", productId: FH5, inCloud: true }, all)),
   ["bxc:game:Better xCloud: play Forza Horizon 5", "xbox:app:Open the Xbox app / Find Forza Horizon 5 there", "gfn:app:Open GeForce NOW / Find Forza Horizon 5 there"]);
// Not in the list (or the list / lookup failed): Better xCloud app-only.
eq("xbox, not in the list", T(S.rows({ source: "xbox", title: "Halo 3", productId: "9ZZZZZZZZZZZ", inCloud: false }, all)),
   ["bxc:app:Open Better xCloud / Find Halo 3 there", "xbox:app:Open the Xbox app / Find Halo 3 there", "gfn:app:Open GeForce NOW / Find Halo 3 there"]);
eq("xbox, in the list but no product id", S.rows({ source: "xbox", title: "X", productId: "", inCloud: true }, all)[0].kind, "app");
eq("xbox, still checking", T(S.rows({ source: "xbox", title: "Forza Horizon 5", productId: "", inCloud: null }, all))[0], "bxc:app:Open Better xCloud / Checking Xbox Cloud Gaming…");
// A Steam game: only the apps that play it (build 487): no Xbox apps.
eq("steam", T(S.rows({ source: "steam", title: "Night Signal", productId: "", inCloud: null }, all)),
   ["gfn:app:Open GeForce NOW / Find Night Signal there"]);
// Game Pass and the Xbox app, each its own row (build 487).
eq("xbox: Game Pass and the Xbox app", T(S.rows({ source: "xbox", title: "Halo 3", inCloud: false }, S.found([XBOX, PASS]))),
   ["pass:app:Open Xbox Game Pass / Find Halo 3 there", "xbox:app:Open the Xbox app / Find Halo 3 there"]);
eq("steam game with only the Xbox apps: none", [S.rows({ source: "steam", title: "N" }, S.found([PASS, XBOX, BXC])).length, S.anyFor("steam", S.found([PASS, XBOX, BXC]))], [0, false]);
eq("anyFor xbox: Game Pass alone", S.anyFor("xbox", S.found([PASS])), true);
eq("steam never gets a game row", S.rows({ source: "steam", title: "Night Signal", productId: FH5, inCloud: true }, all).filter(x => x.kind === "game").length, 0);
// Only what the device has.
eq("only the Xbox app", T(S.rows({ source: "xbox", title: "Forza Horizon 5", productId: FH5, inCloud: true }, S.found([XBOX]))), ["xbox:app:Open the Xbox app / Find Forza Horizon 5 there"]);
eq("only GeForce NOW", T(S.rows({ source: "steam", title: "Night Signal" }, S.found([GFN]))), ["gfn:app:Open GeForce NOW / Find Night Signal there"]);
eq("nothing installed", S.rows({ source: "xbox", title: "Forza Horizon 5", productId: FH5, inCloud: true }, none), []);
eq("no title", S.rows({ source: "steam", title: "  " }, S.found([GFN]))[0].sub, "Find this game there");

// ── Steam Link and Steam (build 486): Steam games only ──
const SLINK = { pkg: "com.valvesoftware.steamlink", title: "Steam Link" }, STEAM = { pkg: "com.valvesoftware.android.steam.community", title: "Steam" };
eq("steam link", S.serviceOf(SLINK), "slink");
eq("steam", S.serviceOf(STEAM), "steam");
const withSteam = S.found([OTHER, STEAM, GFN, SLINK]);
eq("found: steam apps", [withSteam.slink, withSteam.steam, withSteam.gfn], [3, 1, 2]);
eq("steam game: Steam Link and Steam first", T(S.rows({ source: "steam", title: "Night Signal" }, withSteam)),
   ["slink:app:Open Steam Link / Find Night Signal there", "steam:app:Open Steam / Find Night Signal there", "gfn:app:Open GeForce NOW / Find Night Signal there"]);
eq("xbox game: no Steam rows", T(S.rows({ source: "xbox", title: "Halo 3", inCloud: false }, withSteam)), ["gfn:app:Open GeForce NOW / Find Halo 3 there"]);
eq("xbox game with only Steam apps: none", S.rows({ source: "xbox", title: "Halo 3" }, S.found([SLINK, STEAM])), []);
eq("anyFor", [S.anyFor("steam", S.found([SLINK])), S.anyFor("xbox", S.found([SLINK])), S.anyFor("xbox", S.found([GFN])), S.anyFor("steam", none)], [true, false, true, false]);
eq("plan: steam link's home", S.plan({ service: "slink", kind: "app" }, { source: "steam" }, true), [{ app: "slink" }]);

// ── What a row opens ──
const game = { source: "xbox", title: "Forza Horizon 5", productId: FH5, inCloud: true }, gameRow = S.rows(game, all)[0], appRow = S.rows(game, all)[1];
eq("link", S.bxcLink(FH5), "bxc://play/9NNX1VVR3KNQ");
eq("link, upper case", S.bxcLink("9nnx1vvr3knq"), "bxc://play/9NNX1VVR3KNQ");
eq("game row, link taken", S.plan(gameRow, game, true), [{ link: "bxc://play/9NNX1VVR3KNQ" }]);
eq("game row, nothing took it: the app", S.plan(gameRow, game, false), [{ link: "bxc://play/9NNX1VVR3KNQ" }, { app: "bxc" }]);
eq("app row", S.plan(appRow, game, true), [{ app: "xbox" }]);
eq("app row, either way", S.plan(appRow, game, false), [{ app: "xbox" }]);
eq("game row without a product id: the app", S.plan(gameRow, { source: "xbox", title: "X", productId: "" }, true), [{ app: "bxc" }]);
eq("no row", S.plan(null, game, true), []);
eq("product ids", ["9NNX1VVR3KNQ", "9nnx1vvr3knq", "9NNX1VVR3KN", "9NNX1VVR3KNQ1", "9NNX1VVR/KNQ", ""].map(S.validProductId), [true, true, false, false, false, false]);
eq("log, game", S.logLine(gameRow, game), "[stream] bxc game Forza Horizon 5");
eq("log, app", S.logLine(appRow, game), "[stream] xbox app Forza Horizon 5");
if (bad) { console.log(bad + " of " + n + " failed"); process.exit(1); }
console.log("streamplan ok (" + n + " checks)");
