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
// of the letter height.) The EA roundel's letters (draw, above) are
// unchanged.
var xsShapes = {
    C: { w: 0.726, c: [[0.7255,0.6809,0.7109,0.7745,0.6836,0.8464,0.6518,0.8936,0.6045,0.9373,0.5418,0.9727,0.4564,0.9955,0.3991,0.9973,0.3936,0.9882,0.3945,0.8109,0.4455,0.7864,0.4736,0.7555,0.4873,0.7218,0.4991,0.6236,0.7209,0.6218], [0.4909,0.01,0.54,0.0255,0.5955,0.0555,0.6427,0.0964,0.6864,0.16,0.7109,0.2255,0.7245,0.3036,0.7236,0.3591,0.5282,0.3627,0.4964,0.3573,0.4882,0.2827,0.4736,0.2445,0.4427,0.21,0.3945,0.1891,0.3936,0.0109,0.3982,0.0018], [0.3282,0.0,0.3355,0.0082,0.3355,0.1845,0.3318,0.1936,0.2945,0.2091,0.2691,0.2345,0.2536,0.2645,0.24,0.3155,0.2373,0.66,0.2473,0.7164,0.2664,0.7627,0.2918,0.7882,0.3355,0.81,0.3355,0.99,0.3264,0.9991,0.2382,0.9873,0.1864,0.9691,0.1236,0.9309,0.0809,0.8882,0.0391,0.82,0.0245,0.7818,0.01,0.7127,0.0009,0.5982,0.0,0.4145,0.0091,0.2955,0.0236,0.2273,0.0545,0.1518,0.0927,0.0955,0.1636,0.04,0.2382,0.01]] },
    D: { w: 0.709, c: [[0.4041,0.0037,0.4609,0.013,0.5335,0.0428,0.5894,0.0819,0.6331,0.1304,0.6629,0.1797,0.6918,0.2607,0.7058,0.3426,0.7058,0.6592,0.6918,0.7439,0.6611,0.8268,0.6136,0.8976,0.5466,0.9516,0.4711,0.9832,0.3808,0.9981,0.3017,0.9981,0.2942,0.9907,0.2933,0.8138,0.3007,0.8045,0.3603,0.7989,0.406,0.7793,0.4283,0.7616,0.4553,0.7151,0.4702,0.6415,0.4702,0.3641,0.4553,0.2858,0.4209,0.2318,0.365,0.202,0.3045,0.1983,0.2942,0.1918,0.2933,0.0093,0.2998,0.0019], [0.2253,0.0009,0.2346,0.0112,0.2337,0.9907,0.2253,0.9981,0.0121,0.9981,0.0019,0.9898,0.0009,0.0121,0.0102,0.0009]] },
    G: { w: 0.729, c: [[0.7275,0.4587,0.7248,0.7266,0.7094,0.8002,0.6785,0.8674,0.624,0.9292,0.5513,0.9718,0.4623,0.9955,0.4024,0.9973,0.3978,0.99,0.3969,0.8111,0.4042,0.8029,0.4532,0.7866,0.4841,0.7511,0.4986,0.7112,0.5014,0.6376,0.4932,0.6322,0.3851,0.6331,0.3751,0.6276,0.3751,0.4523,0.386,0.4469,0.7193,0.4478], [0.4932,0.01,0.5422,0.0254,0.5931,0.0518,0.6485,0.099,0.683,0.148,0.7075,0.2053,0.7239,0.2852,0.7221,0.3506,0.5277,0.3551,0.4986,0.3506,0.4859,0.2688,0.4696,0.2371,0.445,0.2125,0.4042,0.1971,0.3978,0.1889,0.3969,0.0354,0.4024,0.0018], [0.3324,0.0,0.3388,0.0073,0.3388,0.188,0.2843,0.2207,0.2616,0.2489,0.2498,0.2752,0.2371,0.3333,0.2334,0.5976,0.2361,0.673,0.2507,0.7339,0.287,0.7847,0.3379,0.8102,0.3388,0.99,0.3315,0.9991,0.2788,0.9955,0.1926,0.9728,0.1344,0.9401,0.0899,0.901,0.0509,0.8465,0.0218,0.7775,0.0082,0.713,0.0,0.6258,0.0,0.3869,0.0064,0.3143,0.0218,0.2316,0.0518,0.158,0.0999,0.0899,0.1662,0.04,0.2407,0.0109]] },
    M: { w: 0.859, c: [[0.0158,0.1853,0.216,0.6834,0.2169,0.9767,0.2076,0.9981,0.0074,0.9972,0.0,0.986,0.0,0.2588,0.0056,0.1788], [0.5764,0.122,0.5764,0.5624,0.5605,0.6099,0.5475,0.6285,0.5289,0.5931,0.4581,0.3994,0.5587,0.1294,0.5717,0.1136], [0.8585,0.014,0.8575,0.986,0.8445,0.9991,0.6387,0.9981,0.6276,0.9832,0.6276,0.0102,0.6434,0.0009,0.8464,0.0], [0.2393,0.0009,0.2477,0.0065,0.5223,0.7216,0.5223,0.7477,0.4944,0.824,0.3389,0.8268,0.3296,0.8212,0.0074,0.014,0.0112,0.0028]] },
    N: { w: 0.703, c: [[0.067,0.2644,0.2281,0.5819,0.2291,0.9879,0.2188,0.9981,0.0196,0.9963,0.014,0.9879,0.013,0.2523,0.0177,0.1834], [0.6909,0.0009,0.7011,0.0084,0.702,0.7207,0.6974,0.7691,0.6853,0.7579,0.4898,0.3669,0.4898,0.0093,0.4981,0.0019], [0.2281,0.0,0.2467,0.0074,0.6993,0.8994,0.6983,0.9953,0.5065,0.9991,0.4944,0.9926,0.0074,0.0279,0.0019,0.0037]] },
    P: { w: 0.717, c: [[0.5754,0.0419,0.6266,0.0801,0.662,0.122,0.6909,0.1778,0.7151,0.2914,0.7151,0.3771,0.6993,0.459,0.675,0.514,0.6471,0.5549,0.6043,0.5959,0.5596,0.6238,0.5,0.6471,0.4553,0.6564,0.3026,0.6601,0.2933,0.6443,0.2952,0.4758,0.3966,0.4646,0.4404,0.4432,0.4711,0.3929,0.4749,0.3333,0.4711,0.27,0.4562,0.2402,0.4367,0.2197,0.4032,0.2011,0.2961,0.1937,0.2942,0.0102,0.3101,0.0019,0.4153,0.0009,0.5009,0.0112], [0.2374,0.013,0.2356,0.9888,0.2225,0.9991,0.0093,0.9981,0.0009,0.9851,0.0019,0.0093,0.0102,0.0019,0.2244,0.0]] },
    S: { w: 0.772, c: [[0.769,0.6522,0.769,0.7337,0.7473,0.8207,0.7255,0.8587,0.6848,0.9049,0.6413,0.9375,0.5707,0.9701,0.4946,0.9891,0.4212,0.9973,0.3071,0.9946,0.1984,0.9728,0.1277,0.9429,0.0842,0.913,0.0462,0.8777,0.0136,0.8315,0.019,0.7989,0.0788,0.7174,0.0978,0.7011,0.1196,0.712,0.1603,0.7717,0.1984,0.8071,0.2853,0.8505,0.4647,0.8533,0.4864,0.8478,0.5435,0.8152,0.5734,0.7799,0.5842,0.7527,0.587,0.6984,0.5761,0.663,0.5516,0.6332,0.5245,0.6141,0.413,0.5625,0.413,0.5462,0.4837,0.4484,0.5,0.4375,0.5217,0.4375,0.5842,0.4565,0.6522,0.4891,0.7228,0.5489,0.75,0.5897], [0.6902,0.1332,0.6902,0.1522,0.6304,0.2364,0.6114,0.2527,0.5951,0.25,0.5217,0.1793,0.4484,0.1467,0.288,0.144,0.2582,0.1522,0.212,0.1821,0.1902,0.2092,0.1793,0.2364,0.1821,0.3016,0.2065,0.3397,0.2255,0.356,0.288,0.3859,0.2962,0.3967,0.2962,0.4103,0.2364,0.4946,0.212,0.5163,0.1793,0.5136,0.087,0.462,0.0353,0.4076,0.0109,0.3587,0.0027,0.3234,0.0,0.2418,0.019,0.163,0.0435,0.1223,0.0788,0.0842,0.1141,0.0571,0.1685,0.0299,0.25,0.0082,0.3234,0.0,0.4674,0.0082,0.5489,0.0272,0.5978,0.0489,0.644,0.0788,0.6766,0.1114]] },
    W: { w: 1.031, c: [[1.0298,0.0074,1.027,0.0503,0.8715,0.959,0.8631,0.9693,0.8547,0.9572,0.8529,0.9264,0.8399,0.8827,0.7551,0.4088,0.8119,0.0112,0.8222,0.0009,1.0205,0.0009], [0.6201,0.0009,0.6313,0.0121,0.7291,0.5577,0.7365,0.6248,0.7458,0.649,0.8026,0.9711,0.7989,0.9963,0.6359,0.9991,0.6145,0.9907,0.5307,0.4749,0.5177,0.4292,0.4842,0.5912,0.4376,0.8873,0.4302,0.8985,0.4227,0.8957,0.3762,0.5577,0.3678,0.5382,0.3473,0.392,0.4153,0.0093,0.4227,0.0028], [0.2235,0.0019,0.23,0.0084,0.298,0.4143,0.379,0.9628,0.3799,0.9907,0.3734,0.9981,0.1778,0.9972,0.1695,0.9879,0.0559,0.3445,0.0251,0.1397,0.0,0.0112,0.0065,0.0028]] }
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
