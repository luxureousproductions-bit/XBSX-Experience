// XBSX-Experience – badgeglyphs.js (build 334)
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
.pragma library

var letters = {
    B: { w: 0.74, p: [[[0, 1], [0, 0], [0.86, 0], [0.86, 0.5], [0, 0.5]], [[0, 0.5], [1, 0.5], [1, 1], [0, 1]]] },
    C: { w: 0.70, p: [[[1, 0], [0, 0], [0, 1], [1, 1]]] },
    D: { w: 0.76, p: [[[0, 0], [0, 1]], [[0, 0], [0.7, 0], [1, 0.3], [1, 0.7], [0.7, 1], [0, 1]]] },   // its spine on its own: square, never cut (else it reads as an O)
    G: { w: 0.78, p: [[[1, 0], [0, 0], [0, 1], [1, 1], [1, 0.5], [0.62, 0.5]]] },
    M: { w: 0.96, p: [[[0, 1], [0, 0], [0.5, 0.5], [1, 0], [1, 1]]] },
    N: { w: 0.80, p: [[[0, 1], [0, 0], [1, 1], [1, 0]]] },
    P: { w: 0.72, p: [[[0, 1], [0, 0], [1, 0], [1, 0.56], [0, 0.56]]] },
    S: { w: 0.74, c: 0.9, p: [[[1, 0], [0, 0], [0, 0.5], [1, 0.5], [1, 1], [0, 1]]] },
    W: { w: 0.96, p: [[[0, 0], [0, 1], [0.5, 0.5], [1, 1], [1, 0]]] }
};

function has(ch) { return !!letters[ch]; }
function widthOf(ch, h) { return letters[ch] ? letters[ch].w * h : 0.72 * h; }

// Stroke letter `ch` into ctx with its box's top-left at (x, y), height h,
// stroke thickness t. `cut`: the length cut off each corner (0: square).
function draw(ctx, ch, x, y, h, t, cut) {
    var L = letters[ch];
    if (!L) return;
    var w = L.w * h, ix = x + t / 2, iy = y + t / 2, iw = w - t, ih = h - t;
    cut = Math.max(cut || 0, (L.c || 0) * t);
    ctx.lineWidth = t;
    ctx.lineJoin = "miter";
    ctx.miterLimit = 4;
    ctx.lineCap = "square";
    for (var s = 0; s < L.p.length; s++) {
        var pts = [];
        for (var i = 0; i < L.p[s].length; i++)
            pts.push([ix + L.p[s][i][0] * iw, iy + L.p[s][i][1] * ih]);
        if (cut > 0) pts = chamfer(pts, cut);
        ctx.beginPath();
        ctx.moveTo(pts[0][0], pts[0][1]);
        for (var k = 1; k < pts.length; k++) ctx.lineTo(pts[k][0], pts[k][1]);
        ctx.stroke();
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
