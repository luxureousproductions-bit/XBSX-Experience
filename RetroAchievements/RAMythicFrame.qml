// XboxOSv2 – RAMythicFrame.qml
// A game's art in a Mythic game's frame (100%: mastered or completed), as
// detailed as Xbox's: the art deepening into your accent at the bottom, a
// bright border with a fine inner line, stepped light bars up the lower
// sides, laurel branches out from the bottom centre, the faceted Mythic star
// (with its back star and glow) over them, and a sparkle in each bottom
// corner. Original shapes in your accent color (raEmblems.js
// mythicFrameArt), not Xbox's artwork. Without `mastered` it's the plain art.
//
// The art sits flush with its card's left edge, rounded on the left like the
// card (`radius`), square on the right; the frame follows the same shape, all
// inside the art's bounds, so nothing hangs off the card.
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

    // Placeholder while the art loads (left-rounded, like the art).
    Rectangle {
        anchors.fill: parent; radius: frame.radius
        color: whiteBackground ? "#d6d6d6" : "#2a2a2a"
        Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: parent.width / 2; color: parent.color }
    }
    // The art: rounded on the left only (RoundedArt rounds all four, so it
    // reaches past the clip on the right, where its corners are cut off).
    Item {
        anchors.fill: parent
        clip: true
        Image {
        id: art
            source: frame.source
            visible: false                    // decoder for RoundedArt
            smooth: true
            asynchronous: true
            sourceSize { width: hrpx(160); height: hrpx(160) }
        }
        RoundedArt {
            width: parent.width + vpx(8); height: parent.height
            source: art; crop: true
            radius: frame.radius
            visible: art.status === Image.Ready
        }
    }
    // Mythic: Xbox's whole treatment as one overlay over the art
    // (raEmblems.js mythicFrameArt): the accent band rising from the bottom,
    // the bright border with its fine inner line (rounded left, square right,
    // like the art), stepped bars up the lower sides, laurels, the faceted
    // star with its back star and glow, and corner sparkles. One SVG,
    // rendered once at this size and shared by every Mythic card.
    Image {
        visible: frame.mastered
        anchors.fill: parent
        source: frame.mastered ? Emb.dataUrl(Emb.mythicFrameArt(theme.accent, "mf", 200 * frame.radius / Math.max(1, frame.width))) : ""
        sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
        smooth: true
    }
}
