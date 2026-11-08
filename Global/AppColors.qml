// XBSX-Experience – AppColors.qml
// The plate color behind an app's icon, as on Xbox, where an app tile is its
// brand color with the logo centred on it.
//
// Worked out ONCE per icon and kept: a probe Image loads the icon with the
// theme-wide request (appIconPx, Fit: the SAME cache entry the tiles and the
// drawer use, so this costs no extra decode, and on Android no extra round
// trip through Pegasus' icon provider), grabToImage shrinks it to 24x24, and
// a Canvas reads those pixels and finds
//   - the icon's own background: the commonest color in a ring just inside
//     its edge (an Android icon is a circle or squircle on its brand color).
//     When that ring is one flat color, the plate takes it and the tile can
//     show the icon's middle on it with no visible edge ("uniform").
//   - otherwise (a transparent legacy icon, a gradient, a picture): the
//     icon's commonest opaque color, darkened enough for white text, and
//     the whole icon is shown on it.
// Results are cached in memory and saved to api.memory ("App colors"), so a
// restart has them all at once. Icons are measured one at a time and only
// when a tile asks; tiles show a neutral plate until then.
// A tile reads plateOf(src) and binds to `version` to hear about new ones.
//
// (It used to Canvas.loadImage() each icon: that is its own cache entry, so
// every app was fetched and decoded a second time, at full size.)

import QtQuick 2.15

