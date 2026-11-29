// XBSX-Experience – badgeglyphs.js (build 334; X|S cuts build 335)
// The drawn letters of the system badges (SystemBadge.qml's Canvas): heavy,
// boxy, geometric strokes instead of a font, for the X|S look (square
// corners, like the console's X|S mark) and the EA Play roundel marks GB, DC,
// SS (the same strokes with angled cut corners). The repo's only fonts are
// Segoe Pro Display Bold / Semibold, which have no such letters.
//
// Each letter: w, its width as a share of its height; p, its centre-line
// strokes, in a unit box (0,0 top left to 1,1 bottom right). The Canvas
// strokes them with a thick square-capped line, so a letter fills its box.
// c: corners this letter always cuts, as a share of the stroke (the S's cut
// corners keep it from reading as a 5).
//
// The X|S cuts (build 335), taken from the real X|S mark (E's Xbox Series
// X|S spine, assets/images/sysbadge/spine/xboxseries.png): its X keeps one
// diagonal whole and stops the other short on both sides of it, a thin gap
// (about 0.4 of the stroke) whose edges run along the whole stroke; its S
// is broken in the middle of its spine by a slanted gap, into two hooks.
// Fitted to each letter by the same two rules:
//   prim  the strokes kept whole (as the X's long diagonal): every other
//         stroke stops a gap short of them where they meet
//   brk   for a letter with no such meeting (S, C): the slanted gap across
//         its middle stroke, as the S's
// The cuts are drawn only for the X|S look (draw(..., slit)); the EA
// roundel's letters stay as they were.
.pragma library

var letters = {
    B: { w: 0.74, prim: [0], p: [[[0, 0], [0, 1]], [[0, 0], [0.86, 0], [0.86, 0.5], [0, 0.5]], [[0, 0.5], [1, 0.5], [1, 1], [0, 1]]] },
    C: { w: 0.70, brk: [[[-0.3, 0.64], [0.3, 0.36]]], p: [[[1, 0], [0, 0], [0, 1], [1, 1]]] },
    D: { w: 0.76, prim: [0], p: [[[0, 0], [0, 1]], [[0, 0], [0.7, 0], [1, 0.3], [1, 0.7], [0.7, 1], [0, 1]]] },   // its spine on its own: square, never cut (else it reads as an O)
    G: { w: 0.78, prim: [0], p: [[[1, 0], [0, 0], [0, 1], [1, 1], [1, 0.5]], [[1, 0.5], [0.62, 0.5]]] },
    M: { w: 0.96, prim: [0, 1], p: [[[0, 1], [0, 0]], [[1, 0], [1, 1]], [[0, 0], [0.5, 0.5], [1, 0]]] },
    N: { w: 0.80, prim: [2], p: [[[0, 1], [0, 0]], [[1, 1], [1, 0]], [[0, 0], [1, 1]]] },
    P: { w: 0.72, prim: [0], p: [[[0, 0], [0, 1]], [[0, 0], [1, 0], [1, 0.56], [0, 0.56]]] },
    S: { w: 0.74, c: 0.9, brk: [[[0.62, 0.18], [0.38, 0.82]]], p: [[[1, 0], [0, 0], [0, 0.5], [1, 0.5], [1, 1], [0, 1]]] },
    W: { w: 0.96, prim: [0, 1], p: [[[0, 0], [0, 1]], [[1, 0], [1, 1]], [[0, 1], [0.5, 0.5], [1, 1]]] }
};

function has(ch) { return !!letters[ch]; }
function widthOf(ch, h) { return letters[ch] ? letters[ch].w * h : 0.72 * h; }

