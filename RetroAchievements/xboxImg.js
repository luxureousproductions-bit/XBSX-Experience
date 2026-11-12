// XBSX-Experience – xboxImg.js
// Xbox picture addresses, made loadable. Pure functions (tested by
// tools/harness/test_xboximg.js with node; used by XboxData.qml and XImg.qml).
//
// What a device showed (build 212's log):
//   - The activity feed and gamerpics come as http://images-eds.xboxlive.com/…
//     Just swapping http for https fails ("SSL handshake failed"): that host
//     has no valid certificate. Its https twin is images-eds-ssl.xboxlive.com
//     (and image-ssl.xboxlive.com for image.xboxlive.com).
//   - A gamerpic (displayPicRaw) ends "&background=0xababab&mode=Padding&format=png".
//     mode=Padding without a size is refused ("Bad Request"): it needs w and h.
// Only hosts known to serve https are changed; anything else stays as it came.
.pragma library

var twins = { "images-eds.xboxlive.com": "images-eds-ssl.xboxlive.com", "image.xboxlive.com": "image-ssl.xboxlive.com" };

// http -> https where that works: the two hosts above by their -ssl twins,
// Microsoft's store and CDN hosts as they are.
function secure(u) {
    u = String(u || "");
    if (u.indexOf("//") === 0) u = "https:" + u;
    var m = /^http:\/\/([^\/]+)(\/.*)?$/.exec(u);
    if (!m) return u;
    var host = m[1].toLowerCase(), rest = m[2] || "";
    if (twins[host]) return "https://" + twins[host] + rest;
    if (/(^|\.)(microsoft\.com|s-microsoft\.com|xboxlive\.com|gamerpics\.xboxlive\.com|akamaized\.net)$/.test(host) && host.indexOf("images-eds") < 0)
        return "https://" + host + rest;
    return u;
}
// mode=Padding with no size: give it one.
function sized(u, px) {
    if (/[?&]mode=Padding/i.test(u) && !/[?&]w=\d+/.test(u)) return u + "&w=" + px + "&h=" + px;
    return u;
}
// The same picture with the padding options taken off.
function stripped(u) {
    return u.replace(/&background=[^&]*/i, "").replace(/&mode=Padding/i, "").replace(/&format=png/i, "");
}
// What to try, in order: the https address with a size where it needs one,
// the same without the padding options, then the address as it came.
function chain(u, px) {
    u = String(u || "");
    if (u === "") return [];
    var s = secure(u), out = [], seen = {};
    [sized(s, px || 208), stripped(s), u].forEach(function(x) { if (x && !seen[x]) { seen[x] = true; out.push(x); } });
    return out;
}
