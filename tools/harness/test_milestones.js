// node tools/harness/test_milestones.js
// The milestone ladders (RetroAchievements/milestones.js), outside QML.
const fs = require("fs"), path = require("path"), vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../RetroAchievements/milestones.js"), "utf8").replace(/^\.pragma library\s*$/m, "");
const M = {}; vm.createContext(M); vm.runInContext(src, M);
let bad = 0;
function eq(what, got, want) { if (got !== want) { bad++; console.log("FAIL " + what + ": got " + got + ", want " + want); } }
// RA: [points, reached, next]
[[0, 0, 1250], [1249, 0, 1250], [1250, 1250, 2500], [2500, 2500, 5000], [4999, 2500, 5000], [5000, 5000, 7500],
 [7500, 7500, 10000], [9999, 7500, 10000], [10000, 10000, 15000], [24615, 20000, 25000], [95000, 95000, 100000],
 [99999, 95000, 100000], [100000, 100000, 110000], [104999, 100000, 110000], [105000, 100000, 110000],
 [123456, 120000, 130000], [1000000, 1000000, 1010000]].forEach(function (t) {
    eq("raReached(" + t[0] + ")", M.raReached(t[0]), t[1]);
    eq("raNext(" + t[0] + ")", M.raNext(t[0]), t[2]);
});
// Steam (theme-defined): [count, reached, next]
[[0, 0, 100], [99, 0, 100], [100, 100, 250], [999, 500, 1000], [1000, 1000, 2500], [9999, 5000, 10000],
 [10000, 10000, 0], [25000, 10000, 0]].forEach(function (t) {
    eq("steamReached(" + t[0] + ")", M.steamReached(t[0]), t[1]);
    eq("steamNext(" + t[0] + ")", M.steamNext(t[0]), t[2]);
});
eq("fill on a threshold", M.fill(5000, 5000, 7500), 0);
eq("fill halfway", M.fill(6250, 5000, 7500), 0.5);
eq("fill, none left", M.fill(25000, 10000, 0), 1);
if (bad) { console.log(bad + " failed"); process.exit(1); }
console.log("milestones ok");
