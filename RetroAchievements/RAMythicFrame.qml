// XBSX-Experience – RAMythicFrame.qml
// A game's art in a Mythic game's frame (100%: mastered or completed), as
// detailed as Xbox's: the art deepening into your accent at the bottom, a
// bright border with a fine inner line, stepped light bars up the lower
// sides, laurel branches out from the bottom centre, the faceted Mythic star
// (with its back star and glow) over them, and a sparkle in each bottom
// corner. Original shapes in your accent color (raEmblems.js
// mythicFrameArt), not Xbox's artwork. Without `mastered` it's the plain art.
//
// Plain art sits flush with its card's left edge, rounded on the left like
// the card (`radius`), square on the right. A Mythic game's is a tile of its
// own: rounded at every corner, the picture inset inside the border and
// rounded too; all inside the art's bounds, so nothing hangs off the card.
//
// Cost: one RoundedArt (no offscreen layer) and one SVG overlay, rendered
// once at its size (identical frames share it).

import QtQuick 2.15
import "../Global"
import "raEmblems.js" as Emb

Item {
id: frame

    property string source: ""
    // Shown when `source` can't be loaded (a Steam game with no header
    // picture answers "Not Found"): tried once, no retrying.
    property string fallback: ""
    // Opt-in (build 364, Gaming's Steam games): several to try in order
    // after `source` (in place of `fallback`). The list may grow while the
    // frame waits on its last one (Steam's Store address, read once the
    // usual ones fail): a picture that failed is then tried past.
    property var fallbacks: []
    readonly property var tries: fallbacks.length > 0 ? fallbacks : (fallback !== "" ? [fallback] : [])
    // An address that couldn't be loaded (so its owner can look for another).
    signal artFailed(string url)
    property bool   mastered: false
    // The card's corner radius: the art sits flush with the card's left edge,
    // so its left corners follow the card's and its right corners are square
    // where it meets the rest of the panel, as one piece (Xbox).
    property real   radius: vpx(4)
    // Where the crop keeps the picture vertically (RoundedArt cropY):
    // 0 = the top, for box art, whose title is at the top.
    property real   cropY: 0.5
    // Opt-in (Gaming's 16:9 cards): a picture that isn't wide (box art, RA's
    // square icon) is drawn whole at full height, centered, on a fill of its
    // own edge colour (ArtColors, in AchievementsView; the placeholder's
    // colour until that is known), with a short soft blend at its sides.
    // Wide pictures are cropped as always. Off: every picture is cropped.
    property bool   fitNarrow: false
    // Opt-in (build 364, Gaming's Steam games): every picture drawn whole,
    // so its logo or title is never cut: one narrower than the frame as
    // fitNarrow draws it (full height, fill and blends at its sides), a
    // wider one at the full width, centred, on the same fill with a blend
    // above and below it.
    property bool   fitWhole: false
    readonly property real artRatio: art.status === Image.Ready && art.implicitHeight > 0 ? art.implicitWidth / art.implicitHeight : 0
    readonly property real boxRatio: height > 0 ? (width - 2 * inset) / (height - 2 * inset) : 1
    readonly property bool flat: fitWhole && artRatio > boxRatio
    readonly property bool narrow: artRatio > 0 && ((fitNarrow && artRatio < 1.3) || (fitWhole && artRatio <= boxRatio))
    // (asked only for a narrow picture, once per address: ArtColors keeps it)
    readonly property string edge: (narrow || flat) && typeof artColors !== "undefined"
                                   ? (artColors.version, artColors.colorOf(String(art.source), false)) : ""
    readonly property color placeholderColor: whiteBackground ? "#d6d6d6" : "#2a2a2a"
    readonly property color fill: edge !== "" ? edge : placeholderColor
    // A logo over the art, top centre (Fanart + logo); "" for none.
    property string logo: ""
    // Mythic: a tile of its own, rounded at every corner, the picture inset
    // inside the border and rounded too (as Xbox's Mythic art is).
    readonly property real mythicRadius: vpx(6)
    readonly property real inset: mastered ? Math.round(width * 9 / 200) : 0

    // Placeholder while the art loads (shaped like the art).
    Rectangle {
        anchors.fill: parent; radius: frame.mastered ? frame.mythicRadius : frame.radius
        color: frame.placeholderColor
        Rectangle { visible: !frame.mastered; anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: parent.width / 2; color: parent.color }
    }
    // The art: rounded on the left only (RoundedArt rounds all four, so it
    // reaches past the clip on the right, where its corners are cut off).
    Item {
        anchors.fill: parent; anchors.margins: frame.inset
        clip: true
        Image {
        id: art
            // 0: the source; n: tries[n - 1]
            property int step: 0
            source: step === 0 ? frame.source : (frame.tries[step - 1] || "")
            onStatusChanged: if (status === Image.Error) { frame.artFailed(String(source)); advance(); }
            function advance() {
                if (step < frame.tries.length && frame.tries[step] !== frame.source) step++;
            }
            Connections { target: frame; onSourceChanged: art.step = 0; onTriesChanged: if (art.status === Image.Error) art.advance() }
            visible: false                    // decoder for RoundedArt
            smooth: true
            asynchronous: true
            // Big enough to cover the frame whatever the picture's shape (a
            // portrait box art or wide fanart fits inside 1.6x the frame and
            // still covers it), never under the old 300x214.
            sourceSize { width: Math.max(hrpx(300), Math.ceil(frame.width * 1.6)); height: Math.max(hrpx(214), Math.ceil(frame.height * 1.6)) }
        }
        // Plain: rounded on the left only (reaches past the clip on the
        // right). Mythic: rounded all round, inside the border.
        RoundedArt {
            width: parent.width + (frame.mastered ? 0 : vpx(8)); height: parent.height
            source: art; crop: true; cropY: frame.cropY
            radius: frame.mastered ? vpx(3) : frame.radius
            visible: art.status === Image.Ready && !frame.narrow && !frame.flat
        }
        // fitNarrow, a picture that isn't wide: its edge colour, the picture
        // whole in the middle, a short blend either side.
        Rectangle {
            visible: frame.narrow || frame.flat
            width: parent.width + (frame.mastered ? 0 : vpx(8)); height: parent.height
            radius: frame.mastered ? vpx(3) : frame.radius
            color: frame.fill
        }
        Item {
            visible: frame.narrow
            anchors.centerIn: parent
            height: parent.height
            width: frame.narrow ? Math.min(parent.width, Math.round(height * art.implicitWidth / art.implicitHeight)) : height
            RoundedArt { anchors.fill: parent; source: art; radius: 0 }
            Rectangle {
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                width: Math.ceil(parent.width / 8) + 1
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: frame.fill }
                    GradientStop { position: 1.0; color: Qt.rgba(frame.fill.r, frame.fill.g, frame.fill.b, 0) } }
            }
            Rectangle {
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                width: Math.ceil(parent.width / 8) + 1
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.rgba(frame.fill.r, frame.fill.g, frame.fill.b, 0) }
                    GradientStop { position: 1.0; color: frame.fill } }
            }
        }
        // fitWhole, a picture wider than the frame: whole across the full
        // width, centred, a short blend above and below.
        Item {
            visible: frame.flat
            anchors.centerIn: parent
            width: parent.width
            height: frame.flat ? Math.min(parent.height, Math.round(width / frame.artRatio)) : 0
            RoundedArt { anchors.fill: parent; source: art; radius: 0 }
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: Math.ceil(parent.height / 8) + 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: frame.fill }
                    GradientStop { position: 1.0; color: Qt.rgba(frame.fill.r, frame.fill.g, frame.fill.b, 0) } }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: Math.ceil(parent.height / 8) + 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(frame.fill.r, frame.fill.g, frame.fill.b, 0) }
                    GradientStop { position: 1.0; color: frame.fill } }
            }
        }
    }
    // The game's logo in a corner of the art, over a soft dark wash so it
    // reads on bright fanart: bottom left; top left on a Mythic tile, whose
    // bottom is the star and laurels. (One fixed spot: finding the calmest
    // corner of each picture would mean reading its pixels.)
    Item {
    id: logoBox
        visible: frame.logo !== "" && logoImg.status === Image.Ready
        anchors.fill: parent; anchors.margins: frame.inset
        readonly property bool atTop: frame.mastered
        Rectangle {
            anchors { left: parent.left; right: parent.right }
            y: logoBox.atTop ? 0 : parent.height - height
            height: parent.height * 0.55
            radius: frame.mastered ? vpx(3) : 0
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, logoBox.atTop ? 0.5 : 0) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, logoBox.atTop ? 0 : 0.55) }
            }
        }
        Image {
        id: logoImg
            x: parent.width * 0.07
            y: logoBox.atTop ? parent.height * 0.1 : parent.height - height - parent.height * 0.07
            width: parent.width * 0.62; height: parent.height * 0.3
            source: frame.logo
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            verticalAlignment: logoBox.atTop ? Image.AlignTop : Image.AlignBottom
            asynchronous: true; smooth: true; mipmap: true
            sourceSize { width: hrpx(240); height: hrpx(120) }
        }
    }
    // Mythic: Xbox's whole treatment as one overlay over the art
    // (raEmblems.js mythicFrameArt): the accent band rising from the bottom,
    // the bright border with its fine lines (rounded at every corner), stepped bars up the lower sides, laurels, the faceted
    // star with its back star and glow, and corner sparkles. One SVG,
    // rendered once at this size and shared by every Mythic card.
    Image {
        visible: frame.mastered
        anchors.fill: parent
        source: frame.mastered ? Emb.dataUrl(Emb.mythicFrameArt(theme.accent, "mf",
                                                                200 * frame.mythicRadius / Math.max(1, frame.width),
                                                                200 * frame.height / Math.max(1, frame.width))) : ""
        sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
        smooth: true
    }
}
