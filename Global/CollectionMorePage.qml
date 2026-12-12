// XBSX-Experience – CollectionMorePage.qml
// A Home collection's More page (build 382, the console's "Show more": R08-
// R12; its look redone to the console's in build 384). Opened from the More
// tile at the end of a Home collection row; a full page over Home, built
// only while open (ShowcaseViewMenu hosts it). Flat near-black (#15181A).
//   - Header: the collection's name, small, top left; top right, the page's
//     two prompts: X FILTER, Menu QUICK ACTIONS.
//   - Hero, for the focused game: its title; pills (its stars from Pegasus's
//     rating, Favorite, age rating, players; then its genres); two lines of
//     its description; where the console shows a price, its system. Its
//     fanart top right (695 x 388).
//   - Every game in the collection below, six cards a line: its fanart with
//     its logo, over a caption strip with its system; the game tiles' focus
//     ring around the whole card. Only the grid takes focus.
//   - X: Filter and Sort, a panel from the right (LB / RB switch tabs).
//     Filter: only categories this collection has data for (Genre, Players,
//     Age rating from x-esrb, Release year, System). Sort: Relevance (the
//     collection's order), Release date: newest, Most played, Last played,
//     Rating, Title A-Z, Title Z-A. The focused game stays focused.
//   - Start: Quick actions for the focused game (build 388: Add to wishlist
//     gone; Auto-play video and Sound work, for the hero's preview video).
//   - B: back to Home, onto the More tile.
// Nothing here is Pegasus X-only.
import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../GameDetails"
import "../RetroAchievements" as RAx

