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

// ── The X|S look's letters (build 338) ────────────────────────────────────
// Traced from E's references, not drawn by hand (builds 336-337 drew them
// from strokes; E: "look horrible"): P C G D M N W from E's condensed
// stencil lettering (IMG_1207), S from the real X|S mark's S (E's Xbox
// Series X|S spine art, assets/images/sysbadge/spine/xboxseries.png). Each
// letter: w, its width as a share of its height; c, its outlines (x, y
// pairs, 0..w by 0..1, y down), each piece and stencil gap its own outline,
// counters wound the other way, so one nonzero fill draws the letter.
// (Traced at 8x from the images, smoothed, then simplified to within 0.4 %
// of the letter height.) Build 339: the stencil letters thinned to the S's
// weight (E: "a bit thinner to match that S"): each was eroded evenly so
// its strokes are about 0.16 of its height, as the S's, then re-traced;
// their shapes and stencil gaps are kept. The EA roundel's letters (draw, above) are
// unchanged.
var xsShapes = {
    C: { w: 0.708, c: [[0.6936,0.7802,0.6654,0.856,0.6274,0.9095,0.5856,0.9446,0.5331,0.9737,0.4893,0.9883,0.4202,0.999,0.4202,0.8541,0.4611,0.8346,0.5019,0.7899,0.5195,0.7471,0.5292,0.6625,0.7072,0.6634], [0.4825,0.0088,0.5311,0.0243,0.5827,0.0525,0.6245,0.0875,0.6644,0.144,0.6819,0.1829,0.6975,0.2393,0.7072,0.3181,0.5282,0.3181,0.5204,0.2578,0.5019,0.2101,0.4582,0.1615,0.4202,0.1449,0.4202,0.0], [0.2899,0.0,0.2899,0.1479,0.2568,0.1634,0.2189,0.2053,0.2023,0.2412,0.1868,0.3025,0.1848,0.6761,0.1965,0.7412,0.2198,0.7977,0.2578,0.8366,0.2899,0.8531,0.2899,0.999,0.2257,0.9874,0.1722,0.9679,0.1167,0.9329,0.07,0.8833,0.0233,0.7879,0.0097,0.7228,0.0,0.6002,0.001,0.3696,0.0097,0.2792,0.0389,0.1732,0.0817,0.0992,0.1362,0.0506,0.1868,0.0233]] },
    D: { w: 0.686, c: [[0.396,0.003,0.4482,0.0121,0.5146,0.0392,0.5719,0.0794,0.6121,0.1246,0.6392,0.1698,0.6673,0.2492,0.6824,0.3357,0.6824,0.6653,0.6683,0.7518,0.6392,0.8312,0.591,0.9045,0.5286,0.9538,0.4593,0.9829,0.3698,0.998,0.3156,0.998,0.3156,0.8643,0.3799,0.8543,0.4281,0.8281,0.4593,0.798,0.4874,0.7477,0.5065,0.6583,0.5075,0.3648,0.4915,0.2643,0.4774,0.2281,0.4553,0.197,0.403,0.1558,0.3628,0.1397,0.3156,0.1367,0.3156,0.0], [0.1729,0.0,0.1729,0.999,0.0,0.998,0.0,0.0]] },
    G: { w: 0.712, c: [[0.7069,0.7381,0.6913,0.8121,0.6758,0.851,0.6358,0.9104,0.5823,0.9523,0.5034,0.9873,0.4265,0.999,0.4255,0.8559,0.4732,0.8345,0.5141,0.7877,0.5346,0.7313,0.5375,0.6426,0.5287,0.6232,0.5093,0.6095,0.4002,0.6066,0.4002,0.4781,0.7098,0.4781], [0.4898,0.0097,0.5346,0.0243,0.5823,0.0497,0.6319,0.0915,0.6641,0.1363,0.6894,0.1938,0.705,0.2658,0.7069,0.3087,0.5307,0.3096,0.52,0.2425,0.4985,0.1996,0.4645,0.1646,0.4265,0.147,0.4265,0.001], [0.2931,0.147,0.2473,0.1733,0.2152,0.2123,0.1986,0.2493,0.185,0.3096,0.1801,0.6095,0.1831,0.6904,0.2006,0.7634,0.2259,0.8072,0.2502,0.8325,0.2931,0.8549,0.2931,0.999,0.2278,0.9883,0.1577,0.9611,0.1032,0.9211,0.074,0.889,0.0497,0.852,0.0224,0.7868,0.0088,0.7235,0.0,0.63,0.001,0.37,0.0136,0.258,0.037,0.1811,0.0779,0.1081,0.1295,0.0574,0.186,0.0253,0.2317,0.0097,0.2921,0.0]] },
    M: { w: 0.85, c: [[0.1663,0.7,0.1673,0.999,0.0,0.999,0.0,0.2871], [0.5495,0.5554,0.4881,0.397,0.5485,0.2317], [0.8485,0.001,0.8485,0.999,0.6673,0.998,0.6673,0.001], [0.2079,0.001,0.4931,0.7446,0.4723,0.8158,0.3436,0.8158,0.0178,0.001]] },
    N: { w: 0.675, c: [[0.1739,0.5914,0.1749,0.998,0.0029,0.999,0.002,0.2574], [0.6739,0.001,0.6739,0.6916,0.5049,0.3536,0.5049,0.001], [0.1994,0.001,0.6729,0.9332,0.6729,0.998,0.502,0.998,0.0,0.001]] },
    P: { w: 0.695, c: [[0.4592,0.004,0.4924,0.0101,0.5599,0.0383,0.6093,0.0745,0.6334,0.1017,0.6546,0.1349,0.6767,0.1893,0.6918,0.2699,0.6939,0.3424,0.6828,0.424,0.6687,0.4673,0.6395,0.5196,0.5962,0.565,0.5418,0.6002,0.4904,0.6193,0.4179,0.6324,0.3172,0.6324,0.3172,0.5076,0.4018,0.4995,0.4642,0.4673,0.4894,0.435,0.5065,0.3998,0.5136,0.3414,0.5096,0.2437,0.4904,0.2014,0.4723,0.1782,0.4099,0.138,0.3172,0.1319,0.3182,0.001], [0.1752,0.0,0.1742,0.998,0.001,0.998,0.001,0.0]] },
    S: { w: 0.772, c: [[0.769,0.6522,0.769,0.7337,0.7473,0.8207,0.7255,0.8587,0.6848,0.9049,0.6413,0.9375,0.5707,0.9701,0.4946,0.9891,0.4212,0.9973,0.3071,0.9946,0.1984,0.9728,0.1277,0.9429,0.0842,0.913,0.0462,0.8777,0.0136,0.8315,0.019,0.7989,0.0788,0.7174,0.0978,0.7011,0.1196,0.712,0.1603,0.7717,0.1984,0.8071,0.2853,0.8505,0.4647,0.8533,0.4864,0.8478,0.5435,0.8152,0.5734,0.7799,0.5842,0.7527,0.587,0.6984,0.5761,0.663,0.5516,0.6332,0.5245,0.6141,0.413,0.5625,0.413,0.5462,0.4837,0.4484,0.5,0.4375,0.5217,0.4375,0.5842,0.4565,0.6522,0.4891,0.7228,0.5489,0.75,0.5897], [0.6902,0.1332,0.6902,0.1522,0.6304,0.2364,0.6114,0.2527,0.5951,0.25,0.5217,0.1793,0.4484,0.1467,0.288,0.144,0.2582,0.1522,0.212,0.1821,0.1902,0.2092,0.1793,0.2364,0.1821,0.3016,0.2065,0.3397,0.2255,0.356,0.288,0.3859,0.2962,0.3967,0.2962,0.4103,0.2364,0.4946,0.212,0.5163,0.1793,0.5136,0.087,0.462,0.0353,0.4076,0.0109,0.3587,0.0027,0.3234,0.0,0.2418,0.019,0.163,0.0435,0.1223,0.0788,0.0842,0.1141,0.0571,0.1685,0.0299,0.25,0.0082,0.3234,0.0,0.4674,0.0082,0.5489,0.0272,0.5978,0.0489,0.644,0.0788,0.6766,0.1114]] },
    W: { w: 1.027, c: [[0.881,0.8442,0.8006,0.3978,0.8581,0.001,1.0258,0.001], [0.6052,0.001,0.7827,0.998,0.6478,0.998,0.5615,0.4683,0.5446,0.4087,0.5228,0.3929,0.498,0.3958,0.4802,0.4187,0.4236,0.748,0.3968,0.5565,0.3869,0.5298,0.3671,0.3849,0.4355,0.001], [0.1736,0.0,0.1825,0.0109,0.3343,0.999,0.1746,0.999,0.0,0.002]] }
};

function xsHas(ch) { return ch.length === 1 && !!xsShapes[ch]; }
function xsWidthOf(ch, h) { return xsShapes[ch] ? xsShapes[ch].w * h : 0.72 * h; }

// Fill letter `ch` with its top-left at (x, y), height h, in the current
// fillStyle. (t and g: kept for the caller; the traced shapes carry their
// own weight and cuts.)
function drawXs(ctx, ch, x, y, h, t, g) {
    var L = xsShapes[ch];
    if (!L) return;
    ctx.beginPath();
    for (var i = 0; i < L.c.length; i++) {
        var p = L.c[i];
        ctx.moveTo(x + p[0] * h, y + p[1] * h);
        for (var k = 2; k < p.length; k += 2) ctx.lineTo(x + p[k] * h, y + p[k + 1] * h);
        ctx.closePath();
    }
    ctx.fill();
}
