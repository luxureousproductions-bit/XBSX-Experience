// XBSX-Experience – XboxFeed.qml
// Live Xbox content for Home's tiles (Settings › Home): Game Pass on the
// third, Xbox news on the fourth, one XboxFeed each:
//   "news"     Xbox Wire's RSS feed (news.xbox.com/en-us/feed/): headline,
//              link and the post's first image (the feed has no media tags;
//              the image is the first <img> in content:encoded).
//   "gamepass" Game Pass' "Recently added" cloud list. Microsoft's own
//              catalog endpoints, the ones the Xbox app uses; unofficial and
//              undocumented, so they may change without notice:
//                catalog.gamepass.com/sigls/v2?id=<list>  -> product ids
//                displaycatalog.mp.microsoft.com/v7.0/products?bigIds=...
//                                                         -> titles, art
//              A opens the game in Xbox Cloud Gaming:
//                https://www.xbox.com/<locale>/play/launch/<slug>/<productId>
// Requests start a moment after Home shows, at most every 30 min (news) or
// 1 h (Game Pass). What was fetched is kept in api.memory so the tile shows
// at once next start, and offline.
import QtQuick 2.15

Item {
id: feed
    property string mode: "news"            // "news" | "gamepass" | ""
    property bool live: false               // Home is showing: fetch / rotate only then
    // Harness only: a folder of saved responses read instead of the network
    // (tools/harness/fixtures; androidrun sets it). Empty on a device.
    property string fixtureDir: ""
    property int rotateMs: 10000
    // Home rotates its live tiles itself (one at a time, never two fades
    // together): the feed's own timer then stays off.
    property bool hostRotates: false

    readonly property string market: "US"
    readonly property string lang: "en-us"
    // The cloud catalog's "Recently added" list.
    readonly property string cloudNewList: "f13cf6b4-57e6-4459-89df-6aec18cf0538"

    // [{ title, link, image, date, summary }] / [{ title, id, image, link }]
    property var newsItems: []
    // Each article's full HTML (Xbox Wire's content:encoded, rss2json's
    // content), by link: kept in memory only, so the saved cache stays small.
    // An item with none (Pure Xbox carries a summary; a cached item from a
    // previous start) shows its summary in the reader.
    property var bodies: ({})
    property bool bodiesFetched: false      // this start: a fetch has filled bodies
    property int bodiesRev: 0
    signal newsLoaded()
    function bodyOf(it) { return (it && bodies[it.link]) ? bodies[it.link] : ""; }
    property var passItems: []
    property bool newsFailed: false
    property bool passFailed: false
    // Why the last fetch failed, shown on the tile ("HTTP 403", "no
    // connection", "not a feed"…), so a device test says what went wrong.
    property string newsWhy: ""
    property string passWhy: ""
    readonly property string why: mode === "gamepass" ? passWhy : newsWhy
    property bool busy: false
    readonly property var items: mode === "gamepass" ? passItems : newsItems
    readonly property bool failed: mode === "gamepass" ? passFailed : newsFailed
    property int index: 0
    property int prevIndex: -1
    property bool flip: false
    readonly property var current: items.length > 0 ? items[index % items.length] : null
    readonly property var previous: (items.length > 1 && prevIndex >= 0) ? items[prevIndex % items.length] : null

    function next() {
        if (items.length < 2) return;
        prevIndex = index; index = (index + 1) % items.length; flip = !flip;
        console.log("[feed] rotate " + index + " at " + Date.now());
    }
    Timer { interval: feed.rotateMs; repeat: true; running: feed.live && !feed.hostRotates && feed.items.length > 1; onTriggered: feed.next() }

    // ── Cache ────────────────────────────────────────────────────────────
    function loadCache() {
        var n = api.memory.has("Xbox news cache") ? api.memory.get("Xbox news cache") : null;
        if (n && n.items) {
            // Build 168 kept "&#038;" in some saved picture addresses.
            var fixed = [];
            for (var i = 0; i < n.items.length; i++) { var it = Object.assign({}, n.items[i]); it.image = ents(it.image || ""); fixed.push(it); }
            newsItems = fixed; if (n.source) newsSource = n.source;
        }
        var p = api.memory.has("Game Pass cache") ? api.memory.get("Game Pass cache") : null;
        if (p && p.items) passItems = p.items;
    }
    function cacheAge(key) {
        var c = api.memory.has(key) ? api.memory.get(key) : null;
        return (c && c.t) ? Date.now() - c.t : 1e12;
    }
    Component.onCompleted: loadCache()

    // A moment after Home is up, then whenever it comes back, if stale.
    Timer { id: kick; interval: 2000; onTriggered: feed.refresh(false) }
    onLiveChanged: if (live) kick.restart()
    onModeChanged: if (live) kick.restart()
    function refresh(force) {
        if (mode === "news" && (force || cacheAge("Xbox news cache") > 30 * 60000)) fetchNews();
        if (mode === "gamepass" && (force || cacheAge("Game Pass cache") > 60 * 60000)) fetchPass();
    }

    // ── Requests ─────────────────────────────────────────────────────────
    function url(real, fixture) { return fixtureDir !== "" ? "file://" + fixtureDir + "/" + fixture : real; }
    function get(u, done) {
        var xhr = new XMLHttpRequest();
        var t = timeoutTimer.createObject(feed);
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (t) { t.stop(); t.destroy(); t = null; }
            var ok = (xhr.status === 200 || (xhr.status === 0 && u.indexOf("file://") === 0 && xhr.responseText !== ""));
            var reason = ok ? "" : timedOut ? "timed out" : xhr.status === 0 ? "no connection" : "HTTP " + xhr.status;
            console.log("[feed] GET " + u.split("?")[0] + " -> " + (ok ? "200, " + xhr.responseText.length + " bytes" : reason));
            done(ok ? xhr.responseText : null, reason);
        };
        var timedOut = false;
        t.triggered.connect(function() { if (t) { t = null; timedOut = true; xhr.abort(); } });
        xhr.open("GET", u, true);
        xhr.send();
        t.start();
    }
    Component { id: timeoutTimer; Timer { interval: 15000 } }

    // ── Xbox Wire ────────────────────────────────────────────────────────
    function decode(s) {
        s = String(s || "").replace(/^\s*<!\[CDATA\[/, "").replace(/\]\]>\s*$/, "");
        return s.replace(/<[^>]+>/g, "")
                .replace(/&#(\d+);/g, function(m, n) { return String.fromCharCode(parseInt(n, 10)); })
                .replace(/&#x([0-9a-f]+);/gi, function(m, n) { return String.fromCharCode(parseInt(n, 16)); })
                .replace(/&quot;/g, "\"").replace(/&apos;/g, "'").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
                .replace(/&nbsp;/g, " ").replace(/&amp;/g, "&").trim();
    }
    function cdata(s) { return String(s || "").replace(/^\s*<!\[CDATA\[/, "").replace(/\]\]>\s*$/, "").trim(); }
    function tag(block, name) {
        var m = new RegExp("<" + name + "(?:\\s[^>]*)?>([\\s\\S]*?)</" + name + ">").exec(block);
        return m ? m[1] : "";
    }
    function parseNews(xml) {
        var out = [], parts = String(xml).split("<item>");
        for (var i = 1; i < parts.length && out.length < 10; i++) {
            var b = parts[i].split("</item>")[0];
            var title = decode(tag(b, "title")), link = decode(tag(b, "link"));
            if (!title || !link) continue;
            var body = cdata(tag(b, "content:encoded"));
            if (body) bodies[link] = body;
            var pic = storyImage(b, body || cdata(tag(b, "description")), link);
            out.push({ title: title, link: link, image: pic.image, page: pic.page, date: decode(tag(b, "pubDate")),
                       summary: decode(tag(b, "description")).substring(0, 600) });
        }
        return out;
    }
    // Sources, tried in order until one gives items: Xbox Wire itself; the
    // same feed through rss2json (a public feed-to-JSON service, for when
    // xbox.com turns away a non-browser client); Pure Xbox's feed.
    readonly property var newsSources: [
        { name: "Xbox Wire", kind: "rss",  url: "https://news.xbox.com/en-us/feed/" },
        { name: "Xbox Wire", kind: "json", url: "https://api.rss2json.com/v1/api.json?rss_url=https%3A%2F%2Fnews.xbox.com%2Fen-us%2Ffeed%2F" },
        { name: "Pure Xbox", kind: "rss",  url: "https://www.purexbox.com/feeds/latest" }
    ]
    property string newsSource: "Xbox Wire"
    function parseNewsJson(text) {
        var out = [];
        try {
            var j = JSON.parse(text), it = j.items || [];
            for (var i = 0; i < it.length && out.length < 10; i++) {
                if (!it[i].title || !it[i].link) continue;
                var img = it[i].thumbnail || (it[i].enclosure && it[i].enclosure.link) || "", pg = false;
                if (img && skipPic(ents(img), "")) img = "";
                if (!img) { var pic = storyImage("", it[i].content || it[i].description || "", it[i].link); img = pic.image; pg = pic.page; }
                if (it[i].content) bodies[it[i].link] = it[i].content;
                out.push({ title: decode(it[i].title), link: it[i].link, image: absUrl(ents(img), it[i].link), page: pg, date: it[i].pubDate || "",
                           summary: decode(it[i].description || "").substring(0, 600) });
            }
        } catch (e) {}
        return out;
    }
    // ── Pictures ─────────────────────────────────────────────────────────
    // Xbox Wire carries no media tags: a post's pictures are only in its
    // body, in several shapes — <img src>, a srcset (WordPress' sizes), a
    // lazy-loader's data-src / data-lazy-src / data-srcset behind a
    // placeholder, <picture><source srcset>, store "product badges" (box art,
    // class skip-lazy, query written as &#038;), YouTube embeds — or none at
    // all (Free Play Days: badges only; its real picture is the page's
    // og:image). These read every shape, for the tile and the reader alike.
    function ents(s) {
        return String(s || "").replace(/&#0*38;|&amp;/gi, "&")
            .replace(/&#(\d+);/g, function(m, n) { return String.fromCharCode(parseInt(n, 10)); })
            .replace(/&#x([0-9a-f]+);/gi, function(m, n) { return String.fromCharCode(parseInt(n, 16)); })
            .replace(/&quot;/g, "\"").replace(/&apos;/g, "'");
    }
    function attrOf(tagText, name) {
        var m = new RegExp("\\s" + name + "\\s*=\\s*(\"([^\"]*)\"|'([^']*)')", "i").exec(" " + tagText);
        return m ? ents(m[2] !== undefined ? m[2] : m[3]).trim() : "";
    }
    // "//host/x" and "/x" made absolute against the story's own address.
    function absUrl(u, base) {
        u = String(u || "").trim();
        if (u === "" || /^(https?|file):/i.test(u)) return u;
        if (u.indexOf("//") === 0) return "https:" + u;
        var o = /^(https?:\/\/[^\/]+)/i.exec(base || "") || ["", "https://news.xbox.com"];
        return u.charAt(0) === "/" ? o[1] + u : (String(base || "").replace(/[^\/]*$/, "") || o[1] + "/") + u;
    }
    // A srcset's best candidate: the widest at most 1600 px (enough for a
    // full-screen reader on a 1080p handheld), else the narrowest above.
    function fromSrcset(ss) {
        var best = "", bw = -1, over = "", ow = 1e9, parts = String(ss || "").split(/,\s+(?=\S)/);
        for (var i = 0; i < parts.length; i++) {
            var bits = parts[i].trim().split(/\s+/), u = bits[0], w = 0;
            if (!u) continue;
            var d = /^(\d+)w$/.exec(bits[1] || ""), x = /^([\d.]+)x$/.exec(bits[1] || "");
            w = d ? parseInt(d[1], 10) : x ? Math.round(parseFloat(x[1]) * 1000) : 1000;
            if (w <= 1600 && w > bw) { best = u; bw = w; }
            if (w > 1600 && w < ow) { over = u; ow = w; }
        }
        return best || over;
    }
    function skipPic(u, tagText) {
        if (!u || /^data:/i.test(u)) return true;
        if (/\.svg(\?|#|$)/i.test(u)) return true;
        if (attrOf(tagText, "width") === "1" || attrOf(tagText, "height") === "1") return true;
        // Trackers, avatars and the store badge's "Play Anywhere" mark.
        return /pixel\.|\/pixel|stats\.wp\.com|feedburner|gravatar\.com|\/g\.gif|1x1|xpalogo|spacer\.gif/i.test(u);
    }
    // The picture an <img> / <source> tag stands for, or "".
    function picOf(tagText, base) {
        var cands = [fromSrcset(attrOf(tagText, "data-lazy-srcset")), fromSrcset(attrOf(tagText, "data-srcset")),
                     fromSrcset(attrOf(tagText, "srcset")), attrOf(tagText, "data-lazy-src"),
                     attrOf(tagText, "data-src"), attrOf(tagText, "data-xwr-full-src"), attrOf(tagText, "src")];
        for (var i = 0; i < cands.length; i++) {
            var u = absUrl(cands[i], base);
            if (!skipPic(u, tagText)) return u;
        }
        return "";
    }
    function youTubeId(s) {
        var m = /(?:youtube(?:-nocookie)?\.com\/(?:embed\/|watch\?v=|shorts\/)|youtu\.be\/)([\w-]{6,})/i.exec(String(s || ""));
        return m ? m[1] : "";
    }
    function youTubeThumb(id) {
        if (!id) return "";
        return fixtureDir !== "" ? "file://" + fixtureDir + "/yt_" + id + ".jpg" : "https://img.youtube.com/vi/" + id + "/hqdefault.jpg";
    }
    // A store product badge's box art (portrait), not a story picture.
    function isBadge(tagText, u) {
        return /skip-lazy/.test(attrOf(tagText, "class")) || /store-images\.s-microsoft\.com/i.test(u);
    }
    // Every picture in a body, in order: [{ src, badge }]. <picture> counts
    // once (its first usable <source>, else its <img>).
    function bodyPics(html, base) {
        var out = [], re = /<picture\b[\s\S]*?<\/picture\s*>|<img\b[^>]*>/gi, m;
        var s = String(html || "");
        while ((m = re.exec(s)) !== null) {
            var u = "", t = m[0];
            if (/^<picture/i.test(t)) {
                var srcs = t.match(/<(?:source|img)\b[^>]*>/gi) || [];
                for (var i = 0; i < srcs.length && u === ""; i++) { u = picOf(srcs[i], base); t = srcs[i]; }
            } else u = picOf(t, base);
            if (u !== "") out.push({ src: u, badge: isBadge(t, u) });
        }
        return out;
    }
    // The tile's picture for a story: a feed media tag, the body's first
    // real picture, else (until the page's og:image is found) its first
    // YouTube trailer's thumbnail or its first product badge.
    // { image, page }: page = worth asking the story's page for og:image.
    function storyImage(b, body, link) {
        var m = /<media:(?:content|thumbnail)[^>]+url=["']([^"']+)["']/i.exec(b) || /<enclosure[^>]+url=["']([^"']+)["']/i.exec(b);
        if (m && !skipPic(ents(m[1]), "")) return { image: absUrl(ents(m[1]), link), page: false };
        var pics = bodyPics(body, link), firstBadge = "";
        for (var i = 0; i < pics.length; i++) {
            if (!pics[i].badge) return { image: pics[i].src, page: false };
            if (firstBadge === "") firstBadge = pics[i].src;
        }
        var stand = youTubeThumb(youTubeId(body)) || firstBadge;
        return { image: stand, page: /news\.xbox\.com/i.test(link) };
    }
    // Stories with no picture of their own: read og:image off each one's
    // page, one at a time, and keep it in the saved list.
    function ogImage(html, base) {
        var m = /<meta[^>]+(?:property|name)=["']og:image(?::url)?["'][^>]*>/i.exec(String(html || ""));
        if (!m) m = /<meta[^>]+(?:property|name)=["']twitter:image["'][^>]*>/i.exec(String(html || ""));
        var u = m ? absUrl(attrOf(m[0], "content"), base) : "";
        return skipPic(u, "") ? "" : u;
    }
    property var pageQueue: []
    function lookUpPages() {
        var q = [];
        for (var i = 0; i < newsItems.length; i++) if (newsItems[i].page) q.push(newsItems[i].link);
        pageQueue = q;
        nextPage();
    }
    function nextPage() {
        if (pageQueue.length === 0) return;
        var q = pageQueue.slice(), link = q.shift();
        pageQueue = q;
        var fx = "page_" + String(link).replace(/\/+$/, "").split("/").pop() + ".html";
        get(url(link, fx), function(text, reason) {
            var img = text ? ogImage(text, link) : "";
            console.log("[feed] og:image " + link + " -> " + (img !== "" ? img : "none (" + (reason || "no tag") + ")"));
            var list = newsItems.slice(), changed = false;
            for (var k = 0; k < list.length; k++) if (list[k].link === link) {
                var it = Object.assign({}, list[k]);
                it.page = false;                    // asked once per fetch
                if (img !== "") { it.image = img; changed = true; }
                list[k] = it;
            }
            newsItems = list;
            if (changed) api.memory.set("Xbox news cache", { t: Date.now(), items: list, source: newsSource });
            nextPage();
        });
    }
    function fetchNews(step) {
        step = step || 0;
        if (step >= newsSources.length) return;
        var src = newsSources[step];
        busy = true;
        get(url(src.url, step === 0 ? "xboxwire.xml" : "none"), function(text, reason) {
            var list = !text ? [] : src.kind === "json" ? parseNewsJson(text) : parseNews(text);
            if (list.length === 0) {
                if (fixtureDir === "" && step + 1 < newsSources.length) { fetchNews(step + 1); return; }
                busy = false; newsFailed = true; newsWhy = text ? "not a feed" : reason;
                console.log("[feed] news: no source worked (" + newsWhy + ")");
                newsLoaded();
                return;
            }
            busy = false; newsFailed = false; newsWhy = ""; newsSource = src.name;
            bodiesFetched = true; bodiesRev++;      // readers re-read bodyOf()
            newsItems = list; index = 0; prevIndex = -1;
            api.memory.set("Xbox news cache", { t: Date.now(), items: list, source: src.name });
            console.log("[feed] news: " + list.length + " items from " + src.name + (src.kind === "json" ? " (rss2json)" : ""));
            for (var q = 0; q < list.length; q++)
                console.log("[feed] picture " + q + " " + (list[q].image || "none") + (list[q].page ? " (+ page)" : ""));
            newsLoaded();
            lookUpPages();
        });
    }

    // ── Game Pass (cloud, recently added) ────────────────────────────────
    function slug(t) { return String(t || "").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, ""); }
    function playUrl(title, id) { return "https://www.xbox.com/en-US/play/launch/" + slug(title) + "/" + id; }
    function pickImage(imgs) {
        var order = ["SuperHeroArt", "TitledHeroArt", "Screenshot", "BoxArt", "Poster"];
        for (var o = 0; o < order.length; o++)
            for (var i = 0; i < imgs.length; i++)
                if (imgs[i].ImagePurpose === order[o] && imgs[i].Uri) {
                    var u = imgs[i].Uri;
                    u = u.indexOf("//") === 0 ? "https:" + u : u;
                    // Microsoft's image server scales on request: no 4K hero for a tile.
                    return u.indexOf("store-images.s-microsoft.com") >= 0 ? u + (u.indexOf("?") < 0 ? "?w=960" : "&w=960") : u;
                }
        return "";
    }
    // Microsoft's product catalog, two hosts serving the same API; MS-CV
    // (a correlation vector) is sent as community clients do, since some
    // requests without one are turned away.
    readonly property var productHosts: ["https://displaycatalog.mp.microsoft.com", "https://displaycatalog.md.mp.microsoft.com"]
    function parseProducts(text) {
        var out = [];
        try {
            var p = JSON.parse(text).Products || [];
            for (var j = 0; j < p.length; j++) {
                var lp = (p[j].LocalizedProperties || [])[0] || {};
                if (!lp.ProductTitle) continue;
                out.push({ title: lp.ProductTitle, id: p[j].ProductId, image: pickImage(lp.Images || []), link: playUrl(lp.ProductTitle, p[j].ProductId) });
            }
        } catch (e) {}
        return out;
    }
    function fetchPass() {
        var listUrl = "https://catalog.gamepass.com/sigls/v2?id=" + cloudNewList + "&language=" + lang + "&market=" + market;
        busy = true;
        get(url(listUrl, "gamepass_sigl.json"), function(text, reason) {
            var ids = [];
            // The list: its first entry describes the list (siglId, title),
            // the rest are { id: <product id> }.
            try { var a = JSON.parse(text); for (var i = 0; i < a.length && ids.length < 10; i++) if (a[i].id) ids.push(a[i].id); } catch (e) {}
            if (ids.length === 0) { busy = false; passFailed = true; passWhy = text ? "unexpected list" : reason; console.log("[feed] Game Pass list: " + passWhy); return; }
            console.log("[feed] Game Pass list: " + ids.length + " games");
            fetchProducts(ids, 0, "");
        });
    }
    function fetchProducts(ids, host, firstWhy) {
        var prodUrl = productHosts[host] + "/v7.0/products?bigIds=" + ids.join(",") + "&market=" + market + "&languages=" + lang + "&MS-CV=DGU1mcuYo0WMMp+F.1";
        get(url(prodUrl, host === 0 ? "gamepass_products.json" : "gamepass_products_md.json"), function(t2, reason2) {
            var out = t2 ? parseProducts(t2) : [];
            if (out.length === 0) {
                var why = t2 ? "unexpected products" : reason2;
                if (host + 1 < productHosts.length) { console.log("[feed] Game Pass products: " + why + ", trying " + productHosts[host + 1]); fetchProducts(ids, host + 1, firstWhy || why); return; }
                busy = false; passFailed = true; passWhy = firstWhy || why;
                console.log("[feed] Game Pass products: " + passWhy);
                return;
            }
            busy = false; passFailed = false; passWhy = ""; passItems = out; index = 0; prevIndex = -1;
            api.memory.set("Game Pass cache", { t: Date.now(), items: out });
            console.log("[feed] Game Pass: " + out.length + " games from " + productHosts[host]);
        });
    }

    // A Game Pass game plays the way Settings › Home › Play cloud games with
    // says (theme.qml playCloud); a story opens in the browser.
    function open() {
        if (!current) return false;
        if (mode === "gamepass") return playCloud(current);
        console.log("[feed] open " + current.link);
        Qt.openUrlExternally(current.link);
        return true;
    }
}
