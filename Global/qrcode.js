.pragma library
// XBSX-Experience – qrcode.js
// A QR code encoder, so a sign-in QR is drawn on the device and never sent
// to an online QR service (that would leak the link it holds).
//
// A plain-JavaScript port of the encoder in Project Nayuki's "QR Code
// generator library" (TypeScript version), byte mode only:
//   Copyright (c) Project Nayuki. (MIT License)
//   https://www.nayuki.io/page/qr-code-generator-library
//   Permission is hereby granted, free of charge, to any person obtaining a
//   copy of this software and associated documentation files (the
//   "Software"), to deal in the Software without restriction, including
//   without limitation the rights to use, copy, modify, merge, publish,
//   distribute, sublicense, and/or sell copies of the Software, and to permit
//   persons to whom the Software is furnished to do so, subject to the
//   following conditions: the above copyright notice and this permission
//   notice shall be included in all copies or substantial portions of the
//   Software. The Software is provided "as is", without warranty of any kind.
//
// encode(text, ecl) -> { size: n, modules: [[bool]] } (true = dark), ecl
// "L" | "M" (default) | "Q" | "H"; the version is the smallest that fits and
// the error correction is raised while it still fits, as the original does.

var ECC_CODEWORDS_PER_BLOCK = [
    [-1,  7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
    [-1, 10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28],
    [-1, 13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
    [-1, 17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28, 30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30]
];
var NUM_ERROR_CORRECTION_BLOCKS = [
    [-1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 4,  4,  4,  4,  4,  6,  6,  6,  6,  7,  8,  8,  9,  9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25],
    [-1, 1, 1, 1, 2, 2, 4, 4, 4, 5, 5,  5,  8,  9,  9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49],
    [-1, 1, 1, 2, 2, 4, 4, 6, 6, 8, 8,  8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68],
    [-1, 1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25, 25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81]
];
var ECL_ORDINAL = { L: 0, M: 1, Q: 2, H: 3 };
var ECL_FORMAT = [1, 0, 3, 2];          // format bits for L, M, Q, H
var PENALTY_N1 = 3, PENALTY_N2 = 3, PENALTY_N3 = 40, PENALTY_N4 = 10;

function appendBits(val, len, bb) { for (var i = len - 1; i >= 0; i--) bb.push((val >>> i) & 1); }
function getBit(x, i) { return ((x >>> i) & 1) !== 0; }

function utf8Bytes(s) {
    // UTF-8 from %XX escapes (no unescape(), which not every JS engine has).
    var out = [], e = encodeURIComponent(String(s));
    for (var i = 0; i < e.length; i++) {
        if (e.charAt(i) === "%") { out.push(parseInt(e.substr(i + 1, 2), 16)); i += 2; }
        else out.push(e.charCodeAt(i));
    }
    return out;
}
function numRawDataModules(ver) {
    var result = (16 * ver + 128) * ver + 64;
    if (ver >= 2) {
        var numAlign = Math.floor(ver / 7) + 2;
        result -= (25 * numAlign - 10) * numAlign - 55;
        if (ver >= 7) result -= 36;
    }
    return result;
}
function numDataCodewords(ver, ecl) {
    return Math.floor(numRawDataModules(ver) / 8) - ECC_CODEWORDS_PER_BLOCK[ecl][ver] * NUM_ERROR_CORRECTION_BLOCKS[ecl][ver];
}
function rsMultiply(x, y) {
    var z = 0;
    for (var i = 7; i >= 0; i--) { z = (z << 1) ^ ((z >>> 7) * 0x11D); z ^= ((y >>> i) & 1) * x; }
    return z & 0xFF;
}
function rsDivisor(degree) {
    var result = [];
    for (var i = 0; i < degree - 1; i++) result.push(0);
    result.push(1);
    var root = 1;
    for (var k = 0; k < degree; k++) {
        for (var j = 0; j < result.length; j++) {
            result[j] = rsMultiply(result[j], root);
            if (j + 1 < result.length) result[j] ^= result[j + 1];
        }
        root = rsMultiply(root, 0x02);
    }
    return result;
}
function rsRemainder(data, divisor) {
    var result = divisor.map(function() { return 0; });
    for (var i = 0; i < data.length; i++) {
        var factor = data[i] ^ result.shift();
        result.push(0);
        for (var j = 0; j < divisor.length; j++) result[j] ^= rsMultiply(divisor[j], factor);
    }
    return result;
}

function encode(text, eclName) {
    var data = utf8Bytes(text);
    var ecl = ECL_ORDINAL[eclName || "M"];
    if (ecl === undefined) ecl = 1;
    var version, used;
    for (version = 1; ; version++) {
        var ccBits = version <= 9 ? 8 : 16;
        used = 4 + ccBits + data.length * 8;
        if (used <= numDataCodewords(version, ecl) * 8) break;
        if (version >= 40) throw new Error("Data too long");
    }
    for (var e = ecl + 1; e <= 3; e++) if (used <= numDataCodewords(version, e) * 8) ecl = e;

    var bb = [];
    appendBits(0x4, 4, bb);
    appendBits(data.length, version <= 9 ? 8 : 16, bb);
    for (var b = 0; b < data.length; b++) appendBits(data[b], 8, bb);
    var cap = numDataCodewords(version, ecl) * 8;
    appendBits(0, Math.min(4, cap - bb.length), bb);
    appendBits(0, (8 - bb.length % 8) % 8, bb);
    for (var pad = 0xEC; bb.length < cap; pad ^= 0xEC ^ 0x11) appendBits(pad, 8, bb);
    var codewords = [];
    while (codewords.length * 8 < bb.length) codewords.push(0);
    for (var i = 0; i < bb.length; i++) codewords[i >>> 3] |= bb[i] << (7 - (i & 7));

    var size = version * 4 + 17;
    var modules = [], isFunction = [];
    for (var y = 0; y < size; y++) {
        var r1 = [], r2 = [];
        for (var x = 0; x < size; x++) { r1.push(false); r2.push(false); }
        modules.push(r1); isFunction.push(r2);
    }
    function setF(x, y, dark) { modules[y][x] = dark; isFunction[y][x] = true; }
    function finder(cx, cy) {
        for (var dy = -4; dy <= 4; dy++) for (var dx = -4; dx <= 4; dx++) {
            var d = Math.max(Math.abs(dx), Math.abs(dy)), xx = cx + dx, yy = cy + dy;
            if (xx >= 0 && xx < size && yy >= 0 && yy < size) setF(xx, yy, d !== 2 && d !== 4);
        }
    }
    function align(cx, cy) {
        for (var dy = -2; dy <= 2; dy++) for (var dx = -2; dx <= 2; dx++)
            setF(cx + dx, cy + dy, Math.max(Math.abs(dx), Math.abs(dy)) !== 1);
    }
    function alignPositions() {
        if (version === 1) return [];
        var n = Math.floor(version / 7) + 2;
        var step = Math.floor((version * 8 + n * 3 + 5) / (n * 4 - 4)) * 2;
        var res = [6];
        for (var pos = size - 7; res.length < n; pos -= step) res.splice(1, 0, pos);
        return res;
    }
    function formatBits(mask) {
        var d = ECL_FORMAT[ecl] << 3 | mask, rem = d;
        for (var i = 0; i < 10; i++) rem = (rem << 1) ^ ((rem >>> 9) * 0x537);
        var bits = (d << 10 | rem) ^ 0x5412;
        for (i = 0; i <= 5; i++) setF(8, i, getBit(bits, i));
        setF(8, 7, getBit(bits, 6)); setF(8, 8, getBit(bits, 7)); setF(7, 8, getBit(bits, 8));
        for (i = 9; i < 15; i++) setF(14 - i, 8, getBit(bits, i));
        for (i = 0; i < 8; i++) setF(size - 1 - i, 8, getBit(bits, i));
        for (i = 8; i < 15; i++) setF(8, size - 15 + i, getBit(bits, i));
        setF(8, size - 8, true);
    }
    function versionBits() {
        if (version < 7) return;
        var rem = version;
        for (var i = 0; i < 12; i++) rem = (rem << 1) ^ ((rem >>> 11) * 0x1F25);
        var bits = version << 12 | rem;
        for (i = 0; i < 18; i++) {
            var c = getBit(bits, i), a = size - 11 + i % 3, bb2 = Math.floor(i / 3);
            setF(a, bb2, c); setF(bb2, a, c);
        }
    }
    // Function patterns.
    for (i = 0; i < size; i++) { setF(6, i, i % 2 === 0); setF(i, 6, i % 2 === 0); }
    finder(3, 3); finder(size - 4, 3); finder(3, size - 4);
    var ap = alignPositions(), na = ap.length;
    for (i = 0; i < na; i++) for (var j = 0; j < na; j++)
        if (!(i === 0 && j === 0 || i === 0 && j === na - 1 || i === na - 1 && j === 0)) align(ap[i], ap[j]);
    formatBits(0);
    versionBits();

    // Error correction, interleaved.
    var numBlocks = NUM_ERROR_CORRECTION_BLOCKS[ecl][version], eccLen = ECC_CODEWORDS_PER_BLOCK[ecl][version];
    var raw = Math.floor(numRawDataModules(version) / 8);
    var numShort = numBlocks - raw % numBlocks, shortLen = Math.floor(raw / numBlocks);
    var blocks = [], div = rsDivisor(eccLen), k;
    for (i = 0, k = 0; i < numBlocks; i++) {
        var dat = codewords.slice(k, k + shortLen - eccLen + (i < numShort ? 0 : 1));
        k += dat.length;
        var ecc = rsRemainder(dat, div);
        if (i < numShort) dat.push(0);
        blocks.push(dat.concat(ecc));
    }
    var all = [];
    for (i = 0; i < blocks[0].length; i++)
        for (j = 0; j < blocks.length; j++)
            if (i !== shortLen - eccLen || j >= numShort) all.push(blocks[j][i]);

    // Codewords, zigzag.
    var bit = 0;
    for (var right = size - 1; right >= 1; right -= 2) {
        if (right === 6) right = 5;
        for (var vert = 0; vert < size; vert++) for (var jj = 0; jj < 2; jj++) {
            var xx = right - jj, upward = ((right + 1) & 2) === 0, yy = upward ? size - 1 - vert : vert;
            if (!isFunction[yy][xx] && bit < all.length * 8) { modules[yy][xx] = getBit(all[bit >>> 3], 7 - (bit & 7)); bit++; }
        }
    }

    function applyMask(m) {
        for (var y = 0; y < size; y++) for (var x = 0; x < size; x++) {
            var inv;
            switch (m) {
            case 0: inv = (x + y) % 2 === 0; break;
            case 1: inv = y % 2 === 0; break;
            case 2: inv = x % 3 === 0; break;
            case 3: inv = (x + y) % 3 === 0; break;
            case 4: inv = (Math.floor(x / 3) + Math.floor(y / 2)) % 2 === 0; break;
            case 5: inv = x * y % 2 + x * y % 3 === 0; break;
            case 6: inv = (x * y % 2 + x * y % 3) % 2 === 0; break;
            default: inv = ((x + y) % 2 + x * y % 3) % 2 === 0;
            }
            if (!isFunction[y][x] && inv) modules[y][x] = !modules[y][x];
        }
    }
    function addHistory(len, hist) { if (hist[0] === 0) len += size; hist.pop(); hist.unshift(len); }
    function countPatterns(h) {
        var n = h[1];
        var core = n > 0 && h[2] === n && h[3] === n * 3 && h[4] === n && h[5] === n;
        return (core && h[0] >= n * 4 && h[6] >= n ? 1 : 0) + (core && h[6] >= n * 4 && h[0] >= n ? 1 : 0);
    }
    function terminate(color, len, hist) {
        if (color) { addHistory(len, hist); len = 0; }
        len += size; addHistory(len, hist);
        return countPatterns(hist);
    }
    function penalty() {
        var result = 0, x, y;
        for (var pass = 0; pass < 2; pass++) {
            for (var a = 0; a < size; a++) {
                var runColor = false, run = 0, hist = [0, 0, 0, 0, 0, 0, 0];
                for (var b = 0; b < size; b++) {
                    var c = pass === 0 ? modules[a][b] : modules[b][a];
                    if (c === runColor) { run++; if (run === 5) result += PENALTY_N1; else if (run > 5) result++; }
                    else {
                        addHistory(run, hist);
                        if (!runColor) result += countPatterns(hist) * PENALTY_N3;
                        runColor = c; run = 1;
                    }
                }
                result += terminate(runColor, run, hist) * PENALTY_N3;
            }
        }
        for (y = 0; y < size - 1; y++) for (x = 0; x < size - 1; x++) {
            var col = modules[y][x];
            if (col === modules[y][x + 1] && col === modules[y + 1][x] && col === modules[y + 1][x + 1]) result += PENALTY_N2;
        }
        var dark = 0;
        for (y = 0; y < size; y++) for (x = 0; x < size; x++) if (modules[y][x]) dark++;
        var total = size * size;
        result += (Math.ceil(Math.abs(dark * 20 - total * 10) / total) - 1) * PENALTY_N4;
        return result;
    }
    var best = 0, min = 1e9;
    for (var m = 0; m < 8; m++) {
        applyMask(m); formatBits(m);
        var p = penalty();
        if (p < min) { min = p; best = m; }
        applyMask(m);
    }
    applyMask(best); formatBits(best);
    return { size: size, modules: modules };
}

// The code as an SVG data URL: one path, dark on light, with the quiet zone
// (4 modules) the standard asks for. One Image draws it, no Canvas.
function svgDataUrl(text, dark, light) {
    var q = encode(text, "M"), n = q.size, b = 4, path = "";
    for (var y = 0; y < n; y++) for (var x = 0; x < n; x++)
        if (q.modules[y][x]) path += "M" + (x + b) + "," + (y + b) + "h1v1h-1z";
    var w = n + b * 2;
    // Width and height in user units: QtSvg wants a size, not only a viewBox.
    var svg = "<svg xmlns='http://www.w3.org/2000/svg' width='" + w * 8 + "' height='" + w * 8 + "' viewBox='0 0 " + w + " " + w + "' shape-rendering='crispEdges'>"
            + "<rect width='" + w + "' height='" + w + "' fill='" + (light || "#ffffff") + "'/>"
            + "<path d='" + path + "' fill='" + (dark || "#000000") + "'/></svg>";
    return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
}
