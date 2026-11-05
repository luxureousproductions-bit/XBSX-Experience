// XBSX-Experience
// Tile art with rounded corners, drawn WITHOUT an offscreen layer.
//
// The old way (layer.enabled + OpacityMask) renders the tile into its own
// texture, renders a rounded rectangle into a second one, then draws a third
// pass combining them. Two extra textures per tile, allocated again for every
// tile the grid creates while scrolling.
//
// This reads the Image's own texture directly and fades the corners in the
// same single draw the image needed anyway. Nothing offscreen, nothing extra
// to allocate.
//
// Usage: keep the Image (visible: false) as the decoder, point `source` at it,
// and put this where the Image was. Video is never routed through here.
//
// If the shader fails to compile on some GPU, `failed` turns true; the tiles
// watch for that and fall back to the old mask, so the art never disappears.

import QtQuick 2.15

ShaderEffect {
id: fx

    // The Image to draw. Its texture is used as-is (no copy, no layer).
    property variant source
    // Corner radius, measured in the FRAME this art sits in.
    property real radius: vpx(12)
    // How far the art sits inside that frame on every side. The game tile's
    // art is inset 2px inside a frame rounded at 12px, so its corners follow
    // the frame's curve exactly, as the old mask did.
    property real inset: 0
    // true  = PreserveAspectCrop (the texture is cropped to this item's shape)
    // false = the texture fills this item exactly (PreserveAspectFit callers
    //         size this item to the painted area)
    property bool crop: false
    // Where a crop keeps the picture, top to bottom: 0.5 the middle (the
    // default), 0 the top (box art: its title is at the top).
    property real cropY: 0.5
    // "Widescreen patch" for a square picture in a wider item (RA badges on
    // Progress): the picture whole, full height, in the middle, and its
    // outermost pixel columns stretched outward to fill the sides. Nothing
    // is warped. Off: the usual fill / crop.
    property bool stretchEdges: false

    // Uniforms
    property size itemSize: Qt.size(Math.max(1, width), Math.max(1, height))
    property real r: radius
    property real ins: inset
    property real anchorY: cropY
    property real stretch: stretchEdges ? 1 : 0
    // Where the stretched columns sample: 2.5 texels in from the edge, so a
    // badge's thin rim (1-2 px) isn't what fills the sides.
    property real halfTexel: (source && source.implicitWidth > 0) ? 2.5 / source.implicitWidth : 0.04
    // Fraction of the texture visible on each axis.
    property size frac: {
        if (!crop || !source) return Qt.size(1, 1);
        var iw = Math.max(1, source.implicitWidth), ih = Math.max(1, source.implicitHeight);
        var w = Math.max(1, width), h = Math.max(1, height);
        var s = Math.max(w / iw, h / ih);
        return Qt.size(Math.min(1, w / (iw * s)), Math.min(1, h / (ih * s)));
    }

    // A REAL failure. Qt 5.15 also reports Error, with an EMPTY log, for a
    // shader that compiled fine: when the renderer batches the effect it
    // compiles through its own path (qsgbatchrenderer.cpp, prepareMaterial),
    // which skips the step that records success. A genuine compile or link
    // failure always carries a log, so only that counts. (Relay checks the
    // same way.) Tiles watch this, not status, to fall back to the old mask.
    readonly property bool failed: status === ShaderEffect.Error && log.length > 0
    onFailedChanged: if (failed) console.warn("RoundedArt shader failed:", log)

    fragmentShader: "
        uniform sampler2D source;
        uniform lowp float qt_Opacity;
        uniform highp vec2 itemSize;
        uniform highp float r;
        uniform highp float ins;
        uniform highp vec2 frac;
        uniform highp float anchorY;
        uniform highp float stretch;
        uniform highp float halfTexel;
        varying highp vec2 qt_TexCoord0;

        void main() {
            highp vec2 uv = vec2(0.5) + (qt_TexCoord0 - vec2(0.5)) * frac;
            uv.y = anchorY * (1.0 - frac.y) + qt_TexCoord0.y * frac.y;
            if (stretch > 0.5) {
                // The square's width as a share of the item's; outside it,
                // clamp to the edge column.
                highp float s = itemSize.y / itemSize.x;
                highp float u = (qt_TexCoord0.x - (1.0 - s) * 0.5) / s;
                uv.y = qt_TexCoord0.y;
                if (u >= 0.0 && u <= 1.0) {
                    uv.x = u;                       // the badge itself
                } else {
                    // Beside it: the column just inside its rim, averaged
                    // over a short stretch of height (9 taps), so a drawn
                    // frame's tick marks melt into smooth color instead of
                    // streaking; a little darker toward the outer edge.
                    highp float ex = (u < 0.0) ? halfTexel : 1.0 - halfTexel;
                    lowp vec4 acc = vec4(0.0);
                    for (int i = -4; i <= 4; i++)
                        acc += texture2D(source, vec2(ex, clamp(uv.y + float(i) * 0.022, 0.0, 1.0)));
                    highp float far = (u < 0.0) ? -u : u - 1.0;       // 0 at the badge, ~0.4 at the panel's edge
                    lowp vec4 side = acc / 9.0 * (1.0 - 0.35 * clamp(far / 0.4, 0.0, 1.0));
                    side.a = 1.0;
                    highp vec2 frameS = itemSize + vec2(2.0 * ins);
                    highp vec2 pS = qt_TexCoord0 * itemSize + vec2(ins);
                    highp vec2 qS = abs(pS - frameS * 0.5) - (frameS * 0.5 - vec2(r));
                    highp float dS = length(max(qS, vec2(0.0))) - r;
                    gl_FragColor = side * ((1.0 - smoothstep(-0.5, 0.5, dS)) * qt_Opacity);
                    return;
                }
            }
            lowp vec4 c = texture2D(source, uv);

            // Distance to the frame's rounded edge, in pixels.
            highp vec2 frame = itemSize + vec2(2.0 * ins);
            highp vec2 p = qt_TexCoord0 * itemSize + vec2(ins);
            highp vec2 q = abs(p - frame * 0.5) - (frame * 0.5 - vec2(r));
            highp float d = length(max(q, vec2(0.0))) - r;

            // One pixel of anti-aliasing, like the mask's smooth edge.
            lowp float a = 1.0 - smoothstep(-0.5, 0.5, d);
            gl_FragColor = c * (a * qt_Opacity);
        }
    "
}
