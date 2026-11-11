// XBSX-Experience – raEmblems.js
// The three RetroAchievements header emblems (points medallion, achievements
// hexagon, Mythic star), drawn as SVG text from your accent color, so any
// preset or custom accent gets matching metal and gem shades. RAHeader.qml
// shows them through a data: URL; Qt renders each once at its size.
//
// Only what Qt's SVG renderer (SVG Tiny 1.2) draws: paths, polygons, linear
// and radial gradients, opacity. No filters or clipping, so glows and bevels
// are gradients and layered shapes. Original designs, not Xbox artwork.
// Gradient ids carry a prefix so two emblems never share one.
.pragma library

function rgb(h) { h = String(h).replace("#", ""); return [0, 2, 4].map(function(i) { return parseInt(h.substr(i, 2), 16); }); }
function hex(c) { return "#" + c.map(function(v) { v = Math.max(0, Math.min(255, Math.round(v))); return (v < 16 ? "0" : "") + v.toString(16); }).join(""); }
function mix(a, b, t) { a = rgb(a); b = rgb(b); return hex([0, 1, 2].map(function(i) { return a[i] + (b[i] - a[i]) * t; })); }
function L(a, t) { return mix(a, "#ffffff", t); }
function D(a, t) { return mix(a, "#000000", t); }
function n(v) { return (Math.round(v * 100) / 100).toString(); }
function pol(r, deg) { var a = deg * Math.PI / 180; return [r * Math.cos(a), r * Math.sin(a)]; }
function pt(p) { return n(p[0]) + "," + n(p[1]); }

function stops(list) {
    return list.map(function(s) { return '<stop offset="' + s[0] + '" stop-color="' + s[1] + '" stop-opacity="' + (s.length > 2 ? s[2] : 1) + '"/>'; }).join("");
}
function lin(id, list, x1, y1, x2, y2) {
    return '<linearGradient id="' + id + '" x1="' + x1 + '" y1="' + y1 + '" x2="' + x2 + '" y2="' + y2 + '">' + stops(list) + '</linearGradient>';
}
function rad(id, list, cx, cy, r) {
    return '<radialGradient id="' + id + '" cx="' + cx + '" cy="' + cy + '" r="' + r + '" gradientUnits="userSpaceOnUse">' + stops(list) + '</radialGradient>';
}
// Brushed metal in the accent: bright, dark, bright band, dark, bright edge.
function metal(id, a, x2, y2) {
    return lin(id, [[0, L(a, .85)], [.18, L(a, .45)], [.42, D(a, .1)], [.58, L(a, .3)], [.8, D(a, .35)], [1, L(a, .2)]], 0, 0, x2, y2);
}
function glow(id, a, r) { return rad(id, [[0, L(a, .5), .55], [.55, L(a, .35), .18], [1, L(a, .3), 0]], 0, 0, r); }
function svg(view, defs, body) {
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="' + view + '"><defs>' + defs + '</defs>' + body + '</svg>';
}

