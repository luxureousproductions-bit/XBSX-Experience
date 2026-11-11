// XBSX-Experience – XboxEmblems.qml
// The Xbox header's emblems, from image files:
//
//   assets/images/emblems/xbox/gamerscore_<n>.png   the Gamerscore milestone
//       medals, n = 1000, 3000, 5000, 10000, 20000, 35000, 50000, 75000,
//       100000, 200000, 500000, 1000000, 3000000, 5000000
//   assets/images/emblems/xbox/mythic.png           Mythic, unlocked
//   assets/images/emblems/xbox/mythic_locked.png    Mythic, locked
//
// These are picture files a user supplied, cut out as they are (cropped, the
// background keyed out, nothing redrawn: tools/emblems_cut.py). The theme
// doesn't draw Microsoft's emblems itself. A file that's missing, or removed,
// falls back to the theme's own emblem (raEmblems.js); any file can be
// replaced by another with the same name. Looked for once, when the theme
// starts (an Image's status: stock Pegasus can't list a folder). See
// assets/images/emblems/README.txt.
import QtQuick 2.15

Item {
id: emblems
    visible: false
    readonly property var tiers: [1000, 3000, 5000, 10000, 20000, 35000, 50000, 75000, 100000, 200000, 500000, 1000000, 3000000, 5000000]
    readonly property var names: tiers.map(function(n) { return "gamerscore_" + n; }).concat(["mythic", "mythic_locked"])
    property var found: ({})
    property int rev: 0
    function url(name) { var r = rev; return found[name] || ""; }
    // The highest milestone reached (the first one while below it), and the next.
    function tierFor(gs) { var t = tiers[0]; for (var i = 0; i < tiers.length; i++) if (gs >= tiers[i]) t = tiers[i]; return t; }
    function nextTier(gs) { for (var i = 0; i < tiers.length; i++) if (gs < tiers[i]) return tiers[i]; return 0; }
    function medal(gs) { return url("gamerscore_" + tierFor(Math.max(0, gs))); }
    function mythic(unlocked) { return url(unlocked ? "mythic" : "mythic_locked"); }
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