FocusScope {
id: page

    property var search: null                        // the collection's list (Lists/*)
    property string title: ""
    property int count: 0                            // its games
    signal closed

    anchors.fill: parent

    // ── The games ─────────────────────────────────────────────────────────
    // Read once as the page opens (a short "Loading…" first), each as
    // { g, i } with i the collection's own order.
    property bool loading: true
    property var all: []
    property var shown: []
    Component.onCompleted: { forceActiveFocus(); Qt.callLater(load); }
    function load() {
        var a = [];
        for (var i = 0; i < count; i++) { var g = search ? search.currentGame(i) : null; if (g) a.push({ g: g, i: i }); }
        all = a;
        buildCats();
        apply();
        loading = false;
        console.log("[more] " + title + ": " + a.length + " games");
    }

    // ── Per-game data (all from what the theme already has) ──────────────
    function genresOf(g) {
        if (!g) return [];
        var l = g.genreList, out = [], i;
        if (l && l.length > 0) for (i = 0; i < l.length; i++) {
            var q = String(l[i]).split(/\s*[,\/;]\s*/);       // (build 384: "Action, Adventure" is two)
            for (var j = 0; j < q.length; j++) { var s = q[j].trim(); if (s !== "" && out.indexOf(s) < 0) out.push(s); }
        }
        else if (g.genre) { var p = String(g.genre).split(/\s*[,\/;]\s*/); for (i = 0; i < p.length; i++) if (p[i] !== "") out.push(p[i]); }
        return out;
    }
    function systemOf(g) { var c = gameSystemCollection(g, null); return c ? String(c.name || c.shortName || "") : ""; }
    // Its system's logo (build 385): the theme's (theme.qml systemLogoSource,
    // a collection's own logo first); an Android app the Android one, as on
    // the game tiles (tileSystemLogo).
    function sysLogoOf(g) {
        if (!g) return "";
        var src = (!onDesktop && isAppEntry(g)) ? "../assets/images/logospng/android.png" : (systemLogoSource(gameSystemCollection(g, null)) || "");
        return light ? logoOnLight(src) : src;               // (build 388: the caption is white on Light)
    }
    function esrbOf(g) {
        var k = String(g && g.extra ? cheevosData.extraValue(g.extra, "esrb") : "").trim().toUpperCase().replace(/\s+/g, " ");
        var map = { "EC": "EC", "EARLY CHILDHOOD": "EC", "E": "E", "EVERYONE": "E", "E10": "E10+", "E10+": "E10+", "EVERYONE 10+": "E10+",
                    "T": "T", "TEEN": "T", "M": "M", "MATURE": "M", "MATURE 17+": "M", "AO": "AO", "ADULTS ONLY": "AO",
                    "RP": "RP", "RATING PENDING": "RP", "KA": "K-A", "K-A": "K-A" };
        return map[k] || "";
    }
    // The Players split pill (build 388): the count, and Player / Players.
    function playerCount(g) { var n = g ? g.players : 0; return n > 0 ? n : 0; }
    // Developer and publisher (build 388): each once, the publisher left out
    // when it's the developer.
    function makersOf(g) {
        if (!g) return [];
        var d = String(g.developer || "").trim(), p = String(g.publisher || "").trim(), out = [];
        if (d !== "") out.push(d);
        if (p !== "" && p.toLowerCase() !== d.toLowerCase()) out.push(p);
        return out;
    }
    function playersOf(g) { var n = g ? g.players : 0; return n > 1 ? (n >= 4 ? "4+ players" : n + " players") : n === 1 ? "1 player" : ""; }
    function yearOf(g) { return g && g.releaseYear > 0 ? String(g.releaseYear) : ""; }
    // The line in place of a price (hero and captions): play time.
    function playLine(g) {
        var s = g ? Math.floor(g.playTime || 0) : 0;
        if (s <= 0) return "Not played yet";
        var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60);
        return "Played " + (h > 0 ? h + " h " + m + " min" : m > 0 ? m + " min" : "under a minute");
    }
    function artOf(g) {
        if (!g) return "";
        var f = fanartFor(g); if (f) return f;
        var a = g.assets;
        return (a.screenshots && a.screenshots.length ? a.screenshots[0] : "") || a.boxFront || a.tile || "";
    }
    function tileArt(g) {
        if (!g) return "";
        var a = g.assets;
        return a.boxFront || a.tile || a.poster || a.steam || a.logo || "";
    }

    // ── Filter and sort ───────────────────────────────────────────────────
    // cats: [{ key, name, values: [..] }], only with two or more values.
    property var cats: []
    property var picked: ({})                        // key -> { value: true }
    property int sortMode: 0
    readonly property var sortNames: ["Relevance", "Release date: newest", "Most played", "Last played", "Rating", "Title: A-Z", "Title: Z-A"]
    function valuesFor(key, g) {
        if (key === "genre")   return genresOf(g);
        if (key === "players") { var p = playersOf(g); return p ? [p] : []; }
        if (key === "age")     { var e = esrbOf(g); return e ? [e] : []; }
        if (key === "year")    { var y = yearOf(g); return y ? [y] : []; }
        if (key === "system")  { var s = systemOf(g); return s ? [s] : []; }
        return [];
    }
    function buildCats() {
        var defs = [["genre", "Genre"], ["players", "Players"], ["age", "Age rating"], ["year", "Release year"], ["system", "System"]], out = [];
        for (var d = 0; d < defs.length; d++) {
            var seen = {}, vals = [];
            for (var i = 0; i < all.length; i++) {
                var v = valuesFor(defs[d][0], all[i].g);
                for (var k = 0; k < v.length; k++) if (!seen[v[k]]) { seen[v[k]] = true; vals.push(v[k]); }
            }
            if (vals.length < 2) continue;                  // nothing to choose between: left out
            vals.sort(function(a, b) { return defs[d][0] === "year" ? (b < a ? -1 : 1) : a.localeCompare(b); });
            out.push({ key: defs[d][0], name: defs[d][1], values: vals });
        }
        cats = out;
    }
    // What's applied (build 387), in the panel's left side as chips: each
    // value picked, category by category, then a sort other than Relevance
    // (the collection's own order, the default: not counted).
    readonly property var chips: {
        var e = picked, r = [], i, j;
        for (i = 0; i < cats.length; i++) {
            var c = cats[i];
            for (j = 0; j < c.values.length; j++) if (isPicked(c.key, c.values[j])) r.push({ key: c.key, v: c.values[j], t: c.values[j] });
        }
        if (sortMode !== 0) r.push({ sort: true, t: sortNames[sortMode] });
        return r;
    }
    readonly property int appliedCount: chips.length
    function isPicked(key, v) { return !!(picked[key] && picked[key][v]); }
    function togglePick(key, v) {
        var p = {}; for (var k in picked) { p[k] = {}; for (var x in picked[k]) p[k][x] = picked[k][x]; }
        if (!p[key]) p[key] = {};
        p[key][v] = !p[key][v];
        picked = p; apply();
    }
    function clearAll() { picked = {}; sortMode = 0; apply(); }
    function clearCat(key) {
        var p = {}; for (var k in picked) if (k !== key) { p[k] = {}; for (var x in picked[k]) p[k][x] = picked[k][x]; }
        picked = p; apply();
    }
    function apply() {
        var keep = [], i, k;
        for (i = 0; i < all.length; i++) {
            var ok = true;
            for (k in picked) {
                var want = picked[k], any = false, has = false;
                for (var w in want) if (want[w]) { any = true; break; }
                if (!any) continue;
                var vals = valuesFor(k, all[i].g);
                for (var j = 0; j < vals.length; j++) if (want[vals[j]]) { has = true; break; }
                if (!has) { ok = false; break; }
            }
            if (ok) keep.push(all[i]);
        }
        var m = sortMode;
        function ts(d) { return d && !isNaN(d.getTime()) ? d.getTime() : 0; }
        keep.sort(function(a, b) {
            var ga = a.g, gb = b.g, r = 0;
            if (m === 1) r = (gb.releaseYear || 0) - (ga.releaseYear || 0) || ts(gb.release) - ts(ga.release);
            else if (m === 2) r = (gb.playTime || 0) - (ga.playTime || 0);
            else if (m === 3) r = ts(gb.lastPlayed) - ts(ga.lastPlayed);
            else if (m === 4) r = (gb.rating || 0) - (ga.rating || 0);
            else if (m === 5) r = String(ga.title).localeCompare(String(gb.title));
            else if (m === 6) r = String(gb.title).localeCompare(String(ga.title));
            return r !== 0 ? r : a.i - b.i;
        });
        // The same game stays focused if it's still shown (build 384), else
        // the first.
        var was = cur, at = 0;
        if (was) for (i = 0; i < keep.length; i++) if (keep[i].g === was) { at = i; break; }
        shown = keep;
        grid.currentIndex = keep.length > 0 ? at : -1;
        if (at === 0) grid.positionViewAtBeginning();
    }
    readonly property var cur: grid.currentIndex >= 0 && grid.currentIndex < shown.length ? shown[grid.currentIndex].g : null
    // No results (build 387, ref 04): the filters left nothing. RESET FILTERS
    // takes the focus (A, Enter, a tap or a click clears them all; the
    // first card is focused). Behind it, the page's own default background
    // (build 391; 387 showed Home's custom / Dynamic background here).
    readonly property bool noResults: !loading && all.length > 0 && shown.length === 0
    // Build 391: the console's More games background (refs 01-06) whenever
    // the focused game's blurred fan art isn't showing, on Light too, as the
    // console (it has no light version). Over it the header, title, text,
    // pills and prompts take the dark palette; over fan art on Light, the
    // light one as before. The cards keep theirs.
    readonly property bool fanartOn: !noResults && ((bgA.item !== null && bgA.item.front && bgA.item.ready)
                                                    || (bgB.item !== null && bgB.item.front && bgB.item.ready))
    readonly property bool defaultBg: !fanartOn
    readonly property bool hLight: light && fanartOn                      // the hero's palette
    readonly property color hInk: hLight ? "#101010" : "#FFFFFF"
    readonly property color hInkDim: hLight ? "#4A4A4A" : "#C8C8C8"
    readonly property color hPillBg: hLight ? "#E1E4E5" : "#111516"
    readonly property color hLineCol: hLight ? "#9E9E9E" : Qt.rgba(1, 1, 1, 0.22)
    readonly property color chromeInk: hInk                                // the header, prompts and No results text
    function resetFilters() { playAccept(); clearAll(); grid.forceActiveFocus(); }
    // The game the hero and the background show (build 385): the focused
    // one, but only once a swipe has come to rest (a flick runs the focus
    // over many cards: no art loads or blurs for the ones it passes).
    property var heroG: null
    onCurChanged: if (!grid.moving) heroG = cur

    // Focus back on the page (build 384): onto what was focused, the panel,
    // Quick actions or the grid (its card is kept: currentIndex). Home calls
    // this when it gets focus back with the page up (a game's details closed).
    function restoreFocus() {
        if (quickOpen) quick.forceActiveFocus();
        else if (panelOpen) panel.forceActiveFocus();
        else grid.forceActiveFocus();
    }
    // ── Keys ──────────────────────────────────────────────────────────────
    function backPress() {
        if (quickOpen) { closeQuick(); return; }
        if (panelOpen) { closePanel(); return; }
        playBack(); closed();
    }
    Keys.onPressed: {
        if (event.isAutoRepeat && !(event.key === Qt.Key_Up || event.key === Qt.Key_Down || event.key === Qt.Key_Left || event.key === Qt.Key_Right)) return;
        if (api.keys.isCancel(event)) { event.accepted = true; backPress(); return; }
        if (loading) { event.accepted = true; return; }
        if (api.keys.isDetails(event)) { event.accepted = true; openPanel(); return; }
        if (event.key === 1048587) { event.accepted = true; openQuick(); return; }
        if (api.keys.isAccept(event)) { event.accepted = true; if (cur) { playAccept(); openGame(cur); } else if (noResults) resetFilters(); return; }
        // Select (the Guide) goes on to the theme, as on every other page
        // (build 385: it was kept here, so the Guide couldn't open over it).
        if (appDrawerKeys.indexOf(event.key) >= 0) return;
        // Everything else stays on this page (Home's keys don't run under it).
        if (event.key !== Qt.Key_Up && event.key !== Qt.Key_Down && event.key !== Qt.Key_Left && event.key !== Qt.Key_Right) event.accepted = true;
    }

    // ── The page (build 384: the console's look, R08, R12) ────────────────
    // Sizes are the console's at 1920 x 1080, scaled by the screen's width
    // (sx); text the same, times the theme's text size (fx).
    function sx(px) { return px * page.width / 1920; }
    readonly property real textMul: vpx(20) > 0 ? fpx(20) / vpx(20) : 1
    function fx(px) { return sx(px) * textMul; }
    readonly property bool light: menuPal.light
    readonly property color ink: light ? "#101010" : "#FFFFFF"
    readonly property color inkDim: light ? "#4A4A4A" : "#C8C8C8"          // the description
    readonly property color cardBg: light ? "#FFFFFF" : "#262A2C"
    readonly property color pillBg: light ? "#E1E4E5" : "#111516"
    // The pills' and the applied chips' outline (build 387, the console's,
    // ref 05): thin, 1.5 px at 1080p (never under 1), white at 22 % on Dark
    // (over the pill it reads about #464646, as the console's measures), the
    // light palette's #9E9E9E on Light. A plain border, nothing drawn over.
    readonly property real lineW: Math.max(1, sx(1.5))
    readonly property color lineCol: light ? "#9E9E9E" : Qt.rgba(1, 1, 1, 0.22)
    // The art a tile and the hero use: fanart (theme.qml fanartFor, with
    // the screenshot fallback), else the first screenshot; never box art.
    function fanOf(g) {
        if (!g) return "";
        var f = fanartFor(g); if (f) return f;
        var a = g.assets;
        return (a.screenshots && a.screenshots.length ? a.screenshots[0] : "") || "";
    }
    // The logo on it: the game tiles' rule (Global/DynamicGridItem.qml).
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
    // ── The default background (build 391, refs 01-06): the console's More
    // games background, when the focused game has no fan art and always on
    // No results; never Home's custom or Dynamic background. Two native
    // gradients (no Canvas, no shader): teal on the left to muted purple on
    // the right along the middle (sampled #0B2E34, #19262C, #22202E), darker
    // along the top, darkest top left, a little bluer along the bottom.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#0B2E34" }
            GradientStop { position: 0.5; color: "#19262C" }
            GradientStop { position: 1.0; color: "#22202E" }
        }
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0;  color: Qt.rgba(0, 0.06, 0.03, 0.32) }
            GradientStop { position: 0.42; color: Qt.rgba(0, 0, 0, 0) }
            GradientStop { position: 1.0;  color: Qt.rgba(0.02, 0.07, 0.2, 0.22) }
        }
    }
    // Top left, darker still (#051512 against #0B2E34 below it).
    Rectangle {
        width: parent.width * 0.45; height: parent.height * 0.4
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.32) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0) }
        }
    }
    // The moving triangles and streaks over it: plain Images, animated on
    // x, y, rotation and opacity only (no layer, shader or blur, no timers or
    // per-frame script). Built only while the default background shows (the
    // Loader unloads under fan art and goes with the page), and paused when
    // the page is hidden or under a game card, when the app isn't active (a
    // game running) and while a preview video plays. Each piece fades in,
    // drifts down and left (or slides along its slant), turns, fades out and
    // starts again while unseen, each on its own 20-30 s, so no loop shows.
    // The art (build 391 left two empty slots; build 401: supplied, in
    // assets/images/). With either source "", nothing is built or animated:
    //   assets/images/triangle.png  56 x 56, transparent, a thin
    //     triangle outline, 4 px stroke (2 px at 1080p), #C8D4E0, opaque
    //   assets/images/streak.png    500 x 4, transparent, a white
    //     line, soft ends (fading over the last 15-20 % each side)
    readonly property string triSrc: "../assets/images/triangle.png"
    readonly property string streakSrc: "../assets/images/streak.png"
    readonly property bool mbgLive: page.visible && !cardOverHome && Qt.application.state === Qt.ApplicationActive && !rowPreviewPlaying
    function rnd(i, k) { var v = Math.sin(i * 12.9898 + k * 78.233) * 43758.5453; return v - Math.floor(v); }
    Loader {
        anchors.fill: parent
        active: page.defaultBg && (page.triSrc !== "" || page.streakSrc !== "")
        sourceComponent: Item {
            Repeater {
                model: page.triSrc !== "" ? 14 : 0
                delegate: Image {
                id: tri
                    // spread over the screen (a grid with a jitter), each its own pace
                    readonly property real x0: page.width * ((index % 5) / 5 + page.rnd(index, 1) * 0.2) + page.sx(260)
                    readonly property real y0: page.height * (Math.floor(index / 5) / 3 + page.rnd(index, 2) * 0.33) - page.sx(140)
                    readonly property int dur: 20000 + Math.round(page.rnd(index, 3) * 10000)
                    readonly property real dx: -page.sx(9) * dur / 1000      // about 9 px/s left
                    readonly property real dy: page.sx(6) * dur / 1000       // about 6 px/s down
                    readonly property real r0: page.rnd(index, 4) * 360
                    readonly property real turn: (page.rnd(index, 5) > 0.5 ? 1 : -1) * (40 + page.rnd(index, 6) * 50)
                    readonly property real a: 0.35 + page.rnd(index, 7) * 0.15
                    readonly property real p: page.rnd(index, 8)               // where in its run it starts
                    source: page.triSrc
                    width: page.sx(22 + page.rnd(index, 9) * 8); height: width
                    sourceSize: Qt.size(56, 56); smooth: true; asynchronous: true
                    x: x0; y: y0; rotation: r0; opacity: 0
                    SequentialAnimation {
                        running: true; paused: !page.mbgLive
                        // the first run starts part way through, so the screen isn't empty at first
                        ParallelAnimation {
                            NumberAnimation { target: tri; property: "x"; from: tri.x0 + tri.dx * tri.p; to: tri.x0 + tri.dx; duration: tri.dur * (1 - tri.p) }
                            NumberAnimation { target: tri; property: "y"; from: tri.y0 + tri.dy * tri.p; to: tri.y0 + tri.dy; duration: tri.dur * (1 - tri.p) }
                            NumberAnimation { target: tri; property: "rotation"; from: tri.r0 + tri.turn * tri.p; to: tri.r0 + tri.turn; duration: tri.dur * (1 - tri.p) }
                            SequentialAnimation {
                                PropertyAction { target: tri; property: "opacity"; value: tri.a }
                                PauseAnimation { duration: Math.max(0, tri.dur * (0.85 - tri.p)) }
                                NumberAnimation { target: tri; property: "opacity"; to: 0; duration: tri.dur * Math.min(0.15, 1 - tri.p) }
                            }
                        }
                        ParallelAnimation {
                            loops: Animation.Infinite
                            NumberAnimation { target: tri; property: "x"; from: tri.x0; to: tri.x0 + tri.dx; duration: tri.dur }
                            NumberAnimation { target: tri; property: "y"; from: tri.y0; to: tri.y0 + tri.dy; duration: tri.dur }
                            NumberAnimation { target: tri; property: "rotation"; from: tri.r0; to: tri.r0 + tri.turn; duration: tri.dur }
                            SequentialAnimation {
                                NumberAnimation { target: tri; property: "opacity"; from: 0; to: tri.a; duration: tri.dur * 0.15 }
                                PauseAnimation { duration: tri.dur * 0.7 }
                                NumberAnimation { target: tri; property: "opacity"; to: 0; duration: tri.dur * 0.15 }
                            }
                        }
                    }
                }
            }
            Repeater {
                model: page.streakSrc !== "" ? 9 : 0
                delegate: Image {
                id: stk
                    readonly property real ang: -(25 + page.rnd(index, 11) * 5)          // rising left to right
                    readonly property real len: page.sx(100 + page.rnd(index, 12) * 150)
                    readonly property real x0: page.width * ((index % 3) / 3 + page.rnd(index, 13) * 0.3)
                    readonly property real y0: page.height * (Math.floor(index / 3) / 3 + page.rnd(index, 14) * 0.3)
                    readonly property int dur: 20000 + Math.round(page.rnd(index, 15) * 10000)
                    readonly property real run: page.sx(220)                              // how far it slides along its slant
                    readonly property real ux: Math.cos(ang * Math.PI / 180)
                    readonly property real uy: Math.sin(ang * Math.PI / 180)
                    readonly property real a: 0.2 + page.rnd(index, 16) * 0.15
                    readonly property real p: page.rnd(index, 17)
                    source: page.streakSrc
                    width: len; height: Math.max(1, page.sx(1 + page.rnd(index, 18)))
                    sourceSize: Qt.size(500, 4); smooth: true; asynchronous: true
                    rotation: ang; x: x0; y: y0; opacity: 0
                    SequentialAnimation {
                        running: true; paused: !page.mbgLive
                        ParallelAnimation {
                            NumberAnimation { target: stk; property: "x"; from: stk.x0 - stk.ux * stk.run * stk.p; to: stk.x0 - stk.ux * stk.run; duration: stk.dur * (1 - stk.p) }
                            NumberAnimation { target: stk; property: "y"; from: stk.y0 - stk.uy * stk.run * stk.p; to: stk.y0 - stk.uy * stk.run; duration: stk.dur * (1 - stk.p) }
                            SequentialAnimation {
                                NumberAnimation { target: stk; property: "opacity"; from: 0; to: stk.a; duration: stk.dur * Math.min(0.3, 1 - stk.p) }
                                PauseAnimation { duration: Math.max(0, stk.dur * (0.6 - stk.p)) }
                                NumberAnimation { target: stk; property: "opacity"; to: 0; duration: stk.dur * Math.min(0.3, 1 - stk.p) }
                            }
                        }
                        ParallelAnimation {
                            loops: Animation.Infinite
                            NumberAnimation { target: stk; property: "x"; from: stk.x0; to: stk.x0 - stk.ux * stk.run; duration: stk.dur }
                            NumberAnimation { target: stk; property: "y"; from: stk.y0; to: stk.y0 - stk.uy * stk.run; duration: stk.dur }
                            SequentialAnimation {
                                NumberAnimation { target: stk; property: "opacity"; from: 0; to: stk.a; duration: stk.dur * 0.3 }
                                PauseAnimation { duration: stk.dur * 0.4 }
                                NumberAnimation { target: stk; property: "opacity"; to: 0; duration: stk.dur * 0.3 }
                            }
                        }
                    }
                }
            }
        }
    }
    // ── Background (build 385, MR03-MR05): the focused game's fanart, heavily
    // blurred and darkened; a short crossfade when it changes; the flat
    // colour above when the game has none. Cheap by design: the art is
    // decoded small (bgW x bgH), blurred ONCE at that size (cached: true, so
    // the blur isn't redrawn every frame) and drawn scaled up; a new picture
    // is only asked for 180 ms after focus settles, never mid-swipe or while
    // a held D-pad is running over the cards.
    readonly property int bgW: 192
    readonly property int bgH: 108
    property int bgFront: 0                       // which layer is showing
    property string bgWant: ""
    function bgSet() {
        var src = page.heroG ? (fanartFor(page.heroG) || "") : "";
        if (src === bgWant) return;
        bgWant = src;
        var back = bgFront === 0 ? bgB : bgA;
        back.src = src;                           // "" fades the art out to the flat colour
        if (src === "" || (back.item && back.item.ready)) bgFlip();   // (nothing to wait for)
    }
    function bgFlip() { bgFront = bgFront === 0 ? 1 : 0; }
    onHeroGChanged: bgTimer.restart()
    Timer { id: bgTimer; interval: 180; onTriggered: { if (grid.moving) restart(); else page.bgSet(); } }
    Component {
    id: bgLayerC
        Item {
        id: lay
            property string src: ""
            property bool front: false
            readonly property bool ready: src !== "" && img.status === Image.Ready
            anchors.fill: parent
            opacity: front && ready ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: animMs(300); easing.type: Easing.InOutQuad } }
            onReadyChanged: if (ready && !front) page.bgFlip()
            Item {
            id: small
                width: page.bgW; height: page.bgH
                transformOrigin: Item.TopLeft
                scale: Math.max(lay.width / page.bgW, lay.height / page.bgH)
                Image {
                id: img
                    anchors.fill: parent
                    source: lay.src
                    sourceSize: Qt.size(page.bgW, page.bgH)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: false
                    // (a picture that won't load: the flat colour, not the last game's)
                    onStatusChanged: if (status === Image.Error && !lay.front && lay.src !== "") page.bgFlip()
                }
                FastBlur { anchors.fill: parent; source: img; radius: 32; cached: true; transparentBorder: false }
            }
            // Darkened so the text stays readable (MR03: about 55 %).
            Rectangle { anchors.fill: parent; color: page.light ? "#E9EBEC" : "#000000"; opacity: page.light ? 0.7 : 0.55 }
        }
    }
    Loader { id: bgA; anchors.fill: parent; sourceComponent: bgLayerC; visible: !page.noResults
             property string src: ""; onSrcChanged: if (item) item.src = src
             onLoaded: { item.src = src; item.front = Qt.binding(function() { return page.bgFront === 0; }); } }
    Loader { id: bgB; anchors.fill: parent; sourceComponent: bgLayerC; visible: !page.noResults
             property string src: ""; onSrcChanged: if (item) item.src = src
             onLoaded: { item.src = src; item.front = Qt.binding(function() { return page.bgFront === 1; }); } }
    Item {
    id: content
        anchors.fill: parent
        layer.enabled: page.quickOpen
        layer.effect: FastBlur { radius: 40 }

        // Baselines at the console's (y at 1080p): name 73-74, title 160.
        Item { id: headerBase; y: page.sx(74) }
        Text {
        id: header
            x: page.sx(108)
            anchors.baseline: headerBase.top
            text: page.title
            color: page.chromeInk; font.family: subtitleFont.name; font.pixelSize: page.fx(30); font.bold: true
        }
        // The page's prompts (Home has no prompt bar): X FILTER, Menu QUICK
        // ACTIONS, right edge 1813.
        Row {
            anchors { right: parent.right; rightMargin: page.width - page.sx(1813) }
            y: page.sx(52)
            spacing: page.sx(26)
            visible: !page.loading
            Repeater {
                model: [{ b: "2", t: "FILTER", a: "filter" }, { b: "11", t: "QUICK ACTIONS", a: "quick" }]
                delegate: Item {
                    // (No results: only FILTER, as the console; there's no game for Quick actions.)
                    visible: !(page.noResults && modelData.a === "quick")
                    width: visible ? promptRow.width : 0; height: promptRow.height
                    Row {
                    id: promptRow
                        spacing: page.sx(10)
                        Image { width: page.sx(24); height: width; anchors.verticalCenter: parent.verticalCenter
                                source: "../assets/images/controller/" + modelData.b + ".png"
                                sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2)); smooth: true
                                // (the theme's glyphs, as its prompt bar; Menu's is white: dark in Light)
                                layer.enabled: page.hLight && modelData.b === "11"; layer.effect: ColorOverlay { color: page.hInk } }
                        // FILTER (N): what's applied (build 387).
                        Text { anchors.verticalCenter: parent.verticalCenter
                               text: modelData.a === "filter" && page.appliedCount > 0 ? modelData.t + " (" + page.appliedCount + ")" : modelData.t
                               color: page.chromeInk; font.family: subtitleFont.name; font.pixelSize: page.fx(24); font.bold: true }
                    }
                    MouseArea { anchors.fill: parent
                                onClicked: { if (modelData.a === "filter") page.openPanel(); else page.openQuick(); } }
                }
            }
        }

        // ── Hero ──────────────────────────────────────────────────────────
        // The art: 695 x 388 at (1122, 100), its fanart cropped to fill; the
        // logo over it only when there's no fanart.
        Rectangle {
        id: heroArt
            x: page.sx(1122); y: page.sx(100)
            width: page.sx(695); height: page.sx(388)
            radius: vpx(6)
            color: page.cardBg
            visible: !page.loading && !!page.heroG
            Image {
            id: heroImg
                anchors.fill: parent
                visible: heroFx.failed
                source: page.heroG ? page.fanOf(page.heroG) : ""
                sourceSize: Qt.size(Math.ceil(width), Math.ceil(height))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            RoundedArt { id: heroFx; anchors.fill: parent; source: heroImg; crop: true; radius: heroArt.radius
                         visible: !failed && heroImg.status === Image.Ready }
            // Build 388: with Auto-play video on (Quick actions), the focused
            // game's preview video over its art: the theme's own tile preview
            // (Global/ItemHighlight.qml), one here, so one video at a time. It
            // waits for focus to settle (none mid-swipe), stops when focus
            // moves on, when Quick actions, the panel, a game card or the
            // Guide take over (the grid loses focus), and when the page closes.
            ItemHighlight {
                anchors.fill: parent
                game: page.heroG
                selected: page.moreVideo && grid.activeFocus && !!page.heroG
                racing: grid.moving
                ownScreen: "showcasescreen"
                playVideo: page.moreVideo
                allowAudio: page.moreSound
            }
            Image {
                visible: heroImg.source == "" || heroImg.status === Image.Error
                anchors { fill: parent; margins: parent.width / 6 }
                source: visible && page.heroG ? page.logoOf(page.heroG) : ""
                sourceSize: Qt.size(400, 300)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }
        Item {
        id: hero
            x: page.sx(108)
            width: heroArt.x - x - page.sx(32); height: parent.height
            visible: !page.loading && !!page.heroG
            Item { id: titleBase; y: page.sx(160) }
            Text {
            id: heroTitle
                width: parent.width; elide: Text.ElideRight
                anchors.baseline: titleBase.top
                text: page.heroG ? page.heroG.title : ""
                color: page.hInk; font.family: bodyFont.name; font.pixelSize: page.fx(45)
            }
            // Pills (188 down, 47 tall, 16 apart): the rating, Favorite, the
            // age rating and players; then the genres, round-ended.
            Column {
            id: pills
                y: page.sx(188); width: parent.width
                spacing: page.sx(17)
                Flow {
                    width: parent.width; spacing: page.sx(16)
                    visible: (page.heroG && page.heroG.rating > 0) || pillRep.count > 0
                    // The rating: five stars (Pegasus's rating; a part-filled
                    // star for the remainder). No review count: Pegasus has none.
                    Rectangle {
                        visible: page.heroG && page.heroG.rating > 0
                        width: visible ? starRow.width + page.sx(26) : 0; height: page.sx(47)
                        radius: page.sx(6); color: page.hPillBg
                        border.width: page.lineW; border.color: page.hLineCol
                        Row {
                        id: starRow
                            anchors.centerIn: parent
                            spacing: page.sx(3)
                            Repeater {
                                model: 5
                                delegate: Item {
                                    readonly property real fill: page.heroG ? Math.max(0, Math.min(1, page.heroG.rating * 5 - index)) : 0
                                    width: page.sx(21); height: width
                                    Image { anchors.fill: parent; source: "../assets/images/fluent/star_outline.svg"
                                            sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2)); smooth: true
                                            layer.enabled: page.hLight; layer.effect: ColorOverlay { color: page.hInk } }
                                    Item {
                                        width: parent.width * (parent.fill >= 0.75 ? 1 : parent.fill >= 0.25 ? 0.5 : 0)
                                        height: parent.height; clip: true
                                        Image { width: page.sx(21); height: width; source: "../assets/images/fluent/star_filled.svg"
                                                sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2)); smooth: true
                                                layer.enabled: page.hLight; layer.effect: ColorOverlay { color: page.hInk } }
                                    }
                                }
                            }
                        }
                    }
                    Repeater {
                    id: pillRep
                        model: {
                            var g = page.heroG; if (!g) return [];
                            var p = [], e = esrbOf(g);
                            if (g.favorite) p.push("FAVORITE");
                            if (e) p.push("ESRB " + e);
                            return p;                    // (build 388: players has its own pill, below)
                        }
                        delegate: Rectangle {
                            height: page.sx(47); width: pillT.implicitWidth + page.sx(28)
                            radius: page.sx(6); color: page.hPillBg
                            border.width: page.lineW; border.color: page.hLineCol
                            Text { id: pillT; anchors.centerIn: parent; text: modelData
                                   color: page.hInk; font.family: subtitleFont.name; font.pixelSize: page.fx(23); font.bold: true }
                        }
                    }
                }
                // Build 388: under the stars, the Players split pill (the console's
                // BUNDLE pill, ref 05: the count in a grey part where its icon
                // is, Player / Players in the black part where its word is),
                // then the developer and the publisher.
                Flow {
                    width: parent.width; spacing: page.sx(16)
                    visible: plPill.n > 0 || makerRep.count > 0
                    Rectangle {
                    id: plPill
                        readonly property int n: page.playerCount(page.heroG)
                        visible: n > 0
                        width: visible ? plNum.width + plWord.implicitWidth + page.sx(28) + page.lineW : 0
                        height: page.sx(47)
                        radius: page.sx(6)
                        color: page.hLight ? "#FFFFFF" : "#111214"           // the black part (Light: the palette's card)
                        border.width: page.lineW; border.color: page.hLineCol
                        // The grey part: rounded on the left only (its right
                        // corners squared by a plain block), inside the outline.
                        Rectangle {
                        id: plNum
                            x: page.lineW; y: page.lineW
                            width: Math.max(Math.round(page.sx(58)), plNumT.implicitWidth + page.sx(28))
                            height: parent.height - page.lineW * 2
                            radius: Math.max(0, parent.radius - page.lineW)
                            color: page.hLight ? "#DCDCDC" : "#424248"           // (Light: the palette's plate)
                            Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: parent.radius; color: parent.color }
                            Text { id: plNumT; anchors.centerIn: parent; text: plPill.n
                                   color: page.hInk; font.family: subtitleFont.name; font.pixelSize: page.fx(23); font.bold: true }
                        }
                        Text {
                        id: plWord
                            anchors { left: plNum.right; leftMargin: page.sx(14); verticalCenter: parent.verticalCenter }
                            text: plPill.n === 1 ? "PLAYER" : "PLAYERS"
                            color: page.hInk; font.family: subtitleFont.name; font.pixelSize: page.fx(23); font.bold: true
                        }
                    }
                    Repeater {
                    id: makerRep
                        model: page.makersOf(page.heroG)
                        delegate: Rectangle {
                            height: page.sx(47); width: Math.min(makerT.implicitWidth, page.sx(360)) + page.sx(28)
                            radius: page.sx(6); color: page.hPillBg
                            border.width: page.lineW; border.color: page.hLineCol
                            Text { id: makerT; anchors.centerIn: parent; width: Math.min(implicitWidth, page.sx(360)); elide: Text.ElideRight
                                   text: String(modelData).toUpperCase()
                                   color: page.hInk; font.family: subtitleFont.name; font.pixelSize: page.fx(23); font.bold: true }
                        }
                    }
                }
                // The genres, the console's second row.
                Flow {
                    width: parent.width; spacing: page.sx(16)
                    visible: genreRep.count > 0
                    Repeater {
                    id: genreRep
                        model: page.heroG ? genresOf(page.heroG).slice(0, 4) : []
                        delegate: Rectangle {
                            height: page.sx(47); width: genreT.implicitWidth + page.sx(36); radius: height / 2
                            color: page.hPillBg; border.width: page.lineW; border.color: page.hLineCol
                            Text { id: genreT; anchors.centerIn: parent; text: String(modelData).toUpperCase()
                                   color: page.hInk; font.family: subtitleFont.name; font.pixelSize: page.fx(23); font.bold: true }
                        }
                    }
                }
            }
            // Two lines of the description (first baseline 76 under the pills,
            // 37 apart), then where the console shows the price, the system.
            Item { id: descBase; y: pills.y + pills.height + page.sx(76) }
            Text {
            id: desc
                width: parent.width
                y: descBase.y - page.sx(37) * 0.7          // (its first baseline on descBase)
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                lineHeightMode: Text.FixedHeight; lineHeight: page.sx(37)
                text: page.heroG ? String(page.heroG.description || page.heroG.summary || "").replace(/\s+/g, " ").trim() : ""
                visible: text !== ""
                color: page.hInkDim; font.family: bodyFont.name; font.pixelSize: page.fx(24)
            }
        }

        // ── Grid (R08, R12) ───────────────────────────────────────────────
        // Six cards a line: 257 wide (a 257 x 258 art area over a 96 px
        // caption strip), first at x 109, 291 apart, 34 between rows; the
        // first line's art at y 580. The grid reaches `ring` past the cards
        // so the focus ring and its glow aren't clipped.
        readonly property real cardW: page.sx(257)
        readonly property real artH: page.sx(258)
        readonly property real capH: page.sx(96)
        readonly property real ring: page.sx(16)
        GridView {
        id: grid
            x: page.sx(109) - content.ring; y: page.sx(580) - content.ring
            width: page.sx(291) * 6 + content.ring * 2; height: parent.height - y
            cellWidth: page.sx(291)
            cellHeight: content.artH + content.capH + page.sx(34)
            clip: true
            focus: !page.panelOpen && !page.quickOpen
            // Build 385: a swipe scrolls it, at the normal flick speed. The
            // range mode keeps focus on a line in view, so after a swipe the
            // D-pad carries on from what's on screen; a tap still focuses,
            // and opens the focused card, like A.
            interactive: !page.panelOpen && !page.quickOpen
            boundsBehavior: Flickable.StopAtBounds
            onMovingChanged: if (!moving) page.heroG = page.cur
            model: page.loading ? 0 : page.shown.length
            keyNavigationWraps: false
            leftMargin: content.ring; topMargin: content.ring; bottomMargin: page.sx(40)
            // The focused line at the top of the grid's place (the next one
            // peeks in under it, as R08).
            highlightRangeMode: GridView.StrictlyEnforceRange
            preferredHighlightBegin: content.ring; preferredHighlightEnd: content.ring + cellHeight
            highlightMoveDuration: animMs(200)
            cacheBuffer: cellHeight * 2
            // Left / Right stop at the line's ends; Up from the top line stays;
            // Down keeps the column, or into a shorter last line, its last card.
            Keys.onLeftPressed:  { if (currentIndex % 6 > 0) { currentIndex--; playNav(); } }
            Keys.onRightPressed: { if (currentIndex % 6 < 5 && currentIndex < count - 1) { currentIndex++; playNav(); } }
            Keys.onUpPressed:    { if (currentIndex >= 6) { currentIndex -= 6; playNav(); } }
            Keys.onDownPressed:  { if (currentIndex + 6 < count) { currentIndex += 6; playNav(); }
                                   else if (Math.floor(currentIndex / 6) < Math.floor((count - 1) / 6)) { currentIndex = count - 1; playNav(); } }
            delegate: Item {
            id: tile
                readonly property var g: page.shown[index] ? page.shown[index].g : null
                readonly property bool hot: GridView.isCurrentItem && grid.activeFocus
                width: grid.cellWidth; height: grid.cellHeight
                Rectangle {
                id: card
                    width: content.cardW; height: content.artH + content.capH
                    radius: vpx(6)                               // the game tiles' corner
                    color: page.cardBg
                    // The art: its fanart cropped to fill, rounded on top (the
                    // rounding below falls under the clip), the logo centred.
                    Item {
                    id: artBox
                        width: parent.width; height: content.artH
                        clip: true
                        Image {
                        id: art
                            width: parent.width; height: content.artH + card.radius
                            visible: artFx.failed
                            source: page.fanOf(tile.g)
                            sourceSize: Qt.size(Math.ceil(width * 1.2), Math.ceil(height * 1.2))
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        RoundedArt { id: artFx; anchors.fill: art; source: art; crop: true; radius: card.radius
                                     visible: !failed && art.status === Image.Ready }
                        Image {
                        id: logo
                            anchors { fill: parent; margins: parent.width / 10 }
                            source: page.logoOf(tile.g)
                            sourceSize: Qt.size(240, 180)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true; smooth: true
                        }
                        // No logo: the title, as the game tiles do.
                        Text {
                            visible: logo.status !== Image.Ready
                            anchors { fill: parent; margins: page.sx(16) }
                            text: tile.g ? tile.g.title : ""
                            wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                            color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: page.fx(27); font.bold: true
                            style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.35)
                        }
                    }
                    // The caption: where the console shows the price, the game's
                    // system logo (build 385; the theme's own, theme.qml
                    // systemLogoSource), 19 px in, centred. A system with no
                    // logo keeps its name (white, bold).
                    // Build 388: every logo the same visual size, about the Genesis
                    // logo's (138 x 34 at 1080p): scaled to that area whatever
                    // its shape (at most 52 tall, and the caption's width less
                    // 19 a side), centred, so wide and tall logos look even.
                    Image {
                    id: capLogo
                        readonly property real ar: implicitHeight > 0 ? implicitWidth / implicitHeight : 4
                        readonly property real fitH: Math.min(page.sx(52), Math.sqrt(page.sx(138) * page.sx(34) / ar), (card.width - page.sx(38)) / ar)
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: capText.verticalCenter }
                        height: Math.round(fitH)
                        width: status === Image.Ready ? Math.round(fitH * ar) : 0
                        source: page.sysLogoOf(tile.g)
                        sourceSize.height: Math.ceil(page.sx(52) * 2)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true; smooth: true
                        visible: status === Image.Ready
                    }
                    Text {
                    id: capText
                        anchors { left: parent.left; leftMargin: page.sx(19); right: parent.right; rightMargin: page.sx(19); bottom: parent.bottom }
                        height: content.capH; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        visible: capLogo.status === Image.Error || capLogo.source == ""
                        text: tile.g ? systemOf(tile.g) : ""
                        color: page.ink; font.family: subtitleFont.name; font.pixelSize: page.fx(28); font.bold: true
                    }
                }
                // The game tiles' focus ring, around the whole card (art and
                // caption): anchors.fill, so it reaches past the card.
                FocusFrame { anchors.fill: card; visible: tile.hot; artRadius: card.radius }
                MouseArea {
                    anchors.fill: card
                    onClicked: { if (tile.hot) { playAccept(); openGame(tile.g); } else { grid.currentIndex = index; grid.forceActiveFocus(); playNav(); } }
                }
            }
        }
        // The mouse wheel (build 385): a line a notch, anywhere on the page, as
        // the D-pad moves (Global/WheelNav.qml: the focus moves, so the two
        // never drift apart). A sibling of the grid, never a child.
        WheelNav {
            anchors.fill: parent
            view: grid
            columns: 6
            active: !page.panelOpen && !page.quickOpen && !page.loading
            onStepped: function(quiet) { if (!quiet) playNav(); }
        }
        // ── No results (build 387, ref 04) ────────────────────────────────
        // "No results.", the line under it and RESET FILTERS where the title
        // and pills are; a "?" where the hero art is (a font character); six
        // empty cards where the first line is. Only the button takes focus
        // (the grid keeps it: A and Enter reach the page, which resets).
        readonly property color nrFill: Qt.rgba(1, 1, 1, 0.18)        // (build 391: always over the dark default)
        Item {
        id: noRes
            visible: page.noResults
            anchors.fill: parent
            Rectangle {
                x: page.sx(1122); y: page.sx(100)
                width: page.sx(695); height: page.sx(388)
                radius: vpx(6); color: content.nrFill
                Text { anchors.centerIn: parent; text: "?"; color: page.chromeInk; opacity: 0.9
                       font.family: bodyFont.name; font.pixelSize: page.fx(220) }
            }
            Repeater {
                model: 6
                delegate: Rectangle {
                    x: page.sx(109) + index * page.sx(291); y: page.sx(580)
                    width: content.cardW; height: content.artH + content.capH
                    radius: vpx(6); color: content.nrFill
                }
            }
            Item {
                x: page.sx(108)
                width: page.sx(1122) - x - page.sx(32); height: parent.height
                Item { id: nrBase; y: page.sx(160) }
                Text {
                id: nrTitle
                    anchors.baseline: nrBase.top
                    text: "No results."
                    color: page.chromeInk; font.family: bodyFont.name; font.pixelSize: page.fx(45)
                }
                Text {
                id: nrLine
                    y: nrBase.y + page.sx(22)
                    width: parent.width; wrapMode: Text.WordWrap
                    text: "Looks like the filters you applied didn't return any results. Try being less restrictive or resetting them."
                    color: page.chromeInk; opacity: 0.9; font.family: bodyFont.name; font.pixelSize: page.fx(24)
                }
                Rectangle {
                id: resetBtn
                    readonly property bool hot: page.noResults && grid.activeFocus
                    y: nrLine.y + nrLine.height + page.sx(34)
                    width: resetT.implicitWidth + page.sx(56); height: page.sx(56)
                    radius: vpx(4)
                    color: "#3A3A3A"
                    Text { id: resetT; anchors.centerIn: parent; text: "RESET FILTERS"
                           color: "#FFFFFF"
                           font.family: subtitleFont.name; font.pixelSize: page.fx(22); font.bold: true }
                    FocusFrame { anchors.fill: parent; visible: resetBtn.hot; artRadius: parent.radius }
                    MouseArea { anchors.fill: parent; onClicked: page.resetFilters() }
                }
            }
        }
        Text {
            visible: page.loading
            anchors.centerIn: parent
            text: "Loading…"
            color: page.hInk; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: page.fx(27)
        }
    }

    // ── Filter and Sort panel (R09, R10; laid out as the console's in build
    // 387) ────────────────────────────────────────────────────────────────
    //   Left: "N applied", Clear filters, then a chip for each value picked
    //   (funnel, value, X) and one for a sort other than Relevance (the sort
    //   arrows, its name, X). Nothing applied: the helper line.
    //   Right: LB FILTER SORT RB. Filter: the categories; A opens one:
    //   "< Genre", Any (clears it), its values with a checkbox. Sort: the
    //   sorts with a radio.
    //   Left goes to the left side (A on a chip removes it, on Clear filters
    //   clears all), Right back. B steps out of a category, then closes; X
    //   closes. Top left, outside the panel: X CLOSE, B BACK.
    // The focus rings (Global/FocusFrame.qml) draw `ringRoom` past their row.
    // Both lists clip (they scroll), so each is ringRoom wider and taller
    // than its rows on every side (its margins) and the rows are spaced so a
    // ring never reaches the next row: the whole ring always shows.
    readonly property real ringRoom: vpx(2) + vpx(3) + vpx(6) + 1      // FocusFrame's reach (gap + ring + glow + 1)
    readonly property real rowGap: vpx(10)                              // more than the gap + ring (vpx 5)
    property bool panelOpen: false
    property int panelTab: 0                         // 0 Filter, 1 Sort
    property int panelZone: 1                        // 0 the left side, 1 the list
    property int panelPick: 0
    property int leftPick: 0                         // 0 Clear filters, 1.. the chips
    property string panelCat: ""                     // a category open (its values), or ""
    function openPanel() { if (loading) return; playAccept(); panelOpen = true; panelTab = 0; panelCat = ""; panelZone = 1; panelPick = 0; leftPick = 0; panel.forceActiveFocus(); }
    function closePanel() { playBack(); panelOpen = false; grid.forceActiveFocus(); }
    readonly property var panelRows: {
        var e = picked, s = sortMode, r = [], i;
        if (panelTab === 1) { for (i = 0; i < sortNames.length; i++) r.push({ t: sortNames[i], radio: true, on: sortMode === i }); return r; }
        if (panelCat === "") { for (i = 0; i < cats.length; i++) r.push({ t: cats[i].name, chevron: true, key: cats[i].key }); return r; }
        var c = null; for (i = 0; i < cats.length; i++) if (cats[i].key === panelCat) c = cats[i];
        if (!c) return r;
        var none = true; for (i = 0; i < c.values.length; i++) if (isPicked(c.key, c.values[i])) { none = false; break; }
        r.push({ t: "Any", any: true, check: true, on: none });
        for (i = 0; i < c.values.length; i++) r.push({ t: c.values[i], check: true, on: isPicked(c.key, c.values[i]) });
        return r;
    }
    readonly property string panelCatName: { for (var i = 0; i < cats.length; i++) if (cats[i].key === panelCat) return cats[i].name; return ""; }
    function removeChip(i) {
        var c = chips[i]; if (!c) return;
        playToggle();
        if (c.sort) { sortMode = 0; apply(); } else togglePick(c.key, c.v);
        leftPick = Math.min(leftPick, chips.length);
    }
    function panelAccept() {
        if (panelZone === 0) {
            if (leftPick === 0) { if (appliedCount > 0) { playToggle(); clearAll(); } return; }
            removeChip(leftPick - 1); return;
        }
        var r = panelRows[panelPick]; if (!r) return;
        if (panelTab === 1) { playToggle(); sortMode = panelPick; apply(); return; }
        if (panelCat === "") { playAccept(); panelCat = r.key; panelPick = 0; return; }
        playToggle();
        if (r.any) clearCat(panelCat); else togglePick(panelCat, r.t);
    }
    // B, or the "<" by the category's name: out of the category, else closed.
    function panelBack() {
        if (panelCat !== "") {
            playBack();
            panelPick = Math.max(0, cats.map(function(c) { return c.key; }).indexOf(panelCat));
            panelCat = ""; panelZone = 1;
            return;
        }
        closePanel();
    }
    function panelTabTo(t) { if (t === panelTab) return; panelTab = t; panelCat = ""; panelPick = 0; panelZone = 1; playNav(); }
    Item {
    id: panel
        anchors.fill: parent
        visible: opacity > 0
        opacity: page.panelOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: animMs(150) } }
        z: 5
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55
            MouseArea { anchors.fill: parent; onClicked: page.closePanel() } }
        Rectangle {
        id: sheet
            width: parent.width * 0.6; height: parent.height
            x: page.panelOpen ? parent.width - width : parent.width
            Behavior on x { NumberAnimation { duration: animMs(200); easing.type: Easing.OutCubic } }
            color: page.light ? "#F2F2F2" : "#2B2B2B"
            MouseArea { anchors.fill: parent }
            readonly property color rowCol: page.light ? "#D6D6D6" : "#444444"
            readonly property color hotCol: page.light ? "#FFFFFF" : "#555555"
            // X CLOSE, B BACK: top left, outside the panel (the theme's glyphs).
            Column {
                anchors { right: parent.left; rightMargin: vpx(16); top: parent.top; topMargin: vpx(14) }
                spacing: vpx(6)
                Repeater {
                    model: [{ b: "2", t: "CLOSE" }, { b: "1", t: "BACK" }]
                    delegate: Item {
                        anchors.right: parent.right
                        width: hintRow.width; height: hintRow.height
                        Row {
                        id: hintRow
                            spacing: vpx(6)
                            Image { width: vpx(18); height: width; anchors.verticalCenter: parent.verticalCenter
                                    source: "../assets/images/controller/" + modelData.b + ".png"; sourceSize: Qt.size(36, 36); smooth: true }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.t; color: "#FFFFFF"
                                   font.family: bodyFont.name; font.pixelSize: fpx(13); font.bold: true }
                        }
                        MouseArea { anchors.fill: parent; onClicked: { if (index === 0) page.closePanel(); else page.panelBack(); } }
                    }
                }
            }
            // ── Left: what's applied ──
            Column {
            id: leftCol
                x: vpx(26); y: vpx(14)
                width: parent.width * 0.42 - vpx(40)
                spacing: vpx(14)
                Text { text: page.appliedCount + " applied"; color: page.ink; font.family: bodyFont.name; font.pixelSize: fpx(24) }
                Rectangle { width: parent.width; height: 1; color: page.ink; opacity: 0.25 }
                Rectangle {
                id: clearBtn
                    readonly property bool hot: page.panelZone === 0 && page.leftPick === 0 && panel.activeFocus
                    width: parent.width; height: vpx(32); radius: vpx(3)
                    color: hot ? sheet.hotCol : (page.light ? "#E2E2E2" : "#3A3A3A")
                    opacity: page.appliedCount > 0 ? 1 : 0.5
                    Image { id: clearX; x: vpx(12); anchors.verticalCenter: parent.verticalCenter; width: vpx(14); height: width
                            source: "../assets/images/fluent/dismiss.svg"; sourceSize: Qt.size(28, 28); smooth: true
                            layer.enabled: page.light; layer.effect: ColorOverlay { color: page.ink } }
                    Text { anchors { left: clearX.right; leftMargin: vpx(8); verticalCenter: parent.verticalCenter }
                           text: "Clear filters"; color: page.ink; font.family: bodyFont.name; font.pixelSize: fpx(13); font.bold: true }
                    FocusFrame { anchors.fill: parent; visible: clearBtn.hot; artRadius: parent.radius }
                    MouseArea { anchors.fill: parent; onClicked: { page.panelZone = 0; page.leftPick = 0; page.panelAccept(); } }
                }
                Rectangle { width: parent.width; height: 1; color: page.ink; opacity: 0.25 }
                Text {
                    visible: page.appliedCount === 0
                    width: parent.width; wrapMode: Text.WordWrap
                    text: "Select filter and sort options in the menu to the right and they will appear here."
                    color: page.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(13); lineHeight: 1.1
                }
            }
            // The chips: a funnel (a filter) or the sort arrows (the sort), the
            // value, an X. A, a tap or a click on one removes it.
            ListView {
            id: chipList
                visible: page.appliedCount > 0
                x: leftCol.x - page.ringRoom
                y: leftCol.y + leftCol.height + leftCol.spacing - page.ringRoom
                width: leftCol.width + page.ringRoom * 2
                height: parent.height - y - vpx(8)
                leftMargin: page.ringRoom; rightMargin: page.ringRoom; topMargin: page.ringRoom; bottomMargin: page.ringRoom
                clip: true
                interactive: contentHeight + topMargin + bottomMargin > height
                boundsBehavior: Flickable.StopAtBounds
                spacing: page.rowGap
                model: page.chips
                currentIndex: page.leftPick - 1
                highlightRangeMode: ListView.ApplyRange
                preferredHighlightBegin: page.ringRoom; preferredHighlightEnd: height - page.ringRoom
                highlightMoveDuration: animMs(120)
                delegate: Rectangle {
                id: chip
                    readonly property bool hot: page.panelZone === 0 && page.leftPick === index + 1 && panel.activeFocus
                    width: chipList.width - chipList.leftMargin - chipList.rightMargin; height: vpx(26); radius: vpx(3)
                    color: hot ? sheet.hotCol : sheet.rowCol
                    border.width: page.lineW; border.color: page.lineCol
                    Image { id: chipIcon; x: vpx(9); anchors.verticalCenter: parent.verticalCenter; width: vpx(13); height: width
                            source: modelData.sort === true ? "../assets/images/fluent/arrow_sort_down.svg" : "../assets/images/fluent/filter.svg"
                            sourceSize: Qt.size(26, 26); smooth: true
                            layer.enabled: page.light; layer.effect: ColorOverlay { color: page.ink } }
                    Text { anchors { left: chipIcon.right; leftMargin: vpx(8); right: chipX.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                           text: modelData.t; elide: Text.ElideRight; color: page.ink; font.family: bodyFont.name; font.pixelSize: fpx(13); font.bold: true }
                    Image { id: chipX; anchors { right: parent.right; rightMargin: vpx(9); verticalCenter: parent.verticalCenter } width: vpx(12); height: width
                            source: "../assets/images/fluent/dismiss.svg"; sourceSize: Qt.size(24, 24); smooth: true
                            layer.enabled: page.light; layer.effect: ColorOverlay { color: page.ink } }
                    FocusFrame { anchors.fill: parent; visible: chip.hot; artRadius: parent.radius }
                    MouseArea { anchors.fill: parent; onClicked: { page.panelZone = 0; page.leftPick = index + 1; page.panelAccept(); } }
                }
            }
            // The wheel steps the chips like the D-pad (a sibling of the list).
            MouseArea {
                anchors.fill: chipList
                acceptedButtons: Qt.NoButton
                property int acc: 0
                onWheel: {
                    acc += wheel.angleDelta.y;
                    while (acc >= 120)  { acc -= 120; if (page.leftPick > 0) { page.panelZone = 0; page.leftPick--; playNav(); } }
                    while (acc <= -120) { acc += 120; if (page.leftPick < page.chips.length) { page.panelZone = 0; page.leftPick++; playNav(); } }
                }
            }
            // ── Right: Filter and Sort (LB / RB) ──
            Rectangle {
            id: rightPane
                x: parent.width * 0.42; width: parent.width - x; height: parent.height
                color: page.light ? "#E8E8E8" : "#333333"
                // (the tab names' line height: the LB / RB glyphs are centred on it)
                Text { id: tabProbe; visible: false; text: "FILTER"; font.family: bodyFont.name; font.pixelSize: fpx(13); font.bold: true }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: vpx(14); spacing: vpx(36)
                    Image { y: Math.round((tabProbe.implicitHeight - height) / 2); width: vpx(22); height: Math.round(width * 19 / 27)
                            source: "../assets/images/kb_badge_lb" + (page.light ? "_dark" : "") + ".svg"; sourceSize: Qt.size(54, 38); smooth: true
                            MouseArea { anchors { fill: parent; margins: -vpx(6) } onClicked: page.panelTabTo(0) } }
                    Row {
                        spacing: vpx(40)
                        Repeater {
                            model: ["FILTER", "SORT"]
                            delegate: Item {
                                width: tabCol.width; height: tabCol.height
                                Column {
                                id: tabCol
                                    spacing: vpx(4)
                                    Text { text: modelData; color: page.ink; opacity: page.panelTab === index ? 1 : 0.7; font.family: bodyFont.name; font.pixelSize: fpx(13); font.bold: true }
                                    Rectangle { width: parent.width; height: vpx(3); radius: height / 2; color: theme.accent; opacity: page.panelTab === index ? 1 : 0 }
                                }
                                MouseArea { anchors { fill: parent; margins: -vpx(6) } onClicked: page.panelTabTo(index) }
                            }
                        }
                    }
                    Image { y: Math.round((tabProbe.implicitHeight - height) / 2); width: vpx(22); height: Math.round(width * 19 / 27)
                            source: "../assets/images/kb_badge_rb" + (page.light ? "_dark" : "") + ".svg"; sourceSize: Qt.size(54, 38); smooth: true
                            MouseArea { anchors { fill: parent; margins: -vpx(6) } onClicked: page.panelTabTo(1) } }
                }
                // "< Genre": a category open. The chevron (or the name) goes back.
                Item {
                    visible: page.panelTab === 0 && page.panelCat !== ""
                    x: vpx(26); y: vpx(40)
                    width: catRow.width; height: catRow.height
                    Row {
                    id: catRow
                        spacing: vpx(8)
                        Image { anchors.verticalCenter: parent.verticalCenter; width: vpx(9); height: vpx(14)
                                source: "../assets/images/kb_chev_left" + (page.light ? "_dark" : "") + ".svg"; sourceSize: Qt.size(18, 28)
                                fillMode: Image.PreserveAspectFit; smooth: true }
                        Text { text: page.panelCatName; color: page.ink; font.family: bodyFont.name; font.pixelSize: fpx(15); font.bold: true }
                    }
                    MouseArea { anchors { fill: parent; margins: -vpx(6) } onClicked: page.panelBack() }
                }
                Text {
                    visible: page.panelTab === 0 && page.cats.length === 0
                    x: vpx(26); y: vpx(70); width: parent.width - vpx(52); wrapMode: Text.WordWrap
                    text: "This collection has nothing to filter by."
                    color: page.ink; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
                ListView {
                id: panelList
                    // (its top edge, where a scrolled row is cut, stays under the "< Genre" line)
                    x: vpx(26) - page.ringRoom; y: vpx(64)
                    width: parent.width - vpx(52) + page.ringRoom * 2; height: parent.height - y - vpx(8)
                    leftMargin: page.ringRoom; rightMargin: page.ringRoom; topMargin: page.ringRoom; bottomMargin: page.ringRoom
                    clip: true
                    interactive: contentHeight + topMargin + bottomMargin > height
                    boundsBehavior: Flickable.StopAtBounds
                    spacing: page.rowGap
                    model: page.panelRows
                    currentIndex: page.panelPick
                    highlightRangeMode: ListView.ApplyRange
                    preferredHighlightBegin: page.ringRoom; preferredHighlightEnd: height - page.ringRoom
                    highlightMoveDuration: animMs(120)
                    delegate: Rectangle {
                    id: prow
                        readonly property bool hot: index === page.panelPick && page.panelZone === 1 && panel.activeFocus
                        width: panelList.width - panelList.leftMargin - panelList.rightMargin; height: vpx(34); radius: vpx(3)
                        color: hot ? sheet.hotCol : sheet.rowCol
                        Text { anchors { left: parent.left; leftMargin: vpx(12); right: mark.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                               text: modelData.t; elide: Text.ElideRight; color: page.ink; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                        Item {
                        id: mark
                            width: vpx(16); height: width
                            anchors { right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                            Image { visible: modelData.chevron === true; anchors.fill: parent; source: visible ? "../assets/images/fluent/chevron_right.svg" : ""
                                    sourceSize: Qt.size(32, 32); smooth: true; layer.enabled: page.light; layer.effect: ColorOverlay { color: page.ink } }
                            // The radio and the checkbox stay drawn until their art comes (build 387).
                            Rectangle { visible: modelData.radio === true; anchors.fill: parent; radius: width / 2; color: "transparent"; border.width: Math.max(1, vpx(1.5)); border.color: page.ink
                                Rectangle { visible: modelData.on === true; anchors.centerIn: parent; width: parent.width * 0.5; height: width; radius: width / 2; color: page.ink } }
                            Rectangle { visible: modelData.check === true; anchors.fill: parent; radius: vpx(2); color: modelData.on === true ? theme.accent : "transparent"
                                        border.width: Math.max(1, vpx(1.5)); border.color: modelData.on === true ? theme.accent : page.ink
                                Image { visible: modelData.on === true; anchors { fill: parent; margins: vpx(2) } source: "../assets/images/fluent/checkmark.svg"; sourceSize: Qt.size(32, 32); smooth: true } }
                        }
                        FocusFrame { anchors.fill: parent; visible: prow.hot; artRadius: parent.radius }
                        MouseArea { anchors.fill: parent; onClicked: { page.panelZone = 1; page.panelPick = index; page.panelAccept(); } }
                    }
                }
                MouseArea {
                    anchors.fill: panelList
                    acceptedButtons: Qt.NoButton
                    property int acc: 0
                    onWheel: {
                        acc += wheel.angleDelta.y;
                        while (acc >= 120)  { acc -= 120; if (page.panelPick > 0) { page.panelZone = 1; page.panelPick--; playNav(); } }
                        while (acc <= -120) { acc += 120; if (page.panelPick < page.panelRows.length - 1) { page.panelZone = 1; page.panelPick++; playNav(); } }
                    }
                }
                // A thin scrollbar with a round thumb, when the list runs past.
                Item {
                id: sbar
                    readonly property real ratio: panelList.visibleArea.heightRatio
                    visible: panelList.interactive && ratio < 1
                    x: parent.width - vpx(13); y: panelList.y + page.ringRoom
                    width: vpx(10); height: panelList.height - page.ringRoom * 2
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: Math.max(1, vpx(1)); height: parent.height; color: page.ink; opacity: 0.35 }
                    Rectangle {
                        width: vpx(10); height: width; radius: width / 2
                        color: page.ink
                        y: (parent.height - height) * Math.max(0, Math.min(1, panelList.visibleArea.yPosition / Math.max(0.0001, 1 - sbar.ratio)))
                    }
                }
            }
        }
        Keys.onUpPressed: {
            if (page.panelZone === 1 && page.panelPick > 0) { page.panelPick--; playNav(); }
            else if (page.panelZone === 0 && page.leftPick > 0) { page.leftPick--; playNav(); }
        }
        Keys.onDownPressed: {
            if (page.panelZone === 1 && page.panelPick < page.panelRows.length - 1) { page.panelPick++; playNav(); }
            else if (page.panelZone === 0 && page.leftPick < page.chips.length) { page.leftPick++; playNav(); }
        }
        Keys.onLeftPressed:  { if (page.panelZone === 1) { page.panelZone = 0; page.leftPick = Math.min(page.leftPick, page.chips.length); playNav(); } }
        Keys.onRightPressed: { if (page.panelZone === 0) { page.panelZone = 1; playNav(); } }
        Keys.onPressed: {
            if (event.isAutoRepeat) { if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) return; event.accepted = true; return; }
            // Select (the Guide) goes on to the theme, as on the page (build 399).
            if (appDrawerKeys.indexOf(event.key) >= 0) return;
            if (api.keys.isCancel(event)) { event.accepted = true; page.panelBack(); return; }
            if (api.keys.isDetails(event)) { event.accepted = true; page.closePanel(); return; }
            if (api.keys.isAccept(event)) { event.accepted = true; page.panelAccept(); return; }
            if (api.keys.isPrevPage(event) || api.keys.isNextPage(event)) {
                event.accepted = true;
                page.panelTabTo(api.keys.isNextPage(event) ? 1 : 0);
                return;
            }
            if (event.key !== Qt.Key_Up && event.key !== Qt.Key_Down && event.key !== Qt.Key_Left && event.key !== Qt.Key_Right) event.accepted = true;
        }
    }

    // ── Quick actions (R11) ───────────────────────────────────────────────
    property bool quickOpen: false
    property int quickPick: 0
    property bool quickGroups: false                 // the Add to a group list
    property var quickGame: null
    // Auto-play video and Sound (build 388): this page's own, for the focused
    // game's preview in the hero art (Home and other pages keep theirs).
    // Kept in Pegasus's theme memory, both off until turned on.
    readonly property string videoKey: "More page auto-play video"
    readonly property string soundKey: "More page sound"
    property bool moreVideo: api.memory.has(videoKey) ? api.memory.get(videoKey) === true : false
    property bool moreSound: api.memory.has(soundKey) ? api.memory.get(soundKey) === true : false
    function openQuick() { if (!cur) return; playAccept(); quickGame = cur; quickGroups = false; quickPick = 0; quickOpen = true; quick.forceActiveFocus(); }
    function closeQuick() { playBack(); quickOpen = false; quickGroups = false; grid.forceActiveFocus(); }
    readonly property var quickRows: {
        var e = homeEpoch, se = shelfEpoch, g = quickGame, a = [], i;
        if (!g) return a;
        var id = shelfId(g);
        if (quickGroups) {
            a.push({ group: "list:goto", t: "Go-to games", on: groupKeyHas("list:goto", g) });
            var own = ownGroupNamesAll();
            for (i = 0; i < own.length; i++) a.push({ group: "own:" + own[i], t: own[i], on: groupKeyHas("own:" + own[i], g) });
            return a;
        }
        // (build 388: Add to wishlist removed; Add to favorites takes the
        // console's heart+ icon, an empty slot until its art comes)
        a.push({ act: "groups", t: "ADD TO A GROUP", icon: "../assets/images/fluent/add.svg" });
        a.push({ act: "fav",   t: g.favorite ? "REMOVE FROM FAVORITES" : "ADD TO FAVORITES", icon: "" });
        a.push({ act: "pin",   t: homePinned(id) ? "UNPIN FROM HOME" : "PIN TO HOME", icon: "../assets/images/fluent/pin.svg" });
        a.push({ act: "set",   t: homeGameOn(id) ? "REMOVE FROM HOME" : "SET TO HOME", icon: "../assets/images/fluent/home_add.svg" });
        a.push({ act: "video", t: "AUTOPLAY VIDEO", toggle: true, on: moreVideo, icon: "../assets/images/fluent/settings.svg", rule: true });
        a.push({ act: "sound", t: "AUTOPLAY SOUND", toggle: true, on: moreSound, icon: "../assets/images/fluent/settings.svg" });
        return a;
    }
    function quickAccept() {
        var r = quickRows[quickPick], g = quickGame; if (!r || !g) return;
        if (quickGroups) { var res = toggleGroupKey(r.group, g); if (res === "full") playBack(); else playToggle(); return; }
        if (r.soon) return;                              // Coming soon (its tooltip says so)
        if (r.act === "groups") { playAccept(); quickGroups = true; quickPick = 0; return; }
        if (r.act === "video") { moreVideo = !moreVideo; api.memory.set(videoKey, moreVideo); playToggle(); return; }
        if (r.act === "sound") { moreSound = !moreSound; api.memory.set(soundKey, moreSound); playToggle(); return; }
        if (r.act === "fav") { g.favorite = !g.favorite; homeEpoch++; playToggle(); return; }
        if (r.act === "pin") { var p = toggleHomePin(shelfId(g)); if (p === "full") playBack(); else playToggle(); return; }
        if (r.act === "set") {
            // An eleventh: the make-room dialog takes over (and gives focus
            // back to the grid when it closes).
            var room = homeGames.length >= homeGameCap && !homeGameOn(shelfId(g));
            if (room) { quickOpen = false; quickGroups = false; grid.forceActiveFocus(); }
            var sr = setHomeGameFrom(g);
            if (sr !== "full") playToggle();
            return;
        }
    }
    Item {
    id: quick
        anchors.fill: parent
        visible: page.quickOpen
        z: 6
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.35
            MouseArea { anchors.fill: parent; onClicked: page.closeQuick() } }
        Rectangle {
        id: qbox
            anchors.centerIn: parent
            width: vpx(320); height: qcol.height + vpx(24)
            radius: vpx(4)
            color: page.light ? "#F2F2F2" : "#2B2B2B"
            MouseArea { anchors.fill: parent }
            Column {
            id: qcol
                x: vpx(12); y: vpx(12); width: parent.width - vpx(24)
                spacing: vpx(6)
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: page.quickGroups ? "Add to a group" : (page.quickGame ? page.quickGame.title : "")
                    color: page.ink; font.family: bodyFont.name; font.pixelSize: fpx(14); font.bold: true
                    bottomPadding: vpx(4)
                }
                Repeater {
                    model: page.quickRows
                    delegate: Item {
                        width: qcol.width; height: qrow.height + (modelData.rule ? vpx(8) : 0)
                        Rectangle {
                        id: qrow
                            readonly property bool hot: index === page.quickPick && quick.activeFocus
                            y: modelData.rule ? vpx(8) : 0
                            width: parent.width; height: vpx(34); radius: vpx(3)
                            color: hot ? (page.light ? "#FFFFFF" : "#555555") : (page.light ? "#E2E2E2" : "#3A3A3A")
                            Image {
                            id: qicon
                                visible: !page.quickGroups
                                x: vpx(10); anchors.verticalCenter: parent.verticalCenter
                                width: visible ? vpx(16) : 0; height: vpx(16)
                                source: modelData.icon || ""
                                sourceSize: Qt.size(32, 32); smooth: true
                                layer.enabled: page.light
                                layer.effect: ColorOverlay { color: page.ink }
                            }
                            Text {
                                anchors { left: qicon.right; leftMargin: vpx(10); right: qmark.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                                text: modelData.t; elide: Text.ElideRight
                                color: page.ink; font.family: bodyFont.name; font.pixelSize: fpx(13); font.bold: !page.quickGroups
                            }
                            Item {
                            id: qmark
                                width: vpx(28); height: vpx(16)
                                anchors { right: parent.right; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
                                // The autoplay toggles (build 388: working; on, the accent).
                                Rectangle { visible: modelData.toggle === true; anchors.fill: parent; radius: height / 2
                                            color: modelData.on === true ? theme.accent : "transparent"
                                            border.width: Math.max(1, vpx(1.5)); border.color: modelData.on === true ? theme.accent : page.ink; opacity: modelData.on === true ? 1 : 0.6
                                    Rectangle { x: modelData.on === true ? parent.width - width - vpx(3) : vpx(3); anchors.verticalCenter: parent.verticalCenter
                                                width: parent.height - vpx(6); height: width; radius: width / 2; color: modelData.on === true ? "#FFFFFF" : page.ink } }
                                Rectangle { visible: page.quickGroups; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: vpx(16); height: width; radius: vpx(2)
                                            color: modelData.on === true ? theme.accent : "transparent"; border.width: Math.max(1, vpx(1.5)); border.color: modelData.on === true ? theme.accent : page.ink
                                    Image { visible: modelData.on === true; anchors { fill: parent; margins: vpx(2) } source: "../assets/images/fluent/checkmark.svg"; sourceSize: Qt.size(32, 32); smooth: true } }
                            }
                            FocusFrame { anchors.fill: parent; visible: qrow.hot; artRadius: parent.radius }
                            // Coming soon.
                            Rectangle {
                                visible: qrow.hot && modelData.soon === true
                                anchors { left: parent.right; leftMargin: vpx(10); verticalCenter: parent.verticalCenter }
                                width: qsoon.implicitWidth + vpx(16); height: qsoon.implicitHeight + vpx(8)
                                radius: vpx(3)
                                color: "#1E1E1E"; border.width: Math.max(1, Math.round(vpx(1))); border.color: "#FFFFFF"
                                z: 6
                                Text { id: qsoon; anchors.centerIn: parent; text: "Coming soon"; color: "#FFFFFF"; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                            }
                            MouseArea { anchors.fill: parent; onClicked: { page.quickPick = index; page.quickAccept(); } }
                        }
                    }
                }
            }
        }
        Keys.onUpPressed:   { if (page.quickPick > 0) { page.quickPick--; playNav(); } }
        Keys.onDownPressed: { if (page.quickPick < page.quickRows.length - 1) { page.quickPick++; playNav(); } }
        Keys.onPressed: {
            if (event.isAutoRepeat) { if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) return; event.accepted = true; return; }
            // Select (the Guide) goes on to the theme, as on the page (build 399).
            if (appDrawerKeys.indexOf(event.key) >= 0) return;
            if (api.keys.isCancel(event) || event.key === 1048587) {
                event.accepted = true;
                if (page.quickGroups) { playBack(); page.quickGroups = false; page.quickPick = 0; }   // (build 388: Add to a group is first)
                else page.closeQuick();
                return;
            }
            if (api.keys.isAccept(event)) { event.accepted = true; page.quickAccept(); return; }
            event.accepted = true;
        }
    }
}
