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

FocusScope {
id: root

    property var game: api.allGames.get(0)
    property string favIcon: game && game.favorite ? "../assets/images/icon_unheart.svg" : "../assets/images/icon_heart.svg"
    property string collectionName: game ? game.collections.get(0).name : ""
    property string collectionShortName: game ? game.collections.get(0).shortName : ""
    property bool iamsteam: game ? (collectionShortName == "steam") : false
    property bool canPlayVideo: settings.VideoPreview === "Yes"
    property real detailsOpacity: (settings.DetailsDefault === "Yes") ? 1 : 0
    property bool blurBG: settings.GameBlurBackground === "Yes"

    // ── The game card (build 277) ───────────────────────────────────────
    // Header (logo or title, rating), ONE middle row, the button bar. The
    // row has two views that swap in place: the normal view (box art, Your
    // game stats) and the details view (box art, trailer, description,
    // screenshots). GAME DETAILS on the bar switches to the details view;
    // there the same button reads moreDetailsLabel and opens the details
    // page this button always opened. Every visit starts in the normal view.
    property bool detailsView: false
    readonly property string moreDetailsLabel: "MORE DETAILS"      // the wide button's text in the details view
    // The card's data follows the game only while this page is on screen:
    // the page stays loaded with `game` following the Home cursor, and the
    // card's pictures must not load on every Home move.
    readonly property var cardGame: extrasWanted ? game : null
    readonly property real cardRowH: vpx(287)

    function playTimeText(sec) {
        sec = Math.floor(sec || 0);
        if (sec <= 0) return "";
        var h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60);
        if (h > 0) return h + " h " + m + " min";
        return m > 0 ? m + " min" : "Under a minute";
    }
    function lastPlayedText(g) {            // as Global/GameInfo.qml writes it
        if (!g || !g.lastPlayed || isNaN(g.lastPlayed.getTime())) return "Never";
        var d = g.lastPlayed;
        return ("0" + (d.getMonth() + 1)).slice(-2) + "/" + ("0" + d.getDate()).slice(-2) + "/" + d.getFullYear();
    }
    // The rating as the details page writes it (Global/GameInfo.qml); "" when the game has none.
    readonly property string ratingText: {
        if (!cardGame || !(cardGame.rating > 0)) return "";
        var r = Math.round(cardGame.rating * 100) / 10;
        return String(iamsteam ? r * 5 : r);
    }
    // RetroAchievements progress, only from what is already held: the RA
    // library list, once it has been loaded this session. No request is made.
    readonly property var raProgress: {
        if (!cardGame || raGameId <= 0 || !cheevosData.libraryLoaded) return null;
        var lib = cheevosData.raLibrary;
        for (var i = 0; i < lib.count; i++) {
            var row = lib.get(i);
            if (row.GameID === raGameId) return row.MaxPossible > 0 ? { got: row.NumAwarded, of: row.MaxPossible } : null;
        }
        return null;
    }
    // Steam progress, from the Steam overview already read (the Steam button's own match).
    readonly property var steamProgress: {
        var r = steamData.gamesRev;
        if (!cardGame || steamAppId <= 0) return null;
        var g = steamData.gameOf(steamAppId);
        return g && g.total > 0 ? { got: g.unlocked, of: g.total } : null;
    }
    // Details view: the trailer (only when the game has a video this build can play) and up to four screenshots.
    readonly property string cardVideo: cardGame && !videoUnsupported && cardGame.assets.videoList.length > 0 ? String(cardGame.assets.videoList[0]) : ""
    readonly property var cardShots: {
        var out = [];
        if (cardGame) for (var i = 0; i < cardGame.assets.screenshotList.length && out.length < 4; i++) out.push(String(cardGame.assets.screenshotList[i]));
        return out;
    }
    readonly property string cardDescription: cardGame ? (cardGame.description || cardGame.summary || "") : ""
    readonly property var cardTags: {
        var out = [];
        if (!cardGame) return out;
        for (var i = 0; i < cardGame.genreList.length && out.length < 3; i++) if (cardGame.genreList[i]) out.push(cardGame.genreList[i]);
        if (cardGame.players === 1) out.push("Single player");
        else if (cardGame.players > 1) out.push("1-" + cardGame.players + " players");
        return out;
    }
    // A trailer or screenshot tile opens the page's full-screen viewer on that
    // item. The viewer shows the page's media list (Settings choose what is in
    // it); a picture that list leaves out is shown from the card's own list.
    property var viewerList: mediaList
    function openCardMedia(url) {
        var i = mediaList.indexOf(url);
        if (i >= 0) { viewerList = mediaList; showMedia(i); return; }
        var own = (cardVideo !== "" ? [cardVideo] : []).concat(cardShots);
        i = own.indexOf(url);
        if (i < 0) return;
        viewerList = own; showMedia(i);
    }
    // One-way latch: true once the details panel has been opened for the first
    // time (or immediately when "Default to full details" is enabled). Used to
    // defer instantiation of the boxart image and GameInfo until they are needed.
    property bool detailsEverShown: settings.DetailsDefault === "Yes"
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
                game.assets.boxFrontList.forEach(function(url) {
                    if (url && url !== art3d && !(known3d && Utils.is3dFor(game, url)) && !isLauncher(url)) mediaList.push(url);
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
        detailsView = false;
        cardRow.toStart();
        screenshot.opacity = 1;
        mediaScreen.opacity = 0;
        manualScreen.opacity = 0;
        toggleVideo(true);
    }

    // Show/hide the details overlay
    // Watches the theme-level one-shot flag. GameView is kept alive after its
    // first load, so Component.onCompleted would only ever fire once —
    // reacting to the flag flipping false->true works on every visit, and
    // survives detailsOpacity's binding being broken by showDetails().
    property bool wantFullDetails: forceFullDetails
    onWantFullDetailsChanged: {
        if (wantFullDetails) {
            detailsEverShown = true;
            detailsOpacity = 1;
            toggleVideo(false);
        }
    }

    function showDetails() {
        if (detailsOpacity === 1) {
            toggleVideo(true);
            detailsOpacity = 0;
        }
        else {
            detailsEverShown = true;
            detailsOpacity = 1;
            toggleVideo(false);
        }
    }

    // Show/hide the media view
    function showMedia(index) {
        playAccept();
        mediaScreen.mediaIndex = index;
        mediaScreen.focus = true;
        mediaScreen.opacity = 1;
    }

    function closeMedia() {
        playBack();
        mediaScreen.opacity = 0;
        // Back to the card's tile it was opened from (the viewer opens only from there).
        if (cardRow.visible) cardRow.focus = true; else content.focus = true;
        currentHelpbarModel = gameviewHelpModel;
    }

    onGameChanged: { reset(); scheduleExtras(); }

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
        // The preview only stops when leaving the top row, and the Manual
        // button is on the top row, so stop it here
        toggleVideo(false);
        manualScreen.open(manualPath, game.title);
        manualScreen.focus = true;
        manualScreen.opacity = 1;
    }

    function closeManual() {
        playBack();
        manualScreen.opacity = 0;
        content.focus = true;
        currentHelpbarModel = gameviewHelpModel;
        // Back on the top row with details closed: preview resumes as usual
        if (content.currentIndex === 0 && detailsOpacity === 0)
            toggleVideo(true);
    }

    anchors.fill: parent

    // Video
    // Show/hide the video
    function toggleVideo(toggle) {
      if (!toggle)
      {
        // Turn off video. Cancel the two start-up timers NOW, not when
        // stopvideo fires a second later: if the list left row 0 while the
        // video was still spinning up, videoDelay / fadescreenshot would
        // otherwise still fire and put screenshot.opacity back to 0 - which is
        // why the art went missing on the Media row when scrolling right as
        // the preview began.
        videoDelay.stop();
        fadescreenshot.stop();
        screenshot.opacity = 1;
        stopvideo.restart();
      } else {
        stopvideo.stop();
        // Turn on video
        if (canPlayVideo)
            videoDelay.restart();
      }
    }

    // Timer to show the video
    Timer {
    id: videoDelay

        interval: 2000
        onTriggered: {
            if (game && game.assets.videos.length && canPlayVideo) {
                videoPreviewLoader.sourceComponent = videoPreviewWrapper;
                fadescreenshot.begin();
            }
        }
    }

    // NOTE: Next fade out the bg so there is a smooth transition into the video
    Timer {
    id: fadescreenshot

        interval: 1000
        // Fades the picture only once the video is really showing frames. It
        // used to fade after a fixed second whether or not the video had
        // started, so a video that never plays (no codecs on Windows) left a
        // black screen. Re-checks every half second for ~5s, then gives up
        // and keeps the picture.
        property int tries: 0
        onTriggered: {
            var w = videoPreviewLoader.item;
            if (!w || w.failed) { tries = 0; return; }
            if (w.framesFlowing) {
                tries = 0;
                // The blur layer's opacity is bound to screenshot.opacity, so
                // this one write fades both.
                screenshot.opacity = 0;
                return;
            }
            if (tries < 10) { tries += 1; interval = 500; restart(); }
            else tries = 0;
        }
        // Every new start begins with the full first second and no retries.
        function begin() { tries = 0; interval = 1000; restart(); }
    }

    Timer {
    id: stopvideo

        interval: 1000
        onTriggered: {
            videoPreviewLoader.sourceComponent = undefined;
            videoDelay.stop();
            fadescreenshot.stop();
        }
    }

    // NOTE: Video Preview
    // High Quality Mode kill switch for the sharpen below. Lives here, not in
    // the Component: a Component can't declare properties (that's what failed
    // to load). See the DEVICE CHECK note by the Loader.
    property bool gameViewSharpen: true

    Component {
    id: videoPreviewWrapper

      Item {
        anchors.fill: parent
        // Read by fadescreenshot: frames actually on screen / playback failed.
        readonly property bool framesFlowing: videocomponent.playbackState === MediaPlayer.PlayingState
                                              && videocomponent.position > 0
        readonly property bool failed: videocomponent.error !== MediaPlayer.NoError

        Video {
        id: videocomponent
            // Stop before the player is destroyed (screen change, row rebuild, or
            // Pegasus unloading the theme to launch a game): destroying a playing
            // video is what the Windows media backend crashes on.
            Component.onDestruction: stop()
            onErrorChanged: reportVideoError(videocomponent)   // logged; see videoUnsupported in theme.qml

            property bool videoExists: game ? game.assets.videos.length : false
            // Cleared off-screen, same reason as the other players.
            source: (videoExists && playbackOwner === "gameviewscreen")
                    ? game.assets.videos[0] : ""
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop
            // Also muted at once under the manual: toggleVideo(false) only
            // unloads the player after its 1 s fade
            muted: settings.AllowVideoPreviewAudio === "No"
                   || playbackOwner !== "gameviewscreen"
                   || manualScreen.visible
            loops: MediaPlayer.Infinite
            autoPlay: true
            //onPlaying: videocomponent.seek(5000)
        }

        // High Quality Mode: sharpen over the Game View video. Same fail-safe
        // Loader as Discover — with HQ off none of this exists.
        //
        // DEVICE CHECK NEEDED: this video is PreserveAspectCrop, and capturing
        // a cropped VideoOutput through an FBO has been seen to lose the crop
        // on this stack (pillarbox bars appear — see the note in
        // ItemHighlight). If bars show with HQ on, set gameViewSharpen to
        // false at the top of this file; the proper fix is then to crop via
        // the effect's geometry rather than the VideoOutput.
        Loader {
            anchors.fill: videocomponent
            active: hqMode && gameViewSharpen
            sourceComponent: VideoSharpen {
                source: videocomponent
                amount: 0.5
            }
        }
      }

    }

    // Video
    Loader {
    id: videoPreviewLoader

        asynchronous: true
        anchors { fill: parent }
    }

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
        property var actualBackground: (settings.GameBackground === "Screenshot") ? randoScreenshot
                                     : (settings.GameBackground === "Banner" && game && game.assets.banner) ? game.assets.banner
                                     : Utils.fanArt(game) || randoFanart;
        source: actualBackground || ""
        sourceSize: Qt.size(root.width, root.height)
        fillMode: Image.PreserveAspectCrop
        smooth: false
        Behavior on opacity { NumberAnimation { duration: 500 } }
        visible: !blurBG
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

    // HQ: the art fades away in place (Showcase crossfade pace) under this
    // cover, in the same color the sliding overlay ends on, so HQ and base
    // arrive at the identical resting page. Base never draws it.
    Rectangle {
        anchors.fill: parent
        color: theme.gradientend
        opacity: (hqMode && artAway) ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: hqFanartFadeMs; easing.type: Easing.InOutQuad } }
    }

    // Scanlines
    Image {
    id: scanlines

        anchors.fill: parent
        source: settings.ShowScanlines === "Yes" ? "../assets/images/scanlines_v3.png" : ""
        asynchronous: true
        opacity: 0.2
        visible: !iamsteam && (settings.ShowScanlines == "Yes")
    }

    // Clear logo
    // Top state used by the logo/title/shadow. Keys off the list's actual top
    // position (atYBeginning), not just currentIndex — so a mouse wheel or
    // finger flick (which scrolls contentY without changing currentIndex) also
    // hides the logo, matching controller behavior.
    // Also off while the manual reader is open: the logo sits above it in z
    // (the media viewer never needed this, it opens from the media row).
    property bool logoAtTop: content.atYBeginning && content.currentIndex === 0 && detailsScreen.opacity === 0 && !manualScreen.visible
    Image {
    id: logo

        // The card's header (build 277): the clear logo at header size, left
        // aligned over the middle row. It used to fill the left of the page.
        anchors {
            top: header.bottom; topMargin: vpx(8)
            left: parent.left; leftMargin: vpx(70)
        }
        width: vpx(420)
        height: vpx(96)
        horizontalAlignment: Image.AlignLeft
        source: settings.GameLogo === "Show" && game ? Utils.logo(game) : ""
        sourceSize { width: hrpx(512); height: hrpx(512) }
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        opacity: logoAtTop ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        z: logoAtTop ? 10 : -10
        visible: settings.GameLogo === "Show"
    }

    // Drop shadow behind the logo – shader compiled only when logo is shown.
    // shadowSource and shadowOpacity are surfaced as Loader properties so the
    // inner Component can reference them via parent without relying on ID scope.
    Loader {
        id: shadowLoader
        anchors.fill: logo
        active: settings.GameLogo === "Show"
        readonly property Item shadowSource: logo
        readonly property real shadowOpacity: logoAtTop ? 0.4 : 0
        sourceComponent: Component {
            DropShadow {
                cached: true   // static: blur once, not every frame
                anchors.fill: parent
                horizontalOffset: 0
                verticalOffset: 0
                radius: 8.0
                samples: 9
                color: "#000000"
                source: shadowLoader.shadowSource
                opacity: shadowLoader.shadowOpacity
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
        }
    }

    // Platform title
    Text {
    id: gametitle
        
        text: game.title
        
        anchors {
            top:    logo.top;
            left:   logo.left;//    leftMargin: globalMargin
            right:  parent.right; rightMargin: vpx(240)
            bottom: logo.bottom
        }
        
        color: theme.text
        font.family: titleFont.name
        font.pixelSize: fpx(44)
        maximumLineCount: 2
        font.bold: true
        horizontalAlignment: Text.AlignHLeft
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        wrapMode: Text.WordWrap
        lineHeight: 0.8
        // (A url never === "": games with no logo used to get no title at all.)
        visible: String(logo.source) === "" || logo.status === Image.Error || settings.GameLogo === "Text only"
        opacity: logoAtTop ? 1 : 0
        z: logoAtTop ? 10 : -10
    }

    // The header's rating block: the rating the details page shows, when the game has one.
    Rectangle {
        visible: ratingText !== "" && logoAtTop
        z: 10
        anchors { right: parent.right; rightMargin: vpx(70); verticalCenter: logo.verticalCenter }
        width: ratingCol.width + vpx(28); height: vpx(64); radius: vpx(6)
        color: whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85)
        Column {
        id: ratingCol
            anchors.centerIn: parent
            spacing: vpx(1)
            Text { text: ratingText; anchors.horizontalCenter: parent.horizontalCenter; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(26); font.bold: true }
            Text { text: "RATING"; anchors.horizontalCenter: parent.horizontalCenter; color: "white"; opacity: 0.75; font.family: subtitleFont.name; font.pixelSize: fpx(11); font.bold: true }
        }
    }

    // Gradient – plain Rectangle avoids the shader-compilation stall on first
    // load that the QtGraphicalEffects LinearGradient causes. Qt's built-in
    // Rectangle gradient is rendered without a custom GLSL effect.
    Rectangle {
    id: bggradient

        width: parent.width
        height: parent.height/2
        gradient: Gradient {
            GradientStop { position: 0.0; color: theme.gradientstart }
            GradientStop { position: 0.7; color: theme.gradientend }
        }
        y: (artAway && !hqMode) ? -height : height
        Behavior on y { NumberAnimation { duration: 200 } }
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
    readonly property bool artAway:      content.currentIndex > 1
    readonly property int  chromeFadeMs: hqMode ? hqFanartFadeMs : 350
    readonly property int  chromeEasing: hqMode ? Easing.InOutQuad : Easing.Linear
    // Gate for the band / depth / bottom fade while the fullscreen media
    // viewer is up (they sit above it in z). Drops in step with the viewer's
    // own 100 ms fade-in; comes back over the chrome fade so it eases in under
    // the logo and nav instead of popping. The duration is read when the
    // Behavior starts, i.e. after mediaScreen.visible has already flipped.
    property real viewerGate: mediaScreen.visible ? 0 : 1
    Behavior on viewerGate { NumberAnimation { duration: mediaScreen.visible ? 100 : chromeFadeMs; easing.type: chromeEasing } }

    Rectangle {
    id: overlay

        color: theme.gradientend
        anchors {
            left: parent.left; right: parent.right
            top: bggradient.bottom; bottom: parent.bottom
        }
    }

    // Background dimming - same "Grid background dimming" level as the
    // Platform page. Declared HERE, above the art, the HQ cover, the gradient
    // and the overlay (all of which are the page's backdrop in one state or
    // another) and below the details panel, header and content. Rides on the
    // backdrop's opacity so it lifts with it when the video plays, and hands
    // off to the details panel's own dim layer while that is showing.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: gridDimOpacity * screenshot.opacity * (1 - detailsScreen.opacity)
        visible: opacity > 0
    }

    

    // Details screen
    Item {
    id: detailsScreen
        
        anchors.fill: parent
        visible: opacity !== 0
        opacity: (content.currentIndex !== 0) ? 0 : detailsOpacity
        Behavior on opacity { NumberAnimation { duration: 200 } }

        // Inner content is deferred until the panel is first opened (or at
        // startup when "Default to full details" is enabled) to avoid loading
        // the box art image and GameInfo metadata on every navigation.
        // headerH surfaces header.height as an explicit Loader property so the
        // inner Component can access it via parent.headerH without relying on
        // cross-Component ID lookups.
        Loader {
            id: detailsContentLoader
            anchors.fill: parent
            asynchronous: true
            active: detailsEverShown
            readonly property real headerH: header.height
            sourceComponent: Component {
                Item {
                    anchors.fill: parent

                    Rectangle {
                        anchors.fill: parent
                        color: theme.main
                        opacity: 0.7
                    }
                    // Background dimming sits ABOVE the wash and below the
                    // text: the wash is 70% page color, so the page-level dim
                    // under it is all but invisible while details are up.
                    Rectangle {
                        anchors.fill: parent
                        color: "#000000"
                        opacity: gridDimOpacity
                        visible: opacity > 0
                    }

                    Item {
                    id: details

                        anchors {
                            top: parent.top; topMargin: vpx(100)
                            left: parent.left; leftMargin: vpx(70)
                            right: parent.right; rightMargin: vpx(70)
                        }
                        height: vpx(450) - detailsContentLoader.headerH

                        Image {
                        id: boxart

                            source: Utils.boxArt(game, settings.BoxArtStyle)
                            width: vpx(350)
                            height: parent.height
                            sourceSize { width: hrpx(512); height: hrpx(512) }
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            smooth: true
                        }

                        GameInfo {
                        id: info

                            anchors {
                                left: boxart.right; leftMargin: vpx(30)
                                top: parent.top; bottom: parent.bottom; right: parent.right
                            }
                        }
                    }
                }
            }
        }
    }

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

        // Platform logo
        Image {
        id: platformlogo

            anchors {
                top: parent.top; topMargin: vpx(20)
                bottom: parent.bottom; bottomMargin: vpx(20)
                left: parent.left; leftMargin: globalMargin
            }
            fillMode: Image.PreserveAspectFit
            source: systemLogoSource(game.collections.get(0))
            sourceSize { width: hrpx(256); height: hrpx(256) }
            smooth: true
            asynchronous: true

            // Mouse/touch functionality
            MouseArea {
                anchors.fill: parent
                hoverEnabled: settings.MouseHover == "Yes"
                onClicked: previousScreen();
            }
        }

        // Platform title
        Text {
        id: softwareplatformtitle
            
            text: game.collections.get(0).name
            
            anchors {
                top:    parent.top;
                left:   parent.left;    leftMargin: globalMargin
                right:  parent.right
                bottom: parent.bottom
            }
            
            color: theme.text
            font.family: titleFont.name
            font.pixelSize: fpx(30)
            font.bold: true
            horizontalAlignment: Text.AlignHLeft
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            visible: platformlogo.status == Image.Error

            // Mouse/touch functionality
            MouseArea {
                anchors.fill: parent
                hoverEnabled: settings.MouseHover == "Yes"
                onClicked: previousScreen();
            }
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
        // DETAILS. There is no Back button: B backs out.
        Button { 
        id: button1 

            text: {
                if (!game || game.genreList.length === 0) return "PLAY";
                var g = game.genreList[0];
                var sepM = g.match(/^(.*?)\s*[\/,]\s*(.+)$/);
                var lower = (sepM ? sepM[1] : g).trim().toLowerCase();
                return (lower === "application" || lower === "emulator") ? "OPEN" : "PLAY";
            }
            iconVisible: {
                if (!game || game.genreList.length === 0) return true;
                var g2 = game.genreList[0];
                var m2 = g2.match(/^(.*?)\s*[\/,]\s*(.+)$/);
                var low2 = (m2 ? m2[1] : g2).trim().toLowerCase();
                return !(low2 === "application" || low2 === "emulator");
            }
            minWidth: vpx(230)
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
        id: button3 

            property string buttonText: game && game.favorite ? "Unfavorite" : "Add favorite"
            label: buttonText
            icon: favIcon
            iconPadding: vpx(22)
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated: 
                if (selected) {
                    playToggle();
                    game.favorite = !game.favorite;
                } else {
                    playNav();
                    menu.currentIndex = ObjectModel.index;
                }
        }
        
        Button {
        id: button5

            // Only when this game has achievements (see raGameId); hidden
            // the same way as the Manual button.
            visible: raGameId > 0
            width: visible ? height : -menu.spacing
            icon: "../assets/images/trophy.svg"
            label: "RetroAchievements"
            iconPadding: vpx(22)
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

            // Only when a Steam game of yours with achievements has this
            // title; hidden like the RA button.
            visible: steamAppId > 0
            width: visible ? height : -menu.spacing
            icon: "../assets/images/fluent/steam.svg"
            label: "Steam trophies"
            iconPadding: vpx(24)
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
            iconPadding: vpx(22)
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
        id: button2 

            // Wide, last in the bar. In the normal view it swaps the card's
            // middle row to the details view, in place. There it reads
            // moreDetailsLabel and opens (and closes) the details page this
            // button always opened.
            text: detailsView ? moreDetailsLabel : "GAME DETAILS"
            iconVisible: false
            minWidth: vpx(230)
            height: parent.height
            selected: ListView.isCurrentItem && menu.activeFocus
            onHighlighted: { menu.currentIndex = ObjectModel.index; content.currentIndex = 0; content.focus = true; }
            onActivated: 
                if (selected) {
                    playToggle();
                    if (!detailsView) { detailsView = true; cardRow.toStart(); }
                    else showDetails();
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
            height: vpx(50)
            model: menuModel
            orientation: ListView.Horizontal
            spacing: vpx(10)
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

    // Depth under the header band (Platform page has the same): a few
    // pixels of soft darkening so the band sits ON the content. Only with
    // the band up, and only when dimming is on, as on the Platform page.
    Rectangle {
        anchors { top: header.bottom; left: parent.left; right: parent.right }
        height: vpx(14)
        z: 9
        opacity: ((scrolledPast && gridDimOpacity > 0) ? 1 : 0) * viewerGate
        Behavior on opacity { NumberAnimation { duration: chromeFadeMs; easing.type: chromeEasing } }
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.35) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.0) }
        }
    }

    // The last row dissolves under the help bar, as on the Platform page.
    // Only once scrolled: at the top the Media row is meant to peek in.
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: helpMargin + vpx(120)
        z: 6
        opacity: (scrolledPast ? 1 : 0) * viewerGate * gridFadeOpacity   // z:6 would otherwise paint over the viewer; scaled by Background dimming
        Behavior on opacity { NumberAnimation { duration: chromeFadeMs; easing.type: chromeEasing } }
        gradient: Gradient {
            GradientStop { position: 0.0;  color: mainA(0.0)  }
            GradientStop { position: 0.25; color: mainA(0.12) }
            GradientStop { position: 0.5;  color: mainA(0.45) }
            GradientStop { position: 0.75; color: mainA(0.85) }
            GradientStop { position: 1.0;  color: theme.main }
        }
    }


    ListView {
    id: content

        anchors {
            left: parent.left; leftMargin: vpx(70)
            right: parent.right
            top: parent.top; topMargin: header.height
            bottom: parent.bottom; bottomMargin: vpx(150)
        }
        model: extrasModel
        focus: true
        spacing: vpx(30)
        header: Item { height: vpx(450) }
        
        snapMode: ListView.SnapToItem
        highlightMoveDuration: 100
        displayMarginEnd: 150
        // ObjectModel always instantiates all items regardless of cacheBuffer,
        // so no cacheBuffer is needed here.
        onCurrentIndexChanged: { 
            if (content.currentIndex === 0) {
                toggleVideo(true); 
            } else {
                toggleVideo(false);
            }
        }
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
            CardFocus { active: cardBox.selected; targetRadius: 0 }
            Rectangle { anchors.fill: parent; color: "#0b0b0b"; visible: cardBox.selected }     // (opaque under the art while framed)
            Image {
            id: cardBoxImg
                anchors.fill: parent
                source: cardGame ? Utils.boxArt(cardGame, settings.BoxArtStyle) : ""
                sourceSize { width: hrpx(512); height: hrpx(512) }
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
            }
            MouseArea {
            id: cardBoxMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardBox.ObjectModel.index, cardBoxMouse)
                onClicked: cardRow.tapTo(cardBox.ObjectModel.index)
            }
        }

        // Normal view: Your game stats. Only what the theme already holds;
        // a line with no data is left out.
        Rectangle {
        id: cardStats
            readonly property bool shown: !detailsView
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            visible: shown
            height: cardRowH
            width: shown ? vpx(320) : -cardRow.spacing
            radius: vpx(6)
            color: selected ? (whiteBackground ? "#3a3a3a" : "#2b2b2b") : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
            CardFocus { active: cardStats.selected; targetRadius: cardStats.radius }
            Column {
                anchors { fill: parent; margins: vpx(16) }
                spacing: vpx(12)
                Text { text: "Your game stats"; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(14); font.bold: true }
                Column {
                    visible: playTimeText(cardGame ? cardGame.playTime : 0) !== ""
                    spacing: vpx(1)
                    Text { text: "Time played"; color: "white"; opacity: 0.7; font.family: subtitleFont.name; font.pixelSize: fpx(12) }
                    Text { text: playTimeText(cardGame ? cardGame.playTime : 0); color: "white"; font.family: titleFont.name; font.pixelSize: fpx(24); font.bold: true }
                }
                Column {
                    spacing: vpx(1)
                    Text { text: "Last played"; color: "white"; opacity: 0.7; font.family: subtitleFont.name; font.pixelSize: fpx(12) }
                    Text { text: lastPlayedText(cardGame); color: "white"; font.family: titleFont.name; font.pixelSize: fpx(16); font.bold: true }
                }
                Repeater {
                    model: [ { name: "RetroAchievements", p: raProgress }, { name: "Steam", p: steamProgress } ]
                    Column {
                        visible: !!modelData.p
                        width: parent.width
                        spacing: vpx(5)
                        Item {
                            width: parent.width; height: progName.height
                            Text { id: progName; text: modelData.name; color: "white"; opacity: 0.7; font.family: subtitleFont.name; font.pixelSize: fpx(12) }
                            Text { anchors.right: parent.right; text: modelData.p ? modelData.p.got + " / " + modelData.p.of : ""; color: "white"; font.family: subtitleFont.name; font.pixelSize: fpx(12); font.bold: true }
                        }
                        Rectangle {
                            width: parent.width; height: vpx(5); radius: height / 2; color: Qt.rgba(1, 1, 1, 0.18)
                            Rectangle { height: parent.height; radius: parent.radius; color: theme.accent
                                        width: modelData.p ? parent.width * Math.min(1, modelData.p.got / modelData.p.of) : 0 }
                        }
                    }
                }
            }
            MouseArea {
            id: cardStatsMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardStats.ObjectModel.index, cardStatsMouse)
                onClicked: cardRow.tapTo(cardStats.ObjectModel.index)
            }
        }

        // Details view: the trailer, only when the game has a video. A opens
        // it in the page's full-screen viewer, where videos play today.
        Rectangle {
        id: cardTrailer
            readonly property bool shown: detailsView && cardVideo !== ""
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            visible: shown
            height: cardRowH
            width: shown ? Math.round(cardRowH * 16 / 9) : -cardRow.spacing
            color: "#0b0b0b"
            CardFocus { active: cardTrailer.selected; targetRadius: 0 }
            Image {
                anchors.fill: parent
                source: cardTrailer.shown && cardGame ? (cardShots.length > 0 ? cardShots[0] : (cardGame.assets.background || "")) : ""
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
                onClicked: cardRow.tapTo(cardTrailer.ObjectModel.index)
            }
        }

        // Details view: the description, cut off where the panel ends, with
        // the game's genre and players as tags under it. A game with no
        // description has no panel.
        Rectangle {
        id: cardDesc
            readonly property bool shown: detailsView && cardDescription !== ""
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            visible: shown
            height: cardRowH
            width: shown ? vpx(380) : -cardRow.spacing
            radius: vpx(6)
            color: selected ? (whiteBackground ? "#3a3a3a" : "#2b2b2b") : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
            CardFocus { active: cardDesc.selected; targetRadius: cardDesc.radius }
            Text {
            id: cardDescHead
                anchors { top: parent.top; left: parent.left; margins: vpx(16) }
                text: "Description"; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(14); font.bold: true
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
                visible: cardTags.length > 0
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: vpx(16) }
                height: vpx(26); spacing: vpx(8); clip: true
                Repeater {
                    model: cardTags
                    Rectangle {
                        height: vpx(26); width: tagText.width + vpx(18); radius: vpx(4)
                        color: Qt.rgba(1, 1, 1, 0.16)
                        Text { id: tagText; anchors.centerIn: parent; text: modelData; color: "white"; font.family: subtitleFont.name; font.pixelSize: fpx(12); font.bold: true }
                    }
                }
            }
            MouseArea {
            id: cardDescMouse
                anchors.fill: parent; hoverEnabled: settings.MouseHover == "Yes"
                onEntered: cardRow.hoverTo(cardDesc.ObjectModel.index, cardDescMouse)
                onClicked: cardRow.tapTo(cardDesc.ObjectModel.index)
            }
        }

        // Details view: up to four screenshots. One fills the row's height,
        // two stack, three or four make the 2 x 2 grid. A opens a screenshot
        // in the full-screen viewer.
        Item {
        id: cardGrid
            readonly property bool shown: detailsView && cardShots.length > 0
            readonly property bool selected: cardRow.activeFocus && ListView.isCurrentItem
            readonly property int cols: cardShots.length >= 3 ? 2 : 1
            readonly property int rows: Math.ceil(cardShots.length / cols)
            readonly property real gapPx: vpx(10)
            readonly property real tileH: rows > 1 ? (cardRowH - gapPx) / 2 : cardRowH
            readonly property real tileW: Math.round(tileH * 16 / 9)
            property int cell: 0
            visible: shown
            height: cardRowH
            width: shown ? cols * tileW + (cols - 1) * gapPx : -cardRow.spacing
            function activate() { if (cell < cardShots.length) openCardMedia(cardShots[cell]); }
            // Inside the grid the d-pad moves between its tiles first. True when it moved.
            function step(dx, dy) {
                var c = cell % cols + dx, r = Math.floor(cell / cols) + dy;
                if (c < 0 || c >= cols || r < 0 || r >= rows) return false;
                var n = r * cols + c;
                if (n >= cardShots.length) return false;
                cell = n; return true;
            }
            Repeater {
                model: cardGrid.shown ? cardShots : []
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
                        onClicked: cardRow.tapTo(cardGrid.ObjectModel.index, index)
                    }
                }
            }
        }
    }

    // (Declared after the bar's list on purpose: that list's empty header
    // lies over this row and would take its taps.)
    ListView {
    id: cardRow

        // Hidden while the details page, the manual or the viewer covers the card.
        visible: detailsOpacity === 0 && !manualScreen.visible
        anchors { left: parent.left; right: parent.right; top: logo.bottom; topMargin: vpx(14) }
        height: cardRowH
        leftMargin: vpx(70); rightMargin: vpx(70)
        orientation: ListView.Horizontal
        spacing: vpx(14)
        model: cardModel
        interactive: false
        highlightMoveDuration: 150
        preferredHighlightBegin: vpx(70); preferredHighlightEnd: width - vpx(70)
        highlightRangeMode: ListView.ApplyRange

        function isOn(i) { var it = cardModel.get(i); return !!it && it.shown; }
        function toStart() { currentIndex = 0; cardGrid.cell = 0; positionViewAtBeginning(); }
        // Focus arrives from the bar: on the item the cursor was last on, or the first one showing.
        function enter() {
            if (!isOn(currentIndex)) { for (var i = 0; i < count; i++) if (isOn(i)) { currentIndex = i; break; } }
            focus = true;
        }
        function move(d) {
            for (var i = currentIndex + d; i >= 0 && i < count; i += d)
                if (isOn(i)) { currentIndex = i; if (currentItem === cardGrid) cardGrid.cell = d > 0 ? 0 : Math.min(cardShots.length - 1, cardGrid.cols - 1); return true; }
            return false;
        }
        // Pointer: moving onto an item highlights it (one click, as on the
        // bar); a tap or click on the highlighted item is A on it.
        function hoverTo(i, area, cell) {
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
            // A: the trailer and the screenshots open in the viewer. The box
            // art, the stats and the description have nothing to open yet.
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
        if (button === "details") { if (game) { playAccept(); game.favorite = !game.favorite; } return true; }
        if (button === "filters") { settingsScreen(); return true; }
        return false;
    }

    function mouseBack() {
        if (mediaScreen.visible)  { closeMedia(); return; }
        if (manualScreen.visible) { closeManual(); return; }
        if (!content.activeFocus) { content.focus = true; return; }
        previousScreen();
    }

    Keys.onPressed: {
        // Back
        if (api.keys.isCancel(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (mediaScreen.visible)
                closeMedia();
            else if (manualScreen.visible)
                closeManual();
            else
                previousScreen();
        }
        // Toggle Favorite
        if (api.keys.isDetails(event) && !event.isAutoRepeat) {
            event.accepted = true;
            playAccept();
            game.favorite = !game.favorite;
        }
        // Settings
        if (api.keys.isFilters(event) && !event.isAutoRepeat) {
            event.accepted = true;
            settingsScreen();
        }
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
            name: "Toggle Favorite"
            button: "details"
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
            // Every visit starts in the normal view, the details page shut
            // (unless it was asked for: "Default to full details", or the
            // one-shot flag from a details shortcut).
            detailsView = false;
            cardRow.toStart();
            detailsOpacity = (wantFullDetails || settings.DetailsDefault === "Yes") ? 1 : 0;
        } else {
            screenshot.opacity = 1;
            toggleVideo(false);
        }
    }

    // Status cluster (clock / battery / wifi) — same component and
    // ShowClock/ShowBattery/ShowWifi settings as the home page.
    // Hidden while the fullscreen media viewer is open.
    StatusCluster { page: "Game details";
        anchors.fill: parent
        z: 50
        visible: mediaScreen.opacity < 0.5 && manualScreen.opacity < 0.5
        dark: whiteBackground
    }

}