// ── Points medallion ─────────────────────────────────────────────────────
var P_PATH = "M-9,-15 h11 a8.5,8.5 0 0 1 0,17 h-5.2 v13 h-5.8 Z M-3.2,-10 v7.2 h4.6 a3.6,3.6 0 0 0 0,-7.2 Z";
// A G in the same weight (Xbox's Gamerscore): our own letter, a ring open
// on the right with a bar to its middle.
var G_PATH = "M10.6,-8.9 A13.8,13.8 0 1 0 13.6,2.3 V-2.9 H0.9 V2.3 H7.9 A8.2,8.2 0 1 1 6.3,-5.3 Z";
// An S in the same weight (Steam): our own letter, two half rings.
var S_PATH = "M9.6,-9.4 A10.2,7.6 0 0 0 -9.6,-7.6 C-9.6,1.6 4.2,-0.9 4.2,6.6 A4.6,3.4 0 0 1 -4.9,7.3 L-10.3,9.1 A10.4,7.8 0 0 0 9.9,7.3 C9.9,-2.1 -3.9,0.6 -3.9,-7.1 A4.4,3.3 0 0 1 4.4,-7.5 Z";
// letter: "P" (RA's points, the default), "G" (Gamerscore: the theme's own
// stand-in when the Xbox medal files are missing) or "S" (Steam).
function medallion(a, k, letter) {
    k = k || "m";
    var glyph = letter === "G" ? G_PATH : letter === "S" ? S_PATH : P_PATH;
    var defs = glow(k + "g", a, 64) + metal(k + "rim", a, .35, 1) + metal(k + "band", a, 1, 1)
        + rad(k + "well", [[0, D(a, .35)], [.7, D(a, .7)], [1, D(a, .85)]], 0, -6, 40)
        + rad(k + "gem", [[0, L(a, .75)], [.35, L(a, .15)], [.8, D(a, .25)], [1, D(a, .5)]], -8, -10, 34)
        + lin(k + "pip", [[0, "#ffffff"], [.5, L(a, .6)], [1, D(a, .2)]], 0, 0, 1, 1)
        + lin(k + "P", [[0, "#ffffff"], [1, L(a, .55)]], 0, 0, 0, 1);
    var i, b = '<circle r="68" fill="url(#' + k + 'g)"/>';
    var lobes = [];
    for (i = 0; i < 48; i++) lobes.push(pt(pol(i % 2 === 0 ? 56 : 52.5, i * 7.5 - 90)));
    b += '<polygon points="' + lobes.join(" ") + '" fill="url(#' + k + 'rim)"/>';
    b += '<polygon points="' + lobes.join(" ") + '" fill="none" stroke="' + D(a, .55) + '" stroke-width=".8" stroke-opacity=".7"/>';
    b += '<circle r="48.5" fill="url(#' + k + 'band)" stroke="' + L(a, .85) + '" stroke-width=".8"/>';
    b += '<circle r="46.5" fill="none" stroke="' + D(a, .6) + '" stroke-width="1"/>';
    b += '<circle r="40.5" fill="url(#' + k + 'well)"/>';
    for (i = 0; i < 48; i++) {
        var p1 = pol(41, i * 7.5), p2 = pol(i % 4 ? 44.5 : 46, i * 7.5);
        b += '<line x1="' + n(p1[0]) + '" y1="' + n(p1[1]) + '" x2="' + n(p2[0]) + '" y2="' + n(p2[1]) + '" stroke="' + D(a, .6) + '" stroke-width="' + (i % 4 ? .8 : 1.4) + '"/>';
    }
    b += '<circle r="38.5" fill="none" stroke="' + L(a, .5) + '" stroke-width=".7" stroke-opacity=".6"/>';
    for (i = 0; i < 12; i++) { var d = pol(35, i * 30 + 15); b += '<circle cx="' + n(d[0]) + '" cy="' + n(d[1]) + '" r="1.3" fill="' + L(a, .6) + '" fill-opacity=".85"/>'; }
    b += '<circle r="29.5" fill="' + D(a, .75) + '"/><circle r="28" fill="url(#' + k + 'band)"/><circle r="25.5" fill="url(#' + k + 'gem)"/>';
    for (i = 0; i < 8; i++)
        b += '<polygon points="0,0 ' + pt(pol(26, i * 45 - 90)) + ' ' + pt(pol(26, i * 45 - 45)) + '" fill="' + (i % 2 ? "#ffffff" : "#000000") + '" fill-opacity=".1"/>';
    b += '<path d="M-17,-12 A21,21 0 0 1 9,-21" fill="none" stroke="#ffffff" stroke-width="3" stroke-linecap="round" stroke-opacity=".55"/>';
    b += '<ellipse cx="-9" cy="-13" rx="5" ry="2.6" fill="#ffffff" fill-opacity=".45" transform="rotate(-35 -9 -13)"/>';
    b += '<path d="' + glyph + '" transform="translate(1.6,2)" fill="' + D(a, .8) + '" fill-opacity=".85"/>';
    b += '<path d="' + glyph + '" fill="url(#' + k + 'P)" stroke="' + D(a, .3) + '" stroke-width=".6"/>';
    [-90, 0, 90, 180].forEach(function(g) {
        b += '<polygon points="' + pt(pol(64, g)) + ' ' + pt(pol(55, g - 6)) + ' ' + pt(pol(48, g)) + ' ' + pt(pol(55, g + 6)) + '" fill="url(#' + k + 'pip)" stroke="' + D(a, .45) + '" stroke-width=".7"/>';
    });
    return svg("-70 -70 140 140", defs, b);
}

