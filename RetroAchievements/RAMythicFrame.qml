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
    // A logo over the art, top centre (Fanart + logo); "" for none.
    property string logo: ""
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
            sourceSize { width: hrpx(300); height: hrpx(214) }   // fits portrait box art and wide fanart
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
    // The game's logo, top centre over the art, with a soft dark wash behind
    // so it reads over bright fanart.
    Item {
        visible: frame.logo !== "" && logoImg.status === Image.Ready
        anchors.fill: parent; anchors.margins: frame.inset
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: parent.height * 0.5
            radius: frame.mastered ? vpx(3) : 0
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.45) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0) }
            }
        }
        Image {
        id: logoImg
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * (frame.mastered ? 0.1 : 0.07) }
            width: parent.width * 0.8; height: parent.height * 0.36
            source: frame.logo
            fillMode: Image.PreserveAspectFit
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
