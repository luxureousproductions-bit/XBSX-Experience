// XBSX-Experience — AppDrawer
//
// Left slide-out app list, modelled on the Xbox guide: a square icon with the
// app name to its right, a dark panel over a dimming scrim, and an accent
// outline on the focused row.
//
// Lives in Global/ so any screen can host it. Place ONE instance at the top
// level of theme.qml (not per-screen) so it overlays everything and keeps its
// state as the user moves between views:
//
//   AppDrawer {
//       id: appDrawer
//       anchors.fill: parent
//       z: 9000
//       collection: <the Android apps collection>
//       onAppChosen: launchGame(game)     // or game.launch(), see below
//       onClosed: <give focus back to the current screen>
//   }
//
// Open it from wherever the trigger ends up living:
//   appDrawer.openDrawer()
//
// The collection and the trigger are both supplied by the host, so nothing
// here depends on knowing the Select key code yet.
//
// Build 260: the Guide frame. The panel carries the Guide's five tabs along
// its top (Profile & system, Home, People, Parties & chats, Game activity),
// LB / RB move between them, and what the drawer held (Home / My games &
// apps, the app list, the tiles along the foot) is the Home tab. Build 261
// took the category strip out of it (the drawer as it was, strip and all,
// stayed as an option until build 429 removed it). The other four are empty for now: a heading, nothing else.
//
// Build 346: Home's list is your last four played (games and apps together,
// newest first, Pegasus' lastPlayed), and A on My games & apps opens the
// console's pop-out over the Guide (Global/GuidePanel.qml): See all, your
// Home groups (one open at a time, its games as square tiles), Create a new
// group and Move groups. Menu on a recent or a tile: More options (Game
// card, Add to a group).
//
// Controls: up/down move · A launch · B close · LB/RB change Guide tab ·
//           X Game card (a recent game) · Menu More options.

import QtQuick 2.15
import QtQuick.Window 2.15
// For OpacityMask — used to round the app icons. Bundled with Pegasus, and
// already used elsewhere in this theme.
import QtGraphicalEffects 1.15
import "../Lists"
import "../utils.js" as Utils
import "../RetroAchievements" as RAx
import "../RetroAchievements/raEmblems.js" as Emb

