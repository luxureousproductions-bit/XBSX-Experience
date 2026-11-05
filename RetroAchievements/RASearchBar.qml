// XBSX-Experience – RASearchBar.qml
// The search field that slides out of a Search button on the RA pages
// (Gaming: games, Progress: achievements), as on the console: a white field
// with the accent ring, and a soft accent glow around it with Settings ›
// Frame glow. It grows leftward from its right anchor up to `maxWidth`;
// the host passes a maxWidth that stops it short of the sort-direction
// button, so it never covers it.

import QtQuick 2.15

Item {
id: bar

    property bool open: false
    property string query: ""
    property string placeholder: "Search"
    property real maxWidth: vpx(440)

    width: open ? Math.max(0, maxWidth) : 0
    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    visible: width > 0

    readonly property color cAccent: theme.accent
    function light(t) { return Qt.rgba(cAccent.r + (1 - cAccent.r) * t, cAccent.g + (1 - cAccent.g) * t, cAccent.b + (1 - cAccent.b) * t, 1); }

    // The glow: two soft rings outside the field (no blur pass).
    Rectangle {
        visible: tileHaloLive && bar.open
        anchors.fill: field; anchors.margins: -vpx(8)
        radius: vpx(10); color: "transparent"
        border.width: vpx(6); border.color: bar.light(0.35); opacity: 0.18
    }
    Rectangle {
        visible: tileHaloLive && bar.open
        anchors.fill: field; anchors.margins: -vpx(4)
        radius: vpx(7); color: "transparent"
        border.width: vpx(4); border.color: bar.light(0.35); opacity: 0.4
    }
    Rectangle {
    id: field
        anchors.fill: parent
        clip: true
        radius: vpx(3)
        color: "white"
        border.width: vpx(3); border.color: theme.accent
        Text {
            anchors { left: parent.left; leftMargin: vpx(18); right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
            elide: Text.ElideLeft
            text: bar.query !== "" ? bar.query : bar.placeholder
            color: bar.query !== "" ? "#111111" : "#6b6b6b"
            font.family: bodyFont.name; font.pixelSize: fpx(17)
        }
    }
}
