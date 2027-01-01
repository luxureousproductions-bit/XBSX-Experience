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
import QtQml 2.15            // Binding.restoreMode (Game details follows the cursor only while shown)
import QtQuick.Window 2.15   // Window.active — second signal for app-switch detection
import QtGraphicalEffects 1.15   // FastBlur, for the HQ drawer backdrop
import QtQuick.Layouts 1.15
import SortFilterProxyModel 0.2
import QtMultimedia 5.15
import "RetroAchievements"
import "RetroAchievements/twitchlink.js" as TwitchLink
import "RetroAchievements/streamplan.js" as StreamPlan
import "Global"
import "GameDetails"
import "ShowcaseView"
import "Settings"
import "utils.js" as Utils
import "logobounds.js" as LogoBounds
import "buildinfo.js" as BuildInfo

FocusScope {
id: root

    FontLoader { id: titleFont; source:      "assets/fonts/SegoeProDisplay-Bold.ttf" }
    FontLoader { id: subtitleFont; source:   "assets/fonts/SegoeProDisplay-Bold.ttf" }
    FontLoader { id: bodyFont; source:       "assets/fonts/SegoeProDisplay-Semibold.ttf" }

    // ── RetroAchievements data layer ─────────────────────────────────────
    CheevosData {
    id: cheevosData
    }
    // Steam achievements, beside RA (Settings › Account › Steam).
    SteamData {
    id: steamData
    }
    // Xbox profile and achievements (Settings › Account › Xbox).
    XboxData {
    id: xboxData
    }
    // Twitch: followed channels that are live, streams of a game (Settings › Account › Twitch).
    TwitchData {
    id: twitchData
    }
    // Discord: posts to a channel's webhook (Settings › Account › Discord).
    DiscordData {
    id: discordData
    }
    // The achievement sources' logos: yours from assets/images/sources, else
    // the theme's placeholders.
    SourceLogos {
    id: sourceLogos
    }
    // The Xbox header's emblems, from files in assets/images/emblems/xbox
    // (else the theme's own).
    XboxEmblems {
    id: xboxEmblems
    }

    // Load settings
    // Bumped by SettingsScreen after any save. Bindings that reference it become
    // live; everything else keeps reading the `settings` snapshot below.
    //
    // `settings` itself can never re-evaluate: api.memory.has/get are method
    // CALLS, so QML records no dependency on them. That is why most settings
    // are marked "Reload Required". Opting one binding in at a time is far
    // safer than making the whole object reactive, which would invalidate all
    // 224 settings.* bindings at once — including several that walk the full
    // game list.
    property alias settingsEpoch: settingsStore.epoch

    SettingsStore {
    id: settingsStore
        defaults: settingDefaults
    }

    // OS and Pegasus X feature checks, in one place (Global/Platform.qml).
    Platform { id: platform }

    // What the Diagnostics page shows and "Write diagnostics to log" writes.
    function diagnosticsText() {
        return "XBSX|Experience Version " + BuildInfo.version + " (build " + BuildInfo.build + ", " + BuildInfo.branch + ", " + BuildInfo.date + ")"
            + "\nFrontend: " + platform.frontendLine
            + "\nFeatures: " + platform.featureLine
            + "\nPDF manuals: " + (platform.hasPdf ? "yes" : "no") + "  |  Manual lookup: " + (platform.hasFindManual ? "native" : "theme")
            + "\nOS: " + platform.os + "  |  Screen: " + width + "x" + height + "  |  Text size: " + settings.UiScale
            + "\nResolution: " + qualityLevel + "  |  Video sharpen: " + (videoSharpen ? "on" : "off")
            + "\nLibrary: " + api.allGames.count + " games, " + api.collections.count + " collections";
    }

    // ── Home "hide" sets: apps and emulators kept SEPARATE ────────────────
    // The Home rows (Lists/*.qml) hide by title:
    //   Hide apps from Home      -> homeAppTitleSet + genre "Application"
    //   Hide emulators from Home -> emulatorTitleSet + genre "Emulator"
    //
    // Before, the rows' app set was every title in the "Android" collection,
    // emulators included, so Hide apps took the emulators with it and Hide
    // emulators only ever saw genre tags. (An omitTitleSet / omitEmulatorLive
    // pair here looked like the fix but nothing ever read them — removed.)
    //
    // What counts as an emulator, per drawer entry (Pegasus imports AND your
    // entries in the "Android" collection):
    //   genre tag "Emulator"     -> emulator
    //   genre tag "Application"  -> app, wherever the drawer files it
    //   no tag                   -> the drawer's Emulators section decides:
    //                               the keyword rules or wherever you moved it
    //                               (saved moves update categoryMap, so this
    //                               follows them live)
    // A system's logo: the collection's own (Pegasus X Settings > Library >
    // System tile), else the theme's bundled one. Every screen uses this, so
    // a logo set for a collection shows everywhere. Relative to the screens'
    // folders (they all sit one level down).
    function systemLogoSource(coll) {
        if (!coll) return "";
        if (coll.assets && coll.assets.logo) return coll.assets.logo;
        return "../assets/images/logospng/" + Utils.processPlatformName(coll.shortName) + ".png";
    }
    // A system logo on a white bar in Light (build 388): its dark version,
    // assets/images/logospng/dark/<same name>.png, for the logos listed here
    // once that file exists; every other logo stays as it is. Nothing is
    // tinted: a white logo with no dark file yet shows as before.
    readonly property var darkLogoNames: []
    function logoOnLight(src) {
        var s = String(src || "");
        var m = s.match(/logospng\/([^\/]+)\.png$/);
        if (!m || darkLogoNames.indexOf(m[1]) < 0) return s;
        return s.replace(/logospng\/[^\/]+\.png$/, "logospng/dark/" + m[1] + ".png");
    }
    // A system logo at an even size (build 394). logobounds.js (made by
    // tools/logo_bounds.py) lists the logos whose picture has transparent
    // padding, with the artwork's box as fractions of the picture; a dark
    // version shares its light one's box. logoFit() gives every logo the same
    // artwork area as the reference (area, in pixels squared), keeps its
    // shape, and stops tall ones at maxH. It returns the artwork's width and
    // height (w, h) and how to place the whole picture inside a clipped box
    // of that size (pw, ph, px, py). Scale only: nothing is redrawn.
    function logoTrim(src) {
        var m = String(src || "").match(/logospng\/(?:dark\/)?([^\/]+)\.png$/);
        var t = m ? LogoBounds.trim[m[1]] : null;
        return t ? t : [0, 0, 1, 1];
    }
    function logoFit(src, iw, ih, area, maxH) {
        var t = logoTrim(src);
        if (!(iw > 0) || !(ih > 0)) return { w: 0, h: 0, pw: 0, ph: 0, px: 0, py: 0 };
        var ar = (iw / ih) * t[2] / t[3];
        var h = Math.min(maxH, Math.sqrt(area / ar));
        var w = h * ar;
        var pw = w / t[2], ph = h / t[3];
        return { w: Math.round(w), h: Math.round(h), pw: pw, ph: ph,
                 px: -t[0] * pw, py: -t[1] * ph };
    }
    function hasGenre(g, want) {
        var gl = g ? g.genreList : null;
        if (!gl) return false;
        for (var i = 0; i < gl.length; i++)
            if ((gl[i] || "").toLowerCase() === want) return true;
        return false;
    }
    // Pegasus X tags every entry of its one "Android" collection as Game,
    // Emulator or Application (Settings > Library > Combine Android collections)
    function hasTag(g, want) {
        var tl = g ? g.tagList : null;
        if (!tl) return false;
        for (var i = 0; i < tl.length; i++)
            if ((tl[i] || "").toLowerCase() === want) return true;
        return false;
    }
    readonly property var emulatorTitleSet: {
        var set = {};
        var idx = appLib.appIndex;
        var cat = appLib.categoryMap;
        for (var i = 0; i < idx.length; i++) {
            var e = idx[i];
            if (!e.title) continue;
            if (hasGenre(e.g, "emulator")
                || (cat[e.pkg] === "emulator" && !hasGenre(e.g, "application")))
                set[e.title] = true;
        }
        return set;
    }
    // Same rule for the drawer's Games section: an untagged entry you (or
    // the shipped list) filed under Games is a game, so "Hide apps" leaves it
    // on Home. A genre tag of "Application" still makes it an app.
    readonly property var drawerGameTitleSet: {
        var set = {};
        var idx = appLib.appIndex;
        var cat = appLib.categoryMap;
        for (var i = 0; i < idx.length; i++) {
            var e = idx[i];
            if (!e.title) continue;
            if (cat[e.pkg] === "game" && !hasGenre(e.g, "application")
                && !hasGenre(e.g, "emulator"))
                set[e.title] = true;
        }
        return set;
    }
    // appTitleSet minus emulators and games. appTitleSet itself stays as it
    // was — the launch rule (isAppGame) still reads it until the launch stage.
    readonly property var homeAppTitleSet: {
        var set = {};
        var a = appTitleSet;
        var emu = emulatorTitleSet;
        var gm = drawerGameTitleSet;
        for (var t in a)
            if (emu[t] !== true && gm[t] !== true) set[t] = true;
        return set;
    }

    // Titles of YOUR entries in the Android sources (anything that isn't a
    // Pegasus import). A Pegasus import with one of these exact titles is a
    // duplicate: the drawer shows only your copy, and so do these pages.
    // Exact titles only: your entries don't expose a package name, so a
    // differently-named copy can't be matched.
    readonly property var myAndroidTitles: {
        var mine = {};
        var cols = drawerCollections;
        for (var i = 0; i < cols.length; i++) {
            var gl = cols[i].games;
            for (var j = 0; j < gl.count; j++) {
                var g = gl.get(j);
                if (g.title && isOwnAndroidEntry(g)) mine[g.title] = true;
            }
        }
        return mine;
    }
    // Rows the library leaves out, by ROW and never by title (a duplicate
    // shares its title with your copy, so a title filter would hide yours too):
    //   - Pegasus imports that duplicate one of your entries (exact title)
    //   - anything you set to "Library only" or "Both" in the drawer's Hide
    //     panel (libraryHiddenLive — the published copy, see rebuildHomeHide()),
    //     matched by the same key the drawer uses
    // Two numberings:
    //   libraryHideRows  - rows in api.allGames (Home rows, All Games with all
    //                      systems shown)
    //   androidHideRows  - { collection index: rows in THAT collection's own
    //                      list } for every Android collection (platform page,
    //                      All Games with one system chosen)
    function drawerKeyOf(g) {
        var p = appLib.packageOf(g);
        return p !== "" ? p : "title:" + (g.title || "");
    }
    function libraryHides(g, mine, lib, libOn) {
        if (g.title && mine[g.title] === true && !isOwnAndroidEntry(g)) return true;
        return libOn && lib[drawerKeyOf(g)] === true;
    }
    readonly property var libraryHideRows: {
        var mine = myAndroidTitles;
        var lib = libraryHiddenLive;
        var libOn = Object.keys(lib).length > 0;
        // Nothing hidden (always so on desktop, often on Android): no walk.
        if (!libOn && Object.keys(mine).length === 0) return noHideTitles;
        var rows = {};
        var all = api.allGames;
        for (var k = 0; k < all.count; k++)
            if (libraryHides(all.get(k), mine, lib, libOn)) rows[k] = true;
        return rows;
    }
    // ── Home rows: everything they hide, as ONE row set ───────────────────
    // Each Home row used to re-check, for every one of ~4.4k games, the
    // hidden rows, the hidden titles AND the game's genre tags (apps,
    // emulators) — seven rows doing the same work on every re-filter. This
    // does it once per change of its inputs; the rows then only look up
    // their row number here.
    readonly property var homeHideRows: {
        var base = libraryHideRows, titles = homeHideTitles;
        var omitApp = omitAppsLive, omitEmu = omitEmulatorsLive;
        // Nothing to add to the library's own hides: reuse that set, no walk.
        if (!omitApp && !omitEmu && Object.keys(titles).length === 0) return base;
        var rows = {};
        for (var r in base) rows[r] = true;
        var all = api.allGames;
        for (var k = 0; k < all.count; k++) {
            if (rows[k]) continue;
            var g = all.get(k);
            if (titles[g.title] === true) { rows[k] = true; continue; }
            if (!omitApp && !omitEmu) continue;
            var genres = g.genreList;
            for (var i = 0; i < genres.length; i++) {
                var gl = genres[i].toLowerCase();
                if ((omitApp && gl === "application") || (omitEmu && gl === "emulator")) { rows[k] = true; break; }
            }
        }
        return rows;
    }
    readonly property var noHideTitles: ({})

    // ── Game id -> api.allGames row ───────────────────────────────────────
    // One index (shelfId -> row) so a page can find its few games without a
    // JS pass over the whole library (Full library's Games / Apps / Groups
    // pages). Built in small slices after Home is up; finished at once if a
    // page needs it sooner.
    property var idRowMap: null
    property var idRowWork: null
    property int idRowCount: -1
    readonly property bool idRowsReady: idRowMap !== null && idRowCount === api.allGames.count
    function idRows() {
        if (idRowsReady) return idRowMap;
        while (!idRowStep(1000000)) {}
        return idRowMap;
    }
    // n games, or (budgetMs) as many as fit in that many milliseconds.
    function idRowStep(n, budgetMs) {
        var w = idRowWork, total = api.allGames.count;
        if (!w || w.total !== total) w = idRowWork = { m: {}, i: 0, total: total };
        var end = Math.min(total, w.i + n), t0 = budgetMs ? Date.now() : 0;
        for (; w.i < end; w.i++) {
            var id = shelfId(api.allGames.get(w.i)); if (id && w.m[id] === undefined) w.m[id] = w.i;
            if (budgetMs && (w.i & 15) === 15 && Date.now() - t0 >= budgetMs) { w.i++; break; }
        }
        if (w.i < total) return false;
        idRowWork = null; idRowCount = total; idRowMap = w.m;
        return true;
    }
    // Time-sliced, not count-sliced: a fixed 150 games a tick cost a
    // different share of a frame on every device, and more than a whole
    // frame at 120 Hz (8.3 ms) on a slower one. 3 ms a tick fits any rate.
    Timer {
        interval: 32; repeat: true
        running: homeDataReady && !idRowsReady
        onTriggered: idRowStep(1000000, idleSliceMs)
    }
    // How long background work may take in one tick (idRowStep, the search
    // index): well inside one frame at 120 Hz.
    readonly property int idleSliceMs: 3

    readonly property var androidHideRows: {
        var mine = myAndroidTitles;
        var lib = libraryHiddenLive;
        var libOn = Object.keys(lib).length > 0;
        if (!libOn && Object.keys(mine).length === 0) return noHideRows;
        var out = {};
        var n = api.collections.count;
        for (var i = 0; i < n; i++) {
            var c = api.collections.get(i);
            // PC game collections in the drawer take library hides too.
            if (!isAndroidSourceCollection(c) && !(pcGamesInDrawer && isPcGamesCollection(c))) continue;
            var rows = {}, any = false;
            var gl = c.games;
            for (var j = 0; j < gl.count; j++)
                if (libraryHides(gl.get(j), mine, lib, libOn)) { rows[j] = true; any = true; }
            if (any) out[i] = rows;
        }
        return out;
    }
    readonly property var noHideRows: ({})
    function hideRowsForCollection(i) {
        var m = androidHideRows;            // dependency, so callers re-run with it
        return (i >= 0 && m[i] !== undefined) ? m[i] : noHideRows;
    }

    // Live copies of Home's hide of apps and emulators. `settings` is read
    // once at load, so rows bound to it only changed after a reload. These
    // re-read on settingsEpoch, which Settings bumps on every save.
    // (Build 445) Both read Hide system apps ("Show apps in Jump back in" at
    // No): it now hides apps and emulators from all of Home. The old "Omit
    // genre: Application / Emulator from Showcase" settings are gone
    // (migrateHomeHides).
    readonly property bool omitAppsLive: {
        var e = settingsEpoch;
        return (settingsStore.get("Show apps in Jump back in", "Yes")) === "No";
    }
    readonly property bool omitEmulatorsLive: omitAppsLive

    // Frame rate counter (Settings > Appearance > Diagnostics). Live.
    readonly property bool frameCounterLive: {
        var e = settingsEpoch;
        return (settingsStore.get("Frame counter", "No")) === "Yes";
    }

    // ── What the Home rows hide, as ONE list ──────────────────────────────
    // The rows re-filter the whole library (~4.4k games each, 7 rows) every
    // time an input they read changes. They used to read homeAppTitleSet and
    // emulatorTitleSet directly — and those rebuild as NEW objects whenever
    // the drawer's categoryMap does, i.e. on every "Move to …", even when
    // nothing in them changed. That was several full re-filters per move
    // (~10s frozen). Now:
    //   - the two sets + both options are combined into one list here
    //   - it's only republished when its CONTENTS change (signature check),
    //     so System <-> Other moves cost the rows nothing
    //   - while the drawer is open (Home isn't visible) it waits, and runs
    //     once after the drawer closes
    property var    homeHideTitles: ({})
    property string homeHideSig: ""
    property bool   homeHidePending: false
    // Published copy of the drawer's "Hide from library" list. The row lists
    // above read THIS, so a hide/show in the drawer reaches Home, the Android
    // page and All Games on the same terms: after the drawer closes, and only
    // if it actually changed.
    property var    libraryHiddenLive: ({})
    property string libraryHiddenSig: ""
    function rebuildHomeHide() {
        if (drawerOpen) { homeHidePending = true; return; }
        homeHidePending = false;
        // PC: the Power entries (Sleep, Restart, ...) live behind the drawer's
        // Power tile only. They're added here, so Home, the hero, All Games
        // and the PC Apps page leave them out the way they leave out anything
        // hidden from the library.
        var hidden = appLib.libraryHiddenPkgs;
        var power = onDesktop ? appLib.powerPkgs : noHideTitles;
        if (Object.keys(power).length > 0) {
            var merged = {};
            for (var hk in hidden) merged[hk] = hidden[hk];
            for (var pk in power) merged[pk] = true;
            hidden = merged;
        }
        var libSig = Object.keys(hidden).sort().join("\n");
        if (libSig !== libraryHiddenSig) {
            libraryHiddenSig = libSig;
            libraryHiddenLive = hidden;
        }
        var set = {};
        if (omitAppsLive)      { var a = homeAppTitleSet;  for (var t in a) set[t] = true; }
        if (omitEmulatorsLive) { var e = emulatorTitleSet; for (var u in e) set[u] = true; }
        var sig = Object.keys(set).sort().join("\n");
        if (sig === homeHideSig) return;
        homeHideSig = sig;
        homeHideTitles = set;
    }
    onHomeAppTitleSetChanged:   Qt.callLater(rebuildHomeHide)
    onEmulatorTitleSetChanged:  Qt.callLater(rebuildHomeHide)
    onOmitAppsLiveChanged:      Qt.callLater(rebuildHomeHide)
    onOmitEmulatorsLiveChanged: Qt.callLater(rebuildHomeHide)
    Connections {
        target: appLib
        onLibraryHiddenPkgsChanged: Qt.callLater(rebuildHomeHide)
        onPowerPkgsChanged: Qt.callLater(rebuildHomeHide)
    }
    // After the drawer's slide-out, so the one re-filter doesn't land on it.
    Timer {
    id: homeHideAfterDrawer
        interval: hqDrawerSlideMs + 100
        repeat: false
        onTriggered: rebuildHomeHide()
    }

    // A setting read live: re-evaluates whenever any setting is saved.
    function liveSetting(key) { var e = settingsEpoch; return settingsStore.get(key); }

    // ── Big desktop screens (1440p / 4K) ──────────────────────────────────
    // Layout already scales with vpx(). What doesn't are FIXED pixel numbers
    // tuned for 1080p handhelds: single images' decode sizes (icons, logos,
    // badges) and blur textures. hiResScale grows those with the window:
    // 1 at 1080p, 1.33 at 1440p, 2 at 4K — and is exactly 1 on Android, so
    // handhelds decode and draw exactly what they did before. Per-tile art
    // is deliberately NOT grown: decoding every tile at up to 4x the pixels
    // is what made art load slowly on a 4K tester's screen.
    readonly property bool onDesktop: !platform.isAndroid
    readonly property real hiResScale: platform.isAndroid ? 1 : Math.max(1, vpx(1) / 1.5)
    function hrpx(n) { return Math.round(n * hiResScale); }
    // Images drawn at a known size (system tiles): base mode decodes them for
    // a 1080p screen, High Quality Mode for the real one. Same on Android.
    // Selection animations run at half length on PC (tile grow, highlight,
    // row and system-strip slides): with a mouse they read as lag. Android
    // keeps its timings exactly.
    function animMs(ms) { return onDesktop ? Math.round(ms / 2) : ms; }
    // ── Focus frames kept whole in clipped lists (build 505) ─────────────
    // positionViewAtIndex(i, ListView.Contain) scrolls until the ROW fits,
    // but the accent frame is drawn up to ~12 px outside the row, so a row
    // at the top or bottom of a clipped list lost part of its frame. The
    // lists give their rows framePad of room (list margins), and scroll
    // with frameInView, which keeps framePad between the row and the edge.
    readonly property real framePad: vpx(13)
    function frameInView(view, index, retried) {
        if (!view || index < 0) return;
        var row = (typeof view.itemAtIndex === "function") ? view.itemAtIndex(index) : null;
        if (!row) {
            // not made yet (off screen): bring it in the usual way, then fit
            // the frame once it exists (older Qt without itemAtIndex: as before)
            view.positionViewAtIndex(index, ListView.Contain);
            if (!retried && typeof view.itemAtIndex === "function")
                Qt.callLater(function() { frameInView(view, index, true); });
            return;
        }
        var top = view.originY - view.topMargin;
        var bottom = Math.max(top, view.originY + view.contentHeight + view.bottomMargin - view.height);
        var y = view.contentY;
        if (row.y - framePad < y) y = row.y - framePad;
        else if (row.y + row.height + framePad > y + view.height) y = row.y + row.height + framePad - view.height;
        view.contentY = Math.max(top, Math.min(bottom, y));
    }
    // (Build 431) Ultra: the real screen, up to 4K (hiResScale 2); High: a
    // 1080p screen, as base mode did; Base: High's, about 2/3 (720p).
    function decodePxFor(displayPx) {
        return Math.max(1, Math.round(displayPx * (hqMode ? Math.min(1, 2 / hiResScale) : baseScale / hiResScale)));
    }

    // ── Pegasus X system status (build 176; docs/PEGASUS_X.md) ──────────
    // Only Pegasus X (build 2210+) has these api.device values; everything
    // that reads them sits behind these flags, so stock Pegasus looks and
    // behaves as before. All of them update by themselves (bindings).
    readonly property bool pgx:   typeof api.device.wifiLevel !== "undefined"
    readonly property bool pgxBt: typeof api.device.bluetoothEnabled !== "undefined"
    // Android's power menu (Power off / Restart) through the frontend's
    // power menu accessibility service; without the service on,
    // openPowerMenu() opens Accessibility settings instead (build 374).
    // Pegasus X 2300+, and (build 460) stock Pegasus with upstream PR #1198,
    // which adds the same api.device.openPowerMenu(). The name stays.
    readonly property bool pgxPower: typeof api.device.openPowerMenu === "function"
    // Pegasus X 2306+: the device's Home button for themes (build 379):
    // api.device.homeButtonPressed(), once a press while Pegasus X is the
    // default home app (homeButtonSupported). Older builds and stock Pegasus
    // have neither: this stays false and nothing listens.
    readonly property bool pgxHomeButton: typeof api.device !== "undefined" && api.device !== null
                                          && typeof api.device.homeButtonSupported !== "undefined"
    // Your name (Settings › Account › Your name), as the console's real
    // name. "" when unset or hidden with "Show your name".
    readonly property string yourName: { var e = settingsEpoch; return String(settingsStore.get("Your name", "") || "").trim(); }
    // Settings › Personalization › My profile › Profile shown on Home: Xbox
    // puts your gamertag, gamerpic and Gamerscore (G) where the RA username,
    // avatar and points show (Home's top-left, the RA header, the Guide).
    readonly property bool profileXbox: { var e = settingsEpoch; return settingsStore.get("Profile shown on Home", "RetroAchievements") === "Xbox" && xboxData.signedIn && xboxData.gamertag !== ""; }
    readonly property string shownName: { var e = settingsEpoch; return yourName !== "" && settingsStore.get("Show your name", "Yes") === "Yes" ? yourName : ""; }
    // Severe heat (thermalStatus 3 = severe and up): a warning in the status
    // bar, and the heavy effects off: promo-tile cross-fades, the drawer's
    // blur, video previews.
    readonly property bool deviceHot: pgx && api.device.thermalStatus >= 3
    onDeviceHotChanged: console.log("[thermal] status " + (pgx ? api.device.thermalStatus : "-") + (deviceHot ? ": hot, heavy effects off" : ": normal, effects back on"))

    // ── Previews & sound master switches ──────────────────────────────────
    // Off overrides every screen without rewriting its own choice. Discover
    // always plays its video; the sound master mutes it too.
    readonly property bool previewsMaster: liveSetting("Video previews") !== "No" && !deviceHot
    readonly property bool previewSoundMaster: liveSetting("Preview sound") !== "No"
    function gatePreview(v) { return (previewsMaster && !videoUnsupported) ? v : "No"; }
    function gateSound(v)   { return (previewsMaster && previewSoundMaster && !videoUnsupported) ? v : "No"; }

    // ── Video health (Windows / Linux) ────────────────────────────────────
    // Without the right codecs EVERY video fails, and the screens that show
    // one stay black (Pegasus's Windows notes recommend the K-Lite Codec
    // Pack, Basic). Each failure is logged to lastrun.log; once two different
    // files have failed this session the theme stops trying: previews, the
    // Game details video and the carousel video fall back to art, and
    // Discover shows art and a hint. Never set on Android.
    property bool videoUnsupported: false
    property var  videoFailedSources: ({})
    function reportVideoError(player) {
        if (!player || player.error === MediaPlayer.NoError) return;
        var src = String(player.source);
        console.warn("XBSX-Experience: video could not play (" + player.errorString + "): " + src);
        if (platform.isAndroid || src === "" || videoFailedSources[src]) return;
        var m = videoFailedSources;
        m[src] = true;
        videoFailedSources = m;
        if (Object.keys(m).length >= 2) videoUnsupported = true;
    }

    // ── Tile titles ───────────────────────────────────────────────────────
    // "Game tile titles" reuses the old "Always show titles" key. Saved values
    // from before are Yes/No; the row now stores On focus/Always/Never. Both
    // forms resolve here, so nobody's install changes on update:
    //   No -> On focus (today's behaviour)   Yes -> Always
    readonly property string gameTitleMode: {
        var v = settings.AlwaysShowTitles;
        return v === "Yes" ? "Always" : (v === "No" ? "On focus" : v);
    }
    readonly property string systemTitleMode: settings.SystemTileTitles

    // ── First-run defaults ────────────────────────────────────────────────
    // What a fresh install gets before the user touches anything. Read by the
    // settings object below (as each key's fallback) AND by SettingsScreen (to
    // show the right current value on a fresh install) — one table, so the two
    // can never disagree. Keys absent here keep the fallback written inline.
    // Per-OS defaults (only for settings never changed; a saved value
    // always wins). Desktop: no video previews (many PCs lack the codecs, and
    // a failed preview is a black box), mouse hover on, no startup chime;
    // Windows: menu sounds off. Android keeps every default it had.
    readonly property string previewDefault:    platform.isAndroid ? "Yes" : "No"
    readonly property string hoverDefault:      platform.isAndroid ? "No"  : "Yes"
    readonly property string chimeDefault:      platform.isAndroid ? "Yes" : "No"
    readonly property string menuSoundsDefault: platform.isWindows ? "No"  : "Yes"
    readonly property var settingDefaults: ({
        "Show your name": "Yes",
        "Xbox sign-in": "OpenXBL",
        "Profile shown on Home": "RetroAchievements",
        // ── Home (build 155+) ──
        "Top row tiles":                             "9",
        "Show apps in Jump back in":                 "Yes",
        "Home tile 4":                               "Xbox news",
        "Home background color":                     "#3A3A3A",   // (build 425) Solid colors: "Default", "#RRGGBB" or "Custom"
        "Home tile 3":                               "Game Pass",
        "Home tile 2":                               "Random genre",
        "Browse your games: background":             "Game art",
        "News tile: show Xbox Wire label":           "No",
        "Retro Game Pass: games from":               "All games",
        "Retro Game Pass: change every":             "20 s",
        "System badges on Home":                     "No",
        // ── Library (build 40): All Games and Systems are set separately ──
        "AllGames Tile titles":                      "On focus",
        "AllGames Grid hide logo on video":          "Yes",
        "AllGames List hide on video":               "None",
        "Systems View":                              "List",
        "Systems Tile titles":                       "On focus",
        "Systems Video preview":                     previewDefault,
        "Systems video audio":                       "Yes",
        "Systems Grid hide logo on video":           "Yes",
        "Systems List hide on video":                "None",
        "3D Box":                                    "Yes",
        "All games menu video audio":                "Yes",
        "Allow video thumbnails":                    "No",
        "RA game art":                               "Fanart + logo",
        "Progress header":                           "Game art",
        "Discord: post achievements":                "No",
        "Discord: post what you play":               "No",
        "Box Art":                                   "2D",
        "Collection 1":                              "Recommended",
        "Collection 1 - Ratio":                      "0.66",
        "Collection 1 - Thumbnail":                  "Tall",
        "Collection 2":                              "Top by Publisher",
        "Collection 2 - Ratio":                      "0.55",
        "Collection 2 - Thumbnail":                  "Square",
        "Collection 3":                              "Top by Genre",
        "Collection 3 - Thumbnail":                  "Wide",
        "Collection 4":                              "Top by Developer",
        "Collection 5":                              "System",          // (build 452: was Top by Genre 2)
        "Collection 5 - Ratio":                      "0.55",
        "Collection 6":                              "None",
        "Collection 6 - Thumbnail":                  "Square",
        "Color Background":                          "Dark",
        "Color Layout":                              "Xbox Green",
        "Custom Background":                         "Yes",
        "Discover video audio":                      "Yes",
        "Dynamic Background":                        "No",
        "Game Background":                           "Fanart",
        "Unrated games":                             "Not rated block",
        "More section":                              "Developer",
        "More fallback":                             "Main Genre",
        "Grid Thumbnail":                            "Tall",
        "PC games in App Drawer":                    "No",
        "App drawer source":                         "Auto",
        "Hide logo when thumbnail video plays":      "Yes",
        "Resolution":                                "High (1080p)",   // (build 431; was High Quality Mode)
        "Video sharpen":                             "No",
        "App drawer blur":                           "No",
        "Launch screen delay":                       "2.5",
        "Number of columns":                         "3",
        "Grid Tile size":                            "Medium",         // (build 488; was Number of columns)
        "Randomize System Tile Fanart":              "No",
        "Screenshot Fallback":                       "No",
        "Showcase Background Art":                   "Yes",
        "Showcase Background Opacity":               "1.00",
        "System sort":                               "Release year (oldest)",
        "UI Scale":                                  "Standard",     // (build 466: was Small, the same size)
        "Video thumbnail audio":                     "Yes",
        "Xbox Logo":                                 "Logo1",
        // ── Added with SettingsStore: every remaining setting, same values as
        //    the settings object's fallbacks, so this is the complete schema.
        "2D Box":                                    "Yes",
        "All Games View":                            "List",
        "AllGames Blur Background":                  "No",
        "AllGames Items per row":                    "5",
        "AllGames Tile Art":                         "Fanart",
        "AllGames Tile Logo":                        "Yes",
        "AllGames Tile Ratio":                       "0.66",
        "AllGames Tile Style":                       "Wide",
        "AllGames Video preview":                    "No",
        "Always show titles":                        "On focus",
        "Back Box":                                  "Yes",
        "Blur Background":                           "Yes",
        "Cartridge":                                 "Yes",
        "Collection 3 - Ratio":                      "0.66",
        "Collection 4 - Ratio":                      "0.66",
        "Collection 4 - Thumbnail":                  "Tall",
        "Collection 5 - Thumbnail":                  "Box Art",
        "Collection 6 - Ratio":                      "0.66",
        "Enable mouse hover":                        hoverDefault,
        "Fanart":                                    "Yes",
        "Grid Game Logo":                            "Yes",
        "Grid Ratio":                                "0.66",
        "Grid art":                                  "Fanart",
        "Hero box art":                              "Fanart",
        "Hide button help":                          "No",
        "LB/RB Function":                            "Cycle Platforms",
        "Logo":                                      "Yes",
        "Logo Color Match":                          "No",
        "Menu Volume":                               "1.0",
        // (Build 437) No longer a setting: kept only so migrateMenuSounds()
        // can carry a saved or Windows-default "No" over to Menu Volume 0.
        "Menu sounds":                               menuSoundsDefault,
        // (Build 432) Each menu sound: on/off, at the master (Menu Volume).
        // See sfxLevel(). (Build 436) Their own volumes are gone.
        "Sound: navigate":                           "Yes",
        "Sound: select":                             "Yes",
        "Sound: back":                               "Yes",
        "Sound: toggle":                             "Yes",
        "Sound: tab left":                           "Yes",
        "Sound: tab right":                          "Yes",
        "Miximage":                                  "Yes",
        "Video previews":                            "No",
        "Media viewer video audio":                  "Yes",
        "Preview sound":                             "No",
        "Banner":                                    "Yes",
        "Screenshots":                               "Yes",
        "Show Battery Percentage":                   "Battery Only",
        "Show Clock":                                "12hr",
        "Show WiFi Indicator":                       "Yes",
        "Showcase Collections Art":                  "Fanart",
        "Start up chime":                            chimeDefault,
        "Friend pop-ups":                            "Yes",
        // (Build 440) Settings › Account › Linked accounts › Show on profile:
        // No hides that service on Guide › Profile & system and on My full
        // profile (Achievements › Welcome). On for everyone until changed.
        "RetroAchievements: show on profile":        "Yes",
        "Steam: show on profile":                    "Yes",
        "Xbox: show on profile":                     "Yes",
        "Twitch: show on profile":                   "Yes",
        "Discord: show on profile":                  "Yes",
        "Startup intro":                             "Yes",
        "System tile titles":                        "On focus",
        "Tile Halo":                                 "Yes",
        "Title Screen":                              "Yes",
        "Video":                                     "Yes",
    })

    property var settings: {
        return {
            GridThumbnail:                 settingsStore.get("Grid Thumbnail", "Tall"),
            GridArt:                       settingsStore.get("Grid art", "Fanart"),
            GridGameLogo:                  settingsStore.get("Grid Game Logo", "Yes"),
            GridColumns:                   settingsStore.get("Number of columns", "3"),
            GameBackground:                settingsStore.get("Game Background", "Fanart"),
            GameBlurBackground:            settingsStore.get("Blur Background", "Yes"),
            UnratedGames:                  settingsStore.get("Unrated games", "Not rated block"),
            MoreSection:                   settingsStore.get("More section", "Developer"),
            MoreFallback:                  settingsStore.get("More fallback", "Main Genre"),
            AllowThumbVideo:               gatePreview(settingsStore.get("Allow video thumbnails")),
            AllowThumbVideoAudio:          gateSound(settingsStore.get("Video thumbnail audio", "Yes")),
            HideLogo:                      settingsStore.get("Hide logo when thumbnail video plays", "Yes"),
            HideButtonHelp:                settingsStore.get("Hide button help", "No"),
            // "Gradient" was removed as an option; a stale saved value falls back to the default.
            ColorLayout:                   (api.memory.has("Color Layout") && api.memory.get("Color Layout") !== "Gradient") ? api.memory.get("Color Layout") : "Xbox Green",
            MouseHover:                    settingsStore.get("Enable mouse hover"),
            AlwaysShowTitles:              settingsStore.get("Always show titles"),
            LaunchScreenDelay:             settingsStore.get("Launch screen delay", "2.5"),
            UiScale:                       settingsStore.get("UI Scale", "Standard"),
            ShowcaseBackgroundArt:          settingsStore.get("Showcase Background Art", "Yes"),
            RandomizeSystemTileFanart:      settingsStore.get("Randomize System Tile Fanart", "No"),
            CustomBackground:               settingsStore.get("Custom Background", "Yes"),
            ShowcaseBackgroundOpacity:     settingsStore.get("Showcase Background Opacity", "1.00"),
            ShowcaseArt:                   settingsStore.get("Showcase Collections Art", "Fanart"),
            HeroBoxArt:                    settingsStore.get("Hero box art", "Fanart"),
            SystemSort:                    settingsStore.get("System sort", "Release year (oldest)"),
            ShowcaseCollection1:           settingsStore.get("Collection 1", "Recommended"),
            ShowcaseCollection1_Thumbnail: settingsStore.get("Collection 1 - Thumbnail", "Tall"),
            ShowcaseCollection1_Ratio:     settingsStore.get("Collection 1 - Ratio", "0.66"),
            ShowcaseCollection2:           settingsStore.get("Collection 2", "Top by Publisher"),
            ShowcaseCollection2_Thumbnail: settingsStore.get("Collection 2 - Thumbnail", "Square"),
            ShowcaseCollection2_Ratio:     settingsStore.get("Collection 2 - Ratio", "0.55"),
            ShowcaseCollection3:           settingsStore.get("Collection 3", "Top by Genre"),
            ShowcaseCollection3_Thumbnail: settingsStore.get("Collection 3 - Thumbnail", "Wide"),
            ShowcaseCollection3_Ratio:     settingsStore.get("Collection 3 - Ratio", "0.66"),
            ShowcaseCollection4:           settingsStore.get("Collection 4", "Top by Developer"),
            ShowcaseCollection4_Thumbnail: settingsStore.get("Collection 4 - Thumbnail", "Tall"),
            ShowcaseCollection4_Ratio:     settingsStore.get("Collection 4 - Ratio", "0.66"),
            ShowcaseCollection5:           settingsStore.get("Collection 5", "System"),
            ShowcaseCollection5_Thumbnail: settingsStore.get("Collection 5 - Thumbnail", "Box Art"),
            ShowcaseCollection5_Ratio:     settingsStore.get("Collection 5 - Ratio", "0.55"),
            ShowcaseCollection6:           settingsStore.get("Collection 6", "None"),
            ShowcaseCollection6_Thumbnail: settingsStore.get("Collection 6 - Thumbnail", "Square"),
            ShowcaseCollection6_Ratio:     settingsStore.get("Collection 6 - Ratio", "0.66"),
            GridRatio:                     settingsStore.get("Grid Ratio", "0.66"),
            ColorBackground:               (api.memory.has("Color Background") && api.memory.get("Color Background") !== "Gradient") ? api.memory.get("Color Background") : "Dark",
            XboxLogo:                      settingsStore.get("Xbox Logo", "Logo1"),
            LogoColorMatch:                settingsStore.get("Logo Color Match", "No"),
            BoxArtStyle:                   settingsStore.get("Box Art", "2D"),
            CarouselVideo:                 settingsStore.get("Video", "Yes"),
            CarouselScreenshots:           settingsStore.get("Screenshots", "Yes"),
            CarouselTitleScreen:           settingsStore.get("Title Screen", "Yes"),
            CarouselFanart:                settingsStore.get("Fanart", "Yes"),
            Carousel3DBox:                 settingsStore.get("3D Box", "Yes"),
            Carousel2DBox:                 settingsStore.get("2D Box", "Yes"),
            CarouselBackBox:               settingsStore.get("Back Box", "Yes"),
            CarouselCartridge:             settingsStore.get("Cartridge", "Yes"),
            CarouselMiximage:              settingsStore.get("Miximage", "Yes"),
            CarouselBanner:                settingsStore.get("Banner", "Yes"),
            CarouselWheel:                 settingsStore.get("Logo", "Yes"),
            // (Build 431) Resolution, in place of High Quality Mode. Until it's
            // saved (migrateResolution, at load), read from the old key so an
            // upgrade lands on the same level from the first frame.
            Resolution:                    settingsStore.has("Resolution") ? String(settingsStore.get("Resolution", "High (1080p)"))
                                         : (settingsStore.get("High Quality Mode", "No") === "Yes" ? "Ultra (4K)" : "High (1080p)"),
            DynamicBackground:             settingsStore.get("Dynamic Background", "No"),
            ScreenshotFallback:            settingsStore.get("Screenshot Fallback", "No"),
            AllowDiscoverVideoAudio:         previewSoundMaster ? settingsStore.get("Discover video audio", "Yes") : "No",
            // A video opened full screen from Game details' media row: like Discover,
            // it always plays; only its sound is a choice (and the sound master).
            MediaViewerAudio:                previewSoundMaster ? settingsStore.get("Media viewer video audio", "Yes") : "No",
            MenuVolume:                      settingsStore.get("Menu Volume", "1.0"),
            StartupChime:                    settingsStore.get("Start up chime"),
            AllGamesVideoPreview:            gatePreview(settingsStore.get("AllGames Video preview")),
            AllGamesTileStyle:             settingsStore.get("AllGames Tile Style", "Wide"),
            AllGamesTileRatio:             settingsStore.get("AllGames Tile Ratio", "0.66"),
            AllGamesTileArt:               settingsStore.get("AllGames Tile Art", "Fanart"),
            AllGamesTileLogo:              settingsStore.get("AllGames Tile Logo", "Yes"),
            AllGamesColumns:               settingsStore.get("AllGames Items per row", "5"),
            SystemTileTitles:              settingsStore.get("System tile titles", "On focus"),
            AllGamesVideoAudio:              gateSound(settingsStore.get("All games menu video audio", "Yes")),
            ShowWifi:                      settingsStore.get("Show WiFi Indicator", "Yes"),
            ShowBattery:                   settingsStore.get("Show Battery Percentage", "Battery Only"),
            ShowClock:                     settingsStore.get("Show Clock", "12hr")
        }
    }


    // Collections
    property int currentCollectionIndex: 0
    property bool collectionVisited: false   // strip stays on the hero until a collection is actually opened
    property int currentGameIndex: 0

    // Mirrors `state` under a name child components can reference. `state` is
    // shadowed by every Item's own state property, so a child asking for it
    // gets its own, not the theme's. Video players use this to stop when their
    // screen isn't current — the screen Loaders stay resident once visited, so
    // without this a preview keeps playing (and its audio with it) under
    // whatever screen you move to.
    readonly property string activeScreen: state

    // False while Pegasus is in the background (another app in front, screen
    // off). Video players gate on this too — otherwise a preview kept playing,
    // audio and all, after switching away from Pegasus entirely.
    // Also false while the app drawer is open: every video player already
    // pauses on this flag, so folding the drawer in here silences and pauses
    // all of them at once with no per-player changes. They resume on close.
    // Qt.application.state alone has proved unreliable on Android: swapping
    // apps doesn't always move it off ApplicationActive, so players kept
    // running in the background. Window.active is a second, independent
    // signal for the same thing.
    //
    // It is only trusted once it has been true at least once. If a platform
    // never reports it, windowSeenActive stays false and the expression falls
    // back to the old behaviour instead of silencing everything forever.
    property bool windowSeenActive: false
    onActiveFocusChanged: {
        if (Window.active) windowSeenActive = true;
        if (activeFocus && !themeSeenFocused) { startupChimeTimer.start(); homeDataTimer.start(); }   // theme just appeared
        if (activeFocus) themeSeenFocused = true;   // see appActive
    }
    Connections {
        target: root.Window.window
        function onActiveChanged() { if (root.Window.active) root.windowSeenActive = true; }
    }

    // Also false while Pegasus' own menu (its Settings) is open over the
    // theme: focus then leaves the theme, so every preview pauses, audio and
    // all, and resumes when the menu closes. Only trusted once the theme has
    // had focus, like windowSeenActive above.
    property bool themeSeenFocused: false
    // ── Pointer movement ──────────────────────────────────────────────────
    // Hover selects tiles (Settings > General > Enable mouse hover, on by
    // default on desktop). But a list scrolled by keys, wheel or a held
    // D-pad moves tiles under a mouse that's sitting still, and Qt calls
    // that "entered": the selection jumped to whatever passed under the
    // pointer, mid-scroll. Hover now counts only if the pointer itself moved
    // in the last 300 ms. A HoverHandler watches without taking hover away
    // from anything below it.
    property double pointerMovedMs: 0
    property point  pointerPos: Qt.point(-1, -1)
    HoverHandler {
        onPointChanged: {
            var p = point.position;
            if (p.x !== root.pointerPos.x || p.y !== root.pointerPos.y) {
                root.pointerPos = p;
                root.pointerMovedMs = Date.now();
            }
        }
    }
    function pointerMoved() { return Date.now() - pointerMovedMs < 300; }

    readonly property bool appActive: Qt.application.state === Qt.ApplicationActive
                                      && (!windowSeenActive || Window.active)
                                      && (!themeSeenFocused || activeFocus)
                                      && !drawerOpen
    // Connectivity for the status bar's Wi-Fi arcs: ONE HEAD request every
    // 30 s, only while the theme is in front and the indicator is shown.
    property bool netOnline: false
    Timer {
        interval: 30000
        repeat: true
        triggeredOnStart: true
        running: appActive && settings.ShowWifi !== "No"
        onTriggered: {
            var xhr = new XMLHttpRequest();
            xhr.onreadystatechange = function() {
                if (xhr.readyState === XMLHttpRequest.DONE)
                    root.netOnline = xhr.status >= 200 && xhr.status < 300;
            };
            xhr.onerror = function() { root.netOnline = false; };
            xhr.open("HEAD", "https://1.1.1.1", true);
            xhr.timeout = 5000;
            xhr.send();
        }
    }

    // ── Playback coordinator ──────────────────────────────────────────────
    // Names the ONE screen whose video players are allowed to run right now,
    // or "" for none. Every player asks a single question — "am I the owner?"
    // — instead of each re-deriving the rule from activeScreen + appActive +
    // its own guesses. Before this, that rule lived in eight places and every
    // playback regression came from one of them disagreeing with the rest.
    //
    // To add a global rule (pause while the keyboard is up, a mute switch),
    // change THIS line. Nothing else needs to know.
    // (Build 420) Nothing plays under Search (XboxSearchPage or the RA
    // search): it's an overlay that doesn't change the screen, so a preview
    // and its sound carried on under it. They come back when it closes.
    readonly property string playbackOwner: (appActive && !searchOpen) ? state : ""

    // ── Resolution (build 431; was High Quality Mode) ─────────────────────
    // One setting bundling extras that only capable devices should pay for.
    // Consumers read these knobs rather than the raw setting, so what each
    // level means is defined here and nowhere else.
    //   Ultra (4K)    = High Quality Mode on: hqMode true, every knob as it was.
    //   High (1080p)  = High Quality Mode off (the default): every knob as it was.
    //   Base (720p)   = High's knobs, with the art decode caps at about 2/3
    //                   (baseScale): hqFanartScale, hqTileDecodeScale,
    //                   hqTileArtPx, appIconPx, hqAppBlurSrcPx, decodePxFor.
    // Read from the settings snapshot on purpose: this needs a reload, and
    // switching decoder policy live is exactly what fails in odd ways.
    readonly property string qualityLevel: { var r = String(settings.Resolution); return r.indexOf("Ultra") === 0 ? "Ultra" : r.indexOf("Base") === 0 ? "Base" : "High"; }
    readonly property bool hqMode: qualityLevel === "Ultra"
    readonly property real baseScale: qualityLevel === "Base" ? 2 / 3 : 1
    // Video sharpen (build 431): the sharpen pass over Discover's and the
    // media viewer's video, at any resolution. Off by default.
    readonly property bool videoSharpen: { var e = settingsEpoch; return settingsStore.get("Video sharpen", "No") === "Yes"; }

    // Dynamic Background: the fanart drifts (slow zoom + pan). Available in
    // both modes. In base the fanart decodes a touch larger when it's on, so
    // the 1.08 zoom doesn't soften a 0.6 decode further; HQ is full-res anyway.
    readonly property bool dynamicBg:   settings.DynamicBackground === "Yes"
    readonly property int  dynamicBgMs: 24000
    readonly property real dynamicBgZoom: 1.12    // 6% headroom each side
    readonly property real dynamicBgPan:  0.03    // ±3% of the frame (was 2.5%): a slight bump, inside that headroom
    // Alternates each time a drift starts, so consecutive images move the
    // opposite way: one zooms in, the next zooms out.
    property bool dynamicBgFlip: false

    // ONE definition of "this game's Showcase background". The crossfade, the
    // system-tile randomiser and the HQ prefetcher all use it, so they can't
    // disagree about which image a game has — and Screenshot Fallback lands in
    // all three at once.
    function fanartFor(game) {
        if (!game || !game.assets) return "";
        if (game.assets.background) return game.assets.background;
        if (settings.ScreenshotFallback === "Yes"
            && game.assets.screenshots && game.assets.screenshots.length)
            return game.assets.screenshots[0];
        return "";
    }
    readonly property real hqFanartScale:   hqMode ? 1.0 : (dynamicBg ? 0.7 : 0.6) * baseScale   // fanart decode vs display size
    // Row/grid preview: how long a tile rests before its video plays, and how
    // far ahead of that the decoder warms. The lead is always 300ms short of
    // the delay in HQ: warming from the very first instant put the row's
    // decoder init in the same frame as the featured box's cold start, and
    // two cold inits at once can fail one of them on Android.
    readonly property int  hqPreviewDelay:  hqMode ? 1500 : 2500  // ms rest before the preview plays
    readonly property int  hqPreviewWarmup: hqMode ? 1200 : 1000  // ms ahead of reveal the decoder warms

    // Phase A extras. All read by consumers; OFF side is today's behaviour.
    readonly property bool hqFadeIn:        hqMode                // images dissolve in on load
    // The highlighted tile stays at 1.0: its video lives in ItemHighlight,
    // which is sized to the cell and does not scale, so growing the tile
    // opened a gap between the accent frame and the video. HQ instead makes
    // the neighbours recede further, which reads as the same emphasis.
    readonly property real hqRestScale:     hqMode ? 0.92 : 0.95  // unhighlighted row tile scale
    readonly property bool hqResidentRows:  hqMode                // build whole rows up front

    // Phase B
    readonly property bool hqPrefetch:      hqMode                // decode neighbours' fanart ahead of time
    readonly property int  hqFanartFadeMs:  hqMode ? 1100 : 700   // fanart crossfade
    readonly property int  hqBgFadeMs:      hqMode ? 650  : 400   // custom background fade
    readonly property real hqIconScale:     hqMode ? 2.0  : 1.4   // drawer icon decode multiplier
    // Every Image that shows an app icon asks for it at THIS size with
    // PreserveAspectFit, so they all share one cache entry. Pegasus' Android
    // icon provider (image://androidicons/<pkg>) answers each distinct
    // request with a JNI call that renders the launcher icon and PNG-encodes
    // it, one request after another in a single thread, and never scales:
    // a second size or fill mode is a whole second round trip per app, and
    // a second full-size texture. Tiles, the drawer and AppColors all use
    // this; a different key anywhere costs every app another trip.
    readonly property int  appIconPx:       hqMode ? 384 : Math.round(256 * baseScale)
    // Tile art decodes at the TILE's size (times this), capped at hqTileArtPx.
    // It used to be a fixed 512/1024 regardless of tile size — far more than a
    // small grid tile can show (an 8-column tile is ~240px), and slightly
    // less than a big Showcase row tile wants. Nothing on screen changes;
    // only the wasted pixels go. Extra room covers the focus pop.
    readonly property real hqTileDecodeScale: hqMode ? 1.5 : 1.25 * baseScale
    readonly property int  hqTileArtPx:     hqMode ? 1024 : Math.round(512 * baseScale)   // hard cap on that decode
    // Showcase app-tile backdrop. Kept LIGHT: at the old 48/64 the icon behind
    // the tile dissolved into a color wash. A gentler blur keeps its shape
    // readable while still reading as a backdrop rather than a second icon.
    readonly property int  hqAppBlurRadius: hqMode ? 30   : 22    // app-tile backdrop blur (cap 64)
    readonly property int  hqAppBlurSrcPx:  hqMode ? 256  : Math.round(192 * baseScale)   // app-tile backdrop decode edge
    readonly property real hqAppTileScrim:  0.30                  // dark wash over it (was 0.42)

    // Phase C
    // Blurred screen behind the app drawer: its own setting (key "App drawer
    // blur", shown as Guide menu blur; build 467: Settings › General › TV &
    // display options, after Video sharpen), off by default — the Xbox guide doesn't
    // blur. Base mode blurs a half-size snapshot, High Quality a full one.
    readonly property bool hqDrawerBlur: { var e = settingsEpoch; return settingsStore.get("App drawer blur", "No") === "Yes"; }
    readonly property real drawerBlurRes: hqMode ? 1 : 0.5
    readonly property int  hqDrawerSlideMs: hqMode ? 320  : 220   // drawer slide duration
    readonly property bool hqAllGamesWarm:  hqMode                // warm the All Games preview during its rest
    // (No halo size knob: the halo PNG's transparent centre is cut for exactly
    // 1.1228x the tile, so any other scale puts the glow's inner edge onto the
    // tile itself. Scaling it broke the halo — leave it at the asset's ratio.)

    // The loader currently on screen — the thing the drawer blur snapshots.
    // Never the root (that would include the drawer and the blur itself).
    readonly property Item activeScreenItem: {
        switch (state) {
        case "showcasescreen":        return showcaseLoader;
        case "allgamesscreen":        return allgamesloader;
        case "gameviewscreen":        return gameviewloader;
        case "settingsscreen":        return settingsloader;
        case "achievementsscreen":    return achievementsloader;
        case "discoverscreen":        return discoverviewloader;
        default:                      return null;
        }
    }

    // One definition of the fanart decode size, used by the crossfade layers
    // AND the prefetcher. They must match exactly, or a prefetched image lands
    // in a different cache entry and the crossfade decodes it all over again.
    // Desktop base mode decodes the background for a 1080p screen even on a
    // bigger one (each move decodes and uploads a new one); High Quality Mode
    // decodes for the real screen. Exactly 1 on Android and at 1080p.
    readonly property real fanartDesktopFactor: (onDesktop && !hqMode) ? 1 / hiResScale : 1
    readonly property size fanartDecodeSize: Qt.size(Math.round(width  * hqFanartScale * fanartDesktopFactor),
                                                     Math.round(height * hqFanartScale * fanartDesktopFactor))
    readonly property int  hqCacheTiles:    hqMode ? 4    : 2     // off-screen row tiles pre-decoded

    // True while a row preview video is actually PLAYING (not just loaded).
    // The tile under it fades its art on this, so the reveal is tied to the
    // first frame rather than to a fixed timer — previously the video ran
    // audibly for ~2.4s behind still-opaque art waiting on a 3s clock.
    property bool rowPreviewPlaying: false

    // Set by a screen that hides its whole UI (Discover's X toggle), so the
    // bottom-left Apps prompt goes with it. Deliberately explicit rather than
    // inferred from currentHelpbarModel being null: the RA screens null that
    // too because they draw their own local help bars, and inferring hid the
    // prompt there as well.
    property bool hideAppsPrompt: false
    property var currentCollection: api.collections.get(currentCollectionIndex)

    // The app drawer replaces Pegasus's own installed-apps tile, so that
    // collection is kept out of the system row everywhere.
    //
    // Matched on NAME, not shortName: the provider's collection and a
    // hand-written "Android Apps" collection both report shortName "android",
    // so shortName can't tell them apart. Hand-made app collections are left
    // alone on purpose — only the provider's own tile is replaced.
    // Windows / Linux: the drawer reads your "PC Apps" collection instead
    // (shortName pcapps also counts), and it's kept off the system row the
    // same way.
    // Settings › System › "App drawer source" (PC only) picks another
    // collection by name; "Auto", or a collection that's gone, means PC Apps.
    readonly property string drawerSourceSetting: {
        var e = settingsEpoch;
        if (!onDesktop) return "Auto";
        var v = settingsStore.get("App drawer source", "Auto") || "Auto";
        if (v === "Auto") return v;
        var n = api.collections.count;
        for (var i = 0; i < n; i++)
            if (api.collections.get(i).name === v) return v;
        return "Auto";
    }
    readonly property string appsCollectionName: !onDesktop ? "Android"
                                               : drawerSourceSetting !== "Auto" ? drawerSourceSetting : "PC Apps"
    function isDrawerCollection(c) {
        if (!c) return false;
        if ((c.name || "").toLowerCase() === appsCollectionName.toLowerCase()) return true;
        return onDesktop && drawerSourceSetting === "Auto" && (c.shortName || "").toLowerCase() === "pcapps";
    }

    // ── Android sources: ONE answer to "what is an app" ───────────────────
    // Every Android-side collection, in the order the system row pins them:
    //   "Android" by NAME   - Pegasus's import, plus any collection of yours
    //                         also named "Android" (Pegasus merges them)
    //   shortName android / androidapps (/ apps)  - your app collections
    //   shortName androidgames                    - your game collections
    // Used by the system row (pins + hide options), the launch rule
    // (androidKindOf) and the App Drawer's sources (drawerCollections).
    readonly property var androidAppShortNames:  ["android", "androidapps", "apps"]
    readonly property var androidGameShortNames: ["androidgames"]
    function isAndroidGamesCollection(c) {
        return !!c && !isDrawerCollection(c)
            && androidGameShortNames.indexOf((c.shortName || "").toLowerCase()) >= 0;
    }
    function isAndroidAppsCollection(c) {
        return !!c && !isDrawerCollection(c)
            && androidAppShortNames.indexOf((c.shortName || "").toLowerCase()) >= 0;
    }
    function isAndroidSourceCollection(c) {
        return isDrawerCollection(c) || isAndroidAppsCollection(c) || isAndroidGamesCollection(c);
    }
    readonly property var drawerCollections: {
        var out = [];
        var n = api.collections.count;          // referenced so this re-runs if collections reload
        var pcGames = pcGamesInDrawer;
        for (var i = 0; i < n; i++) {
            var c = api.collections.get(i);
            if (isAndroidSourceCollection(c) || (pcGames && isPcGamesCollection(c))) out.push(c);
        }
        return out;
    }

    // Windows / Linux, optional (Settings › System › "PC games in the App
    // Drawer", off by default): your PC game collections join the drawer's
    // Games tab. Pegasus's providers name them "Steam", "GOG" and "Lutris";
    // Playnite's are named after the platform ("PC (Windows)" and the like).
    // Shortnames steam / gog / epic / lutris / heroic / pc / windows / linux
    // count too, for collections of your own.
    readonly property bool pcGamesInDrawer: {
        var e = settingsEpoch;
        return onDesktop && settingsStore.get("PC games in App Drawer", "No") === "Yes";
    }
    readonly property var pcGameCollectionNames: ["steam", "gog", "gog.com", "lutris", "heroic", "epic",
        "epic games", "pc", "pc (windows)", "pc (linux)", "pc (dos)", "windows", "linux"]
    function isPcGamesCollection(c) {
        if (!c || !onDesktop || isDrawerCollection(c)) return false;
        return pcGameCollectionNames.indexOf((c.name || "").toLowerCase()) >= 0
            || pcGameCollectionNames.indexOf((c.shortName || "").toLowerCase()) >= 0;
    }

    // What an entry is, judged by the collections it's actually IN (not its
    // title, so a ROM that shares a name with an Android game is unaffected):
    //   android:<package> path (Pegasus import)   -> "import"
    //   genre "Application"                        -> "app"
    //   genre "Emulator"                           -> "emulator"
    //   untagged, in an androidgames collection    -> "game"
    //   untagged, in "Android" / android / androidapps -> "app"
    //   anything else                              -> "" (an ordinary game)
    // Genre tags count anywhere in the library, as the Home hide options do.
    function androidKindOf(game) {
        if (!game) return "";
        if (isPegasusImport(game)) return "import";
        if (hasGenre(game, "application")) return "app";
        if (hasGenre(game, "emulator"))    return "emulator";
        if (hasTag(game, "game"))          return "game";   // Pegasus X's Android collection
        var cl = game.collections;
        if (!cl) return "";
        var inGames = false, inApps = false;
        for (var i = 0; i < cl.count; i++) {
            var c = cl.get(i);
            if (isAndroidGamesCollection(c)) inGames = true;
            else if (isDrawerCollection(c) || isAndroidAppsCollection(c)) inApps = true;
        }
        if (inGames) return "game";
        if (inApps)  return "app";
        return "";
    }

    // Titles of everything in the drawer's collection, used to keep installed
    // apps out of the Showcase rows when "Omit genre: Application" is on.
    //
    // Keyed by TITLE rather than collection because the Showcase rows filter
    // through SortFilterProxyModel, and an ExpressionFilter there only sees
    // model *roles* — a game's collections aren't reachable from inside one.
    //
    // Needed at all because the existing filter tests genre, and the provider's
    // apps get genres from Play Store lookups that frequently fail outright, so
    // most of them carry no genre for that test to match on.
    readonly property var appTitleSet: {
        var set = {};
        var n = api.collections.count;          // referenced so this re-runs if collections reload
        for (var i = 0; i < n; i++) {
            var c = api.collections.get(i);
            // The drawer collection and your app collections (androidapps):
            // all apps to the drawer, so all hidden by "Hide apps".
            if (!isDrawerCollection(c) && !isAndroidAppsCollection(c)) continue;
            var gl = c.games;
            for (var j = 0; j < gl.count; j++) {
                var t = gl.get(j).title;
                if (t) set[t] = true;
            }
        }
        return set;
    }

    // Shared system order (home/platform page + grid LB/RB cycle), per the
    // "System sort" setting. Collections are read THROUGH this index array so
    // every screen orders systems identically without altering Pegasus's order.
    property var sortedColl: buildSortedColl()
    function buildSortedColl() {
        var n = api.collections.count;
        var items = [];
        for (var i = 0; i < n; i++) {
            var c = api.collections.get(i);
            // The drawer covers these collections, so their tiles are redundant:
            // "Android" + android/androidapps (PC Apps on Windows/Linux) stay
            // off the system row, and androidgames stays on it. (Build 442:
            // fixed at the old defaults of the two Hide settings, now gone;
            // a saved other value is ignored.)
            if (isDrawerCollection(c) || isAndroidAppsCollection(c)) continue;
            items.push({
                idx:   i,
                name:  (c.name || "").toLowerCase(),
                year:  Utils.systemYear(c.shortName),
                maker: Utils.systemMaker(c.shortName),
                count: c.games ? c.games.count : 0,
                pin:   systemPinRank(c.shortName, c.name)
            });
        }
        var mode = settings.SystemSort;
        items.sort(function(a, b) {
            // Pinned systems (Android, Android apps, Android games) always lead.
            if (a.pin !== b.pin) {
                if (a.pin === -1) return 1;
                if (b.pin === -1) return -1;
                return a.pin - b.pin;
            }
            if (a.pin !== -1) return 0;

            var alpha = (a.name < b.name) ? -1 : (a.name > b.name ? 1 : 0);

            if (mode === "Alphabetical (Z-A)")
                return -alpha;
            if (mode === "Release year (oldest)" || mode === "Release year") {
                if (a.year !== b.year) {
                    if (a.year === 9999) return 1;
                    if (b.year === 9999) return -1;
                    return a.year - b.year;
                }
                return alpha;
            }
            if (mode === "Release year (newest)") {
                if (a.year !== b.year) {
                    if (a.year === 9999) return 1;
                    if (b.year === 9999) return -1;
                    return b.year - a.year;
                }
                return alpha;
            }
            if (mode === "Manufacturer") {
                if (a.maker !== b.maker) return a.maker < b.maker ? -1 : 1;
                if (a.year !== b.year) return a.year - b.year;
                return alpha;
            }
            if (mode === "Game count (most)") {
                if (a.count !== b.count) return b.count - a.count;
                return alpha;
            }
            if (mode === "Game count (fewest)") {
                if (a.count !== b.count) return a.count - b.count;
                return alpha;
            }
            if (mode === "Default") {
                return a.idx - b.idx;
            }
            return alpha;
        });
        var arr = [];
        for (var k = 0; k < items.length; k++) arr.push(items[k].idx);
        return arr;
    }
    // Android tiles lead the system row, always in this order:
    //   0  "Android"               (Pegasus import, plus yours named "Android")
    //   1  android / androidapps   (your app collections; "apps" kept as an alias)
    //   2  androidgames            (your game collections)
    // Name is checked before shortName: the import's shortName is "android"
    // too, and it must stay first.
    function systemPinRank(sn, nm) {
        var s = (sn || "").toLowerCase();
        var nmm = (nm || "").toLowerCase();
        if (nmm === appsCollectionName.toLowerCase()) return 0;
        if (androidGameShortNames.indexOf(s) >= 0 || nmm === "android games") return 2;
        if (androidAppShortNames.indexOf(s) >= 0 || nmm === "android apps" || nmm === "apps") return 1;
        return -1;
    }
    property var currentGame
    property var launchingGame: null         // game shown on the launch splash
    property var launchingFile: null         // multi-disc: the disc picked before the splash
    property bool launchSuspended: false     // true once the app has backgrounded for a launch
    property int  launchSplashDelay: {       // ms the splash is held before launch, from the "Launch screen delay" setting (seconds)
        var v = parseFloat(settings.LaunchScreenDelay);
        return isNaN(v) ? 600 : Math.round(v * 1000);
    }

    // Stored variables for page navigation
    property int storedHomePrimaryIndex: 0
    property int storedHomeSecondaryIndex: 0
    property int storedCollectionIndex: 0
    property int storedCollectionGameIndex: 0
    property int storedAllGamesIndex: 0
    // Where My games & apps was (its page, opened system or group, tab and
    // tile). That screen is unloaded behind Game details and rebuilt on
    // return; it reads this back so it opens where you left it.
    property var libPageState: null
    // Keeps GameView alive after first visit so returning from Settings never shows a blank page.
    // Set to true by gameviewloader.onLoaded; never reset, so the component is only created once.
    property bool gameviewLoaded: false

    // Reset the stored game index when changing collections
    onCurrentCollectionIndexChanged: storedCollectionGameIndex = 0

    // Filtering options
    property bool showFavs: false
    property var sortByFilter: ["title", "lastPlayed", "playCount", "rating"]
    property int sortByIndex: 0
    property var orderBy: Qt.AscendingOrder
    property string searchTerm: ""
    property string searchMode: "Title"
    property var    genreSelected: []   // grid genre filter (multi-select; [] = All)
    // Turn a selected genre into a regex matching it as a whole comma-token
    function genreToPattern(g) {
        if (g === "" || g === "All") return "";
        var esc = g.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
        return "(^|,\\s*)" + esc + "(\\s*,|$)";
    }
    // Multi-genre: regex matching ANY selected genre as a whole comma-token
    function genresToPattern(arr) {
        if (!arr || arr.length === 0) return "";
        var parts = [];
        for (var i = 0; i < arr.length; i++)
            parts.push(arr[i].replace(/[.*+?^${}()|[\]\\]/g, "\\$&"));
        return "(^|,\\s*)(" + parts.join("|") + ")(\\s*,|$)";
    }
    property bool steam: currentCollection.name === "Steam"
    function steamExists() {
        for (i = 0; i < api.collections.count; i++) {
            if (api.collections.get(i).name === "Steam") {
                return true;
            }
            return false;
        }
    }

    // Functions for switching currently active collection
    function toggleFavs() {
        showFavs = !showFavs;
    }

    function cycleSort() {
        if (sortByIndex < sortByFilter.length - 1)
            sortByIndex++;
        else
            sortByIndex = 0;
    }

    function toggleOrderBy() {
        if (orderBy === Qt.AscendingOrder)
            orderBy = Qt.DescendingOrder;
        else
            orderBy = Qt.AscendingOrder;
    }

    // Launch the current game
    // ── Robust SFX helpers ────────────────────────────────────────────────
    // stop() before play() forces a clean restart on every call, so rapid
    // retriggers (scrolling, cycling, etc.) never drop a play() the way Qt's
    // SoundEffect otherwise does when one is already in-flight.
    // Every move plays one of these, so they also stamp when you last did
    // something (lastNavMs): background work waits for a quiet moment.
    property double lastNavMs: 0
    // (Build 432) Each skips when its own volume (master x its own, 0 when
    // its switch is off) is 0.
    function playNav()    { lastNavMs = Date.now(); if (sfxNavVol <= 0) return; sfxNav.stop();    sfxNav.play(); }
    function playAccept() { lastNavMs = Date.now(); if (sfxSelectVol <= 0) return; sfxAccept.stop(); sfxAccept.play(); }
    function playBack()   { lastNavMs = Date.now(); if (sfxBackVol <= 0) return; sfxBack.stop();   sfxBack.play(); }
    function playToggle() { lastNavMs = Date.now(); if (sfxToggleVol <= 0) return; sfxToggle.stop(); sfxToggle.play(); }
    function playTabLeft()  { if (sfxTabLeftVol <= 0) return; sfxTabLeft.stop();  sfxTabLeft.play(); }
    function playTabRight() { if (sfxTabRightVol <= 0) return; sfxTabRight.stop(); sfxTabRight.play(); }
    // The nav click for a pointer coming onto a button (hover). A tap, or a
    // click with hover off, "enters" a MouseArea as it presses it, and that
    // press plays its own sound a moment later: no nav click for those.
    // With hover on it is looked at a turn later, when a press has landed.
    function playNavHover(area) {
        if (!area || !area.hoverEnabled) return;
        Qt.callLater(function navAfterHover() { if (!area.pressed) playNav(); });
    }

    // The drawer plays two sounds in sequence. Called back-to-back they land on
    // the same instant and sound stacked, so the second is delayed just long
    // enough for the first to be heard as its own note. SoundEffect exposes no
    // duration, hence a fixed gap; adjust interval to taste.
    Timer { id: drawerOpenChime;  interval: 140; onTriggered: playTabRight() }
    Timer { id: drawerCloseChime; interval: 140; onTriggered: playTabLeft()  }

    // ── Multi-disc: ask for the disc BEFORE the launch splash ──────────────
    // Every launch path calls askDisc() first. A game with more than one file
    // opens the disc picker and the launch is replayed once a disc is chosen
    // (discReady lets that second call through); launchDelay then starts the
    // chosen file instead of the game, so Pegasus doesn't ask again.
    property bool discReady: false
    property string discKind: ""
    property var discGame: null
    property var discPrevFocus: null
    function askDisc(game, kind) {
        if (discReady) { discReady = false; return false; }
        launchingFile = null;
        var g = (game !== null && game !== undefined) ? game : currentGame;
        if (!g || !g.files || g.files.count < 2) return false;
        discKind = kind;
        discGame = game;
        discPrevFocus = Window.activeFocusItem;
        playAccept();
        discPicker.openFor(g);
        return true;
    }
    function discChosen(index) {
        var g = (discGame !== null && discGame !== undefined) ? discGame : currentGame;
        launchingFile = g.files.get(index);
        discReady = true;
        if (discKind === "ra")            launchGameFromRA(discGame);
        else if (discKind === "discover") launchGameFromDiscover(discGame);
        else if (discKind === "drawer")   launchAppFromDrawer(discGame);
        else                              launchGame(discGame);
        discReady = false;
    }

    // ── The theme's own record of the last launch ─────────────────────────
    // The hero follows Pegasus's "last played", which Pegasus only writes
    // once a game has FINISHED (and skips while a library scan runs). On
    // Android that happens the moment the game starts; on Windows/Linux only
    // after it closes, and some setups never record it. So the theme notes
    // each launch itself, and the hero uses it when it's newer than what
    // Pegasus reports. When Pegasus did record the game, its time is later,
    // so nothing changes.
    function rememberLaunch(game) {
        if (!game) return;
        var path = (game.files && game.files.count > 0) ? game.files.get(0).path : "";
        api.memory.set("lastLaunch", JSON.stringify({ t: Date.now(), title: game.title, path: path }));
    }
    // -> { game, index, t } for the remembered launch, or null. The library
    // search is cached against the stored text, so it runs once per launch.
    property string lastLaunchKey: ""
    property var lastLaunchCache: null
    function lastLaunchRecord() {
        if (!api.memory.has("lastLaunch")) return null;
        var raw = api.memory.get("lastLaunch");
        if (raw === lastLaunchKey) return lastLaunchCache;
        lastLaunchKey = raw;
        lastLaunchCache = null;
        var r;
        try { r = JSON.parse(raw); } catch (e) { return null; }
        if (!r || !r.title) return null;
        var all = api.allGames.toVarArray();
        for (var i = 0; i < all.length; i++) {
            var g = all[i];
            if (!g || g.title !== r.title) continue;
            var p = (g.files && g.files.count > 0) ? g.files.get(0).path : "";
            if (r.path && p !== r.path) continue;
            lastLaunchCache = { game: g, index: i, t: r.t };
            break;
        }
        return lastLaunchCache;
    }

    function launchGame(game) {
        if (askDisc(game, "game")) return;
        launchingGame = (game !== null) ? game : currentGame;
        launchGameScreen();
        saveCurrentState(launchingGame);
        launchDelay.restart();          // hold the splash, then launch (see launchDelay)
    }

    // Launch from the RetroAchievements pages. Identical to launchGame() except
    // the return target is rewritten to the Showcase: coming back into a
    // stale achievements page (possibly for a game reached via search) isn't
    // useful. lastState must be replaced BEFORE saveCurrentState() serializes it.
    function launchGameFromRA(game) {
        if (askDisc(game, "ra")) return;
        launchingGame = (game !== null) ? game : currentGame;
        launchGameScreen();             // pushes the RA screen onto the history
        navigator.setStack(["showcasescreen"]);  // ...replaced: return to the Showcase
        searchReturnDepth = -1;          // stack rewritten: no search to return to
        guideReturnDepth = -1;
        saveCurrentState(launchingGame);
        launchDelay.restart();
    }

    // ── Return from a game ────────────────────────────────────────────────
    // Everything needed to come back to the same screen is saved as ONE
    // memory key, "Resume", written once at launch. It used to be ten keys:
    // every api.memory.set rewrites the whole settings file, so a launch
    // cost ten full rewrites right before the game started. Games are saved
    // by identity (system + ROM path + title), not by their position in the
    // library, so a rescan, a late SD card or an import can't bring you back
    // to the wrong game.
    function gameKey(g) {
        if (!g) return null;
        var c = (g.collections && g.collections.count > 0) ? g.collections.get(0).shortName : "";
        var p = (g.files && g.files.count > 0) ? (g.files.get(0).path || "") : "";
        return { c: c, p: p, t: g.title || "" };
    }

    // ── A game's id ───────────────────────────────────────────────────────
    // The game's identity (system | ROM path | title), the same identity
    // Resume uses; pins, groups and Home keep games by it. (The name is the
    // old shelf's. Build 477: Progressing, Backlogged and Completed are
    // gone; their "Shelf" memory key is left where it was, unread.)
    function shelfId(g) { var k = gameKey(g); return k ? (k.c + "|" + k.p + "|" + k.t) : ""; }

    // ── Home: pins, group rows, Jump back in ──────────────────────────────
    // What the Home page keeps, all in memory, read here so Home (rebuilt on
    // every return) and My games & apps share one copy:
    //   HomePins   up to 4 keys pinned to the front of Jump back in: a game
    //              id (shelfId) or "sys:<shortName>" for a system tile. The
    //              Groups page's "Pins" group is these games.
    //   HomeGroups the group keys shown as rows under the promo tiles
    //              ("fav", "list:goto", "own:<name>"; a saved "shelf:" key
    //              from before build 477 is skipped as it's read).
    //   HomeHidden game ids taken off Jump back in ("Remove from this list").
    readonly property int homePinCap: 4
    // Build 376: ten groups on Home (the console's limit; the eleventh asks
    // to make room: the library's room dialog), at most 40 games and apps
    // in a group (every add checks: groupFull).
    readonly property int homeGroupCap: 10
    readonly property int groupItemCap: 40
    readonly property int goToCap: 40                     // Go-to games (build 392: was 20, now as a group)
    // PLACEHOLDER wording (build 376): what a full group says, wherever an
    // add is refused. To be replaced with the console's text.
    readonly property string groupFullText: "This group is full. A group can have up to " + groupItemCap + " games and apps."
    function loadIdList(mem, cap) {
        var v = api.memory.has(mem) ? api.memory.get(mem) : null, out = [];
        if (v && v.length !== undefined) for (var i = 0; i < v.length && out.length < cap; i++) if (typeof v[i] === "string") out.push(v[i]);
        return out;
    }
    property var homePins: {
        // Build 153's "Pins" group becomes the Home pins: its first four.
        if (!api.memory.has("HomePins") && api.memory.has("Pins")) { var l = loadIdList("Pins", homePinCap); api.memory.set("HomePins", l); return l; }
        return loadIdList("HomePins", homePinCap);
    }
    // (Build 477: the old shelf's "shelf:" keys are skipped, not rewritten.)
    property var homeGroups: loadIdList("HomeGroups", homeGroupCap + 3).filter(function(k) { return String(k).indexOf("shelf:") !== 0; }).slice(0, homeGroupCap)
    property var homeHidden: loadIdList("HomeHidden", 500)
    property int homeEpoch: 0
    function homePinned(key) { var e = homeEpoch; return !!key && homePins.indexOf(key) >= 0; }
    // The games among the pins (no "sys:" keys), for the Pins group.
    function homePinGames() { var e = homeEpoch, out = []; for (var i = 0; i < homePins.length; i++) if (homePins[i].indexOf("sys:") !== 0) out.push(homePins[i]); return out; }
    // -> "added" | "removed" | "full"
    function toggleHomePin(key) {
        if (!key) return "";
        var l = homePins.slice(), i = l.indexOf(key);
        if (i >= 0) l.splice(i, 1);
        else { if (l.length >= homePinCap) return "full"; l.push(key); }
        homePins = l; homeEpoch++; api.memory.set("HomePins", l);
        return i >= 0 ? "removed" : "added";
    }
    function homeGroupOn(key) { var e = homeEpoch; return homeGroups.indexOf(key) >= 0; }
    function toggleHomeGroup(key) {
        if (!key) return "";
        var l = homeGroups.slice(), i = l.indexOf(key);
        if (i >= 0) l.splice(i, 1);
        // A new group goes to the top of Home's groups (build 376).
        else { if (l.length >= homeGroupCap) return "full"; l.unshift(key); }
        homeGroups = l; homeEpoch++; api.memory.set("HomeGroups", l);
        return i >= 0 ? "removed" : "added";
    }
    // ── Games set to Home (build 378) ──────────────────────────────
    // Separate from the pins: Pin to Home puts a game (or a system) in the
    // top row, four at most (HomePins); Set to Home gives one game or app a
    // row of its own after the group rows, ten at most, newest on top
    // (HomeGames: game ids, shelfId, in Home's order).
    readonly property int homeGameCap: 10
    property var homeGames: loadIdList("HomeGames", homeGameCap)
    function homeGameOn(id) { var e = homeEpoch; return !!id && homeGames.indexOf(id) >= 0; }
    // -> "added" | "removed" | "full"
    function toggleHomeGame(id) {
        if (!id) return "";
        var l = homeGames.slice(), i = l.indexOf(id);
        if (i >= 0) l.splice(i, 1);
        else { if (l.length >= homeGameCap) return "full"; l.unshift(id); }
        homeGames = l; homeEpoch++; api.memory.set("HomeGames", l);
        return i >= 0 ? "removed" : "added";
    }
    function saveHomeGames(l) { homeGames = l.slice(); homeEpoch++; api.memory.set("HomeGames", homeGames); }
    // Set to Home / Remove from Home from any menu: the eleventh asks to
    // make room (gameRoom, below). -> the toggle's answer.
    function setHomeGameFrom(g) {
        var id = shelfId(g); if (!id) return "";
        var r = toggleHomeGame(id);
        if (r === "full") openGameRoom(g.title || "");
        return r;
    }
    // A game set to Home, from its id: its api.allGames row (the id index).
    function homeGameAt(id) {
        var e = homeEpoch;
        if (!id || !idRowsReady) return null;
        var r = idRowMap[id];
        return r === undefined ? null : api.allGames.get(r);
    }
    // The newest achievements this session has read for a game: kept here so
    // the game card's Achievements panel and a Home game row share them.
    // { id, got, of, recent: [{ title, badge, when, points, desc }] } (newest
    // first). Build 385, for a Set to Home row's carousel: also `closest`,
    // the locked one the most players have (RetroAchievements reports no
    // partial progress), and `random`, a locked one picked once, for when
    // RA sends no player counts. Each { title, desc, badge, points, pct }.
    property var raCardCache: ({})
    // Build 380: the one loader both use (the game card's, moved here). One
    // request a game a session: a second ask while one is out waits for it.
    property var raCardWaiting: ({})
    function raCardLoad(id, done) {
        if (id <= 0) return;
        if (raCardCache[id]) { if (done) done(raCardCache[id]); return; }
        if (raCardWaiting[id]) { if (done) raCardWaiting[id].push(done); return; }
        raCardWaiting[id] = done ? [done] : [];
        cheevosData.raRequest("GetGameInfoAndUserProgress",
            "u=" + encodeURIComponent(cheevosData.raUserName) + "&g=" + id,
            function(resp) {
                var got = 0, of = 0, list = [], locked = [], a = resp.Achievements || {};
                var players = Number(resp.NumDistinctPlayers || resp.NumDistinctPlayersCasual || 0);
                for (var k in a) {
                    var x = a[k]; of++;
                    var when = Date.parse(x.DateEarnedHardcore || x.DateEarned || "");
                    if (isNaN(when)) {
                        locked.push({ title: x.Title || "", desc: x.Description || "", points: x.Points || 0,
                                      awarded: Number(x.NumAwarded || 0),
                                      pct: players > 0 ? Number(x.NumAwarded || 0) / players : -1,
                                      badge: x.BadgeName ? "https://media.retroachievements.org/Badge/" + x.BadgeName + "_lock.png" : "" });
                        continue;
                    }
                    got++;
                    list.push({ title: x.Title || "", when: when, points: x.Points || 0, desc: x.Description || "",
                                badge: x.BadgeName ? "https://media.retroachievements.org/Badge/" + x.BadgeName + ".png" : "" });
                }
                list.sort(function(p, q) { return q.when - p.when; });
                var closest = null;
                for (var li = 0; li < locked.length; li++)
                    if (locked[li].awarded > 0 && (!closest || locked[li].awarded > closest.awarded)) closest = locked[li];
                var c = { id: id, got: got, of: of, recent: list.slice(0, 3), closest: closest,
                          random: locked.length > 0 ? locked[Math.floor(Math.random() * locked.length)] : null };
                var cache = {}; for (var ck in raCardCache) cache[ck] = raCardCache[ck];   // a new object: bindings re-read it
                cache[id] = c; raCardCache = cache;
                var cbs = raCardWaiting[id] || []; delete raCardWaiting[id];
                for (var i = 0; i < cbs.length; i++) cbs[i](c);
            },
            function() { delete raCardWaiting[id]; });          // failed: a later ask may try again
    }
    // Build 380: the games set to Home ask for their achievements themselves,
    // so a row has its achievement without the game card having been opened:
    // one request a game (ten at most), once a session, a few seconds apart,
    // only for a game matched on RetroAchievements, only with a login. Never
    // from scrolling: the set of games, the game list or the login starting
    // it. A game whose console list isn't on this device yet (-1) is tried
    // again when the queue next runs; the queue never downloads one.
    property var raHomeAsked: ({})                     // RA game id -> true, this session
    function raHomeQueue() { if (cheevosData.raUserName !== "" && homeGames.length > 0) raHomeTimer.restart(); }
    onHomeGamesChanged: raHomeQueue()
    onIdRowsReadyChanged: raHomeQueue()
    Connections { target: cheevosData; ignoreUnknownSignals: true; function onRaUserNameChanged() { root.raHomeQueue(); } }
    Timer {
    id: raHomeTimer
        interval: 2500; repeat: true
        property int idle: 0
        onTriggered: {
            if (cheevosData.raUserName === "" || !idRowsReady) { stop(); return; }
            var unknown = false;
            for (var i = 0; i < homeGames.length; i++) {
                var g = homeGameAt(homeGames[i]); if (!g) continue;
                var sn = g.collections && g.collections.count > 0 ? g.collections.get(0).shortName : "";
                var rid = cheevosData.quickGameId(g.title, sn, g);
                if (rid < 0) { unknown = true; continue; }
                if (rid === 0 || raHomeAsked[rid] || raCardCache[rid]) continue;
                raHomeAsked[rid] = true;
                console.log("[home] achievements for " + g.title + " (RA " + rid + ")");
                raCardLoad(rid, null);
                return;                                    // one at a time, a few seconds apart
            }
            // Nothing left to ask: stop (a console list still missing gets a
            // few more looks, then waits for the next start of the queue).
            if (unknown && ++idle < 6) return;
            idle = 0; stop();
        }
    }

    function homeHiddenHas(id) { var e = homeEpoch; return !!id && homeHidden.indexOf(id) >= 0; }
    function setHomeHidden(id, on) {
        if (!id) return;
        var l = homeHidden.slice(), i = l.indexOf(id);
        if (on && i < 0) l.push(id); else if (!on && i >= 0) l.splice(i, 1); else return;
        homeHidden = l; homeEpoch++; api.memory.set("HomeHidden", l);
    }
    // A group's name, for a Home row's title.
    function homeGroupName(key) {
        if (key === "fav") return "Favorites";
        if (key === "list:goto") return "Go-to games";
        if (key === "list:pins") return "Pins";
        if (key.indexOf("own:") === 0) return key.substring(4);
        return key;
    }
    // A group's game ids, for a Home row (the auto groups aren't pinnable).
    function homeGroupIds(key) {
        var e = homeEpoch;
        if (key === "list:goto") return loadIdList("GoTo", goToCap);
        if (key === "list:pins") return homePinGames();
        if (key.indexOf("own:") === 0) { var g = api.memory.has("Groups") ? api.memory.get("Groups") : {}; return (g[key.substring(4)] || []).slice(0, groupItemCap); }
        return [];
    }
    // Home's own options, live (Settings bumps settingsEpoch on every save).
    // Build 156: the "Top row tiles" list runs 4..9 (it ran 9..4, so Right
    // stepped the count down). A saved pick keeps its value; its index is
    // recomputed once so Settings shows the right row.
    // Build 156 turned "UI Scale" 1.0–1.5 into text-size steps; build 158
    // settled on three (Small 1.0, Medium 1.25, Large 1.5). An older value,
    // number or step name, is rewritten as the nearest of the three, with
    // the row's index, once.
    // (Build 466) It works on the three steps it was written for (Small
    // 1.08, Medium 1.25, Large 1.5: its own table, threeSteps), since
    // textSteps is now two; migrateTextSize2 below then makes them two.
    readonly property var threeSteps: ({ "Small": 1.08, "Medium": 1.25, "Large": 1.5 })
    function nearestThree(f) {
        var best = "Small", d = 9;
        for (var k in threeSteps) { var dd = Math.abs(threeSteps[k] - f); if (dd < d) { d = dd; best = k; } }
        return best;
    }
    function migrateTextSize() {
        var done = settingsStore.get("Text size steps3", "") === "1";
        if (!settingsStore.has("UI Scale")) { settingsStore.set("Text size steps3", "1"); return; }
        var v = String(settingsStore.get("UI Scale", "Small"));
        // Build 156's names overlap the new ones with other values (its
        // Medium was 1.1, its Large 1.25): read them by their old values once.
        var old156 = { "Default": 1.0, "Medium": 1.1, "Large": 1.25, "Larger": 1.4, "Largest": 1.5 };
        var step;
        if (!done && old156[v] !== undefined) step = nearestThree(old156[v]);
        else if (threeSteps[v] !== undefined || textSteps[v] !== undefined) { if (!done) settingsStore.set("Text size steps3", "1"); return; }
        else { var f = parseFloat(v); step = nearestThree(isNaN(f) ? 1.08 : f); }
        var steps = ["Small", "Medium", "Large"];
        settingsStore.set("UI Scale", step);
        settingsStore.set("UI ScaleIndex", steps.indexOf(step));
        settingsStore.set("Text size steps3", "1");
    }
    // (Build 466) Two steps: Standard (the old Small, 1.08) and Large (the
    // old Medium, 1.25). Small becomes Standard; Medium and the old Large
    // (1.5) become Large; anything else is snapped by textStepOf. Once, with
    // its own done flag; after migrateTextSize, so build 156's names have
    // already become steps (Default ends on Standard, Largest on Large).
    function migrateTextSize2() {
        if (settingsStore.get("Text size steps2", "") === "1") return;
        if (settingsStore.has("UI Scale")) {
            var v = String(settingsStore.get("UI Scale", "Standard"));
            var map = { "Small": "Standard", "Medium": "Large", "Large": "Large", "Standard": "Standard" };
            var step = map[v] !== undefined ? map[v] : textStepOf(v);
            settingsStore.set("UI Scale", step);
            settingsStore.set("UI ScaleIndex", ["Standard", "Large"].indexOf(step));
            console.log("[text] text size " + v + " -> " + step);
        }
        settingsStore.set("Text size steps2", "1");
    }
    // (Build 431) High Quality Mode became Resolution: on = Ultra, off or
    // never set = High, so nobody's device gets heavier or softer. Once.
    function migrateResolution() {
        if (settingsStore.has("Resolution")) return;
        var v = settingsStore.get("High Quality Mode", "No") === "Yes" ? "Ultra (4K)" : "High (1080p)";
        settingsStore.set("ResolutionIndex", ["Ultra (4K)", "High (1080p)", "Base (720p)"].indexOf(v));
        settingsStore.set("Resolution", v);
    }
    // (Build 437) "Mute navigation sounds" (key "Menu sounds") is gone; the
    // navigation volume is the one master. Once: a "No" (saved, or the
    // Windows default) becomes Menu Volume 0, and "Menu sounds" is saved as
    // "Yes" so this never runs again. Sound that was on doesn't change.
    function migrateMenuSounds() {
        if (String(settingsStore.get("Menu sounds", menuSoundsDefault)) !== "No") return;
        settingsStore.set("Menu Volume", "0.00");
        settingsStore.set("Menu sounds", "Yes");
        settingsStore.set("Menu soundsIndex", 0);
        console.log("[sound] Mute navigation sounds was on: navigation volume set to 0%");
    }
    // (Build 469) Once: the Startup chime switch is gone, so a saved value is
    // dropped. The chime plays for everyone; the navigation volume is its
    // only control (0% silences it).
    function migrateStartupChimeSwitch() {
        if (!settingsStore.has("Sound: startup chime")) return;
        var was = settingsStore.get("Sound: startup chime", "");
        settingsStore.unset("Sound: startup chime");
        settingsStore.unset("Sound: startup chimeIndex");
        console.log("[sound] startup chime switch removed (was " + was + ")");
    }
    // (Build 446) Once: All games becomes an override of the Library's
    // Default layout (the Systems keys). If its six values match the
    // default's (3D Box counts as Box Art) it uses the default ("All Games -
    // Use theme settings" = Yes), otherwise it keeps its own (No). Nothing
    // else is written, so Full library looks the same either way.
    function migrateAllGamesOverride() {
        if (settingsStore.get("All Games override migrated", "") === "1") return;
        settingsStore.set("All Games override migrated", "1");
        function norm(v) { v = String(v); return v === "3D Box" ? "Box Art" : v; }
        var pairs = [["AllGames Tile Style", "Grid Thumbnail"], ["AllGames Tile Ratio", "Grid Ratio"],
                     ["AllGames Items per row", "Number of columns"], ["AllGames Tile Art", "Grid art"],
                     ["AllGames Tile Logo", "Grid Game Logo"], ["AllGames Tile titles", "Systems Tile titles"]];
        var same = true;
        for (var i = 0; i < pairs.length; i++)
            if (norm(settingsStore.get(pairs[i][0])) !== norm(settingsStore.get(pairs[i][1]))) { same = false; break; }
        settingsStore.set("All Games - Use theme settings", same ? "Yes" : "No");
        console.log("[library] All games " + (same ? "matches the Default layout: uses it" : "differs from the Default layout: keeps its own"));
    }
    // (Build 488) Once: Layout and Tile size replace Tile shape's Box Art
    // on the Default, Tile ratio and Tiles per row. All games is the
    // Default: when it had its own settings they become the Default first.
    // Tiles per row 3-4 -> Large, 5 -> Medium, 6-8 -> Small, for the
    // Default, each system and each page; the old keys stay as they were.
    // System overrides keep their shape (Box Art included).
    function migrateTileSize() {
        var st = settingsStore;
        if (st.get("Tile size migrated", "") === "1") return;
        st.set("Tile size migrated", "1");
        function put(k, v, order) {
            st.set(k, v);
            if (order) { var i = order.split(",").indexOf(String(v)); if (i >= 0) st.set(k + "Index", i); }
        }
        function sizeOf(n) { n = parseInt(n); return !n ? "Medium" : n <= 4 ? "Large" : n === 5 ? "Medium" : "Small"; }
        function shapeOf(t) { t = String(t); return t === "Box Art" || t === "3D Box" ? "Tall" : t; }
        var copied = false;
        if (st.get("All Games - Use theme settings", "Yes") === "No") {
            copied = true;
            // What All games saved (build 493: only saved values, so a fresh
            // install writes nothing and keeps the Default's own defaults).
            if (st.has("AllGames Tile Style"))    st.set("Grid Thumbnail", st.get("AllGames Tile Style"));
            if (st.has("AllGames Items per row")) st.set("Number of columns", st.get("AllGames Items per row"));
            if (st.has("AllGames Tile Art"))      put("Grid art", st.get("AllGames Tile Art"), "Fanart,Screenshot,Boxfront");
            if (st.has("AllGames Tile Logo"))     put("Grid Game Logo", st.get("AllGames Tile Logo"), "Yes,No");
            if (st.has("AllGames Tile titles"))   put("Systems Tile titles", st.get("AllGames Tile titles"), "On focus,Always,Never");
        }
        if (st.has("Grid Thumbnail")) put("Grid Thumbnail", shapeOf(st.get("Grid Thumbnail")), "Square,Tall,Wide");
        if (st.has("Number of columns")) put("Grid Tile size", sizeOf(st.get("Number of columns")), "Small,Medium,Large");
        var n = 0;
        for (var c = 0; c < api.collections.count; c++) {
            var sn = api.collections.get(c).shortName || "";
            if (sn && st.has(sn + " - Tiles per row")) { st.set(sn + " - Tile size", sizeOf(st.get(sn + " - Tiles per row"))); n++; }
        }
        ["Games page - ", "Apps page - ", "History page - "].forEach(function(pg) {
            if (st.has(pg + "Tiles per row")) st.set(pg + "Tile size", sizeOf(st.get(pg + "Tiles per row")));
            if (st.has(pg + "Tile shape"))    st.set(pg + "Tile shape", shapeOf(st.get(pg + "Tile shape")));
        });
        console.log("[library] Tile size: Default " + st.get("Grid Thumbnail") + " " + st.get("Grid Tile size")
                    + (copied ? " (from All games' own settings)" : "") + ", " + n + " system(s) moved");
    }
    // (Build 490) Once: Box ratio keeps the existing ratio choices. A system
    // with its own settings on Box Art keeps its saved Tile ratio as its Box
    // ratio (same formula, so its tiles look the same); a Box ratio of 1.00
    // or more, saved by build 488-489 as height / width, goes back to that scale.
    function migrateBoxRatio() {
        var st = settingsStore;
        if (st.get("Box ratio migrated", "") === "1") return;
        st.set("Box ratio migrated", "1");
        var n = 0;
        for (var c = 0; c < api.collections.count; c++) {
            var sn = api.collections.get(c).shortName || "";
            if (!sn) continue;
            var k = sn + " - Box ratio";
            if (st.has(k) && st.get(k) !== "Auto") {
                var v = parseFloat(st.get(k));
                // 1.00 or more can only be 488's h / w (the old choices end at
                // 0.99): back to the old scale (h = w x 1.4 x r / 0.66).
                if (v >= 1.0) {
                    var r = Math.max(0.25, Math.min(0.99, Math.round(v * 0.66 / 1.4 * 100) / 100));
                    st.set(k, r.toFixed(2)); n++;
                }
                continue;
            }
            var shape = String(st.get(sn + " - Tile shape", ""));
            if (st.get(sn + " - Use theme settings", "Yes") === "No" && (shape === "Box Art" || shape === "3D Box")
                && st.has(sn + " - Tile ratio")) {
                st.set(k, String(st.get(sn + " - Tile ratio"))); n++;
            }
        }
        console.log("[library] Box ratio: " + n + " system(s) kept their ratio");
    }
    // (Build 445) Once: Hide apps from Home or Hide emulators from Home on
    // turns on Hide system apps, which now does both.
    function migrateHomeHides() {
        if (settingsStore.get("Home hides migrated", "") === "1") return;
        settingsStore.set("Home hides migrated", "1");
        if (String(settingsStore.get("Omit genre: Application from Showcase", "No")) !== "Yes"
            && String(settingsStore.get("Omit genre: Emulator from Showcase", "No")) !== "Yes") return;
        settingsStore.set("Show apps in Jump back in", "No");
        settingsStore.set("Show apps in Jump back inIndex", 1);
        console.log("[home] Hide apps / Hide emulators from Home was on: Hide system apps turned on");
    }
    // (Build 452) Top by Genre 2 is gone, and Box Art is for System rows
    // only. Once: a row saved as Top by Genre 2 takes the first of System,
    // Most Played, Favorites, Top by Developer, Top by Publisher that no
    // other row uses (None if all are); a row that isn't System on Box Art
    // (or the old 3D Box) becomes Tall. Every saved Content Index is
    // rewritten too: the lists lost an entry. The lists match Settings'
    // Home rows (collectionsSettingsModel).
    readonly property var homeRowContent: [
        "Recently Played,Most Played,Recommended,Top by Publisher,Top by Developer,Top by Genre,System,None,Favorites",
        "Most Played,Recommended,Top by Publisher,Top by Developer,Top by Genre,System,None,Favorites,Recently Played",
        "Top by Publisher,Top by Developer,Top by Genre,System,None,Favorites,Recently Played,Most Played,Recommended",
        "Top by Genre,System,Top by Developer,None,Favorites,Recently Played,Most Played,Recommended,Top by Publisher",
        "None,Favorites,Recently Played,Most Played,Recommended,Top by Publisher,Top by Developer,Top by Genre,System",
        "None,Favorites,Recently Played,Most Played,Recommended,Top by Publisher,Top by Developer,Top by Genre,System"
    ]
    readonly property var homeRowShapes: ["Wide,Tall,Square,Box Art", "Tall,Square,Wide,Box Art", "Wide,Tall,Square,Box Art",
                                          "Tall,Square,Wide,Box Art", "Wide,Tall,Square,Box Art", "Wide,Tall,Square,Box Art"]
    // The first source no other row uses, for a row left on Top by Genre 2.
    function homeGenre2Swap(values, n) {
        var order = ["System", "Most Played", "Favorites", "Top by Developer", "Top by Publisher"];
        for (var i = 0; i < order.length; i++) {
            var used = false;
            for (var k = 0; k < values.length; k++) if (k !== n && values[k] === order[i]) used = true;
            if (!used) return order[i];
        }
        return "None";
    }
    function migrateHomeRows() {
        if (settingsStore.get("Home rows migrated", "") === "1") return;
        settingsStore.set("Home rows migrated", "1");
        var vals = [], n;
        for (n = 0; n < 6; n++) vals.push(String(settingsStore.get("Collection " + (n + 1))));
        for (n = 0; n < 6; n++) {
            var key = "Collection " + (n + 1), list = homeRowContent[n].split(",");
            if (vals[n] === "Top by Genre 2") {
                vals[n] = homeGenre2Swap(vals, n);
                settingsStore.set(key, vals[n]);
                console.log("[home] " + key + " was Top by Genre 2: now " + vals[n]);
            }
            if (settingsStore.has(key) || settingsStore.has(key + "Index")) {
                var ci = list.indexOf(vals[n]);
                if (ci >= 0) settingsStore.set(key + "Index", ci);
            }
            var tk = key + " - Thumbnail", shape = String(settingsStore.get(tk));
            if (vals[n] !== "System" && (shape === "Box Art" || shape === "3D Box")) {
                settingsStore.set(tk, "Tall");
                settingsStore.set(tk + "Index", homeRowShapes[n].split(",").indexOf("Tall"));
                console.log("[home] " + key + " (" + vals[n] + ") was on " + shape + ": now Tall");
            }
        }
    }
    function migrateTopRowIndex() {
        if (!settingsStore.has("Top row tiles") || settingsStore.get("Top row tiles migrated", "") === "1") return;
        var v = String(settingsStore.get("Top row tiles", "9")), i = ["4", "5", "6", "7", "8", "9"].indexOf(v);
        if (i >= 0) settingsStore.set("Top row tilesIndex", i);
        settingsStore.set("Top row tiles migrated", "1");
    }
    readonly property int jumpTiles: { var e = settingsEpoch; var n = parseInt(settingsStore.get("Top row tiles", "9")); return isNaN(n) ? 9 : Math.max(4, Math.min(9, n)); }

    // ── Screen size ──────────────────────────────────────────────────────
    // The panel's diagonal in inches from Qt's physical size (0 when the
    // platform doesn't report one), for the [screen] log line and the
    // Display row. (Build 466: every install starts on Standard text; a
    // small screen no longer starts on the bigger step.)
    readonly property real screenInches: {
        var pd = Screen.pixelDensity;   // px per mm
        if (!(pd > 0)) return 0;
        var wmm = Screen.width / pd, hmm = Screen.height / pd;
        return Math.sqrt(wmm * wmm + hmm * hmm) / 25.4;
    }
    readonly property string screenLine: Math.round(Screen.width) + "×" + Math.round(Screen.height) + (screenInches > 0 ? ", " + screenInches.toFixed(1) + " in" : "")
    function applyDeviceDefaults() {
        console.log("[screen] " + (screenInches > 0 ? screenInches.toFixed(1) + " in" : "size unknown") + " " + Math.round(Screen.width) + "x" + Math.round(Screen.height));
    }
    // System badges on Home's tiles (Jump back in, group and collection
    // rows). Off by default: the console's Home tiles carry none.
    readonly property bool homeBadges: { var e = settingsEpoch; return settingsStore.get("System badges on Home", "No") === "Yes"; }
    readonly property bool jumpShowApps: { var e = settingsEpoch; return settingsStore.get("Show apps in Jump back in", "Yes") === "Yes"; }
    // What Home's third and fourth tiles show (Settings › Home). Third:
    // Retro Game Pass (the fanart slideshow of your own games) or Game Pass
    // (Microsoft's live "Recently added" cloud list). Fourth: Xbox news or
    // Play something new.
    readonly property string homeTile4: { var e = settingsEpoch; var v = settingsStore.get("Home tile 4", "Xbox news"); return v === "Play something new" ? v : "Xbox news"; }
    // The news tile shows its picture and headline; the XBOX WIRE pill only
    // by choice (Settings › Home › "News tile: show Xbox Wire label"). Build
    // 178's "News tile: show headline" is no longer read: the headline
    // always shows.
    readonly property bool newsWireLabel: { var e = settingsEpoch; return settingsStore.get("News tile: show Xbox Wire label", "No") === "Yes"; }
    readonly property string homeTile2: { var e = settingsEpoch; return settingsStore.get("Home tile 2", "Random genre") === "Random genre" ? "Random genre" : "RetroAchievements"; }
    readonly property string homeTile3: { var e = settingsEpoch; return settingsStore.get("Home tile 3", "Game Pass") === "Game Pass" ? "Game Pass" : "Retro Game Pass"; }
    readonly property string retroFrom: { var e = settingsEpoch; return settingsStore.get("Retro Game Pass: games from", "All games"); }
    readonly property int retroEveryMs: { var e = settingsEpoch; var v = parseInt(settingsStore.get("Retro Game Pass: change every", "20 s"), 10); return (isNaN(v) ? 20 : v) * 1000; }
    // Build 172: "New on Game Pass" moved from the fourth tile to the third.
    function migrateHomeTiles() {
        // Its list lost an entry: Play something new moved from 3rd to 2nd.
        if (settingsStore.get("Home tile 4", "") === "Play something new") settingsStore.set("Home tile 4Index", 1);
        if (settingsStore.get("Home tile 4", "") !== "New on Game Pass") return;
        settingsStore.set("Home tile 3", "Game Pass"); settingsStore.set("Home tile 3Index", 1);
        settingsStore.set("Home tile 4", "Xbox news"); settingsStore.set("Home tile 4Index", 0);
        console.log("[home] fourth tile New on Game Pass -> third tile Game Pass, fourth Xbox news");
    }

    // ── Cloud play (the Game Pass tile) ─────────────────────────────────
    // Apps Pegasus imported that can play Xbox Cloud Gaming. Better xCloud
    // (github.com/redphx/better-xcloud-android) is matched by title: its
    // package name isn't published.
    function appEntryWhere(test) {
        var idx = appLib.appIndex;
        for (var i = 0; i < idx.length; i++) if (test(idx[i])) return idx[i].g;
        return null;
    }
    function xboxAppEntry() {
        var pk = ["com.gamepass", "com.microsoft.xboxone.smartglass", "com.microsoft.xboxone.smartglass.beta", "com.microsoft.xcloud"];
        return appEntryWhere(function(e) { return pk.indexOf(e.pkg) >= 0; });
    }
    function betterXcloudEntry() {
        // (and by its package, com.redphx.betterxc: streamplan.js knows all three ways)
        return appEntryWhere(function(e) { return StreamPlan.serviceOf(e) === "bxc"; });
    }
    // ── Play with streaming (a Steam or Xbox game you have no copy of) ───
    // The streaming apps Pegasus imported: Better xCloud, the Xbox app,
    // GeForce NOW (streamplan.js: found). The single achievement view's main
    // action offers them (RAProgressTab's pop-up) when there is at least one.
    readonly property var streamApps: { var e = settingsEpoch; return StreamPlan.found(appLib.appIndex); }
    readonly property bool streamAny: platform.isAndroid && StreamPlan.any(streamApps)
    // A row of that pop-up: the game itself where the app takes a link for
    // it (Better xCloud, an Xbox Cloud Gaming game), else the app's home.
    // Qt says whether an app took the link (the hand-over's result, as for
    // Twitch); nothing did: the app is launched instead. Plain Qt.
    function launchStream(row, game) {
        var steps = StreamPlan.plan(row, game, true), idx = appLib.appIndex;
        console.log(StreamPlan.logLine(row, game));
        if (steps.length > 0 && steps[0].link) {
            if (Qt.openUrlExternally(steps[0].link)) return true;
            console.log("[stream] nothing took " + steps[0].link + ": " + row.service + " app");
            steps = StreamPlan.plan(row, game, false).slice(1);
        }
        var i = steps.length > 0 && steps[0].app ? streamApps[steps[0].app] : -1;
        if (!(i >= 0) || !idx[i]) { console.log("[stream] " + row.service + " isn't among the apps any more"); return false; }
        launchGameFromRA(idx[i].g);
        return true;
    }
    // "Play cloud games with": the choices this device has, best first.
    readonly property var cloudPlayOptions: {
        var e = settingsEpoch, a = appLib.appIndex, out = [];
        if (platform.isAndroid) {
            if (betterXcloudEntry()) out.push("Better xCloud");
            if (xboxAppEntry()) out.push("Xbox app");
        } else if (platform.isWindows) out.push("Xbox app");
        out.push("Browser");
        return out;
    }
    readonly property string cloudPlayWith: {
        var e = settingsEpoch, o = cloudPlayOptions, v = settingsStore.get("Play cloud games with", "");
        if (o.indexOf(v) >= 0) return v;
        // (Build 493) Never chosen: Browser when it's offered, else the first.
        return !settingsStore.has("Play cloud games with") && o.indexOf("Browser") >= 0 ? "Browser" : o[0];
    }
    // Opens a Game Pass game ({ title, id, link }) the chosen way.
    function playCloud(it) {
        if (!it) return false;
        var how = cloudPlayWith;
        console.log("[cloud] " + it.title + " (" + it.id + ") with " + how);
        if (how === "Better xCloud" || (how === "Xbox app" && platform.isAndroid)) {
            var app = how === "Better xCloud" ? betterXcloudEntry() : xboxAppEntry();
            if (app) {
                // Neither app takes a game to open: it starts on its home.
                cloudSignals.cloudToast(how === "Better xCloud" ? "Opening Better xCloud: find " + it.title + " there" : "Opening the Xbox app: find " + it.title + " there");
                launchGame(app);
                return true;
            }
        }
        if (how === "Xbox app" && platform.isWindows) {
            var uri = "msxbox://game/?productId=" + it.id;
            if (Qt.openUrlExternally(uri)) { console.log("[cloud] opened " + uri); return true; }
            console.log("[cloud] " + uri + " didn't open: browser");
        }
        console.log("[cloud] open " + it.link);
        return Qt.openUrlExternally(it.link);
    }
    QtObject { id: cloudSignals; signal cloudToast(string text) }
    // A Twitch stream: the Twitch app first, the browser when no app takes
    // the link (Social's Live on Twitch, a game's Watch). On Android the
    // app's own link goes first (twitch://stream/<login>); Qt says whether
    // an app took it, which is the hand-over's result and not a check that
    // the app is installed, and when none did the web page is opened. Off
    // Android the web page, as before. The order is twitchlink.js's
    // (twitchOpenPlan); plain Qt, the same on Pegasus and Pegasus X.
    // login: the channel's login name (Helix user_login), not its display name.
    function openTwitchStream(login, webUrl) {
        var l = TwitchLink.cleanLogin(login), android = platform.isAndroid;
        var first = TwitchLink.twitchOpenPlan(l, webUrl, android, true), appLink = android && first.length > 0 && first[0].indexOf("twitch://") === 0;
        var took = appLink ? Qt.openUrlExternally(first[0]) : false;
        if (took) { console.log("[twitch] app " + l); return true; }
        var rest = TwitchLink.twitchOpenPlan(l, webUrl, android, false);
        var web = rest.length > 0 ? rest[rest.length - 1] : "";
        if (web === "" || web.indexOf("twitch://") === 0) return false;
        console.log(appLink ? "[twitch] no app: browser " + l : "[twitch] browser " + l);
        return Qt.openUrlExternally(web);
    }
    readonly property var promoTilesOn: {
        var e = settingsEpoch;
        return [settingsStore.get("Home box: Browse your games", "Yes") === "Yes",
                settingsStore.get("Home box: RetroAchievements", "Yes") === "Yes",
                settingsStore.get("Home box: Fanart slideshow", "Yes") === "Yes",
                settingsStore.get("Home box: Play something new", "Yes") === "Yes"];
    }
    // The status bar's items per page (Settings › Status bar): "Clock on
    // Home" and so on. (Build 493) Unsaved, statusDefault decides: the clock,
    // battery and headset on Home and the Guide, Wi-Fi on Home, controllers
    // in the Guide; everything else off. Settings reads the same default.
    readonly property var statusOnByDefault: ({
        "Clock": ["Home", "Guide menu"], "Battery": ["Home", "Guide menu"], "Headset": ["Home", "Guide menu"],
        "Wi-Fi": ["Home"], "Controllers": ["Guide menu"], "Bluetooth": []
    })
    function statusDefault(item, page) {
        var l = statusOnByDefault[item];
        return l === undefined || l.indexOf(page) >= 0 ? "Yes" : "No";
    }
    function statusItemOn(page, item) { var e = settingsEpoch; return page === "" || settingsStore.get(item + " on " + page, statusDefault(item, page)) === "Yes"; }
    // The page Settings opens on next (Customise Home, the RA box).
    property string settingsStartPage: ""
    // Group membership, from memory, for Home's More options (My games &
    // apps keeps its own live copies and re-reads memory when it's rebuilt).
    function groupKeyHas(key, g) {
        var e = homeEpoch, id = shelfId(g);
        if (!g || !id) return false;
        if (key === "fav") return !!g.favorite;
        if (key === "list:goto") return loadIdList("GoTo", goToCap).indexOf(id) >= 0;
        if (key === "list:pins") return homePinned(id);
        if (key.indexOf("own:") === 0) { var m = api.memory.has("Groups") ? api.memory.get("Groups") : {}; var l = m[key.substring(4)]; return !!l && l.indexOf(id) >= 0; }
        return false;
    }
    // -> "added" | "removed" | "full"
    function toggleGroupKey(key, g) {
        var id = shelfId(g); if (!g || !id) return "";
        if (key === "fav") return toggleGameFavorite(g);
        if (key === "list:goto") {
            var l = loadIdList("GoTo", goToCap), i = l.indexOf(id);
            if (i >= 0) l.splice(i, 1); else { if (l.length >= goToCap) return "full"; l.push(id); }
            api.memory.set("GoTo", l); homeEpoch++;
            return i >= 0 ? "removed" : "added";
        }
        if (key === "list:pins") return toggleHomePin(id);
        if (key.indexOf("own:") === 0) {
            var name = key.substring(4), m0 = api.memory.has("Groups") ? api.memory.get("Groups") : {}, m = {};
            for (var k in m0) m[k] = m0[k].slice();
            if (!m[name]) m[name] = [];
            var j = m[name].indexOf(id);
            if (j < 0 && m[name].length >= groupItemCap) return "full";
            // The Favorites group (build 495): ticking it is favoriting.
            if (isFavGroupName(name)) return setGameFavorite(g, j < 0);
            if (j >= 0) m[name].splice(j, 1); else m[name].push(id);
            api.memory.set("Groups", m); homeEpoch++;
            return j >= 0 ? "removed" : "added";
        }
        return "";
    }
    // ── Favorites is a group (build 495) ─────────────────────────────────
    // Favoriting a game also puts it in your group named "Favorites" (any
    // case), made the first time it's needed and never twice; unfavoriting
    // takes it out. Same storage as every group of yours ("Groups"). Every
    // favorite toggle in the theme comes here. A full group says so; the
    // game is still a favorite.
    function isFavGroupName(n) { return String(n || "").trim().toLowerCase() === "favorites"; }
    function favGroupName() {
        var own = ownGroupNamesAll();
        for (var i = 0; i < own.length; i++) if (isFavGroupName(own[i])) return own[i];
        return "";
    }
    // -> "added" | "removed" | ""
    function setGameFavorite(g, on) {
        if (!g || typeof g.favorite === "undefined") return "";
        on = on === true;
        if (g.favorite !== on) g.favorite = on;
        var id = shelfId(g);
        if (id) {
            var m0 = api.memory.has("Groups") ? api.memory.get("Groups") : {}, m = {}, k;
            for (k in m0) m[k] = (m0[k] && m0[k].slice) ? m0[k].slice() : [];
            var name = favGroupName(), changed = false;
            if (on) {
                if (name === "") { name = "Favorites"; m[name] = []; changed = true; }
                if (m[name].indexOf(id) < 0) {
                    if (m[name].length >= groupItemCap) showNote(groupFullText);
                    else { m[name].push(id); changed = true; }
                }
            } else if (name !== "") {
                var j = m[name].indexOf(id);
                if (j >= 0) { m[name].splice(j, 1); changed = true; }
            }
            if (changed) { api.memory.set("Groups", m); groupListEpoch++; }
        }
        homeEpoch++;
        console.log("[favorites] " + (on ? "added " : "removed ") + id);
        return on ? "added" : "removed";
    }
    function toggleGameFavorite(g) { return g ? setGameFavorite(g, !g.favorite) : ""; }
    function ownGroupNamesAll() { var e = homeEpoch, m = api.memory.has("Groups") ? api.memory.get("Groups") : {}, a = []; for (var k in m) a.push(k); a.sort(); return a; }

    // ── The group list (build 347) ────────────────────────────────────────
    // ONE list for the library's Groups page and the Guide's My games &
    // apps: Favorites, Go-to games, Pins, then your own groups ("Groups"),
    // in the order Move groups saves in "GroupOrder" (either screen). A key
    // the saved order doesn't have (nothing saved yet, a new group) follows
    // it: the three, then your own A-Z. A gone group's key is skipped.
    // The groups themselves stay where they were (favorite flags, GoTo,
    // HomePins, Groups); HomeGroups (Add to Home) is separate.
    // Build 373: no built-in groups. Every group is one you made (as the
    // console's: no default groups); Favorites, Go-to games and Pins were
    // turned into groups of yours once (migrateBuiltinGroups), so the list
    // is your groups alone, in your order.
    property int groupListEpoch: 0
    function groupListKeys() {
        var e = homeEpoch, le = groupListEpoch, i;
        var all = [], own = ownGroupNamesAll();
        for (i = 0; i < own.length; i++) all.push("own:" + own[i]);
        var have = {}, used = {}, out = [];
        for (i = 0; i < all.length; i++) have[all[i]] = true;
        var saved = api.memory.has("GroupOrder") ? api.memory.get("GroupOrder") : null;
        if (saved && saved.length !== undefined)
            for (i = 0; i < saved.length; i++) {
                var k = saved[i];
                if (typeof k === "string" && have[k] === true && !used[k]) { out.push(k); used[k] = true; }
            }
        for (i = 0; i < all.length; i++) if (!used[all[i]]) out.push(all[i]);
        return out;
    }
    function saveGroupOrder(keys) { api.memory.set("GroupOrder", keys.slice()); groupListEpoch++; }
    function groupOwnIds(name) { var m = api.memory.has("Groups") ? api.memory.get("Groups") : {}; return (m[name] || []).slice(); }
    // Why a name can't be used for a group of yours: "" when it can.
    function groupNameProblem(name, except) {
        var n = String(name || "").trim(), l = n.toLowerCase();
        if (n === "") return "empty";
        var own = ownGroupNamesAll();
        for (var i = 0; i < own.length; i++) if (own[i].toLowerCase() === l && own[i] !== except) return "taken";
        return "";
    }
    // The console's default name for a new group: "Group N", the lowest N
    // no group has (build 373; the Guide's Create has its own copy).
    function nextGroupName() {
        for (var i = 1; i < 1000; i++) if (groupNameProblem("Group " + i, "") === "") return "Group " + i;
        return "Group";
    }
    // DELETE ALL GROUPS (build 373): every group of yours, each as Delete
    // group does it (its games stay; it leaves the order and Home).
    function deleteAllOwnGroups() {
        var own = ownGroupNamesAll();
        for (var i = 0; i < own.length; i++) deleteOwnGroup(own[i]);
    }
    // ── Built-in groups become yours (build 373, once) ────────────────────
    // Favorites (Pegasus's favourite flags) and Pins (the games among
    // Home's pins) were groups the theme made. Each one that has games
    // becomes a group of yours with the same name and the same games, in
    // the place it had in your group order, and on Home if it was there.
    // Nothing is taken away: the favourite flags and Home's pins stay as
    // they are; they just no longer make groups. Empty ones aren't made.
    // Go-to games isn't copied: it is My games & apps' Games page (GoTo),
    // which keeps it whole, and stays a Home row if it was one; it just
    // isn't listed among the groups. Runs once ("GroupsBuiltinDone").
    function migrateBuiltinGroups() {
        if (api.memory.has("GroupsBuiltinDone")) return;
        var m0 = api.memory.has("Groups") ? api.memory.get("Groups") : {}, m = {}, k, i;
        for (k in m0) m[k] = (m0[k] && m0[k].slice) ? m0[k].slice() : [];
        var fav = [];
        for (i = 0; i < api.allGames.count; i++) {
            var g = api.allGames.get(i);
            if (g && g.favorite) { var id = shelfId(g); if (id && fav.indexOf(id) < 0) fav.push(id); }
        }
        var pins = [];
        var hp = loadIdList("HomePins", homePinCap);
        if (!api.memory.has("HomePins") && api.memory.has("Pins")) hp = loadIdList("Pins", homePinCap);
        for (i = 0; i < hp.length; i++) if (hp[i].indexOf("sys:") !== 0) pins.push(hp[i]);
        var made = {};                                  // old key -> new key
        function take(oldKey, name, ids) {
            if (ids.length === 0) return;
            var nm = name;
            if (m[nm]) { for (var j = 0; j < ids.length; j++) if (m[nm].indexOf(ids[j]) < 0) m[nm].push(ids[j]); }
            else m[nm] = ids.slice();
            made[oldKey] = "own:" + nm;
        }
        take("fav", "Favorites", fav);
        // (Build 392: Pins no longer becomes a group; Home's pins stay pins.)
        // The order you had (the saved one, else build 347's: the three,
        // then yours A-Z), with the old keys renamed or dropped.
        var old = ["fav", "list:goto", "list:pins"];
        var ownOld = []; for (k in m0) ownOld.push(k); ownOld.sort();
        for (i = 0; i < ownOld.length; i++) old.push("own:" + ownOld[i]);
        var saved = api.memory.has("GroupOrder") ? api.memory.get("GroupOrder") : null, order = [], used = {};
        if (saved && saved.length !== undefined)
            for (i = 0; i < saved.length; i++) if (typeof saved[i] === "string" && old.indexOf(saved[i]) >= 0 && !used[saved[i]]) { order.push(saved[i]); used[saved[i]] = true; }
        for (i = 0; i < old.length; i++) if (!used[old[i]]) order.push(old[i]);
        var newOrder = [];
        for (i = 0; i < order.length; i++) {
            var nk = order[i].indexOf("own:") === 0 ? order[i] : made[order[i]];
            if (nk && newOrder.indexOf(nk) < 0) newOrder.push(nk);
        }
        // Home's group rows: the same, renamed or dropped.
        var hg = loadIdList("HomeGroups", homeGroupCap), nh = [];
        for (i = 0; i < hg.length; i++) {
            var hk = (hg[i] === "fav" || hg[i] === "list:pins") ? made[hg[i]] : hg[i];
            if (hk && nh.indexOf(hk) < 0) nh.push(hk);
        }
        api.memory.set("Groups", m);
        api.memory.set("GroupOrder", newOrder);
        api.memory.set("HomeGroups", nh);
        homeGroups = nh.filter(function(k) { return k.indexOf("shelf:") !== 0; });     // (build 477)
        api.memory.set("GroupsBuiltinDone", "1");
        homeEpoch++; groupListEpoch++;
        console.log("[groups] built-in groups made yours: " + JSON.stringify(made));
    }
    // A new group of yours (the library's newOwnGroup and the Guide's Create
    // both come here): an existing name just takes the game.
    function addOwnGroup(name, g) {
        name = (name || "").trim(); if (name === "") return false;
        var m0 = api.memory.has("Groups") ? api.memory.get("Groups") : {}, m = {};
        for (var k in m0) m[k] = m0[k].slice();
        if (!m[name]) m[name] = [];
        if (g) {
            var id = shelfId(g);
            if (id && m[name].indexOf(id) < 0) {
                if (m[name].length >= groupItemCap) showNote(groupFullText);
                else m[name].push(id);
            }
        }
        api.memory.set("Groups", m);
        homeEpoch++; groupListEpoch++;
        return true;
    }
    // Rename: same games, same place in the order (and on Home, if it's
    // there). False when the new name is empty or taken.
    function renameOwnGroup(from, to) {
        to = (to || "").trim();
        if (to === from) return true;
        if (groupNameProblem(to, from) !== "") return false;
        var m0 = api.memory.has("Groups") ? api.memory.get("Groups") : {}, m = {};
        if (!m0[from]) return false;
        for (var k in m0) m[k === from ? to : k] = m0[k].slice();
        api.memory.set("Groups", m);
        var ok = "own:" + from, nk = "own:" + to;
        var order = groupListKeys().map(function(x) { return x === ok ? nk : x; });
        api.memory.set("GroupOrder", order);
        var hi = homeGroups.indexOf(ok);
        if (hi >= 0) { var hl = homeGroups.slice(); hl[hi] = nk; homeGroups = hl; api.memory.set("HomeGroups", hl); }
        homeEpoch++; groupListEpoch++;
        return true;
    }
    // Delete: the group only (its games stay), out of the order and off Home.
    function deleteOwnGroup(name) {
        var m0 = api.memory.has("Groups") ? api.memory.get("Groups") : {}, m = {};
        for (var k in m0) if (k !== name) m[k] = m0[k].slice();
        api.memory.set("Groups", m);
        var key = "own:" + name;
        if (api.memory.has("GroupOrder")) {
            var o = api.memory.get("GroupOrder"), l = [];
            if (o && o.length !== undefined) for (var i = 0; i < o.length; i++) if (o[i] !== key) l.push(o[i]);
            api.memory.set("GroupOrder", l);
        }
        if (homeGroupOn(key)) toggleHomeGroup(key);
        homeEpoch++; groupListEpoch++;
    }
    // The badge plate for a game's system (assets/images/sysbadge), and the
    // logo it falls back to, for tiles outside My games & apps.
    function systemBadgeSource(g) {
        if (!g) return "";
        if (!onDesktop && isAppEntry(g)) return "../assets/images/sysbadge/cat_" + (hasGenre(g, "emulator") ? "emulator" : isPegasusImport(g) ? "app" : "game") + ".png";
        if (!g.collections || g.collections.count < 1) return "";
        var c = g.collections.get(0);
        return (c && c.shortName) ? "../assets/images/sysbadge/" + Utils.processPlatformName(c.shortName) + ".png" : "";
    }
    // A game's system shortName, for the drawn system badge (build 333,
    // Global/sysbadges.js); "" for an app (it keeps its category plate).
    // A game's own system collection (build 342), for its tile's system badge
    // or strip. A game in several collections lists them in Pegasus's order
    // (A-Z: a PSX game also in a GBA collection came back gba first), so
    // get(0) gave the wrong system. Now: one of `prefer` (the collections a
    // filter has picked) when the game is in one; else the collection whose
    // shortName is a folder in the game's file path (roms/psx/...); else
    // get(0) as before. (game.files and shortName are stock Pegasus FE.)
    function gameSystemCollection(g, prefer) {
        if (!g || !g.collections || g.collections.count < 1) return null;
        var n = g.collections.count, i, k;
        if (n === 1) return g.collections.get(0);
        if (prefer) for (k = 0; k < prefer.length; k++)
            for (i = 0; i < n; i++) if (prefer[k] && g.collections.get(i) === prefer[k]) return g.collections.get(i);
        var path = (g.files && g.files.count > 0) ? String(g.files.get(0).path || "").toLowerCase() : "";
        if (path !== "") {
            var segs = path.split(/[\/\\]/);
            for (i = 0; i < n; i++) {
                var sn = String(g.collections.get(i).shortName || "").toLowerCase();
                if (sn !== "" && segs.indexOf(sn) >= 0) return g.collections.get(i);
            }
        }
        return g.collections.get(0);
    }
    function systemShortOf(g) {
        if (!g) return "";
        // An Android app tile: games and emulators get drawn badges (build
        // 334); other apps keep their category plate.
        // (build 339: Pegasus-imported Android apps get the APPS badge, were the plate)
        if (!onDesktop && isAppEntry(g)) return hasGenre(g, "emulator") ? "@emulators" : isPegasusImport(g) ? "@apps" : "@androidgames";
        var c = gameSystemCollection(g, null);   // (build 342: was get(0))
        return c && c.shortName ? String(c.shortName) : "";
    }
    function tileSystemLogo(g) {
        if (!g) return "";
        if (!onDesktop && isAppEntry(g)) return "../assets/images/logospng/android.png";
        return (g.collections && g.collections.count > 0) ? (systemLogoSource(g.collections.get(0)) || "") : "";
    }
    // A system's background art for a tile pinned to Home (the shipped
    // .webp set, or the collection's own).
    function sysArtSource(c) {
        if (!c) return "";
        if (c.assets && c.assets.background) return c.assets.background;
        return "../assets/images/systembackground/" + Utils.processPlatformName(c.shortName) + ".webp";
    }
    // Home's geometry, from the console: 99 px side margins and 28 px
    // between the top row's tiles at 1080p (vpx is 720-based: 66 and 19).
    readonly property real homeMargin: vpx(66)
    readonly property real homeGap: vpx(19)
    readonly property real homeContentW: width - homeMargin * 2
    // Home's square tile, the gap between Home's tiles and where they start
    // (build 392, the console's, measured for the collection rows in build
    // 383): 277 px, 13 px and 105 px at 1080p. The Square collection rows,
    // the group rows and the Set to Home rows' first tile all use them.
    readonly property real homeSquare: vpx(277 / 1.5)
    readonly property real homeTileGap: vpx(13 / 1.5)
    readonly property real homeTileX: vpx(105 / 1.5)

    // Finds the games for a list of keys in one pass over the library.
    function resolveGameKeys(keys) {
        var out = [], want = 0;
        for (var k = 0; k < keys.length; k++) { out.push(null); if (keys[k]) want++; }
        for (var i = 0; i < api.allGames.count && want > 0; i++) {
            var g = api.allGames.get(i);
            for (var j = 0; j < keys.length; j++) {
                var key = keys[j];
                if (!key || out[j] || g.title !== key.t) continue;
                var gk = gameKey(g);
                if (gk.p === key.p && gk.c === key.c) { out[j] = g; want--; }
            }
        }
        return out;
    }

    function saveCurrentState(game, fromDrawer) {
        settingsStore.flush();          // pending settings reach disk before the game runs
        var nav = navigator.serialize(gameKey);
        api.memory.set('Resume', {
            v: 1,
            state: nav.state,
            lastState: nav.lastState,
            lastGame: nav.lastGame,
            game: gameKey(game),
            collection: currentCollectionIndex,
            homePrimary: storedHomePrimaryIndex,
            libScope: libraryScope,
            libIndex: storedAllGamesIndex,
            libPage: (allgamesloader.item && allgamesloader.item.snapshotPage) ? allgamesloader.item.snapshotPage() : libPageState,
            homeSecondary: storedHomeSecondaryIndex,
            collectionGame: storedCollectionGameIndex,
            fromDrawer: !!fromDrawer
        });
    }

    // Pegasus is still running (instant return, the "press any button"
    // fallback, a cancelled splash or a failed launch): nothing to restore.
    // Without this the key outlived the session and the NEXT cold start,
    // possibly days later, jumped back to that old screen.
    function clearResume() {
        if (api.memory.has('Resume')) api.memory.unset('Resume');
    }

    // Read once at startup. (Build 455) It IS a live binding (api.memory
    // notifies), so it went false the moment returnedFromGame() cleared the
    // key, before Home was built: Home never restored its rows. The start of
    // Component.onCompleted assigns it to itself, which keeps the first value.
    property bool fromGame: api.memory.has('Resume')
    function returnedFromGame() {
        var r = api.memory.get('Resume');
        api.memory.unset('Resume');
        if (!r || r.v !== 1) return;

        var keys = [r.game].concat(r.lastGame || []);
        var games = resolveGameKeys(keys);

        storedHomePrimaryIndex    = r.homePrimary || 0;
        storedHomeSecondaryIndex  = r.homeSecondary || 0;
        currentCollectionIndex    = r.collection || 0;
        storedCollectionGameIndex = r.collectionGame || 0;
        // Back from a game always lands on Home: My games & apps' place
        // isn't brought back (its page, tab and tile start fresh).
        storedAllGamesIndex = 0;
        libPageState = null;
        libraryScope = -1;
        if (games[0]) currentGame = games[0];

        // Back from a game: always Home, wherever it was launched from (the
        // saved screen and back stack are no longer used to reopen it).
        navigator.restore("showcasescreen", [], games.slice(1).filter(function(g) { return g !== null; }));
    }

    // Older builds saved ten separate keys (and "To Game"). Removed once,
    // without restoring from them: if they're still here they're stale.
    // ── Settings schema 2 (build 40) ──────────────────────────────────────
    // All Games and Systems became separate (their own View, titles and
    // previews), each system follows Systems or has its own without a master
    // switch, and Game details' "More like this" rows got their own preview
    // settings. Runs once; every new key starts from exactly what the
    // screen showed before, so nothing changes on update.
    function migrateSettingsV2() {
        var st = settingsStore;
        if (String(st.get("Settings schema", "1")) !== "1") return;
        function put(k, v, order) {
            st.set(k, v);
            if (order) { var i = order.split(",").indexOf(String(v)); if (i >= 0) st.set(k + "Index", i); }
        }
        function copyIf(from, to, order) { if (st.has(from) && !st.has(to)) put(to, st.get(from), order); }
        var yn = "Yes,No", titlesOrder = "On focus,Always,Never";
        // Titles: the Library had none of its own (it used the Home rows').
        if (!st.has("AllGames Tile titles")) put("AllGames Tile titles", gameTitleMode, titlesOrder);
        if (!st.has("Systems Tile titles"))  put("Systems Tile titles",  gameTitleMode, titlesOrder);
        // View: one setting used to cover All Games and every system.
        if (!st.has("Systems View")) put("Systems View", st.get("All Games View", "List"), "List,Grid");
        // "Same as All view": the systems used All Games' tile rows.
        if (st.get("Library system tiles follow All", "No") === "Yes") {
            put("Grid Thumbnail",    st.get("AllGames Tile Style"),    "Wide,Tall,Square,Box Art,3D Box");
            st.set("Grid Ratio", st.get("AllGames Tile Ratio"));
            if (st.has("AllGames Tile RatioIndex")) st.set("Grid RatioIndex", st.get("AllGames Tile RatioIndex"));
            put("Grid art",          st.get("AllGames Tile Art"),      "Fanart,Screenshot,Boxfront");
            put("Grid Game Logo",    st.get("AllGames Tile Logo"),     yn);
            put("Number of columns", st.get("AllGames Items per row"), "3,4,5,6,7,8");
        }
        // Previews: the systems used All Games'; the grids and "More like
        // this" rows used Home's hide-logo rule; "More like this" used
        // Home's preview and sound.
        copyIf("AllGames Video preview",     "Systems Video preview", yn);
        copyIf("All games menu video audio", "Systems video audio",   yn);
        copyIf("Hide logo when thumbnail video plays", "AllGames Grid hide logo on video", yn);
        copyIf("Hide logo when thumbnail video plays", "Systems Grid hide logo on video",  yn);
        // The list's two hide rows become one choice.
        var hb = st.get("AllGames Hide box art on video", "No") === "Yes";
        var hl = st.get("AllGames Hide logo on video", "No") === "Yes";
        var lh = (hb && hl) ? "Both" : hb ? "Box art" : hl ? "Logo" : "None";
        var lhOrder = "None,Box art,Logo,Both";
        if (!st.has("AllGames List hide on video")) put("AllGames List hide on video", lh, lhOrder);
        if (!st.has("Systems List hide on video"))  put("Systems List hide on video",  lh, lhOrder);
        // No more master switch: overrides it kept switched off stay off.
        if (st.get("Per-system tile settings", "No") !== "Yes") {
            for (var c = 0; c < api.collections.count; c++) {
                var k = (api.collections.get(c).shortName || "") + " - Use theme settings";
                if (st.get(k, "Yes") === "No") st.set(k, "Yes");
            }
        }
        ["Per-system tile settings", "Library system tiles follow All",
         "AllGames Hide box art on video", "AllGames Hide logo on video"].forEach(function(k) {
            st.unset(k); st.unset(k + "Index");
        });
        st.set("Settings schema", "2");
        st.flush();
    }

    function dropLegacyResumeKeys() {
        if (!api.memory.has('To Game') && !api.memory.has('savedState')) return;
        ['To Game', 'savedState', 'savedGame', 'savedCollection', 'lastState', 'lastGame',
         'storedHomePrimaryIndex', 'storedHomeSecondaryIndex', 'storedCollectionIndex',
         'storedCollectionGameIndex', 'From App Drawer'].forEach(function(k) {
            if (api.memory.has(k)) api.memory.unset(k);
        });
    }

    // Theme settings
    // Background -> { background, text, gradientstart, gradientend }.
    // Xbox has two: Dark and Light. Dark is the dashboard's own surface
    // (#1F1F1F, sampled from the Series achievements page); Light is an
    // estimate (#F2F2F2), Xbox doesn't publish it. Names saved before
    // build 67 are read as Dark, except White, which is Light.
    // theme (below) uses the saved one; Settings uses the live one.
    function backgroundPalette(name) {
        if (name === "Light" || name === "White")
            return { background: "#f2f2f2", text: "#101010", gradientstart: "#00f2f2f2", gradientend: "#FFf2f2f2" };
        return { background: "#1f1f1f", text: "#ebebeb", gradientstart: "#001f1f1f", gradientend: "#FF1f1f1f" };
    }
    // Once per start: a pre-67 background is saved as Dark or Light, with
    // the row index Settings draws from in the new order.
    function migrateBackground() {
        if (!api.memory.has("Color Background")) return;
        var v = api.memory.get("Color Background");
        var nv = (v === "Light" || v === "White") ? "Light" : "Dark";
        if (nv !== v) api.memory.set("Color Background", nv);
        var i = nv === "Light" ? 1 : 0;
        if (api.memory.get("Color BackgroundIndex") !== i) api.memory.set("Color BackgroundIndex", i);
    }

    // Accent presets: name -> [main, mid, dark]. Order = the Settings list.
    readonly property var accentPresets: ({
        "Xbox Green": ["#107c10", "#155715", "#102b14"],
        "Ocean Blue": ["#1081ca", "#105080", "#10314f"],
        "Azure":      ["#1073d6", "#134e8a", "#133157"],
        "Cobalt":     ["#193e91", "#102c69", "#101836"],
        "Purple":     ["#744da9", "#4c208a", "#24153b"],
        "Orchid":     ["#b144c0", "#671a73", "#38163d"],
        "Magenta":    ["#bf1077", "#731247", "#4a102e"],
        "Crimson":    ["#a21025", "#691117", "#450710"],
        "Red":        ["#e31123", "#851414", "#471010"],
        "Orange":     ["#eb8c10", "#a55f10", "#4f300e"],
        "Brown":      ["#724f2f", "#553518", "#301d01"],
        "Steel":      ["#677488", "#3e4b61", "#222b38"],
        "Lime":       ["#54a81b", "#107c10", "#103610"],
        "Teal":       ["#108272", "#115e50", "#102b26"],
        "Sea Teal":   ["#148282", "#13585e", "#103033"],
        "Flame":      ["#eb4910", "#ab2d11", "#692015"],
        "Pink":       ["#ed5588", "#9e2950", "#57172d"],
        "Graphite":   ["#4c4a4b", "#373737", "#191919"],
        "Khaki":      ["#7e715c", "#574b38", "#362f24"],
        "Sage":       ["#547a72", "#294a42", "#1c2b28"],
        "Gray":       ["#737373", "#4f4f4f", "#262626"]
    })
    readonly property string accentOrder: "Xbox Green,Ocean Blue,Azure,Cobalt,Purple,Orchid,Magenta,Crimson,Red,Orange,Brown,Steel,Lime,Teal,Sea Teal,Flame,Pink,Graphite,Khaki,Sage,Gray,Custom"
    // "#RRGGBB" from what was typed ("107c10", "#107C10", "#1c1"), or "" if
    // it isn't a color. Settings uses it to check the entry before saving.
    function normalizeHex(t) {
        var h = String(t || "").replace(/^\s*#?/, "").replace(/\s+$/, "");
        if (/^[0-9a-fA-F]{3}$/.test(h)) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
        return /^[0-9a-fA-F]{6}$/.test(h) ? "#" + h.toUpperCase() : "";
    }
    // A typed color gets mid and dark shades the way Xbox's presets do:
    // same hue and saturation, lightness x0.68 (mid) and x0.39 (dark) -
    // the average across Xbox's 21 presets. Not a color: Xbox Green.
    function customAccent(t) {
        var hex = normalizeHex(t);
        if (hex === "") return accentPresets["Xbox Green"];
        var r = parseInt(hex.substr(1, 2), 16) / 255, g = parseInt(hex.substr(3, 2), 16) / 255,
            b = parseInt(hex.substr(5, 2), 16) / 255;
        var mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2, hh = 0, ss = 0, d = mx - mn;
        if (d > 0) {
            ss = d / (1 - Math.abs(2 * l - 1));
            hh = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
            hh = (hh * 60 + 360) % 360;
        }
        function shade(k) {
            var L = l * k, C = (1 - Math.abs(2 * L - 1)) * ss, X = C * (1 - Math.abs((hh / 60) % 2 - 1)), m = L - C / 2;
            var rgb = hh < 60 ? [C, X, 0] : hh < 120 ? [X, C, 0] : hh < 180 ? [0, C, X]
                    : hh < 240 ? [0, X, C] : hh < 300 ? [X, 0, C] : [C, 0, X];
            return "#" + rgb.map(function(v) {
                var n = Math.round((v + m) * 255); return (n < 16 ? "0" : "") + n.toString(16);
            }).join("");
        }
        return [hex, shade(0.68), shade(0.39)];
    }
    // Accent names from before build 65 -> the closest preset. Names that
    // exist in both lists (Purple, Cobalt, Lime, ...) keep their name.
    readonly property var legacyAccent: ({
        "White": "Gray", "Silver": "Steel", "Light Gray": "Gray",
        "Stone": "Steel", "Mid Gray": "Gray", "Slate": "Steel",
        "Dark Gray": "Graphite", "Gunmetal": "Graphite", "Charcoal": "Graphite",
        "Onyx": "Graphite", "Ice Blue": "Ocean Blue", "Arctic": "Ocean Blue",
        "Sky Blue": "Ocean Blue", "Light Blue": "Ocean Blue", "Cyan": "Ocean Blue",
        "Royal Blue": "Azure", "Sapphire": "Cobalt", "Dark Blue": "Cobalt",
        "Navy Blue": "Cobalt", "Seafoam": "Sea Teal", "Turquoise": "Sea Teal",
        "Dark Teal": "Teal", "Mint": "Sea Teal", "Light Green": "Lime",
        "Jade": "Teal", "Emerald": "Teal", "Olive": "Khaki",
        "Dark Green": "Xbox Green", "Forest Green": "Xbox Green", "Yellow": "Orange",
        "Gold": "Orange", "Amber": "Orange", "Dark Gold": "Brown",
        "Dark Orange": "Flame", "Coral": "Flame", "Salmon": "Pink",
        "Copper": "Flame", "Bronze": "Khaki", "Rust": "Flame",
        "Sienna": "Brown", "Light Pink": "Pink", "Hot Pink": "Magenta",
        "Rose": "Pink", "Dark Pink": "Magenta", "Light Red": "Red",
        "Ruby": "Crimson", "Dark Red": "Crimson", "Brick Red": "Crimson",
        "Maroon": "Crimson", "Burgundy": "Crimson", "Lavender": "Orchid",
        "Violet": "Purple", "Dark Purple": "Purple", "Indigo": "Purple",
        "Tan": "Khaki", "Light Brown": "Khaki", "Dark Brown": "Khaki"
    })
    // Once per start: a pre-65 name is saved as its preset, and the row index
    // Settings draws from is rewritten in the new list's order.
    function migrateAccent() {
        if (!api.memory.has("Color Layout")) return;
        var v = api.memory.get("Color Layout");
        var nv = legacyAccent[v] || ((accentPresets[v] || v === "Custom") ? v : "Xbox Green");
        var i = accentOrder.split(",").indexOf(nv);
        if (nv !== v) api.memory.set("Color Layout", nv);
        if (api.memory.get("Color LayoutIndex") !== i) api.memory.set("Color LayoutIndex", i);
    }

    property var theme: {
        var bp = backgroundPalette(settings.ColorBackground);
        var background = bp.background, text = bp.text;
        var gradientstart = bp.gradientstart, gradientend = bp.gradientend;

        // Xbox's 21 preset colors, in Xbox's own order, each with the mid and
        // dark shades Xbox pairs with it (dlassets-ssl.xboxlive.com/public/
        // content/ppl/colors/00000-00020.json). The names are ours: Xbox
        // shows unnamed swatches. Names saved before build 65 go through
        // legacyAccent first (see migrateAccent).
        var p = (settings.ColorLayout === "Custom")
                ? customAccent(settingsStore.get("Custom accent", ""))
                : (accentPresets[legacyAccent[settings.ColorLayout] || settings.ColorLayout]
                   || accentPresets["Xbox Green"]);
        var accent = p[0];
        return {
            main:          background,
            secondary:     "#303030",
            accent:        accent,
            accentMid:     p[1],     // toasts, pills (Xbox "tertiary")
            accentDark:    p[2],     // header bands, e.g. the RA page top (Xbox "secondary")
            highlight:     accent,
            text:          text,
            button:        accent,
            gradientstart: gradientstart,
            gradientend:   gradientend
        };
    }

    // The accent at a given alpha. theme.accent is a string ("#86c440"), so
    // theme.accent.r was undefined and Qt.rgba(theme.accent.r, ...) drew
    // nothing; a color property has real channels.
    readonly property color accentRgb: theme.accent
    function accentA(a) { return Qt.rgba(accentRgb.r, accentRgb.g, accentRgb.b, a); }
    // Same for the page background: theme.main is a string too, and the
    // bottom fades built Qt.rgba(theme.main.r, ...) from undefined channels,
    // so they faded to black on every background (only visible on Light).
    readonly property color mainRgb: theme.main
    function mainA(a) { return Qt.rgba(mainRgb.r, mainRgb.g, mainRgb.b, a); }
    // The black "depth" layer (the list column) at full strength on Dark;
    // on Light the same black turns #F2F2F2 into a muddy mid-grey, so it's
    // kept to 40% there.
    readonly property real surfaceShade: whiteBackground ? 0.4 : 1.0

    // ── White-background contrast flags ───────────────────────────────────
    // When the page background is Light (pre-67 "White"), chrome that is
    // normally white (nav bar, status bar, library logo) should flip to black
    // so it stays visible. theme.text already flips on its own for light
    // backgrounds; these flags drive the hardcoded-white chrome.
    //   whiteBackground          → AllGames, GridView, GameView, RA pages
    //   showcaseWhiteBackground  → Showcase, but ONLY when no fanart/custom
    //                              image is covering theme.main (otherwise the
    //                              visible backdrop is the image, not white)
    property bool whiteBackground: settings.ColorBackground === "Light" || settings.ColorBackground === "White"
    property bool showcaseWhiteBackground: whiteBackground
                                           && settings.ShowcaseBackgroundArt === "No"
                                           && settings.CustomBackground === "No"
    // Menus, panels and pop-ups (App Drawer, Y panels, filters, keyboards,
    // dialogs) follow the background as on Xbox: charcoal on Dark, near-white
    // on Light. One palette so they all match.
    //   panel / bar     the body, and the darker (lighter) strip on top
    //   card / cardSel  a row or tile, and the highlighted one
    //   surface / surfaceSel  a pop-out over a panel, and its highlighted row
    //   divider, edge   rules, and the hairline round a pop-out
    //   ink / dim       text and icons, and secondary text
    //   tint            a faint hover / focus wash
    readonly property var menuPal: whiteBackground
        ? ({ light: true,  panel: "#F2F2F2", bar: "#E5E5E5", card: "#FFFFFF", cardSel: "#FFFFFF",
             surface: "#FAFAFA", surfaceSel: "#E2E2E2", divider: "#D5D5D5", edge: Qt.rgba(0, 0, 0, 0.12),
             ink: "#1A1A1A", dim: "#5C5C5C", tint: Qt.rgba(0, 0, 0, 0.06), plate: "#DCDCDC" })
        : ({ light: false, panel: "#1F1F1F", bar: "#191919", card: "#2B2B2B", cardSel: "#343434",
             surface: "#272727", surfaceSel: "#3A3A3A", divider: "#2A2A2A", edge: Qt.rgba(1, 1, 1, 0.08),
             ink: "#FFFFFF", dim: "#A9A9A9", tint: Qt.rgba(1, 1, 1, 0.08), plate: "#303030" })
    // Help-bar prompt color. theme.text goes dark for the Light background,
    // but the bar does not always sit on theme.main: Settings draws its own
    // hard-coded dark chrome, and Showcase is covered by fanart / a custom
    // image unless both are off. Passed into the bar from here (like
    // leftPromptNudge) because `root.state` inside ButtonHelpBar.qml is the
    // bar's own root, whose state is always "".
    readonly property color helpPromptColor:
        (state === "settingsscreen")                              ? (settingsBgLight ? "#101010" : "#ebebeb")
      : (state === "showcasescreen" && !showcaseWhiteBackground) ? "#ebebeb"
      : theme.text

    property real globalMargin: vpx(30)

    // ── Text size ────────────────────────────────────────────────────────
    // vpx() is Pegasus's resolution scaler. fpx() layers the user's "Text
    // size" setting on top and is used for FONT SIZES ONLY — tiles, margins
    // and icons stay on vpx() so layouts tuned at Default can't overflow.
    // Resolves by bare name in child screens and Global/ components, like
    // vpx().
    //
    // The setting is two steps (build 466; it was three), kept under the
    // old "UI Scale" key: Standard 1.08, Large 1.25. An older install's
    // number, or an older step name, is read as the nearest step. The multiplier applies in full to small text
    // (16 and under: labels, body, prompts), which is what a handheld
    // needs bigger, and tapers off for larger text — a heading of 36 gets
    // only a third of the extra — so titles don't balloon and bars, pills
    // and tiles keep their room at every step.
    // Standard is a touch over the console's size (build 171: 1.08, was
    // 1.0). The setting stores the step's name.
    // (Build 466) Two steps: Standard (the old Small) and Large (the old
    // Medium); the old Large (1.5) is gone.
    readonly property var textSteps: ({ "Standard": 1.08, "Large": 1.25 })
    // Older names, read as their old values (then snapped to a step):
    // build 156's, and Small / Medium until migrateTextSize2 has run.
    readonly property var oldTextSteps: ({ "Default": 1.0, "Larger": 1.4, "Largest": 1.5, "Small": 1.08, "Medium": 1.25 })
    function textScaleOf(v) {
        v = String(v === undefined || v === null ? "" : v);
        if (textSteps[v] !== undefined) return textSteps[v];
        if (oldTextSteps[v] !== undefined) return textStepValue(oldTextSteps[v]);
        var f = parseFloat(v);
        return isNaN(f) ? 1.0 : textStepValue(f);
    }
    // A number snapped to the nearest step's value (1.1 → 1.0, 1.4 → 1.5).
    function textStepValue(f) {
        f = Math.max(1.0, Math.min(1.5, f));
        var best = 1.0, d = 9;
        for (var k in textSteps) { var dd = Math.abs(textSteps[k] - f); if (dd < d) { d = dd; best = textSteps[k]; } }
        return best;
    }
    // The step an older value maps to (nearest).
    function textStepOf(v) {
        var f = textScaleOf(v), best = "Standard", d = 9;
        for (var k in textSteps) { var dd = Math.abs(textSteps[k] - f); if (dd < d) { d = dd; best = k; } }
        return best;
    }
    function textMult(n, s) {
        if (s <= 1) return 1;
        var w = n <= 16 ? 1 : n >= 36 ? 0.35 : 1 - (n - 16) / 20 * 0.65;
        return 1 + (s - 1) * w;
    }
    property real uiScale: textScaleOf(settings.UiScale)
    // Settings follows Text size and Color Background LIVE (the rest of the
    // theme picks them up on reload): its text grows with the step, its rows
    // a little less, and its backdrop is your background color.
    readonly property real settingsScale: { var e = settingsEpoch; return textScaleOf(settingsStore.get("UI Scale", "Standard")); }
    function spx(n) { return vpx(n) * textMult(n, settingsScale); }
    function srow(n) { return vpx(n) * (1 + (settingsScale - 1) * 0.6); }
    readonly property color settingsBg: { var e = settingsEpoch; return backgroundPalette(settingsStore.get("Color Background", "Dark")).background; }
    // Light backdrop (White, Silver): text drawn straight on it turns dark.
    readonly property bool settingsBgLight: (0.299 * settingsBg.r + 0.587 * settingsBg.g + 0.114 * settingsBg.b) > 0.5
    function fpx(n) { return vpx(n) * textMult(n, uiScale); }

    // ── Per-element text curves (build 180) ──────────────────────────────
    // Some of Home's text follows its own curve instead of the plain step,
    // set in one table so each can be retuned (or frozen, if the Text size
    // option goes) in one place. fpx's taper still applies to every curve.
    //   scales: the text-size scale used at Standard / Large, through the
    //           same taper as fpx ([1.08, 1.25] = plain fpx)
    //   mult:   multipliers on the Standard size (fpxLocked) at each step
    // (Build 466: two steps, Standard and Large, the old Small and Medium
    // values; the old Large's third entries are gone.)
    readonly property int textStepIdx: uiScale >= 1.25 ? 1 : 0
    function fpxScaleAt(n, s) { return vpx(n) * textMult(n, s); }
    // Always the size fpx gives at Standard.
    function fpxLocked(n) { return fpxScaleAt(n, textSteps["Standard"]); }
    // Per-step multipliers on the Standard size.
    function fpxAt(n, standard, large) { return fpxLocked(n) * [standard, large][textStepIdx]; }
    readonly property var textCurves: ({
        // Jump back in's tile name: Small reads as Large did (build 179),
        // Medium / Large grow from there by the plain step's ratios (1.157,
        // 1.389). The tile caps it (topRow.nameCap) so two lines still fit.
        topRowName:  { mult: [1.389, 1.608] },
        // Promo tile labels (build 181): Large = what Medium was, Medium =
        // what Small was, Small 5 % under that.
        promoLabel:  { mult: [0.95, 1.0] },
        // Promo pills (GAME PASS…) and Back to top: Small at every step.
        promoPill:   { scales: [1.08, 1.08] },
        backToTop:   { scales: [1.08, 1.08] },
        // The RA name and points in Home's header, and Home's status bar:
        // Large = what Medium was, Medium halfway between Small and that.
        raHeader:    { scales: [1.08, 1.165] },
        homeStatus:  { scales: [1.08, 1.165] },
        // The Guide menu's status line and big clock: a slight bump only.
        guideStatus: { mult: [1, 1.04] }
    })
    function fpxCurve(n, name) {
        var c = textCurves[name];
        if (!c) return fpx(n);
        return c.scales ? fpxScaleAt(n, c.scales[textStepIdx]) : fpxAt(n, c.mult[0], c.mult[1]);
    }
    // Nothing is reserved for the button prompts any more: every screen's
    // content runs to the bottom of the screen and the prompt pill floats
    // over it (as on the console). helpMargin stays for the old layouts'
    // sums; it is 0. helpPad is the pill's reach from the bottom: lists add
    // it to their bottom padding (inside the scroll area), so the last row
    // can always come up clear of the pill.
    property real helpMargin: 0
    readonly property real helpPad: vpx(60)
    property int transitionTime: 100

    // State settings
    states: [
        State {
            name: "showcasescreen";
        },
        State {
            name: "gameviewscreen";
        },
        State {
            name: "settingsscreen";
        },
        State {
            name: "launchgamescreen";
        },
        State {
            name: "achievementsscreen";
        },
        State {
            name: "discoverscreen";
        },
        State {
            name: "allgamesscreen";
        }
    ]

    // All screen changes and the Back history live here (Global/Navigator.qml).
    // root.state follows navigator.current; the screen Loaders key on root.state.
    Navigator {
    id: navigator
        onCurrentChanged: root.state = current
    }

    // ── Library screen ────────────────────────────────────────────────────
    // One screen (AllGamesMenu) for All Games and for a single system:
    // opening a system from Home scopes it to that system. The old Platform
    // page (GridView/, VerticalList/) was removed in build 29.
    // What All Games should show next: a collection index, -1 for All,
    // -3 for My games & apps' Games page (the Library button, the drawer),
    // -4 for a genre's page (libraryGroupPending, the Random genre tile),
    // -2 for "leave it as it is". Bumping the serial makes it look.
    property int libraryScopePending: -2
    // A game was started from the splash (set as launch() is called):
    // leaving the splash then means back from the game, so Home.
    property bool launchStarted: false
    property int libraryScopeSerial: 0
    // The scope the Library is showing (-1 = All). Kept here because the
    // All Games screen is unloaded while hidden and rebuilt on return, and
    // the rebuilt one must come back on the same system.
    property int libraryScope: -1
    function requestLibraryScope(idx) { libraryScopePending = idx; libraryScopeSerial++; }

    // Screen switching functions
    function softwareScreen() {
        playAccept();
        searchTerm = "";
        searchMode = "Title";
        genreSelected = [];
        requestLibraryScope(currentCollectionIndex);
        navigator.go("allgamesscreen");
    }

    // Pegasus X 2309+ (build 404): Home pressed with Pegasus X's own menu
    // open (Settings, a screen or dialog in it). Pegasus X closes its menu,
    // gives the theme its focus back and sends api.device.homeButtonClosedMenu()
    // (instead of homeButtonPressed()). The theme then closes everything:
    // the Guide, search, Edit groups on Home, the make-room dialog, and over
    // Home the More page and its panels, Add to <group>, the carousel, the
    // news reader and More options; and lands on Home from the top with
    // focus, nothing remembered. (This is the "go Home" half of the old
    // handler for api.device.homePressed, which no Pegasus X build sends; that
    // listener is gone.) Only with the Pegasus X Home-button check below
    // (pgxHomeButton): stock Pegasus has no target, so nothing listens.
    function homeClosedMenu() {
        var from = root.state;
        console.log("[home] Pegasus X menu closed by Home -> home from " + from
                    + (drawerOpen ? " (guide open)" : "") + (searchOpen ? " (search open)" : "")
                    + (homeEditOpen ? " (edit open)" : "") + (gameRoomOpen ? " (dialog open)" : ""));
        if (gameRoomOpen) closeGameRoom(true);
        if (homeEditOpen) { homeEditLoader.active = false; homeEditKey = ""; }
        if (searchOpen) librarySearch.closeSearch();
        if (drawerOpen) closeAppDrawer();
        libPageState = null; storedAllGamesIndex = 0; libraryScope = -1;
        searchReturnDepth = -1;
        guideReturnDepth = -1;
        if (from !== "showcasescreen") { playBack(); navigator.home("showcasescreen"); }
        var home = showcaseLoader.item;
        if (home && typeof home.resetToTop === "function") Qt.callLater(home.resetToTop);
    }

    // Pegasus X 2306+ (build 379): the device's Home button is the Guide
    // button: it opens the Guide (on the tab it always opens on) or closes
    // it, through the same toggleAppDrawer the Guide button uses (so, as that
    // button, nothing while search's keyboard is up).
    function guideHomeButton() {
        if (!api.device.homeButtonSupported) return;
        console.log("[home] device Home button -> guide" + (drawerOpen ? " (closing it)" : "") + " on " + root.state);
        toggleAppDrawer();
    }
    Connections {
        // Only with the signal; stock Pegasus and older Pegasus X have no
        // target, so nothing to warn about.
        target: pgxHomeButton ? api.device : null
        ignoreUnknownSignals: true
        onHomeButtonPressed: root.guideHomeButton()
        // Pegasus X 2309+ (build 404): Home closed Pegasus X's menu.
        onHomeButtonClosedMenu: root.homeClosedMenu()
    }

    function showcaseScreen() {
        playAccept();
        navigator.go("showcasescreen");
    }

    // ── Genres (the Random genre promo tile and its page) ───────────────
    // Pegasus' genre field holds one or several genres, written many ways
    // ("Action, Platformer", "Shooter / Run and gun", "Sports - Football"):
    // each piece is a genre of its own.
    function genreTokens(str) {
        var out = [], parts = String(str || "").split(/\s*[,\/;|]\s*|\s+-\s+/);
        for (var i = 0; i < parts.length; i++) {
            var t = parts[i].trim();
            if (t !== "" && out.indexOf(t) < 0) out.push(t);
        }
        return out;
    }
    function gameHasGenre(g, name) {
        if (!g || !g.genre) return false;
        var low = name.toLowerCase(), t = genreTokens(g.genre);
        for (var i = 0; i < t.length; i++) if (t[i].toLowerCase() === low) return true;
        return false;
    }
    // A genre's icon (assets/images/genres) and its plate's two colors,
    // matched on words in its name; the first match wins.
    readonly property var genreStyles: [
        { re: /beat|brawl|fight|versus|boxing|wrestl|martial/i, icon: "fighting",    c1: "#9C27B0", c2: "#3B0A4D" },
        // Sports with their own icon (build 181), before the general ones:
        // "Table tennis" is tennis, not a card game; "Mini golf" golf.
        { re: /pool|billiard|snooker|bowling|\bcue/i,             icon: "billiards",   c1: "#0F7B4A", c2: "#053A22" },
        { re: /golf/i,                                           icon: "golf",        c1: "#4CAF50", c2: "#1B5E20" },
        { re: /tennis|badminton|squash|padel/i,                  icon: "tennis",      c1: "#C0CA33", c2: "#4A5212" },
        { re: /basket/i,                                         icon: "basketball",  c1: "#F57C00", c2: "#6E3500" },
        { re: /baseball|softball|cricket/i,                      icon: "baseball",    c1: "#3F6FB5", c2: "#16305A" },
        { re: /hockey/i,                                         icon: "hockey",      c1: "#4FA3D9", c2: "#123D5C" },
        { re: /skate|snowboard|bmx|extreme|surf|parkour/i,      icon: "extreme",     c1: "#7E57C2", c2: "#2E1A5C" },
        { re: /rac|driv|kart|motor|rally|\bcars?\b|stock ?car|formula|\bf1\b|nascar|truck|bike|street/i, icon: "racing", c1: "#D7263D", c2: "#6E0B17" },
        { re: /flight|flying|plane|aviat|\bair|pilot|jet\b|aircraft|helicopter|space ?sim/i, icon: "flight", c1: "#1E88E5", c2: "#0B3B70" },
        { re: /shoot|shmup|fps|tps|gun|sniper|run.?and.?gun|light ?gun|bullet/i, icon: "shooter", c1: "#E8590C", c2: "#6E2A05" },
        { re: /platform|jump/i,                                  icon: "platformer",  c1: "#2E9E44", c2: "#0F4D1E" },
        { re: /puzzle|logic|match|tetris|block|brain|word|hidden object/i, icon: "puzzle", c1: "#00A3A3", c2: "#004A4A" },
        { re: /rpg|role/i,                                       icon: "rpg",         c1: "#6A3FB5", c2: "#26124A" },
        { re: /strateg|tactic|war|4x|tower/i,                    icon: "strategy",    c1: "#A07A3C", c2: "#3E2D12" },
        { re: /simul|manag|life|build|tycoon|farm/i,             icon: "simulation",  c1: "#2F80ED", c2: "#123A70" },
        { re: /music|rhythm|danc|\bsing|karaoke/i,                 icon: "music",       c1: "#E91E8C", c2: "#640C3C" },
        { re: /horror|surviv|zombie/i,                           icon: "horror",      c1: "#4A4A5A", c2: "#111117" },
        { re: /arcade|pinball|maze/i,                            icon: "arcade",      c1: "#F2A900", c2: "#6E4C00" },
        { re: /party|casual|mini|family/i,                       icon: "party",       c1: "#FF6F61", c2: "#7A2C25" },
        { re: /card|board|casino|table|mahjong|trivia|quiz|chess|pachinko/i, icon: "cards", c1: "#1B8A5A", c2: "#0A3D27" },
        { re: /educat|learn|edutain|school/i,                    icon: "educational", c1: "#3D7BD9", c2: "#17386A" },
        { re: /compil|collect/i,                                 icon: "compilation", c1: "#5C6B7A", c2: "#22282E" },
        { re: /sport|soccer|football|basket|golf|tennis|hockey|baseball|skat|ski|bowling|fishing|olymp|volley|cricket|rugby|billiard|pool|athlet|surf|snowboard/i, icon: "sports", c1: "#0F9D58", c2: "#05452A" },
        { re: /action/i,                                         icon: "action",      c1: "#E64A19", c2: "#6B1E06" },
        { re: /adventure|explor|metroid|point.{0,6}click|visual novel|story|narrative|open world/i, icon: "adventure", c1: "#16A085", c2: "#0A4A3E" }
    ]
    // How a genre reads on its tile and page: "<Name> games", with the
    // acronyms and plurals the scrapers spell many ways put right
    // ("Role-playing game (RPG)" and "rpg" -> "RPG games", "Cards" ->
    // "Card games", "Shmup" -> "Shoot 'em up games"). Anything not in the
    // map keeps its own spelling.
    readonly property var genreNames: ({
        "rpg": "RPG", "role-playing": "RPG", "role-playing game": "RPG", "role playing game": "RPG",
        "role-playing game (rpg)": "RPG", "role playing": "RPG", "jrpg": "JRPG", "action rpg": "Action RPG",
        "arpg": "Action RPG", "mmo": "MMO", "mmorpg": "MMO", "fps": "FPS", "first-person shooter": "FPS",
        "first person shooter": "FPS", "tps": "Third-person shooter", "rts": "RTS", "moba": "MOBA",
        "beat 'em up": "Beat 'em up", "beat'em up": "Beat 'em up", "beat-'em-up": "Beat 'em up", "beat em up": "Beat 'em up",
        "shoot 'em up": "Shoot 'em up", "shoot'em up": "Shoot 'em up", "shoot-'em-up": "Shoot 'em up", "shmup": "Shoot 'em up",
        "shoot em up": "Shoot 'em up", "card": "Card", "cards": "Card", "card game": "Card", "board": "Board",
        "board game": "Board", "card & board": "Card & board", "card and board": "Card & board",
        "platform": "Platformer", "platforms": "Platformer", "race": "Racing", "sport": "Sports",
        "puzzles": "Puzzle", "simulator": "Simulation", "sim": "Simulation", "vr": "VR", "hack and slash": "Hack and slash",
        "hack & slash": "Hack and slash", "point and click": "Point and click", "point & click": "Point and click"
    })
    function genreDisplay(name) {
        var n = String(name || "").trim(), low = n.toLowerCase();
        if (genreNames[low] !== undefined) return genreNames[low];
        return n;
    }
    function genreTileLabel(name) {
        if (!name) return "";
        var d = genreDisplay(name);
        if (/games$/i.test(d)) return d;
        if (/game$/i.test(d)) return d + "s";
        return d + " games";
    }
    function genreStyle(name) {
        for (var i = 0; i < genreStyles.length; i++)
            if (genreStyles[i].re.test(name || "")) return { icon: "../assets/images/genres/" + genreStyles[i].icon + ".svg", c1: genreStyles[i].c1, c2: genreStyles[i].c2 };
        return { icon: "../assets/images/genres/genre.svg", c1: "#5A5F6B", c2: "#23262C" };
    }
    // A genre's page: My games & apps › Groups, its top 25 games by rating.
    // (Build 376: a Home group row's Go to group sets it too, with list:
    // true: the Groups page, scrolled to that group, its first tile.)
    property var libraryGroupPending: null
    function goToGroupScreen(key) {
        playAccept();
        // Go-to games is the Games page; the rest, the Groups page.
        libraryGroupPending = key === "list:goto" ? null : { key: key, name: homeGroupName(key), list: true };
        requestLibraryScope(key === "list:goto" ? -3 : -4);
        if (root.state === "allgamesscreen") return;
        navigator.go("allgamesscreen");
    }
    function genrePageScreen(name, title) {
        playAccept();
        libraryGroupPending = { key: "genre:" + name, name: title || name };
        requestLibraryScope(-4);
        if (root.state === "allgamesscreen") return;
        navigator.go("allgamesscreen");
    }

    // The nav bar's Full library button: My games & apps on its Full library
    // page (All games). With a genre (the Random genre promo tile), that
    // page opens filtered to it.
    property string libraryGenrePending: ""
    function fullLibraryScreen(genre) {
        playAccept();
        libraryGenrePending = genre || "";
        requestLibraryScope(-1);
        if (root.state === "allgamesscreen") return;
        navigator.go("allgamesscreen");
    }
    function allGamesScreen() {
        playAccept();
        requestLibraryScope(-3);                 // the Library button (and the drawer's) opens on Games
        if (root.state === "allgamesscreen") return;
        navigator.go("allgamesscreen");
    }

    function gameDetails(game) {
        playAccept();

        // If we're already on gameviewscreen (e.g. navigating the "More games"
        // lists inside GameView), just swap the current game without pushing a
        // new gameviewscreen onto lastState — that would cause stacking.
        if (state === "gameviewscreen") {
            if (game !== null)
                currentGame = game;
            return;
        }

        // As long as there is a state history, save the last game
        if (navigator.depth > 0)
            navigator.pushGame(currentGame);

        // Push the new game
        if (game !== null)
            currentGame = game;

        navigator.go("gameviewscreen");
    }

    function settingsScreen() {
        playAccept();
        navigator.go("settingsscreen");
    }

    // ── RetroAchievements: one page (AchievementsView) ─────────────────────
    // Tabs Welcome / Social / Gaming; while a game is open (raGameOpen) its
    // Progress tab (RAProgressTab) takes Gaming's place. B on Progress goes
    // back to Gaming (raCloseProgress), or to the game's details page when
    // that's where it was opened from; B on any other tab leaves RA.
    // raOverviewTab is the tab it shows (0 Welcome, 1 Social, 2 Gaming or
    // Progress, 3 Awards).
    property int raOverviewTab: 0
    property bool raGameOpen: false
    // Inside a game the tabs are its own (Welcome, Progress, Stats, Social,
    // Watch, as far as each has something to show): the one shown, by name.
    // A game always opens on Progress.
    property string raGameTab: "Progress"
    onRaGameOpenChanged: raGameTab = "Progress"
    // The game a details page opened RA for: Progress finds it on RA first.
    property var raDetailsGame: null
    // From Home, the nav bar or the App Drawer: Welcome. (Build 359: Home's
    // nav icon and the Guide's Achievements tile pass gaming: straight to
    // Gaming, RetroAchievements picked when you're signed in to it.)
    function achievementsScreen(gaming) {
        playAccept();
        steamFromDetails = false;
        raGameOpen = false; raDetailsGame = null;
        var raIn = cheevosData.raUserName !== "";
        // Steam only (no RA sign-in): straight to Gaming, Steam's list.
        raOverviewTab = gaming === true || (!raIn && (steamData.configured || xboxData.configured)) ? 2 : 0;
        raGamingStart = gaming === true && raIn ? "ra" : "";
        navigator.go("achievementsscreen");
    }
    // Build 359: the source Gaming starts on, once (AchievementsView takes
    // it when it opens, and clears it); "" its own default.
    property string raGamingStart: ""
    // From Home's RetroAchievements box: straight to that RA game's Progress.
    function raGameProgressScreen(gameID) {
        playAccept();
        steamFromDetails = false;
        cheevosData.loadGameAchievements(gameID);
        raDetailsGame = null;
        raGameOpen = true; raGameTab = "Progress";
        raOverviewTab = 2;
        navigator.go("achievementsscreen");
    }
    // From a game's card: its RA button opens Progress; the club button
    // (build 280) opens the game's Welcome tab (tab = "Welcome").
    function raEntryScreen(tab) {
        steamFromDetails = false;
        raDetailsGame = currentGame;
        raGameOpen = true; raGameTab = tab || "Progress";
        raOverviewTab = 2;
        navigator.go("achievementsscreen");
    }
    // From a game's details page (its Steam button): that Steam game's
    // Progress; B goes back to the details page.
    property bool steamFromDetails: false
    function steamEntryScreen(appid, tab) {
        steamData.loadGame(appid);
        raDetailsGame = null;
        steamFromDetails = true;
        raGameOpen = true; raGameTab = tab || "Progress";
        raOverviewTab = 2;
        navigator.go("achievementsscreen");
    }
    // From a game on the RA page itself (Gaming, Welcome's awards, Awards):
    // the caller has loaded it; Progress takes Gaming's place.
    function raOpenProgress() {
        steamFromDetails = false;
        raDetailsGame = null;
        raGameOpen = true; raGameTab = "Progress";
        raOverviewTab = 2;
    }
    // B on Progress (opened on the RA page): the game closes and Gaming is
    // back in its place, where you left it.
    function raCloseProgress() {
        playBack();
        raGameOpen = false;
        raDetailsGame = null;
        raOverviewTab = 2;
    }

    // Optional 'collection' scopes Discover to a single system (passed from
    // GridView's Discover nav button). Omitted/null => whole-library Discover,
    // same as every other entry point (Showcase, AllGames, GameView).
    property var discoverContext: null
    function discoverScreen(collection) {
        playAccept();
        discoverContext = collection || null;
        navigator.go("discoverscreen");
    }


    // True for everything "Added App Launch" governs: your own apps, tagged
    // apps/emulators, and your Android games (androidgames). Pegasus imports
    // are handled before this and always launch straight away.
    //
    // Used to be "title is in the collection named Android", so only your
    // entries merged into "Android" followed the setting — androidgames and
    // android/androidapps collections always opened Details.
    function isAppGame(game) {
        var k = androidKindOf(game);
        return k === "app" || k === "emulator" || k === "game";
    }
    // What "Added App Launch" chose. (Build 442) The setting is gone: always
    // Instant (its old default), and a saved "Details Page" is ignored. The
    // Details Page path below stays in place, unused.
    readonly property string addedAppLaunchLive: "Instant"
    // An app, for Home's "Show apps in Jump back in": Pegasus' Android
    // import, an entry in an app collection, or one tagged Application /
    // Emulator.
    function isAppEntry(g) {
        if (!g) return false;
        if (isPegasusImport(g)) return true;
        var c = (g.collections && g.collections.count > 0) ? g.collections.get(0) : null;
        if (c && (isDrawerCollection(c) || isAndroidAppsCollection(c))) return true;
        var genres = g.genreList;
        for (var i = 0; i < genres.length; i++) { var gl = genres[i].toLowerCase(); if (gl === "application" || gl === "emulator") return true; }
        return false;
    }
    // Apps Pegasus imported on its own have a file path of "android:<package>".
    // Apps the user wrote a metadata entry for point at a real file. That
    // prefix is the reliable way to tell the two apart. On stock Pegasus an
    // import carries only its icon. On Pegasus X it can carry more: Play
    // Store art Pegasus X fetched, and art YOU picked for it in Pegasus X's
    // Library (see importOwnArt).
    function isPegasusImport(game) {
        if (!game || !game.files || game.files.count < 1) return false;
        return (game.files.get(0).path || "").indexOf("android:") === 0;
    }
    // The app icon of an import, as AppArt has always taken it.
    function importIcon(game) {
        if (!game || !game.assets) return "";
        var a = game.assets;
        return a.boxFront || a.logo || a.poster || "";
    }
    // Art you picked yourself for an import (Pegasus X only): kind is "logo"
    // or "background". "" on stock Pegasus, for anything that isn't an
    // import, and for art you didn't pick.
    //   - Pegasus X lists the asset kinds you picked in
    //     game.extra["pegasusx-user-art"] (box_front, background, logo ...):
    //     the asset counts only when its kind is in that list.
    //   - An older Pegasus X has no such field: the asset counts only when
    //     it is a file on the device ("file:...").
    // Never a Play Store web address and never an image://androidicons/
    // icon: Play Store fanart and screenshots are not your fanart.
    function importOwnArt(game, kind) {
        if (!pgx || (kind !== "logo" && kind !== "background") || !isPegasusImport(game) || !game.assets) return "";
        var url = String((kind === "logo" ? game.assets.logo : game.assets.background) || "");
        if (url === "") return "";
        var low = url.toLowerCase();
        if (low.indexOf("http:") === 0 || low.indexOf("https:") === 0 || low.indexOf("image://androidicons/") === 0) return "";
        var listed = game.extra ? game.extra["pegasusx-user-art"] : undefined;
        if (listed === undefined || listed === null) return low.indexOf("file:") === 0 ? url : "";
        // (one string or a list of them; kinds separated by commas or spaces)
        var kinds = (typeof listed === "string" ? listed : Array.prototype.join.call(listed, ",")).toLowerCase().split(/[\s,;]+/);
        return kinds.indexOf(kind) >= 0 ? url : "";
    }
    // An import's launcher icon, for standing in as its logo. Pegasus X
    // keeps the app's own icon in assets.tile ("image://androidicons/..."),
    // whatever box art you picked; importIcon() takes box art first, so
    // without this an import you gave box art but no logo would wear that
    // box art, shrunk, as its "icon". Elsewhere (stock Pegasus, or no such
    // tile): importIcon(), as before. Not used for the plate colour or the
    // app poster: those stay on importIcon().
    function importLauncherIcon(game) {
        if (pgx && game && game.assets) {
            var t = String(game.assets.tile || "");
            if (t.indexOf("image://androidicons/") === 0) return t;
        }
        return importIcon(game);
    }
    // Is this import's box art one YOU picked (Pegasus X)? Otherwise its
    // boxFront is just the app's icon again. With the "pegasusx-user-art"
    // field: box_front is listed. Without it (older Pegasus X): boxFront is
    // a file and the launcher icon is a separate image://androidicons/ one.
    // For the media carousel's labels only.
    function importOwnBox(game) {
        if (!pgx || !isPegasusImport(game) || !game.assets) return false;
        var url = String(game.assets.boxFront || ""), low = url.toLowerCase();
        if (url === "" || low.indexOf("http:") === 0 || low.indexOf("https:") === 0 || low.indexOf("image://androidicons/") === 0) return false;
        var listed = game.extra ? game.extra["pegasusx-user-art"] : undefined;
        if (listed === undefined || listed === null)
            return low.indexOf("file:") === 0 && String(importLauncherIcon(game)).indexOf("image://androidicons/") === 0;
        var kinds = (typeof listed === "string" ? listed : Array.prototype.join.call(listed, ",")).toLowerCase().split(/[\s,;]+/);
        return kinds.indexOf("box_front") >= 0 || kinds.indexOf("boxfront") >= 0;
    }
    // An import's logo: the one you picked, else its launcher icon.
    function importLogo(game) { return importOwnArt(game, "logo") || importLauncherIcon(game); }
    // Does this import's tile use your art (Global/ImportArt.qml), not the
    // app poster (Global/AppArt.qml)? boxMode: the tile is in a box art
    // setting, where only a logo of yours counts (box art is not used for
    // imports, and fanart isn't shown there). Always false on stock Pegasus.
    function importCustom(game, boxMode) {
        if (importOwnArt(game, "logo") !== "") return true;
        return !boxMode && importOwnArt(game, "background") !== "";
    }
    // Your own entry, not Pegasus' import: no android: path, or one that sits
    // in a collection of yours (androidapps / androidgames) rather than the
    // import's own "android". An entry of yours may well use android:<pkg>
    // as its file; it is still yours, and beats the import of that title.
    function isOwnAndroidEntry(game) {
        if (!isPegasusImport(game)) return true;
        var c = (game.collections && game.collections.count > 0) ? game.collections.get(0) : null;
        return !!c && (c.shortName || "").toLowerCase() !== "android";
    }

    // ── The launch rule, used by every screen ─────────────────────────────
    //   Pegasus import (android:<package>)  -> launch straight away, always
    //   Your apps, tagged apps/emulators and
    //   Android games (see androidKindOf)    -> "Added App Launch" decides
    //   Game                                 -> details, or launch if the
    //                                           screen says so (All Games list)
    // Showcase, Platform page, All Games grid and list all call this, so the
    // behaviour cannot drift between screens.
    function activateGame(game, gamesOpenDetails) {
        if (!game) return;
        if (isPegasusImport(game)) { launchGame(game); return; }
        if (isAppGame(game)) {
            if (addedAppLaunchLive === "Details Page") gameDetails(game);
            else                                           launchGame(game);
            return;
        }
        if (gamesOpenDetails) gameDetails(game); else launchGame(game);
    }
    function openGame(game) { activateGame(game, true); }

    // ── Global library search (Home nav + App Drawer) ─────────────────────
    // One shared LibrarySearch instance (librarySearch, beside the drawer).
    // Choosing a result goes through openGame(): Game Details for games, the
    // usual app rule for apps. B back out of that lands on the results again:
    // searchReturnDepth records the back-stack depth the search was opened
    // at, and previousScreen() reopens the results once the stack unwinds to
    // exactly that depth. -1 = not armed. The two places that rewrite the
    // stack wholesale (drawer Home, RA launch) disarm it.
    property int searchReturnDepth: -1

    // (Build 472) A Settings page opened from the Guide (People's note: My
    // profile on Profile shown on Home): B on it reopens the Guide on that
    // tab, the way searchReturnDepth brings Search back. Settings already
    // the screen: it opens the page itself and SettingsScreen's back
    // (backToSearch) reopens the Guide (guideReturnTab).
    property int guideReturnDepth: -1
    property string guideReturnTab: ""
    function openSettingsFromGuide(page, tab) {
        guideReturnTab = tab;
        if (state === "settingsscreen") { settingsStartPage = page; return; }
        settingsStartPage = page;
        var d = navigator.depth;
        navigator.go("settingsscreen");      // (no accept: the Guide played it)
        guideReturnDepth = navigator.depth > d ? d : -1;
    }
    function reopenGuideOn(tab) {
        guideReturnTab = "";
        openAppDrawer();
        var g = appDrawerLoader.item;
        if (g) g.switchGuide(g.guideIndexOf(tab));
    }
    property var searchPrevFocus: null
    // Index build waits until a few seconds after startup so it never
    // competes with the first Showcase load; opening sooner builds on demand.
    property bool searchWarmupGo: false
    Timer { interval: 5000; running: true; repeat: false; onTriggered: searchWarmupGo = true }
    // The search (and its 890-line keyboard) is built 5 s after start, when
    // its index warm-up would begin anyway, or the moment it's first asked
    // for — not before the theme's first frame, as it used to be.
    property bool searchWanted: false
    // Build 415: Search (no mode: the Guide's Search, Home's Search button
    // and Y on Home) is the console's search page, Global/XboxSearchPage.qml;
    // the RA search (mode "ra") stays LibrarySearch.qml. librarySearch is
    // whichever was opened last, so everything that asks it (open, close,
    // back from a game card) reaches the right one.
    readonly property var librarySearch: librarySearchMode === "ra" ? librarySearchLoader.item : xboxSearchLoader.item
    readonly property bool searchOpen: librarySearch ? librarySearch.open : false

    property string librarySearchMode: "global"
    function openLibrarySearch(mode) {
        playAccept();
        librarySearchMode = (mode === "ra") ? "ra" : "global";
        searchReturnDepth = -1;
        searchPrevFocus = Window.activeFocusItem;
        searchWanted = true;            // builds it now if it isn't yet
        librarySearch.openSearch();
    }
    function reopenLibrarySearch() {
        searchPrevFocus = Window.activeFocusItem;
        searchWanted = true;
        librarySearch.reopenResults();
    }

    // Since build 315 the card goes over Discover like over every other page
    // (navigator.go, not jump): Discover stays under it, dimmed (its video
    // paused: Discover only plays while it is the screen), and B returns to
    // the game it was on. It used to replace Discover, so B skipped it.
    function gameDetailsFromDiscover(game) {
        playAccept();
        if (navigator.depth > 0)
            navigator.pushGame(currentGame);
        if (game !== null)
            currentGame = game;
        navigator.go("gameviewscreen");
    }

    // Launch a game from DiscoverView without pushing "discoverscreen" onto
    // lastState so that returning from the game skips the Discover screen.
    function launchGameFromDiscover(game) {
        if (game !== null && askDisc(game, "discover")) return;
        if (game !== null) {
            playAccept();
            launchingGame = game;
            launchSuspended = false;
            navigator.jump("launchgamescreen");
            saveCurrentState(game);
            launchDelay.restart();      // hold the splash, then launch (see launchDelay)
        }
    }

    // Drawer launches always come back to the Showcase, wherever they were
    // started from. Flagged in memory rather than by rewriting lastState, so
    // the normal return path is left completely alone.
    function launchAppFromDrawer(game) {
        if (game === null) return;
        if (askDisc(game, "drawer")) return;
        launchingGame = game;
        // MUST go through launchGameScreen(): it pushes the current state onto
        // lastState before switching. Setting root.state directly pushed
        // nothing, so cancelling the splash popped an entry that was never
        // there — the stack emptied and the next cancel had nothing to return
        // to, leaving the launch to go ahead anyway.
        launchGameScreen();
        saveCurrentState(game, true);   // comes back to the Showcase
        launchDelay.restart();
    }

    onStateChanged: {
        settingsStore.flush();          // e.g. leaving Settings: write what was changed
    }

    function launchGameScreen() {
        discordData.nowPlaying(launchingGame);          // (only with Settings › Account › Discord › Post what you play)
        playAccept();
        launchSuspended = false;
        navigator.go("launchgamescreen");
    }

    function previousScreen() {
        playBack();
        // Leaving the launch splash with Pegasus still running (instant
        // return, any-button fallback, cancelled launch): nothing to resume.
        if (state === "launchgamescreen")
            clearResume();
        // The game was started and we're back (instant return, or the
        // any-button fallback): Home, as from a cold return. A splash
        // cancelled before the launch still goes back where it was.
        if (state === "launchgamescreen" && launchStarted) {
            launchStarted = false;
            libPageState = null; storedAllGamesIndex = 0; libraryScope = -1;
            searchReturnDepth = -1;
            navigator.home("showcasescreen");
            return;
        }

        // Guard against an empty stack. Reading past the end sets state to
        // undefined, which leaves the screen stuck exactly where it was.
        // Details opened from details: the game swaps back as the screen does.
        if (!navigator.back(function(g) { currentGame = g; })) {
            searchReturnDepth = -1;
            navigator.home("showcasescreen");
            return;
        }

        // Back at the screen the global search was opened from: show its
        // results again. Anything shallower means the stack was cut past it.
        if (searchReturnDepth >= 0 && navigator.depth <= searchReturnDepth) {
            var reopen = (navigator.depth === searchReturnDepth);
            searchReturnDepth = -1;
            if (reopen) reopenLibrarySearch();
        }
        // (Build 472) Back from a page the Guide opened: the Guide, on its tab.
        if (guideReturnDepth >= 0 && navigator.depth <= guideReturnDepth) {
            var reGuide = (navigator.depth === guideReturnDepth);
            guideReturnDepth = -1;
            if (reGuide) reopenGuideOn(guideReturnTab); else guideReturnTab = "";
        }
    }

    function popLastGame() {
        var g = navigator.popGame();
        if (g) currentGame = g;
    }

    // Set default state to the platform screen
    Component.onCompleted: { 
        fromGame = fromGame;      // (build 455) keep the first value: see fromGame
        // First line in lastrun.log from the theme: which build, and which
        // Pegasus features it found. Stock Pegasus shows "stock".
        console.log("[XBSX-Experience] " + "Version " + BuildInfo.version + " (build " + BuildInfo.build + ", " + BuildInfo.branch + ", " + BuildInfo.date + ")"
            + " | frontend: " + platform.frontendLine
            + " | pdf: " + (platform.hasPdf ? "yes" : "no")
            + " | findManual: " + (platform.hasFindManual ? "yes" : "no")
            + " | " + platform.os + " " + width + "x" + height
            + " | resolution: " + qualityLevel + " | sharpen: " + (videoSharpen ? "on" : "off"));
        migrateTextSize();
        migrateTextSize2();                                // (build 466) two steps
        migrateResolution();
        migrateHomeTiles();
        migrateBuiltinGroups();
        migrateTopRowIndex();
        migrateHomeHides();
        migrateHomeRows();
        migrateMenuSounds();
        migrateStartupChimeSwitch();                       // (build 469)
        // The [screen] log line (build 466: it no longer sets Text size).
        applyDeviceDefaults();
        // "Gradient" is no longer a color option. Clear it if it was saved, so
        // Settings shows the default color instead of the last one in the list.
        ["Color Background", "Color Layout"].forEach(function(k) {
            if (api.memory.has(k) && api.memory.get(k) === "Gradient") {
                api.memory.unset(k);
                api.memory.unset(k + "Index");
            }
        });
        migrateSettingsV2();
        // (Build 446) After V2, which can still set the Systems keys from All Games'.
        migrateAllGamesOverride();
        migrateTileSize();             // (build 488) after it: it reads the All games flag
        migrateBoxRatio();             // (build 490)
        migrateAccent();
        migrateBackground();
        // Rows removed in build 36 (the Xbox frame is the only frame; no
        // Highlight animation; no Featured box) and keys nothing ever read.
        // Saved values are dropped once so they can't linger in the file.
        ["Tile frame", "Animate highlight", "Featured Box", "Pins to collection",
         "Featured Box Content", "Featured collection", "AllGames Match Platform"].forEach(function(k) {
            if (api.memory.has(k)) api.memory.unset(k);
            if (api.memory.has(k + "Index")) api.memory.unset(k + "Index");
        });
        // Rows removed in build 278 (the game card): the dimming and bottom
        // fade behind the tiles, the Game details background preview and its
        // sound, and the "More like this" / "More by genre" rows' settings.
        ["Grid background dimming", "Bottom fade", "Video preview", "Game details video preview audio",
         "More by Genre Display", "Details rows video preview", "Details rows video audio",
         "Details rows hide logo on video",
         // build 279: the card's header is the game's title, always
         "Game Logo",
         // build 283: the card's old details page is gone
         "Default to full details",
         // build 284: favorites wear no frame on tiles any more
         "Favorited Tile Accent"].forEach(function(k) {
            if (api.memory.has(k)) api.memory.unset(k);
            if (api.memory.has(k + "Index")) api.memory.unset(k + "Index");
        });
        rebuildHomeHide();      // first fill, before the Home rows filter
        navigator.home("showcasescreen");

        if (!introLoader.active) homeDataReady = true;   // no intro: lists build now, before the theme shows
        dropLegacyResumeKeys();
        if (fromGame)
            returnedFromGame();

        // currentCollectionIndex defaults to 0, which can now be the hidden
        // apps collection. Set once (not bound) so it lands on the first
        // system that actually has a tile, without resetting on re-sorts.
        if (sortedColl.length > 0)
            currentCollectionIndex = sortedColl[0];
    }

    // Background
    Rectangle {
    id: background
        // Under everything, including a page kept under the game card (z -1).
        z: -2
        anchors.fill: parent
        // Image { source: "assets/images/backgrounds/halo.jpg"; fillMode: Image.PreserveAspectFit; anchors.fill: parent;  opacity: 0.3 }
        color: theme.main
    }

    Loader  {
    id: showcaseLoader

        readonly property bool shown: (root.state === "showcasescreen")

        // Input only while this is the screen: a hidden screen still got the

        // mouse, so hover lit its tiles and played nav sounds behind another one.

        enabled: shown
        focus: shown
        // Also drawn, untouched, under a game card opened from Home (build
        // 299): the card is an overlay on the dashboard, as on Xbox.
        opacity: shown || cardOverHome ? 1 : 0
        // Hidden once faded out: the Home screen stays loaded under every
        // other screen, and while "visible" its pulses, marquees and
        // bindings kept running (and redrawing) behind them.
        visible: shown || cardOverHome || opacity > 0
        Behavior on opacity { PropertyAnimation { duration: transitionTime } }

        anchors.fill: parent
        sourceComponent: showcaseview
        // Built in the background when the startup intro covers it. Pegasus
        // keeps its own splash up until everything the theme builds
        // synchronously is done, so a synchronous Home held the Pegasus logo
        // on screen for seconds. Without the intro (setting off, or coming
        // back from a game) Home is still built before the theme shows.
        asynchronous: introLoader.active
    }

    Loader {
    id: allgamesloader

        readonly property bool shown: (root.state === "allgamesscreen")

        // Input only while this is the screen: a hidden screen still got the

        // mouse, so hover lit its tiles and played nav sounds behind another one.

        enabled: shown
        focus: shown
        active: opacity !== 0 || libraryHeld || libraryKeep
        // Also drawn, untouched, under a game card opened from here (build 307).
        opacity: shown || cardUnder === "allgamesscreen" ? 1 : 0
        Behavior on opacity { PropertyAnimation { duration: transitionTime } }

        anchors.fill: parent
        sourceComponent: allgamesview
        asynchronous: true
    }

    Loader  {
    id: gameviewloader

        readonly property bool shown: (root.state === "gameviewscreen")

        // Input only while this is the screen: a hidden screen still got the

        // mouse, so hover lit its tiles and played nav sounds behind another one.

        enabled: shown
        focus: shown
        // Stay alive once loaded: the first visit sets gameviewLoaded = true via onLoaded,
        // after which active is always true so the component is never destroyed.
        // This prevents the blank-screen bug that occurred when returning from Settings
        // (previously, active went false on the opacity fade, which prematurely called
        // popLastGame() and left currentGame pointing at the wrong game).
        active: (root.state === "gameviewscreen") || gameviewLoaded
        onLoaded: gameviewLoaded = true
        opacity: shown ? 1 : 0
        // Skip GPU compositing entirely while fully hidden to keep memory overhead low.
        visible: opacity > 0
        Behavior on opacity { PropertyAnimation { duration: transitionTime } }

        anchors.fill: parent
        sourceComponent: gameview
        asynchronous: true
        //game: currentGame
    }

    Loader  {
    id: launchgameloader

        // Declared before the RA loaders, so it needs an explicit z to sit on
        // top of them — otherwise launching from the achievements page shows
        // the RA page for the whole splash delay instead of the launch screen.
        z: 100
        readonly property bool shown: (root.state === "launchgamescreen")
        // Input only while this is the screen: a hidden screen still got the
        // mouse, so hover lit its tiles and played nav sounds behind another one.
        enabled: shown
        focus: shown
        active: opacity !== 0
        opacity: shown ? 1 : 0
        Behavior on opacity { PropertyAnimation { duration: transitionTime } }

        anchors.fill: parent
        sourceComponent: launchgameview
        asynchronous: true
    }

    // Auto-return from the launch splash: once the app has been backgrounded (the game
    // ran) and then comes back to the foreground, leave the splash and land back where
    // we launched from. The "press any button" handler in LaunchGame stays as a fallback
    // for devices where this app-state signal doesn't fire.
    Connections {
        target: Qt.application
        function onStateChanged() {
            // Android may kill a backgrounded Pegasus without warning
            if (Qt.application.state !== Qt.ApplicationActive) settingsStore.flush();
            if (root.state !== "launchgamescreen") return;
            if (Qt.application.state !== Qt.ApplicationActive)
                root.launchSuspended = true;
            else if (root.launchSuspended) {
                root.launchSuspended = false;
                previousScreen();
            }
        }
    }

    // A launch that fails (app not installed, bad launch command) never
    // leaves Pegasus: drop the resume key and leave the splash. Pegasus
    // shows its own error dialog on top.
    Connections {
        target: api
        onEventLaunchError: {
            if (root.state !== "launchgamescreen") return;
            launchDelay.stop();
            launchStarted = false;          // it never ran: back where it was launched from
            previousScreen();
        }
    }

    // Holds the launch splash on screen for launchSplashDelay ms, THEN starts the game.
    // (The wait happens before the OS suspends Pegasus, so it's reliable.) Guarded so a
    // back-press during the hold cancels the launch instead of starting it late.
    Timer {
        id: launchDelay
        interval: launchSplashDelay
        repeat: false
        onTriggered: {
            if (root.state !== "launchgamescreen" || !launchingGame) return;
            rememberLaunch(launchingGame);
            launchStarted = true;           // from here, coming back means Home
            if (launchingFile) {
                var file = launchingFile;   // the disc picked before the splash
                launchingFile = null;
                file.launch();
            } else {
                launchingGame.launch();
            }
        }
    }

    Loader  {
    id: settingsloader

        readonly property bool shown: (root.state === "settingsscreen")

        // Input only while this is the screen: a hidden screen still got the

        // mouse, so hover lit its tiles and played nav sounds behind another one.

        enabled: shown
        focus: shown
        active: opacity !== 0
        opacity: shown ? 1 : 0
        Behavior on opacity { PropertyAnimation { duration: transitionTime } }

        anchors.fill: parent
        sourceComponent: settingsview
        asynchronous: true
    }

    Loader {
    id: achievementsloader

        readonly property bool shown: (root.state === "achievementsscreen")

        // Input only while this is the screen: a hidden screen still got the

        // mouse, so hover lit its tiles and played nav sounds behind another one.

        enabled: shown
        focus: shown
        active: opacity !== 0
        // Also drawn, untouched, under a game card opened from here (build 307).
        opacity: shown || cardUnder === "achievementsscreen" ? 1 : 0
        // Declared after the card's loader, so it would be drawn over the card:
        // under it, it goes behind (build 315).
        z: cardUnder === "achievementsscreen" ? -1 : 0
        Behavior on opacity { PropertyAnimation { duration: transitionTime } }

        anchors.fill: parent
        sourceComponent: achievementsview
        asynchronous: true
    }

    Component {
    id: showcaseview

        ShowcaseViewMenu { focus: true }
    }


    Component {
    id: allgamesview

        AllGamesMenu { focus: true }
    }

    Component {
    id: gameview

        GameView {
            focus: true
            // Follows currentGame ONLY while Game details is the screen.
            // The page stays loaded after its first visit, and the Library
            // and Home assign currentGame on every cursor step, so a plain
            // binding re-ran the hidden page for every game passed: two
            // 4,400-game walks, the media list and a full-screen fanart
            // decode, a few hundred ms per step on an Odin, all unseen.
            // While hidden it keeps the game it showed (the fade-out stays
            // correct); it catches up the moment the screen is shown.
            Binding on game {
                value: currentGame
                when: gameviewloader.shown
                restoreMode: Binding.RestoreNone
            }
        }
    }

    Component {
    id: launchgameview

        LaunchGame { focus: true }
    }

    Component {
    id: settingsview

        SettingsScreen { focus: true }
    }

    Component {
    id: achievementsview

        AchievementsView { focus: true }
    }

    Loader {
    id: discoverviewloader

        readonly property bool shown: (root.state === "discoverscreen")

        // Input only while this is the screen: a hidden screen still got the

        // mouse, so hover lit its tiles and played nav sounds behind another one.

        enabled: shown
        focus: shown
        active: opacity !== 0 || discoverHeld || discoverKeep
        // Also drawn, untouched, under a game card opened from here (build 307).
        opacity: shown || cardUnder === "discoverscreen" ? 1 : 0
        // Declared after the card's loader, so it would be drawn over the card:
        // under it, it goes behind (build 315).
        z: cardUnder === "discoverscreen" ? -1 : 0
        Behavior on opacity { PropertyAnimation { duration: transitionTime } }

        anchors.fill: parent
        sourceComponent: discoverview
        asynchronous: true
    }

    Component {
    id: discoverview

        DiscoverView { focus: true }
    }

    
    // Button help
    property var currentHelpbarModel
    // The game card has no prompts while it is in front (build 279, as on
    // Xbox); its viewer shows B Back, its details page and manual their own.
    // The Home page's background art as Home shows it now (its on-screen
    // layer), for the backdrop behind the game card. "" when Home shows no art.
    readonly property string homeBgArt: showcaseLoader.item && showcaseLoader.item.bgShownImg
                                        ? String(showcaseLoader.item.bgShownImg.source) : ""
    // The screen right under the game card in the navigation, while the card
    // is up (builds 299, 307): it stays on screen under the card, untouched
    // and taking no input, as on Xbox (the card is an overlay on the page it
    // was opened from). Home, the Full library, the achievements pages and
    // Discover do this. navigator.depth is read so this updates on every
    // push and pop. "" when the card isn't up.
    readonly property string cardUnder: root.state === "gameviewscreen" && navigator.depth > 0
                                        ? String(navigator.stack[navigator.depth - 1]) : ""
    // A page a game card was opened from, while that card is anywhere in the
    // history (build 331): kept loaded (hidden, untouched) when another
    // screen opens from the card, e.g. the card's achievements. It used to be
    // unloaded there and rebuilt on the way back, and the rebuilt Full
    // library put its own tile in currentGame, which the card follows:
    // B from the achievements came back to the library's first game. Home is
    // never unloaded; the Full library and Discover are held this way.
    function heldUnderCard(screen) {
        var s = navigator.stack, d = navigator.depth;
        for (var i = 0; i < d; i++)
            if (s[i] === screen && (i + 1 < d ? s[i + 1] : navigator.current) === "gameviewscreen") return true;
        return false;
    }
    // The navigator updates its history a step before it switches screens,
    // so for that moment B looks like the card is gone: a hold is let go only
    // once the switch has finished (Qt.callLater), never in between.
    readonly property bool libraryHeld: heldUnderCard("allgamesscreen")
    readonly property bool discoverHeld: heldUnderCard("discoverscreen")
    property bool libraryKeep: false
    property bool discoverKeep: false
    onLibraryHeldChanged: if (libraryHeld) libraryKeep = true; else Qt.callLater(function() { libraryKeep = libraryHeld; })
    onDiscoverHeldChanged: if (discoverHeld) discoverKeep = true; else Qt.callLater(function() { discoverKeep = discoverHeld; })
    readonly property bool cardOverHome: cardUnder === "showcasescreen"
    readonly property bool cardOverPage: cardUnder === "showcasescreen" || cardUnder === "allgamesscreen"
                                         || cardUnder === "achievementsscreen" || cardUnder === "discoverscreen"
    readonly property bool gameCardInFront: root.state === "gameviewscreen" && !!gameviewloader.item && gameviewloader.item.cardInFront === true
    // Help bar text follows theme.text everywhere EXCEPT the settings page,
    // whose background is locked black — there it stays light so it never vanishes.
    ButtonHelpBar {
    id: buttonbar

        onPromptClicked: root.helpClick(button)
        onLeftPromptClicked: root.toggleAppDrawer()

        height: vpx(50)
        // Settings: the console's Search pill sits up and in from the corner
        // (its right edge 95 % across, its bottom 94 % down).
        readonly property bool settingsPos: root.state === "settingsscreen"
        anchors {
            left: parent.left; leftMargin: globalMargin
            right: parent.right; rightMargin: settingsPos ? vpx(63) : globalMargin
            bottom: parent.bottom; bottomMargin: settingsPos ? vpx(37) : 0
        }
        // (Build 355: not on Home, as the console; its news reader keeps its own. The code stays.)
        visible: settings.HideButtonHelp === "No" && root.state !== "launchgamescreen" && !gameCardInFront
                 && !(root.state === "showcasescreen" && !!showcaseLoader.item && showcaseLoader.item.hintsOff === true)

        // Pinned bottom-left, away from the right-hand prompts. Shown on every
        // screen because Select opens the drawer from anywhere — the root key
        // handler catches it wherever the focused screen doesn't.
        //
        // The bar itself already hides on the launch screen and when the user
        // turns button help off, so this needs no state test of its own. It is
        // suppressed while the drawer is open, where Select closes rather than
        // opens and the prompt would be misleading.
        // Hidden when the drawer is open (Select closes rather than opens), and
        // when a screen has cleared the helpbar entirely — Discover's X toggle
        // nulls the model to hide its UI, and this prompt has to go with it
        // rather than sitting there alone.
        // Select: the Guide Menu (the App drawer). In My games & apps it's the
        // pill's first prompt (ButtonHelpBar), clear of the rail's corner.
        // Settings shows only Y Search, as the console does.
        // Discover's pill has all four of its own prompts instead.
        // (Home's collection rows, build 383: their own prompts only, as the console.)
        // (Build 473) Achievements (every tab, a game's pages, details, filters
        // and pop-ups) shows none either, as the console; View still opens the Guide.
        leftPromptText: (drawerOpen || hideAppsPrompt || homeEditOpen || root.state === "settingsscreen" || root.state === "discoverscreen" || root.state === "gameviewscreen"
                         || root.state === "achievementsscreen"
                         || (root.state === "showcasescreen" && !!showcaseLoader.item && showcaseLoader.item.collectionHint !== "")) ? "" : "Guide"
        // Path is relative to ButtonHelpBar.qml, NOT this file: the string is
        // converted to a url by the `source:` binding inside that component, so
        // it resolves against that component's folder. Same "../" the delegate
        // beside it uses.
        leftPromptIcon: "../assets/images/icon_select.svg"
        // Every screen: the console's pill, floating over the content.
        pill: true
        // Discover: A, X, Y and B all shown (elsewhere A, B and Y go without saying).
        // Edit groups on Home (build 377) shows its A and B too, as the console.
        showAll: root.state === "discoverscreen" || homeEditOpen
        z: homeEditOpen ? 450 : 0                          // over that page (z 400), under the Guide
        promptColor: helpPromptColor
    }

    // ── App drawer ────────────────────────────────────────────────────────
    // ── Mouse back / right button ────────────────────────────────────────
    // Every screen's full-screen blocker MouseArea takes Qt.AllButtons and
    // discards what it doesn't use, so a mouse Back button was swallowed
    // before it reached anything. This sits above them all and accepts ONLY
    // the back and right buttons — left clicks, touch, hover and wheel pass
    // straight through, so nothing else changes.
    //
    // Remove Qt.RightButton below to make it thumb-button only.
    readonly property int mouseBackButtons: Qt.BackButton | Qt.RightButton

    // ── Clickable prompts ─────────────────────────────────────────────────
    // A click on a help prompt travels the way its key would: from the
    // focused item up through its parents. The first one with a
    // helpAction(button) that returns true has handled it (a tile takes A,
    // a panel its own buttons, the screen the rest). Unclaimed B falls
    // back to mouseBack(), which already mirrors B on every screen.
    function helpClick(button) {
        if (frontendBusy()) return;
        var it = root.Window.activeFocusItem;
        for (var n = 0; it && n < 64; n++, it = it.parent) {
            if (typeof it.helpAction === "function" && it.helpAction(button) === true) return;
        }
        if (button === "cancel") mouseBack();
    }
    function frontendBusy() { return state === "launchgamescreen"; }
    // Select (and the Apps prompt): open or close the App Drawer.
    function toggleAppDrawer() {
        if (searchOpen) return;   // no drawer over an open search
        if (drawerOpen) {
            closeAppDrawer();
        } else {
            playAccept();
            drawerOpenChime.restart();    // tabRight follows once accept has sounded
            openAppDrawer();
        }
    }

    function mouseBack() {
        // (Build 415) The Xbox search page: B (keyboard -> closed, results -> Search closed).
        if (searchOpen && librarySearchMode !== "ra") { librarySearch.backPress(); return; }
        // Global search mirrors B: results -> back to the keyboard, keyboard -> close.
        if (searchOpen) {
            playBack();
            if (librarySearch.showingResults) librarySearch.resetSearch();
            else                              librarySearch.closeSearch();
            return;
        }
        if (drawerOpen) { appDrawerLoader.item.backPress(); return; }   // menus first, then the drawer
        if (gameRoomOpen) { closeGameRoom(); return; }
        if (homeEditOpen && homeEditLoader.item) { homeEditLoader.item.backPress(); return; }
        if (state === "launchgamescreen") { previousScreen(); return; }
        // Otherwise hand it to the screen showing, if it knows what B means.
        var scr = activeScreenItem ? activeScreenItem.item : null;
        if (scr && typeof scr.mouseBack === "function") scr.mouseBack();
    }

    // Frame rate counter (Settings > Appearance > Diagnostics). Top-left,
    // above everything. Exists only while switched on.
    Loader {
        active: frameCounterLive
        z: 2000
        anchors { left: parent.left; top: parent.top; margins: vpx(8) }
        sourceComponent: Component { FrameCounter { } }
    }

    MouseArea {
        anchors.fill: parent
        z: 1000
        acceptedButtons: root.mouseBackButtons
        propagateComposedEvents: true
        onPressed:  mouse.accepted = true
        onReleased: {
            mouse.accepted = true;
            // Right-click inside the open drawer: an app's quick menu.
            if (mouse.button === Qt.RightButton && drawerOpen
                && appDrawerLoader.item.contextAt(mouse.x, mouse.y)) return;
            root.mouseBack();
        }
    }

    // ── HQ: blurred screen behind the app drawer ─────────────────────────
    // A one-time SNAPSHOT of the current screen, blurred, faded in with the
    // drawer's slide. Snapshot rather than live: a live full-screen FastBlur
    // is a blur pass every frame; this is one pass per open. Fail-safe: if
    // FastBlur can't render on a GPU the layer is simply transparent and the
    // drawer looks as it does today. Sits just under the drawer (z 499).
    Loader {
        anchors.fill: parent
        z: 499
        active: hqDrawerBlur && !deviceHot
        sourceComponent: Item {
            // (Build 467: not under Customize the guide opened from Settings.)
            visible: drawerSlide > 0.001 && !(appDrawerLoader.item && appDrawerLoader.item.custOnly)
            opacity: drawerSlide
            ShaderEffectSource {
            id: drawerSnap
                anchors.fill: parent
                sourceItem: activeScreenItem
                // Live only while the drawer is sliding open, then frozen. A
                // single capture at the open instant caught the highlighted
                // tile mid-transition: its art was still faded out under the
                // preview video, and the video had just been torn down — so
                // the snapshot held an empty tile for as long as the drawer
                // stayed open. The slide is longer than the art's 200ms
                // restore, so by the time this freezes the tile is whole.
                live: drawerOpen && drawerSlide < 1
                hideSource: false
                visible: false
                textureSize: Qt.size(Math.round(width * drawerBlurRes / hiResScale), Math.round(height * drawerBlurRes / hiResScale))
            }
            FastBlur {
                // Big desktop screens: blur at 1080p size and scale up — same
                // look, a quarter of the GPU memory at 4K (1 on Android).
                width: parent.width / hiResScale
                height: parent.height / hiResScale
                scale: hiResScale
                transformOrigin: Item.TopLeft
                source: drawerSnap
                radius: 48
                cached: true
            }
            // Capture the instant the drawer starts opening, before it slides
            // over the screen. live:false means this is the only capture.
            Connections {
                target: root
                onDrawerOpenChanged: if (drawerOpen) drawerSnap.scheduleUpdate()
            }
        }
    }

    // One instance at the top level so it overlays every screen. z sits above
    // launchgameloader (z: 100) and the help bar so nothing draws over it.
    // The drawer's DATA (app index, categories, favourites, hidden lists) is
    // always here: the Home and library hide sets are built from it at
    // startup. Global/AppLibrary.qml.
    // App tiles' brand-color plates (Global/AppColors.qml): each icon
    // measured once, kept in memory and in api.memory.
    // Warms every app icon into Qt's image cache after Home is up, one at a
    // time at a quiet moment, with the theme-wide request (appIconPx, Fit).
    // On Android each icon is a round trip through Pegasus' icon provider
    // (JNI, PNG encode, decode), run one after another in one thread: paid
    // here, in the background, instead of when the Apps page or a Home row
    // first shows the tile. Paced so Home's own art isn't queued behind it.
    property int iconWarmN: 0
    Timer {
        interval: 150; repeat: true
        running: homeDataReady && iconWarmN < appLib.appIndex.length
        onTriggered: if (Date.now() - lastNavMs > 800) iconWarmN++
    }
    Repeater {
        model: iconWarmN
        delegate: Image {
            visible: false
            source: index < appLib.appIndex.length ? (appLib.appIndex[index].art || "") : ""
            sourceSize { width: appIconPx; height: appIconPx }
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: true
        }
    }
    AppColors {
    id: appColors
    }

    AppLibrary {
    id: appLib
        // Same constant the system-row filter uses, so the collection the
        // drawer shows is exactly the one hidden from the row — they can't
        // drift apart.
        collectionMatch: root.appsCollectionName
        // Every Android source: "Android" plus your android / androidapps /
        // androidgames collections. An explicit list wins over collectionMatch,
        // which stays only as the fallback when none of them exist.
        collections: drawerCollections
        pcMode: onDesktop
        // Names of the PC game collections in that list: their entries go to
        // the Games tab whatever their genre says.
        pcGameCollections: {
            var out = [], cols = drawerCollections;
            for (var i = 0; i < cols.length; i++)
                if (isPcGamesCollection(cols[i])) out.push(cols[i].name);
            return out;
        }
    }

    // The drawer's SCREEN isn't built before the theme's first frame (it used
    // to be: 1,700 lines of QML nobody sees until they press the button). It's
    // built in the background from 7 s after start (after the search's 5 s
    // warm-up), at the first moment you've been idle for 1.5 s — building it
    // is a one-off ~0.1 s frame, which shouldn't land mid-scroll — or at once
    // if opened before that, and
    // kept from then on. Everything that used to read appDrawer reads these
    // instead; they're safe before it exists.
    //
    // Why not on first open, as it was: the drawer pre-decodes every icon
    // (AppDrawer.qml, the warmer Repeater), and built on open that ran in the
    // same moment as the rows, so on the first open of every session the
    // icons decoded while the drawer slid in: they popped in one by one.
    readonly property bool drawerOpen:  appDrawerLoader.item ? appDrawerLoader.item.open  : false
    readonly property real drawerSlide: appDrawerLoader.item ? appDrawerLoader.item.slide : 0
    Timer {
    id: drawerPrebuild
        interval: 7000; running: true; repeat: true
        onTriggered: {
            if (appDrawerLoader.active) { stop(); return; }
            interval = 500;                                  // then check twice a second
            if (Date.now() - lastNavMs < 1500) return;       // you're moving: later
            stop();
            appDrawerLoader.asynchronous = true;
            appDrawerLoader.active = true;
        }
    }
    function openAppDrawer() {
        // Still building in the background: switching to synchronous makes the
        // Loader finish now, so item is there on the next line.
        appDrawerLoader.asynchronous = false;
        if (!appDrawerLoader.active) appDrawerLoader.active = true;
        appDrawerLoader.item.openDrawer();
    }
    function closeAppDrawer() {
        if (appDrawerLoader.item) appDrawerLoader.item.closeDrawer();
    }
    // (Build 421) Settings › Personalization › Guide (P09): Customize the
    // guide. Build 467: straight away, in place: the Guide opens already at
    // rest and undrawn (AppDrawer.openCustOnly), no slide; B (or A on Close)
    // shuts both at once and focus goes back to the Guide tile.
    function openGuideCustomize() {
        appDrawerLoader.asynchronous = false;
        if (!appDrawerLoader.active) appDrawerLoader.active = true;
        var d = appDrawerLoader.item;
        if (!d) return;
        d.openCustOnly();
    }

    Loader {
    id: appDrawerLoader
        anchors.fill: parent
        z: 500
        active: false
        // The XBSX Guide (Global/AppDrawer.qml). Build 429 removed the classic
        // App drawer (AppDrawerClassic.qml, Settings > Guide Menu).
        sourceComponent: appDrawerComponent
    }

    // ── Magnifier (build 433) ─────────────────────────────────────────────
    // The console's zoom mode, look-only: Guide › Profile & system ›
    // Magnifier (or Settings › Accessibility › Magnifier) turns it on. RT /
    // LT zoom in / out through zoomLevels (held: repeats), the D-pad and
    // left stick pan (themes don't get the right stick), B turns it off.
    // Every other key is swallowed, so nothing underneath moves; focus goes
    // back where it was. Mouse / touch: the wheel zooms, a drag pans, a
    // pinch zooms, a tap on the label turns it off.
    // HOW: while on (and only then: a Loader), a ShaderEffectSource renders
    // the part of the theme in view (sourceRect) at the full screen's size,
    // so text is redrawn crisp rather than stretched; the theme itself isn't
    // drawn to the screen meanwhile (hideSource), so it isn't drawn twice.
    // It sits just OUTSIDE the theme's root (its sibling, in Pegasus' own
    // loader): inside, it would be capturing itself.
    readonly property var zoomLevels: [1.5, 2, 3, 4]
    property bool zoomOn: false
    property int  zoomIdx: 1
    property real zoomCX: 0                 // the point in view's centre, in the theme's coordinates
    property real zoomCY: 0
    property var  zoomPrevFocus: null
    readonly property real zoomFactor: zoomLevels[zoomIdx]
    function openMagnifier() {
        if (zoomOn || !root.parent) return;
        var f = root.Window.activeFocusItem;
        zoomPrevFocus = f;
        // Centred on what has focus, when it's a thing on screen; else the middle.
        var c = null;
        if (f && f !== root && f.width > 0 && f.width < width * 0.9) c = f.mapToItem(root, f.width / 2, f.height / 2);
        zoomCX = c ? c.x : width / 2;
        zoomCY = c ? c.y : height / 2;
        zoomIdx = 1;
        zoomOn = true;
        console.log("[magnifier] on at " + zoomFactor + "x");
    }
    function closeMagnifier() {
        if (!zoomOn) return;
        zoomOn = false;
        var f = zoomPrevFocus; zoomPrevFocus = null;
        if (f) f.forceActiveFocus();
        console.log("[magnifier] off");
    }
    function zoomStep(d) {
        var i = Math.max(0, Math.min(zoomLevels.length - 1, zoomIdx + d));
        if (i === zoomIdx) return;
        zoomIdx = i; playToggle();
    }
    // Pan by a share of what's in view (so it feels the same at every level).
    function zoomPan(dx, dy) {
        zoomCX = zoomClamp(zoomCX + dx * width / zoomFactor * 0.15, width);
        zoomCY = zoomClamp(zoomCY + dy * height / zoomFactor * 0.15, height);
    }
    function zoomClamp(v, size) { var h = size / zoomFactor / 2; return Math.max(h, Math.min(size - h, v)); }
    Loader {
    id: zoomLoader
        // Pegasus' loader, beside the theme's root (see above).
        parent: root.parent
        x: root.x; y: root.y; width: root.width; height: root.height
        z: root.z + 1
        active: root.zoomOn
        onLoaded: item.forceActiveFocus()
        sourceComponent: FocusScope {
        id: zoomLayer
            // Smooth zoom and pan; the view's centre is kept inside the edges
            // at the zoom being drawn, so it never shows past them.
            property real zf: root.zoomFactor
            Behavior on zf { NumberAnimation { duration: animMs(180); easing.type: Easing.OutQuad } }
            property real cx: root.zoomCX
            property real cy: root.zoomCY
            Behavior on cx { NumberAnimation { duration: animMs(140); easing.type: Easing.OutQuad } }
            Behavior on cy { NumberAnimation { duration: animMs(140); easing.type: Easing.OutQuad } }
            readonly property real vw: root.width / zf
            readonly property real vh: root.height / zf
            readonly property real vx: Math.max(0, Math.min(root.width - vw, cx - vw / 2))
            readonly property real vy: Math.max(0, Math.min(root.height - vh, cy - vh / 2))
            ShaderEffectSource {
                anchors.fill: parent
                sourceItem: root
                hideSource: true
                live: true
                smooth: true
                sourceRect: Qt.rect(zoomLayer.vx, zoomLayer.vy, zoomLayer.vw, zoomLayer.vh)
                textureSize: Qt.size(Math.round(root.width), Math.round(root.height))
            }
            // RT / LT held: one step at once, then one every 350 ms.
            property int holdDir: 0
            Timer { id: zoomHold; interval: 350; repeat: true; onTriggered: root.zoomStep(zoomLayer.holdDir) }
            Keys.onPressed: {
                event.accepted = true;                                  // look-only: nothing goes underneath
                if (api.keys.isPageDown(event)) { if (!event.isAutoRepeat) { holdDir = 1; root.zoomStep(1); zoomHold.restart(); } return; }
                if (api.keys.isPageUp(event))   { if (!event.isAutoRepeat) { holdDir = -1; root.zoomStep(-1); zoomHold.restart(); } return; }
                if (api.keys.isCancel(event))   { if (!event.isAutoRepeat) { playBack(); root.closeMagnifier(); } return; }
                if (event.key === Qt.Key_Left)  { root.zoomPan(-1, 0); return; }
                if (event.key === Qt.Key_Right) { root.zoomPan(1, 0); return; }
                if (event.key === Qt.Key_Up)    { root.zoomPan(0, -1); return; }
                if (event.key === Qt.Key_Down)  { root.zoomPan(0, 1); return; }
            }
            Keys.onReleased: {
                event.accepted = true;
                if (!event.isAutoRepeat && (api.keys.isPageDown(event) || api.keys.isPageUp(event))) { zoomHold.stop(); holdDir = 0; }
            }
            // Mouse / touch: a drag pans, the wheel zooms, a pinch zooms.
            PinchArea {
                anchors.fill: parent
                onPinchFinished: root.zoomStep(pinch.scale > 1.15 ? 1 : pinch.scale < 0.87 ? -1 : 0)
                MouseArea {
                    anchors.fill: parent
                    property real lx: 0
                    property real ly: 0
                    onPressed: { lx = mouse.x; ly = mouse.y; }
                    onPositionChanged: {
                        root.zoomCX = root.zoomClamp(root.zoomCX - (mouse.x - lx) / root.zoomFactor, root.width);
                        root.zoomCY = root.zoomClamp(root.zoomCY - (mouse.y - ly) / root.zoomFactor, root.height);
                        lx = mouse.x; ly = mouse.y;
                    }
                    onWheel: {
                        wheel.accepted = true;
                        if (wheel.angleDelta.y > 0) root.zoomStep(1); else if (wheel.angleDelta.y < 0) root.zoomStep(-1);
                    }
                }
            }
            // The label: not magnified (it isn't in the capture), in the help
            // bar's pill style. A tap on it turns the Magnifier off.
            Rectangle {
            id: zoomPill
                anchors { right: parent.right; top: parent.top; rightMargin: vpx(24); topMargin: vpx(20) }
                width: zoomRow.width + vpx(28); height: vpx(40)
                radius: vpx(6)
                color: Qt.rgba(0, 0, 0, 0.62)
                Row {
                id: zoomRow
                    anchors.centerIn: parent
                    spacing: vpx(10)
                    Text {
                        text: "Magnifier on  \u00B7  " + root.zoomFactor + "x"
                        color: "#ffffff"
                        font.family: subtitleFont.name; font.pixelSize: fpx(16)
                        height: vpx(30); verticalAlignment: Text.AlignVCenter
                    }
                    Image {
                        source: "assets/images/controller/" + Utils.processButtonArt("cancel") + ".png"
                        width: vpx(30); height: vpx(30)
                        sourceSize { width: Math.round(vpx(30) * 2); height: Math.round(vpx(30) * 2) }
                        fillMode: Image.PreserveAspectFit
                        smooth: true; asynchronous: true
                    }
                    Text {
                        text: "Exit"
                        color: "#ffffff"
                        font.family: subtitleFont.name; font.pixelSize: fpx(16)
                        height: vpx(30); verticalAlignment: Text.AlignVCenter
                    }
                }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -vpx(6)
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { playBack(); root.closeMagnifier(); }
                }
            }
        }
    }

    // ── Edit groups on Home (build 377) ───────────────────────────────────
    // A full-screen page over whichever screen opened it (a Home group
    // row's Edit, the library's make-room dialog), built only while open.
    // Leaving it lands on Home from the top, as the console does; Home's
    // rows already show any new order (homeGroups).
    readonly property bool homeEditOpen: homeEditLoader.active
    property string homeEditKey: ""
    property string homeEditMode: "groups"                 // or "games" (Edit games on Home)
    // (Build 422) Opened from Settings › Home: closing goes back to Settings,
    // on the Edit card, not to Home.
    property bool homeEditFromSettings: false
    function openHomeGroupsEdit(key) {
        playAccept();
        homeEditFromSettings = (root.state === "settingsscreen");
        homeEditKey = key || ""; homeEditMode = "groups";
        homeEditLoader.active = true;
    }
    function openHomeGamesEdit(id) {
        playAccept();
        homeEditFromSettings = (root.state === "settingsscreen");
        homeEditKey = id || ""; homeEditMode = "games";
        homeEditLoader.active = true;
    }
    function closeHomeGroupsEdit() {
        homeEditLoader.active = false;
        homeEditKey = "";
        if (homeEditFromSettings) {
            homeEditFromSettings = false;
            if (settingsloader.item) settingsloader.item.focusContent();
            return;
        }
        if (root.state !== "showcasescreen") navigator.home("showcasescreen");
        var h = showcaseLoader.item;
        if (h && typeof h.resetToTop === "function") Qt.callLater(h.resetToTop);
    }
    Loader {
    id: homeEditLoader
        anchors.fill: parent
        z: 400                                             // over the screens, under the Guide
        active: false
        sourceComponent: HomeGroupsEdit {
            startKey: root.homeEditKey
            mode: root.homeEditMode
            onClosed: root.closeHomeGroupsEdit()
        }
    }

    // ── The eleventh game for Home (build 378) ─────────────────────
    // The library's make-room dialog, with games' words (PLACEHOLDER: no
    // reference for the games version), over whichever screen asked (the
    // library, Home's More options, Game details). CANCEL (focused) or B
    // closes it, nothing changed; MANAGE GAMES opens Edit games on Home.
    property bool gameRoomOpen: false
    property string gameRoomTitle: ""
    property int gameRoomPick: 1
    property var gameRoomFocus: null
    function openGameRoom(title) {
        playAccept();
        gameRoomTitle = title; gameRoomPick = 1;
        gameRoomFocus = root.Window.activeFocusItem;
        gameRoomOpen = true;
        gameRoomDlg.forceActiveFocus();
    }
    function closeGameRoom(quiet) {
        if (quiet !== true) playBack();
        gameRoomOpen = false;
        if (gameRoomFocus) { try { gameRoomFocus.forceActiveFocus(); } catch (e) {} }
        gameRoomFocus = null;
    }
    function pickGameRoom(i) {
        if (i === 1) { closeGameRoom(); return; }
        gameRoomOpen = false; gameRoomFocus = null;
        openHomeGamesEdit("");
    }
    Item {
    id: gameRoomDlg
        visible: root.gameRoomOpen; z: 460
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.6
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: root.closeGameRoom() } }
        Rectangle {
            x: 0; width: parent.width
            y: vpx(90); height: parent.height - vpx(180)
            color: menuPal.light ? "#F2F2F2" : "#262626"
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
            Text {
            id: roomTitle
                x: vpx(92); y: vpx(58); width: parent.width - vpx(184)
                text: "You need to make room for this game"
                elide: Text.ElideRight
                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(36)
            }
            Text {
                x: roomTitle.x; anchors { top: roomTitle.bottom; topMargin: vpx(14) }
                width: roomTitle.width; wrapMode: Text.WordWrap
                text: "You can add up to " + homeGameCap + " games to Home. Replace a game to make room for \u201C" + root.gameRoomTitle + ".\u201D"
                color: menuPal.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            Row {
                x: roomTitle.x; anchors { bottom: parent.bottom; bottomMargin: vpx(52) }
                spacing: vpx(8)
                Repeater {
                    model: ["MANAGE GAMES", "CANCEL"]
                    delegate: Rectangle {
                        readonly property bool cur: index === root.gameRoomPick && gameRoomDlg.activeFocus
                        width: Math.max(vpx(200), roomBtn.implicitWidth + vpx(56)); height: vpx(62)
                        color: cur ? (menuPal.light ? "#FFFFFF" : "#3C3C3C") : (menuPal.light ? "#E2E2E2" : "#333333")
                        RAFocus { on: cur }
                        Text {
                        id: roomBtn
                            anchors.centerIn: parent
                            text: modelData
                            color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(15); font.bold: true
                        }
                        MouseArea { anchors.fill: parent; onClicked: { root.gameRoomPick = index; root.pickGameRoom(index); } }
                    }
                }
            }
        }
        function helpAction(button) {
            if (button === "accept") { root.pickGameRoom(root.gameRoomPick); return true; }
            if (button === "cancel") { root.closeGameRoom(); return true; }
            return false;
        }
        Keys.onLeftPressed:  if (root.gameRoomPick > 0) { root.gameRoomPick--; playNav(); }
        Keys.onRightPressed: if (root.gameRoomPick < 1) { root.gameRoomPick++; playNav(); }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event))      { event.accepted = true; root.pickGameRoom(root.gameRoomPick); }
            else if (api.keys.isCancel(event)) { event.accepted = true; root.closeGameRoom(); }
            else if (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right) event.accepted = true;
        }
    }

    // A short note over every screen (build 376: a full group, from Game
    // details and the Guide, which have no toast of their own). Home's
    // toast, in the same place.
    property string noteText: ""
    function showNote(t) { noteText = t; noteTimer.restart(); }
    Timer { id: noteTimer; interval: 2600; onTriggered: root.noteText = "" }
    Rectangle {
        visible: root.noteText !== ""
        z: 600
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: vpx(66) }
        width: noteLbl.implicitWidth + vpx(36); height: vpx(40); radius: vpx(4)
        color: menuPal.light ? "#FFFFFF" : "#2C2C2C"
        border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
        Text {
        id: noteLbl
            anchors.centerIn: parent
            text: root.noteText
            color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
    }

    Component {
    id: appDrawerComponent
    AppDrawer        { lib: appLib; title: "My games & apps" }
    }

    // What the panel asks for. (These were handlers on the one AppDrawer;
    // a Connections serves the loaded one.)
    Connections {
        target: appDrawerLoader.item
        ignoreUnknownSignals: true

        // Reuses the Discover launch path, which deliberately does NOT push
        // onto lastState — so coming back from an app returns to the screen
        // that was showing, rather than re-entering wherever the drawer was
        // opened from.
        onAppChosen: launchAppFromDrawer(game)
        // Dismissal (B / Select / scrim): back, then the slide. Navigation
        // (Home, Library, Discover, RA, Settings): the destination plays its
        // own accept, so only the slide is added here — a back sound as well
        // was landing on top of that accept.
        onClosed: {
            if (byUser) playBack();
            // (Build 467: no slide, so no slide sound, from Settings' Customize.)
            if (!appDrawerLoader.item || !appDrawerLoader.item.custOnly) drawerCloseChime.restart();
            if (homeHidePending) homeHideAfterDrawer.restart();
        }

        // Home resets the back stack rather than pushing onto it — otherwise
        // backing out of the Showcase would return to whatever screen you were
        // on when you opened the drawer, which isn't what "Home" means. Seeded
        // rather than emptied because previousScreen() reads the top of the
        // stack without checking it's non-empty.
        onNavHome: {
            // (Build 399) Already on Home: close what's open over it (a
            // More page and its panels, Add to <group>, the media carousel,
            // the news reader, More options); they aren't screens, so this
            // returned before and left them up.
            if (root.state === "showcasescreen") {
                var home = showcaseLoader.item;
                if (home && typeof home.overlayOpen === "function" && home.overlayOpen()) {
                    playAccept();
                    home.closeForGuideHome();
                }
                return;
            }
            playAccept();
            navigator.home("showcasescreen");
            searchReturnDepth = -1;     // history cleared: no search to return to
        }
        // Library pushes normally, so Back returns where you came from.
        onNavLibrary: {
            allGamesScreen();
        }
        // Action tiles. Each pushes onto the back stack the same way the rest
        // of the theme does, so Back returns to wherever the drawer was opened.
        onNavDiscover: {
            if (root.state === "discoverscreen") return;
            discoverScreen(null);
        }
        onNavAchievements: {
            if (root.state === "achievementsscreen") return;
            achievementsScreen();
        }
        // (Build 359) The Guide's Achievements tile: straight to Gaming.
        onNavAchievementsGaming: {
            if (root.state === "achievementsscreen") return;
            achievementsScreen(true);
        }
        // Search opens the shared overlay on top of whatever screen is
        // showing; the drawer has already handed focus back by this point,
        // so the search captures the right item to return to.
        onNavSearch: openLibrarySearch()
        onNavSettings: {
            if (root.state === "settingsscreen") return;
            settingsScreen();
        }
        // Last-resort recovery: re-apply the current state so every loader's
        // `focus: shown` binding re-evaluates and the active screen takes focus
        // back. Only fires if the captured item is gone.
        onFocusRestoreFailed: {
            var s = root.state;
            root.state = "";
            root.state = s;
        }
    }

    // Disc picker for multi-disc games, shown before the launch splash (see
    // askDisc). Above the drawer and search so a launch from either works.
    DiscPicker {
    id: discPicker

        z: 700
        onChosen: discChosen(index)
        onClosed: {
            if (discPrevFocus) {
                discPrevFocus.forceActiveFocus();
            } else {
                var s = root.state;
                root.state = "";
                root.state = s;
            }
            discPrevFocus = null;
        }
    }

    // Global library search. Above the drawer (500) and its blur (499) so it
    // can be opened from a drawer tile; below the mouse-back catcher (1000).
    // Focus goes back to whatever had it, the same way the drawer does it,
    // with the same state re-apply as the fallback.
    Loader {
    id: librarySearchLoader
        anchors.fill: parent
        z: 600
        active: searchWarmupGo || searchWanted
        sourceComponent: Component {
    LibrarySearch {

        title: librarySearchMode === "ra" ? "RA SEARCH" : "SEARCH LIBRARY"
        warmup: searchWarmupGo
        onClosed: {
            if (searchPrevFocus) {
                searchPrevFocus.forceActiveFocus();
            } else {
                var s = root.state;
                root.state = "";
                root.state = s;
            }
            searchPrevFocus = null;
        }
        onChosen: {
            // From Game Details itself the page just swaps games (gameDetails
            // doesn't push), so there's no separate screen to come back to.
            if (root.state !== "gameviewscreen")
                searchReturnDepth = navigator.depth;
            openGame(game);
        }
    }
        }   // Component
    }   // librarySearchLoader

    // Build 415: the console's search page (Global/XboxSearchPage.qml), for
    // Search with no mode. Built when LibrarySearch is (5 s after start, or
    // when first asked for); its title index starts once LibrarySearch's is
    // done, so the two idle builds never run at the same time.
    Loader {
    id: xboxSearchLoader
        anchors.fill: parent
        z: 600
        active: searchWarmupGo || searchWanted
        sourceComponent: Component {
    XboxSearchPage {
        warmup: searchWarmupGo && (!librarySearchLoader.item || librarySearchLoader.item.indexReady)
        onClosed: {
            if (searchPrevFocus) {
                searchPrevFocus.forceActiveFocus();
            } else {
                var s = root.state;
                root.state = "";
                root.state = s;
            }
            searchPrevFocus = null;
        }
        onChosen: {
            // (as LibrarySearch: B from the card comes back here)
            if (root.state !== "gameviewscreen")
                searchReturnDepth = navigator.depth;
            openGame(game);
        }
    }
        }   // Component
    }   // xboxSearchLoader

    // Trigger. Screens accept the keys they use, so anything they ignore
    // bubbles up to here — which is why this works from any screen without
    // touching the individual views.
    //
    // 1048586 = Select, captured from the device log. Tab is kept for
    // desktop testing.
    // While a pop-up is up, its open key rides along: every screen
    // that lets Select through to here lets that key through too.
    readonly property var appDrawerKeys: friendPopups.showing ? [ 1048586, Qt.Key_Tab ].concat(friendPopupKeys) : [ 1048586, Qt.Key_Tab ]

    // ── The toast (RetroAchievements/RAFriendPopups.qml): Welcome back, and
    // friends signing in ──────────────────────────────────────────────────
    // The right stick's click opens the pop-up that is up (1048585 = R3,
    // the key after L3's 1048582..: Pegasus' own gamepad key list; nothing
    // else in the theme uses it). F2 stands in on a keyboard. (Build 462)
    // The toast shows no prompt for it; R3, F2 and a tap still open it.
    readonly property var friendPopupKeys: [ 1048585, Qt.Key_F2 ]
    // What a pop-up asked to open ({ svc, name, summary }): the RA page
    // (AchievementsView) takes it when it is there, and clears it.
    property var friendPopupAsk: null
    // A friend's sign-in: Social's Friends list, on that friend (the
    // summary: the list). B from there leaves the RA page as it always does.
    function openFriendPopup(c) {
        if (!c || frontendBusy()) return;
        playAccept();
        if (drawerOpen) closeAppDrawer();
        console.log("[popups] opened from " + root.state + ": " + (c.summary ? "summary" : c.name) + " (" + c.svc + ")");
        if (root.state !== "achievementsscreen") {
            // To the RA page, on Social; it takes the request as it loads.
            steamFromDetails = false;
            raGameOpen = false; raDetailsGame = null;
            raOverviewTab = 1;
            friendPopupAsk = c;
            navigator.go("achievementsscreen");
        } else friendPopupAsk = c;
    }
    // The theme's toast chime. (Build 437; build 469: the Startup chime switch
    // is gone) Only the navigation volume at 0% silences it; the toast setting
    // only shows or hides toasts.
    function popupSound() {
        if (sfxStartupVol > 0) { sfxStartup.stop(); sfxStartup.play(); console.log("[popups] chime played"); }
        else console.log("[popups] no chime (the navigation volume is 0%)");
    }
    RAFriendPopups {
    id: friendPopups
        anchors.fill: parent
        z: 9000
        blocked: introLoader.active || root.state === "launchgamescreen" || launchSuspended
    }

    Keys.onPressed: {
        if (event.isAutoRepeat) return;

        // Ctrl+F (keyboard): frame rate counter on/off — the same switch as
        // Settings › System › Frame rate counter, for quick desktop checks.
        if (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)) {
            event.accepted = true;
            var fc = frameCounterLive ? "No" : "Yes";
            settingsStore.set("Frame counter", fc);
            settingsStore.set("Frame counterIndex", fc === "Yes" ? 1 : 0);   // Settings row is "No,Yes"
            settingsEpoch++;
            return;
        }

        // Start that no page took (nothing focused has More options): it goes
        // on to Pegasus, which opens its own menu. Logged so a device test
        // shows the hand-over.
        if (event.key === 1048587 || event.key === Qt.Key_Menu) { console.log("[start] not used by the theme here: Pegasus' menu " + Date.now()); return; }

        if (friendPopups.showing && friendPopupKeys.indexOf(event.key) !== -1) { event.accepted = true; friendPopups.open(); return; }
        if (appDrawerKeys.indexOf(event.key) === -1 || friendPopupKeys.indexOf(event.key) !== -1) return;
        event.accepted = true;
        toggleAppDrawer();
    }

    ///////////////////
    // SOUND EFFECTS //
    ///////////////////

    // Master menu-sound volume: the Menu Volume level (0-1; build 432 lets
    // it reach 0, which is silent). SoundEffect.volume is capped at 1.0.
    // (Build 437) "Menu sounds" (Mute) is gone: migrateMenuSounds() turned a
    // saved "No" into Menu Volume 0.
    property real sfxVolume: {
        var v = parseFloat(settings.MenuVolume);
        return (isNaN(v) || v < 0) ? 1.0 : Math.min(v, 1.0);
    }
    // (Build 432) Each sound's own level: 0 when its switch ("Sound: <name>")
    // is off, else 1. Its SoundEffect plays at sfxVolume times this. Read
    // only when a setting changes. (Build 436) A saved "Sound: <name> volume"
    // from builds 432-435 is ignored, not deleted.
    function sfxLevel(name) {
        var e = settingsEpoch;
        return String(settingsStore.get("Sound: " + name, "Yes")) === "No" ? 0 : 1;
    }
    readonly property real sfxNavVol:      sfxVolume * sfxLevel("navigate")
    readonly property real sfxSelectVol:   sfxVolume * sfxLevel("select")
    readonly property real sfxBackVol:     sfxVolume * sfxLevel("back")
    readonly property real sfxToggleVol:   sfxVolume * sfxLevel("toggle")
    readonly property real sfxTabLeftVol:  sfxVolume * sfxLevel("tab left")
    readonly property real sfxTabRightVol: sfxVolume * sfxLevel("tab right")
    // (Build 469) No switch of its own: the navigation volume only.
    readonly property real sfxStartupVol:  sfxVolume

    // Startup chime — plays shortly after the theme loads (delay lets the audio
    // engine come up so the first play isn't dropped). Respects the menu volume.
    Timer {
        // Started the first time the theme gets focus: that is when Pegasus
        // hides its own splash and the theme appears. Starting at load (as
        // before) fired while Pegasus' splash was still on screen.
        id: startupChimeTimer
        interval: 150; running: false; repeat: false
        // With the intro on, the chime waits for the fade into Home (onRevealing)
        onTriggered: if (!introLoader.active) playStartupChime()
    }
    // Safety net: a platform that never reports focus still gets its chime.
    Timer {
        interval: 5000; running: true; repeat: false
        onTriggered: { homeDataReady = true; if (!introLoader.active) playStartupChime(); }
    }
    property bool startupChimeDone: false
    function playStartupChime() {
        if (startupChimeDone) return;
        startupChimeDone = true;
        // (Build 437) The chime follows only the master volume (build 469: its
        // own switch is gone), whatever the toast setting says.
        if (sfxStartupVol > 0) { sfxStartup.stop(); sfxStartup.play(); console.log("[popups] startup chime played"); }
        else console.log("[popups] no startup chime (the navigation volume is 0%)");
        // The welcome toast: a cold start only (not on the way back from a
        // game), with "Welcome & achievement toasts" on; silent when the
        // chime is off.
        if (settings.StartupChime !== "No" && !fromGame) { console.log("[popups] welcome toast"); friendPopups.welcome(); }
        else console.log("[popups] no welcome toast (" + (fromGame ? "back from a game" : "the toast setting is off") + ")");
    }
    // Who the welcome toast greets: your name (Settings › Account › Your
    // name, when shown), else the name of the profile shown on Home; that
    // profile's picture and service. "" where nothing is known (yet).
    function welcomeProfile() {
        var e = settingsEpoch, choice = String(settingsStore.get("Profile shown on Home", "RetroAchievements"));
        var raOk = cheevosData.raUserName !== "", xboxOk = xboxData.signedIn && xboxData.gamertag !== "", steamOk = steamData.configured && steamData.persona !== "";
        var svc = choice === "Xbox" && xboxOk ? "xbox" : choice === "Steam" && steamOk ? "steam"
                : choice === "All" && xboxOk ? "xbox" : raOk ? "ra" : xboxOk ? "xbox" : steamOk ? "steam" : "";
        var name = svc === "xbox" ? xboxData.gamertag : svc === "steam" ? steamData.persona : svc === "ra" ? cheevosData.raUserName : "";
        var avatar = svc === "xbox" ? xboxData.gamerpic : svc === "steam" ? steamData.avatar : svc === "ra" ? cheevosData.avatarUrl : "";
        return { svc: svc, name: shownName !== "" ? shownName : name, avatar: String(avatar || "") };
    }

    // ── Startup intro ─────────────────────────────────────────────────────
    // Cold start only (never on the way back from a game). Settings > Audio >
    // Startup intro. See Global/StartupIntro.qml.
    // Settings > Tiles > Frame glow (key "Tile Halo"), live: the soft glow
    // outside the focus frame (Global/FocusFrame.qml).
    readonly property bool tileHaloLive: { var e = settingsEpoch; return settingsStore.get("Tile Halo") === "Yes"; }

    property bool introDone: false
    // The game lists behind the Home rows (Lists/*.qml) filter and sort the
    // whole library, ~1.5 s on the test machine, and all of it ran before
    // Pegasus would hide its splash. With the intro on, they start right
    // after the theme appears, behind the intro, which waits for them.
    // Without the intro they start at load, as before.
    property bool homeDataReady: false
    Timer { id: homeDataTimer; interval: 50; onTriggered: homeDataReady = true }
    Loader {
    id: introLoader
        anchors.fill: parent
        z: 10000
        active: !introDone && !fromGame && settingsStore.get("Startup intro") === "Yes"
        sourceComponent: StartupIntro {
            volume: sfxVolume
            homeReady: showcaseLoader.status === Loader.Ready && homeDataReady
            onFinished: introDone = true
            onRevealing: playStartupChime()     // chime as the intro fades into Home
        }
    }
    SoundEffect {
        id: sfxStartup
        source: "assets/sfx/startup.wav"
        volume: sfxStartupVol
    }
    SoundEffect {
        id: sfxNav
        source: "assets/sfx/navigation.wav"
        volume: sfxNavVol
    }

    SoundEffect {
        id: sfxBack
        source: "assets/sfx/back.wav"
        volume: sfxBackVol
    }

    SoundEffect {
        id: sfxAccept
        source: "assets/sfx/accept.wav"
        volume: sfxSelectVol
    }

    SoundEffect {
        id: sfxToggle
        source: "assets/sfx/toggle.wav"
        volume: sfxToggleVol
    }

    SoundEffect {
        id: sfxTabLeft
        source: "assets/sfx/tab_left.wav"
        volume: sfxTabLeftVol
    }

    SoundEffect {
        id: sfxTabRight
        source: "assets/sfx/tab_right.wav"
        volume: sfxTabRightVol
    }
    
}
