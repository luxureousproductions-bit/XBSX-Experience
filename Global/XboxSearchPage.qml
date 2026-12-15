// Copyright (C) 2026 Esteban / XBSX-Experience
//
// XboxSearchPage (build 415, Search step 2): the console's search, games
// only. Refs S01-S06, S16, C2, C3 (E's Xbox search reference).
//
//   ┌─────────────────────────────────────────────────────────────┐
//   │        ( Search for games & apps      Press ≡ to show … )   │  the box
//   │                                                             │
//   │   [card] [card] [card] [card] [card] [card]                 │  results,
//   │   [card] [card] …                                           │  six a line
//   │              ┌──────── keyboard ────────┐                    │  (over the
//   │              └──────────────────────────┘                    │  lower part)
//   └─────────────────────────────────────────────────────────────┘
//
// The background is Global/MoreBackground.qml, plain (no triangles or
// streaks) in the console's search colours: near black, a dark green glow
// top left (#00261F), a dark blue-teal glow top right (#001A23). The cards
// are the More page's (Global/MoreCard.qml): box art, system badge, then the
// system, title and year.
//
// It opens with the keyboard up (VirtualKeyboard.qml). Results follow the
// text, 150 ms after the last key: titles starting with it first, then a
// word starting with it, then the rest; 60 at most. The titles are
// normalised once, a few milliseconds at a time while the theme is idle
// (as LibrarySearch.qml does it), never all at once on opening or per key.
//
// Keys: keyboard up: Menu or its Enter closes it onto the first result, B
// closes it. Keyboard closed: Y opens it again (the text kept), A opens the
// focused game's card, B closes Search; Up from the first line goes to the
// box (A there opens the keyboard). The host (theme.qml) owns where a chosen
// game goes and where focus returns, as with LibrarySearch:
//   signals chosen(game), closed(); openSearch(), reopenResults(),
//   closeSearch(), backPress(); open, showingResults.

import QtQuick 2.15
import "../utils.js" as Utils

