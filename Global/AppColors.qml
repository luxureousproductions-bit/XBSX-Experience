// XBSX-Experience – AppColors.qml
// The plate color behind an app's icon, as on Xbox, where an app tile is its
// brand color with the logo centred on it.
//
// Worked out ONCE per icon and kept: a 24x24 Canvas draws the icon, reads
// its pixels and finds
//   - the icon's own background: the commonest color in a ring just inside
//     its edge (an Android icon is a circle or squircle on its brand color).
//     When that ring is one flat color, the plate takes it and the tile can
//     show the icon's middle on it with no visible edge ("uniform").
//   - otherwise (a transparent legacy icon, a gradient, a picture): the
//     icon's commonest opaque color, darkened enough for white text, and
//     the whole icon is shown on it.
// Results are cached in memory and saved to api.memory ("App colors"), so a
// restart has them all at once. Icons are measured one at a time, a frame
// apart, and only when a tile asks; tiles show a neutral plate until then.
// A tile reads plateOf(src) and binds to `version` to hear about new ones.

import QtQuick 2.15

Item {
id: svc
    width: 24; height: 24
    // Drawn offscreen but in the scene: a Canvas only paints while it's part
    // of a visible window. Never seen (opacity 0, behind everything).
    opacity: 0
    z: -1000

    property int version: 0
    // src -> { c: "#rrggbb", u: bool (uniform background), light: bool }
    property var cache: ({})
    property var queue: []
    property var queued: ({})
    property string current: ""
    readonly property string memKey: "App colors"

    Component.onCompleted: {
        var saved = api.memory.has(memKey) ? api.memory.get(memKey) : null;
        if (saved && typeof saved === "object") {
            var c = {};
            for (var k in saved) {
                var v = String(saved[k]).split("|");
                if (v[0]) c[k] = { c: v[0], u: v[1] === "1", light: v[2] === "1" };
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
            if (cv.isImageLoaded(svc.current)) cv.requestPaint();
            else cv.loadImage(svc.current);
            watchdog.restart();
        }
    }
    // An icon that never loads (bad path, provider error) is given the
    // neutral plate rather than holding up the queue.
    Timer {
    id: watchdog
        interval: 3000
        onTriggered: if (svc.current !== "") svc.finish(svc.current, null)
    }

    function finish(src, res) {
        watchdog.stop();
        var c = cache;
        c[src] = res || { c: "#2b2b2b", u: false, light: false };
        cache = c;
        current = "";
        version++;
        if (cv.isImageLoaded(src)) cv.unloadImage(src);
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
                out[k] = v.c + "|" + (v.u ? "1" : "0") + "|" + (v.light ? "1" : "0");
            }
            api.memory.set(svc.memKey, out);
        }
    }

    Canvas {
    id: cv
        width: 24; height: 24
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        onImageLoaded: if (svc.current !== "" && isImageLoaded(svc.current)) requestPaint()
        onPaint: {
            var src = svc.current;
            if (src === "") return;
            if (isImageError(src)) { svc.finish(src, null); return; }
            if (!isImageLoaded(src)) return;
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, 24, 24);
            ctx.drawImage(src, 0, 0, 24, 24);
            svc.finish(src, svc.measure(ctx.getImageData(0, 0, 24, 24).data));
        }
    }

    // Pixels (RGBA, 24x24) -> plate. Colors are bucketed 8 levels per
    // channel; a bucket's plate is the average of its pixels.
    function measure(d) {
        var n = 24, ring = {}, ringN = 0, all = {}, allN = 0;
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
                if (d[i + 3] < 200) continue;
                var r = d[i], g = d[i + 1], b = d[i + 2];
                add(all, r, g, b); allN++;
                var dist = Math.sqrt((x + 0.5 - n / 2) * (x + 0.5 - n / 2) + (y + 0.5 - n / 2) * (y + 0.5 - n / 2)) / n;
                if (dist >= 0.30 && dist <= 0.46) { add(ring, r, g, b); ringN++; }
            }
        }
        var t = top(ring);
        if (t && ringN >= 20 && t.n / ringN > 0.5)
            return plate(t.r / t.n, t.g / t.n, t.b / t.n, true);
        t = top(all);
        if (!t) return null;
        var R = t.r / t.n, G = t.g / t.n, B = t.b / t.n;
        // Not the icon's own background: darkened so the icon and white
        // text both read on it.
        var L = 0.2126 * R + 0.7152 * G + 0.0722 * B;
        var k2 = Math.min(1, 90 / Math.max(L, 1));
        return plate(R * k2, G * k2, B * k2, false);
    }
    function plate(r, g, b, uniform) {
        function hx(v) { var s = Math.round(Math.max(0, Math.min(255, v))).toString(16); return s.length < 2 ? "0" + s : s; }
        var L = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
        return { c: "#" + hx(r) + hx(g) + hx(b), u: uniform, light: L > 0.6 };
    }
}
