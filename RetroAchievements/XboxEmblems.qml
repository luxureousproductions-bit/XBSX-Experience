// XBSX-Experience – XboxEmblems.qml
// The Xbox header's emblems, from image files:
//
//   assets/images/emblems/xbox/gamerscore_<n>.png   the Gamerscore milestone
//       medals, n = 1000, 3000, 5000, 10000, 20000, 35000, 50000, 75000,
//       100000, 200000, 500000, 1000000, 3000000, 5000000
//   assets/images/emblems/xbox/mythic.png           Mythic, unlocked
//   assets/images/emblems/xbox/mythic_locked.png    Mythic, locked
//   assets/images/emblems/xbox/trophy.png           Total Achievements (the trophy)
//
// These are picture files a user supplied, cut out as they are (cropped, the
// background keyed out, nothing redrawn: tools/emblems_cut.py). The theme
// doesn't draw Microsoft's emblems itself. A file that's missing, or removed,
// falls back to the theme's own emblem (raEmblems.js); any file can be
// replaced by another with the same name. Looked for once, when the theme
// starts (an Image's status: stock Pegasus can't list a folder). See
// assets/images/emblems/README.txt.
//
// Medals for RetroAchievements and Steam (the theme ships a medal.png for
// each; without a file those two show the theme's own P and S medals):
//
//   assets/images/emblems/ra/medal_<n>.png      by your RA points
//   assets/images/emblems/steam/medal_<n>.png   by Steam achievements x 10
//   assets/images/emblems/<ra|steam>/medal.png  one picture for every tier
//
// Same milestone numbers as the Gamerscore medals. Only the file for the
// tier you're on and medal.png are looked for (ownMedal).
import QtQuick 2.15