FocusScope {
id: page

    signal chosen(var game)
    signal closed()
    // The idle title index runs only while the host allows it (or while open).
    property bool warmup: true

    property bool open: false
    anchors.fill: parent
    visible: open
    focus: open
    z: 200

    property string query: ""
    property var results: []
    property bool kbOpen: true
    property bool boxFocus: false              // the box itself focused (keyboard closed)
    readonly property bool showingResults: !kbOpen
    readonly property bool noMatch: query.trim() !== "" && results.length === 0 && searched
    property bool searched: false              // the current text has been looked up

    // Sizes: reference pixels at 1920 x 1080.
    function sx(px) { return px * page.width / 1920; }
    readonly property real textMul: vpx(20) > 0 ? fpx(20) / vpx(20) : 1
    function fx(px) { return sx(px) * textMul; }

    // ── Host interface ────────────────────────────────────────────────────
    function openSearch() {
        open = true;
        query = ""; results = []; searched = false;
        grid.currentIndex = 0;
        kb.page = 0; kb.row = 1; kb.col = 0; kb.caret = 0; kb.shifted = false;
        openKeyboard();
    }
    // B from a game card opened here: the text, results and focused card kept.
    function reopenResults() {
        if (results.length === 0) { openSearch(); return; }
        open = true;
        kbOpen = false; boxFocus = false;
        grid.forceActiveFocus();
        grid.positionViewAtIndex(grid.currentIndex, GridView.Beginning);
    }
    function closeSearch() {
        open = false;
        closed();
    }
    // B and the mouse's back button.
    function backPress() {
        playBack();
        if (kbOpen) closeKeyboard();
        else closeSearch();
    }

    function openKeyboard() {
        kbOpen = true; boxFocus = false;
        grid.positionViewAtBeginning();
        kb.forceActiveFocus();
    }
    // Menu, the keyboard's Enter, or B: the keyboard closes onto the first
    // result (the box when there are none).
    function closeKeyboard() {
        liveTimer.stop();
        runSearch();
        kbOpen = false;
        if (results.length > 0) {
            boxFocus = false;
            grid.currentIndex = 0;
            grid.positionViewAtBeginning();
            grid.forceActiveFocus();
        } else {
            boxFocus = true;
            boxKeys.forceActiveFocus();
        }
    }
    function chooseResult() {
        var g = results[grid.currentIndex];
        if (!g) return;
        closeSearch();
        chosen(g);              // (theme.qml openGame plays the accept)
    }

    // ── The title index (LibrarySearch.qml's way) ────────────────────────
    // Each game's title normalised once (cheevosData.normalizeTitle: no
    // articles, bracketed regions or punctuation), in slices of idleSliceMs
    // (3 ms) per tick. A search before it's done looks through what's there
    // and looks again when it's done.
    property var indexBuf: []
    property int indexPos: 0
    property bool indexReady: false
    function indexSlice(budgetMs) {
        var total = api.allGames.count, t0 = Date.now(), i = indexPos, buf = indexBuf;
        for (; i < total; i++) {
            var g = api.allGames.get(i);
            buf.push({ game: g, norm: cheevosData.normalizeTitle(g.title || "") });
            if ((i & 7) === 7 && Date.now() - t0 >= budgetMs) { i++; break; }
        }
        indexBuf = buf; indexPos = i;
        if (indexPos >= total) {
            indexReady = true;
            if (open && query.trim() !== "") runSearch();
        }
    }
    Timer {
        interval: 16; repeat: true
        running: !page.indexReady && (page.warmup || page.open)
        onTriggered: page.indexSlice(idleSliceMs)
    }

    // ── Searching ────────────────────────────────────────────────────────
    onQueryChanged: { searched = false; liveTimer.restart(); }
    Timer { id: liveTimer; interval: 150; onTriggered: page.runSearch() }
    function runSearch() {
        var raw = query.toLowerCase().trim();
        if (raw === "") { results = []; searched = true; return; }
        var q = cheevosData.normalizeTitle(raw);
        if (q === "") q = raw;
        var starts = [], words = [], rest = [], idx = indexBuf, wq = " " + q;
        for (var i = 0; i < idx.length; i++) {
            var n = idx[i].norm, at = n.indexOf(q);
            if (at < 0) continue;
            if (at === 0) starts.push(idx[i].game);
            else if ((" " + n).indexOf(wq) >= 0) words.push(idx[i].game);
            else rest.push(idx[i].game);
        }
        results = starts.concat(words, rest).slice(0, 60);
        searched = true;
        if (grid.currentIndex >= results.length) grid.currentIndex = 0;
        console.log("[search] \"" + raw + "\": " + (starts.length + words.length + rest.length) + " found"
                    + (indexReady ? "" : " (index " + indexPos + "/" + api.allGames.count + ")"));
    }

    // A card's art and lines (the More page's rules, CollectionMorePage.qml).
    function fanOf(g) {
        if (!g) return "";
        var f = fanartFor(g); if (f) return f;
        var a = g.assets;
        return (a.screenshots && a.screenshots.length ? a.screenshots[0] : "") || "";
    }
    function logoOf(g) {
        if (!g) return "";
        var sn = g.collections && g.collections.count > 0 ? g.collections.get(0).shortName : "";
        if (sn === "retropie") return g.assets.boxFront || "";
        if (sn === "steam") {
            var b = g.assets.boxFront || "";
            if (b.indexOf("header.jpg") !== -1) return b.split("header")[0] + "/logo.png";
        }
        return g.assets.logo || "";
    }
    function systemOf(g) { var c = gameSystemCollection(g, null); return c ? String(c.name || c.shortName || "") : ""; }
    function yearOf(g) { return g && g.releaseYear > 0 ? String(g.releaseYear) : ""; }

    // ── Background ───────────────────────────────────────────────────────
    // Touches and the wheel never reach what's under the page.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onWheel: wheel.accepted = true
    }
    MoreBackground {
        anchors.fill: parent
        shapes: false
        colLeft: "#00261F"; colMid: "#05090B"; colRight: "#001A23"
        topTint: Qt.rgba(0, 0, 0, 0); bottomTint: Qt.rgba(0, 0, 0, 0); cornerShade: Qt.rgba(0, 0, 0, 0)
    }
    // Near black from the middle down (the glows stay along the top).
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0;  color: Qt.rgba(0, 0, 0, 0) }
            GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.7) }
            GradientStop { position: 1.0;  color: Qt.rgba(0, 0, 0, 0.92) }
        }
    }

    // ── The box (C2): 1042 x 68 at (440, 62), round ends ──────────────────
    // Focused (keyboard up, or the box itself): a blue outline with a soft
    // glow. Otherwise #2F3337, no outline. The hint on its right.
    readonly property bool boxLit: kbOpen || boxFocus
    readonly property color blue: "#2C8CFF"
    Item {
    id: box
        x: page.sx(440); y: page.sx(62)
        width: page.sx(1042); height: page.sx(68)
        // the glow: two faint rings outside the outline (no shader)
        Rectangle { anchors { fill: parent; margins: -page.sx(7) } radius: height / 2; color: "transparent"
                    border.width: page.sx(4); border.color: page.blue; opacity: 0.12; visible: page.boxLit }
        Rectangle { anchors { fill: parent; margins: -page.sx(3) } radius: height / 2; color: "transparent"
                    border.width: page.sx(3); border.color: page.blue; opacity: 0.3; visible: page.boxLit }
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: page.boxLit ? "#1C2024" : "#2F3337"
            border.width: page.boxLit ? Math.max(2, page.sx(3)) : 0
            border.color: page.blue
        }
        // the text, or the placeholder, and the caret while typing
        Text {
        id: boxText
            x: page.sx(30); anchors.verticalCenter: parent.verticalCenter
            width: hint.x - x - page.sx(20); elide: Text.ElideRight
            text: page.query === "" ? "Search for games & apps" : page.query
            color: page.query === "" ? "#C8CCD0" : "#FFFFFF"
            font.family: subtitleFont.name; font.pixelSize: page.fx(26)
        }
        TextMetrics {
        id: caretMetrics
            font: boxText.font
            // (trailing spaces measure as nothing: stand-ins for measuring)
            text: { var u = page.query.slice(0, kb.caret), t = u.replace(/ +$/, ""); return t + "n".repeat(u.length - t.length); }
        }
        Rectangle {
            visible: page.kbOpen
            x: boxText.x + (page.query === "" ? 0 : Math.min(boxText.width, caretMetrics.width)) + 1
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(1, page.sx(2)); height: page.sx(34)
            color: "#FFFFFF"
        }
        Row {
        id: hint
            anchors { right: parent.right; rightMargin: page.sx(32); verticalCenter: parent.verticalCenter }
            spacing: page.sx(8)
            readonly property string glyph: page.kbOpen ? "../assets/images/controller/11.png"          // Menu
                                          : "../assets/images/controller/" + Utils.processButtonArt(page.boxFocus ? "accept" : "filters") + ".png"
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Press"
                   color: "#A9AEB3"; font.family: subtitleFont.name; font.pixelSize: page.fx(25) }
            Image { anchors.verticalCenter: parent.verticalCenter
                    width: page.sx(26); height: width; source: hint.glyph
                    sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2)); smooth: true; opacity: 0.8 }
            Text { anchors.verticalCenter: parent.verticalCenter
                   text: page.kbOpen ? "to show all results" : "to open keyboard"
                   color: "#A9AEB3"; font.family: subtitleFont.name; font.pixelSize: page.fx(25) }
        }
        // A tap on the box opens the keyboard.
        MouseArea {
            anchors.fill: parent
            onClicked: { if (!page.kbOpen) { playAccept(); page.openKeyboard(); } }
        }
    }
    // The box focused (keyboard closed): A opens the keyboard, Down goes to
    // the results, B closes Search.
    Item {
    id: boxKeys
        focus: page.boxFocus && !page.kbOpen
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event) || api.keys.isFilters(event)) { event.accepted = true; playAccept(); page.openKeyboard(); }
            else if (api.keys.isCancel(event)) { event.accepted = true; page.backPress(); }
        }
        Keys.onDownPressed: {
            if (page.results.length === 0) return;
            page.boxFocus = false; grid.forceActiveFocus(); playNav();
        }
    }

    // ── Results (C3, S06): six a line ────────────────────────────────────
    // A card 282 wide (a 282 x 282 art area over a 144 px title box, about
    // #35383F), first at x 75, 298 apart, 17 between lines, the first line at
    // y 238. The grid reaches `ring` past the cards so the focus ring and its
    // glow aren't clipped.
    readonly property real cardW: sx(282)
    readonly property real artH: sx(282)
    readonly property real capH: sx(144)
    readonly property real ring: sx(16)
    GridView {
    id: grid
        x: page.sx(75) - page.ring; y: page.sx(238) - page.ring
        width: page.sx(298) * 6 + page.ring * 2; height: parent.height - y
        cellWidth: page.sx(298)
        cellHeight: page.artH + page.capH + page.sx(17)
        clip: true
        interactive: !page.kbOpen
        boundsBehavior: Flickable.StopAtBounds
        model: page.results.length
        keyNavigationWraps: false
        leftMargin: page.ring; topMargin: page.ring; bottomMargin: page.sx(40)
        highlightRangeMode: GridView.StrictlyEnforceRange
        preferredHighlightBegin: page.ring; preferredHighlightEnd: page.ring + cellHeight
        highlightMoveDuration: animMs(200)
        cacheBuffer: cellHeight * 2
        // Left / Right stop at the line's ends; Up from the first line goes
        // to the box; Down keeps the column, or into a shorter last line.
        Keys.onLeftPressed:  { if (currentIndex % 6 > 0) { currentIndex--; playNav(); } }
        Keys.onRightPressed: { if (currentIndex % 6 < 5 && currentIndex < count - 1) { currentIndex++; playNav(); } }
        Keys.onUpPressed:    { if (currentIndex >= 6) { currentIndex -= 6; playNav(); }
                               else { page.boxFocus = true; boxKeys.forceActiveFocus(); playNav(); } }
        Keys.onDownPressed:  { if (currentIndex + 6 < count) { currentIndex += 6; playNav(); }
                               else if (Math.floor(currentIndex / 6) < Math.floor((count - 1) / 6)) { currentIndex = count - 1; playNav(); } }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; page.chooseResult(); }
            else if (api.keys.isFilters(event)) { event.accepted = true; playAccept(); page.openKeyboard(); }
            else if (api.keys.isCancel(event)) { event.accepted = true; page.backPress(); }
        }
        delegate: Item {
        id: tile
            readonly property var g: page.results[index] || null
            readonly property bool hot: GridView.isCurrentItem && grid.activeFocus
            width: grid.cellWidth; height: grid.cellHeight
            MoreCard {
            id: card
                width: page.cardW
                artH: page.artH
                capH: page.capH
                unit: page.sx(1)
                textMul: page.textMul
                game: tile.g
                fanSrc: page.fanOf(tile.g)
                logoSrc: page.logoOf(tile.g)
                systemName: tile.g ? page.systemOf(tile.g) : ""
                year: page.yearOf(tile.g)
                color: "#35383F"
                ink: "#FFFFFF"
            }
            FocusFrame { anchors.fill: card; visible: tile.hot; artRadius: card.radius }
            // A tap focuses (closing the keyboard), a second opens the card.
            MouseArea {
                anchors.fill: card
                onClicked: {
                    if (tile.hot) { page.chooseResult(); return; }
                    page.kbOpen = false; page.boxFocus = false;
                    grid.currentIndex = index; grid.forceActiveFocus(); playNav();
                }
            }
        }
    }
    // The wheel: a line a notch while the results have focus (WheelNav).
    WheelNav {
        anchors.fill: parent
        view: grid
        columns: 6
        active: grid.activeFocus
        onStepped: function(quiet) { if (!quiet) playNav(); }
    }
    // No match: where the cards go.
    Text {
        visible: page.noMatch
        x: page.sx(75); y: page.sx(238)
        width: page.sx(1770); elide: Text.ElideRight
        text: "No results for “" + page.query.trim() + "”"
        color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: page.fx(32)
    }

    // ── The keyboard (S03-S05): over the lower part, the first line of
    // results above it. Its own strip of suggestions is off (none given).
    VirtualKeyboard {
    id: kb
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: page.sx(68) }
        visible: page.kbOpen
        focus: page.kbOpen
        // (the console's key pitch: 75 across, 57 down; a slim panel round them)
        keyW: page.sx(70)
        keyH: page.sx(52)
        keyGap: page.sx(5)
        panelPad: page.sx(8)
        title: ""
        showTextField: false
        text: page.query
        onTextEdited: page.query = newText
        onAccepted: page.closeKeyboard()
        onCancelled: page.closeKeyboard()      // (it played the back sound)
    }
}
