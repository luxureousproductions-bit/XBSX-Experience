// gameOS theme
// Copyright (C) 2018-2020 Seth Powell 
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <http://www.gnu.org/licenses/>.

import QtQuick 2.15
import QtQuick.Layouts 1.15
import SortFilterProxyModel 0.2
import QtGraphicalEffects 1.15
import QtMultimedia 5.15
import QtQml.Models 2.15
import "../Global"
import "../Lists"
import "../RetroAchievements"
import "../utils.js" as Utils
import "../Global/sysbadges.js" as SysBadges

FocusScope {
id: root
    // Text over the page backdrop. theme.text goes dark for the White color,
    // but fanart / a custom image covers that color, so the text stays light
    // unless the White backdrop is actually the thing showing.
    readonly property color showcaseText: showcaseWhiteBackground ? theme.text : "#ebebeb"

    // Pull in our custom lists and define
    ListAllGames    { id: listNone;        max: 0 }
    // (Build 427) Every Home collection list holds a fixed 50 (the More page
    // reads the same list); was the "Number of games showcased" setting.
    // Home's rows still draw only their first tiles and the More tile.
    readonly property int showcaseMax: 50
    ListAllGames    { id: listAllGames;    max: showcaseMax; hideRows: libraryHideRows }
    // (Build 455) Favorites, Most Played, Genre, Publisher and Developer show
    // at least 10: short of that, Recommended's games fill the row after its
    // own (minimum / fill). Favorites and Most Played do no work while no
    // Home row uses them (active).
    readonly property int homeRowMin: 10
    function homeRowUses(src) {
        return [settings.ShowcaseCollection1, settings.ShowcaseCollection2, settings.ShowcaseCollection3,
                settings.ShowcaseCollection4, settings.ShowcaseCollection5, settings.ShowcaseCollection6].indexOf(src) >= 0;
    }
    ListFavorites   { id: listFavorites;   max: showcaseMax; hideRows: homeHideRows; active: homeRowUses("Favorites"); minimum: homeRowMin; fill: listRecommended.games }
    ListLastPlayed  { id: listLastPlayed;  max: showcaseMax; omitApplication: false; omitEmulator: false; hideTitles: noHideTitles; hideRows: homeHideRows }
    // The top row: the last played games (ListJumpBackIn), after the pins.
    readonly property var jumpExclude: {
        var e = homeEpoch, m = {}, i;
        for (i = 0; i < homePins.length; i++) m[homePins[i]] = true;
        for (i = 0; i < homeHidden.length; i++) m[homeHidden[i]] = true;
        return m;
    }
    ListJumpBackIn  { id: listJump;    max: jumpTiles; hideRows: homeHideRows; excludeIds: root.jumpExclude; showApps: jumpShowApps }
    ListIds         { id: listPinned;  ids: homePinGames(); max: homePinCap; hideRows: libraryHideRows; title: "Pins" }
    ListMostPlayed  { id: listMostPlayed;  max: showcaseMax; omitApplication: false; omitEmulator: false; hideTitles: noHideTitles; hideRows: homeHideRows; active: homeRowUses("Most Played"); minimum: homeRowMin; fill: listRecommended.games }
    // (Build 455) Returning from a game, Recommended comes back as it was
    // (its picks are saved in "Showcase randoms"), so the rows it fills do too.
    property bool homeRecRestore: {
        var sv = api.memory.has("Showcase randoms") ? api.memory.get("Showcase randoms") : null;
        return fromGame && !!sv && Array.isArray(sv.rec) && sv.rec.length > 0;
    }
    ListRecommended { id: listRecommended; active: !homeRecRestore; Component.onCompleted: root.recReady(); max: showcaseMax; omitApplication: false; omitEmulator: false; hideTitles: noHideTitles; hideRows: homeHideRows }
    // "Play Something New For <System>": one random system, a few of its games.
    // (Build 456) Only games Home shows (homeGameShows), not-played first;
    // short of 10, Recommended fills it. Returning from a game it is the
    // saved system again ("Showcase randoms" sys).
    property bool homeSysRestore: {
        var sv = api.memory.has("Showcase randoms") ? api.memory.get("Showcase randoms") : null;
        return fromGame && !!sv && typeof sv.sys === "string" && sv.sys !== "";
    }
    property string homeSysSaved: ""
    property bool homeSysListUp: false
    ListRandomSystem { id: listRandomSystem; active: !homeSysRestore; max: showcaseMax; minimum: homeRowMin; fill: listRecommended.games
                       showsFn: function(g) { return root.homeGameShows(g); }
                       Component.onCompleted: root.sysReady() }
    function sysReady() {
        homeSysListUp = true;
        if (homeSysRestore && homeSysSaved !== "") { listRandomSystem.restore(homeSysSaved); homeSysRestore = false; }
    }
    // One game, by theme.qml homeHideRows' rules: hidden from the library
    // (or a duplicate import), Home's hidden titles, and apps and emulators
    // while Hide system apps is on. For the few places that walk a
    // collection's own games rather than api.allGames rows.
    readonly property bool homeLibOn: Object.keys(libraryHiddenLive).length > 0
    function homeGameShows(g) {
        if (!g) return false;
        if (libraryHides(g, myAndroidTitles, libraryHiddenLive, homeLibOn)) return false;
        if (homeHideTitles[g.title] === true) return false;
        if (omitAppsLive || omitEmulatorsLive) {
            var gl = g.genreList;
            for (var i = 0; i < gl.length; i++) {
                var l = gl[i].toLowerCase();
                if ((omitAppsLive && l === "application") || (omitEmulatorsLive && l === "emulator")) return false;
            }
        }
        return true;
    }
    // (Build 453) A name group's games (homeGroupsData), not a regex over the library.
    ListPublisher   { id: listPublisher;   max: showcaseMax; publisher: homeGroupTitle("publisher", randoPub); rows: homeDataReady ? homeGroupRows("publisher", randoPub) : [];   omitApplication: false; omitEmulator: false; hideTitles: noHideTitles; hideRows: homeHideRows; minimum: homeRowMin; fill: listRecommended.games }
    ListDeveloper   { id: listDeveloper;   max: showcaseMax; developer: homeGroupTitle("developer", randoDev); rows: homeDataReady ? homeGroupRows("developer", randoDev) : [];   omitApplication: false; omitEmulator: false; hideTitles: noHideTitles; hideRows: homeHideRows; minimum: homeRowMin; fill: listRecommended.games }
    ListGenre       { id: listGenre;       max: showcaseMax; genre: homeGroupTitle("genre", randoGenre); rows: homeDataReady ? homeGroupRows("genre", randoGenre) : [];     omitApplication: false; omitEmulator: false; hideTitles: noHideTitles; hideRows: homeHideRows; minimum: homeRowMin; fill: listRecommended.games }

    property var highlightedGame: null

    // Every Color Layout now has its own PNG, so use it directly (matches game tiles)
    function heroBorderImage(layoutName) {
        return layoutName;
    }

    // Hero box art for the resume/last-played game, per the "Hero box art" setting.
    // Falls back to other art types if the chosen one is missing, so it's never blank.
    function heroArtSource(g) {
        if (!g) return "";
        var fan  = g.assets.background || "";
        var shot = (g.assets.screenshots && g.assets.screenshots.length) ? g.assets.screenshots[0] : "";
        var box  = g.assets.boxFront || "";
        var mode = settings.HeroBoxArt;
        if (mode === "Boxfront")   return box  || fan  || shot || "";
        if (mode === "Screenshot") return shot || fan  || box  || "";
        return fan || shot || box || "";   // Fanart (default)
    }
    // Home's collection rows (build 381; sizes build 383): the console's
    // 13 px gap and 290 px pitch at 1080p, the first six games (three Wide),
    // then a More tile. The tiles start at 105 px, under the row's name.
    readonly property real homeCollectionGap: homeTileGap        // (build 392: theme.qml's, shared with the group rows)
    readonly property real homeCollectionX: homeTileX
    // Six posters and their gaps: 105 to 1832 px at 1080p.
    readonly property real homeCollectionSpan: homeSquare * 6 + homeCollectionGap * 5
    property var collection1: getCollection(settings.ShowcaseCollection1, settings.ShowcaseCollection1_Thumbnail, settings.ShowcaseCollection1_Ratio)
    property var collection2: getCollection(settings.ShowcaseCollection2, settings.ShowcaseCollection2_Thumbnail, settings.ShowcaseCollection2_Ratio)
    property var collection3: getCollection(settings.ShowcaseCollection3, settings.ShowcaseCollection3_Thumbnail, settings.ShowcaseCollection3_Ratio)
    property var collection4: getCollection(settings.ShowcaseCollection4, settings.ShowcaseCollection4_Thumbnail, settings.ShowcaseCollection4_Ratio)
    property var collection5: getCollection(settings.ShowcaseCollection5, settings.ShowcaseCollection5_Thumbnail, settings.ShowcaseCollection5_Ratio)
    property var collection6: getCollection(settings.ShowcaseCollection6, settings.ShowcaseCollection6_Thumbnail, settings.ShowcaseCollection6_Ratio)

    function getCollection(collectionName, collectionThumbnail, collectionRatio) {
        var collection = {
            enabled: true,
        };
        // (Build 452) Safety nets for settings the migration (theme.qml
        // migrateHomeRows) would have changed: Top by Genre 2 is gone, so it
        // takes the source the migration picks; Box Art is for System rows,
        // so anything else on it draws as Tall.
        if (collectionName === "Top by Genre 2") {
            var vals = [settings.ShowcaseCollection1, settings.ShowcaseCollection2, settings.ShowcaseCollection3,
                        settings.ShowcaseCollection4, settings.ShowcaseCollection5, settings.ShowcaseCollection6].map(String);
            collectionName = homeGenre2Swap(vals, vals.indexOf("Top by Genre 2"));
        }
        if (collectionName !== "System" && (collectionThumbnail === "Box Art" || collectionThumbnail === "3D Box"))
            collectionThumbnail = "Tall";

        // Build 383: the console's sizes at 1080p (M02, M04, M06), the
        // same at every text size; the Ratio setting doesn't change Home's
        // rows (Ratio is gone from Settings; build 428 removed Tile size):
        //   Poster (Tall) 277 x 416, Square 277 x 277, Box Art 277 wide at
        //   the box's 1.4, six to a row; Wide 566 x 318, three to a row.
        // A saved 3D Box shows as Box Art (3D Box is no longer a shape).
        function c(px) { return vpx(px / 1.5); }
        collection.homeLimit = 6;
        switch (collectionThumbnail) {
            case "Square":
                collection.itemWidth = homeSquare;              // (build 392: theme.qml's, shared with the group rows)
                collection.itemHeight = homeSquare;
                break;
            case "Tall":
                collection.itemWidth = c(277);
                collection.itemHeight = c(416);
                break;
            case "Box Art":
            case "3D Box":
                collection.itemWidth = c(277);
                collection.itemHeight = c(388);
                collection.boxArt = true;
                collection.boxStyle = "Box Art";
                break;
            case "Wide":
            default:
                collection.itemWidth = c(566);
                collection.itemHeight = c(318);
                collection.homeLimit = 3;
                break;
        }

        // The name, about 23 px over the tiles, and about 105 px from the
        // tiles' bottom to the next row's name.
        collection.height = collection.itemHeight + c(52) + c(102)

        switch (collectionName) {
            case "Favorites":
                collection.search = listFavorites;
                break;
            case "Recently Played":
                collection.search = listLastPlayed;
                break;
            case "Most Played":
                collection.search = listMostPlayed;
                break;
            case "Recommended":
                collection.search = listRecommended;
                break;
            case "Top by Publisher":
                collection.search = listPublisher;
                break;
            case "Top by Developer":
                collection.search = listDeveloper;
                break;
            case "Top by Genre":
                collection.search = listGenre;
                break;
            case "System":
                collection.search = listRandomSystem;
                break;
            case "None":
                collection.enabled = false;
                collection.height = 0;

                collection.search = listNone;
                break;
            default:
                collection.search = listAllGames;
                break;
        }

        collection.title = collection.search.collection.name;
        return collection;
    }

    // (Build 454) The Publisher, Developer and Genre picks only count games
    // Home shows (homeHideRows, which follows Hide system apps), so a pick
    // can't come up empty; the old candidate pools (homePools) are gone.

    // Picked in Component.onCompleted (restored from the last session when
    // returning from a game, so no library pass at all then), again on X
    // (refreshLists), and when either hide option changes.
    // (Build 453) randoPub / randoDev hold a name group's key
    // (Utils.homeGroups); the row shows the group's most common spelling.
    property string randoPub:    ''
    property string randoDev:    ''
    property string randoGenre:  ''                                         // (build 454) a main genre's key

    // ── Publisher and Developer name groups (build 453) ──────────────────
    // Built in one pass on startup, on Home refresh and when the library's
    // size changes; never on focus, scroll or draw. A hide change only
    // recounts the visible members.
    property var homeGroupsData: null
    readonly property var homeGroupFields: ["publisher", "developer", "genre"]   // (build 454: genre too)
    property var homeGroupSeen: ({ publisher: {}, developer: {}, genre: {} })   // group key -> visible games
    readonly property int homeGroupMin: 10
    function homeGroupOf(field, key) { return (homeGroupsData && homeGroupsData[field] && key) ? (homeGroupsData[field].byKey[key] || null) : null; }
    function homeGroupTitle(field, key) { var g = homeGroupOf(field, key); return g ? g.title : ""; }
    function homeGroupRows(field, key) { var g = homeGroupOf(field, key); return g ? g.rows : []; }
    function buildHomeGroups() {
        var r = Utils.homeGroups(homeGroupFields);
        homeGroupsData = r;
        countHomeGroups();
        console.log("[homeGroups] " + r.games + " games, " + r.groups + " groups (" + r.genre.groups.length + " genres), " + r.ms + " ms");
    }
    function countHomeGroups() {
        var hide = homeHideRows, seen = { publisher: {}, developer: {}, genre: {} };
        homeGroupFields.forEach(function(f) {
            var gs = homeGroupsData ? homeGroupsData[f].groups : [];
            for (var i = 0; i < gs.length; i++) {
                var n = 0, rs = gs[i].rows;
                for (var j = 0; j < rs.length; j++) if (hide[rs[j]] !== true) n++;
                seen[f][gs[i].key] = n;
            }
        });
        homeGroupSeen = seen;
    }
    // A random group with 10+ visible games; none (a small library): the
    // biggest, logged (build 455 fills a short row).
    function pickHomeGroup(f) {
        if (!homeGroupsData) buildHomeGroups();
        var gs = homeGroupsData[f].groups, seen = homeGroupSeen[f], ok = [], big = "", bigN = -1;
        for (var i = 0; i < gs.length; i++) {
            var n = seen[gs[i].key] || 0;
            if (n >= homeGroupMin) ok.push(gs[i].key);
            if (n > bigN) { bigN = n; big = gs[i].key; }
        }
        if (ok.length > 0) return Utils.returnRandom(ok);
        if (big !== "") console.log("[homeGroups] no " + f + " with " + homeGroupMin + "+ visible games: " + homeGroupTitle(f, big) + " (" + bigN + ")");
        return bigN > 0 ? big : "";
    }
    // Keeps a pick that still has 10+ visible games (a saved key, or an old
    // saved name read through its key); otherwise picks again.
    function keepHomeGroup(f, saved) {
        if (!homeGroupsData) buildHomeGroups();
        var k = Utils.homeGroupOf(homeGroupsData[f], saved, f === "genre");
        return (k !== "" && (homeGroupSeen[f][k] || 0) >= homeGroupMin) ? k : pickHomeGroup(f);
    }
    function saveRandoms() { api.memory.set("Showcase randoms", { pub: randoPub, dev: randoDev, genre: randoGenre, rec: homeRecRestore ? homeRecSaved : recommendedSaved(),
                                                               sys: homeSysRestore ? homeSysSaved : (listRandomSystem.system ? String(listRandomSystem.system.shortName) : "") }); }   // (456: the System row)
    property var homeRecSaved: []                                  // the picks being restored, kept until they are
    property bool homeRecListUp: false
    function recReady() {
        homeRecListUp = true;
        if (homeRecRestore && homeRecSaved.length > 0) restoreRecommended(homeRecSaved);
    }   // (build 452: no genre2; 453: group keys; 455: Recommended)
    // Recommended's picks, in their order: [{ r: row, id: shelfId }].
    function recommendedSaved() {
        var rows = new Map(), ri = listRecommended.randomIndices || {}, out = [], gs = listRecommended.games || [];
        for (var k in ri) { var g = api.allGames.get(parseInt(k)); if (g) rows.set(g, parseInt(k)); }
        for (var i = 0; i < gs.length; i++) { var r = rows.get(gs[i]); if (r !== undefined) out.push({ r: r, id: shelfId(gs[i]) }); }
        return out;
    }
    // Back from a game: the saved picks, each checked against its id. Too
    // few still there (the library changed): a fresh pick.
    function restoreRecommended(rec) {
        var out = [], idx = {};
        for (var i = 0; i < rec.length; i++) {
            var g = rec[i] && rec[i].r < api.allGames.count ? api.allGames.get(rec[i].r) : null;
            if (g && shelfId(g) === rec[i].id && homeHideRows[rec[i].r] !== true) { out.push(g); idx[String(rec[i].r)] = true; }
        }
        if (out.length * 2 < rec.length) { homeRecRestore = false; listRecommended.refresh(); return; }
        listRecommended.games = out;
        listRecommended.randomIndices = idx;
        listRecommended.lastPickedMax = listRecommended.max;
        homeRecRestore = false;
    }
    Connections {
        target: listRandomSystem
        function onSystemChanged() { if (!root.homeSysRestore) Qt.callLater(root.saveRandoms); }
    }
    Connections {
        target: listRecommended
        function onGamesChanged() { if (!root.homeRecRestore) Qt.callLater(root.saveRandoms); }
    }
    readonly property var homeHideSet: homeHideRows
    onHomeHideSetChanged: {
        // (Build 456) The System row drops newly hidden games; it picks
        // again only if its system is now under 10 visible games (as the
        // Genre, Publisher and Developer rows do). homeHideRows also
        // changes once while Home starts, which must not undo a restore.
        if (!homeSysRestore && listRandomSystem.system) listRandomSystem.restore(listRandomSystem.system.shortName);
        if (!homeGroupsData) return;
        countHomeGroups();
        keepHomeGroups();
    }
    // Each row keeps its pick unless that group is now under 10 visible games.
    function keepHomeGroups() {
        var p = keepHomeGroup("publisher", randoPub), d = keepHomeGroup("developer", randoDev), g = keepHomeGroup("genre", randoGenre);
        if (p !== randoPub || d !== randoDev || g !== randoGenre) { randoPub = p; randoDev = d; randoGenre = g; saveRandoms(); }
    }
    readonly property int homeLibCount: api.allGames.count
    onHomeLibCountChanged: {
        if (!homeGroupsData) return;
        buildHomeGroups();
        keepHomeGroups();
    }

    function pickRandoms() {
        randoGenre  = pickHomeGroup("genre");
        randoPub    = pickHomeGroup("publisher");
        randoDev    = pickHomeGroup("developer");
        saveRandoms();
    }

    // (Build 457) Refresh Home from More options: the rows pick again and
    // focus stays on the same row and tile, where that tile still exists.
    function refreshHomeKeepPlace() {
        var row = mainList.currentIndex, it = mainList.currentItem, tile = it ? (it.currentIndex !== undefined ? it.currentIndex : (it.cur !== undefined ? it.cur : -1)) : -1;
        var onRows = mainList.activeFocus;
        refreshLists();
        Qt.callLater(function() {
            if (!onRows) return;
            if (row >= 0 && row < mainList.count) mainList.currentIndex = row;
            var ni = mainList.currentItem;
            if (ni && tile >= 0) {
                if (ni.currentIndex !== undefined && ni.count !== undefined) ni.currentIndex = Math.min(tile, Math.max(0, ni.count - 1));
                else if (ni.cur !== undefined && ni.items !== undefined) ni.cur = Math.min(tile, Math.max(0, ni.items - 1));
            }
            if (ni) ni.forceActiveFocus();
        });
    }
    // (Build 458) The game or app X plays: a game tile of the top row, a
    // collection row (not its More tile), a group row, or a Set to Home row's
    // art tile. Anything else (systems, More tiles, buttons, live tiles, the
    // nav bar, Back to top): null.
    function homePlayTarget() {
        var i = mainList.currentIndex, it = mainList.currentItem;
        if (!mainList.activeFocus || !it) return null;
        if (i === topRow.myIndex) return topRow.currentTileGame();
        if (it.groupRow === true) return it.onTiles ? it.gameAt(it.cur) : null;
        if (it.gameRow === true) return (it.btn < 0 && it.curKind === "art") ? it.game : null;
        if (it.collectionList && it.search && it.onMore !== true) return it.search.currentGame(it.currentIndex);
        return null;
    }
    function playHomeTile() {
        var g = homePlayTarget();
        if (!g) return;
        var it = mainList.currentItem;
        if (it && (it.groupRow === true || it.gameRow === true)) storedHomeSecondaryIndex = it.cur;   // as A does
        launchGame(g);                                     // (it plays the accept, as Play game does)
    }
    function refreshLists() {
        buildHomeGroups();
        pickRandoms();
        listRecommended.refresh();
        listFavorites.rebuildFill(); listMostPlayed.rebuildFill();     // (build 455) a new favorite shows first
        listRandomSystem.refresh();
        pickBrowseArt(); pickNewGame(); pickSlideGame();
        if (homeTile2 === "Random genre") pickGenre(true);
        currentHelpbarModel = homeBaseHelp();
    }


    function storeIndices(secondary) {
        storedHomePrimaryIndex = mainList.currentIndex;
        if (secondary)
            storedHomeSecondaryIndex = secondary;
    }

    Component.onDestruction: storeIndices();

    Component.onCompleted: {
        // One key instead of four: each api.memory.set rewrites the whole
        // settings file.
        var saved = api.memory.has("Showcase randoms") ? api.memory.get("Showcase randoms") : null;
        if (fromGame && saved) {
            // Returning from a game launch — restore saved random values so the
            // lists look exactly as the user left them
            // (Build 453) A saved key, or an older build's name read through
            // its key; a group now under 10 visible games is picked again.
            // (Build 455) Recommended first: it fills the short rows.
            // Once ListRecommended is up too (it can finish after this;
            // while restoring it is inactive, so it doesn't pick on its own).
            if (homeRecRestore) { homeRecSaved = saved.rec; if (homeRecListUp) restoreRecommended(saved.rec); }
            if (homeSysRestore) { homeSysSaved = saved.sys; if (homeSysListUp) { listRandomSystem.restore(saved.sys); homeSysRestore = false; } }
            buildHomeGroups();
            randoPub    = keepHomeGroup("publisher", saved.pub || "");
            randoDev    = keepHomeGroup("developer", saved.dev || "");
            randoGenre  = keepHomeGroup("genre", saved.genre || "");
            if (randoPub !== (saved.pub || "") || randoDev !== (saved.dev || "") || randoGenre !== (saved.genre || "")) saveRandoms();
        } else {
            // Fresh startup: pick, and persist so a game launch can restore them
            buildHomeGroups();
            pickRandoms();
        }
        pickBrowseArt(); pickNewGame();
        // The four keys older builds used, removed once
        ["Showcase randoPub", "Showcase randoDev", "Showcase randoGenre", "Showcase randoGenre2"]
            .forEach(function(k) { if (api.memory.has(k)) api.memory.unset(k); });
    }
    
    anchors.fill: parent

    // Set initial fanart background on first load
    Timer {
        interval: 300; running: true; repeat: false
        onTriggered: {
            if      (list1.selected && list1.search) highlightedGame = list1.search.currentGame(list1.currentIndex)
            else if (list2.selected && list2.search) highlightedGame = list2.search.currentGame(list2.currentIndex)
            else if (list3.selected && list3.search) highlightedGame = list3.search.currentGame(list3.currentIndex)
            else if (list4.selected && list4.search) highlightedGame = list4.search.currentGame(list4.currentIndex)
            else if (list5.selected && list5.search) highlightedGame = list5.search.currentGame(list5.currentIndex)
            else if (list6.selected && list6.search) highlightedGame = list6.search.currentGame(list6.currentIndex)
        }
    }

    // (Build 425) Settings › My background › Solid colors: a colour behind
    // Home only, under the custom image, the fan art and the dimming layers
    // (they cover it as they cover the theme colour). "Default", or Custom
    // with no colour saved, draws nothing: Home as before. The More page and
    // every other screen keep the theme background.
    readonly property string homeBgPick: { var e = settingsEpoch; return String(settingsStore.get("Home background color", "Default")); }
    readonly property string homeBgHex: {
        var e = settingsEpoch;
        if (homeBgPick === "Default") return "";
        return normalizeHex(homeBgPick === "Custom" ? settingsStore.get("Home background custom", "") : homeBgPick);
    }
    Rectangle {
        anchors.fill: parent
        z: -2
        visible: homeBgHex !== ""
        color: homeBgHex !== "" ? homeBgHex : "transparent"
    }

    // User's custom background (background.png) — shows when fanart is OFF
    Image {
    id: customBg
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        z: -1                  // (build 391: never lifted for the More page any more)
        source: (settings.CustomBackground === "Yes") ? "../assets/images/backgrounds/background.png" : ""
        // Screen size: a 4K background.png was a 33 MB texture.
        sourceSize: Qt.size(root.width, root.height)
        // Shown only while NO fanart is on screen. Two images never overlap, so
        // fanart blends with the theme color beneath rather than with this —
        // which is what caused the color shift and the flash between fades.
        //
        // bgShownImg is null whenever the fanart layers are cleared, which is
        // exactly the case for entries with no art of their own (imported apps),
        // and whenever background art is switched off entirely.
        // Follows Showcase Background Opacity, same as the fanart layers, so one
        // setting governs how strong the background reads whichever source is
        // showing. Same parseFloat fallback startBgFade() uses.
        // Shown whenever no art is up OR a fade is in progress (the art fades in
        // on top of it), and hidden the instant it's fully covered. No fade of
        // its own: fading it against the art is what let the color through.
        // When art goes away, the art layers fade out over it instead.
        opacity: (settings.CustomBackground === "Yes" && (bgShownImg === null || bgFadeRunning)) ? 1.0 : 0

        // ── Dynamic Background on the custom image ────────────────────────
        // Same drift as the fanart layers. One difference: this image has no
        // crossfade to restart it, and can be on screen indefinitely (Showcase
        // Background Art off), so it ping-pongs — each pass flips direction —
        // for as long as it's showing, and resets when it fades out.
        transformOrigin: Item.Center
        transform: Translate { id: customBg_pan; x: 0; y: 0 }
        property real panX: 0
        property real panY: 0
        property bool zoomIn: true
        readonly property bool showing: opacity > 0
        ParallelAnimation {
        id: customBg_drift
            NumberAnimation { target: customBg;     property: "scale"
                              from: customBg.zoomIn ? 1.0 : dynamicBgZoom; to: customBg.zoomIn ? dynamicBgZoom : 1.0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
            NumberAnimation { target: customBg_pan; property: "x"
                              from: customBg.zoomIn ? 0 : customBg.panX; to: customBg.zoomIn ? customBg.panX : 0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
            NumberAnimation { target: customBg_pan; property: "y"
                              from: customBg.zoomIn ? 0 : customBg.panY; to: customBg.zoomIn ? customBg.panY : 0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
            // Keep going while shown, alternating direction each pass.
            onFinished: if (customBg.showing && dynamicBg) customBg.beginDrift()
        }
        function beginDrift() {
            customBg_drift.stop();
            dynamicBgFlip = !dynamicBgFlip;
            zoomIn = dynamicBgFlip;
            panX = (Math.random() < 0.5 ? -1 : 1) * width  * dynamicBgPan;
            panY = (Math.random() < 0.5 ? -1 : 1) * height * dynamicBgPan;
            scale = zoomIn ? 1.0 : dynamicBgZoom;
            customBg_pan.x = zoomIn ? 0 : panX;
            customBg_pan.y = zoomIn ? 0 : panY;
            customBg_drift.start();
        }
        function endDrift() {
            customBg_drift.stop();
            scale = 1.0; customBg_pan.x = 0; customBg_pan.y = 0;
        }
        onShowingChanged: {
            if (showing && dynamicBg) beginDrift();
            else if (!showing) endDrift();
        }
        Component.onCompleted: if (showing && dynamicBg) beginDrift()
    }

    // Fanart / screenshot background with crossfade. The fade is started by
    // startBgFade() only once the file is FULLY DECODED (Image.Ready) —
    // starting it at source-set time made slow files (large PNGs) pop in
    // mid-fade while quick JPGs faded, which is why some art crossfaded
    // and some didn't.
    Image {
    id: bgImage1
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true

        // ── Dynamic Background: slow drift ────────────────────────────────
        // A gentle zoom from 1.0 to 1.08 with a small diagonal pan, over ~28s,
        // restarted each time this layer becomes the shown one. Scale never
        // drops below 1.0 and the pan is a fraction of the zoom headroom, so
        // no edge is ever exposed. It's one transform on an already-drawn
        // texture: effectively free, so it's available in both modes.
        transformOrigin: Item.Center
        transform: Translate { id: bgImage1_pan; x: 0; y: 0 }
        property real panX: 0
        property real panY: 0
        // zoomIn: 1.0 -> zoom with the pan easing out to its target.
        // Otherwise the reverse: starts zoomed and panned, settles to rest.
        property bool zoomIn: true
        ParallelAnimation {
        id: bgImage1_drift
            NumberAnimation { target: bgImage1;     property: "scale"
                              from: bgImage1.zoomIn ? 1.0 : dynamicBgZoom; to: bgImage1.zoomIn ? dynamicBgZoom : 1.0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
            NumberAnimation { target: bgImage1_pan; property: "x"
                              from: bgImage1.zoomIn ? 0 : bgImage1.panX; to: bgImage1.zoomIn ? bgImage1.panX : 0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
            NumberAnimation { target: bgImage1_pan; property: "y"
                              from: bgImage1.zoomIn ? 0 : bgImage1.panY; to: bgImage1.zoomIn ? bgImage1.panY : 0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
        }
        function beginDrift() {
            bgImage1_drift.stop();
            // Alternate direction with every new image.
            dynamicBgFlip = !dynamicBgFlip;
            zoomIn = dynamicBgFlip;
            // Random diagonal, inside the headroom the zoom provides.
            panX = (Math.random() < 0.5 ? -1 : 1) * width  * dynamicBgPan;
            panY = (Math.random() < 0.5 ? -1 : 1) * height * dynamicBgPan;
            // Put the layer at the animation's starting pose before it runs.
            scale = zoomIn ? 1.0 : dynamicBgZoom;
            bgImage1_pan.x = zoomIn ? 0 : panX;
            bgImage1_pan.y = zoomIn ? 0 : panY;
            bgImage1_drift.start();
        }
        function endDrift() {
            bgImage1_drift.stop();
            scale = 1.0; bgImage1_pan.x = 0; bgImage1_pan.y = 0;
        }
        // Reset at rest only once this layer is fully faded out.
        onOpacityChanged: if (opacity === 0) endDrift()
        // Decoded at 60% of the display size instead of the file's native
        // resolution. Fanart is often 1080p+, and this layer is shown dimmed,
        // behind a scrim and often blurred, so the loss is invisible while the
        // per-highlight decode cost drops by roughly 3x.
        sourceSize: fanartDecodeSize   // shared with the prefetcher — must match
        opacity: 0
        z: 0
        property bool pendingFade: false
        property string wantedSrc: ""     // the target flushBg asked this layer for
        property bool animate: true
        Behavior on opacity { enabled: bgImage1.animate; PropertyAnimation { duration: hqFanartFadeMs; easing.type: hqMode ? Easing.InOutQuad : Easing.Linear } }
        onStatusChanged: {
            if (status === Image.Ready && pendingFade) startBgFade(bgImage1);
            else if (status === Image.Error && pendingFade) { pendingFade = false; lastBgShown = ""; }
        }
    }

    Image {
    id: bgImage2
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true

        // ── Dynamic Background: slow drift ────────────────────────────────
        // A gentle zoom from 1.0 to 1.08 with a small diagonal pan, over ~28s,
        // restarted each time this layer becomes the shown one. Scale never
        // drops below 1.0 and the pan is a fraction of the zoom headroom, so
        // no edge is ever exposed. It's one transform on an already-drawn
        // texture: effectively free, so it's available in both modes.
        transformOrigin: Item.Center
        transform: Translate { id: bgImage2_pan; x: 0; y: 0 }
        property real panX: 0
        property real panY: 0
        // zoomIn: 1.0 -> zoom with the pan easing out to its target.
        // Otherwise the reverse: starts zoomed and panned, settles to rest.
        property bool zoomIn: true
        ParallelAnimation {
        id: bgImage2_drift
            NumberAnimation { target: bgImage2;     property: "scale"
                              from: bgImage2.zoomIn ? 1.0 : dynamicBgZoom; to: bgImage2.zoomIn ? dynamicBgZoom : 1.0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
            NumberAnimation { target: bgImage2_pan; property: "x"
                              from: bgImage2.zoomIn ? 0 : bgImage2.panX; to: bgImage2.zoomIn ? bgImage2.panX : 0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
            NumberAnimation { target: bgImage2_pan; property: "y"
                              from: bgImage2.zoomIn ? 0 : bgImage2.panY; to: bgImage2.zoomIn ? bgImage2.panY : 0
                              duration: dynamicBgMs; easing.type: Easing.InOutSine }
        }
        function beginDrift() {
            bgImage2_drift.stop();
            // Alternate direction with every new image.
            dynamicBgFlip = !dynamicBgFlip;
            zoomIn = dynamicBgFlip;
            // Random diagonal, inside the headroom the zoom provides.
            panX = (Math.random() < 0.5 ? -1 : 1) * width  * dynamicBgPan;
            panY = (Math.random() < 0.5 ? -1 : 1) * height * dynamicBgPan;
            // Put the layer at the animation's starting pose before it runs.
            scale = zoomIn ? 1.0 : dynamicBgZoom;
            bgImage2_pan.x = zoomIn ? 0 : panX;
            bgImage2_pan.y = zoomIn ? 0 : panY;
            bgImage2_drift.start();
        }
        function endDrift() {
            bgImage2_drift.stop();
            scale = 1.0; bgImage2_pan.x = 0; bgImage2_pan.y = 0;
        }
        // Reset at rest only once this layer is fully faded out.
        onOpacityChanged: if (opacity === 0) endDrift()
        // Decoded at 60% of the display size instead of the file's native
        // resolution. Fanart is often 1080p+, and this layer is shown dimmed,
        // behind a scrim and often blurred, so the loss is invisible while the
        // per-highlight decode cost drops by roughly 3x.
        sourceSize: fanartDecodeSize   // shared with the prefetcher — must match
        opacity: 0
        z: 0
        property bool pendingFade: false
        property string wantedSrc: ""     // the target flushBg asked this layer for
        property bool animate: true
        Behavior on opacity { enabled: bgImage2.animate; PropertyAnimation { duration: hqFanartFadeMs; easing.type: hqMode ? Easing.InOutQuad : Easing.Linear } }
        onStatusChanged: {
            if (status === Image.Ready && pendingFade) startBgFade(bgImage2);
            else if (status === Image.Error && pendingFade) { pendingFade = false; lastBgShown = ""; }
        }
    }

    // Background opacity, applied as BLACK over full-strength art instead of
    // drawing the art translucent over the theme color. Same numbers, but
    // the theme color no longer bleeds through and tints the fanart — on a
    // black theme the result is identical; on a colored one the tint is gone.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 1.0 - (parseFloat(settings.ShowcaseBackgroundOpacity) || 0.55)
        visible: opacity > 0.005
        z: 2   // above both art layers (the incoming one is lifted to z: 1 while fading)
    }

    // ── System-tile page background (Randomize System Tile Fanart = "No") ──
    // When a system tile is highlighted, the page background shows that
    // system's own background art (the same image the tile uses) instead of a
    // randomly picked game fanart. The resolver tries .png/.jpg/.jpeg/.webp;
    // if no file exists for the system it falls back to a random game's
    // fanart so the background never goes stale.
    property bool sysTileBgActive: false
    // Returning to the hero or game rows must re-run the fanart crossfade even
    // when bgSource doesn't change (re-assigning the same game emits no signal,
    // so onBgSourceChanged alone would leave the system art stuck on screen).
    // Sites that flip this off set highlightedGame FIRST (silent while active),
    // so this lands directly on the final image in a single fade.
    onSysTileBgActiveChanged: {
        // The scheduler inside crossfadeTo collapses this with any same-frame
        // fanart update from the row taking over — the last target wins, so
        // ordering between this handler and the row's no longer matters.
        if (!sysTileBgActive) crossfadeTo(bgSource);
    }
    property var  sysBgFallbackColl: null
    // Pegasus X: a collection's own background and logo (Settings > Edit
    // metadata) win over the theme's bundled system art
    function customSystemBackground(c) {
        return (c && c.assets && c.assets.background) ? c.assets.background : "";
    }
    function customSystemLogo(c) {
        return (c && c.assets && c.assets.logo) ? c.assets.logo : "";
    }

    Image {
    id: sysBgResolver
        visible: false
        asynchronous: true
        // Only a probe: it finds WHICH file exists, then the fanart layer
        // does the real decode at its own size. It used to decode every
        // system's background at full size (a second, full-resolution
        // decode on each step along the system strip). Tiny, and kept out
        // of the image cache so it never shares an entry with the real one.
        sourceSize: Qt.size(32, 18)
        cache: false
        property string basePath: ""
        property var exts: [".webp", ".png", ".jpg", ".jpeg"]
        property int extIdx: 0
        // Pegasus X: a background set for the collection itself (Settings >
        // Edit metadata) is one exact file, no extensions to try
        readonly property bool exact: basePath.indexOf("file:") === 0 || basePath.indexOf("/") === 0
        // Request the background for a system. Re-requesting the system that's
        // already resolved re-applies it instantly (returning from game rows);
        // a new system starts the load chain and the page holds the current
        // background until the file is ready.
        function request(path) {
            if (path === basePath) {
                if (status === Image.Ready && sysTileBgActive) {
                    crossfadeTo(source);
                } else if (status === Image.Error && sysTileBgActive
                           && sysBgFallbackColl && sysBgFallbackColl.games.count > 0) {
                    // Known-missing background — random fanart fallback again
                    highlightedGame = sysBgFallbackColl.games.get(Math.floor(Math.random() * sysBgFallbackColl.games.count));
                    sysTileBgActive = false;
                }
                return;
            }
            basePath = path;   // onBasePathChanged kicks off the load chain
        }
        onBasePathChanged: {
            extIdx = 0;
            source = basePath !== "" ? (exact ? basePath : basePath + exts[0]) : "";
        }
        onStatusChanged: {
            if (status === Image.Error) {
                if (!exact && extIdx < exts.length - 1) {
                    extIdx = extIdx + 1;          // try next extension
                    source = basePath + exts[extIdx];
                } else if (sysTileBgActive && sysBgFallbackColl && sysBgFallbackColl.games.count > 0) {
                    // No background file for this system — random fanart fallback
                    highlightedGame = sysBgFallbackColl.games.get(Math.floor(Math.random() * sysBgFallbackColl.games.count));
                    sysTileBgActive = false;
                }
            } else if (status === Image.Ready) {
                // File is ready — NOW run the single clean crossfade to it
                if (sysTileBgActive) crossfadeTo(source);
            }
        }
    }

    // Page-background update for the top strip. idx 0 = hero; idx >= 1 = system tile.
    // The page's backdrop follows the top row's tile: a game's own art, or
    // for a pinned system its background (or a random game of it).
    function updateTopRowBackground(tile) {
        if (settings.ShowcaseBackgroundArt !== "Yes") return;
        if (!tile) return;
        if (!tile.sys) {
            if (tile.game) highlightedGame = tile.game;   // silent while flag is on
            sysTileBgActive = false;                      // handler runs the crossfade
            return;
        }
        var coll = tile.coll;
        if (!coll) return;
        if (settings.RandomizeSystemTileFanart === "Yes") {
            // A random game that HAS a background. It used to pick any game
            // and use whatever it had — once the screenshot fallback went,
            // a game with no fanart yielded nothing at all. A few random
            // tries rather than a full scan, so a big collection stays cheap;
            // if none land, the system's own art is used instead.
            var pick = null, n = coll.games.count;
            for (var t = 0; t < 12 && n > 0 && !pick; t++) {
                var g = coll.games.get(Math.floor(Math.random() * n));
                if (fanartFor(g) !== "") pick = g;
            }
            if (pick) {
                highlightedGame = pick;
                sysTileBgActive = false;   // handler runs the crossfade if needed
                return;
            }
            // none found: fall through to the system art below
        }
        // Default (and the randomiser's fallback): the system's own background
        // art, which matches the tile.
        sysBgFallbackColl = coll;
        sysTileBgActive   = true;
        sysBgResolver.request(customSystemBackground(coll)
            || "../assets/images/systembackground/" + Utils.processPlatformName(coll.shortName));
    }

    // Dim overlay so content stays readable. Lowered from 0.45: it sits above
    // everything, so it was darkening the chosen theme color and the custom
    // image as much as it was taming bright fanart.
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.25
        z: 1
    }

    property string lastBgShown: ""
    property string pendingBg: ""
    property bool bgFlushQueued: false
    property var bgShownImg: null     // the background layer currently on screen
    property string bgSource: {
        if (settings.ShowcaseBackgroundArt !== "Yes") return "";
        if (!highlightedGame) return "";
        // Shared resolver: fanart, or a screenshot if Screenshot Fallback is
        // on, else "" (which reveals the custom background, if any).
        return fanartFor(highlightedGame);
    }

    // Single crossfade driver — bulletproof version:
    //  • All requests in one frame collapse to ONE fade (Qt.callLater, last
    //    target wins) — an up-press fires several handlers, and the second
    //    image-write used to land on the still-visible layer, swapping its
    //    picture instantly instead of fading.
    //  • The fade only starts once the file is READY, so slow-decoding art
    //    (large PNGs) fades exactly like quick JPGs instead of popping in.
    //  • Targets are normalized to strings so the duplicate-check can't be
    //    defeated by url-vs-string comparison (resolver passes a QUrl).
    //  • The on-screen layer is tracked explicitly (bgShownImg) and is never
    //    written to; it stays untouched until the incoming file is ready.
    // Two guards that stop the page color showing through while scrolling:
    //
    //  1. SETTLE. Every cursor step used to start a crossfade at once. The
    //     flush now waits for the cursor to rest (bgSettle), so a run of
    //     steps produces ONE fade to the final game instead of a chain of
    //     half-finished ones.
    //  2. FADE LOCK. A target arriving mid-fade used to be written to the
    //     "hidden" layer — which was the OUTGOING layer, still on screen and
    //     fading out. It got snapped to zero and handed a new file to load,
    //     leaving only a half-faded-in layer: the flash to the page color.
    //     While a fade runs, new targets wait (bgFadeDone re-flushes).
    property bool bgFadeRunning: false
    property var  bgOutgoing: null
    Timer { id: bgSettle;   interval: 180;              onTriggered: flushBg() }
    Timer {
    id: bgFadeDone
        interval: hqFanartFadeMs + 30
        onTriggered: {
            // The old layer is fully covered by now: hide it without a fade.
            if (bgOutgoing) { bgOutgoing.animate = false; bgOutgoing.opacity = 0; bgOutgoing.animate = true; bgOutgoing = null; }
            bgFadeRunning = false;
            if (pendingBg !== lastBgShown) flushBg();
        }
    }

    function crossfadeTo(src) {
        pendingBg = "" + src;          // normalize url → string; last target wins
        bgSettle.restart();
    }

    function flushBg() {
        bgFlushQueued = false;
        if (bgFadeRunning) return;              // bgFadeDone will call us back
        var src = pendingBg;
        if (src === lastBgShown) return;        // already showing / loading it
        lastBgShown = src;
        if (src === "") {
            bgImage1.pendingFade = false; bgImage2.pendingFade = false;
            bgImage1.opacity = 0; bgImage2.opacity = 0;   // fade out over the custom bg / page
            bgOutgoing = null;
            bgShownImg = null;
            return;
        }
        // Always write the layer that is NOT on screen
        var incoming = (bgShownImg === bgImage1) ? bgImage2 : bgImage1;
        incoming.pendingFade = true;
        incoming.wantedSrc = src;
        if ("" + incoming.source === src && incoming.status === Image.Ready) {
            startBgFade(incoming);              // already cached — fade now
        } else {
            incoming.animate = false;           // snap hidden (no half-fade)
            incoming.opacity = 0;
            incoming.animate = true;
            incoming.source = src;              // Image.Ready → startBgFade()
        }
    }

    function startBgFade(img) {
        // 3. STALE ON ARRIVAL. A large file (a system background, say) can
        //    finish decoding after you've already moved on. Fading it in
        //    anyway showed the PREVIOUS item's art, then a second full fade
        //    to the right one: the background one step behind, flashing on
        //    every move. A target that's no longer wanted is dropped; the
        //    current one is flushed straight away instead.
        if (img.pendingFade && img.wantedSrc !== pendingBg) {
            img.pendingFade = false;
            lastBgShown = bgShownImg ? bgShownImg.wantedSrc : "";
            if (!bgSettle.running) flushBg();
            return;
        }
        bgFadeRunning = true;
        bgFadeDone.restart();
        if (!img.pendingFade) return;
        img.pendingFade = false;
        var other = (img === bgImage1) ? bgImage2 : bgImage1;
        other.pendingFade = false;
        // Incoming-only fade. Two layers fading in opposite directions are
        // each half-transparent at the midpoint, so the page color showed
        // through the PAIR (~25% mid-fade): the tint you could see on every
        // transition. Instead the new layer is lifted on top and fades in
        // over the old one, which stays fully opaque until it is covered.
        // bgFadeDone then drops the old layer (already hidden, so no fade).
        img.z = 1; other.z = 0;
        img.opacity = 1.0;
        bgOutgoing = other;
        bgShownImg = img;
        // Dynamic Background: the new image starts its drift fresh. The one
        // fading out is left alone — it keeps drifting through the crossfade
        // and resets only once fully hidden (see onOpacityChanged on the
        // layers). Resetting it here snapped it back to 1.0 while it was
        // still on screen.
        if (dynamicBg) img.beginDrift(); else img.endDrift();
    }

    onBgSourceChanged: {
        // While a system tile drives the background, hold the current image
        // until the resolver's file is ready (it calls crossfadeTo itself).
        // An empty bgSource (background art turned off) always clears.
        if (!sysTileBgActive || bgSource === "") crossfadeTo(bgSource);
    }


    // FTUE favorites banner removed — the hero box serves that role now; the Xbox
    // logo is rendered by the header below, honoring Settings > Home page > Xbox Logo.

    // Where the top line sits (the nav icons' centre): 108 px down at 1080p
    // on the console, 72 in 720-based vpx.
    readonly property real homeTopLine: vpx(72)
    // The nav icons' spacing: 88 px centre to centre at 1080p, the console's
    // (build 178; was 81).
    // (Build 354: 62 px at 1536x864 on the console, vpx(52); was vpx(88 / 1.5).)
    readonly property real navStep: vpx(62 / 1.2)
    // Build 354, the console's resting plate (C1, measured at 1536x864, px /
    // 1.2 = vpx): each nav icon in a soft see-through circle, black at 33%
    // (white on the Light background, where the icons are black), no
    // outline; the icon at rest 17 px tall (its file's box vpx(17): the
    // glyph fills about 0.85 of it), centres vpx(73) down. Focused, the
    // button looks as before (NavPill's disc and ring, the icon at 2/3).
    readonly property real navPlateAlpha: 0.33
    readonly property real navIconRest: vpx(17)
    readonly property real navLine: vpx(73)
    // Build 355, Home's layout from E's Xbox capture (D1-D3, 1536x864, px /
    // 1.2 = vpx): the rows 5 px further right (left edges 84, not 79), the
    // top row's bottom at 631 (vpx(526)), the wide row 29 px under it.
    readonly property real homeShiftX: vpx(5 / 1.2)
    readonly property real homeRowBottom: vpx(526)
    // Button help is hidden on Home (build 355, as the console): theme.qml
    // reads this. Home's own prompts only; the news reader keeps its own.
    readonly property bool hintsOff: currentHelpbarModel === gridviewHelpModel
    Item {
    id: header

        width: parent.width
        height: vpx(90)
        z: 10
        // Build 360: the whole header (profile, nav, clock and the rest)
        // fades away once you're below the promo row (the ads / Game Pass /
        // news tiles), and back when you're on it, the top row or the nav.
        // (No more LB / RB across the nav icons: the D-pad / stick.)
        readonly property bool up: mainList.currentIndex <= promoRow.myIndex
        opacity: up ? 1 : 0
        enabled: up
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Image {
        id: logo

            width: vpx(150)
            anchors { left: parent.left; leftMargin: homeMargin }
            // Logo file chosen by Settings > Home page > Xbox Logo. "None" hides it.
            source: settings.XboxLogo === "None" ? "" :
                    settings.XboxLogo === "Logo2" ? "../assets/images/Xbox-logo2.png" :
                                                    "../assets/images/Xbox-logo.png"
            // Logo Color Match: tints the logo to the current Color Layout accent.
            layer.enabled: settings.LogoColorMatch === "Yes"
            layer.effect: ColorOverlay { color: theme.accent }
            sourceSize { width: hrpx(150); height: hrpx(100) }
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: true
            // The console's line: its gamertag and nav sit about 108 px down at 1080p.
            anchors.verticalCenter: parent.top
            anchors.verticalCenterOffset: homeTopLine
            visible: settings.XboxLogo !== "None" && settings.XboxLogo !== "RetroAchievements"
        }

        // ── RetroAchievements header card ─────────────────────────────────
        // Replaces the Xbox logo when Settings > Home page > Xbox Logo = RetroAchievements.
        // Shows the same profile info as the RA overview (avatar, name, points, member).
        Item {
        id: raHeaderCard

            // (Build 355: 3 px lower at 1536x864, the console's avatar centre at 87.)
            anchors { left: parent.left; leftMargin: homeMargin; verticalCenter: parent.top; verticalCenterOffset: homeTopLine + vpx(3 / 1.2) }
            width: vpx(300); height: vpx(64)
            visible: settings.XboxLogo === "RetroAchievements"

            // Whose profile is shown (Settings › Account › Profile › Profile
            // shown on Home): RetroAchievements, Xbox, Steam, or All, which
            // shows each in turn. A service that isn't signed in or has no
            // name yet is never shown: a single choice falls back to
            // RetroAchievements (as Xbox always did), All skips it. Works
            // the same on stock Pegasus: nothing here needs Pegasus X.
            readonly property string choice: { var e = settingsEpoch; return String(settingsStore.get("Profile shown on Home", "RetroAchievements")); }
            readonly property bool raOk: cheevosData.raUserName !== ""
            readonly property bool xboxOk: xboxData.signedIn && xboxData.gamertag !== ""
            readonly property bool steamOk: steamData.configured && steamData.persona !== ""
            readonly property var avail: {
                var l = [];
                if (xboxOk) l.push("xbox");
                if (raOk) l.push("ra");
                if (steamOk) l.push("steam");
                return l;
            }
            readonly property bool rotating: choice === "All" && avail.length > 1
            property string rotSvc: "xbox"            // All: the one showing now
            property real fade: 1                     // All: the profile's opacity while one gives way to the next
            readonly property string svc: choice === "All" ? (avail.length === 0 ? "ra" : avail.indexOf(rotSvc) >= 0 ? rotSvc : avail[0])
                : choice === "Xbox" && xboxOk ? "xbox"
                : choice === "Steam" && steamOk ? "steam" : "ra"
            // What that service's profile says. Steam has no points: its
            // line is achievements unlocked, behind a trophy.
            readonly property string pAvatar: svc === "xbox" ? xboxData.gamerpic : svc === "steam" ? steamData.avatar : cheevosData.avatarUrl
            readonly property string pName: svc === "xbox" ? xboxData.gamertag : svc === "steam" ? steamData.persona : cheevosData.raUserName
            readonly property bool pScoreOn: svc === "xbox" ? xboxData.gamerscore >= 0
                : svc === "steam" ? steamData.games.length > 0
                : (cheevosData.hardcorePoints > 0 || cheevosData.softcorePoints > 0)
            readonly property string pIcon: svc === "xbox" ? "gamerscore" : svc === "steam" ? "trophy" : "points"
            // (RA: Hardcore points alone; Casual is a separate figure, never added in)
            readonly property string pScore: cheevosData.raFmt(svc === "xbox" ? xboxData.gamerscore : svc === "steam" ? steamData.totalUnlocked : cheevosData.hardcorePoints)

            // Pull a profile that is wanted but hasn't been fetched yet.
            function ensureProfile() {
                if (!visible) return;
                if (cheevosData.raUserName !== "" && cheevosData.avatarUrl === "")
                    cheevosData.loadUserProfile();
                if ((choice === "Steam" || choice === "All") && steamData.configured && steamData.persona === "")
                    steamData.loadOverview();
            }
            Component.onCompleted: ensureProfile()
            onVisibleChanged:      ensureProfile()
            onChoiceChanged:       { rotAnim.stop(); fade = 1; ensureProfile(); }      // a pick in Settings shows at once, no fade

            // All: each profile about 7 seconds; the whole profile fades
            // out, the next fades in (opacity only: nothing moves). Stops
            // while Home is hidden or the app isn't in front. The other
            // avatars are kept decoded (below), so the next one is there the
            // moment it fades in.
            Timer {
                interval: 7000; repeat: true
                running: raHeaderCard.rotating && raHeaderCard.visible && appActive && !rotAnim.running
                onTriggered: rotAnim.start()
            }
            SequentialAnimation {
            id: rotAnim
                NumberAnimation { target: raHeaderCard; property: "fade"; to: 0; duration: 450; easing.type: Easing.InOutQuad }
                ScriptAction { script: {
                    var l = raHeaderCard.avail, i = l.indexOf(raHeaderCard.svc);
                    if (l.length > 0) raHeaderCard.rotSvc = l[(i + 1) % l.length];
                } }
                PauseAnimation { duration: 80 }
                NumberAnimation { target: raHeaderCard; property: "fade"; to: 1; duration: 500; easing.type: Easing.InOutQuad }
            }
            onRotatingChanged: if (!rotating) { rotAnim.stop(); fade = 1; }
            Repeater {
                model: raHeaderCard.rotating ? raHeaderCard.avail : []
                Image {
                    visible: false
                    source: modelData === "xbox" ? xboxData.gamerpic : modelData === "steam" ? steamData.avatar : cheevosData.avatarUrl
                    sourceSize { width: hrpx(96); height: hrpx(96) }
                    asynchronous: true
                }
            }

            // The room up to the first nav button: the name gives way first.
            readonly property real room: Math.max(vpx(120), parent.width / 2 - root.navStep * 2 - vpx(18) - homeMargin - vpx(28))
            readonly property real nameRoom: room - vpx(37) - vpx(10 + 4 / 1.2)

            Row {
                anchors.verticalCenter: parent.verticalCenter
                // (Build 355: the text 4 px further right at 1536x864, from 140; vpx(10) before.)
                spacing: vpx(10 + 4 / 1.2)
                opacity: raHeaderCard.fade

                // Circular avatar, the console's gamerpic: 56 px across at
                // 1080p (vpx 37), its centre on the nav icons' line. Build
                // 163 had cut it to vpx 28 (42 px), sized against the status
                // cluster's small icons instead of the console's Home.
                Item {
                    width: vpx(37); height: vpx(37)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: raHeaderCard.pAvatar !== ""
                    Image {
                    id: raHeaderAvatar
                        anchors.fill: parent
                        source: raHeaderCard.pAvatar
                        fillMode: Image.PreserveAspectCrop
                        smooth: true; asynchronous: true
                        sourceSize { width: hrpx(96); height: hrpx(96) }
                        layer.enabled: true
                        layer.smooth: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: raHeaderAvatar.width; height: raHeaderAvatar.height
                                radius: width / 2
                            }
                        }
                    }
                    // (Build 355: no accent ring, as the console's gamerpic.)
                }

                // Name over its score line, as the console shows gamertag
                // over Gamerscore. (Rank and member-since stay on the RA
                // page.) Nothing after it: the medal that stood at the far
                // right is gone (build 233).
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: vpx(1)
                    visible: raHeaderCard.pName !== ""

                    // The gamertag: 26 px at 1080p; the score line under it 23.
                    Text {
                        text: raHeaderCard.pName
                        color: showcaseText
                        font.family: subtitleFont.name
                        font.pixelSize: fpxCurve(17, "raHeader") * 0.9      // (build 355: 10% smaller, the console's)
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, raHeaderCard.nameRoom)        // a long name is cut short before anything reaches the nav
                    }
                    Row {
                        spacing: vpx(4)
                        visible: raHeaderCard.pScoreOn
                        Image {
                            source: "../assets/images/fluent/" + raHeaderCard.pIcon + ".svg"
                            width: vpx(13 * 16 / 11); height: width                // (build 355: 16 px at 1536x864, from 11; vpx(13) before)
                            sourceSize: Qt.size(Math.round(hrpx(38)), Math.round(hrpx(38)))
                            anchors.verticalCenter: parent.verticalCenter
                            opacity: showcaseWhiteBackground ? 0.8 : 1
                        }
                        Text {
                            text: raHeaderCard.pScore
                            color: showcaseText
                            font.family: subtitleFont.name
                            font.pixelSize: fpxCurve(15, "raHeader") * 16 / 13     // (build 355: cap height 16 px at 1536x864, from 13)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }

            // Fallback hint if nobody is signed in
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Sign in to RetroAchievements"
                color: showcaseText
                opacity: 0.4
                font.family: subtitleFont.name
                font.pixelSize: fpx(13)
                visible: raHeaderCard.pName === ""
            }
        }
        // Nav buttons: each draws a NavPill (Global/NavPill.qml), as on the Xbox.
        Rectangle {
        // (None of the five clicks from taking focus: closing search or the
        // Guide gives focus back to them too. The click is played where a
        // press moves onto one: Left / Right, LB / RB, Up from the rows, hover.)
        id: homebutton
            color: "transparent"
            Rectangle { anchors.fill: parent; radius: width / 2; visible: !homebutton.focus
                        color: showcaseWhiteBackground ? Qt.rgba(1, 1, 1, navPlateAlpha) : Qt.rgba(0, 0, 0, navPlateAlpha) }   // build 354: the resting plate
            NavPill { focused: homebutton.focus; restPlate: false; light: showcaseWhiteBackground; iconSize: homebutton.focus ? Math.round(width * 2 / 3) : Math.round(navIconRest); icon: "../assets/images/icon_gamesandapps.svg"; iconFilled: "../assets/images/icon_gamesandapps_fill.svg" }

            width:  vpx(36); height: vpx(36); radius: height / 2
            anchors { verticalCenter: parent.top; verticalCenterOffset: navLine; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: -navStep * 2 }

            onFocusChanged: {
                if (focus) mainList.currentIndex = -1;
            }
            Keys.onDownPressed:  { playNav(); var r = mainList.navJump ? mainList.savedRow : 1; mainList.navJump = false; mainList.forceActiveFocus(); mainList.currentIndex = r; }
            Keys.onRightPressed:  { playNav(); discoverbutton.focus = true; }
            Keys.onPressed: {
                if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; fullLibraryScreen(); }
                if (api.keys.isCancel(event) && !event.isAutoRepeat) { event.accepted = true; if (mainList.navJump) { mainList.navJump = false; mainList.currentIndex = mainList.savedRow; } mainList.focus = true; }
            }
            MouseArea {
            id: homeMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: { if (!homebutton.focus) playNavHover(homeMouse); homebutton.focus = true; } onExited: homebutton.focus = false;
                onClicked: fullLibraryScreen();
            }
        }

        Rectangle {
        id: discoverbutton
            color: "transparent"
            Rectangle { anchors.fill: parent; radius: width / 2; visible: !discoverbutton.focus
                        color: showcaseWhiteBackground ? Qt.rgba(1, 1, 1, navPlateAlpha) : Qt.rgba(0, 0, 0, navPlateAlpha) }   // build 354: the resting plate
            NavPill { focused: discoverbutton.focus; restPlate: false; light: showcaseWhiteBackground; iconSize: discoverbutton.focus ? Math.round(width * 2 / 3) : Math.round(navIconRest); icon: "../assets/images/icon_discover.svg" }

            width:  vpx(36); height: vpx(36); radius: height / 2
            anchors { verticalCenter: parent.top; verticalCenterOffset: navLine; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: -navStep }

            onFocusChanged: {
                if (focus) mainList.currentIndex = -1;
            }
            Keys.onDownPressed:  { playNav(); var r = mainList.navJump ? mainList.savedRow : 1; mainList.navJump = false; mainList.forceActiveFocus(); mainList.currentIndex = r; }
            Keys.onLeftPressed:  { playNav(); homebutton.focus = true; }
            Keys.onRightPressed:  { playNav(); achievementsbutton.focus = true; }
            Keys.onPressed: {
                if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; discoverScreen(); }
                if (api.keys.isCancel(event) && !event.isAutoRepeat) { event.accepted = true; if (mainList.navJump) { mainList.navJump = false; mainList.currentIndex = mainList.savedRow; } mainList.focus = true; }
            }
            MouseArea {
            id: discoverMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: { if (!discoverbutton.focus) playNavHover(discoverMouse); discoverbutton.focus = true; } onExited: discoverbutton.focus = false;
                onClicked: discoverScreen();
            }
        }

        Rectangle {
        id: achievementsbutton
            color: "transparent"
            Rectangle { anchors.fill: parent; radius: width / 2; visible: !achievementsbutton.focus
                        color: showcaseWhiteBackground ? Qt.rgba(1, 1, 1, navPlateAlpha) : Qt.rgba(0, 0, 0, navPlateAlpha) }   // build 354: the resting plate
            NavPill { focused: achievementsbutton.focus; restPlate: false; light: showcaseWhiteBackground; iconSize: achievementsbutton.focus ? Math.round(width * 2 / 3) : Math.round(navIconRest); icon: "../assets/images/trophy_outline.svg"; iconFilled: "../assets/images/trophy_fill.svg" }

            width:  vpx(36); height: vpx(36); radius: height / 2
            anchors { verticalCenter: parent.top; verticalCenterOffset: navLine; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: 0 }

            onFocusChanged: {
                if (focus) mainList.currentIndex = -1;
            }
            Keys.onDownPressed:  { playNav(); var r = mainList.navJump ? mainList.savedRow : 1; mainList.navJump = false; mainList.forceActiveFocus(); mainList.currentIndex = r; }
            Keys.onLeftPressed:  { playNav(); discoverbutton.focus = true; }
            Keys.onRightPressed:  { playNav(); searchbutton.focus = true; }
            Keys.onPressed: {
                if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; achievementsScreen(true); }   // (build 359: Gaming)
                if (api.keys.isCancel(event) && !event.isAutoRepeat) { event.accepted = true; if (mainList.navJump) { mainList.navJump = false; mainList.currentIndex = mainList.savedRow; } mainList.focus = true; }
            }
            MouseArea {
            id: achievementsMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: { if (!achievementsbutton.focus) playNavHover(achievementsMouse); achievementsbutton.focus = true; } onExited: achievementsbutton.focus = false;
                onClicked: achievementsScreen(true);
            }
        }

        // Global library search — opens the shared overlay in theme.qml.
        // Same box and inset as Discover so the five icons line up.
        Rectangle {
        id: searchbutton
            color: "transparent"
            Rectangle { anchors.fill: parent; radius: width / 2; visible: !searchbutton.focus
                        color: showcaseWhiteBackground ? Qt.rgba(1, 1, 1, navPlateAlpha) : Qt.rgba(0, 0, 0, navPlateAlpha) }   // build 354: the resting plate
            NavPill { focused: searchbutton.focus; restPlate: false; light: showcaseWhiteBackground; iconSize: searchbutton.focus ? Math.round(width * 2 / 3) : Math.round(navIconRest); icon: "../assets/images/icon_search.svg" }

            width:  vpx(36); height: vpx(36); radius: height / 2
            anchors { verticalCenter: parent.top; verticalCenterOffset: navLine; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: navStep }

            onFocusChanged: {
                if (focus) mainList.currentIndex = -1;
            }
            Keys.onDownPressed:  { playNav(); var r = mainList.navJump ? mainList.savedRow : 1; mainList.navJump = false; mainList.forceActiveFocus(); mainList.currentIndex = r; }
            Keys.onLeftPressed:  { playNav(); achievementsbutton.focus = true; }
            Keys.onRightPressed:  { playNav(); settingsbutton.focus = true; }
            Keys.onPressed: {
                if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; openLibrarySearch(); }
                if (api.keys.isCancel(event) && !event.isAutoRepeat) { event.accepted = true; if (mainList.navJump) { mainList.navJump = false; mainList.currentIndex = mainList.savedRow; } mainList.focus = true; }
            }
            MouseArea {
            id: searchMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: { if (!searchbutton.focus) playNavHover(searchMouse); searchbutton.focus = true; } onExited: searchbutton.focus = false;
                onClicked: openLibrarySearch();
            }
        }

        Rectangle {
        id: settingsbutton
            color: "transparent"
            Rectangle { anchors.fill: parent; radius: width / 2; visible: !settingsbutton.focus
                        color: showcaseWhiteBackground ? Qt.rgba(1, 1, 1, navPlateAlpha) : Qt.rgba(0, 0, 0, navPlateAlpha) }   // build 354: the resting plate
            NavPill { focused: settingsbutton.focus; restPlate: false; light: showcaseWhiteBackground; iconSize: settingsbutton.focus ? Math.round(width * 2 / 3) : Math.round(navIconRest); icon: "../assets/images/settingsicon.svg"; iconFilled: "../assets/images/settingsicon_fill.svg" }

            width:  vpx(36); height: vpx(36); radius: height / 2
            anchors { verticalCenter: parent.top; verticalCenterOffset: navLine; horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: navStep * 2 }

            onFocusChanged: {
                if (focus) mainList.currentIndex = -1;
            }
            Keys.onDownPressed:  { playNav(); var r = mainList.navJump ? mainList.savedRow : 1; mainList.navJump = false; mainList.forceActiveFocus(); mainList.currentIndex = r; }
            Keys.onLeftPressed:  { playNav(); searchbutton.focus = true; }
            Keys.onPressed: {
                if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; settingsScreen(); }
                if (api.keys.isCancel(event) && !event.isAutoRepeat) { event.accepted = true; if (mainList.navJump) { mainList.navJump = false; mainList.currentIndex = mainList.savedRow; } mainList.focus = true; }
            }
            MouseArea {
            id: settingsMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: { if (!settingsbutton.focus) playNavHover(settingsMouse); settingsbutton.focus = true; } onExited: settingsbutton.focus = false;
                onClicked: settingsScreen();
            }
        }

        // ── Nav button labels — shown only for the highlighted button ─────
        Text {
            text: "Full library"
            anchors { top: homebutton.bottom; topMargin: vpx(8); horizontalCenter: homebutton.horizontalCenter }
            color: showcaseWhiteBackground ? "black" : "white"; style: showcaseWhiteBackground ? Text.Normal : Text.Outline; styleColor: Qt.rgba(0,0,0,0.7)
            font.family: subtitleFont.name; font.pixelSize: fpx(11); font.bold: true
            opacity: homebutton.focus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Text {
            text: "Discover"
            anchors { top: discoverbutton.bottom; topMargin: vpx(8); horizontalCenter: discoverbutton.horizontalCenter }
            color: showcaseWhiteBackground ? "black" : "white"; style: showcaseWhiteBackground ? Text.Normal : Text.Outline; styleColor: Qt.rgba(0,0,0,0.7)
            font.family: subtitleFont.name; font.pixelSize: fpx(11); font.bold: true
            opacity: discoverbutton.focus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Text {
            text: "RetroAchievements"
            anchors { top: achievementsbutton.bottom; topMargin: vpx(8); horizontalCenter: achievementsbutton.horizontalCenter }
            color: showcaseWhiteBackground ? "black" : "white"; style: showcaseWhiteBackground ? Text.Normal : Text.Outline; styleColor: Qt.rgba(0,0,0,0.7)
            font.family: subtitleFont.name; font.pixelSize: fpx(11); font.bold: true
            opacity: achievementsbutton.focus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Text {
            text: "Search"
            anchors { top: searchbutton.bottom; topMargin: vpx(8); horizontalCenter: searchbutton.horizontalCenter }
            color: showcaseWhiteBackground ? "black" : "white"; style: showcaseWhiteBackground ? Text.Normal : Text.Outline; styleColor: Qt.rgba(0,0,0,0.7)
            font.family: subtitleFont.name; font.pixelSize: fpx(11); font.bold: true
            opacity: searchbutton.focus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        Text {
            text: "Settings"
            anchors { top: settingsbutton.bottom; topMargin: vpx(8); horizontalCenter: settingsbutton.horizontalCenter }
            color: showcaseWhiteBackground ? "black" : "white"; style: showcaseWhiteBackground ? Text.Normal : Text.Outline; styleColor: Qt.rgba(0,0,0,0.7)
            font.family: subtitleFont.name; font.pixelSize: fpx(11); font.bold: true
            opacity: settingsbutton.focus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
		
        // Shared status cluster (clock / battery / wifi) — the global component,
        // identical to every other page. Self-anchors to this container's top-right.
        StatusCluster {
        id: homeStatus
            page: "Home"
            anchors.fill: parent
            z: 50
            dark: showcaseWhiteBackground
            rightInset: homeMargin
            topInset: homeTopLine - smallPx * 1.25 / 2
        }
    }

    // True only when every collection row is hidden (all 6 set to "None").
    // Drives the spacer below so the hero/system row settles at the bottom
    // of the screen instead of sitting up near the top with nothing below it.
    property bool allCollectionsHidden: settings.ShowcaseCollection1 === "None"
                                      && settings.ShowcaseCollection2 === "None"
                                      && settings.ShowcaseCollection3 === "None"
                                      && settings.ShowcaseCollection4 === "None"
                                      && settings.ShowcaseCollection5 === "None"
                                      && settings.ShowcaseCollection6 === "None"

    // Using an object model to build the list
    ObjectModel {
    id: mainModel

        // Empty space — background fanart shows through (Xbox dashboard style).
        // When every collection is hidden, this grows to push the hero/system
        // row down to the bottom of the screen instead of leaving it stranded
        // near the top with empty space below it.
        // The top row's bottom lands at 789 of 1080 (vpx 526), the
        // console's: its promo tiles then run 821-1045, 35 px off the bottom
        // (build 178). The console's Home has no prompt pill; with ours
        // showing (Settings › Hide button help off) the rows sit 45 px higher
        // (vpx 496, as before), so the pill doesn't cover the promo tiles'
        // labels. The row below them sits off screen until you scroll (the
        // promo row's bottom padding), as on the console.
        Item {
            width: parent.width
            // (Build 355: the hints are hidden on Home, so always the
            // console's 526; was 496 with them showing.)
            height: Math.max(homeTopLine + vpx(40), homeRowBottom - topRow.height)
        }

        // ── Top row: Jump back in ──────────────────────────────────────────
        // As on the console: the last played games, newest first, up to
        // "Top row tiles" (4–9) of them, after anything pinned to Home. The
        // tile you're on grows in place (5:3, the console's hero) while the
        // row has focus, and shrinks back when focus leaves it. One tile
        // size whatever the count: the seven-across size (one grown, six
        // small, filling the width); fewer tiles leave the rest of the row
        // empty, and eight or nine shrink only as much as they need to fit
        // (nine is the console's own size). Bottom-aligned, like the Xbox row.
        FocusScope {
        id: topRow

            property bool selected: ListView.isCurrentItem
            property int myIndex: ObjectModel.index
            readonly property int n: jumpTiles
            readonly property real gap: homeGap
            readonly property real growth: 5 / 3
            readonly property int fitN: Math.max(n, 7)
            readonly property real small: (homeContentW - (fitN - 1) * gap) / (growth + fitN - 1)
            // (Build 356: back to 354's 5:3; 355 made it 5 px smaller.)
            readonly property real big: small * growth
            readonly property bool grown: activeFocus && tiles.length > 0
            // Tile pitch. With focus, the gap is the console's and the grown
            // tile takes the rest. Without, the same tiles spread so the row
            // still spans the whole width (first tile on the left margin,
            // last on the right), as on the console.
            readonly property real stride: grown ? small + gap : (homeContentW - small) / (fitN - 1)
            readonly property real cornerR: vpx(6)
            property int cur: 0
            property int savedCur: 0
            focus: selected
            width: root.width
            height: big

            // The tiles: pins first (a game or a system), then the last
            // played games that aren't pinned or taken off the row.
            property var tiles: []
            readonly property int tileCount: tiles.length
            function rebuildTiles() {
                // Slot 1 is always the game you played last. Pins take slots
                // 2–5 (in pin order, up to four), then the rest of the last
                // played follow. With nothing played yet, the pins lead.
                var i, seen = {}, recent = [], pinned = [];
                var pinGames = {};
                for (i = 0; i < listPinned.games.count; i++) { var pg = listPinned.currentGame(i); if (pg) pinGames[shelfId(pg)] = pg; }
                var pins = homePins;
                for (i = 0; i < pins.length; i++) {
                    var k = pins[i];
                    if (k.indexOf("sys:") === 0) {
                        var sn = k.substring(4), ci = -1;
                        for (var c = 0; c < api.collections.count; c++) if (api.collections.get(c).shortName === sn) { ci = c; break; }
                        if (ci >= 0) pinned.push({ sys: true, coll: api.collections.get(ci), idx: ci, key: k, pinned: true });
                    } else if (pinGames[k]) { pinned.push({ sys: false, game: pinGames[k], key: k, pinned: true }); seen[k] = true; }
                }
                // The theme's own launch record wins when it's newer than what
                // Pegasus reports (see rememberLaunch in theme.qml).
                var rec = lastLaunchRecord();
                var first = listJump.games.count > 0 ? listJump.currentGame(0) : null;
                if (rec && rec.game && rec.game !== first && jumpAllows(rec.game)) {
                    var gt = (first && first.lastPlayed) ? first.lastPlayed.getTime() : NaN;
                    var rk = shelfId(rec.game);
                    if ((!first || isNaN(gt) || rec.t > gt) && !seen[rk]) { recent.push({ sys: false, game: rec.game, key: rk, pinned: false }); seen[rk] = true; }
                }
                for (i = 0; i < listJump.games.count && recent.length < n; i++) {
                    var g = listJump.currentGame(i); if (!g) continue;
                    var gk = shelfId(g); if (seen[gk]) continue;
                    recent.push({ sys: false, game: g, key: gk, pinned: false }); seen[gk] = true;
                }
                var out = [];
                if (recent.length > 0) out.push(recent[0]);
                for (i = 0; i < pinned.length && out.length < n; i++) out.push(pinned[i]);
                for (i = 1; i < recent.length && out.length < n; i++) out.push(recent[i]);
                tiles = out;
                if (cur >= out.length) cur = Math.max(0, out.length - 1);
                if (selected && focus) updateTopRowBackground(tiles[cur]);
            }
            // The same rules the row filters with.
            function jumpAllows(g) {
                if (!g) return false;
                if (homeHideRows[gameRowOf(g)] === true) return false;
                var id = shelfId(g);
                if (jumpExclude[id] === true) return false;
                if (!jumpShowApps && isAppEntry(g)) return false;
                return true;
            }
            function gameRowOf(g) { var r = lastLaunchRecord(); return (r && r.game === g) ? r.index : -1; }
            Connections {
                target: listJump.games
                function onRowsInserted()  { Qt.callLater(topRow.rebuildTiles) }
                function onRowsRemoved()   { Qt.callLater(topRow.rebuildTiles) }
                function onRowsMoved()     { Qt.callLater(topRow.rebuildTiles) }
                function onModelReset()    { Qt.callLater(topRow.rebuildTiles) }
                function onLayoutChanged() { Qt.callLater(topRow.rebuildTiles) }
                function onCountChanged()  { Qt.callLater(topRow.rebuildTiles) }
            }
            Connections {
                target: listPinned.games
                function onRowsInserted()  { Qt.callLater(topRow.rebuildTiles) }
                function onRowsRemoved()   { Qt.callLater(topRow.rebuildTiles) }
                function onModelReset()    { Qt.callLater(topRow.rebuildTiles) }
                function onCountChanged()  { Qt.callLater(topRow.rebuildTiles) }
            }
            readonly property int watchEpoch: homeEpoch
            onWatchEpochChanged: Qt.callLater(rebuildTiles)
            onNChanged: Qt.callLater(rebuildTiles)
            Component.onCompleted: rebuildTiles()

            function currentTile() { return tiles[cur] || null; }
            function currentTileGame() { var t = currentTile(); return (t && !t.sys) ? t.game : null; }

            onFocusChanged: {
                if (focus) { cur = savedCur; updateTopRowBackground(currentTile()); }
                else savedCur = cur;
            }
            onSelectedChanged: {
                if (selected) { if (focus) updateTopRowBackground(currentTile()); }
                else sysTileBgActive = false;   // leaving the top row — game rows take over
            }
            onCurChanged: if (focus) updateTopRowBackground(currentTile())

            // A: a game's Game Card (build 458; X plays), a system opens in Full library.
            function activateCurrent() {
                var t = currentTile(); if (!t) return;
                if (t.sys) { currentCollectionIndex = t.idx; collectionVisited = true; softwareScreen(); }
                else gameDetails(t.game);
            }
            function helpAction(button) {
                if (button === "accept") { activateCurrent(); return true; }
                return false;
            }
            Keys.onLeftPressed:  { if (cur > 0) { cur--; playNav(); } }
            Keys.onRightPressed: { if (cur < tileCount - 1) { cur++; playNav(); } }
            Keys.onPressed: {
                if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; activateCurrent(); }
            }

            Item {
            id: tileStrip
                x: homeMargin + homeShiftX; width: homeContentW; height: parent.height
                Repeater {
                    model: topRow.tiles.length
                    delegate: Item {
                    id: tile
                        readonly property var t: topRow.tiles[index] || null
                        readonly property bool isSys: !!t && t.sys
                        readonly property var game: (t && !t.sys) ? t.game : null
                        readonly property var coll: (t && t.sys) ? t.coll : null
                        readonly property bool selected: index === topRow.cur && topRow.grown
                        readonly property bool big: selected
                        readonly property real sz: big ? topRow.big : topRow.small
                        width: sz; height: sz
                        x: index * topRow.stride + ((topRow.grown && index > topRow.cur) ? (topRow.big - topRow.small) : 0)
                        y: topRow.big - sz
                        Behavior on x      { NumberAnimation { duration: animMs(180); easing.type: Easing.OutCubic } }
                        Behavior on y      { NumberAnimation { duration: animMs(180); easing.type: Easing.OutCubic } }
                        Behavior on width  { NumberAnimation { duration: animMs(180); easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: animMs(180); easing.type: Easing.OutCubic } }
                        z: selected ? 1 : 0

                        Rectangle { anchors.fill: parent; radius: topRow.cornerR; color: theme.secondary; border.width: vpx(1); border.color: "#19FFFFFF" }

                        // An imported Android app (build 183): one flat colour
                        // fills the tile, the average of the icon's own rim
                        // (AppColors.rim, worked out once per icon), with the
                        // whole icon on it, so its rounded edge melts in.
                        // Focused, it sits above the name bar.
                        readonly property bool isApp: !tile.isSys && isPegasusImport(tile.game)
                        readonly property string appIcon: isApp && tile.game.assets ? (tile.game.assets.boxFront || tile.game.assets.logo || tile.game.assets.poster || "") : ""
                        // Pegasus X: an import you picked a logo or fanart
                        // for is built from those (Global/ImportArt.qml). The
                        // row follows the Hero box art setting: in Box art
                        // only a logo of yours counts, on the app's colour.
                        // Never on stock Pegasus.
                        readonly property bool ownArt: isApp && importCustom(tile.game, settings.HeroBoxArt === "Boxfront")
                        // Build 395: with System badges on Home, a cover strip
                        // (down the left of these square tiles) is part of the
                        // box: the art starts beside it, the logo and the name
                        // clear of it (see Global/DynamicGridItem.qml).
                        readonly property var stripSpec: (homeBadges && !tile.isSys && tile.game !== null && !tile.isApp) ? SysBadges.badgeFor(systemShortOf(tile.game)) : null
                        readonly property real stripW: SysBadges.stripThick(stripSpec, Math.max(1, Math.min(width, height)), vpx(12))
                        readonly property real stripArt: stripW > 0 ? Math.max(0, Math.round(stripW * SysBadges.stripReach(stripSpec)) - topRow.cornerR) : 0
                        Loader {
                            active: tile.ownArt
                            anchors.fill: parent
                            sourceComponent: Component {
                                ImportArt {
                                    game: tile.game
                                    boxMode: settings.HeroBoxArt === "Boxfront"
                                    radius: topRow.cornerR
                                    logoBottomInset: tile.big ? nameBar.height : 0
                                    decodeSide: decodePxFor(topRow.big)      // one decode, as the row's other art: the tile grows on focus
                                }
                            }
                        }
                        Rectangle {
                            visible: tile.isApp && !tile.ownArt
                            anchors.fill: parent
                            radius: topRow.cornerR
                            color: { var v = appColors.version, pl = appColors.plateOf(tile.appIcon); return pl ? (pl.rim || pl.c) : theme.secondary; }
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }
                        Image {
                        id: appIconImg
                            visible: tile.isApp && !tile.ownArt
                            readonly property real side: tile.big ? Math.min(parent.width, parent.height - nameBar.height) : Math.min(parent.width, parent.height)
                            width: side; height: side
                            x: (parent.width - side) / 2
                            y: tile.big ? (parent.height - nameBar.height - side) / 2 : (parent.height - side) / 2
                            source: tile.ownArt ? "" : tile.appIcon
                            sourceSize { width: appIconPx; height: appIconPx }   // the theme-wide request: one cached decode per app
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true; smooth: true; cache: true
                        }
                        // The art, decoded once at the big size so growing
                        // doesn't decode again; rounded by one shader pass.
                        Image {
                        id: art
                            anchors.fill: parent
                            anchors.leftMargin: tile.stripArt   // (build 395: beside a cover strip)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true; cache: true
                            source: tile.isApp ? "" : tile.isSys ? sysArtSource(tile.coll) : heroArtSource(tile.game)
                            sourceSize: Qt.size(decodePxFor(topRow.big), decodePxFor(topRow.big))
                            visible: status === Image.Ready && artFx.failed
                            opacity: tile.isSys ? (tile.selected ? 0.9 : 0.6) : 1
                        }
                        RoundedArt {
                        id: artFx
                            anchors.fill: art
                            source: art
                            crop: true
                            radius: topRow.cornerR
                            opacity: art.opacity
                            visible: art.status === Image.Ready && !failed
                        }
                        // A game's logo over fanart / a screenshot (box art
                        // carries its own title); a system's logo always.
                        Image {
                            anchors.fill: parent
                            anchors.margins: tile.isSys ? parent.width * 0.12 : vpx(10)
                            anchors.leftMargin: tile.isSys ? parent.width * 0.12 : vpx(10) + tile.stripW   // (build 395: clear of a cover strip)
                            anchors.bottomMargin: tile.isSys ? parent.width * 0.12 : (tile.big ? vpx(32) : vpx(10))
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true; smooth: true
                            source: tile.isSys ? systemLogoSource(tile.coll)
                                  : ((tile.game && !tile.isApp && tile.game.assets.logo && settings.HeroBoxArt !== "Boxfront") ? tile.game.assets.logo : "")
                            sourceSize: Qt.size(decodePxFor(topRow.big), decodePxFor(topRow.big))
                            visible: source != ""
                            opacity: tile.isSys ? (tile.selected ? 1 : 0.85) : 1
                        }
                        // The system badge (Settings › Home › System badges on Home; off
                        // by default, as the console's tiles carry none).
                        Loader {
                            active: homeBadges && !tile.isSys && tile.game !== null
                            anchors.fill: parent
                            z: 20
                            sourceComponent: Component { SystemBadge { system: systemShortOf(tile.game); source: systemBadgeSource(tile.game); focused: tile.selected; reduceMotion: false; artRadius: topRow.cornerR; decodeSide: topRow.big } }
                        }
                        // Pinned to Home: the console's tab in the corner.
                        Loader {
                            active: !!tile.t && tile.t.pinned
                            anchors { right: parent.right; top: parent.top }
                            width: parent.width * 0.2; height: width
                            z: 21
                            sourceComponent: Component { PinTab { radius: topRow.cornerR } }
                        }
                        // The name, along the bottom of the big tile.
                        Item {
                        id: nameBar
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            // (Build 400) Full width, over a cover strip (z above
                            // the badge's 20), the name from the tile's left edge.
                            z: 22
                            // (Build 355: 10 px above and below the text at 1536x864, the
                            // console's 65 px band for two lines; vpx(12) in all before.)
                            height: Math.max(vpx(26), topRow.big * 0.17, nameText.contentHeight + vpx(20 / 1.2))
                            opacity: tile.big ? 1 : 0
                            visible: opacity > 0
                            Behavior on opacity { NumberAnimation { duration: 120 } }
                            // (Build 357) The name is laid out at the focused
                            // tile's full width; while the tile grows or shrinks
                            // the bar cuts it off instead of re-wrapping it.
                            clip: true
                            readonly property real r: Math.min(topRow.cornerR, height)
                            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: parent.height - parent.r; color: "#99000000" }
                            Item {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                height: nameBar.r; clip: true
                                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: nameBar.r * 2; radius: nameBar.r; color: "#99000000" }
                            }
                            Text {
                            id: nameText
                                anchors { left: parent.left; leftMargin: vpx(8 - 1 / 1.2); verticalCenter: parent.verticalCenter }   // (build 355: vpx(8) before)
                                // (Build 357: one width, the big tile's, so the
                                // lines never break differently mid-animation;
                                // vpx(6) on the right as before.)
                                width: topRow.big - vpx(8 - 1 / 1.2) - vpx(6)
                                text: tile.isSys ? (tile.coll ? tile.coll.name : "") : (tile.game ? tile.game.title : "")
                                color: "white"; font.family: subtitleFont.name
                                // textCurves.topRowName, capped so two lines fit the bar
                                // without covering much more than a third of the tile.
                                // (Build 356: back to 354's size; 355 made it 18% smaller.)
                                font.pixelSize: Math.min(fpxCurve(11, "topRowName"), topRow.big * 0.12)
                                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                            }
                        }
                        Loader {
                            anchors.fill: parent
                            active: tile.selected
                            z: 30
                            sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: topRow.cornerR } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: settings.MouseHover == "Yes"
                            function hoverSelect() { if (tile.selected || !pointerMoved()) return; playNav(); mainList.currentIndex = topRow.myIndex; topRow.cur = index; }
                            onEntered: hoverSelect()
                            onPositionChanged: hoverSelect()
                            onClicked: { if (tile.selected) topRow.activateCurrent(); else { mainList.currentIndex = topRow.myIndex; topRow.cur = index; } }
                        }
                    }
                }
            }
        }

        // ── The four promo tiles under the row ─────────────────────────────────────────────────────────────────
        // Browse your games, RetroAchievements, a fanart slideshow, Play
        // something new; each can be turned off in Settings › Home, and the
        // rest close up from the left.
        FocusScope {
        id: promoRow

            property bool selected: ListView.isCurrentItem
            property int myIndex: ObjectModel.index
            // The console's promo tiles: 398 x 225 at 1080p (0.565), 36 apart, 32
            // below the row.
            readonly property real topPad: vpx(29 / 1.2)          // (build 355: 29 px at 1536x864; vpx(21) before)
            readonly property real gap: vpx(24)
            readonly property real boxW: (homeContentW - gap * 3) / 4
            readonly property real boxH: boxW * 0.565
            readonly property var on: promoTilesOn
            readonly property var shown: { var a = []; for (var i = 0; i < 4; i++) if (on[i]) a.push(i); return a; }
            property int cur: 0
            property int savedCur: 0
            focus: selected
            // Visibility and height come from the tile list, never from
            // `enabled`: Pegasus disables the whole theme (enabled: focus on
            // its Loader) while its own menu is open, and an inherited
            // enabled=false would collapse this row until the menu closes.
            readonly property bool hasTiles: shown.length > 0
            enabled: hasTiles
            visible: hasTiles
            width: root.width
            height: hasTiles ? topPad + boxH + vpx(56) : 0   // the next row's title starts below the screen

            function currentTile() { return promoTiles.itemAt(shown[cur]) || null; }
            onFocusChanged: { if (focus) { cur = Math.min(savedCur, Math.max(0, shown.length - 1)); } else savedCur = cur; }
            onSelectedChanged: if (selected) sysTileBgActive = false
            function activateCurrent() { var b = currentTile(); if (b && b.item) b.item.activate(); }
            function helpAction(button) { if (button === "accept") { activateCurrent(); return true; } return false; }
            Keys.onLeftPressed:  { if (cur > 0) { cur--; playNav(); } }
            Keys.onRightPressed: { if (cur < shown.length - 1) { cur++; playNav(); } }
            Keys.onPressed: { if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; activateCurrent(); } }

            Item {
                x: homeMargin + homeShiftX; y: promoRow.topPad; width: homeContentW; height: promoRow.boxH
                Repeater {
                id: promoTiles
                    model: 4
                    delegate: Loader {
                        readonly property int slot: promoRow.shown.indexOf(index)
                        readonly property bool selected: slot === promoRow.cur && promoRow.focus
                        active: promoRow.on[index]
                        visible: active
                        x: Math.max(0, slot) * (promoRow.boxW + promoRow.gap)
                        width: promoRow.boxW; height: promoRow.boxH
                        // The live tiles' feed (Game Pass third, Xbox news fourth).
                        readonly property var feed: index === 2 ? passFeed : newsFeed
                        sourceComponent: index === 0 ? browsePromo : index === 1 ? (homeTile2 === "Random genre" ? genrePromo : raPromo)
                                       : index === 2 ? (homeTile3 === "Game Pass" ? feedPromo : retroPromo)
                                       : (homeTile4 === "Play something new" ? newPromo : feedPromo)
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: settings.MouseHover == "Yes"
                            function hoverSelect() { if (selected || !pointerMoved() || slot < 0) return; playNav(); mainList.currentIndex = promoRow.myIndex; promoRow.cur = slot; }
                            onEntered: hoverSelect()
                            onPositionChanged: hoverSelect()
                            onClicked: { if (selected) promoRow.activateCurrent(); else if (slot >= 0) { mainList.currentIndex = promoRow.myIndex; promoRow.cur = slot; } }
                        }
                    }
                }
            }
        }

        HorizontalCollection {
        id: list1
            ownScreen: "showcasescreen"
            badges: homeBadges
            property bool selected: ListView.isCurrentItem
            property var currentList: list1
            property var collection: collection1

            enabled: collection.enabled
            visible: collection.enabled


            height: collection.height

            itemWidth: collection.itemWidth
            itemHeight: collection.itemHeight
            boxArt: collection.boxArt === true
            boxStyle: collection.boxStyle || "Box Art"
            homeLimit: collection.homeLimit || 6; homeGap: homeCollectionGap
            onMoreActivated: openCollectionMore(currentList)

            title: collection.title
            search: collection.search

            focus: selected
            width: homeCollectionSpan
            x: homeCollectionX

            savedIndex: (storedHomePrimaryIndex === currentList.ObjectModel.index) ? storedHomeSecondaryIndex : 0

            onActivateSelected: storedHomeSecondaryIndex = currentIndex;
            onActivate: { if (!selected) { mainList.currentIndex = currentList.ObjectModel.index; } }
            onListHighlighted: mainList.currentIndex = currentList.ObjectModel.index      // (the tile played the click: hoverSelect)
            onCurrentIndexChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
            onSelectedChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
        }

        HorizontalCollection {
        id: list2
            ownScreen: "showcasescreen"
            badges: homeBadges
            property bool selected: ListView.isCurrentItem
            property var currentList: list2
            property var collection: collection2

            enabled: collection.enabled
            visible: collection.enabled


            height: collection.height

            itemWidth: collection.itemWidth
            itemHeight: collection.itemHeight
            boxArt: collection.boxArt === true
            boxStyle: collection.boxStyle || "Box Art"
            homeLimit: collection.homeLimit || 6; homeGap: homeCollectionGap
            onMoreActivated: openCollectionMore(currentList)

            title: collection.title
            search: collection.search

            focus: selected
            width: homeCollectionSpan
            x: homeCollectionX

            savedIndex: (storedHomePrimaryIndex === currentList.ObjectModel.index) ? storedHomeSecondaryIndex : 0

            onActivateSelected: storedHomeSecondaryIndex = currentIndex;
            onActivate: { if (!selected) { mainList.currentIndex = currentList.ObjectModel.index; } }
            onListHighlighted: mainList.currentIndex = currentList.ObjectModel.index      // (the tile played the click: hoverSelect)
            onCurrentIndexChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
            onSelectedChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
        }

        // ── Group rows: groups added to Home (Groups page › Add to Home) ──
        // Build 376: after Collection 2, ten slots (homeGroupCap), in Home's
        // order; a slot with no group costs nothing (disabled, 0 high).
        HomeGroupRow { id: grp1; slot: 0 }
        HomeGroupRow { id: grp2; slot: 1 }
        HomeGroupRow { id: grp3; slot: 2 }
        HomeGroupRow { id: grp4; slot: 3 }
        HomeGroupRow { id: grp5; slot: 4 }
        HomeGroupRow { id: grp6; slot: 5 }
        HomeGroupRow { id: grp7; slot: 6 }
        HomeGroupRow { id: grp8; slot: 7 }
        HomeGroupRow { id: grp9; slot: 8 }
        HomeGroupRow { id: grp10; slot: 9 }

        // ── Game rows: games set to Home (Set to Home) ──────────────────
        // Build 377: right after the group rows, ten slots (homeGameCap),
        // in Home's order; an empty slot costs nothing (disabled, 0 high).
        HomeGameRow { slot: 0 }
        HomeGameRow { slot: 1 }
        HomeGameRow { slot: 2 }
        HomeGameRow { slot: 3 }
        HomeGameRow { slot: 4 }
        HomeGameRow { slot: 5 }
        HomeGameRow { slot: 6 }
        HomeGameRow { slot: 7 }
        HomeGameRow { slot: 8 }
        HomeGameRow { slot: 9 }

        HorizontalCollection {
        id: list3
            ownScreen: "showcasescreen"
            badges: homeBadges
            property bool selected: ListView.isCurrentItem
            property var currentList: list3
            property var collection: collection3

            enabled: collection.enabled
            visible: collection.enabled


            height: collection.height

            itemWidth: collection.itemWidth
            itemHeight: collection.itemHeight
            boxArt: collection.boxArt === true
            boxStyle: collection.boxStyle || "Box Art"
            homeLimit: collection.homeLimit || 6; homeGap: homeCollectionGap
            onMoreActivated: openCollectionMore(currentList)

            title: collection.title
            search: collection.search

            focus: selected
            width: homeCollectionSpan
            x: homeCollectionX

            savedIndex: (storedHomePrimaryIndex === currentList.ObjectModel.index) ? storedHomeSecondaryIndex : 0

            onActivateSelected: storedHomeSecondaryIndex = currentIndex;
            onActivate: { if (!selected) { mainList.currentIndex = currentList.ObjectModel.index; } }
            onListHighlighted: mainList.currentIndex = currentList.ObjectModel.index      // (the tile played the click: hoverSelect)
            onCurrentIndexChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
            onSelectedChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
        }

        HorizontalCollection {
        id: list4
            ownScreen: "showcasescreen"
            badges: homeBadges
            property bool selected: ListView.isCurrentItem
            property var currentList: list4
            property var collection: collection4

            enabled: collection.enabled
            visible: collection.enabled


            height: collection.height

            itemWidth: collection.itemWidth
            itemHeight: collection.itemHeight
            boxArt: collection.boxArt === true
            boxStyle: collection.boxStyle || "Box Art"
            homeLimit: collection.homeLimit || 6; homeGap: homeCollectionGap
            onMoreActivated: openCollectionMore(currentList)

            title: collection.title
            search: collection.search

            focus: selected
            width: homeCollectionSpan
            x: homeCollectionX

            savedIndex: (storedHomePrimaryIndex === currentList.ObjectModel.index) ? storedHomeSecondaryIndex : 0

            onActivateSelected: storedHomeSecondaryIndex = currentIndex;
            onActivate: { if (!selected) { mainList.currentIndex = currentList.ObjectModel.index; } }
            onListHighlighted: mainList.currentIndex = currentList.ObjectModel.index      // (the tile played the click: hoverSelect)
            onCurrentIndexChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
            onSelectedChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
        }

        HorizontalCollection {
        id: list5
            ownScreen: "showcasescreen"
            badges: homeBadges
            property bool selected: ListView.isCurrentItem
            property var currentList: list5
            property var collection: collection5

            enabled: collection.enabled
            visible: collection.enabled


            height: collection.height

            itemWidth: collection.itemWidth
            itemHeight: collection.itemHeight
            boxArt: collection.boxArt === true
            boxStyle: collection.boxStyle || "Box Art"
            homeLimit: collection.homeLimit || 6; homeGap: homeCollectionGap
            onMoreActivated: openCollectionMore(currentList)

            title: collection.title
            search: collection.search

            focus: selected
            width: homeCollectionSpan
            x: homeCollectionX

            savedIndex: (storedHomePrimaryIndex === currentList.ObjectModel.index) ? storedHomeSecondaryIndex : 0

            onActivateSelected: storedHomeSecondaryIndex = currentIndex;
            onActivate: { if (!selected) { mainList.currentIndex = currentList.ObjectModel.index; } }
            onListHighlighted: mainList.currentIndex = currentList.ObjectModel.index      // (the tile played the click: hoverSelect)
            onCurrentIndexChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
            onSelectedChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
        }

        HorizontalCollection {
        id: list6
            ownScreen: "showcasescreen"
            badges: homeBadges
            property bool selected: ListView.isCurrentItem
            property var currentList: list6
            property var collection: collection6

            enabled: collection.enabled
            visible: collection.enabled


            height: collection.height

            itemWidth: collection.itemWidth
            itemHeight: collection.itemHeight
            boxArt: collection.boxArt === true
            boxStyle: collection.boxStyle || "Box Art"
            homeLimit: collection.homeLimit || 6; homeGap: homeCollectionGap
            onMoreActivated: openCollectionMore(currentList)

            title: collection.title
            search: collection.search

            focus: selected
            width: homeCollectionSpan
            x: homeCollectionX

            savedIndex: (storedHomePrimaryIndex === currentList.ObjectModel.index) ? storedHomeSecondaryIndex : 0

            onActivateSelected: storedHomeSecondaryIndex = currentIndex;
            onActivate: { if (!selected) { mainList.currentIndex = currentList.ObjectModel.index; } }
            onListHighlighted: mainList.currentIndex = currentList.ObjectModel.index      // (the tile played the click: hoverSelect)
            onCurrentIndexChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
            onSelectedChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
        }

        // ── Back to top ──────────────────────────────────────────────────
        // The console's: a plain dark rounded box at the rows' left margin,
        // 274 x 91 at 1080p, "BACK TO TOP" centred in capitals, no icon; the
        // green frame when you're on it. A goes back to the top row.
        FocusScope {
        id: backTop
            property bool selected: ListView.isCurrentItem
            property int myIndex: ObjectModel.index
            focus: selected
            width: root.width
            height: vpx(60) + vpx(26)
            // (Build 360) All the way up, on the top row's first tile,
            // however many rows are on. It used to glide to the list's
            // origin as it was when the glide began: from this far down the
            // rows above weren't made yet, the origin moved as they were,
            // and the page came to rest above the top (nothing on screen).
            // Now the list itself is put at its beginning, as the wrap from
            // the last row already did.
            function activateCurrent() {
                playAccept();
                topRow.cur = 0; topRow.savedCur = 0;
                glideTop.stop();
                mainList.glideMode();
                mainList.navJump = true;                 // (no glide from the index change)
                mainList.currentIndex = topRow.myIndex;
                mainList.navJump = false;
                mainList.positionViewAtBeginning();
                mainList.snapMode = ListView.SnapOneItem;
            }
            function helpAction(button) { if (button === "accept") { activateCurrent(); return true; } return false; }
            Keys.onPressed: { if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; activateCurrent(); } }
            onSelectedChanged: if (selected) { sysTileBgActive = false; }
            Rectangle {
            id: backBox
                x: homeMargin; y: vpx(6)
                width: vpx(183); height: vpx(60); radius: vpx(6)
                color: backTop.focus ? "#3C3C3C" : "#313131"
                Text {
                    anchors.centerIn: parent
                    text: "BACK TO TOP"
                    color: "white"; font.family: subtitleFont.name; font.pixelSize: fpxCurve(16, "backToTop"); font.letterSpacing: 0.5
                }
                Loader {
                    anchors.fill: parent
                    active: backTop.focus
                    sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: backBox.radius } }
                }
                MouseArea { anchors.fill: parent; onClicked: backTop.activateCurrent() }
            }
        }
    }


    // ── Closest-column vertical navigation ──────────────────────────────
    // Moving between rows carries the horizontal position across: pick the item
    // in the destination row whose on-screen centre is nearest the item we were
    // just on, instead of restoring that row's own remembered index.
    function navRowCenterX() {
        var list = null;
        if (mainList.currentIndex === topRow.myIndex) {
            var t = topRow.currentTile(); if (!t) return -1;
            return homeMargin + topRow.cur * topRow.stride + (topRow.big) / 2;
        }
        if (mainList.currentIndex === promoRow.myIndex) {
            var b = promoRow.currentTile(); if (!b) return -1;
            return b.mapToItem(root, b.width / 2, 0).x;
        }
        if (mainList.currentItem && (mainList.currentItem.groupRow === true || mainList.currentItem.gameRow === true)) return mainList.currentItem.centerX();
        if (mainList.currentItem && mainList.currentItem.collectionList) list = mainList.currentItem.collectionList;
        if (mainList.currentItem && mainList.currentItem.onMore === true && list.footerItem) {   // the More tile (build 381)
            var f = list.footerItem; return f.mapToItem(root, f.width / 2, 0).x;
        }
        if (!list || !list.currentItem) return -1;
        var c = list.currentItem;
        return c.mapToItem(root, c.width / 2, 0).x;          // screen-x centre of current item
    }
    function navNearestIndex(list, tileW, spacing, screenX, count) {
        if (!list || count <= 0 || screenX < 0) return 0;
        var unit = tileW + spacing;
        if (unit <= 0) return 0;
        var local = list.mapFromItem(root, screenX, 0).x;    // x inside the list's viewport
        var i = Math.round((list.contentX + local - tileW / 2) / unit);
        if (i < 0) i = 0;
        if (i > count - 1) i = count - 1;
        return i;
    }
    function navNextEnabled(from, dir) {
        var i = from + dir;
        while (i >= 0 && i < mainList.count) {
            var it = mainList.itemAtIndex(i);
            if (!it || it.enabled) return i;
            i += dir;
        }
        return from;
    }
    // Pre-seat the destination row's savedIndex to the nearest column BEFORE we move,
    // so the row restores straight to that item in ONE step. (Overriding the index
    // AFTER the move changed highlightedGame twice mid-crossfade — that was the flicker.)
    function navPreset(destIndex, screenX, dir) {
        // A group row (build 376) seats its line too: the first coming
        // down, the last coming up; with no column to match, the first.
        var gr = mainList.itemAtIndex(destIndex);
        if (gr && (gr.groupRow === true || gr.gameRow === true)) { gr.seatFrom(screenX, dir || 1); return; }   // (build 378: the game rows too)
        if (screenX < 0) return;
        if (destIndex === topRow.myIndex) {
            var unit = topRow.stride, k = Math.round((screenX - homeMargin - topRow.small / 2) / unit);
            topRow.savedCur = Math.max(0, Math.min(topRow.tileCount - 1, k));
        } else if (destIndex === promoRow.myIndex) {
            var bu = promoRow.boxW + promoRow.gap, bk = Math.round((screenX - homeMargin - promoRow.boxW / 2) / bu);
            promoRow.savedCur = Math.max(0, Math.min(promoRow.shown.length - 1, bk));
        } else {
            var it = mainList.itemAtIndex(destIndex);
            if (!it || !it.collectionList) return;
            var list = it.collectionList;
            var unit = it.itemWidth + list.spacing;
            if (unit <= 0) return;
            var local = list.mapFromItem(root, screenX, 0).x;
            var i = Math.round((list.contentX + local - it.itemWidth / 2) / unit);
            if (i < 0) i = 0;
            if (i > list.count - 1) i = list.count - 1;
            it.savedIndex = i;
        }
    }

    ListView {
    id: mainList
        z: 2   // above dim overlay (z:1) so tiles render at full brightness
        // When the nav bar is reached via the LB/RB shortcut we must NOT glide the
        // page to the top; remember the row so we can restore it on the way back.
        property bool navJump: false
        property int  savedRow: 1
        onActiveFocusChanged: {
            if (activeFocus && navJump) {            // safety net (e.g. returning from a sub-screen)
                navJump = false;
                if (currentIndex < 0) currentIndex = savedRow;
            }
        }

        anchors.fill: parent
        model: mainModel
        focus: true
        // Snaps while the wheel spins, so a fast spin doesn't queue a slide per notch.
        highlightMoveDuration: homeWheel.busy ? 0 : animMs(200)
        highlightRangeMode: ListView.ApplyRange 
        preferredHighlightBegin: header.height
        preferredHighlightEnd: parent.height - vpx(100)
        snapMode: ListView.SnapOneItem
        keyNavigationWraps: true
        currentIndex: Math.max(1, storedHomePrimaryIndex)   // 0 is the spacer
        
        cacheBuffer: 1000
        footer: Item { height: vpx(50) }

        // When landing on the top row (hero box / system tiles), glide the
        // whole page smoothly to the very top. positionViewAtBeginning() sets
        // contentY in C++ (instant, bypasses Behaviors), so instead we animate
        // contentY explicitly and disable the highlight range while it runs so
        // the ListView's own positioning can't override the animation.
        NumberAnimation {
            id: glideTop
            target: mainList; property: "contentY"; to: mainList.originY
            duration: 220; easing.type: Easing.OutCubic
            // Row snapping back on once the glide has landed (see glideMode).
            onRunningChanged: if (!running) mainList.snapMode = ListView.SnapOneItem
        }
        // The page moves two ways: following the focused row (ApplyRange) and
        // the glide to the top strip (NoHighlightRange + glideTop). Row
        // snapping (SnapOneItem, for the wheel and touch) is OFF while the
        // glide runs: changing highlightRangeMode makes the list re-snap to a
        // whole row, which jumped the page ~40 px the wrong way as the glide
        // began. On a fast screen that landed a frame into the glide, drawn
        // at the old position: the whole strip flashed. (Measured: switching
        // the mode alone moved contentY 231 -> 270 before the glide started.)
        function glideMode() {
            snapMode = ListView.NoSnap;
            highlightRangeMode = ListView.NoHighlightRange;
        }
        function followMode() {
            glideTop.stop();
            highlightRangeMode = ListView.ApplyRange;
            snapMode = ListView.SnapOneItem;
        }
        onCurrentIndexChanged: {
            if (navJump) return;            // jumping to/from the nav bar: leave scroll position alone
            if (currentIndex <= 2) {
                glideTop.stop();            // stopping turns snapping back on, so first
                glideMode();
                glideTop.start();
            } else {
                followMode();
            }
        }

        // (Build 368: Up / Down's moves are functions, so LT / RT take the
        // same one-row step; the root's Keys.onPressed.)
        Keys.onUpPressed: rowUp()
        Keys.onDownPressed: rowDown()
        function rowUp() {
            if (currentIndex <= 1) { playNav(); homebutton.focus = true; return; }
            // Work out where we're going first, then go there in ONE step.
            // (It used to step a row at a time past hidden rows, and only
            // switched to glide mode when leaving row 2.)
            var dest = navNextEnabled(currentIndex, -1);
            if (dest === currentIndex) return;
            navPreset(dest, navRowCenterX(), -1);   // seat nearest column before moving
            playNav();
            // Landing on the strip: the glide owns the whole move.
            if (dest <= 2) glideMode();
            currentIndex = dest;
        }
        function rowDown() {
            // (Build 360) Back to top is the bottom: Down does nothing (it
            // wrapped round to the top row).
            if (currentIndex === backTop.myIndex) return;
            navPreset(navNextEnabled(currentIndex, 1), navRowCenterX(), 1);   // seat nearest column before moving
            playNav();
            // Leaving the top zone (index >= 1): restore ApplyRange BEFORE the
            // index changes, otherwise the list's internal repositioning runs
            // while still in NoHighlightRange and never scrolls down. (At index
            // 0 we leave it alone so landing on the first row stays glued to top.)
            if (currentIndex >= 2) followMode();
            var before = currentIndex;
            do {
                incrementCurrentIndex();
            } while (!currentItem.enabled);
            // Index 0 is the empty spacer that lets the background show at the
            // top — it's "enabled" but has nothing to focus, so wrapping off the
            // last collection used to land there and need a second press to
            // reach the system tiles. Step past it in one go.
            if (currentIndex === 0) incrementCurrentIndex();

            // Wrapped from the last collection back to the top: ApplyRange was
            // switched on above and had already snapped contentY partway, so the
            // glide started from the wrong place and the system tiles came to
            // rest half off-screen. Settle the top zone explicitly instead.
            if (currentIndex < before) {
                glideTop.stop();
                glideMode();
                positionViewAtBeginning();
                snapMode = ListView.SnapOneItem;
            }
        }
    }

    // Wheel moves the selected ROW. Only while the rows themselves are
    // focused — with a header button focused the wheel would otherwise move
    // a list the user isn't in. navJump/savedRow are left alone: this is an
    // ordinary row change, not a jump to the nav bar.
    WheelNav {
    id: homeWheel
        anchors.fill: mainList
        view: mainList
        columns: 1
        active: mainList.activeFocus
        onStepped: function(quiet) { if (!quiet) playNav(); }
    }

    // Global input handling for the screen
    // Mouse back button: mirrors B exactly. On the Showcase that means
    // Discover from the rows — and, from a header button, returning to the
    // rows (restoring the saved row so a navJump doesn't glide to the top),
    // which is what those buttons' own B handlers do.
    // Clickable prompts (theme.qml helpClick). Tiles and the system row take
    // A themselves; this covers the header buttons and the page's own keys.
    // B is left to mouseBack(), which mirrors it.
    function helpAction(button) {
        if (button === "filters") { openLibrarySearch(); return true; }     // (build 415: Y = Search)
        if (button === "menu")    { openHomeSheet(); return true; }        // (build 457: everywhere on Home)
        if (button === "details") { playHomeTile(); return true; }        // (build 458: Play)
        if (button !== "accept") return false;
        if (homebutton.activeFocus)         fullLibraryScreen();
        else if (discoverbutton.activeFocus)     discoverScreen();
        else if (achievementsbutton.activeFocus) achievementsScreen(true);
        else if (searchbutton.activeFocus)       openLibrarySearch();
        else if (settingsbutton.activeFocus)     settingsScreen();
        return true;
    }

    function mouseBack() {
        if (!mainList.activeFocus) {
            if (mainList.navJump) { mainList.navJump = false; mainList.currentIndex = mainList.savedRow; }
            mainList.focus = true;
            return;
        }
        discoverScreen();
    }

    Keys.onPressed: {
        // Safety net: the stick / D-pad or A only reach here when nothing
        // below took them. With the nav bar or a row focused that's just an
        // edge (no tile further that way); otherwise focus was lost, so put
        // it back on the grid. The press that finds it lost re-seats focus.
        var moveOrA = event.key === Qt.Key_Up || event.key === Qt.Key_Down || event.key === Qt.Key_Left
                      || event.key === Qt.Key_Right || api.keys.isAccept(event);
        if (moveOrA && focusLost()) {
            event.accepted = true;
            reseatFocus();
            return;
        }
        // Search (build 415, ref S01: Y on Home is Search, as on the console;
        // Settings stays on the nav bar and in the Guide)
        if (api.keys.isFilters(event) && !event.isAutoRepeat) {
            event.accepted = true;
            openLibrarySearch();
        }
        // X (build 458): plays the game or app you're on, as More options'
        // Play game does; anywhere else on Home it does nothing. Always
        // taken, so Pegasus doesn't act on it.
        if (api.keys.isDetails(event)) {
            event.accepted = true;
            if (!event.isAutoRepeat) playHomeTile();
        }
        // Start / Menu — More options, everywhere on Home (build 457). A tile
        // with its own options lists them; anywhere else (the nav bar, Back
        // to top, the other promo tiles, a More tile) the sheet has Refresh
        // Home and Customise Home. Pegasus's own menu stays on B.
        if (event.key === 1048587 && !event.isAutoRepeat) {
            event.accepted = true;
            openHomeSheet();
            return;
        }
        // B is left to Pegasus, which opens its own menu (themes, settings,
        // quit). Discover is on the nav bar.
        // LB / RB do nothing on Home's rows (build 363): the jump to the nav
        // bar landed on a header that stays faded and disabled below the
        // promo row (build 360), so the nav couldn't be used. Taken here so
        // Pegasus doesn't act on them either. Up reaches the nav bar.
        if (api.keys.isPrevPage(event) || api.keys.isNextPage(event)) {
            event.accepted = true;
        }
        // LT / RT (build 368): one row up / down, exactly as Up / Down (Home
        // is row by row; the Guide's triggers jump to its top / bottom, its
        // own). On the rows; on the nav bar RT is its Down (into the rows)
        // and LT does nothing, as Up there. One row per press.
        if (api.keys.isPageUp(event) || api.keys.isPageDown(event)) {
            if (mainList.activeFocus) {
                event.accepted = true;
                if (!event.isAutoRepeat) { if (api.keys.isPageDown(event)) mainList.rowDown(); else mainList.rowUp(); }
            } else if (homebutton.activeFocus || discoverbutton.activeFocus || achievementsbutton.activeFocus
                       || searchbutton.activeFocus || settingsbutton.activeFocus) {
                event.accepted = true;
                if (!event.isAutoRepeat && api.keys.isPageDown(event)) {
                    playNav(); var r = mainList.navJump ? mainList.savedRow : 1; mainList.navJump = false; mainList.forceActiveFocus(); mainList.currentIndex = r;
                }
            }
        }
    }

    // ── Collection rows' prompts (build 383, M02, M03, M12) ─────────────
    // Home shows no prompts (build 355) except on Collections 1-6: a game
    // tile has its More options (Start) and Y Search (build 415; was Y
    // Settings), the More tile only Y Search. They change as a cut 200 ms
    // after focus moves (M12).
    // (Build 457: X no longer refreshes; More options shows everywhere.)
    readonly property string collectionHintNow: {
        var it = mainList.currentItem;
        if (!mainList.activeFocus || !it || !it.collectionList || !(it.homeLimit > 0)) return "";
        return it.onMore === true ? "more" : "game";
    }
    property string collectionHint: ""
    onCollectionHintNowChanged: collectionHintCut.restart()
    Timer {
    id: collectionHintCut
        interval: 200
        onTriggered: {
            root.collectionHint = root.collectionHintNow;
            // only over Home's own prompts, never another screen's
            if (currentHelpbarModel === gridviewHelpModel || currentHelpbarModel === homeGameHelpModel
                || currentHelpbarModel === homeMoreHelpModel)
                currentHelpbarModel = root.homeBaseHelp();
        }
    }
    function homeBaseHelp() {
        return collectionHint === "more" ? homeMoreHelpModel : collectionHint === "game" ? homeGameHelpModel : gridviewHelpModel;
    }
    ListModel {
        id: homeGameHelpModel
        // (Build 458) Play on X. The bar draws right to left with More
        // options always leftmost, so listing Play after Search puts it
        // next to More options: More options, Play, Search.
        ListElement { name: "More options"; button: "menu"; icon: ""; keep: false }
        ListElement { name: "Search"; button: "filters"; icon: ""; keep: true }
        ListElement { name: "Play"; button: "details"; icon: ""; keep: false }
    }
    ListModel {
        id: homeMoreHelpModel
        ListElement { name: "More options"; button: "menu"; icon: ""; keep: false }
        ListElement { name: "Search"; button: "filters"; icon: ""; keep: true }
    }

    // Helpbar buttons
    ListModel {
        id: gridviewHelpModel
        // (Build 457) Start opens More options everywhere on Home; X's
        // Refresh is gone (Refresh Home is in the sheet).

        // `icon` must be declared on the FIRST element: a ListModel fixes its
        // roles from element one, so a role introduced later is ignored.
        // Empty means "use the controller glyph for `button`".
        ListElement {
            name: "More options"
            button: "menu"
            icon: ""
        }
    }

    // ── Focus safety net ─────────────────────────────────────────────────
    // Coming back to Home (from All Games, or anywhere), the item that held
    // focus can be gone: Home re-picks its rows when it regains focus
    // (Recommended, the hero), and a rebuilt row destroys the tile that had
    // focus. Focus then stops at this screen's root, which handles Y, X, B
    // and LB/RB itself, so those kept working while the stick and A, which
    // the rows and tiles handle, landed nowhere (touch needs no focus, so it
    // still worked).
    // Two guards: a check once the screen transition has finished (a focus
    // call made during it can land on an item that is about to change), and
    // the key handler below, which re-seats focus if a stick / A press ever
    // arrives here unhandled.
    function headerFocused() {
        return homebutton.activeFocus || discoverbutton.activeFocus || achievementsbutton.activeFocus
            || searchbutton.activeFocus || settingsbutton.activeFocus;
    }
    // True when this screen has focus but neither the nav bar nor the
    // current row does: the keys that move and select have nowhere to go.
    function focusLost() {
        // A collection's More page is up (build 384): focus belongs on it.
        // (Build 385: so does a Set to Home row's media carousel.)
        if (carouselOpen) return root.activeFocus && !(carouselLoader.item && carouselLoader.item.activeFocus);
        if (moreOpen) return root.activeFocus && !(moreLoader.item && moreLoader.item.activeFocus);
        return root.activeFocus && !headerFocused() && !newsReaderOpen
            && !(mainList.activeFocus && mainList.currentItem && mainList.currentItem.activeFocus);
    }
    function reseatFocus() {
        if (carouselOpen) { if (carouselLoader.item) carouselLoader.item.forceActiveFocus(); return; }
        if (moreOpen) { if (moreLoader.item) moreLoader.item.restoreFocus(); console.log("[home] focus re-seated on the More page"); return; }
        // Index 0 is the spacer above the top row: nothing to focus there.
        if (mainList.currentIndex <= 0 || !mainList.currentItem)
            mainList.currentIndex = mainList.savedRow > 0 ? mainList.savedRow : 1;
        mainList.navJump = false;
        mainList.forceActiveFocus();                              // the grid itself, not just the screen
        if (mainList.currentItem) mainList.currentItem.forceActiveFocus();
        console.log("[home] focus re-seated on row " + mainList.currentIndex);
    }
    Timer {
    id: focusCheck
        // After the screen fade (transitionTime) and the Qt.callLater row
        // refreshes that run when focus returns.
        interval: transitionTime + 150
        onTriggered: if (root.focusLost()) root.reseatFocus()
    }
    onVisibleChanged: if (visible) focusCheck.restart()

    // ── The promo tiles' contents (Global/PromoTile.qml is the plate) ────────────────
    // Browse your games: as the console, four of your games side by side,
    // portrait slices (box art, else the hero art), the controller on top.
    // The four you played last; short of four, your Go-to games, then
    // random ones.
    property var browseGames: []
    // Settings › Home › "Browse your games: background": one game's art
    // filling the tile (default; the build 177 look) or the collage.
    readonly property bool browseCollage: { var e = settingsEpoch; return settingsStore.get("Browse your games: background", "Game art") === "Collage"; }
    onBrowseCollageChanged: pickBrowseArt()
    property string browseArt: ""
    function pickBrowseArt() {
        if (!browseCollage) {
            var n0 = api.allGames.count, a0 = "";
            for (var t0 = 0; t0 < 30 && n0 > 0 && a0 === ""; t0++) {
                var g0 = api.allGames.get(Math.floor(Math.random() * n0));
                if (g0 && !isAppEntry(g0)) a0 = heroArtSource(g0);
            }
            browseArt = a0;
            return;
        }
        var out = [], seen = {}, i, g;
        function add(x) {
            if (!x || out.length >= 4 || isAppEntry(x) || seen[x.title]) return;
            if (!(x.assets.boxFront || heroArtSource(x))) return;
            seen[x.title] = true; out.push(x);
        }
        for (i = 0; i < listLastPlayed.max && out.length < 4; i++) add(listLastPlayed.currentGame(i));
        if (out.length < 4) {
            var ids = loadIdList("GoTo", goToCap), rows = idRows();
            for (i = 0; i < ids.length && out.length < 4; i++) if (rows[ids[i]] !== undefined) add(api.allGames.get(rows[ids[i]]));
        }
        var n = api.allGames.count;
        for (var t = 0; t < 40 && n > 0 && out.length < 4; t++) add(api.allGames.get(Math.floor(Math.random() * n)));
        browseGames = out;
        console.log("[promo] browse collage: " + out.map(function(x) { return x.title; }).join(", "));
    }
    Component {
    id: browsePromo
        PromoTile {
        id: bt
            selected: parent ? parent.selected : false
            label: root.browseTileName
            glyph: root.controllerIcon
            // My games & apps on its Games page (the Go-to list).
            function activate() { allGamesScreen(); }
            art: root.browseCollage ? "" : root.browseArt; artOpacity: 0.7
            Item {
                visible: root.browseCollage
                anchors.fill: parent
                layer.enabled: true
                layer.effect: OpacityMask { maskSource: Rectangle { width: bt.width; height: bt.height; radius: vpx(6) } }
                Row {
                    anchors.fill: parent
                    Repeater {
                        model: root.browseGames
                        delegate: Image {
                            width: bt.width / Math.max(1, root.browseGames.length); height: bt.height
                            source: modelData.assets.boxFront || heroArtSource(modelData)
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(decodePxFor(width * 1.6), decodePxFor(height * 1.6))
                            asynchronous: true; smooth: true
                        }
                    }
                }
            }
        }
    }
    // RetroAchievements: your profile and the game you played last on RA;
    // signed out, the way in.
    Component {
    id: raPromo
        PromoTile {
        id: raPlate
            selected: parent ? parent.selected : false
            readonly property bool signedIn: cheevosData.raUserName !== ""
            readonly property var recent: (signedIn && cheevosData.raRecentGames.count > 0) ? cheevosData.raRecentGames.get(0) : null
            label: "RetroAchievements"
            icon: "../assets/images/fluent/trophy.svg"
            // A opens that game's Progress page; with no RA game yet, the RA
            // pages; signed out, the sign-in settings.
            function activate() {
                if (signedIn && recent) raGameProgressScreen(recent.GameID);
                else if (signedIn) achievementsScreen();
                else { settingsStartPage = "Retro Achievements"; settingsScreen(); }
            }
            Component.onCompleted: { if (signedIn && cheevosData.raRecentGames.count === 0) cheevosData.loadRecentGames(); if (recent) matchLater.restart(); }
            // The art: your last RA game's screenshot (else fanart, box art)
            // from the library, matched a moment after the list arrives so
            // the match (one pass over the library, kept afterwards) never
            // lands on Home's first frames; its RA icon until then; your
            // last played game, dimmed, when there is no RA game to show.
            property var local: null
            function shotOf(g) {
                if (!g) return "";
                var shot = (g.assets.screenshots && g.assets.screenshots.length) ? g.assets.screenshots[0] : "";
                return shot || g.assets.background || g.assets.boxFront || "";
            }
            Timer { id: matchLater; interval: 600; onTriggered: raPlate.local = raPlate.recent ? cheevosData.findLocalGame(raPlate.recent.Title, raPlate.recent.ConsoleName, raPlate.recent.GameID) : null }
            onRecentChanged: { local = null; if (recent) matchLater.restart(); }
            readonly property var fallbackGame: listJump.games.count > 0 ? listJump.currentGame(0) : null
            readonly property string localArt: shotOf(local)
            art: localArt !== "" ? localArt
               : (recent && recent.ImageIcon) ? "https://media.retroachievements.org" + recent.ImageIcon
               : shotOf(fallbackGame)
            artOpacity: (localArt !== "" || recent) ? 1 : 0.45
            // A shade behind the lines at the top, so they read over the art.
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: parent.height * 0.6; radius: vpx(6)
                gradient: Gradient { GradientStop { position: 0; color: "#B3000000" } GradientStop { position: 1; color: "#00000000" } }
            }
            Column {
                anchors { left: parent.left; leftMargin: vpx(12); top: parent.top; topMargin: vpx(10); right: parent.right; rightMargin: vpx(12) }
                spacing: vpx(3)
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: signedIn ? cheevosData.raUserName : ""
                    color: "white"; font.family: subtitleFont.name; font.pixelSize: fpx(15); font.bold: true
                    visible: text !== ""
                }
                Text {
                    width: parent.width; elide: Text.ElideRight   // the rank, last, is what gets cut
                    text: signedIn ? cheevosData.pointsText : "Sign in to see your progress here"
                    color: "white"; opacity: 0.85; font.family: subtitleFont.name; font.pixelSize: fpx(13)
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: recent ? (recent.Title + (recent.NumPossibleAchievements > 0 ? "  " + recent.NumAchieved + "/" + recent.NumPossibleAchievements : "")) : ""
                    color: "white"; opacity: 0.85; font.family: subtitleFont.name; font.pixelSize: fpx(13)
                    visible: text !== ""
                }
            }
        }
    }
    // Retro Game Pass: a slow fanart slideshow of your own games, with the
    // game's logo and the console's GAME PASS badge (the old Featured box's
    // art mode). A opens that game. Settings › Home: which games (all,
    // favorites, never played, recently played) and how often it changes.
    property var slideGame: null
    property var slidePrev: null
    // The games it picks from, for a filter other than All games: built
    // once per filter (a scan of the library), not on every change.
    property var slidePool: []
    property string slidePoolFor: ""
    function buildSlidePool() {
        var out = [], n = api.allGames.count, f = retroFrom;
        for (var i = 0; i < n; i++) {
            var g = api.allGames.get(i);
            if (!g || isAppEntry(g)) continue;
            if (f === "Favorites" && !g.favorite) continue;
            if (f === "Never played" && g.playCount > 0) continue;
            if (f === "Recently played" && !(g.lastPlayed && g.lastPlayed.getTime && !isNaN(g.lastPlayed.getTime()) && g.lastPlayed.getTime() > 0)) continue;
            out.push(g);
        }
        if (f === "Recently played") { out.sort(function(a, b) { return b.lastPlayed.getTime() - a.lastPlayed.getTime(); }); out = out.slice(0, 30); }
        slidePool = out; slidePoolFor = f;
        console.log("[retro] " + f + ": " + out.length + " games");
    }
    function pickSlideGame() {
        var pick = null, t, g;
        if (retroFrom !== "All games") {
            if (slidePoolFor !== retroFrom) buildSlidePool();
            var pn = slidePool.length;
            for (t = 0; t < 24 && pn > 0 && !pick; t++) {
                g = slidePool[Math.floor(Math.random() * pn)];
                if (g && (g !== slideGame || pn === 1) && fanartFor(g) !== "") pick = g;
            }
        }
        // All games, or a filter that found nothing with art: any game.
        var n = api.allGames.count;
        for (t = 0; t < 16 && n > 0 && !pick; t++) {
            g = api.allGames.get(Math.floor(Math.random() * n));
            if (g && g !== slideGame && fanartFor(g) !== "" && !isAppEntry(g)) pick = g;
        }
        if (pick && pick !== slideGame) { slidePrev = slideGame; slideGame = pick; slideFlip = !slideFlip; }
    }
    readonly property string slideFrom: retroFrom
    onSlideFromChanged: { slidePoolFor = ""; if (homeTile3 !== "Game Pass") pickSlideGame(); }
    property bool slideFlip: false
    // ── Promo tile turns ─────────────────────────────────────────────────
    // The tiles that change on their own (Retro Game Pass every 10–30 s,
    // Game Pass every 60 s, Xbox news every 20 s) take turns from one
    // scheduler: each has its next due time, and a fade starts only when
    // the last one is at least promoGap ago, the most overdue first. Their
    // first turns are offset, so they don't start in step either. Two tiles
    // never cross-fade at once (the feeds' fade is 1.8 s, the slideshow's
    // 0.9 s).
    property var promoDue: ({})
    property real promoLastFade: 0
    readonly property int promoGap: 4000
    function promoTurns() {
        var a = [];
        if (promoTilesOn[2] && homeTile3 !== "Game Pass")
            a.push({ n: "retro", p: retroEveryMs, off: 0, go: function() { root.pickSlideGame(); } });
        if (promoTilesOn[2] && homeTile3 === "Game Pass" && passFeed.items.length > 1)
            a.push({ n: "gamepass", p: passFeed.rotateMs, off: 13000, go: function() { passFeed.next(); } });
        if (promoTilesOn[3] && newsFeed.mode !== "" && newsFeed.items.length > 1)
            a.push({ n: "news", p: newsFeed.rotateMs, off: 7000, go: function() { newsFeed.next(); } });
        return a;
    }
    function promoTick() {
        // Too hot (Pegasus X thermalStatus >= 3): no cross-fades at all.
        if (deviceHot) return;
        var now = Date.now(), turns = promoTurns(), due = {}, best = null, i;
        for (i = 0; i < turns.length; i++) {
            var t = turns[i];
            due[t.n] = promoDue[t.n] !== undefined ? promoDue[t.n] : now + t.p + t.off;
            if (due[t.n] <= now && (!best || due[t.n] < due[best.n])) best = t;
        }
        if (best && now - promoLastFade >= promoGap) {
            best.go();
            promoLastFade = now;
            due[best.n] = now + best.p;
            console.log("[promo] fade " + best.n + " t=" + now + (now - promoDue[best.n] > 600 ? " (waited " + (now - promoDue[best.n]) + " ms for its turn)" : ""));
        }
        promoDue = due;
    }
    // (Build 372) Turns and feed reads only while Home is really showing:
    // on screen, Pegasus in front, the Guide closed (theme.qml appActive).
    // Paused, every tile keeps its picture; on return each turn's due time
    // moves on by the time it was paused, so nothing fades at once.
    readonly property bool promoLive: root.visible && appActive
    property real promoPausedAt: 0
    onPromoLiveChanged: {
        var now = Date.now();
        if (!promoLive) { promoPausedAt = now; return; }
        if (promoPausedAt <= 0) return;
        var d = now - promoPausedAt, due = {}, k;
        for (k in promoDue) due[k] = promoDue[k] + d;
        promoDue = due;
        if (promoLastFade > 0) promoLastFade += d;
        promoPausedAt = 0;
    }
    Timer { interval: 500; repeat: true; running: root.promoLive; onTriggered: root.promoTick() }
    Component {
    id: retroPromo
        PromoTile {
        id: sb
            selected: parent ? parent.selected : false
            label: root.slideGame ? root.slideGame.title : ""
            function activate() { if (root.slideGame) gameDetails(root.slideGame); }
            Component.onCompleted: if (!root.slideGame) root.pickSlideGame()
            // Two layers, cross-faded: the one that's showing alternates.
            art:  root.slideFlip ? (root.slidePrev ? fanartFor(root.slidePrev) : "") : (root.slideGame ? fanartFor(root.slideGame) : "")
            art2: root.slideFlip ? (root.slideGame ? fanartFor(root.slideGame) : "") : (root.slidePrev ? fanartFor(root.slidePrev) : "")
            art2On: root.slideFlip
            Image {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: vpx(34) }
                width: parent.width * 0.5; height: parent.height * 0.3
                source: root.slideGame && root.slideGame.assets.logo ? root.slideGame.assets.logo : ""
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(decodePxFor(width), decodePxFor(height))
                asynchronous: true; smooth: true
                visible: source != ""
            }
            // The console's "GAME PASS" mark, top-left.
            PromoPill { text: "GAME PASS" }
        }
    }
    // ── The live tiles: Game Pass on the third (Settings › Home › Third
    // tile shows), Xbox news on the fourth. Global/XboxFeed.qml fetches and
    // keeps each; the tile cross-fades between its items like the
    // slideshow. A on news opens the reader; on Game Pass, the game in the
    // cloud (Settings › Home › Play cloud games with).
    XboxFeed {
    id: newsFeed
        rotateMs: 20000; hostRotates: true       // a story holds 20 s
        mode: homeTile4 === "Play something new" ? "" : "news"
        live: root.promoLive && promoTilesOn[3] && mode !== ""
    }
    XboxFeed {
    id: passFeed
        rotateMs: 60000; hostRotates: true       // a game holds a full minute
        mode: homeTile3 === "Game Pass" ? "gamepass" : ""
        live: root.promoLive && promoTilesOn[2] && mode !== ""
    }
    Component {
    id: feedPromo
        PromoTile {
        id: fb
            fadeMs: 1800                       // a slower, softer change of story than the slideshow
            fadeLabel: true                    // the headline fades out, then the next one in
            selected: parent ? parent.selected : false
            readonly property var fd: parent ? parent.feed : null
            readonly property bool pass: !!fd && fd.mode === "gamepass"
            readonly property var cur: fd ? fd.current : null
            readonly property var prev: fd ? fd.previous : null
            // News always shows its headline (build 180); its XBOX WIRE pill
            // only by choice.
            readonly property bool headline: true
            labelLines: cur && !pass ? 2 : 1
            // Game Pass reads as the console's "Play Hi-fi RUSH".
            label: cur ? (pass ? "Play " + cur.title : (headline ? cur.title : "")) : (pass ? "New on Game Pass" : "Xbox news")
            function activate() {
                if (!fd) return;
                if (!fb.pass && fd.current) { playAccept(); openNewsReader(fd.current); return; }
                if (fd.open()) { playAccept(); return; }
                playAccept(); fd.refresh(true); showToast("Refreshing…");
            }
            // Two layers, cross-faded, as the slideshow does.
            art:  fd && fd.flip ? (prev ? prev.image : "") : (cur ? cur.image : "")
            art2: fd && fd.flip ? (cur ? cur.image : "") : (prev ? prev.image : "")
            art2On: !!fd && fd.flip
            // Nothing fetched yet and none kept: the sphere and a line.
            Column {
                visible: !fb.cur
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.18 }
                spacing: vpx(8)
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: "../assets/images/Xbox-logo2.png"
                    sourceClipRect: Qt.rect(0, 0, 165, 165)
                    height: fb.height * 0.26; width: height
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true; smooth: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: (fb.fd && fb.fd.failed && !fb.fd.busy) ? (fb.pass ? "Can't reach Game Pass right now" : "Can't reach Xbox news right now") : "Loading…"
                    color: "white"; opacity: 0.8; font.family: subtitleFont.name; font.pixelSize: fpx(13)
                }
                // Why, small: a device test reads the cause off the tile.
                Text {
                    visible: !!fb.fd && fb.fd.failed && !fb.fd.busy && fb.fd.why !== ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: fb.fd ? "(" + fb.fd.why + ") · A to retry" : ""
                    color: "white"; opacity: 0.6; font.family: subtitleFont.name; font.pixelSize: fpx(11)
                }
            }
            // Game Pass: the console's GAME PASS mark. News: picture and
            // headline; its source pill (XBOX WIRE) only with Settings › Home ›
            // "News tile: show Xbox Wire label".
            PromoPill {
                visible: fb.pass || (newsWireLabel && !!fb.cur)
                text: fb.pass ? "GAME PASS" : (fb.fd ? fb.fd.newsSource.toUpperCase() : "")
            }
        }
    }

    // ── Random genre (Settings › Home › Second tile shows) ───────────────
    // One genre of the library, main or sub (Pegasus' genre field split
    // into its pieces: "Action, Platformer" is Action and Platformer; only
    // genres with at least 4 games), picked when Home first shows, on
    // Refresh, from More options, and again when the day changes. Drawn as
    // the console draws "Racing and flying games": a still plate in the
    // genre's color with its icon in the middle, faint icons scattered, the
    // name bottom-left. A opens the genre's page (its top 25 by rating).
    property string genreName: ""
    property int genreCount: 0
    property string genreDay: ""
    readonly property string genreLabel: genreTileLabel(genreName)
    function genreIsWanted() { return homeTile2 === "Random genre" && promoTilesOn[1]; }
    property var genreCounts: null
    function countGenres() {
        var t0 = Date.now(), n = api.allGames.count, count = {}, byLow = {};
        for (var i = 0; i < n; i++) {
            var g = api.allGames.get(i);
            if (!g || !g.genre || isAppEntry(g)) continue;
            var t = genreTokens(g.genre);
            for (var j = 0; j < t.length; j++) {
                // One spelling per genre, whatever its case.
                var low = t[j].toLowerCase();
                if (byLow[low] === undefined) byLow[low] = t[j];
                count[byLow[low]] = (count[byLow[low]] || 0) + 1;
            }
        }
        genreCounts = count;
        console.log("[genre] " + Object.keys(count).length + " genres counted in " + (Date.now() - t0) + " ms");
    }
    function pickGenre(fresh) {
        if (!genreCounts || !fresh) countGenres();
        if (fresh || genreName === "") {
            var c = genreCounts;
            var names = Object.keys(c).filter(function(k) { return c[k] >= 4 && k !== genreName; });
            if (names.length === 0) names = Object.keys(c).filter(function(k) { return c[k] >= 4; });
            genreName = names.length ? names[Math.floor(Math.random() * names.length)] : "";
        }
        genreCount = genreName !== "" ? (genreCounts[genreName] || 0) : 0;
        genreDay = Qt.formatDate(new Date(), "yyyy-MM-dd");
        console.log("[genre] " + (genreName || "none") + " (" + genreCount + " games), icon " + genreStyle(genreName).icon.split("/").pop());
    }
    Timer {
        interval: 60000; repeat: true; running: genreIsWanted()
        onTriggered: if (root.genreDay !== "" && root.genreDay !== Qt.formatDate(new Date(), "yyyy-MM-dd")) root.pickGenre(true)
    }
    // The plate: two layers so a new genre cross-fades in (quickly); still
    // otherwise.
    Component {
    id: genrePlate
        Item {
        id: gp
            property string genre: ""
            readonly property var st: genreStyle(genre)
            layer.enabled: true
            layer.effect: OpacityMask { maskSource: Rectangle { width: gp.width; height: gp.height; radius: vpx(6) } }
            LinearGradient {
                anchors.fill: parent
                start: Qt.point(0, 0); end: Qt.point(parent.width, parent.height)
                gradient: Gradient {
                    GradientStop { position: 0.0; color: gp.st.c1 }
                    GradientStop { position: 1.0; color: gp.st.c2 }
                }
            }
            // The console's soft diagonal light.
            Rectangle {
                width: parent.width * 0.5; height: parent.height * 2.2
                x: parent.width * 0.18; y: -parent.height * 0.6
                rotation: 35
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#00FFFFFF" }
                    GradientStop { position: 0.5; color: "#1AFFFFFF" }
                    GradientStop { position: 1.0; color: "#00FFFFFF" }
                }
            }
            // Faint icons scattered, as the console scatters store bags.
            Repeater {
                model: [ [0.13, 0.20], [0.80, 0.22], [0.06, 0.62], [0.91, 0.60], [0.33, 0.10] ]
                delegate: Image {
                    source: gp.st.icon
                    width: gp.height * 0.11; height: width
                    x: gp.width * modelData[0] - width / 2; y: gp.height * modelData[1] - height / 2
                    sourceSize: Qt.size(hrpx(32), hrpx(32))
                    opacity: 0.16; smooth: true
                }
            }
            Image {
                source: gp.st.icon
                height: Math.round(gp.height * 0.24); width: height
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -gp.height * 0.08
                sourceSize: Qt.size(hrpx(96), hrpx(96))
                smooth: true
            }
        }
    }
    Component {
    id: genrePromo
        PromoTile {
        id: gt
            selected: parent ? parent.selected : false
            label: root.genreName !== "" ? root.genreLabel : "No genres yet"
            // Build 388: the genre's games on the More page (as a collection
            // row's More tile), headed with this tile's label; B comes back here.
            function activate() { if (root.genreName !== "") root.openGenreMore(root.genreName, root.genreLabel); }
            // Which layer shows the current genre; the other fades out.
            property bool flipG: false
            property string gA: ""
            property string gB: ""
            readonly property string want: root.genreName
            onWantChanged: show()
            function show() {
                if ((flipG ? gB : gA) === want) return;
                if (flipG) gA = want; else gB = want;
                flipG = !flipG;
                if (gA !== "" && gB !== "") { root.promoLastFade = Date.now(); console.log("[promo] fade genre t=" + root.promoLastFade); }
            }
            Component.onCompleted: {
                gA = want;
                if (root.genreName === "") Qt.callLater(function() { root.pickGenre(true); });
            }
            Loader {
                anchors.fill: parent; z: -1
                sourceComponent: genrePlate
                onLoaded: item.genre = Qt.binding(function() { return gt.gA; })
                opacity: gt.flipG ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 450 } }
            }
            Loader {
                anchors.fill: parent; z: -1
                sourceComponent: genrePlate
                onLoaded: item.genre = Qt.binding(function() { return gt.gB; })
                opacity: gt.flipG ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 450 } }
            }
        }
    }

    // Play something new: a game you've never played, picked each time Home
    // is built (and on Refresh). A opens its details.
    property var newGame: null
    function pickNewGame() {
        var n = api.allGames.count, pick = null;
        for (var t = 0; t < 30 && n > 0 && !pick; t++) {
            var g = api.allGames.get(Math.floor(Math.random() * n));
            if (g && !(g.playCount > 0) && heroArtSource(g) !== "" && !isAppEntry(g)) pick = g;
        }
        newGame = pick;
    }
    Component {
    id: newPromo
        PromoTile {
            selected: parent ? parent.selected : false
            label: "Play something new"
            icon: "../assets/images/fluent/diamond.svg"
            function activate() { if (root.newGame) gameDetails(root.newGame); }
            Component.onCompleted: if (!root.newGame) root.pickNewGame()
            art: root.newGame ? heroArtSource(root.newGame) : ""
            artOpacity: 0.9
            Image {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: vpx(34) }
                width: parent.width * 0.5; height: parent.height * 0.3
                source: root.newGame && root.newGame.assets.logo && settings.HeroBoxArt !== "Boxfront" ? root.newGame.assets.logo : ""
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(decodePxFor(width), decodePxFor(height))
                asynchronous: true; smooth: true
                visible: source != ""
            }
        }
    }

    // ── More options (Start) ─────────────────────────────────────────────
    // Xbox's pop-up for the tile you're on: Game card, Add to a group, Add
    // to Home (a pin on the top row), Remove from this list (off Jump back
    // in), then Customise Home. On a group's row, that group can be taken
    // off Home. Global/OptionsSheet.qml draws it.
    readonly property string fluentDir: "../assets/images/fluent/"
    // The first promo tile's name, in one place (the console's).
    readonly property string browseTileName: "Browse your games"
    // The console's controller outline (the drawer's Games icon): the first
    // promo tile's glyph and every controller icon in More options.
    readonly property string controllerIcon: "../assets/images/icon_games.svg"
    property var sheetGame: null
    property var sheetTile: null
    property string sheetGroupKey: ""
    property string sheetPage: ""
    function sheetContext() {
        var i = mainList.currentIndex, it = mainList.currentItem;
        if (!mainList.activeFocus || !it) return { game: null, tile: null, groupKey: "" };
        if (i === topRow.myIndex) { var t = topRow.currentTile(); return { game: (t && !t.sys) ? t.game : null, tile: t, groupKey: "" }; }
        if (i === promoRow.myIndex && promoRow.shown[promoRow.cur] === 1 && homeTile2 === "Random genre") return { game: null, tile: { genre: true }, groupKey: "" };
        if (i === promoRow.myIndex && promoRow.shown[promoRow.cur] === 3 && newsFeed.mode !== "") return { game: null, tile: { feed: newsFeed }, groupKey: "" };
        if (i === promoRow.myIndex && promoRow.shown[promoRow.cur] === 2 && passFeed.mode !== "") return { game: null, tile: { feed: passFeed }, groupKey: "" };
        if (it.groupRow === true) return { game: it.onTiles ? it.gameAt(it.cur) : null, tile: null, groupKey: it.key };
        if (it.gameRow === true) return { game: it.game, tile: null, groupKey: "" };
        if (it.collectionList && it.search && it.onMore === true) return { game: null, tile: null, groupKey: "" };   // (the More tile: no sheet, build 383)
        if (it.collectionList && it.search) return { game: it.search.currentGame(it.currentIndex), tile: null, groupKey: it.key || "" };
        return { game: null, tile: null, groupKey: "" };
    }
    // (Build 457: every spot on Home has a sheet now, so sheetHere and
    // hasHomeSheet are gone; a spot with no options of its own gets Refresh
    // Home and Customise Home.)
    // (Build 457) Opened from the nav bar: back there when it closes.
    property var sheetReturn: null
    function openHomeSheet() {
        var c = sheetContext();
        sheetGame = c.game; sheetTile = c.tile; sheetGroupKey = c.groupKey; sheetPage = "";
        sheetReturn = mainList.activeFocus ? null
                    : [homebutton, discoverbutton, achievementsbutton, searchbutton, settingsbutton].filter(function(b) { return b.activeFocus; })[0] || null;
        playAccept();
        homeSheet.show();
    }
    // ── Android's Home button (Pegasus X, theme.qml homeButtonPressed) ─────
    // Something open over Home: the More options sheet or the news reader.
    // Build 385: a collection's More page counts (it sits over Home without
    // a screen change, so the device's Home button took it for Home itself:
    // it toggled the Guide and never closed the page).
    function overlayOpen() { return homeSheet.open || newsReaderOpen || moreOpen || carouselOpen; }
    function closeOverlays() {
        if (carouselOpen) closeMediaCarousel(true);
        if (moreOpen) { moreLoader.active = false; moreFocus = null; }
        if (newsReaderOpen) { newsReaderOpen = false; readerLoader.active = false; currentHelpbarModel = homeBaseHelp(); }
        if (homeSheet.open) { homeSheet.open = false; sheetPage = ""; sheetGame = null; sheetTile = null; }
    }
    // The Guide's Home with something open over Home (build 399): it all
    // closes, without its own back sound (the Guide's Home plays the
    // accept), and focus goes back where B would put it: the More tile,
    // Genre tile or plus tile the More / Add page came from, the carousel's
    // tile, or the current row (news reader, More options). The More page's
    // filter panel and Quick actions close with it (they are part of it).
    function closeForGuideHome() {
        if (carouselOpen) closeMediaCarousel(true);
        if (moreOpen) {
            var f = moreFocus;
            moreLoader.active = false; moreFocus = null;
            if (f) f.forceActiveFocus();
        }
        if (newsReaderOpen) {
            newsReaderOpen = false; readerLoader.active = false; currentHelpbarModel = homeBaseHelp();
            mainList.forceActiveFocus();
            if (mainList.currentItem) mainList.currentItem.forceActiveFocus();
        }
        if (homeSheet.open) closeHomeSheet(true);
        console.log("[home] guide Home: closed what was over Home");
    }
    // Home from the top: Jump back in's first tile, nothing remembered.
    function resetToTop() {
        closeOverlays();
        mainList.navJump = false;
        topRow.cur = 0; topRow.savedCur = 0;
        storedHomePrimaryIndex = topRow.myIndex; storedHomeSecondaryIndex = 0;
        mainList.forceActiveFocus();
        mainList.currentIndex = topRow.myIndex;
        mainList.positionViewAtBeginning();
        if (mainList.currentItem) mainList.currentItem.forceActiveFocus();
        currentHelpbarModel = homeBaseHelp();      // (build 385: Home's own prompts back)
    }
    // quiet: the item that closed it has played its own sound (a pin's
    // toggle, a launch's accept), so the sheet's back stays out.
    function closeHomeSheet(quiet) {
        if (quiet !== true) playBack();
        homeSheet.open = false; sheetPage = ""; sheetGame = null; sheetTile = null;
        var back = sheetReturn; sheetReturn = null;
        if (back) { back.forceActiveFocus(); return; }                 // (build 457) the nav bar button it came from
        mainList.forceActiveFocus(); if (mainList.currentItem) mainList.currentItem.forceActiveFocus();
    }
    readonly property string sheetTitle: sheetPage === "groups" ? "Add to a group"
        : sheetGame ? sheetGame.title : (sheetTile && sheetTile.sys && sheetTile.coll) ? sheetTile.coll.name
        : (sheetTile && sheetTile.genre) ? (genreName !== "" ? genreLabel : "Random genre")
        : (sheetTile && sheetTile.feed) ? (sheetTile.feed.current ? sheetTile.feed.current.title : (sheetTile.feed.mode === "gamepass" ? "New on Game Pass" : "Xbox news")) : "Home"
    readonly property var homeSheetItems: {
        var e = homeEpoch, se = shelfEpoch, sp = sheetPage, g = sheetGame, t = sheetTile, a = [], i;
        if (sp === "groups") {
            if (!g) return a;
            // (Build 373: Favorites is no longer a group; it became a group
            // of yours, listed below with the rest. Go-to games stays: it is
            // My games & apps' Games page.)
            a.push({ group: "list:goto", text: "Go-to games", icon: controllerIcon,  on: groupKeyHas("list:goto", g) });
            var shelfIcons = { playing: "play_circle.svg", next: "bookmark.svg", done: "trophy.svg" }, st = ["playing", "next", "done"];
            for (i = 0; i < st.length; i++) a.push({ group: "shelf:" + st[i], text: shelfNames[st[i]], icon: fluentDir + shelfIcons[st[i]], on: groupKeyHas("shelf:" + st[i], g) });
            var own = ownGroupNamesAll();
            for (i = 0; i < own.length; i++) a.push({ group: "own:" + own[i], text: own[i], icon: fluentDir + "groups.svg", on: groupKeyHas("own:" + own[i], g) });
            return a;
        }
        if (g) {
            var id = shelfId(g), pinned = homePinned(id);
            // Play game (build 388), a game only: no other app. Its icon is the
            // console's controller-with-play (build 402).
            if (!isAppEntry(g) || hasTag(g, "game")) a.push({ act: "play", text: "Play game", icon: "../assets/images/icon_play_game.svg" });
            a.push({ act: "card",   text: "Game card",      icon: controllerIcon });
            a.push({ act: "groups", text: "Add to a group", icon: fluentDir + "add.svg", sub: true });
            a.push({ act: "pin",    text: pinned ? "Unpin from Home" : "Pin to Home", icon: fluentDir + (pinned ? "subtract_circle.svg" : "pin.svg") });
            // Set to Home (build 378): the game's own row, apart from the pins.
            var setOn = homeGameOn(id);
            a.push({ act: "sethome", text: setOn ? "Remove from Home" : "Set to Home", icon: fluentDir + (setOn ? "subtract_circle.svg" : "home_add.svg") });
            if (t && !t.pinned) a.push({ act: "hide", text: "Remove from this list", icon: fluentDir + "dismiss.svg" });
        } else if (t && t.feed) {
            var fdc = t.feed, gp = fdc.mode === "gamepass";
            if (fdc.current && !gp) a.push({ act: "feedread", text: "Read", icon: fluentDir + "news.svg" });
            if (fdc.current) a.push({ act: "feedopen", text: gp ? "Play in the cloud" : "Open in browser", icon: gp ? controllerIcon : fluentDir + "link.svg" });
            if (gp && (xboxAppEntry() || platform.isWindows)) a.push({ act: "xboxapp", text: "Open the Xbox app", icon: fluentDir + "apps.svg" });
            if (gp && betterXcloudEntry()) a.push({ act: "bxapp", text: "Open Better xCloud", icon: fluentDir + "apps.svg" });
            a.push({ act: "feednext", text: "Refresh", icon: fluentDir + "arrow_sync.svg" });
        } else if (t && t.genre) {
            a.push({ act: "genrenew", text: "Pick another genre", icon: fluentDir + "arrow_sync.svg" });
            a.push({ act: "genrerefresh", text: "Refresh", icon: fluentDir + "arrow_clockwise.svg" });
        } else if (t && t.sys) {
            a.push({ act: "open", text: "Open " + t.coll.name, icon: fluentDir + "library.svg" });
            a.push({ act: "pin",  text: "Unpin from Home", icon: fluentDir + "subtract_circle.svg" });
        }
        if (sheetGroupKey !== "") a.push({ act: "unpingroup", text: "Remove “" + homeGroupName(sheetGroupKey) + "” from Home", icon: fluentDir + "subtract_circle.svg", rule: a.length > 0 });
        // (Build 457) Refresh Home, on every sheet, just above Customise Home.
        a.push({ act: "refreshhome", text: "Refresh Home", icon: fluentDir + "arrow_clockwise.svg", rule: a.length > 0 });
        a.push({ act: "custom", text: "Customise Home", icon: fluentDir + "settings.svg" });
        return a;
    }
    function pickHomeItem(it) {
        if (!it) return;
        var g = sheetGame, t = sheetTile;
        if (it.group) {
            if (!g) return;
            var r = toggleGroupKey(it.group, g);
            if (r === "full") { playBack(); showToast(it.group.indexOf("own:") === 0 ? groupFullText : "Go-to games is full (" + goToCap + ")"); }
            else playToggle();
            return;                                            // stays open: tick more
        }
        if (it.act === "groups") { playAccept(); sheetPage = "groups"; homeSheet.pick = 0; return; }
        if (it.act === "card")   { var g0 = g; homeSheet.open = false; sheetPage = ""; gameDetails(g0); return; }      // (it plays the accept)
        if (it.act === "play")   { var gp = g; closeHomeSheet(true); launchGame(gp); return; }                         // (build 388; it plays the accept)
        if (it.act === "open")   { homeSheet.open = false; sheetPage = ""; currentCollectionIndex = t.idx; collectionVisited = true; softwareScreen(); return; }
        if (it.act === "pin") {
            var key = g ? shelfId(g) : (t ? t.key : "");
            var res = toggleHomePin(key);
            if (res === "full") { playBack(); showToast("Home has " + homePinCap + " pins already"); return; }
            playToggle(); showToast(res === "added" ? "Pinned to Home" : "Unpinned from Home");
            closeHomeSheet(true); return;
        }
        if (it.act === "sethome") {
            var sg = g; closeHomeSheet(true);
            var sr = setHomeGameFrom(sg);                    // the eleventh: the make-room dialog
            if (sr !== "full") { playToggle(); showToast(sr === "added" ? "Set to Home" : "Removed from Home"); }
            return;
        }
        if (it.act === "hide") { playToggle(); setHomeHidden(shelfId(g), true); showToast("Removed from Jump back in"); closeHomeSheet(true); return; }
        if (it.act === "unpingroup") { playToggle(); toggleHomeGroup(sheetGroupKey); showToast("Removed from Home"); closeHomeSheet(true); mainList.currentIndex = 1; return; }
        if (it.act === "refreshhome") { closeHomeSheet(true); playAccept(); refreshHomeKeepPlace(); return; }
        if (it.act === "custom") { homeSheet.open = false; sheetPage = ""; settingsStartPage = "Home"; settingsScreen(); return; }
        var tf = t ? t.feed : null;
        // No toast: it rose over the promo row, a bubble the console's
        // tiles never show. The tile's own fade says the genre changed.
        if (it.act === "genrenew")     { closeHomeSheet(); pickGenre(true); return; }
        if (it.act === "genrerefresh") { closeHomeSheet(); pickGenre(false); return; }
        if (it.act === "feedread") { var cur = tf.current; homeSheet.open = false; sheetPage = ""; sheetGame = null; sheetTile = null; playAccept(); openNewsReader(cur); return; }
        if (it.act === "feedopen") { closeHomeSheet(); tf.open(); return; }
        if (it.act === "xboxapp")  {
            var xa = xboxAppEntry(); closeHomeSheet(!!xa);      // (the launch plays the accept)
            if (xa) launchGame(xa); else if (platform.isWindows) { console.log("[cloud] open msxbox://"); Qt.openUrlExternally("msxbox://"); }
            return;
        }
        if (it.act === "bxapp")    { var bx = betterXcloudEntry(); closeHomeSheet(!!bx); if (bx) launchGame(bx); return; }
        if (it.act === "feednext") { closeHomeSheet(); tf.refresh(true); showToast("Refreshing…"); return; }
    }
    // ── A collection's More page (build 382) ─────────────────────────────
    // The More tile at the end of a Home collection row opens it; B comes
    // back onto that More tile (the row keeps it while the page is up).
    property var moreFocus: null
    readonly property bool moreOpen: moreLoader.active
    function openCollectionMore(row) {
        if (!row || !row.search) return;
        playAccept();
        moreFocus = row.collectionList;
        moreLoader.setSource("../Global/CollectionMorePage.qml",
                             { search: row.search, title: row.title, count: row.srcCount });
        moreLoader.active = true;
    }
    // The Genre promo tile (build 388): its genre's games, no apps, in the
    // library's order, on the More page under the tile's label.
    function openGenreMore(name, label) {
        var n = api.allGames.count, rows = [];
        for (var i = 0; i < n; i++) { var g = api.allGames.get(i); if (g && g.genre && gameHasGenre(g, name) && !isAppEntry(g)) rows.push(i); }
        playAccept();
        moreFocus = promoRow;
        moreLoader.setSource("../Global/CollectionMorePage.qml",
                             { search: { currentGame: function(k) { return api.allGames.get(rows[k]); } }, title: label || name, count: rows.length });
        moreLoader.active = true;
        console.log("[home] genre " + name + " on the More page: " + rows.length + " games");
    }
    // A group's plus tile on Home (build 392): "Add to <group>"
    // (Global/GroupAddPage.qml) over Home, in the More page's place (so it
    // is an overlay the same way: Home's key, focus and Back go to it). B
    // or Cancel comes back to the plus tile; Add comes back onto it ("Add
    // more"), or the last tile if the group just filled, and says so.
    function openGroupAdd(row) {
        if (!row || !row.key) return;
        playAccept();
        moreFocus = row;
        moreLoader.setSource("../Global/GroupAddPage.qml", { groupKey: row.key, groupName: homeGroupName(row.key) });
        moreLoader.active = true;
        if (moreLoader.item && moreLoader.item.added) moreLoader.item.added.connect(function(n, title) {
            var nm = homeGroupName(row.key);
            if (n > 1) root.showToast("Multiple items added to " + nm);
            else if (n === 1) root.showToast(title + " added to " + nm);
            Qt.callLater(function() { row.btn = -1; row.cur = Math.max(0, row.items - 1); });
        });
    }
    function closeCollectionMore() {
        moreLoader.active = false;
        if (moreFocus) moreFocus.forceActiveFocus();
        moreFocus = null;
    }
    Loader {
    id: moreLoader
        anchors.fill: parent
        z: 150                                       // over Home's rows, bar and sheets
        active: false
        onLoaded: item.closed.connect(root.closeCollectionMore)
    }

    // ── A Set to Home row's media carousel (build 385) ───────────────────
    // A (or a tap) on the row's big screenshot tile: the game card's media
    // viewer (GameDetails/MediaView.qml) over Home, with the row's slides
    // (Global/HomeGameRow.qml mediaSlides). Left / Right move, B closes
    // back onto the same tile, on Home (not a game card). Built only while
    // open.
    property var carouselFocus: null
    readonly property bool carouselOpen: carouselLoader.active
    function openMediaCarousel(slides, from) {
        if (!slides || slides.length === 0) return;
        playAccept();
        carouselFocus = from;
        hideAppsPrompt = true;                       // (the viewer swallows the Guide key, as on the game card)
        carouselLoader.setSource("../GameDetails/MediaView.qml",
                                 { mediaModel: slides, mediaIndex: 0, videoOwner: "showcasescreen" });
        carouselLoader.active = true;
        if (carouselLoader.item) carouselLoader.item.forceActiveFocus();
    }
    function closeMediaCarousel(quiet) {
        if (!carouselLoader.active) return;
        if (quiet !== true) playBack();
        carouselLoader.active = false;
        hideAppsPrompt = false;
        if (carouselFocus) carouselFocus.forceActiveFocus();
        carouselFocus = null;
        currentHelpbarModel = homeBaseHelp();
    }
    Loader {
    id: carouselLoader
        anchors.fill: parent
        z: 160                                       // over Home's rows, bar and sheets
        active: false
        onLoaded: { item.close.connect(function() { root.closeMediaCarousel(); }); item.forceActiveFocus(); }
    }

    OptionsSheet {
    id: homeSheet
        items: root.homeSheetItems
        title: root.sheetTitle
        subtitle: root.sheetPage !== "" && root.sheetGame ? root.sheetGame.title : ""
        onPicked: root.pickHomeItem(item)
        onBack: { if (root.sheetPage !== "") { playBack(); root.sheetPage = ""; pick = 1; } else root.closeHomeSheet(); }
        onClosed: root.closeHomeSheet()
    }

    // A line of text that rises at the bottom for a moment.
    // ── News reader ──────────────────────────────────────────────────────
    // A on the news tile (or More options › Read) reads the story here; B
    // comes back to the tile. Loaded only while open.
    property bool newsReaderOpen: false
    function openNewsReader(it) {
        if (!it) return;
        newsReaderOpen = true;
        readerLoader.active = true;
        readerLoader.item.show(it);
        readerLoader.item.forceActiveFocus();
        currentHelpbarModel = readerHelpModel;
        console.log("[reader] open");
    }
    function closeNewsReader() {
        playBack();
        newsReaderOpen = false;
        readerLoader.active = false;
        currentHelpbarModel = homeBaseHelp();
        mainList.forceActiveFocus();
        if (mainList.currentItem) mainList.currentItem.forceActiveFocus();
        console.log("[reader] closed");
    }
    ListModel {
    id: readerHelpModel
        ListElement { name: "Open in browser"; button: "details"; icon: "" }
        // The bar lays prompts out right to left: Next is listed first so
        // that LB Previous sits left of RB Next, as the bumpers do.
        ListElement { name: "Next"; button: "nextPage"; icon: "" }
        ListElement { name: "Previous"; button: "prevPage"; icon: "" }
    }
    Loader {
    id: readerLoader
        active: false
        z: 100
        anchors.fill: parent
        sourceComponent: NewsReader {
            feed: newsFeed
            onClosed: root.closeNewsReader()
        }
    }

    property string toastText: ""
    function showToast(t) { toastText = t; toastTimer.restart(); }
    // playCloud (theme.qml) says where the game went.
    Connections { target: cloudSignals; onCloudToast: { console.log("[cloud] note: " + text); root.showToast(text); } }
    Timer { id: toastTimer; interval: 2200; onTriggered: root.toastText = "" }
    Rectangle {
        visible: root.toastText !== ""
        z: 101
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

    onActiveFocusChanged: {
        if (activeFocus) {
            // Back from a game's details (or anything over Home) with a More
            // page up: straight back onto it, on the same card (build 384).
            if (carouselOpen && carouselLoader.item && !carouselLoader.item.activeFocus) carouselLoader.item.forceActiveFocus();
            else if (moreOpen && moreLoader.item && !moreLoader.item.activeFocus) moreLoader.item.restoreFocus();
            focusCheck.restart();
            // (the carousel keeps its own Back prompt)
            if (!carouselOpen) currentHelpbarModel = homeBaseHelp();
            listRecommended.maybeRefresh();   // re-pick Recommended only if the showcased count changed
            // Re-read live settings on every return to this screen. Coming back
            // from Settings always lands here, so the featured box picks up a
            // changed "Featured Box Content" without depending on the settings
            // screen having bumped the counter itself.
            settingsEpoch++;
            // ...and re-read the top row once that settles: a hide option
            // changed in Settings must not leave a tile on an app it now hides.
            Qt.callLater(topRow.rebuildTiles);
        }
    }

}