Item {
id: svc
    // Off screen, but visible and opaque: grabToImage renders the probe
    // through its own opacity, and a Canvas only paints inside a window.
    x: -4096; y: -4096
    width: 24; height: 24

    property int version: 0
    // src -> { c: "#rrggbb", u: bool (uniform background), light: bool,
    //         rim: "#rrggbb" (build 183: the average of the icon's rim, the
    //         one colour its tile is filled with) }
    property var cache: ({})
    property var queue: []
    property var queued: ({})
    property string current: ""
    // "2": entries carry the rim colour (build 183); "3": a white edge
    // makes a white tile (build 184). Older keys' entries are measured
    // again, once.
    readonly property string memKey: "App colors 3"

    // Apps whose tile colour is fixed, whatever their icon measures: package
    // -> colour. Google's multicolour icons sit on white. Matched against
    // the icon's path (an Android icon's path carries its package name).
    // Add a line to extend it.
    readonly property var overrides: ({
        "com.android.chrome": "#ffffff",
        "com.android.vending": "#ffffff",            // Play Store
        "com.google.android.youtube": "#ffffff",
        "com.google.android.gm": "#ffffff"           // Gmail
    })
    function overrideOf(src) {
        for (var pkg in overrides) {
            var at = src.indexOf(pkg);
            // The package whole: "com.android.chrome" not "...chromecast".
            if (at >= 0 && !/[A-Za-z0-9_]/.test(src.charAt(at + pkg.length))) return overrides[pkg];
        }
        return "";
    }
    // The entry with its override applied and rl (is the tile colour light,
    // so its text goes dark).
    function settle(src, e) {
        var o = overrideOf(String(src));
        if (o !== "") e.rim = o;
        e.rl = lightOf(e.rim || e.c);
        return e;
    }
    function lightOf(hex) {
        var h = String(hex).replace("#", "");
        if (h.length !== 6) return false;
        var r = parseInt(h.substr(0, 2), 16), g = parseInt(h.substr(2, 2), 16), b = parseInt(h.substr(4, 2), 16);
        return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255 > 0.6;
    }

    Component.onCompleted: {
        var saved = api.memory.has(memKey) ? api.memory.get(memKey) : null;
        if (saved && typeof saved === "object") {
            var c = {};
            for (var k in saved) {
                var v = String(saved[k]).split("|");
                if (v[0]) c[k] = settle(k, { c: v[0], u: v[1] === "1", light: v[2] === "1", rim: v[3] || v[0] });
            }
            cache = c;
        }
    }

    // The plate for an icon, or null while it's being measured (the tile
    // shows a neutral plate meanwhile). Cheap: one lookup.
    function plateOf(src) {
        if (!src) return null;
        var hit = cache[src];
        if (hit) return hit;
        if (!queued[src]) { queued[src] = true; queue.push(src); if (current === "") next.restart(); }
        return null;
    }

    Timer {
    id: next
        interval: 16
        onTriggered: {
            if (svc.current !== "" || svc.queue.length === 0) return;
            svc.current = svc.queue.shift();
            watchdog.restart();
            if (probe.source == svc.current) probe.sample(); else probe.source = svc.current;
        }
    }
    // An icon that never loads (bad path, provider error) is given the
    // neutral plate rather than holding up the queue.
    Timer {
    id: watchdog
        interval: 3000
        onTriggered: if (svc.current !== "") svc.finish(svc.current, null)
    }

    // The icon, loaded exactly as the tiles load it.
    Image {
    id: probe
        width: 24; height: 24
        sourceSize { width: appIconPx; height: appIconPx }
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: true
        onStatusChanged: {
            if (source != svc.current) return;
            if (status === Image.Ready) sample();
            else if (status === Image.Error) svc.finish(svc.current, null);
        }
        function sample() {
            var src = svc.current;
            if (!grabToImage(function(res) {
                    if (svc.current !== src) return;
                    // The result object is deleted after this callback;
                    // the Canvas keeps the pixmap alive by its url. The grab
                    // is already in Qt's image cache, so loadImage is
                    // immediate and imageLoaded never fires: paint now.
                    svc.grab = String(res.url);
                    cv.loadImage(svc.grab);
                    if (cv.isImageLoaded(svc.grab)) cv.requestPaint();
                }, Qt.size(24, 24)))
                svc.finish(src, null);
        }
    }
    property string grab: ""           // the 24x24 grab of the current icon

    function finish(src, res) {
        watchdog.stop();
        var c = cache;
        var e = res || { c: "#2b2b2b", u: false, light: false };
        var measured = e.rim || e.c;
        c[src] = settle(src, e);
        console.log("[appcolors] " + src + " rim " + measured + (c[src].rim !== measured ? " -> override " + c[src].rim : ""));
        cache = c;
        current = "";
        version++;
        if (grab !== "") { if (cv.isImageLoaded(grab)) cv.unloadImage(grab); grab = ""; }
        if (queue.length) next.restart();
        else save.restart();
    }

    // One write once the queue drains (every api.memory.set rewrites the
    // whole settings file).
    Timer {
    id: save
        interval: 1500
        onTriggered: {
            var out = {};
            for (var k in svc.cache) {
                var v = svc.cache[k];
                out[k] = v.c + "|" + (v.u ? "1" : "0") + "|" + (v.light ? "1" : "0") + "|" + (v.rim || v.c);
            }
            api.memory.set(svc.memKey, out);
        }
    }

    Canvas {
    id: cv
        width: 24; height: 24
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        onImageLoaded: if (svc.grab !== "" && isImageLoaded(svc.grab)) requestPaint()
        onPaint: {
            var src = svc.current, g = svc.grab;
            if (src === "" || g === "") return;
            if (isImageError(g)) { svc.finish(src, null); return; }
            if (!isImageLoaded(g)) return;
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, 24, 24);
            ctx.drawImage(g, 0, 0, 24, 24);
            svc.finish(src, svc.measure(ctx.getImageData(0, 0, 24, 24).data));
        }
    }

    // Pixels (RGBA, 24x24) -> plate. Colors are bucketed 8 levels per
    // channel; a bucket's plate is the average of its pixels.
    function measure(d) {
        var n = 24, ring = {}, ringN = 0, all = {}, allN = 0;
        // The rim: every pixel in a thin ring just inside the icon's edge,
        // averaged (opaque ones), and how many of its pixels were opaque.
        var rimR = 0, rimG = 0, rimB = 0, rimN = 0, rimAll = 0;
        // The very edge of the opaque area (opaque pixels next to a
        // transparent one or the image's border), and how many are white or
        // light grey; the same for the opaque pixels outside the circle (a
        // squircle's corners).
        var edgeN = 0, edgeLight = 0, outN = 0, outLight = 0;
        function opaque(x, y) { return x >= 0 && y >= 0 && x < n && y < n && d[(y * n + x) * 4 + 3] >= 200; }
        function pale(r, g, b) {
            return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255 > 0.85
                && Math.max(r, g, b) - Math.min(r, g, b) < 40;
        }
        function add(map, r, g, b) {
            var k = (r >> 5) * 64 + (g >> 5) * 8 + (b >> 5);
            var e = map[k];
            if (!e) e = map[k] = { n: 0, r: 0, g: 0, b: 0 };
            e.n++; e.r += r; e.g += g; e.b += b;
        }
        function top(map) {
            var best = null;
            for (var k in map) if (!best || map[k].n > best.n) best = map[k];
            return best;
        }
        for (var y = 0; y < n; y++) {
            for (var x = 0; x < n; x++) {
                var i = (y * n + x) * 4;
                var dr = Math.sqrt((x + 0.5 - n / 2) * (x + 0.5 - n / 2) + (y + 0.5 - n / 2) * (y + 0.5 - n / 2)) / n;
                var inRim = dr >= 0.38 && dr <= 0.46;
                if (inRim) rimAll++;
                if (d[i + 3] < 200) continue;
                if (inRim) { rimR += d[i]; rimG += d[i + 1]; rimB += d[i + 2]; rimN++; }
                var r = d[i], g = d[i + 1], b = d[i + 2];
                if (!opaque(x - 1, y) || !opaque(x + 1, y) || !opaque(x, y - 1) || !opaque(x, y + 1)) {
                    edgeN++; if (pale(r, g, b)) edgeLight++;
                }
                if (dr > 0.46) { outN++; if (pale(r, g, b)) outLight++; }
                add(all, r, g, b); allN++;
                var dist = Math.sqrt((x + 0.5 - n / 2) * (x + 0.5 - n / 2) + (y + 0.5 - n / 2) * (y + 0.5 - n / 2)) / n;
                if (dist >= 0.30 && dist <= 0.46) { add(ring, r, g, b); ringN++; }
            }
        }
        var t = top(ring), res, ringTop = t;
        if (t && ringN >= 20 && t.n / ringN > 0.5)
            res = plate(t.r / t.n, t.g / t.n, t.b / t.n, true);
        else {
            t = top(all);
            if (!t) return null;
            var R = t.r / t.n, G = t.g / t.n, B = t.b / t.n;
            // Not the icon's own background: darkened so the icon and white
            // text both read on it.
            var L = 0.2126 * R + 0.7152 * G + 0.0722 * B;
            var k2 = Math.min(1, 90 / Math.max(L, 1));
            res = plate(R * k2, G * k2, B * k2, false);
        }
        // The tile's fill: the rim's average, unless the rim is mostly
        // transparent (a legacy icon, a glyph on nothing) or near white on
        // an icon that isn't one flat colour; then the plate above.
        res.rim = res.c;
        if (rimN > 0 && rimN >= rimAll * 0.5) {
            var ar = rimR / rimN, ag = rimG / rimN, ab = rimB / rimN;
            var aL = (0.2126 * ar + 0.7152 * ag + 0.0722 * ab) / 255;
            // A rim of several colours (a multicolour circle) averages to
            // mud: its commonest colour instead, one of the icon's own.
            if (ringTop && ringN >= 20 && ringTop.n / ringN < 0.5)
                res.rim = plate(ringTop.r / ringTop.n, ringTop.g / ringTop.n, ringTop.b / ringTop.n, false).c;
            else if (!(aL > 0.92 && !res.u)) res.rim = plate(ar, ag, ab, false).c;
        }
        // An icon on white (Chrome's circle on a white squircle): a white
        // tile. Either its very edge is mostly white or light grey, or its
        // rim has no one colour and what lies outside the circle is white.
        // Only for an icon that fills its square (its rim mostly opaque): a
        // white glyph on nothing has a white edge too, and stays as it was.
        var mixed = ringTop && ringN >= 20 && ringTop.n / ringN < 0.5;
        if (rimN >= rimAll * 0.5 && (edgeN >= 12 && edgeLight / edgeN >= 0.6) || (mixed && outN >= 8 && outLight / outN >= 0.5))
            res.rim = "#ffffff";
        return res;
    }
    function plate(r, g, b, uniform) {
        function hx(v) { var s = Math.round(Math.max(0, Math.min(255, v))).toString(16); return s.length < 2 ? "0" + s : s; }
        var L = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
        return { c: "#" + hx(r) + hx(g) + hx(b), u: uniform, light: L > 0.6 };
    }
}