// ── Achievements hexagon ─────────────────────────────────────────────────
function hexp(r) { var out = []; for (var i = 0; i < 6; i++) out.push(pol(r, -90 + 60 * i)); return out; }
function pts(list) { return list.map(pt).join(" "); }
function hexgem(a, k) {
    k = k || "h";
    var o2 = hexp(60), o = hexp(54), m = hexp(42), t = hexp(31), i;
    var tones = [[L(a, .8), L(a, .35)], [L(a, .45), D(a, .05)], [D(a, .05), D(a, .45)], [D(a, .3), D(a, .65)], [D(a, .1), D(a, .45)], [L(a, .55), L(a, .1)]];
    var defs = glow(k + "g", a, 66) + metal(k + "frame", a, .35, 1)
        + rad(k + "tbl", [[0, D(a, .25)], [.75, D(a, .65)], [1, D(a, .82)]], 0, -12, 36)
        + lin(k + "tro", [[0, "#ffffff"], [.45, L(a, .65)], [1, L(a, .25)]], 0, 0, .4, 1)
        + lin(k + "leaf", [[0, L(a, .7)], [1, L(a, .2)]], 0, 0, 0, 1);
    for (i = 0; i < 6; i++) defs += lin(k + "f" + i, [[0, tones[i][0]], [1, tones[i][1]]], 0, 0, 0, 1);
    var b = '<circle r="68" fill="url(#' + k + 'g)"/>';
    b += '<polygon points="' + pts(o2) + '" fill="url(#' + k + 'frame)" stroke="' + D(a, .6) + '" stroke-width="1"/>';
    b += '<polygon points="' + pts(hexp(57.5)) + '" fill="none" stroke="' + L(a, .9) + '" stroke-width=".8" stroke-opacity=".8"/>';
    for (i = 0; i < 6; i++)
        b += '<polygon points="' + pt(o[i]) + ' ' + pt(o[(i + 1) % 6]) + ' ' + pt(m[(i + 1) % 6]) + ' ' + pt(m[i]) + '" fill="url(#' + k + 'f' + i + ')" stroke="' + D(a, .6) + '" stroke-width=".6" stroke-opacity=".6"/>';
    b += '<polygon points="' + pts(o) + '" fill="none" stroke="' + L(a, .85) + '" stroke-width="1.1"/>';
    for (i = 0; i < 6; i++)
        b += '<polygon points="' + pt(m[i]) + ' ' + pt(m[(i + 1) % 6]) + ' ' + pt(t[(i + 1) % 6]) + ' ' + pt(t[i]) + '" fill="' + (i === 0 || i === 5 ? "#ffffff" : "#000000") + '" fill-opacity="' + (i === 0 || i === 5 ? .12 : .22) + '"/>';
    b += '<polygon points="' + pts(t) + '" fill="url(#' + k + 'tbl)" stroke="' + D(a, .8) + '" stroke-width="1.2"/>';
    b += '<polygon points="' + pts(hexp(28.5)) + '" fill="none" stroke="' + L(a, .45) + '" stroke-width=".6" stroke-opacity=".6"/>';
    b += '<polyline points="' + pt(t[5]) + ' ' + pt(t[0]) + ' ' + pt(t[1]) + '" fill="none" stroke="#ffffff" stroke-width="1.3" stroke-opacity=".35"/>';
    [-1, 1].forEach(function(side) {
        for (var j = 0; j < 5; j++) {
            var ang = 110 + j * 22, c = pol(22, side < 0 ? ang : 180 - ang), rot = side < 0 ? ang + 90 : 90 - ang;
            b += '<ellipse cx="' + n(c[0]) + '" cy="' + n(c[1]) + '" rx="3.6" ry="1.6" fill="url(#' + k + 'leaf)" transform="rotate(' + n(rot) + ' ' + n(c[0]) + ' ' + n(c[1]) + ')"/>';
        }
    });
    b += '<g transform="translate(0,-1) scale(1.35)">'
       + '<path d="M-8.5,-12 H8.5 V-4 A8.5,8.5 0 0 1 -8.5,-4 Z" fill="url(#' + k + 'tro)" stroke="' + D(a, .4) + '" stroke-width=".5"/>'
       + '<path d="M-8.5,-10 H-12.5 V-7.5 A5.2,5.2 0 0 0 -7.4,-2.6" fill="none" stroke="' + L(a, .7) + '" stroke-width="1.9"/>'
       + '<path d="M8.5,-10 H12.5 V-7.5 A5.2,5.2 0 0 1 7.4,-2.6" fill="none" stroke="' + L(a, .7) + '" stroke-width="1.9"/>'
       + '<path d="M-5,-10.5 V-5 A4.5,4.5 0 0 0 -1,-0.8" fill="none" stroke="#ffffff" stroke-width="1.2" stroke-opacity=".8"/>'
       + '<rect x="-1.5" y="4.2" width="3" height="4.6" fill="' + L(a, .5) + '"/>'
       + '<path d="M-6.5,13.5 H6.5 V11 A2.2,2.2 0 0 0 4.3,8.8 H-4.3 A2.2,2.2 0 0 0 -6.5,11 Z" fill="url(#' + k + 'tro)" stroke="' + D(a, .4) + '" stroke-width=".5"/></g>';
    hexp(57).forEach(function(p) { b += '<circle cx="' + n(p[0]) + '" cy="' + n(p[1]) + '" r="2.2" fill="' + L(a, .85) + '" stroke="' + D(a, .5) + '" stroke-width=".6"/>'; });
    b += '<polyline points="' + pt(o2[5]) + ' ' + pt(o2[0]) + ' ' + pt(o2[1]) + '" fill="none" stroke="#ffffff" stroke-width="1.6" stroke-opacity=".55"/>';
    return svg("-70 -70 140 140", defs, b);
}

