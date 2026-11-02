// XboxOSv2 – FavoriteFrame.qml
// The frame a favorited tile wears ("Sovereign"): a lit accent rim, brighter
// at the top, with a thin dark line inside it; light rails along both sides;
// a crest on the top edge (a shield with a gem, swept wings either side);
// a soft glow behind, with Settings › Frame glow. All in your accent.
// Original shapes, after Xbox's machined-metal finishes, not Xbox artwork.
//
// Fill the art's bounds with it and set `radius` to the art's corners: one
// with part "back" at z -1 (glow and rim, behind the art) and one "front"
// (inner line, rails, crest). The crest sits half on the art, so a clipped
// row doesn't cut it off.
//
// Cost: flat rectangles and one SVG image rendered once at its size (every
// favorite of the same size shares it); the glow is two translucent
// rectangles, not a blur.

import QtQuick 2.15

Item {
id: frame

    property real radius: vpx(6)
    // "back" goes behind the art (z -1), "front" over it: the tile makes one
    // of each.
    property string part: "front"
    readonly property bool back: part === "back"

    readonly property color cAccent: theme.accent
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function light(t) { return mixc(cAccent, Qt.rgba(1, 1, 1, 1), t); }
    function dark(t)  { return mixc(cAccent, Qt.rgba(0, 0, 0, 1), t); }
    function hex(c) {
        function h2(v) { var n = Math.round(v * 255); return (n < 16 ? "0" : "") + n.toString(16); }
        return "#" + h2(c.r) + h2(c.g) + h2(c.b);
    }
    readonly property color railC: whiteBackground ? dark(0.15) : Qt.rgba(1, 1, 1, 1)
    readonly property real rimW: Math.max(vpx(2.5), width * 0.022)

    // Behind the art (part "back", z -1 in the tile): the glow, then the
    // rim as a filled shape the art covers, so it can be lit at the top.
    Rectangle {
        visible: frame.back && tileHaloLive
        anchors.fill: parent; anchors.margins: -frame.rimW * 2.6
        radius: frame.radius + frame.rimW * 2.6; color: frame.light(0.35); opacity: 0.16
    }
    Rectangle {
        visible: frame.back && tileHaloLive
        anchors.fill: parent; anchors.margins: -frame.rimW * 1.7
        radius: frame.radius + frame.rimW * 1.7; color: frame.light(0.35); opacity: 0.3
    }
    Rectangle {
        visible: frame.back
        anchors.fill: parent; anchors.margins: -frame.rimW
        radius: frame.radius + frame.rimW
        gradient: Gradient {
            GradientStop { position: 0.0; color: frame.light(0.75) }
            GradientStop { position: 0.3; color: frame.light(0.42) }
            GradientStop { position: 1.0; color: frame.light(0.25) }
        }
    }
    // In front: the thin dark line between rim and art.
    Rectangle {
        visible: !frame.back
        anchors.fill: parent
        radius: frame.radius
        color: "transparent"
        border.width: Math.max(1, vpx(1))
        border.color: frame.dark(0.45)
    }
    // Light rails up both sides.
    Repeater {
        model: frame.back ? 0 : 2
        delegate: Rectangle {
            x: index === 0 ? -frame.rimW : frame.width
            y: frame.height * 0.2
            width: frame.rimW; height: frame.height * 0.6
            radius: width / 2
            gradient: Gradient {
                // White light on Dark; on Light white vanishes, so the rails
                // are a deeper accent there.
                GradientStop { position: 0.0; color: Qt.rgba(frame.railC.r, frame.railC.g, frame.railC.b, 0) }
                GradientStop { position: 0.5; color: Qt.rgba(frame.railC.r, frame.railC.g, frame.railC.b, 0.9) }
                GradientStop { position: 1.0; color: Qt.rgba(frame.railC.r, frame.railC.g, frame.railC.b, 0) }
            }
        }
    }
    // The crest: shield with a gem, swept wings, centred on the top edge.
    Image {
        visible: !frame.back
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.top; verticalCenterOffset: height * 0.18 }
        width: Math.min(parent.width * 0.62, vpx(110)); height: width * 0.4
        sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
        smooth: true
        source: frame.crestUrl
    }
    readonly property string crestUrl: back ? "" : crestSvg()
    function crestSvg() {
        var lt = hex(light(0.75)), md = hex(light(0.35)), ac = hex(cAccent), dk = hex(dark(0.55)), gm = hex(light(0.9));
        var svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 40">'
            + '<defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="' + lt + '"/><stop offset="1" stop-color="' + ac + '"/></linearGradient>'
            + '<linearGradient id="m" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f4f4f4"/><stop offset=".3" stop-color="#8d8d8d"/><stop offset=".55" stop-color="#e2e2e2"/><stop offset="1" stop-color="#6a6a6a"/></linearGradient>'
            + '<radialGradient id="g" cx=".4" cy=".35" r=".7"><stop offset="0" stop-color="#ffffff"/><stop offset=".45" stop-color="' + gm + '"/><stop offset="1" stop-color="' + md + '"/></radialGradient></defs>'
            // Wings: two swept blades each side.
            + '<path d="M35 15 L10 13 L18 19 L1 18 L29 26 Z" fill="url(#a)" stroke="' + dk + '" stroke-width="1"/>'
            + '<path d="M65 15 L90 13 L82 19 L99 18 L71 26 Z" fill="url(#a)" stroke="' + dk + '" stroke-width="1"/>'
            // Shield: metal outline, dark face, accent inner line.
            + '<path d="M33 7 L50 1 L67 7 V24 L50 39 L33 24 Z" fill="#141414" stroke="url(#m)" stroke-width="2.4"/>'
            + '<path d="M37 9.5 L50 5 L63 9.5 V22.5 L50 34.5 L37 22.5 Z" fill="none" stroke="' + md + '" stroke-width="1.1"/>'
            // Gem: a cut diamond with a highlight facet.
            + '<path d="M50 9 L58 19 L50 30 L42 19 Z" fill="url(#g)" stroke="' + dk + '" stroke-width=".8"/>'
            + '<path d="M50 9 L58 19 L50 19 Z" fill="#ffffff" opacity=".35"/>'
            + '</svg>';
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
    }
}
