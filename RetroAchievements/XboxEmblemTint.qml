// XBSX-Experience – XboxEmblemTint.qml
// The Xbox emblem pictures (assets/images/emblems/xbox: Gamerscore medals,
// the Mythic emblem) are green, the console's stock accent. Like the
// console, and like the theme's own emblems (drawn from the accent), they
// follow your accent color. The files aren't touched: this is one shader
// pass over the picture as it's drawn (an Image's layer.effect).
//
// Every pixel's hue is turned by one angle (XboxEmblems.shiftFor): the
// picture's main hue goes to your accent's, and its own range of hues
// (lighter and darker greens, teal edges) moves round with it. Value is kept. Saturation follows your
// accent's (XboxEmblems.satMul): a gray or very pale accent gives a gray
// or pale emblem, not a vivid one. White and gray pixels (highlights, the
// "G") stay as they are: the change fades in with a pixel's saturation.
// With the stock green accent nothing changes, and the layer isn't used at
// all (XboxEmblems.tintOn).
import QtQuick 2.15

ShaderEffect {
    property variant source
    // The picture's own main hue, in degrees (XboxEmblems.medalHue / mythicHue).
    property real fileHue: 120
    property real shift: xboxEmblems.shiftFor(fileHue)       // in turns (0..1)
    property real satMul: xboxEmblems.satMul
    fragmentShader: "
        varying highp vec2 qt_TexCoord0;
        uniform sampler2D source;
        uniform lowp float qt_Opacity;
        uniform highp float shift;
        uniform highp float satMul;
        highp vec3 rgb2hsv(highp vec3 c) {
            highp vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
            highp vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
            highp vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
            highp float d = q.x - min(q.w, q.y);
            highp float e = 1.0e-6;
            return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
        }
        highp vec3 hsv2rgb(highp vec3 c) {
            highp vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
            highp vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
            return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
        }
        void main() {
            highp vec4 t = texture2D(source, qt_TexCoord0);
            if (t.a < 0.004) { gl_FragColor = t * qt_Opacity; return; }
            highp vec3 hsv = rgb2hsv(clamp(t.rgb / t.a, 0.0, 1.0));     // the layer's texture is premultiplied
            highp float w = smoothstep(0.08, 0.28, hsv.y);              // grays and whites: left alone
            hsv.x = fract(hsv.x + shift * w);
            hsv.y = clamp(hsv.y * mix(1.0, satMul, w), 0.0, 1.0);
            gl_FragColor = vec4(hsv2rgb(hsv) * t.a, t.a) * qt_Opacity;
        }
    "
}
