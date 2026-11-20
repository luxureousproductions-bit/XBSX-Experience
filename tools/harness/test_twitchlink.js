// node tools/harness/test_twitchlink.js
// How a Twitch stream is opened (RetroAchievements/twitchlink.js), outside QML.
const fs = require("fs"), path = require("path"), vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../RetroAchievements/twitchlink.js"), "utf8").replace(/^\.pragma library\s*$/m, "");
const T = {}; vm.createContext(T); vm.runInContext(src, T);
let bad = 0, n = 0;
function eq(what, got, want) { n++; got = JSON.stringify(got); want = JSON.stringify(want); if (got !== want) { bad++; console.log("FAIL " + what + ": got " + got + ", want " + want); } }
const web = "https://www.twitch.tv/estebanzo";
// Android, the app took its link: that one call.
eq("android, app", T.twitchOpenPlan("estebanzo", web, true, true), ["twitch://stream/estebanzo"]);
// Android, nothing took it: the app's link, then the web page.
eq("android, no app", T.twitchOpenPlan("estebanzo", web, true, false), ["twitch://stream/estebanzo", web]);
// Off Android: the web page only, whatever the last argument says.
eq("desktop", T.twitchOpenPlan("estebanzo", web, false, false), [web]);
eq("desktop (app flag ignored)", T.twitchOpenPlan("estebanzo", web, false, true), [web]);
// A login is lower case, trimmed and encoded.
eq("upper case", T.twitchOpenPlan("EstebanZo", web, true, true), ["twitch://stream/estebanzo"]);
eq("spaces and symbols", T.twitchOpenPlan(" a b/c?d&e#f ", web, true, true), ["twitch://stream/a%20b%2Fc%3Fd%26e%23f"]);
eq("another alphabet", T.twitchOpenPlan("テスト", web, true, true), ["twitch://stream/%E3%83%86%E3%82%B9%E3%83%88"]);
// No login: straight to the web page.
eq("empty login, android", T.twitchOpenPlan("", web, true, true), [web]);
eq("empty login, android, no app", T.twitchOpenPlan("", web, true, false), [web]);
eq("blank login", T.twitchOpenPlan("   ", web, true, false), [web]);
eq("no login at all", T.twitchOpenPlan(undefined, web, true, false), [web]);
eq("null login", T.twitchOpenPlan(null, web, true, false), [web]);
// No web address: made from the login; neither: nothing to open.
eq("no web address, android, no app", T.twitchOpenPlan("estebanzo", "", true, false), ["twitch://stream/estebanzo", web]);
eq("no web address, desktop", T.twitchOpenPlan("estebanzo", "", false, false), [web]);
eq("nothing", T.twitchOpenPlan("", "", true, false), []);
eq("deepLink", T.deepLink("Foo_Bar1"), "twitch://stream/foo_bar1");
if (bad) { console.log(bad + " of " + n + " failed"); process.exit(1); }
console.log("twitchlink ok (" + n + " checks)");
