// XBSX-Experience – RAGamingTab.qml
// The Gaming tab of the RetroAchievements page, after the Xbox Series
// achievements page: a left rail, quick buttons, Sort and Filter, and every
// game you've played as a card with its progress. Mastered games (RA's 100%
// in hardcore) wear the Mythic-style frame (RAMythicFrame.qml).
//
// Data: cheevosData.raLibrary (CheevosData.loadLibrary). The list is a JS
// array rebuilt only when the library, Sort or Filter changes, never per row.
//
// Toolbar, as on the console: the sort (a drop-down), its direction, then on
// the right "Filter applied" (only when a filter is on), Filter (a pop-up:
// RAFilterDialog with this tab's columns) and Search, which slides a search
// bar out over the right of the toolbar with the on-screen keyboard; the
// list narrows to matching titles as you type.
//
// Focus, top to bottom: quick buttons -> the toolbar -> the game list.
// Up/Down move between them, Left/Right inside a row, A presses. Left from
// the start of a row reaches the rail (Achievements / Leaderboards), where
// Up/Down switch views and Right goes back.
//
// Leaderboards: your games (most recent first); A on one lists its
// leaderboards with the #1 and your entry, A on a leaderboard opens its top
// 100 (RALeaderboardPanel), B steps back out.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../Global"

