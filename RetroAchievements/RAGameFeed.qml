// XBSX-Experience – RAGameFeed.qml
// A game's Feed tab, after the console's: cards with what's new about the
// game, newest first. What fills it depends on where the game is from:
//
//   Steam   the game's news (ISteamNews/GetNewsForApp: title, an excerpt,
//           the link, the date), kept an hour.
//   RA      the game's comment wall (API_GetComments), its latest masters
//           (API_GetGameRankAndScore, t=1) and what you and the people you
//           follow unlocked in it this week (Social's feed, when it has been
//           read; nothing is asked for here).
//   Xbox    your activity feed's items from this title (friends' unlocks,
//           screenshots, clips, posts: XboxData.loadActivity, OpenXBL),
//           then, labelled as what they are: Xbox Wire
//           stories that name the game (Home's news, already fetched and
//           saved) and the Store's screenshots of it (the catalog lookup the
//           game's page already makes). No request of its own.
//
// With nothing to show the tab isn't there (AchievementsView asks `shown`).
// No polls. A opens a story or the Store page in the browser. (Build 474) X
// likes or unlikes the focused card (a tap on its heart too): the like stays
// on this device (AchievementsView's "Feed likes"; nothing is sent, and no
// service has a call for it), so an Xbox post's count is only its own from
// Xbox, never changed by yours. Steam and RA items have no count: the heart
// alone. Start opens More options (Refresh) where there's something to read
// again; Y isn't the page's.
//
// (Build 483) As Xbox's Feed: an art band at the top (RAArtBand, shared with
// Welcome), behind the tabs: the newest post's picture, else the game's fan
// art, else the accent band. On it, centred, the newest post: its source,
// its line and its text, and one button (View clip / View post) that opens
// it as A on it does. No posts: the game's name. Below, the page's own
// background (never the accent) and two centred columns of cards. Focus
// starts on the button; Down goes into the cards, Up from the top row back
// to it, and Up again to the tabs. The band scrolls away with the cards.

import QtQuick 2.15
import "../Global"

