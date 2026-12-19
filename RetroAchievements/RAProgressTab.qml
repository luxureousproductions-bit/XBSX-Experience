// XBSX-Experience – RAProgressTab.qml
// One game's achievements, after the Xbox Series game Progress page. The
// Progress tab of the RA page (AchievementsView): it takes Gaming's place
// while a game is open, and draws its own hero with the page's tabs.
//
//   Opened from a game's details page (theme raDetailsGame), it first finds
//   the game on RA ("Checking…"); when there's no match it says so and A
//   offers RA's games for that console to match it by hand.
//
//   Hero: the game's banner (else fanart, else a screenshot) at 50% over
//         near-black; a 100% (Mythic) game
//         sits on your accent band and fades into it. Box art and title top
//         left, the Mythic Achievement card under them (a locked wreath with
//         progress, or the Mythic star once it's 100%), then Points /
//         Achievements / Overall progress and Launch game.
//   Body: rail (Achievements, Stats), Sort and Filter, and every achievement
//         as a card: the badge at full card height, name, description, how
//         many players have it and its rarity tier (Ultra Rare, Very Rare,
//         Rare, Uncommon, Common: CheevosData.rarityTier), when you unlocked
//         it, points with a diamond when it's Very or Ultra Rare.
//
// Keys: Up/Down move; Up from the first card reaches the toolbar (sort
// drop-down, its direction, Filter). X refreshes. LB / RB are left to the RA
// page (tabs). B goes back to Gaming, or to the game's details page when it
// was opened from there.

import QtQuick 2.15
import "streamplan.js" as StreamPlan
import QtGraphicalEffects 1.15
import "../Global"
import "raEmblems.js" as Emb

