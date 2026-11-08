// XBSX-Experience – NewsReader.qml
// Reads an Xbox news story inside the theme, on stock Pegasus FE (which has
// no web view): the feed's own article HTML (Xbox Wire's content:encoded,
// rss2json's content) cleaned down to paragraphs, headings, lists, quotes and
// pictures, laid out as a block column — one Text per paragraph (StyledText,
// so bold and italics survive), one Image per picture. A feed that only gives
// a summary (Pure Xbox, or a story restored from the saved cache before this
// start's fetch) shows the summary and a "Read the full story" button.
//
// Up / Down scroll a third of the screen (held = continuous), LB / RB step to
// the previous / next story, X opens it in the browser, A on the button at
// the end opens it, B closes (the host puts focus back on the tile).
import QtQuick 2.15

FocusScope {
id: reader

    property var feed                         // XboxFeed
    property var item: null                   // the story on screen: { title, link, image, date, summary }
    property bool refetchAsked: false         // one feed refetch per open for a story without a body
    signal closed()
    readonly property string fluentDir: "../assets/images/fluent/"

    readonly property real colW: Math.round(width * 0.6)
    readonly property string body: feed ? (feed.bodiesRev, feed.bodyOf(item)) : ""
    readonly property bool waiting: body === "" && feed && feed.busy && refetchAsked
    readonly property bool summaryOnly: body === "" && !waiting
    readonly property var blocks: body !== "" ? parse(body) : parse(item ? (item.summary || "") : "")
    // The button at the end is on screen: A presses it (and it shows focus).
    readonly property bool atEnd: bodyCol.y + endBtn.y + endBtn.height <= flick.contentY + flick.height - vpx(8)

    function show(it) {
        item = it;
        scrollAnim.stop(); flick.contentY = 0;
        if (feed && it && feed.bodyOf(it) === "" && !feed.bodiesFetched && !refetchAsked) {
            refetchAsked = true;
            console.log("[reader] no body for " + it.link + " - refetching the feed once");
            feed.refresh(true);
        }
        console.log("[reader] show " + (it ? it.link : "-") + " body " + (feed ? feed.bodyOf(it).length : 0)
                    + " blocks " + blocks.length);
    }
    function step(d) {
        var list = feed ? feed.newsItems : [];
        if (list.length < 2 || !item) return;
        var i = 0;
        for (var k = 0; k < list.length; k++) if (list[k].link === item.link) { i = k; break; }
        if (d > 0) playTabRight(); else playTabLeft();
        show(list[(i + d + list.length) % list.length]);
    }
    function openBrowser() {
        if (!item) return;
        playAccept();
        console.log("[reader] open in browser " + item.link);
        Qt.openUrlExternally(item.link);
    }
    function scrollBy(d, ms) {
        var from = flick.contentY;
        var base = scrollAnim.running ? scrollAnim.to : from;
        var to = Math.max(0, Math.min(base + d, Math.max(0, flick.contentHeight - flick.height)));
        scrollAnim.stop();
        if (to === from) return;
        scrollAnim.from = from; scrollAnim.to = to; scrollAnim.duration = ms;
        scrollAnim.easing.type = ms > 150 ? Easing.OutCubic : Easing.Linear;
        scrollAnim.start();
    }

    // When the refetch lands, find this story again in the new list (its body
    // is now in feed.bodies, which `body` re-reads through bodiesRev).
    Connections {
        target: reader.feed
        function onNewsLoaded() {
            if (!reader.item) return;
            var list = reader.feed.newsItems;
            for (var k = 0; k < list.length; k++) if (list[k].link === reader.item.link) { reader.item = list[k]; break; }
            console.log("[reader] feed reloaded: body " + reader.body.length + " blocks " + reader.blocks.length);
        }
    }

    // ── HTML → blocks ────────────────────────────────────────────────────
    // [{ k: "p"|"h"|"list"|"img"|"quote"|"video", t, items, ordered, src, lvl }]
    function ents(s) {
        var named = { nbsp: " ", amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", hellip: "\u2026",
                      mdash: "\u2014", ndash: "\u2013", rsquo: "\u2019", lsquo: "\u2018", rdquo: "\u201D",
                      ldquo: "\u201C", trade: "\u2122", reg: "\u00AE", copy: "\u00A9", eacute: "\u00E9",
                      bull: "\u2022", middot: "\u00B7", times: "\u00D7" };
        return s.replace(/&#(\d+);/g, function(m, n) { return String.fromCharCode(parseInt(n, 10)); })
                .replace(/&#x([0-9a-f]+);/gi, function(m, n) { return String.fromCharCode(parseInt(n, 16)); })
                .replace(/&([a-z]+);/gi, function(m, n) { return named.hasOwnProperty(n) ? named[n] : m; });
    }
    // Inline HTML → StyledText: bold, italics and line breaks survive; links
    // become their words; every other tag goes; text is re-escaped.
    function inline(s) {
        s = String(s)
            .replace(/<\s*(b|strong)(\s[^>]*)?>/gi, "\u0003").replace(/<\s*\/\s*(b|strong)\s*>/gi, "\u0004")
            .replace(/<\s*(i|em)(\s[^>]*)?>/gi, "\u0005").replace(/<\s*\/\s*(i|em)\s*>/gi, "\u0006")
            .replace(/<\s*br\s*\/?>/gi, "\u0007")
            .replace(/<[^>]*>/g, "");
        s = ents(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
                   .replace(/[ \t\r\n\u00A0]+/g, " ").trim();
        return s.replace(/\u0003/g, "<b>").replace(/\u0004/g, "</b>").replace(/\u0005/g, "<i>")
                .replace(/\u0006/g, "</i>").replace(/\u0007\s*/g, "<br>").replace(/^(<br>)+|(<br>)+$/g, "");
    }
    function plain(s) { return inline(s).replace(/<[^>]+>/g, ""); }
    function attr(tagText, name) {
        var m = new RegExp("\\s" + name + "\\s*=\\s*(\"([^\"]*)\"|'([^']*)')", "i").exec(tagText);
        return m ? ents(m[2] !== undefined ? m[2] : m[3]) : "";
    }
    function videoLine(src, title) {
        var yt = /(?:youtube(?:-nocookie)?\.com\/(?:embed\/|watch\?v=)|youtu\.be\/)([\w-]{6,})/i.exec(src);
        var where = yt ? "youtube.com/watch?v=" + yt[1] : src.replace(/^https?:\/\//, "").split("?")[0];
        return "Video: " + (title !== "" ? title + " \u00B7 " : "") + where;
    }
    function parse(html) {
        var s = String(html || "");
        if (s === "") return [];
        s = s.replace(/<!--[\s\S]*?-->/g, "")
             .replace(/<(script|style|svg|form|noscript|button|select|textarea)\b[\s\S]*?<\/\1\s*>/gi, "")
             .replace(/<figcaption\b[\s\S]*?<\/figcaption\s*>/gi, "")
             .replace(/<cite\b[^>]*>/gi, "<p>\u2014 ");
        // Pull the block-level pieces out as markers: \u0001<kind><data>\u0002
        s = s.replace(/<iframe\b([^>]*)>(?:[\s\S]*?<\/iframe\s*>)?/gi, function(m, a) {
                var src = attr(" " + a, "src") || attr(" " + a, "data-src");
                return src ? "\u0001V" + videoLine(src, attr(" " + a, "title")) + "\u0002" : "";
             })
             .replace(/<img\b([^>]*)>/gi, function(m, a) {
                var src = attr(" " + a, "src") || attr(" " + a, "data-src");
                if (!src || /^data:/i.test(src) || attr(" " + a, "width") === "1") return "";
                return "\u0001I" + src + "\u0002";
             })
             .replace(/<h([1-6])\b[^>]*>([\s\S]*?)<\/h\1\s*>/gi, function(m, l, t) {
                var t2 = plain(t);
                return t2 ? "\u0001H" + (parseInt(l, 10) <= 2 ? "2" : "3") + t2 + "\u0002" : "";
             })
             .replace(/<(ul|ol)\b[^>]*>([\s\S]*?)<\/\1\s*>/gi, function(m, kind, inner) {
                var items = [], parts = inner.split(/<li\b[^>]*>/i);
                for (var i = 1; i < parts.length; i++) {
                    var t = inline(parts[i].replace(/<\/li\s*>[\s\S]*$/i, ""));
                    if (t) items.push(t);
                }
                return items.length ? "\u0001L" + (kind.toLowerCase() === "ol" ? "o" : "u") + items.join("\u0003") + "\u0002" : "";
             })
             .replace(/<blockquote\b[^>]*>/gi, "\u0001Q\u0002").replace(/<\/blockquote\s*>/gi, "\u0001q\u0002");
        var out = [], quote = null;
        function para(chunk) {
            var ps = chunk.split(/<\/?(?:p|div|section|article|figure|header|footer|center)\b[^>]*>|(?:<br\s*\/?>\s*){2,}/i);
            for (var i = 0; i < ps.length; i++) {
                var t = inline(ps[i] || "");
                if (t === "") continue;
                if (quote) quote.push(t); else out.push({ k: "p", t: t });
            }
        }
        var re = /\u0001([^\u0002]*)\u0002/g, last = 0, m;
        while ((m = re.exec(s)) !== null) {
            para(s.substring(last, m.index)); last = re.lastIndex;
            var kind = m[1].charAt(0), data = m[1].substring(1);
            if (kind === "Q") { quote = []; continue; }
            if (kind === "q") { if (quote && quote.length) out.push({ k: "quote", t: quote.join("<br><br>") }); quote = null; continue; }
            if (kind === "I") out.push({ k: "img", src: data });
            else if (kind === "V") out.push({ k: "video", t: data });
            else if (kind === "H") out.push({ k: "h", lvl: parseInt(data.charAt(0), 10), t: data.substring(1) });
            else if (kind === "L") out.push({ k: "list", ordered: data.charAt(0) === "o", items: data.substring(1).split("\u0003") });
        }
        para(s.substring(last));
        if (quote && quote.length) out.push({ k: "quote", t: quote.join("<br><br>") });
        // The hero already shows the story's own picture: drop it from the body.
        for (var j = 0; j < out.length; j++)
            if (out[j].k === "img" && item && out[j].src === item.image) { out.splice(j, 1); break; }
        return out;
    }
    function niceDate(d) {
        var m = /(\d{1,2}) (\w{3}) (\d{4})/.exec(d || "");
        if (m) return parseInt(m[1], 10) + " " + m[2] + " " + m[3];
        var t = new Date(d);
        return isNaN(t.getTime()) ? "" : Qt.formatDate(t, "d MMM yyyy");
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    focus: true
    Keys.onPressed: {
        var page = Math.round(height / 3);
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            event.accepted = true;
            var d = event.key === Qt.Key_Down ? 1 : -1;
            if (event.isAutoRepeat) scrollBy(d * page / 5, 90);
            else scrollBy(d * page, 240);
            return;
        }
        if (api.keys.isPrevPage(event)) { event.accepted = true; step(-1); return; }
        if (api.keys.isNextPage(event)) { event.accepted = true; step(1); return; }
        if (api.keys.isDetails(event)) { event.accepted = true; if (!event.isAutoRepeat) openBrowser(); return; }
        if (api.keys.isCancel(event)) { event.accepted = true; if (!event.isAutoRepeat) closed(); return; }
        if (api.keys.isAccept(event)) {
            event.accepted = true;
            if (event.isAutoRepeat) return;
            if (atEnd) openBrowser(); else scrollBy(page * 2, 300);
            return;
        }
        // Everything else stays here: the Home grid underneath must not move.
        event.accepted = true;
    }

    // ── Page ─────────────────────────────────────────────────────────────
    Rectangle { anchors.fill: parent; color: "#0F0F11" }
    NumberAnimation { id: scrollAnim; target: flick; property: "contentY" }

    Flickable {
    id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: page.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
        id: page
            width: flick.width

            // The hero: the story's picture with its title over a gradient.
            Item {
            id: hero
                width: parent.width
                height: Math.round(reader.height * 0.56)
                Image {
                id: heroImg
                    anchors.fill: parent
                    source: reader.item ? (reader.item.image || "") : ""
                    sourceSize.width: decodePxFor(width)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true; cache: false; smooth: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#33000000" }
                        GradientStop { position: 0.45; color: "#33000000" }
                        GradientStop { position: 1.0; color: "#0F0F11" }
                    }
                }
                Column {
                    width: reader.colW
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: vpx(14)
                    spacing: vpx(8)
                    Text {
                        width: parent.width
                        text: reader.item ? reader.item.title : ""
                        color: "#FFFFFF"; font.family: titleFont.name; font.pixelSize: fpx(34)
                        wrapMode: Text.WordWrap; lineHeight: 1.08; maximumLineCount: 4; elide: Text.ElideRight
                        style: Text.Raised; styleColor: "#66000000"
                    }
                    Text {
                        width: parent.width
                        text: {
                            var bits = [];
                            if (reader.feed && reader.feed.newsSource) bits.push(reader.feed.newsSource);
                            var d = reader.item ? niceDate(reader.item.date) : "";
                            if (d) bits.push(d);
                            return bits.join("  \u00B7  ");
                        }
                        color: "#C8C8CC"; font.family: bodyFont.name; font.pixelSize: fpx(14)
                    }
                }
            }

            Item { width: 1; height: vpx(18) }

            Column {
            id: bodyCol
                width: reader.colW
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: vpx(14)

                Text {
                    visible: reader.waiting
                    text: "Getting the full story\u2026"
                    color: "#9A9AA0"; font.family: bodyFont.name; font.pixelSize: fpx(16)
                }

                Repeater {
                    model: reader.blocks
                    delegate: Loader {
                        width: bodyCol.width
                        sourceComponent: modelData.k === "img" ? imgBlock
                                       : modelData.k === "h" ? headBlock
                                       : modelData.k === "list" ? listBlock
                                       : modelData.k === "quote" ? quoteBlock
                                       : modelData.k === "video" ? videoBlock : paraBlock
                        property var blk: modelData
                    }
                }

                Text {
                    visible: reader.summaryOnly && reader.blocks.length === 0
                    width: parent.width
                    text: "This story's text isn't in the feed."
                    color: "#9A9AA0"; font.family: bodyFont.name; font.pixelSize: fpx(16)
                }

                Item { width: 1; height: vpx(10) }

                // The way out to the full page: focused once you reach the end.
                Item {
                id: endBtn
                    width: btnLbl.implicitWidth + vpx(40)
                    height: vpx(36)
                    Rectangle {
                        anchors.fill: parent; radius: vpx(4)
                        color: reader.atEnd ? "#FFFFFF" : "#2C2C30"
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }
                    Text {
                    id: btnLbl
                        anchors.centerIn: parent
                        text: reader.summaryOnly ? "Read the full story" : "Open in browser"
                        color: reader.atEnd ? "#101010" : "#FFFFFF"
                        font.family: bodyFont.name; font.pixelSize: fpx(16)
                    }
                    FocusFrame { anchors.fill: parent; artRadius: vpx(4); visible: reader.atEnd }
                }

                Item { width: 1; height: Math.round(reader.height * 0.16) }
            }
        }
    }

    // ── Blocks ───────────────────────────────────────────────────────────
    Component {
    id: paraBlock
        Text {
            property var blk: parent && parent.blk ? parent.blk : ({})
            text: blk.t; textFormat: Text.StyledText
            color: "#E6E6E8"; font.family: bodyFont.name; font.pixelSize: fpx(18)
            wrapMode: Text.WordWrap; lineHeight: 1.3
        }
    }
    Component {
    id: headBlock
        Item {
            property var blk: parent && parent.blk ? parent.blk : ({})
            implicitHeight: hText.implicitHeight + vpx(8)
            Text {
            id: hText
                anchors.bottom: parent.bottom
                width: parent.width
                text: blk.t
                color: "#FFFFFF"; font.family: titleFont.name; font.pixelSize: fpx(blk.lvl === 2 ? 25 : 21)
                wrapMode: Text.WordWrap; lineHeight: 1.1
            }
        }
    }
    Component {
    id: listBlock
        Column {
            property var blk: parent && parent.blk ? parent.blk : ({})
            spacing: vpx(6)
            Repeater {
                model: blk.items
                delegate: Item {
                    width: parent.width
                    height: liText.implicitHeight
                    Text {
                        width: vpx(26)
                        text: blk.ordered ? (index + 1) + "." : "\u2022"
                        horizontalAlignment: Text.AlignRight
                        color: "#9A9AA0"; font.family: bodyFont.name; font.pixelSize: fpx(18); lineHeight: 1.3
                    }
                    Text {
                    id: liText
                        x: vpx(36); width: parent.width - x
                        text: modelData; textFormat: Text.StyledText
                        color: "#E6E6E8"; font.family: bodyFont.name; font.pixelSize: fpx(18)
                        wrapMode: Text.WordWrap; lineHeight: 1.3
                    }
                }
            }
        }
    }
    Component {
    id: quoteBlock
        Item {
            property var blk: parent && parent.blk ? parent.blk : ({})
            implicitHeight: qText.implicitHeight + vpx(8)
            Rectangle { width: vpx(3); height: parent.height; color: theme.accent; radius: width / 2 }
            Text {
            id: qText
                x: vpx(20); y: vpx(4); width: parent.width - x
                text: blk.t; textFormat: Text.StyledText
                color: "#D0D0D4"; font.family: bodyFont.name; font.pixelSize: fpx(19); font.italic: true
                wrapMode: Text.WordWrap; lineHeight: 1.3
            }
        }
    }
    Component {
    id: imgBlock
        Item {
            property var blk: parent && parent.blk ? parent.blk : ({})
            // Decoded no wider than the column; a picture that fails to load
            // takes no room.
            implicitHeight: pic.status === Image.Ready && pic.implicitWidth > 0
                            ? Math.round(width * pic.implicitHeight / pic.implicitWidth) : (pic.status === Image.Loading ? vpx(120) : 0)
            Rectangle { anchors.fill: parent; radius: vpx(4); color: "#1C1C20"; visible: pic.status === Image.Loading }
            Image {
            id: pic
                anchors.fill: parent
                source: blk.src
                sourceSize.width: decodePxFor(reader.colW)
                fillMode: Image.PreserveAspectFit
                asynchronous: true; cache: false; smooth: true
            }
        }
    }
    Component {
    id: videoBlock
        Item {
            property var blk: parent && parent.blk ? parent.blk : ({})
            implicitHeight: Math.max(vIcon.height, vText.implicitHeight) + vpx(16)
            Rectangle { anchors.fill: parent; radius: vpx(4); color: "#1C1C20" }
            Image {
            id: vIcon
                x: vpx(12); anchors.verticalCenter: parent.verticalCenter
                width: vpx(22); height: width
                source: fluentDir + "play_circle.svg"
                sourceSize: Qt.size(width, height)
            }
            Text {
            id: vText
                x: vpx(44); width: parent.width - x - vpx(12)
                anchors.verticalCenter: parent.verticalCenter
                text: blk.t
                color: "#C8C8CC"; font.family: bodyFont.name; font.pixelSize: fpx(16)
                wrapMode: Text.WrapAnywhere; maximumLineCount: 2; elide: Text.ElideRight
            }
        }
    }
}
