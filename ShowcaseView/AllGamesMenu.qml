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
        if (filterOpen || listPanelOpen || searchActive || searching || sortOpen) return false;
        if (button === "accept") {
            if (!gamesFocused) { chromeAccept(); return true; }
            if (currentGame) activateCurrent();
            return true;
        }
        if (button === "details") { openFilters(); return true; }
        if (button === "filters") { openSearch(); return true; }
        return false;
    }

    function mouseBack() {
        if (sortOpen)        { closeSort(); return; }
        if (searching)       { closeSearch(false); return; }
        if (listPanelOpen)   { playBack(); listPanelOpen = false; focusGames(); return; }
        if (searchActive)    { searchActive = false; filterPanel.forceActiveFocus(); return; }
        if (genrePickerOpen) { genrePickerOpen = false; filterPanel.forceActiveFocus(); return; }
        if (filterOpen)      { playBack(); filterOpen = false; focusGames(); return; }
        previousScreen();
    }

    function openFilters() {
        playAccept();
        var fi = sortFields.map(function(f){ return f.key; }).indexOf(sortField);
        filterRow = fi >= 0 ? fi + 2 : 0;
        filterOpen = true;
        searchActive = false;
        genrePickerOpen = false;
        filterPanel.forceActiveFocus();
    }

    // Back to the tiles, or to the toolbar button a panel was opened from:
    // the panels all close through here, so the Filter and View buttons
    // set returnZone and get focus back, as on the console.
    function focusGames() {
        if (returnZone === "tools") { returnZone = "grid"; focusChrome("tools"); return; }
        zone = "grid";
        gamegrid.focus = true;
        refreshHelpbar();
    }
    readonly property bool gamesFocused: gamegrid.focus
    // A on a grid tile. openGame() honours "Added App Launch": imports and
    // apps set to Instant launch straight away, everything else opens details.
    function activateCurrent() {
        if (filterOpen || !currentGame) return;
        activateGame(currentGame, true);       // grid: games open details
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
    // All Games
    readonly property string allStyle:    lv("AllGames Tile Style",      settings.AllGamesTileStyle)
    readonly property string allRatio:    lv("AllGames Tile Ratio",      settings.AllGamesTileRatio)
    readonly property string allArt:      lv("AllGames Tile Art",        settings.AllGamesTileArt)
    readonly property string allLogo:     lv("AllGames Tile Logo",       settings.AllGamesTileLogo)
    readonly property string allColumns:  lv("AllGames Items per row",   settings.AllGamesColumns)
    readonly property string allTitles:   lv("AllGames Tile titles")
    readonly property string allPreview:  lv("AllGames Video preview")
    readonly property string allSound:    lv("All games menu video audio")
    readonly property string allGridHide: lv("AllGames Grid hide logo on video")
    // Systems (the default for every system)
    readonly property string sysStyle:    lv("Grid Thumbnail",           settings.GridThumbnail)
    readonly property string sysRatio:    lv("Grid Ratio",               settings.GridRatio)
    readonly property string sysArt:      lv("Grid art",                 settings.GridArt)
    readonly property string sysTileLogo: lv("Grid Game Logo",           settings.GridGameLogo)
    readonly property string sysColumns:  lv("Number of columns",        settings.GridColumns)
    readonly property string sysTitles:   lv("Systems Tile titles")
    // What this page is showing uses
    readonly property string tileStyle:   scoped ? sysPref("Tile shape",        sysStyle)   : allStyle
    readonly property string tileRatioStr:scoped ? sysPref("Tile ratio",        sysRatio)   : allRatio
    readonly property string tileArt:     scoped ? sysPref("Tile art",          sysArt)     : allArt
    readonly property string tileLogo:    scoped ? sysPref("Show logo on tile", sysTileLogo): allLogo
    readonly property string tileColumns: scoped ? sysPref("Tiles per row",     sysColumns) : allColumns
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
        applyScope(want);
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
    readonly property int tabIndex: Math.max(0, tabColls.indexOf(systemIndex))
    function tabName(collIdx) {
        if (collIdx < 0) return "All games";
        var c = api.collections.get(collIdx);
        return c ? (c.name || c.shortName || "") : "";
    }
    // LB / RB anywhere on the page, or Left / Right on the tab row.
    // wrap: LB / RB go round; the tab row stops at its ends.
    function goTab(i, wrap) {
        var n = tabColls.length;
        if (n === 0) return;
        if (wrap) i = (i + n) % n;
        if (i < 0 || i >= n || i === tabIndex) return;
        if (i > tabIndex) playTabRight(); else playTabLeft();
        if (tabColls[i] >= 0) currentCollectionIndex = tabColls[i];
        applyScope(tabColls[i]);
    }

    // ── Rail, tabs and toolbar focus ─────────────────────────────────────
    // zone: where the cursor is. "grid" is the tiles (gamegrid has focus);
    // the others are drawn by `chrome` below, which takes focus for them.
    property string zone: "grid"            // rail | tabs | tools | grid
    property string returnZone: "grid"      // where a toolbar panel hands back to
    property int toolIndex: 0               // 0 Sort, 1 Filter, 2 View, 3 Search
    // The rail's entries. Only Full library is built so far; the rest are
    // drawn dimmed and the cursor skips them.
    readonly property var railItems: [
        { name: "Games",        icon: "games",   live: false },
        { name: "Apps",         icon: "apps",    live: false },
        { name: "Groups",       icon: "groups",  live: false },
        { name: "Play history", icon: "history", live: false },
        { name: "Full library", icon: "library", live: true },
        { name: "Manage",       icon: "manage",  live: false }
    ]
    readonly property int railIndex: 4
    function focusChrome(z) {
        zone = z;
        chrome.forceActiveFocus();
        refreshHelpbar();
    }
    // A on the rail, a tab or a toolbar button.
    function chromeAccept() {
        if (zone === "rail" || zone === "tabs") { playAccept(); focusGames(); return; }
        if (toolIndex === 0) openSort();
        else if (toolIndex === 1) { returnZone = "tools"; openFilters(); }
        else if (toolIndex === 2) { returnZone = "tools"; openViewPanel(); }
        else openSearch();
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
        zone = "tools"; toolIndex = 3;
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
        if (scoped || gridBoxArt || !g || !g.collections || g.collections.count < 1) return "";
        return systemLogoSource(g.collections.get(0)) || "";
    }
    // The badge plate for that system (assets/images/sysbadge), if any.
    function tileSystemBadge(g) {
        if (scoped || gridBoxArt || !g || !g.collections || g.collections.count < 1) return "";
        var c = g.collections.get(0);
        if (!c || !c.shortName) return "";
        return "../assets/images/sysbadge/" + Utils.processPlatformName(c.shortName) + ".png";
    }

    readonly property int  gridColumns: parseInt(tileColumns) || 5
    readonly property bool gridBoxArt: tileStyle === "Box Art" || tileStyle === "3D Box"
    // Like the Platform grid: when titles are Always, each cell grows so the
    // box-art title beneath the art has somewhere to sit.
    readonly property real gridTitleMargin: tileTitles === "Always" ? vpx(30) : 0
    readonly property real gridCellW: gamegrid.width / gridColumns
    readonly property real gridCellH: {
        var r = parseFloat(tileRatioStr) || 0.66;
        var w = gridCellW;
        var h;
        if      (tileStyle === "Tall")    h = w / r;
        else if (tileStyle === "Square")  h = w;
        // Box Art: a typical box proportion (1.4 tall) scaled by the ratio, the
        // same scheme the Platform grid uses — 0.66 is the neutral value.
        else if (gridBoxArt)              h = w * 1.4 * (r / 0.66);   // Box Art and 3D Box
        else                              h = w * r;    // Wide
        return h + gridTitleMargin;
    }

    // ── Data ──────────────────────────────────────────────────────────────
    ListAllGames {
    id: listAllGames
        max: api.allGames.count
        hideRows: libraryHideRows       // Pegasus copies of your own entries
    }

    // Restores the stored list selection once after a (re)load
    property bool _restoredIndex: false
    function restoreSelection() {
        if (_restoredIndex || displayModel.count <= 0) return;
        _restoredIndex = true;
        var idx = storedAllGamesIndex;
        if (idx < 0) idx = 0;
        if (idx > displayModel.count - 1) idx = displayModel.count - 1;
        gamesView.currentIndex = idx;      // whichever view is showing
        currentGameIndex = idx;
        currentGame = getCurrentGame(idx);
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
    property int    filterRow:   0
    property string nameFilter:   ""
    property bool   searchActive: false   // on-screen keyboard open
    property bool   favsOnly:     false   // Favorites-only toggle (like platform pages)

    // Genre filter — multi-select (empty array = All)
    property var    genreSelected:    []   // list of selected genre strings
    property bool   genrePickerOpen:  false
    property var    genreOptions:     []   // ["All", ...] built lazily & cached
    property int    genrePickerIndex: 0

    // System/platform filter — single-select; switches the proxy's source model
    property string systemFilter:      ""   // display name ("" = All systems)
    property int    systemIndex:       -1   // api.collections index (-1 = All)
    property bool   systemPickerOpen:  false
    property var    systemOptions:     []   // [{name, index}, ...] built lazily
    property int    systemPickerIndex: 0

    function activateSearch() {
        searchActive = true;
        filterKb.page = 0;
        filterKb.shifted = false;
        filterKb.row = 0;
        filterKb.col = 0;
        filterKb.forceActiveFocus();
    }

    property var sortFields: [
        { key: "sortBy",      label: "Title" },
        { key: "lastPlayed",  label: "Last Played" },
        { key: "rating",      label: "Rating" },
        { key: "releaseYear", label: "Release Date" }
    ]

    function selectSort(field) {
        if (sortField === field) {
            sortDir = (sortDir === Qt.AscendingOrder) ? Qt.DescendingOrder : Qt.AscendingOrder;
        } else {
            sortField = field;
            // sensible default direction per field
            sortDir = (field === "lastPlayed" || field === "rating" || field === "favorite")
                      ? Qt.DescendingOrder : Qt.AscendingOrder;
        }
        gamesView.currentIndex = 0;
    }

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
        var arr = Object.keys(set).sort(function(a,b){ return a.toLowerCase().localeCompare(b.toLowerCase()); });
        arr.unshift("All");
        genreOptions = arr;
    }
    function openGenrePicker() {
        if (genreOptions.length === 0) buildGenreOptions();
        var want = (genreSelected.length > 0) ? genreSelected[0] : "All";
        var idx = genreOptions.indexOf(want);
        genrePickerIndex = idx >= 0 ? idx : 0;
        genrePickerOpen = true;
    }
    // Alphabetical letter-jump through the genre picker (mirrors the game list)
    function genreJumpLetter(dir) {
        if (genreOptions.length < 2) return;
        var cur = genrePickerIndex;
        var curL = (genreOptions[cur] || "").charAt(0).toUpperCase();
        if (dir > 0) {
            var i = cur + 1;
            while (i < genreOptions.length && (genreOptions[i] || "").charAt(0).toUpperCase() === curL) i++;
            genrePickerIndex = (i < genreOptions.length) ? i : genreOptions.length - 1;
        } else {
            var j = cur - 1;
            while (j > 0 && (genreOptions[j] || "").charAt(0).toUpperCase() === curL) j--;
            if (j >= 0) {
                var pL = (genreOptions[j] || "").charAt(0).toUpperCase();
                while (j > 0 && (genreOptions[j-1] || "").charAt(0).toUpperCase() === pL) j--;
                genrePickerIndex = j;
            }
        }
    }

    function toggleGenre(g) {
        if (g === "All") { genreSelected = []; gamesView.currentIndex = 0; return; }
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
    function openSystemPicker() {
        if (systemOptions.length === 0) buildSystemOptions();
        var sel = 0;
        for (var i = 0; i < systemOptions.length; i++)
            if (systemOptions[i].index === systemIndex) { sel = i; break; }
        systemPickerIndex = sel;
        systemPickerOpen = true;
    }
    function selectSystem(opt) {
        systemFilter = (opt.index < 0) ? "" : opt.name;
        if (opt.index !== systemIndex) flushGrid();
        systemIndex  = opt.index;
        libraryScope = opt.index;
        gamesView.currentIndex = 0;
        systemPickerOpen = false;
    }
    // Alphabetical letter-jump through the system picker
    function systemJumpLetter(dir) {
        if (systemOptions.length < 2) return;
        var cur = systemPickerIndex;
        var curL = (systemOptions[cur].name || "").charAt(0).toUpperCase();
        if (dir > 0) {
            var i = cur + 1;
            while (i < systemOptions.length && (systemOptions[i].name || "").charAt(0).toUpperCase() === curL) i++;
            systemPickerIndex = (i < systemOptions.length) ? i : systemOptions.length - 1;
        } else {
            var j = cur - 1;
            while (j > 0 && (systemOptions[j].name || "").charAt(0).toUpperCase() === curL) j--;
            if (j >= 0) {
                var pL = (systemOptions[j].name || "").charAt(0).toUpperCase();
                while (j > 0 && (systemOptions[j-1].name || "").charAt(0).toUpperCase() === pL) j--;
                systemPickerIndex = j;
            }
        }
    }

    // Resolve a controller action to its glyph file (assets/images/controller/<hex>.png),
    // matching how ButtonHelpBar maps buttons. Uses if/else (no switch) per QML build quirk.
    function fpBtnArt(action) {
        var bm;
        if      (action === "accept")   bm = api.keys.accept;
        else if (action === "cancel")   bm = api.keys.cancel;
        else if (action === "filters")  bm = api.keys.filters;
        else if (action === "details")  bm = api.keys.details;
        else if (action === "pageUp")   bm = api.keys.pageUp;
        else if (action === "pageDown") bm = api.keys.pageDown;
        else                            bm = api.keys.accept;
        for (var i = 0; i < bm.length; i++) {
            if (bm[i].name().includes("Gamepad")) {
                var v = bm[i].key.toString(16);
                return v.substring(v.length - 1, v.length);
            }
        }
        return "0";
    }

    // Reset every filter/sort back to defaults
    function clearAllFilters() {
        nameFilter  = "";
        genreSelected = [];
        favsOnly    = false;
        systemFilter = "";
        systemIndex  = -1;
        sortField   = "sortBy";
        sortDir     = Qt.AscendingOrder;
        gamesView.currentIndex = 0;
    }

    // ── Display model ─────────────────────────────────────────────────────
    SortFilterProxyModel {
    id: displayModel
        // All systems -> full all-games list; a chosen system -> that collection's games
        sourceModel: systemIndex < 0 ? listAllGames.games : api.collections.get(systemIndex).games
        // By title: A to Z ignoring upper/lower case (see ListCollectionGames)
        sorters: [
            StringSorter {
                roleName: sortField
                caseSensitivity: Qt.CaseInsensitive
                sortOrder: sortDir
                enabled: sortField === "sortBy" || sortField === "title"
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
    readonly property var systemHideRows: hideRowsForCollection(systemIndex)

    function getCurrentGame(idx) {
        var srcIdx = displayModel.mapToSource(idx);
        if (systemIndex < 0) return listAllGames.currentGame(srcIdx);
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

    Component.onCompleted: {
        applyPendingScope();    // Home system tile / Library button / return from a game
        // Grid mode's bar reads "Select" (A opens details); it used to start
        // on the list bar ("Launch") whatever the view.
        currentHelpbarModel     = allGamesGridHelpModel;
        // (A write to the never-declared currentCustomCollection used to sit
        // here; it threw, so nothing below it ever ran.)
        restoreSelection();   // restore the tile we were on (if the model is ready)
    }

    // ── 1. The last row dissolves under the help bar ──────────────────────
    // A fade in the page color over the bottom of the grid, beneath the
    // prompts, so the cut-off row melts away instead of being chopped by
    // "Apps" and "Launch" sitting on tile art.
    Rectangle {
        anchors { left: railPane.right; right: parent.right; bottom: parent.bottom }
        height: helpMargin + vpx(120)
        z: 6
        opacity: gridFadeOpacity    // part of "Background dimming": Off = no fade
        visible: opacity > 0
        gradient: Gradient {
            // Eased: several stops so the fade starts imperceptibly and only
            // becomes solid under the prompts themselves.
            GradientStop { position: 0.0;  color: mainA(0.0)  }
            GradientStop { position: 0.25; color: mainA(0.12) }
            GradientStop { position: 0.5;  color: mainA(0.45) }
            GradientStop { position: 0.75; color: mainA(0.85) }
            GradientStop { position: 1.0;  color: theme.main }
        }
    }

    // ── Content surface ───────────────────────────────────────────────────
    // The page sits on the dimmed surface (Background dimming). Flat
    // rectangles: no texture, no shader. z: -1 keeps it under everything.
    Rectangle {
        anchors.fill: parent
        color: "#000000"; opacity: gridDimOpacity * surfaceShade; visible: opacity > 0; z: -1
    }

    // ── Layout ────────────────────────────────────────────────────────────
    readonly property real railW: vpx(280)
    readonly property real mainX: railW + vpx(36)
    readonly property color cardColor: whiteBackground ? "#ffffff" : "#2e2e2e"
    readonly property color railSel:   whiteBackground ? "#ffffff" : "#2b2b2b"
    readonly property color accentC: theme.accent
    readonly property bool accentIsLight: (0.299 * accentC.r + 0.587 * accentC.g + 0.114 * accentC.b) > 0.6
    readonly property bool filtered: favsOnly || (genreSelected && genreSelected.length > 0)

    // ── Rail ──────────────────────────────────────────────────────────────
    Item {
    id: railPane
        x: 0; y: 0; z: 7
        width: root.railW; height: parent.height
        // A shade deeper than the page, as on the console.
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: whiteBackground ? 0.05 : 0.3 }

        Text {
            x: vpx(40); y: vpx(34)
            text: "My games & apps"
            color: theme.text; opacity: 0.8
            font.family: bodyFont.name; font.pixelSize: fpx(17)
        }
        Column {
            y: vpx(86); width: parent.width
            Repeater {
                model: root.railItems
                // As on the RA pages: an accent plate while the rail has
                // focus, a grey plate with an accent edge otherwise.
                delegate: Item {
                    width: railPane.width
                    height: vpx(44) + (index === 5 ? vpx(29) : 0)    // Manage sits under a divider
                    Rectangle {
                        visible: index === 5
                        x: vpx(30); width: parent.width - vpx(60); y: vpx(14)
                        height: vpx(1); color: theme.text; opacity: 0.15
                    }
                    Rectangle {
                    id: railRow
                        readonly property bool on: index === root.railIndex
                        readonly property bool hot: on && root.zone === "rail" && chrome.activeFocus
                        readonly property color ink: hot ? (root.accentIsLight ? "#111111" : "white") : theme.text
                        anchors.bottom: parent.bottom
                        width: parent.width; height: vpx(44)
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
                            source: "../assets/images/fluent/" + modelData.icon + ".svg"
                        }
                        Text {
                            x: vpx(76); anchors.verticalCenter: parent.verticalCenter
                            text: modelData.name
                            color: railRow.ink
                            font.family: bodyFont.name; font.pixelSize: fpx(17)
                        }
                        Text {
                            visible: railRow.on
                            anchors { right: parent.right; rightMargin: vpx(30); verticalCenter: parent.verticalCenter }
                            text: root.groupDigits(root.libraryTotal)
                            color: railRow.ink; opacity: 0.75
                            font.family: bodyFont.name; font.pixelSize: fpx(15)
                        }
                        TapHandler { enabled: modelData.live; onTapped: { playAccept(); root.focusGames(); } }
                    }
                }
            }
        }

        // Where Xbox shows storage: how much of the library you've played.
        Item {
            // Above the help bar's Apps prompt, which shares this corner.
            anchors { left: parent.left; leftMargin: vpx(40); right: parent.right; rightMargin: vpx(30); bottom: parent.bottom; bottomMargin: helpMargin + vpx(22) }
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
        height: toolRow.y + toolRow.height + vpx(10)
        color: theme.main
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: gridDimOpacity * surfaceShade; visible: opacity > 0 }
    }

    // ── Title and tabs ────────────────────────────────────────────────────
    Text {
    id: pageTitle
        z: 7
        x: root.mainX; y: vpx(24)
        text: "Full library"
        color: theme.text
        font.family: bodyFont.name; font.pixelSize: fpx(30)
    }
    ListView {
    id: tabRow
        // A little wider and taller than the tabs, so the focus frame around
        // the current tab isn't clipped (it used to show as two stray lines).
        readonly property real pad: vpx(12)
        x: root.mainX - pad; y: vpx(74)
        width: parent.width - root.mainX - globalMargin + pad; height: vpx(48)
        z: 7
        orientation: ListView.Horizontal
        spacing: vpx(30)
        interactive: false
        clip: true
        header: Item { width: tabRow.pad; height: 1 }
        model: root.tabColls
        currentIndex: root.tabIndex
        // Keeps the current tab in view when there are more than fit.
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: width * 0.1
        preferredHighlightEnd: width * 0.9
        highlightMoveDuration: animMs(200)
        delegate: Item {
            readonly property bool on: index === root.tabIndex
            readonly property bool hot: on && root.zone === "tabs" && chrome.activeFocus
            width: tabLbl.implicitWidth; height: tabRow.height
            RAFocus {
                on: parent.hot
                anchors { leftMargin: -vpx(10); rightMargin: -vpx(10); topMargin: vpx(2); bottomMargin: vpx(4) }
            }
            Text {
            id: tabLbl
                anchors { top: parent.top; topMargin: vpx(8) }
                text: root.tabName(modelData)
                color: theme.text; opacity: parent.on ? 1 : (root.zone === "tabs" && chrome.activeFocus ? 0.9 : 0.75)
                font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            // The underline marks the tab; it thickens while the row has focus.
            Rectangle {
                visible: parent.on
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: vpx(8) }
                height: vpx(3); color: theme.accent
            }
            TapHandler { onTapped: root.goTab(index, false) }
        }
    }

    // ── Toolbar: Sort, the count, Filter, View, Search ───────────────────
    Item {
    id: toolRow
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
            TapHandler { onTapped: { root.focusChrome("tools"); root.toolIndex = 0; root.openSort(); } }
        }
        Text {
            visible: !root.searching            // the search field takes its place
            anchors { left: sortBox.right; leftMargin: vpx(16); right: filterBtn.left; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideLeft
            text: root.groupDigits(displayModel.count) + (displayModel.count === 1 ? " game" : " games")
                  + (root.filtered ? "  ·  Filter applied" : "")
            color: theme.text; opacity: 0.65
            font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
        Rectangle {
        id: filterBtn
            anchors { right: viewBtn.left; rightMargin: vpx(10) }
            width: filterLbl.implicitWidth + vpx(30); height: parent.height
            color: root.cardColor; radius: vpx(4)
            RAFocus { on: toolRow.hot(1) }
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
            TapHandler { onTapped: { root.focusChrome("tools"); root.toolIndex = 1; root.chromeAccept(); } }
        }
        // View: the tile settings (shape, ratio, per row, art, logo, titles)
        // for this tab, the panel Y used to open.
        Rectangle {
        id: viewBtn
            anchors { right: searchBar.left; rightMargin: searchBar.width > 0 ? vpx(10) : 0 }
            width: parent.height; height: parent.height
            color: root.cardColor; radius: vpx(4)
            RAFocus { on: toolRow.hot(2) }
            RAIcon { anchors.centerIn: parent; size: vpx(20); source: "../assets/images/fluent/apps.svg" }
            TapHandler { onTapped: { root.focusChrome("tools"); root.toolIndex = 2; root.chromeAccept(); } }
        }
        RASearchBar {
        id: searchBar
            anchors { right: searchBtn.left; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
            height: parent.height
            open: root.searching
            query: root.nameFilter
            placeholder: "Search your library"
            maxWidth: Math.min(vpx(520), toolRow.width - sortBox.width - filterBtn.width - viewBtn.width - searchBtn.width - vpx(60))
        }
        Rectangle {
        id: searchBtn
            anchors.right: parent.right
            width: parent.height; height: parent.height
            color: root.searching ? theme.accent : root.cardColor
            radius: vpx(4)
            RAFocus { on: toolRow.hot(3) }
            RAIcon { anchors.centerIn: parent; size: vpx(20); source: "../assets/images/fluent/search.svg" }
            // A dot while a search narrows the tiles.
            Rectangle {
                visible: root.nameFilter !== "" && !root.searching
                anchors { right: parent.right; top: parent.top; margins: vpx(6) }
                width: vpx(8); height: width; radius: width / 2; color: theme.accent
            }
            TapHandler { onTapped: { root.toolIndex = 3; root.openSearch(); } }
        }
        RASortMenu {
            visible: root.sortOpen
            x: sortBox.x; y: 0
            width: sortBox.width
            names: root.sortNames
            index: root.sortPick
            hasFocus: chrome.activeFocus
            onPicked: root.pickSort(i)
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

    // Keys for the rail, the tabs and the toolbar. Holds focus whenever the
    // cursor is on one of them (zone != "grid"); X, Y, LB and RB fall through
    // to the page's handler below.
    Item {
    id: chrome
        Keys.onPressed: {
            if (root.sortOpen) {
                if (event.key === Qt.Key_Up)        { event.accepted = true; if (root.sortPick > 0) { root.sortPick--; playNav(); } }
                else if (event.key === Qt.Key_Down) { event.accepted = true; if (root.sortPick < root.sortOpts.length - 1) { root.sortPick++; playNav(); } }
                else if (api.keys.isAccept(event))  { event.accepted = true; if (!event.isAutoRepeat) root.pickSort(root.sortPick); }
                else if (api.keys.isCancel(event))  { event.accepted = true; if (!event.isAutoRepeat) root.closeSort(); }
                else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) event.accepted = true;
                return;
            }
            if (api.keys.isAccept(event)) { event.accepted = true; if (!event.isAutoRepeat) root.chromeAccept(); return; }
            if (api.keys.isCancel(event)) { event.accepted = true; if (!event.isAutoRepeat) previousScreen(); return; }
            var z = root.zone;
            if (event.key === Qt.Key_Up) {
                event.accepted = true;
                if (z === "tools") { playNav(); root.zone = "tabs"; }
            } else if (event.key === Qt.Key_Down) {
                event.accepted = true;
                if (z === "tabs") { playNav(); root.zone = "tools"; }
                else if (z === "tools") { playNav(); root.focusGames(); }
            } else if (event.key === Qt.Key_Left) {
                event.accepted = true;
                if (z === "tabs") { if (root.tabIndex > 0) root.goTab(root.tabIndex - 1, false); else { playNav(); root.zone = "rail"; } }
                else if (z === "tools") { playNav(); if (root.toolIndex > 0) root.toolIndex--; else root.zone = "rail"; }
            } else if (event.key === Qt.Key_Right) {
                event.accepted = true;
                if (z === "rail") { playNav(); root.focusGames(); }
                else if (z === "tabs") root.goTab(root.tabIndex + 1, false);
                else if (z === "tools" && root.toolIndex < 3) { playNav(); root.toolIndex++; }
            }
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
    RowGrid {
    id: gamegrid

        focus: true
        anchors {
            top: toolRow.bottom; topMargin: vpx(18)
            left: parent.left; leftMargin: root.mainX
            right: parent.right; rightMargin: globalMargin
            bottom: parent.bottom; bottomMargin: globalMargin + helpMargin
        }
        model: !gridFlushing ? displayModel : 0
        resolve: getCurrentGame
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
                currentGame = getCurrentGame(currentIndex);
                storedAllGamesIndex = currentIndex;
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
            if (count === 0) return;
            if (gridRepeatBlocked(event)) { event.accepted = true; return; }
            playNav(); noteGridNav();
            // Same rule as the Platform grid: "last row" is anything with no
            // full row beneath it (the last row is often partial). From there
            // wrap to the first row in the same column; otherwise step down.
            var lastRowStart = Math.floor((count - 1) / gridColumns) * gridColumns;
            if (currentIndex >= lastRowStart) currentIndex = currentIndex % gridColumns;
            else currentIndex = Math.min(count - 1, currentIndex + gridColumns);
        }
        // Left from a row's first tile goes out to the rail, as on Xbox.
        Keys.onLeftPressed: {
            if (gridRepeatBlocked(event)) { event.accepted = true; return; }
            if (count === 0 || currentIndex % gridColumns === 0) {
                if (!event.isAutoRepeat) { playNav(); root.focusChrome("rail"); }
                return;
            }
            playNav(); noteGridNav();
            currentIndex = currentIndex - 1;
        }
        Keys.onRightPressed: {
            if (count === 0) return;
            if (gridRepeatBlocked(event)) { event.accepted = true; return; }
            playNav(); noteGridNav();
            currentIndex = (currentIndex < count - 1) ? currentIndex + 1 : 0;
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
    readonly property var tileShapes: ["Wide","Tall","Square","Box Art","3D Box"]
    // Settings stores the ratio list in a jumbled order (0.66–0.99 first,
    // then 0.25–0.65); the panel steps through it in numeric order and the
    // index lookup below maps back into Settings' order.
    readonly property string ratioOrder: "0.66,0.67,0.68,0.69,0.70,0.71,0.72,0.73,0.74,0.75,0.76,0.77,0.78,0.79,0.80,0.81,0.82,0.83,0.84,0.85,0.86,0.87,0.88,0.89,0.90,0.91,0.92,0.93,0.94,0.95,0.96,0.97,0.98,0.99,0.25,0.26,0.27,0.28,0.29,0.30,0.31,0.32,0.33,0.34,0.35,0.36,0.37,0.38,0.39,0.40,0.41,0.42,0.43,0.44,0.45,0.46,0.47,0.48,0.49,0.50,0.51,0.52,0.53,0.54,0.55,0.56,0.57,0.58,0.59,0.60,0.61,0.62,0.63,0.64,0.65"
    readonly property var ratioOpts: { var a = []; for (var i = 25; i <= 99; i++) a.push("0." + i); return a; }
    readonly property var gridRows: [
        { key: "AllGames Tile Style",     label: "Tile shape",    opts: tileShapes, order: "Wide,Tall,Square,Box Art,3D Box", dflt: allStyle },
        { key: "AllGames Tile Ratio",     label: "Tile ratio",    opts: ratioOpts, order: ratioOrder, dflt: allRatio },
        { key: "AllGames Items per row",  label: "Tiles per row", opts: ["3","4","5","6","7","8"], order: "3,4,5,6,7,8", dflt: allColumns },
        { key: "AllGames Tile Art",       label: "Tile art",      opts: ["Fanart","Screenshot","Boxfront"], order: "Fanart,Screenshot,Boxfront", dflt: allArt },
        { key: "AllGames Tile Logo",      label: "Logo on tile",  opts: ["Yes","No"], order: "Yes,No", dflt: allLogo },
        { key: "AllGames Tile titles",    label: "Tile titles",   opts: ["On focus","Always","Never"], order: "On focus,Always,Never", dflt: allTitles }
    ]
    // A system. Row 0 says whether it follows Systems or has its own; the
    // rest show what it uses either way (`sys` is the per-system row name,
    // `base` what Systems uses). Changing any row gives it its own settings.
    // Every per-system row, whichever view: what makeSysOwn() copies.
    readonly property var sysAllRows: [
        { key: sysKey + " - Tile shape",         sys: "Tile shape",        label: "Tile shape",    opts: tileShapes, order: null, base: sysStyle },
        { key: sysKey + " - Tile ratio",         sys: "Tile ratio",        label: "Tile ratio",    opts: ratioOpts, order: null, base: sysRatio },
        { key: sysKey + " - Tiles per row",      sys: "Tiles per row",     label: "Tiles per row", opts: ["3","4","5","6","7","8"], order: null, base: sysColumns },
        { key: sysKey + " - Tile art",           sys: "Tile art",          label: "Tile art",      opts: ["Fanart","Screenshot","Boxfront"], order: null, base: sysArt },
        { key: sysKey + " - Show logo on tile",  sys: "Show logo on tile", label: "Logo on tile",  opts: ["Yes","No"], order: null, base: sysTileLogo },
        { key: sysKey + " - Game tile titles",   sys: "Game tile titles",  label: "Tile titles",   opts: ["On focus","Always","Never"], order: null, base: sysTitles }
    ]
    function sysRow(name) { for (var i = 0; i < sysAllRows.length; i++) if (sysAllRows[i].sys === name) return sysAllRows[i]; return null; }
    readonly property var sysOwnRow: ({ key: "__own", label: "Settings", opts: ["Follow Systems","Its own"], order: null, dflt: "Follow Systems" })
    // A system's panel: follow Systems or its own, then the tile rows.
    readonly property var sysGridPanelRows: [sysOwnRow].concat(
        ["Tile shape","Tile ratio","Tiles per row","Tile art","Show logo on tile","Game tile titles"].map(sysRow))
    readonly property var panelRows: scoped ? sysGridPanelRows : gridRows
    function listValue(row) {
        var e = listEpoch; var r = panelRows[row];
        if (r.key === "__own") return sysOwn() ? "Its own" : "Follow Systems";
        if (r.sys) return sysPref(r.sys, String(r.base));
        return settingsStore.get(r.key, String(r.dflt));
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
                && rowValue(scoped ? sysKey + " - Show logo on tile" : "AllGames Tile Logo") === "No") return true;
        }
        var shape = rowValue(scoped ? sysKey + " - Tile shape" : "AllGames Tile Style");
        if (label === "Tile art" || label === "Logo on tile") return shape === "Box Art" || shape === "3D Box";
        if (label === "Tile ratio") return shape === "Square";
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
            panelWrite(r.key, v, r.order);
            // Same rule as Settings: box-front art already carries the name.
            if (r.key === "AllGames Tile Art" && v === "Boxfront") panelWrite("AllGames Tile Logo", "No", "Yes,No");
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
                Row {
                    spacing: vpx(12)
                    Text {
                        text: scopedColl ? scopedColl.name : "All Games"; color: menuPal.ink
                        font.family: titleFont.name; font.pixelSize: vpx(26); font.bold: true
                    }
                    // A system: does it follow Systems or have its own?
                    Rectangle {
                        visible: scoped
                        anchors.verticalCenter: parent.verticalCenter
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
                                                      : "Showing what Systems uses. Change any row to give " + (scopedColl ? scopedColl.name : "this system") + " its own settings.")
                                          : "These change All Games only. Systems keep their own."; }
                    color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: vpx(13.5)
                    wrapMode: Text.WordWrap
                }
            }

            // Rows scroll inside the card when they outgrow it; the focus
            // ring sits just outside a row, so the clip leaves room for it.
            Flickable {
            id: rowFlick
                anchors { left: parent.left; right: parent.right; top: headBlock.bottom; bottom: footer.top
                          topMargin: vpx(10); bottomMargin: vpx(8); leftMargin: vpx(20); rightMargin: vpx(20) }
                clip: true; interactive: false
                contentHeight: rowCol.height + vpx(12)
                Behavior on contentY { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                function keepRowVisible() {
                    var it = rowRep.itemAt(listRow); if (!it) return;
                    var pad = vpx(8), y = it.y, h = it.height, maxY = Math.max(0, contentHeight - height);
                    // Show the group name above the first row of a group too.
                    if (y - pad < contentY) contentY = Math.max(0, Math.min(y - pad, maxY));
                    else if (y + h + pad > contentY + height) contentY = Math.min(y + h + pad - height, maxY);
                }
                readonly property int watchRow: listRow
                onWatchRowChanged: keepRowVisible()
                onContentHeightChanged: { contentY = 0; Qt.callLater(keepRowVisible); }   // row set swapped (view flip)
            Column {
            id: rowCol
                x: vpx(6); y: vpx(6)
                width: parent.width - vpx(12)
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
                                Text { visible: isOwn; text: "Follow Systems / Its own"; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: vpx(11.5) }
                            }
                            Row {
                                anchors { right: parent.right; rightMargin: vpx(13); verticalCenter: parent.verticalCenter }
                                spacing: vpx(9)
                                Text { text: "‹"; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: vpx(16); anchors.verticalCenter: parent.verticalCenter }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: { var e = listEpoch; var v = listValue(index); return v === "Yes" ? "On" : v === "No" ? "Off" : v; }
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
                             if (scoped && sysOwn()) m.push({ b: "details", t: "Back to Systems" });
                             m.push({ b: "filters", t: "All settings" });
                             m.push({ b: "cancel",  t: "Back" });
                             return m; }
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
            // X on a system with its own settings: back to following Systems.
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

    Rectangle {
    id: filterPanel
        visible: filterOpen; z: 30
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.78)

        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: { searchActive = false; filterOpen = false; focusGames(); } }

        // Shared on-screen keyboard — same presentation as the RA search:
        // title and text field up top, keys below, its own help prompts.
        VirtualKeyboard {
        id: filterKb

            anchors.centerIn: parent
            z: 60
            visible: searchActive
            focus: searchActive
            title: "Filter by Title"
            text: nameFilter

            onTextEdited: {
                nameFilter = newText;
                gamesView.currentIndex = 0;
            }
            // Focus MUST go back to the panel here — leaving it on a hidden
            // keyboard is what froze input on the way out.
            onAccepted:  { searchActive = false; filterPanel.forceActiveFocus(); }
            onCancelled: { searchActive = false; filterPanel.forceActiveFocus(); }
        }

        Rectangle {
            visible: !searchActive        // keyboard takes over the screen while typing
            anchors.centerIn: parent
            width: vpx(500)
            height: titleTxt.height + fieldCol.height + vpx(60)
            radius: vpx(10)
            color: menuPal.surface
            border.color: theme.accent; border.width: 2

            Text {
            id: titleTxt
                text: "Filters"
                color: menuPal.ink
                font.family: titleFont.name; font.pixelSize: fpx(24); font.bold: true
                anchors { top: parent.top; topMargin: vpx(18); left: parent.left; leftMargin: vpx(24) }
            }

            Column {
            id: fieldCol
                anchors { top: titleTxt.bottom; topMargin: vpx(14); left: parent.left; right: parent.right; leftMargin: vpx(16); rightMargin: vpx(16) }
                spacing: vpx(6)

                // Name row — shows the current search text
                Rectangle {
                    visible: !genrePickerOpen && !systemPickerOpen
                    width: parent.width; height: vpx(52); radius: vpx(6)
                    property bool onRow: filterRow === 0 || searchActive
                    color: onRow ? menuPal.tint : "transparent"

                    Text {
                        anchors { left: parent.left; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                        text: "\uD83D\uDD0D"; font.pixelSize: fpx(15); width: vpx(22)
                        color: menuPal.ink; opacity: parent.onRow ? 1 : 0.6
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(46); right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                        text: searchActive
                              ? (nameFilter === "" ? "Type a name\u2026" : nameFilter)
                              : (nameFilter === "" ? "Name: (no filter)" : "Name: " + nameFilter)
                        color: menuPal.ink
                        opacity: parent.onRow ? 1 : 0.85
                        elide: Text.ElideRight
                        font.family: subtitleFont.name; font.pixelSize: fpx(20); font.bold: parent.onRow
                    }
                    MouseArea { anchors.fill: parent; onClicked: { filterRow = 0; activateSearch(); } }
                }

                // Genre row — opens the genre picker
                Rectangle {
                    visible: !searchActive && !genrePickerOpen && !systemPickerOpen
                    width: parent.width; height: vpx(52); radius: vpx(6)
                    property bool onRow: filterRow === 1
                    color: onRow ? menuPal.tint : "transparent"

                    Text {
                        anchors { left: parent.left; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                        text: "\u2630"; font.pixelSize: fpx(15); width: vpx(22)
                        color: menuPal.ink; opacity: parent.onRow ? 1 : 0.6
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(46); right: arrow.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                        text: genreSelected.length === 0 ? "Genre: All"
                             : genreSelected.length === 1 ? "Genre: " + genreSelected[0]
                             : "Genre: " + genreSelected.length + " selected"
                        color: menuPal.ink
                        opacity: parent.onRow ? 1 : 0.85
                        elide: Text.ElideRight
                        font.family: subtitleFont.name; font.pixelSize: fpx(20); font.bold: parent.onRow
                    }
                    Text {
                        id: arrow
                        anchors { right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                        text: "\u25B8"; color: menuPal.ink
                        opacity: parent.onRow ? 1 : 0.6; font.pixelSize: fpx(18)
                    }
                    MouseArea { anchors.fill: parent; onClicked: { filterRow = 1; openGenrePicker(); } }
                }

                // Genre picker (scrollable list of available genres)
                ListView {
                    visible: genrePickerOpen
                    width: parent.width
                    height: vpx(300)
                    clip: true
                    model: genreOptions
                    currentIndex: genrePickerIndex
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                    delegate: Rectangle {
                        width: ListView.view.width; height: vpx(42); radius: vpx(4)
                        property bool onRow: index === genrePickerIndex
                        property bool isSel: modelData === "All" ? genreSelected.length === 0
                                                                 : genreSelected.indexOf(modelData) >= 0
                        color: onRow ? menuPal.tint : "transparent"
                        Text {
                            anchors { left: parent.left; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                            text: isSel ? "\u2713" : "  "
                            color: menuPal.ink; font.pixelSize: fpx(15); font.bold: true; width: vpx(22)
                        }
                        Text {
                            anchors { left: parent.left; leftMargin: vpx(46); right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                            text: modelData
                            color: menuPal.ink
                            opacity: onRow ? 1 : 0.85
                            elide: Text.ElideRight
                            font.family: subtitleFont.name; font.pixelSize: fpx(19); font.bold: onRow || isSel
                        }
                        MouseArea { anchors.fill: parent; onClicked: { genrePickerIndex = index; toggleGenre(modelData); } }
                    }
                }

                // System row — opens the system picker
                Rectangle {
                    visible: !searchActive && !genrePickerOpen && !systemPickerOpen
                    width: parent.width; height: vpx(52); radius: vpx(6)
                    property bool onRow: filterRow === 2
                    color: onRow ? menuPal.tint : "transparent"

                    Text {
                        anchors { left: parent.left; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                        text: "\u25A4"; font.pixelSize: fpx(15); width: vpx(22)
                        color: menuPal.ink; opacity: parent.onRow ? 1 : 0.6
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(46); right: sysArrow.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                        text: systemIndex < 0 ? "System: ALL" : "System: " + systemFilter
                        color: menuPal.ink
                        opacity: parent.onRow ? 1 : 0.85
                        elide: Text.ElideRight
                        font.family: subtitleFont.name; font.pixelSize: fpx(20); font.bold: parent.onRow
                    }
                    Text {
                        id: sysArrow
                        anchors { right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                        text: "\u25B8"; color: menuPal.ink
                        opacity: parent.onRow ? 1 : 0.6; font.pixelSize: fpx(18)
                    }
                    MouseArea { anchors.fill: parent; onClicked: { filterRow = 2; openSystemPicker(); } }
                }

                // System picker (scrollable list of platforms)
                ListView {
                    visible: systemPickerOpen
                    width: parent.width
                    height: vpx(300)
                    clip: true
                    model: systemOptions
                    currentIndex: systemPickerIndex
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                    delegate: Rectangle {
                        width: ListView.view.width; height: vpx(42); radius: vpx(4)
                        property bool onRow: index === systemPickerIndex
                        property bool isSel: modelData.index === systemIndex
                        color: onRow ? menuPal.tint : "transparent"
                        Text {
                            anchors { left: parent.left; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                            text: isSel ? "\u2713" : "  "
                            color: menuPal.ink; font.pixelSize: fpx(15); font.bold: true; width: vpx(22)
                        }
                        Text {
                            anchors { left: parent.left; leftMargin: vpx(46); right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                            text: modelData.name
                            color: menuPal.ink
                            opacity: onRow ? 1 : 0.85
                            elide: Text.ElideRight
                            font.family: subtitleFont.name; font.pixelSize: fpx(19); font.bold: onRow || isSel
                        }
                        MouseArea { anchors.fill: parent; onClicked: { systemPickerIndex = index; selectSystem(modelData); } }
                    }
                }

                // Sort fields (shown when neither the keyboard nor genre picker is open)
                Column {
                    visible: !searchActive && !genrePickerOpen && !systemPickerOpen
                    width: parent.width
                    spacing: vpx(6)

                    Repeater {
                        model: sortFields
                        Rectangle {
                            width: parent.width; height: vpx(48); radius: vpx(6)
                            property bool active: sortField === modelData.key
                            property bool onRow:  filterRow === index + 3
                            color: onRow ? menuPal.tint : "transparent"

                            Text {
                                anchors { left: parent.left; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                                text: active ? (sortDir === Qt.AscendingOrder ? "\u25B2" : "\u25BC") : "  "
                                color: menuPal.ink; font.pixelSize: fpx(16); font.bold: true
                                width: vpx(22)
                            }
                            Text {
                                anchors { left: parent.left; leftMargin: vpx(46); verticalCenter: parent.verticalCenter }
                                text: modelData.label
                                color: menuPal.ink
                                opacity: active ? 1 : 0.85
                                font.family: subtitleFont.name; font.pixelSize: fpx(20); font.bold: active
                            }
                            MouseArea { anchors.fill: parent; onClicked: { filterRow = index + 3; selectSort(modelData.key); } }
                        }
                    }
                }

                // Favorites-only toggle
                Column {
                    visible: !searchActive && !genrePickerOpen && !systemPickerOpen
                    width: parent.width
                    spacing: vpx(6)

                    // Favorites only
                    Rectangle {
                        width: parent.width; height: vpx(48); radius: vpx(6)
                        property bool onRow: filterRow === sortFields.length + 3
                        color: onRow ? menuPal.tint : "transparent"
                        Text {
                            anchors { left: parent.left; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                            text: favsOnly ? "\u2713" : "  "
                            color: menuPal.ink; font.pixelSize: fpx(16); font.bold: true
                            width: vpx(22)
                        }
                        Text {
                            anchors { left: parent.left; leftMargin: vpx(46); verticalCenter: parent.verticalCenter }
                            text: "Favorites only"
                            color: menuPal.ink
                            opacity: favsOnly ? 1 : 0.85
                            font.family: subtitleFont.name; font.pixelSize: fpx(20); font.bold: favsOnly
                        }
                        MouseArea { anchors.fill: parent; onClicked: { filterRow = sortFields.length + 3; favsOnly = !favsOnly; gamesView.currentIndex = 0; } }
                    }
                }

            }

            // Button-icon hint bar — swaps prompts per context (search / genre / sort)
            Row {
                visible: !searchActive     // the keyboard draws its own prompts
                anchors { bottom: parent.bottom; bottomMargin: vpx(12); right: parent.right; rightMargin: vpx(20) }
                spacing: vpx(22)

                Repeater {
                    model: searchActive    ? [ {a:"accept",t:"Type"}, {a:"details",t:"Delete"}, {a:"filters",t:"Done"}, {a:"cancel",t:"Close"} ]
                         : genrePickerOpen  ? [ {a:"accept",t:"Toggle"}, {a:"cancel",t:"Done"} ]
                         : systemPickerOpen ? [ {a:"accept",t:"Select"}, {a:"cancel",t:"Back"} ]
                         :                    [ {a:"accept",t:"Select"}, {a:"details",t:"Clear all"}, {a:"cancel",t:"Close"} ]
                    delegate: Row {
                        TapHandler { gesturePolicy: TapHandler.WithinBounds; onTapped: helpClick(modelData.a) }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        spacing: vpx(7)
                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            source: "../assets/images/controller/" + fpBtnArt(modelData.a) + ".png"
                            width: vpx(26); height: vpx(26)
                            asynchronous: true; smooth: true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.t
                            color: menuPal.ink; opacity: 0.55
                            font.family: subtitleFont.name; font.pixelSize: fpx(15)
                        }
                    }
                }
            }
        }

        Keys.onUpPressed: {
            playNav();
            if (searchActive) { }
            else if (genrePickerOpen) { if (genrePickerIndex > 0) genrePickerIndex--; }
            else if (systemPickerOpen) { if (systemPickerIndex > 0) systemPickerIndex--; }
            else if (filterRow > 0) filterRow--;
        }
        Keys.onDownPressed: {
            playNav();
            if (searchActive) { }
            else if (genrePickerOpen) { if (genrePickerIndex < genreOptions.length - 1) genrePickerIndex++; }
            else if (systemPickerOpen) { if (systemPickerIndex < systemOptions.length - 1) systemPickerIndex++; }
            else if (filterRow < sortFields.length + 3) filterRow++;
        }
        Keys.onLeftPressed: {
            playNav();
            if (searchActive) { }
            else if (genrePickerOpen) genrePickerIndex = Math.max(0, genrePickerIndex - 10);
            else if (systemPickerOpen) systemPickerIndex = Math.max(0, systemPickerIndex - 10);
        }
        Keys.onRightPressed: {
            playNav();
            if (searchActive) { }
            else if (genrePickerOpen) genrePickerIndex = Math.min(genreOptions.length - 1, genrePickerIndex + 10);
            else if (systemPickerOpen) systemPickerIndex = Math.min(systemOptions.length - 1, systemPickerIndex + 10);
        }
        Keys.onPressed: {
            // While searching the VirtualKeyboard holds focus and handles its
            // own input, so nothing here should run.
            if (searchActive) return;
            if (genrePickerOpen) {
                if (api.keys.isPageDown(event) && !event.isAutoRepeat) { event.accepted = true; playToggle(); genreJumpLetter(1);  return; }
                if (api.keys.isPageUp(event)   && !event.isAutoRepeat) { event.accepted = true; playToggle(); genreJumpLetter(-1); return; }
                if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; playAccept(); toggleGenre(genreOptions[genrePickerIndex]); }
                if (api.keys.isCancel(event) && !event.isAutoRepeat) { event.accepted = true; playBack(); genrePickerOpen = false; }
                if (api.keys.isDetails(event) && !event.isAutoRepeat) { event.accepted = true; playAccept(); genrePickerOpen = false; }
                return;
            }
            if (systemPickerOpen) {
                if (api.keys.isPageDown(event) && !event.isAutoRepeat) { event.accepted = true; playToggle(); systemJumpLetter(1);  return; }
                if (api.keys.isPageUp(event)   && !event.isAutoRepeat) { event.accepted = true; playToggle(); systemJumpLetter(-1); return; }
                if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; playAccept(); selectSystem(systemOptions[systemPickerIndex]); }
                if (api.keys.isCancel(event) && !event.isAutoRepeat) { event.accepted = true; playBack(); systemPickerOpen = false; }
                if (api.keys.isDetails(event) && !event.isAutoRepeat) { event.accepted = true; playBack(); systemPickerOpen = false; }
                return;
            }
            if (api.keys.isAccept(event) && !event.isAutoRepeat) {
                event.accepted = true; filterAccept();
            }
            if (api.keys.isCancel(event) && !event.isAutoRepeat) {
                event.accepted = true; playBack(); filterOpen = false; focusGames();
            }
            if (api.keys.isDetails(event) && !event.isAutoRepeat) {
                event.accepted = true; playToggle(); clearAllFilters();
            }
        }
        // A on a filter row.
        function filterAccept() {
            playAccept();
            if (filterRow === 0) activateSearch();
            else if (filterRow === 1) openGenrePicker();
            else if (filterRow === 2) openSystemPicker();
            else if (filterRow <= sortFields.length + 2) selectSort(sortFields[filterRow - 3].key);
            else if (filterRow === sortFields.length + 3) { favsOnly = !favsOnly; gamesView.currentIndex = 0; }
        }
        // Clickable prompts: the same branches as the keys above.
        function helpAction(button) {
            if (searchActive) return false;
            if (genrePickerOpen) {
                if (button === "accept")       { playAccept(); toggleGenre(genreOptions[genrePickerIndex]); }
                else if (button === "cancel")  { playBack(); genrePickerOpen = false; }
                else if (button === "details") { playAccept(); genrePickerOpen = false; }
                return true;
            }
            if (systemPickerOpen) {
                if (button === "accept") { playAccept(); selectSystem(systemOptions[systemPickerIndex]); }
                else if (button === "cancel" || button === "details") { playBack(); systemPickerOpen = false; }
                return true;
            }
            if (button === "accept")       filterAccept();
            else if (button === "cancel")  { playBack(); filterOpen = false; focusGames(); }
            else if (button === "details") { playToggle(); clearAllFilters(); }
            return true;
        }
    }

    // ── Input ─────────────────────────────────────────────────────────────
    // Directions live on the grid (RowGrid's Keys) and on `chrome` for the
    // rail, tabs and toolbar; the buttons are handled here for both.
    readonly property bool panelUp: filterOpen || listPanelOpen || searching || sortOpen
    Keys.onPressed: {
        // A — the tile's own handler opens it; this covers a tile that didn't.
        if (api.keys.isAccept(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (panelUp || !currentGame || !gamesFocused) return;
            activateCurrent();
        }
        // B — back
        if (api.keys.isCancel(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (!panelUp) previousScreen();
        }
        // X — Filter
        if (api.keys.isDetails(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (panelUp) return;
            if (zone === "tools") returnZone = "tools";
            openFilters();
        }
        // Y — Search
        if (api.keys.isFilters(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (!panelUp) openSearch();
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
    ListModel {
        id: allGamesGridAppHelpModel
        ListElement { name: "Back";     button: "cancel"  }
        ListElement { name: "Search";   button: "filters" }
        ListElement { name: "Filter";   button: "details" }
        ListElement { name: "Launch";   button: "accept"  }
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
        currentHelpbarModel = (currentIsImportedApp && zone === "grid") ? allGamesGridAppHelpModel : allGamesGridHelpModel;
    }
    // Only fires when crossing between an app and a normal entry, not on every
    // cursor move.
    onCurrentIsImportedAppChanged: refreshHelpbar()

    onFocusChanged: {
        if (focus) {
            // Back on the tiles (returning from Game details, or opening).
            returnZone = "grid";
            focusGames();
            // Covers focus arriving before the model has populated; once it
            // does, currentIsImportedApp changes and refreshes this again.
            refreshHelpbar();
        }
    }

    // Status cluster (clock / battery / wifi) — the same component and the
    // same ShowClock/ShowBattery/ShowWifi settings as the Platform page.
    StatusCluster {
        anchors.fill: parent
        z: 50
        dark: whiteBackground
    }
}