// ── Mythic star ──────────────────────────────────────────────────────────
// A thick four-point star (concave sides), each arm cut into a lit and a
// shaded half; an inset star gives the bevelled rim; a cut diamond in the
// middle; a slimmer star behind at 45°, soft rays, sparkles and a glow.
function star(R, w, rot) {   // 8 points: tips at R, waists at w
    var out = [];
    for (var i = 0; i < 8; i++) out.push(pol(i % 2 === 0 ? R : w, rot + i * 45));
    return out;
}
function armHalves(k, tag, R, w, rot, lit, shade, defsOut) {
    var b = "";
    for (var i = 0; i < 4; i++) {
        var ang = rot + i * 90, tip = pol(R, ang), l = pol(w, ang - 45), r = pol(w, ang + 45);
        var g1 = k + tag + i + "l", g2 = k + tag + i + "r";
        defsOut.push(lin(g1, [[0, lit[0]], [1, lit[1]]], 0, 0, 1, 1) + lin(g2, [[0, shade[0]], [1, shade[1]]], 1, 0, 0, 1));
        b += '<polygon points="0,0 ' + pt(l) + ' ' + pt(tip) + '" fill="url(#' + g1 + ')"/>';
        b += '<polygon points="0,0 ' + pt(tip) + ' ' + pt(r) + '" fill="url(#' + g2 + ')"/>';
    }
    return b;
}
function mythic(a, k) {
    var p = mythicParts(a, k || "y", true, true);
    return svg("-72 -72 144 144", p.defs, p.body);
}
// The star's drawing in its own units (tips at 62), as defs + body, so a
// bigger picture (mythicFrameArt) can place it. aura / rays optional.
function mythicParts(a, k, withAura, withRays) {
    var d = [];
    d.push(rad(k + "aura", [[0, L(a, .6), .6], [.4, L(a, .45), .22], [1, L(a, .3), 0]], 0, 0, 70));
    d.push(lin(k + "ray", [[0, L(a, .8), 0], [.5, L(a, .85), .45], [1, L(a, .8), 0]], 0, 0, 0, 1));
    d.push(rad(k + "gem", [[0, "#ffffff"], [.45, L(a, .9)], [1, L(a, .55)]], -3, -4, 16));
    var b = withAura ? '<circle r="70" fill="url(#' + k + 'aura)"/>' : "";
    if (withRays)
        for (var r = -90 + 22.5; r < 270; r += 45)
            b += '<polygon points="' + pt(pol(16, r - 2.5)) + ' ' + pt(pol(68, r)) + ' ' + pt(pol(16, r + 2.5)) + '" fill="url(#' + k + 'ray)"/>';
    // Back star at 45°, darker; long and thick enough to read beside the front arms.
    b += armHalves(k, "b", 55, 22, -45, [L(a, .5), L(a, .12)], [D(a, .08), D(a, .45)], d);
    b += '<polygon points="' + pts(star(55, 22, -45)) + '" fill="none" stroke="' + D(a, .55) + '" stroke-width="1" stroke-opacity=".85"/>';
    b += '<polygon points="' + pts(star(53.5, 21, -45)) + '" fill="none" stroke="' + L(a, .7) + '" stroke-width=".6" stroke-opacity=".6"/>';
    // Main star: thick arms (waist 25 for tips at 62), lit/shaded halves.
    b += armHalves(k, "f", 62, 25, -90, ["#ffffff", L(a, .5)], [L(a, .35), D(a, .25)], d);
    b += '<polygon points="' + pts(star(62, 25, -90)) + '" fill="none" stroke="' + D(a, .5) + '" stroke-width="1.2"/>';
    b += '<polygon points="' + pts(star(60.5, 24, -90)) + '" fill="none" stroke="' + L(a, .9) + '" stroke-width=".9" stroke-opacity=".9"/>';
    // Inset star: the bevel's inner face, then its dark groove.
    b += armHalves(k, "i", 44, 17.5, -90, [L(a, .8), L(a, .3)], [L(a, .2), D(a, .3)], d);
    b += '<polygon points="' + pts(star(44, 17.5, -90)) + '" fill="none" stroke="' + D(a, .55) + '" stroke-width="1.4"/>';
    b += '<polygon points="' + pts(star(42.5, 16.5, -90)) + '" fill="none" stroke="' + L(a, .85) + '" stroke-width=".6" stroke-opacity=".8"/>';
    // Centre: a cut diamond with a bright table.
    var dia = [pol(17, -90), pol(17, 0), pol(17, 90), pol(17, 180)];
    b += '<polygon points="' + pts(dia) + '" fill="' + D(a, .45) + '"/>';
    b += '<polygon points="' + pts([pol(15, -90), pol(15, 0), pol(15, 90), pol(15, 180)]) + '" fill="url(#' + k + 'gem)" stroke="' + L(a, .6) + '" stroke-width=".8"/>';
    b += '<polygon points="' + pts([pol(7.5, -90), pol(7.5, 0), pol(7.5, 90), pol(7.5, 180)]) + '" fill="#ffffff" fill-opacity=".9"/>';
    b += '<polygon points="0,-15 0,15 -15,0" fill="#ffffff" fill-opacity=".15"/>';
    // Highlight along the top-left edges of the upper arm.
    b += '<polyline points="' + pt(pol(25, -135)) + ' ' + pt(pol(62, -90)) + '" fill="none" stroke="#ffffff" stroke-width="1.4" stroke-opacity=".7"/>';
    function spark(x, y, s, o) {
        return '<polygon points="' + [[x, y - s], [x + s * .22, y - s * .22], [x + s, y], [x + s * .22, y + s * .22], [x, y + s], [x - s * .22, y + s * .22], [x - s, y], [x - s * .22, y - s * .22]].map(pt).join(" ") + '" fill="#ffffff" fill-opacity="' + o + '"/>';
    }
    if (withRays) b += spark(40, -44, 5, .95) + spark(-46, 34, 3.5, .8) + spark(50, 38, 2.6, .7) + spark(-36, -50, 2.4, .6);
    return { defs: d.join(""), body: b };
}

