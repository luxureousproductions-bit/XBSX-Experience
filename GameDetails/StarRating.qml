// Five stars with partial fills (build 297): `value` is 0 to 5 (4.5 draws
// four full stars and one half-filled). Drawn, not a font glyph, so it looks
// the same on every device. The unfilled part of each star is the same
// colour, faint.
import QtQuick 2.15

Item {
id: stars
    property real value: 0
    property real starSize: 16
    property real gap: 3
    property color color: "white"
    property real emptyOpacity: 0.3

    implicitWidth: 5 * starSize + 4 * gap
    implicitHeight: starSize

    onValueChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
    onStarSizeChanged: canvas.requestPaint()

    Canvas {
    id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        function starPath(ctx, x, s) {
            var cx = x + s / 2, cy = s / 2 + s * 0.04, ro = s / 2, ri = ro * 0.45;
            ctx.beginPath();
            for (var k = 0; k < 10; k++) {
                var r = k % 2 === 0 ? ro : ri;
                var a = -Math.PI / 2 + k * Math.PI / 5;
                var px = cx + r * Math.cos(a), py = cy + r * Math.sin(a);
                if (k === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
            }
            ctx.closePath();
        }
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var s = stars.starSize, v = Math.max(0, Math.min(5, stars.value));
            ctx.fillStyle = stars.color;
            for (var i = 0; i < 5; i++) {
                var x = i * (s + stars.gap);
                var f = Math.max(0, Math.min(1, v - i));
                // The empty part, faint
                ctx.globalAlpha = stars.emptyOpacity;
                starPath(ctx, x, s); ctx.fill();
                if (f <= 0) continue;
                // The filled part, clipped to its share of the star's width
                ctx.save();
                ctx.beginPath(); ctx.rect(x, 0, s * f, s + 2); ctx.clip();
                ctx.globalAlpha = 1;
                starPath(ctx, x, s); ctx.fill();
                ctx.restore();
            }
        }
    }
}