FocusScope {
id: tab

    // Up at the very top: the page moves focus up onto the tab row.
    signal exitUp()

    // ── Sort / Filter state ──────────────────────────────────────────────
    // The console's names and order, with RA's Total points where it has
    // Gamerscore (points per game load the first time it's picked:
    // CheevosData.loadGamePoints).
    // "Closest to mastery" (once a quick button on the row above): the
    // highest percent first among games that aren't finished; finished ones
    // after them. "Last played" is also "recently unlocked": a game's last
    // unlock where the source gives it.
    readonly property var sortNames:   ["Last played", "Name", "Completion percentage", "Total points", "Achievements unlocked", "Closest to mastery"]
    property int sortIndex:   0
    // Descending: newest / highest / Z-A / most first. Each sort starts in
    // its natural direction (Title A-Z, the rest descending).
    property bool descending: true
    // Filters (the pop-up's columns): status and mode.
    readonly property var filterColumns: [
        { title: "Status", keys: ["all", "progress", "mythic", "beaten", "unbeaten"],
          names: ["All", "In progress", "Mythic", "Beaten", "Not beaten"] },
        { title: "Mode", keys: ["all", "hardcore", "softcore"],
          names: ["All", "Hardcore", "Softcore only"] },
        { title: "Sets", keys: ["all", "subsets"],
          names: ["All", "Has subsets"] }
    ]
    property var filters: ["all", "all", "all"]
    readonly property bool filtered: filters[0] !== "all" || filters[1] !== "all" || filters[2] !== "all"
    // Subsets: needs every console's RA list (CheevosData.scanSubsets), so
    // it's read the first time the filter is picked.
    onFiltersChanged: {
        if (filters[2] === "subsets" && cheevosData.subsetScan === 0) {
            var seen = {}, ids = [], m = cheevosData.raLibrary;
            for (var i = 0; i < m.count; i++) { var c = m.get(i).ConsoleID; if (c > 0 && !seen[c]) { seen[c] = true; ids.push(c); } }
            cheevosData.scanSubsets(ids);
        }
        rebuild();
    }
    property string query: ""
    property var games: []

    // ── Source: All · RetroAchievements · Steam (SteamData.qml) ──────────
    // All merges both lists by your latest unlock, each card with a small
    // source badge. Without RA it starts on Steam; a source that isn't set
    // up shows how, and A opens its settings.
    readonly property bool raOn: cheevosData.raUserName !== ""
    readonly property bool steamOn: steamData.configured
    readonly property bool xboxOn: xboxData.configured
    readonly property var sourceKeys: ["all", "ra", "steam", "xbox"]
    readonly property var sourceNames: ["All", "RetroAchievements", "Steam", "Xbox"]
    property string source: raOn ? "all" : steamOn ? "steam" : xboxOn ? "xbox" : "steam"
    onSourceChanged: {
        rebuildSoon();          // (source is first worked out inside a binding that reads `games`)
        if (source === "all" || source === "steam") steamData.loadOverview();
        if (source === "all" || source === "xbox") xboxData.loadOverview();
    }
    // The source isn't set up: the list shows how (and A opens Settings).
    readonly property bool howTo: (source === "ra" && !raOn) || (source === "steam" && !steamOn) || (source === "xbox" && !xboxOn)
    function openSourceSettings() {
        // (settingsScreen plays the accept)
        settingsStartPage = source === "steam" ? "Steam" : source === "xbox" ? "Xbox" : "Retro Achievements";
        settingsScreen();
    }
    // A Steam game in the list's shape (RA's GetUserCompletionProgress row).
    function steamRow(g) {
        var done = g.total > 0 && g.unlocked >= g.total;
        return { "Source": "steam", "AppID": g.appid, "GameID": 0, "Title": g.name, "ConsoleName": "Steam", "ConsoleID": 0,
                 "ImageIcon": "", "Art": "https://cdn.cloudflare.steamstatic.com/steam/apps/" + g.appid + "/library_600x900_2x.jpg",
                 "Header": "https://cdn.cloudflare.steamstatic.com/steam/apps/" + g.appid + "/header.jpg", "Icon": g.icon,
                 // (build 390: the list's art, a wide background with no logo, and the logo on its own)
                 "Hero": "https://cdn.cloudflare.steamstatic.com/steam/apps/" + g.appid + "/library_hero.jpg",
                 "LogoArt": "https://cdn.cloudflare.steamstatic.com/steam/apps/" + g.appid + "/logo.png",
                 "MaxPossible": g.total, "NumAwarded": g.unlocked, "NumAwardedHardcore": 0,
                 "Award": done ? "perfect" : "", "AwardDate": "", "LastUnlockMs": g.lastUnlock || g.lastPlayed,
                 "Progress": g.total > 0 ? g.unlocked / g.total : 0, "Playtime": g.playtime };
    }
    // An Xbox title (XboxData) in the same shape. Xbox's title history often
    // says 0 achievements in total, so its percent is the Gamerscore's.
    function xboxRow(g) {
        var done = g.gsTotal > 0 && g.gs >= g.gsTotal;
        return { "Source": "xbox", "TitleID": g.titleId, "GameID": 0, "Title": g.name, "ConsoleName": g.v === 1 ? "Xbox 360" : "Xbox", "ConsoleID": 0,
                 "ImageIcon": "", "Art": xboxData.webImg(g.image, 600), "Icon": xboxData.webImg(g.image, 600),
                 "MaxPossible": g.total, "NumAwarded": g.unlocked, "NumAwardedHardcore": 0, "Gs": g.gs, "GsTotal": g.gsTotal, "Pct": g.pct,
                 "Award": done ? "perfect" : "", "AwardDate": "", "LastUnlockMs": g.lastPlayed,
                 "Progress": g.pct / 100 };
    }
    function lastMs(g) {
        if (g.Source === "xbox") return g.LastUnlockMs || 0;
        if (g.Source === "steam") return g.LastUnlockMs || 0;
        var t = Date.parse(g.LastUnlock); return isNaN(t) ? 0 : t;
    }

    // The row: the sources. (Its quick buttons moved: "Closest to mastery"
    // is a sort, Mythic a filter under Status.)
    readonly property var chips: sourceNames
    // Settings › Retro Achievements › Game art on the Gaming page.
    readonly property bool fanartArt: { var e = settingsEpoch; return settingsStore.get("RA game art") === "Fanart + logo"; }   // default: Fanart + logo (theme.qml)
    // Mythic (the frame and star), each service by its own rule. RA: the
    // "mastered" award RA reports (Hardcore, core set; kept when the set
    // grows; never a subset). Steam and Xbox rows: "perfect", every
    // achievement of the game's list as it is now. RA's Casual "completed"
    // is its own award, shown as a label, never Mythic.
    function isMythic(g) { return g.Award === "perfect" || cheevosData.isMastered(g); }
    function applyChip(i) { source = sourceKeys[i]; }
    function setSort(i) { sortIndex = i; descending = i !== 1; }          // Name starts A-Z

    function isBeaten(g) { return g.Award === "beaten-hardcore" || g.Award === "beaten-softcore" || g.Award === "completed" || g.Award === "mastered" || isMythic(g); }
    function keep(g, q) {
        switch (filters[0]) {
        case "progress": if (isMythic(g) || g.Progress >= 1) return false; break;
        case "mythic":   if (!isMythic(g)) return false; break;
        case "beaten":   if (!isBeaten(g)) return false; break;
        case "unbeaten": if (isBeaten(g)) return false; break;
        }
        // Hardcore / softcore and subsets are RA's: a Steam game has neither.
        if (filters[1] !== "all" && (g.Source === "steam" || g.Source === "xbox")) return false;
        if (filters[1] === "hardcore" && !(g.NumAwardedHardcore > 0)) return false;
        if (filters[1] === "softcore" && g.NumAwardedHardcore > 0) return false;
        if (filters[2] === "subsets" && (g.Source === "steam" || g.Source === "xbox")) return false;
        if (filters[2] === "subsets") {
            // A subset you've played is its own entry; a base game counts
            // when its console's list has a subset for it.
            if (cheevosData.subsetBaseKey(g.Title) === "") {
                var b = cheevosData.subsetBases[g.ConsoleID];
                if (!b || !b[cheevosData.titleKey(g.Title)]) return false;
            }
        }
        return q === "" || cheevosData.titleKey(g.Title).indexOf(q) >= 0;
    }
    function rebuild() {
        var m = cheevosData.raLibrary, out = [], q = query !== "" ? cheevosData.titleKey(query) : "";
        if ((source === "all" || source === "ra") && raOn)
            for (var i = 0; i < m.count; i++) { var g = m.get(i); if (keep(g, q)) out.push(g); }
        if ((source === "all" || source === "xbox") && xboxOn) {
            var xg = xboxData.games;
            for (var xi = 0; xi < xg.length; xi++) { var xr = xboxRow(xg[xi]); if (keep(xr, q)) out.push(xr); }
        }
        if ((source === "all" || source === "steam") && steamOn) {
            var sg = steamData.games;
            for (var si = 0; si < sg.length; si++) {
                if (!(sg[si].total > 0) && sg[si].known) continue;
                var r = steamRow(sg[si]); if (keep(r, q)) out.push(r);
            }
        }
        // Written descending; ascending is the same comparison turned round.
        var d = descending ? 1 : -1, cmp;
        switch (sortIndex) {
        case 1:  cmp = function(a, b) { return String(b.Title).localeCompare(String(a.Title)); }; break;
        case 2:  cmp = function(a, b) { return b.Progress - a.Progress || b.NumAwarded - a.NumAwarded; }; break;
        case 3:  var gp = cheevosData.gamePoints, gs = cheevosData.gamePointsSoft;
                 cmp = function(a, b) { return (gp[b.GameID] || 0) - (gp[a.GameID] || 0) || (gs[b.GameID] || 0) - (gs[a.GameID] || 0); }; break;
        case 4:  cmp = function(a, b) { return b.NumAwarded - a.NumAwarded; }; break;
        case 5:  cmp = function(a, b) {
                     var da = tab.isMythic(a) || a.Progress >= 1 ? 1 : 0, db = tab.isMythic(b) || b.Progress >= 1 ? 1 : 0;
                     return (da - db) || (b.Progress - a.Progress) || (b.NumAwarded - a.NumAwarded);
                 }; break;
        default: cmp = function(a, b) { return tab.lastMs(b) - tab.lastMs(a); };
        }
        out.sort(function(a, b) { return d * cmp(a, b); });
        games = out;
        list.currentIndex = 0;
        // Leaderboards: every game, most recent first.
        var all = [];
        for (var j = 0; j < m.count; j++) all.push(m.get(j));
        all.sort(function(a, b) { return String(b.LastUnlock).localeCompare(String(a.LastUnlock)); });
        lbGames = all;
    }

    // ── Leaderboards state ───────────────────────────────────────────────
    property var lbGames: []
    property int lbLevel: 0        // 0 your games, 1 the picked game's leaderboards
    property var lbGame: null
    property int lbGameIndex: 0
    property int lbBoardIndex: 0
    readonly property var lbBoards: lbGame && cheevosData.leaderboardsFor === parseInt(lbGame.GameID) ? cheevosData.leaderboards : []
    function openLbGame() {
        if (lbGameIndex < 0 || lbGameIndex >= lbGames.length) return;
        playAccept();
        lbGame = lbGames[lbGameIndex];
        lbBoardIndex = 0;
        cheevosData.loadLeaderboards(parseInt(lbGame.GameID));
        lbLevel = 1;
    }
    function openBoard() {
        if (lbBoardIndex < 0 || lbBoardIndex >= lbBoards.length) return;
        boardPanel.open(lbBoards[lbBoardIndex]);
    }
    function lbBack() { lbLevel = 0; playBack(); }
    // For the page's help bar (AchievementsView): "board" while the top 100
    // is open, "boards" on a game's leaderboards, "games" on the game list.
    readonly property string helpState: profileCard.shown ? "keyboard"       // (a profile shows no prompts: the page's state for none)
        : boardPanel.visible ? "board"
        : gsOpen && !railFocus ? "keyboard"      // the Gamerscore leaderboard shows no prompts (the page's state for none)
        : filterDlg.visible ? (filterDlg.col === filterDlg.applyCol ? "filtersApply" : "filters")
        : sortMenuOpen ? "menu" : searching ? "keyboard"
        : (railIndex === 1 && !railFocus) ? (lbLevel === 1 ? "boards" : "games") : ""
    function helpAction(b) {
        if (filterDlg.visible) {
            if (b === "accept") filterDlg.accept(); else if (b === "cancel") filterDlg.close(false);
            return true;
        }
        if (sortMenuOpen) {
            if (b === "accept") pickSort(); else if (b === "cancel") { sortMenuOpen = false; playBack(); }
            return true;
        }
        if (searching) return true;
        if (profileCard.visible) { if (b === "cancel") profileCard.close(); else if (b === "accept") profileCard.activate(); return true; }
        if (gsOpen && !railFocus) {
            if (b === "accept") openGsProfile(); else return false;
            return true;
        }
        if (boardPanel.visible) {
            if (b === "cancel") boardPanel.close();
            return true;
        }
        if (railIndex === 1 && !railFocus) {
            if (b === "cancel" && lbLevel === 1) { lbBack(); return true; }
            if (b === "accept") { if (lbLevel === 0) openLbGame(); else openBoard(); return true; }
        }
        return false;
    }
    onSortIndexChanged: { if (sortIndex === 3) cheevosData.loadGamePoints(); rebuild(); }
    onDescendingChanged: rebuild()
    onQueryChanged:      rebuild()
    Connections {
        target: cheevosData
        onLibraryLoadedChanged: if (cheevosData.libraryLoaded) tab.rebuild()
        onSubsetBasesChanged: if (tab.filters[2] === "subsets") tab.rebuild()
        onGamePointsChanged: if (tab.sortIndex === 3) tab.rebuild()
    }
    // Xbox's list, as a binding (a Connections on xboxData didn't hear
    // gamesRev change on Pegasus: the list stayed empty on first load).
    readonly property int xboxRev: xboxData.gamesRev
    // (deferred: these can fire while a binding that reads `games` is being
    // worked out, and rebuilding there and then was a binding loop)
    function rebuildSoon() { Qt.callLater(rebuild); }
    onXboxRevChanged: if (source === "all" || source === "xbox") rebuildSoon()
    onXboxOnChanged: rebuildSoon()
    Connections {
        target: steamData
        onGamesRevChanged: if (tab.source !== "ra") tab.rebuildSoon()
        onConfiguredChanged: tab.rebuildSoon()
    }
    Connections {
        target: cheevosData
        onRaUserNameChanged: { if (!tab.raOn && tab.source !== "steam") tab.source = "steam"; tab.rebuild(); }
    }
    Component.onCompleted: if (cheevosData.libraryLoaded) rebuild()

    // ── Colors (cards follow the background: dark on Dark, white on Light)
    readonly property color cardColor: whiteBackground ? "#ffffff" : "#303030"
    readonly property color railSel:   whiteBackground ? "#ffffff" : "#2b2b2b"
    readonly property color cAccent:   theme.accent
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }

    // ── Focus zones ──────────────────────────────────────────────────────
    property int zone: 2          // 0 quick buttons, 1 Sort/Filter, 2 list
    property int chipIndex: 0
    property int toolIndex: 0     // 0 Sort, 1 direction, 2 Filter, 3 Search
    readonly property int toolCount: 4
    // The sort drop-down (opened from the sort box).
    property bool sortMenuOpen: false
    property int sortMenuIndex: 0
    function openSortMenu() { sortMenuIndex = sortIndex; sortMenuOpen = true; playAccept(); }
    function pickSort() { sortMenuOpen = false; playAccept(); if (sortMenuIndex !== sortIndex) setSort(sortMenuIndex); }
    // Search: the bar slides out while the keyboard is up.
    property bool searching: false
    function openSearch() { searching = true; playAccept(); }
    function closeSearch() { searching = false; tab.forceActiveFocus(); }
    // The page's header folds up (RAHeader.collapsed) while you search, while a
    // search narrows the list, or once you've scrolled past the first game
    // (or leaderboard); it unfolds again at the top.
    readonly property bool compactHeader: searching || query !== ""
        || (railIndex === 0 && zone === 2 && list.currentIndex > 0)
        || (railIndex === 1 && !gsMode && (lbLevel === 1 ? lbBoardIndex > 0 : lbGameIndex > 0))
        || (gsOpen && !railFocus && !gsBoard.atTop)
    // The keyboard's suggestions while searching: the first four matching
    // titles (what fits the strip), in the list's order.
    readonly property var suggestions: {
        if (!searching || query === "") return [];
        var out = [];
        for (var i = 0; i < games.length && out.length < 4; i++)
            if (out.indexOf(games[i].Title) < 0 && games[i].Title !== query) out.push(games[i].Title);
        return out;
    }
    // From Welcome's "Search games": straight into the search bar.
    function startSearch() {
        railIndex = 0; railFocus = false; zone = 1; toolIndex = 3;
        Qt.callLater(openSearch);
    }
    function openFilters() { filterDlg.open(filters); }
    function pressTool() {
        if (toolIndex === 0) openSortMenu();
        else if (toolIndex === 1) { descending = !descending; playToggle(); }
        else if (toolIndex === 2) openFilters();
        else openSearch();
    }
    // Xbox picked: Leaderboards is the Gamerscore leaderboard (RAGamerscoreBoard),
    // and with Xbox not set up there is none (the list keeps its how-to).
    readonly property bool gsMode: source === "xbox" && xboxOn
    readonly property bool gsOpen: gsMode && railIndex === 1
    readonly property var railNames: source === "xbox" ? (xboxOn ? ["Achievements", "Gamerscore leaderboard"] : ["Achievements"]) : ["Achievements", "Leaderboards"]
    onRailNamesChanged: if (railIndex >= railNames.length) railIndex = 0
    property int railIndex: 0
    onRailIndexChanged: if (gsOpen) gsBoard.place()
    // A row of a friend's profile (opened from the board) was opened: the
    // page opens it, and B there comes back to the profile (AchievementsView, "board").
    signal profileUnlockOpened(var item)
    signal profileGameOpened(var game)
    function openGsProfile() {
        var r = gsBoard.current;
        if (!r || r.me) return;                 // (your own row opens nothing)
        xboxData.loadActivity(false);           // their unlocks, as Social reads them (kept 5 minutes)
        profileCard.open({ source: "xbox", id: r.id, user: r.name });
    }
    function hideProfile() { profileCard.hide(); }
    property bool railFocus: false
    readonly property bool accentIsLight: (0.299 * cAccent.r + 0.587 * cAccent.g + 0.114 * cAccent.b) > 0.62
    readonly property bool popupOpen: boardPanel.visible || profileCard.visible || filterDlg.visible || searching
    // (back from a game a profile opened: the profile is still up, and takes the keys again)
    onActiveFocusChanged: if (activeFocus && profileCard.shown) profileCard.forceActiveFocus(); else if (activeFocus && !popupOpen) list.forceActiveFocus()

    // ── Left rail ────────────────────────────────────────────────────────
    Item {
    id: rail
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: vpx(322)
        Column {
            y: vpx(41); width: parent.width
            Repeater {
                model: tab.railNames
                delegate: Rectangle {
                    readonly property bool on: index === tab.railIndex
                    readonly property bool hot: on && tab.railFocus && tab.activeFocus
                    width: rail.width; height: vpx(42)
                    color: hot ? Qt.lighter(theme.accent, 1.28) : (on ? tab.railSel : "transparent")      // focused: the bright accent, as the tab pill
                    readonly property color ink: hot ? (tab.accentIsLight ? "#111111" : "white") : theme.text
                    Rectangle {
                        visible: parent.on && !parent.hot
                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                        width: vpx(5); color: theme.accent
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(74); verticalCenter: parent.verticalCenter }
                        text: modelData
                        color: parent.ink; opacity: parent.on ? 1 : 0.8
                        font.family: bodyFont.name
                        font.pixelSize: fpx(17)
                    }
                    TapHandler { onTapped: { tab.railIndex = index; tab.railFocus = true; tab.forceActiveFocus(); playNav(); } }
                }
            }
        }
    }
    Rectangle {
        anchors { left: rail.right; top: parent.top; bottom: parent.bottom }
        width: vpx(1); color: theme.text; opacity: 0.12
    }

    // ── Quick buttons, Sort and Filter ───────────────────────────────────
    Item {
    id: content
        visible: tab.railIndex === 0
        anchors { left: rail.right; leftMargin: vpx(46); right: parent.right; rightMargin: vpx(45); top: parent.top; bottom: parent.bottom }

        Row {
        id: chipRow
            y: vpx(22)
            spacing: vpx(12)
            Repeater {
                model: tab.chips
                // The sources first (the one shown filled in your color),
                // a gap, then the quick buttons.
                delegate: Item {
                    width: chip.width; height: chip.height
                Rectangle {
                id: chip
                    readonly property bool hot: tab.zone === 0 && tab.chipIndex === index && tab.activeFocus && !tab.railFocus
                    readonly property bool picked: tab.sourceKeys[index] === tab.source
                    // The four buttons are equal and together span what the
                    // console's three quick buttons do: about 62 % of the list.
                    width: Math.max(vpx(96), Math.floor((content.width * 0.62 - chipRow.spacing * (tab.chips.length - 1)) / Math.max(1, tab.chips.length)))
                    height: vpx(44)
                    color: picked ? theme.accent : tab.cardColor
                    radius: vpx(4)
                    RAFocus { on: parent.hot }
                    Row {
                    id: chipRow2
                        anchors.centerIn: parent
                        spacing: vpx(10)
                        // Your logo file when there is one, else the placeholder.
                        SourceLogo { id: chipLogo; key: tab.sourceKeys[index]; size: vpx(22); allowWide: true; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            // A logo that carries its own wordmark needs no label.
                            // RetroAchievements: its lettermark alone, when you supplied one.
                            visible: !chipLogo.showsWordmark
                                     && !(tab.sourceKeys[index] === "ra" && chipLogo.custom !== "")
                            text: modelData
                            color: chip.picked ? (tab.accentIsLight ? "#111111" : "white") : theme.text
                            font.family: bodyFont.name
                            font.pixelSize: fpx(17)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    TapHandler { onTapped: { tab.chipIndex = index; tab.applyChip(index); playAccept(); } }
                }
                }
            }
        }

        Item {
        id: toolRow
            anchors { left: parent.left; right: parent.right }
            y: vpx(77); height: vpx(42)
            // The sort: a drop-down of the four orders.
            Rectangle {
            id: sortBox
                readonly property bool hot: tab.zone === 1 && tab.toolIndex === 0 && tab.activeFocus && !tab.railFocus && !tab.sortMenuOpen
                width: vpx(330); height: parent.height
                color: tab.cardColor
                radius: vpx(4)
                RAFocus { on: sortBox.hot }
                Text {
                    anchors { left: parent.left; leftMargin: vpx(14); right: sortChevron.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: tab.sortNames[tab.sortIndex]
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
                }
                RAIcon {
                id: sortChevron
                    anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                    source: "../assets/images/fluent/chevron_down.svg"
                }
                TapHandler { onTapped: { tab.zone = 1; tab.toolIndex = 0; tab.forceActiveFocus(); tab.openSortMenu(); } }
            }
            // Its direction.
            Rectangle {
            id: dirBtn
                readonly property bool hot: tab.zone === 1 && tab.toolIndex === 1 && tab.activeFocus && !tab.railFocus
                anchors { left: sortBox.right; leftMargin: vpx(10) }
                width: parent.height; height: parent.height
                color: tab.cardColor
                radius: vpx(4)
                RAFocus { on: dirBtn.hot }
                RAIcon {
                    anchors.centerIn: parent
                    size: vpx(20)
                    source: "../assets/images/fluent/" + (tab.descending ? "arrow_sort_down" : "arrow_sort_up") + ".svg"
                }
                TapHandler { onTapped: { tab.zone = 1; tab.toolIndex = 1; tab.forceActiveFocus(); tab.descending = !tab.descending; playToggle(); } }
            }
            Text {
                visible: !tab.searching            // the search bar takes its place
                anchors { left: dirBtn.right; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                text: tab.games.length + (tab.games.length === 1 ? " game" : " games")
                      + (tab.query !== "" ? "  \u00B7  \u201C" + tab.query + "\u201D" : "")
                color: theme.text; opacity: 0.6
                font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
            // Right: [Filter applied] [Filter] [Search]
            Text {
                visible: tab.filtered
                anchors { right: filterBox.left; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                text: "Filter applied"
                color: theme.text; opacity: 0.6
                font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            Rectangle {
            id: filterBox
                readonly property bool hot: tab.zone === 1 && tab.toolIndex === 2 && tab.activeFocus && !tab.railFocus
                anchors { right: searchBtn.left; rightMargin: vpx(10) }
                width: filterRow.implicitWidth + vpx(32); height: parent.height
                color: tab.cardColor
                radius: vpx(4)
                RAFocus { on: filterBox.hot }
                Row {
                id: filterRow
                    anchors.centerIn: parent
                    spacing: vpx(8)
                    RAIcon { source: "../assets/images/fluent/filter.svg"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Filter"; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                }
                TapHandler { onTapped: { tab.zone = 1; tab.toolIndex = 2; tab.forceActiveFocus(); tab.openFilters(); } }
            }
            Rectangle {
            id: searchBtn
                readonly property bool hot: tab.zone === 1 && tab.toolIndex === 3 && tab.activeFocus && !tab.railFocus && !tab.searching
                anchors.right: parent.right
                width: parent.height; height: parent.height
                color: tab.searching ? theme.accent : tab.cardColor
                radius: vpx(4)
                RAFocus { on: searchBtn.hot }
                RAIcon { anchors.centerIn: parent; size: vpx(20); source: "../assets/images/fluent/search_list.svg" }
                // A dot while a search narrows the list.
                Rectangle {
                    visible: tab.query !== "" && !tab.searching
                    anchors { right: parent.right; top: parent.top; margins: vpx(6) }
                    width: vpx(8); height: width; radius: width / 2
                    color: theme.accent
                }
                TapHandler { onTapped: { tab.zone = 1; tab.toolIndex = 3; tab.forceActiveFocus(); tab.openSearch(); } }
            }
            // The search bar slides out of the Search button, over Filter,
            // and stops short of the sort-direction button.
            RASearchBar {
            id: searchBar
                anchors { right: searchBtn.left; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
                height: parent.height
                z: 2
                open: tab.searching
                query: tab.query
                placeholder: "Search games"
                maxWidth: Math.min(vpx(560), searchBtn.x - vpx(10) - (dirBtn.x + dirBtn.width + vpx(16)))
            }
        }

        // The sort drop-down, under the sort box.
        RASortMenu {
        id: sortMenu
            visible: tab.sortMenuOpen
            // Centred on the sort box, as on the console (it reaches up over
            // the quick buttons).
            x: sortBox.x; y: Math.max(0, toolRow.y + toolRow.height / 2 - height / 2)
            width: sortBox.width
            names: tab.sortNames
            index: tab.sortMenuIndex
            hasFocus: tab.activeFocus
            onPicked: { tab.sortMenuIndex = i; tab.pickSort(); }
        }

        // ── The games ────────────────────────────────────────────────────
        ListView {
        id: list
            // Clipped so scrolled cards don't slide over Sort/Filter; the
            // padding keeps the focus outline and the frame glow inside.
            // The tab's Keys do all moves (keyNavigationEnabled off).
            // Padding = the focus frame's reach (gap + ring + glow), so the
            // clip never cuts it; the list runs to the bottom of the screen (its
            // bottom padding clears the prompt pill).
            anchors { left: parent.left; leftMargin: -vpx(14); right: parent.right; rightMargin: -vpx(14); top: parent.top; topMargin: vpx(117); bottom: parent.bottom }
            leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
            model: tab.games
            spacing: vpx(14)          // = the top padding, so no sliver of the card above shows
            clip: true
            keyNavigationEnabled: false
            cacheBuffer: vpx(300)
            focus: tab.zone === 2
            highlightMoveDuration: 120
            // The focused card sits in the top slot while scrolling, so the
            // card above is always fully out of view (no sliver in the padding).
            preferredHighlightBegin: vpx(14)
            preferredHighlightEnd: vpx(14) + vpx(150)
            highlightRangeMode: ListView.StrictlyEnforceRange
            // (no click from currentIndex: rebuild() moves it too, when the
            // games arrive. The click is played where a key or a tap moves it.)

            // Not set up: how, and a button to its settings (zone 2 = the button).
            Column {
                visible: tab.howTo
                anchors { top: parent.top; topMargin: vpx(40); horizontalCenter: parent.horizontalCenter }
                width: Math.min(parent.width - vpx(60), vpx(720))
                spacing: vpx(18)
                Text {
                    width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                    text: tab.source === "xbox"
                        ? "See your Xbox achievements here, beside RetroAchievements and Steam.\n\nGet a free API key at xbl.io (sign in with your Microsoft account, verify your phone), then PASTE it in Settings \u203A Account \u203A Xbox \u203A OpenXBL API key."
                        : tab.source === "steam"
                        ? "See your Steam achievements here, beside RetroAchievements.\n\nGet a Steam Web API key at steamcommunity.com/dev/apikey, then enter it and your Steam profile in Settings \u203A Account \u203A Steam. Your profile's Game details must be Public."
                        : "Sign in to RetroAchievements to see your RA games here.\n\nEnter your username and Web API key (retroachievements.org/settings) in Settings \u203A Account \u203A Sign-in & security."
                    color: theme.text; opacity: 0.8
                    font.family: bodyFont.name; font.pixelSize: fpx(17)
                }
                Rectangle {
                id: howBtn
                    readonly property bool hot: tab.zone === 2 && tab.activeFocus && !tab.railFocus && !tab.popupOpen
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: howRow.implicitWidth + vpx(40); height: vpx(46)
                    radius: vpx(4); color: tab.cardColor
                    RAFocus { on: howBtn.hot }
                    Row {
                    id: howRow
                        anchors.centerIn: parent; spacing: vpx(10)
                        RAIcon { size: vpx(20); anchors.verticalCenter: parent.verticalCenter; source: "../assets/images/fluent/settings.svg" }
                        Text { text: tab.source === "steam" ? "Steam settings" : tab.source === "xbox" ? "Xbox settings" : "RetroAchievements settings"; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(17) }
                    }
                    TapHandler { onTapped: tab.openSourceSettings() }
                }
            }
            Text {
                anchors { top: parent.top; topMargin: vpx(30); horizontalCenter: parent.horizontalCenter }
                visible: tab.games.length === 0 && !tab.howTo
                width: parent.width - vpx(60); wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                text: (tab.source === "xbox" && xboxData.overviewState === 1) ? "Reading your Xbox games..."
                    : (tab.source === "xbox" && xboxData.overviewNote !== "") ? xboxData.overviewNote
                    : (tab.source === "steam" && steamData.overviewState === 1) ? "Reading your Steam games\u2026"
                    : (tab.source === "steam" && steamData.overviewState === 3) ? steamData.overviewNote
                    : cheevosData.libraryLoading ? "Loading your games…"
                    : (tab.filters[2] === "subsets" && cheevosData.subsetScan === 1) ? "Checking RetroAchievements for subsets…"
                    : (cheevosData.libraryLoaded ? "No games here" : (cheevosData.statusText || "No games yet"))
                color: theme.text; opacity: 0.55
                font.family: bodyFont.name; font.pixelSize: fpx(18)
            }

            delegate: Item {
            id: card
                readonly property var g: modelData
                readonly property bool mastered: tab.isMythic(g)     // the Mythic look
                readonly property bool selected: ListView.isCurrentItem && tab.zone === 2 && tab.activeFocus && !tab.railFocus && !tab.popupOpen
                readonly property int pct: g.Pct !== undefined ? g.Pct : g.MaxPossible > 0 ? Math.floor(g.NumAwarded * 100 / g.MaxPossible) : 0
                width: list.width - vpx(28); height: vpx(150)

                Rectangle {
                    anchors.fill: parent
                    radius: vpx(4)
                    color: tab.cardColor
                    // A mastered card warms toward your accent on the right, as on the Xbox.
                    gradient: card.mastered ? masteredGrad : null
                    Gradient {
                    id: masteredGrad
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: tab.cardColor }
                        GradientStop { position: 1.0; color: tab.mixc(tab.cardColor, tab.cAccent, 0.22) }
                    }
                }
                RAFocus { on: card.selected }
                // All: where it's from, a small badge top right.
                SourceLogo {
                    visible: tab.source === "all"
                    anchors { right: parent.right; top: parent.top; margins: vpx(12) }
                    size: vpx(20); opacity: custom !== "" ? 1 : 0.75
                    key: card.steamGame ? "steam" : card.xboxGame ? "xbox" : "ra"
                }
                // The game's art: your box art when the game is in your
                // library (RA's icon otherwise), the card's full height and a
                // little wider than square, flush with the card's left edge
                // and rounded with it (Xbox). Box art is cropped from the top,
                // where its title is.
                readonly property bool steamGame: g.Source === "steam"
                readonly property bool xboxGame: g.Source === "xbox"
                readonly property var local: cheevosData.findLocalGame(g.Title, steamGame || xboxGame ? "" : g.ConsoleName, g.GameID)
                readonly property string boxArt: local ? (local.assets.boxFront || local.assets.poster || "") : ""
                // Settings › Retro Achievements › Game art: Fanart + logo uses
                // your fanart (else screenshot) with the logo top centre; box
                // art when a game has no fanart, RA's icon when not yours.
                readonly property string fanart: tab.fanartArt && local ? (local.assets.background || local.assets.screenshot || "") : ""
                RAMythicFrame {
                id: artBox
                    // Every source (build 362: RA and Steam too, were a 16:9
                    // box fitting the art whole on its edge colour): the
                    // console's nearly square box (1.12:1), filled edge to
                    // edge, cropped, no fade. The text follows its box.
                    height: parent.height; width: Math.round(height * 1.12)
                    fitNarrow: false
                    // A Steam game's own art (build 390; 364 drew the portrait
                    // library picture whole on its edge colour, with blends at
                    // the sides): its library hero, a wide background with no
                    // logo, filling the box edge to edge like every other row,
                    // and its transparent logo whole over it (the frame's logo,
                    // in its usual spot), so no logo is ever cut. No hero: the
                    // header (it has the logo in it, so no logo over it),
                    // cropped to fill, else the Store's header (newer games keep
                    // theirs under a hashed address, read once both fail), else
                    // its icon. No logo file: the hero alone. Box art and fanart
                    // of your own, RetroAchievements and Xbox: as before.
                    readonly property bool steamOwn: card.steamGame && card.fanart === "" && card.boxArt === ""
                    property bool heroFailed: false
                    onSourceChanged: heroFailed = false
                    fallbacks: steamOwn ? (g.Header ? [g.Header] : []).concat(steamData.storeArtFor(g.AppID) !== "" ? [steamData.storeArtFor(g.AppID)] : [], g.Icon ? [g.Icon] : []) : []
                    onArtFailed: {
                        if (steamOwn && url === g.Hero) heroFailed = true;
                        if (steamOwn && url === g.Header) steamData.loadStoreArt(g.AppID);
                    }
                    radius: vpx(4)
                    cropY: card.fanart === "" && card.boxArt !== "" ? 0 : 0.5
                    mastered: card.mastered
                    fallback: card.steamGame || card.xboxGame ? (g.Icon || "") : ""
                    source: card.fanart !== "" ? card.fanart
                          : card.boxArt !== "" ? card.boxArt
                          : steamOwn ? (g.Hero || g.Header || g.Icon || "")
                          : card.steamGame || card.xboxGame ? (g.Art || g.Icon || "")
                          : (g.ImageIcon ? "https://media.retroachievements.org" + g.ImageIcon : "")
                    logo: card.fanart !== "" ? (card.local.assets.logo || "")
                        : steamOwn && !heroFailed ? (g.LogoArt || "") : ""
                }
                Column {
                    anchors { left: artBox.right; leftMargin: vpx(22); right: parent.right; rightMargin: vpx(22); verticalCenter: parent.verticalCenter }
                    spacing: vpx(3)
                    Text {
                        width: parent.width
                        text: g.Title
                        elide: Text.ElideRight
                        color: theme.text
                        font.family: titleFont.name; font.pixelSize: fpx(19)
                    }
                    Text {
                        text: g.ConsoleName
                        color: theme.text; opacity: 0.6
                        font.family: bodyFont.name; font.pixelSize: fpx(13)
                    }
                    Item {
                        width: parent.width; height: vpx(38)
                        Row {
                            anchors.bottom: parent.bottom; anchors.bottomMargin: vpx(4)
                            spacing: vpx(8)
                            Image {
                                width: vpx(18); height: width
                                anchors.verticalCenter: parent.verticalCenter
                                source: "../assets/images/trophy_outline.svg"
                                sourceSize: Qt.size(hrpx(24), hrpx(24))
                                layer.enabled: whiteBackground
                                layer.effect: ColorOverlay { color: theme.text }
                            }
                            Text {
                                // Xbox: the achievements you have (its total is often unknown), then,
                                // in its own column as on the console, the G and your Gamerscore.
                                width: card.xboxGame ? Math.max(vpx(86), implicitWidth + vpx(12)) : implicitWidth
                                text: card.xboxGame ? g.NumAwarded + (g.MaxPossible > 0 ? "/" + g.MaxPossible : "")
                                    : g.NumAwarded + "/" + g.MaxPossible
                                color: theme.text
                                font.family: bodyFont.name; font.pixelSize: fpx(16)
                            }
                            PointsGlyph {
                                visible: card.xboxGame; letter: "G"; size: vpx(15)
                                fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: tab.cardColor
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                visible: card.xboxGame
                                text: card.xboxGame ? cheevosData.raFmt(g.Gs) + "/" + cheevosData.raFmt(g.GsTotal) : ""
                                color: theme.text
                                font.family: bodyFont.name; font.pixelSize: fpx(16)
                            }
                            Item { width: vpx(10); height: 1; visible: g.Award === "beaten-hardcore" || g.Award === "beaten-softcore" }
                            RAIcon {
                                size: vpx(14)
                                visible: g.Award === "beaten-hardcore" || g.Award === "beaten-softcore"
                                anchors.verticalCenter: parent.verticalCenter
                                source: "../assets/images/fluent/flag.svg"
                                opacity: 0.7
                            }
                            Text {
                                leftPadding: (g.Award === "beaten-hardcore" || g.Award === "beaten-softcore") ? 0 : vpx(18)
                                visible: g.Award !== ""
                                text: g.Award === "mastered" ? "MASTERED"
                                    : g.Award === "completed" ? "COMPLETED · CASUAL"
                                    // (Steam at 100% of its list is "Mythic" here: this theme's own naming, not an official Steam feature)
                                    : g.Award === "perfect" ? (card.steamGame ? "MYTHIC" : "COMPLETED")
                                    : g.Award === "beaten-hardcore" ? "BEATEN" : "BEATEN · SOFTCORE"
                                color: card.mastered ? tab.mixc(tab.cAccent, Qt.rgba(1, 1, 1, 1), whiteBackground ? 0 : 0.5) : theme.text
                                opacity: card.mastered ? 1 : 0.7
                                font.family: titleFont.name; font.pixelSize: fpx(13)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        Text {
                            anchors { right: parent.right; bottom: parent.bottom }
                            text: card.pct + "%"
                            color: theme.text
                            font.family: bodyFont.name; font.pixelSize: fpx(32)
                        }
                    }
                    Item {
                        width: parent.width; height: vpx(4)
                        Rectangle { anchors.fill: parent; color: theme.text; opacity: 0.15 }
                        Rectangle {
                            width: parent.width * Math.min(1, card.pct / 100); height: parent.height
                            color: tab.mixc(tab.cAccent, Qt.rgba(1, 1, 1, 1), whiteBackground ? 0 : 0.25)
                        }
                    }
                }
                TapHandler {
                    onTapped: {
                        if (card.selected) tab.openGame(index);
                        else { tab.zone = 2; if (tab.activeFocus && list.currentIndex !== index) playNav(); list.currentIndex = index; tab.forceActiveFocus(); }
                    }
                }
            }
        }
        WheelNav {
            anchors.fill: list
            view: list
            columns: 1
            active: tab.visible && content.visible && !searchOpen
            onStepped: function(quiet) { if (!quiet) playNav(); }
        }
    }

    // ── Leaderboards ─────────────────────────────────────────────────────
    Item {
    id: lbView
        visible: tab.railIndex === 1 && !tab.gsMode
        anchors { left: rail.right; leftMargin: vpx(46); right: parent.right; rightMargin: vpx(45); top: parent.top; bottom: parent.bottom }

        // Heading: what's listed, and on a game its art and title.
        Item {
        id: lbHead
            anchors { left: parent.left; right: parent.right }
            y: vpx(24); height: vpx(78)
            Image {
            id: lbHeadArt
                visible: tab.lbLevel === 1
                width: visible ? vpx(64) : 0; height: vpx(64)
                anchors.verticalCenter: parent.verticalCenter
                source: tab.lbGame && tab.lbGame.ImageIcon ? "https://media.retroachievements.org" + tab.lbGame.ImageIcon : ""
                sourceSize: Qt.size(hrpx(96), hrpx(96))
                asynchronous: true; smooth: false
            }
            Column {
                anchors { left: lbHeadArt.right; leftMargin: tab.lbLevel === 1 ? vpx(18) : 0; right: parent.right; verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: tab.lbLevel === 1 && tab.lbGame ? tab.lbGame.Title : "Leaderboards"
                    color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(22)
                }
                Text {
                    text: tab.lbLevel === 1
                          ? (cheevosData.leaderboardsState === 1 ? (tab.lbGame ? tab.lbGame.ConsoleName : "")
                             : tab.lbBoards.length + (tab.lbBoards.length === 1 ? " leaderboard" : " leaderboards") + (tab.lbGame ? "  \u00B7  " + tab.lbGame.ConsoleName : ""))
                          : "Pick a game to see its leaderboards"
                    color: theme.text; opacity: 0.6
                    font.family: bodyFont.name; font.pixelSize: fpx(15)
                }
            }
        }

        // Your games
        ListView {
        id: lbGameList
            visible: tab.lbLevel === 0
            anchors { left: parent.left; leftMargin: -vpx(14); right: parent.right; rightMargin: -vpx(14); top: parent.top; topMargin: vpx(110); bottom: parent.bottom }
            leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
            clip: true
            model: tab.lbGames
            spacing: vpx(10)
            keyNavigationEnabled: false
            currentIndex: tab.lbGameIndex
            highlightMoveDuration: 120
            preferredHighlightBegin: vpx(14)
            preferredHighlightEnd: height - vpx(14) - helpPad
            highlightRangeMode: ListView.ApplyRange
            Text {
                anchors { top: parent.top; topMargin: vpx(30); horizontalCenter: parent.horizontalCenter }
                visible: tab.lbGames.length === 0
                text: cheevosData.libraryLoading ? "Loading your games\u2026" : "No games yet"
                color: theme.text; opacity: 0.55
                font.family: bodyFont.name; font.pixelSize: fpx(18)
            }
            delegate: Rectangle {
            id: lbGameCard
                readonly property bool hot: index === tab.lbGameIndex && !tab.railFocus && tab.activeFocus && !boardPanel.visible
                width: lbGameList.width - lbGameList.leftMargin - lbGameList.rightMargin
                height: vpx(84)
                radius: vpx(4); color: tab.cardColor
                RAFocus { on: lbGameCard.hot }
                Image {
                id: lbIcon
                    x: vpx(5); anchors.verticalCenter: parent.verticalCenter
                    width: vpx(74); height: width
                    source: modelData.ImageIcon ? "https://media.retroachievements.org" + modelData.ImageIcon : ""
                    sourceSize: Qt.size(hrpx(96), hrpx(96))
                    asynchronous: true; smooth: false
                }
                Column {
                    anchors { left: lbIcon.right; leftMargin: vpx(20); right: lbChev.left; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.Title; color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(18) }
                    Text { text: modelData.ConsoleName; color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                }
                RAIcon {
                id: lbChev
                    anchors { right: parent.right; rightMargin: vpx(22); verticalCenter: parent.verticalCenter }
                    size: vpx(26)
                    source: "../assets/images/fluent/data_bar_vertical.svg"
                    opacity: 0.7
                }
                TapHandler {
                    onTapped: {
                        tab.railFocus = false; tab.forceActiveFocus();
                        if (tab.lbGameIndex === index) tab.openLbGame(); else { tab.lbGameIndex = index; playNav(); }
                    }
                }
            }
        }

        // The picked game's leaderboards: the #1 and your entry.
        ListView {
        id: lbBoardList
            visible: tab.lbLevel === 1
            anchors { left: parent.left; leftMargin: -vpx(14); right: parent.right; rightMargin: -vpx(14); top: parent.top; topMargin: vpx(110); bottom: parent.bottom }
            leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
            clip: true
            model: tab.lbBoards
            spacing: vpx(12)
            keyNavigationEnabled: false
            currentIndex: tab.lbBoardIndex
            highlightMoveDuration: 120
            preferredHighlightBegin: vpx(14)
            preferredHighlightEnd: height - vpx(14) - helpPad
            highlightRangeMode: ListView.ApplyRange
            Text {
                anchors { top: parent.top; topMargin: vpx(30); horizontalCenter: parent.horizontalCenter }
                visible: tab.lbBoards.length === 0
                text: cheevosData.leaderboardsState === 1 ? "Loading leaderboards\u2026" : "This game has no leaderboards"
                color: theme.text; opacity: 0.55
                font.family: bodyFont.name; font.pixelSize: fpx(18)
            }
            delegate: Rectangle {
            id: boardCard
                readonly property var lb: modelData
                readonly property bool hot: index === tab.lbBoardIndex && !tab.railFocus && tab.activeFocus && !boardPanel.visible
                width: lbBoardList.width - lbBoardList.leftMargin - lbBoardList.rightMargin
                height: vpx(100)
                radius: vpx(4); color: tab.cardColor
                RAFocus { on: boardCard.hot }
                Rectangle {
                id: boardIcon
                    anchors { left: parent.left; leftMargin: vpx(20); verticalCenter: parent.verticalCenter }
                    width: vpx(64); height: width; radius: width / 2
                    color: whiteBackground ? "#ececec" : "#3c3c3c"
                    RAIcon { anchors.centerIn: parent; size: vpx(36); source: "../assets/images/fluent/data_bar_vertical.svg" }
                }
                Column {
                    anchors { left: boardIcon.right; leftMargin: vpx(18); right: mineCol.left; rightMargin: vpx(18); verticalCenter: parent.verticalCenter }
                    spacing: vpx(2)
                    Text { width: parent.width; elide: Text.ElideRight; text: lb.title; color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(18) }
                    Text { width: parent.width; elide: Text.ElideRight; text: lb.description; color: theme.text; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                    Text {
                        width: parent.width; elide: Text.ElideRight; topPadding: vpx(4)
                        text: lb.topUser !== "" ? "#1  " + lb.topUser + "  \u00B7  " + lb.topScore : "No entries yet"
                        color: theme.text; opacity: 0.55; font.family: bodyFont.name; font.pixelSize: fpx(13)
                    }
                }
                Column {
                id: mineCol
                    anchors { right: parent.right; rightMargin: vpx(22); verticalCenter: parent.verticalCenter }
                    width: vpx(170)
                    Text { width: parent.width; horizontalAlignment: Text.AlignRight; text: "You"; color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                    Text { width: parent.width; horizontalAlignment: Text.AlignRight; elide: Text.ElideLeft; text: lb.myScore !== "" ? lb.myScore : "\u2014"; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(24) }
                    Text {
                        width: parent.width; horizontalAlignment: Text.AlignRight
                        text: lb.myRank > 0 ? "Rank #" + cheevosData.raFmt(lb.myRank) : "No entry yet"
                        color: tab.mixc(tab.cAccent, Qt.rgba(1, 1, 1, 1), whiteBackground ? 0 : 0.4)
                        font.family: bodyFont.name; font.pixelSize: fpx(13)
                    }
                }
                TapHandler {
                    onTapped: {
                        tab.railFocus = false; tab.forceActiveFocus();
                        if (tab.lbBoardIndex === index) tab.openBoard(); else { tab.lbBoardIndex = index; playNav(); }
                    }
                }
            }
        }
        WheelNav {
            anchors.fill: tab.lbLevel === 0 ? lbGameList : lbBoardList
            view: tab.lbLevel === 0 ? lbGameList : lbBoardList
            columns: 1
            active: tab.visible && lbView.visible && !boardPanel.visible && !searchOpen
            onStepped: function(quiet) {
                if (tab.lbLevel === 0) tab.lbGameIndex = lbGameList.currentIndex; else tab.lbBoardIndex = lbBoardList.currentIndex;
                if (!quiet) playNav();
            }
        }
    }

    // Filters pop-up: this tab's columns (status, mode).
    RAFilterDialog {
    id: filterDlg
        gamePage: false
        columns: tab.filterColumns
        onApplied: tab.filters = picks
        onClosed: { filterDlg.focus = false; tab.forceActiveFocus(); }
    }

    // Search: the on-screen keyboard under the bar; the list narrows as you
    // type. Accept or B puts it away and keeps the search.
    Loader {
    id: kbLoader
        active: tab.searching
        focus: tab.searching
        z: 30
        // Near the bottom, as on the console; the header folds up while
        // searching, so the search bar and the first results stay above it.
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: vpx(14) }
        onLoaded: item.forceActiveFocus()
        sourceComponent: Component {
            VirtualKeyboard {
                text: tab.query
                showTextField: false
                // The strip above the keys: the first four matching titles.
                suggestions: tab.suggestions
                onSuggestionPicked: tab.query = word
                onTextEdited: tab.query = newText
                onAccepted: tab.closeSearch()
                onCancelled: tab.closeSearch()
            }
        }
    }

    // ── The Gamerscore leaderboard (Xbox picked) ─────────────────────────
    RAGamerscoreBoard {
    id: gsBoard
        visible: tab.gsOpen
        anchors { left: rail.right; leftMargin: vpx(46); right: parent.right; rightMargin: vpx(45); top: parent.top; bottom: parent.bottom }
        focused: tab.gsOpen && !tab.railFocus && tab.activeFocus
        onTapped: { tab.railFocus = false; tab.forceActiveFocus(); tab.openGsProfile(); }
    }
    // A friend's profile from it: build 248's card, as Social has it.
    RAPlayerCard {
    id: profileCard
        host: tab                               // (drawn over the whole page, shown with this tab)
        interactive: true
        onUnlockOpened: tab.profileUnlockOpened(item)
        onGameOpened: tab.profileGameOpened(game)
        onClosed: { profileCard.focus = false; tab.forceActiveFocus(); }
    }

    // A leaderboard's top 100.
    RALeaderboardPanel {
    id: boardPanel
        onClosed: { boardPanel.focus = false; tab.forceActiveFocus(); }
    }

    function openGame(i) {
        if (howTo) { openSourceSettings(); return; }
        if (i < 0 || i >= games.length) return;
        playAccept();
        if (games[i].Source === "steam") steamData.loadGame(games[i].AppID);
        else if (games[i].Source === "xbox") xboxData.loadGame(games[i].TitleID);
        else cheevosData.loadGameAchievements(games[i].GameID);
        raOpenProgress();
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    // Arrows are always accepted here, so nothing underneath moves (or
    // beeps) while this tab is up. The pop-ups and the keyboard take their
    // own keys; the sort drop-down is driven from here.
    function lbStep(d) {
        if (lbLevel === 0) { var g = lbGameIndex + d; if (g >= 0 && g < lbGames.length) { lbGameIndex = g; playNav(); } }
        else { var b = lbBoardIndex + d; if (b >= 0 && b < lbBoards.length) { lbBoardIndex = b; playNav(); } }
    }
    Keys.onUpPressed: {
        event.accepted = true;
        if (sortMenuOpen) { if (sortMenuIndex > 0) { sortMenuIndex--; playNav(); } }
        else if (railFocus) { if (railIndex > 0) { railIndex--; playNav(); } else exitUp(); }
        else if (gsOpen) { if (!gsBoard.step(-1) && gsBoard.atTop) exitUp(); }
        else if (railIndex === 1) { if ((lbLevel === 0 ? lbGameIndex : lbBoardIndex) > 0) lbStep(-1); else exitUp(); }
        else if (zone === 2) {
            if (list.currentIndex > 0 && !howTo) { list.currentIndex--; playNav(); }
            else { zone = 1; playNav(); }
        } else if (zone === 1) { zone = 0; playNav(); }
        else exitUp();                          // the quick buttons
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (sortMenuOpen) { if (sortMenuIndex < sortNames.length - 1) { sortMenuIndex++; playNav(); } }
        else if (railFocus) { if (railIndex < railNames.length - 1) { railIndex++; playNav(); } }
        else if (gsOpen) gsBoard.step(1);
        else if (railIndex === 1) lbStep(1);
        else if (zone === 0) { zone = 1; playNav(); }
        else if (zone === 1) { if (games.length > 0 || howTo) { zone = 2; playNav(); } }
        else if (list.currentIndex < games.length - 1) { list.currentIndex++; playNav(); }
    }
    Keys.onLeftPressed: {
        event.accepted = true;
        if (railFocus || sortMenuOpen) return;
        if (railIndex === 0 && zone === 0 && chipIndex > 0) { chipIndex--; playNav(); }
        else if (railIndex === 0 && zone === 1 && toolIndex > 0) { toolIndex--; playNav(); }
        else { railFocus = true; playNav(); }
    }
    Keys.onRightPressed: {
        event.accepted = true;
        if (sortMenuOpen) return;
        if (railFocus) { railFocus = false; playNav(); }
        else if (railIndex === 0 && zone === 0 && chipIndex < chips.length - 1) { chipIndex++; playNav(); }
        else if (railIndex === 0 && zone === 1 && toolIndex < toolCount - 1) { toolIndex++; playNav(); }
    }
    Keys.onPressed: {
        // The Gamerscore leaderboard: LB / RB skip 10 rows up / down (holding
        // repeats), LT the top, RT the bottom. None of them reaches the page
        // from the board (LB / RB switch its tabs from the rail, as before).
        if (gsOpen && !railFocus && !sortMenuOpen) {
            var lb = api.keys.isPrevPage(event), rb = api.keys.isNextPage(event), lt = api.keys.isPageUp(event), rt = api.keys.isPageDown(event);
            if (lb || rb || lt || rt) {
                event.accepted = true;
                if (lb) gsBoard.skip(-10); else if (rb) gsBoard.skip(10);
                else if (!event.isAutoRepeat) { if (lt) gsBoard.toTop(); else gsBoard.toBottom(); }
                return;
            }
        }
        if (event.isAutoRepeat) return;
        if (api.keys.isCancel(event)) {
            if (sortMenuOpen) { event.accepted = true; sortMenuOpen = false; playBack(); return; }
            if (!railFocus && railIndex === 1 && !gsMode && lbLevel === 1) { event.accepted = true; lbBack(); return; }
            return;
        }
        if (sortMenuOpen && (api.keys.isPrevPage(event) || api.keys.isNextPage(event))) { event.accepted = true; return; }
        if (api.keys.isAccept(event)) {
            event.accepted = true;
            if (sortMenuOpen) pickSort();
            else if (railFocus) { railFocus = false; playNav(); }
            else if (gsOpen) openGsProfile();
            else if (railIndex === 1) { if (lbLevel === 0) openLbGame(); else openBoard(); }
            else if (zone === 0) { playAccept(); applyChip(chipIndex); }
            else if (zone === 1) pressTool();
            else openGame(list.currentIndex);
        }
    }
}
