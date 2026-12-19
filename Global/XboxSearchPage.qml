// Copyright (C) 2026 Esteban / XBSX-Experience
//
// XboxSearchPage (build 415, Search step 2): the console's search. Refs
// S01-S16, C1-C3 (E's Xbox search reference). Build 416 (Search step 3): the
// result tabs, Top results, Games and Apps (C1, S07-S15). Build 417 (Search
// step 4): a Settings tab (S10, S12b): the theme's own Settings pages by
// title and rows by label, from Settings/settingsindex.js (generated from
// SettingsScreen.qml by tools/settings_index.py; the Settings screen itself
// is built only when it's opened). A opens Settings on the page, or, for a
// row, on Settings' own search results for the text; B there comes back
// here. Pegasus X's own Settings menu isn't searched.
// Build 418 (Search step 5, refs S02-S05, S14, C4, S16): with no text, a
// "Recently played" row (Lists/ListLastPlayed.qml) where the console has
// Trending; the keyboard slides up just after the page shows and down as it
// closes; it starts on capitals; a strip of the first four matching titles
// above its keys; cards wait for their art as empty card shapes; a game card
// opened from here fades in over the page as it fades out.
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
// The tabs (build 416), once there's text, under the box: Top results (games
// and apps together, best matches first), Games (no apps) and Apps (theme
// isAppEntry: Android apps, emulators, app collections; hidden when the
// library has none). The open tab is underlined, a focused one a filled blue
// pill. Top results and Games end with a "My games & apps" tile (the full
// library), as the console's end with Browse the Store. The box and tabs
// stay put while the results scroll under them.
//
// Keys: keyboard up: Menu or its Enter closes it onto the first result, B
// closes it. Keyboard closed: Y opens it again (the text and tab kept), A
// opens the focused game's card (an app: what A does on it in the App
// drawer; the last tile: the full library), B closes Search. Up from the
// first line goes to the tabs (Left / Right open the next tab, Down goes back
// to the results), Up again to the box (A there opens the keyboard). LB / RB
// switch tabs from the box, the tabs or the results (on the keyboard they
// move its caret, as everywhere). The host (theme.qml) owns where a chosen
// game goes and where focus returns, as with LibrarySearch:
//   signals chosen(game), closed(); openSearch(), reopenResults(),
//   closeSearch(), backPress(); open, showingResults.

import QtQuick 2.15
import "../utils.js" as Utils
import "../Settings/settingsindex.js" as SettingsIndex
import "../Lists"

