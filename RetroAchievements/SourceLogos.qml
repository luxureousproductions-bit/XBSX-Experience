// XBSX-Experience – SourceLogos.qml
// The achievement sources' logos (All, RetroAchievements, Steam, Xbox) on
// the Gaming tab's pills and on the cards under "All".
//
// The theme ships its own simple placeholders (assets/images/fluent). Each
// can be replaced by a file you supply, without touching the theme's code:
//
//   assets/images/sources/all.svg   or  all.png
//   assets/images/sources/ra.svg    or  ra.png
//   assets/images/sources/steam.svg or  steam.png
//   assets/images/sources/xbox.svg  or  xbox.png
//
// An .svg wins over a .png. The file is used when it loads (an Image's
// status: stock Pegasus can't list a folder), else the placeholder. Looked
// for once, when the theme starts: restart Pegasus after adding or removing
// one. Your file is drawn as it is (its own colors); see README.md.
import QtQuick 2.15

Item {
id: logos
    visible: false
    // (twitch and discord have no placeholder icon: a labelled chip without
    // a file, on Welcome's connected-accounts row)
    readonly property var keys: ["all", "ra", "steam", "xbox", "twitch", "discord"]
    property var found: ({})          // "ra.svg" -> url
    property int rev: 0
    // The file to draw for a source, or "" (use the placeholder).
    function url(key) { var r = rev; return found[key + ".svg"] || found[key + ".png"] || ""; }
    // The theme's own icon; All has none.
    function placeholder(key) {
        return key === "ra" ? "../assets/images/fluent/retroachievements.svg"
             : key === "steam" ? "../assets/images/fluent/steam.svg"
             : key === "xbox" ? "../assets/images/fluent/xbox.svg" : "";
    }
    Repeater {
        model: logos.keys.length * 2
        Image {
            readonly property string file: logos.keys[index >> 1] + (index % 2 ? ".png" : ".svg")
            visible: false
            asynchronous: true
            sourceSize: Qt.size(16, 16)
            source: "../assets/images/sources/" + file
            onStatusChanged: if (status === Image.Ready) {
                var f = logos.found; f[file] = String(source); logos.found = f; logos.rev++;
                console.log("[sources] using your logo: assets/images/sources/" + file);
            }
        }
    }
}
