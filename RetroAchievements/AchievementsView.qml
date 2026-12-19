// XBSX-Experience – AchievementsView.qml
// The RetroAchievements page, after the console's profile: tabs Welcome
// (RAWelcomeTab), Social (RASocialTab) and Gaming (RAGamingTab). While a
// game is open its Progress tab (RAProgressTab) takes Gaming's place, as on
// the console: opened from Gaming, Welcome's awards or Awards (theme
// raOpenProgress), or straight from a game's details page (raEntryScreen).
// Your awards (RAAwardsTab) are a page under Welcome, from its Awards
// button; B there goes back to Welcome. B on Progress goes back to Gaming
// (or to the game's details page, when it was opened from there). Anywhere
// else B leaves RA.
// From Home it opens on Welcome. Search lives on the Gaming tab.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../Global"
import "../utils.js" as Utils

FocusScope {
id: root

    anchors.fill: parent

    property bool initialized: false
    // RetroAchievements and/or Steam (SteamData.qml). With Steam only, the
    // page opens on Gaming (Steam); Welcome and Social are RA's.
    readonly property bool raOn: cheevosData.raUserName !== ""
    readonly property bool anyOn: raOn || steamData.configured || xboxData.configured

    // ── Lifecycle ────────────────────────────────────────────────────────
    onActiveFocusChanged: {
        if (activeFocus) {
            if (!tabKeys.activeFocus) tabsFocused = false;
            if (!tileKeys.activeFocus && !tileSheet.open) tileFocused = false;
            syncHelpModel();
            cheevosData.reload();
            if (!initialized && cheevosData.raUserName !== "") {
                initialized = true;
                cheevosData.loadUserProfile();
                cheevosData.loadRecentGames();
                cheevosData.loadSocial();
            }
            // Welcome's awards strip: once per session, the first time here.
            if (cheevosData.raUserName !== "" && !cheevosData.awardsLoaded)  cheevosData.loadAwards();
            loadLibraryIfNeeded();
            // Steam: the overview, at most every 15 minutes.
            if (steamData.configured) steamData.loadOverview();
            if (xboxData.configured) xboxData.loadOverview();
        }
    }
    // Your game list (the biggest request): only once Gaming or Awards, whose
    // header counts come from it, is shown, so going straight to a game's
    // Progress from its details page asks RA for less.
    function loadLibraryIfNeeded() {
        if (cheevosData.raUserName !== "" && !cheevosData.libraryLoaded && (tabName === "Gaming" || tabName === "Awards"))
            cheevosData.loadLibrary();
    }

    // ── Background ───────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        color: theme.main
    }

    // Touch/click blocker — these RA pages are shown full-screen over whatever
    // was on screen before; absorb pointer input so taps on empty areas can't
    // fall through to the screen behind. Sits below all page content (declared
    // after this), so the page's own controls still receive input on top.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: mouse.accepted = true
        onWheel: wheel.accepted = true   // the wheel stops here too, not on the screen behind
        onClicked: mouse.accepted = true
        onReleased: mouse.accepted = true
    }

    // ── Header (Xbox "Gaming" tab style) ─────────────────────────────────
    // The first three are the tabs; Awards (index 3) is a page under Welcome.
    // The third is Progress while a game is open (theme raGameOpen).
    // Inside a game (theme raGameOpen) the tabs are the game's own, in the
    // console's order: Welcome · Progress · Stats · Social; each only when
    // it has something to show (Social is RetroAchievements').
    readonly property var baseTabs: ["Welcome", "Social", "Gaming", "Awards"]
    readonly property var gameTabs: {
        // Feed: only with something in it (RAGameFeed).
        var t = feedTab.shown.length > 0 ? ["Welcome", "Feed", "Progress"] : ["Welcome", "Progress"];
        // Social: who else plays this game (RAGameSocial), when there's anyone.
        if (gameSocial.rows.length > 0) t.push("Social");
        // Watch: only with something to watch (the game's own media).
        if (watchTab.media.length > 0) t.push("Watch");
        return t;
    }
    readonly property var raTabs: raGameOpen ? gameTabs : baseTabs
    readonly property int tabCount: raGameOpen ? gameTabs.length : 3
    // theme.qml owns both (raOverviewTab, and raGameTab by name inside a
    // game), so a game opening elsewhere can switch them.
    readonly property int raTab: raGameOpen ? Math.max(0, gameTabs.indexOf(raGameTab)) : raOverviewTab
    readonly property string tabName: raTabs[raTab] || raTabs[0]      // (a list that has just got shorter)
    // Progress and Stats are both the game's page (RAProgressTab): its
    // achievements, or its Stats tiles under the same header.
    readonly property bool onStatsTab: false       // (Stats is back in Progress's rail: build 216)
    readonly property bool onProgress: tabName === "Progress" || onStatsTab
    // Inside a game, Welcome is the game's overview (RAGameWelcome).
    readonly property bool onGameWelcome: raGameOpen && tabName === "Welcome"
    onTabNameChanged: { updateHelp(); loadLibraryIfNeeded(); }
    function tabIndex(name) { return raTabs.indexOf(name); }
    // quiet: the press that asked for the tab has played its own sound (A
    // on a Welcome button, B from Awards), so the tab's click stays out.
    function selectTab(i, quiet) {
        if (i < 0 || i >= raTabs.length) return;
        if (i !== raTab) { if (raGameOpen) raGameTab = raTabs[i]; else raOverviewTab = i; if (!quiet) playNav(); }
    }
    function stepTab(d) {
        var i = (raTab >= tabCount ? 0 : raTab) + d;     // from Awards: as from Welcome
        if (i < 0 || i >= tabCount) return;
        selectTab(i);
    }
    // ── The tab row as a place you can be (as on the console) ────────────
    // Up from the very top of a tab (its exitUp) moves focus onto the tab
    // row: the selected tab becomes the lit pill (RATabBar.focused) and
    // Left / Right switch tabs as you go; Down or A goes back into the tab,
    // where you were; B leaves as anywhere else.
    property bool tabsFocused: false
    function focusTabs() { tabsFocused = true; playNav(); }
    function leaveTabs() {
        if (onProgress && progressLoader.item) progressLoader.item.keepState = true;
        tabsFocused = false;
        playNav();
    }
    Item {
    id: tabKeys
        focus: root.tabsFocused
        Keys.onLeftPressed:  { event.accepted = true; root.stepTab(-1); }
        Keys.onRightPressed: { event.accepted = true; root.stepTab(1); }
        Keys.onUpPressed:    event.accepted = true
        // (Gaming: Down enters the games first, as Progress enters its list:
        // the header's first tile is reached going back UP from the top.)
        Keys.onDownPressed:  { event.accepted = true; root.enterGames(); root.leaveTabs(); }
        Keys.onPressed: {
            if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; root.leaveTabs(); }
        }
    }

    // ── The header's first tile as a place you can be (Gaming) ───────────
    // Above the tab, as the Mythic card is on a game's Progress page: Down
    // from the tab row goes straight to the games; Up from the top of the
    // list climbs the toolbar, the source buttons, then this tile, then the
    // tab row. Down from the tile is the source buttons again. Start (or
    // A) opens a small menu of what the tile shows, per service; the choice
    // is kept between launches (api.memory) and takes effect at once.
    //   RA: Hardcore points (default), Casual points, RetroPoints
    //   Steam: milestone progress (default), Steam Level
    //   Xbox: Gamerscore
    //   All: Rotate (default: RA, Steam, Xbox in turn), RA only, Steam only, Xbox only
    // Never changed by anything but that menu.
    property bool tileFocused: false
    readonly property bool tileAvailable: anyOn && tabName === "Gaming" && !raGameOpen && !gamingTab.compactHeader
    onTileAvailableChanged: if (!tileAvailable) tileFocused = false
    onTileFocusedChanged: updateHelp()
    function focusTile() { tileFocused = true; playNav(); }
    // Down from the tab row on Gaming: onto the game list (where you were
    // in it), unless you were on the rail or on Leaderboards, or there is
    // nothing in the list to stand on.
    function enterGames() {
        if (tabName !== "Gaming" || raGameOpen || !anyOn) return;
        if (gamingTab.railFocus || gamingTab.railIndex !== 0) return;
        if (gamingTab.games.length > 0 || gamingTab.howTo) gamingTab.zone = 2;
    }
    function tileChoice(key, allowed) {
        var v = api.memory.has(key) ? String(api.memory.get(key)) : "";
        return allowed.indexOf(v) >= 0 ? v : allowed[0];
    }
    property string tileRa:    tileChoice("Achievements tile: RA",    ["hardcore", "casual", "retro"])
    property string tileSteam: tileChoice("Achievements tile: Steam", ["unlocked", "level"])
    property string tileAll:   tileChoice("Achievements tile: All",   ["rotate", "ra", "steam", "xbox"])
    readonly property var tileItems: {
        var src = achievementsHeader.src;
        if (src === "steam") return [
            { act: "steam:unlocked", text: "Milestone progress",    on: tileSteam === "unlocked" },
            { act: "steam:level",    text: "Steam Level",           on: tileSteam === "level" }];
        if (src === "xbox") return [{ act: "xbox:gamerscore", text: "Gamerscore", on: true }];
        if (src === "all") return [
            { act: "all:rotate", text: "Rotate",     on: tileAll === "rotate" },
            { act: "all:ra",     text: "RA only",    on: tileAll === "ra" },
            { act: "all:steam",  text: "Steam only", on: tileAll === "steam" },
            { act: "all:xbox",   text: "Xbox only",  on: tileAll === "xbox" }];
        return [
            { act: "ra:hardcore", text: "Hardcore points", on: tileRa === "hardcore" },
            { act: "ra:casual",   text: "Casual points",   on: tileRa === "casual" },
            { act: "ra:retro",    text: "RetroPoints",     on: tileRa === "retro" }];
    }
    function openTileMenu() { playAccept(); tileSheet.show(); for (var i = 0; i < tileItems.length; i++) if (tileItems[i].on) tileSheet.pick = i; updateHelp(); }
    function closeTileMenu() { tileSheet.open = false; tileKeys.forceActiveFocus(); updateHelp(); }
    function pickTile(act) {
        var p = String(act).split(":");
        if (p[0] === "ra")         { tileRa = p[1];    api.memory.set("Achievements tile: RA", p[1]); }
        else if (p[0] === "steam") { tileSteam = p[1]; api.memory.set("Achievements tile: Steam", p[1]); }
        else if (p[0] === "all")   { tileAll = p[1];   api.memory.set("Achievements tile: All", p[1]); }
        playAccept();
        closeTileMenu();
    }
    Item {
    id: tileKeys
        focus: root.tileFocused
        Keys.onLeftPressed:  event.accepted = true
        Keys.onRightPressed: event.accepted = true
        Keys.onUpPressed:    { event.accepted = true; root.tileFocused = false; root.focusTabs(); }
        // (Down: the row right under the tile, Gaming's source buttons)
        Keys.onDownPressed:  { event.accepted = true; if (!gamingTab.railFocus) gamingTab.zone = 0; root.tileFocused = false; playNav(); }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (event.key === 1048587 || event.key === Qt.Key_F1 || api.keys.isAccept(event)) { event.accepted = true; root.openTileMenu(); }
        }
    }
    OptionsSheet {
    id: tileSheet
        z: 130
        title: "Show on this tile"
        items: root.tileItems
        onPicked: root.pickTile(item.act)
        onBack: { playBack(); root.closeTileMenu(); }
        onClosed: { playBack(); root.closeTileMenu(); }
    }

    // Welcome's buttons: a tab, Awards, or Gaming's search.
    // Gaming isn't a tab while a game is open: asking for it closes the game.
    function goTab(name) {
        if ((name === "Gaming" || name === "Search") && raGameOpen) { raGameOpen = false; raDetailsGame = null; }
        if (name === "Search") { selectTab(tabIndex("Gaming"), true); gamingTab.startSearch(); return; }
        selectTab(tabIndex(name), true);
    }

    // ── Welcome: the whole page, under the tabs ───────────────────────────
    RAWelcomeTab {
    id: welcomeTab
        anchors.fill: parent
        visible: cheevosData.raUserName !== "" && tabName === "Welcome" && !raGameOpen
        focus: visible && !root.tabsFocused
        onExitUp: root.focusTabs()
        onGoTab: root.goTab(name)
        onHelpStateChanged: root.updateHelp()
    }
    // ── Welcome inside a game: the game's overview (RAGameWelcome.qml) ───
    RAGameWelcome {
    id: gameWelcome
        anchors.fill: parent
        visible: root.onGameWelcome && root.anyOn
        focus: visible && !root.tabsFocused
        progress: progressLoader.item
        onMenuOpenChanged: root.updateHelp()              // (build 487: Launch game's menu shows no prompts)
        onExitUp: root.focusTabs()
    }

    // ── Likes (build 474; build 478: the Watch tab's too) ────────────────
    // No service takes a like (OpenXBL's docs list no call; Steam news and
    // RA comments have none), so a like is ours alone: one memory key,
    // "Feed likes" { postKey: true }, read once and written only when a like
    // changes, the newest 500 kept (insertion order: a re-like moves to the
    // end). For the Feed now and other tabs later.
    property var feedLikes: {
        var m = api.memory.has("Feed likes") ? api.memory.get("Feed likes") : null;
        return (m && typeof m === "object") ? m : ({});
    }
    property int likesRev: 0
    function likesMap() { return feedLikes; }
    // source + who + ms + the first 40 characters of the title (or text).
    function likeKey(it) {
        if (!it) return "";
        return String(it.source || "") + "|" + String(it.who || "") + "|" + String(it.ms || 0) + "|"
             + String(it.title || it.text || "").slice(0, 40);
    }
    function isLiked(key) { return key !== "" && likesMap()[key] === true; }
    function toggleLike(key) {
        if (key === "") return;
        var m = likesMap(), out = {}, ks = Object.keys(m), i;
        var was = m[key] === true;
        for (i = 0; i < ks.length; i++) if (ks[i] !== key) out[ks[i]] = true;
        if (!was) out[key] = true;
        ks = Object.keys(out);
        if (ks.length > 500) { var n = {}; for (i = ks.length - 500; i < ks.length; i++) n[ks[i]] = true; out = n; }
        feedLikes = out;
        api.memory.set("Feed likes", out);
        likesRev++;
    }

    // ── Feed inside a game: what's new about it (RAGameFeed.qml) ─────────
    RAGameFeed {
    id: feedTab
        anchors { top: achievementsHeader.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        visible: raGameOpen && root.anyOn && tabName === "Feed"
        focus: visible && !root.tabsFocused
        likeStore: root
        progress: progressLoader.item                     // (build 483: the game's fan art for the band)
        onExitUp: root.focusTabs()
        onCanOpenChanged: root.updateHelp()
        onHasItemsChanged: root.updateHelp()
        onCanRefreshChanged: root.updateHelp()
        onSheetOpenChanged: root.updateHelp()
        onUnlockOpened: root.openFriendUnlock(item, "feed")
    }

    // ── Social inside a game: who else plays it (RAGameSocial.qml) ───────
    RAGameSocial {
    id: gameSocial
        anchors { top: achievementsHeader.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        visible: raGameOpen && root.anyOn && tabName === "Social"
        focus: visible && !root.tabsFocused
        onExitUp: root.focusTabs()
        onCanOpenChanged: root.updateHelp()
        onCardOpenChanged: root.updateHelp()
    }

    // ── Watch inside a game: its own media (RAGameWatch.qml) ─────────────
    RAGameWatch {
    id: watchTab
        anchors { top: achievementsHeader.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        visible: raGameOpen && root.anyOn && tabName === "Watch"
        focus: visible && !root.tabsFocused
        progress: progressLoader.item
        likeStore: root                                   // (build 478: likes, shared with the Feed's)
        onExitUp: root.focusTabs()
        onPopupOpenChanged: root.updateHelp()
        onOnTileChanged: root.updateHelp()
    }

    // Pictures' edge colours for Social's band and feed cards (ArtColors.qml).
    ArtColors { id: artColors }

    RAHeader {
    id: achievementsHeader
        anchors { top: parent.top; left: parent.left; right: parent.right }
        visible: root.anyOn && !root.onProgress
        // Gaming's source picks the totals (RA, Steam or both).
        // Social: whose page it is follows its Show row (one service: that
        // service's you; All: as everywhere, Settings' "Profile shown on Home").
        source: tabName === "Social" && !raGameOpen ? (socialTab.show === "xbox" ? "xbox" : socialTab.show === "steam" ? "steam" : "ra")
              : tabName !== "Gaming" ? "ra"
              : (gamingTab.source === "steam" && !steamData.configured) || (gamingTab.source === "xbox" && !xboxData.configured) ? "ra" : gamingTab.source
        tabs: raTabs.slice(0, tabCount)
        current: raTab >= tabCount ? 0 : raTab           // Awards sits under Welcome
        // Inside a game every tab but Progress and Stats (which draw their
        // own) has the short header: the game's icon and title, and the tabs.
        mode: tabName === "Welcome" || raGameOpen ? "compact" : (tabName === "Social" ? "band" : "stats")
        gameMarkAlways: raGameOpen && tabName !== "Welcome"
        bar: !(raGameOpen && tabName === "Feed")         // (build 485; 487: Welcome keeps its bar, over blurred art)
        // Gaming with RetroAchievements picked: your RA profile top left,
        // whatever "Profile shown on Home" says (build 359).
        raPicked: tabName === "Gaming" && !raGameOpen && gamingTab.source === "ra"
        // Inside a game: its small icon and title at the top left, as on
        // the console's hub tabs.
        gameTitle: raGameOpen ? (cheevosData.currentGameDetails.Title || "") : ""
        gameIcon: raGameOpen && progressLoader.item ? progressLoader.item.boxArt : ""
        gameLine: raGameOpen ? (cheevosData.currentGameDetails.ConsoleName || "") : ""
        collapsed: tabName === "Gaming" && gamingTab.compactHeader
        // Social's featured picture sits in the band, under the tabs and clock.
        heroSource: tabName === "Social" && !raGameOpen && socialTab.visible ? socialTab.heroSource : ""
        heroWide: tabName === "Social" && !raGameOpen && socialTab.heroWide
        heroColor: tabName === "Social" && !raGameOpen && socialTab.visible ? socialTab.heroColor : ""
        tabsFocused: root.tabsFocused
        tileFocused: root.tileFocused && !tileSheet.open
        tilePaused: root.tileFocused || tileSheet.open
        active: appActive                     // (theme.qml) the rotation stops while a game runs or Pegasus is in the background
        tileRa: root.tileRa; tileSteam: root.tileSteam; tileAll: root.tileAll
        onTabClicked: selectTab(index)
    }

    // ── No-credentials placeholder ───────────────────────────────────────
    Item {
        anchors {
            top: achievementsHeader.bottom; bottom: parent.bottom
            left: parent.left; right: parent.right
        }
        visible: !root.anyOn || (!root.raOn && tabName !== "Gaming" && !raGameOpen && !(tabName === "Social" && (steamData.configured || xboxData.socialOn)))

        Text {
            anchors.centerIn: parent
            text: root.anyOn
                ? "This page is RetroAchievements'.\n\nSign in under Settings \u203A Account \u203A Sign-in & security,\nor see your Steam achievements on Gaming."
                : "Achievements aren't set up.\n\n"
                + "RetroAchievements: Settings \u203A Account \u203A Sign-in & security\n"
                + "(your username and the API key from retroachievements.org/settings).\n\n"
                + "Steam: Settings \u203A Account \u203A Steam\n"
                + "(a Web API key from steamcommunity.com/dev/apikey and your profile)."
            color: theme.text
            font.family: bodyFont.name
            font.pixelSize: fpx(18)
            opacity: 0.5
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }
    }

    // ── Social tab: a points leaderboard of people (RASocialTab.qml) ─────
    // Full height: its three figures sit on the header band.
    RASocialTab {
    id: socialTab
        anchors.fill: parent
        bandHeight: achievementsHeader.height
        visible: (cheevosData.raUserName !== "" || steamData.configured || xboxData.socialOn) && tabName === "Social" && !raGameOpen
        focus: visible && !root.tabsFocused
        onExitUp: root.focusTabs()
        onHelpStateChanged: root.updateHelp()
        onRefreshAsked: root.refreshPage()
        onUnlockOpened: root.openFriendUnlock(item, "social")
        onProfileUnlockOpened: root.openFriendUnlock(item, "profile")
        onProfileGameOpened: root.openFriendGame(game)
        onOnlyFriendChanged: root.updateHelp()
    }

    // ── Gaming tab: every game you've played (RAGamingTab.qml) ───────────
    RAGamingTab {
    id: gamingTab
        anchors { top: achievementsHeader.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        visible: root.anyOn && tabName === "Gaming"
        focus: visible && !root.tabsFocused && !root.tileFocused
        onExitUp: { if (root.tileAvailable) root.focusTile(); else root.focusTabs(); }
        onProfileUnlockOpened: root.openFriendUnlock(item, "board")
        onProfileGameOpened: root.openFriendGame(game, "board")
        onHelpStateChanged: root.updateHelp()
    }

    // ── Awards tab: your trophy case (RAAwardsTab.qml) ───────────────────
    RAAwardsTab {
    id: awardsTab
        anchors { top: achievementsHeader.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
        visible: cheevosData.raUserName !== "" && tabName === "Awards"
        focus: visible && !root.tabsFocused
        onExitUp: root.focusTabs()
    }

    // ── Progress tab: one game (RAProgressTab.qml) ───────────────────────
    // Loaded while a game is open (kept when you look at another tab); it
    // draws its own hero, tabs, prompts and fade over the whole page.
    Loader {
    id: progressLoader
        anchors.fill: parent
        active: raGameOpen && root.anyOn
        visible: root.onProgress
        focus: visible && !root.tabsFocused
        sourceComponent: Component {
            RAProgressTab {
                focus: true
                pageTabs: root.raTabs.slice(0, root.tabCount)
                pageTab: root.raTab
                statsTab: root.onStatsTab
                tabsFocused: root.tabsFocused
                onTabClicked: root.selectTab(index)
                onExitUp: root.focusTabs()
                friendUnlock: root.friendUnlock
                friendReturn: root.friendStack.length > 0
                onFriendBack: root.friendBack()
                onFriendRecent: root.friendRecent()
            }
        }
        onLoaded: if (root.friendWant) { root.friendWant = false; item.friendPending = true; }
    }

    // ── A friend's unlock, opened as an achievement ──────────────────────
    // A on a friend's unlock (Social's Activity feed or its header's View:
    // "social"; a game's Feed tab: "feed"; a row of a friend's profile:
    // "profile", which is still up on Social) opens that game's Progress page,
    // as Gaming does, and the single achievement view on that achievement
    // (RAProgressTab finds it: friendPending). friendUnlock is the entry
    // the view shows its friend line and row for:
    //   { source, key, title, user, ms, game, pageKey, self }
    // friendStack remembers where each was opened from, so B on Progress
    // goes back there (the same card), not to Gaming. Both are dropped when
    // the game closes or another game takes the page.
    property var friendUnlock: null
    property var friendStack: []
    property bool friendWant: false
    function friendEntry(it) {
        var src = it.source || "ra";
        if (src === "steam") return { source: src, key: String(it.apiname || ""), title: String(it.title || ""), user: String(it.user || ""), ms: it.ms || 0,
                                      game: String(it.game || ""), gameId: parseInt(it.appid) || 0, pageKey: "steam:" + (parseInt(it.appid) || 0), self: false };
        if (src === "xbox")  return { source: src, key: String(it.achId || ""), title: String(it.title || ""), user: String(it.user || ""), ms: it.ms || 0,
                                      game: String(it.game || ""), gameId: parseInt(it.titleId) || 0, pageKey: "xbox:" + (parseInt(it.titleId) || 0), self: false };
        return { source: "ra", key: parseInt(it.achId) || 0, title: String(it.title || ""), user: String(it.user || ""), ms: it.ms || 0,
                 game: String(it.game || ""), gameId: parseInt(it.gameId) || 0, pageKey: "ra:" + (parseInt(it.gameId) || 0),
                 self: String(it.user || "").toLowerCase() === cheevosData.raUserName.toLowerCase() };
    }
    function openFriendUnlock(it, from) {
        var e = friendEntry(it);
        if (e.gameId <= 0) return;
        playAccept();
        var st = friendStack.slice(); st.push({ from: from, entry: e });
        friendStack = st; friendUnlock = e;
        console.log("[friend] " + e.user + "'s \"" + e.title + "\" in " + e.pageKey + " (from " + from + ", " + (e.source === "ra" ? (e.key > 0) : (e.key !== "") ? "with its id" : "no id: by name") + ")");
        if (raGameOpen && cheevosData.pageKey === e.pageKey) raGameTab = "Progress";        // (a game's Feed tab: the game is open)
        else {
            if (e.source === "steam") steamData.loadGame(e.gameId, e.game);
            else if (e.source === "xbox") xboxData.loadGame(e.gameId, false, e.game);
            else cheevosData.loadGameAchievements(e.gameId);
            raOpenProgress();
        }
        if (progressLoader.item) { progressLoader.item.friendPending = false; progressLoader.item.friendPending = true; }
        else friendWant = true;
    }
    // A game on a friend's profile (Playing now, Recently played): its
    // Progress page, with B coming back to the profile as an unlock's does.
    // g: { source, gameId, name }.
    function openFriendGame(g, from) {
        var id = parseInt(g.gameId) || 0, src = g.source === "steam" || g.source === "xbox" ? g.source : "ra";
        if (id <= 0) return;
        playAccept();
        var st = friendStack.slice(); st.push({ from: from || "profile", entry: null, pageKey: src + ":" + id });
        friendStack = st; friendUnlock = null;
        console.log("[friend] a profile's game: " + src + ":" + id + " \"" + (g.name || "") + "\"");
        if (src === "steam") steamData.loadGame(id, g.name || "");
        else if (src === "xbox") xboxData.loadGame(id, false, g.name || "");
        else cheevosData.loadGameAchievements(id);
        raOpenProgress();
    }
    // B on that Progress page: back where it was opened from.
    function friendBack() {
        var st = friendStack.slice(), top = st.pop();
        friendStack = st; friendUnlock = st.length > 0 ? st[st.length - 1].entry : null;
        playBack();
        if (top && top.from === "feed" && raGameOpen) { raGameTab = "Feed"; return; }
        friendStack = []; friendUnlock = null;
        // (from the Gamerscore leaderboard's profile, "board": back to Gaming, where it is still up; else Social)
        raGameOpen = false; raDetailsGame = null; raOverviewTab = top && top.from === "board" ? 2 : 1;
    }
    // The view's "<friend>'s recent achievements": Social's feed, only theirs.
    function friendRecent() {
        var e = friendUnlock;
        friendStack = []; friendUnlock = null;
        raGameOpen = false; raDetailsGame = null; raOverviewTab = 1;
        gamingTab.hideProfile();               // (it was a profile on the Gamerscore leaderboard: put away)
        if (e) socialTab.showFriend(e);
    }
    // A friend's sign-in pop-up was opened (theme.qml openFriendPopup):
    // Social's Friends list, on that friend; the summary, the list.
    readonly property var popupAsk: friendPopupAsk
    onPopupAskChanged: Qt.callLater(takePopup)
    Component.onCompleted: {
        Qt.callLater(takePopup);
        // (Build 359) Opened from Home's nav icon or the Guide's Achievements
        // tile: Gaming starts on RetroAchievements.
        if (raGamingStart !== "") { gamingTab.source = raGamingStart; raGamingStart = ""; }
    }
    function takePopup() {
        var c = friendPopupAsk;
        if (!c) return;
        friendPopupAsk = null;
        raGameOpen = false; raDetailsGame = null; raOverviewTab = 1;
        tabsFocused = false;
        socialTab.showFriendsList(c.svc, c.summary ? "" : c.name);
    }
    readonly property bool gameOpenNow: raGameOpen
    onGameOpenNowChanged: if (!gameOpenNow) { friendStack = []; friendUnlock = null; friendWant = false; }
    readonly property string pageKeyNow: cheevosData.pageKey
    onPageKeyNowChanged: {
        // (a profile's game has no entry: its page key is on the stack)
        var top = friendStack.length > 0 ? friendStack[friendStack.length - 1] : null;
        var want = friendUnlock ? friendUnlock.pageKey : top && top.pageKey ? top.pageKey : "";
        if (want !== "" && pageKeyNow !== want) { friendStack = []; friendUnlock = null; friendWant = false; }
    }
    // A new game opened from the page (not from details): drop any lookup.
    readonly property var detailsGame: raDetailsGame
    onDetailsGameChanged: if (progressLoader.item) progressLoader.item.startLookup()

    // ── Prompts ──────────────────────────────────────────────────────────
    // Shown by the theme's prompt pill (Global/ButtonHelpBar.qml), as on
    // every other screen: this page hands it its model, or the open game's
    // Progress page's while that's the tab shown.
    function syncHelpModel() {
        if (!activeFocus) return;
        currentHelpbarModel = (onProgress && progressLoader.item) ? progressLoader.item.helpModel : localHelpModel;
    }
    onOnProgressChanged: syncHelpModel()

    ListModel {
    id: localHelpModel
        ListElement { name: "Select";  button: "accept"  }
        ListElement { name: "Refresh"; button: "details" }
        ListElement { name: "Back";    button: "cancel"  }
    }

    // The Gaming tab's Leaderboards view and its top-100 pop-up bring their
    // own prompts; everything else uses the page's four.
    function updateHelp() {
        // By tabName, not the tabs' visible: this runs from onTabNameChanged,
        // before those bindings have caught up (it read the old tab).
        var st = tabName === "Gaming" ? gamingTab.helpState
               : onGameWelcome ? ""
               : tabName === "Welcome" ? welcomeTab.helpState
               : tabName === "Social" ? socialTab.helpState : "";
        localHelpModel.clear();
        if (onGameWelcome && gameWelcome.menuOpen) return;     // (build 487: as Progress' streaming pop-up)
        // The header's first tile: Start (or A) picks what it shows.
        if (tileSheet.open) {
            localHelpModel.append({ name: "Select", button: "accept" });
            localHelpModel.append({ name: "Close", button: "cancel" });
            return;
        }
        if (tileFocused) {
            localHelpModel.append({ name: "Options", button: "menu" });
            localHelpModel.append({ name: "Refresh", button: "details" });
            localHelpModel.append({ name: "Back", button: "cancel" });
            return;
        }
        // Feed: A opens a story in the browser; X likes (build 474); Start's
        // More options reads it again (an Xbox game's with the Microsoft
        // sign-in is made of what's already here: nothing to read again).
        if (raGameOpen && tabName === "Feed") {
            if (feedTab.sheetOpen) {
                localHelpModel.append({ name: "Select", button: "accept" });
                localHelpModel.append({ name: "Close", button: "cancel" });
                return;
            }
            if (feedTab.canRefresh) localHelpModel.append({ name: "More options", button: "menu" });
            if (feedTab.hasItems) {
                localHelpModel.append({ name: "Select", button: "accept" });
                localHelpModel.append({ name: "Like", button: "details" });
            }
            localHelpModel.append({ name: "Back", button: "cancel" });
            return;
        }
        if (raGameOpen && tabName === "Social") {
            if (gameSocial.cardOpen) { localHelpModel.append({ name: "Close", button: "cancel" }); return; }
            localHelpModel.append({ name: "Select", button: "accept" });
            localHelpModel.append({ name: "Refresh", button: "details" });
            localHelpModel.append({ name: "Back", button: "cancel" });
            return;
        }
        // Watch: X likes the focused tile (build 478); nothing else to refresh.
        if (raGameOpen && tabName === "Watch") {
            if (watchTab.viewing) {
                localHelpModel.append({ name: "Next",     button: "nextPage" });      // (the pill fills from the right)
                localHelpModel.append({ name: "Previous", button: "prevPage" });
                localHelpModel.append({ name: "Close",    button: "cancel" });
            } else {
                localHelpModel.append({ name: "Select", button: "accept" });
                if (watchTab.onTile) localHelpModel.append({ name: "Like", button: "details" });
                localHelpModel.append({ name: watchTab.menuOpen ? "Close" : "Back", button: "cancel" });
            }
            return;
        }
        if (st === "keyboard") return;                  // the keyboard shows its own
        if (st === "player") { localHelpModel.append({ name: "Close", button: "cancel" }); return; }
        // A profile, on a row that opens something: A is shown for it (the pill leaves A out otherwise).
        if (st === "playerOpen") {
            localHelpModel.append({ name: "Open", button: "accept", keep: true });
            localHelpModel.append({ name: "Close", button: "cancel" });
            return;
        }
        if (st === "board") {
            localHelpModel.append({ name: "Top",   button: "prevPage" });
            localHelpModel.append({ name: "You",   button: "nextPage" });
            localHelpModel.append({ name: "Close", button: "cancel" });
            return;
        }
        // A is always "Select"; X is always Refresh, as on the Progress tab.
        if (st === "filters" || st === "filtersApply" || st === "menu" || st === "awards") {
            localHelpModel.append({ name: "Select", button: "accept" });
            localHelpModel.append({ name: "Close", button: "cancel" });
            return;
        }
        // Social: Start opens More options (Show, Refresh).
        if (tabName === "Social" && !raGameOpen) localHelpModel.append({ name: "More options", button: "menu" });
        localHelpModel.append({ name: "Select",  button: "accept" });
        localHelpModel.append({ name: "Refresh", button: "details" });
        localHelpModel.append({ name: tabName === "Social" && !raGameOpen && socialTab.onlyFriend ? "Show everyone" : "Back", button: "cancel" });
    }

    // ── Key handling ─────────────────────────────────────────────────────
    // Each tab moves its own cursor; arrows that reach here go nowhere.
    Keys.onUpPressed:   event.accepted = true
    Keys.onDownPressed: event.accepted = true
    // Mouse back button: mirrors B. An open search never gets here —
    // theme.qml's mouseBack() handles it first.
    function mouseBack() {
        back();
    }

    // Clickable prompts: each does what its button does.
    function helpAction(button) {
        if (onProgress) return progressLoader.item ? progressLoader.item.helpAction(button) : false;
        if (raGameOpen && tabName === "Feed") {
            if (feedTab.sheetOpen) {
                if (button === "cancel" || button === "menu") feedTab.closeSheet();
                else if (button === "accept") feedTab.pickSheet();
                else return false;
                return true;
            }
            if (button === "cancel") back();
            else if (button === "accept") feedTab.openItem();
            else if (button === "details") feedTab.toggleLike(feedTab.index);
            else if (button === "menu") feedTab.openSheet();
            else return false;
            return true;
        }
        if (raGameOpen && tabName === "Social") {
            if (button === "cancel") back();
            else if (button === "accept") gameSocial.openItem();
            else if (button === "details") gameSocial.refresh();
            else return false;
            return true;
        }
        if (raGameOpen && tabName === "Watch") {
            if (button === "cancel") back();
            else if (button === "prevPage") watchTab.stepViewer(-1);
            else if (button === "nextPage") watchTab.stepViewer(1);
            else if (button === "details" && watchTab.onTile) watchTab.toggleLike(watchTab.index);
            else return false;
            return true;
        }
        if (onGameWelcome) {
            if (gameWelcome.menuOpen) return true;           // (build 487: its menu takes its own keys)
            if (button === "cancel") back();
            else if (button === "details") { if (progressLoader.item) progressLoader.item.refresh(); }
            else return false;
            return true;
        }
        if (tabName === "Gaming" && gamingTab.helpAction(button)) return true;
        if (tabName === "Welcome" && welcomeTab.helpAction(button)) return true;
        if (tabName === "Social" && socialTab.helpAction(button)) return true;
        if (button === "accept") return false;
        else if (button === "cancel") back();
        else if (button === "details") refreshPage();
        else return false;
        return true;
    }

    // B: from Awards back to Welcome, else out of RA.
    function back() {
        // From a game's Progress or its Welcome: back to the list (or the
        // details page it was opened from).
        // (every tab of a game, its Social too)
        if (raGameOpen && tabName === "Watch" && watchTab.closePopup()) return;
        if (raGameOpen && tabName === "Social" && gameSocial.cancelConfirm()) return;
        if (raGameOpen && progressLoader.item) { progressLoader.item.goBack(); return; }
        // Social showing one friend's unlocks: everyone again.
        if (tabName === "Social" && !raGameOpen && socialTab.clearFriend()) return;
        if (tabName === "Awards") { selectTab(tabIndex("Welcome"), true); playBack(); }
        else previousScreen();
    }
    Keys.onPressed: {
        if (api.keys.isCancel(event) && !event.isAutoRepeat) {
            event.accepted = true;
            back();
        }
        // Start on Social (wherever the focus is on it): its More options.
        // On every other tab Start isn't taken, so Pegasus gets it.
        if ((event.key === 1048587 || event.key === Qt.Key_F1) && !event.isAutoRepeat && tabName === "Social" && !raGameOpen && socialTab.visible) { event.accepted = true; socialTab.openSheet(); return; }
        // (Build 474) Start on a game's Feed: its More options (Refresh), or
        // closes it (F1 from the open sheet comes here). Not where there's
        // nothing to read again: Pegasus gets Start there, as before.
        if ((event.key === 1048587 || event.key === Qt.Key_F1) && !event.isAutoRepeat && raGameOpen && tabName === "Feed" && feedTab.visible && feedTab.canRefresh) {
            event.accepted = true;
            if (feedTab.sheetOpen) feedTab.closeSheet(); else feedTab.openSheet();
            return;
        }
        // LB / RB — tabs, as on the Xbox
        if (api.keys.isPrevPage(event) && !event.isAutoRepeat) { event.accepted = true; stepTab(-1); return; }
        if (api.keys.isNextPage(event) && !event.isAutoRepeat) { event.accepted = true; stepTab(1);  return; }
        // X — refresh (on Progress, the tab refreshes its game with X itself)
        if (api.keys.isDetails(event) && !event.isAutoRepeat && onGameWelcome) {
            event.accepted = true;
            if (gameWelcome.menuOpen) return;                // (build 487)
            if (progressLoader.item) progressLoader.item.refresh();
            return;
        }
        if (api.keys.isDetails(event) && !event.isAutoRepeat && raGameOpen && (tabName === "Watch" || tabName === "Feed" || tabName === "Social")) { event.accepted = true; return; }
        if (api.keys.isDetails(event) && !event.isAutoRepeat && !onProgress) {
            event.accepted = true;
            refreshPage();
        }
    }
    // X: everything again (on Social, Steam's friends and what they're doing too).
    function refreshPage() {
        playAccept();
        initialized = false;
        cheevosData.refreshAll();
        if (steamData.configured) steamData.loadLevel(true);       // Refresh re-reads your Steam Level (one small request)
        if (tabName === "Social" && steamData.configured) steamData.loadFriends(true);
        if (tabName === "Social" && xboxData.socialOn) { xboxData.loadFriends(true); xboxData.loadActivity(true); }
        if (tabName === "Social") twitchData.loadFollowed(true);
    }

}
