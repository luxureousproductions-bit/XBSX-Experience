// XBSX-Experience – XboxFeed.qml
// Live Xbox content for Home's fourth tile (Settings › Home › Fourth tile):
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
    Timer { interval: feed.rotateMs; repeat: true; running: feed.live && feed.items.length > 1; onTriggered: feed.next() }

    // ── Cache ────────────────────────────────────────────────────────────
    function loadCache() {
        var n = api.memory.has("Xbox news cache") ? api.memory.get("Xbox news cache") : null;
        if (n && n.items) { newsItems = n.items; if (n.source) newsSource = n.source; }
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
        for (var i = 1; i < parts.length && out.length < 8; i++) {
            var b = parts[i].split("</item>")[0];
            var title = decode(tag(b, "title")), link = decode(tag(b, "link"));
            if (!title || !link) continue;
            var body = cdata(tag(b, "content:encoded"));
            if (body) bodies[link] = body;
            out.push({ title: title, link: link, image: itemImage(b), date: decode(tag(b, "pubDate")),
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
            for (var i = 0; i < it.length && out.length < 8; i++) {
                var img = it[i].thumbnail || (it[i].enclosure && it[i].enclosure.link) || "";
                if (!img) { var mi = /<img[^>]+src=["']([^"']+)["']/i.exec(it[i].content || it[i].description || ""); if (mi) img = mi[1]; }
                if (!it[i].title || !it[i].link) continue;
                if (it[i].content) bodies[it[i].link] = it[i].content;
                out.push({ title: decode(it[i].title), link: it[i].link, image: img, date: it[i].pubDate || "",
                           summary: decode(it[i].description || "").substring(0, 600) });
            }
        } catch (e) {}
        return out;
    }
    // Pure Xbox (and most feeds) carry the picture as media:content /
    // media:thumbnail / enclosure; Xbox Wire only in the post's body.
    function itemImage(b) {
        var m = /<media:(?:content|thumbnail)[^>]+url=["']([^"']+)["']/i.exec(b) || /<enclosure[^>]+url=["']([^"']+)["']/i.exec(b)
             || /<img[^>]+src=["']([^"']+)["']/i.exec(tag(b, "content:encoded") || tag(b, "description"));
        return m ? m[1].replace(/&amp;/g, "&") : "";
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
            newsLoaded();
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
    function fetchPass() {
        var listUrl = "https://catalog.gamepass.com/sigls/v2?id=" + cloudNewList + "&language=" + lang + "&market=" + market;
        busy = true;
        get(url(listUrl, "gamepass_sigl.json"), function(text, reason) {
            var ids = [];
            try { var a = JSON.parse(text); for (var i = 0; i < a.length && ids.length < 8; i++) if (a[i].id) ids.push(a[i].id); } catch (e) {}
            if (ids.length === 0) { busy = false; passFailed = true; passWhy = text ? "unexpected list" : reason; console.log("[feed] Game Pass list: " + passWhy); return; }
            var prodUrl = "https://displaycatalog.mp.microsoft.com/v7.0/products?bigIds=" + ids.join(",") + "&market=" + market + "&languages=" + lang;
            get(url(prodUrl, "gamepass_products.json"), function(t2, reason2) {
                var out = [];
                try {
                    var p = JSON.parse(t2).Products || [];
                    for (var j = 0; j < p.length; j++) {
                        var lp = (p[j].LocalizedProperties || [])[0] || {};
                        if (!lp.ProductTitle) continue;
                        out.push({ title: lp.ProductTitle, id: p[j].ProductId, image: pickImage(lp.Images || []), link: playUrl(lp.ProductTitle, p[j].ProductId) });
                    }
                } catch (e) {}
                busy = false;
                if (out.length === 0) { passFailed = true; passWhy = t2 ? "unexpected products" : reason2; console.log("[feed] Game Pass products: " + passWhy); return; }
                passFailed = false; passWhy = ""; passItems = out; index = 0; prevIndex = -1;
                api.memory.set("Game Pass cache", { t: Date.now(), items: out });
                console.log("[feed] Game Pass: " + out.length + " games");
            });
        });
    }

    function open() {
        if (!current) return false;
        console.log("[feed] open " + current.link);
        Qt.openUrlExternally(current.link);
        return true;
    }
}
