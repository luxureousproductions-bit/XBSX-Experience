// XBSX-Experience – FavoriteFrame.qml
// The frame a favorited tile wears: a lit accent border (with a brighter
// glint along the top edge), a thin dark line inside it, and a soft glow
// ring with Settings › Frame glow. All in your accent color. (It had two
// sparkles on the border; the focus frame overlapped them, so they're gone.)
//
// Outlines only, by design: nothing is drawn inside the art's bounds. A
// tile's video preview plays BEHIND the tile while the art fades out, so any
// filled shape back there (the first version's rim and glow were) covered it.
//
// Fill the art's bounds with it and set `radius` to the art's corners. Cost:
// a few bordered rectangles, built only for favorites.

import QtQuick 2.15

Item {
id: frame

    property real radius: vpx(6)

    readonly property color cAccent: theme.accent
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function light(t) { return mixc(cAccent, Qt.rgba(1, 1, 1, 1), t); }
    function dark(t)  { return mixc(cAccent, Qt.rgba(0, 0, 0, 1), t); }
    function hex(c) {
        function h2(v) { var n = Math.round(v * 255); return (n < 16 ? "0" : "") + n.toString(16); }
        return "#" + h2(c.r) + h2(c.g) + h2(c.b);
    }
    readonly property real rimW: Math.max(vpx(2.5), width * 0.02)

    // Glow: two soft rings outside the border (Frame glow).
    Rectangle {
        visible: tileHaloLive
        anchors.fill: parent; anchors.margins: -frame.rimW * 3
        radius: frame.radius + frame.rimW * 3
        color: "transparent"; border.width: frame.rimW * 1.4; border.color: frame.light(0.35)
        opacity: 0.16
    }
    Rectangle {
        visible: tileHaloLive
        anchors.fill: parent; anchors.margins: -frame.rimW * 2
        radius: frame.radius + frame.rimW * 2
        color: "transparent"; border.width: frame.rimW * 1.2; border.color: frame.light(0.35)
        opacity: 0.32
    }
    // The border.
    Rectangle {
        anchors.fill: parent; anchors.margins: -frame.rimW
        radius: frame.radius + frame.rimW
        color: "transparent"
        border.width: frame.rimW
        border.color: frame.light(0.4)
    }
    // A brighter glint along the top edge, fading out toward the corners.
    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: -frame.rimW }
        width: parent.width * 0.7; height: frame.rimW
        radius: height / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.85) }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0) }
        }
    }
    // The thin dark line between border and art.
    Rectangle {
        anchors.fill: parent
        radius: frame.radius
        color: "transparent"
        border.width: Math.max(1, vpx(1))
        border.color: frame.dark(0.45)
    }
}
