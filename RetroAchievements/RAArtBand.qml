// XBSX-Experience – RAArtBand.qml
// (Build 483) The art band at the top of a game's Welcome and Feed pages,
// shared by both. A game picture behind, soft and dimmed, as Xbox's
// backdrop:
//   - the picture is decoded only 480 px wide and scaled up smoothly, which
//     softens it at no cost (no blur effect), and fades in over 200 ms once
//     ready; a new picture starts hidden, so the last one never shows;
//   - dimmed: darker to the left (or evenly, `centred`), a darker strip
//     under the tabs (stripH) and darker to the bottom edge;
//   - the picture and its dimming are drawn once into one texture
//     (layer.enabled) and reused, so a frame paints the band once;
//   - with no picture: the accent band (hidden once a picture is up);
//   - a soft step under it, so it sits on the page below.
// Nothing runs while idle. Pages put their own content over it.
//
// (Build 484) The art, first that loads (`arts`, tried in order; a picture
// that fails to load moves on to the next):
//   `lead`  a page's own first choice (the Feed's newest post picture);
//   the game's fan art in your library (fanartFor, as 474);
//   Xbox    the title's hero or wide art from the Store data the game page
//           already loads (det.Hero, not when it's only the box art), else
//           the Store's first screenshot (xboxData.gameAbout);
//   Steam   the library hero (det.Hero), else the header (det.Header);
//   RA      RetroAchievements' in-game picture, else its title screen.
// Nothing new is asked for: these are the URLs the game page already has.
// Which one loaded is remembered for the session (per list), so a game
// opened again goes straight to it, and the picture itself comes from
// Qt's image cache.

import QtQuick 2.15

Item {
id: band

    property string lead: ""
    property var game: null                // the game in your library, or null
    property var details: null             // cheevosData.currentGameDetails
    readonly property var arts: {
        var out = [], d = details || {}, src = String(d.Source || "ra"), base = "https://media.retroachievements.org";
        function add(u) { u = String(u || ""); if (u !== "" && out.indexOf(u) < 0) out.push(u); }
        add(band.lead);
        if (band.game) add(fanartFor(band.game));
        if (src === "xbox") {
            if (d.HeroIsBox !== true) add(d.Hero);
            var ab = xboxData.gameAbout, sh = ab && ab.shots ? ab.shots : [];
            if (sh.length > 0) add(sh[0]);
        } else if (src === "steam") {
            add(d.Hero); add(d.Header);
        } else if (d.Loaded) {
            if (d.ImageIngame) add(base + d.ImageIngame);
            if (d.ImageTitle) add(base + d.ImageTitle);
        }
        return out;
    }
    property var _won: ({})                // arts list -> the index that loaded (this session)
    property int artIdx: 0
    onArtsChanged: { var w = band._won[band.arts.join("|")]; band.artIdx = w !== undefined ? w : 0; }
    readonly property string art: artIdx < arts.length ? arts[artIdx] : ""
    // Every candidate failed (or there were none): the plain band.
    readonly property bool failed: art === ""
    property real stripH: vpx(83)
    property bool centred: false
    readonly property bool hasArt: band.art !== ""
    readonly property bool artUp: band.hasArt && pic.status === Image.Ready

    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    readonly property color cAccent: theme.accent

    // No picture (or not yet): the accent band.
    Rectangle {
    id: accentRect
        anchors.fill: parent
        visible: !band.artUp
        gradient: Gradient {
            GradientStop { position: 0.0; color: band.mixc(band.cAccent, Qt.rgba(0, 0, 0, 1), 0.10) }
            GradientStop { position: 1.0; color: band.cAccent }
        }
    }
    Item {
    id: artItem
        anchors.fill: parent
        clip: true
        visible: band.hasArt
        layer.enabled: visible
        Image {
        id: pic
            anchors.fill: parent
            source: band.art
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: band.centred ? Image.AlignVCenter : Image.AlignTop
            asynchronous: true; smooth: true
            sourceSize: Qt.size(480, 0)
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { enabled: pic.status === Image.Ready; NumberAnimation { duration: 200 } }
            onStatusChanged: {
                if (status === Image.Ready) { var m = band._won; m[band.arts.join("|")] = band.artIdx; }
                else if (status === Image.Error && band.artIdx < band.arts.length) band.artIdx++;     // the next one
            }
        }
        // About 35% black all over, darker to the left behind a page's box
        // art and title (or 45% evenly when the content is centred).
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0;  color: Qt.rgba(0, 0, 0, band.centred ? 0.45 : 0.64) }
                GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, band.centred ? 0.45 : 0.35) }
            }
        }
        // The tab strip (about 28% darker down to stripH), then clear, then
        // darker to the bottom edge: one gradient, no extra layer.
        Rectangle {
        id: vGrad
            anchors.fill: parent
            readonly property real s: band.stripH / Math.max(1, band.height)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.28) }
                GradientStop { position: vGrad.s; color: Qt.rgba(0, 0, 0, 0.28) }
                GradientStop { position: Math.min(0.99, vGrad.s + 0.004); color: Qt.rgba(0, 0, 0, 0.0) }
                GradientStop { position: 0.5; color: Qt.rgba(0, 0, 0, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.55) }
            }
        }
    }
    // A soft step under the band.
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.bottom }
        height: vpx(12)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.30) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.0) }
        }
    }
}