FocusScope {
id: root

    anchors.fill: parent

    // The list's own index: one value for keys, wheel and taps alike.
    property alias currentIndex: list.currentIndex
    // The achievements shown: the sort / filter's list, narrowed by a search
    // on names and descriptions.
    property string query: ""
    readonly property var displayList: {
        var all = cheevosData.filteredCheevos, q = query.trim().toLowerCase();
        if (q === "") return all;
        return all.filter(function(a) {
            return String(a.Title || "").toLowerCase().indexOf(q) >= 0
                || String(a.Description || "").toLowerCase().indexOf(q) >= 0;
        });
    }
    // Search, as on the console's Progress page: the bar slides out of the
    // Search button, the header folds up and the keyboard comes up below.
    property bool searching: false
    // (Stats: from the third row of tiles down, as the list from its third row)
    readonly property bool folded: searching || (isList && zone === 2 && currentIndex >= 2) || (onStats && zone === 3 && viewIndex >= 4)
    // The header art's blurred copy: built the first time the header folds
    // and kept (blurred once per picture, not per frame of the fold).
    property bool heroBlurWanted: false
    onFoldedChanged: if (folded) heroBlurWanted = true
    function openSearch() { searching = true; zone = 1; toolIndex = 3; playAccept(); updateHelp(); }
    function closeSearch() { searching = false; currentIndex = 0; root.forceActiveFocus(); updateHelp(); }
    // The keyboard's suggestions: the first four matching names.
    readonly property var suggestions: {
        if (!searching || query === "") return [];
        var out = [];
        for (var i = 0; i < displayList.length && out.length < 4; i++) {
            var t = displayList[i].Title;
            if (out.indexOf(t) < 0 && t !== query) out.push(t);
        }
        return out;
    }
    readonly property var det: cheevosData.currentGameDetails
    // A Steam game (SteamData.loadGame): no points, no hardcore, no RA match;
    // its own icons, header and hero art.
    readonly property bool isSteam: det.Source === "steam"
    // An Xbox title (XboxData.loadGame): Gamerscore (G) instead of points,
    // no hardcore, no RA match; its own art. isExt: Steam or Xbox.
    readonly property bool isXbox: det.Source === "xbox"
    readonly property bool isExt: isSteam || isXbox
    onDisplayListChanged: {
        if (currentIndex >= displayList.length) currentIndex = Math.max(0, displayList.length - 1);
        updateHelp();      // "Select" appears once there's something to open
        if (friendPending) Qt.callLater(tryFriendOpen);     // (a friend's unlock is waiting for this list)
        // The list was rebuilt under the open view (RA's subsets arrive
        // after the game): a new list starts at its top, so the view is put
        // back on the friend's achievement while it is still the one shown.
        // (a moment later: the list view takes the new list after this runs)
        else if (friendHeld && detail.visible) Qt.callLater(friendRestore);
    }
    function friendRestore() {
        if (!friendHeld || !detail.visible) return;
        var fi = friendIndex();
        if (fi >= 0 && fi !== currentIndex) currentIndex = fi;
    }

    // ── Colors ──────────────────────────────────────────────────────────
    readonly property color cAccent: theme.accent
    readonly property color cMid:    theme.accentMid
    readonly property color cDark:   theme.accentDark
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function light(c, t)   { return mixc(c, Qt.rgba(1, 1, 1, 1), t); }
    readonly property color band: mixc(cDark, cMid, 0.45)
    readonly property color cardColor: whiteBackground ? "#ffffff" : "#2e2e2e"
    readonly property color railSel:   whiteBackground ? "#ffffff" : "#2b2b2b"

    // ── Numbers for the hero ─────────────────────────────────────────────
    readonly property int  unlocked: det.NumAwardedToUser || 0
    readonly property int  total:    det.NumAchievements || 0
    // An Xbox 360 game with only its unlocked achievements (det.Partial):
    // progress by Gamerscore, and never "every achievement unlocked".
    readonly property int  pct:      det.PctShown >= 0 ? det.PctShown : det.Partial ? (det.PossibleScore > 0 ? Math.floor((det.ScoreAchieved || 0) * 100 / det.PossibleScore) : 0)
                                   : total > 0 ? Math.floor(unlocked * 100 / total) : 0
    // Mythic, each service by its own rule. RA: the "mastered" award RA
    // reports for the game (not a percentage: it stays when the set grows;
    // Casual "completed" is its own award). Steam and Xbox: every
    // achievement of the game's list as it is now.
    readonly property bool mythic:   !det.Partial && (isSteam || isXbox ? (total > 0 && unlocked >= total)
                                                      : det.Award === "mastered" && !cheevosData.isSubset(det.Title))
    function fmtDate(ts) { return ts > 0 ? Qt.formatDate(new Date(ts), "MMM d, yyyy") : ""; }

    // The hero image and box art from your copy, when it's in your library.
    // Hero: the banner (wide, made for a strip like this), then fanart, then
    // a screenshot; RA's in-game shot when you don't have the game.
    // An Xbox title whose only art is its box art (no hero in the title
    // history, none in Microsoft's catalog yet): shown blurred and dark,
    // never stretched sharp.
    readonly property bool heroFromBox: isXbox && det.HeroIsBox === true && localArt === ""
    readonly property bool blurShown: folded || heroFromBox
    // An Xbox 360 achievement tile (64 px at the source), doubled: 128 px on
    // a 720p or 1080p screen, 256 on 4K; never taller than its row.
    readonly property int tilePx: Math.min(Math.round(vpx(130)), 64 * 2 * Math.max(1, Math.round(vpx(1) / 1.5)))
    readonly property string localArt: localGame ? (localGame.assets.banner || localGame.assets.background || localGame.assets.screenshot || "") : ""
    readonly property string boxArt: {
        if (localGame && localGame.assets.boxFront) return localGame.assets.boxFront;
        if (isExt) return det.Header || det.Icon || "";
        if (det.ImageBoxArt) return "https://media.retroachievements.org" + det.ImageBoxArt;
        return det.ImageIcon ? "https://media.retroachievements.org" + det.ImageIcon : "";
    }

    // ── Sort / Filter ────────────────────────────────────────────────────
    readonly property var sortKeys:    ["default", "points", "rarity", "date"]
    readonly property var sortNames:   ["Default", "Points", "Rarity", "Date unlocked"]
    // The toolbar as on the Gaming tab: the sort (a drop-down), its
    // direction, then "Filter applied" (only when one is on) and Filter.
    readonly property bool filtered: cheevosData.filterMode !== "all" || cheevosData.typeFilter !== "all" || cheevosData.setFilter !== "all"
    readonly property int sortIndex: Math.max(0, sortKeys.indexOf(cheevosData.sortMode))
    property bool sortMenuOpen: false
    property int sortMenuIndex: 0
    onSortMenuOpenChanged: updateHelp()
    function openSortMenu() { sortMenuIndex = sortIndex; sortMenuOpen = true; playAccept(); updateHelp(); }
    function pickSort() {
        sortMenuOpen = false; playAccept();
        if (sortMenuIndex !== sortIndex) { cheevosData.sortMode = sortKeys[sortMenuIndex]; currentIndex = 0; }
    }
    function pressTool() {
        if (toolIndex === 0) openSortMenu();
        else if (toolIndex === 1) { cheevosData.sortReverse = !cheevosData.sortReverse; currentIndex = 0; playToggle(); }
        else if (toolIndex === 3) openSearch();
        else openFilters();
    }
    readonly property bool filtersOpen: filterDlg.visible
    function openFilters() { filterDlg.open(); updateHelp(); }
    // The RA page's tabs, drawn in this tab's hero (the page's header is
    // hidden here); a tap goes through tabClicked to the page.
    property var pageTabs: []
    property int pageTab: 0
    property bool tabsFocused: false            // the page's tab row has focus: the pill
    signal tabClicked(int index)
    // Up at the very top: the page moves focus up onto the tab row.
    signal exitUp()
    // Coming back down from the tab row: keep where you were (the page
    // otherwise resets to the list's top when it regains focus).
    property bool keepState: false

    // ── Finding the game (opened from its details page) ──────────────────
    // lookup: "" (showing a game), "checking", or "notfound".
    property string lookup: ""
    // The game the last lookup was for: a match saved while it's showing
    // (liveRaId) applies to that game only.
    property var lookupFor: null
    // Pegasus X's saved match comes first: an RA ID opens that game straight
    // away, "0" says it isn't on RetroAchievements (no picker). Only when
    // there's none (not checked yet) does the theme search by name.
    function startLookup() {
        var g = raDetailsGame;
        lookupFor = g;
        if (!g) { lookup = ""; return; }
        var m = cheevosData.metadataId(g);
        if (m > 0) { lookup = ""; cheevosData.loadGameAchievements(m); return; }
        if (m < 0) { lookup = "notonra"; return; }
        lookup = "checking";
        cheevosData.lookupGame(g.title, g.collections.count > 0 ? g.collections.get(0).shortName : "", g);
        lookupResult();                 // a cached match answers at once
    }
    // The match on the game's metadata, live: game.extra notifies when
    // Pegasus X saves a match (picked in its Library, or a new scan), so it
    // shows as soon as you come back here.
    readonly property int liveRaId: raDetailsGame && raDetailsGame.extra ? cheevosData.metadataIdOf(raDetailsGame.extra) : 0
    onLiveRaIdChanged: {
        if (!raDetailsGame || raDetailsGame !== lookupFor) return;     // a new game: startLookup handles it
        cheevosData.invalidateMatches();
        if (liveRaId > 0) {
            if (liveRaId !== cheevosData.currentGameID || lookup !== "") {
                lookup = "";
                cheevosData.loadGameAchievements(liveRaId);
                currentIndex = 0;
            }
        } else if (liveRaId < 0) lookup = "notonra";
        resolveLocal(true);
    }
    function lookupResult() {
        if (lookup !== "checking" || cheevosData.lookupInProgress) return;
        if (cheevosData.pendingGameID > 0) {
            cheevosData.loadGameAchievements(cheevosData.pendingGameID);
            lookup = "";
        } else lookup = "notfound";
    }
    Connections {
        target: cheevosData
        onPendingGameIDChanged: root.lookupResult()
        onLookupInProgressChanged: root.lookupResult()
    }
    onLookupChanged: updateHelp()

    // Focus zones: 0 Launch game, 1 Sort/Filter, 2 the list. railFocus: on
    // the rail, where Up/Down switch between Achievements and Stats.
    property int zone: 2
    onZoneChanged: updateHelp()
    readonly property bool popupOpen: filterDlg.visible || matchPicker.visible || detail.visible || sortMenuOpen || collection.visible || searching
    // The game of yours this page was opened for: from its Game details, or
    // picked in RA Search (both go through the RA lookup with currentGame).
    readonly property var raFromDetailsGame: raDetailsGame      // the game this was opened for, from its details page
    onRailFocusChanged: updateHelp()
    property int toolIndex: 0
    property bool railFocus: false
    property int railIndex: 0                    // 0 Achievements, 1 Stats
    // Stats is its own tab since build 206 (AchievementsView sets statsTab):
    // the same page and header, the Stats tiles in the list's place, no rail.
    property bool statsTab: false
    onStatsTabChanged: {
        railFocus = false; sortMenuOpen = false;
        railIndex = statsTab ? 1 : 0;                  // onRailIndexChanged moves the focus in
        if (!statsTab) zone = 2;
    }
    readonly property var railNames: ["Achievements", "Stats"]        // (Stats was a tab of its own in builds 206-215)
    // Settings › Retro Achievements › A game's page header: Game art (the
    // hero picture) or Plain (a dark band, as the console's).
    readonly property bool heroArtOn: { var e = settingsEpoch; return settingsStore.get("Progress header", "Game art") !== "Plain"; }
    readonly property bool isList:   railIndex === 0
    readonly property bool onStats:  railIndex === 1
    // Zone 3: the Stats tiles (viewIndex is the focused one; two columns).
    // Leaderboards live on the overview's Gaming tab (RAGamingTab.qml).
    property int viewIndex: 0
    readonly property int viewCount: onStats ? statTiles.length : 0
    readonly property int viewCols: 2
    // Leaving the rail to the right: into the list or the tiles
    // (an empty view keeps you on the rail).
    function enterView() {
        // Back into the list: zone 3 (the Stats tiles) is hidden there, so
        // staying on it left nothing on screen focused.
        if (isList) { railFocus = false; if (zone === 3) zone = 2; return; }
        if (viewCount === 0) return;
        railFocus = false;
        zone = 3;
        viewIndex = 0;
    }
    readonly property bool accentIsLight: (0.299 * cAccent.r + 0.587 * cAccent.g + 0.114 * cAccent.b) > 0.62

    // Your copy of the game in Pegasus: box art, fanart, the Launch button
    // and the Pegasus stats. Looked up once per game, when its details load
    // (currentGame when it's the same title, else the library by title).
    property var localGame: null
    property string localFor: ""
    // A different game starts without a search (a refresh keeps it).
    property var searchFor: undefined
    onDetChanged: {
        resolveLocal();
        if (det && det.ID !== searchFor) { searchFor = det.ID; query = ""; }
    }
    Component.onCompleted: { startLookup(); resolveLocal(); updateHelp(); }
    function resolveLocal(force) {
        var t = det.Title || "";
        var id = cheevosData.currentGameID;
        var key = id + "|" + t + "|" + (det.ConsoleName || "") + "|" + (det.Source || "ra");
        if (key === localFor && !force) return;
        localFor = key;
        if (t === "") { localGame = null; return; }
        // currentGame first when it's this RA game: paired with it, or the
        // same title and not paired with something else.
        // A Steam or Xbox game has no RA id (id is 0 here): only its title
        // can say it's the same game, the whole normalized title, never a
        // partial one. (Until build 198 an unpaired currentGame "matched" id
        // 0, so the game last looked at in Pegasus lent its art, and its
        // Launch button, to any Steam or Xbox page.)
        var want = cheevosData.titleKey(t);
        var sameTitle = !!currentGame && want !== "" && cheevosData.titleKey(currentGame.title) === want;
        var cp = currentGame ? cheevosData.pairedId(currentGame) : 0;
        if (isExt) localGame = sameTitle ? currentGame : cheevosData.findLocalGame(t, "", 0);
        else if (currentGame && ((id > 0 && cp === id) || (cp === 0 && sameTitle)))
            localGame = currentGame;
        else
            localGame = cheevosData.findLocalGame(t, det.ConsoleName || "", id);
    }
    // railIndex itself, not onStats: that binding may not have
    // caught up yet when this handler runs (it read the OLD view, so nothing
    // loaded). Focus moves a tick later, once they have.
    onRailIndexChanged: {
        viewIndex = 0;
        if (railIndex === 1 && !isExt) cheevosData.loadGameRank(cheevosData.currentGameID);
        if (railIndex === 1 && isSteam) steamData.loadStats(det.AppID);
        if (railIndex === 1 && isXbox) xboxData.loadStats(det.TitleID);
        Qt.callLater(function() { if (!root.railFocus) root.enterView(); root.updateHelp(); });
    }
    function playTimeText(sec) {
        if (!sec || sec <= 0) return "0 m";
        var h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60);
        return h > 0 ? h + " h " + m + " m" : m + " m";
    }

    onActiveFocusChanged: {
        if (activeFocus && keepState) { keepState = false; return; }
        // (the focus coming back while the achievement view is open, as when
        // the game's tabs change under it: the list stays where the view is)
        if (activeFocus && detail.visible) return;
        if (activeFocus) {
            currentHelpbarModel = localHelpModel;      // the theme's pill shows this page's prompts
            currentIndex = 0;
            railFocus = false;
            railIndex = statsTab ? 1 : 0;
            if (statsTab) enterView(); else zone = 2;
        }
    }

    // ── Page fill and pointer blocker ────────────────────────────────────
    Rectangle { anchors.fill: parent; color: theme.main }
    // These RA pages sit over whatever was on screen before: absorb pointer
    // input so taps on empty areas don't reach the screen behind.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: mouse.accepted = true
        onWheel: wheel.accepted = true
        onClicked: mouse.accepted = true
        onReleased: mouse.accepted = true
    }

    // ── Hero ─────────────────────────────────────────────────────────────
    Item {
    id: hero
        anchors { top: parent.top; left: parent.left; right: parent.right }
        // Folds to the title strip while searching, so the bar and the first
        // results stay above the keyboard, and once you scroll past the
        // first couple of achievements (as Gaming's header does); its art
        // blurs as it folds.
        height: root.folded ? vpx(96) : vpx(270)
        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        clip: true

        // Near-black, with the hero image at 50% over it (60% on a Mythic game,
        // where the accent band and fade sit under and over it). A 100% game (Mythic)
        // sits on the accent band instead and fades into it at the bottom.
        Rectangle { anchors.fill: parent; color: root.mythic ? root.band : "#141414" }
        // The art keeps its full height while the header folds (the
        // header's clip does the folding), so it's never re-laid out per frame.
        Image {
        id: heroImg
            anchors { left: parent.left; right: parent.right }
            // An Xbox banner keeps its own shape (as wide as the strip) and
            // is cut from near its top, where a banner's title and faces
            // are, not from its middle. Everything else fills the strip.
            readonly property bool banner: root.isXbox && !root.heroFromBox && root.localArt === "" && status === Image.Ready && implicitWidth > 0
            height: banner ? Math.max(vpx(270), Math.round(width * implicitHeight / implicitWidth)) : vpx(270)
            y: banner ? -Math.round((height - vpx(270)) * 0.2) : 0
            onStatusChanged: if (status === Image.Ready && root.isXbox && root.localArt === "")
                console.log("[xbox] hero " + (det.Title || det.TitleID) + ": " + (det.HeroPurpose || "?") + " "
                            + (det.HeroW > 0 ? det.HeroW + "x" + det.HeroH : implicitWidth + "x" + implicitHeight + " as loaded"))
            source: !root.heroArtOn ? ""
                  : root.localArt !== "" ? root.localArt
                  : root.isExt ? (det.Hero || det.Header || "")
                  : (det.ImageIngame ? "https://media.retroachievements.org" + det.ImageIngame : "")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            // Decoded for the strip's real width (it's as wide as the
            // screen; 640 px was a third of a 1080p screen). An Xbox title
            // with only box art: a small picture, so not this one but its
            // blurred copy (below), behind the sharp box art at the top left.
            sourceSize: root.heroFromBox ? Qt.size(hrpx(640), hrpx(360)) : Qt.size(decodePxFor(width), 0)
            readonly property real shown: status === Image.Ready ? (root.mythic ? 0.6 : 0.5) : 0
            opacity: blurCopy.active && root.blurShown ? 0 : shown      // folded (or box art): the blurred copy instead
            Behavior on opacity { NumberAnimation { duration: 220 } }
        }
        // Folded: a blurred copy cross-fades with it. Blurred once from a
        // hidden copy of the picture (a fixed radius, cached), then only its
        // opacity animates.
        Loader {
        id: blurCopy
            active: (root.heroBlurWanted || root.heroFromBox) && heroImg.status === Image.Ready
            anchors.fill: heroImg
            opacity: root.blurShown ? heroImg.shown : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            sourceComponent: Component {
                Item {
                    Image {
                    id: blurSrc
                        anchors.fill: parent
                        source: heroImg.source
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(hrpx(640), hrpx(360))      // blurred anyway
                        visible: false
                    }
                    FastBlur {
                        anchors.fill: parent
                        source: blurSrc
                        radius: 48
                        cached: true
                        transparentBorder: false
                    }
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            visible: root.mythic
            gradient: Gradient {
                GradientStop { position: 0.0;  color: Qt.rgba(root.band.r, root.band.g, root.band.b, 0.0) }
                GradientStop { position: 0.55; color: Qt.rgba(root.band.r, root.band.g, root.band.b, 0.25) }
                GradientStop { position: 1.0;  color: root.band }
            }
        }

        // Box art, small at the top left (as the console's game icon), with
        // the title beside it: yours when the game is in your library, else
        // RA's; as wide as its own shape makes it.
        Item {
        id: gameArt
            x: vpx(67); y: vpx(16)
            height: vpx(62)
            width: boxImg.status === Image.Ready && boxImg.implicitHeight > 0
                   ? Math.min(vpx(110), Math.round(height * boxImg.implicitWidth / boxImg.implicitHeight)) : vpx(46)
            Image {
            id: boxImg
                anchors.fill: parent
                source: root.boxArt
                fillMode: Image.PreserveAspectFit
                asynchronous: true; smooth: true; mipmap: true
                sourceSize: Qt.size(hrpx(128), hrpx(128))
            }
            Rectangle {
                visible: boxImg.status !== Image.Ready
                anchors.fill: parent
                radius: vpx(4); color: Qt.rgba(1, 1, 1, 0.08)
            }
        }
        Column {
            anchors { left: gameArt.right; leftMargin: vpx(14); right: pageTabBar.left; rightMargin: vpx(30); verticalCenter: gameArt.verticalCenter }
            // Long titles wrap onto a second line (then end in …).
            Text {
                width: parent.width
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                lineHeight: 0.92
                text: det.Title || (cheevosData.statusText || "Loading…")
                color: "white"; font.family: titleFont.name; font.pixelSize: fpx(19)
            }
            Text {
                text: det.ConsoleName || ""
                color: "#d0d0d0"; font.family: bodyFont.name; font.pixelSize: fpx(13)
            }
        }
        RATabBar {
        id: pageTabBar
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: vpx(22) }
            tabs: root.pageTabs
            current: root.pageTab
            focused: root.tabsFocused
            onTabClicked: root.tabClicked(index)
        }
        StatusCluster { page: "RetroAchievements"; anchors.fill: parent; z: 50; dark: false }

        // Mythic Achievement card, as on the console: the locked wreath and
        // progress until the game is 100%, then the Mythic star and when. A
        // near-solid grey box; it's focusable (zone 0: Up from the toolbar)
        // and only then wears the focus frame and its glow. A opens your
        // Mythic collection (RAMythicCollection).
        Item {
        id: mythicCard
            readonly property bool hot: root.zone === 0 && !root.railFocus && root.activeFocus && !root.popupOpen
            x: vpx(67); y: vpx(124)
            width: vpx(467); height: vpx(113)
            Rectangle {
                anchors.fill: parent; radius: vpx(6)
                color: Qt.rgba(0.2, 0.2, 0.2, 0.9)
            }
            RAFocus { on: mythicCard.hot; radius: vpx(6) }
            TapHandler {
                onTapped: {
                    root.railFocus = false; root.forceActiveFocus();
                    if (root.zone === 0) root.openCollection(); else { root.zone = 0; playNav(); }
                }
            }
            Image {
            id: mythicIcon
                x: vpx(10); anchors.verticalCenter: parent.verticalCenter
                width: vpx(88); height: width
                sourceSize: Qt.size(Math.max(hrpx(88), Math.ceil(width)), Math.max(hrpx(88), Math.ceil(height)))
                smooth: true
                // An Xbox title: the Mythic emblem's files (locked / unlocked) when they're there.
                readonly property string xboxFile: xboxEmblems.mythic(root.mythic)      // every source (build 204)
                fillMode: Image.PreserveAspectFit
                scale: xboxFile !== "" ? 0.82 : 1
                // Unlocked: it follows your accent. Locked is gray: as it is.
                layer.enabled: xboxFile !== "" && root.mythic && xboxEmblems.tintOn
                layer.smooth: true
                layer.effect: XboxEmblemTint { fileHue: xboxEmblems.mythicHue }
                source: xboxFile !== "" ? xboxFile
                      : root.mythic ? Emb.dataUrl(Emb.mythic(theme.accent, "g")) : Emb.dataUrl(Emb.mythicLocked(theme.accent, "q"))
            }
            Column {
                anchors { left: mythicIcon.right; leftMargin: vpx(12); right: parent.right; rightMargin: vpx(20); verticalCenter: parent.verticalCenter }
                spacing: vpx(4)
                Text {
                    text: "Mythic Achievement"
                    color: "white"; font.family: titleFont.name; font.pixelSize: fpx(16)
                }
                Text {
                    visible: root.mythic
                    width: parent.width; elide: Text.ElideRight
                    text: (det.Award === "mastered" ? "Mastered in Hardcore" : "Every achievement unlocked")
                          + (det.AwardDate ? "  ·  " + Qt.formatDate(new Date(Date.parse(det.AwardDate)), "MMM d, yyyy") : "")
                    color: "#dddddd"; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
                // Locked: trophy count on the left, percent on the right, bar.
                Item {
                    visible: !root.mythic
                    width: parent.width; height: vpx(26)
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: vpx(6)
                        Image {
                            width: vpx(18); height: width; anchors.verticalCenter: parent.verticalCenter
                            source: "../assets/images/trophy_outline.svg"; sourceSize: Qt.size(hrpx(24), hrpx(24))
                        }
                        Text { text: root.unlocked + (det.Partial ? "" : "/" + root.total); color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(20) }
                    }
                    Text {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        text: root.pct + "%"; color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(20)
                    }
                }
                Item {
                    visible: !root.mythic
                    width: parent.width; height: vpx(4)
                    Rectangle { anchors.fill: parent; color: Qt.rgba(1, 1, 1, 0.18) }
                    Rectangle { width: parent.width * root.pct / 100; height: parent.height; color: root.light(root.cAccent, 0.2) }
                }
            }
        }

        // Points / Achievements / Overall progress
        // Centred on the Mythic card's height, as on the console.
        Row {
        id: heroStats
            x: mythicCard.x + mythicCard.width + vpx(60); y: mythicCard.y + (mythicCard.height - height) / 2
            spacing: vpx(56)
            Column {
                visible: !root.isSteam
                Text { text: root.isXbox ? "Gamerscore" : "Points"; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(15) }
                Row {
                    spacing: vpx(6)
                    PointsGlyph { size: vpx(18); fill: "#ececec"; textColor: root.band; letter: root.isXbox ? "G" : "P"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: (det.ScoreAchieved || 0) + "/" + (det.PossibleScore || 0); color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(26) }
                }
            }
            // Steam has no points: your time in the game instead.
            Column {
                visible: root.isSteam
                Text { text: "Time played"; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(15) }
                Text { text: root.playTimeText((det.Playtime || 0) * 60); color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(26) }
            }
            Column {
                Text { text: "Achievements"; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(15) }
                Row {
                    spacing: vpx(6)
                    Image {
                        width: vpx(22); height: width; anchors.verticalCenter: parent.verticalCenter
                        source: "../assets/images/trophy_outline.svg"; sourceSize: Qt.size(hrpx(28), hrpx(28))
                    }
                    Text { text: root.unlocked + (det.Partial ? "" : "/" + root.total); color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(26) }
                }
            }
            Column {
                Text { text: "Overall progress"; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(15) }
                Text { text: root.pct + "%"; color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(26) }
            }
        }
    }

    // ── Rail ─────────────────────────────────────────────────────────────
    Item {
    id: rail
        visible: !root.statsTab
        anchors { left: parent.left; top: hero.bottom; bottom: parent.bottom }
        width: vpx(322)
        Column {
            y: vpx(33); width: parent.width
            Repeater {
                model: root.railNames
                // As in Settings: an accent plate while the rail has focus, a
                // grey plate with an accent edge otherwise.
                delegate: Rectangle {
                    readonly property bool on: index === root.railIndex
                    readonly property bool hot: on && root.railFocus && root.activeFocus
                    readonly property color ink: hot ? (root.accentIsLight ? "#111111" : "white") : theme.text
                    width: rail.width; height: vpx(42)
                    color: hot ? Qt.lighter(theme.accent, 1.28) : (on ? root.railSel : "transparent")      // focused: the bright accent, as the tab pill
                    Rectangle {
                        visible: parent.on && !parent.hot
                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                        width: vpx(5); color: theme.accent
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(97); verticalCenter: parent.verticalCenter }
                        text: modelData
                        color: parent.ink; opacity: parent.on ? 1 : 0.8
                        font.family: bodyFont.name; font.pixelSize: fpx(17)
                    }
                    TapHandler { onTapped: { root.railIndex = index; playNav(); } }
                }
            }
        }
    }
    Rectangle {
        visible: rail.visible
        anchors { left: rail.right; top: hero.bottom; bottom: parent.bottom }
        width: vpx(1); color: theme.text; opacity: 0.12
    }

    // ── Sort and Filter ──────────────────────────────────────────────────
    Item {
    id: toolRow
        visible: root.isList
        z: root.sortMenuOpen ? 6 : 0      // the drop-down hangs over the list
        anchors { left: rail.right; leftMargin: vpx(31); right: parent.right; rightMargin: vpx(67); top: hero.bottom; topMargin: vpx(23) }
        height: vpx(39)
        Rectangle {
        id: sortBox
            readonly property bool hot: root.zone === 1 && root.toolIndex === 0 && !root.railFocus && root.activeFocus && !root.sortMenuOpen
            width: vpx(280); height: parent.height
            color: root.cardColor; radius: vpx(4)
            RAFocus { on: sortBox.hot }
            Text {
                anchors { left: parent.left; leftMargin: vpx(13); verticalCenter: parent.verticalCenter }
                text: root.sortNames[root.sortIndex]
                color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            RAIcon { anchors { right: parent.right; rightMargin: vpx(13); verticalCenter: parent.verticalCenter } source: "../assets/images/fluent/chevron_down.svg" }
            TapHandler { onTapped: { root.zone = 1; root.toolIndex = 0; root.railFocus = false; root.forceActiveFocus(); root.openSortMenu(); } }
        }
        Rectangle {
        id: dirBtn
            readonly property bool hot: root.zone === 1 && root.toolIndex === 1 && !root.railFocus && root.activeFocus
            anchors { left: sortBox.right; leftMargin: vpx(10) }
            width: parent.height; height: parent.height
            color: root.cardColor; radius: vpx(4)
            RAFocus { on: dirBtn.hot }
            RAIcon {
                anchors.centerIn: parent
                size: vpx(20)
                source: "../assets/images/fluent/" + (cheevosData.sortReverse ? "arrow_sort_up" : "arrow_sort_down") + ".svg"
            }
            TapHandler { onTapped: { root.zone = 1; root.toolIndex = 1; root.railFocus = false; root.forceActiveFocus(); root.pressTool(); } }
        }
        Text {
            visible: !root.searching            // the search bar takes its place
            anchors { left: dirBtn.right; leftMargin: vpx(16); right: filterApplied.left; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
            elide: Text.ElideRight
            // An Xbox 360 game with only its unlocked ones: say so beside the count.
            text: root.displayList.length + (root.displayList.length === 1 ? " achievement" : " achievements")
                  + (root.isXbox && xboxData.gameNote !== "" ? "  ·  " + xboxData.gameNote : "")
                  + (root.query !== "" ? "  \u00B7  \u201C" + root.query + "\u201D" : "")
            color: theme.text; opacity: 0.6
            font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
        Rectangle {
        id: filterBox
            readonly property bool hot: root.zone === 1 && root.toolIndex === 2 && !root.railFocus && root.activeFocus
            anchors { right: searchBtn.left; rightMargin: vpx(10) }
            width: filterRow.implicitWidth + vpx(30); height: parent.height
            color: root.cardColor; radius: vpx(4)
            RAFocus { on: filterBox.hot }
            Row {
            id: filterRow
                anchors.centerIn: parent
                spacing: vpx(8)
                RAIcon { source: "../assets/images/fluent/filter.svg"; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: "Filter"
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
                }
            }
            TapHandler { onTapped: { root.zone = 1; root.toolIndex = 2; root.railFocus = false; root.forceActiveFocus(); root.openFilters(); } }
        }
        Text {
        id: filterApplied
            visible: root.filtered
            anchors { right: filterBox.left; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
            text: "Filter applied"
            color: theme.text; opacity: 0.6
            font.family: bodyFont.name; font.pixelSize: fpx(16)
        }
        // Search, at the right end; its bar slides out to the left, stopping
        // short of the sort-direction button.
        Rectangle {
        id: searchBtn
            readonly property bool hot: root.zone === 1 && root.toolIndex === 3 && !root.railFocus && root.activeFocus && !root.searching
            anchors.right: parent.right
            width: parent.height; height: parent.height
            color: root.searching ? theme.accent : root.cardColor
            radius: vpx(4)
            RAFocus { on: searchBtn.hot }
            RAIcon { anchors.centerIn: parent; size: vpx(20); source: "../assets/images/fluent/search_list.svg" }
            // A dot while a search narrows the list.
            Rectangle {
                visible: root.query !== "" && !root.searching
                anchors { right: parent.right; top: parent.top; margins: vpx(6) }
                width: vpx(8); height: width; radius: width / 2
                color: theme.accent
            }
            TapHandler { onTapped: { root.zone = 1; root.toolIndex = 3; root.railFocus = false; root.forceActiveFocus(); root.openSearch(); } }
        }
        RASearchBar {
            anchors { right: searchBtn.left; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
            height: parent.height
            z: 2
            open: root.searching
            query: root.query
            placeholder: "Search achievements"
            maxWidth: Math.min(vpx(560), searchBtn.x - vpx(10) - (dirBtn.x + dirBtn.width + vpx(16)))
        }
        RASortMenu {
            visible: root.sortMenuOpen
            // Centred on the sort box, as on the console.
            x: sortBox.x; y: sortBox.height / 2 - height / 2
            width: sortBox.width
            names: root.sortNames
            index: root.sortMenuIndex
            hasFocus: root.activeFocus
            onPicked: { root.sortMenuIndex = i; root.pickSort(); }
        }
    }

    // ── Achievements ─────────────────────────────────────────────────────
    ListView {
    id: list
        visible: root.isList
        // Padding = the focus frame's reach, so the clip never cuts it; the
        // focused card stays in the top slot; the list runs to the bottom of the screen (its bottom padding clears the prompt pill).
        anchors { left: rail.right; leftMargin: vpx(17); right: parent.right; rightMargin: vpx(53); top: toolRow.bottom; topMargin: vpx(0); bottom: parent.bottom }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
        clip: true
        model: root.displayList
        spacing: vpx(14)
        keyNavigationEnabled: false
        cacheBuffer: vpx(300)
        highlightMoveDuration: 120
        preferredHighlightBegin: vpx(14)
        preferredHighlightEnd: vpx(14) + vpx(150)
        highlightRangeMode: ListView.StrictlyEnforceRange

        Column {
        anchors { top: parent.top; topMargin: vpx(30); horizontalCenter: parent.horizontalCenter }
        width: parent.width - vpx(80)
        spacing: vpx(18)
        visible: root.displayList.length === 0
        Text {
            text: cheevosData.setFilter === "unofficial" && cheevosData.unofficialState === 1 ? "Loading unofficial achievements\u2026"
                : cheevosData.setFilter === "unofficial" && cheevosData.unofficialCount === 0 ? "No unofficial achievements for this game"
                : cheevosData.setFilter === "subsets" && cheevosData.subsetNames.length === 0 ? "No subsets for this game"
                : cheevosData.statusText !== "" ? cheevosData.statusText
                : "Nothing matches these filters"
            // Xbox's replies (one line per route tried) wrap rather than run off.
            width: parent.width; wrapMode: Text.WrapAtWordBoundaryOrAnywhere; horizontalAlignment: Text.AlignHCenter
            color: theme.text; opacity: 0.55
            font.family: bodyFont.name; font.pixelSize: root.isXbox && xboxData.gameDiag !== "" ? fpx(14) : fpx(18)
        }
        // Xbox, nothing came back: Retry (X) asks again now; Copy diagnostics
        // (A) puts the block on the clipboard for a bug report.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: vpx(16)
            visible: root.isXbox && xboxData.gameDiag !== "" && xboxData.gameState !== 1
            Repeater {
                model: [ { key: "X", label: "Retry", act: "retry" },
                         { key: "A", label: root.diagCopied ? "Copied" : "Copy diagnostics", act: "copy" } ]
                delegate: Rectangle {
                    height: vpx(40); radius: height / 2
                    width: pillRow.width + vpx(28)
                    color: pillMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.10)
                    border.width: vpx(1); border.color: Qt.rgba(1, 1, 1, 0.22)
                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: vpx(10)
                        Rectangle {
                            width: vpx(24); height: width; radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: modelData.key === "X" ? "#1f6fd1" : "#3d9b2f"
                            Text { anchors.centerIn: parent; text: modelData.key; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(13); font.bold: true }
                        }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.label; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                    }
                    MouseArea {
                        id: pillMouse
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: { if (modelData.act === "retry") root.retryXbox(); else root.copyDiag(); }
                    }
                }
            }
        }
        }

        delegate: Item {
        id: card
            readonly property var ach: modelData
            readonly property bool earned: ach.DateEarned > 0
            readonly property var tier: cheevosData.rarityTier(ach.Rarity)
            // The diamond: Very / Ultra Rare; on an Xbox title, as the console
            // marks them, anything under 10 % of gamers.
            readonly property bool xboxAch: ach.Source === "xbox"
            readonly property bool rare: xboxAch ? (ach.Rarity > 0 && ach.Rarity < 10) : tier.rank >= 3
            readonly property bool selected: index === root.currentIndex && root.zone === 2 && !root.railFocus && root.activeFocus
            readonly property bool steamAch: ach.Source === "steam"
            readonly property bool extAch: ach.Source === "steam" || ach.Source === "xbox"
            // Xbox One/Series achievement art is a wide picture (16:9, full
            // size): cropped to the panel and decoded at its size. Xbox 360
            // tiles are 64x64 at the source: drawn near that size on a plate.
            readonly property bool xboxArt: ach.Source === "xbox" && ach.BadgeName !== "x360tile"
            readonly property bool tile360: ach.Source === "xbox" && ach.BadgeName === "x360tile"
            readonly property string badge: extAch ? (earned ? ach.Icon : ach.IconLocked)
                : ach.BadgeName !== ""
                ? "https://media.retroachievements.org/Badge/" + ach.BadgeName + (earned ? "" : "_lock") + ".png" : ""
            width: list.width - vpx(28); height: vpx(150)

            Rectangle { anchors.fill: parent; radius: vpx(4); color: root.cardColor }
            RAFocus { on: card.selected }

            // The badge in a 16:9 panel, as on the console. An RA badge or a
            // Steam icon is a small square: it sits whole, square and as tall
            // as the card in the middle of the panel, which is filled with
            // the badge's own edge colour (ArtColors, in AchievementsView;
            // the card's colour until that is known), with a short soft
            // blend at the badge's sides. Nothing stretched. Xbox One/Series
            // art is wide: cropped to the panel. Flush left and rounded with
            // the card. Locked ones are RA's grey version, with a lock.
            Item {
            id: wideArt
                width: Math.round(parent.height * 16 / 9)
                height: parent.height
                clip: true                        // cuts away the right-hand corners below
                readonly property bool square: !card.xboxArt && !card.tile360
                readonly property string sampled: square && card.badge !== "" ? (artColors.version, artColors.colorOf(card.badge, false)) : ""
                readonly property color fill: sampled !== "" ? sampled : root.cardColor
                Image {
                id: artSrc
                    source: card.badge
                    visible: false                // decoder for RoundedArt
                    asynchronous: true
                    smooth: card.extAch         // crisp pixels, as RA draws them; Steam's icons and Xbox's art are pictures (a 360 tile too: doubled without smoothing, its anti-aliased edges turn to stairs)
                    sourceSize: card.xboxArt ? Qt.size(decodePxFor(wideArt.width), decodePxFor(wideArt.height)) : Qt.size(hrpx(64), hrpx(64))
                }
                // Square badge: the panel in its edge colour (reaches past
                // the clip on the right, so only the left corners round),
                // the badge whole in the middle, a short blend either side.
                Rectangle {
                    visible: wideArt.square
                    width: parent.width + vpx(8); height: parent.height
                    radius: vpx(4)
                    color: wideArt.fill
                }
                Item {
                    visible: wideArt.square && artSrc.status === Image.Ready
                    anchors.centerIn: parent
                    width: parent.height; height: parent.height
                    RoundedArt { anchors.fill: parent; source: artSrc; radius: 0 }
                    Rectangle {
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                        width: Math.ceil(parent.width / 8) + 1
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: wideArt.fill }
                            GradientStop { position: 1.0; color: Qt.rgba(wideArt.fill.r, wideArt.fill.g, wideArt.fill.b, 0) } }
                    }
                    Rectangle {
                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                        width: Math.ceil(parent.width / 8) + 1
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.rgba(wideArt.fill.r, wideArt.fill.g, wideArt.fill.b, 0) }
                            GradientStop { position: 1.0; color: wideArt.fill } }
                    }
                }
                // Xbox One/Series art: cropped to the panel (reaches past the
                // clip on the right, so only the left corners round).
                RoundedArt {
                    width: parent.width + vpx(8); height: parent.height
                    source: artSrc
                    crop: true
                    radius: vpx(4)
                    visible: artSrc.status === Image.Ready && card.xboxArt
                }
                // Xbox 360: the 64 px tile at twice its size, in the middle of the
                // panel, straight on the card: the row is one color.
                RoundedArt {
                    visible: card.tile360 && artSrc.status === Image.Ready
                    x: Math.round((wideArt.width - width) / 2); y: Math.round((wideArt.height - height) / 2)
                    width: root.tilePx; height: width
                    source: artSrc
                    radius: vpx(3)
                }
                Image {
                    visible: !card.earned
                    anchors { right: parent.right; bottom: parent.bottom; margins: vpx(8) }
                    width: vpx(18); height: width
                    source: "../assets/images/fluent/lock.svg"; sourceSize: Qt.size(hrpx(24), hrpx(24))
                }
            }

            Column {
                anchors { left: wideArt.right; leftMargin: vpx(17); right: parent.right; rightMargin: vpx(90); top: parent.top; topMargin: vpx(11) }
                spacing: vpx(2)
                opacity: card.earned ? 1 : 0.8
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: ach.Title
                    color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(17)
                }
                Text {
                    width: parent.width; elide: Text.ElideRight; maximumLineCount: 1
                    text: ach.Description
                    color: theme.text; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(14)
                }
                Row {
                    topPadding: vpx(4)
                    spacing: vpx(6)
                    Text {
                        visible: card.tier.rank > 0 && !card.xboxAch       // Xbox: the percent alone, as the console (the diamond says rare)
                        text: card.tier.name
                        color: card.tier.color
                        font.family: titleFont.name; font.pixelSize: fpx(13)
                    }
                    Text {
                        text: !(ach.Rarity > 0) ? ""
                            : card.xboxAch ? Number(ach.Rarity).toFixed(2) + "% of gamers unlocked this"
                            : (card.tier.rank > 0 ? "\u00B7  " : "") + ach.Rarity + "% of players unlocked this"
                        color: theme.text; opacity: 0.55; font.family: bodyFont.name; font.pixelSize: fpx(13)
                    }
                }
                // Xbox, locked: a small lock in place of the word, as the console.
                RAIcon {
                    visible: card.xboxAch && !card.earned
                    size: vpx(14); opacity: 0.85
                    source: "../assets/images/fluent/lock.svg"
                }
                Text {
                    visible: text !== ""
                    text: (card.earned ? "Unlocked " + root.fmtDate(ach.DateEarned) + (card.extAch ? "" : ach.Hardcore ? "  ·  hardcore" : "  ·  softcore")
                                       : card.xboxAch ? (ach.Secret ? "secret" : "")
                                       : ("Locked" + (ach.Secret ? "  ·  secret" : "") + (ach.Type === "missable" ? "  ·  missable" : "")))
                          + (ach.Set === "Unofficial" ? "  ·  unofficial" : ach.Set ? "  ·  " + ach.Set + " subset" : "")
                    color: theme.text; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
            }
            Row {
                anchors { right: parent.right; rightMargin: vpx(17); top: parent.top; topMargin: vpx(13) }
                spacing: vpx(6)
                RAIcon { visible: card.rare; size: vpx(16); source: "../assets/images/fluent/diamond.svg"; anchors.verticalCenter: parent.verticalCenter }
                PointsGlyph { visible: !card.steamAch; letter: ach.Source === "xbox" ? "G" : "P"; size: vpx(15); fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: root.cardColor; anchors.verticalCenter: parent.verticalCenter }
                Text { visible: !card.steamAch; text: ach.Points; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
            }
            Rectangle {
                anchors { left: wideArt.right; leftMargin: vpx(17); right: parent.right; rightMargin: vpx(17); bottom: parent.bottom; bottomMargin: vpx(10) }
                height: vpx(3)
                color: card.earned ? root.light(root.cAccent, whiteBackground ? 0 : 0.15) : (whiteBackground ? "#d8d8d8" : "#3e3e3e")
            }
            TapHandler {
                onTapped: {
                    if (card.selected) { root.openDetail(); return; }
                    root.zone = 2; root.railFocus = false; root.currentIndex = index; root.forceActiveFocus();
                }
            }
        }
    }
    WheelNav {
        anchors.fill: list
        view: list
        columns: 1
        active: !searchOpen
        onStepped: function(quiet) { if (!quiet) playNav(); }
    }

    // ── Stats ────────────────────────────────────────────────────────────
    // Tiles with what RA and Pegasus know about you and this game. Pegasus
    // tiles need the game in your library; RA's rank is fetched on opening.
    readonly property var statTiles: {
        var lg = localGame, d = det, out = [];
        var dateOf = function(s) { var ms = Date.parse(s); return isNaN(ms) ? "" : Qt.formatDate(new Date(ms), "MMM d, yyyy"); };
        if (isXbox) {
            out.push(["Gamerscore",    (d.ScoreAchieved || 0) + " / " + (d.PossibleScore || 0), "G"]);
            out.push(["Achievements",  (d.NumAwardedToUser || 0) + " / " + (d.NumAchievements || 0), pct + "% complete"]);
            // Xbox's own stats for the title (achievements/stats, OpenXBL):
            // time played first, as the console; then whatever else it has.
            var xs = xboxData.gameStatsFor === String(d.TitleID) ? xboxData.gameStats : [], more = [];
            for (var xi = 0; xi < xs.length; xi++) {
                var v = parseFloat(xs[xi].value);
                if (xs[xi].name === "MinutesPlayed" && v >= 0) out.push(["Time played", v >= 60 ? Math.floor(v / 60) + " h " + Math.round(v % 60) + " m" : Math.round(v) + " m", "from Xbox"]);
                else if (!isNaN(v)) more.push([xs[xi].label.replace(/([a-z])([A-Z])/g, "$1 $2"), cheevosData.raFmt(Math.round(v)), "from Xbox"]);
            }
            out.push(["Last played",   d.LastPlayed > 0 ? fmtDate(d.LastPlayed) : "-", "from Xbox"]);
            out.push(["Rarest unlock", d.RarestPct > 0 ? d.RarestPct + "%" : "-", d.RarestTitle || ""]);
            out.push(["First unlock",  d.FirstUnlock > 0 ? fmtDate(d.FirstUnlock) : "-", ""]);
            out.push(["Latest unlock", d.LatestUnlock > 0 ? fmtDate(d.LatestUnlock) : "-", ""]);
            for (var mi = 0; mi < more.length && mi < 6; mi++) out.push(more[mi]);
            out.push(["In your library", lg ? "Yes" : "No", lg ? (lg.collections.count > 0 ? lg.collections.get(0).name : "") : "no game of yours has this title"]);
            return out;
        }
        if (isSteam) {
            out.push(["Time played",   playTimeText((d.Playtime || 0) * 60), "from Steam"]);
            out.push(["Last played",   d.LastPlayed > 0 ? fmtDate(d.LastPlayed) : "\u2014", "from Steam"]);
            out.push(["Achievements",  (d.NumAwardedToUser || 0) + " / " + (d.NumAchievements || 0), pct + "% complete"]);
            out.push(["Rarest unlock", d.RarestPct > 0 ? d.RarestPct + "%" : "\u2014", d.RarestTitle || ""]);
            out.push(["First unlock",  d.FirstUnlock > 0 ? fmtDate(d.FirstUnlock) : "\u2014", ""]);
            out.push(["Latest unlock", d.LatestUnlock > 0 ? fmtDate(d.LatestUnlock) : "\u2014", ""]);
            // The game's own stats (Steam's GetUserStatsForGame), when it has named ones.
            var gs = steamData.gameStatsFor === d.AppID ? steamData.gameStats : [];
            for (var si = 0; si < gs.length; si++) out.push([gs[si].label, cheevosData.raFmt(gs[si].value), "from the game"]);
            out.push(["In your library", lg ? "Yes" : "No", lg ? (lg.collections.count > 0 ? lg.collections.get(0).name : "") : "no game of yours has this title"]);
            return out;
        }
        out.push(["Time played",    lg ? playTimeText(lg.playTime) : "\u2014", lg ? "from Pegasus" : "not in your library"]);
        out.push(["Times launched", lg ? String(lg.playCount || 0) : "\u2014", lg ? "from Pegasus" : ""]);
        out.push(["Last played",    (lg && lg.lastPlayed && !isNaN(lg.lastPlayed.getTime()) && lg.lastPlayed.getTime() > 0) ? Qt.formatDate(lg.lastPlayed, "MMM d, yyyy") : "\u2014", lg ? "from Pegasus" : ""]);
        out.push(["Points", (d.ScoreAchieved || 0) + " / " + (d.PossibleScore || 0), "hardcore " + (d.PointsHardcore || 0) + "  \u00B7  softcore " + (d.PointsSoftcore || 0)]);
        out.push(["RetroPoints", cheevosData.raFmt(d.TrueRatioEarned || 0), "weighted by rarity"]);
        out.push(["Unlocked in hardcore", (d.NumAwardedToUserHardcore || 0) + " / " + (d.NumAchievements || 0), ""]);
        out.push(["Rarest unlock", d.RarestPct > 0 ? d.RarestPct + "%" : "\u2014", d.RarestTitle || ""]);
        out.push(["First unlock", d.FirstUnlock > 0 ? fmtDate(d.FirstUnlock) : "\u2014", ""]);
        out.push(["Latest unlock", d.LatestUnlock > 0 ? fmtDate(d.LatestUnlock) : "\u2014", ""]);
        var aw = d.Award === "mastered" ? "Mastered" : d.Award === "completed" ? "Completed \u00B7 Casual" : d.Award === "beaten-hardcore" ? "Beaten"
               : d.Award === "beaten-softcore" ? "Beaten \u00B7 softcore" : "None yet";
        out.push(["Award", aw, d.AwardDate ? dateOf(d.AwardDate) : ""]);
        out.push(["Players", cheevosData.raFmt(d.Players || 0), cheevosData.raFmt(d.PlayersHardcore || 0) + " in hardcore"]);
        out.push(["Your rank", cheevosData.gameRank > 0 ? "#" + cheevosData.raFmt(cheevosData.gameRank) : (cheevosData.gameRank < 0 ? "\u2026" : "\u2014"), "of this game's players"]);
        return out;
    }
    // Two columns of big tiles, as on the console's Stats view. Right from
    // the rail reaches them; they scroll with the cursor.
    GridView {
    id: statsView
        visible: root.onStats
        anchors { left: root.statsTab ? parent.left : rail.right; leftMargin: root.statsTab ? vpx(53) : vpx(17); right: parent.right; rightMargin: vpx(53); top: hero.bottom; topMargin: vpx(9); bottom: parent.bottom }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
        clip: true
        interactive: true
        keyNavigationEnabled: false
        model: root.onStats ? root.statTiles : []
        cellWidth: Math.floor((width - leftMargin - rightMargin) / 2)
        cellHeight: vpx(146)
        currentIndex: root.onStats ? root.viewIndex : -1
        highlightMoveDuration: 120
        preferredHighlightBegin: vpx(14)
        preferredHighlightEnd: height - vpx(14) - helpPad
        highlightRangeMode: GridView.ApplyRange
        delegate: Item {
            width: statsView.cellWidth; height: statsView.cellHeight
            Rectangle {
                anchors { fill: parent; rightMargin: vpx(14); bottomMargin: vpx(14) }
                radius: vpx(4); color: root.cardColor
                RAFocus { on: index === root.viewIndex && root.zone === 3 && !root.railFocus && root.activeFocus && !root.popupOpen }
                Column {
                    anchors { left: parent.left; leftMargin: vpx(24); right: parent.right; rightMargin: vpx(18); verticalCenter: parent.verticalCenter }
                    spacing: vpx(4)
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData[0]; color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(18) }
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData[1]; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(38) }
                    // Always there (blank when empty) so every tile's lines sit at the same height.
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData[2] || " "; color: theme.text; opacity: 0.75; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                }
            }
            TapHandler { onTapped: { root.railFocus = false; root.zone = 3; root.viewIndex = index; root.forceActiveFocus(); } }
        }
    }

    // ── Finding the game: covers the page (keeping the tabs) until it's found
    Rectangle {
    id: lookupCover
        visible: root.lookup !== ""
        anchors.fill: parent
        z: 40                       // over the page, under the clock (50) and the prompts
        color: theme.main
        MouseArea { anchors.fill: parent; onClicked: if (root.lookup === "notfound" && platform.onPegasusX) root.openRaPicker(raDetailsGame) }   // (build 397: Pegasus X only)
        RATabBar {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: vpx(22) }
            tabs: root.pageTabs
            current: root.pageTab
            focused: root.tabsFocused
            onTabClicked: root.tabClicked(index)
            // White labels: on Light they sit on a dark strip.
            Rectangle { z: -1; anchors.fill: parent; anchors.margins: -vpx(12); radius: vpx(6); color: "#202020"; visible: whiteBackground }
        }
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width - vpx(120), vpx(620))
            spacing: vpx(14)
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: raDetailsGame ? raDetailsGame.title : ""
                color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(26)
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: root.lookup === "checking" ? "Checking RetroAchievements\u2026"
                      : root.lookup === "notonra"
                        ? "Not on RetroAchievements"
                          + (cheevosData.matchHow(raDetailsGame) === "none-manual" ? "\nYou marked it that way in Pegasus X." : "")
                          + "\nTo change it, pick its game in Pegasus X's Library (RetroAchievements)."
                      : (cheevosData.lookupStatusMsg !== "" ? cheevosData.lookupStatusMsg : "No RetroAchievements game matches this one.")
                        + (cheevosData.pegasusXMatch ? "\nNot checked by Pegasus X yet." : "")
                        + (platform.onPegasusX ? "\nPress A to pick its RetroAchievements game yourself." : "")   // (build 397: Pegasus X only)
                color: theme.text; opacity: 0.65
                font.family: bodyFont.name; font.pixelSize: fpx(17)
                SequentialAnimation on opacity {
                    running: root.lookup === "checking"
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.65; duration: 600; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    // ── Prompts ──────────────────────────────────────────────────────────
    // Shown by the theme's prompt pill (Global/ButtonHelpBar.qml), like
    // every other screen's: this page hands it its model (helpModel).
    // A is always "Select" (shown only where it does something); X is
    // Refresh, as on the rest of the RA page. The achievement pop-up shows no
    // LB / RB prompts (they still step through the achievements).
    ListModel { id: localHelpModel; dynamicRoles: true }
    property alias helpModel: localHelpModel
    function updateHelp() {
        localHelpModel.clear();
        if (streamMenu.open) return;            // (the streaming pop-up shows no prompts)
        if (matchPicker.visible) {
            localHelpModel.append({ name: "Select", button: "accept" });
            localHelpModel.append({ name: "Search", button: "filters", keep: true });   // Y is shown here (the pill leaves A, B and Y out otherwise)
            localHelpModel.append({ name: "Close",  button: "cancel" });
            return;
        }
        if (collection.visible) { localHelpModel.append({ name: "Close", button: "cancel" }); return; }
        if (searching) {
            localHelpModel.append({ name: "Done", button: "accept" });
            localHelpModel.append({ name: "Back", button: "cancel" });
            return;
        }
        if (lookup !== "") {
            if (lookup === "notfound" && platform.onPegasusX) localHelpModel.append({ name: "Select", button: "accept" });
            localHelpModel.append({ name: "Back", button: "cancel" });
            return;
        }
        if (detail.visible) {
            // The single achievement view, by where the focus is:
            //   the card (panel away or out): A does the action you're on;
            //   the tracker: nothing for A (Up/Down, LB/RB move through it);
            //   the tips: X asks for them again, A only on Load more.
            // B puts a panel that is out away first, then closes the view.
            if (!detail.panelFocus) localHelpModel.append({ name: "Select", button: "accept" });
            else if (detail.helpState.indexOf("m") >= 0 && detail.helpState.indexOf("b") < 0) localHelpModel.append({ name: "Load more", button: "accept" });
            if (detail.canRefresh) localHelpModel.append({ name: "Refresh tips", button: "details" });
            localHelpModel.append({ name: detail.sideOut ? "Close panel" : "Close",  button: "cancel" });
            return;
        }
        if (sortMenuOpen) {
            localHelpModel.append({ name: "Select", button: "accept" });
            localHelpModel.append({ name: "Close",  button: "cancel" });
            return;
        }
        if (filtersOpen) {
            localHelpModel.append({ name: "Select", button: "accept" });
            localHelpModel.append({ name: "Close", button: "cancel" });
            return;
        }
        if (railFocus || zone === 0 || zone === 1 || (zone === 2 && displayList.length > 0))
            localHelpModel.append({ name: "Select", button: "accept" });
        localHelpModel.append({ name: "Refresh", button: "details" });
        localHelpModel.append({ name: "Back",    button: "cancel" });
    }
    onToolIndexChanged: updateHelp()
    onViewIndexChanged: updateHelp()
    onLocalGameChanged: updateHelp()

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onUpPressed: {
        event.accepted = true;
        if (lookup !== "") { exitUp(); return; }
        if (sortMenuOpen) { if (sortMenuIndex > 0) { sortMenuIndex--; playNav(); } return; }
        if (railFocus) { if (railIndex > 0) { railIndex--; playNav(); } else exitUp(); return; }
        if (zone === 0) { exitUp(); return; }
        if (!isList) {
            if (zone === 3) {
                if (viewIndex - viewCols >= 0) { viewIndex -= viewCols; playNav(); }
                else { zone = 0; playNav(); }            // top row of Stats: up to the Mythic card
            }
            return;
        }
        if (zone === 2) {
            if (currentIndex > 0) { currentIndex--; playNav(); }
            else { zone = 1; playNav(); }
        } else if (zone === 1) { zone = 0; playNav(); }   // toolbar: up to the Mythic card
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (lookup !== "") return;
        if (sortMenuOpen) { if (sortMenuIndex < sortNames.length - 1) { sortMenuIndex++; playNav(); } return; }
        if (railFocus) { if (railIndex < railNames.length - 1) { railIndex++; playNav(); } return; }
        if (zone === 0) {                                 // Mythic card: down into the page
            if (isList) { zone = 1; playNav(); }
            else if (viewCount > 0) { zone = 3; viewIndex = 0; playNav(); }
            return;
        }
        if (!isList) {
            if (zone === 3) {
                if (viewIndex + viewCols < viewCount) { viewIndex += viewCols; playNav(); }
                else if (Math.floor(viewIndex / viewCols) < Math.floor((viewCount - 1) / viewCols)) { viewIndex = viewCount - 1; playNav(); }
            }
            return;
        }
        if (zone === 1) { if (displayList.length > 0) { zone = 2; playNav(); } }
        else if (currentIndex < displayList.length - 1) { currentIndex++; playNav(); }
    }
    // Left reaches the rail (from the list, the button, the first of
    // Sort/Filter, or the left column of tiles); Right leaves it again: into
    // the list, the cards or the tiles (or the Launch button when empty).
    Keys.onLeftPressed: {
        event.accepted = true;
        if (railFocus || sortMenuOpen || lookup !== "") return;
        if (zone === 3 && viewCols > 1 && viewIndex % viewCols > 0) { viewIndex--; playNav(); }
        else if (zone === 1 && toolIndex > 0) { toolIndex--; playNav(); }
        else if (!statsTab) { railFocus = true; playNav(); }     // the Stats tab has no rail
    }
    Keys.onRightPressed: {
        event.accepted = true;
        if (sortMenuOpen || lookup !== "") return;
        if (railFocus) { if (isList || viewCount > 0) { enterView(); playNav(); } return; }
        if (zone === 3) { if (viewCols > 1 && viewIndex % viewCols < viewCols - 1 && viewIndex < viewCount - 1) { viewIndex++; playNav(); } }
        else if (zone === 1 && toolIndex < 3) { toolIndex++; playNav(); }
    }

    // B / mouse back. Opened from a game's details page (its trophy button):
    // straight back there. Opened on the RA page: back to Gaming, which takes
    // this tab's place again.
    function goBack() {
        // Opened from a friend's unlock: back to that card (AchievementsView).
        // (or from a game on a friend's profile: friendReturn)
        if (friendUnlock || friendReturn) { friendPending = false; friendBack(); return; }
        if (raDetailsGame || steamFromDetails) { steamFromDetails = false; previousScreen(); }
        else raCloseProgress();
    }

    function refresh() {
        playAccept();
        if (isSteam) steamData.loadGame(det.AppID);
        else if (isXbox) { if (xboxEmpty) xboxData.retryGame(); else xboxData.loadGame(det.TitleID); }
        else if (cheevosData.currentGameDetails.Title !== "")
            cheevosData.loadGameAchievements(cheevosData.currentGameID);
    }
    // Xbox, nothing came back: X retries (clears this title's saved result
    // and asks again), A copies the diagnostics.
    readonly property bool xboxEmpty: isXbox && displayList.length === 0 && xboxData.gameDiag !== "" && xboxData.gameState !== 1
    property bool diagCopied: false
    Timer { id: copiedTimer; interval: 2500; onTriggered: root.diagCopied = false }
    function retryXbox() { playAccept(); diagCopied = false; xboxData.retryGame(); }
    function copyDiag() {
        playAccept();
        clipProxy.text = cheevosData.statusText;
        clipProxy.selectAll();
        clipProxy.copy();
        clipProxy.deselect();
        diagCopied = true; copiedTimer.restart();
        console.log("[xbox] diagnostics copied to the clipboard");
    }
    TextInput { id: clipProxy; width: 0; height: 0; opacity: 0; activeFocusOnPress: false }

    Keys.onPressed: {
        // Select (the App Drawer) isn't ours: let it reach the theme, which
        // opens the drawer over this pop-up.
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        // Finding the game: A matches it by hand once it's not found; B (below,
        // left to the page) leaves; nothing else.
        if (lookup !== "" && api.keys.isAccept(event)) {
            event.accepted = true;
            if (lookup === "notfound" && !event.isAutoRepeat && platform.onPegasusX) openRaPicker(raDetailsGame);
            return;
        }
        // The sort drop-down: A picks, B closes, nothing else.
        if (sortMenuOpen) {
            event.accepted = true;
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) pickSort();
            else if (api.keys.isCancel(event)) { sortMenuOpen = false; playBack(); }
            return;
        }
        if (api.keys.isCancel(event) && !event.isAutoRepeat) { event.accepted = true; goBack(); }
        if (api.keys.isDetails(event) && !event.isAutoRepeat)  { event.accepted = true; refresh(); }
        if (api.keys.isAccept(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (railFocus) { if (isList || viewCount > 0) { enterView(); playNav(); } }
            else if (zone === 0) openCollection();
            else if (zone === 1) pressTool();
            else if (zone === 2) { if (xboxEmpty) copyDiag(); else openDetail(); }
        }
    }

    // Launch game: your copy in Pegasus (resolveLocal), when there is one.
    function launchOwnGame() {
        if (!localGame) return;
        // (the launch plays the accept: theme.qml launchGameScreen, or askDisc)
        launchGameFromRA(localGame);
    }
    function launchOrFind() { if (localGame) launchOwnGame(); else if (!isExt) openLibraryPicker(); }

    // ── Play with streaming ──────────────────────────────────────────────
    // A Steam or Xbox game with no copy of yours: the single achievement
    // view's main action reads "Play with streaming" when this device has a
    // streaming app (theme.qml streamAny), and A opens a small pop-up of
    // those it has (RAStreamMenu; the rows are streamplan.js's). An Xbox
    // game is looked up in Xbox Cloud Gaming's list when the pop-up opens
    // (XboxData.cloudCheck), for the row that opens the game itself in
    // Better xCloud. None found: "Not in your library", as before.
    // (Build 487) The same apps as the game's Welcome page (streamplan.js
    // anyFor / rows): Steam games also Steam Link and Steam, Xbox games Xbox
    // Game Pass and the Xbox app each their own row; only apps that play it.
    readonly property bool canStream: platform.isAndroid && isExt && !localGame && StreamPlan.anyFor(isXbox ? "xbox" : "steam", streamApps)
    property string streamFor: ""              // the page the check below is for
    property string streamPid: ""
    property var streamInCloud: null           // null: being checked; true / false
    readonly property var streamGame: ({ source: isXbox ? "xbox" : "steam", title: String(det.Title || ""), productId: streamPid,
                                         inCloud: !isXbox ? false : streamFor === pageKeyNow ? streamInCloud : null })
    readonly property string pageKeyNow: cheevosData.pageKey
    function openStreamMenu() {
        if (!canStream) return;
        playAccept();
        if (isXbox && streamApps.bxc >= 0 && streamFor !== pageKeyNow) {
            var key = pageKeyNow;
            streamFor = key; streamPid = ""; streamInCloud = null;
            xboxData.cloudCheck(parseInt(det.TitleID) || 0, function(pid, yes) { if (root.streamFor !== key) return; root.streamPid = pid; root.streamInCloud = yes; });
        }
        // (Build 487) One app: it opens at once, as Launch game on the game's
        // Welcome page does; more: the pop-up.
        var rows = StreamPlan.rows(streamGame, streamApps);
        if (rows.length === 1) { launchStream(rows[0], streamGame); return; }
        streamMenu.show();
        updateHelp();
    }
    function closeStreamMenu(sound) {
        streamMenu.open = false; streamMenu.focus = false;
        if (sound) playBack();
        // (back on the row it was opened from)
        if (detail.visible) detail.forceActiveFocus(); else root.forceActiveFocus();
        updateHelp();
    }
    // Change match: opened from your game's details, pick the right RA game
    // for it; otherwise pick which of your games this RA game is.
    function changeMatch() { if (isExt) return; if (raFromDetailsGame) openRaPicker(raFromDetailsGame); else openLibraryPicker(); }

    // ── Match picker ─────────────────────────────────────────────────────
    property string pickerMode: ""               // "library" | "ra"
    property var pickerGame: null                // "ra": the game of yours being matched
    // Build 397: the pickers are Pegasus X only (nothing opens them on stock
    // Pegasus; this is the backstop).
    function openLibraryPicker() {
        if (!platform.onPegasusX) return;
        var t = det.Title || "";
        pickerMode = "library"; pickerGame = null;
        matchPicker.open("Find in your library", "Which of your games is " + t + " (" + (det.ConsoleName || "") + ")?", t);
        updateHelp();
        // Your games on this RA console (all of them if none map to it).
        var cid = det.ConsoleID || 0, mine = [], all = [];
        for (var i = 0; i < api.allGames.count; i++) {
            var g = api.allGames.get(i), sys = "", onConsole = false;
            for (var c = 0; c < g.collections.count; c++) {
                var col = g.collections.get(c);
                if (c === 0) sys = col.name || col.shortName || "";
                if (cid > 0 && cheevosData.consoleIdOfColl(col) === cid) { onConsole = true; sys = col.name || col.shortName; }
            }
            var it = cheevosData.pickItem(g.title || "", sys, i);
            all.push(it);
            if (onConsole) mine.push(it);
        }
        matchPicker.setItems(mine.length > 0 ? mine : all);
    }
    // What the picker knows about each RA game it lists (id -> { title,
    // achievements, points }), saved with the pick.
    property var pickerInfo: ({})
    function openRaPicker(g) {
        if (!platform.onPegasusX) return;
        pickerMode = "ra"; pickerGame = g; pickerInfo = ({});
        matchPicker.open("Match to RetroAchievements", "Which RetroAchievements game is " + g.title + "?", g.title);
        updateHelp();
        // Pegasus X: its own list and ranking, the same as its Library's
        // picker (raListReady fills it in, below).
        if (cheevosData.pegasusXMatch && typeof Internal.settings.raLoadList === "function") {
            Internal.settings.raLoadList(g, cheevosData.collectionNameOf(g));
            return;
        }
        themeRaList(g);
    }
    // The theme's own list of the console's RA games.
    function themeRaList(g) {
        var sn = (g.collections.count > 0) ? (g.collections.get(0).shortName || "").toLowerCase() : "";
        var cid = cheevosData.consoleIdOf(sn, g) || det.ConsoleID || 0;
        if (!cid) { matchPicker.setItems([]); return; }
        cheevosData.withList(cid, function(list) {
            if (!matchPicker.visible || pickerMode !== "ra") return;
            var out = [], info = {};
            for (var i = 0; i < list.length; i++) {
                out.push(cheevosData.pickItem(list[i].Title, list[i].NumAchievements + " achievements", list[i].ID));
                info[list[i].ID] = { title: list[i].Title, achievements: list[i].NumAchievements, points: list[i].Points || 0 };
            }
            pickerInfo = info;
            matchPicker.setItems(out);
        });
    }
    Connections {
        target: cheevosData.pegasusXMatch ? Internal.settings : null
        ignoreUnknownSignals: true
        onRaListReady: {
            if (!matchPicker.visible || root.pickerMode !== "ra" || !root.pickerGame) return;
            var g = root.pickerGame;
            var list = error ? [] : Internal.settings.raCandidates(g, cheevosData.collectionNameOf(g), g.title);
            if (!list || list.length === 0) { root.themeRaList(g); return; }   // fall back to the theme's list
            var out = [], info = {};
            for (var i = 0; i < list.length; i++) {
                var c = list[i];
                out.push(cheevosData.pickItem(c.title, c.achievements + " achievements", c.id));
                info[c.id] = { title: c.title, achievements: c.achievements, points: c.points };
            }
            root.pickerInfo = info;
            matchPicker.setItems(out);
        }
    }
    function applyPick(value) {
        if (pickerMode === "library") {
            var g = api.allGames.get(value);
            cheevosData.setPair(g, cheevosData.currentGameID,
                                { title: det.Title, achievements: det.NumAchievements, points: det.PossibleScore });
            resolveLocal(true);
        } else if (pickerMode === "ra" && pickerGame) {
            cheevosData.setPair(pickerGame, value, pickerInfo[value]);
            if (value !== cheevosData.currentGameID || lookup !== "") {
                cheevosData.loadGameAchievements(value);
                currentIndex = 0;
            }
            lookup = "";
            resolveLocal(true);
        }
    }
    // Clickable prompts: each does what its button does.
    function helpAction(button) {
        if (streamMenu.open) { if (button === "cancel") closeStreamMenu(true); return true; }
        if (collection.visible) { if (button === "cancel" || button === "accept") collection.close(); return true; }
        if (sortMenuOpen) {
            if (button === "accept") pickSort();
            else if (button === "cancel") { sortMenuOpen = false; playBack(); }
            return true;
        }
        if (detail.visible) {
            if (button === "accept") detail.press();
            else if (button === "details") detail.refreshTips();
            else if (button === "prevPage") detail.step(-1);
            else if (button === "nextPage") detail.step(1);
            else if (button === "cancel") detail.back();
            return true;
        }
        if (matchPicker.visible) {
            if (button === "accept") matchPicker.pick();
            else if (button === "filters") { matchPicker.onSearch = true; matchPicker.openKeyboard(); }
            else if (button === "cancel") matchPicker.close();
            return true;
        }
        if (filtersOpen) {
            if (button === "accept") filterDlg.accept();
            else if (button === "cancel") filterDlg.close(false);
            return true;
        }
        if (button === "cancel") goBack();
        else if (button === "details") refresh();
        else if (button === "accept") {
            if (railFocus) enterView();
            else if (zone === 0) openCollection();
            else if (zone === 1) pressTool();
            else if (zone === 2) { if (xboxEmpty) copyDiag(); else openDetail(); }
        }
        else return false;
        return true;
    }

    // A on an achievement: the pop-up with Launch game and Change match.
    RAAchievementDetail {
    id: detail
        host: root
        onClosed: { root.friendHeld = false; detail.focus = false; root.forceActiveFocus(); root.updateHelp(); }
        onHelpStateChanged: root.updateHelp()
        onCanRefreshChanged: root.updateHelp()
        onAchIdChanged: root.updateHelp()
    }
    // A on the Mythic card: your Mythic collection (the game list loads first
    // when it isn't yet: opened from a details page it may not have).
    // Search: the on-screen keyboard near the bottom; the list narrows as
    // you type. Accept or B puts it away and keeps the search.
    Loader {
    id: kbLoader
        active: root.searching
        focus: root.searching
        z: 30
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: vpx(14) }
        onLoaded: item.forceActiveFocus()
        sourceComponent: Component {
            VirtualKeyboard {
                text: root.query
                showTextField: false
                suggestions: root.suggestions
                onSuggestionPicked: { root.query = word; root.currentIndex = 0; }
                onTextEdited: { root.query = newText; root.currentIndex = 0; }
                onAccepted: root.closeSearch()
                onCancelled: root.closeSearch()
            }
        }
    }

    function openCollection() {
        if (isExt) return;              // RA's Mythic collection
        if (!cheevosData.libraryLoaded) cheevosData.loadLibrary();
        collection.open();
        updateHelp();
    }
    RAMythicCollection {
    id: collection
        onClosed: { collection.focus = false; root.forceActiveFocus(); root.updateHelp(); }
    }

    // quiet: opened by the page itself (a friend's unlock, once its list has
    // arrived); the press that asked for it played its accept back then.
    function openDetail(quiet) {
        if (displayList.length === 0) return;
        detail.open(quiet === true);
        updateHelp();
    }

    // ── Opened from a friend's unlock (Social's feed, a game's Feed tab) ──
    // friendUnlock: { source "ra" | "steam" | "xbox", key (RA's achievement
    // id, Steam's apiname, Xbox's achievement id; 0 / "" when the feed gave
    // none), title, user, ms, self } or null (AchievementsView owns it).
    // While friendPending, the page waits for the game's list, moves to that
    // achievement (by id, else by its name in this game) and opens the
    // single achievement view on it. Not found (the list didn't load, or
    // has no such achievement): the page stays on the list.
    property var friendUnlock: null
    property bool friendPending: false
    property bool friendReturn: false
    // The view is open on the friend's achievement and you haven't stepped
    // off it (LB/RB) or closed it.
    property bool friendHeld: false
    signal friendBack()
    signal friendRecent()
    function sameName(a, b) { return String(a || "").trim().toLowerCase() === String(b || "").trim().toLowerCase(); }
    // Is this achievement (a row of the list) the friend's unlock?
    function friendMatches(a) {
        var f = friendUnlock;
        if (!f || !a || (a.Source || "ra") !== f.source) return false;
        if (f.source === "ra" ? (f.key > 0 && a.ID === f.key) : (f.key !== "" && a.Key === f.key)) return true;
        return friendByName && sameName(a.Title, f.title);
    }
    // (by name only when no row has the id: set by friendIndex)
    property bool friendByName: false
    function friendIndex() {
        var f = friendUnlock, l = displayList, i;
        if (!f) return -1;
        friendByName = false;
        for (i = 0; i < l.length; i++) if (friendMatches(l[i])) return i;
        for (i = 0; i < l.length; i++) if ((l[i].Source || "ra") === f.source && sameName(l[i].Title, f.title)) { friendByName = true; return i; }
        return -1;
    }
    function tryFriendOpen() {
        if (!friendPending || !friendUnlock) return;
        if (lookup !== "" || !det.Loaded) return;                    // not read yet: asked again when it is
        // The list is this game's, for the entry's service.
        if ((det.Source || "ra") !== friendUnlock.source) return;
        var i = friendIndex();
        if (i < 0 && (query !== "" || cheevosData.filterMode !== "all" || cheevosData.typeFilter !== "all" || cheevosData.setFilter !== "all")) {
            // Hidden by this page's own search or filter (a game that was
            // already open): shown again, so the achievement can be reached.
            query = ""; searching = false;
            cheevosData.setFilters("all", "all", "all");
            i = friendIndex();
        }
        friendPending = false;
        if (i < 0) { console.log("[friend] \"" + friendUnlock.title + "\" isn't in this game's list (" + displayList.length + " shown)"); updateHelp(); return; }
        console.log("[friend] opening \"" + displayList[i].Title + "\" (" + (friendByName ? "by name" : "by id") + ")");
        railFocus = false; railIndex = 0; zone = 2;
        currentIndex = i;       // (the list brings its current row to the top slot itself)
        openDetail(true);
        friendHeld = true;
    }
    onFriendPendingChanged: if (friendPending) Qt.callLater(tryFriendOpen)

    RAStreamMenu {
    id: streamMenu
        parent: root.parent
        title: root.streamGame.title
        rows: open ? StreamPlan.rows(root.streamGame, streamApps) : []
        onPicked: { root.closeStreamMenu(false); launchStream(row, root.streamGame); }
        onClosed: root.closeStreamMenu(true)
    }
    RAMatchPicker {
    id: matchPicker
        onChosen: root.applyPick(value)
        // Hand focus back: a hidden pop-up stays the page's focused child
        // (and keeps the keys) unless it lets go.
        onClosed: { matchPicker.focus = false; root.forceActiveFocus(); root.updateHelp(); }
        onOnSearchChanged: root.updateHelp()
    }

    RAFilterDialog {
    id: filterDlg
        onClosed: { filterDlg.focus = false; root.forceActiveFocus(); root.updateHelp(); }
        onColChanged: root.updateHelp()
    }

}
