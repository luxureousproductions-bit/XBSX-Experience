// XBSX-Experience – ArtColors.qml
// One colour for a picture, taken from its outer edges, as the console's
// Social page does: the band or card behind a picture is filled with it, so
// the picture seems to carry on into its surroundings.
//
// Worked out ONCE per picture address and kept for the session (never per
// frame or per refresh). The way AppColors does it, which is known to work
// in Pegasus' Qt on Android: a probe loads the picture (XImg, so an Xbox
// address goes through the same fallback chain as everywhere), grabToImage
// shrinks it to 16x16, and a Canvas reads those pixels:
//   - the average of the left column and of the right column;
//   - when those two differ a lot, the average of the whole picture.
// colorOf(url, wide) answers "#rrggbb", or "" while it is being worked out
// or when the picture can't be read (callers then keep their normal
// colour). Bind to `version` to hear about new answers. One at a time.

import QtQuick 2.15

Item {
id: svc
    // Off screen, but visible and opaque: grabToImage renders the probe
    // through its own opacity, and a Canvas only paints inside a window.
    x: -4096; y: -4096
    width: 16; height: 16

    property int version: 0
    property var cache: ({})           // url -> "#rrggbb", or "" (couldn't be read)
    property int kept: 0
    property var queue: []
    property var queued: ({})
    property string current: ""
    property bool currentWide: false
    property string grab: ""           // the 16x16 grab of the current picture

    function colorOf(url, wide) {
        url = String(url || "");
        if (url === "") return "";
        var hit = cache[url];
        if (hit !== undefined) return hit;
        if (!queued[url]) {
            queued[url] = true;
            queue.push({ u: url, w: !!wide });
            if (current === "") next.restart();
        }
        return "";
    }
    // Is this colour light enough that white text on it needs help?
    function isLight(hex) {
        var h = String(hex).replace("#", "");
        if (h.length !== 6) return false;
        var r = parseInt(h.substr(0, 2), 16), g = parseInt(h.substr(2, 2), 16), b = parseInt(h.substr(4, 2), 16);
        return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255 > 0.6;
    }

    Timer {
    id: next
        interval: 16
        onTriggered: {
            if (svc.current !== "" || svc.queue.length === 0) return;
            var q = svc.queue.shift();
            svc.currentWide = q.w;
            svc.current = q.u;
            watchdog.restart();
        }
    }
    // A picture that never arrives doesn't hold up the queue.
    Timer {
    id: watchdog
        interval: 8000
        onTriggered: if (svc.current !== "") svc.finish(svc.current, "")
    }

    // The picture, asked for at the size the feed cards ask for it, so a
    // picture already on screen is not fetched or decoded a second time.
    XImg {
    id: probe
        width: 16; height: 16
        want: svc.current
        sourceSize: svc.currentWide ? Qt.size(460, 0) : Qt.size(64, 64)
        fillMode: Image.Stretch
        smooth: true
        onStatusChanged: if (status === Image.Ready && svc.current !== "" && want === svc.current) sample()
        // (XImg has run out of addresses to try)
        onStepChanged: if (svc.current !== "" && want === svc.current && step >= forms.length) svc.finish(svc.current, "")
        function sample() {
            var src = svc.current;
            if (!grabToImage(function(res) {
                    if (svc.current !== src) return;
                    // The result object is deleted after this callback; the
                    // Canvas keeps the pixmap alive by its url. The grab is
                    // already in Qt's image cache, so loadImage is immediate
                    // and imageLoaded never fires: paint now.
                    svc.grab = String(res.url);
                    cv.loadImage(svc.grab);
                    if (cv.isImageLoaded(svc.grab)) cv.requestPaint();
                }, Qt.size(16, 16)))
                svc.finish(src, "");
        }
    }

    function finish(src, hex) {
        watchdog.stop();
        // (kept for the session; a long session starts over rather than grow without end)
        if (kept >= 600) { cache = ({}); queued = ({}); kept = 0; }
        var c = cache;
        c[src] = hex;
        cache = c;
        kept++;
        console.log("[artcolors] " + src + " -> " + (hex === "" ? "none" : hex));
        current = "";
        version++;
        if (grab !== "") { if (cv.isImageLoaded(grab)) cv.unloadImage(grab); grab = ""; }
        if (queue.length) next.restart();
    }

    Canvas {
    id: cv
        width: 16; height: 16
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        onImageLoaded: if (svc.grab !== "" && isImageLoaded(svc.grab)) requestPaint()
        onPaint: {
            var src = svc.current, g = svc.grab;
            if (src === "" || g === "") return;
            if (isImageError(g)) { svc.finish(src, ""); return; }
            if (!isImageLoaded(g)) return;
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, 16, 16);
            ctx.drawImage(g, 0, 0, 16, 16);
            svc.finish(src, svc.measure(ctx.getImageData(0, 0, 16, 16).data));
        }
    }

    // Pixels (RGBA, 16x16) -> "#rrggbb", or "" when nothing opaque is there.
    function measure(d) {
        var n = 16;
        function avg(x0, x1) {
            var r = 0, g = 0, b = 0, c = 0;
            for (var y = 0; y < n; y++)
                for (var x = x0; x <= x1; x++) {
                    var i = (y * n + x) * 4;
                    if (d[i + 3] < 200) continue;
                    r += d[i]; g += d[i + 1]; b += d[i + 2]; c++;
                }
            return c ? { r: r / c, g: g / c, b: b / c, n: c } : null;
        }
        function hex(v) {
            function h(x) { var s = Math.max(0, Math.min(255, Math.round(x))).toString(16); return s.length < 2 ? "0" + s : s; }
            return "#" + h(v.r) + h(v.g) + h(v.b);
        }
        var l = avg(0, 0), r = avg(n - 1, n - 1), all = avg(0, n - 1);
        if (!all) return "";
        if (!l || !r) return hex(all);
        var dr = l.r - r.r, dg = l.g - r.g, db = l.b - r.b;
        // The two edges are different colours: neither would match both sides.
        if (Math.sqrt(dr * dr + dg * dg + db * db) > 70) return hex(all);
        return hex({ r: (l.r + r.r) / 2, g: (l.g + r.g) / 2, b: (l.b + r.b) / 2 });
    }
}
