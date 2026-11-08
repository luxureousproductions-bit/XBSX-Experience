// XBSX-Experience – AppSquare.qml
// An imported Android app's icon as a SQUARE tile (build 181). Launcher
// icons come masked (a squircle, a circle) or on a transparent background,
// so drawn alone they leave the plate showing in the tile's corners. Here,
// in one shader pass with no offscreen layer:
//   1. around the icon, each pixel takes the icon's own colour just inside
//      its rim in that direction (a zoomed copy was tried first: its logo
//      peeked into the corners), so a blue squircle makes a blue square;
//   2. where even that is transparent (legacy icons, a glyph on nothing),
//      the plate color (AppColors' measured color) shows instead;
//   3. the icon at its real size goes on top (fgSide px, centred at fgX/fgY).
// The corners are rounded like RoundedArt's. The texture is the Image's own
// (point `source` at an Image kept visible: false, loaded with the theme's
// appIconPx request, so it shares the one cached decode per app).
import QtQuick 2.15

ShaderEffect {
id: fx
    property variant source
    property color plate: "#2b2b2b"
    property real radius: vpx(6)
    // The icon on top: its side and centre, in this item's pixels.
    property real fgSide: Math.min(width, height)
    property real fgX: width / 2
    property real fgY: height / 2
    // How far out from the icon's centre its rim colour is read (0.5 = the
    // edge): inside a circle or squircle's edge, outside most logos.
    property real rimAt: 0.42

    property size itemSize: Qt.size(Math.max(1, width), Math.max(1, height))
    property real r: radius
    property point fgCentre: Qt.point(fgX, fgY)
    property real side: Math.max(1, fgSide)

    readonly property bool failed: status === ShaderEffect.Error && log.length > 0
    onFailedChanged: if (failed) console.warn("AppSquare shader failed:", log)

    fragmentShader: "
        uniform sampler2D source;
        uniform lowp float qt_Opacity;
        uniform highp vec2 itemSize;
        uniform highp float r;
        uniform highp vec2 fgCentre;
        uniform highp float side;
        uniform highp float rimAt;
        uniform lowp vec4 plate;
        varying highp vec2 qt_TexCoord0;
        void main() {
            highp vec2 p = qt_TexCoord0 * itemSize;
            // 1-2: the zoomed icon over the plate (premultiplied colors).
            // The icon's own colour just inside its rim, in the direction
            // of this pixel (so the logo in its middle never shows here),
            // smeared outward to the tile's edge; averaged over three taps
            // along the rim.
            highp vec2 dv = (p - fgCentre) / side;
            highp float len = max(length(dv), 0.0001);
            highp vec2 dir = dv / len;
            highp vec2 tng = vec2(-dir.y, dir.x) * 0.04;
            highp vec2 rim = vec2(0.5) + dir * rimAt;
            lowp vec4 b = (texture2D(source, clamp(rim, 0.0, 1.0))
                         + texture2D(source, clamp(rim + tng, 0.0, 1.0))
                         + texture2D(source, clamp(rim - tng, 0.0, 1.0))) / 3.0;
            lowp vec3 base = plate.rgb * (1.0 - b.a) + b.rgb;
            // 3: the icon at its size.
            highp vec2 fu = vec2(0.5) + (p - fgCentre) / side;
            lowp vec4 f = (fu.x >= 0.0 && fu.x <= 1.0 && fu.y >= 0.0 && fu.y <= 1.0) ? texture2D(source, fu) : vec4(0.0);
            lowp vec3 col = base * (1.0 - f.a) + f.rgb;
            // Rounded corners, one pixel of anti-aliasing.
            highp vec2 q = abs(p - itemSize * 0.5) - (itemSize * 0.5 - vec2(r));
            highp float d = length(max(q, vec2(0.0))) - r;
            lowp float a = 1.0 - smoothstep(-0.5, 0.5, d);
            gl_FragColor = vec4(col, 1.0) * (a * qt_Opacity);
        }
    "
}