// Stroke letter `ch` into ctx with its box's top-left at (x, y), height h,
// stroke thickness t. `cut`: the length cut off each corner (0: square).
// `slit`: the X|S cut's gap width (0: none). The cuts erase (so the art
// shows through them), at full strength whatever the stroke's colour.
function draw(ctx, ch, x, y, h, t, cut, slit) {
    var L = letters[ch];
    if (!L) return;
    var w = L.w * h, ix = x + t / 2, iy = y + t / 2, iw = w - t, ih = h - t;
    cut = Math.max(cut || 0, (L.c || 0) * t);
    function at(u) { return [ix + u[0] * iw, iy + u[1] * ih]; }
    function path(stroke) {
        var pts = [];
        for (var i = 0; i < stroke.length; i++) pts.push(at(stroke[i]));
        if (cut > 0) pts = chamfer(pts, cut);
        ctx.beginPath();
        ctx.moveTo(pts[0][0], pts[0][1]);
        for (var k = 1; k < pts.length; k++) ctx.lineTo(pts[k][0], pts[k][1]);
    }
    ctx.lineWidth = t;
    ctx.lineJoin = "miter";
    // (a low limit: sharp joins are bevelled, not drawn as long points; the
    // M's points reached past its box and over the X|S bar)
    ctx.miterLimit = 1.5;
    ctx.lineCap = "square";
    var prim = slit > 0 && L.prim ? L.prim : [];
    var s;
    for (s = 0; s < L.p.length; s++) {
        if (prim.indexOf(s) >= 0) continue;
        path(L.p[s]); ctx.stroke();
    }
    if (prim.length > 0) {
        // the gap around each whole stroke, then the stroke
        ctx.save();
        ctx.globalCompositeOperation = "destination-out";
        ctx.strokeStyle = "black";
        ctx.lineWidth = t + 2 * slit;
        for (s = 0; s < prim.length; s++) { path(L.p[prim[s]]); ctx.stroke(); }
        ctx.restore();
        for (s = 0; s < prim.length; s++) { path(L.p[prim[s]]); ctx.stroke(); }
    }
    if (slit > 0 && L.brk) {
        ctx.save();
        ctx.globalCompositeOperation = "destination-out";
        ctx.strokeStyle = "black";
        ctx.lineWidth = slit;
        ctx.lineCap = "butt";
        for (var b = 0; b < L.brk.length; b++) {
            var a = at(L.brk[b][0]), c = at(L.brk[b][1]);
            ctx.beginPath(); ctx.moveTo(a[0], a[1]); ctx.lineTo(c[0], c[1]); ctx.stroke();
        }
        ctx.restore();
    }
}

// Cut each inner corner of a polyline: the corner point becomes two points,
// `c` back along each side (never more than a third of a side). A closed
// path (last point = first) is cut at its start too.
function chamfer(pts, c) {
    var closed = pts.length > 2 && pts[0][0] === pts[pts.length - 1][0] && pts[0][1] === pts[pts.length - 1][1];
    var n = pts.length, out = [];
    function toward(a, b, d) {
        var dx = b[0] - a[0], dy = b[1] - a[1], len = Math.sqrt(dx * dx + dy * dy);
        var k = Math.min(d, len / 3) / (len || 1);
        return [a[0] + dx * k, a[1] + dy * k];
    }
    for (var i = 0; i < n; i++) {
        var p = pts[i];
        var prev = i > 0 ? pts[i - 1] : (closed ? pts[n - 2] : null);
        var next = i < n - 1 ? pts[i + 1] : (closed ? pts[1] : null);
        if (!prev || !next) { out.push(p); continue; }
        // only right-angle-ish corners are cut (diagonals stay sharp)
        var ax = p[0] - prev[0], ay = p[1] - prev[1], bx = next[0] - p[0], by = next[1] - p[1];
        var dot = (ax * bx + ay * by) / ((Math.sqrt(ax * ax + ay * ay) * Math.sqrt(bx * bx + by * by)) || 1);
        if (Math.abs(dot) > 0.3) { out.push(p); continue; }
        out.push(toward(p, prev, c));
        out.push(toward(p, next, c));
    }
    if (closed) out[out.length - 1] = out[0];
    return out;
}
