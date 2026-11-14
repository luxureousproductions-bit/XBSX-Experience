// XBSX-Experience – milestones.js
// Where the next milestone is, for the first tile of the Achievements
// header. No QML in here, so node can test it
// (tools/harness/test_milestones.js).
//
// RetroAchievements: Hardcore points only, on RA's own set-request
//   thresholds: 1,250, 2,500, 5,000, 7,500 and 10,000, then every 5,000 up
//   to 100,000, then every 10,000 without end. (Never RetroPoints: those
//   move with rarity.)
// Steam: THEME-DEFINED, not an official Steam feature. Steam has no
//   achievement points, so this is our own ladder of achievements unlocked:
//   100, 250, 500, 1,000, 2,500, 5,000, 10,000. Past the last there is none.

.pragma library

var raFirst = [1250, 2500, 5000, 7500, 10000];
var steamLadder = [100, 250, 500, 1000, 2500, 5000, 10000];     // theme-defined, not official Steam

// The first RA milestone above `points` (there always is one).
function raNext(points) {
    var p = Math.max(0, Math.floor(points || 0));
    for (var i = 0; i < raFirst.length; i++) if (raFirst[i] > p) return raFirst[i];
    if (p < 100000) return (Math.floor(p / 5000) + 1) * 5000;
    return (Math.floor(p / 10000) + 1) * 10000;
}
// The highest RA milestone at or below `points` (0 below the first).
function raReached(points) {
    var p = Math.max(0, Math.floor(points || 0));
    if (p < raFirst[0]) return 0;
    if (p < 10000) { var best = 0; for (var i = 0; i < raFirst.length; i++) if (raFirst[i] <= p) best = raFirst[i]; return best; }
    if (p < 100000) return Math.floor(p / 5000) * 5000;
    return Math.floor(p / 10000) * 10000;
}
// The first Steam milestone above `count`, or 0 when every one is reached.
function steamNext(count) {
    var n = Math.max(0, Math.floor(count || 0));
    for (var i = 0; i < steamLadder.length; i++) if (steamLadder[i] > n) return steamLadder[i];
    return 0;
}
function steamReached(count) {
    var n = Math.max(0, Math.floor(count || 0)), best = 0;
    for (var i = 0; i < steamLadder.length; i++) if (steamLadder[i] <= n) best = steamLadder[i];
    return best;
}
// How far from the last milestone to the next, 0..1 (1 when there is no next).
function fill(value, reached, next) {
    if (!(next > reached)) return 1;
    return Math.max(0, Math.min(1, (value - reached) / (next - reached)));
}
