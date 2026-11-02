// XboxOSv2 – RAMythicFrame.qml
// Game art in the frame a Mythic game gets (100%), after the Xbox Series
// "Mythic" frame: a bright accent rim with a soft glow and a dark inner line,
// the detailed Mythic star inside the frame at the bottom, and a sparkle in
// each bottom corner. Original shapes in your
// accent color (raEmblems.js: mythicMini, sparkle), not Xbox's artwork.
// Without `mastered` it's the plain art.
//
// Cost: flat rectangles plus three SVG images, each rendered once at its
// size (identical frames share them); the glow is two translucent
// rectangles, not a blur.

import QtQuick 2.15
import "raEmblems.js" as Emb

Item {
id: frame

    property string source: ""
    property bool   mastered: false
    readonly property color cAccent: theme.accent
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function light(t) { return mixc(cAccent, Qt.rgba(1, 1, 1, 1), t); }

    // Glow: two soft halos behind the rim.
    Rectangle {
        visible: frame.mastered
        anchors.fill: parent; anchors.margins: -vpx(9)
        radius: vpx(10); color: frame.light(0.35); opacity: 0.18
    }
    Rectangle {
        visible: frame.mastered
        anchors.fill: parent; anchors.margins: -vpx(6)
        radius: vpx(8); color: frame.light(0.35); opacity: 0.35
    }
    // Rim, brighter at the top, then a thin dark line inside it.
    Rectangle {
        visible: frame.mastered
        anchors.fill: parent; anchors.margins: -vpx(5)
        radius: vpx(8)
        gradient: Gradient {
            GradientStop { position: 0.0; color: frame.light(0.7) }
            GradientStop { position: 1.0; color: frame.light(0.35) }
        }
    }
    Rectangle {
        anchors.fill: parent; anchors.margins: frame.mastered ? -vpx(1.5) : 0
        radius: vpx(5); color: frame.mastered ? frame.mixc(frame.cAccent, Qt.rgba(0, 0, 0, 1), 0.4) : (whiteBackground ? "#d6d6d6" : "#2a2a2a")
    }
    Image {
    id: art
        anchors.fill: parent
        source: frame.source
        fillMode: Image.PreserveAspectCrop
        smooth: true
        asynchronous: true
        sourceSize { width: hrpx(128); height: hrpx(128) }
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
    // The Mythic star, inside the frame at the bottom: the header's detailed
    // star (raEmblems.js mythicMini), smaller, over the dark wash.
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
            width: frame.width * 0.13; height: width
            x: index === 0 ? frame.width * 0.05 : frame.width * 0.95 - width
            y: frame.height * 0.72
            source: Emb.dataUrl(Emb.sparkle(theme.accent))
            sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
            smooth: true
        }
    }
}