Item {
id: emblems
    visible: false
    readonly property var tiers: [1000, 3000, 5000, 10000, 20000, 35000, 50000, 75000, 100000, 200000, 500000, 1000000, 3000000, 5000000]
    readonly property var names: tiers.map(function(n) { return "gamerscore_" + n; }).concat(["mythic", "mythic_locked", "trophy"])
    property var found: ({})
    property int rev: 0
    function url(name) { var r = rev; return found[name] || ""; }
    // The highest milestone reached (the first one while below it), and the next.
    function tierFor(gs) { var t = tiers[0]; for (var i = 0; i < tiers.length; i++) if (gs >= tiers[i]) t = tiers[i]; return t; }
    function nextTier(gs) { for (var i = 0; i < tiers.length; i++) if (gs < tiers[i]) return tiers[i]; return 0; }
    function medal(gs) { return url("gamerscore_" + tierFor(Math.max(0, gs))); }
    function mythic(unlocked) { return url(unlocked ? "mythic" : "mythic_locked"); }

    // ── Your own RA and Steam medals (by folder) ─────────────────────────
    // What picks the tier: RA, your points (the header's figure); Steam has
    // no score, so its achievements unlocked times ten (100 achievements =
    // the 1,000 medal).
    readonly property int raValue: Math.max(0, cheevosData.hardcorePoints)
    readonly property int steamValue: Math.max(0, steamData.totalUnlocked * 10)
    function ownValue(folder) { return folder === "steam" ? steamValue : raValue; }
    // The files' own main hue, in degrees: they should be the stock green.
    property real raFileHue: 120
    property real steamFileHue: 120
    function ownHue(folder) { return folder === "steam" ? steamFileHue : raFileHue; }
    // The tier's file, else medal.png, else "" (the theme's own medal).
    function ownTiered(folder) { var r = rev; return found[folder + "/medal_" + tierFor(ownValue(folder))] || ""; }
    function ownMedal(folder) { var r = rev; return ownTiered(folder) || found[folder + "/medal"] || ""; }
    // A tier's medal below the first milestone is shown dimmed, as Xbox's.
    function ownDim(folder) { return ownTiered(folder) !== "" && ownValue(folder) < tiers[0]; }
    Repeater {
        model: ["ra/medal", "ra/medal_" + emblems.tierFor(emblems.raValue), "steam/medal", "steam/medal_" + emblems.tierFor(emblems.steamValue)]
        Image {
            visible: false
            asynchronous: true
            sourceSize: Qt.size(16, 16)
            source: "../assets/images/emblems/" + modelData + ".png"
            onStatusChanged: if (status === Image.Ready) { var f = emblems.found; f[modelData] = String(source); emblems.found = f; emblems.rev++; console.log("[emblems] using your medal: assets/images/emblems/" + modelData + ".png"); }
        }
    }

    // ── Following the accent (XboxEmblemTint.qml) ────────────────────────
    // The pictures are the console's stock green (their hues, measured:
    // 120 degrees for the 1K-10K medals, about 150 for 20K-500K and the
    // Mythic emblem, about 109 for 1M-5M). Stock Xbox green, #107C10, is
    // 120 degrees with 87 % saturation: the reference. hueShift is how far
    // round your accent is from it (in turns); satMul how saturated it is
    // beside it (mostly followed, never much above the artwork's own).
    readonly property real refHue: 120 / 360
    readonly property real refSat: 0.87
    function hsvOf(c) {
        var mx = Math.max(c.r, c.g, c.b), mn = Math.min(c.r, c.g, c.b), d = mx - mn, h = 0;
        if (d > 0.0001) {
            if (mx === c.r) h = ((c.g - c.b) / d) % 6;
            else if (mx === c.g) h = (c.b - c.r) / d + 2;
            else h = (c.r - c.g) / d + 4;
            h /= 6; if (h < 0) h += 1;
        }
        return { h: h, s: mx > 0 ? d / mx : 0, v: mx };
    }
    // (theme.accent is a hex string: Qt.darker(…, 1) makes it a color, with r, g and b)
    readonly property var accentHsv: hsvOf(Qt.darker(theme.accent, 1.0))
    // A gray accent has no hue: nothing to turn to.
    readonly property real hueShift: accentHsv.s < 0.04 ? 0 : (accentHsv.h - refHue + 1) % 1
    readonly property real satMul: 1 + (Math.min(1.15, accentHsv.s / refSat) - 1) * 0.85
    // Each picture's own main hue, in degrees (measured from the files).
    function medalHue(gs) { var t = tierFor(Math.max(0, gs)); return t <= 10000 ? 120 : t <= 500000 ? 150 : 109; }
    readonly property real mythicHue: 149
    // The trophy picture came from a console set to a blue accent (240
    // degrees), so it is always turned: straight from its blue to your accent.
    readonly property real trophyHue: 240
    readonly property real trophyShift: accentHsv.s < 0.04 ? 0 : (accentHsv.h - trophyHue / 360 + 2) % 1
    readonly property real trophySat: accentHsv.s < 0.04 ? 0.0 : satMul
    // The turn for one picture: by your accent's distance from stock green,
    // and, once your accent is clearly another color (40 degrees away or
    // more), also by the picture's own distance from green, so its main hue
    // lands on your accent (a teal medal doesn't come out indigo under a
    // blue accent). Near stock green that second part fades out: with the
    // stock accent every picture is exactly as it is.
    function shiftFor(fileDeg) {
        if (accentHsv.s < 0.04) return 0;
        var d = accentHsv.h - refHue;
        if (d > 0.5) d -= 1; else if (d < -0.5) d += 1;
        var k = Math.min(1, Math.abs(d) * 360 / 40); k = k * k * (3 - 2 * k);
        return (d - k * (fileDeg / 360 - refHue) + 2) % 1;
    }
    // Stock green (or as good as): the pictures are drawn as they are.
    readonly property bool tintOn: Math.min(hueShift, 1 - hueShift) > 0.008 || Math.abs(satMul - 1) > 0.03
    Repeater {
        model: emblems.names
        Image {
            visible: false
            asynchronous: true
            sourceSize: Qt.size(16, 16)
            source: "../assets/images/emblems/" + "xbox/" + modelData + ".png"      // (split so tools/assetcheck.py sees the folder is read by name)
            onStatusChanged: if (status === Image.Ready) { var f = emblems.found; f[modelData] = String(source); emblems.found = f; emblems.rev++; }
        }
    }
}
