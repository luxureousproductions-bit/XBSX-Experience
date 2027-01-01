// AllGamesMenu.qml — All games across all collections
import QtQuick 2.15
import QtQuick.Layouts 1.11
import QtGraphicalEffects 1.12
import QtMultimedia 5.15
import QtQuick.Window 2.15   // Window.window: frame pacing for held-key scrolling
import "../Global"
import "../Lists"
import "../RetroAchievements"   // the toolbar pieces the RA pages use (RAFocus, RAIcon, RASortMenu, RASearchBar)
import "../utils.js" as Utils
import "../Global/sysbadges.js" as SysBadges
import SortFilterProxyModel 0.2

FocusScope {
id: root

    // Touch/click blocker — full-screen page shown over the previous screen;
    // absorb pointer input so taps on empty areas can't fall through to it.
    // z:-100 keeps it behind all page content (z>=0) but in front of the
    // screen behind, so the page's own controls receive input first.
    MouseArea {
        anchors.fill: parent
        z: -100
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: mouse.accepted = true
        onWheel: wheel.accepted = true   // the wheel stops here too, not on the screen behind
        onClicked: mouse.accepted = true
        onReleased: mouse.accepted = true
    }

    // ── Full library ──────────────────────────────────────────────────────
    // Xbox's My games & apps › Full library: a rail on the left, then the
    // page title, a tab for All games and one per system, the toolbar (Sort,
    // the count, Filter, View, Search) and the tiles. Tiles only: the list
    // view and its preview panel are gone, as on the console.
    // Mouse back button: mirrors B, in the same priority order.
    // Clickable prompts (theme.qml helpClick). Panels and tiles answer
    // first; this is the page itself, mirroring its key handler. B is
    // left to mouseBack(), which mirrors it.
    function helpAction(button) {
        if (groupAddOpen) return true;                     // (build 392: the "Add to" page answers its own)
        if (filterOpen || listPanelOpen || searching || sortOpen || shelfOpen || removeOpen) return false;
        if (button === "accept") {
            if (!gamesFocused) { chromeAccept(); return true; }
            if (groupGrid.focus) { groupGrid.accept(); return true; }
            activateCurrent();
            return true;
        }
        if (button === "details") { if (gamesFocused && currentGame) detailsCurrent(); else openFilters(); return true; }
        if (button === "menu")    { if (tileHasSheet() || groupHeaderMenu()) openShelfSheet(); return true; }
        if (button === "filters") { openSearch(); return true; }
        return false;
    }

    function mouseBack() {
        if (groupAddOpen)    { if (groupAddLoader.item) groupAddLoader.item.cancel(); return; }
        if (jumpOpen)        { closeJump(-1); return; }
        if (removeOpen)      { closeRemove(); return; }
        if (shelfOpen)       { sheetBack(); return; }
        if (sortOpen)        { closeSort(); return; }
        if (searching)       { closeSearch(false); return; }
        if (listPanelOpen)   { playBack(); listPanelOpen = false; focusGames(); return; }
        if (filterOpen)      { filterBack(); return; }
        previousScreen();
    }

    function openFilters() {
        playAccept();
        if (genreOptions.length === 0) buildGenreOptions();
        filterRow = 0; filterPage = "";
        filterOpen = true;
        currentHelpbarModel = null;    // the flyout carries its own prompts
        filterPanel.forceActiveFocus();
    }

    // Back to the tiles, or to the toolbar button a panel was opened from:
    // the panels all close through here, so the Filter and View buttons
    // set returnZone and get focus back, as on the console.
    function focusGames() {
        if (returnZone === "tools") { returnZone = "grid"; focusChrome("tools"); return; }
        if (shelfEmpty) { emptyIndex = 0; focusChrome("empty"); return; }
        if (managePage) { focusChrome(manageOpen && manageList.length > 0 ? "mlist" : "mrows"); return; }
        zone = "grid";
        if (groupsGrid) { groupGrid.focus = true; groupGrid.syncGame(); }
        else gamegrid.focus = true;
        refreshHelpbar();
    }
    readonly property bool gamesFocused: gamegrid.focus || groupGrid.focus
    // A on a tile launches it, game or app. X opens its details page (a
    // game card later).
    function activateCurrent() {
        if (filterOpen) return;
        if (onAddCell()) { openGotoAdd(-1, "cell"); return; }      // (build 408: the Add page, as groups have; was pick mode)
        if (!currentGame) return;
        if (pickGroup !== "") { if (toggleGroup(pickGroup, currentGame)) playToggle(); else playBack(); return; }
        launchGame(currentGame);
    }
    // The Games page's "+" cell, after its games (RowGrid's extra cell).
    function onAddCell() { return gamegrid.focus && gamegrid.extraCells > 0 && gamegrid.currentIndex === displayModel.count; }
    function detailsCurrent() {
        if (filterOpen || !currentGame) return;
        gameDetails(currentGame);      // (it plays the accept)
    }
    // ── Fast-scroll detection ─────────────────────────────────────────────
    // Two cursor moves inside 180ms means the user is racing, not browsing.
    // While that holds, the grid skips work the user scrolls straight past:
    // tile animations, the highlight's slide, and look-ahead rows. It
    // releases 200ms after the last move, so single presses never trigger it
    // and nothing at rest is affected, in either mode.
    property bool fastScrolling: false
    property double lastNavMs: 0
    Timer {
    id: fastScrollRelease
        interval: 200
        onTriggered: root.fastScrolling = false
    }
    // Held-key pacing. A held direction sends repeat presses at a fixed rate.
    // When a device can't draw each step that fast (the Odin 1's 845), the
    // repeats queued up and were then all carried out one after another: the
    // grid crawled, froze, and kept scrolling for many seconds after release.
    // Now a REPEAT press is skipped while the previous step hasn't reached the
    // screen yet, so the queue never forms: scrolling runs as fast as the
    // device can draw and stops on release. A fresh press is never skipped.
    property bool stepPending: false
    Connections {
        target: root.Window.window
        onFrameSwapped: root.stepPending = false
    }
    // Safety: a step that changes nothing on screen produces no new frame.
    Timer {
    id: stepPendingSafety
        interval: 250
        onTriggered: root.stepPending = false
    }
    function gridRepeatBlocked(event) {
        // A held key is racing by definition, skipped repeat or not. Racing was
        // only detected from steps under 180ms apart, and on a slow device the
        // pacing can space steps wider, which would drop the grid out of its
        // light racing mode (art held back, no halo) into loading every step.
        if (event.isAutoRepeat) { fastScrolling = true; noteGridNav(); }
        if (event.isAutoRepeat && stepPending) return true;
        stepPending = true;
        stepPendingSafety.restart();
        return false;
    }
    function noteGridNav() {
        var now = Date.now();
        if (now - lastNavMs < 180) fastScrolling = true;
        lastNavMs = now;
        fastScrollRelease.restart();
    }

    // The view showing the games; the letter jumps drive this.
    readonly property var gamesView: gamegrid

    // ── Library: one screen for All Games AND a single system ─────────────
    // Opening a system from Home lands here scoped to it. Scoped, the tiles
    // follow Settings > Library > Tiles - System view, with that system's own
    // overrides on top when Per-system overrides is on. The All view uses
    // Tiles - All view.
    readonly property bool scoped: systemIndex >= 0
    readonly property var  scopedColl: scoped ? api.collections.get(systemIndex) : null
    readonly property string sysKey: scopedColl ? (scopedColl.shortName || "") : ""
    // ── Library settings: All Games, Systems, and each system ─────────────
    // All Games has its own rows; Systems is the default for every system;
    // a system can follow Systems or have its own ("<shortName> - <row>",
    // switched by "<shortName> - Use theme settings": Yes = follow).
    // Every value is live (listEpoch / settingsEpoch), so the Y panel and
    // Settings apply as they're changed.
    function sysOwn() {
        var e = listEpoch;
        return scoped && sysKey !== ""
               && settingsStore.get(sysKey + " - Use theme settings", "Yes") === "No";
    }
    // The value a system uses for a row: its own when it has its own,
    // otherwise what Systems uses.
    function sysPref(row, systemsValue) {
        var e = listEpoch;
        return sysOwn() ? settingsStore.get(sysKey + " - " + row, systemsValue) : systemsValue;
    }
    // All Games. Games, Apps and Play history each keep their own layout
    // (Customize games & apps on that page): "<page> page - <row>", which
    // starts out as whatever Full library uses.
    readonly property string pagePrefix: scoped ? "" : shelfPage ? "Games page - " : appsPage ? "Apps page - " : historyPage ? "History page - " : ""
    readonly property string pageName: shelfPage ? "Games" : appsPage ? "Apps" : historyPage ? "Play history" : "Full library"
    // (Build 488) Full library (All games) IS the Default layout: it has no
    // settings of its own any more (the AllGames keys are left as they were,
    // unread). Games, Apps and Play history fall back to the Default.
    // (Build 493) Unsaved, the Apps page is Poster at Small and Play history
    // Square; anything else on a page follows the Default.
    readonly property var pageDefaults: ({ "Apps page - Tile shape": "Tall", "Apps page - Tile size": "Small",
                                           "History page - Tile shape": "Square" })
    function pv(label, defaultValue) {
        var e = listEpoch;
        if (pagePrefix === "") return defaultValue;
        var k = pagePrefix + label;
        return settingsStore.get(k, pageDefaults[k] !== undefined ? pageDefaults[k] : defaultValue);
    }
    readonly property string allStyle:    pv("Tile shape",    sysStyle)
    readonly property string allSize:     pv("Tile size",     sysSize)
    readonly property string allArt:      pv("Tile art",      sysArt)
    readonly property string allLogo:     pv("Logo on tile",  sysTileLogo)
    // (Build 501) System badges: on by default in Full library (the Default),
    // followed by Games, Apps and Play history unless they set their own.
    readonly property string allBadges:   pv("System badges", lv("Grid System badges", "Yes"))
    readonly property string allTitles:   pv("Tile titles",   sysTitles)
    readonly property string allPreview:  lv("AllGames Video preview")
    readonly property string allSound:    lv("All games menu video audio")
    readonly property string allGridHide: lv("AllGames Grid hide logo on video")
    // Systems: the Default layout, for every system and All games (build 446)
    readonly property string sysStyle:    lv("Grid Thumbnail",           settings.GridThumbnail)
    readonly property string sysArt:      lv("Grid art",                 settings.GridArt)
    readonly property string sysTileLogo: lv("Grid Game Logo",           settings.GridGameLogo)
    readonly property string sysSize:     lv("Grid Tile size",           "Medium")   // (build 488) Small / Medium / Large
    readonly property string sysTitles:   lv("Systems Tile titles")
    // What this page is showing uses
    // (build 383: 3D Box is no longer a shape; a saved one shows as Box Art.
    // Build 488: Box Art is for a system only; anywhere else it's Poster.)
    readonly property string tileStyle:   {
        var t = scoped ? sysPref("Tile shape", sysStyle) : allStyle;
        if (t === "3D Box") t = "Box Art";
        return t === "Box Art" && !scoped ? "Tall" : t;
    }
    // A system on Box Art: "Auto" is its box shape (SysBadges), or a picked
    // height / width.
    readonly property string tileBoxRatio:scoped ? sysPref("Box ratio",         "Auto")     : "Auto"
    readonly property string tileArt:     scoped ? sysPref("Tile art",          sysArt)     : allArt
    readonly property string tileLogo:    scoped ? sysPref("Show logo on tile", sysTileLogo): allLogo
    // (Build 501) A system's own badges are off unless that system turns them
    // on; they don't follow the Default (systems showed none before).
    readonly property string tileBadges:  scoped ? sysPref("System badges", "No") : allBadges
    readonly property string tileSize:    scoped ? sysPref("Tile size",         sysSize)    : allSize
    readonly property string tileTitles:  scoped ? sysPref("Game tile titles",  sysTitles)  : allTitles
    // Previews are one Library-wide choice (Settings › Previews & sound):
    // All Games and every system alike, nothing per system.
    readonly property string lvVideo:     gatePreview(allPreview)
    readonly property string lvSound:     gateSound(allSound)
    // Under a playing preview the art always fades; the logo too?
    readonly property bool   gridHideLogo: allGridHide === "Yes"

    // The scope the theme asked for (Home system tile, Library button,
    // return from a game). -2 = nothing pending.
    readonly property int scopeSerial: libraryScopeSerial
    onScopeSerialChanged: applyPendingScope()
    function applyPendingScope() {
        if (libraryScopePending === -2) {
            // Nothing asked for: show what the Library was showing (this
            // screen is rebuilt on every return from Game details).
            if (libraryScope !== systemIndex) applyScope(libraryScope);
            return;
        }
        var want = libraryScopePending;
        libraryScopePending = -2;
        // Asked for from Home or the App drawer: start fresh. The page you
        // were last on is only for coming back from Game details. This
        // screen may still be alive (fading out) when Home asks, so leave
        // whatever page it shows.
        libPageState = null;
        storedAllGamesIndex = 0;        // fresh: the first tile, not the last page's
        // -4: a genre's page (Home's Random genre tile): Groups, opened on
        // that genre, its top 25 by rating. B goes straight back to Home.
        if (want === -4) {
            var gpend = libraryGroupPending;
            libraryGroupPending = null;
            if (!gpend) return;
            if (pickGroup !== "") { pickGroup = ""; pickName = ""; pickFrom = null; }
            if (railPage !== "groups") { railCursor = 2; showRail(2); }
            // Build 376: a Home group row's Go to group: the Groups page
            // itself, scrolled to that group, on its first tile. B goes
            // back to Home, as from the genre page.
            if (gpend.list === true) {
                if (groupKey !== "") { groupKey = ""; }
                buildGroups();
                var gi = 0;
                for (var q = 0; q < groupSecs.length; q++) if (groupSecs[q].key === gpend.key) { gi = q; break; }
                groupGrid.onHeader = false; groupGrid.col = 0;
                groupGrid.currentIndex = Math.min(gi, groupGrid.count - 1);
                groupGrid.positionViewAtIndex(groupGrid.currentIndex, ListView.Beginning);
                Qt.callLater(focusGames);
                console.log("[library] go to group " + gpend.key + " (row " + gi + ")");
                return;
            }
            pageHold = true;
            groupKey = gpend.key; groupName = gpend.name;
            pageHold = false;
            genreFromHome = true;
            genreSort = { f: sortField, d: sortDir };
            sortField = "rating"; sortDir = Qt.DescendingOrder;
            gamesView.currentIndex = 0;
            Qt.callLater(focusGames);
            console.log("[library] genre page " + gpend.key);
            return;
        }
        // -3: the Library button / the drawer's Library: the Games page.
        if (want === -3) {
            if (pickGroup !== "") { pickGroup = ""; pickName = ""; pickFrom = null; }
            if (railPage !== "games") { railCursor = 0; showRail(0); }
            else if (scoped) applyScope(-1);
            gamesView.currentIndex = 0; syncCurrentGame();
            Qt.callLater(settleEmpty);
            return;
        }
        // A system tile on Home, or the nav bar's Full library (-1, All
        // games): Full library on that scope, filtered to a genre when the
        // Random genre tile asked for one.
        if (railPage !== "library") { railCursor = 4; showRail(4); }
        applyScope(want);
        var gp = libraryGenrePending;
        libraryGenrePending = "";
        if (gp !== "") { genreSelected = [gp]; gamesView.currentIndex = 0; console.log("[library] Full library, genre " + gp); }
    }
    // Rebuilds the grid's tiles on a scope change. Recycled tiles (reuseItems)
    // kept the previous system's cell size when the tiles-per-row differed,
    // and overlapped the new layout for a moment.
    // The grid rebinds a moment later, after the proxy has re-sorted the
    // new system (its sort is queued); rebinding in the same event showed
    // the games in file order.
    property bool gridFlushing: false
    function flushGrid() { gridFlushing = true; gridFlushTimer.restart(); }
    Timer {
    id: gridFlushTimer
        interval: 60
        onTriggered: { gridFlushing = false; gamegrid.forceLayout(); }
    }
    function applyScope(collIdx) {
        if (systemOptions.length === 0) buildSystemOptions();
        var opt = { name: "ALL", index: -1 };
        for (var i = 0; i < systemOptions.length; i++)
            if (systemOptions[i].index === collIdx) { opt = systemOptions[i]; break; }
        selectSystem(opt);
        // The grid rebuilds for the new scope; make sure it still has focus
        // when it had it (switching tabs from the tab row keeps focus there).
        if (focus && zone === "grid") Qt.callLater(focusGames);
    }

    // ── Tabs: All games, then one per system in Home's order ──────────────
    readonly property var tabColls: [-1].concat(sortedColl)
    // Play history's tabs: when you last played, newest first.
    readonly property var historyTabs: ["today", "week", "month", "earlier"]
    readonly property var historyNames: ({ today: "Today", week: "This week", month: "This month", earlier: "Earlier" })
    property string historyTab: "today"
    property var historyCounts: ({ today: 0, week: 0, month: 0, earlier: 0 })
    property bool histFresh: false     // false again after a game is played
    property var histSort: null        // your sort, kept while Play history shows its own
    function historyBucket(d) {
        if (!d || isNaN(d.getTime())) return "";
        var now = new Date(), start = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        if (d >= start) return "today";
        var days = Math.floor((start.getTime() - d.getTime()) / 86400000) + 1;
        if (days <= 7) return "week";
        if (days <= 31) return "month";
        return "earlier";
    }
    // One pass over the library when the page opens.
    SortFilterProxyModel {
    id: playedGames
        sourceModel: api.allGames
        filters: RangeFilter { roleName: "playCount"; minimumValue: 1 }
    }
    function countHistory() {
        var c = { today: 0, week: 0, month: 0, earlier: 0 };
        // Only played games: playedGames has them, filtered in C++.
        for (var i = 0; i < playedGames.count; i++) {
            var g = api.allGames.get(playedGames.mapToSource(i));
            if (!g || !(g.playCount > 0)) continue;
            var b = historyBucket(g.lastPlayed);
            if (b) c[b]++;
        }
        historyCounts = c; histFresh = true;
        openHistoryTab();
    }
    // Open on the first tab that has something.
    function openHistoryTab() {
        var c = historyCounts;
        for (var k = 0; k < historyTabs.length; k++) if (c[historyTabs[k]] > 0) { historyTab = historyTabs[k]; return; }
        historyTab = "today";
    }
    function playTimeText(secs) {
        secs = Math.round(secs || 0);
        if (secs < 60) return secs + "s";
        var m = Math.floor(secs / 60), h = Math.floor(m / 60);
        if (h <= 0) return m + "m";
        return h + "h " + ("0" + (m % 60)).slice(-2) + "m";
    }
    function lastPlayedText(d) {
        if (!d || isNaN(d.getTime())) return "";
        var b = historyBucket(d);
        if (b === "today") return Qt.formatTime(d, "h:mm AP");
        if (b === "week") return Qt.formatDate(d, "dddd");
        return Qt.formatDate(d, "MMM d");
    }
    readonly property var tabModel: (groupsPage || managePage || shelfPage) ? [] : appsPage ? appTabs : historyPage ? historyTabs : tabColls
    readonly property int tabIndex: appsPage ? Math.max(0, appTabs.indexOf(appTab))
                                  : historyPage ? Math.max(0, historyTabs.indexOf(historyTab))
                                  : Math.max(0, tabColls.indexOf(systemIndex))
    function tabName(collIdx) {
        if (historyPage) return historyNames[collIdx] + "  " + historyCounts[collIdx];
        if (appsPage) return appNames[collIdx] + "  " + (appCounts[collIdx] || 0);
        if (collIdx < 0) return "All games";
        var c = api.collections.get(collIdx);
        return c ? (c.name || c.shortName || "") : "";
    }
    // LB / RB anywhere on the page, or Left / Right on the tab row.
    // wrap: LB / RB go round; the tab row stops at its ends.
    function goTab(i, wrap) {
        var n = tabModel.length;
        if (n === 0) return;
        if (wrap) i = (i + n) % n;
        if (i < 0 || i >= n || i === tabIndex) return;
        if (i > tabIndex) playTabRight(); else playTabLeft();
        // From the tab row the cursor stays on the tabs; from the tiles (LB / RB) it stays on the tiles.
        var fromTiles = (zone === "grid" || zone === "empty");
        if (historyPage) { historyTab = historyTabs[i]; gamesView.currentIndex = 0; syncCurrentGame(); if (fromTiles) settleEmpty(); return; }
        if (appsPage)    { appTab = appTabs[i];         gamesView.currentIndex = 0; syncCurrentGame(); if (fromTiles) settleEmpty(); return; }
        if (tabColls[i] >= 0) currentCollectionIndex = tabColls[i];
        applyScope(tabColls[i]);
    }

    // ── The rail's pages: Full library, or the Games shelf ───────────────
    property string railPage: "library"            // "library" | "games" | "history" | "groups"
    readonly property bool shelfPage: railPage === "games"
    readonly property bool historyPage: railPage === "history"
    readonly property bool groupsPage: railPage === "groups"
    readonly property bool appsPage: railPage === "apps"
    readonly property bool managePage: railPage === "manage"
    // Groups: the groups grid, or one group's games when one is open.
    readonly property bool groupsGrid: groupsPage && groupKey === "" && pickGroup === ""
    // Full library keeps its system tab while you're on other pages; the
    // others show everything (or, on Games, the system you opened).
    property int libTabKeep: -1
    function setSys(i) {
        if (i === systemIndex) return;
        flushGrid();
        if (i < 0 && railPage === "library") libFast = true;    // before: All games reads libSorted, unsorted
        systemIndex = i;
        if (i >= 0) libFast = false;                            // after: the system's own games sort as usual
        gamesView.currentIndex = 0;
    }
    property int railCursor: 4
    function goRail(i) {
        var it = railItems[i];
        if (!it || !it.live) return;
        var want = i === 0 ? "games" : i === 1 ? "apps" : i === 2 ? "groups" : i === 3 ? "history" : i === 5 ? "manage" : "library";
        playAccept();
        if (want === railPage) { groupKey = ""; if (pickGroup !== "") endPick(); settleEmpty(); return; }
        showRail(i);
        settleEmpty();
    }
    // With nothing on the shelf's tab, the cursor goes to the empty card's
    // buttons rather than an empty grid.
    readonly property bool shelfEmpty: (historyPage || appsPage || (groupsPage && groupKey !== "")) && displayModel.count === 0
    property int emptyIndex: 0
    function settleEmpty() {
        if (shelfEmpty) { emptyIndex = 0; focusChrome("empty"); } else focusGames();
    }

    // ── Manage ───────────────────────────────────────────────────────────
    // Housekeeping: rows on the left, the matching list on the right.
    property int manageRow: 0
    property int manageIndex: 0
    property var manageCounts: ({})
    property var manageList: []
    // Xbox's Manage page: big panels, two to a row, under "Manage" and
    // "Settings". A opens a panel's own page (its list); B comes back.
    // Customize games & apps opens the layout panel directly.
    // (Build 450) One section: the Settings rows moved up into Manage, Reset
    // groups is gone (a group's own Delete handles it), and RetroAchievements
    // matched by hand is only on Pegasus X (only it saves a match by hand).
    readonly property var manageRows: [
        { key: "hidden",  sec: "Manage",   name: "Hidden games",              icon: "eye",     a: "Unhide" },
        // Apps hidden from the Guide (build 260: this was the Guide's own
        // Hidden tile). Unhide is appLib.setHideMode, the Guide's Hide panel's.
        { key: "hiddenapps", sec: "Manage", name: "Hidden apps",              icon: "eye",     a: "Unhide" },
        { key: "noart",   sec: "Manage",   name: "Missing art",               icon: "img",     a: "Open" },
    ].concat(platform.onPegasusX ? [
        { key: "ra",      sec: "Manage",   name: "RetroAchievements matched by hand", icon: "trophy", a: "Open" }] : [], [
        { key: "groups",  sec: "Manage",   name: "Your groups",               icon: "groups",  a: "Rename", x: "Delete" },
        { key: "custom",  sec: "Manage",   name: customizeName,               icon: "settings" },
        { key: "layouts", sec: "Manage",   name: "Their own tile layout",     icon: "tiles",   a: "Use default" },   // (build 488) systems only
        // (Build 459) Settings, last: the rail's Settings item moved here.
        // A opens the Settings screen; B comes back onto this tile.
        { key: "settings", sec: "Manage",  name: "Settings",                  icon: "settings" }
    ])
    readonly property var manageSecs: ["Manage"]
    // (Build 488) On a system: "Customize <system>"; anywhere else the
    // console's "Customize games & apps". Both open the layout panel.
    // (Build 504) The Go-to games page names itself: "Customize Go-to games".
    readonly property string customizeName: scoped && scopedColl ? "Customize " + scopedColl.name
                                          : shelfPage ? "Customize Go-to games" : "Customize games & apps"
    // A panel's place: its section, row and column (two columns), and its
    // row counted down the whole page, for Up / Down.
    function managePos(i) {
        var sec = manageRows[i].sec, li = 0, rowBase = 0;
        for (var k = 0; k < i; k++) if (manageRows[k].sec === sec) li++;
        for (var s2 = 0; s2 < manageSecs.length && manageSecs[s2] !== sec; s2++) {
            var n = 0; for (k = 0; k < manageRows.length; k++) if (manageRows[k].sec === manageSecs[s2]) n++;
            rowBase += Math.ceil(n / 2);
        }
        return { sec: sec, li: li, col: li % 2, row: rowBase + Math.floor(li / 2) };
    }
    function manageAt(row, col) {
        for (var i = 0; i < manageRows.length; i++) { var p = managePos(i); if (p.row === row && p.col === col) return i; }
        return -1;
    }
    function manageMove(dr, dc) {
        var p = managePos(manageRow), t;
        if (dc !== 0) { t = manageAt(p.row, p.col + dc); if (t < 0) return false; manageRow = t; return true; }
        t = manageAt(p.row + dr, p.col); if (t < 0) t = manageAt(p.row + dr, 0);
        if (t < 0) return false;
        manageRow = t; return true;
    }
    property bool manageOpen: false          // a panel's own page is showing
    function openManagePanel() {
        var r = manageRows[manageRow];
        if (r.key === "custom") { returnZone = "grid"; openViewPanel(); return; }
        if (r.key === "settings") { settingsScreen(); return; }          // (build 459; it plays the accept)
        playAccept(); manageIndex = 0; manageOpen = true; buildManageList();
        if (manageList.length > 0) zone = "mlist";
    }
    function closeManagePanel() { playBack(); manageOpen = false; focusChrome("mrows"); }
    function manageMatch(key, g) {
        if (key === "hidden") return appLib.isLibraryHidden(drawerKeyOf(g)) && !manageIsApp(g);   // (build 450) apps are under Hidden apps
        if (key === "noart")  { var a = g.assets; return !a.boxFront && !(a.screenshotList && a.screenshotList.length) && !a.banner; }
        if (key === "ra")     { var h = cheevosData.matchHow(g); return h === "manual" || h === "none-manual"; }
        return false;
    }
    // One pass for every count; the lists are built when a row is picked.
    // (Build 450) Hidden games lists games (ROMs and Android games); Hidden
    // apps lists every other Android entry hidden anywhere, so nothing is on
    // both. An Android game is one in the Android games collection or one
    // the Apps page files under Games; hidden from Apps alone it isn't in
    // Hidden games, so Hidden apps lists it.
    property var manageGamePkgs: ({})
    function manageGamePkg(pkg) { return manageGamePkgs[pkg] === true || appLib.categoryMap[pkg] === "game"; }
    function manageIsApp(g) {
        var k = drawerKeyOf(g), c = appLib.categoryMap[k];
        return c !== undefined && !manageGamePkg(k) && !isPcGameEntry(g);
    }
    function manageAppHidden(pkg) {
        var d = appLib.isHidden(pkg), l = appLib.isLibraryHidden(pkg);
        return manageGamePkg(pkg) ? (d && !l) : (d || l);
    }
    function buildManage() {
        var gp = {};
        for (var gc = 0; gc < api.collections.count; gc++) {
            var gcol = api.collections.get(gc);
            if ((gcol.shortName || "").toLowerCase() !== "androidgames" || !gcol.games) continue;
            for (var gi = 0; gi < gcol.games.count; gi++) { var gk = appLib.packageOf(gcol.games.get(gi)); if (gk !== "") gp[gk] = true; }
        }
        manageGamePkgs = gp;
        var c = { hidden: 0, hiddenapps: 0, noart: 0, ra: 0, layouts: 0, groups: ownGroupNames().length };
        var ai = appLib.appIndex;
        for (var a = 0; a < ai.length; a++) if (manageAppHidden(ai[a].pkg)) c.hiddenapps++;
        for (var i = 0; i < api.allGames.count; i++) {
            var g = api.allGames.get(i); if (!g) continue;
            if (manageMatch("hidden", g)) c.hidden++;
            if (manageMatch("noart", g))  c.noart++;
            if (manageMatch("ra", g))     c.ra++;
        }
        for (var k = 0; k < api.collections.count; k++) {
            var sn = api.collections.get(k).shortName || "";
            if (sn && settingsStore.get(sn + " - Use theme settings", "Yes") === "No") c.layouts++;
        }
        manageCounts = c;
        buildManageList();
    }
    function layoutName(t) { return t === "Tall" ? "Poster" : t === "3D Box" ? "Box Art" : t; }
    function buildManageList() {
        var key = manageRows[manageRow].key, out = [], i;
        if (key === "layouts") {
            // (Build 488) All games is the Default now: only systems.
            for (i = 0; i < api.collections.count; i++) {
                var col = api.collections.get(i), sn = col.shortName || "";
                if (sn && settingsStore.get(sn + " - Use theme settings", "Yes") === "No")
                    out.push({ text: col.name, sub: layoutName(settingsStore.get(sn + " - Tile shape", "")) + " · " + settingsStore.get(sn + " - Tile size", "Medium"), sn: sn });
            }
        } else if (key === "groups") {
            var own = ownGroupNames();
            for (i = 0; i < own.length; i++) out.push({ text: own[i], sub: (ownGroups[own[i]] || []).length + ((ownGroups[own[i]] || []).length === 1 ? " game" : " games"), group: own[i] });
        } else if (key === "hiddenapps") {
            var idx = appLib.appIndex;
            for (i = 0; i < idx.length; i++)
                if (manageAppHidden(idx[i].pkg)) {
                    var hd = appLib.isHidden(idx[i].pkg), hl = appLib.isLibraryHidden(idx[i].pkg);
                    out.push({ text: idx[i].title, pkg: idx[i].pkg,
                               sub: hd && hl ? "Hidden from Apps and the library" : hd ? "Hidden from Apps" : "Hidden from the library" });
                }
        } else {
            for (i = 0; i < api.allGames.count && out.length < 400; i++) {
                var g = api.allGames.get(i);
                if (g && manageMatch(key, g)) out.push({ text: g.title, sub: g.collections.count > 0 ? g.collections.get(0).name : "", g: g });
            }
        }
        manageList = out;
        if (manageIndex >= out.length) manageIndex = Math.max(0, out.length - 1);
    }
    onManageRowChanged: if (managePage) { manageIndex = 0; if (manageOpen) buildManageList(); refreshHelpbar(); }
    function manageAccept() {
        var key = manageRows[manageRow].key, it = manageList[manageIndex]; if (!it) return;
        if (key === "hidden")  { playAccept(); appLib.setHideMode(drawerKeyOf(it.g), "none"); Qt.callLater(buildManage); return; }
        if (key === "hiddenapps") { playAccept(); appLib.setHideMode(it.pkg, "none"); Qt.callLater(buildManage); return; }
        if (key === "layouts") { playAccept(); settingsStore.set(it.sn + " - Use theme settings", "Yes"); listEpoch++; settingsEpoch++; Qt.callLater(buildManage); return; }
        if (key === "groups")  { renameFrom = it.group; openNameEntry(null); return; }
        if (it.g) gameDetails(it.g);      // (it plays the accept)
    }
    function manageSecondary() {
        var key = manageRows[manageRow].key, it = manageList[manageIndex]; if (!it) return;
        if (key === "groups") {
            playToggle();
            deleteOwnGroup(it.group);           // (build 347: out of the group order and off Home too)
            reloadOwnGroups(); Qt.callLater(buildManage);
        }
    }
    property string renameFrom: ""

    // ── Apps ─────────────────────────────────────────────────────────────
    // Your Android apps, as the App Drawer classifies them (its rules and
    // your reclassifications, through appLib), under one tab per category.
    readonly property var appNames: ({ all: "All apps", emulator: "Emulators", game: "Games", app: "Apps", launcher: "Launchers", tool: "Tools", system: "System", other: "Other" })
    property var appTabs: ["all"]
    property string appTab: "all"
    property var appCat: ({})            // game id -> category
    property var appRows: ({})           // tab -> { api.allGames row: true }
    property var appCounts: ({})
    property bool appsBuilt: false
    property int appEpoch: 0
    // Built once, a moment after the page opens (never from inside a binding).
    Timer { interval: 250; running: root.visible && !root.appsBuilt; onTriggered: root.buildApps() }
    // The drawer's categories or hidden lists changed (here or in the drawer).
    Connections {
        target: appLib
        onCategoryMapChanged: { root.appsBuilt = false; root.appEpoch++; if (root.appsPage) root.buildApps(); }
        onLibraryHiddenPkgsChanged: { root.hiddenEpoch++; rebuildHomeHide(); root.buildApps(); }
        onHiddenPkgsChanged: root.buildApps()
    }
    // (Manage's own counts and lists are rebuilt by the action that changed
    // them, manageAccept, and whenever the page opens.)
    function buildApps() {
        appsBuilt = true; appEpoch++;
        var cat = {}, list = [];
        var known = ["emulator", "game", "app", "launcher", "tool", "system"];
        var idx = appLib.appIndex, cm = appLib.categoryMap;
        for (var i = 0; i < idx.length; i++) {
            var e = idx[i];
            if (cm[e.pkg] === "power") continue;   // PC power entries live behind the drawer's Power tile
            var c0 = cm[e.pkg] || "app";
            var c = known.indexOf(c0) >= 0 ? c0 : "other";   // anything the drawer can't place goes to Other
            var id = shelfId(e.g);
            cat[id] = c;
            // (Build 451) Hidden from Apps (the old drawer hide, isHidden): off
            // this page. Hidden from the library alone: still on it. Neither
            // touches pins or groups. (cat keeps it, so it's still an app.)
            var lh = appLib.isLibraryHidden(e.pkg);
            if (!appLib.isHidden(e.pkg)) list.push({ id: id, c: c, lib: lh });
        }
        appCat = cat; appList = list;
        // The page's rows need the id index; it's built in slices after
        // startup, so wait for it unless the page is showing now.
        if (idRowsReady || appsPage) buildAppRows(); else appRowsStale = true;
    }
    property var appList: []
    property bool appsNeedAll: false     // an app is hidden from the library only: the page reads past that hide
    property bool appRowsStale: false
    readonly property bool idReady: idRowsReady
    onIdReadyChanged: if (idReady && appRowsStale) buildAppRows()
    function buildAppRows() {
        var order = ["all", "emulator", "game", "app", "launcher", "tool", "system", "other"];
        var ids = idRows(), rows = { all: {} }, counts = { all: 0 }, needAll = false;
        for (var i = 0; i < appList.length; i++) {
            var r = ids[appList[i].id], c = appList[i].c;
            if (r === undefined) continue;
            if (appList[i].lib) needAll = true;
            counts.all++; counts[c] = (counts[c] || 0) + 1;
            rows.all[r] = true; (rows[c] = rows[c] || {})[r] = true;
        }
        appRows = rows; appCounts = counts; appsNeedAll = needAll; appRowsStale = false; appEpoch++;
        // Android keeps System and Other even when empty (the drawer's own tabs).
        var tabs = [];
        for (var k = 0; k < order.length; k++)
            if (counts[order[k]] > 0 || order[k] === "all" || (!onDesktop && (order[k] === "system" || order[k] === "other"))) tabs.push(order[k]);
        appTabs = tabs;
        if (tabs.indexOf(appTab) < 0) appTab = "all";
    }
    function appPasses(g) {
        var c = appCat[shelfId(g)];
        if (c === undefined) return false;
        return appTab === "all" || c === appTab;
    }

    // ── Groups ───────────────────────────────────────────────────────────
    // Automatic groups from your metadata (Favorites, Multiplayer, Never
    // played, the decades) and your own, kept by the theme in one memory key,
    // "Groups" { name: [game id, ...] }. Each tile is a 2×2 of its games.
    property var ownGroups: api.memory.has("Groups") ? api.memory.get("Groups") : ({})
    property int groupsEpoch: 0
    property string groupKey: ""                 // the open group ("" = the grid)
    property int groupsBuiltAt: -1
    property bool groupsFresh: false             // false again after a game is played
    property string groupName: ""
    function saveGroups(m) { ownGroups = m; groupsEpoch++; api.memory.set("Groups", m); }
    // ── Go-to games and Pins ─────────────────────────────────────────────
    // Two lists you fill yourself, 20 games at most each, kept as game ids
    // (shelfId, in the order added) in memory: "GoTo" is the Games page
    // (and a group), "Pins" a group for now (Home's pins later).
    readonly property int listCap: goToCap               // (build 392: 40, was 20)
    readonly property var listInfo: ({ goto: { mem: "GoTo", name: "Go-to games" }, pins: { mem: "HomePins", name: "Pins" } })
    function loadList(mem) {
        var v = api.memory.has(mem) ? api.memory.get(mem) : null, out = [];
        if (v && v.length !== undefined) for (var i = 0; i < v.length && out.length < listCap; i++) if (typeof v[i] === "string") out.push(v[i]);
        return out;
    }
    property var userLists: ({ goto: loadList("GoTo"), pins: homePinGames() })
    property int listsEpoch: 0
    function listIds(k) { var e = listsEpoch, he = homeEpoch; return k === "pins" ? homePinGames() : (userLists[k] || []); }
    function inList(k, g) { var id = shelfId(g); return !!id && listIds(k).indexOf(id) >= 0; }
    // In or out; a full list says so and stays as it is.
    function toggleList(k, g) {
        var id = shelfId(g); if (!id || !listInfo[k]) return false;
        // Pins are Home's pins (theme.qml): four, games or systems.
        if (k === "pins") {
            var pr = toggleHomePin(id);
            if (pr === "full") { showToast("Home has " + homePinCap + " pins already"); return false; }
            listsEpoch++; return true;
        }
        var l = (userLists[k] || []).slice(), i = l.indexOf(id);
        if (i >= 0) l.splice(i, 1);
        else {
            if (l.length >= listCap) { showToast(listInfo[k].name + " is full (" + listCap + ")"); return false; }
            l.push(id);
        }
        var m = {}; for (var x in userLists) m[x] = userLists[x];
        m[k] = l;
        userLists = m; listsEpoch++;
        api.memory.set(listInfo[k].mem, l);
        return true;
    }
    // The list's api.allGames rows (id index: no pass over the library).
    function listRowArray(k) {
        var ids = idRows(), l = listIds(k), out = [];
        for (var i = 0; i < l.length; i++) if (ids[l[i]] !== undefined) out.push(ids[l[i]]);
        return out;
    }
    function listRows(k, epoch) {
        var a = listRowArray(k), out = {};
        for (var i = 0; i < a.length; i++) out[a[i]] = true;
        return out;
    }
    function ownGroupNames() { var a = []; for (var k in ownGroups) a.push(k); a.sort(); return a; }
    function inOwnGroup(name, g) { var l = ownGroups[name]; return !!l && l.indexOf(shelfId(g)) >= 0; }
    // -> false when the group was full (build 376: 40, groupItemCap; it says so).
    function toggleOwnGroup(name, g) {
        var id = shelfId(g); if (!id) return false;
        // The Favorites group is the favorite flag too (build 495, theme.qml).
        if (isFavGroupName(name)) {
            var fr = toggleGroupKey("own:" + name, g);
            if (fr === "full") { showToast(groupFullText); return false; }
            reloadOwnGroups();
            return true;
        }
        var m = {}; for (var k in ownGroups) m[k] = ownGroups[k].slice();
        if (!m[name]) m[name] = [];
        var i = m[name].indexOf(id);
        if (i >= 0) m[name].splice(i, 1);
        else {
            if (m[name].length >= groupItemCap) { showToast(groupFullText); return false; }
            m[name].push(id);
        }
        saveGroups(m);
        return true;
    }
    // (Build 347: the saving is theme.qml addOwnGroup, which the Guide's
    // Create a new group uses too.)
    function newOwnGroup(name, g) {
        if (!addOwnGroup(name, g)) return;
        reloadOwnGroups();
    }
    // Your groups from memory again: the Guide (and theme.qml's rename and
    // delete) change them behind this page's copy.
    function reloadOwnGroups() { ownGroups = api.memory.has("Groups") ? api.memory.get("Groups") : ({}); groupsEpoch++; }
    function decadeOf(g) { var y = g.releaseYear; return y > 0 ? Math.floor(y / 10) * 10 : 0; }
    function groupHas(key, g) {
        if (!g) return false;
        if (key === "fav")   return !!g.favorite;
        if (key === "multi") return maxPlayers(g) >= 2;
        if (key === "never") return !(g.playCount > 0);
        if (key.indexOf("decade:") === 0) return decadeOf(g) === parseInt(key.substring(7));
        if (key.indexOf("own:") === 0) return inOwnGroup(key.substring(4), g);
        if (key.indexOf("list:") === 0) return inList(key.substring(5), g);
        return false;
    }
    // The groups you fill yourself.
    function groupEditable(key) { return key === "fav" || key.indexOf("own:") === 0 || key.indexOf("list:") === 0; }
    // -> false when nothing changed (a full list or group, which says so).
    function toggleGroup(key, g) {
        if (!g) return false;
        if (key === "fav") { toggleGameFavorite(g); reloadOwnGroups(); return true; }
        if (key.indexOf("list:") === 0) return toggleList(key.substring(5), g);
        if (key.indexOf("own:") === 0) return toggleOwnGroup(key.substring(4), g);
        return false;
    }
    // The Groups page, as on the console: a row per group, its first ten
    // games, "See all" past ten, then "+" to add more.
    // Build 347: the rows are theme.qml's group list (groupListKeys), the
    // one the Guide's My games & apps shows: Favorites, Go-to games, Pins
    // and your own groups, in the saved order. The automatic ones aren't
    // rows here. (Build 477: the shelf's three groups are gone.)
    property var groupSecs: []
    property int groupsBuiltLists: -1
    readonly property int groupMax: groupItemCap           // (build 392: every game shows, wrapping; was ten)
    // Favorites, in C++ (a role filter): no pass over the library.
    SortFilterProxyModel {
    id: favGames
        sourceModel: api.allGames
        filters: ValueFilter { roleName: "favorite"; value: true }
        sorters: RoleSorter { roleName: "sortBy" }
    }
    function buildGroups() {
        var out = [], pageGroups = groupListKeys();
        reloadOwnGroups();
        var idx = null;
        for (var p = 0; p < pageGroups.length; p++) {
            var key = pageGroups[p];
            if (key === "fav") {
                var rows = [], n = favGames.count;
                for (var i = 0; i < Math.min(n, groupMax); i++) rows.push(favGames.mapToSource(i));
                out.push({ key: "fav", name: "Favorites", count: n, rows: rows, canAdd: true, more: n > groupMax });
            } else if (key.indexOf("list:") === 0) {
                var lk = key.substring(5), la = listRowArray(lk);
                out.push({ key: key, name: listInfo[lk].name, count: la.length, rows: la.slice(0, groupMax),
                           canAdd: la.length < (lk === "pins" ? homePinCap : listCap), more: la.length > groupMax });
            } else if (key.indexOf("own:") === 0) {
                var on = key.substring(4), oids = ownGroups[on] || [], oa = [];
                if (!idx) idx = idRows();
                for (var oi = 0; oi < oids.length; oi++) if (idx[oids[oi]] !== undefined) oa.push(idx[oids[oi]]);
                out.push({ key: key, name: on, count: oa.length, rows: oa.slice(0, groupMax), canAdd: oids.length < groupItemCap, more: oa.length > groupMax });
            }
        }
        groupsBuiltAt = groupsEpoch; groupsBuiltLists = listsEpoch; groupsFresh = true;
        groupSecs = out;
        groupCount = out.length;
        if (groupGrid.currentIndex < 0 || groupGrid.currentIndex > out.length) groupGrid.currentIndex = 0;
        if (out.length === 0) { groupGrid.onHeader = false; groupGrid.col = 0; }
        groupGrid.clampCol();
    }
    property int groupCount: 0
    // The group list changed elsewhere (the Guide over this page, or a
    // rename / delete / new order): the rows follow (build 347).
    readonly property int groupListWatch: groupListEpoch
    onGroupListWatchChanged: if (groupsGrid) Qt.callLater(buildGroups)
    // The rail's Groups count: the whole list (build 347).
    readonly property int groupCountAll: { var ge = groupsEpoch, le = groupListEpoch; return groupListKeys().length; }
    // Group tiles: fanart, else box art, else a screenshot (the logo goes on top).
    function tileArtOf(g) {
        var a = g.assets;
        return a.background || a.boxFront || (a.screenshotList && a.screenshotList.length ? a.screenshotList[0] : "") || a.banner || "";
    }
    function openGroup(i) {
        var e = groupSecs[i]; if (!e) return;
        if (e.key === "__new") { openNameEntry(null); return; }
        playAccept();
        pageHold = true;
        groupKey = e.key; groupName = e.name;
        pageHold = false;
        gamesView.currentIndex = 0;
        Qt.callLater(settleEmpty);
    }
    function closeGroup() {
        if (genreFromHome) { leaveGenrePage(); previousScreen(); return; }
        playBack(); groupKey = ""; buildGroups(); focusGames();
    }
    // A genre's page, opened from Home: B goes back there, and your sort
    // comes back (the page sorts by rating).
    property bool genreFromHome: false
    property var genreSort: null
    function leaveGenrePage() {
        genreFromHome = false;
        if (genreSort) { sortField = genreSort.f; sortDir = genreSort.d; genreSort = null; }
    }
    // A genre's top 25: rating, then play time, then title.
    property var genreRowsCache: ({})
    function genreRows(name) {
        if (genreRowsCache.name === name) return genreRowsCache.rows;
        var n = api.allGames.count, list = [];
        for (var i = 0; i < n; i++) {
            var g = api.allGames.get(i);
            if (g && g.genre && gameHasGenre(g, name) && !isAppEntry(g)) list.push({ row: i, r: g.rating || 0, p: g.playTime || 0, t: (g.sortBy || g.title || "").toLowerCase() });
        }
        list.sort(function(a, b) { return (b.r - a.r) || (b.p - a.p) || (a.t < b.t ? -1 : a.t > b.t ? 1 : 0); });
        var out = {};
        for (var k = 0; k < list.length && k < 25; k++) out[list[k].row] = true;
        genreRowsCache = { name: name, rows: out };
        return out;
    }
    // ── "Add to <group>" (build 392, refs 12-15) ─────────────────────────
    // A on a group's plus tile: Global/GroupAddPage.qml over the page. B or
    // Cancel comes back onto the plus tile; Add comes back onto it ("Add
    // more"; the group's last game if it just filled) and says what went in.
    readonly property bool groupAddOpen: groupAddLoader.active
    property int groupAddFrom: -1
    function openGroupAdd(key, name) {
        playAccept();
        groupAddFrom = groupGrid.currentIndex;
        groupAddLoader.setSource("../Global/GroupAddPage.qml", { groupKey: key, groupName: name });
        groupAddLoader.active = true;
        currentHelpbarModel = null;
    }
    // (Build 408) Go-to games' Add page: the groups' page, for Go-to games
    // (its own 40), from the Games page's "+" cell ("cell": back onto the
    // cell, or the last game once the list is full) and from More options ›
    // Add to Go-to games ("sheet": that game ticked; back onto its tile).
    property string groupAddBack: ""
    function openGotoAdd(preRow, from) {
        playAccept();
        groupAddBack = from; groupAddFrom = -1;
        groupAddLoader.setSource("../Global/GroupAddPage.qml", { groupKey: "list:goto", groupName: listInfo.goto.name,
                                                                 preRows: preRow >= 0 ? [preRow] : [] });
        groupAddLoader.active = true;
        currentHelpbarModel = null;
    }
    function closeGroupAdd() {
        groupAddLoader.active = false;
        // The page saves Go-to games through theme.qml: read the list again
        // when it changed (the Games page and its "+" follow it).
        var gl = loadList("GoTo");
        if (JSON.stringify(gl) !== JSON.stringify(userLists.goto || [])) {
            var m = {}; for (var x in userLists) m[x] = userLists[x];
            m.goto = gl; userLists = m; listsEpoch++;
        }
        var back = groupAddBack; groupAddBack = "";
        if (back !== "") {
            Qt.callLater(function() {
                if (back === "cell") {
                    gamesView.currentIndex = Math.max(0, displayModel.count - (gamegrid.extraCells > 0 ? 0 : 1));
                    gamegrid.positionAtCurrent();
                }
                syncCurrentGame();
                focusGames();
            });
            return;
        }
        buildGroups();
        var f = groupAddFrom; groupAddFrom = -1;
        Qt.callLater(function() {
            groupGrid.onHeader = false;
            if (f >= 0) groupGrid.currentIndex = Math.min(f, groupGrid.count - 1);
            var a = groupGrid.slots(groupGrid.currentIndex), k = a.length - 1;
            for (var i = 0; i < a.length; i++) if (a[i].t === "add") { k = i; break; }
            groupGrid.col = Math.max(0, k);
            groupGrid.syncGame();
            focusGames();
            groupGrid.seeSoon();
        });
    }
    Loader {
    id: groupAddLoader
        anchors.fill: parent
        z: 60
        active: false
        onLoaded: {
            item.closed.connect(root.closeGroupAdd);
            item.added.connect(function(n, title) {
                if (n > 1) root.showToast("Multiple items added to " + item.groupName);
                else if (n === 1) root.showToast(title + " added to " + item.groupName);
            });
        }
    }
    // "+" on a group: the whole library, A ticks a game in or out, B is done.
    property string pickGroup: ""
    property string pickName: ""
    property var pickFrom: null      // where the "+" was, to come back to it
    function startPick(key, name) {
        if (!groupEditable(key)) return;
        playAccept();
        pickFrom = shelfPage ? { games: true } : { i: groupGrid.currentIndex, c: groupGrid.col };
        pageHold = true;
        pickGroup = key; pickName = name;
        pageHold = false;
        gamesView.currentIndex = 0;
        Qt.callLater(focusGames);
    }
    function endPick() {
        playBack();
        pickGroup = ""; pickName = "";
        // From the Games page's "+": back on the "+" (or the last game, if
        // the list just filled up and the "+" went).
        if (pickFrom && pickFrom.games) {
            pickFrom = null;
            Qt.callLater(function() {
                gamesView.currentIndex = Math.max(0, displayModel.count - (gamegrid.extraCells > 0 ? 0 : 1));
                gamegrid.positionAtCurrent();
                syncCurrentGame();
                focusGames();
            });
            return;
        }
        buildGroups();
        if (pickFrom) {
            var f = pickFrom; pickFrom = null;
            Qt.callLater(function() {
                groupGrid.onHeader = false;
                groupGrid.currentIndex = Math.min(f.i, groupGrid.count - 1);
                // Back on the group's "+" (it moved right by what you added).
                var a = groupGrid.slots(groupGrid.currentIndex);
                for (var k = 0; k < a.length; k++) if (a[k].t === "add") { groupGrid.col = k; break; }
                groupGrid.positionViewAtIndex(groupGrid.currentIndex, ListView.Contain);
                groupGrid.syncGame();
            });
        }
        Qt.callLater(focusGames);
    }
    // Naming a new group: the on-screen keyboard; the game (if any) goes in.
    // (Build 373) A new group starts as "Group N" (the lowest N free),
    // selected, so typing replaces it; at most 40 characters, counted under
    // it (the console's Create new group; the Guide's Create does the same).
    property bool naming: false
    property string nameDraft: ""
    property var nameFor: null
    property bool nameSel: false
    readonly property int nameMax: 40
    function openNameEntry(g) {
        playAccept(); nameFor = g;
        nameDraft = renameFrom !== "" ? renameFrom : nextGroupName();
        nameSel = true;
        naming = true;
    }
    function nameEdited(t) {
        if (nameSel) {
            nameSel = false;
            if (t.length <= nameDraft.length) { nameDraft = ""; return; }
            t = t.substring(nameDraft.length);
        }
        if (t.length > nameMax) return;
        nameDraft = t;
    }
    // DELETE ALL GROUPS asks first, in Delete group's confirmation.
    function openDeleteAll() {
        playAccept();
        removeGame = null; removeGroupName = ""; removeAllGroups = true;
        removePick = removeOpts.length - 1;
        removeOpen = true;
        currentHelpbarModel = null;
        removeDlg.forceActiveFocus();
    }
    // CREATE A GROUP (Groups page): the same box, an empty group.
    function openCreateGroup() { renameFrom = ""; openNameEntry(null); }
    // DELETE ALL GROUPS: every group (theme.qml deleteOwnGroup each: their
    // games stay), then the empty state.
    function deleteAllGroups() {
        playToggle();
        deleteAllOwnGroups();
        reloadOwnGroups();
        groupGrid.currentIndex = 0; groupGrid.col = 0; groupGrid.onHeader = false;
        buildGroups();
        groupGrid.syncGame();
        showToast("All groups deleted");
    }
    function finishName(ok) {
        naming = false;
        var nm = nameDraft.trim();
        // Rename (build 347): theme.qml renameOwnGroup keeps the games and the
        // group's place (and its Home row); an empty or used name is refused.
        if (ok && nm !== "" && renameFrom !== "" && nm !== renameFrom) {
            if (renameOwnGroup(renameFrom, nm)) reloadOwnGroups();
            else { naming = true; playBack(); showToast(groupNameProblem(nm, renameFrom) === "taken" ? "A group is already called " + nm : "Type a name"); return; }
        } else if (ok && nm !== "" && renameFrom === "") newOwnGroup(nm, nameFor);
        renameFrom = "";
        if (managePage) { buildManage(); focusChrome("mlist"); }
        else if (groupsPage && pickGroup === "") { shelfOpen = false; buildGroups(); focusGames(); } else { shelfOpen = false; focusGames(); }
    }
    onShelfEmptyChanged: if (focus && !panelUp && zone === "grid" && shelfEmpty) settleEmpty()

    // ── The shelf sheet (Start on a tile): put the game on a list ────────
    property bool shelfOpen: false
    property int shelfPick: 0
    // Only the categories the drawer has a tab for on this platform, so a
    // move never strands an app under All.
    readonly property var appCategories: onDesktop
        ? [{ v: "game", text: "Game" }, { v: "emulator", text: "Emulator" }, { v: "launcher", text: "Launcher" },
           { v: "app", text: "App" }, { v: "tool", text: "Tool" }]
        : [{ v: "game", text: "Game" }, { v: "emulator", text: "Emulator" }, { v: "system", text: "System" },
           { v: "other", text: "Other" }]
    // PC games added to the drawer stay games here: groups, not the app sheet.
    function appKeyOf(g) { return appLib.packageOf(g) || drawerKeyOf(g); }
    function isPcGameEntry(g) { return onDesktop && !!g && g.collections && g.collections.count > 0 && isPcGamesCollection(g.collections.get(0)); }
    readonly property bool sheetIsApp: currentGame ? (appCatOf(currentGame) !== undefined && !isPcGameEntry(currentGame)) : false
    // Xbox's More options: the game's name, then Game card, Add to a group,
    // Add to Home, Remove, and (under a rule) Customize games &
    // apps. "Add to a group" and an app's Category open a page of their own
    // in the same pop-up (sheetPage); B steps back out of it.
    property string sheetPage: ""          // "" (main) | "groups" | "category" | "gmove"
    // Build 347: Menu on a group's header line opens the sheet for the
    // GROUP (sheetGroup, its key): Rename and Delete group (your own groups
    // only) and Move groups, a page of the group names where A picks one up,
    // Up / Down move it, A drops it (theme.qml saveGroupOrder: the order the
    // Guide shows too) and B puts it back.
    property string sheetGroup: ""
    property string sheetGroupName: ""
    property var gMoveList: []
    property bool gMovePicked: false
    property int gMoveFrom: 0
    function ownGroupKeyHere() {
        if (!groupsPage) return "";
        if (groupKey.indexOf("own:") === 0) return groupKey;
        if (groupsGrid && !groupGrid.onHeader) { var e = groupSecs[groupGrid.currentIndex]; if (e && e.key.indexOf("own:") === 0) return e.key; }
        return "";
    }
    function openGroupSheet(key, name) {
        playAccept();
        sheetGroup = key; sheetGroupName = name;
        sheetPage = "";
        shelfPick = 0;
        shelfOpen = true;
        shelfSheet.forceActiveFocus();
    }
    function gMoveStep(step) {
        var ni = shelfPick + step;
        if (ni < 0 || ni >= gMoveList.length) return false;
        if (gMovePicked) { var l = gMoveList.slice(), it = l[shelfPick]; l.splice(shelfPick, 1); l.splice(ni, 0, it); gMoveList = l; }
        shelfPick = ni;
        return true;
    }
    readonly property string fluentDir: "../assets/images/fluent/"
    readonly property var shelfSheetItems: {
        var ge = groupsEpoch, ae = appEpoch, he = hiddenEpoch, le = listsEpoch, sp = sheetPage;
        var a = [], i;
        if (sheetGroup !== "") {                 // a group's sheet (build 347)
            if (sp === "gmove") {
                var ml = gMoveList;
                for (i = 0; i < ml.length; i++)
                    a.push({ mv: ml[i], text: homeGroupName(ml[i]),
                             icon: gMovePicked && i === shelfPick ? fluentDir + "arrow_sort_up.svg" : "" });
                return a;
            }
            var own = sheetGroup.indexOf("own:") === 0;
            if (own) a.push({ act: "grename", text: "Rename", icon: fluentDir + "pencil.svg" });
            a.push({ act: "gmove", text: "Move groups", icon: fluentDir + "arrow_sort_down.svg", sub: true });
            if (own) a.push({ act: "gdelete", text: "Delete group", icon: fluentDir + "dismiss.svg" });
            return a;
        }
        if (!currentGame) return a;
        if (sp === "groups") {
            // (Build 373: Pins is no longer a group; it became a group of
            // yours, listed below with the rest. Go-to games stays: it is
            // the Games page.)
            a.push({ group: "list:goto", text: listInfo.goto.name, icon: "../assets/images/icon_games.svg" });
            var own = ownGroupNames();
            for (i = 0; i < own.length; i++) a.push({ group: "own:" + own[i], text: own[i], icon: fluentDir + "groups.svg" });
            a.push({ group: "__new", text: "New group\u2026", icon: fluentDir + "add.svg" });
            return a;
        }
        if (sp === "category") {
            for (i = 0; i < appCategories.length; i++) a.push({ cat: appCategories[i].v, text: appCategories[i].text, icon: fluentDir + "tag.svg" });
            if (appLib.savedCategories[appKeyOf(currentGame)] !== undefined) a.push({ cat: "__auto", text: "Reset to automatic", icon: fluentDir + "arrow_undo.svg" });
            return a;
        }
        // Play game (build 388), a game only (an Android game too; no other
        // app). Its icon is the console's controller-with-play (build 402).
        var pc = appCatOf(currentGame);
        if (pc === undefined || pc === "game") a.push({ act: "play", text: "Play game", icon: "../assets/images/icon_play_game.svg" });
        a.push({ act: "card",   text: "Game card",      icon: "../assets/images/icon_games.svg" });
        a.push({ act: "goto", text: inList("goto", currentGame) ? "Remove from Go-to games" : "Add to Go-to games",
                 icon: inList("goto", currentGame) ? fluentDir + "subtract_circle.svg" : "../assets/images/icon_games.svg" });
        // Favorites (build 495): toggles, and keeps the Favorites group in step.
        if (typeof currentGame.favorite !== "undefined")
            a.push({ act: "fav", text: currentGame.favorite ? "Remove from favorites" : "Add to favorites", icon: fluentDir + "heart_add.svg" });
        a.push({ act: "groups", text: "Add to a group", icon: fluentDir + "add.svg", sub: true });
        // Inside one of your groups: take the game out of it (build 347).
        var ogk = ownGroupKeyHere();
        if (ogk !== "") a.push({ act: "ungroup", text: "Remove from group", icon: fluentDir + "subtract_circle.svg", group0: ogk });
        var pinned = homePinned(shelfId(currentGame));
        a.push({ act: "home",   text: pinned ? "Unpin from Home" : "Pin to Home", icon: fluentDir + (pinned ? "subtract_circle.svg" : "pin.svg") });
        // Set to Home (build 378): the game's own row on Home, apart from the pins.
        var setOn = homeGameOn(shelfId(currentGame));
        a.push({ act: "sethome", text: setOn ? "Remove from Home" : "Set to Home", icon: fluentDir + (setOn ? "subtract_circle.svg" : "home_add.svg") });
        if (scoped && systemIndex >= 0 && api.collections.get(systemIndex)) {
            var sc = api.collections.get(systemIndex), sp2 = homePinned("sys:" + sc.shortName);
            a.push({ act: "homesys", text: (sp2 ? "Unpin " : "Pin ") + sc.name + (sp2 ? " from Home" : " to Home"), icon: fluentDir + (sp2 ? "subtract_circle.svg" : "pin.svg") });
        }
        if (sheetIsApp) {
            var c = appCatOf(currentGame);
            a.push({ act: "category", text: "Category", icon: fluentDir + "tag.svg", sub: true, value: c !== undefined ? catLabel(c) : "" });
        }
        // Remove is the hide; a hidden one (Filter › Hidden) shows Restore.
        if (appLib.hideMode(drawerKeyOf(currentGame)) !== "none") a.push({ act: "restore", text: "Restore", icon: fluentDir + "arrow_undo.svg" });
        else a.push({ act: "remove", text: "Remove", icon: fluentDir + "dismiss.svg" });
        // Layout options belong to the page (Games, Apps, Play history, Full
        // library each have their own); Groups has none.
        if (!groupsPage) a.push({ act: "custom", text: customizeName, icon: fluentDir + "settings.svg", rule: true });
        return a;
    }
    function catLabel(c) { for (var i = 0; i < appCategories.length; i++) if (appCategories[i].v === c) return appCategories[i].text; return appNames[c] || ""; }
    function sheetOn(it) {
        if (!currentGame || !it) return false;
        if (it.group) return it.group !== "__new" && groupHas(it.group, currentGame);
        if (it.cat) return it.cat !== "__auto" && appCatOf(currentGame) === it.cat;
        return false;
    }
    // A real tile is focused (not the "Add games" cell, not an empty tab):
    // it has More options, so Start is the theme's.
    // On a group's header line (its Add to Home button): Menu opens the
    // group's sheet (build 347).
    function groupHeaderMenu() { return groupsGrid && groupGrid.focus && groupGrid.onHeader && !!groupSecs[groupGrid.currentIndex]; }
    function tileHasSheet() {
        if (!currentGame) return false;
        if (groupGrid.focus) return true;
        return gamegrid.focus && displayModel.count > 0 && !onAddCell();
    }
    function openShelfSheet() {
        // Menu on a group's header line: the group's sheet (build 347).
        if (groupsGrid && groupGrid.onHeader) {
            var ge = groupSecs[groupGrid.currentIndex];
            if (ge) openGroupSheet(ge.key, ge.name);
            return;
        }
        if (!currentGame) return;
        playAccept();
        sheetPage = "";
        shelfPick = 0;
        shelfOpen = true;
        shelfSheet.forceActiveFocus();
    }
    function openSheetPage(pg) {
        playAccept();
        sheetPage = pg;
        shelfPick = 0;
        for (var i = 0; i < shelfSheetItems.length; i++) if (sheetOn(shelfSheetItems[i])) { shelfPick = i; break; }
    }
    // B: out of a page to the main list, else closed.
    function sheetBack() {
        if (sheetPage === "gmove" && gMovePicked) {          // put it back
            var l = gMoveList.slice(), it0 = l[shelfPick]; l.splice(shelfPick, 1); l.splice(gMoveFrom, 0, it0);
            gMoveList = l; shelfPick = gMoveFrom; gMovePicked = false; playBack();
            return;
        }
        if (sheetPage !== "") {
            var from = sheetPage; playBack(); sheetPage = "";
            for (var i = 0; i < shelfSheetItems.length; i++) if (shelfSheetItems[i].act === from) { shelfPick = i; break; }
            return;
        }
        closeShelfSheet();
    }
    function closeShelfSheet() {
        playBack(); shelfOpen = false; sheetPage = "";
        if (sheetGroup !== "") { sheetGroup = ""; gMovePicked = false; if (groupsGrid) buildGroups(); focusGames(); return; }
        if (groupsGrid && (groupsBuiltAt !== groupsEpoch || groupsBuiltLists !== listsEpoch)) buildGroups();
        focusGames();
    }
    function pickShelf(i) {
        var it = shelfSheetItems[i];
        if (it && sheetGroup !== "") {                       // a group's sheet (build 347)
            if (it.mv !== undefined) {
                playToggle();
                if (!gMovePicked) { gMovePicked = true; gMoveFrom = i; return; }
                gMovePicked = false;
                saveGroupOrder(gMoveList);
                return;
            }
            if (it.act === "gmove") { gMoveList = groupListKeys(); gMovePicked = false; openSheetPage("gmove"); shelfPick = 0; return; }
            var gname = sheetGroup.substring(4);
            shelfOpen = false; sheetPage = ""; sheetGroup = "";
            if (it.act === "grename") { renameFrom = gname; openNameEntry(null); return; }
            if (it.act === "gdelete") { openGroupDelete(gname); return; }
            return;
        }
        if (!it || !currentGame) return;
        if (it.group === "__new") { openNameEntry(currentGame); return; }
        if (it.group) { if (toggleGroup(it.group, currentGame)) playToggle(); else playBack(); return; }   // stays open: tick more
        if (it.cat) {
            playToggle();
            if (it.cat === "__auto") appLib.clearCategory(appKeyOf(currentGame));
            else appLib.setCategory(appKeyOf(currentGame), it.cat);
            return;
        }
        if (it.act === "groups" || it.act === "category") { openSheetPage(it.act); return; }
        // Game card: the focus goes back to the tile first (build 313). This
        // page now stays loaded under the card (build 307), so B returns to
        // it as it was; without this, its focus stayed on the closed sheet
        // and no tile had it (before 307 the page was rebuilt on the way back,
        // which hid the gap).
        if (it.act === "card") { var g0 = currentGame; shelfOpen = false; sheetPage = ""; focusGames(); gameDetails(g0); return; }      // (it plays the accept)
        if (it.act === "play") { var gp = currentGame; shelfOpen = false; sheetPage = ""; focusGames(); launchGame(gp); return; }       // (build 388; it plays the accept)
        if (it.act === "home" || it.act === "homesys") {
            var pk = it.act === "home" ? shelfId(currentGame) : ("sys:" + api.collections.get(systemIndex).shortName);
            var pr = toggleHomePin(pk);
            if (pr === "full") { playBack(); showToast("Home has " + homePinCap + " pins already"); return; }
            playToggle(); showToast(pr === "added" ? "Pinned to Home" : "Unpinned from Home");
            shelfOpen = false; sheetPage = ""; focusGames();
            return;
        }
        if (it.act === "sethome") {
            var sg = currentGame;
            shelfOpen = false; sheetPage = ""; focusGames();
            var sr = setHomeGameFrom(sg);                    // the eleventh: the make-room dialog
            if (sr !== "full") { playToggle(); showToast(sr === "added" ? "Set to Home" : "Removed from Home"); }
            return;
        }
        // (Build 408) Adding opens Go-to games' Add page with this game
        // ticked; removing stays at once. A full list says so, as before.
        if (it.act === "goto" && !inList("goto", currentGame) && listIds("goto").length < listCap) {
            var gr = idRows()[shelfId(currentGame)];
            shelfOpen = false; sheetPage = "";
            openGotoAdd(gr !== undefined ? gr : -1, "sheet");
            return;
        }
        if (it.act === "goto") {
            var adding = !inList("goto", currentGame);
            if (toggleList("goto", currentGame)) { playToggle(); showToast(adding ? "Added to Go-to games" : "Removed from Go-to games"); }
            return;
        }
        if (it.act === "fav") {                              // stays open: the row says what changed
            var fv = toggleGameFavorite(currentGame);
            reloadOwnGroups();
            playToggle(); showToast(fv === "added" ? "Added to favorites" : "Removed from favorites");
            return;
        }
        if (it.act === "remove") { shelfOpen = false; openRemove(currentGame); return; }
        if (it.act === "ungroup") {
            var un = it.group0.substring(4);
            if (inOwnGroup(un, currentGame)) toggleOwnGroup(un, currentGame);
            playToggle(); showToast("Removed from " + un);
            shelfOpen = false; sheetPage = "";
            if (groupsGrid) buildGroups();
            focusGames();
            Qt.callLater(syncCurrentGame);
            return;
        }
        if (it.act === "restore") {
            playAccept();
            appLib.setHideMode(drawerKeyOf(currentGame), "none");
            shelfOpen = false; focusGames();
            return;
        }
        if (it.act === "custom") { shelfOpen = false; returnZone = "grid"; openViewPanel(); return; }
    }

    // ── Remove (Xbox's confirmation): the hide ───────────────────────────
    // A game: REMOVE hides it from the library (Filter › Hidden brings it
    // back). An app: from the library, Apps (build 451), or both. CANCEL is
    // where the cursor starts, as on the console.
    property bool removeOpen: false
    property var removeGame: null
    property int removePick: 0
    // Build 347: the same confirmation deletes a group of yours (Delete
    // group): DELETE GROUP / CANCEL; the group goes, its games stay.
    property string removeGroupName: ""
    readonly property bool removeIsApp: !!removeGame && appCatOf(removeGame) !== undefined && !isPcGameEntry(removeGame)
    // (Build 373: DELETE ALL GROUPS asks here too: removeAllGroups.)
    property bool removeAllGroups: false
    // (Build 376: the room dialog: an eleventh group for Home. Build 377:
    // MANAGE GROUPS opens Edit groups on Home.)
    property string roomGroupName: ""
    readonly property var removeOpts: roomGroupName !== "" ? [{ mode: "manage", text: "MANAGE GROUPS" }, { mode: "", text: "CANCEL" }]
        : removeAllGroups ? [{ mode: "allgroups", text: "DELETE ALL GROUPS" }, { mode: "", text: "CANCEL" }]
        : removeGroupName !== "" ? [{ mode: "group", text: "DELETE GROUP" }, { mode: "", text: "CANCEL" }]
        : removeIsApp
        ? [{ mode: "library", text: "REMOVE FROM LIBRARY" }, { mode: "drawer", text: "REMOVE FROM APPS" },
           { mode: "both", text: "REMOVE FROM BOTH" }, { mode: "", text: "CANCEL" }]
        : [{ mode: "library", text: "REMOVE" }, { mode: "", text: "CANCEL" }]
    function openRemove(g) {
        playAccept();
        removeGame = g;
        removePick = removeOpts.length - 1;
        removeOpen = true;
        currentHelpbarModel = null;
        removeDlg.forceActiveFocus();
    }
    function openGroupDelete(name) {
        playAccept();
        removeGame = null;
        removeGroupName = name;
        removePick = removeOpts.length - 1;
        removeOpen = true;
        currentHelpbarModel = null;
        removeDlg.forceActiveFocus();
    }
    function openRoom(name) {
        playAccept();
        removeGame = null; removeGroupName = ""; removeAllGroups = false;
        roomGroupName = name;
        removePick = removeOpts.length - 1;              // CANCEL, as on the console
        removeOpen = true;
        currentHelpbarModel = null;
        removeDlg.forceActiveFocus();
    }
    function closeRemove() { playBack(); removeOpen = false; removeGame = null; removeGroupName = ""; removeAllGroups = false; roomGroupName = ""; focusGames(); }
    function pickRemove(i) {
        var o = removeOpts[i]; if (!o) return;
        if (o.mode === "") { closeRemove(); return; }
        // MANAGE GROUPS (build 377): Edit groups on Home, from the top. The
        // dialog closes first, so it isn't here when the library is next shown.
        if (o.mode === "manage") {
            removeOpen = false; roomGroupName = "";
            focusGames();
            openHomeGroupsEdit("");
            return;
        }
        if (o.mode === "allgroups") {
            removeOpen = false; removeAllGroups = false;
            deleteAllGroups();
            focusGames();
            return;
        }
        if (o.mode === "group") {
            playAccept();
            deleteOwnGroup(removeGroupName);
            reloadOwnGroups();
            removeOpen = false; removeGroupName = "";
            if (groupsGrid) buildGroups();
            focusGames();
            return;
        }
        playAccept();
        appLib.setHideMode(drawerKeyOf(removeGame), o.mode);
        removeOpen = false; removeGame = null;
        if (groupsGrid) buildGroups();
        focusGames();
        Qt.callLater(syncCurrentGame);
        Qt.callLater(settleEmpty);
    }

    // A line of text that rises at the bottom for a moment.
    property string toastText: ""
    function showToast(t) { toastText = t; toastTimer.restart(); }
    Timer { id: toastTimer; interval: 2200; onTriggered: root.toastText = "" }
    // The tile's chip: only while picking games for a group, on the ones in
    // it. (The shelf's status chips went with the shelf: Xbox has none.)
    function shelfLabelOf(g) { var ge = groupsEpoch, le = listsEpoch, k = pickGroup; if (k === "" || !g) return ""; return groupHas(k, g) ? "In " + pickName : ""; }

    // ── Rail, tabs and toolbar focus ─────────────────────────────────────
    // zone: where the cursor is. "grid" is the tiles (gamegrid has focus);
    // the others are drawn by `chrome` below, which takes focus for them.
    property string zone: "grid"            // rail | tabs | tools | grid
    property string returnZone: "grid"      // where a toolbar panel hands back to
    property int toolIndex: 0               // 0 Sort, 1 Discover, 2 Filter, (3 View: removed), 4 Search
    // The rail's entries. Only Full library is built so far; the rest are
    // drawn dimmed and the cursor skips them.
    readonly property var railItems: [
        { name: "Games",        icon: "../assets/images/icon_games.svg", live: true },    // the drawer's controller
        { name: "Apps",         icon: "apps",    live: true },
        { name: "Groups",       icon: "groups",  live: true },
        { name: "Play history", icon: "history", live: true },
        { name: "Full library", icon: "library", live: true },
        // (Build 459) Xbox's briefcase (Fluent's Briefcase), on the rail only;
        // the Game Card's Manage keeps icon_manage.svg. Settings moved to a
        // tile on the Manage page.
        { name: "Manage",       icon: "briefcase", live: true }
    ]
    readonly property int railIndex: shelfPage ? 0 : appsPage ? 1 : groupsPage ? 2 : historyPage ? 3 : managePage ? 5 : 4
    // As on the console, moving onto a rail row shows its page at once; A
    // steps in (build 373: Manage shows at once too).
    function showRail(i) {
        var want = i === 0 ? "games" : i === 1 ? "apps" : i === 2 ? "groups" : i === 3 ? "history" : i === 5 ? "manage" : "library";
        if (want === railPage) return;
        if (genreFromHome) leaveGenrePage();
        if (scoped) applyScope(-1);
        if (pickGroup !== "") { pickGroup = ""; pickName = ""; }
        // Full library's system tab waits while you're elsewhere.
        if (railPage === "library") libTabKeep = systemIndex;
        if (want === "library") setSys(libTabKeep); else setSys(-1);
        // Each page's rows are built once and kept (until a game is played,
        // or what they depend on changes), so stepping down the rail is cheap.
        var leavingHistory = historyPage;
        pageHold = true;
        if (want === "history") { if (!histFresh) countHistory(); else openHistoryTab(); }
        if (want === "groups") { groupKey = ""; buildGroups(); }   // cheap: Favorites' first ten, from a C++ filter
        if (want === "apps" && !appsBuilt) buildApps();
        if (want === "manage") { manageRow = 0; manageOpen = false; buildManage(); }
        // Leaving Play history puts your sort back BEFORE the page changes,
        // while the grid still holds history's few games. Done after, it
        // re-sorted the next page's games once per sorter property it
        // touched: five passes over ~4,400 games landing on Full library
        // (~70 ms of the ~100 ms switch).
        if (leavingHistory && histSort) { sortField = histSort.f; sortDir = histSort.d; histSort = null; }
        // Full library's All games reads libSorted (already A–Z): turned on
        // before the page so the grid's sorter is off when the 4,400 games
        // arrive, and off again after leaving, when only a page's few games
        // are there to sort.
        if (want === "library" && systemIndex < 0) libFast = true;
        railPage = want;
        pageHold = false;
        if (want !== "library") libFast = false;
        // Play history sorts by last played: set after the page, so the sort
        // runs over the page's few games.
        if (want === "history") { histSort = { f: sortField, d: sortDir }; sortField = "lastPlayed"; sortDir = Qt.DescendingOrder; }
        gamesView.currentIndex = 0;
        syncCurrentGame();
    }
    // The tile under the cursor after the model changed under it (a page or
    // tab switch keeps index 0, so nothing re-assigned currentGame).
    function syncCurrentGame() {
        if (groupsGrid) { groupGrid.syncGame(); return; }
        if (displayModel.count <= 0 || onAddCell()) { currentGame = null; return; }
        var i = Math.max(0, Math.min(gamegrid.currentIndex, displayModel.count - 1));
        currentGame = getCurrentGame(i);
    }
    Connections {
        target: displayModel
        onModelReset: Qt.callLater(root.syncCurrentGame)
        onCountChanged: Qt.callLater(root.syncCurrentGame)
    }
    function focusChrome(z) {
        zone = z;
        chrome.forceActiveFocus();
        refreshHelpbar();
    }
    // A on the rail, a tab or a toolbar button.
    function chromeAccept() {
        if (zone === "rail") { if (railCursor === railIndex) { playAccept(); settleEmpty(); } else goRail(railCursor); return; }
        if (zone === "tabs") { playAccept(); settleEmpty(); return; }
        if (zone === "mrows") { if (manageOpen && manageList.length > 0) { playAccept(); zone = "mlist"; } else if (!manageOpen) openManagePanel(); return; }
        if (zone === "mlist") { manageAccept(); return; }
        if (zone === "empty") { goRail(4); return; }
        if (toolIndex === 0) openSort();
        else if (toolIndex === 1) discoverScreen(scopedColl);      // (it plays the accept)
        else if (toolIndex === 2) { returnZone = "tools"; openFilters(); }
        else if (toolIndex === 3) { returnZone = "tools"; openViewPanel(); }
        else openSearch();
    }
    // A tapped rail entry runs that entry, wherever the focus was.
    // (chromeAccept acts on the focused zone: with the focus on the toolbar
    // a rail tap opened Sort.) What it does is A on the rail, as above. An
    // open sort menu closes quietly: the entry plays the tap's one sound.
    function tapRail(i) {
        if (sortOpen) sortOpen = false;
        railCursor = i;
        if (i === railIndex) { playAccept(); settleEmpty(); } else goRail(i);
    }
    function openViewPanel() {
        playAccept(); listRow = 0; listPanelOpen = true; listPanel.forceActiveFocus();
    }

    // ── Sort (the drop-down on the toolbar) ──────────────────────────────
    readonly property var sortOpts: [
        { name: "Sort A\u2013Z",   field: "sortBy",      dir: Qt.AscendingOrder },
        { name: "Sort Z\u2013A",   field: "sortBy",      dir: Qt.DescendingOrder },
        { name: "Last played",     field: "lastPlayed",  dir: Qt.DescendingOrder },
        { name: "Most played",     field: "playCount",   dir: Qt.DescendingOrder },
        { name: "Rating",          field: "rating",      dir: Qt.DescendingOrder },
        { name: "Release date",    field: "releaseYear", dir: Qt.DescendingOrder }
    ]
    readonly property var sortNames: sortOpts.map(function(o) { return o.name; })
    readonly property int sortIndex: {
        for (var i = 0; i < sortOpts.length; i++)
            if (sortOpts[i].field === sortField && sortOpts[i].dir === sortDir) return i;
        return -1;
    }
    property bool sortOpen: false
    property bool sortArmed: true           // false for the turn of the tap that opened the menu
    property int sortPick: 0
    function openSort() {
        playAccept();
        sortPick = Math.max(0, sortIndex);
        sortOpen = true;
        chrome.forceActiveFocus();
    }
    function closeSort() { playBack(); sortOpen = false; }
    function pickSort(i) {
        var o = sortOpts[i];
        playAccept();
        sortField = o.field; sortDir = o.dir;
        sortOpen = false;
        gamesView.currentIndex = 0;
    }

    // ── Search (the button at the toolbar's right end) ───────────────────
    // The field slides out of the button; the on-screen keyboard rises from
    // the bottom and the tiles narrow as you type. It searches titles, the
    // same filter as Filter › Name, so the two always agree.
    property bool searching: false
    function openSearch() {
        if (searching) return;
        playAccept();
        zone = "tools"; toolIndex = 4;
        searching = true;
        refreshHelpbar();
    }
    // done: Accept on the keyboard goes to the results; B goes back to the
    // search button and keeps the search.
    function closeSearch(done) {
        searching = false;
        if (done && displayModel.count > 0) focusGames();
        else focusChrome("tools");
    }
    // Typed text is matched as text, not as a pattern: "(" or "+" in a
    // name used to break the filter.
    function reEscape(t) { return t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"); }

    // All games mixes systems, so each tile carries its system's logo; a
    // system's own tab doesn't need it.
    // Box art carries its own system branding, so no badge there (the box
    // tile has no slot for one).
    function tileSystemLogo(g) {
        if (gridBoxArt || !g) return "";
        if (!onDesktop && appCatOf(g) !== undefined) return (appsPage && appTab !== "all") ? "" : "../assets/images/logospng/android.png";
        if (scoped || !g.collections || g.collections.count < 1) return "";
        return systemLogoSource(g.collections.get(0)) || "";
    }
    // The badge plate for that system (assets/images/sysbadge), if any.
    function tileSystemBadge(g) {
        if (gridBoxArt || !g || tileBadges === "No") return "";   // (build 501) the System badges row
        // An app the drawer knows: its category's badge (emulator, game, app).
        var cat = onDesktop ? undefined : appCatOf(g);
        if (cat !== undefined) {
            if (appsPage && appTab !== "all") return "";
            return "../assets/images/sysbadge/cat_" + (cat === "emulator" ? "emulator" : cat === "game" ? "game" : "app") + ".png";
        }
        if (scoped) return sysKey !== "" ? "../assets/images/sysbadge/" + Utils.processPlatformName(sysKey) + ".png" : "";
        if (!g.collections || g.collections.count < 1) return "";
        var c = g.collections.get(0);
        if (!c || !c.shortName) return "";
        return "../assets/images/sysbadge/" + Utils.processPlatformName(c.shortName) + ".png";
    }
    // The game's system shortName, for the drawn badge (build 333): shown
    // where the badge plate was (not in box-art grids, on a system's own
    // tab, or for apps, which keep their category plate).
    function tileSystemName(g) {
        if (gridBoxArt || !g || tileBadges === "No") return "";   // (build 501) the System badges row
        // An app the drawer knows: games and emulators get drawn badges
        // (build 334); other apps keep their category plate.
        var cat = onDesktop ? undefined : appCatOf(g);
        if (cat !== undefined) {
            if (appsPage && appTab !== "all") return "";
            return cat === "emulator" ? "@emulators" : cat === "game" ? "@androidgames" : "@apps";   // (build 339: apps too)
        }
        if (scoped) return sysKey;                              // (build 501) turned on for this system
        // (build 342: the filter's picked system wins, else the game's own; was get(0))
        var pick = [];
        for (var k = 0; k < systemsPick.length; k++) pick.push(api.collections.get(systemsPick[k]));
        var c = gameSystemCollection(g, pick);
        return c && c.shortName ? String(c.shortName) : "";
    }
    function appCatOf(g) { var e = appEpoch; return appCat[shelfId(g)]; }

    // (Build 488) Tile size picks how many fit across: Small 6, Medium 5,
    // Large 4; Wide tiles two fewer (4 / 3 / 2).
    readonly property int  gridColumns: {
        var n = tileSize === "Small" ? 6 : tileSize === "Large" ? 4 : 5;
        return tileStyle === "Wide" ? n - 2 : n;
    }
    readonly property bool gridBoxArt: tileStyle === "Box Art"
    // Like the Platform grid: when titles are Always, each cell grows so the
    // box-art title beneath the art has somewhere to sit.
    readonly property real gridTitleMargin: tileTitles === "Always" ? vpx(30) : 0
    readonly property real gridCellW: gamegrid.width / gridColumns
    readonly property real gridCellH: {
        var w = gridCellW;
        var h;
        if      (tileStyle === "Tall")    h = w * 1.5;          // Poster, 2:3
        else if (tileStyle === "Square")  h = w;
        // Box Art: Auto is the system's box shape (height / width). A picked
        // ratio is the old Tile ratio, kept as it was (build 490): a typical
        // box (1.4 tall) scaled by it, 0.66 the neutral value.
        else if (gridBoxArt)              h = w * (tileBoxRatio === "Auto" ? SysBadges.boxRatio(sysKey)
                                                                         : 1.4 * ((parseFloat(tileBoxRatio) || 0.66) / 0.66));
        else                              h = w * 9 / 16;       // Wide, 16:9
        return h + gridTitleMargin;
    }

    // ── Data ──────────────────────────────────────────────────────────────
    ListAllGames {
    id: listAllGames
        max: api.allGames.count
        hideRows: hiddenOnly ? noHideTitles : libraryHideRows   // Filter › Hidden shows what's hidden
    }

    // Restores the stored list selection once after a (re)load
    property bool _restoredIndex: false
    function restoreSelection() {
        if (_restoredIndex || displayModel.count <= 0) return;
        _restoredIndex = true;
        var idx = storedAllGamesIndex;
        if (idx < 0) idx = 0;
        if (idx > displayModel.count - 1) idx = displayModel.count - 1;
        gamesView.currentIndex = idx;
        currentGameIndex = idx;
        currentGame = getCurrentGame(idx);
        settleTimer.restart();
    }
    // Returning from Game details rebuilds this screen. The tile was
    // re-selected straight away, but the grid hadn't scrolled to it: it
    // showed the top of the list until the first move, then jumped. This
    // scrolls it into view as soon as the rows exist, before anything is
    // drawn settled, so the page opens already on the tile.
    Timer {
    id: settleTimer
        interval: 16; repeat: true
        onTriggered: {
            if (gamegrid.count <= 0 || gamegrid.height <= 0) return;   // not laid out yet: try next tick
            stop();
            gamegrid.positionAtCurrent(ListView.Contain);
        }
    }

    // ── Sort / filter state ───────────────────────────────────────────────
    // ── Live list-view settings ──────────────────────────────────────────
    // The Y panel writes these keys directly; the theme's settings object
    // only re-reads on reload, so the list reads them here with an epoch.
    property int listEpoch: 0
    function lv(key, fallback) { var e = listEpoch; return settingsStore.get(key, fallback); }

    property string sortField:   "sortBy"        // sortBy|lastPlayed|rating|releaseYear|favorite
    property int    sortDir:     Qt.AscendingOrder
    property bool   filterOpen:  false
    property int    filterRow:   0            // the focused row of the flyout
    property string nameFilter:   ""          // Search
    // ── The filters (Xbox's flyout): Genre, Players, Mine ────────────────
    property var    genreSelected:    []      // ticked genres (none = all)
    property var    genreOptions:     []      // every genre in the library, built once
    property var    systemsPick:      []      // ticked systems, by collection index (All games tab)
    property string playersPick:      ""      // "" | "1" | "2+"
    property string ratingPick:       ""      // "" | "9" | "8" | "7" | "6" | "5" | "none"
    property bool   favsOnly:         false
    property bool   neverPlayedOnly:  false
    property bool   onRaOnly:         false
    property bool   hiddenOnly:       false   // only what you've hidden from the library
    readonly property int filterCount: genreSelected.length + systemsPick.length
                                       + (playersPick !== "" ? 1 : 0) + (ratingPick !== "" ? 1 : 0)
                                       + (favsOnly ? 1 : 0) + (neverPlayedOnly ? 1 : 0) + (onRaOnly ? 1 : 0) + (hiddenOnly ? 1 : 0)
    readonly property bool filtered: filterCount > 0
    readonly property var ratingOptions: [
        { v: "9",    text: "Rated 9 and up" }, { v: "8", text: "Rated 8 and up" }, { v: "7", text: "Rated 7 and up" },
        { v: "6",    text: "Rated 6 and up" }, { v: "5", text: "Rated 5 and up" }, { v: "none", text: "Not rated" }
    ]
    function ratingText(v) { for (var i = 0; i < ratingOptions.length; i++) if (ratingOptions[i].v === v) return ratingOptions[i].text; return ""; }
    // The system this tab shows: switches the proxy's source model.
    property int    systemIndex:       -1     // api.collections index (-1 = All)
    property var    systemOptions:     []     // [{name, index}, ...] built lazily

    // Turn a selected genre into a regex matching it as a whole comma-token
    function genresToPattern(arr) {
        if (!arr || arr.length === 0) return "";
        var parts = [];
        for (var i = 0; i < arr.length; i++)
            parts.push(arr[i].replace(/[.*+?^${}()|[\]\\]/g, "\\$&"));
        return "(^|,\\s*)(" + parts.join("|") + ")(\\s*,|$)";
    }
    // Collect every genre present (comma-split), cached after first build
    function buildGenreOptions() {
        var set = {};
        var n = api.allGames.count;
        for (var i = 0; i < n; i++) {
            var g = api.allGames.get(i);
            if (!g || !g.genre) continue;
            var parts = g.genre.split(",");
            for (var j = 0; j < parts.length; j++) {
                var t = parts[j].trim();
                if (t.length) set[t] = true;
            }
        }
        genreOptions = Object.keys(set).sort(function(a,b){ return a.toLowerCase().localeCompare(b.toLowerCase()); });
    }
    function toggleGenre(g) {
        var arr = genreSelected.slice();
        var idx = arr.indexOf(g);
        if (idx >= 0) arr.splice(idx, 1);
        else           arr.push(g);
        genreSelected = arr;            // reassign so bindings re-evaluate
        gamesView.currentIndex = 0;
    }

    // ── System picker ─────────────────────────────────────────────────
    function buildSystemOptions() {
        var arr = [];
        for (var i = 0; i < api.collections.count; i++) {
            var c = api.collections.get(i);
            var nm = (c.name && c.name.length) ? c.name : c.shortName;
            arr.push({ name: (nm || "").toUpperCase(), index: i });
        }
        // Alphabetical by (already-uppercased) display name
        arr.sort(function(a, b) { return (a.name < b.name) ? -1 : ((a.name > b.name) ? 1 : 0); });
        arr.unshift({ name: "ALL", index: -1 });   // keep "All" pinned to the top
        systemOptions = arr;
    }
    function selectSystem(opt) {
        if (opt.index !== systemIndex) flushGrid();
        if (opt.index < 0 && railPage === "library") libFast = true;   // see setSys
        systemIndex  = opt.index;
        if (opt.index >= 0) libFast = false;
        libraryScope = opt.index;
        gamesView.currentIndex = 0;
    }
    // A controller action's glyph file (assets/images/controller/<hex>.png),
    // as ButtonHelpBar maps buttons.
    function fpBtnArt(action) {
        var bm;
        if      (action === "accept")   bm = api.keys.accept;
        else if (action === "cancel")   bm = api.keys.cancel;
        else if (action === "filters")  bm = api.keys.filters;
        else if (action === "details")  bm = api.keys.details;
        else                            bm = api.keys.accept;
        for (var i = 0; i < bm.length; i++) {
            if (bm[i].name().includes("Gamepad")) {
                var v = bm[i].key.toString(16);
                return v.substring(v.length - 1, v.length);
            }
        }
        return "0";
    }

    // X in the flyout: every filter off (the sort, the search and the tab stay).
    function clearAllFilters() {
        genreSelected = []; systemsPick = [];
        playersPick = ""; ratingPick = "";
        favsOnly = false; neverPlayedOnly = false; onRaOnly = false; hiddenOnly = false;
        gamesView.currentIndex = 0;
    }
    function toggleSystem(idx) {
        var arr = systemsPick.slice(), i = arr.indexOf(idx);
        if (i >= 0) arr.splice(i, 1); else arr.push(idx);
        systemsPick = arr;
    }
    // Everything ticked, as the picks panel lists it.
    readonly property var pickChips: pickList.map(function(c) { return c.text; })
    // Players: Pegasus gives a count ("1", "2", "1-4"); the top of a range.
    function maxPlayers(g) {
        var p = String(g.players || "");
        var m = p.match(/(\d+)\s*$/);
        return m ? parseInt(m[1]) : 1;
    }
    function gamePasses(i) {
        var g = getSourceGame(i);
        if (!g) return false;
        if (playersPick === "1" && maxPlayers(g) > 1) return false;
        if (playersPick === "2+" && maxPlayers(g) < 2) return false;
        if (ratingPick === "none") { if (g.rating > 0) return false; }
        else if (ratingPick !== "" && g.rating * 10 < parseInt(ratingPick)) return false;
        if (neverPlayedOnly && g.playCount > 0) return false;
        if (onRaOnly && !cheevosData.metadataId(g)) return false;
        if (hiddenOnly && !isHiddenGame(g)) return false;
        if (systemsPick.length > 0) {
            var hit = false;
            for (var c = 0; c < g.collections.count && !hit; c++) {
                var coll = g.collections.get(c);
                for (var k = 0; k < systemsPick.length; k++)
                    if (api.collections.get(systemsPick[k]) === coll) { hit = true; break; }
            }
            if (!hit) return false;
        }
        return true;
    }
    // ── What a page shows, without JS per game ───────────────────────────
    // Any ExpressionFilter costs a JS call per game (~0.2 ms each, all ~4,400
    // games, on every page or tab change: up to 2 s on the harness), even when
    // its expression is trivial. So the pages filter on roles, in C++:
    //   Play history  - played games only (playCount), then the tab's span
    //                   checked on those alone
    //   Groups        - favorite, players, playCount, releaseYear
    //   Games, Apps, your own groups - the few titles on that tab (a title
    //                   pattern, in C++), then an exact row check that only
    //                   runs on those few
    // The Apps page keeps apps hidden from the library (only "Hide from
    // both" takes one off it), so when there are any it reads api.allGames
    // itself, past the library's hides.
    readonly property bool appsSource: appsPage && systemIndex < 0 && appsNeedAll
    readonly property var pageSel: {
        if (systemIndex >= 0) return null;
        var rows, inAll = false;
        if (shelfPage) rows = listRows("goto", listsEpoch);
        else if (appsPage) { var ae = appEpoch; rows = appRows[appTab] || {}; inAll = appsSource; }
        else if (groupsPage && groupKey.indexOf("list:") === 0) rows = listRows(groupKey.substring(5), listsEpoch);
        else if (groupsPage && groupKey.indexOf("own:") === 0) rows = ownGroupRows(groupKey.substring(4), groupsEpoch);
        else if (groupsPage && groupKey.indexOf("genre:") === 0) rows = genreRows(groupKey.substring(6));
        else return null;
        var lc = listAllGames.games.count, he = hiddenEpoch;
        var out = {}, titles = {}, n = 0;
        for (var r in rows) {
            var row = parseInt(r);
            var src = inAll ? row : listAllGames.indexOfRow(row);
            if (src < 0) continue;
            out[src] = true; n++;
            var t = api.allGames.get(row).title;
            if (t) titles[t] = true;
        }
        // A pattern of a few hundred titles is still cheap; past that the
        // row check alone decides (rare: a very large group of your own).
        var tl = Object.keys(titles), pat = "";
        if (n > 0 && tl.length <= 400) pat = "^(" + tl.map(reEscape).join("|") + ")$";
        return { rows: out, n: n, pattern: pat };
    }
    function ownGroupRows(name, epoch) {
        var ids = idRows(), l = ownGroups[name] || [], out = {};
        for (var i = 0; i < l.length; i++) if (ids[l[i]] !== undefined) out[ids[l[i]]] = true;
        return out;
    }
    // The page's games, in two steps, so no JS runs over the whole library
    // (an enabled ExpressionFilter runs on EVERY row of its model, whatever
    // other filters already said):
    //   pageCand  - role filters in C++ over the library: the few candidates
    //   pageExact - the exact check in JS, over those few only
    // The grid's own model then sorts and filters just those.
    // The Groups grid and Manage show no game tiles: an empty page, so
    // passing through them doesn't re-sort the whole library.
    // Picking games for a group reads the whole library (pageOn off).
    readonly property bool pageOn: systemIndex < 0 && pickGroup === "" && (shelfPage || appsPage || historyPage || groupsPage || managePage)
    readonly property bool pageEmpty: groupsGrid || managePage || (pageSel !== null && pageSel.n === 0)
    // Held off while a page switch changes several of the filters' inputs:
    // otherwise the chain can re-filter in between, with the new page's
    // source but not yet its filters, and run the JS check on every game.
    property bool pageHold: false
    readonly property var pageBase: appsSource ? api.allGames : listAllGames.games
    function pageGame(b) { return appsSource ? api.allGames.get(b) : listAllGames.currentGame(b); }
    function pageRowOf(srcIdx) { return pageCand.mapToSource(pageExact.mapToSource(srcIdx)); }
    SortFilterProxyModel {
    id: pageCand
        sourceModel: (root.pageOn && !root.pageHold) ? root.pageBase : null
        filters: [
            IndexFilter { enabled: pageEmpty; minimumIndex: 1000000000 },   // nothing to show
            RegExpFilter {
                roleName: "title"
                enabled: pageSel !== null && pageSel.pattern !== ""
                pattern: pageSel ? pageSel.pattern : ""
                caseSensitivity: Qt.CaseSensitive
            },
            RangeFilter { roleName: "playCount"; enabled: historyPage; minimumValue: 1 },
            ValueFilter { roleName: "favorite"; value: true; enabled: groupsPage && groupKey === "fav" },
            RangeFilter { roleName: "players"; minimumValue: 2; enabled: groupsPage && groupKey === "multi" },
            RangeFilter { roleName: "playCount"; maximumValue: 0; enabled: groupsPage && groupKey === "never" },
            RangeFilter { roleName: "releaseYear"; minimumValue: groupDecade; maximumValue: groupDecade + 9; enabled: groupsPage && groupDecade > 0 }
        ]
    }
    SortFilterProxyModel {
    id: pageExact
        sourceModel: (root.pageOn && !root.pageHold) ? pageCand : null
        filters: [
            ExpressionFilter {   // exact rows (a title can be on more than one system)
                enabled: pageSel !== null && pageSel.n > 0
                expression: { var s = pageSel; return !s || s.rows[pageCand.mapToSource(index)] === true; }
            },
            ExpressionFilter {   // Play history: the tab's span
                enabled: historyPage
                expression: { var t = historyTab; var g = pageGame(pageCand.mapToSource(index)); return !!g && historyBucket(g.lastPlayed) === t; }
            }
        ]
    }
    readonly property int groupDecade: groupKey.indexOf("decade:") === 0 ? parseInt(groupKey.substring(7)) : 0
    // Back from a game: play counts and dates have moved.
    Connections {
        target: Qt.application
        function onStateChanged() { if (Qt.application.state === Qt.ApplicationActive) { root.histFresh = false; root.groupsFresh = false; } }
    }

    function getSourceGame(srcIdx) {
        if (systemIndex < 0 && pageOn) return pageGame(pageRowOf(srcIdx));
        if (systemIndex < 0) return listAllGames.currentGame(libRowOf(srcIdx));
        return api.collections.get(systemIndex).games.get(srcIdx);
    }

    // ── Full library, A–Z, sorted once ───────────────────────────────────
    // Sorting the library's ~4,400 games (a locale-aware string compare per
    // pair) was a third of the cost of landing on Full library: ~33 ms on
    // the harness, every time the rail passed it. libSorted keeps them
    // sorted A–Z for as long as this screen lives; with that sort chosen,
    // the grid reads it as it is (libFast) and its own sorter stays off.
    // Any other sort runs over it as before.
    // Build 342: by the shown title (any case), sortBy only to break ties
    // (A-Z went by sortBy alone, which needn't match the title shown).
    SortFilterProxyModel {
    id: libSorted
        sourceModel: listAllGames.games
        sorters: [
            StringSorter { roleName: "title";  caseSensitivity: Qt.CaseInsensitive; priority: 1 },
            StringSorter { roleName: "sortBy"; caseSensitivity: Qt.CaseInsensitive; priority: 0 }
        ]
    }
    // Set imperatively (showRail, setSys, selectSystem), around the page or
    // scope change, so the source and the sorter never swap in the wrong
    // order and sort the whole library on the way.
    property bool libFast: true      // the screen starts on Full library's All games
    function libRowOf(srcIdx) { return displayModel.sourceModel === libSorted ? libSorted.mapToSource(srcIdx) : srcIdx; }

    // ── Display model ─────────────────────────────────────────────────────
    SortFilterProxyModel {
    id: displayModel
        // All systems -> full all-games list; a chosen system -> that collection's games
        sourceModel: systemIndex >= 0 ? api.collections.get(systemIndex).games : pageOn ? pageExact : libFast ? libSorted : listAllGames.games
        // By title: A to Z ignoring upper/lower case (see ListCollectionGames)
        sorters: [
            // A-Z / Z-A (sortField "sortBy"): by the shown title, any case,
            // sortBy only as the tie-break (build 342; was sortBy alone).
            StringSorter {
                roleName: sortField === "sortBy" ? "title" : sortField
                caseSensitivity: Qt.CaseInsensitive
                sortOrder: sortDir
                priority: 1
                // Off while All games reads libSorted in the same order.
                enabled: (sortField === "sortBy" || sortField === "title")
                         && !(libFast && sortField === "sortBy" && sortDir === Qt.AscendingOrder)
            },
            StringSorter {
                roleName: "sortBy"
                caseSensitivity: Qt.CaseInsensitive
                sortOrder: sortDir
                priority: 0
                enabled: sortField === "sortBy"
                         && !(libFast && sortDir === Qt.AscendingOrder)
            },
            RoleSorter {
                roleName:  sortField
                sortOrder: sortDir
                enabled: sortField !== "sortBy" && sortField !== "title"
            }
        ]
        filters: [
            RegExpFilter {
                roleName: "title"
                pattern: reEscape(nameFilter)
                caseSensitivity: Qt.CaseInsensitive
                enabled: nameFilter !== ""
            },
            RegExpFilter {
                roleName: "genre"
                pattern: genresToPattern(genreSelected)
                caseSensitivity: Qt.CaseInsensitive
                enabled: genreSelected.length > 0
            },
            ValueFilter {
                roleName: "favorite"
                value: true
                enabled: favsOnly
            },
            // Players, Never played, On RetroAchievements: one pass per game
            // over the source, only while one of them is on.
            ExpressionFilter {
                enabled: playersPick !== "" || ratingPick !== "" || neverPlayedOnly || onRaOnly || hiddenOnly || systemsPick.length > 0
                expression: { var p = playersPick, q = ratingPick, n = neverPlayedOnly, r = onRaOnly, h = hiddenOnly, he = hiddenEpoch, sp = systemsPick; return gamePasses(index); }
            },
            // An Android system chosen: leave out duplicate Pegasus imports
            // and anything hidden from the library (theme.qml androidHideRows
            // — rows in that collection's own list, which is the source here).
            // All systems is handled inside listAllGames instead.
            ExpressionFilter {
                enabled: Object.keys(systemHideRows).length > 0
                expression: systemHideRows[index] !== true
            }
        ]
    }
    readonly property var systemHideRows: hiddenOnly ? noHideTitles : hideRowsForCollection(systemIndex)
    // Hidden from the library, by you (not Pegasus' duplicate imports).
    function isHiddenGame(g) { var e = hiddenEpoch; return !!g && appLib.isLibraryHidden(drawerKeyOf(g)); }
    property int hiddenEpoch: 0

    function getCurrentGame(idx) {
        var srcIdx = displayModel.mapToSource(idx);
        if (systemIndex < 0 && pageOn) return pageGame(pageRowOf(srcIdx));
        if (systemIndex < 0) return listAllGames.currentGame(libRowOf(srcIdx));
        return api.collections.get(systemIndex).games.get(srcIdx);
    }

    // Group key for letter jumping. Every non-alphabetic leading character
    // (digits, brackets, symbols) collapses into a single "#" bucket, matching
    // GridView — otherwise "1943" -> "2048" counted as a letter change and RT
    // stepped through numbers one at a time instead of reaching A.
    function letterGroup(title) {
        var c = (title || "").charAt(0).toUpperCase();
        return (c >= "A" && c <= "Z") ? c : "#";
    }

    // Jump to the first game of the next / previous letter group
    // Lands on an index and, in grid mode, flashes its letter.
    function jumpLand(i) {
        gamesView.currentIndex = i;
        var e = displayModel.get(i);
        if (e) showJumpLetter(e.title);
    }
    function jumpToNextLetter() {
        if (gamesView.count === 0) return;
        var cur = gamesView.currentIndex;
        var curE = cur >= 0 ? displayModel.get(cur) : null;
        var curLtr = curE ? letterGroup(curE.title) : "";
        for (var i = cur + 1; i < gamesView.count; i++) {
            var e = displayModel.get(i);
            if (e && letterGroup(e.title) !== curLtr) { jumpLand(i); return; }
        }
        jumpLand(0);
    }
    function jumpToPrevLetter() {
        if (gamesView.count === 0) return;
        var cur = gamesView.currentIndex;
        if (cur <= 0) { jumpLand(gamesView.count - 1); return; }
        var prevE = displayModel.get(cur - 1);
        var prevLtr = prevE ? letterGroup(prevE.title) : "";
        for (var i = cur - 2; i >= 0; i--) {
            var e = displayModel.get(i);
            if (e && letterGroup(e.title) !== prevLtr) { jumpLand(i + 1); return; }
        }
        jumpLand(0);
    }

    // ── Where you were (kept across Game details and a game) ─────────────
    // This screen is unloaded while Game details shows (the Loader drops it
    // at opacity 0) and rebuilt on return. It used to come back on Full
    // library because only the Library's scope and tile index were kept;
    // the page, an opened system or group, the tab and the row were lost.
    function snapshotPage() {
        return {
            page: railPage,
            groupKey: groupKey, groupName: groupName,
            gRow: groupGrid.currentIndex, gCol: groupGrid.col,
            appTab: appTab, histTab: historyTab,
            genreHome: genreFromHome, genreSort: genreSort,
            idx: gamesView.currentIndex,
            manageRow: manageRow                                // (build 459: back from Settings onto its tile)
        };
    }
    Component.onDestruction: libPageState = snapshotPage()
    function restorePage(st) {
        var map = { games: 0, apps: 1, groups: 2, history: 3, manage: 5 };
        if (!st || map[st.page] === undefined) return;
        var i = map[st.page];
        railCursor = i;
        showRail(i);
        if (st.page === "manage") manageRow = Math.max(0, Math.min(st.manageRow || 0, manageRows.length - 1));   // (build 459)
        if (st.page === "apps") {
            if (appTabs.indexOf(st.appTab) >= 0) appTab = st.appTab;
        } else if (st.page === "history") {
            if (historyTabs.indexOf(st.histTab) >= 0) historyTab = st.histTab;
        } else if (st.page === "groups") {
            if (st.groupKey) {
                pageHold = true; groupKey = st.groupKey; groupName = st.groupName || ""; pageHold = false;
                // Back on a genre's page from Home: its rating sort, and B to Home.
                if (st.genreHome) { genreFromHome = true; genreSort = st.genreSort; sortField = "rating"; sortDir = Qt.DescendingOrder; }
            }
            else {
                groupGrid.onHeader = false;
                groupGrid.currentIndex = Math.max(0, Math.min(st.gRow || 0, groupGrid.count - 1));
                groupGrid.col = st.gCol || 0;
                groupGrid.clampCol();
            }
        }
        storedAllGamesIndex = st.idx || 0;
    }

    Component.onCompleted: {
        // Back from Game details or a game (nothing asked for): reopen the
        // page you were on. Coming in from Home asks for a scope: start fresh.
        var returning = libraryScopePending === -2;
        applyPendingScope();    // Home system tile / Library button / return from a game
        if (returning && libPageState) { restorePage(libPageState); Qt.callLater(focusGames); }
        // Grid mode's bar reads "Select" (A opens details); it used to start
        // on the list bar ("Launch") whatever the view.
        currentHelpbarModel     = allGamesGridHelpModel;
        // (A write to the never-declared currentCustomCollection used to sit
        // here; it threw, so nothing below it ever ran.)
        restoreSelection();   // restore the tile we were on (if the model is ready)
    }



    // ── Layout ────────────────────────────────────────────────────────────
    readonly property real railW: vpx(280)
    readonly property real mainX: railW + vpx(36)
    readonly property color cardColor: whiteBackground ? "#ffffff" : "#2e2e2e"
    readonly property color railSel:   whiteBackground ? "#ffffff" : "#2b2b2b"
    readonly property color accentC: theme.accent
    readonly property bool accentIsLight: (0.299 * accentC.r + 0.587 * accentC.g + 0.114 * accentC.b) > 0.6

    // ── Rail ──────────────────────────────────────────────────────────────
    Item {
    id: railPane
        x: 0; y: 0; z: 7
        width: root.railW; height: parent.height
        // A shade deeper than the page, as on the console.
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: whiteBackground ? 0.05 : 0.3 }

        // Who's here, where Xbox shows your gamertag: the RetroAchievements
        // name and avatar when signed in, otherwise "My games & apps".
        readonly property bool raIn: cheevosData.raUserName !== ""
        Row {
        id: railHead
            x: vpx(40); height: vpx(36)
            anchors.verticalCenter: parent.top; anchors.verticalCenterOffset: vpx(44)   // level with the page title
            spacing: vpx(12)
            Item {
                visible: railPane.raIn
                width: vpx(34); height: width
                anchors.verticalCenter: parent.verticalCenter
                // An initial until the avatar comes in (or offline).
                Rectangle {
                    anchors.fill: parent; radius: width / 2
                    color: theme.accent
                    visible: railAvatar.status !== Image.Ready
                    Text {
                        anchors.centerIn: parent
                        text: cheevosData.raUserName.charAt(0).toUpperCase()
                        color: root.accentIsLight ? "#111111" : "white"
                        font.family: bodyFont.name; font.pixelSize: fpx(16)
                    }
                }
                Image {
                id: railAvatar
                    anchors.fill: parent
                    source: railPane.raIn ? cheevosData.avatarUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    smooth: true; asynchronous: true
                    sourceSize { width: hrpx(68); height: hrpx(68) }
                    visible: status === Image.Ready
                    layer.enabled: visible
                    layer.smooth: true
                    layer.effect: OpacityMask {
                        maskSource: Rectangle { width: railAvatar.width; height: railAvatar.height; radius: width / 2 }
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: root.railW - vpx(70) - (railPane.raIn ? vpx(46) : 0)
                elide: Text.ElideRight
                text: railPane.raIn ? cheevosData.raUserName : "My games & apps"
                color: theme.text; opacity: 0.8
                font.family: bodyFont.name; font.pixelSize: fpx(17)
            }
        }
        // Xbox's proportions: the rows start well clear of the name and sit
        // a little further apart than a plain list (a 48 px pitch at 720p,
        // a 40 px plate in each).
        Column {
            y: vpx(99); width: parent.width
            Repeater {
                model: root.railItems
                // As on the RA pages: an accent plate while the rail has
                // focus, a grey plate with an accent edge otherwise.
                delegate: Item {
                    width: railPane.width
                    height: vpx(48) + (index === 5 ? vpx(30) : 0)    // Manage sits under a divider
                    Rectangle {
                        visible: index === 5
                        x: vpx(30); width: parent.width - vpx(60); y: vpx(14)
                        height: vpx(1); color: theme.text; opacity: 0.15
                    }
                    Rectangle {
                    id: railRow
                        // The current-page marker shows only while focus is away
                        // from the rail: on the rail, the cursor's row alone is lit.
                        readonly property bool on: index === root.railIndex && !(root.zone === "rail" && chrome.activeFocus)
                        readonly property bool hot: index === root.railCursor && root.zone === "rail" && chrome.activeFocus
                        readonly property color ink: hot ? (root.accentIsLight ? "#111111" : "white") : theme.text
                        anchors.bottom: parent.bottom; anchors.bottomMargin: vpx(4)
                        width: parent.width; height: vpx(40)
                        color: hot ? theme.accent : (on ? root.railSel : "transparent")
                        opacity: modelData.live ? 1 : 0.4
                        Rectangle {
                            visible: railRow.on && !railRow.hot
                            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                            width: vpx(5); color: theme.accent
                        }
                        RAIcon {
                            x: vpx(40); anchors.verticalCenter: parent.verticalCenter
                            size: vpx(20)
                            source: modelData.icon.indexOf("/") >= 0 ? modelData.icon : "../assets/images/fluent/" + modelData.icon + ".svg"
                        }
                        Text {
                            x: vpx(76); anchors.verticalCenter: parent.verticalCenter
                            text: modelData.name
                            color: railRow.ink
                            font.family: bodyFont.name; font.pixelSize: fpx(17)
                        }
                        Text {
                            // As on Xbox: Games, Apps and Groups always carry
                            // their count; Play history and Full library none.
                            visible: index <= 2
                            anchors { right: parent.right; rightMargin: vpx(30); verticalCenter: parent.verticalCenter }
                            text: index === 0 ? root.groupDigits(root.listIds("goto").length)
                                : index === 1 ? root.groupDigits(root.appCounts.all || 0)
                                : root.groupCountAll > 0 ? root.groupDigits(root.groupCountAll) : ""   // (build 373: none, no count)
                            color: railRow.ink; opacity: 0.75
                            font.family: bodyFont.name; font.pixelSize: fpx(15)
                        }
                        TapHandler { enabled: modelData.live; onTapped: root.tapRail(index) }
                    }
                }
            }
        }

        // Where Xbox shows storage: how much of the library you've played.
        Item {
            // Where Xbox puts All storage: clear of the bottom edge, a little
            // above the prompts' line (its center ~73 px up at 720p).
            anchors { left: parent.left; leftMargin: vpx(40); right: parent.right; rightMargin: vpx(30); bottom: parent.bottom; bottomMargin: vpx(44) }
            height: vpx(58)
            visible: root.playedCount >= 0 && root.libraryTotal > 0
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: vpx(2)
                Text { text: "Played"; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                Text {
                    text: root.groupDigits(Math.max(0, root.playedCount)) + " of " + root.groupDigits(root.libraryTotal) + " games"
                    color: theme.text; opacity: 0.65
                    font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
            }
            Canvas {
            id: playedRing
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: vpx(58); height: width
                readonly property real frac: root.libraryTotal > 0 ? Math.min(1, Math.max(0, root.playedCount) / root.libraryTotal) : 0
                readonly property color track: whiteBackground ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.14)
                onFracChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"), r = width / 2 - vpx(3);
                    c.reset();
                    c.lineWidth = vpx(4);
                    c.strokeStyle = track;
                    c.beginPath(); c.arc(width / 2, height / 2, r, 0, Math.PI * 2); c.stroke();
                    c.strokeStyle = theme.accent;
                    c.beginPath(); c.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * frac); c.stroke();
                }
                Text {
                    anchors.centerIn: parent
                    text: Math.round(parent.frac * 100) + "%"
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
            }
        }
    }
    // Everything Full library's All games tab holds (hidden rows left out).
    readonly property int libraryTotal: listAllGames.games.count
    // How many games have been played at least once: counted once, a moment
    // after the page opens, so it never holds up the first frame.
    property int playedCount: -1
    Timer {
        interval: 400; running: root.visible && root.playedCount < 0
        onTriggered: {
            var n = 0;
            for (var i = 0; i < api.allGames.count; i++) {
                var g = api.allGames.get(i);
                if (g && g.playCount > 0) n++;
            }
            root.playedCount = n;
        }
    }
    function groupDigits(n) {
        var t = String(n), o = "";
        while (t.length > 3) { o = "," + t.slice(-3) + o; t = t.slice(0, -3); }
        return t + o;
    }

    // ── Header band ───────────────────────────────────────────────────────
    // Solid, over the tiles: rows scrolling up pass beneath the title, the
    // tabs and the toolbar instead of over them (the grid is unclipped so
    // its focus glow can bleed). Shaded like the surface so it's seamless.
    Rectangle {
    id: headerBand
        x: root.railW; y: 0; z: 6
        width: parent.width - root.railW
        // Ends right under the toolbar: the top row's focus glow reaches up
        // past its tiles, and the band used to cut it off.
        // Groups and the Games page's systems have no toolbar: just the title.
        height: groupsGrid ? pageTitle.y + pageTitle.height + vpx(6) : toolRow.y + toolRow.height + vpx(3)
        color: theme.main
    }

    // ── Title and tabs ────────────────────────────────────────────────────
    // The title: "Full library" on All games, the system's logo on its tab.
    Item {
    id: pageTitle
        z: 7
        x: root.mainX; y: vpx(22)
        width: vpx(400); height: vpx(44)
        Text {
            visible: !scoped
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            text: pickGroup !== "" ? "Add to " + pickName
                : shelfPage ? "Games" : appsPage ? "Apps" : historyPage ? "Play history" : managePage ? "Manage"
                : groupsPage ? (groupKey !== "" ? groupName : "Groups") : "Full library"
            color: theme.text
            font.family: bodyFont.name; font.pixelSize: fpx(30)
        }
        // The system's logo (build 394): every bundled logo shows with the
        // same artwork area as GameCube's does in this box (the reference),
        // measured from its trimmed artwork (logobounds.js), scale only, at
        // most vpx(60) tall. Left edge and bottom line stay where they were,
        // so a taller logo grows upward. A collection's own logo (Pegasus X)
        // isn't measured and fills the box as before.
        Item {
        id: titleLogoBox
            readonly property bool even: /logospng\//.test(String(titleLogo.source))
            readonly property var fit: logoFit(titleLogo.source, titleLogo.implicitWidth, titleLogo.implicitHeight,
                                               vpx(44) * vpx(44 * 640 / 146), vpx(60))
            visible: scoped && titleLogo.status === Image.Ready
            anchors { left: parent.left; bottom: parent.bottom }
            width: even ? fit.w : parent.width
            height: even ? fit.h : parent.height
            clip: even
            Image {
            id: titleLogo
                visible: scoped && status === Image.Ready
                x: titleLogoBox.even ? titleLogoBox.fit.px : 0
                y: titleLogoBox.even ? titleLogoBox.fit.py : 0
                width: titleLogoBox.even ? titleLogoBox.fit.pw : parent.width
                height: titleLogoBox.even ? titleLogoBox.fit.ph : parent.height
                source: scoped ? (whiteBackground ? logoOnLight(systemLogoSource(scopedColl)) : (systemLogoSource(scopedColl) || "")) : ""   // (build 388: its dark version on Light)
                fillMode: titleLogoBox.even ? Image.Stretch : Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
                sourceSize.height: Math.ceil(vpx(120))
                asynchronous: true; cache: true; smooth: true
            }
        }
        Text {
            visible: scoped && (titleLogo.status === Image.Error || titleLogo.source == "")
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            text: root.tabName(systemIndex)
            color: theme.text
            font.family: bodyFont.name; font.pixelSize: fpx(30)
        }
    }
    // The tabs. The current one is underlined; while the row has focus it
    // sits on an accent plate with the frame glow, as the RA rails do.
    ListView {
    id: tabRow
        visible: !groupsPage && !managePage
        readonly property real pad: vpx(12)
        x: root.mainX - pad; y: vpx(76)
        width: parent.width - root.mainX - globalMargin + pad; height: vpx(44)
        z: 7
        orientation: ListView.Horizontal
        spacing: vpx(2)
        // (Build 409) The strip scrolls by hand: a touch swipe or a mouse
        // click-drag moves it (it was interactive: false, so neither did,
        // and off-screen tabs showed only once the selection reached them).
        // A drag doesn't pick a tab: past the drag threshold the strip takes
        // the press and the tab's TapHandler lets it go. The wheel scrolls
        // it too (wheelArea, below). Picking a tab still brings it into view.
        interactive: contentWidth > width
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        header: Item { width: tabRow.pad - vpx(7); height: 1 }
        function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
        function light(t) { return mixc(root.accentC, Qt.rgba(1, 1, 1, 1), t); }
        model: root.tabModel
        currentIndex: root.tabIndex
        // Keeps the current tab in view when there are more than fit.
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: width * 0.1
        preferredHighlightEnd: width * 0.9
        highlightMoveDuration: animMs(200)
        // The current tab sits on an accent plate with the frame glow while
        // the row has focus (as the RA rails do), and is underlined otherwise.
        delegate: Item {
            readonly property bool on: index === root.tabIndex
            readonly property bool hot: on && root.zone === "tabs" && chrome.activeFocus
            width: tabLbl.implicitWidth + vpx(24); height: tabRow.height
            // The RA tab bar's pill, in the full accent: two soft rings and
            // the plate, while the row has focus; its underline otherwise.
            Item {
            id: tabPlate
                anchors { fill: parent; topMargin: vpx(6); bottomMargin: vpx(8) }
                visible: parent.hot
                Rectangle { anchors.fill: parent; anchors.margins: -vpx(4); radius: vpx(7); color: theme.accent; opacity: 0.22 }
                Rectangle { anchors.fill: parent; anchors.margins: -vpx(2); radius: vpx(5); color: theme.accent; opacity: 0.4 }
                Rectangle { anchors.fill: parent; radius: vpx(4); color: theme.accent; border.width: vpx(1); border.color: tabRow.light(0.45) }
            }
            Text {
            id: tabLbl
                anchors.centerIn: tabPlate
                text: root.tabName(modelData)
                color: parent.hot ? (root.accentIsLight ? "#111111" : "white") : theme.text
                opacity: parent.on ? 1 : 0.75
                font.family: parent.on ? titleFont.name : bodyFont.name; font.pixelSize: fpx(16)
            }
            Rectangle {
                visible: parent.on && !parent.hot
                anchors { left: tabLbl.left; right: tabLbl.right; bottom: parent.bottom; bottomMargin: vpx(6) }
                height: vpx(3); radius: vpx(1); color: tabRow.light(0.25)
            }
            TapHandler { onTapped: root.goTab(index, false) }
        }
        // (Build 409) The mouse wheel over the strip scrolls it sideways
        // (either wheel direction; a sideways wheel or touchpad too). No
        // buttons: clicks and drags go on to the tabs and the strip. When
        // everything fits, the wheel goes on to what's under the strip.
        MouseArea {
        id: wheelArea
            anchors.fill: parent
            z: 10
            acceptedButtons: Qt.NoButton
            onWheel: {
                var over = tabRow.contentWidth - tabRow.width;
                if (over <= 0) { wheel.accepted = false; return; }
                var d = wheel.pixelDelta.x !== 0 ? wheel.pixelDelta.x : wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y
                      : (wheel.angleDelta.x !== 0 ? wheel.angleDelta.x : wheel.angleDelta.y) / 120 * vpx(90);
                var lo = tabRow.originX, hi = tabRow.originX + over;
                tabRow.cancelFlick();
                tabRow.contentX = Math.max(lo, Math.min(hi, tabRow.contentX - d));
                wheel.accepted = true;
            }
        }
    }

    // ── Toolbar: Sort, the count, Filter, View, Search ───────────────────
    Item {
    id: toolRow
        visible: !groupsGrid && !managePage
        // The same place on every page (Games, Apps, Play history, Full
        // library): under the title, at its left edge, as on the console.
        // It used to be inset to the tiles' resting edge, which moved it
        // with each page's own tile size.
        x: root.mainX; y: vpx(128)
        width: parent.width - root.mainX - globalMargin; height: vpx(40)
        z: root.sortOpen ? 40 : 7          // the drop-down hangs over the tiles
        function hot(i) { return root.zone === "tools" && root.toolIndex === i && chrome.activeFocus && !root.sortOpen; }

        Rectangle {
        id: sortBox
            width: vpx(260); height: parent.height
            color: root.cardColor; radius: vpx(4)
            RAFocus { on: toolRow.hot(0) }
            Text {
                anchors { left: parent.left; leftMargin: vpx(14); verticalCenter: parent.verticalCenter }
                text: root.sortIndex >= 0 ? root.sortNames[root.sortIndex] : "Sort"
                color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            RAIcon { anchors { right: parent.right; rightMargin: vpx(13); verticalCenter: parent.verticalCenter } source: "../assets/images/fluent/chevron_down.svg" }
            // The menu opens over this box, and a tap reaches every handler
            // under it. Off while the menu is open: a tap on the menu's first
            // row picked that sort and then opened the menu again from here.
            // And the tap that opens the menu can't pick from it: its rows
            // answer taps from the next turn on (sortArmed).
            TapHandler {
                enabled: !root.sortOpen
                onTapped: {
                    root.focusChrome("tools"); root.toolIndex = 0;
                    root.sortArmed = false; root.openSort();
                    Qt.callLater(function() { root.sortArmed = true; });
                }
            }
        }
        // Discover, for this system (or everything on All games). Hidden
        // while the search field is out, which takes the room.
        Rectangle {
        id: discoverBtn
            visible: !root.searching && !shelfPage && !historyPage && !appsPage
            anchors { left: sortBox.right; leftMargin: vpx(10) }
            width: visible ? height : 0; height: parent.height   // icon only, square like the view buttons
            color: root.cardColor; radius: vpx(4)
            RAFocus { on: toolRow.hot(1) }
            Row {
            id: discLbl
                anchors.centerIn: parent
                spacing: vpx(8)
                RAIcon { source: "../assets/images/icon_discover.svg"; size: vpx(20); anchors.verticalCenter: parent.verticalCenter }
            }
            TapHandler { onTapped: { root.focusChrome("tools"); root.toolIndex = 1; root.chromeAccept(); } }
        }
        Text {
            visible: !root.searching            // the search field takes its place
            anchors { left: discoverBtn.right; leftMargin: vpx(16); right: filterBtn.left; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideLeft
            text: (historyPage && currentGame && gamesFocused)
                  ? root.playTimeText(currentGame.playTime) + " played  ·  " + root.lastPlayedText(currentGame.lastPlayed)
                  : root.groupDigits(displayModel.count) + (appsPage ? (displayModel.count === 1 ? " app" : " apps") : (displayModel.count === 1 ? " game" : " games"))
                    + (root.filtered ? "  ·  Filter applied" : "")
            color: theme.text; opacity: 0.65
            font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
        Rectangle {
        id: filterBtn
            anchors { right: searchBar.left; rightMargin: searchBar.width > 0 ? vpx(10) : 0 }
            width: filterLbl.implicitWidth + vpx(30); height: parent.height
            color: root.cardColor; radius: vpx(4)
            RAFocus { on: toolRow.hot(2) }
            Row {
            id: filterLbl
                anchors.centerIn: parent
                spacing: vpx(8)
                RAIcon { source: "../assets/images/fluent/filter.svg"; anchors.verticalCenter: parent.verticalCenter }
                Text { text: "Filter"; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
            }
            Rectangle {
                visible: root.filtered
                anchors { right: parent.right; top: parent.top; margins: vpx(6) }
                width: vpx(8); height: width; radius: width / 2; color: theme.accent
            }
            TapHandler { onTapped: { root.focusChrome("tools"); root.toolIndex = 2; root.chromeAccept(); } }
        }
        // View left the toolbar, as on the console: More options ›
        // Customize games & apps opens the layout panel.
        RASearchBar {
        id: searchBar
            anchors { right: searchBtn.left; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
            height: parent.height
            open: root.searching
            query: root.nameFilter
            placeholder: "Search your library"
            maxWidth: Math.min(vpx(520), toolRow.width - sortBox.width - filterBtn.width - searchBtn.width - vpx(60))
        }
        Rectangle {
        id: searchBtn
            anchors.right: parent.right
            width: parent.height; height: parent.height
            color: root.searching ? theme.accent : root.cardColor
            radius: vpx(4)
            RAFocus { on: toolRow.hot(4) }
            RAIcon { anchors.centerIn: parent; size: vpx(20); source: "../assets/images/fluent/search_list.svg" }
            // A dot while a search narrows the tiles.
            Rectangle {
                visible: root.nameFilter !== "" && !root.searching
                anchors { right: parent.right; top: parent.top; margins: vpx(6) }
                width: vpx(8); height: width; radius: width / 2; color: theme.accent
            }
            TapHandler { onTapped: { root.toolIndex = 4; root.openSearch(); } }
        }
        RASortMenu {
            visible: root.sortOpen
            x: sortBox.x; y: 0
            width: sortBox.width
            names: root.sortNames
            index: root.sortPick
            hasFocus: chrome.activeFocus
            onPicked: if (root.sortArmed) root.pickSort(i)
        }
    }

    // The keyboard for Search, low on the screen; the tiles narrow as you type.
    Loader {
    id: kbLoader
        active: root.searching
        focus: root.searching
        z: 45
        anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: root.railW / 2; bottom: parent.bottom; bottomMargin: vpx(14) }
        onLoaded: item.forceActiveFocus()
        sourceComponent: Component {
            VirtualKeyboard {
                text: root.nameFilter
                showTextField: false
                onTextEdited: { root.nameFilter = newText; gamesView.currentIndex = 0; }
                onAccepted: root.closeSearch(true)
                onCancelled: root.closeSearch(false)
            }
        }
    }

    // Naming a new group.
    Item {
        visible: naming; z: 46
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.6 }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: root.railW / 2; bottom: nameField.top; bottomMargin: vpx(14) }
            text: root.renameFrom !== "" ? "Rename the group" : "Create new group"
            color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(22)
        }
        // (Build 373) The name, selected in your colour while it's the one
        // it opened with (the Guide's Create field), and its count.
        Rectangle {
        id: nameField
            anchors { left: nameKb.left; leftMargin: vpx(18); right: nameKb.right; rightMargin: vpx(18); bottom: nameCount.top; bottomMargin: vpx(4) }
            height: vpx(36)
            color: "#FFFFFF"
            border.width: vpx(2); border.color: theme.accent
            clip: true
            Rectangle {
                visible: root.nameSel && root.nameDraft !== ""
                x: vpx(6); anchors.verticalCenter: parent.verticalCenter
                width: nameText.implicitWidth + vpx(3); height: nameText.implicitHeight
                color: theme.accent
            }
            Text {
            id: nameText
                x: vpx(8); anchors.verticalCenter: parent.verticalCenter
                text: root.nameDraft
                color: "#1A1A1A"
                font.family: bodyFont.name; font.pixelSize: fpx(18)
            }
            TextMetrics {
            id: nameCaretAt
                font.family: bodyFont.name; font.pixelSize: fpx(18)
                text: root.nameDraft.slice(0, nameKb.item ? nameKb.item.caret : root.nameDraft.length)
            }
            Rectangle {
                visible: !root.nameSel
                x: vpx(8) + nameCaretAt.advanceWidth; anchors.verticalCenter: parent.verticalCenter
                width: vpx(2); height: nameText.implicitHeight
                color: "#1A1A1A"
            }
        }
        Text {
        id: nameCount
            anchors { right: nameKb.right; rightMargin: vpx(18); bottom: nameKb.top; bottomMargin: vpx(8) }
            text: root.nameDraft.length + "/" + root.nameMax
            color: "white"; opacity: 0.7
            font.family: bodyFont.name; font.pixelSize: fpx(14)
        }
        Loader {
        id: nameKb
            active: naming
            anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: root.railW / 2; bottom: parent.bottom; bottomMargin: vpx(14) }
            onLoaded: item.forceActiveFocus()
            sourceComponent: Component {
                VirtualKeyboard {
                    text: root.nameDraft
                    showTextField: false
                    title: root.renameFrom !== "" ? "Rename group" : "New group"
                    onTextEdited: root.nameEdited(newText)
                    // Moving the caret (LB / RB) drops the selection.
                    onCaretChanged: if (root.nameSel && caret !== root.nameDraft.length) root.nameSel = false
                    onAccepted: root.finishName(true)
                    onCancelled: root.finishName(false)
                }
            }
        }
    }

    // Keys for the rail, the tabs and the toolbar. Holds focus whenever the
    // cursor is on one of them (zone != "grid"); X, Y, LB and RB fall through
    // to the page's handler below.
    Item {
    id: chrome
        Keys.onPressed: {
            if (root.sortOpen) {
                if (event.key === Qt.Key_Up)        { event.accepted = true; if (root.sortPick > 0) { root.sortPick--; playNav(); } }
                else if (event.key === Qt.Key_Down) { event.accepted = true; if (root.sortPick < root.sortNames.length - 1) { root.sortPick++; playNav(); } }
                else if (api.keys.isAccept(event))  { event.accepted = true; if (!event.isAutoRepeat) root.pickSort(root.sortPick); }
                else if (api.keys.isCancel(event))  { event.accepted = true; if (!event.isAutoRepeat) root.closeSort(); }
                else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) event.accepted = true;
                return;
            }
            if (api.keys.isAccept(event)) { event.accepted = true; if (!event.isAutoRepeat) root.chromeAccept(); return; }
            if (api.keys.isCancel(event)) { event.accepted = true; if (!event.isAutoRepeat) { if (root.managePage && root.manageOpen) root.closeManagePanel(); else if (root.groupsPage && root.groupKey !== "") root.closeGroup(); else previousScreen(); } return; }
            var z = root.zone;
            function railStep(d) {   // the next live rail row; its page shows at once
                var i = root.railCursor;
                do { i += d; } while (i >= 0 && i < root.railItems.length && !root.railItems[i].live);
                // (Build 373: Manage's page too, as on the console. Build 459:
                // Manage is the last row; Down stops there.)
                if (i >= 0 && i < root.railItems.length) { root.railCursor = i; playNav(); root.showRail(i); }
            }
            if (api.keys.isDetails(event) && z === "mlist") { event.accepted = true; if (!event.isAutoRepeat) root.manageSecondary(); return; }
            if (event.key === Qt.Key_Up) {
                event.accepted = true;
                if (z === "tools") { if (root.tabModel.length > 0) { playNav(); root.zone = "tabs"; } }   // Games has no tabs
                else if (z === "rail") railStep(-1);
                else if (z === "empty") { playNav(); root.zone = "tools"; }
                else if (z === "mrows") { if (root.manageMove(-1, 0)) playNav(); }
                else if (z === "mlist") { if (root.manageIndex > 0) { root.manageIndex--; playNav(); } }
            } else if (event.key === Qt.Key_Down) {
                event.accepted = true;
                if (z === "tabs") { playNav(); root.zone = "tools"; }
                else if (z === "tools") { playNav(); root.settleEmpty(); }
                else if (z === "rail") railStep(1);
                else if (z === "mrows") { if (root.manageMove(1, 0)) playNav(); }
                else if (z === "mlist") { if (root.manageIndex < root.manageList.length - 1) { root.manageIndex++; playNav(); } }
            } else if (event.key === Qt.Key_Left) {
                event.accepted = true;
                if (z === "mlist") { playNav(); root.railCursor = root.railIndex; root.zone = "rail"; return; }
                if (z === "mrows") { playNav(); if (!root.manageOpen && root.manageMove(0, -1)) return; root.railCursor = root.railIndex; root.zone = "rail"; return; }
                if (z === "tabs") { if (root.tabIndex > 0) root.goTab(root.tabIndex - 1, false); else { playNav(); root.railCursor = root.railIndex; root.zone = "rail"; } }
                else if (z === "tools") { playNav(); if (root.toolIndex > 0) { root.toolIndex--; if (root.toolIndex === 3) root.toolIndex = 2; if (root.toolIndex === 1 && !discoverBtn.visible) root.toolIndex = 0; } else { root.railCursor = root.railIndex; root.zone = "rail"; } }
                else if (z === "empty") { if (root.emptyIndex > 0) { root.emptyIndex--; playNav(); } else { playNav(); root.railCursor = root.railIndex; root.zone = "rail"; } }
            } else if (event.key === Qt.Key_Right) {
                event.accepted = true;
                if (z === "tools" && root.toolIndex === 0 && !discoverBtn.visible) { playNav(); root.toolIndex = 2; return; }
                if (z === "rail") { playNav(); root.settleEmpty(); }
                else if (z === "mrows") { if (!root.manageOpen) { if (root.manageMove(0, 1)) playNav(); } else if (root.manageList.length > 0) { playNav(); root.zone = "mlist"; } }
                else if (z === "tabs") root.goTab(root.tabIndex + 1, false);
                else if (z === "tools" && root.toolIndex < 4) { playNav(); root.toolIndex++; if (root.toolIndex === 3) root.toolIndex = 4; }
                else if (z === "empty" && root.emptyIndex < 1) { root.emptyIndex++; playNav(); }
            }
        }
    }
    // ── The shelf's empty card ───────────────────────────────────────────
    Item {
        visible: root.shelfEmpty
        anchors.fill: gamegrid
        z: 7
        Rectangle {
            anchors { fill: parent; bottomMargin: vpx(20) }
            radius: vpx(8); color: "transparent"
            border.width: vpx(2); border.color: menuPal.divider
            Column {
                anchors.centerIn: parent
                spacing: vpx(8)
                width: parent.width - vpx(80)
                Text {
                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                    text: appsPage ? "No apps here" : historyPage ? "Nothing played " + historyNames[root.historyTab].toLowerCase() : "Nothing in this group yet"
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(24)
                }
                Text {
                    width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                    text: appsPage ? "Apps from your Android collections show up here, A to Z." : historyPage ? "Games you launch show up here, newest first." : "Press Start on any game and choose Add to a group, or use the group's + on the Groups page."
                    color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(15)
                }
                Item { width: 1; height: vpx(10) }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: vpx(10)
                    Repeater {
                    id: emptyRep
                        model: ["Browse Full library"]
                        delegate: Rectangle {
                            readonly property bool primary: index === 0 && emptyRep.count === 2
                            readonly property bool hot: root.zone === "empty" && chrome.activeFocus && root.emptyIndex === (emptyRep.count === 2 ? index : 1)
                            width: emptyLbl.implicitWidth + vpx(44); height: vpx(44); radius: vpx(3)
                            color: primary ? theme.accent : root.cardColor
                            RAFocus { on: hot }
                            Text {
                            id: emptyLbl
                                anchors.centerIn: parent
                                text: modelData
                                color: primary ? (root.accentIsLight ? "#111111" : "white") : theme.text
                                font.family: bodyFont.name; font.pixelSize: fpx(16)
                            }
                            TapHandler { onTapped: { root.emptyIndex = (emptyRep.count === 2 ? index : 1); root.chromeAccept(); } }
                        }
                    }
                }
            }
        }
    }

    // ── More options (Start on a tile) ───────────────────────────────────
    // Xbox's pop-up: a dark card, the game's name large at the top, a row
    // per action with its icon, a green frame on the row you're on, a rule
    // above Customize. No plates under the rows, as on the console.
    Item {
    id: shelfSheet
        visible: shelfOpen; z: 35
        anchors.fill: parent
        focus: shelfOpen
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: closeShelfSheet() } }
        Rectangle {
        id: sheetCard
            anchors.centerIn: parent
            width: vpx(330); height: Math.min(parent.height - vpx(80), sheetCol.height + vpx(30))
            radius: vpx(8); color: menuPal.light ? "#F2F2F2" : "#2C2C2C"
            border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            Flickable {
            id: sheetFlick
                // The focus frame and its glow reach about vpx(12) past a row
                // (FocusFrame.reach), and this Flickable clips: the rows sit
                // that far inside it, or the first and last rows lose the
                // edges of their frame.
                readonly property real pad: vpx(13)
                anchors { fill: parent; topMargin: vpx(18) - pad; bottomMargin: vpx(12) - pad; leftMargin: vpx(14) - pad; rightMargin: vpx(14) - pad }
                contentHeight: sheetCol.height + pad * 2
                clip: true; interactive: false
                Behavior on contentY { NumberAnimation { duration: animMs(120) } }
                function keepRowVisible() {
                    var it = sheetRep.itemAt(root.shelfPick); if (!it) return;
                    var pad = sheetFlick.pad, y = it.y + sheetCol.y, h = it.height, maxY = Math.max(0, contentHeight - height);
                    if (y - pad < contentY) contentY = Math.max(0, Math.min(y - pad, maxY));
                    else if (y + h + pad > contentY + height) contentY = Math.min(y + h + pad - height, maxY);
                }
                readonly property int watchRow: root.shelfPick
                onWatchRowChanged: keepRowVisible()
                readonly property string watchPage: root.sheetPage
                onWatchPageChanged: contentY = 0
            Column {
            id: sheetCol
                x: sheetFlick.pad; y: sheetFlick.pad; width: sheetFlick.width - sheetFlick.pad * 2
                spacing: vpx(4)
                // The name, large, as on the console; on a page, the page's
                // name with the game under it.
                Text {
                    x: vpx(14); width: parent.width - vpx(28)
                    wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight   // a long name takes two lines
                    text: root.sheetPage === "groups" ? "Add to a group"
                        : root.sheetPage === "category" ? "Category"
                        : root.sheetPage === "gmove" ? "Move groups"
                        : root.sheetGroup !== "" ? root.sheetGroupName
                        : (currentGame ? currentGame.title : "")
                    color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(24)
                }
                Text {
                    visible: root.sheetPage !== "" && root.sheetGroup === ""
                    x: vpx(14); width: parent.width - vpx(28); elide: Text.ElideRight
                    text: currentGame ? currentGame.title : ""
                    color: menuPal.dim; font.family: bodyFont.name; font.pixelSize: fpx(14)
                }
                Item { width: 1; height: vpx(8) }
                Repeater {
                id: sheetRep
                    model: root.shelfSheetItems.length
                    delegate: Item {
                        readonly property var it: root.shelfSheetItems[index]
                        readonly property bool cur: index === root.shelfPick && shelfSheet.activeFocus
                        readonly property bool on: root.sheetOn(it)
                        width: sheetCol.width; height: vpx(44) + (it.rule ? vpx(17) : 0)
                        // The rule above Customize.
                        Rectangle {
                            visible: !!it.rule
                            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: vpx(8); leftMargin: vpx(8); rightMargin: vpx(8) }
                            height: Math.max(1, vpx(1)); color: menuPal.ink; opacity: 0.12
                        }
                        Rectangle {
                        id: rowPlate
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            height: vpx(44); radius: vpx(3)
                            color: cur ? (menuPal.light ? "#FFFFFF" : "#474747") : "transparent"
                            RAFocus { on: cur }
                            RAIcon {
                                x: vpx(14); anchors.verticalCenter: parent.verticalCenter
                                size: vpx(20)
                                source: it.icon || ""
                            }
                            Text {
                                x: vpx(48); anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - x - (sideText.visible ? sideText.width + vpx(24) : vpx(44))
                                elide: Text.ElideRight
                                text: it.text
                                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(16)
                            }
                            // A page row: what it's set to, and a chevron.
                            Text {
                            id: sideText
                                visible: !!it.sub && (it.value || "") !== ""
                                anchors { right: chev.left; rightMargin: vpx(6); verticalCenter: parent.verticalCenter }
                                text: it.value || ""
                                color: menuPal.dim; font.family: bodyFont.name; font.pixelSize: fpx(14)
                            }
                            RAIcon {
                            id: chev
                                visible: !!it.sub
                                anchors { right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                                size: vpx(16); rotation: -90
                                source: root.fluentDir + "chevron_down.svg"
                            }
                            Image {
                                visible: on
                                anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                                width: vpx(18); height: width
                                source: root.fluentDir + "checkmark_circle.svg"
                                sourceSize: Qt.size(hrpx(36), hrpx(36))
                                layer.enabled: whiteBackground
                                layer.effect: ColorOverlay { color: menuPal.ink }
                            }
                        }
                        MouseArea { anchors.fill: rowPlate; onClicked: { root.shelfPick = index; root.pickShelf(index); } }
                    }
                }
            }
            }
        }
        Keys.onUpPressed:   { if (sheetPage === "gmove") { if (gMoveStep(-1)) playNav(); } else if (shelfPick > 0) { shelfPick--; playNav(); } }
        Keys.onDownPressed: { if (sheetPage === "gmove") { if (gMoveStep(1)) playNav(); } else if (shelfPick < shelfSheetItems.length - 1) { shelfPick++; playNav(); } }
        Keys.onRightPressed: { var it = shelfSheetItems[shelfPick]; if (it && it.sub) pickShelf(shelfPick); }
        Keys.onLeftPressed:  if (sheetPage !== "") sheetBack()
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event))      { event.accepted = true; pickShelf(shelfPick); }
            else if (api.keys.isCancel(event)) { event.accepted = true; sheetBack(); }
            else if (event.key === 1048587)    { event.accepted = true; closeShelfSheet(); }
            else if (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right && event.key !== Qt.Key_Up && event.key !== Qt.Key_Down) event.accepted = true;
        }
    }

    // ── Remove: Xbox's confirmation, full width ──────────────────────────
    Item {
    id: removeDlg
        visible: removeOpen; z: 36
        anchors.fill: parent
        focus: removeOpen
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.6
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: closeRemove() } }
        Rectangle {
            x: 0; width: parent.width
            y: vpx(90); height: parent.height - vpx(180)
            color: menuPal.light ? "#F2F2F2" : "#262626"
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            Text {
            id: removeTitle
                x: vpx(92); y: vpx(58); width: parent.width - vpx(184)
                text: root.roomGroupName !== "" ? "You need to make room for this group"
                    : root.removeAllGroups ? "You're about to delete all your groups"
                    : root.removeGroupName !== "" ? "You're about to delete " + root.removeGroupName
                    : "You're about to remove " + (removeGame ? removeGame.title : "")
                elide: Text.ElideRight
                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(36)
            }
            Text {
                x: removeTitle.x; anchors { top: removeTitle.bottom; topMargin: vpx(14) }
                width: removeTitle.width; wrapMode: Text.WordWrap
                text: root.roomGroupName !== "" ? "You can add up to " + homeGroupCap + " groups to Home. Replace a group to make room for \u201C" + root.roomGroupName + ".\u201D"
                    : root.removeAllGroups ? "The groups go. Their games stay in your library."
                    : root.removeGroupName !== "" ? "The group goes. Its games stay in your library."
                    : removeIsApp ? "Choose where it goes. You can bring it back from Filter \u203A Hidden or Manage \u203A Hidden apps."
                                  : "It leaves your library. You can bring it back from Filter \u203A Hidden."
                color: menuPal.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            Row {
                x: removeTitle.x; anchors { bottom: parent.bottom; bottomMargin: vpx(52) }
                spacing: vpx(8)
                Repeater {
                    model: root.removeOpts.length
                    delegate: Rectangle {
                        readonly property bool cur: index === root.removePick && removeDlg.activeFocus
                        width: Math.max(vpx(200), btnText.implicitWidth + vpx(56)); height: vpx(62)
                        color: cur ? (menuPal.light ? "#FFFFFF" : "#3C3C3C") : (menuPal.light ? "#E2E2E2" : "#333333")
                        RAFocus { on: cur }
                        Text {
                        id: btnText
                            anchors.centerIn: parent
                            text: root.removeOpts[index].text
                            color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(15); font.bold: true
                        }
                        MouseArea { anchors.fill: parent; onClicked: { root.removePick = index; root.pickRemove(index); } }
                    }
                }
            }
        }
        Keys.onLeftPressed:  if (removePick > 0) { removePick--; playNav(); }
        Keys.onRightPressed: if (removePick < removeOpts.length - 1) { removePick++; playNav(); }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event))      { event.accepted = true; pickRemove(removePick); }
            else if (api.keys.isCancel(event)) { event.accepted = true; closeRemove(); }
            else if (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right) event.accepted = true;
        }
    }

    // ── Toast ─────────────────────────────────────────────────────────────
    Rectangle {
        z: 37
        visible: opacity > 0
        opacity: root.toastText !== "" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: animMs(160) } }
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: vpx(66) }
        width: toastLbl.implicitWidth + vpx(36); height: vpx(40); radius: vpx(4)
        color: menuPal.light ? "#FFFFFF" : "#2C2C2C"
        border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
        Text {
        id: toastLbl
            anchors.centerIn: parent
            text: root.toastText
            color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
    }

    // ── Letter jump overlay ───────────────────────────────────────────────
    // The platform grid's: the target letter, large, over a theme-colored
    // wash that holds half a second then fades.
    Rectangle {
    id: navigationOverlay
        anchors.fill: parent
        color: theme.main
        opacity: 0
        z: 20
        Text {
        id: navigationLetter
            antialiasing: true
            renderType: Text.NativeRendering
            font.hintingPreference: Font.PreferNoHinting
            font.family: titleFont.name
            font.capitalization: Font.AllUppercase
            font.pixelSize: fpx(200)
            color: "white"
            anchors.centerIn: parent
        }
        SequentialAnimation {
        id: navigationLetterOpacityAnimator
            PauseAnimation { duration: 500 }
            OpacityAnimator { target: navigationOverlay; from: navigationOverlay.opacity; to: 0; duration: hqMode ? 400 : 500 }
        }
    }
    function showJumpLetter(title) {
        var ch = letterGroup(title);
        navigationLetterOpacityAnimator.running = false;
        navigationLetter.text = (ch === "#" ? "#" : ch.toUpperCase());
        navigationOverlay.opacity = 0.8;
        navigationLetterOpacityAnimator.running = true;
    }

    // ── Grid view ─────────────────────────────────────────────────────────
    // A ListView of rows (Global/RowGrid), not a GridView: Qt 5.15's GridView
    // never recycles tiles, so a held D-pad built and destroyed a row of them
    // per step. Rows recycle; their tiles only rebind. currentIndex and
    // count are still the flat GAME index and count.
    // ── Manage: Xbox's panels, then a panel's own page ───────────────────
    Item {
    id: managePane
        visible: managePage
        anchors { left: parent.left; leftMargin: root.mainX; right: parent.right; rightMargin: globalMargin; top: pageTitle.bottom; topMargin: vpx(22); bottom: parent.bottom; bottomMargin: helpMargin + vpx(10) }
        z: 7
        readonly property real gap: vpx(10)
        readonly property real panelW: (width - gap) / 2
        readonly property real panelH: vpx(80)
        // The panels, under their section names.
        Column {
            visible: !root.manageOpen
            width: parent.width
            spacing: vpx(6)
            Repeater {
                model: root.manageSecs
                delegate: Column {
                    readonly property string secName: modelData
                    width: managePane.width
                    spacing: vpx(12)
                    Text {
                        visible: index > 0          // the page title already says "Manage"
                        topPadding: vpx(18)
                        text: secName
                        color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(24)
                    }
                    Grid {
                        columns: 2
                        columnSpacing: managePane.gap; rowSpacing: managePane.gap
                        Repeater {
                            model: root.manageRows.length
                            delegate: Rectangle {
                                readonly property var r: root.manageRows[index]
                                readonly property bool hot: index === root.manageRow && root.zone === "mrows" && chrome.activeFocus
                                visible: r.sec === secName
                                width: managePane.panelW; height: managePane.panelH
                                radius: vpx(3)
                                color: hot ? (menuPal.light ? "#FFFFFF" : "#3C3C3C") : root.cardColor
                                // The icon on its own darker square, as on the console.
                                Rectangle {
                                    width: parent.height; height: parent.height
                                    radius: vpx(3)
                                    color: Qt.rgba(0, 0, 0, menuPal.light ? 0.08 : 0.22)
                                    RAIcon { anchors.centerIn: parent; size: vpx(30); source: "../assets/images/fluent/" + r.icon + ".svg" }
                                }
                                Text {
                                    anchors { left: parent.left; leftMargin: parent.height + vpx(16); right: mval.left; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                                    text: r.name; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(17)
                                }
                                Text {
                                id: mval
                                    anchors { right: parent.right; rightMargin: vpx(20); verticalCenter: parent.verticalCenter }
                                    text: (r.key === "custom" || r.key === "settings") ? "" : root.groupDigits(root.manageCounts[r.key] || 0)
                                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(17)
                                }
                                RAFocus { on: hot }
                                TapHandler { onTapped: { root.manageRow = index; root.focusChrome("mrows"); root.openManagePanel(); } }
                            }
                        }
                    }
                }
            }
        }
        // A panel's page: its name, then its list.
        Item {
            visible: root.manageOpen
            anchors.fill: parent
            Text {
            id: mpageTitle
                text: root.manageRows[root.manageRow].name
                color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(22)
            }
            Text {
                visible: root.manageList.length === 0
                anchors { left: parent.left; top: mpageTitle.bottom; topMargin: vpx(18) }
                text: root.manageRows[root.manageRow].key === "groups" ? "No groups yet. More options on a game makes one." : "Nothing here"
                color: theme.text; opacity: 0.55; font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
            ListView {
            id: mlistView
                // Room on every side for the focus frame and its glow (FocusFrame.reach).
                readonly property real pad: vpx(13)
                anchors { left: parent.left; right: parent.right; top: mpageTitle.bottom; bottom: parent.bottom
                          leftMargin: -pad; rightMargin: -pad; topMargin: vpx(14) - pad; bottomMargin: -pad }
                clip: true
                header: Item { width: 1; height: mlistView.pad }
                footer: Item { width: 1; height: mlistView.pad }
                model: root.manageOpen ? root.manageList.length : 0
                currentIndex: root.manageIndex
                spacing: vpx(6)
                highlightMoveDuration: animMs(150)
                highlightRangeMode: ListView.ApplyRange
                preferredHighlightBegin: vpx(10); preferredHighlightEnd: height - vpx(10)
                delegate: Rectangle {
                    readonly property var it: root.manageList[index]
                    readonly property bool hot: index === root.manageIndex && root.zone === "mlist" && chrome.activeFocus
                    x: mlistView.pad
                    width: mlistView.width - mlistView.pad * 2; height: vpx(50); radius: vpx(3)
                    color: hot ? (menuPal.light ? "#FFFFFF" : "#3C3C3C") : root.cardColor
                    RAFocus { on: hot }
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(14); right: msub.left; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
                        text: it ? it.text : ""; elide: Text.ElideRight
                        color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
                    }
                    Text {
                    id: msub
                        anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                        text: it ? it.sub : ""
                        color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(13)
                    }
                    TapHandler { onTapped: { root.manageIndex = index; root.focusChrome("mlist"); root.manageAccept(); } }
                }
            }
        }
    }

    // ── Groups: a row per group (Xbox's Groups page) ─────────────────────
    // The group's name and its Add to Home button on a header line, its
    // first ten games below, then "See all" when it has more and "+" to add.
    // Up from a row goes to its header button; Down from the button goes
    // back into the row. Down from a row goes to the next group's row, Up
    // from a header to the previous group's row. Left / Right move along.
    Connections {
        target: favGames
        function onCountChanged() { if (root.groupsPage && root.groupKey === "") root.buildGroups(); }
    }
    ListView {
    id: groupGrid
        visible: groupsGrid
        // (Build 377) Behind the jump list: shrunk and faded out.
        opacity: root.jumpOpen ? 0 : 1
        scale: root.jumpOpen ? 0.92 : 1
        transformOrigin: Item.Top
        Behavior on opacity { NumberAnimation { duration: animMs(180) } }
        Behavior on scale { NumberAnimation { duration: animMs(180); easing.type: Easing.OutCubic } }
        anchors {
            top: pageTitle.bottom; topMargin: vpx(8)
            left: parent.left; leftMargin: root.mainX - pad
            right: parent.right; rightMargin: globalMargin - pad
            bottom: parent.bottom   // (build 373: rows run to the edge; see bottomMargin)
        }
        readonly property real pad: vpx(14)              // room for the focus frame (FocusFrame.reach)
        // (Build 392, the console's, refs 10, 11: 252 px tiles, 16 px apart,
        // five to a line at 1080p; was 186 px in one sideways row.)
        readonly property real tileH: vpx(252 / 1.5)
        readonly property real tileW: tileH               // square, as on Xbox; the fanart is cropped to fit
        readonly property real gap: vpx(16 / 1.5)
        readonly property int cols: 5
        readonly property real step: tileW + gap
        function linesOf(n) { return Math.max(1, Math.ceil(n / cols)); }
        readonly property real cornerR: vpx(6)            // the tiles' and their frame's corners (as Full library)
        clip: true
        interactive: false
        // Kept while other pages show (only hidden): rebuilding its rows and
        // their tiles on every visit was most of a ~40 ms step onto Groups.
        // (Build 373) Your groups, then one more row: More options (CREATE A
        // GROUP, SYNC MY GROUPS, DELETE ALL GROUPS), or, with no group, the
        // console's empty state in its place.
        model: root.groupSecs.length + 1
        spacing: vpx(4)
        highlightMoveDuration: animMs(200)
        highlightRangeMode: ListView.ApplyRange
        // (Build 373) The view runs to the screen's foot (the old prompt
        // bar's strip no longer cuts the rows); the focused group stays
        // above the hints, and the last scrolls up clear of them.
        bottomMargin: globalMargin + vpx(50)
        preferredHighlightBegin: vpx(4); preferredHighlightEnd: height - bottomMargin - vpx(4)
        property int col: 0
        property bool onHeader: false                     // on the group's header line:
        property int headCol: 0                           // its name (0, the jump list) or Add to Home (1)
        // What sits at (group, col): a game, "more" or "add".
        function isFoot(i) { return i === root.groupSecs.length; }
        function slots(i) {
            if (isFoot(i)) return root.groupSecs.length === 0 ? [{ t: "btn", b: "create" }, { t: "btn", b: "sync" }]
                : [{ t: "btn", b: "create" }, { t: "btn", b: "sync" }, { t: "btn", b: "delall" }];
            var e = root.groupSecs[i]; if (!e) return [];
            var a = [];
            for (var k = 0; k < e.rows.length; k++) a.push({ t: "game", row: e.rows[k] });
            if (e.more) a.push({ t: "more" });
            if (e.canAdd) a.push({ t: "add" });
            return a;
        }
        function cur() { var a = slots(currentIndex); return onHeader ? { t: headCol === 1 ? "home" : "name" } : a[Math.max(0, Math.min(col, a.length - 1))]; }
        function clampCol() { var n = slots(currentIndex).length; col = Math.max(0, Math.min(col, n - 1)); syncGame(); }
        function syncGame() {
            if (!root.groupsGrid) return;
            var c = cur();
            currentGame = (c && c.t === "game") ? api.allGames.get(c.row) : null;   // the theme's, which Start and X read
            root.refreshHelpbar();
        }
        function accept() {
            var c0 = cur();
            if (isFoot(currentIndex) && c0 && c0.t === "btn") {
                if (c0.b === "create") root.openCreateGroup();
                else if (c0.b === "delall") root.openDeleteAll();
                return;                                   // SYNC MY GROUPS: Coming soon
            }
            var e = root.groupSecs[currentIndex], c = cur(); if (!e || !c) return;
            if (c.t === "game") { var g = api.allGames.get(c.row); if (g) launchGame(g); }
            else if (c.t === "more") root.openGroup(currentIndex);
            else if (c.t === "add") root.openGroupAdd(e.key, e.name);       // (build 392: the "Add to" page; was pick mode)
            else if (c.t === "name") root.openJump();                // build 377: the group-name jump list
            // Add to Home: the group becomes a row on Home (theme.qml homeGroups).
            else if (c.t === "home") {
                var r = toggleHomeGroup(e.key);
                // Build 376: the eleventh asks to make room (nothing is added).
                if (r === "full") root.openRoom(e.name);
                else { playToggle(); root.showToast(r === "added" ? e.name + " added to Home" : e.name + " removed from Home"); }
            }
        }
        onCurrentIndexChanged: clampCol()
        delegate: Item {
        id: sec
            readonly property var e: root.groupSecs[index]
            readonly property int secIndex: index
            readonly property var sl: groupGrid.slots(index)
            readonly property bool here: index === groupGrid.currentIndex && groupGrid.activeFocus
            readonly property bool foot: groupGrid.isFoot(index)
            readonly property bool none: foot && root.groupSecs.length === 0
            width: groupGrid.width
            height: none ? groupGrid.height - groupGrid.bottomMargin
                  : foot ? vpx(50) + vpx(44) + groupGrid.pad * 2
                  : vpx(50) + groupGrid.linesOf(sl.length) * groupGrid.step - groupGrid.gap + groupGrid.pad * 2
            // (Build 373) After your groups: More options and its buttons;
            // with none, the empty state (the console's picture goes where
            // the outline is: a placeholder until it's supplied).
            Column {
                visible: sec.foot
                x: sec.none ? (parent.width - width) / 2 : groupGrid.pad
                y: sec.none ? Math.max(groupGrid.pad, (parent.height - height) / 2 - vpx(20)) : groupGrid.pad
                spacing: vpx(14)
                Rectangle {
                    visible: sec.none
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: vpx(180); height: vpx(110)
                    radius: vpx(6)
                    color: "transparent"
                    border.width: Math.max(1, vpx(1)); border.color: theme.text
                    opacity: 0.25
                }
                Text {
                    anchors.horizontalCenter: sec.none ? parent.horizontalCenter : undefined
                    text: sec.none ? "When you create groups, you'll see them here." : "More options"
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(sec.none ? 18 : 20)
                }
                Row {
                    anchors.horizontalCenter: sec.none ? parent.horizontalCenter : undefined
                    spacing: groupGrid.gap
                    Repeater {
                        model: sec.foot ? sec.sl : []
                        delegate: Rectangle {
                        id: fbtn
                            readonly property bool hot: sec.here && index === groupGrid.col
                            width: vpx(210); height: vpx(44); radius: vpx(4)
                            color: hot ? (menuPal.light ? "#FFFFFF" : "#474747") : root.cardColor
                            RAFocus { on: fbtn.hot }
                            Text {
                                anchors.centerIn: parent
                                text: modelData.b === "create" ? "CREATE A GROUP" : modelData.b === "sync" ? "SYNC MY GROUPS" : "DELETE ALL GROUPS"
                                color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(14); font.bold: true
                            }
                            // SYNC MY GROUPS: Coming soon (nothing to sync with).
                            Rectangle {
                                visible: fbtn.hot && modelData.b === "sync"
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: vpx(8) }
                                width: soonT.implicitWidth + vpx(16); height: soonT.implicitHeight + vpx(8)
                                radius: vpx(3)
                                color: "#1E1E1E"; border.width: Math.max(1, Math.round(vpx(1))); border.color: "#FFFFFF"
                                z: 5
                                Text { id: soonT; anchors.centerIn: parent; text: "Coming soon"; color: "#FFFFFF"; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                            }
                            TapHandler { onTapped: { groupGrid.forceActiveFocus(); root.zone = "grid"; groupGrid.onHeader = false; groupGrid.currentIndex = sec.secIndex; groupGrid.col = index; groupGrid.syncGame(); if (fbtn.hot) groupGrid.accept(); } }
                        }
                    }
                }
            }
            // (Build 376) A group on Home has a small home before its name.
            RAIcon {
            id: secHome
                visible: !sec.foot && homeBtn.onHome
                x: groupGrid.pad; y: groupGrid.pad + (secName.height - height) / 2
                size: vpx(20); source: root.fluentDir + "home.svg"
            }
            // (Build 377) The name is focusable: A opens the jump list.
            Item {
            id: nameHit
                visible: !sec.foot
                readonly property bool hot: sec.here && groupGrid.onHeader && groupGrid.headCol === 0
                x: (secHome.visible ? secHome.x : secName.x) - vpx(8); y: secName.y - vpx(4)
                width: secName.x + Math.min(secName.contentWidth, secName.width) + vpx(8) - x
                height: secName.height + vpx(8)
                RAFocus { on: nameHit.hot }
                TapHandler { onTapped: { groupGrid.forceActiveFocus(); root.zone = "grid"; groupGrid.currentIndex = index; groupGrid.onHeader = true; groupGrid.headCol = 0; groupGrid.syncGame(); groupGrid.accept(); } }
            }
            Text {
            id: secName
                visible: !sec.foot
                x: groupGrid.pad + (secHome.visible ? secHome.width + vpx(10) : 0); y: groupGrid.pad
                width: parent.width - x - vpx(80)
                text: e ? e.name + (e.count > 0 ? "   " + e.count : "") : ""
                elide: Text.ElideRight
                color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(20)
            }
            // Add to Home / Remove from Home, on the header line, right: a
            // round button (build 376) with its name in a tooltip while it
            // has focus. Taking a group off Home deletes nothing.
            Rectangle {
            id: homeBtn
                visible: !sec.foot
                readonly property bool hot: sec.here && groupGrid.onHeader && groupGrid.headCol === 1
                anchors { right: parent.right; rightMargin: groupGrid.pad; top: parent.top; topMargin: groupGrid.pad - vpx(4) }
                width: vpx(38); height: width; radius: width / 2
                color: hot ? (menuPal.light ? "#FFFFFF" : "#474747") : root.cardColor
                readonly property bool onHome: { var ep = homeEpoch; return !!e && homeGroupOn(e.key); }
                RAFocus { on: homeBtn.hot; radius: homeBtn.radius }
                RAIcon { anchors.centerIn: parent; size: vpx(20); source: root.fluentDir + (homeBtn.onHome ? "home_remove.svg" : "home_add.svg") }
                Rectangle {
                    visible: homeBtn.hot
                    anchors { right: parent.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                    width: homeTip.implicitWidth + vpx(16); height: homeTip.implicitHeight + vpx(8)
                    radius: vpx(3)
                    color: "#1E1E1E"; border.width: Math.max(1, Math.round(vpx(1))); border.color: "#FFFFFF"
                    z: 6
                    Text { id: homeTip; anchors.centerIn: parent; text: homeBtn.onHome ? "Remove from Home" : "Add to Home"; color: "#FFFFFF"; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                }
                TapHandler { onTapped: { groupGrid.currentIndex = index; groupGrid.onHeader = true; groupGrid.headCol = 1; groupGrid.accept(); } }
            }
            // (Build 392, the console's, refs 10, 11) Every game in the group,
            // five to a line (252 px tiles, 16 px apart at 1080p), wrapping,
            // then the plus tile; it no longer scrolls sideways or stops at ten.
            Item {
            id: secGrid
                visible: !sec.foot
                x: 0; y: vpx(50)
                width: parent.width
                height: groupGrid.linesOf(sec.sl.length) * groupGrid.step - groupGrid.gap + groupGrid.pad * 2
                Repeater {
                    model: sec.foot ? 0 : sec.sl.length
                    delegate: Item {
                        readonly property var it: sec.sl[index]
                        readonly property var g: it && it.t === "game" ? api.allGames.get(it.row) : null
                        readonly property bool hot: sec.here && !groupGrid.onHeader && index === groupGrid.col
                        // (Build 400) An app: drawn as on every other grid (Play
                        // history, the rows): its colour with its icon
                        // (Global/AppArt.qml), or on Pegasus X the art you picked
                        // for it (Global/ImportArt.qml), not its round icon
                        // cropped to the square with its name on top.
                        readonly property bool app: !!g && isPegasusImport(g)
                        x: groupGrid.pad + (index % groupGrid.cols) * groupGrid.step
                        y: groupGrid.pad + Math.floor(index / groupGrid.cols) * groupGrid.step
                        width: groupGrid.tileW
                        height: groupGrid.tileH
                        Rectangle {
                        id: gtile
                            anchors.fill: parent
                            radius: groupGrid.cornerR; color: root.cardColor
                            // Fanart (else box art, else a screenshot), its corners
                            // rounded in one pass like Full library's tiles.
                            Image {
                            id: gart
                                anchors.fill: parent
                                visible: false
                                source: g && !app ? root.tileArtOf(g) : ""
                                fillMode: Image.PreserveAspectCrop
                                // Height only: the art keeps its own shape and the
                                // square tile crops it (a fixed 16:9 size left a
                                // black band under it).
                                sourceSize.height: hrpx(250)
                                asynchronous: true; cache: true; smooth: true
                            }
                            RoundedArt {
                            id: gartFx
                                anchors.fill: parent
                                source: gart
                                crop: true
                                radius: groupGrid.cornerR
                                visible: !!g && gart.status === Image.Ready && !failed
                            }
                            Image {
                                anchors.fill: parent
                                visible: !!g && gart.status === Image.Ready && gartFx.failed
                                source: gart.source; fillMode: Image.PreserveAspectCrop
                                sourceSize: gart.sourceSize; asynchronous: true; cache: true
                            }
                            // A light shade so the logo reads on bright fanart.
                            Rectangle {
                                anchors.fill: parent; radius: groupGrid.cornerR
                                visible: !!g && glogo.status === Image.Ready
                                color: "#000000"; opacity: hot ? 0.12 : 0.28
                            }
                            Image {
                            id: glogo
                                anchors { fill: parent; margins: parent.height * 0.16 }
                                source: g && !app ? Utils.logo(g) : ""
                                fillMode: Image.PreserveAspectFit
                                sourceSize: Qt.size(hrpx(280), hrpx(140))
                                asynchronous: true; cache: true; smooth: true
                            }
                            Loader {
                                anchors.fill: parent
                                active: app
                                sourceComponent: importCustom(g, false) ? gImport : gAppArt
                                Component {
                                id: gAppArt
                                    AppArt {
                                        icon: g && g.assets ? (g.assets.boxFront || g.assets.logo || g.assets.poster || "") : ""
                                        banner: g && g.assets ? (g.assets.banner || "") : ""
                                        title: g ? g.title : ""
                                        radius: groupGrid.cornerR
                                    }
                                }
                                Component {
                                id: gImport
                                    ImportArt { game: g; armed: true; boxMode: false; radius: groupGrid.cornerR; selected: hot; reduceMotion: false }
                                }
                            }
                            Text {
                                visible: !!g && !app && (glogo.source == "" || glogo.status === Image.Error)
                                anchors { fill: parent; margins: vpx(10) }
                                text: g ? g.title : ""
                                wrapMode: Text.WordWrap; elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                color: "white"; style: Text.Outline; styleColor: "#66000000"
                                font.family: bodyFont.name; font.pixelSize: fpx(15); font.bold: true
                            }
                            // The plus tile (build 392, refs 10, 11): your accent
                            // colour, a white plus (the theme's add.svg); focused,
                            // "Add more" on a bar along its foot. (Build 400) Dark:
                            // the accent only while focused, otherwise the card;
                            // Light keeps the accent (the white plus would vanish).
                            Rectangle {
                                visible: it && it.t === "add"
                                anchors.fill: parent; radius: groupGrid.cornerR
                                color: (hot || whiteBackground) ? theme.accent : root.cardColor
                                Image {
                                    anchors.centerIn: parent
                                    anchors.verticalCenterOffset: hot ? -vpx(10) : 0
                                    width: vpx(28); height: width
                                    source: root.fluentDir + "add.svg"
                                    sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(width * 2))
                                    smooth: true
                                    layer.enabled: true
                                    layer.effect: ColorOverlay { color: "#FFFFFF" }
                                }
                                Rectangle {
                                    visible: hot
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                    height: vpx(36); radius: groupGrid.cornerR
                                    color: Qt.rgba(0, 0, 0, 0.45)
                                    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: parent.radius; color: parent.color }
                                    Text {
                                        anchors { left: parent.left; leftMargin: vpx(12); verticalCenter: parent.verticalCenter }
                                        text: "Add more"
                                        color: "#FFFFFF"; font.family: bodyFont.name; font.pixelSize: fpx(15)
                                    }
                                }
                            }
                            Column {
                                visible: it && it.t === "more"
                                anchors.centerIn: parent
                                spacing: vpx(2)
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "See all"; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: sec.e ? sec.e.count + " games" : ""; color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                            }
                        }
                        Loader { active: hot; anchors.fill: gtile; sourceComponent: Component { Item { FocusFrame { anchors.fill: parent; artRadius: groupGrid.cornerR } } } }
                        TapHandler { onTapped: { if (hot) groupGrid.accept(); else { groupGrid.forceActiveFocus(); root.zone = "grid"; groupGrid.onHeader = false; groupGrid.currentIndex = sec.secIndex; groupGrid.col = index; groupGrid.syncGame(); groupGrid.seeSoon(); } } }
                    }
                }
            }
        }
        function toRail() { playNav(); root.railCursor = root.railIndex; root.focusChrome("rail"); }
        // (Build 392) The lines wrap: Up / Down move a line within a group,
        // Up from its first line to its header, Down from its last line to
        // the next group's first; Up from a header to the last line above.
        // Left / Right stay on the line. A tall group scrolls with the line.
        function toPrevSection() {
            var keep = col % cols;
            onHeader = false; currentIndex--;
            var n = slots(currentIndex).length;
            col = isFoot(currentIndex) ? 0 : Math.min(n - 1, (linesOf(n) - 1) * cols + keep);
        }
        Keys.onUpPressed: {
            if (isFoot(currentIndex)) { if (currentIndex > 0) { toPrevSection(); playNav(); syncGame(); seeSoon(); } else toRail(); }
            else if (!onHeader) {
                if (col >= cols) { col -= cols; playNav(); syncGame(); seeSoon(); }
                else { onHeader = true; headCol = 0; playNav(); syncGame(); seeSoon(); }
            }
            else if (currentIndex > 0) { toPrevSection(); playNav(); syncGame(); seeSoon(); }
            else toRail();
        }
        Keys.onDownPressed: {
            if (onHeader) { onHeader = false; col = Math.min(col % cols, slots(currentIndex).length - 1); playNav(); syncGame(); seeSoon(); return; }
            var n = slots(currentIndex).length;
            if (!isFoot(currentIndex) && col + cols < n) { col += cols; playNav(); syncGame(); seeSoon(); }
            else if (!isFoot(currentIndex) && Math.floor(col / cols) < linesOf(n) - 1) { col = n - 1; playNav(); syncGame(); seeSoon(); }
            else if (currentIndex < count - 1) { var keep = col % cols; currentIndex++; col = Math.min(keep, slots(currentIndex).length - 1); playNav(); syncGame(); seeSoon(); }
        }
        Keys.onLeftPressed:  { if (onHeader && headCol === 1) { headCol = 0; playNav(); } else if (onHeader) toRail(); else if (!isFoot(currentIndex) ? col % cols > 0 : col > 0) { col--; playNav(); syncGame(); } else toRail(); }
        Keys.onRightPressed: { if (onHeader) { if (headCol === 0) { headCol = 1; playNav(); } } else if (col < slots(currentIndex).length - 1 && (isFoot(currentIndex) || col % cols < cols - 1)) { col++; playNav(); syncGame(); } }
        // A tall group: after the list's own move, the cursor's line (or the
        // header) is brought into view.
        Timer { id: seeTimer; interval: animMs(210) + 10; onTriggered: groupGrid.seeLine() }
        function seeSoon() { seeTimer.restart(); }
        function seeLine() {
            var it = itemAtIndex(currentIndex); if (!it || isFoot(currentIndex)) return;
            var top = onHeader ? it.y : it.y + vpx(50) + Math.floor(col / cols) * step;
            var bot = onHeader ? it.y + vpx(50) : top + tileH + pad * 2;
            if (!onHeader && col < cols) top = it.y;          // the first line shows the header too
            var to = contentY, endY = height - bottomMargin;
            if (bot > to + endY) to = bot - endY;
            if (top < to) to = top;
            var maxY = originY + Math.max(0, contentHeight + bottomMargin - height);
            to = Math.max(originY, Math.min(maxY, to));
            if (Math.abs(to - contentY) < 1) return;
            seeAnim.stop(); seeAnim.to = to; seeAnim.start();
        }
        NumberAnimation { id: seeAnim; target: groupGrid; property: "contentY"; duration: animMs(200); easing.type: Easing.OutCubic }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; accept(); }
        }
    }

    // ── The group-name jump list (build 377, the console's: H09-H14) ─────
    // A on a group's name: the grid shrinks away and every group's name is
    // listed, in the Groups page's order, on the group you were on. A goes
    // to the chosen group (its first tile); B closes it back onto the same
    // group's first tile. It slides left as it goes.
    property bool jumpOpen: false
    property bool jumpShown: false                       // drawn (while closing too)
    function openJump() {
        if (groupSecs.length === 0) return;
        playAccept();
        jumpShown = true; jumpOpen = true;                // (the model first: setting it resets the index)
        jumpList.currentIndex = Math.max(0, Math.min(groupGrid.currentIndex, groupSecs.length - 1));
        frameInView(jumpList, jumpList.currentIndex);     // (build 505) its frame whole
        jumpList.forceActiveFocus();
        refreshHelpbar();
    }
    function closeJump(to) {
        if (!jumpOpen) return;
        if (to >= 0) playAccept(); else playBack();
        var i = to >= 0 ? to : groupGrid.currentIndex;
        jumpOpen = false;
        groupGrid.onHeader = false; groupGrid.headCol = 0; groupGrid.col = 0;
        groupGrid.currentIndex = Math.max(0, Math.min(i, groupSecs.length - 1));
        if (to >= 0) groupGrid.positionViewAtIndex(groupGrid.currentIndex, ListView.Beginning);
        focusGames();
    }
    ListModel {
    id: jumpHelpModel
        ListElement { name: "Back";   button: "cancel" }
        ListElement { name: "Select"; button: "accept" }
    }
    ListView {
    id: jumpList
        visible: root.jumpShown
        // (Build 505) framePad of room round the rows' frames (top, bottom and
        // left), so the one in focus isn't cut; the names stay where they were.
        x: root.mainX - vpx(8) - framePad + (root.jumpOpen ? 0 : -vpx(60)); y: pageTitle.y + pageTitle.height + vpx(16) - (framePad - vpx(12))
        width: vpx(514) + framePad; height: parent.height - y - globalMargin - vpx(50)
        opacity: root.jumpOpen ? 1 : 0
        Behavior on x { NumberAnimation { duration: animMs(180); easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: animMs(180) } }
        onOpacityChanged: if (opacity === 0 && !root.jumpOpen) root.jumpShown = false
        z: 5
        clip: true
        interactive: false
        model: root.jumpShown ? root.groupSecs : []
        spacing: vpx(2)
        topMargin: framePad - vpx(4); bottomMargin: framePad - vpx(4)     // (the frame starts 4 px inside its row)
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: vpx(60); preferredHighlightEnd: height - vpx(60)
        highlightMoveDuration: animMs(160)
        delegate: Item {
        id: jumpRow
            readonly property bool hot: index === jumpList.currentIndex && jumpList.activeFocus
            width: jumpList.width; height: vpx(48)
            Item {
                x: framePad; y: vpx(4)
                width: jumpName.implicitWidth + vpx(16); height: parent.height - vpx(8)
                RAFocus { on: jumpRow.hot }
            }
            Text {
            id: jumpName
                x: framePad + vpx(8); anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width - x - vpx(14)); elide: Text.ElideRight
                text: modelData.name
                color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(22)
            }
            TapHandler { onTapped: { if (jumpRow.hot) root.closeJump(index); else { jumpList.currentIndex = index; playNav(); } } }
        }
        function helpAction(button) {
            if (button === "accept") { root.closeJump(currentIndex); return true; }
            if (button === "cancel") { root.closeJump(-1); return true; }
            return false;
        }
        Keys.onUpPressed:   { if (currentIndex > 0) { currentIndex--; playNav(); } }
        Keys.onDownPressed: { if (currentIndex < count - 1) { currentIndex++; playNav(); } }
        Keys.onLeftPressed:  {}
        Keys.onRightPressed: {}
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event))      { event.accepted = true; root.closeJump(currentIndex); }
            else if (api.keys.isCancel(event)) { event.accepted = true; root.closeJump(-1); }
            else if (api.keys.isPrevPage(event) || api.keys.isNextPage(event)) {      // the long-list standard: 10 rows
                event.accepted = true;
                var t = Math.max(0, Math.min(count - 1, currentIndex + (api.keys.isNextPage(event) ? 10 : -10)));
                if (t !== currentIndex) { currentIndex = t; playNav(); }
            }
            else if (api.keys.isPageUp(event) || api.keys.isPageDown(event)) {        // LT / RT: first / last
                event.accepted = true;
                var e = api.keys.isPageDown(event) ? count - 1 : 0;
                if (e !== currentIndex) { currentIndex = e; playNav(); }
            }
        }
    }

    RowGrid {
    id: gamegrid

        visible: !groupsGrid && !managePage
        focus: true
        anchors {
            top: toolRow.bottom; topMargin: vpx(24)
            left: parent.left; leftMargin: root.mainX
            right: parent.right; rightMargin: globalMargin
            bottom: parent.bottom   // (build 373: rows run to the edge; bottomReserve keeps focus above the hints)
        }
        bottomReserve: globalMargin + vpx(50)
        model: !gridFlushing ? displayModel : 0
        resolve: getCurrentGame
        // The Games page: a "+" after the games while the list has room
        // (and you aren't searching or picking), as on a group's row.
        extraCells: (shelfPage && pickGroup === "" && !root.searching && root.listIds("goto").length < root.listCap) ? 1 : 0
        extraTile: Component {
            Item {
            id: addCell
                readonly property bool hot: gamegrid.currentIndex === gamegrid.count && gamegrid.focus
                // Rests where the tiles' art rests (they sit scaled inside their cell).
                Rectangle {
                id: addCard
                    anchors { fill: parent; margins: gridBoxArt ? vpx(6) : parent.width * (1 - (addCell.hot ? 1 : hqRestScale)) / 2 }
                    radius: vpx(6)
                    color: addCell.hot ? (menuPal.light ? "#FFFFFF" : "#474747") : root.cardColor
                    Column {
                        anchors.centerIn: parent
                        spacing: vpx(2)
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "+"; color: theme.text; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(44) }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Add games"; color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                    }
                }
                Loader { active: addCell.hot; anchors.fill: addCard; sourceComponent: Component { Item { FocusFrame { anchors.fill: parent; artRadius: vpx(6) } } } }
                TapHandler { onTapped: { if (addCell.hot) root.activateCurrent(); else { gamegrid.forceActiveFocus(); root.zone = "grid"; gamegrid.currentIndex = gamegrid.count; } } }
            }
        }
        currentIndex: currentGameIndex
        columns: gridColumns
        cellWidth:  gridCellW
        cellHeight: gridCellH
        titleMargin: gridTitleMargin
        // Tiles fade in when the page opens, as on the Platform grid. HQ a
        // little longer and eased; base matches the Platform grid exactly.
        populateDuration: hqMode ? 260 : 200
        populateEasing: hqMode ? Easing.OutQuad : Easing.Linear
        // Look-ahead rows, built in the background a few per frame. Tiles
        // born mid-race hold off loading their art (deferArt), so keeping
        // the look-ahead costs no decoding.
        cacheBuffer: gridCellH * (hqMode ? 1.0 : 0.5)
        highlightMoveDuration: root.fastScrolling ? 0 : animMs(200)   // snap while racing; matches the Platform grid at rest

        // Video previews live in the highlight, exactly as on the platform
        // grid. Follows the All Games video setting and the coordinator.
        highlightItem: Component {
            ItemHighlight {
                ownScreen: "allgamesscreen"
                width: gamegrid.cellWidth
                height: gamegrid.cellHeight - gridTitleMargin   // the tile's own height
                game: currentGame
                selected: gamegrid.focus
                boxArt: gridBoxArt
                playVideo: lvVideo !== "No" && !boxArt
                racing: root.fastScrolling
                allowAudio: lvSound === "Yes"   // Library sound (Settings › Previews & sound)
            }
        }

        // currentGame is NOT derived from the index — it's assigned here, or
        // the highlight video and the audio stay on the previous game.
        onCurrentIndexChanged: {
            if (currentIndex !== -1) {
                currentGameIndex = currentIndex;
                // The "+" cell has no game behind it.
                currentGame = currentIndex < count ? getCurrentGame(currentIndex) : null;
                storedAllGamesIndex = currentIndex;
                root.refreshHelpbar();
            }
        }

        // Two tile components, swapped by tile style — the same structure the
        // Platform grid used. Each is created by the row's Repeater: `index`
        // is the COLUMN, `parent` the row (parent.rowIndex); the flat index
        // and the game come from those. The tile is not the view's delegate
        // any more, so nothing here uses GridView attached properties.
        tile: gridBoxArt ? boxTileDelegate : dynamicTileDelegate

        Component {
        id: boxTileDelegate
            BoxArtGridItem {
                readonly property int flatIndex: (parent ? parent.rowIndex : 0) * gridColumns + index
                x: index * gridCellW
                width:  gridCellW
                height: gridCellH - gridTitleMargin
                gameData: gamegrid.gameAt(flatIndex)
                // A row's last cells past the end of the games are empty.
                visible: !!gameData
                selected: flatIndex === gamegrid.currentIndex && gamegrid.focus
                reduceMotion: root.fastScrolling
                deferArt: root.fastScrolling
                onScreen: parent ? parent.onScreen === true : true
                columns: gridColumns
                artStyle: tileStyle
                titleMode: tileTitles
                // The tile's own Keys handler consumes A (when it has focus)
                // and emits this; the page's Keys.onPressed covers the rest.
                onActivate: {
                    if (selected) activateCurrent();
                    else          gamegrid.currentIndex = flatIndex;   // mouse/touch on another tile
                }
                // Mouse hover (Settings > General > Enable mouse hover) moves
                // the selection, as on Home. The tile played its nav sound but
                // the Library never listened, so hover did nothing here.
                onHighlighted: if (!selected) gamegrid.currentIndex = flatIndex
            }
        }
        Component {
        id: dynamicTileDelegate
            DynamicGridItem {
                readonly property int flatIndex: (parent ? parent.rowIndex : 0) * gridColumns + index
                x: index * gridCellW
                width:  gridCellW
                height: gridCellH - gridTitleMargin
                gameData: gamegrid.gameAt(flatIndex)
                visible: !!gameData
                selected: flatIndex === gamegrid.currentIndex && gamegrid.focus
                titleMode: tileTitles
                artMode: tileArt
                showLogo: tileLogo === "Yes"
                systemLogo: root.tileSystemLogo(gameData)
                systemBadge: root.tileSystemBadge(gameData)
                systemName: root.tileSystemName(gameData)
                shelfLabel: root.shelfLabelOf(gameData)
                playVideo: gameData ? (gameData.assets.videoList.length
                           && lvVideo !== "No") : false
                hideLogoOnVideo: gridHideLogo
                ownScreen: "allgamesscreen"
                reduceMotion: root.fastScrolling
                deferArt: root.fastScrolling
                onScreen: parent ? parent.onScreen === true : true
                titleWhilePending: true
                onActivated: {
                    if (selected) activateCurrent();
                    else          gamegrid.currentIndex = flatIndex;
                }
                onHighlighted: if (!selected) gamegrid.currentIndex = flatIndex   // mouse hover
            }
        }

        // Up/Down move a row; Left/Right a tile. Left at the row start and
        // right at its end wrap, matching the list's behaviour.
        // Up: a row up, or up to the toolbar from the top row. Down from the
        // last row wraps to the same column on the first row. Left/Right wrap
        // end-to-end. All mirror the platform grid's feel.
        Keys.onUpPressed: {
            if (gridRepeatBlocked(event)) { event.accepted = true; return; }
            playNav(); noteGridNav();
            if (currentIndex - gridColumns >= 0) currentIndex -= gridColumns;
            else root.focusChrome("tools");          // the top row: up to the toolbar
        }
        Keys.onDownPressed: {
            if (navCount === 0) return;
            if (gridRepeatBlocked(event)) { event.accepted = true; return; }
            playNav(); noteGridNav();
            // Same rule as the Platform grid: "last row" is anything with no
            // full row beneath it (the last row is often partial). From there
            // wrap to the first row in the same column; otherwise step down.
            // navCount: the Games page's "+" counts as a cell.
            var lastRowStart = Math.floor((navCount - 1) / gridColumns) * gridColumns;
            if (currentIndex >= lastRowStart) currentIndex = currentIndex % gridColumns;
            else currentIndex = Math.min(navCount - 1, currentIndex + gridColumns);
        }
        // Left from a row's first tile goes out to the rail, as on Xbox.
        Keys.onLeftPressed: {
            if (gridRepeatBlocked(event)) { event.accepted = true; return; }
            if (navCount === 0 || currentIndex % gridColumns === 0) {
                if (!event.isAutoRepeat) { playNav(); root.railCursor = root.railIndex; root.focusChrome("rail"); }
                return;
            }
            playNav(); noteGridNav();
            currentIndex = currentIndex - 1;
        }
        Keys.onRightPressed: {
            if (navCount === 0) return;
            if (gridRepeatBlocked(event)) { event.accepted = true; return; }
            playNav(); noteGridNav();
            currentIndex = (currentIndex < navCount - 1) ? currentIndex + 1 : 0;
        }
    }

    // Wheel moves the selection (see WheelNav) — a sibling of the grid.
    WheelNav {
        anchors.fill: gamegrid
        view: gamegrid
        columns: gridColumns
        active: !filterOpen && !listPanelOpen && !searching && !sortOpen
        onStepped: function(quiet) { if (!quiet) playNav(); noteGridNav(); }
    }

    // ── Sorting & Filters overlay ─────────────────────────────────────────
    // ── Quick settings panel (Y in list or grid mode) ────────────────────
    // The same idea as the Platform page's per-system panel: this page's rows
    // from Settings, changed on the fly. One panel, two row sets — the list
    // rows or the grid rows, whichever mode is showing. Y again goes on to the
    // full theme settings; B closes.
    //
    // `order` is the row's option string EXACTLY as the Settings page declares
    // it. The Settings page draws a row from "<key>Index" (not from the
    // value), so the index has to be written in ITS order, not the panel's —
    // that was the "panel says Yes, Settings says No" bug: the four "No,Yes"
    // rows were being indexed as "Yes,No".
    property bool listPanelOpen: false
    property int  listRow: 0
    // Rows for the panel. `order` is the option string exactly as the Settings
    // page declares the row (it draws from "<key>Index"); null = no Settings row.
    // (Build 488) Layout: Square, Poster (stored "Tall"), Wide; Box Art on a
    // system only. Tile size replaces Tiles per row, and Box ratio (a system
    // on Box Art) replaces Tile ratio.
    readonly property var tileShapes: ["Square","Tall","Wide"]
    readonly property var sysShapes:  ["Square","Tall","Wide","Box Art"]
    readonly property var tileSizes:  ["Small","Medium","Large"]
    // (Build 490) Box ratio: Auto, then the existing ratio choices (0.25-0.99).
    readonly property var boxRatios:  { var a = ["Auto"]; for (var i = 25; i <= 99; i++) a.push("0." + i); return a; }
    // Games, Apps and Play history write their own keys ("<page> page - <row>"),
    // which have no Settings row (order null); Full library writes the
    // Default layout's keys, with the Index Settings draws them from.
    readonly property bool pageOwn: pagePrefix !== ""
    function pageKey(defaultKey, label) { return pagePrefix !== "" ? pagePrefix + label : defaultKey; }
    readonly property var gridRows: [
        { key: pageKey("Grid Thumbnail", "Tile shape"),         label: "Layout",       opts: tileShapes, order: pageOwn ? null : "Square,Tall,Wide", dflt: allStyle },
        { key: pageKey("Grid Tile size", "Tile size"),          label: "Tile size",    opts: tileSizes, order: pageOwn ? null : "Small,Medium,Large", dflt: allSize },
        { key: pageKey("Grid art", "Tile art"),                 label: "Tile art",     opts: ["Fanart","Screenshot","Boxfront"], order: pageOwn ? null : "Fanart,Screenshot,Boxfront", dflt: allArt },
        { key: pageKey("Grid Game Logo", "Logo on tile"),       label: "Logo on tile", opts: ["Yes","No"], order: pageOwn ? null : "Yes,No", dflt: allLogo },
        { key: pageKey("Grid System badges", "System badges"),  label: "System badges", opts: ["Yes","No"], order: null, dflt: allBadges },   // (build 501) panel only
        { key: pageKey("Systems Tile titles", "Tile titles"),   label: "Tile titles",  opts: ["On focus","Always","Never"], order: pageOwn ? null : "On focus,Always,Never", dflt: allTitles }
    ]
    // A system. Row 0 says whether it follows the Default or has its own; the
    // rest show what it uses either way (`sys` is the per-system row name,
    // `base` what the Default uses). Changing any row gives it its own settings.
    // Every per-system row, whichever view: what makeSysOwn() copies.
    readonly property var sysAllRows: [
        { key: sysKey + " - Tile shape",         sys: "Tile shape",        label: "Layout",        opts: sysShapes, order: null, base: sysStyle },
        { key: sysKey + " - Tile size",          sys: "Tile size",         label: "Tile size",     opts: tileSizes, order: null, base: sysSize },
        { key: sysKey + " - Box ratio",          sys: "Box ratio",         label: "Box ratio",     opts: boxRatios, order: null, base: "Auto" },
        { key: sysKey + " - Tile art",           sys: "Tile art",          label: "Tile art",      opts: ["Fanart","Screenshot","Boxfront"], order: null, base: sysArt },
        { key: sysKey + " - Show logo on tile",  sys: "Show logo on tile", label: "Logo on tile",  opts: ["Yes","No"], order: null, base: sysTileLogo },
        { key: sysKey + " - System badges",      sys: "System badges",     label: "System badges", opts: ["Yes","No"], order: null, base: "No" },   // (build 501) off unless set
        { key: sysKey + " - Game tile titles",   sys: "Game tile titles",  label: "Tile titles",   opts: ["On focus","Always","Never"], order: null, base: sysTitles }
    ]
    function sysRow(name) { for (var i = 0; i < sysAllRows.length; i++) if (sysAllRows[i].sys === name) return sysAllRows[i]; return null; }
    // (Build 446) "Use default" (was "Follow Systems"): the Default layout.
    readonly property var sysOwnRow: ({ key: "__own", label: "Settings", opts: ["Use default","Its own"], order: null, dflt: "Use default" })
    // A system's panel: follow Systems or its own, then the tile rows.
    // (Build 488) Box ratio only while the system is on Box Art.
    readonly property var sysGridPanelRows: [sysOwnRow].concat(
        (tileStyle === "Box Art" ? ["Tile shape","Tile size","Box ratio","Tile art","Show logo on tile","System badges","Game tile titles"]
                                 : ["Tile shape","Tile size","Tile art","Show logo on tile","System badges","Game tile titles"]).map(sysRow))
    // (Build 488) Full library is the Default: its tile rows, no top row.
    readonly property var panelRows: scoped ? sysGridPanelRows : gridRows
    function listValue(row) {
        var e = listEpoch; var r = panelRows[row];
        if (r.key === "__own") return sysOwn() ? "Its own" : "Use default";
        var v = r.sys ? sysPref(r.sys, String(r.base)) : String(r.dflt);
        if (v === "3D Box") v = "Box Art";
        return v === "Box Art" && !r.sys ? "Tall" : v;
    }
    function rowValue(key) {
        for (var i = 0; i < panelRows.length; i++) if (panelRows[i].key === key) return listValue(i);
        return "";
    }
    // Greying, the same rules as Settings.
    function listRowDisabled(row) {
        var e = listEpoch; var r = panelRows[row], k = r.key;
        var label = r.label;
        if (label === "Sound" || label === "Hide logo while it plays" || label === "While it plays, hide") {
            var prev = rowValue(scoped ? sysKey + " - Video preview" : "AllGames Video preview");
            if (prev === "No") return true;
            if (label === "Hide logo while it plays"
                && rowValue(scoped ? sysKey + " - Show logo on tile" : pageKey("Grid Game Logo", "Logo on tile")) === "No") return true;
        }
        if (label === "Tile art" || label === "Logo on tile" || label === "System badges") return tileStyle === "Box Art";
        return false;
    }
    // Writes the value AND the index the Settings page draws its row from.
    function panelWrite(key, v, order) {
        settingsStore.set(key, v);
        if (!order) return;                      // per-system keys: no Settings row
        var oi = order.split(",").indexOf(String(v));
        if (oi >= 0) settingsStore.set(key + "Index", oi);
    }
    // A system following Systems gets its own settings, starting from
    // exactly what it shows now.
    function makeSysOwn() {
        if (sysOwn()) return;
        for (var i = 0; i < sysAllRows.length; i++) {
            var r = sysAllRows[i];
            settingsStore.set(r.key, String(r.base));
        }
        settingsStore.set(sysKey + " - Use theme settings", "No");
    }
    function sysFollow() {
        settingsStore.set(sysKey + " - Use theme settings", "Yes");
        listEpoch++; settingsEpoch++;
    }
    function listCycle(row, dir) {
        if (listRowDisabled(row)) return;
        var r = panelRows[row], opts = r.opts, i = opts.indexOf(listValue(row)); if (i < 0) i = 0;
        var ni = (i + dir + opts.length) % opts.length, v = opts[ni];
        if (r.key === "__own") {
            if (v === "Its own") makeSysOwn(); else settingsStore.set(sysKey + " - Use theme settings", "Yes");
        } else if (r.sys) {
            makeSysOwn();
            settingsStore.set(r.key, v);
            if (r.sys === "Tile art" && v === "Boxfront") settingsStore.set(sysKey + " - Show logo on tile", "No");
        } else {
            panelWrite(r.key, v, r.order);              // (build 488) Full library writes the Default
            // Same rule as Settings: box-front art already carries the name.
            if (r.label === "Tile art" && v === "Boxfront") panelWrite(pageKey("Grid Game Logo", "Logo on tile"), "No", pageOwn ? null : "Yes,No");
        }
        listEpoch++; settingsEpoch++; playNav();
    }
    function listStep(dir) {
        var n = panelRows.length, i = listRow, tries = 0;
        do { i = (i + dir + n) % n; tries++; } while (listRowDisabled(i) && tries < n);
        listRow = i; playNav();
    }

    Rectangle {
    id: listPanel
        visible: listPanelOpen; z: 31
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.66)
        focus: listPanelOpen
        // hoverEnabled + onWheel: tiles under the open panel don't light up or scroll.
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: { listPanelOpen = false; focusGames(); } }
        // ── The panel, Xbox 2023 style ──────────────────────────────────────
        // A charcoal card with a hairline edge; rows are the same cards as
        // Settings (focus ring included); accent caps name each group.
        Rectangle {
        id: ypanel
            anchors.centerIn: parent
            // Xbox pop-up proportions: ~690 px wide at 1080p, 64 px rows.
            width: vpx(460)
            height: Math.min(parent.height - vpx(96), headBlock.height + rowCol.height + vpx(108))
            radius: vpx(6)
            color: menuPal.panel
            border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
            // The wheel steps the panel's rows.
            MouseArea { anchors.fill: parent; onWheel: { wheel.accepted = true; listStep(wheel.angleDelta.y > 0 ? -1 : 1); } }

            Column {
            id: headBlock
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: vpx(28) }
                spacing: vpx(5)
                // (Build 498) A long system name wraps to two lines and then
                // ends in "…", inside the panel: the title had no width, so it
                // ran under the tag and past the panel's edge.
                Row {
                    width: parent.width
                    spacing: vpx(12)
                    Text {
                    id: sheetTitle
                        width: Math.min(implicitWidth, parent.width - (sheetTag.visible ? sheetTag.width + parent.spacing : 0))
                        text: scopedColl ? scopedColl.name : root.pageName; color: menuPal.ink
                        font.family: titleFont.name; font.pixelSize: vpx(26); font.bold: true
                        wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                    }
                    // A system: does it follow Systems or have its own?
                    // (Build 498: it lines up with the title's first line.)
                    Rectangle {
                    id: sheetTag
                        visible: scoped
                        y: Math.max(0, Math.round(sheetTitle.contentHeight / Math.max(1, sheetTitle.lineCount) / 2 - height / 2))
                        readonly property bool own: { var e = listEpoch; return scoped && sysOwn(); }
                        width: tagText.width + vpx(14); height: vpx(19); radius: vpx(3)
                        color: own ? accentA(0.16) : menuPal.card
                        Text {
                        id: tagText
                            anchors.centerIn: parent
                            text: parent.own ? "OWN SETTINGS" : "FOLLOWS SYSTEMS"
                            color: parent.own ? theme.accent : menuPal.dim
                            font { family: subtitleFont.name; pixelSize: vpx(10.5); bold: true; letterSpacing: vpx(1) }
                        }
                    }
                }
                Text {
                    width: parent.width
                    text: { var e = listEpoch;
                            return scoped ? (sysOwn() ? "These change " + (scopedColl ? scopedColl.name : "this system") + " only."
                                                      : "Showing the Default layout, set in Personalization › Games & apps. Change any row to give " + (scopedColl ? scopedColl.name : "this system") + " its own settings.")
                                          : pageOwn ? "These change " + root.pageName + " only. It starts out like Full library."
                                          : "These are the Default layout, also in Personalization › Games & apps: Full library and every system that uses the default."; }
                    color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: vpx(13.5)
                    wrapMode: Text.WordWrap
                }
            }

            // Rows scroll inside the card when they outgrow it; the focus
            // ring sits just outside a row, so the clip leaves room for it.
            Flickable {
            id: rowFlick
                anchors { left: parent.left; right: parent.right; top: headBlock.bottom; bottom: footer.top
                          topMargin: vpx(16) - pad; bottomMargin: vpx(8) - pad; leftMargin: vpx(26) - pad; rightMargin: vpx(26) - pad }
                readonly property real pad: vpx(13)   // the focus frame's reach (FocusFrame.reach), inside the clip
                clip: true; interactive: false
                contentHeight: rowCol.height + pad * 2
                Behavior on contentY { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                function keepRowVisible() {
                    var it = rowRep.itemAt(listRow); if (!it) return;
                    var pad = rowFlick.pad, y = it.y + rowCol.y, h = it.height, maxY = Math.max(0, contentHeight - height);
                    // Show the group name above the first row of a group too.
                    if (y - pad < contentY) contentY = Math.max(0, Math.min(y - pad, maxY));
                    else if (y + h + pad > contentY + height) contentY = Math.min(y + h + pad - height, maxY);
                }
                readonly property int watchRow: listRow
                onWatchRowChanged: keepRowVisible()
                onContentHeightChanged: { contentY = 0; Qt.callLater(keepRowVisible); }   // row set swapped (view flip)
            Column {
            id: rowCol
                x: rowFlick.pad; y: rowFlick.pad
                width: rowFlick.width - rowFlick.pad * 2
                spacing: vpx(5)
                Repeater {
                id: rowRep
                    model: panelRows.length
                    delegate: Item {
                    id: prow
                        readonly property var r: panelRows[index]
                        readonly property bool cur: index === listRow && listPanel.activeFocus
                        readonly property bool dis: { var e = listEpoch; return listRowDisabled(index); }
                        readonly property bool isOwn: r.key === "__own"
                        // Group name above the row that starts a group.
                        readonly property real groupH: r.group ? vpx(30) : 0
                        width: rowCol.width
                        height: groupH + card.height
                        // y of the card itself, for keepRowVisible
                        Text {
                            visible: !!r.group
                            anchors { left: parent.left; leftMargin: vpx(2); bottom: card.top; bottomMargin: vpx(7) }
                            text: (r.group || "").toUpperCase()
                            color: theme.accent
                            font { family: subtitleFont.name; pixelSize: vpx(11.5); bold: true; letterSpacing: vpx(1.2) }
                        }
                        Rectangle {
                        id: card
                            y: prow.groupH
                            width: parent.width
                            height: isOwn ? vpx(52) : vpx(43)
                            radius: vpx(4)
                            color: cur ? menuPal.cardSel : menuPal.card
                            opacity: dis ? 0.38 : 1
                            Column {
                                anchors { left: parent.left; leftMargin: vpx(15); verticalCenter: parent.verticalCenter }
                                spacing: vpx(1)
                                Text { text: r.label; color: menuPal.ink; font.family: subtitleFont.name; font.pixelSize: vpx(16) }
                                Text { visible: isOwn; text: "Use default / Its own"; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: vpx(11.5) }
                            }
                            Row {
                                anchors { right: parent.right; rightMargin: vpx(13); verticalCenter: parent.verticalCenter }
                                spacing: vpx(9)
                                Text { text: "‹"; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: vpx(16); anchors.verticalCenter: parent.verticalCenter }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: { var e = listEpoch; var v = listValue(index); return v === "Yes" ? "On" : v === "No" ? "Off" : v === "Tall" ? "Poster" : v; }
                                    color: menuPal.ink; font.family: subtitleFont.name; font.pixelSize: vpx(15); font.bold: true
                                }
                                Text { text: "›"; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: vpx(16); anchors.verticalCenter: parent.verticalCenter }
                            }
                        }
                        Loader {
                            x: card.x; y: card.y; width: card.width; height: card.height
                            active: prow.cur
                            z: 2
                            sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(4); glowStrength: tileHaloLive ? 0.45 : 0 } }   // glow honours Frame glow
                        }
                        // Mouse: hover picks the row, a click on it changes it.
                        MouseArea {
                            x: card.x; y: card.y; width: card.width; height: card.height
                            hoverEnabled: settings.MouseHover == "Yes"
                            function hoverPick() { if (pointerMoved() && listRow !== index && !prow.dis) { listRow = index; playNav(); } }
                            onEntered: hoverPick()
                            onPositionChanged: hoverPick()   // entered can arrive before the pointer tracker updates (theme.qml pointerMoved); the next nudge counts
                            onClicked: {
                                if (listRow !== index) { listRow = index; playNav(); return; }
                                listCycle(index, 1);
                            }
                            onWheel: { wheel.accepted = true; listStep(wheel.angleDelta.y > 0 ? -1 : 1); }
                        }
                    }
                }
            }
            }

            // Prompts, right-aligned like the Xbox's own; each is clickable.
            Row {
            id: footer
                visible: settings.HideButtonHelp === "No"     // "Hide button help"
                anchors { right: parent.right; rightMargin: vpx(26); bottom: parent.bottom; bottomMargin: vpx(18) }
                spacing: vpx(20)
                Repeater {
                    model: { var e = listEpoch;
                             var m = [];
                             if (scoped && sysOwn()) m.push({ b: "details", t: "Use default" });
                             m.push({ b: "filters", t: "All settings" });
                             return m; }   // no B: everyone knows B goes back
                    delegate: Row {
                        spacing: vpx(7)
                        TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: helpClick(modelData.b) }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(20); height: vpx(20)
                            source: "../assets/images/controller/" + Utils.processButtonArt(modelData.b) + ".png"
                            sourceSize { width: 40; height: 40 }
                            asynchronous: true
                        }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.t; color: menuPal.ink; font.family: subtitleFont.name; font.pixelSize: vpx(14.5) }
                    }
                }
            }
        }
        // Clickable prompts: the same as the keys below.
        function helpAction(button) {
            if (button === "cancel")       { playBack(); listPanelOpen = false; focusGames(); }
            else if (button === "filters") { listPanelOpen = false; settingsScreen(); }
            else if (button === "accept")  listCycle(listRow, 1);
            else if (button === "details") { if (scoped && sysOwn()) { playToggle(); sysFollow(); } }
            return true;
        }
        Keys.onPressed: {
            if (api.keys.isCancel(event) && !event.isAutoRepeat)  { event.accepted = true; playBack(); listPanelOpen = false; focusGames(); return; }
            if (api.keys.isFilters(event) && !event.isAutoRepeat) { event.accepted = true; listPanelOpen = false; settingsScreen(); return; }
            if (api.keys.isAccept(event) && !event.isAutoRepeat)  { event.accepted = true; listCycle(listRow, 1); return; }
            // X on a system with its own settings: back to the Default layout.
            if (api.keys.isDetails(event) && !event.isAutoRepeat) {
                event.accepted = true;
                if (scoped && sysOwn()) { playToggle(); sysFollow(); }
                return;
            }
        }
        Keys.onUpPressed:    listStep(-1)
        Keys.onDownPressed:  listStep(1)
        Keys.onLeftPressed:  listCycle(listRow, -1)
        Keys.onRightPressed: listCycle(listRow, 1)
    }

    // ── Filter: Xbox's flyout from the right ─────────────────────────────
    // Two levels, as on the console. Level 1: CLEAR ALL FILTERS, the
    // categories (Genre ›, Systems ›, Players ›, Rating ›), your own flags,
    // and SURPRISE ME. Level 2: the category's rows, styled like the
    // console's (pills, a tick on the right), with a second panel sliding
    // out to its left that lists everything ticked. Applies live.
    property string filterPage: ""          // "" | "genre" | "systems" | "players" | "rating"
    readonly property var filterItems: {
        var g = [], i;
        if (filterPage === "genre") {
            for (i = 0; i < genreOptions.length; i++) g.push({ kind: "genre", text: genreOptions[i] });
            if (g.length === 0) g.push({ kind: "note", text: "No genres in your metadata" });
            return g;
        }
        if (filterPage === "systems") {
            for (i = 0; i < sortedColl.length; i++) g.push({ kind: "system", text: tabName(sortedColl[i]), v: sortedColl[i] });
            return g;
        }
        if (filterPage === "players")
            return [{ kind: "players", text: "Single player", v: "1" }, { kind: "players", text: "2 or more players", v: "2+" }];
        if (filterPage === "rating") {
            for (i = 0; i < ratingOptions.length; i++) g.push({ kind: "rating", text: ratingOptions[i].text, v: ratingOptions[i].v });
            return g;
        }
        g.push({ kind: "cat", page: "genre",   text: "Genre",   sub: genreSelected.length > 0 ? genreSelected.length + " selected" : "Any" });
        if (!scoped) g.push({ kind: "cat", page: "systems", text: "Systems", sub: systemsPick.length > 0 ? systemsPick.length + " selected" : "All" });
        g.push({ kind: "cat", page: "players", text: "Players", sub: playersPick === "1" ? "Single player" : playersPick === "2+" ? "2 or more" : "Any" },
               { kind: "cat", page: "rating",  text: "Rating",  sub: ratingPick !== "" ? ratingText(ratingPick) : "Any" },
               { kind: "fav",   text: "Favorites" },
               { kind: "never", text: "Never played" },
               { kind: "ra",    text: "On RetroAchievements" },
               { kind: "hidden", text: "Hidden" },
               { kind: "surprise", text: "SURPRISE ME!" });
        return g;
    }
    function filterOn(it) {
        if (it.kind === "genre")   return genreSelected.indexOf(it.text) >= 0;
        if (it.kind === "system")  return systemsPick.indexOf(it.v) >= 0;
        if (it.kind === "players") return playersPick === it.v;
        if (it.kind === "rating")  return ratingPick === it.v;
        if (it.kind === "fav")     return favsOnly;
        if (it.kind === "never")   return neverPlayedOnly;
        if (it.kind === "ra")      return onRaOnly;
        if (it.kind === "hidden")  return hiddenOnly;
        return false;
    }
    // How many picks a category holds (the bubble by its title).
    readonly property int pageCount: filterPage === "genre" ? genreSelected.length : filterPage === "systems" ? systemsPick.length
                                   : filterPage === "players" ? (playersPick !== "" ? 1 : 0) : filterPage === "rating" ? (ratingPick !== "" ? 1 : 0) : 0
    readonly property string filterTitle: filterPage === "genre" ? "Genre" : filterPage === "systems" ? "Systems"
                                      : filterPage === "players" ? "Players" : filterPage === "rating" ? "Rating" : "Filters"
    function filterAccept(i) {
        var it = filterItems[i];
        if (!it || it.kind === "note") return;
        if (it.kind === "cat") { playAccept(); filterPage = it.page; filterRow = 0; return; }
        if (it.kind === "surprise") { surpriseMe(); return; }
        playToggle();
        if (it.kind === "genre")        toggleGenre(it.text);
        else if (it.kind === "system")  toggleSystem(it.v);
        else if (it.kind === "players") playersPick = (playersPick === it.v) ? "" : it.v;
        else if (it.kind === "rating")  ratingPick = (ratingPick === it.v) ? "" : it.v;
        else if (it.kind === "fav")     favsOnly = !favsOnly;
        else if (it.kind === "never")   neverPlayedOnly = !neverPlayedOnly;
        else if (it.kind === "ra")      onRaOnly = !onRaOnly;
        else if (it.kind === "hidden")  hiddenOnly = !hiddenOnly;
        gamesView.currentIndex = 0;
    }
    // Not sure what to play? A random game from what the filters leave,
    // opened straight to its page.
    function surpriseMe() {
        var n = displayModel.count;
        if (n <= 0) { playBack(); return; }
        // (no sound here: the game it opens plays the accept, activateCurrent below)
        var pick = Math.floor(Math.random() * n);
        filterPage = ""; filterOpen = false;
        focusGames();
        gamesView.currentIndex = pick;
        Qt.callLater(function() { gamegrid.positionAtCurrent(ListView.Center); activateCurrent(); });
    }
    function filterStep(dir) {
        var n = filterItems.length, i = filterRow + dir;
        if (i < 0 || i >= n) return;
        filterRow = i; playNav();
    }
    // LT / RT in a long list: the previous / next first letter.
    function filterJumpLetter(dir) {
        var n = filterItems.length; if (n < 2) return;
        var cur = (filterItems[filterRow].text || "").charAt(0).toUpperCase(), i = filterRow;
        if (dir > 0) { while (i < n - 1 && (filterItems[i].text || "").charAt(0).toUpperCase() === cur) i++; }
        else {
            i = Math.max(0, i - 1);
            var l = (filterItems[i].text || "").charAt(0).toUpperCase();
            while (i > 0 && (filterItems[i - 1].text || "").charAt(0).toUpperCase() === l) i--;
        }
        if (i !== filterRow) { filterRow = i; playToggle(); }
    }
    function filterBack() {
        playBack();
        picksFocus = false;
        if (filterPage !== "") {
            var back = filterPage; filterPage = "";
            for (var i = 0; i < filterItems.length; i++) if (filterItems[i].page === back) { filterRow = i; break; }
            return;
        }
        filterOpen = false; focusGames();
    }
    function closeFilters() { playBack(); filterPage = ""; filterOpen = false; picksFocus = false; focusGames(); }
    readonly property bool inCategory: filterPage !== ""
    // The picks panel can take the cursor (Left from the rows): A removes
    // the chip under it, Right or B comes back.
    property bool picksFocus: false
    property int  chipIndex: 0
    readonly property var pickList: {
        var out = [], i;
        for (i = 0; i < genreSelected.length; i++) out.push({ text: genreSelected[i], kind: "genre", v: genreSelected[i] });
        for (i = 0; i < systemsPick.length; i++) out.push({ text: tabName(systemsPick[i]), kind: "system", v: systemsPick[i] });
        if (playersPick !== "") out.push({ text: playersPick === "1" ? "Single player" : "2 or more players", kind: "players" });
        if (ratingPick !== "") out.push({ text: ratingText(ratingPick), kind: "rating" });
        if (favsOnly) out.push({ text: "Favorites", kind: "fav" });
        if (neverPlayedOnly) out.push({ text: "Never played", kind: "never" });
        if (onRaOnly) out.push({ text: "On RetroAchievements", kind: "ra" });
        if (hiddenOnly) out.push({ text: "Hidden", kind: "hidden" });
        return out;
    }
    function removeChip(i) {
        var c = pickList[i]; if (!c) return;
        playToggle();
        if (c.kind === "genre") toggleGenre(c.v);
        else if (c.kind === "system") toggleSystem(c.v);
        else if (c.kind === "players") playersPick = "";
        else if (c.kind === "rating") ratingPick = "";
        else if (c.kind === "fav") favsOnly = false;
        else if (c.kind === "never") neverPlayedOnly = false;
        else if (c.kind === "ra") onRaOnly = false;
        else if (c.kind === "hidden") hiddenOnly = false;
        gamesView.currentIndex = 0;
        if (pickList.length === 0) picksFocus = false;
        else if (chipIndex >= pickList.length) chipIndex = pickList.length - 1;
    }

    Item {
    id: filterPanel
        visible: filterOpen; z: 30
        anchors.fill: parent
        focus: filterOpen
        // The dim over the page; a tap outside closes.
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: closeFilters() } }

        // ── The picks panel: slides out to the left of the flyout inside a
        //    category. "N games · M filters", CLEAR ALL FILTERS, the chips.
        Rectangle {
        id: picksPanel
            anchors { right: flyout.left; top: parent.top; bottom: parent.bottom }
            width: vpx(330)
            color: menuPal.bar
            transform: Translate { x: inCategory ? 0 : picksPanel.width; Behavior on x { NumberAnimation { duration: animMs(200); easing.type: Easing.OutCubic } } }
            visible: opacity > 0
            opacity: inCategory ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: animMs(160) } }
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            Text {
            id: picksHead
                anchors { left: parent.left; leftMargin: vpx(30); top: parent.top; topMargin: vpx(34) }
                text: root.groupDigits(displayModel.count) + (displayModel.count === 1 ? " game" : " games")
                      + " · " + root.filterCount + (root.filterCount === 1 ? " filter" : " filters")
                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(20)
            }
            Rectangle {
            id: picksClear
                anchors { left: parent.left; leftMargin: vpx(30); right: parent.right; rightMargin: vpx(30); top: picksHead.bottom; topMargin: vpx(22) }
                height: vpx(40); radius: vpx(3)
                color: menuPal.card
                opacity: root.filtered ? 1 : 0.45
                Row { anchors.centerIn: parent; spacing: vpx(8)
                    Image { width: vpx(20); height: width; anchors.verticalCenter: parent.verticalCenter
                            source: "../assets/images/controller/" + fpBtnArt("details") + ".png"; sourceSize: Qt.size(hrpx(40), hrpx(40)) }
                    Text { text: "CLEAR ALL FILTERS"; color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(13); font.letterSpacing: 1; anchors.verticalCenter: parent.verticalCenter } }
                MouseArea { anchors.fill: parent; onClicked: { playToggle(); clearAllFilters(); } }
            }
            Flow {
                anchors { left: parent.left; leftMargin: vpx(30); right: parent.right; rightMargin: vpx(30); top: picksClear.bottom; topMargin: vpx(22) }
                spacing: vpx(8)
                Repeater {
                    model: root.pickChips
                    // A chip: its name and an ×. A removes it when the cursor is here.
                    delegate: Rectangle {
                        readonly property bool cur: root.picksFocus && index === root.chipIndex && filterPanel.activeFocus
                        height: vpx(32); width: chipTxt.implicitWidth + vpx(40)
                        radius: vpx(3); color: menuPal.card
                        RAFocus { on: cur }
                        Text {
                        id: chipTxt
                            anchors { left: parent.left; leftMargin: vpx(10); verticalCenter: parent.verticalCenter }
                            text: modelData
                            color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(14)
                        }
                        Text {
                            anchors { right: parent.right; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
                            text: "×"
                            color: menuPal.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(16)
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.removeChip(index) }
                    }
                }
            }
            Text {
                visible: root.filterCount === 0
                anchors { left: parent.left; leftMargin: vpx(30); top: picksClear.bottom; topMargin: vpx(26) }
                text: "Nothing picked yet"
                color: menuPal.ink; opacity: 0.5; font.family: bodyFont.name; font.pixelSize: fpx(14)
            }
            Item {
                visible: false   // no B prompt (everyone knows B goes back)
                anchors { left: parent.left; leftMargin: vpx(30); bottom: parent.bottom; bottomMargin: vpx(28) }
                width: backRow.width; height: backRow.height
                Row {
                id: backRow
                    spacing: vpx(8)
                    Image { width: vpx(22); height: width; anchors.verticalCenter: parent.verticalCenter
                            source: "../assets/images/controller/" + fpBtnArt("cancel") + ".png"; sourceSize: Qt.size(hrpx(44), hrpx(44)) }
                    Text { text: root.picksFocus ? "Back to the list" : "Back"; color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(15); anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea { anchors.fill: parent; onClicked: filterBack() }
            }
            Text {
                visible: inCategory && root.pickList.length > 0 && !root.picksFocus
                anchors { right: parent.right; rightMargin: vpx(30); bottom: parent.bottom; bottomMargin: vpx(32) }
                text: "←  remove a pick"
                color: menuPal.ink; opacity: 0.5; font.family: bodyFont.name; font.pixelSize: fpx(13)
            }
        }

        // ── The flyout: the categories, or one category's rows.
        Rectangle {
        id: flyout
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            width: vpx(430)
            color: menuPal.panel
            transform: Translate { x: filterOpen ? 0 : flyout.width; Behavior on x { NumberAnimation { duration: animMs(180); easing.type: Easing.OutCubic } } }
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom } width: vpx(1); color: menuPal.edge }

            // Title, with the category's pick count in a bubble.
            Row {
            id: flyTitle
                anchors { left: parent.left; leftMargin: vpx(34); top: parent.top; topMargin: vpx(30) }
                spacing: vpx(12)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.filterTitle
                    color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(26)
                }
                Rectangle {
                    visible: inCategory && root.pageCount > 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(vpx(26), bubbleTxt.implicitWidth + vpx(14)); height: vpx(22); radius: vpx(3)
                    color: menuPal.card
                    Text { id: bubbleTxt; anchors.centerIn: parent; text: root.pageCount; color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                }
            }
            Text {
                visible: !inCategory
                anchors { left: parent.left; leftMargin: vpx(34); top: flyTitle.bottom; topMargin: vpx(4) }
                text: root.tabName(systemIndex) + " · " + root.groupDigits(displayModel.count) + " of "
                      + root.groupDigits(systemIndex < 0 ? root.libraryTotal : api.collections.get(systemIndex).games.count) + " match"
                color: menuPal.ink; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(13)
            }
            // Level 1: Clear all filters, above the categories.
            Rectangle {
            id: clearBtn
                visible: !inCategory
                anchors { left: parent.left; leftMargin: vpx(34); right: parent.right; rightMargin: vpx(34); top: flyTitle.bottom; topMargin: vpx(40) }
                height: vpx(40); radius: vpx(3)
                color: menuPal.card
                opacity: root.filtered ? 1 : 0.45
                Row { anchors.centerIn: parent; spacing: vpx(8)
                    Image { width: vpx(20); height: width; anchors.verticalCenter: parent.verticalCenter
                            source: "../assets/images/controller/" + fpBtnArt("details") + ".png"; sourceSize: Qt.size(hrpx(40), hrpx(40)) }
                    Text { text: "CLEAR ALL FILTERS"; color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(13); font.letterSpacing: 1; anchors.verticalCenter: parent.verticalCenter } }
                MouseArea { anchors.fill: parent; onClicked: { playToggle(); clearAllFilters(); } }
            }

            Flickable {
            id: flyList
                // Reaches a little past the rows on every side, so the focus
                // frame and its glow aren't clipped at the edges (FocusFrame.reach).
                readonly property real pad: vpx(13)
                anchors { left: parent.left; right: parent.right; top: inCategory ? flyTitle.bottom : clearBtn.bottom; bottom: flyFoot.top }
                anchors.leftMargin: vpx(34) - pad; anchors.rightMargin: vpx(34) - pad
                anchors.topMargin: (inCategory ? vpx(30) : vpx(14)) - pad
                anchors.bottomMargin: vpx(16) - pad
                contentHeight: flyCol.height + pad * 2
                clip: true
                interactive: false
                function keepRowVisible() {
                    var it = flyRep.itemAt(filterRow); if (!it) return;
                    var y = it.y, h = it.height + pad * 2, maxY = Math.max(0, contentHeight - height);
                    if (y < contentY) contentY = Math.max(0, Math.min(y, maxY));
                    else if (y + h > contentY + height) contentY = Math.min(y + h - height, maxY);
                }
                Behavior on contentY { NumberAnimation { duration: animMs(120) } }
                readonly property int watchRow: filterRow
                onWatchRowChanged: keepRowVisible()
                onContentHeightChanged: { contentY = 0; Qt.callLater(keepRowVisible); }
                Column {
                id: flyCol
                    x: flyList.pad; y: flyList.pad
                    width: flyList.width - flyList.pad * 2
                    spacing: vpx(6)
                    Repeater {
                    id: flyRep
                        model: filterItems.length
                        delegate: Item {
                            readonly property var it: filterItems[index]
                            readonly property bool isNote: it.kind === "note"
                            readonly property bool isCat: it.kind === "cat"
                            readonly property bool isSurprise: it.kind === "surprise"
                            readonly property bool cur: !isNote && index === filterRow && filterPanel.activeFocus
                            readonly property bool on: !isNote && !isCat && !isSurprise && root.filterOn(it)
                            width: flyCol.width
                            // A gap and a line before SURPRISE ME.
                            height: isNote ? vpx(30) : isSurprise ? vpx(44) + vpx(52) : vpx(44)
                            Text {
                                visible: isNote
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                text: it.text
                                color: menuPal.ink; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(14)
                            }
                            Text {
                                visible: isSurprise
                                anchors { left: parent.left; top: parent.top; topMargin: vpx(22) }
                                text: "Not sure what to play?"
                                color: menuPal.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(14)
                            }
                            Rectangle {
                                visible: !isNote
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                height: vpx(44)
                                // Inside a category the rows are pills, as on the console.
                                radius: inCategory ? height / 2 : vpx(3)
                                color: menuPal.card
                                RAFocus { on: cur; radius: inCategory ? height / 2 : vpx(4) }
                                Text {
                                    anchors { left: parent.left; leftMargin: inCategory ? vpx(20) : vpx(14); right: catVal.left; rightMargin: isSurprise ? vpx(14) : vpx(10); verticalCenter: parent.verticalCenter }
                                    horizontalAlignment: isSurprise ? Text.AlignHCenter : Text.AlignLeft
                                    elide: Text.ElideRight
                                    text: it.text
                                    color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: isSurprise ? fpx(13) : fpx(16)
                                    font.letterSpacing: isSurprise ? 1 : 0
                                }
                                // A category's current pick and its chevron; a tick on a picked row.
                                Text {
                                id: catVal
                                    anchors { right: parent.right; rightMargin: isCat ? vpx(30) : vpx(14); verticalCenter: parent.verticalCenter }
                                    text: isCat ? it.sub : ""
                                    color: menuPal.ink; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(14)
                                }
                                Text {
                                    visible: isCat
                                    anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                                    text: "›"
                                    color: menuPal.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(22)
                                }
                                Image {
                                    visible: on
                                    anchors { right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                                    width: vpx(18); height: width
                                    source: "../assets/images/fluent/checkmark_circle.svg"
                                    sourceSize: Qt.size(hrpx(36), hrpx(36))
                                    layer.enabled: whiteBackground
                                    layer.effect: ColorOverlay { color: menuPal.ink }
                                }
                                MouseArea { anchors.fill: parent; onClicked: { filterRow = index; root.filterAccept(index); } }
                            }
                        }
                    }
                }
            }
            // Prompts: B saves and closes (or goes back a level); LT / RT in long lists.
            Item {
            id: flyFoot
                anchors { left: parent.left; leftMargin: vpx(34); right: parent.right; rightMargin: vpx(34); bottom: parent.bottom; bottomMargin: vpx(24) }
                height: vpx(30)
                Text {
                    visible: inCategory && filterItems.length > 8
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: "LT / RT  jump letters"
                    color: menuPal.ink; opacity: 0.55; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
                MouseArea { anchors.fill: parent; onClicked: filterBack() }
            }
        }

        Keys.onUpPressed:    { if (picksFocus) { if (chipIndex > 0) { chipIndex--; playNav(); } } else filterStep(-1); }
        Keys.onDownPressed:  { if (picksFocus) { if (chipIndex < pickList.length - 1) { chipIndex++; playNav(); } } else filterStep(1); }
        Keys.onLeftPressed: {
            event.accepted = true;
            if (picksFocus) { if (chipIndex > 0) { chipIndex--; playNav(); } }
            else if (inCategory && pickList.length > 0) { picksFocus = true; chipIndex = pickList.length - 1; playNav(); }
        }
        Keys.onRightPressed: {
            event.accepted = true;
            if (!picksFocus) return;
            if (chipIndex < pickList.length - 1) { chipIndex++; playNav(); } else { picksFocus = false; playNav(); }
        }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event))        { event.accepted = true; if (picksFocus) removeChip(chipIndex); else filterAccept(filterRow); }
            else if (api.keys.isCancel(event))   { event.accepted = true; if (picksFocus) { picksFocus = false; playBack(); } else filterBack(); }
            else if (api.keys.isDetails(event))  { event.accepted = true; playToggle(); clearAllFilters(); }
            else if (api.keys.isPageUp(event))   { event.accepted = true; if (inCategory) filterJumpLetter(-1); }
            else if (api.keys.isPageDown(event)) { event.accepted = true; if (inCategory) filterJumpLetter(1); }
            else if (api.keys.isFilters(event) || api.keys.isPrevPage(event) || api.keys.isNextPage(event)) event.accepted = true;
        }
        // Mouse back / clickable prompts.
        function helpAction(button) {
            if (button === "cancel")  { filterBack(); return true; }
            if (button === "details") { playToggle(); clearAllFilters(); return true; }
            return false;
        }
    }

    // ── Input ─────────────────────────────────────────────────────────────
    // Directions live on the grid (RowGrid's Keys) and on `chrome` for the
    // rail, tabs and toolbar; the buttons are handled here for both.
    readonly property bool panelUp: filterOpen || listPanelOpen || searching || sortOpen || shelfOpen || removeOpen || naming || jumpOpen
    Keys.onPressed: {
        // A — the tile's own handler opens it; this covers a tile that didn't.
        if (api.keys.isAccept(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (panelUp || !gamesFocused || (!currentGame && !onAddCell())) return;
            activateCurrent();
        }
        // B — back (out of an open group first)
        if (api.keys.isCancel(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (panelUp) return;
            if (pickGroup !== "") endPick();
            else if (groupsPage && groupKey !== "") closeGroup();
            else previousScreen();
        }
        // X — on a tile, its details page; elsewhere, Filter
        if (api.keys.isDetails(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (panelUp) return;
            if ((gamegrid.focus || groupGrid.focus) && currentGame) { detailsCurrent(); return; }
            if (zone === "tools") returnZone = "tools";
            openFilters();
        }
        // Y — Search
        if (api.keys.isFilters(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (!panelUp) openSearch();
        }
        // Start / Menu — the shelf sheet for the highlighted tile
        // Only on a tile (it has More options); elsewhere Start is left to
        // Pegasus' own menu.
        if (event.key === 1048587 && !event.isAutoRepeat) {
            if (panelUp || !(tileHasSheet() || groupHeaderMenu())) return;
            event.accepted = true;
            openShelfSheet();
            return;
        }
        // LT / RT — previous / next letter group
        if (api.keys.isPageUp(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (!panelUp && gamesFocused) { playToggle(); jumpToPrevLetter(); }
        }
        if (api.keys.isPageDown(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (!panelUp && gamesFocused) { playToggle(); jumpToNextLetter(); }
        }
        // LB / RB — previous / next tab, from anywhere on the page
        if ((api.keys.isPrevPage(event) || api.keys.isNextPage(event)) && !event.isAutoRepeat) {
            event.accepted = true;
            if (!panelUp) goTab(tabIndex + (api.keys.isNextPage(event) ? 1 : -1), true);
        }
    }

    // ── Help bar: A Select (Launch on an app), X Filter, Y Search, B Back ──
    ListModel {
        id: allGamesGridHelpModel
        ListElement { name: "Back";     button: "cancel"  }
        ListElement { name: "Search";   button: "filters" }
        ListElement { name: "Filter";   button: "details" }
        ListElement { name: "Select";   button: "accept"  }
    }
    // On a tile: A launches, X details, Start the More Details sheet.
    ListModel {
        id: allGamesTileHelpModel
        ListElement { name: "Back";         button: "cancel"  }
        ListElement { name: "Search";       button: "filters" }
        ListElement { name: "More options"; button: "menu"    }
        ListElement { name: "Game card";    button: "details" }
        ListElement { name: "Launch";       button: "accept"  }
    }

    // True when the highlighted entry is an app Pegasus imported.
    // Derived from the LIST, not from the shared currentGame property.
    //
    // currentGame is assigned imperatively when the proxy model finishes
    // filling, which happens asynchronously and may be after this screen takes
    // focus. If the first row is an imported app the index never changes, so
    // nothing re-triggered and the bar kept the stale value until the cursor
    // moved. Reading currentIndex and count makes this re-evaluate the moment
    // the model populates, whatever the ordering.
    readonly property bool currentIsImportedApp: {
        var idx = gamesView.currentIndex;
        var cnt = gamesView.count;
        if (cnt <= 0 || idx < 0) return false;
        var g = getCurrentGame(idx);
        if (!g || !g.files || g.files.count < 1) return false;
        return (g.files.get(0).path || "").indexOf("android:") === 0;
    }
    function refreshHelpbar() {
        if (!focus) return;
        if (groupAddOpen) { currentHelpbarModel = null; return; }   // (build 392: the page has its own buttons)
        if (managePage) { manageHelpModel.setProperty(1, "name", zone === "mlist" ? manageRows[manageRow].a : "Select");
                          manageHelpModel.setProperty(0, "name", (zone === "mlist" && manageRows[manageRow].x) ? manageRows[manageRow].x : "Back");
                          manageHelpModel.setProperty(0, "button", (zone === "mlist" && manageRows[manageRow].x) ? "details" : "cancel");
                          currentHelpbarModel = manageHelpModel; return; }
        var want = jumpOpen ? jumpHelpModel : pickGroup !== "" ? pickHelpModel
                 : ((zone === "grid" && tileHasSheet()) ? allGamesTileHelpModel
                 : groupsGrid ? groupsHelpModel : allGamesGridHelpModel);
        // Only on a change: a tile step calls this, and a new model rebuilds the bar.
        if (currentHelpbarModel !== want) currentHelpbarModel = want;
    }
    onGroupsGridChanged: refreshHelpbar()
    ListModel {
        id: manageHelpModel
        ListElement { name: "Back";   button: "cancel" }
        ListElement { name: "Select"; button: "accept" }
    }
    onZoneChanged: refreshHelpbar()
    readonly property bool helpHasGame: !!currentGame
    onHelpHasGameChanged: refreshHelpbar()
    ListModel {
        id: groupsHelpModel
        ListElement { name: "Back";  button: "cancel" }
        ListElement { name: "Open";  button: "accept" }
    }
    ListModel {
        id: pickHelpModel
        ListElement { name: "Done";       button: "cancel" }
        ListElement { name: "Search";     button: "filters" }
        ListElement { name: "Add / remove"; button: "accept" }
    }
    // Only fires when crossing between an app and a normal entry, not on every
    // cursor move.
    onCurrentIsImportedAppChanged: refreshHelpbar()

    onFocusChanged: {
        if (focus) {
            // Back on the tiles (returning from Game details, or opening).
            returnZone = "grid";
            focusGames();
            if (!_restoredIndex) restoreSelection(); else settleTimer.restart();
            // Covers focus arriving before the model has populated; once it
            // does, currentIsImportedApp changes and refreshes this again.
            refreshHelpbar();
        }
    }


    // Status cluster (clock / battery / wifi) — the same component and the
    // same ShowClock/ShowBattery/ShowWifi settings as the Platform page.
    StatusCluster { page: "My games & apps";
        anchors.fill: parent
        z: 50
        dark: whiteBackground
    }
}