FocusScope {
id: page

    signal exitUp()
    readonly property var det: cheevosData.currentGameDetails
    readonly property string pageKey: raGameOpen ? cheevosData.pageKey : ""
    function kindOf(k) { return k.indexOf("steam:") === 0 ? "steam" : k.indexOf("xbox:") === 0 ? "xbox" : k.indexOf("ra:") === 0 ? "ra" : ""; }
    readonly property string kind: kindOf(pageKey)
    readonly property string gameId: pageKey.slice(pageKey.indexOf(":") + 1)

    // ── What was read (Steam, RA) ────────────────────────────────────────
    // items: [{ source, label, who, avatar, title, text, ms, pic, url }]
    property var items: []
    property bool loading: false
    property var _cache: ({})          // pageKey -> { at, items }
    onPageKeyChanged: { load(false); index = 0; toBand(); }        // (483: focus back on the band's button)
    function clean(t) {
        return String(t || "").replace(/\{STEAM_CLAN_IMAGE\}\S*/g, " ").replace(/<[^>]*>/g, " ").replace(/\[\/?[a-zA-Z*][^\]]*\]/g, " ")
            .replace(/https?:\/\/\S+/g, " ").replace(/&quot;/g, "\"").replace(/&amp;/g, "&").replace(/&#0?39;/g, "'").replace(/\s+/g, " ").trim();
    }
    function load(force) {
        // (from the key itself: this runs as the key changes, before the
        // bindings that depend on it have caught up)
        var k = pageKey, c = _cache[k], kind = kindOf(k), gameId = k.slice(k.indexOf(":") + 1);
        items = []; loading = false;
        if (kind === "xbox") { xboxData.loadActivity(force); return; }
        if (k === "" || kind === "") return;
        if (!force && c && Date.now() - c.at < 60 * 60 * 1000) { items = c.items; return; }
        loading = true;
        var out = [], left = kind === "ra" ? 2 : 1;
        function done() {
            if (--left > 0) return;
            out.sort(function(a, b) { return b.ms - a.ms; });
            var cc = _cache; cc[k] = { at: Date.now(), items: out }; _cache = cc;
            if (pageKey !== k) return;                      // another game is open by now
            items = out; loading = false;
            console.log("[gamefeed] " + k + ": " + out.length + " items");
        }
        if (kind === "steam") {
            var pic = "https://cdn.cloudflare.steamstatic.com/steam/apps/" + gameId + "/header.jpg";
            steamData.request("ISteamNews/GetNewsForApp/v2/", "appid=" + gameId + "&count=10&maxlength=280", function(status, json) {
                var n = json && json.appnews && json.appnews.newsitems;
                if (status === 200 && n) for (var i = 0; i < n.length; i++) {
                    if (!n[i].title) continue;
                    out.push({ source: "steam", label: n[i].feedlabel || "News", who: n[i].author || "", avatar: "",
                               title: clean(n[i].title), text: clean(n[i].contents), ms: (n[i].date || 0) * 1000, pic: pic, url: String(n[i].url || "") });
                }
                done();
            });
            return;
        }
        var icon = det.ImageIcon ? "https://media.retroachievements.org" + det.ImageIcon : "";
        function userPic(u) { return "https://media.retroachievements.org/UserPic/" + u + ".png"; }
        cheevosData.raRequest("GetComments", "i=" + gameId + "&t=1&c=10&sort=-submitted", function(resp) {
            var r = resp && resp.Results ? resp.Results : [];
            for (var i = 0; i < r.length; i++) {
                if (!r[i].User || !r[i].CommentText) continue;
                out.push({ source: "ra", label: "Comment", who: String(r[i].User), avatar: userPic(r[i].User), title: "",
                           text: clean(r[i].CommentText).slice(0, 280), ms: Date.parse(r[i].Submitted) || 0, pic: "", url: "" });
            }
            done();
        }, done);
        cheevosData.raRequest("GetGameRankAndScore", "g=" + gameId + "&t=1", function(resp) {
            var r = resp && resp.length !== undefined ? resp : [];
            for (var i = 0; i < r.length && i < 6; i++) {
                if (!r[i].User) continue;
                out.push({ source: "ra", label: "Mastered", who: String(r[i].User), avatar: userPic(r[i].User),
                           title: r[i].User + " mastered the game", text: (parseInt(r[i].NumAchievements) || 0) + " achievements  ·  " + cheevosData.raFmt(parseInt(r[i].TotalScore) || 0) + " points",
                           ms: cheevosData.raDateMs(r[i].LastAward), pic: icon, url: "", iconPic: true });
            }
            done();
        }, done);
    }

    // ── RA: this week's unlocks in this game (Social's feed) ─────────────
    readonly property var unlocks: {
        var out = [], f = cheevosData.feed;
        if (kind !== "ra") return out;
        for (var i = 0; i < f.length && out.length < 12; i++) {
            if (String(f[i].gameId) !== gameId) continue;
            out.push({ source: "ra", label: "Unlocked", who: f[i].user, avatar: "https://media.retroachievements.org/UserPic/" + f[i].user + ".png",
                       title: f[i].title, text: f[i].points + " points" + (f[i].hardcore ? "" : "  ·  softcore"), ms: f[i].ms,
                       pic: f[i].badge ? "https://media.retroachievements.org/Badge/" + f[i].badge + ".png" : "", url: "", badge: true,
                       un: f[i] });        // (the feed's own entry: A opens that achievement)
        }
        return out;
    }

    // ── Xbox: Wire stories that name the game, and the Store's pictures ──
    function plain(s) { return " " + String(s || "").toLowerCase().replace(/\([^)]*\)/g, " ").replace(/[^a-z0-9]+/g, " ").trim() + " "; }
    readonly property var xboxItems: {
        var out = [];
        if (kind !== "xbox") return out;
        // Your activity feed's items from this title first.
        var xa = xboxData.activity;
        for (var q = 0; q < xa.length && out.length < 18; q++) {
            if (xa[q].titleId !== gameId) continue;
            out.push({ source: "xbox", label: xa[q].kind === "achievement" ? "Unlocked" : xa[q].kind === "screenshot" ? "Screenshot" : xa[q].kind === "clip" ? "Clip" : "Post",
                       who: xa[q].user, avatar: xa[q].avatar, title: xa[q].kind === "screenshot" ? "" : xa[q].title,
                       text: (xa[q].caption ? "\u201C" + xa[q].caption + "\u201D  " : "") + (xa[q].kind === "achievement" ? xa[q].text : ""), ms: xa[q].ms, pic: xa[q].pic, url: "",
                       likes: xa[q].likes || 0,          // (build 474: by the heart, not in the text)
                       un: xa[q].kind === "achievement" ? xa[q] : null });
        }
        var fromFeed = out.length, wire = [];
        var name = plain(det.Title), brief = plain(String(det.Title || "").split(/:| - /)[0]);
        var n = api.memory.has("Xbox news cache") ? api.memory.get("Xbox news cache") : null;
        var l = n && n.items ? n.items : [];
        if (name.length >= 6) for (var i = 0; i < l.length; i++) {
            var hay = plain(l[i].title) + plain(l[i].summary);
            if (hay.indexOf(name) < 0 && !(brief.length >= 10 && hay.indexOf(brief) >= 0)) continue;
            wire.push({ source: "xbox", label: "Xbox Wire", who: "", avatar: "", title: clean(l[i].title), text: clean(l[i].summary).slice(0, 280),
                       ms: Date.parse(l[i].date) || 0, pic: l[i].image || "", url: l[i].link || "" });
        }
        wire.sort(function(a, b) { return b.ms - a.ms; });
        out = out.concat(wire);
        var a = xboxData.gameAbout, shots = a && a.shots ? a.shots : [];
        for (var j = 0; j < shots.length; j++)
            out.push({ source: "xbox", label: "Store", who: "", avatar: "", title: "", text: "From the game's Store page", ms: 0, pic: shots[j], url: xboxData.storeUrl(det.Title) });
        return out;
    }

    readonly property var shown: {
        if (kind === "xbox") return xboxItems;
        if (unlocks.length === 0) return items;
        var out = items.concat(unlocks);
        out.sort(function(a, b) { return b.ms - a.ms; });
        return out;
    }
    onShownChanged: if (index >= shown.length) index = Math.max(0, shown.length - 1)

    // ── The band (build 483) ─────────────────────────────────────────────
    // Sizes from Xbox's Feed at 1080p (vpx = px / 1.5): the band to 403 px
    // from the top of the screen (under the tabs, which are drawn over it),
    // the name's capitals at about 161 px, the button 70 x 315 px with its
    // top at 313, the cards starting at 547.
    property var progress: null
    readonly property var localGame: progress ? progress.localGame : null
    readonly property real topOff: page.y                 // the page starts under the tabs; the band doesn't
    readonly property real bandH: vpx(269)
    readonly property real gridTop: vpx(365)
    readonly property var lead: shown.length > 0 ? shown[0] : null
    // (Not a badge or the game's small icon (RA's masters): those are too
    // small to fill the band; the game's own art does.)
    readonly property string leadPic: lead && lead.pic && lead.badge !== true && lead.iconPic !== true ? lead.pic : ""
    // (Build 484) The band's art: the newest post's picture first, then the
    // game's (RAArtBand: fan art, else the Xbox, Steam or RA picture).
    readonly property bool leadClip: !!lead && lead.label === "Clip"
    function canOpenAt(i) { return i >= 0 && i < shown.length && (!!shown[i].url || !!shown[i].un); }
    // The button: there whenever there's a post; focus starts there. It
    // does what A on that post does (a post with nothing to open: nothing).
    readonly property bool hasButton: shown.length > 0
    // (Build 485) Focus is on the band's button unless you moved into the
    // cards (inGrid). It was a flag set as the posts arrived, and a load
    // that emptied the list first (a Refresh, a slow RA read) left it off:
    // the first card showed focus instead of the button.
    property bool inGrid: false
    readonly property bool onBand: hasButton && !inGrid
    function toBand() { inGrid = false; }
    onVisibleChanged: if (visible) { toBand(); scrollTop(); }
    function scrollTop() { grid.positionViewAtBeginning(); }

    // ── Cards ────────────────────────────────────────────────────────────
    // (Build 483) Two columns, 637 x 313 px cards 15 px apart, centred.
    property int index: 0
    readonly property int cols: 2
    readonly property real cardW: vpx(425)
    readonly property real cardH: vpx(209)
    readonly property real gap: vpx(10)
    readonly property color cardColor: whiteBackground ? "#ffffff" : "#2e2e2e"
    // A on a friend's unlock (un: the feed's entry): that achievement, on
    // this game's Progress page (AchievementsView).
    signal unlockOpened(var item)
    function openItem() { openAt(index); }
    function openAt(i) {
        var it = i >= 0 && i < shown.length ? shown[i] : null;
        if (it && it.url) { playAccept(); Qt.openUrlExternally(it.url); }
        else if (it && it.un) unlockOpened(it.un);
    }
    readonly property bool canOpen: onBand ? hasButton : canOpenAt(index)
    function refresh() { playAccept(); load(true); }

    // ── Likes (build 474): AchievementsView's helpers, kept on this device ──
    property var likeStore: null
    readonly property bool hasItems: shown.length > 0
    function toggleLike(i) {
        if (!likeStore || i < 0 || i >= shown.length) return;
        playAccept();
        likeStore.toggleLike(likeStore.likeKey(shown[i]));
    }

    // ── More options (Start): Refresh ────────────────────────────────────
    // Not where there's nothing to read again (an Xbox game with the
    // Microsoft sign-in: the feed is made of what's already here).
    readonly property bool canRefresh: pageKey !== "" && (kind !== "xbox" || xboxData.socialOn)
    readonly property alias sheetOpen: sheet.open
    function openSheet() { if (!canRefresh || sheet.open) return; playAccept(); sheet.show(); }
    function closeSheet() { sheet.open = false; playBack(); page.forceActiveFocus(); }
    function pickSheet() { var it = sheet.current(); if (it) sheet.picked(it, sheet.pick); }
    OptionsSheet {
    id: sheet
        parent: page.parent
        z: 130
        title: "More options"
        items: [{ act: "refresh", text: "Refresh", icon: "arrow_clockwise" }]
        onPicked: { sheet.open = false; page.forceActiveFocus(); page.refresh(); }
        onBack: page.closeSheet()
        onClosed: page.closeSheet()
    }

    // Under the tabs (cards never scroll behind them), as wide as the two
    // columns, centred; the band's room is its header, so the band (below,
    // which does reach up behind the tabs) scrolls away with the cards.
    GridView {
    id: grid
        y: 0
        height: page.height
        // (Build 487) Room either side, so a card's focus frame isn't cut.
        readonly property real pad: vpx(14)
        width: page.cols * page.cellW + 2 * pad
        x: Math.round((page.width - (width - 2 * pad - page.gap)) / 2) - pad
        leftMargin: pad; rightMargin: pad
        topMargin: 0; bottomMargin: vpx(14) + helpPad
        clip: true
        model: page.visible ? page.shown : []
        header: Item { width: grid.width; height: page.gridTop - page.topOff }
        cellWidth: page.cellW
        cellHeight: page.cardH + page.gap
        keyNavigationEnabled: false
        currentIndex: page.index
        highlightMoveDuration: 120
        preferredHighlightBegin: vpx(24)
        preferredHighlightEnd: height - vpx(14) - helpPad
        highlightRangeMode: GridView.ApplyRange
        delegate: Item {
        id: cell
            width: grid.cellWidth; height: grid.cellHeight
            readonly property bool hot: index === page.index && page.activeFocus && !page.onBand
            readonly property bool hasPic: modelData.pic !== ""
            Rectangle {
            id: card
                anchors { fill: parent; rightMargin: page.gap; bottomMargin: page.gap }
                radius: vpx(4); color: page.cardColor
                clip: true
                // The picture fills the card; text sits on a shade at the bottom.
                XImg {
                    anchors.fill: parent
                    visible: cell.hasPic
                    want: modelData.pic
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: modelData.badge !== true
                    sourceSize: modelData.badge === true ? Qt.size(64, 64) : Qt.size(decodePxFor(card.width), 0)
                    opacity: modelData.badge === true ? 0.5 : 1
                }
                Rectangle {
                    visible: cell.hasPic
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.55) }
                        GradientStop { position: 0.3; color: Qt.rgba(0, 0, 0, 0.05) }
                        GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.35) }
                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.88) }
                    }
                }
                readonly property color ink: cell.hasPic ? "white" : theme.text
                // Who or where from, and how long ago.
                XImg {
                id: av
                    visible: modelData.avatar !== ""
                    x: vpx(12); y: vpx(10)
                    width: visible ? vpx(26) : 0; height: vpx(26)
                    want: modelData.avatar
                    sourceSize: Qt.size(hrpx(48), hrpx(48))
                    fillMode: Image.PreserveAspectCrop; asynchronous: true
                }
                SourceLogo {
                id: chip
                    visible: modelData.avatar === ""
                    x: vpx(12); y: vpx(13)
                    key: modelData.source; size: vpx(18)
                }
                Text {
                    anchors { left: av.visible ? av.right : chip.right; leftMargin: vpx(8); verticalCenter: av.verticalCenter; right: ago.left; rightMargin: vpx(8) }
                    elide: Text.ElideRight
                    text: modelData.who !== "" ? modelData.who + "  ·  " + modelData.label : modelData.label
                    color: card.ink; font.family: bodyFont.name; font.pixelSize: fpx(14)
                }
                Text {
                id: ago
                    anchors { right: parent.right; rightMargin: vpx(12); verticalCenter: av.verticalCenter }
                    text: modelData.ms > 0 ? cheevosData.timeAgo(modelData.ms) : ""
                    color: card.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
                // Over a picture the text sits at the bottom; a card with no
                // picture (a comment) reads from the top.
                Column {
                    // (clear of the heart when the text sits at the bottom)
                    anchors { left: parent.left; leftMargin: vpx(14); right: parent.right; rightMargin: cell.hasPic ? likeBox.width + vpx(22) : vpx(14) }
                    y: cell.hasPic ? card.height - height - vpx(12) : vpx(48)
                    spacing: vpx(4)
                    Text {
                        visible: text !== ""
                        width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                        text: modelData.title
                        color: card.ink; font.family: titleFont.name; font.pixelSize: fpx(18)
                    }
                    Text {
                        visible: text !== ""
                        width: parent.width; wrapMode: Text.WordWrap; elide: Text.ElideRight
                        maximumLineCount: modelData.title !== "" ? 2 : (cell.hasPic ? 3 : 7)
                        text: modelData.text
                        color: card.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(14)
                    }
                }
            }
            // The heart and, for an Xbox post, its own count from Xbox (build 474).
            readonly property string likeKey: page.likeStore ? page.likeStore.likeKey(modelData) : ""
            readonly property bool liked: page.likeStore !== null && page.likeStore.likesRev >= 0 && page.likeStore.isLiked(likeKey)
            Row {
            id: likeBox
                anchors { right: card.right; rightMargin: vpx(12); bottom: card.bottom; bottomMargin: vpx(12) }
                spacing: vpx(6)
                RAIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    size: vpx(18)
                    source: "../assets/images/fluent/" + (cell.liked ? "heart_filled" : "heart") + ".svg"
                    layer.enabled: whiteBackground && !cell.hasPic        // white over a picture
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: (modelData.likes || 0) > 0
                    text: visible ? String(modelData.likes) : ""
                    color: card.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
            }
            // A tap on the heart likes without opening the post.
            MouseArea {
                x: card.width - width; y: card.height - height
                width: likeBox.width + vpx(24); height: likeBox.height + vpx(24)
                onClicked: { page.forceActiveFocus(); page.index = index; page.toggleLike(index); }
            }
            RAFocus { anchors.fill: card; on: cell.hot }
            TapHandler { onTapped: { page.forceActiveFocus(); var was = !page.onBand && page.index === index; page.inGrid = true; if (was) page.openItem(); else page.index = index; } }
        }
    }
    readonly property real cellW: cardW + gap

    // ── The band, over the grid's header room ──────────────────────────
    RAArtBand {
    id: band
        x: 0; width: page.width
        y: -page.topOff - (grid.contentY - grid.originY)
        z: -1                                                 // (cards scroll over it, never under the tabs)
        height: page.bandH
        lead: page.leadPic
        game: page.localGame
        details: page.det
        centred: true
        // The post's words and button fade as the band scrolls under the
        // tabs, so they never sit behind the tab names.
        readonly property real fade: Math.max(0, Math.min(1, 1 - (grid.contentY - grid.originY) / vpx(110)))
        Column {
            opacity: band.fade; visible: opacity > 0
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: vpx(87) }
            width: Math.min(parent.width - vpx(160), vpx(900))
            spacing: vpx(2)
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: page.lead ? (page.lead.who || det.Title || "") : (det.Title || "")
                color: "white"; font.family: titleFont.name; font.pixelSize: fpx(41); font.bold: true
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                visible: !!page.lead
                text: !page.lead ? "" : page.leadClip ? "made a game clip in " + (det.Title || "") : (page.lead.label || "")
                color: "white"; opacity: 0.9; font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter
                visible: !!page.lead && text !== ""
                text: page.lead ? (page.lead.title || page.lead.text || "") : ""
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                color: "white"; opacity: 0.9; font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
        }
        Rectangle {
        id: bandBtn
            visible: page.hasButton && band.fade > 0
            opacity: band.fade
            readonly property bool hot: page.onBand && page.activeFocus
            anchors.horizontalCenter: parent.horizontalCenter
            y: vpx(209)
            width: vpx(210); height: vpx(47)
            radius: vpx(3)
            color: hot ? Qt.rgba(0, 0, 0, 0.46) : Qt.rgba(0, 0, 0, 0.30)
            border.width: hot ? vpx(2) : 0
            border.color: "white"
            Row {
                anchors.centerIn: parent
                spacing: vpx(10)
                RAIcon {
                    size: vpx(20); anchors.verticalCenter: parent.verticalCenter
                    layer.enabled: false
                    source: "../assets/images/fluent/" + (page.leadClip ? "play_circle" : "link") + ".svg"
                }
                Text {
                    text: page.leadClip ? "View clip" : "View post"
                    color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(16)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            TapHandler { onTapped: { page.forceActiveFocus(); page.inGrid = false; page.openAt(0); } }
        }
    }
    Text {
        anchors { top: parent.top; topMargin: page.bandH - page.topOff + vpx(60); horizontalCenter: parent.horizontalCenter }
        visible: page.shown.length === 0
        text: page.loading ? "Loading…" : "Nothing new about this game"
        color: theme.text; opacity: 0.55; font.family: bodyFont.name; font.pixelSize: fpx(16)
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onUpPressed: {
        event.accepted = true;
        if (onBand) { scrollTop(); exitUp(); return; }
        if (index - cols >= 0) { index -= cols; playNav(); }
        else if (hasButton) { inGrid = false; scrollTop(); playNav(); }
        else { scrollTop(); exitUp(); }
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (onBand) { if (shown.length > 0) { inGrid = true; index = 0; grid.positionViewAtIndex(0, GridView.Contain); playNav(); } return; }
        if (index + cols < shown.length) { index += cols; playNav(); }
        else if (Math.floor(index / cols) < Math.floor((shown.length - 1) / cols)) { index = shown.length - 1; playNav(); }
    }
    Keys.onLeftPressed: { event.accepted = true; if (onBand) return; if (index % cols > 0) { index--; playNav(); } }
    Keys.onRightPressed: { event.accepted = true; if (onBand) return; if (index % cols < cols - 1 && index < shown.length - 1) { index++; playNav(); } }
    Keys.onPressed: {
        if (event.isAutoRepeat) return;
        // (On the band: its post, the newest.)
        if (api.keys.isAccept(event)) { event.accepted = true; if (onBand) openAt(0); else openItem(); }
        else if (api.keys.isDetails(event)) { event.accepted = true; toggleLike(onBand ? 0 : index); }    // (build 474: Refresh is Start's)
    }
}