FocusScope {
id: page

    signal chosen(var game)
    signal closed()
    // The idle title index runs only while the host allows it (or while open).
    property bool warmup: true

    property bool open: false
    anchors.fill: parent
    // (Build 418) Opening a game card from here: the page fades out over the
    // card fading in (transitionTime, as Home's crossfade under a card);
    // every other close is at once.
    property bool fading: false
    opacity: open ? 1 : 0
    Behavior on opacity { enabled: page.fading; NumberAnimation { duration: transitionTime; onRunningChanged: if (!running) page.fading = false } }
    visible: open || (fading && opacity > 0)
    focus: open
    z: 200

    property string query: ""
    property var matches: []                   // every match, best first: { g, app }
    property var setMatches: []                // (build 417) Settings: { set, t, w, go }
    property var results: []                   // the open tab's, then (Top results, Games) { lib: true }
    property bool kbOpen: true
    property bool boxFocus: false              // the box itself focused (keyboard closed)
    property bool tabsFocus: false             // the tab row focused (keyboard closed)
    readonly property bool showingResults: !kbOpen
    readonly property bool noMatch: query.trim() !== "" && results.length === 0 && searched
    property bool searched: false              // the current text has been looked up

    // ── Tabs (build 416) ─────────────────────────────────────────────────
    // Apps only when the library has one (known once the index has it).
    readonly property bool tabsShown: query.trim() !== ""
    readonly property var tabs: hasApps ? [ { k: "top", t: "Top results" }, { k: "games", t: "Games" }, { k: "apps", t: "Apps" }, { k: "settings", t: "Settings" } ]
                                        : [ { k: "top", t: "Top results" }, { k: "games", t: "Games" }, { k: "settings", t: "Settings" } ]
    property int openTab: 0
    onTabsChanged: if (openTab >= tabs.length) { openTab = 0; applyTab(); }
    function setTab(t, sound) {
        t = Math.max(0, Math.min(tabs.length - 1, t));
        if (t === openTab) return false;
        openTab = t;
        applyTab();
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
        if (sound) playNav();
        // the results had focus and the new tab has none: the tabs take it
        if (grid.activeFocus && results.length === 0) focusTabs();
        return true;
    }
    function focusTabs() {
        if (!tabsShown) { focusBox(); return; }
        kbOpen = false; boxFocus = false; tabsFocus = true;
        tabKeys.forceActiveFocus();
    }
    function focusBox() {
        kbOpen = false; tabsFocus = false; boxFocus = true;
        boxKeys.forceActiveFocus();
    }
    function focusGrid() {
        if (results.length === 0) return false;
        kbOpen = false; boxFocus = false; tabsFocus = false;
        grid.forceActiveFocus();
        return true;
    }
    // LB / RB, off the keyboard.
    function pageKey(event) {
        if (!tabsShown) return false;
        if (api.keys.isPrevPage(event)) { event.accepted = true; setTab(openTab - 1, true); return true; }
        if (api.keys.isNextPage(event)) { event.accepted = true; setTab(openTab + 1, true); return true; }
        return false;
    }

    // Sizes: reference pixels at 1920 x 1080.
    function sx(px) { return px * page.width / 1920; }
    readonly property real textMul: vpx(20) > 0 ? fpx(20) / vpx(20) : 1
    function fx(px) { return sx(px) * textMul; }

    // ── Host interface ────────────────────────────────────────────────────
    function openSearch() {
        open = true;
        query = ""; matches = []; setMatches = []; searched = false;
        results = recentResults();
        openTab = 0; tabsFocus = false;
        grid.currentIndex = 0;
        kb.page = 0; kb.row = 1; kb.col = 0; kb.caret = 0;
        kb.shifted = true; lastQuery = "";         // (build 418) capitals first, as the console
        kbSlide = 0;                               // (the keyboard slides up once the page is there)
        openKeyboard();
    }
    // B from a game card opened here: the text, results and focused card kept.
    function reopenResults() {
        if (results.length === 0) { openSearch(); return; }
        open = true;
        kbOpen = false; boxFocus = false; tabsFocus = false;
        grid.forceActiveFocus();
        grid.positionViewAtIndex(grid.currentIndex, GridView.Beginning);
    }
    function closeSearch() {
        open = false;
        kbSlide = 0;
        closed();
    }
    // B and the mouse's back button.
    function backPress() {
        playBack();
        if (kbOpen) closeKeyboard();
        else closeSearch();
    }

    function openKeyboard() {
        kbOpen = true; boxFocus = false; tabsFocus = false;
        Qt.callLater(function() { page.kbSlide = 1; });
        grid.positionViewAtBeginning();
        kb.forceActiveFocus();
    }
    // Menu, the keyboard's Enter, or B: the keyboard closes onto the first
    // result (the box when there are none).
    function closeKeyboard() {
        liveTimer.stop();
        runSearch();
        kbOpen = false;
        kbSlide = 0;
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
        if (!focusGrid()) {
            if (tabsShown) focusTabs(); else focusBox();
        }
    }
    function chooseResult() {
        var e = results[grid.currentIndex];
        if (!e) return;
        if (e.lib) {
            // My games & apps: the full library; B there comes back here
            // (theme.qml previousScreen reopens Search at this depth).
            closeSearch();
            var d = navigator.depth;
            fullLibraryScreen("");
            if (navigator.depth > d) searchReturnDepth = d;
            return;
        }
        if (e.set) {
            // A settings page, or Settings' own results for the text
            // (SettingsScreen reads settingsStartPage as it opens); B there
            // comes back here.
            closeSearch();
            // (Build 422) Search opened from Settings (Y): Settings is already
            // the screen, so it opens the page itself (SettingsScreen startReq),
            // and B there brings Search back.
            if (navigator.current === "settingsscreen") { playAccept(); settingsStartPage = e.go; return; }
            settingsStartPage = e.go;
            var sd = navigator.depth;
            settingsScreen();
            if (navigator.depth > sd) searchReturnDepth = sd;
            return;
        }
        if (!e.app) fading = true;             // (build 418: the card fades in as the page fades out)
        closeSearch();
        if (e.app) launchAppFromDrawer(e.g);   // (as A in the App drawer; it plays the accept)
        else chosen(e.g);                      // (theme.qml openGame plays the accept)
    }

    // ── The title index (LibrarySearch.qml's way) ────────────────────────
    // Each game's title normalised once (cheevosData.normalizeTitle: no
    // articles, bracketed regions or punctuation), in slices of idleSliceMs
    // (3 ms) per tick. A search before it's done looks through what's there
    // and looks again when it's done.
    property var indexBuf: []
    property int indexPos: 0
    property bool indexReady: false
    property bool hasApps: false               // the library has an app (as indexed so far)
    function indexSlice(budgetMs) {
        var total = api.allGames.count, t0 = Date.now(), i = indexPos, buf = indexBuf, apps = hasApps;
        for (; i < total; i++) {
            var g = api.allGames.get(i), app = isAppEntry(g);
            buf.push({ game: g, norm: cheevosData.normalizeTitle(g.title || ""), app: app });
            if (app) apps = true;
            if ((i & 7) === 7 && Date.now() - t0 >= budgetMs) { i++; break; }
        }
        indexBuf = buf; indexPos = i;
        if (apps !== hasApps) hasApps = apps;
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
    // (Build 418) Capitals while the box is empty, lower case from the first
    // letter on (typed on the keys or on a physical keyboard).
    property string lastQuery: ""
    onQueryChanged: {
        searched = false; liveTimer.restart();
        if (query === "" && kbOpen) kb.shifted = true;
        else if (lastQuery === "" && query !== "") kb.shifted = false;
        lastQuery = query;
    }
    Timer { id: liveTimer; interval: 150; onTriggered: page.runSearch() }
    function runSearch() {
        var raw = query.toLowerCase().trim();
        if (raw === "") {
            // (build 418) no text: the Recently played row again, no tabs
            matches = []; setMatches = []; results = recentResults(); searched = true;
            openTab = 0; if (tabsFocus) focusBox();
            return;
        }
        setMatches = settingsFor(raw);
        var q = cheevosData.normalizeTitle(raw);
        if (q === "") q = raw;
        var starts = [], words = [], rest = [], idx = indexBuf, wq = " " + q;
        for (var i = 0; i < idx.length; i++) {
            var n = idx[i].norm, at = n.indexOf(q);
            if (at < 0) continue;
            var m = { g: idx[i].game, app: idx[i].app };
            if (at === 0) starts.push(m);
            else if ((" " + n).indexOf(wq) >= 0) words.push(m);
            else rest.push(m);
        }
        matches = starts.concat(words, rest);
        applyTab();
        searched = true;
        if (grid.currentIndex >= results.length) grid.currentIndex = 0;
        console.log("[search] \"" + raw + "\": " + (starts.length + words.length + rest.length) + " found"
                    + (indexReady ? "" : " (index " + indexPos + "/" + api.allGames.count + ")"));
    }

    // The open tab's results: Top results all, Games no apps, Apps only apps;
    // 60 at most. Top results then the matching settings (6 at most, as the
    // console puts its settings after the games), and Top results and Games
    // the My games & apps tile. Settings: the settings only (60 at most).
    function applyTab() {
        var k = tabs[openTab] ? tabs[openTab].k : "top", out = [], i;
        if (k === "settings") { results = setMatches.slice(0, 60); return; }
        for (i = 0; i < matches.length && out.length < 60; i++) {
            var m = matches[i];
            if (k === "top" || (k === "apps") === m.app) out.push(m);
        }
        if (k === "top") out = out.concat(setMatches.slice(0, 6));
        if (out.length > 0 && k !== "apps") out.push({ lib: true });
        results = out;
    }

    // ── Recently played (build 418) ──────────────────────────────────────
    // Where the console has Trending: your last six played games (no apps),
    // newest first, from the theme's own list (Lists/ListLastPlayed.qml,
    // Pegasus' lastPlayed). Its sorted list is built once the title index is
    // done (or the page opens first), never as the page opens.
    Loader {
    id: recentLoader
        active: page.indexReady || page.open
        sourceComponent: Component {
            ListLastPlayed { max: 30; omitApplication: true; omitEmulator: true; hideRows: libraryHideRows }
        }
    }
    function recentResults() {
        var src = recentLoader.item, out = [];
        if (!src) return out;
        for (var i = 0; i < src.games.count && out.length < 6; i++) {
            var g = src.currentGame(i);
            if (!g || isAppEntry(g)) continue;
            var d = g.lastPlayed, t = d ? d.getTime() : NaN;
            if (isNaN(t) || t <= 0) continue;
            out.push({ g: g, app: false });
        }
        return out;
    }
    readonly property bool showingRecent: query.trim() === ""
    // The list arriving after the page opened: fill the row.
    Connections {
        target: recentLoader.item ? recentLoader.item.games : null
        ignoreUnknownSignals: true
        onCountChanged: if (page.open && page.showingRecent) page.results = page.recentResults()
    }

    // ── Suggestions (build 418, refs S05, S14, C4) ───────────────────────
    // The first four matching titles, above the keys; picking one fills the box.
    readonly property var suggestionList: {
        if (!kbOpen || query.trim() === "") return [];
        var out = [], seen = {};
        for (var i = 0; i < matches.length && out.length < 4; i++) {
            var t = String(matches[i].g.title || "");
            if (t === "" || seen[t.toLowerCase()]) continue;
            seen[t.toLowerCase()] = true; out.push(t);
        }
        return out;
    }

    // ── Settings (build 417) ─────────────────────────────────────────────
    // Pages whose title has the text (starting with it first), then rows
    // whose label, key or place has it (as Settings' own searchFor()). Rows
    // Settings only adds on some setups follow the same rule here.
    function settingShown(when) {
        switch (when) {
        case "pgxOn":    return platform.onPegasusX;
        case "pgx":      return pgx;
        case "pgxBt":    return pgxBt;
        case "desktop":  return onDesktop;
        case "!desktop": return !onDesktop;
        }
        return true;
    }
    // (Build 470) Old names: an entry's "a" (comma-separated, from
    // tools/settings_index.py's OLD_NAMES) matches too, but the result still
    // shows today's name and place. A page found by an old name that starts
    // with the text goes first, as a title would. Media carousel's rows open
    // that page (as its page result does) rather than Settings' search list.
    // Still one pass over each list per keystroke.
    readonly property string mediaCarouselWhere: "Preferences \u203A Media carousel"
    function settingsFor(q) {
        var first = [], later = [], rows = [], i, e;
        for (i = 0; i < SettingsIndex.pages.length; i++) {
            e = SettingsIndex.pages[i];
            if (!settingShown(e.when)) continue;   // (build 467) desktop-only pages
            var at = e.t.toLowerCase().indexOf(q);
            if (at < 0 && e.a) {
                var al = ", " + e.a.toLowerCase();
                if (al.indexOf(", " + q) >= 0) at = 0;
                else if (al.indexOf(q) >= 0) at = 1;
            }
            if (at < 0) continue;
            (at === 0 ? first : later).push({ set: true, t: e.t, w: e.w, go: "page:" + e.p });
        }
        for (i = 0; i < SettingsIndex.rows.length; i++) {
            e = SettingsIndex.rows[i];
            if (!settingShown(e.when)) continue;
            var byName = (e.t + " " + e.n + " " + e.w).toLowerCase().indexOf(q) >= 0;
            if (!byName && !(e.a && e.a.toLowerCase().indexOf(q) >= 0)) continue;
            // Found only by an old name: Settings' own list doesn't know old
            // names, so it's asked for the row's key instead (one row).
            rows.push({ set: true, t: e.t, w: e.w,
                        go: e.w === mediaCarouselWhere ? "page:Media carousel"
                          : "search:" + (byName ? q : e.n.toLowerCase()) });
        }
        return first.concat(later, rows);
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
    // An app's icon, as the App drawer takes it (Global/AppLibrary.qml artFor).
    function appIconOf(g) {
        if (!g || !g.assets) return "";
        var a = g.assets;
        return a.boxFront || a.tile || a.logo || a.banner || a.poster || "";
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
            if (page.pageKey(event)) return;
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event) || api.keys.isFilters(event)) { event.accepted = true; playAccept(); page.openKeyboard(); }
            else if (api.keys.isCancel(event)) { event.accepted = true; page.backPress(); }
        }
        Keys.onDownPressed: {
            if (page.tabsShown) { page.focusTabs(); playNav(); }
            else if (page.focusGrid()) playNav();
        }
    }

    // ── The tab row (C1, S11a, S11b): centred under the box, the text at
    // y 168. The open tab: a 6 px #186FC9 underline under it; the focused
    // tab: a filled #2780D4 box (round corners) behind it. Moving along the
    // row opens the tab focused.
    Row {
    id: tabRow
        visible: page.tabsShown
        anchors.horizontalCenter: box.horizontalCenter
        y: page.sx(138)
        spacing: page.sx(7)
        Repeater {
            model: page.tabs
            delegate: Item {
            id: tab
                readonly property bool open: index === page.openTab
                readonly property bool hot: open && page.tabsFocus && tabKeys.activeFocus
                width: tabText.implicitWidth + page.sx(50); height: page.sx(58)
                Rectangle {
                    anchors.fill: parent
                    radius: page.sx(4)
                    color: "#2780D4"
                    visible: tab.hot
                }
                Text {
                id: tabText
                    anchors.centerIn: parent
                    text: modelData.t
                    color: "#FFFFFF"; opacity: tab.open || tab.hot ? 1 : 0.85
                    font.family: subtitleFont.name; font.pixelSize: page.fx(26)
                }
                Rectangle {
                    visible: tab.open && !tab.hot
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: page.sx(3) }
                    width: tabText.implicitWidth + page.sx(56); height: page.sx(6); radius: height / 2
                    color: "#186FC9"
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: settings.MouseHover == "Yes"
                    onEntered: if (pointerMoved() && !page.kbOpen) { page.setTab(index, true); page.focusTabs(); }
                    onClicked: { page.setTab(index, false); page.focusTabs(); playNav(); }
                }
            }
        }
    }
    // The tabs focused: Left / Right open the next tab, Up to the box, Down
    // (or A) to the results, B closes Search.
    Item {
    id: tabKeys
        focus: page.tabsFocus && !page.kbOpen
        Keys.onLeftPressed:  page.setTab(page.openTab - 1, true)
        Keys.onRightPressed: page.setTab(page.openTab + 1, true)
        Keys.onUpPressed:    { page.focusBox(); playNav(); }
        Keys.onDownPressed:  { if (page.focusGrid()) playNav(); }
        Keys.onPressed: {
            if (page.pageKey(event)) return;
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; if (page.focusGrid()) playNav(); }
            else if (api.keys.isFilters(event)) { event.accepted = true; playAccept(); page.openKeyboard(); }
            else if (api.keys.isCancel(event)) { event.accepted = true; page.backPress(); }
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
                               else { page.focusTabs(); playNav(); } }
        Keys.onDownPressed:  { if (currentIndex + 6 < count) { currentIndex += 6; playNav(); }
                               else if (Math.floor(currentIndex / 6) < Math.floor((count - 1) / 6)) { currentIndex = count - 1; playNav(); } }
        Keys.onPressed: {
            if (page.pageKey(event)) return;
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; page.chooseResult(); }
            else if (api.keys.isFilters(event)) { event.accepted = true; playAccept(); page.openKeyboard(); }
            else if (api.keys.isCancel(event)) { event.accepted = true; page.backPress(); }
        }
        delegate: Item {
        id: tile
            readonly property var e: page.results[index] || null
            readonly property var g: e && !e.lib && !e.set ? e.g : null
            readonly property string kind: !e ? "" : e.lib ? "lib" : e.set ? "set" : e.app ? "app" : "game"
            readonly property bool hot: GridView.isCurrentItem && grid.activeFocus
            width: grid.cellWidth; height: grid.cellHeight
            // A game: the More page's card (box art, badge, system, title, year).
            Loader {
            id: card
                width: page.cardW; height: page.artH + page.capH
                readonly property real radius: vpx(6)
                sourceComponent: tile.kind === "game" ? gameCard : tile.kind === "app" ? appCard
                               : tile.kind === "lib" ? libCard : tile.kind === "set" ? setCard : null
            }
            // (Build 418) The empty card shape under it while its art loads
            // (S02): a dark art area over the title box, the card itself
            // drawn clear so the shape shows until the art covers it.
            Rectangle {
                visible: tile.kind === "game"
                z: -1                                   // (under the card)
                width: page.cardW; height: page.artH + card.radius; radius: card.radius
                color: "#1E2328"
            }
            Rectangle {
                visible: tile.kind === "game"
                z: -1
                y: page.artH; width: page.cardW; height: page.capH; radius: card.radius
                color: "#35383F"
                Rectangle { width: parent.width; height: card.radius; color: parent.color }
            }
            Component {
            id: gameCard
                MoreCard {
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
                    color: "transparent"
                    ink: "#FFFFFF"
                }
            }
            // An app (S09, S15): the App drawer's art (its icon on its plate,
            // Global/AppArt.qml), the name only under it.
            Component {
            id: appCard
                Rectangle {
                    color: "#35383F"; radius: card.radius
                    AppArt {
                        width: page.cardW; height: page.artH
                        icon: page.appIconOf(tile.g)
                        banner: ""
                        title: tile.g ? tile.g.title : ""
                        radius: card.radius
                    }
                    Text {
                        x: page.sx(16); y: page.artH + page.sx(18)
                        width: page.cardW - page.sx(32)
                        text: tile.g ? tile.g.title : ""
                        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                        lineHeightMode: Text.FixedHeight; lineHeight: page.sx(27)
                        color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: page.fx(22)
                    }
                }
            }
            // The last tile (S08): My games & apps, the full library: the
            // theme's My games & apps icon on #035C2B.
            Component {
            id: libCard
                Rectangle {
                    color: "#35383F"; radius: card.radius
                    Rectangle {
                        width: page.cardW; height: page.artH + card.radius
                        radius: card.radius; color: "#035C2B"
                    }
                    Rectangle { y: page.artH; width: page.cardW; height: card.radius; color: "#35383F" }
                    Image {
                        x: (page.cardW - width) / 2; y: (page.artH - height) / 2
                        width: page.sx(64); height: width
                        source: "../assets/images/icon_gamesandapps.svg"
                        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2)); smooth: true
                    }
                    Text {
                        x: page.sx(16); y: page.artH + page.sx(18)
                        width: page.cardW - page.sx(32); elide: Text.ElideRight
                        text: "My games & apps"
                        color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: page.fx(22)
                    }
                }
            }
            // A setting (S10): the settings icon on #134D89, the name, and
            // where it lives in Settings under it.
            Component {
            id: setCard
                Rectangle {
                    color: "#35383F"; radius: card.radius
                    Rectangle {
                        width: page.cardW; height: page.artH + card.radius
                        radius: card.radius; color: "#134D89"
                    }
                    Rectangle { y: page.artH; width: page.cardW; height: card.radius; color: "#35383F" }
                    Image {
                        x: (page.cardW - width) / 2; y: (page.artH - height) / 2
                        width: page.sx(80); height: width
                        source: "../assets/images/settingsicon.svg"
                        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2)); smooth: true
                    }
                    Text {
                    id: setName
                        x: page.sx(16); y: page.artH + page.sx(18)
                        width: page.cardW - page.sx(32)
                        text: tile.e ? tile.e.t : ""
                        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                        lineHeightMode: Text.FixedHeight; lineHeight: page.sx(27)
                        color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: page.fx(22)
                    }
                    Text {
                        x: page.sx(16); anchors.bottom: parent.bottom; anchors.bottomMargin: page.sx(10)
                        width: page.cardW - page.sx(32); elide: Text.ElideRight
                        text: tile.e ? tile.e.w : ""
                        color: "#FFFFFF"; opacity: 0.75
                        font.family: subtitleFont.name; font.pixelSize: page.fx(17)
                    }
                }
            }
            FocusFrame { anchors.fill: card; visible: tile.hot; artRadius: card.radius }
            // A tap focuses (closing the keyboard), a second opens it.
            MouseArea {
                anchors.fill: card
                onClicked: {
                    if (tile.hot) { page.chooseResult(); return; }
                    page.kbOpen = false; page.boxFocus = false; page.tabsFocus = false;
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
    // (Build 418) The empty box's row title, where the console has Trending.
    Text {
        visible: page.showingRecent && page.results.length > 0
        x: page.sx(75); y: page.sx(168)
        text: "Recently played"
        color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: page.fx(30)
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
    // (Build 418) 0 hidden below the screen, 1 in place: up just after the
    // page shows (and Y), down as it closes; animMs(250).
    property real kbSlide: 0
    Behavior on kbSlide { NumberAnimation { duration: animMs(250); easing.type: Easing.OutCubic } }
    VirtualKeyboard {
    id: kb
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom
                  bottomMargin: page.sx(68) - (1 - page.kbSlide) * (height + page.sx(68)) }
        visible: page.kbOpen || page.kbSlide > 0
        focus: page.kbOpen
        enabled: page.kbOpen
        suggestions: page.suggestionList
        onSuggestionPicked: page.query = word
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
