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

// ── The X|S look's letters (build 336) ────────────────────────────────────
// E's reference alphabet (a heavy geometric face: round C, D, G, P, S bowls,
// flat-topped diagonals, and a slanted cut per letter): G, D, S, M, N, W, P,
// C, the letters the six X|S badges use (G|G, D|S, M|D, N|G, W|S, P|C).
// Each keeps its width above (widthOf), so the badges keep their size; the
// round letters are those shapes fitted to that width. Built from filled
// rectangles, stroked ellipse arcs and stroked straight strokes, clipped to
// the letter's box (flat tops and bottoms on the diagonals; nothing reaches
// past the box, so the divider bar stays whole). The cuts erase (the art
// shows through them), as the reference's slits:
//   C  none (open ring, terminals cut by its ends)
//   G  the bar's left end cut on a slant
//   D  a slanted cut through the bowl's bottom, just right of the stem
//   P  the same through the bowl's lower return
//   S  a slanted break through the middle of its spine
//   M  the left leg stops a gap short of the left diagonal
//   N  both legs stop a gap short of the diagonal
//   W  none
// The EA roundel's letters (draw, above) are unchanged.

function xsHas(ch) { return "CDGMNPSW".indexOf(ch) >= 0 && ch.length === 1; }

// Build 337: the X|S letters' own widths, measured from E's reference sheet
// (outer width / cap height). The badge keeps its old width (widthOf
// above): SystemBadge.qml draws the letters smaller to fit (E's choice).
var xsW = { C: 0.90, D: 0.93, G: 0.94, M: 1.03, N: 0.89, P: 0.82, S: 0.78, W: 1.49 };
function xsWidthOf(ch, h) { return (xsW[ch] || 0.85) * h; }