// ── Locked Mythic ────────────────────────────────────────────────────────
// Before a game is 100%: a dark disc in a laurel wreath with a padlock, in
// greys, as the console shows a Mythic Achievement you haven't earned. The
// accent only tints the wreath's highlights a little.
function leaf(base, ang, len, wid, side) {
    // A leaf from base, pointing along ang, leaning outward by side.
    var a = (ang + side * 28) * Math.PI / 180;
    var tip = [base[0] + Math.cos(a) * len, base[1] + Math.sin(a) * len];
    var mid = [(base[0] + tip[0]) / 2, (base[1] + tip[1]) / 2];
    var nx = -Math.sin(a) * wid, ny = Math.cos(a) * wid;
    return "M" + pt(base) + " Q" + pt([mid[0] + nx, mid[1] + ny]) + " " + pt(tip)
         + " Q" + pt([mid[0] - nx, mid[1] - ny]) + " " + pt(base) + "Z";
}
function mythicLocked(a, k) {
    k = k || "z";
    var d = [];
    d.push(rad(k + "disc", [[0, "#4a4a4a"], [.7, "#2c2c2c"], [1, "#1c1c1c"]], -10, -14, 60));
    d.push(lin(k + "leaf", [[0, mix("#d8d8d8", L(a, .6), .15)], [1, "#7c7c7c"]], 0, 0, 1, 1));
    d.push(lin(k + "lock", [[0, "#e6e6e6"], [1, "#9a9a9a"]], 0, 0, 0, 1));
    var b = "", i, side;
    // Wreath: two branches up the sides from the bottom, open at the top.
    for (side = -1; side <= 1; side += 2) {
        var from = 90 + side * 16, to = 90 + side * 150, R = 55;
        var p0 = pol(R, from), p1 = pol(R, to);
        b += '<path d="M' + pt(p0) + ' A' + R + ',' + R + ' 0 0 ' + (side < 0 ? 0 : 1) + ' ' + pt(p1)
           + '" fill="none" stroke="#8a8a8a" stroke-width="2.2"/>';
        for (i = 0; i < 8; i++) {
            var t = from + (to - from) * (i + .5) / 8;
            var base = pol(R, t), dir = t + side * 90;           // along the branch, upward
            b += '<path d="' + leaf(base, dir, 15, 4.6, side) + '" fill="url(#' + k + 'leaf)" stroke="#5a5a5a" stroke-width=".6"/>';
            b += '<path d="' + leaf(base, dir, 13, 4.2, -side) + '" fill="url(#' + k + 'leaf)" stroke="#5a5a5a" stroke-width=".6"/>';
        }
    }
    b += '<circle r="44" fill="url(#' + k + 'disc)" stroke="#8c8c8c" stroke-width="2"/>';
    b += '<circle r="40.5" fill="none" stroke="#000000" stroke-opacity=".35" stroke-width="1.2"/>';
    // Padlock.
    b += '<path d="M-10,-4 v-8 a10,10 0 0 1 20,0 v8" fill="none" stroke="url(#' + k + 'lock)" stroke-width="5"/>';
    b += '<rect x="-16" y="-5" width="32" height="25" rx="4" fill="url(#' + k + 'lock)" stroke="#5c5c5c" stroke-width=".8"/>';
    b += '<circle cy="5" r="3.6" fill="#3a3a3a"/><rect x="-1.5" y="6" width="3" height="8" rx="1" fill="#3a3a3a"/>';
    return svg("-72 -72 144 144", d.join(""), b);
}

