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
import QtGraphicalEffects 1.15
import SortFilterProxyModel 0.2
import QtQml.Models 2.15
import QtMultimedia 5.15
import "../Global"
import "../Lists"
import "../utils.js" as Utils
import "../Global/sysbadges.js" as SysBadges
import "../RetroAchievements" as RAx

FocusScope {
id: root

    property var game: api.allGames.get(0)
    property string collectionName: game ? game.collections.get(0).name : ""
    property string collectionShortName: game ? game.collections.get(0).shortName : ""
    property bool iamsteam: game ? (collectionShortName == "steam") : false
    property bool blurBG: settings.GameBlurBackground === "Yes"

    // ── The game card (build 277) ───────────────────────────────────────
    // Header (logo or title, rating), ONE middle row, the button bar. The
    // row has two views that swap in place: the normal view (box art, Your
    // game stats) and the details view (box art, trailer, description,
    // screenshots). GAME DETAILS on the bar switches between the two (build
    // 283: the old details page and its MORE DETAILS are gone). Every visit
    // starts in the normal view.
    property bool detailsView: false
    // The card's data follows the game only while this page is on screen:
    // the page stays loaded with `game` following the Home cursor, and the
    // card's pictures must not load on every Home move.
    readonly property var cardGame: extrasWanted ? game : null
    // ── The card's measurements (build 279) ─────────────────────────────
    // Written in pixels of a 1080p screen, the size E's Xbox references were
    // measured at (Halloween: The Game, South of Midnight, State of Decay 3,
    // the Kakarot footage). c1080() turns them into the theme's units (vpx()
    // is Pegasus' 720p scale), so they keep their proportions on any screen.
    // Approximate; CHANGELOG 279 says where each one comes from.
    function c1080(n) { return vpx(n / 1.5); }
    function f1080(n) { return fpx(n / 1.5); }
    readonly property real cardMargin:   c1080(80)    // left edge of title, box art and bar
    readonly property real titleY:       c1080(92)    // the title's line box; its capitals start at about 112
    readonly property real esrbX:        c1080(820)   // the ESRB box's left edge
    readonly property real esrbY:        c1080(177)   // the ESRB box's top
    readonly property real esrbRight:    c1080(1313)  // where the ESRB text ends
    readonly property real esrbH:        c1080(78)    // the ESRB box: 177 to 255
    readonly property real barBottom:    c1080(112)   // the button bar's bottom edge (968), up from the screen's
    readonly property real barH:         c1080(98)    // a button's height: 870 to 968
    readonly property real playW:        c1080(354)   // PLAY: 80 to 434
    readonly property real detailsBtnW:  c1080(259)   // GAME DETAILS: 906 to 1165
    readonly property real barGap:       c1080(16)    // between buttons
    readonly property real iconPad:      c1080(66)    // an icon button's icon: about 32 px on a 98 px button
    readonly property real rowToBar:     c1080(32)    // the middle row's bottom (838) to the bar's top (870)
    readonly property real cardRowH:     c1080(533)   // the middle row: 305 to 838, the box art's height
    readonly property real statsW:       c1080(426)   // Your game stats: 452 to 878
    readonly property real devW:         c1080(501)   // the add-ons spot (More from ...): 895 to 1396
    readonly property real artsW:        c1080(461)   // the captures spot (Box art): 1413 to 1874
    readonly property real descW:        c1080(501)   // the details view's Description panel (not measured: the add-ons width)
    readonly property real cardGap:      c1080(17)    // between the row's items, and inside the screenshot grid
    readonly property real panelPad:     c1080(15)    // a panel's text from its left edge (466 - 452)
    readonly property real panelTop:     c1080(22)    // a panel's heading from its top
    readonly property real panelRadius:  c1080(8)
    // The card is a panel over the dimmed dashboard (build 290; Kakarot
    // footage 0:36-0:58, both views): 80 px from the top, its bottom at
    // 1000, flush with the left and right edges.
    readonly property real cardInset:    c1080(80)

    function playTimeText(sec) {
        sec = Math.floor(sec || 0);
        if (sec <= 0) return "";
        var h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60);
        if (h > 0) return h + " h " + m + " min";
        return m > 0 ? m + " min" : "Under a minute";
    }
    function lastPlayedText(g) {            // as the old details page (Global/GameInfo.qml) wrote it
        if (!g || !g.lastPlayed || isNaN(g.lastPlayed.getTime())) return "Never";
        var d = g.lastPlayed;
        return ("0" + (d.getMonth() + 1)).slice(-2) + "/" + ("0" + d.getDate()).slice(-2) + "/" + d.getFullYear();
    }
    // ── ESRB (build 279) ─────────────────────────────────────────────────
    // Pegasus has no age-rating field, so it is read from the game's
    // metadata extras, which stock Pegasus and Pegasus X both hand to themes
    // (game.extra, the x- prefix dropped):
    //   x-esrb: M                                   EC, E, E10+, T, M, AO, K-A or RP
    //                                               (the full names work too:
    //                                                Everyone 10+, Mature 17+, ...)
    //   x-esrb-descriptors: Blood and Gore, Intense Violence, Strong Language
    //   x-esrb-interactive: In-Game Purchases, Users Interact
    // The box art is assets/images/esrb/<code>.png (EC, E, E10, T, M, AO, KA, RP).
    // No x-esrb, or a value not on that list: no ESRB block at all. A missing
    // picture: the block's text alone.
    function esrbCode(v) {
        var k = String(v || "").trim().toUpperCase().replace(/\s+/g, " ");
        var map = { "EC": "EC", "EARLY CHILDHOOD": "EC", "E": "E", "EVERYONE": "E",
                    "E10": "E10", "E10+": "E10", "EVERYONE 10+": "E10", "EVERYONE 10": "E10",
                    "T": "T", "TEEN": "T", "M": "M", "MATURE": "M", "MATURE 17+": "M", "M17+": "M",
                    "AO": "AO", "ADULTS ONLY": "AO", "ADULTS ONLY 18+": "AO", "AO18+": "AO",
                    "RP": "RP", "RATING PENDING": "RP",
                    "KA": "KA", "K-A": "KA", "K A": "KA", "KIDS TO ADULTS": "KA" };   // (build 343)
        return map[k] || "";
    }
    readonly property var esrbNames: ({ EC: "EARLY CHILDHOOD", E: "EVERYONE", E10: "EVERYONE 10+", T: "TEEN",
                                        M: "MATURE 17+", AO: "ADULTS ONLY 18+", RP: "RATING PENDING", KA: "KIDS TO ADULTS" })
    readonly property string esrb: cardGame && cardGame.extra ? esrbCode(cheevosData.extraValue(cardGame.extra, "esrb")) : ""
    readonly property string esrbDescriptors: esrb !== "" ? cheevosData.extraValue(cardGame.extra, "esrb-descriptors").trim() : ""
    readonly property string esrbInteractive: esrb !== "" ? cheevosData.extraValue(cardGame.extra, "esrb-interactive").trim() : ""
    // No valid x-esrb (build 318): unless the setting "Unrated games" is Hide,
    // the ESRB spot shows a "not rated" block. Since build 324 it is E's NR
    // picture (assets/images/esrb/NR.png) with the rated games' three lines:
    // NOT RATED (as a rating's name), "No ESRB rating available" (as the
    // descriptors), the thin rule under it, then "Not available for games
    // prior to 1994" (as the interactive elements). Never RP's picture
    // (Rating Pending is a real rating: a game whose x-esrb is RP keeps it).
    readonly property bool esrbUnrated: !!cardGame && esrb === "" && settings.UnratedGames !== "Hide"
    // The grey line under the title: who made it and its genre (Xbox shows
    // its publisher, year and size there; E asked for developer and genre).
    readonly property string cardSubtitle: {
        if (!cardGame) return "";
        var a = [];
        if (cardGame.developer) a.push(cardGame.developer);
        if (cardGame.genreList.length > 0 && cardGame.genreList[0]) a.push(cardGame.genreList[0]);
        return a.join("  \u2022  ");
    }
    // The review score as stars (build 297), next to the genre, after a dot (build 311). Pegasus'
    // game.rating is 0 to 1 (the metadata's "rating: 82%" arrives as 0.82;
    // the old details page showed it x10, as 8.2), so 0 to 5 stars is x5.
    // No rating (Pegasus reports 0): no stars at all.
    readonly property real cardStars: cardGame && cardGame.rating > 0 ? Math.min(1, cardGame.rating) * 5 : 0
    // The card itself is in front: no details page, manual or viewer over
    // it. The theme's prompt bar is hidden then (theme.qml), as on Xbox.
    readonly property bool cardInFront: !manualScreen.visible && !mediaScreen.visible

    // RetroAchievements progress comes from the RA library list (every game
    // you have progress in). Build 283: it was only there once the
    // achievements hub had loaded it, so on a fresh start the line never
    // showed. A card for a matched game now asks for it (once a session,
    // the same request the hub makes; nothing when you aren't signed in).
    readonly property bool raLibraryWanted: !!cardGame && raGameId > 0 && cheevosData.raUserName !== ""
                                            && !cheevosData.libraryLoaded && !cheevosData.libraryLoading
    onRaLibraryWantedChanged: if (raLibraryWanted) Qt.callLater(function() { if (raLibraryWanted) cheevosData.loadLibrary(); })
    // RetroAchievements progress, only from what is already held: the RA
    // library list, once it has been loaded this session. No request is made.
    readonly property var raProgress: {
        if (!cardGame || raGameId <= 0) return null;
        // The game's own list (raCard, below) when it is in; it also covers
        // a matched game you haven't played (not in the library list).
        if (raCard && raCard.id === raGameId && raCard.of > 0) return { got: raCard.got, of: raCard.of };
        if (!cheevosData.libraryLoaded) return null;
        var lib = cheevosData.raLibrary;
        for (var i = 0; i < lib.count; i++) {
            var row = lib.get(i);
            if (row.GameID === raGameId) return row.MaxPossible > 0 ? { got: row.NumAwarded, of: row.MaxPossible } : null;
        }
        return null;
    }
    // The game's achievements for the card's Achievements panel (build
    // 293): its newest unlocks, from the game's own list
    // (GetGameInfoAndUserProgress, the request the game's page makes). The
    // card never loaded that list, so the panel had nothing to show under
    // the progress line. Asked for once per game per session, only for a
    // matched game while the card is up; it doesn't touch the achievements
    // page's own state.
    property var raCard: null                // { id, got, of, recent: [{ title, badge, when }] }
    // (raCardCache is theme.qml's since build 378: Home's game rows read it.)
    // The badges' edge colours for the tiles (build 301), as the
    // achievement page works them out: once per picture, kept for the session.
    RAx.ArtColors { id: cardArtColors }
    readonly property int raCardWanted: cardGame && raGameId > 0 && cheevosData.raUserName !== "" ? raGameId : 0
    onRaCardWantedChanged: loadRaCard()
    // Steam's newest unlocks for the same tiles (build 330), read once per
    // game and unlock count this session (a new unlock reads them again).
    // The tiles show RetroAchievements' when the game has some there, else
    // Steam's.
    property var steamCard: null             // { key, recent: [{ title, badge, when }] }
    property var steamCardCache: ({})
    readonly property string steamCardWanted: cardGame && steamAppId > 0 && steamProgress && steamProgress.got > 0
                                              ? steamAppId + ":" + steamProgress.got : ""
    onSteamCardWantedChanged: loadSteamCard()
    function loadSteamCard() {
        var key = steamCardWanted;
        if (key === "") { steamCard = null; return; }
        if (steamCardCache[key]) { steamCard = steamCardCache[key]; return; }
        steamCard = null;
        steamData.loadRecent(steamAppId, function(list) {
            var c = { key: key, recent: list };
            var cache = steamCardCache; cache[key] = c; steamCardCache = cache;
            if (steamCardWanted === key) steamCard = c;
        });
    }
    readonly property var cardRecent: raCard && raCard.recent.length > 0 ? raCard.recent
                                    : steamCard && steamCard.key === steamCardWanted ? steamCard.recent : []
    function loadRaCard() {
        var id = raCardWanted;
        if (id <= 0) { raCard = null; return; }
        if (raCardCache[id]) { raCard = raCardCache[id]; return; }
        raCard = null;
        // (Build 380: theme.qml's raCardLoad, shared with Home's game rows.)
        raCardLoad(id, function(c) { if (raCardWanted === id) raCard = c; });
    }
    // Steam on the card (build 324). The card only matched against the Steam
    // game list read on the achievements pages (or once, for Home's Steam
    // profile) and never asked for it itself, so a game played since, or
    // whose count hadn't been read, showed no Steam progress. A card now
    // asks for the list (at most every 15 minutes, as those pages do) and
    // reads its own game's count straight away when it isn't in yet.
    readonly property string steamWantedTitle: cardGame && steamData.configured ? String(cardGame.title) : ""
    onSteamWantedTitleChanged: if (steamWantedTitle !== "") { steamData.loadOverview(); steamCardCheck(); }
    Connections { target: steamData; function onGamesRevChanged() { steamCardCheck(); } }
    property var steamCardAsked: ({})        // appids read for a card this session
    function steamCardCheck() {
        if (steamWantedTitle === "") return;
        var a = steamData.unreadAppIdForTitle(steamWantedTitle);
        if (a > 0 && !steamCardAsked[a]) { steamCardAsked[a] = true; steamData.readCounts(a, true); }
    }
    // Steam progress, from the Steam overview already read (the Steam button's own match).
    readonly property var steamProgress: {
        var r = steamData.gamesRev;
        if (!cardGame || steamAppId <= 0) return null;
        var g = steamData.gameOf(steamAppId);
        return g && g.total > 0 ? { got: g.unlocked, of: g.total } : null;
    }
    // Details view: the trailer (only when the game has a video this build can play).
    readonly property string cardVideo: cardGame && !videoUnsupported && cardGame.assets.videoList.length > 0 ? String(cardGame.assets.videoList[0]) : ""
    // Details view's art grid (build 281): the screenshot, the fanart, the
    // title screen and the banner, whichever the game has, in that order
    // (a picture used twice counts once).
    readonly property var cardArt: {
        var out = [], g = cardGame;
        if (!g) return out;
        [g.assets.screenshot, g.assets.background, g.assets.titlescreen, g.assets.banner].forEach(function(u) {
            u = u ? String(u) : ""; if (u !== "" && out.indexOf(u) < 0) out.push(u);
        });
        return out;
    }
    // Normal view's Box art panel (the captures spot): every box art the game
    // has (3D, the 2D fronts, back, spine, full box), its cartridge or disc,
    // mix images, poster, tile, marquee and its logo.
    readonly property var cardBoxArts: {
        var out = [], g = cardGame;
        if (!g) return out;
        function add(u) { u = u ? String(u) : ""; if (u !== "" && out.indexOf(u) < 0) out.push(u); }
        add(Utils.get3dBoxArt(g));
        if (g.assets.boxFrontList) g.assets.boxFrontList.forEach(add);
        add(g.assets.boxBack); add(g.assets.boxSpine); add(g.assets.boxFull); add(g.assets.cartridge);
        if (g.assets.steamList) g.assets.steamList.forEach(add);
        add(g.assets.poster); add(g.assets.tile); add(g.assets.marquee); add(g.assets.logo);
        return out;
    }
    // The Media panel (build 302; was Box art): all of the game's media, the
    // box art first (cardBoxArts, as before), then its screenshots, fanart,
    // title screen and banner, then its videos (when this build plays
    // them). The panel's four thumbnails are its first four pictures.
    readonly property var cardVideos: cardGame && !videoUnsupported ? cardGame.assets.videoList.map(function(v) { return String(v); }) : []
    readonly property var cardMedia: {
        var out = cardBoxArts.slice(), g = cardGame;
        if (!g) return out;
        function add(u) { u = u ? String(u) : ""; if (u !== "" && out.indexOf(u) < 0) out.push(u); }
        g.assets.screenshotList.forEach(add);
        g.assets.backgroundList.forEach(add);
        add(g.assets.titlescreen); add(g.assets.banner);
        cardVideos.forEach(add);
        return out;
    }
    readonly property var cardMediaPics: cardMedia.filter(function(u) { return cardVideos.indexOf(u) < 0; })
    readonly property string cardDescription: cardGame ? (cardGame.description || cardGame.summary || "") : ""
    // The Description panel's chips: the genres, the publisher, the developer
    // and the players; three show, then a "+n" chip for the rest.
    readonly property var cardChips: {
        var out = [], g = cardGame;
        if (!g) return out;
        function add(t) { t = t ? String(t).trim() : ""; if (t !== "" && out.indexOf(t) < 0) out.push(t); }
        for (var i = 0; i < g.genreList.length; i++) add(g.genreList[i]);
        add(g.publisher); add(g.developer);
        add(playersText(g));
        return out;
    }
    // Which chips show (build 294): only whole chips, in the one row under
    // the text; when not all fit, as many as fit with room left for a "+N"
    // chip that counts every chip left out. A chip is never cut short.
    readonly property real chipPad: vpx(9)          // text to a pill's end
    readonly property real chipGap: vpx(8)
    FontMetrics { id: chipMetrics; font.family: subtitleFont.name; font.pixelSize: fpx(12); font.bold: true }
    function chipW(t) { return Math.ceil(chipMetrics.advanceWidth(t)) + 2 * chipPad; }
    function chipsFor(room) {
        var n = cardChips.length, w = [], i, used = 0;
        if (n === 0 || room <= 0) return [];
        for (i = 0; i < n; i++) w.push(chipW(cardChips[i]));
        var all = 0;
        for (i = 0; i < n; i++) all += w[i] + (i > 0 ? chipGap : 0);
        if (all <= room) return cardChips.slice();
        // k whole chips and "+(n - k)" after them, k as large as fits.
        var k = 0;
        for (i = 0; i < n; i++) {
            var next = used + w[i] + chipGap;               // chip i and the gap before "+"
            if (next + chipW("+" + (n - i - 1)) > room) break;
            used = next; k = i + 1;
        }
        return cardChips.slice(0, k).concat(["+" + (n - k)]);
    }
    function playersText(g) {
        if (!g) return "";
        if (g.players > 1) return "1-" + g.players + " players";
        return "Single player";             // (Pegasus reports 1 when the metadata says nothing)
    }
    // The release date, only as exact as it can be trusted: Pegasus turns a
    // year alone into January 1, so a January 1 date shows its year only.
    function releaseText(g) {
        if (!g || !(g.releaseYear > 0)) return "";
        if (!(g.releaseMonth > 0) || !(g.releaseDay > 0) || (g.releaseMonth === 1 && g.releaseDay === 1)) return String(g.releaseYear);
        return ("0" + g.releaseMonth).slice(-2) + "/" + ("0" + g.releaseDay).slice(-2) + "/" + g.releaseYear;
    }
    // ── Stat pills (build 319) ───────────────────────────────────────────
    // A game matched to neither RetroAchievements nor Steam has no progress
    // to show, so its "Your game stats" panel shows what the library knows,
    // as labelled pills (the Description chips' pill: grey, rounded ends,
    // the label dimmed, the value white and bold). Matched games (RA, or
    // Steam: an app id or Steam progress) keep the panel as it was.
    readonly property bool statsAsPills: !!cardGame && raGameId <= 0 && steamAppId <= 0 && !steamProgress
    FontMetrics { id: pillLabelMetrics; font.family: bodyFont.name; font.pixelSize: fpx(12) }
    // A pill's one-line width: "Label: " + value, the chips' padding.
    function pillW(label, value) {
        return (label !== "" ? Math.ceil(pillLabelMetrics.advanceWidth(label + ": ")) : 0)
             + Math.ceil(chipMetrics.advanceWidth(value)) + 2 * chipPad;
    }
    function firstOf(list, joined) {
        if (list && list.length > 0 && String(list[0]).trim() !== "") return String(list[0]).trim();
        return joined ? String(joined).split(",")[0].trim() : "";
    }
    // The card's pills, in order: Developer, Publisher (one "Developer &
    // publisher" pill when they match), Genre (the first), Release, Players,
    // Rating (the review score, as the metadata's %), ESRB (its rating's
    // name; "Not rated" unless Unrated games is Hide), Last played (a
    // "Never" pill when there's no date), Time played (left out at 0).
    // Build 320 added Genre, Rating and ESRB, and the heading "Details &
    // Game stats" for these games. (Build 322 took the labels off; E
    // wanted them back here, build 325: off only on the description page.)
    // Empty fields are left out. The first developer only.
    readonly property var statPills: {
        var g = cardGame, a = [];
        if (!g) return a;
        var dev = firstOf(g.developerList, g.developer), pub = g.publisher ? String(g.publisher).trim() : "";
        if (dev !== "" && pub !== "" && dev.toLowerCase() === pub.toLowerCase()) a.push({ k: "Developer & publisher", v: dev });
        else {
            if (dev !== "") a.push({ k: "Developer", v: dev });
            if (pub !== "") a.push({ k: "Publisher", v: pub });
        }
        if (g.genreList.length > 0 && g.genreList[0]) a.push({ k: "Genre", v: String(g.genreList[0]).trim() });
        var r = releaseText(g); if (r !== "") a.push({ k: "Release", v: r });
        a.push({ k: "Players", v: playersText(g) });
        if (g.rating > 0) a.push({ k: "Rating", v: Math.round(Math.min(1, g.rating) * 100) + "%" });
        if (esrb !== "") a.push({ k: "ESRB", v: esrbTitle(esrbNames[esrb] || esrb) });
        else if (esrbUnrated) a.push({ k: "ESRB", v: "Not rated" });
        a.push({ k: "Last played", v: lastPlayedText(g) });
        var t = playTimeText(g.playTime); if (t !== "") a.push({ k: "Time played", v: t });
        return a;
    }
    // "MATURE 17+" -> "Mature 17+" (the pills' case).
    function esrbTitle(s) { return String(s).toLowerCase().replace(/(^|\s)(\S)/g, function(m, sp, c) { return sp + c.toUpperCase(); }); }
    // Which pills fit in rows of width w, at most `rows` rows (wrapping,
    // left to right). All of them when they fit; else as many as fit with
    // room left for a "+N" pill counting every pill left out. A pill is
    // never cut short: one wider than the row wraps inside itself (StatPill)
    // and takes a row of its own for each of its lines.
    function pillLines(pw, w) { return pw <= w ? 1 : Math.ceil((pw - 2 * chipPad) / Math.max(1, w - 2 * chipPad)); }
    function pillsFor(items, w, rows) {
        var n = items.length, i;
        if (n === 0 || w <= 0 || rows <= 0) return [];
        function place(count, extra) {          // do the first `count` (+ an extra width) fit?
            var row = 1, x = 0;
            var ws = [];
            for (i = 0; i < count; i++) ws.push(pillW(items[i].k, items[i].v));
            if (extra > 0) ws.push(extra);
            for (i = 0; i < ws.length; i++) {
                if (ws[i] > w) {                // a wide pill: its own rows, then a fresh row
                    if (x > 0) row++;
                    row += pillLines(ws[i], w) - 1;
                    if (row > rows) return false;
                    x = w;                      // the row is full
                    continue;
                }
                var need = (x > 0 ? chipGap : 0) + ws[i];
                if (x + need > w) { row++; x = ws[i]; if (row > rows) return false; }
                else x += need;
            }
            return true;
        }
        if (place(n, 0)) return items.slice();
        for (var k = n - 1; k >= 0; k--)
            if (place(k, pillW("", "+" + (n - k)))) return items.slice(0, k).concat([{ k: "", v: "+" + (n - k) }]);
        return [];
    }
    // The full description's Details panel: Developer, Publisher, Release,
    // Last played ("Never" too) and Time played (left out at 0), each as
    // { k: label, v: [values] } (build 325: the label is drawn outside the
    // pills; one pill per developer and per publisher).
    readonly property var descPills: {
        var g = cardGame, a = [], i;
        if (!g) return a;
        var devs = g.developerList && g.developerList.length > 0 ? g.developerList : (g.developer ? String(g.developer).split(",") : []);
        var pubs = g.publisherList && g.publisherList.length > 0 ? g.publisherList : (g.publisher ? String(g.publisher).split(",") : []);
        function vals(list) { var o = []; for (var k = 0; k < list.length; k++) if (String(list[k]).trim() !== "") o.push(String(list[k]).trim()); return o; }
        var dv = vals(devs), pv = vals(pubs);
        if (dv.length > 0) a.push({ k: "Developer", v: dv });
        if (pv.length > 0) a.push({ k: "Publisher", v: pv });
        var r = releaseText(g); if (r !== "") a.push({ k: "Release", v: [r] });
        a.push({ k: "Last played", v: [lastPlayedText(g)] });
        var t = playTimeText(g.playTime); if (t !== "") a.push({ k: "Time played", v: [t] });
        return a;
    }
    // Normal view's More panel (the add-ons spot). Build 323: what it lists
    // follows the setting "More section shows": Developer (other games in
    // the library by the same developer, exactly as written, any case; the
    // panel until now) or a genre (games whose genre matches the card game's
    // first genre: Full Genre the whole entry, Main Genre the part before
    // "/" or ",", Sub Genre the part after; as the old "More by genre uses"
    // setting did, best rated first). 20 games at most. Nothing to list:
    // the fallbacks (build 329, below), then "Picked For You", random games
    // from the library (apps, emulators and hidden games left out), a new
    // pick per game, as XboxOSv2 does. Build 329 added Publisher (same rule
    // as Developer, on the publisher field).
    readonly property string cardDev: cardGame && cardGame.developer ? String(cardGame.developer).trim() : ""
    readonly property string moreMode: settings.MoreSection || "Developer"
    readonly property int moreMax: 20
    property var moreGames: []
    property string moreTitle: ""
    // A card come back to from the More page (devBack): its list as it was,
    // so a Picked For You list isn't picked again under the page's focus.
    property var moreRestore: null
    ListRecommended {
    id: morePicks
        max: moreMax + 1                    // one spare: the card's own game is left out
        omitApplication: omitAppsLive
        omitEmulator: omitEmulatorsLive
        hideTitles: homeHideTitles
        hideRows: homeHideRows
    }
    onCardGameChanged: Qt.callLater(rebuildMore)
    onMoreModeChanged: Qt.callLater(rebuildMore)
    function genreParts(s) {
        s = String(s || "").trim();
        var m = s.match(/^(.*?)\s*[\/,]\s*(.+)$/);
        return { full: s, main: (m ? m[1] : s).trim(), sub: (m ? m[2] : s).trim() };
    }
    // The sources tried, in order (build 329): More section shows, then
    // Fallback to more section, then E's order for a game missing fields
    // (after Developer: Publisher, Full Genre; after Publisher: Developer,
    // Full Genre; after a genre: Developer, Publisher), each once; then
    // Picked For You.
    readonly property string moreFallback: settings.MoreFallback || "Publisher"
    onMoreFallbackChanged: Qt.callLater(rebuildMore)
    function moreOrder() {
        var chain = moreMode === "Developer" ? ["Publisher", "Full Genre"]
                  : moreMode === "Publisher" ? ["Developer", "Full Genre"]
                  : ["Developer", "Publisher"];
        var all = [moreMode, moreFallback].concat(chain), out = [];
        for (var i = 0; i < all.length; i++) if (out.indexOf(all[i]) < 0) out.push(all[i]);
        return out;
    }
    // One source's list for game g: { games, title } (games empty: nothing).
    function moreFrom(mode, g) {
        var out = [], n = api.allGames.count, i, x;
        if (mode === "Developer" || mode === "Publisher") {
            var role = mode === "Developer" ? "developer" : "publisher";
            var who = g[role] ? String(g[role]).trim() : "";
            if (who === "") return { games: [], title: "" };
            var key = who.toLowerCase();
            for (i = 0; i < n && out.length < moreMax; i++) {
                x = api.allGames.get(i);
                if (x.title !== g.title && x[role] && String(x[role]).trim().toLowerCase() === key) out.push(x);
            }
            return { games: out, title: "More from " + who };
        }
        if (!(g.genreList.length > 0 && g.genreList[0])) return { games: [], title: "" };
        var which = mode === "Full Genre" ? "full" : mode === "Sub Genre" ? "sub" : "main";
        var own = genreParts(g.genreList[0]), target = own[which].toLowerCase();
        for (i = 0; i < n; i++) {
            x = api.allGames.get(i);
            if (x.title === g.title) continue;
            for (var j = 0; j < x.genreList.length; j++) {
                if (x.genreList[j] && genreParts(x.genreList[j])[which].toLowerCase() === target) { out.push(x); break; }
            }
        }
        out.sort(function(a, b) { return (b.rating || 0) - (a.rating || 0); });
        var low = own.main.toLowerCase();
        return { games: out.slice(0, moreMax),
                 title: low === "application" ? "More Applications" : low === "emulator" ? "More Emulators" : "More " + own[which] + " Games" };
    }
    function rebuildMore() {
        var g = cardGame;
        if (!g) { moreGames = []; moreTitle = ""; return; }
        if (moreRestore && moreRestore.game === g) {
            moreGames = moreRestore.games; moreTitle = moreRestore.title; moreRestore = null; return;
        }
        var order = moreOrder();
        for (var i = 0; i < order.length; i++) {
            var r = moreFrom(order[i], g);
            if (r.games.length > 0) { moreGames = r.games; moreTitle = r.title; return; }
        }
        morePicks.refresh();
        moreGames = morePicks.games.filter(function(p) { return p && p.title !== g.title; }).slice(0, moreMax);
        moreTitle = "Picked For You";
    }
    // A developer game's smaller line (build 303), in the panel's rows and
    // on the developer page's cards (where Xbox shows a price): its release
    // year, else its system's name.
    function devSubText(g) {
        if (!g) return "";
        if (g.releaseYear > 0) return String(g.releaseYear);
        return g.collections && g.collections.count > 0 ? g.collections.get(0).name : "";
    }
    // A developer game's square picture (build 303): its box art whole in a
    // square, the square filled with the art's own edge colour (as the
    // achievement tiles). No crop, no stretch.
    function devArt(g) { return g ? String(g.assets.boxFront || g.assets.screenshot || g.assets.background || "") : ""; }
    // Since build 309 the picture is the game's fanart with its logo on top
    // (as the tiles' "fanart + logo"): the fanart fills the square (cropped,
    // never stretched), the logo whole in the middle. A game with no fanart
    // keeps the box art above; one with no logo shows the fanart alone.
    function devFanart(g) { return g ? String(Utils.fanArt(g) || "") : ""; }
    function devLogo(g) {
        if (!g) return "";
        var sn = g.collections.count > 0 ? g.collections.get(0).shortName : "";
        if (sn === "steam") return String(Utils.logo(g) || "");
        return String(g.assets.logo || "");
    }
    function devGame(i) { return i >= 0 && i < moreGames.length ? moreGames[i] : null; }
    // A trailer or screenshot tile opens the page's full-screen viewer on that
    // item. The viewer shows the page's media list (Settings choose what is in
    // it); a picture that list leaves out is shown from the card's own list.
    property var viewerList: mediaList
    function openCardMedia(url) {
        var i = mediaList.indexOf(url);
        if (i >= 0) { viewerList = mediaList; showMedia(i); return; }
        var own = (cardVideo !== "" ? [cardVideo] : []).concat(cardArt);
        i = own.indexOf(url);
        if (i < 0) return;
        viewerList = own; showMedia(i);
    }
    property string publisherName: {
        if (game !== null && game.publisher !== null) {
            var str = game.publisher;
            var result = str.split(" ");
            return result[0]
        } else {
            return ""
        }
    }
    
    // Combine the video and the screenshot arrays into one
    function mediaArray() {
        let mediaList = [];
        // An Android import on Pegasus X: its launcher icon is one item,
        // "Icon", in the logo slot (below). Pegasus X also hands it out as
        // the import's tile, and as its box art when you picked none; left
        // in those slots it showed up a second time under the label of
        // last resort, "Screenshot". So it is kept out of them here (box
        // art you did not pick is the icon once more: importOwnBox).
        var imp = pgx && isPegasusImport(game);
        var launcher = imp ? String(importLauncherIcon(game)) : "";
        var iconBox = imp && !importOwnBox(game) ? String(game.assets.boxFront || "") : "";
        function isLauncher(url) {
            if (!imp) return false;
            var u = String(url);
            return u === launcher || u.indexOf("image://androidicons/") === 0 || (iconBox !== "" && u === iconBox);
        }
        if (game && game.assets.video && settings.CarouselVideo === "Yes" && !videoUnsupported)
            game.assets.videoList.forEach(v => mediaList.push(v));

        if (game) {
            if (settings.CarouselScreenshots === "Yes")
                game.assets.screenshotList.forEach(v => mediaList.push(v));
            if (settings.CarouselTitleScreen === "Yes" && game.assets.titlescreen)
                mediaList.push(game.assets.titlescreen);
            if (settings.CarouselFanart === "Yes")
                game.assets.backgroundList.forEach(v => mediaList.push(v));
            var art3d = Utils.get3dBoxArt(game);
            if (settings.Carousel3DBox === "Yes" && art3d)
                mediaList.push(art3d);
            // In Pegasus, ALL box images (box3d, box2dFront, etc.) are stored in boxFrontList.
            // Push every 2D entry that wasn't already added as the 3D art above.
            // Pegasus X marks every 3D box (extra.box3d), so the others are
            // left out of the 2D list too.
            if (settings.Carousel2DBox === "Yes" && game.assets.boxFrontList) {
                var known3d = Utils.box3dList(game).length > 0;
                // Build 513: /images/ entries are mix images; they go under
                // the Miximage toggle below instead.
                game.assets.boxFrontList.forEach(function(url) {
                    if (url && url !== art3d && !(known3d && Utils.is3dFor(game, url)) && !isLauncher(url) && !Utils.isImagesPath(url)) mediaList.push(url);
                });
            }
            if (settings.CarouselBackBox === "Yes" && game.assets.boxBack)
                mediaList.push(game.assets.boxBack);
            if (settings.CarouselCartridge === "Yes" && game.assets.cartridge)
                mediaList.push(game.assets.cartridge);
            // steamList contains all steamgrid/miximage images (UI_STEAMGRID slot in Pegasus).
            // Push all entries so they appear in the media viewer for browsing.
            // getMiximage() separately picks the best one for the box art thumbnail.
            if (settings.CarouselMiximage === "Yes" && game.assets.steamList) {
                game.assets.steamList.forEach(function(url) {
                    if (url) mediaList.push(url);
                });
            }
            // Build 513: /images/ box fronts (Skraper / ES mix images).
            if (settings.CarouselMiximage === "Yes" && game.assets.boxFrontList) {
                game.assets.boxFrontList.forEach(function(url) {
                    if (url && url !== art3d && Utils.isImagesPath(url) && mediaList.indexOf(url) < 0) mediaList.push(url);
                });
            }
            if (game.assets.poster && !isLauncher(game.assets.poster)) mediaList.push(game.assets.poster);
            if (settings.CarouselBanner === "Yes" && game.assets.banner) mediaList.push(game.assets.banner);
            if (game.assets.tile && !isLauncher(game.assets.tile)) mediaList.push(game.assets.tile);
            // The logo slot. An Android import on Pegasus X: the logo you
            // picked ("Logo"), then its launcher icon ("Icon"); with no logo
            // of yours the icon alone. Labels: MediaItem.
            if (imp) {
                if (settings.CarouselWheel === "Yes") {
                    var own = importOwnArt(game, "logo");
                    if (own && mediaList.indexOf(own) < 0) mediaList.push(own);
                    if (launcher && mediaList.indexOf(launcher) < 0) mediaList.push(launcher);
                }
            } else if (settings.CarouselWheel === "Yes" && game.assets.logo)
                mediaList.push(game.assets.logo);
        }

        return mediaList;
    }

    // Reset the screen to default state
    function reset() {
        content.currentIndex = 0;
        menu.currentIndex = 0;
        swapAnim.stop(); swapShift = 0; swapFade = 1;
        detailsView = false;
        cardRow.toStart();
        manageSheet.open = false; managePage = "";
        descOpen = false;
        devOpen = false;
        screenshot.opacity = 1;
        mediaScreen.opacity = 0;
        mediaOpen = false;
        manualScreen.opacity = 0;
    }

    // Show/hide the media view
    // While the viewer is open the card's controls are hidden (build 291):
    // the bar sits above the rest of the page in z (build 284, for its
    // tooltips), so it was drawn over the viewer, and the row and the
    // header showed through it. Closing brings them back, with the focus
    // where it was.
    property bool mediaOpen: false
    property bool mediaFromRow: true
    function showMedia(index) {
        playAccept();
        mediaFromRow = !content.activeFocus;
        mediaOpen = true;
        mediaScreen.mediaIndex = index;
        mediaScreen.focus = true;
        mediaScreen.opacity = 1;
    }

    function closeMedia() {
        playBack();
        mediaScreen.opacity = 0;
        mediaOpen = false;
        // Back to the card's tile it was opened from (the viewer opens only from there).
        if (mediaFromRow) cardRow.focus = true; else content.focus = true;
        currentHelpbarModel = gameviewHelpModel;
    }

    onGameChanged: {
        reset(); scheduleExtras();
        // A change of game the developer grid didn't make (Home, a search,
        // the next visit): its way back starts over.
        if (!devStepping && devStack.length > 0) devStack = [];
    }

    // Pre-computed media list for this game; used by both the strip and the full-screen viewer.
    // Binding to `game` means it is computed once per game change instead of twice.
    readonly property var mediaList: game ? mediaArray() : []

    // Game manual (PDF). Needs a Pegasus build with PDF support, which adds
    // api.pdfPageCount(); on stock Pegasus this stays "" and the Manual
    // button never shows. Tried in order, first match wins:
    //   1. x-manual: <path> in the metadata (absolute, or relative to the ROM)
    //   2. next to the game's own art: if the box art is
    //      .../media/box2dfront/<sub path>/<name>.png, then
    //      .../media/manuals/<sub path>/<name>.pdf (exactly the Skraper
    //      layout Pegasus used to find the art, multi-disc folders included)
    //   3. the ROM folder and its parent (for games without art):
    //      <dir>/media/manuals/<path below dir>.pdf, and for games in a
    //      subfolder also <folder name>.pdf / <folder name>/<folder name>.pdf
    //   4. <dir>/media/manuals/<game title>.pdf
    // Each step tries media/manuals, media/manual and plain manuals.
    //
    // Only looked up while Game details is on screen, and once per game per
    // session. This screen stays loaded with `game` following the Home
    // cursor, so a binding here ran the whole lookup (file opens, often on
    // the SD card) on every Home move.
    property string manualPath: ""
    property var manualCache: ({})

    // RetroAchievements game ID when this game has achievements, else 0 (or
    // -1 while its console list hasn't been downloaded). Same rule as the
    // Manual button: no achievements, no button.
    property int raGameId: 0
    // A Steam game with achievements under the same title (SteamData's
    // overview, once read): the Steam button opens its progress.
    readonly property int steamAppId: { var r = steamData.gamesRev; return game && gameviewloader.shown ? steamData.appIdForTitle(game.title) : 0; }

    readonly property bool extrasWanted: !!game && gameviewloader.shown
    onExtrasWantedChanged: scheduleExtras()

    function scheduleExtras() {
        manualPath = "";
        raGameId = 0;
        if (extrasWanted) Qt.callLater(resolveExtras);
    }

    function resolveExtras() {
        if (!extrasWanted) return;
        var files = (game.files && game.files.count > 0) ? (game.files.get(0).path || "") : "";
        var key = files !== "" ? files : (collectionShortName + "|" + game.title);
        if (manualCache[key] === undefined) manualCache[key] = findManual(game);
        manualPath = manualCache[key];
        refreshRa();
    }

    function refreshRa() {
        if (!extrasWanted) return;
        raGameId = cheevosData.quickGameId(game.title, collectionShortName, game);
        if (raGameId < 0) cheevosData.prefetchList(collectionShortName, game);
    }

    Connections {
        target: cheevosData
        onListsEpochChanged: refreshRa()
    }
    // Pegasus X saves a game's RA match on it (game.extra "ra-id"): a match
    // picked in its Library shows here as soon as you're back, without a
    // reload.
    Connections {
        target: game
        ignoreUnknownSignals: true
        onExtraChanged: { cheevosData.invalidateMatches(); }
    }

    function localPath(url) {
        var p = url ? String(url) : "";
        if (p.indexOf("file://") === 0) p = p.substring(7);
        try { p = decodeURIComponent(p); } catch (err) {}
        return p;
    }

    function stripExt(path) {
        var dot = path.lastIndexOf(".");
        return (dot > path.lastIndexOf("/")) ? path.substring(0, dot) : path;
    }

    function findManual(g) {
        if (!platform.hasPdf) return "";

        // Pegasus X (build 2124+) finds the manual itself: x-manual, media/
        // manual(s) in any case, media/<game>/manual.pdf, ES-DE's manuals.
        var pm = g.extra ? g.extra.manual : null;
        if (pm) {
            var first = (typeof pm === "string") ? pm : (pm.length ? pm[0] : "");
            if (first) return first;
        }

        var candidates = [];
        var seen = {};
        function add(path) {
            if (path && !seen[path]) { seen[path] = true; candidates.push(path); }
        }
        // Folder names: "manuals" and "manual" are both accepted
        function addRoot(root, name) {
            add(root + "/media/manuals/" + name + ".pdf");
            add(root + "/media/manual/" + name + ".pdf");
            add(root + "/manuals/" + name + ".pdf");
        }

        var romPath = (g.files && g.files.count > 0) ? (g.files.get(0).path || "") : "";
        if (romPath.indexOf("android:") === 0) romPath = "";
        var romDir = romPath.substring(0, Math.max(0, romPath.lastIndexOf("/")));

        // 1. metadata
        var extra = g.extra ? g.extra["manual"] : undefined;
        if (extra) {
            var e = (typeof extra === "string") ? extra : (extra[0] || "");
            if (e !== "") add(e.charAt(0) === "/" ? e : romDir + "/" + e);
        }

        // 2. mirror the art's location
        var a = g.assets;
        var arts = [a.boxFront, a.screenshot, a.logo, a.background, a.titlescreen,
                    a.boxBack, a.cartridge, a.marquee, a.video];
        for (var i = 0; i < arts.length; i++) {
            var art = localPath(arts[i]);
            var m = art.lastIndexOf("/media/");
            if (m < 0) continue;
            var rest = art.substring(m + 7);              // <type>/<sub path>/<name>.ext
            var typeEnd = rest.indexOf("/");
            if (typeEnd < 0) continue;
            addRoot(art.substring(0, m), stripExt(rest.substring(typeEnd + 1)));
            break;
        }

        // 3. walk up from the ROM folder: the folder itself and its parent
        //    (enough for one level of game subfolders; going higher would
        //    match collection names, eg. iROMs/media/manuals/psx.pdf)
        if (romDir !== "") {
            var dir = romDir;
            for (var level = 0; level < 2 && dir.lastIndexOf("/") > 0; level++) {
                var rel = stripExt(romPath.substring(dir.length + 1));
                addRoot(dir, rel);
                var sub = rel.indexOf("/");
                if (sub > 0) {
                    var folder = rel.substring(0, sub);
                    var base = rel.substring(rel.lastIndexOf("/") + 1);
                    addRoot(dir, base);
                    addRoot(dir, folder);
                    addRoot(dir, folder + "/" + folder);
                }
                // 4. by title, at the ROM folder and its parent
                if (g.title) addRoot(dir, g.title);
                dir = dir.substring(0, dir.lastIndexOf("/"));
            }
        }

        // Pegasus X with findManual: one native call that only checks the
        // files exist (no PDF parsing)
        if (platform.hasFindManual)
            return api.findManual(candidates) || "";
        for (var c = 0; c < candidates.length; c++) {
            if (api.pdfPageCount(candidates[c]) > 0) return candidates[c];
        }
        return "";
    }

    // Show/hide the manual reader
    function showManual() {
        if (manualPath === "") return;
        playAccept();
        manualScreen.open(manualPath, game.title);
        manualScreen.focus = true;
        manualScreen.opacity = 1;
    }

    function closeManual() {
        playBack();
        manualScreen.opacity = 0;
        content.focus = true;
        currentHelpbarModel = gameviewHelpModel;
    }

    anchors.fill: parent

    // Behind the card, in the strips above and below it: the page it was
    // opened from (Home, the Full library, the achievements pages, Discover),
    // live and untouched (the theme keeps it drawn under the card, builds
    // 299 and 307), dimmed here by 0.8 on top of its own look (build 317;
    // was 0.5): dark, the page only just showing through. Opened from
    // anywhere else: Home's background as Home shows it (its art, else its
    // custom background, over the page colour), dimmed (build 290).
    Rectangle {
        anchors.fill: parent
        visible: cardOverPage
        color: "black"; opacity: 0.8
    }
    Rectangle {
    id: homeBack
        anchors.fill: parent
        visible: !cardOverPage
        color: theme.main
        Image {
            anchors.fill: parent
            source: homeBgArt !== "" ? homeBgArt
                  : settings.CustomBackground === "Yes" ? "../assets/images/backgrounds/background.png" : ""
            sourceSize: Qt.size(root.width, root.height)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        // Home's own dim (0.25), then the dashboard dimmed behind the card
        // (0.8, build 317; was 0.5): 0.85 in all, the same look as a live page.
        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.85 }
    }

    // The card's panel: its art, clipped to the panel.
    Item {
    id: cardPanel
        x: 0; y: cardInset
        width: parent.width; height: parent.height - 2 * cardInset
        clip: true

    // Background
    Image {
    id: screenshot

        anchors.fill: parent
        asynchronous: true
        // First screenshot / fanart. (A "random background" option was read
        // here but never existed as a setting, so it was always the first.)
        property var randoScreenshot: game ? game.assets.screenshotList[0] : ""
        property var randoFanart: game ? game.assets.backgroundList[0] : ""
        // Banner falls back to fanart for games that have none.
        // On the developer page (build 310): the focused game's fanart, as
        // the console's page behind an add-on.
        readonly property var devFocusGame: devOpen && devGrid.currentIndex >= 0 ? devGame(devGrid.currentIndex) : null
        readonly property string devFocusFanart: devFocusGame ? String(Utils.fanArt(devFocusGame) || devFocusGame.assets.screenshot || "") : ""
        property var actualBackground: devFocusFanart !== "" ? devFocusFanart
                                     : (settings.GameBackground === "Screenshot") ? randoScreenshot
                                     : (settings.GameBackground === "Banner" && game && game.assets.banner) ? game.assets.banner
                                     : Utils.fanArt(game) || randoFanart;
        // Shown only once the next picture is ready (build 314): artNext
        // loads it off screen; until then this keeps the one it has, so the
        // panel is never empty between two pictures (on the developer page it
        // was: an Image clears while it loads its next source, and the page
        // under the card showed through). artNext and this share the address
        // and decode size, so this takes the decoded picture from Qt's image
        // cache: one decode, no second load.
        property string shownArt: ""
        source: shownArt
        sourceSize: Qt.size(root.width, cardPanel.height)
        fillMode: Image.PreserveAspectCrop
        smooth: false
        Behavior on opacity { NumberAnimation { duration: 500 } }
        visible: !blurBG
        function commitArt() {
            var next = artNext.status === Image.Ready ? String(artNext.source) : String(actualBackground || "");
            if (artNext.status === Image.Loading) return;
            if (next === shownArt) return;
            // The picture leaving fades out over the new one (artPrev).
            artPrev.source = shownArt;
            shownArt = next;
            artFade.restart();
        }
    }
    // The next picture, loading (not drawn).
    Image {
    id: artNext
        visible: false
        asynchronous: true
        source: screenshot.actualBackground || ""
        sourceSize: Qt.size(root.width, cardPanel.height)
        onStatusChanged: screenshot.commitArt()
        onSourceChanged: screenshot.commitArt()
    }
    // The picture leaving: over the new one for 200 ms while it fades out,
    // then emptied (no second full-size picture kept). Taken from the cache
    // too (it was on screen a moment ago).
    Image {
    id: artPrev
        anchors.fill: parent
        asynchronous: true
        sourceSize: Qt.size(root.width, cardPanel.height)
        fillMode: Image.PreserveAspectCrop
        smooth: false
        visible: !blurBG && source != "" && opacity > 0
        opacity: 0
        SequentialAnimation {
        id: artFade
            PropertyAction { target: artPrev; property: "opacity"; value: 1 }
            NumberAnimation { target: artPrev; property: "opacity"; to: 0; duration: 200 }
            PropertyAction { target: artPrev; property: "source"; value: "" }
        }
    }

    // Blur background – shader is compiled only when the blur setting is active.
    // blurSource and blurOpacity are surfaced as Loader properties so the inner
    // Component can reference them via parent without relying on ID scope crossing.
    Loader {
        id: blurLoader
        anchors.fill: screenshot
        active: blurBG
        readonly property Item blurSource: screenshot
        readonly property real blurOpacity: screenshot.opacity
        sourceComponent: Component {
            FastBlur {
                cached: true   // static: blur once, not every frame
                // Big desktop screens: blur at 1080p size and scale up (1 on Android).
                width: parent.width / hiResScale
                height: parent.height / hiResScale
                scale: hiResScale
                transformOrigin: Item.TopLeft
                source: blurLoader.blurSource
                radius: 64
                opacity: blurLoader.blurOpacity
                Behavior on opacity { NumberAnimation { duration: 500 } }
            }
        }
    }


    // The light dim over the art (build 354), under the header's text:
    // black under light text, white under dark text (the Light
    // background's). Its strength and colours: artDimAlpha / artDimColor.
    Rectangle {
        anchors.fill: parent
        color: artDimColor
    }
    }

    // Top state used by the title block: off while the manual reader or
    // the viewer covers the card.
    property bool logoAtTop: content.atYBeginning && content.currentIndex === 0 && !manualScreen.visible && !mediaScreen.visible && !mediaOpen && !descOpen && !devOpen

    // ── The card's header (build 279): the game's title, large, top left,
    // with the grey developer / genre line under it, and the ESRB block to
    // its right. Not selectable. (It replaced the system logo in the corner
    // and the clear logo over the row.)
    // The header's soft shadow (build 326): the title, the developer /
    // genre line, its dot and the stars sit over the game's own art, and a
    // light picture washed them out. One shadow for the group (not one per
    // line): a soft dark halo under light text, a light one under dark text
    // (the Light background's), so they read on any art. Only drawn while
    // the header shows.
    readonly property color headInk: Qt.darker(theme.text, 1.0)     // (theme.text can be a string: this makes it a color)
    readonly property color headShadow: (0.299 * headInk.r + 0.587 * headInk.g + 0.114 * headInk.b) > 0.5
                                        ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(1, 1, 1, 0.5)     // (build 354: 0.85 before)
    // The light dim over the card's art (build 354): starting points, to be
    // judged on the device. One place to change them.
    readonly property real artDimAlpha: 0.18
    readonly property color artDimColor: (0.299 * headInk.r + 0.587 * headInk.g + 0.114 * headInk.b) > 0.5
                                         ? Qt.rgba(0, 0, 0, artDimAlpha) : Qt.rgba(1, 1, 1, artDimAlpha)
    Component {
    id: headShadowFx
        DropShadow {
            cached: true                     // blurred once per change, not every frame
            horizontalOffset: 0
            verticalOffset: vpx(1)
            // Build 354: softer (radius vpx(8), samples 17, spread 0.3 before).
            radius: vpx(4)
            samples: 9
            spread: 0
            color: headShadow
        }
    }
    Item {
    id: cardHead
        width: esrbX
        height: Math.max(gamesubtitle.y + gamesubtitle.height, cardStarRow.y + cardStarRow.height, gametitle.y + gametitle.height) + vpx(12)
        z: logoAtTop ? 10 : -10
        layer.enabled: logoAtTop
        layer.effect: headShadowFx
        Text {
        id: gametitle
            x: cardMargin; y: titleY
            width: esrbX - cardMargin - c1080(40)
            text: game ? game.title : ""
            color: theme.text
            font.family: titleFont.name
            font.pixelSize: f1080(54)       // capitals about 43 px tall, regular weight, as on Xbox
            font.bold: false
            maximumLineCount: 2
            wrapMode: Text.WordWrap
            elide: Text.ElideRight
            lineHeight: 0.9
            opacity: logoAtTop ? 1 : 0
            z: logoAtTop ? 10 : -10
        }
        Text {
        id: gamesubtitle
            anchors { left: gametitle.left; top: gametitle.bottom; topMargin: c1080(4) }
            // Leaves room for the dot and the stars after it.
            width: Math.min(implicitWidth, gametitle.width - (cardStarRow.visible ? cardStarRow.width + cardStarDot.width : 0))
            visible: cardSubtitle !== ""
            text: cardSubtitle
            color: theme.text
            opacity: logoAtTop ? 0.7 : 0
            font.family: subtitleFont.name
            font.pixelSize: f1080(21)
            elide: Text.ElideRight
            z: logoAtTop ? 10 : -10
        }

        // The stars follow the line after the same dot divider as its other
        // parts (build 311), and sit centred on its capitals (the middle of the
        // capital height above the baseline), not on the text box, whose
        // descender space pushed them low.
        Text {
        id: cardStarDot
            visible: cardStarRow.visible && gamesubtitle.visible
            width: visible ? implicitWidth : 0
            anchors { left: gamesubtitle.right; baseline: gamesubtitle.baseline }
            text: "  \u2022  "
            color: theme.text
            opacity: logoAtTop ? 0.7 : 0
            font: gamesubtitle.font
            z: logoAtTop ? 10 : -10
        }
        TextMetrics { id: subtitleCaps; font: gamesubtitle.font; text: "H" }
        StarRating {
        id: cardStarRow
            visible: cardStars > 0
            x: gamesubtitle.visible ? cardStarDot.x + cardStarDot.width : gametitle.x
            y: gamesubtitle.visible ? gamesubtitle.y + gamesubtitle.baselineOffset - subtitleCaps.tightBoundingRect.height / 2 - height / 2
                                    : gametitle.y + gametitle.height + c1080(8)
            width: implicitWidth; height: implicitHeight
            value: cardStars
            starSize: c1080(18)
            gap: c1080(4)
            color: theme.text
            opacity: logoAtTop ? 0.7 : 0
            z: logoAtTop ? 10 : -10
        }
    }

    // The game's system logo (build 385; build 394 moved it): the card's
    // top right corner, its right edge on the card's right margin and its
    // top level with the ESRB box's. Every bundled logo shows with the same
    // artwork area as the Xbox logo did here (163 x 26 at 1080p), measured
    // from its trimmed artwork (logobounds.js), scale only, at most
    // c1080(44) tall. On Light it takes its dark version where one exists
    // (build 388's list). An app gets the Android logo, as its tiles do; a
    // collection's own logo (Pegasus X) isn't measured and keeps the old
    // 26-tall fit. No logo: nothing. It shares the header's shadow.
    Item {
    id: cardSysLogoShade                     // room round the logo for the shadow
        readonly property real pad: vpx(6)
        visible: logoAtTop && cardSysLogo.status === Image.Ready
        z: 10
        layer.enabled: visible
        layer.effect: headShadowFx
        x: root.width - cardMargin - cardSysLogoBox.width - pad
        y: esrbY - pad
        width: cardSysLogoBox.width + pad * 2
        height: cardSysLogoBox.height + pad * 2
        Item {
        id: cardSysLogoBox
            readonly property bool even: /logospng\//.test(String(cardSysLogo.source))
            readonly property var fit: logoFit(cardSysLogo.source, cardSysLogo.implicitWidth, cardSysLogo.implicitHeight,
                                               c1080(26) * c1080(26 * 313 / 50), c1080(44))
            x: cardSysLogoShade.pad; y: cardSysLogoShade.pad
            width: even ? fit.w : Math.min(c1080(170), Math.round(c1080(26) * cardSysLogo.implicitWidth / Math.max(1, cardSysLogo.implicitHeight)))
            height: even ? fit.h : c1080(26)
            clip: even
            Image {
            id: cardSysLogo
                readonly property var sysColl: game ? gameSystemCollection(game, null) : null
                x: cardSysLogoBox.even ? cardSysLogoBox.fit.px : 0
                y: cardSysLogoBox.even ? cardSysLogoBox.fit.py : 0
                width: cardSysLogoBox.even ? cardSysLogoBox.fit.pw : parent.width
                height: cardSysLogoBox.even ? cardSysLogoBox.fit.ph : parent.height
                source: !game ? "" : (!onDesktop && isAppEntry(game)) ? "../assets/images/logospng/android.png"
                      : whiteBackground ? logoOnLight(systemLogoSource(sysColl)) : (systemLogoSource(sysColl) || "")
                sourceSize.height: Math.ceil(c1080(88))
                fillMode: cardSysLogoBox.even ? Image.Stretch : Image.PreserveAspectFit
                asynchronous: true; smooth: true
            }
        }
    }

    // ESRB: the rating's box, then its name in small bold capitals, the
    // content descriptors, a thin rule and the interactive elements.
    Item {
    id: esrbBlock
        visible: (esrb !== "" || esrbUnrated) && logoAtTop
        z: 10
        layer.enabled: visible               // the header's shadow (build 326)
        layer.effect: headShadowFx
        x: esrbX; y: esrbY
        width: esrbRight - esrbX
        height: Math.max(esrbH, esrbText.height)
        Image {
        id: esrbImg
            height: esrbH
            width: status === Image.Ready ? Math.round(esrbH * implicitWidth / Math.max(1, implicitHeight)) : 0
            source: esrb !== "" ? "../assets/images/esrb/" + esrb + ".png" : esrbUnrated ? "../assets/images/esrb/NR.png" : ""
            sourceSize.height: Math.round(esrbH * 2)
            fillMode: Image.PreserveAspectFit
            asynchronous: true; smooth: true
        }
        Column {
        id: esrbText
            anchors { left: esrbImg.right; leftMargin: esrbImg.width > 0 ? c1080(16) : 0; right: parent.right }
            spacing: c1080(4)
            Text {
                width: parent.width
                text: esrbUnrated ? "NOT RATED" : (esrbNames[esrb] || "")
                color: theme.text
                font.family: subtitleFont.name; font.pixelSize: f1080(16); font.bold: true
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: esrbUnrated || esrbDescriptors !== ""
                text: esrbUnrated ? "No ESRB rating available" : esrbDescriptors
                color: theme.text; opacity: 0.85
                font.family: subtitleFont.name; font.pixelSize: f1080(18)
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
            }
            Rectangle {
                visible: esrbUnrated || esrbInteractive !== ""
                width: parent.width; height: Math.max(1, vpx(1))
                color: theme.text; opacity: 0.35
            }
            Text {
                width: parent.width
                visible: esrbUnrated || esrbInteractive !== ""
                text: esrbUnrated ? "Not available for games prior to 1994" : esrbInteractive
                color: theme.text; opacity: 0.85
                font.family: subtitleFont.name; font.pixelSize: f1080(18)
                elide: Text.ElideRight
            }
        }
    }


    // Below the Play row the page dresses like the Platform page: a solid
    // band behind the header, a soft shadow under it, and the last row
    // dissolving into theme.main above the prompts.
    // In both modes the band, its depth shadow and the bottom fade come up
    // when the first "More" list (list1) is reached, not on the Media
    // carousel, and the art stays behind the carousel until the list moves
    // past it (row 2+). The modes differ in HOW:
    //   Base: band/bottom fade in at 350 ms; the art slides away behind the
    //         gradient in 200 ms, as it always has.
    //   HQ:   band, bottom fade AND the art all ease at the Showcase
    //         crossfade's pace (hqFanartFadeMs, InOutQuad); the art fades
    //         in place under a cover rather than sliding.
    // (Build 276: the rows under the bar are gone, so the page never scrolls
    // past its first screen. The two flags stay, false, for the chrome that
    // reads them.)
    readonly property bool scrolledPast: false
    readonly property int  chromeFadeMs: hqMode ? hqFanartFadeMs : 350
    readonly property int  chromeEasing: hqMode ? Easing.InOutQuad : Easing.Linear
    // Gate for the band / depth / bottom fade while the fullscreen media
    // viewer is up (they sit above it in z). Drops in step with the viewer's
    // own 100 ms fade-in; comes back over the chrome fade so it eases in under
    // the logo and nav instead of popping. The duration is read when the
    // Behavior starts, i.e. after mediaScreen.visible has already flipped.
    property real viewerGate: mediaScreen.visible ? 0 : 1
    Behavior on viewerGate { NumberAnimation { duration: mediaScreen.visible ? 100 : chromeFadeMs; easing.type: chromeEasing } }



    

    // Header
    Item {
    id: header

        anchors {
            left: parent.left; 
            right: parent.right
        }
        height: vpx(75)
        // z: 10 puts it above the manual reader, whose own title bar sits here
        opacity: manualScreen.visible ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 100 } }

        // Platform-page band: fades in once the list leaves the Play row.
        // Never over the fullscreen media viewer (it sits under the header).
        Rectangle {
            anchors.fill: parent
            color: theme.main
            opacity: (scrolledPast ? 1 : 0) * viewerGate
            Behavior on opacity { NumberAnimation { duration: chromeFadeMs; easing.type: chromeEasing } }
        }

        z: 10

    }

    // Game menu
    ObjectModel {
    id: menuModel

        // (Each button's onHighlighted also takes focus back to the bar: with
        // the card's row above it, a tap can arrive while that row has focus.)
        // The bar, as on the Xbox game page (build 274): a wide PLAY, the icon
        // buttons (their names show only while highlighted), a wide GAME
        // DETAILS. There is no Back button: B backs out. Build 280, in the
        // console's spots: Favorite (wishlist), Achievements (club),
        // RetroAchievements (store), Manual (share), Manage ("...").
        Button { 
        id: button1 

            text: {
                if (!game || game.genreList.length === 0) return "PLAY";
                var g = game.genreList[0];
                var sepM = g.match(/^(.*?)\s*[\/,]\s*(.+)$/);
                var lower = (sepM ? sepM[1] : g).trim().toLowerCase();
                return (lower === "application" || lower === "emulator") ? "OPEN" : "PLAY";
            }
            // No play glyph (build 292): the word alone, centred, as on Xbox.
            iconVisible: false
            minWidth: playW
            iconPadding: c1080(60)
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated: 
                if (selected) {
                    launchGame(game);
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }

        Button {
        id: buttonClub

            // The club's spot: the game's Welcome page in the achievements
            // hub (its overview, after the console's game hub), for a game
            // matched on RetroAchievements, else on Steam. Hidden for a game
            // with neither (what goes here then is still open).
            visible: raGameId > 0 || steamAppId > 0
            width: visible ? height : -menu.spacing
            // The Xbox club icon (build 419).
            icon: "../assets/icons/guide/club.svg"
            label: "Go to official club"
            iconPadding: iconPad
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated:
                if (selected) {
                    playAccept();
                    if (raGameId > 0) raEntryScreen("Welcome");
                    else steamEntryScreen(steamAppId, "Welcome");
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }

        Button {
        id: button5

            // The store's spot: this game's RetroAchievements Progress.

            // Only when this game has achievements (see raGameId); hidden
            // the same way as the Manual button.
            visible: raGameId > 0
            width: visible ? height : -menu.spacing
            icon: "../assets/images/trophy.svg"
            label: "RetroAchievements"
            iconPadding: iconPad
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated:
                if (selected) {
                    playAccept();
                    raEntryScreen();
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }

        Button {
        id: buttonSteam

            // (Build 509) Steam trophies, next to RetroAchievements, for a
            // Steam-matched game (the Manage sheet keeps it too). Hidden the
            // same way as the Manual button otherwise.
            visible: steamAppId > 0
            width: visible ? height : -menu.spacing
            icon: "../assets/images/fluent/steam.svg"
            label: "Steam trophies"
            iconPadding: iconPad
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated:
                if (selected) {
                    playAccept();
                    steamEntryScreen(steamAppId);
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }

        Button {
        id: buttonManual

            // Only when this game has a manual. Hidden, a negative width
            // cancels the row spacing so no gap is left behind; the menu's
            // left/right handlers skip it.
            visible: manualPath !== ""
            width: visible ? height : -menu.spacing
            icon: "../assets/images/icon_manual.svg"
            label: "Manual"
            iconPadding: iconPad
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated:
                if (selected) {
                    showManual();
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }

        Button {
        id: buttonManage

            // Manage (the console's "..."): Add to Home, Add to a group and,
            // for a Steam-matched game, Steam trophies (build 280).
            width: height
            icon: "../assets/images/icon_manage.svg"   // controller-with-gear (build 403); the My games & apps rail's Manage uses briefcase.svg since build 459
            label: "Manage"
            iconPadding: iconPad
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated:
                if (selected) {
                    openManage();
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }

        Button {
        id: buttonFav

            // (Build 509) Add to / Remove from favorites, after Manage (the
            // Manage sheet keeps it too). It toggles in place, and keeps the
            // Favorites group in step (theme.qml toggleGameFavorite). Hidden
            // for anything that can't be a favorite.
            visible: !!game && typeof game.favorite !== "undefined"
            width: visible ? height : -menu.spacing
            icon: "../assets/images/fluent/heart_add.svg"
            label: game && game.favorite ? "Remove from favorites" : "Add to favorites"
            iconPadding: iconPad
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated:
                if (selected) {
                    playToggle();
                    toggleGameFavorite(game);
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }

        Button {
        id: button2

            // Wide, last in the bar: swaps the card's middle row between the
            // normal view and the details view, in place, both ways.
            // Build 386: it names where it takes you: GAME DETAILS on the
            // normal view (your stats / achievements panel: it opens the
            // description and media), GAME HUB on the details view (it goes
            // back to the achievements panel).
            text: detailsView ? "GAME HUB" : "GAME DETAILS"
            iconVisible: false
            minWidth: detailsBtnW
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated: 
                if (selected) {
                    playToggle();
                    swapViews();
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }
    }

    // Full list
    ObjectModel {
    id: extrasModel

        // Game menu
        ListView {
        id: menu

            property bool selected: parent.focus
            focus: selected
            width: parent.width
            height: barH
            model: menuModel
            orientation: ListView.Horizontal
            spacing: barGap
            keyNavigationWraps: true
            // Hidden buttons (Manual, Achievements) are skipped; a loop, since
            // both can be hidden side by side.
            Keys.onLeftPressed: {
                playNav(); decrementCurrentIndex();
                for (var i = 0; i < count && currentItem && !currentItem.visible; i++) decrementCurrentIndex();
            }
            Keys.onRightPressed: {
                playNav(); incrementCurrentIndex();
                for (var j = 0; j < count && currentItem && !currentItem.visible; j++) incrementCurrentIndex();
            }
        }

    }



    ListView {
    id: content

        // The bar sits near the bottom of the screen, as on Xbox.
        anchors {
            left: parent.left; leftMargin: cardMargin
            right: parent.right
            bottom: parent.bottom; bottomMargin: barBottom
        }
        height: barH
        // Hidden under the full description and the developer's games, as on Xbox.
        // ...and under the manual (build 316): it sits above the page in z
        // (build 284, for its tooltips), so it was drawn over the manual.
        visible: !descOpen && !devOpen && !mediaOpen && !manualScreen.visible
        // Above the middle row: an icon button's tooltip rises over it.
        z: 3
        model: extrasModel
        focus: true
        spacing: vpx(30)
        
        snapMode: ListView.SnapToItem
        highlightMoveDuration: 100
        displayMarginEnd: 150
        // ObjectModel always instantiates all items regardless of cacheBuffer,
        // so no cacheBuffer is needed here.
        keyNavigationWraps: true
        // Up goes to the card's middle row (not while the details page covers
        // it). Down has nowhere to go: nothing, and no sound.
        Keys.onUpPressed: { event.accepted = true; if (cardRow.visible) { playNav(); cardRow.enter(); } }
        Keys.onDownPressed: { event.accepted = true; }
    }

    // ── The card's middle row ───────────────────────────────────────────
    // One horizontal list. Which items show depends on the view; an item
    // that is not shown, or has nothing to show, takes no space and is
    // skipped by the cursor (the bar's own trick). The list starts at the
    // page margin and may scroll to the screen's left edge, so in the
    // details view Right slides the box art off and Left brings it back.
    ObjectModel {
    id: cardModel

        // Box art, drawn as the details page draws it: same source, same
        // setting, aspect kept, nothing cropped or stretched.
        Item {
        id: cardBox
            readonly property bool shown: cardBoxImg.status === Image.Ready
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            visible: shown
            height: cardRowH
            width: shown ? Math.min(vpx(420), Math.round(cardRowH * cardBoxImg.implicitWidth / Math.max(1, cardBoxImg.implicitHeight))) : -cardRow.spacing
            // 3D box and Miximage pictures have see-through parts (build 332,
            // E: rather than the art behind the card, build 327): they sit on
            // the other panels' own fill, shape and focus frame, focused or
            // not. 2D: as before (the art fills the box).
            readonly property bool seeThrough: settings.BoxArtStyle === "3D" || settings.BoxArtStyle === "Miximage"
            CardFocus { active: cardBox.selected; targetRadius: cardBox.seeThrough ? panelRadius : 0 }
            Rectangle { anchors.fill: parent; color: "#0b0b0b"; visible: cardBox.selected && !cardBox.seeThrough }     // (opaque under the art while framed)
            Rectangle {
                visible: cardBox.seeThrough
                anchors.fill: parent
                radius: panelRadius
                color: cardBox.selected ? (whiteBackground ? "#3a3a3a" : "#2b2b2b") : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
            }
            Image {
            id: cardBoxImg
                anchors.fill: parent
                source: cardGame ? Utils.boxArt(cardGame, settings.BoxArtStyle) : ""
                sourceSize { width: hrpx(512); height: hrpx(512) }
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
            }
            // (No system badge on the card's box art, build 298: where the
            // system logo goes, if anywhere, waits on how the ESRB block looks.)
            MouseArea {
            id: cardBoxMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardBox.ObjectModel.index, cardBoxMouse)
                onPositionChanged: if (hoverEnabled) cardRow.hoverTo(cardBox.ObjectModel.index, cardBoxMouse)   // (build 503) the next nudge counts (pointerMoved)
                onClicked: cardRow.tapTo(cardBox.ObjectModel.index)
            }
        }

        // Normal view: Your game stats. Only what the theme already holds;
        // a line with no data is left out. A opens the game's achievements
        // page (RetroAchievements Progress when matched, else Steam's); a
        // game matched to neither: nothing, and no sound.
        Rectangle {
        id: cardStats
            // The GAME DETAILS swap moves and fades everything but the box art (build 312).
            opacity: swapFade
            transform: Translate { x: swapShift }
            readonly property bool shown: !detailsView
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            function activate() {
                if (raGameId > 0)        { playAccept(); raEntryScreen(); }
                else if (steamAppId > 0) { playAccept(); steamEntryScreen(steamAppId); }
                else if (statsAsPills)   openDescription(2);       // the full description, on Details (build 319)
            }
            visible: shown
            height: cardRowH
            width: shown ? statsW : -cardRow.spacing
            radius: panelRadius
            color: selected ? (whiteBackground ? "#3a3a3a" : "#2b2b2b") : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
            CardFocus { active: cardStats.selected; targetRadius: cardStats.radius }
            Column {
                anchors { fill: parent; leftMargin: panelPad; rightMargin: panelPad; topMargin: panelTop; bottomMargin: panelPad }
                spacing: c1080(18)
                Text { id: statsHead; text: statsAsPills ? "Details & Game stats" : "Your game stats"; color: "white"; font.family: titleFont.name; font.pixelSize: f1080(20); font.bold: true }
                Column {
                    visible: !statsAsPills && playTimeText(cardGame ? cardGame.playTime : 0) !== ""
                    spacing: vpx(1)
                    Text { text: "Time played"; color: "white"; opacity: 0.7; font.family: subtitleFont.name; font.pixelSize: f1080(25) }
                    Text { text: playTimeText(cardGame ? cardGame.playTime : 0); color: "white"; font.family: subtitleFont.name; font.pixelSize: f1080(25) }
                }
                Column {
                    visible: !statsAsPills
                    spacing: vpx(1)
                    Text { text: "Last played"; color: "white"; opacity: 0.7; font.family: subtitleFont.name; font.pixelSize: f1080(25) }
                    Text { text: lastPlayedText(cardGame); color: "white"; font.family: subtitleFont.name; font.pixelSize: f1080(25) }
                }
                Repeater {
                    model: [ { name: "RetroAchievements", p: raProgress }, { name: "Steam", p: steamProgress } ]
                    Column {
                        visible: !!modelData.p
                        width: parent.width
                        spacing: vpx(5)
                        Item {
                            width: parent.width; height: progName.height
                            Text { id: progName; text: modelData.name; color: "white"; opacity: 0.7; font.family: subtitleFont.name; font.pixelSize: f1080(25) }
                            Text { anchors.right: parent.right; text: modelData.p ? modelData.p.got + " / " + modelData.p.of : ""; color: "white"; font.family: subtitleFont.name; font.pixelSize: f1080(25) }
                        }
                        Rectangle {
                            width: parent.width; height: vpx(5); radius: height / 2; color: Qt.rgba(1, 1, 1, 0.18)
                            Rectangle { height: parent.height; radius: parent.radius; color: theme.accent
                                        width: modelData.p ? parent.width * Math.min(1, modelData.p.got / modelData.p.of) : 0 }
                        }
                    }
                }
            }
            // An unmatched game's pills (build 319), wrapping into rows under
            // the heading, as many rows as the panel holds.
            Flow {
            id: statPillFlow
                visible: statsAsPills
                anchors { left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom
                          leftMargin: panelPad; rightMargin: panelPad; bottomMargin: panelPad
                          topMargin: panelTop + statsHead.height + c1080(18) }
                spacing: chipGap
                readonly property int rows: Math.max(0, Math.floor((height + spacing) / (vpx(26) + spacing)))
                Repeater {
                    model: statsAsPills ? pillsFor(statPills, statPillFlow.width, statPillFlow.rows) : []
                    StatPill {
                        label: modelData.k; value: modelData.v
                        labelFont: bodyFont.name; valueFont: subtitleFont.name
                        fontSize: fpx(12); pad: chipPad; lineH: vpx(26)
                        naturalW: pillW(modelData.k, modelData.v); maxW: statPillFlow.width
                    }
                }
            }
            // The bottom half (build 295): your two newest unlocks as two wide
            // (16:9) tiles side by side, as Xbox shows them, with no text. The
            // badge keeps its shape inside its tile. Fewer than two unlocks:
            // only those, the rest of the row left empty.
            // Above them, "Recent Achievements" (build 300), in the panel's
            // label style. Sizes measured off E's Kakarot screenshot (1080p):
            // the row ends 30 px above the panel's bottom, 16 px between the
            // tiles (each then 190 x 107, the console's), the label 12 px
            // above them.
            Text {
                visible: recentTiles.visible
                anchors { left: parent.left; leftMargin: panelPad; bottom: recentTiles.top; bottomMargin: c1080(12) }
                text: "Recent Achievements"
                color: "white"; opacity: 0.7; font.family: subtitleFont.name; font.pixelSize: f1080(25)
            }
            Row {
            id: recentTiles
                readonly property real tileW: (width - spacing) / 2
                visible: cardRecent.length > 0
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: panelPad; rightMargin: panelPad; bottomMargin: c1080(30) }
                height: Math.round(tileW * 9 / 16)
                spacing: c1080(16)
                // Each tile as the achievement page draws its small 16:9
                // badge panels (build 301): the badge whole and square, as
                // tall as the tile, in the middle, the tile filled with the
                // badge's own edge colour (ArtColors, the page's helper),
                // with a short soft blend at the badge's sides. Until that
                // colour is known: the panel's plain tile colour.
                Repeater {
                    model: cardRecent.slice(0, 2)
                    Rectangle {
                    id: recentTile
                        readonly property string sampled: modelData.badge !== "" ? (cardArtColors.version, cardArtColors.colorOf(modelData.badge, false)) : ""
                        readonly property color fill: sampled !== "" ? sampled : Qt.rgba(1, 1, 1, 0.08)
                        width: recentTiles.tileW; height: recentTiles.height
                        radius: c1080(4)
                        color: fill
                        clip: true
                        Item {
                            anchors.centerIn: parent
                            width: parent.height; height: parent.height
                            Image {
                                anchors.fill: parent
                                source: modelData.badge
                                sourceSize { width: hrpx(64); height: hrpx(64) }
                                fillMode: Image.PreserveAspectFit
                                // crisp pixels for RA's badges, as RA draws them (the page too);
                                // Steam's icons are pictures: smooth (build 330)
                                smooth: String(modelData.badge).indexOf("retroachievements.org") < 0
                                asynchronous: true
                            }
                            Rectangle {
                                visible: recentTile.sampled !== ""
                                anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                                width: Math.ceil(parent.width / 8) + 1
                                gradient: Gradient { orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: recentTile.fill }
                                    GradientStop { position: 1.0; color: Qt.rgba(recentTile.fill.r, recentTile.fill.g, recentTile.fill.b, 0) } }
                            }
                            Rectangle {
                                visible: recentTile.sampled !== ""
                                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                                width: Math.ceil(parent.width / 8) + 1
                                gradient: Gradient { orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: Qt.rgba(recentTile.fill.r, recentTile.fill.g, recentTile.fill.b, 0) }
                                    GradientStop { position: 1.0; color: recentTile.fill } }
                            }
                        }
                    }
                }
            }
            MouseArea {
            id: cardStatsMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardStats.ObjectModel.index, cardStatsMouse)
                onPositionChanged: if (hoverEnabled) cardRow.hoverTo(cardStats.ObjectModel.index, cardStatsMouse)   // (build 503) the next nudge counts (pointerMoved)
                onClicked: cardRow.tapTo(cardStats.ObjectModel.index)
            }
        }

        // Normal view, the add-ons spot: More from <developer>, other games of
        // theirs in the library, as rows (build 303). None: no panel. A (or
        // Show all) opens all of them on the developer page (devBox).
        Rectangle {
        id: cardDevPanel
            // The GAME DETAILS swap moves and fades everything but the box art (build 312).
            opacity: swapFade
            transform: Translate { x: swapShift }
            readonly property bool shown: !detailsView && moreGames.length > 0
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            function activate() { openDevGrid(); }
            visible: shown
            height: cardRowH
            width: shown ? devW : -cardRow.spacing
            radius: panelRadius
            color: selected ? (whiteBackground ? "#3a3a3a" : "#2b2b2b") : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
            CardFocus { active: cardDevPanel.selected; targetRadius: cardDevPanel.radius }
            Text {
            id: devHead
                anchors { top: parent.top; topMargin: panelTop; left: parent.left; leftMargin: panelPad; right: parent.right; rightMargin: panelPad }
                text: moreTitle
                color: "white"; font.family: titleFont.name; font.pixelSize: f1080(20); font.bold: true
                elide: Text.ElideRight
            }
            // The rows (build 303), as Xbox's "Available add-ons" panel,
            // measured off E's Kakarot screenshot (1080p): a 94 px square
            // picture 15 px in, the first 62 px below the panel's top, a row
            // every 116 px; the title 13 px to its right, two lines at most
            // (34 px apart), then the smaller line. The last row runs under
            // the Show all bar. Type sizes estimated from the screenshot's
            // letter heights: 24 px, 20 px.
            Item {
            id: devRows
                anchors { top: parent.top; topMargin: c1080(62); left: parent.left; right: parent.right; bottom: parent.bottom }
                clip: true
                Repeater {
                    model: cardDevPanel.shown ? Math.min(4, moreGames.length) : 0
                    Item {
                    id: devRow
                        readonly property var g: devGame(index)
                        readonly property string fan: devFanart(g)
                        readonly property string art: fan === "" ? devArt(g) : ""
                        readonly property string sampled: art !== "" ? (cardArtColors.version, cardArtColors.colorOf(art, false)) : ""
                        y: index * c1080(116)
                        width: devRows.width; height: c1080(94)
                        Rectangle {
                        id: devThumb
                            x: panelPad
                            width: c1080(94); height: width
                            radius: c1080(4)
                            color: devRow.sampled !== "" ? devRow.sampled : Qt.rgba(0, 0, 0, 0.35)
                            clip: true
                            Image {
                                anchors.fill: parent
                                source: devRow.fan !== "" ? devRow.fan : devRow.art
                                sourceSize { width: hrpx(devRow.fan !== "" ? 256 : 128); height: hrpx(128) }
                                fillMode: devRow.fan !== "" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                                asynchronous: true; smooth: true
                            }
                            Image {
                                visible: devRow.fan !== "" && status === Image.Ready
                                anchors.fill: parent; anchors.margins: parent.width / 10
                                source: devRow.fan !== "" ? devLogo(devRow.g) : ""
                                sourceSize { width: hrpx(128); height: hrpx(96) }
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true; smooth: true
                            }
                        }
                        Column {
                            anchors { left: devThumb.right; leftMargin: c1080(13); right: parent.right; rightMargin: panelPad; top: devThumb.top; topMargin: -c1080(3) }
                            Text {
                                width: parent.width
                                text: devRow.g ? devRow.g.title : ""
                                color: "white"; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                                lineHeight: c1080(34); lineHeightMode: Text.FixedHeight
                                font.family: subtitleFont.name; font.pixelSize: f1080(24)
                            }
                            Text {
                                width: parent.width
                                text: devSubText(devRow.g)
                                color: "white"; elide: Text.ElideRight
                                font.family: subtitleFont.name; font.pixelSize: f1080(20)
                            }
                        }
                    }
                }
            }
            // "Show all": a near-black bar across the panel's bottom, 52 px
            // (measured). Only while the panel has the focus (build 308): it
            // fades in and out as the tiles' title bars do (120 ms), over the
            // rows. A tap on it opens the developer page.
            Rectangle {
            id: devShowAll
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                opacity: cardDevPanel.selected ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
                height: c1080(52)
                radius: cardDevPanel.radius
                color: "#141414"
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: parent.radius; color: parent.color
                }
                Text {
                    anchors.centerIn: parent
                    text: "Show all"
                    color: "white"; font.family: subtitleFont.name; font.pixelSize: f1080(24)
                }
            }
            MouseArea {
            id: cardDevMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardDevPanel.ObjectModel.index, cardDevMouse)
                onPositionChanged: if (hoverEnabled) cardRow.hoverTo(cardDevPanel.ObjectModel.index, cardDevMouse)   // (build 503) the next nudge counts (pointerMoved)
                onClicked: {
                    // Show all opens the page straight away (one sound: the accept).
                    if (devShowAll.visible && mouse.y >= devShowAll.y) { cardRow.currentIndex = cardDevPanel.ObjectModel.index; cardRow.focus = true; openDevGrid(); }
                    else cardRow.tapTo(cardDevPanel.ObjectModel.index);
                }
            }
        }

        // Normal view, the captures spot: Media (build 302; was Box art), all
        // of the game's media (cardMedia, box art first): its first four
        // pictures show, the fourth with "+n" for the rest. None: no panel.
        // A opens the full-screen viewer on the first; it steps through all.
        Rectangle {
        id: cardArtsPanel
            // The GAME DETAILS swap moves and fades everything but the box art (build 312).
            opacity: swapFade
            transform: Translate { x: swapShift }
            readonly property bool shown: !detailsView && cardMedia.length > 0
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            function activate() { viewerList = cardMedia; showMedia(0); }
            visible: shown
            height: cardRowH
            width: shown ? artsW : -cardRow.spacing
            radius: panelRadius
            color: selected ? (whiteBackground ? "#3a3a3a" : "#2b2b2b") : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
            CardFocus { active: cardArtsPanel.selected; targetRadius: cardArtsPanel.radius }
            Text {
            id: artsHead
                anchors { top: parent.top; topMargin: panelTop; left: parent.left; leftMargin: panelPad; right: parent.right; rightMargin: panelPad }
                text: "Media"
                color: "white"; font.family: titleFont.name; font.pixelSize: f1080(20); font.bold: true
            }
            Grid {
                anchors { top: artsHead.bottom; topMargin: c1080(16); left: parent.left; right: parent.right; bottom: parent.bottom; margins: panelPad }
                columns: 2; spacing: vpx(8)
                readonly property real cellW: (width - spacing) / 2
                readonly property real cellH: (height - spacing) / 2
                Repeater {
                    model: cardArtsPanel.shown ? Math.min(4, cardMediaPics.length) : 0
                    Item {
                        width: parent.cellW; height: parent.cellH
                        Image {
                            anchors.fill: parent; anchors.margins: vpx(4)
                            source: cardMediaPics[index]
                            sourceSize { width: hrpx(256); height: hrpx(256) }
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true; smooth: true
                        }
                        Rectangle {
                            visible: index === 3 && cardMedia.length > 4
                            anchors { right: parent.right; bottom: parent.bottom; margins: vpx(6) }
                            width: moreArt.width + vpx(14); height: vpx(22); radius: vpx(4)
                            color: Qt.rgba(0, 0, 0, 0.7)
                            Text { id: moreArt; anchors.centerIn: parent; text: "+" + (cardMedia.length - 4); color: "white"; font.family: subtitleFont.name; font.pixelSize: fpx(12); font.bold: true }
                        }
                    }
                }
            }
            MouseArea {
            id: cardArtsMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardArtsPanel.ObjectModel.index, cardArtsMouse)
                onPositionChanged: if (hoverEnabled) cardRow.hoverTo(cardArtsPanel.ObjectModel.index, cardArtsMouse)   // (build 503) the next nudge counts (pointerMoved)
                onClicked: cardRow.tapTo(cardArtsPanel.ObjectModel.index)
            }
        }

        // Details view: the trailer, only when the game has a video. A opens
        // it in the page's full-screen viewer, where videos play today.
        Rectangle {
        id: cardTrailer
            // The GAME DETAILS swap moves and fades everything but the box art (build 312).
            opacity: swapFade
            transform: Translate { x: swapShift }
            readonly property bool shown: detailsView && cardVideo !== ""
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            visible: shown
            height: cardRowH
            width: shown ? Math.round(cardRowH * 16 / 9) : -cardRow.spacing
            color: "#0b0b0b"
            CardFocus { active: cardTrailer.selected; targetRadius: 0 }
            Image {
                anchors.fill: parent
                source: cardTrailer.shown && cardGame ? (cardArt.length > 0 ? cardArt[0] : "") : ""
                sourceSize { width: hrpx(640); height: hrpx(360) }
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Rectangle {
                anchors.centerIn: parent
                width: vpx(64); height: width; radius: width / 2
                color: Qt.rgba(0, 0, 0, 0.6)
                Image {
                    anchors.centerIn: parent; anchors.horizontalCenterOffset: vpx(2)
                    width: vpx(26); height: width
                    source: "../assets/images/icon_play.svg"
                    sourceSize { width: hrpx(64); height: hrpx(64) }
                    asynchronous: true
                }
            }
            function activate() { openCardMedia(cardVideo); }
            MouseArea {
            id: cardTrailerMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardTrailer.ObjectModel.index, cardTrailerMouse)
                onPositionChanged: if (hoverEnabled) cardRow.hoverTo(cardTrailer.ObjectModel.index, cardTrailerMouse)   // (build 503) the next nudge counts (pointerMoved)
                onClicked: cardRow.tapTo(cardTrailer.ObjectModel.index)
            }
        }

        // Details view: the description, cut off where the panel ends, with
        // chips under it (chipsFor()). A game with no description has no
        // panel. A opens the full description (descBox).
        Rectangle {
        id: cardDesc
            // The GAME DETAILS swap moves and fades everything but the box art (build 312).
            opacity: swapFade
            transform: Translate { x: swapShift }
            readonly property bool shown: detailsView && cardDescription !== ""
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            function activate() { openDescription(); }
            visible: shown
            height: cardRowH
            width: shown ? descW : -cardRow.spacing
            radius: panelRadius
            color: selected ? (whiteBackground ? "#3a3a3a" : "#2b2b2b") : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
            CardFocus { active: cardDesc.selected; targetRadius: cardDesc.radius }
            Text {
            id: cardDescHead
                anchors { top: parent.top; topMargin: panelTop; left: parent.left; leftMargin: panelPad }
                text: "Description"; color: "white"; font.family: titleFont.name; font.pixelSize: f1080(20); font.bold: true
            }
            Text {
                visible: cardDescription !== ""
                anchors { top: cardDescHead.bottom; topMargin: vpx(10); left: parent.left; right: parent.right; leftMargin: vpx(16); rightMargin: vpx(16)
                          bottom: cardTagRow.visible ? cardTagRow.top : parent.bottom; bottomMargin: vpx(12) }
                text: cardDescription
                color: "white"; font.family: subtitleFont.name; font.pixelSize: fpx(14)
                wrapMode: Text.WordWrap; elide: Text.ElideRight; clip: true
                maximumLineCount: Math.max(1, Math.floor(height / (font.pixelSize * 1.35)))
            }
            Row {
            id: cardTagRow
                readonly property var chips: chipsFor(width)
                visible: chips.length > 0
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: vpx(16) }
                height: vpx(26); spacing: chipGap; clip: true
                Repeater {
                    model: cardTagRow.chips
                    Rectangle {
                        height: vpx(26); width: chipW(modelData); radius: height / 2      // pills, as the console's
                        color: Qt.rgba(0.55, 0.55, 0.55, 0.45)          // grey, as the console's
                        Text { id: tagText; anchors.centerIn: parent; text: modelData; color: "white"; font.family: subtitleFont.name; font.pixelSize: fpx(12); font.bold: true }
                    }
                }
            }
            MouseArea {
            id: cardDescMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardDesc.ObjectModel.index, cardDescMouse)
                onPositionChanged: if (hoverEnabled) cardRow.hoverTo(cardDesc.ObjectModel.index, cardDescMouse)   // (build 503) the next nudge counts (pointerMoved)
                onClicked: cardRow.tapTo(cardDesc.ObjectModel.index)
            }
        }

        // Details view: up to four screenshots. One fills the row's height,
        // two stack, three or four make the 2 x 2 grid. A opens a screenshot
        // in the full-screen viewer.
        Item {
        id: cardGrid
            // The GAME DETAILS swap moves and fades everything but the box art (build 312).
            opacity: swapFade
            transform: Translate { x: swapShift }
            readonly property bool shown: detailsView && cardArt.length > 0
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            readonly property int cols: cardArt.length >= 3 ? 2 : 1
            readonly property int rows: Math.ceil(cardArt.length / cols)
            readonly property real gapPx: cardGap
            readonly property real tileH: rows > 1 ? (cardRowH - gapPx) / 2 : cardRowH
            readonly property real tileW: Math.round(tileH * 16 / 9)
            property int cell: 0
            visible: shown
            height: cardRowH
            width: shown ? cols * tileW + (cols - 1) * gapPx : -cardRow.spacing
            function activate() { if (cell < cardArt.length) openCardMedia(cardArt[cell]); }
            // Inside the grid the d-pad moves between its tiles first. True when it moved.
            function step(dx, dy) {
                var c = cell % cols + dx, r = Math.floor(cell / cols) + dy;
                if (c < 0 || c >= cols || r < 0 || r >= rows) return false;
                var n = r * cols + c;
                if (n >= cardArt.length) return false;
                cell = n; return true;
            }
            Repeater {
                model: cardGrid.shown ? cardArt : []
                Rectangle {
                id: shotTile
                    readonly property bool selected: cardGrid.selected && cardGrid.cell === index
                    x: (index % cardGrid.cols) * (cardGrid.tileW + cardGrid.gapPx)
                    y: Math.floor(index / cardGrid.cols) * (cardGrid.tileH + cardGrid.gapPx)
                    width: cardGrid.tileW; height: cardGrid.tileH
                    color: "#0b0b0b"
                    z: selected ? 2 : 1
                    CardFocus { active: shotTile.selected; targetRadius: 0 }
                    Image {
                        anchors.fill: parent
                        source: modelData
                        sourceSize { width: hrpx(640); height: hrpx(360) }
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    MouseArea {
                    id: shotMouse
                        anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                        onEntered: cardRow.hoverTo(cardGrid.ObjectModel.index, shotMouse, index)
                        onPositionChanged: if (hoverEnabled) cardRow.hoverTo(cardGrid.ObjectModel.index, shotMouse, index)   // (build 503) the next nudge counts (pointerMoved)
                        onClicked: cardRow.tapTo(cardGrid.ObjectModel.index, index)
                    }
                }
            }
        }
    }

    // GAME DETAILS swap (build 312), as the console does it (E's footage,
    // 0:49.26 to 0:49.36, 120 fps): the box art stays where it is; the panels
    // after it slide right about 24 px while fading out (about 85 ms), then
    // the other view's panels are simply there (the console's take one or two
    // frames, about 30 ms, to show). Measured: the box art doesn't move, the
    // fade-out's length, that the new panels don't slide. Estimated: the
    // slide's distance (tracked to 18 px before the fade hid the panels; 24 px
    // from the frames) and its ease (OutCubic). The way back is the same.
    property real swapShift: 0
    property real swapFade: 1
    function swapViews() { if (!swapAnim.running) swapAnim.start(); }
    SequentialAnimation {
    id: swapAnim
        ParallelAnimation {
            NumberAnimation { target: root; property: "swapShift"; from: 0; to: c1080(24); duration: 85; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "swapFade"; from: 1; to: 0; duration: 85 }
        }
        ScriptAction { script: { detailsView = !detailsView; swapShift = 0; cardRow.toStart(); } }
        NumberAnimation { target: root; property: "swapFade"; from: 0; to: 1; duration: 30 }
    }

    // (The bar's list sits above this row in z, for its tooltips; it covers
    // only the bar, so the row keeps its taps.)
    ListView {
    id: cardRow

        // Hidden while the manual or the full description covers the card.
        visible: !manualScreen.visible && !descOpen && !devOpen && !mediaOpen
        anchors { left: parent.left; right: parent.right; bottom: content.top; bottomMargin: rowToBar }
        height: cardRowH
        leftMargin: cardMargin; rightMargin: cardMargin
        orientation: ListView.Horizontal
        spacing: cardGap
        model: cardModel
        interactive: false
        // The row's slide (build 305), measured off E's footage (2:40.31 and
        // 2:42.48, the row sliding to Your captures and back, 120 fps): 66 px
        // in about 10 frames at 60 fps, 29 % of the way after the first frame
        // and 80 % after the fourth; Easing.OutExpo over 270 ms fits it to
        // within 1 % of the distance (the visible move is over in about
        // 170 ms). It keeps the same panels in view as before (the current
        // one within the page margins); only the motion changes. The focus
        // frame moves at once, as on the console (a single-frame change in
        // the footage).
        highlightRangeMode: ListView.NoHighlightRange
        NumberAnimation { id: cardRowSlide; target: cardRow; property: "contentX"; duration: 270; easing.type: Easing.OutExpo }
        onCurrentIndexChanged: slideToCurrent()
        function slideToCurrent() {
            var it = currentItem;
            if (!it || !visible) return;
            var cx = contentX;
            var lo = it.x - cardMargin;                       // the item's left edge at the left margin
            var hi = it.x + it.width + cardMargin - width;    // its right edge at the right margin
            if (cx > lo) cx = lo; else if (cx < hi) cx = hi;
            var minX = originX - leftMargin, maxX = Math.max(minX, originX + contentWidth + rightMargin - width);
            cx = Math.max(minX, Math.min(maxX, cx));
            if (Math.abs(cx - contentX) < 0.5) return;
            cardRowSlide.stop(); cardRowSlide.from = contentX; cardRowSlide.to = cx; cardRowSlide.start();
        }

        function isOn(i) { var it = cardModel.get(i); return !!it && it.shown; }
        // Back to the start, the box art lined up with PLAY's left edge (the
        // page margin) — set outright (build 312): the list's own
        // positionViewAtBeginning could leave the row off by the margin once
        // the view's items had changed size.
        function toStart() {
            currentIndex = 0; cardGrid.cell = 0; cardRowSlide.stop();
            forceLayout(); contentX = originX - leftMargin;
        }
        // Focus arrives from the bar: on the item the cursor was last on, or the first one showing.
        function enter() {
            if (!isOn(currentIndex)) { for (var i = 0; i < count; i++) if (isOn(i)) { currentIndex = i; break; } }
            focus = true;
        }
        function move(d) {
            for (var i = currentIndex + d; i >= 0 && i < count; i += d)
                if (isOn(i)) { currentIndex = i; if (currentItem === cardGrid) cardGrid.cell = d > 0 ? 0 : Math.min(cardArt.length - 1, cardGrid.cols - 1); return true; }
            return false;
        }
        // Pointer: moving onto an item highlights it (one click, as on the
        // bar); a tap or click on the highlighted item is A on it.
        function hoverTo(i, area, cell) {
            if (area && area.hoverEnabled && !pointerMoved()) return;   // (build 503) the row moved under a still pointer: not a hover
            var was = activeFocus && currentIndex === i && (cell === undefined || cardGrid.cell === cell);
            if (!was) playNavHover(area);
            currentIndex = i; if (cell !== undefined) cardGrid.cell = cell;
            focus = true;
        }
        function tapTo(i, cell) {
            var was = activeFocus && currentIndex === i && (cell === undefined || cardGrid.cell === cell);
            if (was) { if (currentItem && currentItem.activate) currentItem.activate(); return; }
            playNav();
            currentIndex = i; if (cell !== undefined) cardGrid.cell = cell;
            focus = true;
        }

        Keys.onLeftPressed: {
            event.accepted = true;
            if (currentItem === cardGrid && cardGrid.step(-1, 0)) { playNav(); return; }
            if (move(-1)) playNav();
        }
        Keys.onRightPressed: {
            event.accepted = true;
            if (currentItem === cardGrid && cardGrid.step(1, 0)) { playNav(); return; }
            if (move(1)) playNav();
        }
        Keys.onUpPressed: {
            event.accepted = true;
            if (currentItem === cardGrid && cardGrid.step(0, -1)) playNav();
        }
        Keys.onDownPressed: {
            event.accepted = true;
            playNav();
            if (currentItem === cardGrid && cardGrid.step(0, 1)) return;
            content.focus = true;
        }
        Keys.onPressed: {
            // A: the item's own action (activate()); the big box art has none yet.
            if (api.keys.isAccept(event) && !event.isAutoRepeat) {
                event.accepted = true;
                if (currentItem && currentItem.activate) currentItem.activate();
            }
        }
    }

    // Touch/click blocker — while the fullscreen media viewer is open, absorb
    // pointer input so taps that miss its controls can't fall through to the
    // menu/buttons behind it. Sits just below mediaScreen in stacking order
    // (declared right before it) and is only active while media is showing.
    MouseArea {
        id: mediaInputBlocker
        anchors.fill: parent
        enabled: mediaScreen.visible || manualScreen.visible
        visible: enabled
        acceptedButtons: Qt.AllButtons
        preventStealing: true
        hoverEnabled: true
        onPressed: mouse.accepted = true
        onWheel: wheel.accepted = true   // the wheel stops here too, not on the screen behind
        onClicked: mouse.accepted = true
        onReleased: mouse.accepted = true
    }

    MediaView {
    id: mediaScreen
        
        anchors.fill: parent
        Behavior on opacity { NumberAnimation { duration: 100 } }
        visible: opacity != 0
        // The drawer can't open over fullscreen media (MediaView swallows the
        // key), so don't advertise it. Restored when the overlay closes.
        onVisibleChanged: hideAppsPrompt = visible

        mediaModel: viewerList;
        mediaIndex: 0
        onClose: closeMedia();
    }

    ManualView {
    id: manualScreen

        anchors.fill: parent
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: 100 } }
        visible: opacity != 0
        // Same as the media viewer: the drawer can't open over it
        onVisibleChanged: hideAppsPrompt = visible
        onClose: closeManual();
    }

    // Input handling
    // Mouse back button: mirrors B in the same order — fullscreen media
    // closes first, then a focused header button returns to the content,
    // then the screen itself.
    // Clickable prompts (theme.qml helpClick). Buttons, media and tiles take
    // A themselves; this is the page's own keys. B is left to mouseBack().
    function helpAction(button) {
        if (button === "details") { if (game) { playAccept(); toggleGameFavorite(game); } return true; }
        if (button === "filters") { settingsScreen(); return true; }
        return false;
    }

    function mouseBack() {
        if (manageSheet.open)     { closeManage(); return; }
        if (descOpen)             { closeDescription(); return; }
        if (devOpen)              { closeDevGrid(); return; }
        if (mediaScreen.visible)  { closeMedia(); return; }
        if (manualScreen.visible) { closeManual(); return; }
        if (!content.activeFocus) { content.focus = true; return; }
        if (devBack()) return;
        previousScreen();
    }

    Keys.onPressed: {
        // Manage is open: its own keys only (X, Start and the rest stay out).
        if (manageSheet.open || descOpen || devOpen) { event.accepted = true; return; }
        // Back
        if (api.keys.isCancel(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (mediaScreen.visible)
                closeMedia();
            else if (manualScreen.visible)
                closeManual();
            else if (!devBack())
                previousScreen();
        }
        // Settings
        if (api.keys.isFilters(event) && !event.isAutoRepeat) {
            event.accepted = true;
            settingsScreen();
        }
    }

    // ── The full description (builds 281, 286) ───────────────────────────
    // A on the Description panel. The Xbox layout (measured off E's 1920 x
    // 1080 footage): the header, the bar and the row hide, and three panels
    // of one height sit in a row: Description (x 146 to 1311, y 120 to 959),
    // Player modes (20 px on, about 420 wide) and Details (in place of the
    // console's Accessibility: publisher, developer, release date and last
    // played), which runs off the right edge until it is focused. Each panel
    // takes focus whole; Left / Right move between them and the row slides.
    // On Description, Up / Down scroll its text, LB / RB a page, LT / RT to
    // the top / bottom. B (or a tap outside the panels) goes back to the
    // card, on its Description panel.
    property bool descOpen: false
    function openDescription(panel) {
        playAccept(); descFlick.contentY = 0; descBox.panel = panel === undefined ? 0 : panel; descOpen = true; descBox.forceActiveFocus();
    }
    function closeDescription() { playBack(); descOpen = false; cardRow.focus = true; }
    FocusScope {
    id: descBox
        anchors.fill: parent
        visible: descOpen
        z: 38
        property int panel: 0                         // 0 Description, 1 Player modes, 2 Details
        readonly property real rowTop: c1080(120)
        readonly property real boxH: c1080(839)
        readonly property real rowLeft: c1080(146)
        readonly property real mainW: c1080(1165)
        readonly property real sideW: c1080(420)
        readonly property real gap: c1080(20)
        readonly property color boxFill: whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85)
        readonly property color boxFillOn: whiteBackground ? "#3a3a3a" : "#2b2b2b"
        // The row slides so the focused panel's right edge keeps the left margin's width from the screen edge.
        function panelRight(i) { return rowLeft + mainW + i * (gap + sideW); }
        readonly property real slide: Math.max(0, panelRight(panel) + rowLeft - width)
        function go(i) {
            if (i < 0 || i > 2 || i === panel) return false;
            panel = i; return true;
        }
        // Only a pointer that moved: the row slides under a still pointer,
        // and that must not move the focus (or click).
        function hoverTo(i, area) { if (panel !== i && pointerMoved()) { playNavHover(area); panel = i; } }
        function tapTo(i) { if (panel !== i) { playNav(); panel = i; } }
        function scrollTo(y) {
            var t = Math.max(0, Math.min(descFlick.contentHeight - descFlick.height, y));
            if (Math.abs(t - descFlick.contentY) < 1) return;
            descFlick.contentY = t; playNav();
        }
        readonly property real lineStep: descFull.font.pixelSize * 1.2 * 2
        Keys.onUpPressed:    { event.accepted = true; if (panel === 0) scrollTo(descFlick.contentY - lineStep); }
        Keys.onDownPressed:  { event.accepted = true; if (panel === 0) scrollTo(descFlick.contentY + lineStep); }
        Keys.onLeftPressed:  { event.accepted = true; if (go(panel - 1)) playNav(); }
        Keys.onRightPressed: { event.accepted = true; if (go(panel + 1)) playNav(); }
        Keys.onPressed: {
            if (event.isAutoRepeat && !api.keys.isPrevPage(event) && !api.keys.isNextPage(event)) { event.accepted = true; return; }
            event.accepted = true;
            if (api.keys.isCancel(event)) { closeDescription(); return; }
            if (panel !== 0) return;
            if (api.keys.isPrevPage(event))      scrollTo(descFlick.contentY - descFlick.height * 0.9);
            else if (api.keys.isNextPage(event)) scrollTo(descFlick.contentY + descFlick.height * 0.9);
            else if (api.keys.isPageUp(event))   scrollTo(0);
            else if (api.keys.isPageDown(event)) scrollTo(descFlick.contentHeight);
        }
        // A tap outside the panels goes back to the card; the wheel stops here.
        MouseArea { anchors.fill: parent; onClicked: closeDescription(); onWheel: wheel.accepted = true }
        Item {
        id: descRow
            x: descBox.rowLeft - descBox.slide; y: descBox.rowTop
            Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
            width: descBox.panelRight(2) - descBox.rowLeft; height: descBox.boxH

            Rectangle {
            id: descMain
                width: descBox.mainW; height: parent.height
                radius: panelRadius; color: descBox.panel === 0 ? descBox.boxFillOn : descBox.boxFill
                CardFocus { active: descOpen && descBox.panel === 0; targetRadius: descMain.radius }
                MouseArea {
                id: descMainMouse
                    anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                    onEntered: descBox.hoverTo(0, descMainMouse)
                    onClicked: descBox.tapTo(0)
                }
                Text {
                id: descMainHead
                    anchors { top: parent.top; topMargin: panelTop; left: parent.left; leftMargin: panelPad }
                    text: "Description"; color: "white"
                    font.family: titleFont.name; font.pixelSize: f1080(20); font.bold: true
                }
                Flickable {
                id: descFlick
                    anchors { top: descMainHead.bottom; topMargin: c1080(16); left: parent.left; right: parent.right; bottom: parent.bottom
                              leftMargin: panelPad; rightMargin: panelPad; bottomMargin: panelPad }
                    clip: true
                    contentHeight: descFull.height
                    boundsBehavior: Flickable.StopAtBounds
                    Text {
                    id: descFull
                        width: descFlick.width
                        text: cardDescription
                        color: "white"; wrapMode: Text.WordWrap
                        font.family: subtitleFont.name; font.pixelSize: f1080(25)
                        lineHeight: 1.2
                    }
                }
            }
            Rectangle {
            id: descModes
                x: descBox.mainW + descBox.gap
                width: descBox.sideW; height: parent.height
                radius: panelRadius; color: descBox.panel === 1 ? descBox.boxFillOn : descBox.boxFill
                CardFocus { active: descOpen && descBox.panel === 1; targetRadius: descModes.radius }
                MouseArea {
                id: descModesMouse
                    anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                    onEntered: descBox.hoverTo(1, descModesMouse)
                    onClicked: descBox.tapTo(1)
                }
                Column {
                    anchors { fill: parent; leftMargin: panelPad; rightMargin: panelPad; topMargin: panelTop; bottomMargin: panelPad }
                    spacing: c1080(18)
                    Text { text: "Player modes"; color: "white"; font.family: titleFont.name; font.pixelSize: f1080(20); font.bold: true }
                    // One unlabelled pill (build 319).
                    StatPill {
                        visible: !!cardGame
                        value: playersText(cardGame)
                        labelFont: bodyFont.name; valueFont: subtitleFont.name
                        fontSize: fpx(12); pad: chipPad; lineH: vpx(26)
                        naturalW: pillW("", value); maxW: parent.width
                    }
                }
            }
            Rectangle {
            id: descInfo
                x: descBox.mainW + 2 * descBox.gap + descBox.sideW
                width: descBox.sideW; height: parent.height
                radius: panelRadius; color: descBox.panel === 2 ? descBox.boxFillOn : descBox.boxFill
                CardFocus { active: descOpen && descBox.panel === 2; targetRadius: descInfo.radius }
                MouseArea {
                id: descInfoMouse
                    anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                    onEntered: descBox.hoverTo(2, descInfoMouse)
                    onClicked: descBox.tapTo(2)
                }
                Column {
                    anchors { fill: parent; leftMargin: panelPad; rightMargin: panelPad; topMargin: panelTop; bottomMargin: panelPad }
                    spacing: c1080(18)
                    Text { text: "Details"; color: "white"; font.family: titleFont.name; font.pixelSize: f1080(20); font.bold: true }
                    // Each detail (build 325): its label on its own line, dimmed,
                    // outside the pill, then its value(s) in pills, one per line
                    // (one per developer, one per publisher). A value too long
                    // for the panel wraps inside its pill rather than being cut.
                    Column {
                        width: parent.width
                        spacing: c1080(18)
                        Repeater {
                            model: descPills
                            Column {
                            id: descGroup
                                readonly property var group: modelData
                                width: parent.width
                                spacing: chipGap
                                Text {
                                    text: descGroup.group.k
                                    color: "white"; opacity: 0.7
                                    font.family: bodyFont.name; font.pixelSize: fpx(12)
                                }
                                Repeater {
                                    model: descGroup.group.v
                                    StatPill {
                                        value: modelData
                                        labelFont: bodyFont.name; valueFont: subtitleFont.name
                                        fontSize: fpx(12); pad: chipPad; lineH: vpx(26)
                                        naturalW: pillW("", modelData); maxW: descGroup.width
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── More from <developer>: every game of theirs (builds 288, 304) ────
    // A on the More from panel (or Show all): a page of all the developer's
    // other games in the library (moreGames since build 323: the panel's own
    // rule), in the look of Xbox's Add-ons page (E's Kakarot screenshot and
    // footage, 2:44 to 2:53): the title top left, then one row of tall cards
    // (square art with the system's badge in its corner, a darker info area
    // with the title on two lines and a smaller line: the release year, else
    // the system). Focus: the accent frame around the whole card. Over the
    // card's panel, so over the dimmed dashboard. Left / Right move (nothing
    // past an end), LB / RB ten cards, LT / RT the first / last. A on a game
    // opens its card; B on that card comes back here, on that game. B here
    // goes back to the card, on the More from panel. Only games in the library.
    //
    // Measured (1080p, off the screenshot and the footage): the title where
    // the card's title is, but 154 px in; cards 440 wide, 16 apart, from
    // x 154; art 440 square from y 218, info 181 tall (to y 838); the info's
    // text 18 px in, title lines at about y 697 and 733, the smaller line at
    // about 810; the badge about 8 px from the art's bottom-left corner. The
    // row scrolls (moving right) so the focused card's right edge stays 196 px
    // from the screen's edge, the next card peeking in. Its scroll: an ease-
    // out of about 450 ms (fitted to two scrolls in the footage, within about
    // 3 %: OutExpo / OutCubic). Estimated: type sizes (24 / 20 px, from letter
    // heights); moving left, the row keeps the focused card 154 px from the
    // left edge (the footage doesn't show a scroll back).
    property bool devOpen: false
    // The cards opened from the page, so B can come back: { game, index }.
    property var devStack: []
    property bool devStepping: false
    function openDevGrid() {
        playAccept();
        devGrid.currentIndex = 0; devGrid.snapTo(0);
        devOpen = true; devGrid.forceActiveFocus();
    }
    function closeDevGrid() { playBack(); devOpen = false; cardRow.currentIndex = cardDevPanel.ObjectModel.index; cardRow.focus = true; }
    function openDevGame(i) {
        var g = devGame(i);
        if (!g) return;
        var s = devStack.slice(); s.push({ game: game, index: i, games: moreGames, title: moreTitle }); devStack = s;
        devStepping = true; gameDetails(g); devStepping = false;
        content.focus = true;
    }
    // B on a card opened from the page: back to the page it came from.
    function devBack() {
        if (devStack.length === 0) return false;
        var s = devStack.slice(), e = s.pop(); devStack = s;
        playBack();
        moreRestore = { game: e.game, games: e.games, title: e.title };
        devStepping = true; currentGame = e.game; devStepping = false;
        devOpen = true; devGrid.forceActiveFocus();
        Qt.callLater(function() {
            var i = Math.min(e.index, devGrid.count - 1);
            devGrid.currentIndex = i; devGrid.snapTo(i);
        });
        return true;
    }
    readonly property real devCardW: c1080(440)
    readonly property real devGap: c1080(16)
    readonly property real devArtH: c1080(440)
    readonly property real devInfoH: c1080(181)
    readonly property real devLeft: c1080(154)
    readonly property real devRightKeep: c1080(196)
    FocusScope {
    id: devBox
        anchors.fill: parent
        visible: devOpen
        z: 38
        MouseArea { anchors.fill: parent; onWheel: wheel.accepted = true }
        // The title has the card header's shadow (build 328): it sits on the
        // game's art, and a light picture washed it out. Drawn in a box a
        // little bigger than the text so the shadow isn't cut at its edges.
        Item {
            x: devLeft - devTitlePad; y: titleY - devTitlePad
            width: parent.width - devLeft - cardMargin + 2 * devTitlePad
            height: devTitle.height + 2 * devTitlePad
            readonly property real devTitlePad: vpx(12)
            layer.enabled: devOpen
            layer.effect: headShadowFx
            Text {
            id: devTitle
                x: parent.devTitlePad; y: parent.devTitlePad
                width: parent.width - 2 * parent.devTitlePad
                text: moreTitle
                color: theme.text
                font.family: titleFont.name; font.pixelSize: f1080(54); font.bold: false
                elide: Text.ElideRight
            }
        }
        ListView {
        id: devGrid
            x: 0; y: c1080(218)
            width: parent.width; height: devArtH + devInfoH
            orientation: ListView.Horizontal
            leftMargin: devLeft; rightMargin: devRightKeep
            spacing: devGap
            focus: true
            interactive: true
            boundsBehavior: Flickable.StopAtBounds
            highlightRangeMode: ListView.NoHighlightRange
            model: devOpen ? moreGames.length : 0
            // The row's scroll: ours (see above), not the list's own.
            NumberAnimation { id: devSlide; target: devGrid; property: "contentX"; duration: 450; easing.type: Easing.OutExpo }
            function wantX(i) {
                var x0 = i * (devCardW + devGap) + originX;          // the card's left edge, in content coordinates
                var lo = x0 - devLeft;                                // the card at the left keep
                var hi = x0 + devCardW + devRightKeep - width;        // its right edge at the right keep
                var cx = contentX;
                if (cx > lo) cx = lo; else if (cx < hi) cx = hi;
                var minX = originX - leftMargin, maxX = Math.max(minX, originX + contentWidth + rightMargin - width);
                return Math.max(minX, Math.min(maxX, cx));
            }
            function slideTo(i) {
                var t = wantX(i);
                if (Math.abs(t - contentX) < 0.5) return;
                devSlide.stop(); devSlide.from = contentX; devSlide.to = t; devSlide.start();
            }
            function snapTo(i) { devSlide.stop(); contentX = wantX(i); }
            function stepTo(i) {
                i = Math.max(0, Math.min(count - 1, i));
                if (i === currentIndex) return;
                currentIndex = i; slideTo(i); playNav();
            }
            delegate: Item {
            id: devCard
                readonly property var g: devGame(index)
                readonly property string fan: devFanart(g)
                readonly property string art: fan === "" ? devArt(g) : ""
                readonly property string sampled: art !== "" ? (cardArtColors.version, cardArtColors.colorOf(art, false)) : ""
                readonly property bool selected: index === devGrid.currentIndex && devGrid.activeFocus
                width: devCardW; height: devGrid.height
                // (Build 464) Like the More page's cards (Global/MoreCard.qml):
                // only the card's four outer corners are round (cr), the art
                // through RoundedArt (its shader, no layer), the strip's foot
                // square where it meets the title box, the focus frame to match.
                readonly property real cr: vpx(6)
                CardFocus { active: devCard.selected; targetRadius: devCard.cr }
                Item {
                id: devCardArt
                    width: parent.width; height: devArtH
                    clip: true
                    // the art's backdrop: rounded on top (its foot falls under the clip)
                    Rectangle {
                        width: parent.width; height: parent.height + devCard.cr
                        radius: devCard.cr
                        color: devCard.sampled !== "" ? devCard.sampled : Qt.rgba(0, 0, 0, 0.35)
                    }
                    // Build 395: a cover strip (sysbadges.js) is part of the
                    // box, as on the tiles: the art starts beside it (below it
                    // when the card is taller than wide), at the strip's reach
                    // (its curve's shallowest point; its inner edge when
                    // straight), and the logo clear of it.
                    readonly property var stripSpec: devCard.g ? SysBadges.badgeFor(systemShortOf(devCard.g)) : null
                    readonly property real stripW: SysBadges.stripThick(stripSpec, Math.max(1, Math.min(width, height)), vpx(12))
                    readonly property bool stripAcross: height > width
                    readonly property real stripArt: Math.round(stripW * SysBadges.stripReach(stripSpec))
                    // (Build 464) Tucked under the strip by the corner radius,
                    // as on the tiles, so its corner on that side is hidden.
                    readonly property real tuck: stripArt > 0 ? Math.max(0, stripArt - devCard.cr) : 0
                    Item {
                    id: devArtArea
                        anchors.fill: parent
                        anchors.leftMargin: devCardArt.stripAcross ? 0 : devCardArt.tuck
                        anchors.topMargin: devCardArt.stripAcross ? devCardArt.tuck : 0
                        // The fanart, cropped to fill: rounded by RoundedArt
                        // (plain Image if its shader can't run).
                        Image {
                        id: devFanImg
                            width: parent.width; height: parent.height + devCard.cr   // (the rounding below falls under the clip)
                            visible: devCard.fan !== "" && devFanFx.failed
                            source: devCard.fan
                            sourceSize { width: hrpx(900); height: hrpx(512) }
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true
                        }
                        RoundedArt { id: devFanFx; anchors.fill: devFanImg; source: devFanImg; crop: true; radius: devCard.cr
                                     visible: devCard.fan !== "" && !failed && devFanImg.status === Image.Ready }
                        // No fanart: the box front fitted on its sampled colour
                        // (the rounded backdrop gives the corners).
                        Image {
                            anchors.fill: parent
                            visible: devCard.fan === ""
                            source: devCard.fan === "" ? devCard.art : ""
                            sourceSize { width: hrpx(512); height: hrpx(512) }
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true; smooth: true
                        }
                    }
                    Image {
                        visible: devCard.fan !== "" && status === Image.Ready
                        anchors.fill: parent; anchors.margins: parent.width / 10
                        anchors.leftMargin: parent.width / 10 + (devCardArt.stripAcross ? 0 : devCardArt.stripW)
                        anchors.topMargin: parent.width / 10 + (devCardArt.stripAcross ? devCardArt.stripW : 0)
                        source: devCard.fan !== "" ? devLogo(devCard.g) : ""
                        sourceSize { width: hrpx(400); height: hrpx(300) }
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true; smooth: true
                    }
                    // Build 496: every look fills the whole art, sized from
                    // sysbadges.js's More scale (place "more"), as on a
                    // collection's More page (was build 410's 75% box for
                    // Game Pass and EA Play only).
                    SystemBadge {
                    id: devBadge
                        anchors.fill: parent
                        place: "more"
                        system: devCard.g ? systemShortOf(devCard.g) : ""
                        source: devCard.g ? systemBadgeSource(devCard.g) : ""
                        artRadius: devCard.cr
                        roundFoot: false                                    // the strip stops at the title box
                    }
                }
                // The title box: its foot rounded (its top falls under the clip).
                Item {
                    anchors { top: devCardArt.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                    clip: true
                Rectangle {
                    y: -devCard.cr; width: parent.width; height: parent.height + devCard.cr
                    radius: devCard.cr
                    color: devCard.selected ? (whiteBackground ? "#3a3a3a" : "#2b2b2b") : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
                    Text {
                        anchors { left: parent.left; leftMargin: c1080(18); right: parent.right; rightMargin: c1080(18); top: parent.top; topMargin: c1080(23) + devCard.cr }
                        text: devCard.g ? devCard.g.title : ""
                        color: "white"; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                        lineHeight: c1080(36); lineHeightMode: Text.FixedHeight
                        font.family: subtitleFont.name; font.pixelSize: f1080(24)
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: c1080(18); right: parent.right; rightMargin: c1080(18); bottom: parent.bottom; bottomMargin: c1080(16) }
                        text: devSubText(devCard.g)
                        color: "white"; elide: Text.ElideRight
                        font.family: subtitleFont.name; font.pixelSize: f1080(20)
                    }
                }
                }
                // Pointer: moving onto a card highlights it; a tap on the
                // highlighted card opens it.
                MouseArea {
                id: devCardMouse
                    anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                    onEntered: if (!devCard.selected && pointerMoved()) { playNavHover(devCardMouse); devGrid.currentIndex = index; devGrid.forceActiveFocus(); }
                    onClicked: {
                        if (devCard.selected) { openDevGame(index); return; }
                        playNav(); devGrid.currentIndex = index; devGrid.forceActiveFocus(); devGrid.slideTo(index);
                    }
                }
            }
            Keys.onUpPressed:    { event.accepted = true; }
            Keys.onDownPressed:  { event.accepted = true; }
            Keys.onLeftPressed:  { event.accepted = true; if (currentIndex > 0) stepTo(currentIndex - 1); }
            Keys.onRightPressed: { event.accepted = true; if (currentIndex < count - 1) stepTo(currentIndex + 1); }
            Keys.onPressed: {
                if (event.isAutoRepeat && !api.keys.isPrevPage(event) && !api.keys.isNextPage(event)) { event.accepted = true; return; }
                event.accepted = true;
                if (api.keys.isCancel(event))        closeDevGrid();
                else if (api.keys.isAccept(event))   openDevGame(currentIndex);
                else if (api.keys.isPrevPage(event)) stepTo(currentIndex - 10);
                else if (api.keys.isNextPage(event)) stepTo(currentIndex + 10);
                else if (api.keys.isPageUp(event))   stepTo(0);
                else if (api.keys.isPageDown(event)) stepTo(count - 1);
            }
        }
    }

    // ── Manage (build 280) ───────────────────────────────────────────────
    // The theme's More options sheet (Global/OptionsSheet.qml, as on Home):
    // Add to Home / Remove from Home, Add to a group (a page of the groups,
    // ticked where the game is), and Steam trophies for a Steam-matched game.
    // (Pegasus X's metadata editor can't be opened from a theme: no Pegasus
    // X build offers a call for it, so it isn't here.)
    property string managePage: ""
    readonly property var manageItems: {
        var e = homeEpoch, g = game, a = [], i;
        if (!g) return a;
        if (managePage === "groups") {
            // (Build 373: Favorites is no longer a group; it became a group
            // of yours, listed below with the rest. Go-to games stays: it is
            // My games & apps' Games page.)
            a.push({ group: "list:goto", text: "Go-to games", icon: "../assets/images/icon_games.svg",   on: groupKeyHas("list:goto", g) });
            var own = ownGroupNamesAll();
            for (i = 0; i < own.length; i++) a.push({ group: "own:" + own[i], text: own[i], icon: "../assets/images/fluent/groups.svg", on: groupKeyHas("own:" + own[i], g) });
            return a;
        }
        var pinned = homePinned(shelfId(g)), full = !pinned && homePins.length >= homePinCap;
        a.push({ act: "pin", text: pinned ? "Unpin from Home" : full ? "Pin to Home (Home has " + homePinCap + " pins)" : "Pin to Home",
                 icon: "../assets/images/fluent/pin.svg" });
        // Favorites (build 495): toggles, and keeps the Favorites group in step.
        if (typeof g.favorite !== "undefined")
            a.push({ act: "fav", text: g.favorite ? "Remove from favorites" : "Add to favorites", icon: "../assets/images/fluent/heart_add.svg" });
        a.push({ act: "groups", text: "Move to a group", icon: "../assets/images/fluent/add.svg", sub: true });
        // Set to Home (build 378): the game's own row on Home, apart from the pins.
        var setOn = homeGameOn(shelfId(g));
        a.push({ act: "sethome", text: setOn ? "Remove from Home" : "Set to Home",
                 icon: "../assets/images/fluent/" + (setOn ? "subtract_circle.svg" : "home_add.svg") });
        if (steamAppId > 0) a.push({ act: "steam", text: "Steam trophies", icon: "../assets/images/fluent/steam.svg", rule: true });
        return a;
    }
    function openManage() { managePage = ""; playAccept(); manageSheet.show(); }
    function closeManage(quiet) {
        if (quiet !== true) playBack();
        manageSheet.open = false; managePage = "";
        content.focus = true;
    }
    function pickManage(it) {
        if (!it || !game) return;
        if (it.group) {
            var r = toggleGroupKey(it.group, game);
            if (r === "full") { playBack(); if (it.group.indexOf("own:") === 0) showNote(groupFullText); }   // (build 376: 40 a group)
            else playToggle();
            return;                                            // stays open: tick more
        }
        if (it.act === "groups") { playAccept(); managePage = "groups"; manageSheet.pick = 0; return; }
        if (it.act === "fav") { toggleGameFavorite(game); playToggle(); return; }   // stays open: the row says what changed
        if (it.act === "pin") {
            var res = toggleHomePin(shelfId(game));
            if (res === "full") playBack(); else playToggle();
            return;                                            // stays open: the row says what changed
        }
        if (it.act === "sethome") {
            var sr = setHomeGameFrom(game);                    // the eleventh: the make-room dialog over this
            if (sr !== "full") playToggle();
            return;                                            // stays open: the row says what changed
        }
        if (it.act === "steam") { closeManage(true); playAccept(); steamEntryScreen(steamAppId); return; }
    }
    OptionsSheet {
    id: manageSheet
        z: 40
        items: root.manageItems
        title: root.managePage === "groups" ? "Move to a group" : (game ? game.title : "")
        subtitle: root.managePage !== "" && game ? game.title : ""
        onPicked: root.pickManage(item)
        onBack: { if (root.managePage !== "") { playBack(); root.managePage = ""; pick = (game && typeof game.favorite !== "undefined") ? 2 : 1; } else root.closeManage(); }
        onClosed: root.closeManage()
    }

    // Helpbar buttons
    ListModel {
        id: gameviewHelpModel

        ListElement {
            name: "Back"
            button: "cancel"
        }
        ListElement {
            name: "Settings"
            button: "filters"
        }
        ListElement {
            name: "Select"
            button: "accept"
        }
    }
    
    onActiveFocusChanged: {
        if (activeFocus) {
            currentHelpbarModel = gameviewHelpModel;
            content.currentIndex = 0;
            content.focus = true;
            menu.currentIndex = 0;
            // Every visit starts in the normal view.
            detailsView = false;
            cardRow.toStart();
        } else {
            screenshot.opacity = 1;
        }
    }

    // (No status cluster: on Xbox the dashboard's header, with the clock,
    // is hidden while the card is up. Build 290.)

}
