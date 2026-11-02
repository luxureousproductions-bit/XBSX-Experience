// XboxOSv2 – FavoriteFrame.qml
// The frame a favorited tile wears: a lit accent border (with a brighter
// glint along the top edge), a thin dark line inside it, a soft glow ring
// with Settings › Frame glow, and two sparkles on the border, one upper left
// and one lower right. All in your accent color.
//
// Outlines only, by design: nothing is drawn inside the art's bounds. A
// tile's video preview plays BEHIND the tile while the art fades out, so any
// filled shape back there (the first version's rim and glow were) covered it.
//
// Fill the art's bounds with it and set `radius` to the art's corners. Cost:
// a few bordered rectangles and one small SVG, built only for favorites.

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
    // Sparkles on the border: upper left and lower right.
    Repeater {
        model: 2
        delegate: Image {
            width: Math.max(vpx(16), frame.width * 0.11); height: width
            x: (index === 0 ? -frame.rimW / 2 : frame.width + frame.rimW / 2) - width / 2
            y: (index === 0 ? frame.height * 0.2 : frame.height * 0.82) - height / 2
            source: frame.sparkleUrl
            sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
            smooth: true
        }
    }
    // A four-point star with a soft halo, white at the heart.
    readonly property string sparkleUrl: {
        var halo = hex(light(0.5));
        var svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-10 -10 20 20">'
            + '<defs><radialGradient id="h"><stop offset="0" stop-color="#ffffff"/>'
            + '<stop offset=".35" stop-color="' + halo + '" stop-opacity=".75"/>'
            + '<stop offset="1" stop-color="' + halo + '" stop-opacity="0"/></radialGradient></defs>'
            + '<circle r="6" fill="url(#h)"/>'
            + '<path d="M0,-10 Q1.2,-1.2 10,0 Q1.2,1.2 0,10 Q-1.2,1.2 -10,0 Q-1.2,-1.2 0,-10Z" fill="#ffffff"/>'
            + '</svg>';
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
    }
}