FocusScope {
id: root

    // ── Host interface ────────────────────────────────────────────────────
    // The Pegasus collection holding the installed apps. Enable the system
    // apps option in Pegasus settings, then pass that collection in. Left null
    // the drawer still opens and explains that it's empty rather than looking
    // broken.
    property var collection: null
    property string title: "My games & apps"
    // About 28% of the screen, as the Xbox guide is (it was a fixed
    // vpx(400), 31% at 16:9). Everything inside divides this width.
    property real panelWidth: Math.round(width * 0.28)
    // Gap between the panel and the screen edges. The left is deliberately
    // wider than the top/bottom — the Xbox guide sits well in from the left
    // edge while hugging top and bottom, roughly a 3:1 ratio. A uniform inset
    // is what made this read as slightly off against the reference.
    property real panelMargin: vpx(20)          // top and bottom
    property real panelMarginLeft: vpx(36)
    property real panelRadius: vpx(14)
    // Icon and corner follow the row height at the original 64/90 and 12/64
    // proportions, so the rows that now fill the list grow as one piece.
    property real iconSize: Math.round(rowHeight * 64 / 90)
    property real iconRadius: Math.round(iconSize * 12 / 64)
    // The recent rows' corners, apps and games alike (build 356: 28% less
    // than the apps' iconRadius, and the games' vpx(6), were).
    readonly property real recentRadius: Math.round(iconRadius * 0.72)
    // Pegasus renders Android adaptive icons as circles with transparent
    // corners, so a circular source sits inside the square tile still looking
    // round. A circle needs ~1.41x to cover the square it's inscribed in;
    // rounding up slightly hides the antialiased rim. On adaptive icons the
    // ring being cropped is background, so nothing meaningful is lost.
    // Set to 1.0 if any icon crops too hard — it will then sit centred on the
    // plate below instead.
    property real iconZoom: 1.45
    property color iconPlate: menuPal.plate

    // ── Palette ───────────────────────────────────────────────────────────
    // Sampled off the reference screenshot rather than eyeballed. The strip
    // behind the top nav is genuinely darker than the panel body — that
    // contrast is a lot of what makes the guide read the way it does.
    // Light on the Light background, as Xbox's guide is (theme menuPal).
    property color colPanel:    menuPal.panel        // panel body
    property color colTabBar:   menuPal.bar          // bar behind the tab strip
    property color colRowSel:   menuPal.cardSel      // highlighted row fill
    property color colDivider:  menuPal.divider      // rules between sections
    property color colMenu:     menuPal.surface      // quick menu surface
    property color colMenuSel:  menuPal.surfaceSel   // highlighted quick menu row
    readonly property bool  lightMenu: menuPal.light
    readonly property color ink: menuPal.ink         // text and glyphs

    // ── Zones ─────────────────────────────────────────────────────────────
    // The panel is three stacked navigable regions. Focus moves between them
    // vertically; each keeps its own index so returning to one lands where you
    // left it.
    readonly property int zoneTabs: 0
    readonly property int zoneNav:  1
    readonly property int zoneApps: 2
    readonly property int zoneActions: 3

    property int zone: zoneNav      // opens on Home, like the guide

    // ── Guide tabs (build 260) ────────────────────────────────────────────
    // The Guide's own tabs, along the top of the panel. Home is the drawer
    // as it was; the others are empty shells until they get their content.
    // Icons are ones the theme already has.
    // Build 369: these are the built-in order, the console's six (C01-C12):
    // Home, People, Parties & chats, Game activity, Capture & share, Profile
    // & system last. A fresh install's order, Reset to default's, and where
    // a repaired saved order puts a tab it lacks (build 365: Profile first;
    // 367: Reset alone used the console's). guideTabs is the order you
    // saved (guideOrder). Tabs are
    // known by key: guideTab, guideHome, guideActivity and guideProfile are
    // each tab's place in that order, worked out from its key.
    readonly property var guideTabsBuiltin: [
        { key: "home",     label: "Home",             icon: "../assets/images/Xbox-logo2-tight.png",       scale: 1.0 },
        { key: "people",   label: "People",           icon: "../assets/images/fluent/people_regular.svg",  scale: 1.0 },    // (build 419: Fluent's People, 24 regular, F02)
        { key: "parties",  label: "Parties & chats",  icon: "../assets/images/fluent/chat_multiple.svg",   scale: 1.0 },    // (build 370: the console's chat bubbles, F02)
        { key: "activity", label: "Game activity",    icon: "../assets/images/icon_games.svg",             scale: 1.03 },  // (build 351: the App drawer's Games icon)
        { key: "capture",  label: "Capture & share",  icon: "../assets/images/fluent/share.svg",           scale: 1.0 },   // (build 369: the console's share glyph)
        { key: "profile",  label: "Profile & system", icon: "../assets/images/fluent/person.svg",           scale: 0.98 }
    ]
    // The saved order (api.memory "guideTabOrder": the tabs' keys, comma
    // separated), made whole by guideOrderFix. Changed by Customize the
    // guide when it closes.
    property var guideOrder: guideOrderFix(api.memory.has("guideTabOrder") ? String(api.memory.get("guideTabOrder")) : "")
    readonly property var guideTabs: {
        var out = [], o = guideOrder;
        for (var i = 0; i < o.length; i++)
            for (var j = 0; j < guideTabsBuiltin.length; j++)
                if (guideTabsBuiltin[j].key === o[i]) out.push(guideTabsBuiltin[j]);
        return out;
    }
    // A saved order, made safe: known keys in their saved order (unknown
    // ones and repeats dropped), then any tab it lacks (a tab added in a
    // later build, a missing or broken value) put in at its built-in place.
    // Never a tab missing or twice.
    function guideOrderFix(saved) {
        var known = guideTabsBuiltin.map(function(t) { return t.key; });
        var parts = String(saved || "").split(","), out = [];
        for (var i = 0; i < parts.length; i++) {
            var k = parts[i].trim();
            if (known.indexOf(k) >= 0 && out.indexOf(k) < 0) out.push(k);
        }
        for (var j = 0; j < known.length; j++)
            if (out.indexOf(known[j]) < 0) out.splice(Math.min(j, out.length), 0, known[j]);
        return out;
    }
    function guideIndexOf(key) {
        var t = guideTabs;
        for (var i = 0; i < t.length; i++) if (t[i].key === key) return i;
        return 0;
    }
    // The tab showing, by key (build 365: was its index).
    property string guideKey: "home"
    readonly property int guideTab: guideIndexOf(guideKey)
    readonly property int guideHome: guideIndexOf("home")
    readonly property bool onHome: guideKey === "home"
    readonly property int guideActivity: guideIndexOf("activity")
    readonly property bool onActivity: guideKey === "activity"
    readonly property real guideTabWidth: (panelWidth - tabStripInset * 2) / guideTabs.length
    function switchGuide(i) {
        if (i < 0 || i >= guideTabs.length || i === guideTab) return false;
        guideKey = guideTabs[i].key;
        // Game activity (build 350): its game is read the first time.
        if (i === guideActivity) { actSkip = ({}); actRefresh(); }
        if (guideTabs[i].key === "capture") capRow = 0;
        if (guideTabs[i].key === "people") { pplRow = 0; pplLoad(); }
        if (guideTabs[i].key === "parties") prtRow = 0;
        // Profile & system (build 358): the account row first.
        if (i === guideProfile) profRow = 0;
        return true;
    }
    // LB / RB, from anywhere in the panel. Wraps, as the category strip did.
    function cycleGuide(step) {
        var n = guideTabs.length;
        switchGuide((guideTab + step + n) % n);
        playNav();
    }
    property int navIndex: 0
    property int actionIndex: 0

    // (Build 260: the Hidden tile left this row. Hidden apps are brought
    // back from Full library › Manage › Hidden apps, through the same
    // appLib.setHideMode this drawer's Hide panel uses. showHiddenTab and
    // the Hidden category stay in the code, with nothing switching them on.)
    // (Build 353: Notifications first, and each tile's name for its
    // tooltip.)
    readonly property var actions: [
        { act: "notifications", label: "Notifications", icon: "../assets/icons/guide/bell.svg", scale: 0.84 }
    ].concat(pcMode ? [] : [            // no Discover tile on Windows / Linux
        { act: "discover",     label: "Discover",     icon: "../assets/images/icon_discover.svg", scale: 0.80 }
    ]).concat([
        { act: "achievements", label: "Achievements", icon: "../assets/images/trophy_outline.svg", iconFill: "../assets/images/trophy_fill.svg", scale: 0.92 },
        { act: "search",       label: "Search",       icon: "../assets/images/icon_search.svg",   scale: 0.84 },
        { act: "settings",     label: "Settings",     icon: "../assets/images/settingsicon.svg",  iconFill: "../assets/images/settingsicon_fill.svg", scale: 0.92 }
    ]).concat((pcMode && powerApps.length > 0)
             ? [{ act: "power", label: "Power", icon: "../assets/images/icon_power.svg", scale: 0.84 }] : [])

    // The host owns navigation; the drawer just says which tile was pressed.
    signal navDiscover()
    signal navAchievements()
    signal navAchievementsGaming()       // (build 359) the Achievements tile: Gaming, RetroAchievements
    signal navSearch()
    signal navSettings()

    function runAction(i) {
        var a = actions[i];
        if (!a) return;
        if (a.act === "power") { playAccept(); openPowerMenu(); return; }   // pops out; the drawer stays
        if (a.act === "notifications") { playAccept(); openNotif(); return; }   // build 353: over the Guide
        closeDrawer(false);
        if (a.act === "discover")          navDiscover();
        else if (a.act === "achievements") navAchievementsGaming();     // (build 359: Gaming; My full profile keeps Welcome)
        else if (a.act === "search")       navSearch();
        else if (a.act === "settings")     navSettings();
    }

    property real navRowHeight: vpx(56)
    property real rowInset: vpx(10)      // row edge -> icon column
    property real iconGap: vpx(12)       // icon column -> label
    property real navIconSize: vpx(28)   // nav glyphs, drawn inside the icon column
    property real tabStripInset: vpx(10)

    // Emitted when a nav row is chosen; the host decides where each one goes.
    signal navHome()
    signal navLibrary()

    readonly property var navItems: [
        { label: "Home",             icon: "../assets/images/icon_home.svg",     scale: 1.0 },
        { label: "My games & apps",  icon: "../assets/images/icon_gamesandapps.svg", scale: 1.02 }
    ]

    readonly property bool pcMode: lib ? lib.pcMode : false

    // ── Data ──────────────────────────────────────────────────────────────
    // Everything about WHICH apps there are, and what you've favourited,
    // hidden or reclassified, lives in Global/AppLibrary.qml (the host owns
    // one and passes it in). It's needed at startup; this screen isn't.
    property var lib
    readonly property var appIndex: lib ? lib.appIndex : []
    readonly property var categoryMap: lib ? lib.categoryMap : ({})
    readonly property var activeCollections: lib ? lib.activeCollections : []
    readonly property var favoritePkgs: lib ? lib.favoritePkgs : ({})
    readonly property var hiddenPkgs: lib ? lib.hiddenPkgs : ({})
    readonly property var savedCategories: lib ? lib.savedCategories : ({})
    readonly property var libraryHiddenPkgs: lib ? lib.libraryHiddenPkgs : ({})
    function isFavorite(pkg)      { return lib.isFavorite(pkg); }
    function isHidden(pkg)        { return lib.isHidden(pkg); }
    function isLibraryHidden(pkg) { return lib.isLibraryHidden(pkg); }
    function hideMode(pkg)        { return lib.hideMode(pkg); }
    function setHideMode(pkg, m)  { lib.setHideMode(pkg, m); }
    function toggleFavorite(pkg)  { lib.toggleFavorite(pkg); }
    function setCategory(pkg, c)  { lib.setCategory(pkg, c); }
    function clearCategory(pkg)   { lib.clearCategory(pkg); }
    function packageOf(g)         { return lib.packageOf(g); }
    function artFor(g)            { return lib.artFor(g); }

    // Closes first, so the drawer isn't sitting open over the screen it just
    // navigated to.
    // (Build 346: My games & apps opens its pop-out instead, over the
    // Guide; the pop-out's See all is where it went, the full library: 2.)
    function triggerNav(i) {
        if (i === 1) { playAccept(); openPop(); return; }
        closeDrawer(false);
        if (i === 0) navHome();
        else         navLibrary();
    }
    // Exactly four rows fill the app list, so it never shows a partial row.
    // The highlight range (25%-75%) is then one row in from each edge, so
    // scrolling moves in whole rows and stays aligned. vpx(90) only applies
    // before the list has been laid out.
    property real rowHeight: list.height > 0 ? Math.floor(list.height / 4) : vpx(90)
    // The recents' tiles (build 347), from E's console footage (image 02):
    // at 1080p the panel is ~540 px, the box art a 94 px square inset 15 px,
    // rows 108 px apart, the focus outline 9 px in from the panel and 6 px
    // round the tile. Scaled by the panel's width, the way the Guide
    // scales. A row grows to fit its tile; never smaller than before.
    readonly property real recentK: panelWidth / 540
    readonly property real recentTile: Math.round(94 * recentK)
    readonly property real recentRowH: Math.max(rowHeight, Math.round(108 * recentK), recentTile + Math.round(16 * recentK))
    readonly property real recentOutlineX: Math.round(9 * recentK)
    readonly property real recentPad: Math.round(6 * recentK)


    property bool open: false

    // Emitted with the chosen Game, so launching goes through the theme's own
    // launch path (transitions, saved state) rather than this component
    // deciding for itself.
    signal appChosen(var game)
    // byUser: true when dismissed (B, Select, scrim) — the host plays a back
    // sound. False when closing because a destination was chosen — the
    // destination plays its own accept, so a back sound here would land on
    // top of it.
    signal closed(bool byUser)
    // Emitted when focus couldn't be handed back — the host re-asserts it.
    signal focusRestoreFailed()

    anchors.fill: parent
    // Closed, the drawer must not sit in front of the screen eating input.
    visible: slide > 0.001
    enabled: open

    // The screens take focus through `focus: shown` bindings, which do NOT
    // re-assert themselves once something else steals active focus. So the item
    // that had focus is captured on open and handed back on close — this works
    // whatever screen is showing, with no per-state bookkeeping in theme.qml.
    //
    // Only safe because the screen Loaders stay loaded while the drawer is
    // open; they used to unload, which destroyed the captured item and left
    // the screen black on return.
    property var previousFocusItem: null

    function openDrawer() {
        previousFocusItem = Window.activeFocusItem;
        // Always opens on Home rather than wherever it was left, so the first
        // press of Down is predictable.
        guideKey = "home";
        zone = zoneNav;
        navIndex = 0;
        actRow = 0;
        trackerLoad();
        resetLayers();
        open = true;
        forceActiveFocus();
    }
    // (Build 467) Settings › Personalization › Guide: Customize the guide
    // straight away, in place. The Guide opens already at rest (no slide)
    // and stays undrawn (panel, scrim, status, hints) under Customize; closing
    // Customize closes it too, with no slide, and focus goes back to what had
    // it (the Guide tile).
    property bool custOnly: false
    function openCustOnly() {
        custOnly = true;
        previousFocusItem = Window.activeFocusItem;
        resetLayers();
        open = true;
        openCust();
        forceActiveFocus();
    }
    // Everything stacked over the Guide (build 346), shut at once with no
    // animation: the drawer opens clean, whatever was up when it closed.
    function resetLayers() {
        closeCust();
        createOpen = false;
        delOpen = false;
        groupPickOpen = false;
        quickOpen = false; quickApp = null; quickMode = "item";
        moveOpen = false; movePicked = false;
        popOpen = false;
        popInAnim.stop(); popOutAnim.stop(); moveInAnim.stop(); moveOutAnim.stop();
        popT = 0; popDim = 0; moveT = 0; moveDim = 0; moveShift = 0;
        actInAnim.stop(); actOutAnim.stop(); actPop = ""; actT = 0; actDim = 0; actDialog.close();
        profReset();
        pplReset();
        dscReset();
        notifInAnim.stop(); notifOutAnim.stop(); notifOpen = false; notifT = 0; notifDim = 0;
    }
    // Mouse Back / right-click (theme.qml routes them here while open):
    // close the innermost thing — Create new group, the group list, More
    // options, Move groups, My games & apps, then the drawer.
    function backPress() {
        if (custOpen) { custBack(); return; }
        if (onProfile && profBack()) { playBack(); return; }
        if (onPeople && pplBack()) { playBack(); return; }
        if (onParties && dscOpen) { playBack(); closeDsc(); return; }
        if (notifOpen) { playBack(); closeNotif(); return; }
        if (actDialog.visible) { playBack(); actDialog.back(); return; }
        if (actPop === "ach" && achPop.back()) { playBack(); return; }
        if (actPop !== "") { playBack(); closeAct(); return; }
        if (delOpen)       { playBack(); closeDelete(); return; }
        if (createOpen)    { playBack(); closeCreate(); return; }
        if (groupPickOpen) { playBack(); closeGroupPick(); return; }
        if (quickOpen)     { playBack(); closeQuickMenu(); return; }
        if (moveOpen)      { playBack(); moveBack(); return; }
        if (popOpen)       { playBack(); closePop(); return; }
        closeDrawer(true);
    }
    // Right-click at (x, y) in the drawer: over a recent or a tile, its More
    // options (as Menu does); with a menu open, close it. False = not
    // handled here.
    function contextAt(x, y) {
        if (custOpen) { backPress(); return true; }
        if (actPop !== "" || actDialog.visible || notifOpen || profPop !== "" || pplPop !== "" || dscOpen) { backPress(); return true; }
        if (quickOpen || createOpen) { backPress(); return true; }
        if (moveOpen) return false;
        if (popOpen) {
            var hit = popTileAt(x, y);
            if (!hit) return false;
            popIndex = hit.row; popCol = hit.col;
            playToggle();
            openItemMenu(hit.tile.gameData, hit.tile, popGroupKeyAt(hit.row));
            return true;
        }
        if (!list.visible || !onHome) return false;
        var p = list.mapFromItem(root, x, y);
        if (p.x < 0 || p.y < 0 || p.x > list.width || p.y > list.height) return false;
        var i = list.indexAt(p.x + list.contentX, p.y + list.contentY);
        if (i < 0 || !recents[i]) return false;
        zone = zoneApps;
        list.currentIndex = i;
        playToggle();
        openItemMenu(recents[i].g, list.currentItem);
        return true;
    }

    function closeDrawer(byUser) {
        if (byUser === undefined) byUser = true;   // plain close = dismissal
        open = false;
        // A destroyed QObject reads as null here, so this also covers the case
        // where the screen went away while the drawer was open.
        if (previousFocusItem) {
            previousFocusItem.forceActiveFocus();
        } else {
            focusRestoreFailed();
        }
        previousFocusItem = null;
        closed(byUser);
        custOnly = false;                 // after the slide jumped to 0 (build 467)
    }
    // Launching suspends Pegasus; close now so returning doesn't land back
    // in a half-open drawer. Deliberately NOT restoring focus here: the
    // host's launch path moves to the launch screen, whose own binding
    // claims focus.
    function launchItem(g) {
        if (!g) return;
        open = false;
        previousFocusItem = null;
        appChosen(g);
    }
    function chooseCurrent() {
        var e = recents[list.currentIndex];
        if (e) launchItem(e.g);
    }
    // The theme's game details (theme.qml gameDetails, which plays its own
    // accept), after the Guide has handed focus back.
    function openCard(g) {
        if (!g) return;
        closeDrawer(false);
        gameDetails(g);
    }

    // ── Recents (build 346) ───────────────────────────────────────────────
    // Your last four played, games and apps together, newest first: the
    // theme's own recently-played list (Lists/ListLastPlayed.qml, Pegasus'
    // lastPlayed across every collection) with apps and emulators left in.
    // Never-played entries sort last and are skipped, so fewer than four
    // played shows fewer rows. Re-read each time the Guide opens.
    // (Build 365: 40 deep, was 8: Game activity looks further down the same
    // list for the last game with achievements. Home's recents still take
    // the first four played.)
    ListLastPlayed {
    id: recentSrc
        max: 40
        omitApplication: false
        omitEmulator: false
        hideRows: libraryHideRows
    }
    readonly property var recents: {
        var o = root.open, n = recentSrc.games.count, out = [];
        for (var i = 0; i < n && out.length < 4; i++) {
            var g = recentSrc.currentGame(i);
            if (!g) continue;
            var d = g.lastPlayed, t = d ? d.getTime() : NaN;
            if (isNaN(t) || t <= 0) continue;
            out.push({ g: g, title: g.title, app: isAppEntry(g) });
        }
        return out;
    }
    readonly property int appCount: recents.length

    // ── My games & apps pop-out (build 346) ───────────────────────────────
    // A second panel over the Guide: See all, your groups (one open at a
    // time, its games as square tiles, four a row), Create a new group,
    // Move groups. Build 347: the groups are theme.qml's group list
    // (groupListKeys), the one the library's Groups page shows: Favorites,
    // Go-to games, Pins and your own, in the saved order. (346 read Home's
    // HomeGroups, the Add to Home list, which is empty until you use it.)
    property bool popOpen: false
    property real popT: 0          // the panel: 0 hidden … 1 in
    property real popDim: 0        // the Guide behind it
    property var popGroups: []     // [{ key, name, items: [Game] }]
    property int popOpenGroup: -1
    property int popIndex: 0       // the row (popRows)
    property int popCol: 0         // the tile, on a tile row
    readonly property int popCols: 4
    // Its left edge, right of the Guide's: 77 px at 1080p (4%). (The sizes
    // below are the console's at 1080p, in the theme's 720p vpx.)
    readonly property real popInset: Math.round(width * 0.04)
    readonly property real popTileInset: vpx(10)
    readonly property real popTileGap: vpx(8)
    readonly property real popTile: Math.floor((panelWidth - popTileInset * 2 - popTileGap * (popCols - 1)) / popCols)
    readonly property real popRowH: vpx(48)
    readonly property var popRows: {
        var out = [{ t: "see" }], gs = popGroups;
        for (var i = 0; i < gs.length; i++) {
            out.push({ t: "hdr", g: i });
            if (i !== popOpenGroup) continue;
            for (var f = 0; f < gs[i].items.length; f += popCols)
                out.push({ t: "tiles", g: i, first: f, n: Math.min(popCols, gs[i].items.length - f),
                           top: f === 0, last: f + popCols >= gs[i].items.length });
        }
        out.push({ t: "new" });
        out.push({ t: "move" });
        return out;
    }
    // Favorites: every game with the favorite flag (the library counts the
    // same), newest played first.
    Loader {
    id: popFavs
        active: root.open
        sourceComponent: Component { ListFavorites { } }
    }
    // A group's games, all of them (no cap), in the group's own order, found
    // through the theme's id index (idRows), as the library finds them.
    function groupGames(key) {
        var out = [], i;
        if (key === "fav") {
            var fl = popFavs.item;
            var n = fl ? fl.games.count : 0;
            for (i = 0; i < n; i++) { var fg = fl.currentGame(i); if (fg) out.push(fg); }
            return out;
        }
        var ids = key.indexOf("own:") === 0 ? groupOwnIds(key.substring(4))
                : key === "list:goto" ? loadIdList("GoTo", goToCap)          // (build 393: 40, as everywhere else)
                : key === "list:pins" ? homePinGames() : [];
        var rows = idRows();
        for (i = 0; i < ids.length; i++) {
            var r = rows[ids[i]];
            if (r === undefined) continue;
            var g = api.allGames.get(r);
            if (g) out.push(g);
        }
        return out;
    }
    function buildPop() {
        var keys = groupListKeys(), out = [];
        for (var i = 0; i < keys.length; i++)
            out.push({ key: keys[i], name: homeGroupName(keys[i]), items: groupGames(keys[i]) });
        popGroups = out;
    }
    function groupIndexOf(key) {
        for (var i = 0; i < popGroups.length; i++) if (popGroups[i].key === key) return i;
        return -1;
    }
    function popRowOf(t, g) {
        var rs = popRows;
        for (var i = 0; i < rs.length; i++) if (rs[i].t === t && (g < 0 || rs[i].g === g)) return i;
        return 0;
    }
    function openPop() {
        buildPop();
        popOpenGroup = popGroups.length > 0 ? 0 : -1;    // the first group open
        popIndex = 0;                                     // on See all
        popCol = 0;
        popFlick.contentY = 0;
        popOpen = true;
        popOutAnim.stop();
        popInAnim.stop();
        popT = 0;                    // always from its start (a close is instant)
        popInAnim.start();
    }
    // B: back to the Guide, on My games & apps.
    function closePop() {
        popOpen = false;
        popInAnim.stop();
        popT = 0;                    // gone at once (build 349); the Guide brightens
        popOutAnim.restart();
        zone = zoneNav;
        navIndex = 1;
    }
    // After a group changed (Add to a group, Create): the same group open,
    // the cursor where it was as far as the rows allow.
    function refreshPop() {
        if (!popOpen) return;
        var key = (popOpenGroup >= 0 && popGroups[popOpenGroup]) ? popGroups[popOpenGroup].key : "";
        buildPop();
        popOpenGroup = groupIndexOf(key);
        popIndex = Math.min(popIndex, popRows.length - 1);
        var r = popRows[popIndex];
        if (r && r.t === "tiles") popCol = Math.min(popCol, r.n - 1);
        popEnsure();
    }
    // Up / Down, row by row. Onto a tile row from a header (or the rows
    // under the tiles), the first tile.
    function popMove(step) {
        var ni = popIndex + step;
        if (ni < 0 || ni >= popRows.length) return false;
        var from = popRows[popIndex], to = popRows[ni];
        if (to.t === "tiles") popCol = (from && from.t === "tiles") ? Math.min(popCol, to.n - 1) : 0;
        popIndex = ni;
        popEnsure();
        return true;
    }
    // Left / Right, through the open group's tiles (on to the next row).
    function popSide(step) {
        var r = popRows[popIndex];
        if (!r || r.t !== "tiles") return false;
        var at = r.first + popCol, to = at + step, items = popGroups[r.g].items;
        if (to < 0 || to >= items.length) return false;
        popIndex += Math.floor(to / popCols) - Math.floor(at / popCols);
        popCol = to % popCols;
        popEnsure();
        return true;
    }
    // The key of the group a pop-out row belongs to ("" for See all etc.).
    function popGroupKeyAt(i) {
        var r = popRows[i];
        return (r && r.g !== undefined && popGroups[r.g]) ? popGroups[r.g].key : "";
    }
    function popFocusedGame() {
        var r = popRows[popIndex];
        if (!r || r.t !== "tiles" || !popGroups[r.g]) return null;
        return popGroups[r.g].items[r.first + popCol] || null;
    }
    function popAccept() {
        var r = popRows[popIndex];
        if (!r) return;
        if (r.t === "see")  { triggerNav(2); return; }               // the full library (its own accept)
        if (r.t === "new")  { playAccept(); openCreate(); return; }
        if (r.t === "move") { playAccept(); openMove(); return; }
        if (r.t === "hdr") {
            playToggle();
            popOpenGroup = popOpenGroup === r.g ? -1 : r.g;          // one open at a time
            popIndex = popRowOf("hdr", r.g);
            popEnsure();
            return;
        }
        if (r.t === "tiles") launchItem(popFocusedGame());          // (the launch plays its accept)
    }
    // Keeps the focused row in view (the rows run past the screen's foot
    // once a long group is open).
    function popEnsure() { Qt.callLater(popScroll); }
    function popScroll() {
        var it = popRep.itemAt(popIndex);
        if (!it) return;
        var pad = vpx(24), h = popFlick.height, y = popFlick.contentY;
        if (popIndex === 0) y = 0;
        else if (it.y - pad < y) y = it.y - pad;
        else if (it.y + it.height + pad > y + h) y = it.y + it.height + pad - h;
        popFlick.contentY = Math.max(0, Math.min(y, Math.max(0, popFlick.contentHeight - h)));
    }
    // The tile under a point (right-click), or null.
    function popTileAt(x, y) {
        for (var i = 0; i < popRep.count; i++) {
            var rowItem = popRep.itemAt(i);
            if (!rowItem || !rowItem.item || rowItem.item.tileAt === undefined) continue;
            var p = rowItem.item.mapFromItem(root, x, y);
            var t = rowItem.item.tileAt(p.x, p.y);
            if (t) return { row: i, col: t.col, tile: t.tile };
        }
        return null;
    }
    // Build 349, from E's console footage (sheet A): the panel comes in from
    // the right (GuidePanel: about vpx(33) right of its spot), sliding left
    // over 0.28 s with a strong ease-out and fading in over the first 0.1 s;
    // the Guide stays put and dims over 0.15 s from the same moment. popT is
    // linear time (GuidePanel eases the slide out of it). Closing (B): the
    // panel goes at once and the Guide brightens over 0.15 s. Each animation
    // runs from wherever it is, so A/B mashed mid-way can't leave it stuck.
    ParallelAnimation {
    id: popInAnim
        NumberAnimation { target: root; property: "popT"; to: 1; duration: 280 }
        NumberAnimation { target: root; property: "popDim"; to: 1; duration: 150 }
    }
    NumberAnimation { id: popOutAnim; target: root; property: "popDim"; to: 0; duration: 150 }

    // ── Notifications (build 353) ─────────────────────────────────────────
    // The Home tab's bell tile: a pop-out over the Guide (GuidePanel, 349's
    // timing: in from the right, the Guide dims, B closes at once).
    // Global/GuideNotificationsPop.qml reads and draws the cards.
    property bool notifOpen: false
    property real notifT: 0
    property real notifDim: 0
    function openNotif() {
        notifPop.open();
        notifOpen = true;
        notifOutAnim.stop();
        notifInAnim.stop();
        notifT = 0;
        notifInAnim.start();
    }
    function closeNotif() {
        notifOpen = false;
        notifInAnim.stop();
        notifT = 0;
        notifOutAnim.restart();
    }
    ParallelAnimation {
    id: notifInAnim
        NumberAnimation { target: root; property: "notifT"; to: 1; duration: 280 }
        NumberAnimation { target: root; property: "notifDim"; to: 1; duration: 150 }
    }
    NumberAnimation { id: notifOutAnim; target: root; property: "notifDim"; to: 0; duration: 150 }

    // ── Game activity (build 350) ─────────────────────────────────────────
    // The tab's game: your most recently played (Home's recents, first);
    // its achievements are read the first time the tab opens (actData, kept
    // for the session). Rows: Achievements, More achievements, Stats,
    // Friends who play, Looking for Group, Events, Go to official club; the
    // first four open a pop-out over the Guide (GuidePanel, as My games &
    // apps: in from the right, the Guide dims to 0.6, B closes at once), the
    // last three are placeholders (A does nothing).
    GuideActivityData { id: actData }
    // Game activity's game (build 365): the last played that has
    // achievements, not simply the last played (it followed an app, an
    // emulator or a game with none). The same play order as the Guide's
    // recents (recentSrc, Pegasus' lastPlayed), the same apps test
    // (theme.qml isAppEntry: apps, emulators, frontends, Pegasus' Android
    // imports) and the same achievements test the tab already makes
    // (GuideActivityData.resolve, as the game card: RetroAchievements'
    // quickGameId, else Steam's appIdForTitle). A game whose answer isn't in
    // yet (RetroAchievements' list for its console, Steam's game list) is
    // shown while the tab finds out; if it has none, the next one is tried.
    // null: no played game has achievements (the tab's empty message).
    property var actPicked: null
    property var actSkip: ({})            // games found to have none this time
    // 1 has achievements, 0 none, -1 not known yet.
    function actKeyOf(g) {
        var c = g.collections && g.collections.count > 0 ? g.collections.get(0) : null;
        return g.title + "|" + (c ? c.shortName : "");
    }
    function actHas(g) {
        if (!g || isAppEntry(g)) return 0;
        if (actSkip[actKeyOf(g)] === true) return 0;
        var id = 0;
        try { id = cheevosData.quickGameId(g.title, systemShortOf(g), g); } catch (e) { id = 0; }
        if (id > 0) return 1;
        if (steamData.configured) {
            if (steamData.appIdForTitle(g.title) > 0) return 1;
            // (its list, or the achievement counts that come after it, not in yet)
            if (steamData.overviewState === 0 || steamData.overviewState === 1 || steamData.pendingCounts > 0) return -1;
        }
        return id < 0 ? -1 : 0;
    }
    function actGame() {
        var n = recentSrc.games.count;
        for (var i = 0; i < n; i++) {
            var g = recentSrc.currentGame(i);
            if (!g) continue;
            var d = g.lastPlayed, t = d ? d.getTime() : NaN;
            if (isNaN(t) || t <= 0) continue;
            if (actHas(g) !== 0) return g;
        }
        return null;
    }
    // Picks again (the tab opened, or an answer came in) and opens it.
    function actRefresh() {
        for (var k = 0; k < 40; k++) {
            var g = actGame();
            actPicked = g;
            // The tab already read it as having none while the answer wasn't
            // in: now it is, read it again (GuideActivityData keeps a
            // game's result until the game changes).
            if (g && actData.game === g && actData.phase === 2 && actData.source === "" && actHas(g) === 1) {
                actData.open(null);
            }
            actData.open(g);
            // (Read as having none, and the answer is in: skip it.)
            if (!g || actData.game !== g || actData.phase !== 2 || actData.source !== "" || actHas(g) === -1) return;
            var s = actSkip; s[actKeyOf(g)] = true; actSkip = s;
        }
    }
    // The picked game turned out to have none: skip it, take the next.
    Connections {
        target: actData
        onPhaseChanged: {
            if (!root.onActivity || actData.phase !== 2 || actData.source !== "" || !actData.game || actData.game !== root.actPicked) return;
            // (Not settled yet: an answer still to come picks again.)
            if (root.actHas(actData.game) === -1) return;
            var g = actData.game, s = root.actSkip;
            s[root.actKeyOf(g)] = true;
            root.actSkip = s;
            Qt.callLater(root.actRefresh);
        }
    }
    // An answer came in (Steam's game list read or failed, a console's
    // RetroAchievements list): pick again, so a game that turned out to
    // have none (or a newer one that has some) is settled.
    Connections {
        target: steamData
        onOverviewStateChanged: if (root.onActivity && root.actPop === "" && steamData.overviewState >= 2) Qt.callLater(root.actRefresh)
        onGamesRevChanged: if (root.onActivity && root.actPop === "") Qt.callLater(root.actRefresh)
    }
    Connections {
        target: cheevosData
        onListsEpochChanged: if (root.onActivity && root.actPop === "") Qt.callLater(root.actRefresh)
    }
    readonly property bool actEmpty: onActivity && actPicked === null
    property int actRow: 0
    property string actPop: ""            // "" | "ach" | "recent" | "stats" | "friends"
    property real actT: 0
    property real actDim: 0
    property int recentPick: 0            // Recent achievements: All (0) / Next (1)
    // The achievement tracker's switch (api.memory "achTrackerEnabled"): the
    // Achievements row's View hint and the pop-out's switch.
    property bool trackerOn: false
    function trackerLoad() { trackerOn = api.memory.has("achTrackerEnabled") && api.memory.get("achTrackerEnabled") === true; }
    function trackerToggle() { trackerOn = !trackerOn; api.memory.set("achTrackerEnabled", trackerOn); }
    function actAccept() {
        var kinds = ["ach", "recent", "stats", "friends"];
        if (actRow < kinds.length) { playAccept(); openAct(kinds[actRow]); return; }
        // Looking for Group, Events: "Coming soon", a tooltip while focused
        // (build 358: A does nothing).
        if (actRow === 4 || actRow === 5) return;
        // Go to official club (build 351): the game's Welcome page in the
        // achievements hub, as the game card's own club button opens it
        // (RetroAchievements, else Steam); nothing for no game or neither.
        if (actRow === 6) actClub();
    }
    function actClub() {
        var g = actData.game;
        if (!g) return;
        if (actData.source === "ra" && actData.raId > 0) {
            closeDrawer(false); playAccept();
            currentGame = g;                      // the hub reads the game from it (theme.qml raEntryScreen)
            raEntryScreen("Welcome");
        } else if (actData.source === "steam" && actData.steamAppId > 0) {
            var app = actData.steamAppId;
            closeDrawer(false); playAccept();
            steamEntryScreen(app, "Welcome");
        }
    }
    // A tab row's top, on the screen (the "Coming soon" tooltip beside it).
    function actTabRowY(r) {
        return panel.y + actTab.rowsTop + actTab.achH + Math.max(0, r - 1) * actTab.rowH + (r >= 3 ? actTab.sepH : 0);
    }

    // (Build 358: the "Coming soon" box that A opened and B closed is gone;
    // what isn't built yet says so in a tooltip while it's focused: soonTip.)

    // ── Profile & system (build 358) ──────────────────────────────────────
    // The console's Profile & system tab (E's footage, P01-P18): the
    // account row, Add or switch, Sign out | Settings, Customize the guide |
    // Magnifier, Power (build 461: XBOX Support is gone). The account card (A on the account row), its
    // Badge showcase and a badge's detail, and Who are you? (Add or switch)
    // stack over the Guide as My games & apps and Move groups do (349's
    // animations). What isn't built yet says "Coming soon" in a tooltip
    // while focused (soonTip); A on it does nothing.
    // Whose profile (build 363): the one Home's header card shows (Settings
    // › Account › Profile › Profile shown on Home; ShowcaseViewMenu.qml
    // raHeaderCard), picked the same way: RetroAchievements; Xbox when
    // signed in with a gamertag; Steam when set up with a persona name. A
    // single choice that isn't ready falls back to RetroAchievements; All is
    // the first ready in Home's order (Xbox, RetroAchievements, Steam), with
    // no turns here. Nobody signed in: the person silhouette.
    readonly property int guideProfile: guideIndexOf("profile")
    readonly property bool onProfile: guideKey === "profile"

    // ── Capture & share (build 369) ───────────────────────────────────────
    // The console's tab, meant as a gallery of the screenshots and clips on
    // this device. The theme can't list a folder's files (stock Pegasus and
    // Pegasus X give a theme no way to; build 369's notes), so there is
    // nothing to show yet: the console's three actions as Coming soon
    // rows, and Recent captures' empty line. Nothing here acts.
    readonly property bool onCapture: guideKey === "capture"
    readonly property var capRows: ["Take screenshot", "Record what happened", "Start recording"]
    property int capRow: 0
    function capKey(dir) {
        if (!onCapture) return false;
        if (dir === "up" && capRow > 0) { capRow--; playNav(); }
        else if (dir === "down" && capRow < capRows.length - 1) { capRow++; playNav(); }
        return true;
    }
    // ── People (build 370) ────────────────────────────────────────────────
    // The console's People tab (E's footage, F01-F28): Friends, Friend
    // requests, Gamerscore leaderboard, a divider, then Friends & community
    // updates, Looking for Group, Recently played with, Find someone. Its
    // friends are the profile's service's (the one Profile & system shows:
    // profSvc), read as the achievements hub's Social tab reads them
    // (RASocialTab): Xbox (OpenXBL's friends list), Steam (its friends list)
    // or RetroAchievements (people you follow who follow you back). No new
    // service and no new request. What a service doesn't give is left
    // out, never made up: RetroAchievements has no presence (nobody shows
    // online), no service gives friend requests, monthly leaderboard gains,
    // mutual friends or a friend's badges. What the theme can't do says
    // "Coming soon" while focused (soonTip); A on it does nothing.
    // Pop-outs: Friends (then a friend's card over it) and Friend requests,
    // in the Guide's pop-out panel; they open at once (the console's), the
    // Guide dimming behind.
    readonly property bool onPeople: guideKey === "people"
    readonly property string pplSvc: profSvc === "xbox" ? (xboxData.socialOn ? "xbox" : "")
                                   : profSvc === "steam" ? (steamData.configured ? "steam" : "")
                                   : (cheevosData.raUserName !== "" ? "ra" : "")
    // (Build 472) Xbox is signed in (OpenXBL) but the Home profile isn't
    // Xbox: People shows another service's friends (or none), so it says
    // which, on the Friends row and in its pop-out; A there (or a tap)
    // opens Settings › My profile on Profile shown on Home, and B comes
    // back here (theme.qml openSettingsFromGuide). Read from what's
    // already loaded: no new request.
    readonly property string pplNote: !xboxData.socialOn || profSvc === "xbox" ? ""
        : pplSvc === "ra" ? "Showing RetroAchievements friends. Change in My profile"
        : pplSvc === "steam" ? "Showing Steam friends. Change in My profile"
        : "Xbox friends are off. Change in My profile"
    function pplOpenProfile() {
        playAccept();
        closeDrawer(false);
        openSettingsFromGuide("page:My profile#Profile shown on Home", "people");
    }
    readonly property bool pplLoading: pplSvc === "xbox" ? xboxData.friendsState <= 1
                                     : pplSvc === "steam" ? steamData.friendsState <= 1
                                     : pplSvc === "ra" ? !cheevosData.socialLoaded || (cheevosData.followingTotal < 0) : false
    // One shape for every service's friend.
    readonly property var pplFriends: {
        var out = [];
        if (pplSvc === "xbox") {
            out = xboxData.friends.map(function(f) {
                return { id: "x:" + (f.id || f.name), name: f.name, real: f.more && f.more.real ? f.more.real : "", avatar: f.avatar, online: f.online, playing: f.playing,
                         line: f.playing ? f.game : (f.text || (f.online ? "Online" : "")), fav: f.fav, score: f.gs, scoreKind: "g" };
            });
        } else if (pplSvc === "steam") {
            out = steamData.friends.map(function(f) {
                var playing = f.gameId !== "";
                return { id: "s:" + (f.id || f.name), name: f.name, real: "", avatar: f.avatar, online: f.online, playing: playing,
                         line: playing ? (f.game || "") : f.online ? (f.state === 3 || f.state === 4 ? "Away" : "Online")
                             : f.lastSeen > 0 ? "Last seen " + cheevosData.timeAgo(f.lastSeen) + " ago" : "",
                         fav: false, score: -1, scoreKind: "" };
            });
        } else if (pplSvc === "ra") {
            out = cheevosData.followingList.filter(function(p) { return p.mutual; }).map(function(p) {
                return { id: "r:" + p.user, name: p.user, real: "", avatar: "https://media.retroachievements.org/UserPic/" + p.user + ".png", online: false, playing: false,
                         line: "", fav: false, score: p.points, scoreKind: "p" };
            });
        }
        var on = out.filter(function(f) { return f.online; }), off = out.filter(function(f) { return !f.online; });
        var byName = function(a, b) { return String(a.name).toLowerCase().localeCompare(String(b.name).toLowerCase()); };
        on.sort(function(a, b) { return a.playing !== b.playing ? (a.playing ? -1 : 1) : byName(a, b); });
        off.sort(byName);
        return on.concat(off);
    }
    readonly property int pplOnline: { var n = 0; for (var i = 0; i < pplFriends.length; i++) if (pplFriends[i].online) n++; return n; }
    readonly property int pplInGame: { var n = 0; for (var i = 0; i < pplFriends.length; i++) if (pplFriends[i].playing) n++; return n; }
    // The friends lists, read when the tab opens (each service's own pace:
    // Xbox five minutes, Steam two, RetroAchievements once a visit).
    function pplLoad() {
        if (pplSvc === "xbox") xboxData.loadFriends(false);
        else if (pplSvc === "steam") steamData.loadFriends(false);
        else if (pplSvc === "ra" && !cheevosData.socialLoaded) cheevosData.loadSocial();
    }
    // The tab: rows 0-2 two lines, a divider, rows 3-6 one line.
    readonly property var pplRows: ["Friends", "Friend requests", "Gamerscore leaderboard",
                                    "Friends & community updates", "Looking for Group", "Recently played with", "Find someone"]
    property int pplRow: 0
    readonly property real pplFriendsH: vpx(140 * 2 / 3)
    readonly property real pplTwoH: vpx(110 * 2 / 3)
    function pplRowH(r) { return r === 0 ? pplFriendsH : r <= 2 ? pplTwoH : profRowH; }
    function pplRowTop(r) {
        var y = 0;
        for (var i = 0; i < r; i++) y += pplRowH(i);
        return y + (r >= 3 ? profSepH : 0);
    }
    // Friend requests' and the leaderboard's names: RetroAchievements has
    // points, not Gamerscore.
    readonly property string pplBoardName: pplSvc === "ra" ? "Points leaderboard" : "Gamerscore leaderboard"
    function pplRowSoon(r) { return r >= 2; }
    // Pop-outs: "" | "friends" | "requests"; a friend's card over Friends.
    property string pplPop: ""
    property real pplT: 0
    property real pplDim: 0
    property int pplFi: 0                 // the focused friend (pplFriends' order)
    property bool pplCardOpen: false
    property real pplCardT: 0
    property int pplCardRow: 0
    property int pplReqPill: 0            // Received 0, Sent 1
    property int pplReqRow: 0             // 0 the pills, 1 View suggested friends, 2 Recently played with
    // (Build 372) The focused friend and the card's friend are kept by
    // who they are, not by place: the list re-sorts (online, playing,
    // name) whenever Xbox or Steam data comes in, maybe while the pop-out
    // or a card is open. After a refresh, focus finds its friend again; a
    // friend no longer there: the card closes, focus stays in the list.
    property string pplFocusId: ""
    property string pplCardId: ""
    function pplIndexOf(id) {
        if (id === "") return -1;
        for (var i = 0; i < pplFriends.length; i++) if (pplFriends[i].id === id) return i;
        return -1;
    }
    onPplFiChanged: { var f = pplFriends[pplFi]; if (f) pplFocusId = f.id; }
    onPplFriendsChanged: {
        if (pplPop !== "friends") return;
        if (pplCardOpen && pplIndexOf(pplCardId) < 0) { pplCardOpen = false; pplCardT = 0; pplCardId = ""; }
        var i = pplIndexOf(pplFocusId);
        if (i < 0) i = Math.max(0, Math.min(pplFi, pplFriends.length - 1));
        if (i !== pplFi) pplFi = i;
        var f = pplFriends[pplFi]; pplFocusId = f ? f.id : "";
        pplListMoved();
    }
    signal pplListMoved()
    readonly property var pplCardFriend: pplCardOpen ? (pplFriends[pplIndexOf(pplCardId)] || null) : null
    // The card's rows (all Coming soon: the theme can't invite, message,
    // favourite, mute, report or remove; it has no page for another
    // person's profile; mutual friends aren't known, so their row is left
    // out). sep: a divider above it; more: the console's expander (v).
    readonly property var pplCardRows: [
        { t: "Invite", more: true }, { t: "Message" },
        { t: pplCardFriend && pplCardFriend.fav ? "Unfavorite" : "Favorite", sep: true }, { t: "Go to full profile" },
        { t: "Mute", sep: true }, { t: "Report or block", more: true }, { t: "Remove friend" }, { t: "Can they see my real name?" }
    ]
    function openPpl(k) {
        pplPop = k;
        pplFi = 0; pplReqPill = 0; pplReqRow = 0;
        pplFocusId = pplFriends.length > 0 ? pplFriends[0].id : ""; pplCardId = "";
        pplCardOpen = false; pplCardT = 0;
        pplOutAnim.stop();
        pplT = 1;                         // the console's: at once
        pplInAnim.restart();
    }
    function closePpl() {
        pplPop = ""; pplCardOpen = false; pplCardT = 0;
        pplInAnim.stop();
        pplT = 0;
        pplOutAnim.restart();
    }
    function pplReset() { pplInAnim.stop(); pplOutAnim.stop(); pplPop = ""; pplT = 0; pplDim = 0; pplCardOpen = false; pplCardT = 0; }
    NumberAnimation { id: pplInAnim; target: root; property: "pplDim"; to: 1; duration: 150 }
    NumberAnimation { id: pplOutAnim; target: root; property: "pplDim"; to: 0; duration: 150 }
    // B: the innermost level; true when taken.
    function pplBack() {
        if (pplCardOpen) { pplCardOpen = false; pplCardT = 0; return true; }
        if (pplPop !== "") { var k = pplPop; closePpl(); pplRow = k === "requests" ? 1 : 0; return true; }
        return false;
    }
    function pplAccept() {
        if (pplPop === "friends") {
            if (!pplCardOpen && pplFriends.length === 0 && pplNote !== "") { pplOpenProfile(); return; }   // (build 472) the note
            if (pplCardOpen || pplFriends.length === 0) return;      // (the card's rows: Coming soon)
            var cf = pplFriends[pplFi];
            if (!cf) return;
            playAccept(); pplCardId = cf.id; pplCardRow = 0; pplCardOpen = true; pplCardT = 1;
            return;
        }
        if (pplPop === "requests") return;                           // (its two rows: Coming soon)
        if (pplRow === 0 && pplNote !== "") { pplOpenProfile(); return; }   // (build 472) the note
        if (pplRow === 0) { playAccept(); openPpl("friends"); }
        else if (pplRow === 1) { playAccept(); openPpl("requests"); }
        // The leaderboard and the four below: Coming soon.
    }
    function pplKey(dir) {
        if (!onPeople) return false;
        var moved = false;
        if (pplPop === "friends") {
            if (pplCardOpen) {
                if (dir === "up" && pplCardRow > 0) { pplCardRow--; moved = true; }
                else if (dir === "down" && pplCardRow < pplCardRows.length - 1) { pplCardRow++; moved = true; }
            } else if (dir === "up" && pplFi > 0) { pplFi--; moved = true; }
            else if (dir === "down" && pplFi < pplFriends.length - 1) { pplFi++; moved = true; }
        } else if (pplPop === "requests") {
            if ((dir === "left" || dir === "right") && pplReqRow === 0) {
                var pill = dir === "left" ? 0 : 1;
                if (pill !== pplReqPill) { pplReqPill = pill; moved = true; }
            } else if (dir === "up" && pplReqRow > 0) { pplReqRow--; moved = true; }
            else if (dir === "down" && pplReqRow < 2) { pplReqRow++; moved = true; }
        } else {
            if (dir === "up" && pplRow > 0) { pplRow--; moved = true; }
            else if (dir === "down" && pplRow < pplRows.length - 1) { pplRow++; moved = true; }
        }
        if (moved) playNav();
        return true;
    }
    // LT (top) / RT (bottom): the tab's or the pop-out's first / last.
    function pplTrigger(top) {
        var moved = false;
        if (pplPop === "friends") {
            if (pplCardOpen) { var c = top ? 0 : pplCardRows.length - 1; if (c !== pplCardRow) { pplCardRow = c; moved = true; } }
            else { var f = top ? 0 : Math.max(0, pplFriends.length - 1); if (f !== pplFi) { pplFi = f; moved = true; } }
        } else if (pplPop === "requests") {
            var q = top ? 0 : 2; if (q !== pplReqRow) { pplReqRow = q; moved = true; }
        } else {
            var r = top ? 0 : pplRows.length - 1; if (r !== pplRow) { pplRow = r; moved = true; }
        }
        if (moved) playNav();
    }
    function pplPressed(event) {
        if (pplPop !== "") {
            event.accepted = true;
            if (api.keys.isCancel(event)) { playBack(); pplBack(); }
            else if (api.keys.isAccept(event)) pplAccept();
            else if (api.keys.isPageUp(event) || api.keys.isPageDown(event)) pplTrigger(api.keys.isPageUp(event));
            return true;                                  // LB / RB, Menu: nothing while a pop-out is up
        }
        if (api.keys.isAccept(event)) { event.accepted = true; pplAccept(); return true; }
        return false;                                     // B, LB / RB: as on the other tabs
    }

    // ── Parties & chats (build 375) ───────────────────────────────────────
    // The console's tab (E's footage, PC01-PC37): Start a party, Discord,
    // Chats, New chat, Chat requests, Report in-game voice chat, with
    // dividers between the four groups. The theme can't hold parties,
    // voice, Xbox messages or chat requests: those rows say "Coming soon"
    // while focused and A does nothing. Discord says "Experimental" (as its
    // Settings panel); the theme has no Discord sign-in (Settings › Account
    // › Discord is a webhook and public server widgets: DiscordData.qml),
    // so it's never linked: A opens the Discord pop-out with the console's
    // "Link your account to Discord" dialog over it.
    readonly property bool onParties: guideKey === "parties"
    // k: what it is; h: its height (the console's at 1080p, in vpx); sep:
    // a divider above it.
    readonly property var prtRows: [
        { k: "party",    t: "Start a party", h: vpx(141 * 2 / 3) },
        { k: "discord",  t: "Discord",       h: vpx(112 * 2 / 3), sep: true },
        { k: "chats",    t: "Chats",         h: vpx(75 * 2 / 3),  sep: true },
        { k: "newchat",  t: "New chat",      h: vpx(75 * 2 / 3) },
        { k: "requests", t: "Chat requests", h: vpx(75 * 2 / 3) },
        { k: "report",   t: "Report in-game voice chat", h: profRowH, sep: true }
    ]
    property int prtRow: 0
    function prtRowTop(r) {
        var y = 0;
        for (var i = 0; i <= r && i < prtRows.length; i++) {
            if (prtRows[i].sep) y += profSepH;
            if (i < r) y += prtRows[i].h;
        }
        return y;
    }
    // The Discord pop-out and its dialog (A on Discord).
    property bool dscOpen: false
    property real dscT: 0
    property real dscDim: 0
    property bool dscDlg: false
    property int dscPick: 0                 // 0 GO TO SETTINGS, 1 CANCEL
    ParallelAnimation {
    id: dscInAnim
        NumberAnimation { target: root; property: "dscT"; to: 1; duration: 280 }
        NumberAnimation { target: root; property: "dscDim"; to: 1; duration: 150 }
    }
    NumberAnimation { id: dscOutAnim; target: root; property: "dscDim"; to: 0; duration: 150 }
    function openDsc() {
        dscOutAnim.stop();
        dscOpen = true; dscPick = 0; dscDlg = true;
        dscInAnim.restart();
    }
    // CANCEL or B: the dialog and the pop-out together, back to the row.
    function closeDsc() {
        dscInAnim.stop();
        dscOpen = false; dscDlg = false;
        dscT = 0;
        dscOutAnim.restart();
        prtRow = 1;
    }
    function dscReset() { dscInAnim.stop(); dscOutAnim.stop(); dscOpen = false; dscDlg = false; dscT = 0; dscDim = 0; }
    // GO TO SETTINGS: Settings › Account › Discord (its page, as My account
    // opens a service's).
    function dscSettings() {
        dscReset();
        closeDrawer(false);
        settingsStartPage = "Discord";
        navSettings();
    }
    function prtKey(dir) {
        if (!onParties) return false;
        if (dscOpen) {
            if (dscDlg && (dir === "left" || dir === "right")) {
                var p = dir === "left" ? 0 : 1;
                if (p !== dscPick) { dscPick = p; playNav(); }
            }
            return true;
        }
        var moved = false;
        if (dir === "up" && prtRow > 0) { prtRow--; moved = true; }
        else if (dir === "down" && prtRow < prtRows.length - 1) { prtRow++; moved = true; }
        if (moved) playNav();
        return true;
    }
    function prtPressed(event) {
        if (dscOpen) {
            event.accepted = true;
            if (api.keys.isCancel(event)) { playBack(); closeDsc(); }
            else if (api.keys.isAccept(event) && dscDlg) {
                if (dscPick === 0) { playAccept(); dscSettings(); } else { playBack(); closeDsc(); }
            }
            return true;                                  // LB / RB, triggers: nothing under the dialog
        }
        if (api.keys.isAccept(event)) {
            event.accepted = true;
            if (prtRows[prtRow].k === "discord") { playAccept(); openDsc(); }
            return true;                                  // the rest: Coming soon
        }
        return false;
    }

    readonly property string profChoice: { var e = settingsEpoch; return String(settingsStore.get("Profile shown on Home", "RetroAchievements")); }
    // (Build 440) Settings › Account › Linked accounts › Show on profile: a
    // service turned off there isn't shown here (its name, picture, score,
    // badges, corner logo); the next one shown is, as for one not set up.
    // It keeps working everywhere else.
    readonly property bool profRaShown:    { var e = settingsEpoch; return settingsStore.get("RetroAchievements: show on profile", "Yes") !== "No"; }
    readonly property bool profSteamShown: { var e = settingsEpoch; return settingsStore.get("Steam: show on profile", "Yes") !== "No"; }
    readonly property bool profXboxShown:  { var e = settingsEpoch; return settingsStore.get("Xbox: show on profile", "Yes") !== "No"; }
    readonly property bool profRaOk: cheevosData.raUserName !== "" && profRaShown
    readonly property bool profXboxOk: xboxData.signedIn && xboxData.gamertag !== "" && profXboxShown
    readonly property bool profSteamOk: steamData.configured && steamData.persona !== "" && profSteamShown
    readonly property string profSvc: profChoice === "All" ? (profXboxOk ? "xbox" : profRaOk ? "ra" : profSteamOk ? "steam" : "ra")
        : profChoice === "Xbox" && profXboxOk ? "xbox"
        : profChoice === "Steam" && profSteamOk ? "steam" : "ra"
    readonly property string profAvatar: profSvc === "xbox" ? xboxData.gamerpic : profSvc === "steam" ? steamData.avatar : profRaShown ? cheevosData.avatarUrl : ""
    readonly property string profTag: profSvc === "xbox" ? xboxData.gamertag : profSvc === "steam" ? steamData.persona : profRaShown ? cheevosData.raUserName : ""
    readonly property bool profScoreOn: profSvc === "xbox" ? xboxData.gamerscore >= 0
        : profSvc === "steam" ? steamData.games.length > 0 : profRaOk
    // (RA: Hardcore points alone. Steam has no points: achievements
    // unlocked, behind a trophy, as Home.)
    readonly property string profScore: cheevosData.raFmt(profSvc === "xbox" ? Math.max(0, xboxData.gamerscore)
        : profSvc === "steam" ? steamData.totalUnlocked : cheevosData.hardcorePoints)
    readonly property string profScoreIcon: "../assets/images/fluent/" + (profSvc === "xbox" ? "gamerscore" : profSvc === "steam" ? "trophy" : "points") + ".svg"
    // A profile that is wanted but not read yet (as Home's ensureProfile).
    function profEnsure() {
        if (cheevosData.raUserName !== "" && cheevosData.avatarUrl === "")
            cheevosData.loadUserProfile();
        if ((profChoice === "Steam" || profChoice === "All") && steamData.configured && steamData.persona === "")
            steamData.loadOverview();
    }
    onProfChoiceChanged: if (open) profEnsure()
    onOpenChanged: { if (open) profEnsure(); else closeCust(); }
    // The services you're signed in to, for the card's corner (their
    // official logos, assets/images/sources).
    readonly property var profServices: {
        var l = [];
        if (steamData.configured && profSteamShown) l.push("steam");
        if (cheevosData.raUserName !== "" && profRaShown) l.push("ra");
        if (xboxData.signedIn && profXboxShown) l.push("xbox");
        return l;
    }
    // The badges: the emblems the Achievements page's header shows for this
    // profile (RetroAchievements/XboxEmblems.qml), only those it has earned:
    // the milestone medal for the highest milestone reached (Gamerscore on
    // Xbox, Hardcore points on RetroAchievements; none below the first, 1,000)
    // and Mythic Achievements once there is one. Nothing else is made up.
    readonly property bool profXbox: profSvc === "xbox"
    readonly property var profBadges: {
        var l = [], e = xboxEmblems.rev;
        // (Steam's profile: none. It has no points or mastery of its own here.)
        if (profSvc === "steam") return l;
        if (profSvc === "ra" && !profRaOk) return l;              // (build 440) RA not shown
        var v = profXbox ? Math.max(0, xboxData.gamerscore) : Math.max(0, cheevosData.hardcorePoints);
        if (profScoreOn && v >= xboxEmblems.tiers[0]) {
            var t = xboxEmblems.tierFor(v);
            if (profXbox) l.push({ art: xboxEmblems.medal(v), hue: xboxEmblems.medalHue(v), name: "Gamerscore",
                                      text: "Reached " + cheevosData.raFmt(t) + " gamerscore." });
            else l.push({ art: xboxEmblems.ownMedal("ra") || Emb.dataUrl(Emb.medallion(theme.accent, "m")), hue: xboxEmblems.ownHue("ra"),
                          file: xboxEmblems.ownMedal("ra") !== "", name: "RetroAchievements points",
                          text: "Reached " + cheevosData.raFmt(t) + " Hardcore points." });
        }
        var m = profXbox ? xboxData.completedGames : cheevosData.mythicCount;
        if (m > 0) {
            var f = xboxEmblems.mythic(true);
            l.push({ art: f !== "" ? f : Emb.dataUrl(Emb.mythic(theme.accent, "y")), hue: xboxEmblems.mythicHue, file: f !== "",
                     name: "Mythic Achievements", text: (profXbox ? "Completed " : "Mastered ") + cheevosData.raFmt(m) + (m === 1 ? " game." : " games.") });
        }
        for (var i = 0; i < l.length; i++) if (l[i].file === undefined) l[i].file = l[i].art !== "";
        return l.slice(0, 3);
    }
    readonly property bool profHasBadges: profBadges.length > 0

    property int profRow: 0              // the tab: 0 account … 4 Customize the guide, 5 Magnifier, 6 Power (build 461)
    // "" | "card" (the account card) | "who" (Who are you?)
    property string profPop: ""
    property real profT: 0
    property real profDim: 0
    property int cardRow: 0              // the card: -1 badges, 0 My full profile … 5 Appear online
    property int whoRow: 0               // 0 you, 1 Add guest, 2 Add new
    property bool showOpen: false        // Badge showcase, over the card
    property real showT: 0
    property real showDim: 0
    property real showShift: 0
    property int showRow: 0
    property string showHint: ""         // "x" / "view": its Coming soon tooltip
    property bool detailOpen: false      // a badge's detail
    property real detailO: 0
    property int detailRow: 1            // 0 Hide from profile, 1 Close

    readonly property var profRows: [
        { label: "" }, { label: "Add or switch" }, { label: "Sign out", soon: true },
        { label: "Settings", icon: "../assets/images/fluent/settings.svg" },
        { label: "Customize the guide", icon: "../assets/images/fluent/guide_customize.svg" },
        // (Build 433) The Magnifier (theme.qml openMagnifier): A closes the
        // Guide and turns it on. (Build 461) Under the second divider, in
        // XBOX Support's place (that row is gone).
        { label: "Magnifier", icon: "../assets/images/fluent/search.svg" },
        // Power, last. (Build 460) On both frontends: with the power menu
        // API (Pegasus X 2300+, or stock Pegasus with upstream PR #1198,
        // api.device.openPowerMenu) A opens Android's power menu; without
        // it, Coming soon and A does nothing. (Build 397 had hidden it on
        // stock Pegasus.)
        { label: "Power", icon: "../assets/images/fluent/power.svg", soon: !pgxPower }
    ]
    readonly property var cardRows: [
        { label: "My full profile" }, { label: "My account" }, { label: "My subscriptions", soon: true },
        { label: "Cloud playtime", soon: true }, { label: "My Rewards", soon: true }, { label: "Appear online", soon: true, chevron: true }
    ]
    // Sizes: the console's at 1080p, in the theme's 720p vpx.
    readonly property real profAccH: vpx(143 * 2 / 3)
    readonly property real profRowH: vpx(77 * 2 / 3)
    readonly property real profSepH: vpx(26 * 2 / 3)
    readonly property real profInset: vpx(20)
    // A tab row's top and height, in the panel.
    function profRowTop(r) {
        if (r === 0) return 0;
        return profAccH + (r - 1) * profRowH + (r >= 3 ? profSepH : 0) + (r >= 5 ? profSepH : 0);   // dividers over Settings and Magnifier (build 461)
    }
    function profRowHeight(r) { return r === 0 ? profAccH : profRowH; }
    // The card: rows 73 px apart, the first centred 573 px down its panel.
    readonly property real cardPitch: vpx(73 * 2 / 3)
    readonly property real cardRowsTop: vpx(536 * 2 / 3)

    function profReset() {
        profInAnim.stop(); profOutAnim.stop(); showInAnim.stop(); showOutAnim.stop(); detailInAnim.stop();
        profPop = ""; profT = 0; profDim = 0;
        showOpen = false; showT = 0; showDim = 0; showShift = 0; showHint = "";
        detailOpen = false; detailO = 0;
    }
    function openProf(k) {
        profPop = k;
        cardRow = 0; whoRow = 0;
        profOutAnim.stop(); profInAnim.stop();
        profT = 0;
        profInAnim.start();
    }
    // B: the panel goes at once, the Guide brightens (349's close).
    function closeProf() {
        profPop = "";
        profInAnim.stop();
        profT = 0;
        profOutAnim.restart();
    }
    function openShow() {
        showOpen = true; showRow = 0; showHint = "";
        showOutAnim.stop(); showInAnim.stop();
        showT = 0;
        showInAnim.start();
    }
    function closeShow() {
        showOpen = false; showHint = "";
        showInAnim.stop();
        showT = 0;
        showOutAnim.restart();
    }
    function openDetail() { detailOpen = true; detailRow = 1; detailO = 0; detailInAnim.restart(); }
    function closeDetail() { detailInAnim.stop(); detailOpen = false; detailO = 0; }
    // From the tab, the stack's innermost first: true when B was taken.
    function profBack() {
        if (detailOpen) { closeDetail(); return true; }
        if (showOpen) { closeShow(); cardRow = -1; return true; }
        if (profPop !== "") { var k = profPop; closeProf(); profRow = k === "who" ? 1 : 0; return true; }
        return false;
    }
    ParallelAnimation {
    id: profInAnim
        NumberAnimation { target: root; property: "profT"; to: 1; duration: 280 }
        NumberAnimation { target: root; property: "profDim"; to: 1; duration: 150 }
    }
    NumberAnimation { id: profOutAnim; target: root; property: "profDim"; to: 0; duration: 150 }
    // The showcase over the card: Move groups' (349): the card parks left
    // and dims.
    ParallelAnimation {
    id: showInAnim
        NumberAnimation { target: root; property: "showT"; to: 1; duration: 300 }
        NumberAnimation { target: root; property: "showShift"; to: 1; duration: 280; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "showDim"; to: 1; duration: 150 }
    }
    ParallelAnimation {
    id: showOutAnim
        NumberAnimation { target: root; property: "showShift"; to: 0; duration: 230; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "showDim"; to: 0; duration: 150 }
    }
    // A badge's detail fades in (the console's, 0.15 s).
    NumberAnimation { id: detailInAnim; target: root; property: "detailO"; from: 0; to: 1; duration: 150 }

    function profAccept() {
        var r = profRow;
        if (r === 0) { playAccept(); openProf("card"); return; }
        if (r === 1) { playAccept(); openProf("who"); return; }
        if (r === 3) { closeDrawer(false); navSettings(); return; }
        if (r === 4) { playAccept(); openCust(); return; }
        // (Build 433) Magnifier: the Guide closes, then zoom comes on over
        // whatever had focus (centred on it).
        if (r === 5) { playAccept(); closeDrawer(false); Qt.callLater(openMagnifier); return; }
        // Power (build 374; build 460: stock Pegasus too): with the power
        // menu API (theme.qml pgxPower) it opens Android's power menu (Power
        // off / Restart), or, with its accessibility service off, Android's
        // Accessibility settings. The Guide stays as it is behind it. The
        // API is only ever called when it exists.
        if (r === 6 && pgxPower) { playAccept(); api.device.openPowerMenu(); return; }   // (build 461: row 6)
        // Sign out, Power (a frontend without the API): Coming soon.
    }

    // ── Customize the guide (build 365) ───────────────────────────────────
    // The console's (C01-C12): a full-width band over everything, the Guide
    // dimmed behind it. One tile per Guide tab, in the Guide's order; A
    // picks one up, Left / Right slide it, A confirms (saved), B puts it
    // back. Highlight my color in the Guide: the accent fade (saved at once,
    // live). Close; Reset to default (the console's order, saved). Open and
    // close are cuts. The Guide's strip takes the new order when it closes.
    // Built only while open (a Loader).
    // Highlight my color in the Guide (api.memory "guideHighlightColor",
    // on unless switched off): the accent fade on the Guide (the panel's
    // foot) and on this screen's band. Nothing else in Settings sets it.
    property bool guideHighlight: !(api.memory.has("guideHighlightColor") && api.memory.get("guideHighlightColor") === false)
    property bool custOpen: false
    property var custOrder: []           // the tiles' keys, slot by slot
    property var custPickOrder: []       // the order when a tile was picked up (B puts it back)
    property int custZone: 0             // 0 the tiles, 1 the check box, 2 the buttons
    property int custSlot: 0             // the focused tile's slot
    property int custBtn: 0              // 0 Close, 1 Reset to default
    property bool custPicked: false
    property int custFrom: 0
    property bool custNoAnim: false      // Reset: the tiles jump, no slide
    function openCust() {
        custOrder = guideOrder.slice();
        custZone = 0; custSlot = 0; custBtn = 0;
        custPicked = false;
        custOpen = true;
    }
    // Close (A on Close, B): a cut, back to the Customize the guide row;
    // the Guide's strip and LB / RB take the order.
    function closeCust() {
        if (!custOpen) return;
        custPicked = false;
        custOpen = false;
        guideOrder = guideOrderFix(custOrder.join(","));
        // Opened from Settings: the hidden Guide goes with it (the back
        // sound is custBack's / Close's own, so no dismissal sound here).
        if (custOnly && open) closeDrawer(false);
    }
    function custSave() { api.memory.set("guideTabOrder", custOrder.join(",")); }
    function custSwap(dir) {
        var to = custSlot + dir;
        if (to < 0 || to >= custOrder.length) return false;
        var o = custOrder.slice(), k = o[custSlot];
        o[custSlot] = o[to]; o[to] = k;
        custOrder = o; custSlot = to;
        return true;
    }
    function custKey(dir) {
        var moved = false;
        if (custZone === 0) {
            if (dir === "left" || dir === "right") {
                var d = dir === "left" ? -1 : 1;
                if (custPicked) moved = custSwap(d);
                else if (custSlot + d >= 0 && custSlot + d < custOrder.length) { custSlot += d; moved = true; }
            } else if (dir === "down" && !custPicked) { custZone = 1; moved = true; }
        } else if (custZone === 1) {
            if (dir === "up") { custZone = 0; moved = true; }
            else if (dir === "down") { custZone = 2; custBtn = 0; moved = true; }
        } else {
            if (dir === "up") { custZone = 1; moved = true; }
            else if (dir === "left" && custBtn > 0) { custBtn = 0; moved = true; }
            else if (dir === "right" && custBtn < 1) { custBtn = 1; moved = true; }
        }
        if (moved) playNav();
    }
    function custToggleHighlight() {
        guideHighlight = !guideHighlight;
        api.memory.set("guideHighlightColor", guideHighlight);
    }
    function custAccept() {
        if (custZone === 0) {
            playToggle();
            if (!custPicked) { custPicked = true; custFrom = custSlot; custPickOrder = custOrder.slice(); }
            else { custPicked = false; custSave(); }
        } else if (custZone === 1) {
            playToggle(); custToggleHighlight();
        } else if (custBtn === 0) {
            playBack(); closeCust();
        } else {
            playAccept();
            custNoAnim = true;
            custOrder = guideTabsBuiltin.map(function(t) { return t.key; });
            custSave();
            custNoAnim = false;
        }
    }
    // B: a picked-up tile goes back where it was (provisional, see below);
    // else the screen closes.
    // (Provisional, build 367: B Cancel follows the console's on-screen hint;
    // what B does there isn't confirmed on the Xbox yet.)
    function custBack() {
        playBack();
        if (custPicked) { custPicked = false; custOrder = custPickOrder.slice(); custSlot = custFrom; return; }
        closeCust();
    }
    // Every key while it's open: it takes them all (LB / RB, Menu: nothing).
    function custPressed(event) {
        event.accepted = true;
        if (event.isAutoRepeat && !(api.keys.isAccept(event) || api.keys.isCancel(event))) return;
        if (api.keys.isAccept(event)) { if (!event.isAutoRepeat) custAccept(); }
        else if (api.keys.isCancel(event)) { if (!event.isAutoRepeat) custBack(); }
    }
    function cardAccept() {
        if (cardRow === -1) { playAccept(); openShow(); return; }
        if (cardRow === 0) { closeDrawer(false); navAchievements(); return; }
        if (cardRow === 1) {
            closeDrawer(false);
            settingsStartPage = profSvc === "xbox" ? "Xbox" : profSvc === "steam" ? "Steam" : "Sign-in & security";
            navSettings();
            return;
        }
        // My subscriptions, Cloud playtime, My Rewards, Appear online: Coming soon.
    }
    // The D-pad on Profile & system: true when it was the tab's to take.
    function profKey(dir) {
        if (!onProfile) return false;
        var moved = false;
        if (detailOpen) {
            if (dir === "up" && detailRow > 0) { detailRow--; moved = true; }
            else if (dir === "down" && detailRow < 1) { detailRow++; moved = true; }
        } else if (showOpen) {
            if (dir === "up" && showRow > 0) { showRow--; moved = true; }
            else if (dir === "down" && showRow < profBadges.length - 1) { showRow++; moved = true; }
            if (moved) showHint = "";
        } else if (profPop === "card") {
            var first = profHasBadges ? -1 : 0;
            if (dir === "up" && cardRow > first) { cardRow--; moved = true; }
            else if (dir === "down" && cardRow < cardRows.length - 1) { cardRow++; moved = true; }
        } else if (profPop === "who") {
            if (dir === "up" && whoRow > 0) { whoRow--; moved = true; }
            else if (dir === "down" && whoRow < 2) { whoRow++; moved = true; }
        } else {
            if (dir === "up" && profRow > 0) { profRow--; moved = true; }          // no wrap
            else if (dir === "down" && profRow < profRows.length - 1) { profRow++; moved = true; }
        }
        if (moved) playNav();
        return true;
    }
    // Every other key on Profile & system: true when taken.
    function profPressed(event) {
        var view = event.key === 1048586;                 // View (Select)
        if (detailOpen) {
            event.accepted = true;
            if (api.keys.isAccept(event) && detailRow === 1) { playBack(); closeDetail(); }
            else if (api.keys.isCancel(event)) { playBack(); closeDetail(); }
            return true;
        }
        if (showOpen) {
            event.accepted = true;
            if (api.keys.isAccept(event)) { showHint = ""; playAccept(); openDetail(); }
            else if (api.keys.isCancel(event)) { playBack(); closeShow(); cardRow = -1; }
            else if (api.keys.isDetails(event)) showHint = "x";     // Add to showcase: Coming soon
            else if (view) showHint = "view";                       // Hide from profile: Coming soon
            return true;
        }
        if (profPop !== "") {
            event.accepted = true;
            if (api.keys.isCancel(event)) { var k = profPop; playBack(); closeProf(); profRow = k === "who" ? 1 : 0; return true; }
            if (api.keys.isAccept(event) && profPop === "card") cardAccept();
            return true;                                  // LB / RB, Menu: nothing while a pop-out is up
        }
        if (api.keys.isAccept(event)) { event.accepted = true; profAccept(); return true; }
        return false;                                     // B, LB / RB, View: as on the other tabs
    }
    function openAct(k) {
        if (actEmpty) return;
        actData.open(actPicked);
        actPop = k;
        recentPick = 0;
        if (k === "ach") achPop.reset();
        actOutAnim.stop();
        actInAnim.stop();
        actT = 0;
        actInAnim.start();
    }
    // B: the pop-out goes at once; the Guide brightens.
    function closeAct() {
        actPop = "";
        actInAnim.stop();
        actT = 0;
        actOutAnim.restart();
    }
    // All achievements: the theme's own page for the game (RetroAchievements
    // or Steam); nothing for a game with neither.
    function actAllAchievements() {
        if (actData.source === "ra" && actData.raId > 0) { var id = actData.raId; closeDrawer(false); raGameProgressScreen(id); return true; }
        if (actData.source === "steam" && actData.steamAppId > 0) { var app = actData.steamAppId; closeDrawer(false); playAccept(); steamEntryScreen(app); return true; }
        return false;
    }
    // Y on an achievement: the RetroAchievements tips live on the game's
    // achievements page (each achievement's details): when this one has
    // some, that page.
    function actTips() {
        var a = achPop.focusedAch;
        if (!a || actData.source !== "ra" || !(a.ID > 0)) return false;
        var t = cheevosData.tipsFor(a.ID);
        if (!t || !t.items || t.items.length === 0) return false;
        var id = actData.raId; closeDrawer(false); raGameProgressScreen(id);
        return true;
    }
    function fmtPlayTime(sec) {
        var m = Math.floor((sec || 0) / 60), h = Math.floor(m / 60);
        m = m % 60;
        return h > 0 ? h + "h " + m + "m" : m + "m";
    }
    // As 349's: from the right over 0.28 s, the Guide dims over 0.15 s.
    ParallelAnimation {
    id: actInAnim
        NumberAnimation { target: root; property: "actT"; to: 1; duration: 280 }
        NumberAnimation { target: root; property: "actDim"; to: 1; duration: 150 }
    }
    NumberAnimation { id: actOutAnim; target: root; property: "actDim"; to: 0; duration: 150 }

    // ── Create a new group (build 346) / Rename (build 347) ───────────────
    // A box over the pop-out with the theme's keyboard docked in it. The
    // name starts as "Group N" (the next free number), selected, so typing
    // replaces it. Confirm makes an empty group through theme.qml
    // addOwnGroup (the library's newOwnGroup saves through it too), so it
    // is in the library's Groups as well; B makes nothing. Rename (Menu on
    // one of your groups) is the same box, starting from the group's name,
    // and saves through theme.qml renameOwnGroup. An empty name, or one a
    // group already has, is refused: the box says so.
    property bool createOpen: false
    property string createText: ""
    property bool createSel: false
    property string createFrom: ""            // the group being renamed ("" = Create)
    readonly property int createMax: 40
    readonly property string createProblem: { var e = homeEpoch, le = groupListEpoch; return createOpen ? groupNameProblem(createText, createFrom) : ""; }
    function nextGroupName() {
        for (var i = 1; i < 1000; i++) if (groupNameProblem("Group " + i, "") === "") return "Group " + i;
        return "Group";
    }
    function openCreate() {
        createFrom = "";
        createText = nextGroupName();
        createSel = true;
        createOpen = true;
    }
    function openRename(name) {
        createFrom = name;
        createText = name;
        createSel = true;
        createOpen = true;
    }
    function closeCreate() {
        createOpen = false;
        root.forceActiveFocus();
    }
    // The keyboard's edit, with the selection: a key typed over it
    // replaces it, a delete clears it.
    function createEdited(t) {
        if (createSel) {
            createSel = false;
            if (t.length <= createText.length) { createText = ""; return; }
            t = t.substring(createText.length);
        }
        if (t.length > createMax) return;
        createText = t;
    }
    function confirmCreate() {
        var name = createText.trim();
        if (groupNameProblem(name, createFrom) !== "") return false;
        var openKey = (popOpenGroup >= 0 && popGroups[popOpenGroup]) ? popGroups[popOpenGroup].key : "";
        var rowKind = createFrom !== "" ? "hdr" : "new";
        if (createFrom !== "") {
            if (!renameOwnGroup(createFrom, name)) return false;
            if (openKey === "own:" + createFrom) openKey = "own:" + name;
        } else if (!addOwnGroup(name, null)) return false;
        var focusKey = createFrom !== "" ? "own:" + name : "";
        createOpen = false;
        buildPop();
        popOpenGroup = groupIndexOf(openKey);
        popIndex = rowKind === "hdr" ? popRowOf("hdr", groupIndexOf(focusKey)) : popRowOf("new", -1);
        popEnsure();
        root.forceActiveFocus();
        return true;
    }

    // ── Delete group (build 347) ──────────────────────────────────────────
    // The theme's Remove confirmation (the library's, full width): DELETE
    // GROUP / CANCEL, the cursor on CANCEL. The group goes (theme.qml
    // deleteOwnGroup: out of the order, off Home); its games stay.
    property bool delOpen: false
    property string delName: ""
    property int delPick: 1
    function openDelete(name) { delName = name; delPick = 1; delOpen = true; }
    function closeDelete() { delOpen = false; delName = ""; }
    function confirmDelete() {
        var key = "own:" + delName;
        var openKey = (popOpenGroup >= 0 && popGroups[popOpenGroup]) ? popGroups[popOpenGroup].key : "";
        var at = groupIndexOf(key);
        deleteOwnGroup(delName);
        closeDelete();
        buildPop();
        popOpenGroup = groupIndexOf(openKey);
        popIndex = popRowOf("hdr", Math.min(Math.max(0, at), popGroups.length - 1));
        if (popGroups.length === 0) popIndex = popRowOf("new", -1);
        popEnsure();
    }

    // ── Move groups (build 346) ───────────────────────────────────────────
    // A third panel: the groups by name. A picks one up, Up / Down move it,
    // A drops it there, B puts it back. B with nothing picked up: back to
    // the pop-out. Build 347: the order is theme.qml's group order
    // (saveGroupOrder, "GroupOrder"), the library's Groups page's too.
    property bool moveOpen: false
    property real moveT: 0
    property real moveDim: 0
    property var moveList: []
    property int moveIndex: 0
    property bool movePicked: false
    property int moveFrom: 0
    function openMove() {
        moveList = groupListKeys();
        moveIndex = 0;
        movePicked = false;
        moveOpen = true;
        moveOutAnim.stop();
        moveInAnim.stop();
        moveT = 0;
        moveInAnim.start();
    }
    function moveStep(step) {
        var ni = moveIndex + step;
        if (ni < 0 || ni >= moveList.length) return false;
        if (movePicked) {
            var l = moveList.slice(), it = l[moveIndex];
            l.splice(moveIndex, 1);
            l.splice(ni, 0, it);
            moveList = l;
        }
        moveIndex = ni;
        return true;
    }
    function moveAccept() {
        if (moveList.length === 0) return false;
        if (!movePicked) { movePicked = true; moveFrom = moveIndex; return true; }
        movePicked = false;
        var l = moveList.slice();
        saveGroupOrder(l);
        return true;
    }
    function moveBack() {
        if (movePicked) {
            var l = moveList.slice(), it = l[moveIndex];
            l.splice(moveIndex, 1);
            l.splice(moveFrom, 0, it);
            moveList = l;
            moveIndex = moveFrom;
            movePicked = false;
            return;
        }
        moveOpen = false;
        moveInAnim.stop();
        moveT = 0;                   // gone at once (build 349)
        moveOutAnim.restart();
        buildPop();                                       // the new order, the first group open
        popOpenGroup = popGroups.length > 0 ? 0 : -1;
        popIndex = popRowOf("move", -1);
        popEnsure();
    }
    // Build 349 (sheets B and C): Move groups comes in from the right
    // (about vpx(64)), sliding left over 0.3 s, fading in over the first
    // 0.07 s; at the same moment My games & apps slides vpx(24) left
    // (moveShift, 0.28 s ease-out) and parks there, dimming over 0.15 s. B:
    // Move groups goes at once; My games & apps slides back right (0.23 s)
    // and brightens (0.15 s). Move groups' own spot doesn't move.
    property real moveShift: 0
    ParallelAnimation {
    id: moveInAnim
        NumberAnimation { target: root; property: "moveT"; to: 1; duration: 300 }
        NumberAnimation { target: root; property: "moveShift"; to: 1; duration: 280; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "moveDim"; to: 1; duration: 150 }
    }
    ParallelAnimation {
    id: moveOutAnim
        NumberAnimation { target: root; property: "moveShift"; to: 0; duration: 230; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "moveDim"; to: 0; duration: 150 }
    }

    // ── Animation ─────────────────────────────────────────────────────────
    // One driver for both the panel offset and the scrim, so they can't drift
    // out of step.
    property real slide: open ? 1 : 0
    Behavior on slide {
        enabled: !root.custOnly          // build 467: in place from Settings
        // HQ: a longer, softer settle.
        NumberAnimation { duration: hqDrawerSlideMs
                          easing.type: hqMode ? Easing.OutQuint : Easing.OutCubic }
    }

    // Dimming scrim. A real blur behind the panel is the expensive part of the
    // Xbox look and buys little at this size, so this is a flat fill.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.55 * root.slide
        visible: !root.custOnly
        // hoverEnabled + onWheel: nothing behind the open drawer lights up
        // or scrolls under the pointer.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: wheel.accepted = true
            onClicked: root.closeDrawer()
        }
    }

    // The console's Guide status: RA points · headset · battery, with the
    // big clock under them, top-right over the scrim. The page's own cluster
    // fades out while the drawer is open (StatusCluster.hideWhileDrawer), so
    // the two cross-fade.
    StatusCluster {
        anchors.fill: parent
        z: 1
        guide: true
        page: "Guide menu"
        topInset: vpx(66) - smallPx * 1.25 / 2
        rightInset: vpx(80)
        opacity: root.slide
        visible: root.slide > 0.001 && !root.custOnly
    }

    // ── Panel ─────────────────────────────────────────────────────────────
    Rectangle {
    id: panel
        visible: !root.custOnly           // build 467: undrawn under Customize from Settings

        width: root.panelWidth
        // Inset from the screen edges so the panel floats as a card rather
        // than butting against them.
        x: -(root.panelWidth + root.panelMarginLeft) * (1 - root.slide) + root.panelMarginLeft
        y: root.panelMargin
        height: parent.height - (root.panelMargin * 2)
        radius: root.panelRadius
        color: root.colPanel

        // The accent fade (build 352, the console's Home tab, F01): plain
        // panel down to 48% of its height, the accent rising to full strength
        // (58% dark, 40% light) by 90%, flat to the foot. Every tab but Game
        // activity (its art band). One plain gradient, under everything.
        Rectangle {
        id: accentFade
            anchors.fill: parent
            radius: root.panelRadius
            // (Build 365: and only with Highlight my color in the Guide on.)
            visible: !root.onActivity && root.guideHighlight
            readonly property real peak: menuPal.light ? 0.40 : 0.58
            // (A color property: theme.accent can be a string.)
            readonly property color acc: theme.accent
            gradient: Gradient {
                GradientStop { position: 0.0;  color: "transparent" }
                GradientStop { position: 0.48; color: Qt.rgba(accentFade.acc.r, accentFade.acc.g, accentFade.acc.b, 0) }
                GradientStop { position: 0.90; color: Qt.rgba(accentFade.acc.r, accentFade.acc.g, accentFade.acc.b, accentFade.peak) }
                GradientStop { position: 1.0;  color: Qt.rgba(accentFade.acc.r, accentFade.acc.g, accentFade.acc.b, accentFade.peak) }
            }
        }

        // No border: the reference has none. An outline here read as a card
        // sitting on the screen rather than part of the shell.

        // Darker bar behind the top nav.
        Item {
        id: tabBar

            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: guideStrip.y + guideStrip.height + vpx(10)

            // Two rectangles because a single one with a radius would round all
            // four corners — the lower squares off the bottom so only the
            // panel's top corners stay curved.
            Rectangle {
                anchors.fill: parent
                radius: root.panelRadius
                color: root.colTabBar
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: root.panelRadius
                color: root.colTabBar
            }

            // The accent IS the bottom edge of the bar, under the active tab —
            // in the reference there's no separate underline and no divider
            // rule; away from the active tab the dark bar just meets the body.
            Rectangle {
                anchors.bottom: parent.bottom
                x: guideStrip.x + root.guideTab * root.guideTabWidth
                     + (root.guideTabWidth - width) / 2
                width: root.guideTabWidth * 0.62
                height: vpx(5)
                radius: height / 2
                color: theme.accent
                // HQ: quicker slide. The rows already swap in the first frame of
                // a switch; a 150ms underline glide after that read as the switch
                // still "finishing". 80ms keeps it visible without the lag feel.
                Behavior on x { NumberAnimation { duration: hqMode ? 80 : 150; easing.type: Easing.OutCubic } }
            }
        }

        // ── Guide tabs ────────────────────────────────────────────────────
        // LB / RB or a tap. The active one is lit, with the accent under it
        // (the bar's bottom edge, above); the others sit at half strength.
        Row {
        id: guideStrip

            anchors {
                top: parent.top; topMargin: vpx(14)
                left: parent.left; leftMargin: root.tabStripInset
                right: parent.right; rightMargin: root.tabStripInset
            }
            height: vpx(46)
            spacing: 0

            Repeater {
                model: root.guideTabs
                delegate: Item {
                    width: root.guideTabWidth; height: guideStrip.height
                    readonly property bool active: root.guideTab === index
                    // Profile & system (build 358): your gamerpic in a small
                    // circle with a thin ring, as the console's (P04); the
                    // person glyph while there is none.
                    readonly property bool pic: modelData.key === "profile" && root.profAvatar !== ""
                    Item {
                        visible: parent.pic
                        anchors.centerIn: parent
                        width: Math.round(vpx(30) * (modelData.scale !== undefined ? modelData.scale : 1)); height: width
                        opacity: parent.active ? 1.0 : 0.5
                        Image {
                        id: tabPic
                            anchors.fill: parent
                            source: parent.visible ? root.profAvatar : ""
                            sourceSize { width: Math.round(width * 2); height: Math.round(height * 2) }
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true
                            layer.enabled: true
                            layer.smooth: true
                            layer.effect: OpacityMask { maskSource: Rectangle { width: tabPic.width; height: tabPic.height; radius: width / 2 } }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            border.width: Math.max(1, Math.round(vpx(1)))
                            border.color: root.ink
                            opacity: 0.6
                        }
                    }
                    Image {
                        visible: !parent.pic
                        anchors.centerIn: parent
                        width: vpx(30) * (modelData.scale !== undefined ? modelData.scale : 1)
                        height: width
                        source: modelData.icon
                        sourceSize { width: Math.round(width * 2); height: Math.round(width * 2) }
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        // White glyphs: the menu's ink on either background.
                        layer.enabled: true
                        layer.effect: ColorOverlay { color: root.ink }
                        opacity: parent.active ? 1.0 : 0.5
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (!root.quickOpen && root.switchGuide(index)) playNav()
                    }
                }
            }
        }

        // The tab's name, under the bar.
        Text {
        id: guideHeading

            anchors {
                top: tabBar.bottom; topMargin: vpx(12)
                left: parent.left; leftMargin: vpx(22)
                right: parent.right; rightMargin: vpx(22)
            }
            text: root.guideTabs[root.guideTab].label
            color: root.ink
            font.family: titleFont.name
            font.pixelSize: fpx(20)
            font.bold: true
            elide: Text.ElideRight
        }

        // (Build 261: the category strip that sat here, All / Favorites /
        // Games ..., is gone from the Guide. Home lists every app. The
        // classic App drawer that kept it was removed in build 429.)

        // ── Home / My games & apps ────────────────────────────────────────
        Column {
        id: navSection

            anchors {
                top: guideHeading.bottom; topMargin: vpx(8)
                left: parent.left; right: parent.right
            }
            spacing: vpx(2)
            visible: root.onHome

            Repeater {
                model: root.navItems
                delegate: Item {
                    width: navSection.width
                    height: root.navRowHeight
                    readonly property bool current: root.zone === root.zoneNav
                                                    && root.navIndex === index

                    Rectangle {
                        anchors {
                            fill: parent
                            leftMargin: vpx(12); rightMargin: vpx(12)
                            topMargin: vpx(2); bottomMargin: vpx(2)
                        }
                        radius: vpx(6)
                        color: parent.current ? root.colRowSel : "transparent"
                        border.width: parent.current ? vpx(2) : 0
                        border.color: theme.accent
                        AccentHalo { active: parent.parent.current; targetRadius: parent.radius }   // Tile Halo
                    }

                    Row {
                        anchors {
                            left: parent.left; leftMargin: root.rowInset
                            right: parent.right; rightMargin: vpx(18)
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: root.iconGap

                        // Same width as an app tile: the glyph is centred in
                        // that column so both the icons and the labels below
                        // line up, rather than each row carrying its own inset.
                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.iconSize; height: root.iconSize
                            Image {
                                anchors.centerIn: parent
                                // Per-item scale: these are separate assets with
                                // different amounts of built-in padding.
                                width: root.navIconSize * (modelData.scale !== undefined ? modelData.scale : 1)
                                height: width
                                source: modelData.icon
                                sourceSize { width: Math.round(width * 2); height: Math.round(width * 2) }
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                // White glyphs: dark on the Light background.
                                layer.enabled: root.lightMenu
                                layer.effect: ColorOverlay { color: root.ink }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - root.iconSize - root.iconGap
                            text: modelData.label
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: settings.MouseHover == "Yes"
                        function hoverPick() {
                            if (!pointerMoved() || root.quickOpen) return;
                            if (root.zone === root.zoneNav && root.navIndex === index) return;
                            root.zone = root.zoneNav; root.navIndex = index; playNav();
                        }
                        onEntered: hoverPick()
                        onPositionChanged: hoverPick()   // entered can arrive before the pointer tracker (theme.qml pointerMoved)
                        onClicked: {
                            root.zone = root.zoneNav;
                            root.navIndex = index;
                            root.triggerNav(index);
                        }
                    }
                }
            }
        }

        Rectangle {
        id: headerRule

            anchors { top: navSection.bottom; topMargin: vpx(10); left: parent.left; right: parent.right }
            height: vpx(1)
            color: root.colDivider
            visible: root.onHome
        }

                // HQ: pre-decode every app icon once, on first open, into Qt's image
        // cache. Tab switches swap the model and rebuild the delegates, and
        // even a cached pixmap loaded asynchronously arrives a frame late —
        // that frame is the pop. With the cache warm, the real icons below
        // load synchronously and are simply there. Same source and sourceSize
        // as the real icons, or they would not share a cache entry.
        Repeater {
            // At load, not on open: warming on open could be outrun by a quick
            // tab switch, and a cache miss decodes from disk on the UI thread —
            // a dozen of those at once is a visible hitch on a big section.
            // Both modes, at the theme-wide icon request (appIconPx), so the
            // keys match the rows, the library's tiles and AppColors. Usually
            // a no-op by now: theme.qml warms the same entries after Home
            // shows. Cheap enough for any device.
            model: root.appIndex.length
            delegate: Image {
                visible: false
                source: root.appIndex[index].art
                // MUST match the row icon: Qt keys its pixmap cache on the
                // url, the sourceSize and the fill mode, and a warmer on a
                // different key is warm and useless. Both are the theme-wide
                // icon request (theme.qml appIconPx, Fit).
                sourceSize { width: appIconPx; height: appIconPx }
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
            }
        }

ListView {
        id: list

            anchors {
                top: headerRule.bottom; topMargin: vpx(8)
                left: parent.left; right: parent.right
                bottom: actionBar.top; bottomMargin: vpx(8)
            }
            visible: root.appCount > 0 && root.onHome
            clip: true
            // Kept resident while closed. Emptying the model on close saved a
            // dozen tiny decoded icons, but meant every open rebuilt all the
            // delegates and re-decoded every icon — they visibly popped in one
            // by one. A dozen 64px images is negligible; the reopen cost isn't.
            model: root.recents          // (build 346: was the app list)
            currentIndex: 0
            // Keeps the focused row off the very edge when scrolling.
            preferredHighlightBegin: height * 0.25
            preferredHighlightEnd: height * 0.75
            highlightRangeMode: ListView.ApplyRange
            highlightMoveDuration: 160
            // Touch flicks settle on a row boundary too, keeping four whole rows.
            snapMode: ListView.SnapToItem
            cacheBuffer: vpx(400)

            delegate: Item {
                width: ListView.view.width
                height: root.recentRowH

                // Requires the cursor to actually be in the list — otherwise
                // the top row stayed lit while focus was up on the nav.
                readonly property bool current: ListView.isCurrentItem
                                                && root.zone === root.zoneApps

                // (Build 347: the outline hugs the bigger tile, recentPad
                // round it; see recentTile.)
                Rectangle {
                    readonly property real vgap: Math.max(vpx(2), (root.recentRowH - root.recentTile) / 2 - root.recentPad)
                    anchors {
                        fill: parent
                        leftMargin: root.recentOutlineX; rightMargin: root.recentOutlineX
                        topMargin: vgap; bottomMargin: vgap
                    }
                    radius: vpx(4)
                    color: parent.current ? root.colRowSel : "transparent"
                    border.color: theme.accent
                    border.width: parent.current ? vpx(2) : 0

                    // Tile Halo (Global/AccentHalo.qml): follows this row's
                    // rounded outline at an even thickness.
                    AccentHalo { active: parent.parent.current; targetRadius: parent.radius }

                    Row {
                        anchors {
                            left: parent.left; leftMargin: root.recentPad
                            right: parent.right; rightMargin: vpx(10)
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: root.iconGap

                        // The square tile (build 346): a game is the theme's
                        // square tile (Global/DynamicGridItem.qml) on its box
                        // art, with the system badge where Home's tiles have
                        // one (Settings > Home > System badges); an app its
                        // icon on its plate (Global/AppArt.qml).
                        Loader {
                            readonly property var entry: modelData
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.recentTile; height: root.recentTile
                            sourceComponent: modelData.app ? recentAppTile : recentGameTile
                        }

                        Text {
                            width: parent.width - root.recentTile - vpx(12) - vpx(16)
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.title
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(16)
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.WordWrap
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: settings.MouseHover == "Yes"
                        function hoverPick() {
                            if (!pointerMoved() || root.quickOpen || root.popOpen) return;
                            if (root.zone === root.zoneApps && list.currentIndex === index) return;
                            root.zone = root.zoneApps; list.currentIndex = index; playNav();
                        }
                        onEntered: hoverPick()
                        onPositionChanged: hoverPick()   // entered can arrive before the pointer tracker (theme.qml pointerMoved)
                        // Right-click (More options) is caught by theme.qml's
                        // mouse-back layer, which hands it to contextAt().
                        onClicked: {
                            root.zone = root.zoneApps;
                            list.currentIndex = index;
                            root.chooseCurrent();
                        }
                    }
                }
            }
        }

        Component {
        id: recentGameTile
            DynamicGridItem {
                gameData: parent ? parent.entry.g : null
                artMode: "Boxfront"
                showLogo: false
                titleMode: "Never"
                playVideo: false
                selected: false
                // Build 356: the art fills the tile (as an app's icon does),
                // with the same corners: not shrunk to the resting tiles'
                // scale (hqRestScale, 0.95 / 0.92) nor inset in its frame.
                scale: 1
                artInset: 0
                artRadius: root.recentRadius
                // (Build 464) No system badge or strip in the Guide menu,
                // whatever Home's badge setting.
                systemName: ""
                systemBadge: ""
                systemLogo: ""
                enabled: false               // the row takes the clicks
            }
        }
        Component {
        id: recentAppTile
            AppArt {
                icon: parent ? root.artFor(parent.entry.g) : ""
                title: parent ? parent.entry.title : ""
                radius: root.recentRadius             // (build 356: iconRadius before)
            }
        }

        // The mouse wheel steps the app list a row per notch.
        WheelNav {
            anchors.fill: list
            view: list
            columns: 1
            active: root.open && !root.quickOpen && list.visible && root.onHome
            onStepped: function(quiet) { root.zone = root.zoneApps; if (!quiet) playNav(); }
        }

        // ── Action bar ────────────────────────────────────────────────────
        // Square tiles along the foot, as the guide has. Left to right:
        // show/hide hidden, Discover, achievements, settings.
        Row {
        id: actionBar

            anchors {
                left: parent.left; leftMargin: root.tabStripInset
                right: parent.right; rightMargin: root.tabStripInset
                bottom: parent.bottom; bottomMargin: vpx(14)
            }
            // Fills the panel edge to edge: the tiles divide whatever width is
            // left after the insets and gaps, and height follows so they stay
            // square. No cap — capping them was what left them clustered in the
            // middle with dead space either side.
            readonly property real tileSize:
                (width - spacing * (root.actions.length - 1)) / Math.max(1, root.actions.length)
            height: tileSize
            visible: root.onHome
            // Wider gaps shrink the tiles; this is the knob for their size now
            // that the row is width-locked.
            spacing: vpx(14)

            Repeater {
                model: root.actions
                delegate: Rectangle {
                    width: actionBar.tileSize
                    height: actionBar.tileSize
                    readonly property bool current: root.zone === root.zoneActions
                                                    && root.actionIndex === index
                    radius: vpx(6)
                    color: current ? root.colRowSel : root.colTabBar
                    border.width: current ? vpx(2) : 0
                    border.color: theme.accent

                    // Tile Halo (Global/AccentHalo.qml), matched to this
                    // tile's corner radius.
                    AccentHalo { active: parent.current; targetRadius: parent.radius }

                    Image {
                        anchors.centerIn: parent
                        width: actionBar.tileSize * 0.5
                               * (modelData.scale !== undefined ? modelData.scale : 1)
                        height: width
                        source: modelData.icon
                        sourceSize { width: Math.round(width * 2); height: Math.round(width * 2) }
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        // White glyphs: dark on the Light background.
                        layer.enabled: root.lightMenu
                        layer.effect: ColorOverlay { color: root.ink }
                        // Outline at rest; the filled twin below shows on focus
                        // (both stay loaded, so the swap never blanks a frame).
                        visible: !(parent.current && modelData.iconFill !== undefined)
                    }
                    Image {
                        anchors.centerIn: parent
                        width: actionBar.tileSize * 0.5
                               * (modelData.scale !== undefined ? modelData.scale : 1)
                        height: width
                        source: modelData.iconFill !== undefined ? modelData.iconFill : ""
                        sourceSize { width: Math.round(width * 2); height: Math.round(width * 2) }
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        // White glyphs: dark on the Light background.
                        layer.enabled: root.lightMenu
                        layer.effect: ColorOverlay { color: root.ink }
                        visible: parent.current && modelData.iconFill !== undefined
                    }

                    // Accent pip marks the toggle's on-state; the icon itself
                    // is identical either way.
                    Rectangle {
                        anchors { bottom: parent.bottom; bottomMargin: vpx(5)
                                  horizontalCenter: parent.horizontalCenter }
                        width: vpx(14); height: vpx(3)
                        radius: height / 2
                        color: theme.accent
                        visible: modelData.on === true
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: settings.MouseHover == "Yes"
                        function hoverPick() {
                            if (!pointerMoved() || root.quickOpen) return;
                            if (root.zone === root.zoneActions && root.actionIndex === index) return;
                            root.zone = root.zoneActions; root.actionIndex = index; playNav();
                        }
                        onEntered: hoverPick()
                        onPositionChanged: hoverPick()   // entered can arrive before the pointer tracker (theme.qml pointerMoved)
                        onClicked: {
                            root.zone = root.zoneActions;
                            root.actionIndex = index;
                            root.runAction(index);
                        }
                    }
                }
            }
        }
        // The focused tile's name above it (build 353, the console's
        // tooltip, B4): a dark label with a thin white outline and a pointer
        // centred on the tile. One Canvas, drawn when it moves or resizes.
        Item {
        id: actionTip
            readonly property var a: root.actions[root.actionIndex]
            visible: root.onHome && root.zone === root.zoneActions && !!a
                     && !root.notifOpen && !root.popOpen && !root.quickOpen
            readonly property real tileX: actionBar.x + root.actionIndex * (actionBar.tileSize + actionBar.spacing)
            readonly property real cx: tileX + actionBar.tileSize / 2
            readonly property real body: tipText.implicitHeight + vpx(8)
            readonly property real point: vpx(5)
            width: Math.ceil(tipText.implicitWidth + vpx(16))
            height: Math.ceil(body + point)
            x: Math.round(Math.max(vpx(4), Math.min(parent.width - width - vpx(4), cx - width / 2)))
            y: Math.round(actionBar.y - height - vpx(3))
            z: 2
            Canvas {
            id: tipShape
                anchors.fill: parent
                readonly property real px: actionTip.cx - actionTip.x
                onPxChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"), lw = Math.max(1, Math.round(vpx(1)));
                    var h = lw / 2, w = width - h, b = actionTip.body - h, r = vpx(3), p = actionTip.point, q = Math.max(r + p, Math.min(w - r - p, px));
                    c.reset();
                    c.beginPath();
                    c.moveTo(h + r, h);
                    c.lineTo(w - r, h); c.quadraticCurveTo(w, h, w, h + r);
                    c.lineTo(w, b - r); c.quadraticCurveTo(w, b, w - r, b);
                    c.lineTo(q + p, b); c.lineTo(q, b + p); c.lineTo(q - p, b);
                    c.lineTo(h + r, b); c.quadraticCurveTo(h, b, h, b - r);
                    c.lineTo(h, h + r); c.quadraticCurveTo(h, h, h + r, h);
                    c.closePath();
                    c.fillStyle = "#1E1E1E";
                    c.fill();
                    c.lineWidth = lw;
                    c.strokeStyle = "#FFFFFF";
                    c.stroke();
                }
            }
            Text {
            id: tipText
                x: vpx(8); y: vpx(4)
                text: actionTip.a ? (actionTip.a.label || "") : ""
                color: "#FFFFFF"
                font.family: subtitleFont.name
                font.pixelSize: fpx(14)
            }
        }

        // ── Game activity (build 350) ─────────────────────────────────────
        GuideActivityTab {
        id: actTab
            anchors.fill: parent
            visible: root.onActivity && !root.actEmpty
            ad: actData
            current: root.actRow
            focused: root.onActivity
            behind: root.actPop !== ""
            panelRadius: root.panelRadius
            rowsTop: guideHeading.y + guideHeading.height + vpx(8)
            onRowClicked: { if (root.actPop !== "") return; root.actRow = i; root.actAccept(); }
        }
        // No played game has achievements (build 365): a line, nothing else.
        Text {
            visible: root.actEmpty
            x: vpx(22); width: parent.width - vpx(44)
            y: guideHeading.y + guideHeading.height + vpx(16)
            text: "Play a game with achievements to see them here."
            color: menuPal.dim
            font.family: subtitleFont.name
            font.pixelSize: fpx(17)
            wrapMode: Text.WordWrap
        }

        // ── People (build 370) ────────────────────────────────────────────
        // F01: Friends, Friend requests, the leaderboard (two lines each),
        // a divider, then four one-line rows. The rows' ring, inset and type
        // are Profile & system's.
        Item {
        id: pplTab
            anchors.fill: parent
            visible: root.onPeople
            readonly property real rowsTop: guideHeading.y + guideHeading.height + vpx(8)
            // A round picture: a square image whose corners a ring in the
            // row's own colour hides (no mask, no layer).
            Component {
            id: pplRound
                Item {
                    property string src: ""
                    property color under: root.colPanel
                    Rectangle { anchors.fill: parent; radius: width / 2; color: menuPal.surface }
                    Image {
                        anchors.fill: parent
                        source: parent.src
                        sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true; smooth: true
                    }
                    Rectangle {
                        readonly property real b: Math.ceil(parent.width * 0.22)
                        anchors.centerIn: parent
                        width: parent.width + b * 2; height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: b; border.color: parent.under
                    }
                }
            }
            Rectangle {
                x: root.profInset; width: parent.width - root.profInset * 2
                y: pplTab.rowsTop + root.pplRowTop(3) - root.profSepH / 2
                height: Math.max(1, Math.round(vpx(1.4)))
                color: menuPal.divider
            }
            Repeater {
                model: root.pplRows
                delegate: Item {
                id: prow
                    y: pplTab.rowsTop + root.pplRowTop(index)
                    width: pplTab.width; height: root.pplRowH(index)
                    readonly property bool cur: root.onPeople && root.pplRow === index
                    readonly property color fill: cur ? root.colRowSel : root.colPanel
                    Rectangle {
                        anchors { fill: parent; leftMargin: vpx(9); rightMargin: vpx(9) }
                        radius: vpx(6)
                        visible: prow.cur
                        color: root.colRowSel
                        border.width: vpx(2)
                        border.color: theme.accent
                        AccentHalo { active: prow.cur; targetRadius: parent.radius }
                    }
                    // Friends & community updates: the two-people icon.
                    Image {
                    id: pIcon
                        visible: index === 3
                        x: root.profInset; anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(vpx(18)); height: width
                        source: index === 3 ? "../assets/images/fluent/people_community.svg" : ""
                        sourceSize: Qt.size(Math.round(vpx(36)), Math.round(vpx(36)))
                        smooth: true
                        layer.enabled: visible && root.lightMenu
                        layer.effect: ColorOverlay { color: root.ink }
                    }
                    // Line 1 (two-line rows: "Friends - 1 online, 1 in game").
                    Row {
                    id: l1
                        x: index === 3 ? pIcon.x + pIcon.width + vpx(10) : root.profInset
                        y: index <= 2 && l2.visible ? (index === 0 ? vpx(16) : vpx(14)) : (parent.height - height) / 2
                        Text {
                            text: index === 2 ? root.pplBoardName : modelData
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                        }
                        Text {
                            visible: index === 0 && root.pplSvc !== "" && !(root.pplLoading && root.pplFriends.length === 0)
                            text: " - " + root.pplOnline + " online, " + root.pplInGame + " in game"
                            color: menuPal.dim
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                        }
                    }
                    // Line 2: Friends' online faces and the first one's name;
                    // Friend requests' empty line; the leaderboard's none (no
                    // service gives monthly gains).
                    Item {
                    id: l2
                        visible: index <= 1
                        x: root.profInset
                        y: l1.y + l1.height + vpx(index === 0 ? 8 : 3)
                        width: parent.width - root.profInset * 2
                        height: index === 0 && faces.visible ? vpx(24) : l2t.height
                        Row {
                        id: faces
                            visible: index === 0 && root.pplOnline > 0 && root.pplNote === ""
                            spacing: -vpx(5)
                            Repeater {
                                model: index === 0 ? Math.min(3, root.pplOnline) : 0
                                delegate: Loader {
                                    width: vpx(24); height: width
                                    sourceComponent: pplRound
                                    onLoaded: { item.src = Qt.binding(function() { return (root.pplFriends[index] || {}).avatar || ""; }); item.under = Qt.binding(function() { return prow.fill; }); }
                                }
                            }
                        }
                        Text {
                        id: l2t
                            x: faces.visible ? faces.width + vpx(10) : 0
                            anchors.verticalCenter: faces.visible ? faces.verticalCenter : undefined
                            width: parent.width - x
                            text: index === 1 ? "No requests to view"
                                : root.pplNote !== "" ? root.pplNote                 // (build 472)
                                : root.pplSvc === "" ? "No friends to show"
                                : root.pplLoading && root.pplFriends.length === 0 ? ""
                                : root.pplFriends.length === 0 ? "No friends to show"
                                : root.pplOnline === 0 ? "No friends online"
                                : root.pplFriends[0].name
                            color: index === 0 && faces.visible ? root.ink : menuPal.dim
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(15)
                            elide: Text.ElideRight
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { if (root.pplRow !== index) { root.pplRow = index; playNav(); } else root.pplAccept(); }
                    }
                }
            }
        }

        // ── Parties & chats (build 375) ───────────────────────────────────
        // PC01: Start a party (its label over a plus in a thin circle), a
        // divider, Discord (its logo, "Talk and stream" under), a divider,
        // Chats / New chat / Chat requests, a divider, Report in-game voice
        // chat (a person with a flag). Ring, inset and type: Profile &
        // system's rows.
        Item {
        id: prtTab
            anchors.fill: parent
            visible: root.onParties
            readonly property real rowsTop: guideHeading.y + guideHeading.height + vpx(8)
            Repeater {
                model: root.prtRows
                delegate: Item {
                id: qrow
                    readonly property bool cur: root.onParties && root.prtRow === index
                    y: prtTab.rowsTop + root.prtRowTop(index)
                    width: prtTab.width; height: modelData.h
                    Rectangle {
                        visible: modelData.sep === true && index > 0
                        x: root.profInset; width: parent.width - root.profInset * 2
                        y: -root.profSepH / 2
                        height: Math.max(1, Math.round(vpx(1.4)))
                        color: menuPal.divider
                    }
                    Rectangle {
                        anchors { fill: parent; leftMargin: vpx(9); rightMargin: vpx(9) }
                        radius: vpx(6)
                        visible: qrow.cur
                        color: root.colRowSel
                        border.width: vpx(2)
                        border.color: theme.accent
                        AccentHalo { active: qrow.cur; targetRadius: parent.radius }
                    }
                    // Start a party: the label, then the plus in its circle.
                    Text {
                        visible: modelData.k === "party"
                        x: root.profInset; y: vpx(13)
                        text: modelData.t
                        color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                    }
                    Rectangle {
                        visible: modelData.k === "party"
                        x: root.profInset; y: parent.height - height - vpx(13)
                        width: vpx(30); height: width; radius: width / 2
                        color: "transparent"
                        border.width: Math.max(1, Math.round(vpx(1.2))); border.color: root.ink
                        Image {
                            anchors.centerIn: parent
                            width: Math.round(vpx(18)); height: width
                            source: modelData.k === "party" ? "../assets/images/fluent/add.svg" : ""
                            sourceSize: Qt.size(Math.round(vpx(36)), Math.round(vpx(36)))
                            smooth: true
                            layer.enabled: visible && root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                    }
                    // Discord: the official mark (assets/images/sources), two lines.
                    Image {
                    id: dLogo
                        visible: modelData.k === "discord"
                        x: root.profInset; anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(vpx(30)); height: width
                        source: modelData.k === "discord" ? sourceLogos.url("discord") : ""
                        sourceSize: Qt.size(Math.round(vpx(60)), Math.round(vpx(60)))
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        layer.enabled: visible && root.lightMenu
                        layer.effect: ColorOverlay { color: root.ink }
                    }
                    Column {
                        visible: modelData.k === "discord"
                        x: dLogo.x + dLogo.width + vpx(16); anchors.verticalCenter: parent.verticalCenter
                        spacing: vpx(2)
                        Text { text: "Discord"; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                        Text { text: "Talk and stream"; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(15) }
                    }
                    // Report: a person with a small flag at its foot (fluent
                    // person.svg and flag.svg, put together here).
                    Item {
                    id: rIco
                        visible: modelData.k === "report"
                        x: root.profInset; anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(vpx(19)); height: width
                        Image {
                            anchors.fill: parent
                            source: modelData.k === "report" ? "../assets/images/fluent/person.svg" : ""
                            sourceSize: Qt.size(Math.round(vpx(38)), Math.round(vpx(38)))
                            smooth: true
                            layer.enabled: rIco.visible && root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        Image {
                            x: parent.width * 0.52; y: parent.height * 0.5
                            width: Math.round(parent.width * 0.5); height: width
                            source: modelData.k === "report" ? "../assets/images/fluent/flag.svg" : ""
                            sourceSize: Qt.size(Math.round(vpx(20)), Math.round(vpx(20)))
                            smooth: true
                            layer.enabled: rIco.visible && root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                    }
                    // The text rows (and Report's label).
                    Text {
                        visible: modelData.k !== "party" && modelData.k !== "discord"
                        x: modelData.k === "report" ? rIco.x + rIco.width + vpx(10) : root.profInset
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.t
                        color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (root.prtRow !== index) { root.prtRow = index; playNav(); }
                            else if (modelData.k === "discord") { playAccept(); root.openDsc(); }
                        }
                    }
                }
            }
        }

        // ── Capture & share (build 369) ───────────────────────────────────
        // Its rows as Profile & system's (the same ring, inset and type),
        // then Recent captures and its empty line.
        Item {
        id: capTab
            anchors.fill: parent
            visible: root.onCapture
            readonly property real rowsTop: guideHeading.y + guideHeading.height + vpx(8)
            readonly property real rowH: root.profRowH
            Repeater {
                model: root.capRows
                delegate: Item {
                id: crow
                    y: capTab.rowsTop + index * capTab.rowH
                    width: capTab.width; height: capTab.rowH
                    readonly property bool cur: root.onCapture && root.capRow === index
                    Rectangle {
                        anchors { fill: parent; leftMargin: vpx(9); rightMargin: vpx(9) }
                        radius: vpx(6)
                        visible: crow.cur
                        color: root.colRowSel
                        border.width: vpx(2)
                        border.color: theme.accent
                        AccentHalo { active: crow.cur; targetRadius: parent.radius }
                    }
                    Text {
                        x: root.profInset
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData
                        color: root.ink
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(17)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (root.capRow !== index) { root.capRow = index; playNav(); }
                    }
                }
            }
            Rectangle {
            id: capDivider
                x: root.profInset; width: parent.width - root.profInset * 2
                y: capTab.rowsTop + root.capRows.length * capTab.rowH + root.profSepH / 2
                height: Math.max(1, Math.round(vpx(1.4)))
                color: menuPal.divider
            }
            Text {
            id: capRecent
                x: root.profInset
                y: capDivider.y + root.profSepH / 2 + vpx(4)
                text: "Recent captures"
                color: root.ink
                font.family: subtitleFont.name
                font.pixelSize: fpx(17)
            }
            Text {
                x: root.profInset; width: parent.width - root.profInset * 2
                y: capRecent.y + capRecent.height + vpx(8)
                text: "No captures to show yet."
                color: menuPal.dim
                font.family: subtitleFont.name
                font.pixelSize: fpx(15)
                wrapMode: Text.WordWrap
            }
        }

        // ── Profile & system (build 358) ──────────────────────────────────
        // The account row (your name, then your gamerpic and gamertag),
        // Add or switch, Sign out | Settings, Customize the guide | Magnifier,
        // Power. Sizes: the console's at 1080p (P01, P02).
        Item {
        id: profTab
            anchors.fill: parent
            visible: root.onProfile
            readonly property real rowsTop: guideHeading.y + guideHeading.height + vpx(8)
            readonly property bool behind: root.profPop !== ""
            Repeater {
                model: root.profRows
                delegate: Item {
                id: prow
                    y: profTab.rowsTop + root.profRowTop(index)
                    width: profTab.width
                    height: root.profRowHeight(index)
                    readonly property bool cur: root.onProfile && root.profRow === index
                    // The dividers over Settings and Magnifier (build 461).
                    Rectangle {
                        visible: index === 3 || index === 5
                        x: root.profInset; width: parent.width - root.profInset * 2
                        height: Math.max(1, Math.round(vpx(1.4)))
                        y: -root.profSepH / 2 - height / 2
                        color: menuPal.divider
                    }
                    // The focus ring, the Guide's (14 px in from the panel's
                    // edges at 1080p).
                    Rectangle {
                        anchors { fill: parent; leftMargin: vpx(9); rightMargin: vpx(9) }
                        radius: vpx(6)
                        visible: prow.cur
                        color: root.colRowSel
                        border.width: vpx(2)
                        border.color: theme.accent
                        opacity: profTab.behind ? 0.35 : 1
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        AccentHalo { active: prow.cur && !profTab.behind; targetRadius: parent.radius }
                    }
                    // A row: its icon (when it has one) and its name.
                    Row {
                        visible: index > 0
                        x: root.profInset
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: vpx(11)
                        Image {
                            visible: !!modelData.icon
                            anchors.verticalCenter: parent.verticalCenter
                            width: visible ? Math.round(vpx(20)) : 0; height: width
                            source: modelData.icon || ""
                            sourceSize: Qt.size(Math.round(vpx(40)), Math.round(vpx(40)))
                            smooth: true
                            layer.enabled: visible && root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                        }
                    }
                    // The account row: your name (Settings › Account › Your
                    // name; no line without one), then the gamerpic, 40 px,
                    // and the gamertag in grey.
                    Item {
                        visible: index === 0
                        anchors.fill: parent
                        Text {
                        id: profNameText
                            visible: shownName !== ""
                            x: root.profInset; y: vpx(26.7) - height / 2
                            width: parent.width - x * 2
                            text: shownName
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                            elide: Text.ElideRight
                        }
                        Row {
                            x: root.profInset
                            y: (profNameText.visible ? vpx(60) : parent.height / 2) - height / 2
                            spacing: vpx(12)
                            Item {
                                width: Math.round(vpx(40 * 2 / 3)); height: width
                                anchors.verticalCenter: parent.verticalCenter
                                Image {
                                id: profRowPic
                                    anchors.fill: parent
                                    visible: root.profAvatar !== ""
                                    source: root.onProfile ? root.profAvatar : ""
                                    sourceSize: Qt.size(Math.round(vpx(54)), Math.round(vpx(54)))
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true; smooth: true
                                    layer.enabled: visible
                                    layer.smooth: true
                                    layer.effect: OpacityMask { maskSource: Rectangle { width: profRowPic.width; height: profRowPic.height; radius: width / 2 } }
                                }
                                Rectangle {
                                    visible: root.profAvatar === ""
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: menuPal.surface
                                    Image {
                                        anchors.centerIn: parent
                                        width: Math.round(parent.width * 0.6); height: width
                                        source: "../assets/images/fluent/person.svg"
                                        sourceSize: Qt.size(Math.round(vpx(32)), Math.round(vpx(32)))
                                        layer.enabled: root.lightMenu
                                        layer.effect: ColorOverlay { color: root.ink }
                                    }
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.min(implicitWidth, profTab.width - root.profInset * 2 - vpx(40))
                                text: root.profTag !== "" ? root.profTag : "Not signed in"
                                color: menuPal.dim
                                font.family: subtitleFont.name
                                font.pixelSize: fpx(17)
                                elide: Text.ElideRight
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (root.profPop !== "") return;
                            if (root.profRow !== index) { root.profRow = index; playNav(); return; }
                            root.profAccept();
                        }
                    }
                }
            }
        }

        // The Guide dims while My games & apps is over it (build 346); a
        // click on it goes back to it.
        Rectangle {
            anchors.fill: parent
            z: 50
            radius: root.panelRadius
            color: "#000000"
            // (Build 350: a Game activity pop-out dims it to 0.6.)
            opacity: Math.max(0.5 * root.popDim, 0.4 * root.actDim, 0.5 * root.notifDim, 0.5 * root.profDim, 0.5 * root.pplDim, 0.5 * root.dscDim)   // (build 370: People's pop-outs)   // (build 353: Notifications as My games & apps; 358: Profile & system's pop-outs)
            visible: opacity > 0.001
            MouseArea {
                anchors.fill: parent
                enabled: root.popOpen || root.actPop !== "" || root.notifOpen || root.profPop !== "" || root.pplPop !== "" || root.dscOpen
                onPressed: if (root.actPop !== "" && !root.popOpen) { mouse.accepted = true; }
                hoverEnabled: true
                onWheel: wheel.accepted = true
                onClicked: {
                    if (root.notifOpen) { playBack(); root.closeNotif(); return; }
                    if (root.profPop !== "") { if (root.profBack()) playBack(); return; }
                    if (root.pplPop !== "") { if (root.pplBack()) playBack(); return; }
                    if (root.dscOpen) { playBack(); root.closeDsc(); return; }
                    if (root.actPop !== "") { if (!actDialog.visible) { playBack(); root.closeAct(); } return; }
                    if (root.moveOpen || root.createOpen || root.quickOpen) return; playBack(); root.closePop();
                }
            }
        }
    }

    // ── My games & apps (build 346) ───────────────────────────────────────
    // Stacked over the Guide, its left edge peeking out: the Guide's width
    // and top, running off the foot of the screen.
    GuidePanel {
    id: popPanel
        x: panel.x + root.popInset
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        title: "My games & apps"
        t: root.popT * root.slide
        dim: root.moveDim
        shift: -vpx(24) * root.moveShift     // parked left under Move groups (build 349)
        onDimClicked: { if (root.moveOpen && !root.movePicked) { playBack(); root.moveBack(); } }

        Flickable {
        id: popFlick
            anchors { fill: parent; bottomMargin: popPanel.radius + vpx(8) }
            contentWidth: width
            contentHeight: popColumn.height + vpx(16)
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            Behavior on contentY { enabled: !popFlick.moving; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            Column {
            id: popColumn
                width: popFlick.width
                Repeater {
                id: popRep
                    model: root.popRows
                    delegate: Loader {
                        readonly property var row: modelData
                        readonly property int rowIndex: index
                        readonly property bool current: root.popIndex === index
                        width: popColumn.width
                        sourceComponent: modelData.t === "tiles" ? popTilesRow
                                       : modelData.t === "hdr"   ? popHeaderRow
                                       :                           popActionRow
                    }
                }
            }
        }
    }

    // Four-way arrows for Move groups: the theme has no icon for it, so a
    // plain outline at the Fluent icons' weight (1.5 of 24). (Build 347: a
    // component, for the group menu's Move groups too.)
    Component {
    id: moveGlyph
        Canvas {
            readonly property color ink: root.ink
            onInkChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), s = width / 24;
                c.reset();
                c.scale(s, s);
                c.strokeStyle = ink;
                c.lineWidth = 1.5;
                c.lineCap = "round";
                c.lineJoin = "round";
                c.beginPath();
                c.moveTo(12, 3);   c.lineTo(12, 21);
                c.moveTo(3, 12);   c.lineTo(21, 12);
                c.moveTo(9.5, 5.5);   c.lineTo(12, 3);  c.lineTo(14.5, 5.5);
                c.moveTo(9.5, 18.5);  c.lineTo(12, 21); c.lineTo(14.5, 18.5);
                c.moveTo(5.5, 9.5);   c.lineTo(3, 12);  c.lineTo(5.5, 14.5);
                c.moveTo(18.5, 9.5);  c.lineTo(21, 12); c.lineTo(18.5, 14.5);
                c.stroke();
            }
        }
    }

    // See all, Create a new group, Move groups: a glyph and a label.
    Component {
    id: popActionRow
        Item {
        id: actRow
            readonly property var row: parent ? parent.row : ({})
            readonly property int rowIndex: parent ? parent.rowIndex : -1
            readonly property bool current: parent ? parent.current : false
            height: root.popRowH
            // The focused row's outline, as the Guide's rows draw it.
            Rectangle {
                anchors {
                    fill: parent
                    leftMargin: vpx(5); rightMargin: vpx(5)
                    topMargin: vpx(2); bottomMargin: vpx(2)
                }
                radius: vpx(6)
                color: actRow.current ? root.colRowSel : "transparent"
                border.width: actRow.current ? vpx(2) : 0
                border.color: theme.accent
                AccentHalo { active: actRow.current; targetRadius: parent.radius }
            }
            Item {
                x: vpx(19); width: Math.round(vpx(17)); height: width
                anchors.verticalCenter: parent.verticalCenter
                Image {
                    anchors.centerIn: parent
                    visible: actRow.row.t !== "move"
                    // Whole pixels: a fractional size cut the thin stroke in
                    // the Light tint layer.
                    width: Math.round(actRow.row.t === "see" ? vpx(17) : vpx(16)); height: width
                    source: actRow.row.t === "see" ? "../assets/images/icon_gamesandapps.svg" : "../assets/images/fluent/add.svg"
                    sourceSize { width: Math.round(width * 2); height: Math.round(width * 2) }
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    layer.enabled: root.lightMenu
                    layer.effect: ColorOverlay { color: root.ink }
                }
                // Four-way arrows (moveGlyph, below).
                Loader {
                    anchors.fill: parent
                    active: actRow.row.t === "move"
                    sourceComponent: moveGlyph
                }
            }
            Text {
                x: vpx(51)
                width: parent.width - x - vpx(14)
                anchors.verticalCenter: parent.verticalCenter
                text: actRow.row.t === "see" ? "See all" : actRow.row.t === "new" ? "Create a new group" : "Move groups"
                color: root.ink
                font.family: subtitleFont.name
                font.pixelSize: fpx(17)
                elide: Text.ElideRight
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { root.popIndex = actRow.rowIndex; root.popAccept(); }
            }
        }
    }

    // A group: its name, how many, and a chevron (up open, down closed).
    Component {
    id: popHeaderRow
        Item {
        id: hdrRow
            readonly property var row: parent ? parent.row : ({})
            readonly property int rowIndex: parent ? parent.rowIndex : -1
            readonly property bool current: parent ? parent.current : false
            readonly property var grp: root.popGroups[row.g] || null
            readonly property bool isOpen: row.g === root.popOpenGroup
            height: root.popRowH
            // The focused row's outline, as the Guide's rows draw it.
            Rectangle {
                anchors {
                    fill: parent
                    leftMargin: vpx(5); rightMargin: vpx(5)
                    topMargin: vpx(2); bottomMargin: vpx(2)
                }
                radius: vpx(6)
                color: hdrRow.current ? root.colRowSel : "transparent"
                border.width: hdrRow.current ? vpx(2) : 0
                border.color: theme.accent
                AccentHalo { active: hdrRow.current; targetRadius: parent.radius }
            }
            Text {
                x: vpx(20)
                width: hdrCount.x - x - vpx(8)
                anchors.verticalCenter: parent.verticalCenter
                text: hdrRow.grp ? hdrRow.grp.name : ""
                color: root.ink
                font.family: subtitleFont.name
                font.pixelSize: fpx(17)
                elide: Text.ElideRight
            }
            Text {
            id: hdrCount
                anchors { right: chev.left; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
                text: hdrRow.grp ? String(hdrRow.grp.items.length) : ""
                color: root.ink
                opacity: 0.8
                font.family: subtitleFont.name
                font.pixelSize: fpx(17)
            }
            Image {
            id: chev
                anchors { right: parent.right; rightMargin: vpx(29); verticalCenter: parent.verticalCenter }
                width: Math.round(vpx(14)); height: width
                source: "../assets/images/fluent/chevron_down.svg"
                sourceSize { width: Math.round(width * 2); height: Math.round(width * 2) }
                rotation: hdrRow.isOpen ? 180 : 0
                smooth: true
                layer.enabled: root.lightMenu
                layer.effect: ColorOverlay { color: root.ink }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { root.popIndex = hdrRow.rowIndex; root.popAccept(); }
            }
        }
    }

    // One row of the open group's tiles: the theme's square tile (as Home's
    // group rows draw it), four across.
    Component {
    id: popTilesRow
        Item {
        id: tileRow
            readonly property var row: parent ? parent.row : ({})
            readonly property int rowIndex: parent ? parent.rowIndex : -1
            readonly property bool current: parent ? parent.current : false
            readonly property var items: root.popGroups[row.g] ? root.popGroups[row.g].items : []
            height: (row.top ? vpx(7) : 0) + root.popTile + root.popTileGap + (row.last ? vpx(3) : 0)
            // For a right-click: the tile under (x, y), or null.
            function tileAt(px, py) {
                for (var i = 0; i < tileRep.count; i++) {
                    var t = tileRep.itemAt(i);
                    if (!t) continue;
                    var p = t.mapFromItem(tileRow, px, py);
                    if (p.x >= 0 && p.y >= 0 && p.x <= t.width && p.y <= t.height) return { col: i, tile: t };
                }
                return null;
            }
            Row {
                x: root.popTileInset
                y: tileRow.row.top ? vpx(7) : 0
                spacing: root.popTileGap
                Repeater {
                id: tileRep
                    model: tileRow.row.n || 0
                    delegate: DynamicGridItem {
                        gameData: tileRow.items[tileRow.row.first + index] || null
                        width: root.popTile
                        height: root.popTile
                        selected: tileRow.current && root.popCol === index
                        artMode: "Boxfront"
                        showLogo: false
                        titleMode: "Never"           // no name bar, even on focus (build 348)
                        playVideo: false
                        // (Build 464) No system badge or strip in the Guide menu.
                        systemName: ""
                        systemBadge: ""
                        systemLogo: ""
                        // Hover / a click: the tile plays its own click.
                        onHighlighted: if (!root.moveOpen && !root.quickOpen && !root.createOpen) { root.popIndex = tileRow.rowIndex; root.popCol = index; }
                        onActivated: {
                            if (root.moveOpen || root.quickOpen || root.createOpen) return;
                            if (selected) root.launchItem(gameData);
                            else { root.popIndex = tileRow.rowIndex; root.popCol = index; }
                        }
                    }
                }
            }
        }
    }

    // ── Move groups (build 346) ───────────────────────────────────────────
    GuidePanel {
    id: movePanel
        x: popPanel.x + vpx(27)
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        title: "Move groups"
        t: root.moveT * root.slide
        slideFrom: vpx(64)
        fadeFrac: 0.23

        Column {
            y: vpx(27)
            width: parent.width
            Repeater {
                model: root.moveList
                delegate: Item {
                id: mvRow
                    width: movePanel.width
                    height: root.popRowH + vpx(3)
                    readonly property bool current: root.moveIndex === index
                    readonly property bool lifted: current && root.movePicked
                    // Picked up: it stands a little proud of the list.
                    // The focused row's outline, as the Guide's rows draw it.
                    Rectangle {
                        anchors {
                            fill: parent
                            leftMargin: mvRow.lifted ? vpx(1) : vpx(5); rightMargin: mvRow.lifted ? vpx(1) : vpx(5)
                            topMargin: vpx(2); bottomMargin: vpx(2)
                        }
                        radius: vpx(6)
                        color: mvRow.current ? root.colRowSel : "transparent"
                        border.width: mvRow.current ? vpx(2) : 0
                        border.color: theme.accent
                        AccentHalo { active: mvRow.current; targetRadius: parent.radius }
                    }
                    Text {
                        x: mvRow.lifted ? vpx(16) : vpx(20)
                        width: parent.width - x - vpx(20)
                        anchors.verticalCenter: parent.verticalCenter
                        text: homeGroupName(modelData)
                        color: root.ink
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(17)
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (root.movePicked) return;
                            if (root.moveIndex !== index) { root.moveIndex = index; playNav(); return; }
                            playToggle(); root.moveAccept();
                        }
                    }
                }
            }
        }
    }

    // ── Game activity's pop-outs (build 350) ──────────────────────────────
    // ── Notifications' pop-out (build 353) ────────────────────────────────
    GuidePanel {
    id: notifPanel
        x: panel.x + root.popInset
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        title: "Notifications"
        t: root.notifT * root.slide
        GuideNotificationsPop {
        id: notifPop
            anchors.fill: parent
        }
    }

    // One stacked panel (GuidePanel, as My games & apps): Achievements,
    // Recent achievements, Stats, Friends who play.
    GuidePanel {
    id: actPanel
        x: panel.x + root.popInset
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        title: root.actPop === "ach" ? "Achievements" : root.actPop === "recent" ? "Recent achievements"
             : root.actPop === "stats" ? "Stats" : root.actPop === "friends" ? "Friends who play" : ""
        t: root.actT * root.slide
        readonly property string gameCaps: actData.game ? String(actData.game.title).toUpperCase() : ""
        readonly property real inset: vpx(21)

        GuideAchievementsPop {
        id: achPop
            anchors.fill: parent
            visible: root.actPop === "ach"
            ad: actData
            trackerOn: root.trackerOn
        }

        // Recent achievements: All achievements, Next achievements, then
        // the last 30 days' unlocks (actData.recentDays), newest first.
        Column {
            visible: root.actPop === "recent"
            width: parent.width
            y: vpx(2)
            Repeater {
                model: ["All achievements", "Next achievements"]
                delegate: Item {
                    width: actPanel.width; height: vpx(49)
                    readonly property bool cur: root.recentPick === index
                    Rectangle {
                        anchors { fill: parent; leftMargin: vpx(5); rightMargin: vpx(5) }
                        visible: parent.cur
                        radius: vpx(6)
                        color: root.colRowSel
                        border.width: vpx(2); border.color: theme.accent
                        AccentHalo { active: parent.parent.cur; targetRadius: parent.radius }
                    }
                    Text { x: actPanel.inset; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                    MouseArea { anchors.fill: parent; onClicked: { root.recentPick = index; if (index === 0) root.actAllAchievements(); } }
                }
            }
            Text {
                visible: text !== ""
                x: actPanel.inset; width: actPanel.width - actPanel.inset * 2
                topPadding: vpx(4)
                text: !actData.game || (actData.phase === 2 && !actData.has) ? "This game doesn't have achievements"
                    : (actData.phase === 3 || actData.slow) && !actData.has ? "Couldn't load achievements"
                    : actData.has && actData.recent.length === 0 ? "No recent achievements" : ""
                color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: actData.has ? actData.recent : []
                delegate: Item {
                    width: actPanel.width; height: vpx(69)
                    Text {
                        x: actPanel.inset; y: vpx(16); width: parent.width - actPanel.inset * 2 - vpx(70)
                        text: modelData.Title; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17); elide: Text.ElideRight
                    }
                    Row {
                        anchors { right: parent.right; rightMargin: vpx(22) }
                        y: vpx(18); spacing: vpx(5)
                        Image {
                            visible: cheevosData.rarityTier(modelData.Rarity).rank >= 3
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(vpx(13)); height: width
                            source: "../assets/images/fluent/diamond.svg"
                            sourceSize: Qt.size(Math.round(vpx(26)), Math.round(vpx(26)))
                            layer.enabled: root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        RAx.PointsGlyph { visible: actData.hasScore; anchors.verticalCenter: parent.verticalCenter; letter: "P"; size: vpx(13); fill: root.ink; textColor: root.colPanel }
                        Text { visible: actData.hasScore; anchors.verticalCenter: parent.verticalCenter; text: modelData.Points; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                    }
                    // The unlock date, where the bar is on the Achievements list.
                    Text {
                        x: actPanel.inset; y: vpx(40)
                        text: "Unlocked on " + Qt.formatDate(new Date(modelData.DateEarned), "M/d/yyyy")
                        color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(15)
                    }
                }
            }
        }

        // Stats: Time played (no rank: the theme has no friends to rank by).
        Column {
            visible: root.actPop === "stats"
            width: parent.width
            Text { x: actPanel.inset; width: parent.width - actPanel.inset * 2; text: actPanel.gameCaps; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(17); elide: Text.ElideRight }
            Item { width: 1; height: vpx(18) }
            Item {
                width: actPanel.width; height: vpx(121)
                Rectangle {
                    anchors { fill: parent; leftMargin: vpx(5); rightMargin: vpx(5) }
                    radius: vpx(6)
                    color: root.colRowSel
                    border.width: vpx(2); border.color: theme.accent
                    AccentHalo { active: root.actPop === "stats"; targetRadius: parent.radius }
                }
                Column {
                    x: actPanel.inset; y: vpx(14)
                    spacing: vpx(2)
                    Text { text: "Time played"; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                    Text { text: root.fmtPlayTime(actData.game ? actData.game.playTime : 0); color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(31) }
                }
            }
        }

        // Friends who play: not in the theme yet.
        Column {
            visible: root.actPop === "friends"
            width: parent.width
            Text { x: actPanel.inset; width: parent.width - actPanel.inset * 2; text: actPanel.gameCaps; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(17); elide: Text.ElideRight }
            Item { width: 1; height: vpx(24) }
            Text { x: actPanel.inset; text: "Friends aren't available yet"; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
        }
    }

    // ── People's pop-outs (build 370) ─────────────────────────────────────
    // Friends (F03, F04) and Friend requests (F14) where My games & apps
    // sits; a friend's card (F05-F07, F27) 40 px further right over Friends.
    // Both open at once (the console's); what they hold is made only while
    // they're open (Loaders).
    GuidePanel {
    id: pplPanel
        x: panel.x + root.popInset
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        title: root.pplPop === "friends" ? "Friends" : root.pplPop === "requests" ? "Friend requests" : ""
        t: root.pplT * root.slide
        dim: root.pplCardT
        onDimClicked: { if (root.pplCardOpen) { playBack(); root.pplBack(); } }
        readonly property real inset: vpx(21)

        // Friends: Online, then Offline (each friend: picture, presence dot
        // or favourite star, name, real name, what they're in or when they
        // were last seen).
        Loader {
            anchors.fill: parent
            active: root.pplPop === "friends"
            sourceComponent: Item {
            id: fl
                readonly property real rowH: vpx(72)
                readonly property real secH: vpx(34)
                readonly property var list: root.pplFriends
                readonly property int nOn: root.pplOnline
                // A friend's top in the list (its section label above it).
                function rowY(i) { return secH + i * rowH + (i >= nOn && nOn > 0 ? secH : 0); }
                readonly property real contentH: list.length === 0 ? 0 : rowY(list.length - 1) + rowH + vpx(20)
                function keep() {
                    if (list.length === 0) return;
                    var top = rowY(root.pplFi), bot = top + rowH;
                    var y = flick.contentY;
                    if (top - (root.pplFi === 0 || root.pplFi === nOn ? secH : 0) < y) y = top - (root.pplFi === 0 || root.pplFi === nOn ? secH : 0);
                    else if (bot > y + flick.height) y = bot - flick.height;
                    flick.contentY = Math.max(0, Math.min(y, Math.max(0, contentH - flick.height)));
                }
                Connections { target: root; onPplFiChanged: fl.keep(); onPplListMoved: fl.keep() }
                // Nobody, or not signed in: one line where the list goes.
                Text {
                    visible: !root.pplLoading || root.pplSvc === ""
                    anchors.centerIn: parent
                    width: parent.width - pplPanel.inset * 2
                    horizontalAlignment: Text.AlignHCenter
                    text: root.pplNote !== "" && fl.list.length === 0 ? root.pplNote   // (build 472)
                        : root.pplSvc === "" ? "Sign in to see your friends" : fl.list.length === 0 ? "No friends to show" : ""
                    color: menuPal.dim
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(17)
                    wrapMode: Text.WordWrap
                    MouseArea {
                        anchors.fill: parent
                        enabled: root.pplNote !== "" && fl.list.length === 0
                        onClicked: root.pplOpenProfile()
                    }
                }
                // Still coming in: grey rounds and bars (the console's), no spinner.
                Column {
                    visible: root.pplSvc !== "" && root.pplLoading && fl.list.length === 0
                    y: fl.secH
                    Repeater {
                        model: 5
                        delegate: Item {
                            width: pplPanel.width; height: fl.rowH
                            Rectangle { x: pplPanel.inset; anchors.verticalCenter: parent.verticalCenter; width: vpx(40); height: width; radius: width / 2; color: menuPal.surface }
                            Rectangle { x: pplPanel.inset + vpx(52); y: parent.height / 2 - vpx(12); width: vpx(110); height: vpx(9); radius: vpx(3); color: menuPal.surface }
                            Rectangle { x: pplPanel.inset + vpx(52); y: parent.height / 2 + vpx(4); width: vpx(150); height: vpx(8); radius: vpx(3); color: menuPal.surface }
                        }
                    }
                }
                Flickable {
                id: flick
                    anchors { fill: parent; bottomMargin: vpx(14) }
                    clip: true
                    interactive: false
                    contentWidth: width
                    contentHeight: fl.contentH
                    visible: fl.list.length > 0
                    // The section labels: "Online  1 friend", "Offline  17 friends".
                    Repeater {
                        model: fl.list.length === 0 ? [] : (fl.nOn > 0 && fl.nOn < fl.list.length ? [0, 1] : [fl.nOn > 0 ? 0 : 1])
                        delegate: Row {
                            readonly property bool on: modelData === 0
                            readonly property int n: on ? fl.nOn : fl.list.length - fl.nOn
                            x: pplPanel.inset
                            y: (on ? 0 : fl.rowY(fl.nOn) - fl.secH) + (fl.secH - height) / 2 + vpx(2)
                            spacing: vpx(8)
                            Text { text: on ? "Online" : "Offline"; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(15) }
                            Text { text: n + (n === 1 ? " friend" : " friends"); color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(15) }
                        }
                    }
                    // (Build 405) Only the rows in view and two above and
                    // below exist, and only they load a picture: a small,
                    // fixed set of slots (not one per friend, as build 372
                    // had) that are handed on as the list moves. Each slot
                    // keeps friend index k mod n, so a one-row move hands on
                    // one slot and the others keep their row and picture.
                    Repeater {
                    id: fpool
                        readonly property int buf: 2
                        // A friend's index at a y in the list (at most one
                        // row late in the Offline part: the buffer covers it).
                        function indexAt(y) { return Math.max(0, Math.floor((y - fl.secH) / fl.rowH)); }
                        readonly property int n: flick.height > 0 ? Math.min(fl.list.length, Math.ceil(flick.height / fl.rowH) + 2 + buf * 2) : 0   // (none before the panel has its height)
                        readonly property int first: n === 0 ? 0 : Math.max(0, Math.min(indexAt(flick.contentY) - buf, fl.list.length - n))
                        model: n
                        delegate: Loader {
                        id: fslot
                            readonly property int fi: fpool.n === 0 ? 0 : fpool.first + ((index - fpool.first) % fpool.n + fpool.n) % fpool.n
                            y: fl.rowY(fi)
                            width: pplPanel.width; height: fl.rowH
                            active: fi < fl.list.length
                            sourceComponent: Item {
                        id: frow
                            readonly property int index: fslot.fi
                            readonly property var f: fl.list[index] || ({})
                            readonly property bool cur: root.pplFi === index
                            readonly property color fill: cur ? root.colRowSel : root.colPanel
                            width: pplPanel.width; height: fl.rowH
                            Rectangle {
                                anchors { fill: parent; leftMargin: vpx(5); rightMargin: vpx(5); topMargin: vpx(2); bottomMargin: vpx(2) }
                                visible: frow.cur
                                radius: vpx(6)
                                color: root.colRowSel
                                border.width: vpx(2); border.color: theme.accent
                                AccentHalo { active: frow.cur; targetRadius: parent.radius }
                            }
                            Loader {
                            id: fav
                                x: pplPanel.inset; anchors.verticalCenter: parent.verticalCenter
                                width: vpx(40); height: width
                                sourceComponent: pplRound
                                onLoaded: { item.src = Qt.binding(function() { return frow.f.avatar || ""; }); item.under = Qt.binding(function() { return frow.fill; }); }
                            }
                            // Online: the green dot; a favourite: the star.
                            Rectangle {
                                visible: frow.f.online === true && frow.f.fav !== true
                                x: fav.x + fav.width - width + vpx(1); y: fav.y + fav.height - height + vpx(1)
                                width: vpx(11); height: width; radius: width / 2
                                color: "#3DB53D"
                                border.width: vpx(2); border.color: frow.fill
                            }
                            Text {
                                visible: frow.f.fav === true
                                x: fav.x + fav.width - width + vpx(3); y: fav.y + fav.height - height + vpx(3)
                                text: "★"
                                color: frow.f.online ? "#3DB53D" : menuPal.dim
                                font.pixelSize: fpx(14)
                                style: Text.Outline; styleColor: frow.fill
                            }
                            Row {
                                x: fav.x + fav.width + vpx(12)
                                y: frow.f.line ? vpx(15) : (parent.height - height) / 2
                                width: parent.width - x - pplPanel.inset
                                spacing: vpx(6)
                                Text { id: fname; text: frow.f.name || ""; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(16); elide: Text.ElideRight; width: Math.min(implicitWidth, parent.width) }
                                Text { visible: !!frow.f.real; text: frow.f.real || ""; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16); elide: Text.ElideRight; width: Math.max(0, parent.width - fname.width - parent.spacing) }
                            }
                            Row {
                                visible: !!frow.f.line
                                x: fav.x + fav.width + vpx(12); y: vpx(38)
                                width: parent.width - x - pplPanel.inset
                                spacing: vpx(6)
                                Image {
                                id: gIcon
                                    visible: frow.f.playing === true
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: visible ? Math.round(vpx(14)) : 0; height: Math.round(vpx(14))
                                    source: "../assets/images/icon_games.svg"
                                    sourceSize: Qt.size(Math.round(vpx(28)), Math.round(vpx(28)))
                                    fillMode: Image.PreserveAspectFit
                                    opacity: 0.7
                                    layer.enabled: visible && root.lightMenu
                                    layer.effect: ColorOverlay { color: root.ink }
                                }
                                Text { text: frow.f.line || ""; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(15); elide: Text.ElideRight; width: parent.width - gIcon.width - parent.spacing }
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: !root.pplCardOpen
                                onClicked: { if (root.pplFi !== frow.index) { root.pplFi = frow.index; playNav(); } else root.pplAccept(); }
                            }
                        }
                        }
                    }
                }
            }
        }

        // Friend requests: Received / Sent (no service gives requests: both
        // 0), the empty state, and its two rows (Coming soon).
        Loader {
        id: pplReqItem
            anchors.fill: parent
            active: root.pplPop === "requests"
            sourceComponent: Item {
            id: rq
                readonly property real rowsY: vpx(272)
                readonly property real rowH: vpx(44)
                function rowMid(r) { return rowsY + (r - 0.5) * rowH; }
                Row {
                    x: pplPanel.inset - vpx(2); y: vpx(2)
                    spacing: vpx(10)
                    Repeater {
                        model: ["Received (0)", "Sent (0)"]
                        delegate: Rectangle {
                            readonly property bool sel: root.pplReqPill === index
                            readonly property bool cur: sel && root.pplReqRow === 0
                            width: pillT.implicitWidth + vpx(40); height: vpx(34)
                            radius: vpx(6)
                            color: sel ? theme.accent : "transparent"
                            border.width: cur ? vpx(2) : 0
                            border.color: root.lightMenu ? root.ink : "#FFFFFF"
                            Text {
                            id: pillT
                                anchors.centerIn: parent
                                text: modelData
                                color: parent.sel ? "#FFFFFF" : root.ink
                                font.family: subtitleFont.name
                                font.pixelSize: fpx(15)
                            }
                            MouseArea { anchors.fill: parent; onClicked: { root.pplReqRow = 0; if (root.pplReqPill !== index) { root.pplReqPill = index; playNav(); } } }
                        }
                    }
                }
                Column {
                    x: pplPanel.inset; y: vpx(150)
                    width: parent.width - pplPanel.inset * 2
                    spacing: vpx(6)
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "No pending requests"; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(20) }
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: "When people send you friend requests, they'll appear here."; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(15) }
                }
                Repeater {
                    model: [{ t: "View suggested friends", i: "../assets/images/fluent/search.svg" }, { t: "Recently played with", i: "../assets/images/fluent/people_community.svg" }]
                    delegate: Item {
                    id: rrow
                        readonly property bool cur: root.pplReqRow === index + 1
                        y: rq.rowsY + index * rq.rowH
                        width: rq.width; height: rq.rowH
                        Rectangle {
                            anchors { fill: parent; leftMargin: vpx(5); rightMargin: vpx(5) }
                            visible: rrow.cur
                            radius: vpx(6)
                            color: root.colRowSel
                            border.width: vpx(2); border.color: theme.accent
                            AccentHalo { active: rrow.cur; targetRadius: parent.radius }
                        }
                        Image {
                        id: rIcon
                            x: pplPanel.inset; anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(vpx(16)); height: width
                            source: modelData.i
                            sourceSize: Qt.size(Math.round(vpx(32)), Math.round(vpx(32)))
                            smooth: true
                            layer.enabled: root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        Text { anchors { left: rIcon.right; leftMargin: vpx(10); verticalCenter: parent.verticalCenter } text: modelData.t; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(16) }
                        MouseArea { anchors.fill: parent; onClicked: if (root.pplReqRow !== index + 1) { root.pplReqRow = index + 1; playNav(); } }
                    }
                }
            }
        }
    }

    // A friend's card (A on a friend): score and Friend / Favorite on top,
    // the picture, name, real name and presence, then its rows (all Coming
    // soon). No badge row: the theme has no other person's badges.
    GuidePanel {
    id: pplCardPanel
        x: panel.x + root.popInset + vpx(27)
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        t: root.pplCardT * root.slide
        slideFrom: 0
        Loader {
        id: pplCardItem
            // (from the panel's top, not under its title)
            anchors { fill: parent; topMargin: -vpx(50) }
            active: root.pplCardOpen
            sourceComponent: Item {
            id: fc
                readonly property var f: root.pplCardFriend || ({})
                readonly property real rowH: vpx(49)
                readonly property real sepH: vpx(16)
                readonly property real rowsY: vpx(232)
                function rowTop(r) {
                    var y = rowsY, rows = root.pplCardRows;
                    for (var i = 0; i <= r && i < rows.length; i++) { if (rows[i].sep) y += sepH; if (i < r) y += rowH; }
                    return y;
                }
                readonly property real contentH: rowTop(root.pplCardRows.length - 1) + rowH + vpx(24)
                // (the soon tooltip's height, in the panel's body: under its 50 px title band)
                function rowMid(r) { return rowTop(r) + rowH / 2 - cflick.contentY - vpx(50); }
                Connections {
                    target: root
                    onPplCardRowChanged: {
                        var top = fc.rowTop(root.pplCardRow), bot = top + fc.rowH, y = cflick.contentY;
                        if (root.pplCardRow === 0) y = 0;
                        else if (top < y + vpx(20)) y = top - vpx(20);
                        else if (bot > y + cflick.height - vpx(20)) y = bot - cflick.height + vpx(20);
                        cflick.contentY = Math.max(0, Math.min(y, Math.max(0, fc.contentH - cflick.height)));
                    }
                }
                Flickable {
                id: cflick
                    anchors { fill: parent; bottomMargin: vpx(14) }
                    clip: true
                    interactive: false
                    contentWidth: width
                    contentHeight: fc.contentH
                    // Top: Gamerscore (RetroAchievements: points; Steam: none)
                    // and Friend, or Favorite with a star.
                    Row {
                        visible: (fc.f.score || -1) >= 0
                        x: vpx(21); y: vpx(28) - height / 2
                        spacing: vpx(6)
                        Image {
                            visible: fc.f.scoreKind === "g"
                            anchors.verticalCenter: parent.verticalCenter
                            width: visible ? Math.round(vpx(16)) : 0; height: Math.round(vpx(16))
                            source: "../assets/images/fluent/gamerscore.svg"
                            sourceSize: Qt.size(Math.round(vpx(32)), Math.round(vpx(32)))
                            layer.enabled: visible && root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        RAx.PointsGlyph { visible: fc.f.scoreKind === "p"; anchors.verticalCenter: parent.verticalCenter; letter: "P"; size: vpx(15); fill: root.ink; textColor: root.colPanel }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: cheevosData.raFmt(Math.max(0, fc.f.score || 0)); color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                    }
                    Row {
                        x: fc.width * 0.42; y: vpx(28) - height / 2
                        spacing: vpx(6)
                        Image {
                            visible: fc.f.fav !== true
                            anchors.verticalCenter: parent.verticalCenter
                            width: visible ? Math.round(vpx(16)) : 0; height: Math.round(vpx(16))
                            source: "../assets/images/fluent/people_community.svg"
                            sourceSize: Qt.size(Math.round(vpx(32)), Math.round(vpx(32)))
                            layer.enabled: visible && root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        Text { visible: fc.f.fav === true; anchors.verticalCenter: parent.verticalCenter; text: "★"; color: root.ink; font.pixelSize: fpx(16) }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: fc.f.fav === true ? "Favorite" : "Friend"; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                    }
                    Loader {
                    id: cav
                        x: (fc.width - width) / 2; y: vpx(52)
                        width: vpx(72); height: width
                        sourceComponent: pplRound
                        onLoaded: { item.src = Qt.binding(function() { return fc.f.avatar || ""; }); item.under = Qt.binding(function() { return root.colPanel; }); }
                    }
                    Rectangle {
                        visible: fc.f.online === true && fc.f.fav !== true
                        x: cav.x + cav.width - width; y: cav.y + cav.height - height
                        width: vpx(14); height: width; radius: width / 2
                        color: "#3DB53D"
                        border.width: vpx(2); border.color: root.colPanel
                    }
                    Text {
                        visible: fc.f.fav === true
                        x: cav.x + cav.width - width + vpx(2); y: cav.y + cav.height - height + vpx(3)
                        text: "★"
                        color: fc.f.online ? "#3DB53D" : menuPal.dim
                        font.pixelSize: fpx(18)
                        style: Text.Outline; styleColor: root.colPanel
                    }
                    Column {
                        x: vpx(16); y: cav.y + cav.height + vpx(8)
                        width: fc.width - vpx(32)
                        spacing: vpx(2)
                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: fc.f.name || ""; color: root.ink; font.family: titleFont.name; font.pixelSize: fpx(17); elide: Text.ElideRight }
                        Text { visible: !!fc.f.real; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: fc.f.real || ""; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(14); elide: Text.ElideRight }
                        Text { visible: !!fc.f.line; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: fc.f.line || ""; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(14); elide: Text.ElideRight }
                    }
                    Repeater {
                        model: root.pplCardRows
                        delegate: Item {
                        id: crw
                            readonly property bool cur: root.pplCardRow === index
                            y: fc.rowTop(index)
                            width: fc.width; height: fc.rowH
                            Rectangle {
                                visible: modelData.sep === true
                                x: vpx(21); width: parent.width - vpx(42)
                                y: -fc.sepH / 2
                                height: Math.max(1, Math.round(vpx(1.4)))
                                color: menuPal.divider
                            }
                            Rectangle {
                                anchors { fill: parent; leftMargin: vpx(5); rightMargin: vpx(5) }
                                visible: crw.cur
                                radius: vpx(6)
                                color: root.colRowSel
                                border.width: vpx(2); border.color: theme.accent
                                AccentHalo { active: crw.cur; targetRadius: parent.radius }
                            }
                            Text { x: vpx(21); anchors.verticalCenter: parent.verticalCenter; text: modelData.t; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(16) }
                            Image {
                                visible: modelData.more === true
                                anchors { right: parent.right; rightMargin: vpx(21); verticalCenter: parent.verticalCenter }
                                width: Math.round(vpx(14)); height: width
                                source: "../assets/images/fluent/chevron_down.svg"
                                sourceSize: Qt.size(Math.round(vpx(28)), Math.round(vpx(28)))
                                layer.enabled: visible && root.lightMenu
                                layer.effect: ColorOverlay { color: root.ink }
                            }
                            MouseArea { anchors.fill: parent; onClicked: if (root.pplCardRow !== index) { root.pplCardRow = index; playNav(); } }
                        }
                    }
                }
            }
        }
    }

    // ── Profile & system's pop-outs (build 358) ───────────────────────────
    // The account card (P06) and Who are you? (P11): where My games & apps
    // sits, with its animation (349). What they hold is made only while
    // they're open (Loaders). Sizes: the console's at 1080p, measured from
    // the panel's top (the Guide's top: 28 px down).
    GuidePanel {
    id: cardPanel
        x: panel.x + root.popInset
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        title: root.profPop === "who" ? "Who are you?" : ""
        t: root.profT * root.slide
        dim: root.showDim
        shift: -vpx(24) * root.showShift     // parked left under the Badge showcase, as under Move groups
        onDimClicked: { if (root.showOpen && !root.detailOpen) { playBack(); root.closeShow(); root.cardRow = -1; } }

        // The account card.
        Loader {
            // (from the panel's top, not under its title)
            anchors { fill: parent; topMargin: -vpx(50) }
            active: root.profPop === "card"
            sourceComponent: Item {
            id: card
                // Top left: your Gamerscore (RetroAchievements: Hardcore
                // points), as Home shows it. Top right: the services you're
                // signed in to.
                Row {
                    visible: root.profScoreOn
                    x: vpx(21); y: vpx(28) - height / 2
                    spacing: vpx(6)
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(vpx(16)); height: width
                        source: root.profScoreIcon
                        sourceSize: Qt.size(Math.round(vpx(32)), Math.round(vpx(32)))
                        opacity: root.lightMenu ? 0.8 : 1
                        layer.enabled: root.lightMenu
                        layer.effect: ColorOverlay { color: root.ink }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.profScore
                        color: root.ink
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(17)
                    }
                }
                Row {
                    anchors { right: parent.right; rightMargin: vpx(20) }
                    y: vpx(28) - height / 2
                    spacing: vpx(8)
                    // (Build 363: the services' official logos,
                    // assets/images/sources, as Settings and the Gaming tab
                    // draw them; Xbox's mark without its wordmark. White
                    // files: the menu's ink on the light menu.)
                    Repeater {
                        model: root.profServices
                        RAx.SourceLogo {
                            anchors.verticalCenter: parent.verticalCenter
                            key: modelData
                            size: Math.round(vpx(17))
                            layer.enabled: root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                    }
                }
                // The gamerpic, 140 px across with a thin ring, centred 152
                // px down; the gamertag in bold, your name in grey. (No
                // status line: the theme has no presence of your own.)
                Item {
                    width: Math.round(vpx(140 * 2 / 3)); height: width
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: vpx(152 * 2 / 3) - height / 2
                    Image {
                    id: cardPic
                        anchors.fill: parent
                        visible: root.profAvatar !== ""
                        source: root.profAvatar
                        sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true; smooth: true
                        layer.enabled: visible
                        layer.smooth: true
                        layer.effect: OpacityMask { maskSource: Rectangle { width: cardPic.width; height: cardPic.height; radius: width / 2 } }
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: root.profAvatar === "" ? menuPal.surface : "transparent"
                        border.width: Math.max(1, Math.round(vpx(1)))
                        border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.35)
                        Image {
                            visible: root.profAvatar === ""
                            anchors.centerIn: parent
                            width: Math.round(parent.width * 0.5); height: width
                            source: "../assets/images/fluent/person.svg"
                            sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                            layer.enabled: root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, parent.width - vpx(40))
                    y: vpx(264 * 2 / 3) - height / 2
                    text: root.profTag !== "" ? root.profTag : "Not signed in"
                    color: root.ink
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(18)
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    visible: shownName !== ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, parent.width - vpx(40))
                    y: vpx(297 * 2 / 3) - height / 2
                    text: shownName
                    color: menuPal.dim
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(14)
                    elide: Text.ElideRight
                }
                // The badges, one row: up to three, 80 px, 98 px apart,
                // centred 420 px down.
                Item {
                id: badgeRow
                    visible: root.profHasBadges
                    x: 0; width: parent.width
                    height: vpx(100 * 2 / 3)
                    y: vpx(420 * 2 / 3) - height / 2
                    readonly property bool cur: root.cardRow === -1
                    Rectangle {
                        anchors { fill: parent; leftMargin: vpx(10); rightMargin: vpx(10) }
                        radius: vpx(6)
                        visible: badgeRow.cur
                        color: root.colRowSel
                        border.width: vpx(2); border.color: theme.accent
                        opacity: root.showOpen ? 0.35 : 1
                        AccentHalo { active: badgeRow.cur && !root.showOpen; targetRadius: parent.radius }
                    }
                    Row {
                        anchors.centerIn: parent
                        spacing: vpx(18 * 2 / 3)
                        Repeater {
                            model: root.profBadges
                            Image {
                                width: Math.round(vpx(80 * 2 / 3)); height: width
                                source: modelData.art
                                sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                                fillMode: Image.PreserveAspectFit
                                smooth: true; asynchronous: true
                                // The file follows your accent, as on the Achievements page.
                                layer.enabled: modelData.file && xboxEmblems.tintOn
                                layer.smooth: true
                                layer.effect: RAx.XboxEmblemTint { fileHue: modelData.hue }
                            }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { if (root.showOpen) return; root.cardRow = -1; root.cardAccept(); } }
                }
                // My full profile … Appear online: 73 px apart, the focus
                // ring 70 tall, 15 px in from the card's edges.
                Repeater {
                    model: root.cardRows
                    delegate: Item {
                    id: crow
                        y: root.cardRowsTop + index * root.cardPitch
                        width: card.width; height: root.cardPitch
                        readonly property bool cur: root.cardRow === index
                        Rectangle {
                            anchors { left: parent.left; right: parent.right; leftMargin: vpx(10); rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
                            height: vpx(70 * 2 / 3)
                            radius: vpx(6)
                            visible: crow.cur
                            color: root.colRowSel
                            border.width: vpx(2); border.color: theme.accent
                            AccentHalo { active: crow.cur && !root.showOpen; targetRadius: parent.radius }
                        }
                        Text {
                            x: vpx(19); anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                        }
                        Image {
                            visible: !!modelData.chevron
                            anchors { right: parent.right; rightMargin: vpx(21); verticalCenter: parent.verticalCenter }
                            width: Math.round(vpx(12)); height: width
                            source: "../assets/images/fluent/chevron_down.svg"
                            sourceSize: Qt.size(Math.round(vpx(24)), Math.round(vpx(24)))
                            layer.enabled: root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (root.showOpen) return;
                                if (root.cardRow !== index) { root.cardRow = index; playNav(); return; }
                                root.cardAccept();
                            }
                        }
                    }
                }
            }
        }

        // Who are you? (P11): you (signed in), then Add guest and Add new.
        Loader {
            anchors { fill: parent; topMargin: -vpx(50) }
            active: root.profPop === "who"
            sourceComponent: Item {
            id: who
                Item {
                id: whoMe
                    y: vpx(93 * 2 / 3); width: who.width; height: vpx(120 * 2 / 3)
                    readonly property bool cur: root.whoRow === 0
                    Rectangle {
                        anchors { fill: parent; leftMargin: vpx(7); rightMargin: vpx(7) }
                        radius: vpx(6)
                        visible: whoMe.cur
                        color: root.colRowSel
                        border.width: vpx(2); border.color: theme.accent
                        AccentHalo { active: whoMe.cur; targetRadius: parent.radius }
                    }
                    Item {
                        width: Math.round(vpx(70 * 2 / 3)); height: width
                        x: vpx(67 * 2 / 3) - width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        Image {
                        id: whoPic
                            anchors.fill: parent
                            visible: root.profAvatar !== ""
                            source: root.profAvatar
                            sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true
                            layer.enabled: visible
                            layer.smooth: true
                            layer.effect: OpacityMask { maskSource: Rectangle { width: whoPic.width; height: whoPic.height; radius: width / 2 } }
                        }
                        Rectangle {
                            visible: root.profAvatar === ""
                            anchors.fill: parent
                            radius: width / 2
                            color: menuPal.surface
                            Image {
                                anchors.centerIn: parent
                                width: Math.round(parent.width * 0.55); height: width
                                source: "../assets/images/fluent/person.svg"
                                sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                                layer.enabled: root.lightMenu
                                layer.effect: ColorOverlay { color: root.ink }
                            }
                        }
                    }
                    Column {
                        x: vpx(120 * 2 / 3); anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - vpx(16)
                        spacing: vpx(3)
                        Text { width: parent.width; text: root.profTag !== "" ? root.profTag : "Not signed in"; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17); elide: Text.ElideRight }
                        Text { visible: root.profTag !== ""; text: "Signed in"; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { if (root.whoRow !== 0) { root.whoRow = 0; playNav(); } } }
                }
                Repeater {
                    model: [{ label: "Add guest", icon: "../assets/images/fluent/person_add.svg" }, { label: "Add new", icon: "../assets/images/fluent/add.svg" }]
                    delegate: Item {
                    id: wrow
                        y: vpx((274 - 36.5) * 2 / 3) + index * root.cardPitch
                        width: who.width; height: root.cardPitch
                        readonly property bool cur: root.whoRow === index + 1
                        Rectangle {
                            anchors { left: parent.left; right: parent.right; leftMargin: vpx(7); rightMargin: vpx(7); verticalCenter: parent.verticalCenter }
                            height: vpx(70 * 2 / 3)
                            radius: vpx(6)
                            visible: wrow.cur
                            color: root.colRowSel
                            border.width: vpx(2); border.color: theme.accent
                            AccentHalo { active: wrow.cur; targetRadius: parent.radius }
                        }
                        Image {
                            x: vpx(63 * 2 / 3) - width / 2; anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(vpx(20)); height: width
                            source: modelData.icon
                            sourceSize: Qt.size(Math.round(vpx(40)), Math.round(vpx(40)))
                            smooth: true
                            layer.enabled: root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        Text {
                            x: vpx(114 * 2 / 3); anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                        }
                        MouseArea { anchors.fill: parent; onClicked: { if (root.whoRow !== index + 1) { root.whoRow = index + 1; playNav(); } } }
                    }
                }
            }
        }
    }
    // Who are you?'s rows, their centres on the screen (the tooltip).
    function whoRowY(r) { return cardPanel.y + (r === 0 ? vpx(152 * 2 / 3) : vpx(274 * 2 / 3) + (r - 1) * cardPitch); }

    // ── Badge showcase (build 358, P09) ───────────────────────────────────
    // Over the card, as Move groups is over My games & apps (349): the
    // card parks left and dims.
    GuidePanel {
    id: showPanel
        x: cardPanel.x + vpx(27)
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        title: "Badge showcase"
        t: root.showT * root.slide
        slideFrom: vpx(64)
        fadeFrac: 0.23

        Loader {
            anchors { fill: parent; topMargin: -vpx(50) }
            active: root.showOpen
            sourceComponent: Item {
            id: show
                Text {
                    x: vpx(20); width: show.width - vpx(40)
                    y: vpx(94 * 2 / 3) - vpx(13)
                    text: "Add up to five badges to your showcase to ensure they are visible in your profile."
                    color: menuPal.dim
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(15)
                    wrapMode: Text.WordWrap
                    lineHeight: 1.1
                }
                Text {
                    x: vpx(20); y: vpx(224 * 2 / 3) - height / 2
                    text: "All badges"
                    color: root.ink
                    font.family: titleFont.name
                    font.pixelSize: fpx(20)
                }
                Repeater {
                    model: root.profBadges
                    delegate: Item {
                    id: brow
                        y: vpx(259 * 2 / 3) + index * vpx(145 * 2 / 3)
                        width: show.width; height: vpx(142 * 2 / 3)
                        readonly property bool cur: root.showRow === index
                        Rectangle {
                            anchors { fill: parent; leftMargin: vpx(5); rightMargin: vpx(6) }
                            radius: vpx(6)
                            visible: brow.cur
                            color: root.colRowSel
                            border.width: vpx(2); border.color: theme.accent
                            opacity: root.detailOpen ? 0.35 : 1
                            AccentHalo { active: brow.cur && !root.detailOpen; targetRadius: parent.radius }
                        }
                        Image {
                            width: Math.round(vpx(80 * 2 / 3)); height: width
                            x: vpx(75 * 2 / 3) - width / 2; anchors.verticalCenter: parent.verticalCenter
                            source: modelData.art
                            sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                            fillMode: Image.PreserveAspectFit
                            smooth: true; asynchronous: true
                            layer.enabled: modelData.file && xboxEmblems.tintOn
                            layer.smooth: true
                            layer.effect: RAx.XboxEmblemTint { fileHue: modelData.hue }
                        }
                        Column {
                            x: vpx(133 * 2 / 3); anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - x - vpx(16)
                            spacing: vpx(4)
                            Text { width: parent.width; text: modelData.name; color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17); elide: Text.ElideRight }
                            Text { width: parent.width; text: modelData.text; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(15); elide: Text.ElideRight }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (root.detailOpen) return;
                                if (root.showRow !== index) { root.showRow = index; root.showHint = ""; playNav(); return; }
                                root.showHint = ""; playAccept(); root.openDetail();
                            }
                        }
                    }
                }
            }
        }
    }

    // ── A badge's detail (build 358, P10) ─────────────────────────────────
    // A wide dialog over everything (the console's 50-1868 x 183-890 at
    // 1080p): the badge large on the left; on the right, a lighter column:
    // your gamerpic and "<gamertag>'s badge", its name, its text, a divider,
    // Hide from profile (Coming soon) and Close (focused). Fades in, 0.15 s.
    readonly property real detailX: Math.round(width * 50 / 1920)
    readonly property real detailY: Math.round(height * 183 / 1080)
    readonly property real detailW: Math.round(width * 1818 / 1920)
    readonly property real detailH: Math.round(height * 707 / 1080)
    readonly property real detailColW: Math.round(width * 560 / 1920)
    Rectangle {
        anchors.fill: parent
        visible: root.detailOpen
        color: "#000000"
        opacity: 0.6 * root.detailO
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: { playBack(); root.closeDetail(); } }
    }
    Loader {
        x: root.detailX; y: root.detailY
        width: root.detailW; height: root.detailH
        active: root.detailOpen
        opacity: root.detailO
        sourceComponent: Rectangle {
        id: det
            readonly property var b: root.profBadges[root.showRow] || ({})
            radius: root.panelRadius
            color: root.colPanel
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            Image {
                readonly property real box: Math.round(root.height * 556 / 1080)
                width: box; height: box
                x: (det.width - root.detailColW - width) / 2; anchors.verticalCenter: parent.verticalCenter
                source: det.b.art || ""
                sourceSize: Qt.size(box, box)
                fillMode: Image.PreserveAspectFit
                smooth: true; asynchronous: true
                layer.enabled: !!det.b.file && xboxEmblems.tintOn
                layer.smooth: true
                layer.effect: RAx.XboxEmblemTint { fileHue: det.b.hue || 120 }
            }
            Rectangle {
            id: detCol
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                width: root.detailColW
                radius: root.panelRadius
                color: menuPal.surface
                // (square on its left edge)
                Rectangle { width: parent.radius; anchors { left: parent.left; top: parent.top; bottom: parent.bottom } color: parent.color }
                Row {
                    x: vpx(21); y: vpx(37) - height / 2
                    spacing: vpx(12)
                    Item {
                        width: Math.round(vpx(70 * 2 / 3)); height: width
                        anchors.verticalCenter: parent.verticalCenter
                        Image {
                        id: detPic
                            anchors.fill: parent
                            visible: root.profAvatar !== ""
                            source: root.profAvatar
                            sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true
                            layer.enabled: visible
                            layer.smooth: true
                            layer.effect: OpacityMask { maskSource: Rectangle { width: detPic.width; height: detPic.height; radius: width / 2 } }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: (root.profTag !== "" ? root.profTag + "'s" : "Your") + " badge"
                        color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                    }
                }
                Text {
                    x: vpx(21); width: parent.width - vpx(42)
                    y: vpx(100.7) - height / 2
                    text: det.b.name || ""
                    color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17); font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    x: vpx(21); width: parent.width - vpx(42)
                    y: vpx(156) - vpx(12)
                    text: det.b.text || ""
                    color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16)
                    wrapMode: Text.WordWrap
                }
                Rectangle {
                    x: vpx(21); width: parent.width - vpx(42)
                    y: vpx(183.3)
                    height: Math.max(1, Math.round(vpx(1.4)))
                    color: menuPal.divider
                }
                Repeater {
                    model: [{ label: "Hide from profile", icon: "../assets/images/fluent/eye.svg" }, { label: "Close", icon: "../assets/images/fluent/dismiss.svg" }]
                    delegate: Item {
                    id: drow
                        width: detCol.width; height: vpx(76 * 2 / 3)
                        y: (index === 0 ? vpx(232) : vpx(282.7)) - height / 2
                        readonly property bool cur: root.detailRow === index
                        Rectangle {
                            anchors { left: parent.left; right: parent.right; leftMargin: vpx(7); rightMargin: vpx(7); verticalCenter: parent.verticalCenter }
                            height: vpx(74 * 2 / 3)
                            radius: vpx(6)
                            visible: drow.cur
                            color: root.colRowSel
                            border.width: vpx(2); border.color: theme.accent
                            AccentHalo { active: drow.cur; targetRadius: parent.radius }
                        }
                        Image {
                            x: vpx(41.3) - width / 2; anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(vpx(18)); height: width
                            source: modelData.icon
                            sourceSize: Qt.size(Math.round(vpx(36)), Math.round(vpx(36)))
                            smooth: true
                            layer.enabled: root.lightMenu
                            layer.effect: ColorOverlay { color: root.ink }
                        }
                        Text {
                            x: vpx(60.7); anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: root.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (root.detailRow !== index) { root.detailRow = index; playNav(); return; }
                                if (index === 1) { playBack(); root.closeDetail(); }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Hints ─────────────────────────────────────────────────────────────
    // Beside the topmost panel, where the guide puts its prompts. They
    // follow focus (build 346): a recent game, X Game card and Menu More
    // options; a recent app or a tile, More options; Move groups, A Move
    // group, then A Confirm / B Cancel.
    readonly property var hintRows: {
        if (custOpen) return [];
        // Profile & system (build 358): the Badge showcase's two, X Add to
        // showcase and View Hide from profile (both Coming soon for now).
        if (onProfile) return showOpen && !detailOpen ? [{ b: "details", t: "Add to showcase" }, { b: "view", t: "Hide from profile" }] : [];
        // Game activity (build 350): the Achievements row, View for the
        // tracker; a focused achievement, Y / X / View; nothing else.
        if (onActivity) {
            if (actEmpty || actDialog.visible) return [];
            if (actPop === "ach") return achPop.focusedAch ? [{ b: "filters", t: "Search for help" }, { b: "details", t: "Make this a favorite" }, { b: "view", t: "Find a group" }] : [];
            // (Build 370: the tracker's View hint, "Turn achievement tracker
            // on / off", is gone; the tracker's row is as it was.)
            return [];
        }
        if (!onHome || createOpen || quickOpen) return [];
        if (moveOpen) return movePicked ? [{ b: "accept", t: "Confirm" }, { b: "cancel", t: "Cancel" }]
                                        : (moveList.length > 0 ? [{ b: "accept", t: "Move group" }] : []);
        if (popOpen) return popFocusedGame() ? [{ b: "menu", t: "More options" }] : [];
        var e = zone === zoneApps ? recents[list.currentIndex] : null;
        if (!e) return [];
        return e.app ? [{ b: "menu", t: "More options" }]
                     : [{ b: "details", t: "Game card" }, { b: "menu", t: "More options" }];
    }
    Column {
    id: hints

        x: (root.onProfile && root.showOpen ? showPanel.x + showPanel.width
            : root.moveOpen ? movePanel.x + movePanel.width
            : root.popOpen ? popPanel.x + popPanel.width
            : root.actPop !== "" ? actPanel.x + actPanel.width
            : panel.x + panel.width) + vpx(30)
        y: panel.y + vpx(97)            // (build 346: was vpx(34), over the page's own top row)
        width: Math.max(0, root.width - x - vpx(20))
        spacing: vpx(12)
        // Fades in with the panel rather than popping.
        opacity: root.slide
        visible: !root.custOnly

        Repeater {
        id: hintRep
            model: root.hintRows
            delegate: Row {
                spacing: vpx(12)
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: vpx(26); height: vpx(26)
                    // Menu: the theme's Start badge; A / B / X: the button
                    // help bar's controller glyphs.
                    source: modelData.b === "menu" ? "../assets/images/kb_badge_start_white.svg"
                          : modelData.b === "view" ? "../assets/images/controller/10.png"      // View (Select: button a)
                          : "../assets/images/controller/" + Utils.processButtonArt(modelData.b) + ".png"
                    sourceSize { width: Math.round(vpx(26) * 2); height: Math.round(vpx(26) * 2) }
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    // (Build 366: white in Light too. The hints sit beside the
                    // panel on the page, darkened by the scrim, never on the
                    // panel: the menu's dark ink vanished over dark art. The
                    // Guide's status and clock, over the same scrim, are
                    // white in both; the console's light Guide does the same.)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.t
                    color: "#FFFFFF"; opacity: 0.85
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(17)
                }
            }
        }
    }

    // ── More options ──────────────────────────────────────────────────────
    // Menu on a recent or a tile (build 346): the item's name, then Game
    // card (App card for an app: the same game details page) and Add to a
    // group. The Power tile (PC) uses the same pop-up for its list. Modal:
    // while it's up the drawer's own key handling defers to it entirely.
    property bool quickOpen: false
    property real quickAnchorY: 0
    property int quickIndex: 0
    property var quickApp: null          // { title, g, app } (Power: { title })
    // Start. api.keys has no binding for it, so the raw code is used — the
    // same one the virtual keyboard uses.
    property int quickMenuKey: 1048587
    // Start on a controller; the Menu (context) key on a keyboard.
    function isQuickKey(event) { return event.key === quickMenuKey || event.key === Qt.Key_Menu; }

    // "item" = More options for a recent or a tile; "power" = the Power
    // tile's list (PC).
    property string quickMode: "item"
    readonly property var powerApps: {
        var out = [], idx = appIndex, cats = categoryMap;
        for (var i = 0; i < idx.length; i++) if (cats[idx[i].pkg] === "power") out.push(idx[i]);
        // The guide's order, not A–Z: Sleep, Restart, Shut down, then the rest.
        function rank(t) {
            t = t.toLowerCase();
            if (t.indexOf("sleep") >= 0 || t.indexOf("suspend") >= 0) return 0;
            if (t.indexOf("restart") >= 0 || t.indexOf("reboot") >= 0) return 1;
            if (t.indexOf("shut") >= 0 || t.indexOf("power off") >= 0) return 2;
            return 3;
        }
        out.sort(function(a, b) { return rank(a.title) - rank(b.title); });
        return out;
    }
    readonly property var quickActions: {
        if (quickMode === "power") {
            var pw = [];
            for (var pi = 0; pi < powerApps.length; pi++)
                pw.push({ label: powerApps[pi].title, act: "launch", entry: powerApps[pi],
                          icon: "../assets/images/icon_power.svg", scale: 0.9 });
            return pw;
        }
        // A group's menu (build 347: Menu on a group header): Rename and
        // Delete group on your own groups only, Move groups on any.
        if (quickMode === "group") {
            var own = !!(quickApp && quickApp.groupKey && quickApp.groupKey.indexOf("own:") === 0), ga = [];
            if (own) ga.push({ label: "Rename", act: "grename", icon: "../assets/images/fluent/pencil.svg", scale: 0.95 });
            ga.push({ label: "Move groups", act: "gmove", icon: "", moveIcon: true });
            if (own) ga.push({ label: "Delete group", act: "gdelete", icon: "../assets/images/fluent/dismiss.svg", scale: 0.95 });
            return ga;
        }
        var app = !!(quickApp && quickApp.app);
        var out = [
            { label: app ? "App card" : "Game card", act: "card",
              // (Build 443) Game card: the Guide's own controller (its Game activity
              // tab's icon_games.svg), at 0.88: it fills more of its box than the
              // fluent icons beside it.
              icon: app ? "../assets/images/fluent/tiles.svg" : "../assets/images/icon_games.svg", scale: app ? 1.0 : 0.88 },
            { label: "Add to a group", act: "groups", sub: true,
              icon: "../assets/images/fluent/add.svg", scale: 0.95 }
        ];
        // A tile in one of your groups (build 347): take it out of the group.
        if (quickApp && quickApp.inGroup && quickApp.inGroup.indexOf("own:") === 0)
            out.push({ label: "Remove from group", act: "ungroup", icon: "../assets/images/fluent/subtract_circle.svg", scale: 0.95 });
        return out;
    }
    readonly property bool itemMenu: quickMode === "item" || quickMode === "group"

    function openItemMenu(g, anchorItem, inGroup) {
        if (!g) return;
        quickMode = "item";
        quickApp = { title: g.title || "", g: g, app: isAppEntry(g), inGroup: inGroup || "" };
        quickIndex = 0;
        // Pop-out sits beside the panel, level with the item it acts on.
        quickAnchorY = anchorItem ? anchorItem.mapToItem(root, 0, 0).y : root.height / 2;
        quickOpen = true;
    }
    // Menu on a group header (build 347).
    function openGroupMenu(gi, anchorItem) {
        var grp = popGroups[gi]; if (!grp) return;
        quickMode = "group";
        quickApp = { title: grp.name, groupKey: grp.key };
        quickIndex = 0;
        quickAnchorY = anchorItem ? anchorItem.mapToItem(root, 0, 0).y : root.height / 2;
        quickOpen = true;
    }
    function closeQuickMenu() {
        groupPickOpen = false;
        quickOpen = false;
        quickApp = null;
        quickMode = "item";
    }
    // The Power tile (PC): Sleep, Restart, Shut down… from your PC Apps file.
    function openPowerMenu() {
        if (powerApps.length === 0) return;
        quickMode = "power";
        quickApp = { title: "Power" };
        quickIndex = 0;
        var t = actionBar.mapToItem(root, 0, 0);
        quickAnchorY = t.y + actionBar.height - vpx(60) * powerApps.length;
        quickOpen = true;
    }
    function runQuickAction() {
        var a = quickActions[quickIndex];
        if (a && a.act === "launch") {
            var lg = a.entry ? a.entry.g : null;
            closeQuickMenu();
            launchItem(lg);
            return;
        }
        if (a && quickMode === "group") {
            var gk = quickApp ? quickApp.groupKey : "";
            closeQuickMenu();
            if (a.act === "gmove") { openMove(); return; }
            if (gk.indexOf("own:") !== 0) return;
            if (a.act === "grename") { openRename(gk.substring(4)); return; }
            if (a.act === "gdelete") { openDelete(gk.substring(4)); return; }
            return;
        }
        var g = quickApp ? quickApp.g : null;
        if (!a || !g) { closeQuickMenu(); return; }
        if (a.act === "ungroup") {
            var un = quickApp.inGroup;
            if (groupKeyHas(un, g)) toggleGroupKey(un, g);
            closeQuickMenu();
            refreshPop();
            return;
        }
        if (a.act === "groups") { openGroupPick(); return; }     // the menu stays up
        if (a.act === "card") { closeQuickMenu(); openCard(g); }
    }

    // ── Add to a group ────────────────────────────────────────────────────
    // Beside More options: the groups the library's Add to a group lists
    // (Go-to games, Pins, the shelf, your own), a check on the ones the
    // item is in. A adds or takes it out (theme.qml toggleGroupKey); B or
    // Left goes back to the menu.
    property bool groupPickOpen: false
    property int groupPickIndex: 0
    readonly property var groupPickKeys: {
        // (Build 373: Pins is no longer a group; it became a group of yours,
        // listed with the rest. Go-to games stays: it is the Games page.)
        var e = homeEpoch, l = ["list:goto", "shelf:playing", "shelf:next", "shelf:done"];
        var own = ownGroupNamesAll();
        for (var i = 0; i < own.length; i++) l.push("own:" + own[i]);
        return l;
    }
    function openGroupPick() { groupPickIndex = 0; groupPickOpen = true; }
    function closeGroupPick() { groupPickOpen = false; }
    // -> false when the list was full
    function runGroupPick() {
        var key = groupPickKeys[groupPickIndex], g = quickApp ? quickApp.g : null;
        if (!key || !g) return false;
        var res = toggleGroupKey(key, g);
        if (res === "full" && key.indexOf("own:") === 0) showNote(groupFullText);   // (build 376: 40 a group)
        refreshPop();
        return res !== "full" && res !== "";
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.quickOpen ? 0.3 : 0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: 120 } }
        MouseArea {
            anchors.fill: parent
            enabled: root.quickOpen
            hoverEnabled: true
            onWheel: wheel.accepted = true
            onClicked: root.closeQuickMenu()
        }
    }

    Rectangle {
    id: quickMenu

        // Xbox guide pop-out: beside the topmost panel, level with the item
        // it acts on, sliding out from behind it.
        x: (root.popOpen ? popPanel.x + popPanel.width : panel.x + panel.width) + vpx(8)
        y: Math.max(panel.y, Math.min(root.height - height - vpx(20), root.quickAnchorY - vpx(50)))
        width: vpx(320)
        height: quickCol.height + vpx(24)
        radius: vpx(6)
        color: root.colMenu
        border.width: Math.max(1, vpx(1))
        border.color: menuPal.edge
        visible: opacity > 0.001
        opacity: root.quickOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        transform: Translate {
            x: root.quickOpen ? 0 : -vpx(28)
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }

        Column {
        id: quickCol

            anchors { top: parent.top; topMargin: vpx(12); left: parent.left; right: parent.right }
            spacing: vpx(2)

            // Header: the item's name, cut with an ellipsis.
            Item {
                width: quickCol.width
                height: hdrTitle.height + (root.itemMenu ? vpx(16) : vpx(14))
                Text {
                id: hdrTitle
                    anchors { left: parent.left; leftMargin: vpx(20)
                              right: parent.right; rightMargin: vpx(20)
                              top: parent.top; topMargin: root.itemMenu ? vpx(4) : 0 }
                    text: root.quickApp ? root.quickApp.title : ""
                    color: root.ink
                    font.family: titleFont.name
                    font.pixelSize: fpx(19)
                    font.bold: !root.itemMenu
                    elide: Text.ElideRight
                }
            }

            Repeater {
            id: quickRep
                model: root.quickActions
                delegate: Item {
                    width: quickCol.width
                    height: vpx(43)
                    readonly property bool current: root.quickIndex === index

                    Rectangle {
                    id: qPlate
                        anchors {
                            fill: parent
                            leftMargin: vpx(10); rightMargin: vpx(10)
                            topMargin: vpx(1); bottomMargin: vpx(1)
                        }
                        radius: vpx(4)
                        color: parent.current ? root.colMenuSel : "transparent"
                    }
                    // The same green ring as everywhere else.
                    Loader {
                        anchors.fill: qPlate
                        active: parent.current
                        z: 2
                        sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(4); glowStrength: tileHaloLive ? 0.45 : 0 } }   // glow honours Frame glow
                    }
                    Row {
                        anchors {
                            left: parent.left; leftMargin: vpx(22)
                            right: parent.right; rightMargin: vpx(18)
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: vpx(14)

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(22); height: vpx(22)
                            Image {
                                anchors.centerIn: parent
                                visible: modelData.moveIcon !== true
                                width: vpx(20) * (modelData.scale !== undefined ? modelData.scale : 1)
                                height: width
                                source: modelData.icon
                                sourceSize { width: Math.round(width * 2); height: Math.round(width * 2) }
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                // White glyphs: dark on the Light background.
                                layer.enabled: root.lightMenu
                                layer.effect: ColorOverlay { color: root.ink }
                                opacity: 0.9
                            }
                            Loader {
                                anchors.centerIn: parent
                                width: Math.round(vpx(20)); height: width
                                active: modelData.moveIcon === true
                                sourceComponent: moveGlyph
                                opacity: 0.9
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - vpx(22) - vpx(14)
                            text: modelData.label
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(16)
                            elide: Text.ElideRight
                        }
                    }
                    // Add to a group: a chevron for the list beside it.
                    Text {
                        anchors { right: parent.right; rightMargin: vpx(24)
                                  verticalCenter: parent.verticalCenter }
                        visible: modelData.sub === true
                        text: "›"
                        color: theme.accent
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(16)
                        font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: settings.MouseHover == "Yes"
                        function hoverPick() { if (pointerMoved() && root.quickIndex !== index && !root.groupPickOpen) { root.quickIndex = index; playNav(); } }
                        onEntered: hoverPick()
                        onPositionChanged: hoverPick()   // entered can arrive before the pointer tracker updates (theme.qml pointerMoved); the next nudge counts
                        onClicked: { root.quickIndex = index; root.runQuickAction(); }
                    }
                }
            }
        }
    }

    // Add to a group: slides out to the right of the menu.
    Rectangle {
    id: groupPanel

        // Cascades from its row, the way the guide's sub-menus do.
        x: quickMenu.x + quickMenu.width + vpx(8)
        y: {
            var r = quickRep.itemAt(root.quickIndex);
            var top = r ? quickMenu.y + quickCol.y + r.y - vpx(42) : quickMenu.y;
            return Math.max(vpx(20), Math.min(root.height - height - vpx(20), top));
        }
        width: vpx(300)
        height: groupCol.height + vpx(24)
        radius: vpx(6)
        color: root.colMenu
        border.width: Math.max(1, vpx(1))
        border.color: menuPal.edge
        visible: opacity > 0.001
        opacity: root.groupPickOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        transform: Translate {
            x: root.groupPickOpen ? 0 : -vpx(24)
            Behavior on x { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
        }

        Column {
        id: groupCol

            anchors { top: parent.top; topMargin: vpx(12); left: parent.left; right: parent.right }
            spacing: vpx(2)

            Text {
                x: vpx(20)
                height: vpx(30)
                verticalAlignment: Text.AlignVCenter
                text: "Add to a group"
                color: theme.accent
                font.family: subtitleFont.name
                font.pixelSize: fpx(15)
                font.bold: true
            }

            Repeater {
                model: root.groupPickKeys
                delegate: Item {
                    width: groupCol.width
                    height: vpx(43)
                    readonly property bool current: root.groupPickIndex === index
                    readonly property bool chosen: { var e = homeEpoch; return root.quickApp && root.quickApp.g ? groupKeyHas(modelData, root.quickApp.g) : false; }

                    Rectangle {
                    id: gPlate
                        anchors { fill: parent; leftMargin: vpx(10); rightMargin: vpx(10)
                                  topMargin: vpx(1); bottomMargin: vpx(1) }
                        radius: vpx(4)
                        color: parent.current ? root.colMenuSel : "transparent"
                    }
                    Loader {
                        anchors.fill: gPlate
                        active: parent.current
                        z: 2
                        sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(4); glowStrength: tileHaloLive ? 0.45 : 0 } }   // glow honours Frame glow
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(22)
                                  right: parent.right; rightMargin: vpx(52)
                                  verticalCenter: parent.verticalCenter }
                        text: homeGroupName(modelData)
                        color: root.ink
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(16)
                        elide: Text.ElideRight
                    }
                    // The check: an SVG in your color (Android's fonts have no ✓).
                    Image {
                        anchors { right: parent.right; rightMargin: vpx(24)
                                  verticalCenter: parent.verticalCenter }
                        visible: parent.chosen
                        width: vpx(18); height: width
                        source: "../assets/images/fluent/checkmark.svg"
                        sourceSize: Qt.size(vpx(36), vpx(36)); smooth: true
                        layer.enabled: true
                        layer.effect: ColorOverlay { color: theme.accent }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.groupPickIndex = index; if (root.runGroupPick()) playToggle(); else playBack(); }
                    }
                }
            }
        }
    }

    // ── Create new group (build 346) ──────────────────────────────────────
    // A dark box over everything, the name field, the counter, and the
    // theme's keyboard docked under them.
    Item {
    id: createLayer
        anchors.fill: parent
        visible: root.createOpen

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: 0.5
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onWheel: wheel.accepted = true
                onClicked: { playBack(); root.closeCreate(); }
            }
        }

        Rectangle {
        id: createBox
            readonly property real pad: vpx(15)
            width: Math.max(vpx(673), createKb.width + pad * 2)
            height: createKb.y + createKb.height + pad
            anchors.horizontalCenter: parent.horizontalCenter
            y: vpx(201)
            radius: vpx(4)
            // The keyboard's own panel colour (Global/VirtualKeyboard.qml).
            color: menuPal.light ? "#E8E8E8" : "#0D0D0D"
            MouseArea { anchors.fill: parent }        // a click in the box stays in it

            Text {
            id: createTitle
                x: createBox.pad; y: vpx(11)
                text: root.createFrom !== "" ? "Rename group" : "Create new group"
                color: root.ink
                font.family: subtitleFont.name
                font.pixelSize: fpx(21)
            }
            Rectangle {
            id: createField
                x: createBox.pad
                y: createTitle.y + createTitle.height + vpx(7)
                width: createBox.width - createBox.pad * 2
                height: vpx(32)
                color: "#FFFFFF"
                border.width: vpx(2)
                border.color: theme.accent
                clip: true
                // The selection: the whole name, in your colour.
                Rectangle {
                    visible: root.createSel && root.createText !== ""
                    x: vpx(6)
                    anchors.verticalCenter: parent.verticalCenter
                    width: createName.implicitWidth + vpx(3)
                    height: createName.implicitHeight
                    color: theme.accent
                }
                Text {
                id: createName
                    x: vpx(8)
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.createText
                    color: "#1A1A1A"
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(17)
                }
                TextMetrics {
                id: createCaretAt
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(17)
                    text: root.createText.slice(0, createKb.item ? createKb.item.caret : root.createText.length)
                }
                Rectangle {
                    visible: !root.createSel
                    x: vpx(8) + createCaretAt.advanceWidth
                    anchors.verticalCenter: parent.verticalCenter
                    width: vpx(2); height: createName.implicitHeight
                    color: "#1A1A1A"
                }
            }
            Text {
            id: createNote
                anchors { left: createField.left; right: createCount.left; rightMargin: vpx(16) }
                y: createField.y + createField.height + vpx(4)
                visible: root.createProblem !== ""
                text: root.createProblem === "taken" ? "A group already has this name." : "Type a name for the group."
                color: menuPal.dim
                font.family: subtitleFont.name
                font.pixelSize: fpx(13)
                elide: Text.ElideRight
            }
            Text {
            id: createCount
                anchors.right: createField.right
                y: createField.y + createField.height + vpx(4)
                text: root.createText.length + "/" + root.createMax
                color: menuPal.dim
                font.family: subtitleFont.name
                font.pixelSize: fpx(13)
            }
            Loader {
            id: createKb
                active: root.createOpen
                x: (createBox.width - width) / 2
                y: createCount.y + createCount.height + vpx(10)
                onLoaded: item.forceActiveFocus()
                sourceComponent: Component {
                    VirtualKeyboard {
                        text: root.createText
                        showTextField: false
                        panelOpacity: 0
                        onTextEdited: root.createEdited(newText)
                        onAccepted: root.confirmCreate()
                        onCancelled: root.closeCreate()
                        // Moving the caret (LB / RB) drops the selection.
                        onCaretChanged: if (root.createSel && caret !== root.createText.length) root.createSel = false
                    }
                }
            }
        }
    }

    // ── Discord pop-out (build 375) ───────────────────────────────────────
    // The Guide's pop-out (build 349's slide and dim), its header the
    // Discord mark and "Discord". The theme has no Discord sign-in, so it
    // only ever holds the console's "Link your account to Discord" dialog
    // (below, in Delete group's confirmation look).
    GuidePanel {
    id: dscPanel
        x: panel.x + root.popInset
        y: panel.y
        width: root.panelWidth
        height: root.height - y + radius
        t: root.dscT * root.slide
        Row {
            x: vpx(19); y: -vpx(50) + vpx(12)
            spacing: vpx(10)
            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(vpx(26)); height: width
                source: root.dscOpen || root.dscT > 0 ? sourceLogos.url("discord") : ""
                sourceSize: Qt.size(Math.round(vpx(52)), Math.round(vpx(52)))
                fillMode: Image.PreserveAspectFit
                smooth: true
                layer.enabled: root.lightMenu && visible
                layer.effect: ColorOverlay { color: root.ink }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "Discord"; color: menuPal.ink; font.family: titleFont.name; font.pixelSize: fpx(22) }
        }
    }

    // ── Delete group: the confirmation (build 347) ────────────────────────
    // The library's Remove confirmation, as it draws it (full width).
    Item {
    id: delLayer
        anchors.fill: parent
        visible: root.delOpen
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.6
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: { playBack(); root.closeDelete(); } } }
        Rectangle {
            x: 0; width: parent.width
            y: vpx(90); height: parent.height - vpx(180)
            color: menuPal.light ? "#F2F2F2" : "#262626"
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            Text {
            id: delTitle
                x: vpx(92); y: vpx(58); width: parent.width - vpx(184)
                text: "You're about to delete " + root.delName
                elide: Text.ElideRight
                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(36)
            }
            Text {
                x: delTitle.x; anchors { top: delTitle.bottom; topMargin: vpx(14) }
                width: delTitle.width; wrapMode: Text.WordWrap
                text: "The group goes. Its games stay in your library."
                color: menuPal.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            Row {
                x: delTitle.x; anchors { bottom: parent.bottom; bottomMargin: vpx(52) }
                spacing: vpx(8)
                Repeater {
                    model: ["DELETE GROUP", "CANCEL"]
                    delegate: Rectangle {
                        readonly property bool cur: index === root.delPick
                        width: Math.max(vpx(200), delBtnText.implicitWidth + vpx(56)); height: vpx(62)
                        color: cur ? (menuPal.light ? "#FFFFFF" : "#3C3C3C") : (menuPal.light ? "#E2E2E2" : "#333333")
                        // The frame RAFocus draws there (RetroAchievements/RAFocus.qml).
                        Loader { anchors.fill: parent; active: parent.cur; z: 5
                                 sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(4); glowStrength: tileHaloLive ? 0.45 : 0 } } }
                        Text {
                        id: delBtnText
                            anchors.centerIn: parent
                            text: modelData
                            color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(15); font.bold: true
                        }
                        MouseArea { anchors.fill: parent; onClicked: { root.delPick = index; if (index === 0) { playAccept(); root.confirmDelete(); } else { playBack(); root.closeDelete(); } } }
                    }
                }
            }
        }
    }

    // ── Link your account to Discord (build 375) ──────────────────────────
    // The console's dialog (PC17), drawn as Delete group's confirmation:
    // GO TO SETTINGS (in your colour, focused) opens Settings › Account ›
    // Discord; CANCEL or B closes it and the pop-out.
    Item {
        anchors.fill: parent
        visible: root.dscDlg && root.dscOpen
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.6
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: { playBack(); root.closeDsc(); } } }
        Rectangle {
            x: 0; width: parent.width
            y: vpx(90); height: parent.height - vpx(180)
            color: menuPal.light ? "#F2F2F2" : "#262626"
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            Text {
            id: dscTitle
                x: vpx(92); y: vpx(58); width: parent.width - vpx(184)
                text: "Link your account to Discord"
                elide: Text.ElideRight
                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(36)
            }
            Text {
                x: dscTitle.x; anchors { top: dscTitle.bottom; topMargin: vpx(14) }
                width: dscTitle.width; wrapMode: Text.WordWrap
                text: "You need to do this to hang out with Discord friends on this device. Go to your account settings to get started."
                color: menuPal.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            Row {
                x: dscTitle.x; anchors { bottom: parent.bottom; bottomMargin: vpx(52) }
                spacing: vpx(8)
                Repeater {
                    model: ["GO TO SETTINGS", "CANCEL"]
                    delegate: Rectangle {
                        readonly property bool cur: index === root.dscPick
                        width: Math.max(vpx(200), dscBtnText.implicitWidth + vpx(56)); height: vpx(62)
                        color: index === 0 ? theme.accent
                             : cur ? (menuPal.light ? "#FFFFFF" : "#3C3C3C") : (menuPal.light ? "#E2E2E2" : "#333333")
                        Loader { anchors.fill: parent; active: parent.cur; z: 5
                                 sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(4); glowStrength: tileHaloLive ? 0.45 : 0 } } }
                        Text {
                        id: dscBtnText
                            anchors.centerIn: parent
                            text: modelData
                            color: index === 0 ? "#FFFFFF" : menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(15); font.bold: true
                        }
                        MouseArea { anchors.fill: parent; onClicked: { root.dscPick = index; if (index === 0) { playAccept(); root.dscSettings(); } else { playBack(); root.closeDsc(); } } }
                    }
                }
            }
        }
    }

    // ── "Coming soon" (build 358) ─────────────────────────────────────────
    // What isn't built yet says so while it's focused, in the Home tiles'
    // tooltip (build 353: the same fill, outline, radius, font and padding;
    // shown at once, as those are). A row in a Guide list: beside the panel
    // in front, level with the row, its pointer on the left aimed at the
    // row's centre (the console's, P01 / P03: the tip 36 px right of the
    // panel). The badge detail's Hide from profile: above it, pointing
    // down, as the tiles'. Gone as soon as the focus moves or the Guide
    // closes. A on what it marks does nothing.
    //   Game activity: Looking for Group, Events; Achievements' tracker
    //   switch and gear. Profile & system: Sign out, Power (without the
    //   power menu API); the card's My subscriptions, Cloud playtime,
    //   My Rewards, Appear online; Who are you?'s Add guest, Add new; the
    //   Badge showcase's X / View; the badge detail's Hide from profile.
    readonly property var soonSpot: {
        if (!open || slide < 0.999 || custOpen) return null;
        var gap = vpx(24);
        if (onActivity) {
            if (actEmpty || actDialog.visible) return null;
            if (actPop === "" && (actRow === 4 || actRow === 5))
                return { x: panel.x + panel.width + gap, y: actTabRowY(actRow) + actTab.rowH / 2, d: "left" };
            if (actPop === "ach" && actT > 0.999 && achPop.at === -2 && !achPop.sortOpen && achPop.sortAnchor) {
                var c = achPop.col, p = achPop.sortAnchor.mapToItem(root, 0, 0);
                return { x: actPanel.x + actPanel.width + gap, y: p.y - vpx(24), d: "left" };
            }
            return null;
        }
        if (onParties) {
            if (dscOpen || !prtTab.visible) return null;
            return { x: panel.x + panel.width + gap, y: panel.y + prtTab.rowsTop + prtRowTop(prtRow) + prtRows[prtRow].h / 2, d: "left",
                     t: prtRows[prtRow].k === "discord" ? "Experimental" : "" };
        }
        if (onPeople) {
            if (pplPop === "friends") return pplCardOpen && pplCardT > 0.999 && pplCardItem.item
                ? { x: pplCardPanel.x + pplCardPanel.width + gap, y: pplCardPanel.y + vpx(50) + pplCardItem.item.rowMid(pplCardRow), d: "left" } : null;
            if (pplPop === "requests") return pplReqRow >= 1 && pplReqItem.item
                ? { x: pplPanel.x + pplPanel.width + gap, y: pplPanel.y + vpx(50) + pplReqItem.item.rowMid(pplReqRow), d: "left" } : null;
            return pplTab.visible && pplRowSoon(pplRow)
                ? { x: panel.x + panel.width + gap, y: panel.y + pplTab.rowsTop + pplRowTop(pplRow) + pplRowH(pplRow) / 2, d: "left" } : null;
        }
        if (onCapture) return capTab.visible
            ? { x: panel.x + panel.width + gap, y: panel.y + capTab.rowsTop + (capRow + 0.5) * capTab.rowH, d: "left" } : null;
        if (!onProfile) return null;
        if (detailOpen) return detailO > 0.999 && detailRow === 0
            ? { x: detailX + detailW - detailColW / 2, y: detailY + vpx(232) - vpx(74 * 2 / 3) / 2, d: "down" } : null;
        if (showOpen) {
            if (showHint === "" || showT < 0.999) return null;
            var it = hintRep.itemAt(showHint === "x" ? 0 : 1);
            return it ? { x: hints.x + it.width + gap, y: hints.y + it.y + it.height / 2, d: "left" } : null;
        }
        if (profPop === "card") return profT > 0.999 && cardRow >= 0 && cardRows[cardRow].soon
            ? { x: cardPanel.x + cardPanel.width + gap, y: cardPanel.y + cardRowsTop + (cardRow + 0.5) * cardPitch, d: "left" } : null;
        if (profPop === "who") return profT > 0.999 && whoRow >= 1
            ? { x: cardPanel.x + cardPanel.width + gap, y: whoRowY(whoRow), d: "left" } : null;
        var r = profRows[profRow];
        return r && r.soon ? { x: panel.x + panel.width + gap, y: panel.y + profTab.rowsTop + profRowTop(profRow) + profRowHeight(profRow) / 2, d: "left" } : null;
    }
    Item {
    id: soonTip
        readonly property var s: root.soonSpot
        readonly property bool side: !!s && s.d === "left"
        visible: !!s
        z: 100
        readonly property real point: vpx(5)
        readonly property real bodyW: Math.ceil(soonText.implicitWidth + vpx(16))
        readonly property real bodyH: Math.ceil(soonText.implicitHeight + vpx(8))
        width: side ? bodyW + point : bodyW
        height: side ? bodyH : bodyH + point
        x: !s ? 0 : side ? Math.round(Math.min(root.width - width - vpx(4), s.x))
                         : Math.round(Math.max(vpx(4), Math.min(root.width - width - vpx(4), s.x - width / 2)))
        y: !s ? 0 : side ? Math.round(Math.max(vpx(4), Math.min(root.height - height - vpx(4), s.y - height / 2)))
                         : Math.round(s.y - height - vpx(3))
        Canvas {
            anchors.fill: parent
            // Where the pointer is aimed, from the tooltip's own corner.
            readonly property real aim: !soonTip.s ? 0 : soonTip.side ? soonTip.s.y - soonTip.y : soonTip.s.x - soonTip.x
            readonly property bool side: soonTip.side
            onAimChanged: requestPaint()
            onSideChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"), lw = Math.max(1, Math.round(vpx(1)));
                var h = lw / 2, r = vpx(3), p = soonTip.point;
                c.reset();
                c.beginPath();
                if (side) {
                    // The body right of the pointer; the pointer on its left edge.
                    var l = p + h, w = width - h, b = height - h, q = Math.max(h + r + p, Math.min(b - r - p, aim));
                    c.moveTo(l + r, h);
                    c.lineTo(w - r, h); c.quadraticCurveTo(w, h, w, h + r);
                    c.lineTo(w, b - r); c.quadraticCurveTo(w, b, w - r, b);
                    c.lineTo(l + r, b); c.quadraticCurveTo(l, b, l, b - r);
                    c.lineTo(l, q + p); c.lineTo(h, q); c.lineTo(l, q - p);
                    c.lineTo(l, h + r); c.quadraticCurveTo(l, h, l + r, h);
                } else {
                    // Build 353's: the pointer under the body.
                    var w2 = width - h, b2 = soonTip.bodyH - h, q2 = Math.max(r + p, Math.min(w2 - r - p, aim));
                    c.moveTo(h + r, h);
                    c.lineTo(w2 - r, h); c.quadraticCurveTo(w2, h, w2, h + r);
                    c.lineTo(w2, b2 - r); c.quadraticCurveTo(w2, b2, w2 - r, b2);
                    c.lineTo(q2 + p, b2); c.lineTo(q2, b2 + p); c.lineTo(q2 - p, b2);
                    c.lineTo(h + r, b2); c.quadraticCurveTo(h, b2, h, b2 - r);
                    c.lineTo(h, h + r); c.quadraticCurveTo(h, h, h + r, h);
                }
                c.closePath();
                c.fillStyle = "#1E1E1E";
                c.fill();
                c.lineWidth = lw;
                c.strokeStyle = "#FFFFFF";
                c.stroke();
            }
        }
        Text {
        id: soonText
            x: soonTip.side ? soonTip.point + vpx(8) : vpx(8); y: vpx(4)
            text: soonTip.s && soonTip.s.t ? soonTip.s.t : "Coming soon"   // (build 375: Discord says "Experimental")
            color: "#FFFFFF"
            font.family: subtitleFont.name
            font.pixelSize: fpx(14)
        }
    }

    // The achievement tracker's settings (build 350): over everything.
    GuideTrackerDialog {
    id: actDialog
        ad: actData
    }

    // ── Customize the guide (build 365) ───────────────────────────────────
    // Over everything, the Guide unchanged behind it. Sizes: E's console
    // footage at 1080p (C02), cp(px) in the theme's 720p vpx.
    Loader {
    id: custLoader
        anchors.fill: parent
        z: 50
        active: root.custOpen
        sourceComponent: Item {
        id: cust
            function cp(n) { return vpx(n * 2 / 3); }
            readonly property bool light: menuPal.light
            // Everything behind it, dark (the Guide to about 10/255).
            Rectangle {
                anchors.fill: parent
                color: "#000000"
                opacity: 0.8
                MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            }
            // The band: full width, y 130 to 946.
            Rectangle {
            id: band
                y: cust.cp(130)
                width: parent.width; height: cust.cp(816)
                color: menuPal.panel
                MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
                // Its foot: the accent fade (the Guide's, with Highlight my color).
                Rectangle {
                id: custFade
                    visible: root.guideHighlight
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: cust.cp(106)
                    readonly property color acc: theme.accent
                    readonly property real peak: cust.light ? 0.40 : 0.58
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(custFade.acc.r, custFade.acc.g, custFade.acc.b, 0) }
                        GradientStop { position: 1.0; color: Qt.rgba(custFade.acc.r, custFade.acc.g, custFade.acc.b, custFade.peak) }
                    }
                }
            }
            Text {
                x: cust.cp(141)
                // (cap height 209 to 268)
                y: cust.cp(238) - height / 2
                text: "Customize the guide"
                color: menuPal.ink
                font.family: titleFont.name
                // (The theme's Bold face runs wider than the console's: sized
                // between its cap height and its width.)
                font.pixelSize: fpx(46)
            }
            // The tiles: one per tab, its icon as the Guide's strip draws it.
            // A tile keeps its tab; its slot moves (the slide).
            Repeater {
                model: root.guideTabsBuiltin
                delegate: Item {
                id: tile
                    readonly property int slot: root.custOrder.indexOf(modelData.key)
                    readonly property bool cur: root.custZone === 0 && root.custSlot === slot
                    readonly property bool lifted: cur && root.custPicked
                    width: cust.cp(234); height: width
                    x: cust.cp(254 + 284 * slot) - width / 2
                    y: cust.cp(443) - height / 2
                    z: lifted ? 2 : 1
                    Behavior on x { enabled: !root.custNoAnim; NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                    scale: lifted ? 282 / 234 : 1
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Rectangle {
                        anchors.fill: parent
                        visible: tile.cur
                        radius: vpx(4)
                        color: menuPal.cardSel
                        border.width: vpx(2); border.color: theme.accent
                        AccentHalo { active: tile.cur; targetRadius: parent.radius }
                    }
                    readonly property real iconSize: Math.round(cust.cp(63) * (modelData.scale !== undefined ? modelData.scale : 1))
                    readonly property bool pic: modelData.key === "profile" && root.profAvatar !== ""
                    // (icon centre 33 px above the tile's)
                    Item {
                        visible: tile.pic
                        width: tile.iconSize; height: width
                        x: (tile.width - width) / 2; y: tile.height / 2 - cust.cp(33) - height / 2
                        Image {
                        id: custPic
                            anchors.fill: parent
                            source: parent.visible ? root.profAvatar : ""
                            sourceSize { width: Math.round(width * 2); height: Math.round(height * 2) }
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true
                            layer.enabled: parent.visible
                            layer.smooth: true
                            layer.effect: OpacityMask { maskSource: Rectangle { width: custPic.width; height: custPic.height; radius: width / 2 } }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            border.width: Math.max(1, Math.round(vpx(1)))
                            border.color: root.ink
                            opacity: 0.6
                        }
                    }
                    Image {
                        visible: !tile.pic
                        width: tile.iconSize; height: width
                        x: (tile.width - width) / 2; y: tile.height / 2 - cust.cp(33) - height / 2
                        source: modelData.icon
                        sourceSize { width: Math.round(width * 2); height: Math.round(width * 2) }
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        // White glyphs: dark on the light menu.
                        layer.enabled: cust.light
                        layer.effect: ColorOverlay { color: root.ink }
                    }
                    // The name, focused only (cap 497 to 512).
                    Text {
                        visible: tile.cur
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: tile.height / 2 + cust.cp(62) - height / 2
                        text: modelData.label
                        color: root.ink
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(14)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (!root.custPicked && !tile.cur) { root.custZone = 0; root.custSlot = tile.slot; playNav(); }
                    }
                }
            }
            // Highlight my color in the Guide: box at x157, y624 to 652; the
            // focus x134 to 588, y602 to 671.
            Rectangle {
            id: checkRow
                readonly property bool cur: root.custZone === 1
                x: cust.cp(134); y: cust.cp(602)
                width: cust.cp(454); height: cust.cp(69)
                radius: vpx(4)
                color: cur ? (cust.light ? menuPal.cardSel : "#383838") : "transparent"
                border.width: cur ? vpx(2) : 0; border.color: theme.accent
                AccentHalo { active: checkRow.cur; targetRadius: parent.radius }
                Rectangle {
                id: box
                    x: cust.cp(23); anchors.verticalCenter: parent.verticalCenter
                    width: cust.cp(28); height: width
                    radius: vpx(2)
                    color: "transparent"
                    border.width: Math.max(1, vpx(1.5)); border.color: root.ink
                    Image {
                        anchors.centerIn: parent
                        visible: root.guideHighlight
                        width: parent.width * 0.78; height: width
                        source: "../assets/images/fluent/" + (cust.light ? "checkmark_dark" : "checkmark") + ".svg"
                        sourceSize: Qt.size(vpx(36), vpx(36))
                        smooth: true
                    }
                }
                Text {
                    anchors { left: box.right; leftMargin: cust.cp(17); verticalCenter: parent.verticalCenter }
                    text: "Highlight my color in the Guide"
                    color: root.ink
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(16)
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: if (!root.custPicked) { root.custZone = 1; playToggle(); root.custToggleHighlight(); }
                }
            }
            // Close and Reset to default: 310 x 92 at x141 / 468, y750.
            Repeater {
                model: ["CLOSE", "RESET TO DEFAULT"]
                delegate: Rectangle {
                id: btn
                    readonly property bool cur: root.custZone === 2 && root.custBtn === index
                    x: cust.cp(141 + index * 327); y: cust.cp(750)
                    width: cust.cp(310); height: cust.cp(92)
                    radius: vpx(4)
                    color: cur ? (cust.light ? menuPal.cardSel : "#3E3E3E") : (cust.light ? menuPal.plate : "#292929")
                    border.width: cur ? vpx(2) : 0; border.color: theme.accent
                    AccentHalo { active: btn.cur; targetRadius: parent.radius }
                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        color: root.ink
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(16)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (!root.custPicked) { root.custZone = 2; root.custBtn = index; root.custAccept(); }
                    }
                }
            }
            // The hint, bottom right (right edge x1796, centre y793): A Move
            // on a tile; A Confirm  B Cancel while one is picked up; nothing
            // on the check box and buttons (as the Guide's other pop-outs).
            Row {
                anchors { right: parent.right; rightMargin: parent.width - cust.cp(1796) }
                y: cust.cp(793) - height / 2
                spacing: vpx(20)
                Repeater {
                    model: root.custZone !== 0 ? [] : root.custPicked ? [{ b: "accept", t: "Confirm" }, { b: "cancel", t: "Cancel" }] : [{ b: "accept", t: "Move" }]
                    delegate: Row {
                        spacing: vpx(12)
                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(26); height: vpx(26)
                            source: "../assets/images/controller/" + Utils.processButtonArt(modelData.b) + ".png"
                            sourceSize { width: Math.round(vpx(26) * 2); height: Math.round(vpx(26) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.t
                            color: root.ink; opacity: 0.85
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                        }
                    }
                }
            }
        }
    }

    // ── Game activity's keys (build 350) ──────────────────────────────────
    // The D-pad: true when it was Game activity's to take (the sound is
    // played here).
    function actKey(dir) {
        if (!onActivity) return false;
        if (actEmpty) return true;                        // the empty message: nothing to move in
        var moved = false;
        if (actDialog.visible) {
            moved = dir === "up" ? actDialog.up() : dir === "down" ? actDialog.down() : actDialog.side(dir === "left" ? -1 : 1);
        } else if (actPop === "ach") {
            moved = dir === "up" ? achPop.up() : dir === "down" ? achPop.down() : achPop.side(dir === "left" ? -1 : 1);
        } else if (actPop === "recent") {
            if (dir === "up" && recentPick > 0) { recentPick--; moved = true; }
            else if (dir === "down" && recentPick < 1) { recentPick++; moved = true; }
        } else if (actPop === "") {
            if (dir === "up" && actRow > 0) { actRow--; moved = true; }        // no wrap
            else if (dir === "down" && actRow < 6) { actRow++; moved = true; }
        }
        if (moved) playNav();
        return true;
    }
    // LT (top) / RT (bottom) on a Guide tab (build 368): the tab's first /
    // last item, in one move (Home: Home, or the action bar's first tile,
    // Notifications, where Down off the last row lands; Profile & system:
    // its first / last row; Game activity: Achievements / Go to official
    // club). A tab with nothing to focus (People, Parties & chats, Game
    // activity's empty message) takes them and does nothing. Pop-outs and
    // overlays keep their own keys (false: not taken here).
    function guideTrigger(top) {
        if (createOpen || delOpen || quickOpen || moveOpen || popOpen) return false;
        if (onPeople && pplPop !== "") return false;              // (the pop-out's own: pplPressed)
        if (onParties && dscOpen) return false;                    // (prtPressed takes them)
        var moved = false;
        if (onActivity) {
            if (actDialog.visible || actPop !== "") return false;
            if (!actEmpty) { var t = top ? 0 : 6; if (actRow !== t) { actRow = t; moved = true; } }
        } else if (onProfile) {
            if (detailOpen || showOpen || profPop !== "") return false;
            var p = top ? 0 : profRows.length - 1;
            if (profRow !== p) { profRow = p; moved = true; }
        } else if (onParties) {
            var pq = top ? 0 : prtRows.length - 1;
            if (prtRow !== pq) { prtRow = pq; moved = true; }
        } else if (onPeople) {
            var pr = top ? 0 : pplRows.length - 1;
            if (pplRow !== pr) { pplRow = pr; moved = true; }
        } else if (onCapture) {
            var c = top ? 0 : capRows.length - 1;
            if (capRow !== c) { capRow = c; moved = true; }
        } else if (onHome) {
            if (top) {
                if (zone !== zoneNav || navIndex !== 0) { zone = zoneNav; navIndex = 0; moved = true; }
            } else if (zone !== zoneActions) {
                zone = zoneActions; actionIndex = 0; moved = true;
            }
        }
        if (moved) playNav();
        return true;
    }
    // Every other key on Game activity: true when taken.
    function actPressed(event) {
        var view = event.key === 1048586;                 // View (Select)
        if (actDialog.visible) {
            event.accepted = true;
            if (api.keys.isAccept(event)) {
                var r = actDialog.accept();
                if (r === "chose") playToggle(); else if (r !== "") playAccept();
            } else if (api.keys.isCancel(event)) { playBack(); actDialog.back(); }
            return true;
        }
        if (actPop !== "") {
            event.accepted = true;
            if (api.keys.isCancel(event)) {
                if (actPop === "ach" && achPop.back()) { playBack(); return true; }   // the sort list closes
                playBack(); closeAct(); return true;
            }
            if (actPop === "ach") {
                if (api.keys.isAccept(event)) {
                    var a = achPop.accept();
                    // The tracker's switch and gear: "Coming soon", a tooltip
                    // while focused; A does nothing (build 358; the switch's
                    // saved state and the settings dialog stay in the code,
                    // unreachable from here).
                    if (a === "toggle" || a === "gear") {}
                    else if (a === "sortOpen") playAccept();
                    else if (a === "sort" || a === "lock") playToggle();
                    // the Mythic tile, an achievement: placeholders
                } else if (api.keys.isFilters(event) && achPop.focusedAch) {
                    actTips();                            // Y: the tips, when there are some
                }
                // X (Make this a favorite) and View (Find a group): placeholders.
                return true;
            }
            if (actPop === "recent" && api.keys.isAccept(event) && recentPick === 0) actAllAchievements();
            return true;                                  // LB / RB, Menu: nothing while a pop-out is up
        }
        // The tab.
        if (actEmpty) {                                   // the empty message: A and View do nothing
            if (api.keys.isAccept(event) || view) { event.accepted = true; return true; }
            return false;
        }
        if (api.keys.isAccept(event)) { event.accepted = true; actAccept(); return true; }
        if (view && actRow === 0) { event.accepted = true; playToggle(); trackerToggle(); return true; }
        return false;                                     // B, LB / RB, View elsewhere: as on the other tabs
    }

    // ── Navigation ────────────────────────────────────────────────────────
    // Vertical moves cross zones. Up from the first recent goes back to the
    // nav rows; Down past the last drops into the action bar.
    Keys.onUpPressed: {
        event.accepted = true;
        if (custOpen) { custKey("up"); return; }
        if (notifOpen) { if (notifPop.step(-1)) playNav(); return; }
        if (actKey("up")) return;
        if (profKey("up")) return;
        if (capKey("up")) return;
        if (pplKey("up")) return;
        if (prtKey("up")) return;
        if (createOpen) return;
        if (delOpen) return;
        if (quickOpen) {
            if (groupPickOpen) { if (groupPickIndex > 0) { groupPickIndex--; playNav(); } return; }
            if (quickIndex > 0) { quickIndex--; playNav(); }
            return;
        }
        if (moveOpen) { if (moveStep(-1)) playNav(); return; }
        if (popOpen)  { if (popMove(-1)) playNav(); return; }
        if (!onHome) return;                 // an empty tab: nothing to move in
        if (zone === zoneActions) {
            if (appCount > 0) { zone = zoneApps; list.currentIndex = list.count - 1; }
            else { zone = zoneNav; navIndex = navItems.length - 1; }
            playNav();
            return;
        }
        if (zone === zoneApps) {
            if (list.currentIndex > 0) list.currentIndex--;
            else { zone = zoneNav; navIndex = navItems.length - 1; }
            playNav();
            return;
        }
        if (zone === zoneNav) {
            if (navIndex > 0) { navIndex--; playNav(); }
            return;
        }
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (custOpen) { custKey("down"); return; }
        if (notifOpen) { if (notifPop.step(1)) playNav(); return; }
        if (actKey("down")) return;
        if (profKey("down")) return;
        if (capKey("down")) return;
        if (pplKey("down")) return;
        if (prtKey("down")) return;
        if (createOpen) return;
        if (delOpen) return;
        if (quickOpen) {
            if (groupPickOpen) { if (groupPickIndex < groupPickKeys.length - 1) { groupPickIndex++; playNav(); } return; }
            if (quickIndex < quickActions.length - 1) { quickIndex++; playNav(); }
            return;
        }
        if (moveOpen) { if (moveStep(1)) playNav(); return; }
        if (popOpen)  { if (popMove(1)) playNav(); return; }
        if (!onHome) return;
        if (zone === zoneTabs) { zone = zoneNav; navIndex = 0; playNav(); return; }
        if (zone === zoneNav) {
            if (navIndex < navItems.length - 1) { navIndex++; playNav(); return; }
            if (appCount > 0) { zone = zoneApps; list.currentIndex = 0; }
            else zone = zoneActions;
            playNav();
            return;
        }
        if (zone === zoneActions) return;      // bottom of the panel
        // Past the last recent, drop into the action bar; Up comes back.
        if (list.currentIndex < list.count - 1) { list.currentIndex++; playNav(); return; }
        zone = zoneActions;
        actionIndex = 0;
        playNav();
    }

    // Left / Right: the action bar, the pop-out's tiles, More options' Add
    // to a group (in and out). The recents are one column.
    Keys.onLeftPressed: {
        event.accepted = true;
        if (custOpen) { custKey("left"); return; }
        if (notifOpen) return;
        if (actKey("left")) return;
        if (profKey("left")) return;
        if (onPeople && pplPop === "requests") { pplKey("left"); return; }
        if (onParties && dscOpen) { prtKey("left"); return; }
        if (createOpen) return;
        if (delOpen) { if (delPick > 0) { delPick--; playNav(); } return; }
        if (quickOpen) {
            if (groupPickOpen) { playBack(); closeGroupPick(); }      // back to the menu
            return;
        }
        if (moveOpen) return;
        if (popOpen) { if (popSide(-1)) playNav(); return; }
        if (!onHome) return;
        if (zone === zoneActions) {
            if (actionIndex > 0) { actionIndex--; playNav(); }
            return;
        }
    }
    Keys.onRightPressed: {
        event.accepted = true;
        if (custOpen) { custKey("right"); return; }
        if (notifOpen) return;
        if (actKey("right")) return;
        if (profKey("right")) return;
        if (onPeople && pplPop === "requests") { pplKey("right"); return; }
        if (onParties && dscOpen) { prtKey("right"); return; }
        if (createOpen) return;
        if (delOpen) { if (delPick < 1) { delPick++; playNav(); } return; }
        if (quickOpen) {
            var qa = quickActions[quickIndex];
            if (!groupPickOpen && qa && qa.sub === true) { playNav(); openGroupPick(); }
            return;
        }
        if (moveOpen) return;
        if (popOpen) { if (popSide(1)) playNav(); return; }
        if (!onHome) return;
        if (zone === zoneActions) {
            if (actionIndex < actions.length - 1) { actionIndex++; playNav(); }
            return;
        }
    }

    Keys.onPressed: {
        // Create new group: the keyboard has focus; anything it passes up
        // stops here.
        if (createOpen) { event.accepted = true; return; }
        // Customize the guide (build 365): every key is its own.
        if (custOpen) { custPressed(event); return; }
        if (event.isAutoRepeat) return;

        // Notifications (build 353): B closes; LB / RB 10 cards, LT / RT
        // the first / last; A (a card) nothing yet. It takes every key.
        if (notifOpen) {
            event.accepted = true;
            if (api.keys.isCancel(event)) { playBack(); closeNotif(); }
            else if (api.keys.isPrevPage(event)) { if (notifPop.step(-10)) playNav(); }
            else if (api.keys.isNextPage(event)) { if (notifPop.step(10)) playNav(); }
            else if (api.keys.isPageUp(event))   { if (notifPop.step(-1000)) playNav(); }
            else if (api.keys.isPageDown(event)) { if (notifPop.step(1000)) playNav(); }
            return;
        }

        // LT / RT on a Guide tab (build 368): straight to its first / last
        // item (Home: Home / the Notifications tile), never row by row.
        if ((api.keys.isPageUp(event) || api.keys.isPageDown(event)) && guideTrigger(api.keys.isPageUp(event))) {
            event.accepted = true;
            return;
        }

        // Game activity (build 350): its tab, pop-outs and the tracker's
        // settings.
        if (onActivity && actPressed(event)) return;

        // Profile & system (build 358): its tab, card, showcase, badge
        // detail and Who are you?.
        if (onProfile && profPressed(event)) return;

        // People (build 370): its tab and pop-outs.
        if (onPeople && pplPressed(event)) return;

        // Parties & chats (build 375): its tab, the Discord pop-out.
        if (onParties && prtPressed(event)) return;

        // Delete group's confirmation (build 347): A picks, B is Cancel.
        if (delOpen) {
            event.accepted = true;
            if (api.keys.isAccept(event)) { if (delPick === 0) { playAccept(); confirmDelete(); } else { playBack(); closeDelete(); } }
            else if (api.keys.isCancel(event)) { playBack(); closeDelete(); }
            return;
        }

        // Modal: the quick menu takes everything while it's up.
        if (quickOpen) {
            event.accepted = true;
            if (groupPickOpen) {
                if (api.keys.isAccept(event))        { if (runGroupPick()) playToggle(); else playBack(); }
                else if (api.keys.isCancel(event))   { playBack(); closeGroupPick(); }
                else if (isQuickKey(event)) { playBack(); closeQuickMenu(); }
                return;
            }
            if (api.keys.isAccept(event)) {
                // (Launch and Game card play their own accept: theme.qml
                // launchAppFromDrawer, gameDetails.)
                var ql = quickActions[quickIndex];
                if (!(ql && (ql.act === "card" || (ql.act === "launch" && ql.entry && ql.entry.g)))) playAccept();
                runQuickAction();
            }
            else if (api.keys.isCancel(event)) { playBack(); closeQuickMenu(); }
            else if (isQuickKey(event)) { playBack(); closeQuickMenu(); }
            return;
        }

        // Move groups: A picks up / confirms, B puts back / closes.
        if (moveOpen) {
            event.accepted = true;
            if (api.keys.isAccept(event))      { if (moveList.length > 0) { playToggle(); moveAccept(); } }
            else if (api.keys.isCancel(event)) { playBack(); moveBack(); }
            return;
        }

        // My games & apps: A on a row, B back to the Guide, Menu on a tile.
        if (popOpen) {
            event.accepted = true;
            if (api.keys.isAccept(event)) popAccept();
            else if (api.keys.isCancel(event)) { playBack(); closePop(); }
            else if (isQuickKey(event)) {
                var pg = popFocusedGame(), pr = popRows[popIndex];
                if (pg) {
                    playToggle();
                    openItemMenu(pg, popRep.itemAt(popIndex), popGroupKeyAt(popIndex));
                } else if (pr && pr.t === "hdr") {             // a group's menu (build 347)
                    playToggle();
                    openGroupMenu(pr.g, popRep.itemAt(popIndex));
                }
            }
            return;
        }

        // Menu opens More options on the highlighted recent; X its Game
        // card. On another zone (nav, actions) Menu is left to Pegasus.
        var cur = (onHome && zone === zoneApps) ? recents[list.currentIndex] : null;
        if (isQuickKey(event)) {
            if (!cur) return;
            event.accepted = true;
            playToggle();
            openItemMenu(cur.g, list.currentItem);
            return;
        }
        if (api.keys.isDetails(event) && cur && !cur.app) {
            event.accepted = true;
            openCard(cur.g);
            return;
        }

        if (api.keys.isAccept(event)) {
            event.accepted = true;
            if (!onHome) return;                 // an empty tab: nothing to press
            if (zone === zoneNav) triggerNav(navIndex);
            else if (zone === zoneApps) chooseCurrent();
            else if (zone === zoneActions) runAction(actionIndex);
            return;
        }
        if (api.keys.isCancel(event)) {
            event.accepted = true;
            closeDrawer();
            return;
        }
        // LB/RB change Guide tab, from any zone. Taken here, so they never
        // reach the page under the Guide.
        if (api.keys.isPrevPage(event)) {                 // LB
            event.accepted = true;
            cycleGuide(-1);
            return;
        }
        if (api.keys.isNextPage(event)) {                 // RB
            event.accepted = true;
            cycleGuide(1);
        }
    }
}