function drawXs(ctx, ch, x, y, h, t, g) {
    if (!xsHas(ch)) return;
    var W = xsWidthOf(ch, h), cy = y + h / 2;
    g = Math.max(1, g);
    ctx.save();
    ctx.beginPath(); ctx.rect(x, y, W, h); ctx.clip();
    ctx.lineCap = "butt"; ctx.lineJoin = "miter"; ctx.miterLimit = 10;
    ctx.lineWidth = t;

    function rect(x0, y0, x1, y1) { ctx.fillRect(x0, y0, x1 - x0, y1 - y0); }
    function arc(cx, cyy, rx, ry, a0, a1) {          // degrees, clockwise on screen
        var n = 40;
        ctx.beginPath();
        for (var i = 0; i <= n; i++) {
            var a = (a0 + (a1 - a0) * i / n) * Math.PI / 180;
            var px = cx + rx * Math.cos(a), py = cyy + ry * Math.sin(a);
            if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
        }
        ctx.stroke();
    }
    function line(pts, w) {                           // a stroke through pts, ends pushed past the box
        ctx.lineWidth = w || t;
        ctx.beginPath();
        ctx.moveTo(pts[0][0], pts[0][1]);
        for (var i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1]);
        ctx.stroke();
        ctx.lineWidth = t;
    }
    function past(p, q, d) {                          // p, moved d away from q
        var dx = p[0] - q[0], dy = p[1] - q[1], l = Math.sqrt(dx * dx + dy * dy) || 1;
        return [p[0] + dx / l * d, p[1] + dy / l * d];
    }
    function erase(fn) {
        ctx.save();
        ctx.globalCompositeOperation = "destination-out";
        ctx.fillStyle = "black"; ctx.strokeStyle = "black";
        fn();
        ctx.restore();
    }
    function slash(sx, yTop, yBot) {                  // a "/" cut at 45°, g wide, centred on sx,
        var hb = (yBot - yTop) / 2, gw = g * Math.SQRT2 / 2;   // through the bar between yTop and yBot
        erase(function() {
            ctx.beginPath();
            ctx.moveTo(sx - hb - gw, yBot); ctx.lineTo(sx - hb + gw, yBot);
            ctx.lineTo(sx + hb + gw, yTop); ctx.lineTo(sx + hb - gw, yTop);
            ctx.closePath(); ctx.fill();
        });
    }
    // the horizontal half-width of a stroke t thick from (x0,y) to (x1,y+h)
    function halfW(span) { var th = Math.atan2(h, span); return t / (2 * Math.sin(th)); }

    var r = t / 2;
    if (ch === "C" || ch === "G") {
        var rx = W / 2 - r, ry = h / 2 - r, ccx = x + W / 2;
        if (ch === "C") arc(ccx, cy, rx, ry, 36, 324);
        else {
            arc(ccx, cy, rx, ry, 25, 318);
            // as the sheet: the bar from the middle to the right edge
            // (0.45 to 0.64 of the height), its left end slanted, and the
            // right side straight down from it before it curves
            var bt = y + h * 0.45, bb = y + h * 0.64;
            ctx.beginPath();
            ctx.moveTo(x + W * 0.5, bt); ctx.lineTo(x + W, bt); ctx.lineTo(x + W, bb);
            ctx.lineTo(x + W * 0.42, bb); ctx.closePath(); ctx.fill();
            rect(x + W - t, bt, x + W, y + h * 0.75);
        }
    } else if (ch === "D" || ch === "P") {
        var bowlB = ch === "D" ? y + h : y + h * 0.64;   // the bowl's bottom edge
        var bx = x + h * 0.38;                           // where the straight bars end
        rect(x, y, x + t, y + h);                         // stem
        var bry = (bowlB - y) / 2 - r, bcy = y + (bowlB - y) / 2;
        var brx = Math.max(r, x + W - r - bx);
        rect(x + t * 0.5, y, bx + 1, y + t);              // top bar (a pixel into the curve: no seam)
        rect(x + t * 0.5, bowlB - t, bx + 1, bowlB);      // bottom bar
        arc(bx, bcy, brx, bry, -90, 90);
        // the cut: "/" through the bottom bar, just right of the stem
        // (as the sheet: P's cut starts at the stem; D's leaves a short foot)
        slash(x + t + t / 2 + g * Math.SQRT2 / 2 + (ch === "D" ? W * 0.1 : 0.5), bowlB - t, bowlB);
    } else if (ch === "S") {
        var srx = W / 2 - r, mid = y + h / 2, scx = x + W / 2;
        var ury = (mid - (y + r)) / 2, ucy = (y + r + mid) / 2;
        var lry = (y + h - r - mid) / 2, lcy = (mid + y + h - r) / 2;
        arc(scx, ucy, srx, ury, 90, 322);                 // upper hook: middle, left, top, to the upper right
        arc(scx, lcy, srx, lry, -90, 142);                // lower hook: middle, right, bottom, to the lower left
        // the break: "/" through the middle of the spine
        erase(function() {
            ctx.lineCap = "butt"; ctx.lineWidth = g;
            var d = t * 0.85;
            ctx.beginPath(); ctx.moveTo(scx - d, mid + d); ctx.lineTo(scx + d, mid - d); ctx.stroke();
        });
    } else if (ch === "N") {
        rect(x, y, x + t, y + h);                         // legs
        rect(x + W - t, y, x + W, y + h);
        var dt = t * 1.15;                               // the sheet's diagonal is a little heavier
        var hw = halfW(W - t) * 1.15;
        var p0 = [x + hw, y], p1 = [x + W - hw, y + h];
        var e0 = past(p0, p1, t * 2), e1 = past(p1, p0, t * 2);
        erase(function() { line([e0, e1], dt + 2 * g); });  // the gap around the diagonal
        line([e0, e1], dt);
    } else if (ch === "M") {
        var vy = y + h * 0.6, vx = x + W / 2;           // the V's lower edge near 0.78 of the height, as the sheet
        var mhw = halfW(W / 2);
        var a0 = [x + mhw, y], a1 = [x + W - mhw, y];
        rect(x, y, x + t, y + h);                         // left leg
        var la = past(a0, [vx, vy], t * 2);
        erase(function() { line([la, [vx, vy]], t + 2 * g); });   // the left leg stops short of the left diagonal
        line([la, [vx, vy], past(a1, [vx, vy], t * 2)]);
        rect(x + W - t, y, x + W, y + h);                 // right leg, whole
    } else if (ch === "W") {
        var b1 = [x + W * 0.28, y + h], b2 = [x + W * 0.72, y + h], ap = [x + W / 2, y + h * 0.36];
        var whw = halfW(W * 0.28);
        var w0 = [x + whw, y], w4 = [x + W - whw, y];
        line([past(w0, b1, t * 2), past(b1, w0, t), ap, past(b2, w4, t), past(w4, b2, t * 2)]);
    }
    ctx.restore();
}