// ── Mythic frame for game art ────────────────────────────────────────────
// Everything Xbox draws on a Mythic game's art, as one overlay over the
// picture (transparent in the middle), 200 units wide and H tall (H = 200 x
// the picture's height / width, so box art and square icons both fit):
//   - the art deepening into your accent at the bottom, with a few specks
//   - a bright border with fine light and dark lines either side, rounded at
//     every corner (`r` units), and small brackets inside the top corners
//   - stepped light bars up both lower sides, each capped with a diamond
//   - laurel branches out either side of the bottom centre
//   - the header's faceted Mythic star with its back star, short rays, a
//     glow behind and sparkles round it
//   - a glowing sparkle in each bottom corner
// Original shapes, not Xbox's artwork.
function mythicFrameArt(a, k, r, H) {
    k = k || "mf"; r = r === undefined ? 10 : r; H = H || 200;
    var d = [], b = "", i, side;
    d.push(lin(k + "band", [[0, D(a, .35), 0], [.4, D(a, .3), .3], [.75, D(a, .2), .72], [1, D(a, .1), .92]], 0, 0, 0, 1));
    d.push(lin(k + "rim", [[0, L(a, .7)], [.25, L(a, .35)], [.7, a], [1, L(a, .5)]], 0, 0, 0, 1));
    d.push(lin(k + "bar", [[0, L(a, .35), 0], [.3, L(a, .3), .85], [1, L(a, .55), 1]], 0, 0, 0, 1));
    d.push(lin(k + "lf", [[0, L(a, .92)], [1, L(a, .5)]], 0, 0, 0, 1));
    d.push(rad(k + "glow", [[0, L(a, .75), .85], [.45, L(a, .55), .35], [1, L(a, .4), 0]], 100, H - 34, 50));
    d.push(rad(k + "sp", [[0, "#ffffff", 1], [.3, L(a, .8), .8], [1, L(a, .5), 0]], 0, 0, 10));
    // The accent band, from just above halfway down.
    b += '<rect x="0" y="' + n(H * .5) + '" width="200" height="' + n(H * .5) + '" fill="url(#' + k + 'band)"/>';
    // Specks of light in the band.
    var specks = [[40, .80, 1.1], [62, .70, .8], [150, .74, 1], [168, .84, .7], [86, .62, .7], [122, .66, .9], [30, .66, .6]];
    for (i = 0; i < specks.length; i++)
        b += '<circle cx="' + specks[i][0] + '" cy="' + n(H * specks[i][1]) + '" r="' + specks[i][2] + '" fill="' + L(a, .92) + '" fill-opacity=".8"/>';
    // The border, rounded at every corner, inset by o.
    function shape(o) {
        var rr = Math.max(0, r - o), x0 = o, y0 = o, x1 = 200 - o, y1 = H - o;
        return "M" + n(x0 + rr) + "," + n(y0) + " L" + n(x1 - rr) + "," + n(y0) + " Q" + n(x1) + "," + n(y0) + " " + n(x1) + "," + n(y0 + rr)
             + " L" + n(x1) + "," + n(y1 - rr) + " Q" + n(x1) + "," + n(y1) + " " + n(x1 - rr) + "," + n(y1)
             + " L" + n(x0 + rr) + "," + n(y1) + " Q" + n(x0) + "," + n(y1) + " " + n(x0) + "," + n(y1 - rr)
             + " L" + n(x0) + "," + n(y0 + rr) + " Q" + n(x0) + "," + n(y0) + " " + n(x0 + rr) + "," + n(y0) + "Z";
    }
    b += '<path d="' + shape(3.5) + '" fill="none" stroke="url(#' + k + 'rim)" stroke-width="7"/>';
    b += '<path d="' + shape(0.6) + '" fill="none" stroke="' + D(a, .35) + '" stroke-width="1.2"/>';
    b += '<path d="' + shape(2) + '" fill="none" stroke="' + L(a, .85) + '" stroke-width=".7" stroke-opacity=".7"/>';
    b += '<path d="' + shape(7.6) + '" fill="none" stroke="' + L(a, .9) + '" stroke-width="1.1" stroke-opacity=".9"/>';
    b += '<path d="' + shape(8.8) + '" fill="none" stroke="' + D(a, .4) + '" stroke-width="1" stroke-opacity=".7"/>';
    // Brackets inside the top corners.
    for (side = 0; side < 2; side++) {
        var bx = side ? 200 - 14 : 14, dx = side ? -16 : 16;
        b += '<path d="M' + n(bx) + ',' + n(14 + 16) + ' L' + n(bx) + ',14 L' + n(bx + dx) + ',14" fill="none" stroke="' + L(a, .85) + '" stroke-width="1.6" stroke-opacity=".85"/>';
        b += '<rect x="' + n(bx - 1.6) + '" y="12.4" width="3.2" height="3.2" fill="#ffffff" transform="rotate(45 ' + n(bx) + ' 14)"/>';
    }
    // Stepped bars up the lower sides, capped with diamonds, on a shared foot.
    for (side = 0; side < 2; side++) {
        var bars = [[14, H - 92], [19.5, H - 76], [25, H - 60]], footY = H - 17;
        for (i = 0; i < bars.length; i++) {
            var x = side ? 200 - bars[i][0] : bars[i][0], top = bars[i][1];
            b += '<rect x="' + n(x - 2) + '" y="' + n(top) + '" width="4" height="' + n(footY - top) + '" fill="url(#' + k + 'bar)"/>';
            b += '<rect x="' + n(side ? x - 2 : x + 1.1) + '" y="' + n(top + 2) + '" width=".9" height="' + n(footY - top - 2) + '" fill="' + L(a, .92) + '" fill-opacity=".8"/>';
            b += '<rect x="' + n(x - 2.2) + '" y="' + n(top - 2.2) + '" width="4.4" height="4.4" fill="' + L(a, .95) + '" transform="rotate(45 ' + n(x) + ' ' + n(top) + ')"/>';
        }
        var fx0 = side ? 200 - 30 : 10;
        b += '<rect x="' + n(fx0) + '" y="' + n(footY) + '" width="20" height="2.4" fill="' + L(a, .8) + '"/>';
    }
    // Glow behind the star.
    b += '<circle cx="100" cy="' + n(H - 34) + '" r="50" fill="url(#' + k + 'glow)"/>';
    // Laurel branches from beside the star out along the bottom.
    for (side = -1; side <= 1; side += 2) {
        var x0 = 100 + side * 14, x1 = 100 + side * 70, y0 = H - 23, y1 = H - 28;
        b += '<path d="M' + n(x0) + ',' + n(y0) + ' Q' + n(100 + side * 44) + ',' + n(y0 + 3) + ' ' + n(x1) + ',' + n(y1) + '" fill="none" stroke="' + L(a, .8) + '" stroke-width="2"/>';
        for (i = 0; i < 8; i++) {
            var t = (i + .5) / 8.4, lx = x0 + (x1 - x0) * t;
            var ly = (1 - t) * (1 - t) * y0 + 2 * (1 - t) * t * (y0 + 3) + t * t * y1;
            var len = 15 - i * .8, wid = 4.6 - i * .25;
            b += '<path d="' + leaf([lx, ly], side > 0 ? -12 : 192, len, wid, -1 * side) + '" fill="url(#' + k + 'lf)" stroke="' + D(a, .3) + '" stroke-width=".5"/>';
            b += '<path d="' + leaf([lx, ly], side > 0 ? 12 : 168, len * .9, wid * .9, side) + '" fill="url(#' + k + 'lf)" stroke="' + D(a, .3) + '" stroke-width=".5"/>';
        }
        // A berry at the tip.
        b += '<circle cx="' + n(x1 + side * 3) + '" cy="' + n(y1 - 1) + '" r="2" fill="' + L(a, .9) + '"/>';
    }
    // The star: the header's faceted star with its back star, short rays and
    // sparkles, a dark halo under it so it reads over any art.
    var st = mythicParts(a, k + "s", false, true);
    d.push(st.defs);
    b += '<g transform="translate(100,' + n(H - 36) + ') scale(.56)">'
       + '<polygon points="' + pts(star(66, 27, -90)) + '" fill="' + D(a, .5) + '" opacity=".55"/>'
       + st.body + '</g>';
    // Sparkles in the bottom corners.
    function spark(x, y, s) {   // a glow and a four-point star, s units across
        return '<g transform="translate(' + n(x) + ',' + n(y) + ') scale(' + n(s / 10) + ')">'
             + '<circle r="11" fill="url(#' + k + 'sp)"/>'
             + '<path d="M0,-10 Q1.4,-1.4 10,0 Q1.4,1.4 0,10 Q-1.4,1.4 -10,0 Q-1.4,-1.4 0,-10Z" fill="#ffffff"/></g>';
    }
    b += spark(20, H - 22, 9) + spark(180, H - 22, 9);
    return svg("0 0 200 " + n(H), d.join(""), b);
}
function sparkle(a) {
    return svg("-10 -10 20 20", "", '<path d="M0,-10 Q1.4,-1.4 10,0 Q1.4,1.4 0,10 Q-1.4,1.4 -10,0 Q-1.4,-1.4 0,-10Z" fill="' + L(a, .8) + '"/>');
}

function dataUrl(svgText) { return "data:image/svg+xml;utf8," + encodeURIComponent(svgText); }
