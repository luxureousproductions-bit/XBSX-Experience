// XboxOSv2 – RAMythicFrame.qml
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
    property bool   mastered: false
    // The card's corner radius: the art sits flush with the card's left edge,
    // so its left corners follow the card's and its right corners are square
    // where it meets the rest of the panel, as one piece (Xbox).
    property real   radius: vpx(4)
    // Where the crop keeps the picture vertically (RoundedArt cropY):
    // 0 = the top, for box art, whose title is at the top.
    property real   cropY: 0.5
    // Mythic: a tile of its own, rounded at every corner, the picture inset
    // inside the border and rounded too (as Xbox's Mythic art is).
    readonly property real mythicRadius: vpx(6)
    readonly property real inset: mastered ? Math.round(width * 9 / 200) : 0

    // Placeholder while the art loads (shaped like the art).
    Rectangle {
        anchors.fill: parent; radius: frame.mastered ? frame.mythicRadius : frame.radius
        color: whiteBackground ? "#d6d6d6" : "#2a2a2a"
        Rectangle { visible: !frame.mastered; anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: parent.width / 2; color: parent.color }
    }
    // The art: rounded on the left only (RoundedArt rounds all four, so it
    // reaches past the clip on the right, where its corners are cut off).
    Item {
        anchors.fill: parent; anchors.margins: frame.inset
        clip: true
        Image {
        id: art
            source: frame.source
            visible: false                    // decoder for RoundedArt
            smooth: true
            asynchronous: true
            sourceSize { width: hrpx(160); height: hrpx(214) }
        }
        // Plain: rounded on the left only (reaches past the clip on the
        // right). Mythic: rounded all round, inside the border.
        RoundedArt {
            width: parent.width + (frame.mastered ? 0 : vpx(8)); height: parent.height
            source: art; crop: true; cropY: frame.cropY
            radius: frame.mastered ? vpx(3) : frame.radius
            visible: art.status === Image.Ready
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
