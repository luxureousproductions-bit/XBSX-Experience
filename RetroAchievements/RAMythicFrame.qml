// XboxOSv2 – RAMythicFrame.qml
// Game art in the frame a Mythic game gets (100%), after the Xbox Series
// "Mythic" frame: a bright accent rim and a dark inner line,
// the detailed Mythic star inside the frame at the bottom, and a sparkle in
// each bottom corner. Original shapes in your
// accent color (raEmblems.js: mythicMini, sparkle), not Xbox's artwork.
// Without `mastered` it's the plain art.
//
// The art sits flush with its card's left edge, rounded on the left like the
// card (`radius`), square on the right; the rim is drawn inside the art's
// bounds so nothing hangs off the card (no outer glow: the mastered card's
// accent warmth carries that).
//
// Cost: flat rectangles, one RoundedArt (no offscreen layer) and three SVG
// images, each rendered once at its size (identical frames share them).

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
    readonly property real rimW: mastered ? vpx(4) : 0
    readonly property color cAccent: theme.accent
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function light(t) { return mixc(cAccent, Qt.rgba(1, 1, 1, 1), t); }

    // Placeholder while the art loads (left-rounded, like the art).
    Rectangle {
        anchors.fill: parent; radius: frame.radius
        color: whiteBackground ? "#d6d6d6" : "#2a2a2a"
        Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: parent.width / 2; color: parent.color }
    }
    Gradient {
    id: rimGrad
        GradientStop { position: 0.0; color: frame.light(0.7) }
        GradientStop { position: 1.0; color: frame.light(0.35) }
    }
    // Mythic: the rim, inside the art's bounds (nothing hangs off the card),
    // brighter at the top; square on the right like the art.
    Rectangle {
    id: rim
        visible: frame.mastered
        anchors.fill: parent; radius: frame.radius
        gradient: rimGrad
        Rectangle {
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
            width: parent.width / 2
            gradient: rimGrad
        }
    }
    // The art: rounded on the left only (RoundedArt rounds all four, so it
    // reaches past the clip on the right, where its corners are cut off).
    Item {
    id: artBox
        anchors.fill: parent; anchors.margins: frame.rimW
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
            radius: frame.mastered ? vpx(2) : frame.radius
            visible: art.status === Image.Ready
        }
        // Mythic: a thin dark line inside the rim.
        Rectangle {
            visible: frame.mastered
            anchors.fill: parent; anchors.rightMargin: -vpx(8)
            radius: vpx(2); color: "transparent"
            border.width: Math.max(1, vpx(1)); border.color: frame.mixc(frame.cAccent, Qt.rgba(0, 0, 0, 1), 0.4)
        }
        // A dark wash along the bottom so the star reads over any art.
        Rectangle {
            visible: frame.mastered
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * 0.3
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0) }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
            }
        }
        // The Mythic star, inside at the bottom: the header's detailed star
        // (raEmblems.js mythicMini), smaller, over the dark wash.
        Image {
            visible: frame.mastered
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: parent.height * 0.03 }
            width: parent.width * 0.34; height: width
            source: frame.mastered ? Emb.dataUrl(Emb.mythicMini(theme.accent, "mf")) : ""
            sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
            smooth: true
        }
        // Sparkles in the bottom corners.
        Repeater {
            model: frame.mastered ? 2 : 0
            delegate: Image {
                width: artBox.width * 0.13; height: width
                x: index === 0 ? artBox.width * 0.05 : artBox.width * 0.95 - width
                y: artBox.height * 0.72
                source: Emb.dataUrl(Emb.sparkle(theme.accent))
                sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
                smooth: true
            }
        }
    }
}
