// XBSX-Experience – RAGameWatch.qml
// A game's Watch tab, after the console's: the game's own media.
//
//   Yours first: the video snap, screenshots, title screen and fanart of
//   your copy of the game in Pegasus (its assets). A RetroAchievements game
//   you don't have falls back to RA's in-game, title and box pictures, an
//   Xbox game to the Store's screenshots (the catalog, already read). With
//   nothing to show the tab isn't there at all (AchievementsView asks
//   `media`). Signed in to Twitch (Settings › Account › Twitch), the game's
//   live streams follow, the channels you follow first.
//
//   A drop-down filters them (Everything / Videos / Screenshots), as the
//   console's; a filter with nothing in it shows the console's outlined box.
//   The focused video plays in place (sound as Settings' "Game details
//   video preview audio" says; no video at all with Video previews off, or
//   while the device is running hot: theme previewsMaster). A opens the
//   focused one full screen; Left / Right or LB / RB move through them
//   there, B closes.
//
// Nothing here asks the network for anything but RA's three pictures.

import QtQuick 2.15
import QtMultimedia 5.15
import "../Global"

FocusScope {
id: page

    signal exitUp()
    property var progress: null                 // the game's RAProgressTab (its localGame)
    property real topY: 0

    readonly property var det: cheevosData.currentGameDetails
    readonly property var localGame: progress ? progress.localGame : null
    readonly property bool isRa: det.Source !== "steam" && det.Source !== "xbox"

    // ── What there is ────────────────────────────────────────────────────
    function listOf(a, many, one) {
        var out = [], l = a[many];
        if (l && l.length !== undefined) for (var i = 0; i < l.length; i++) if (l[i]) out.push(String(l[i]));
        if (out.length === 0 && a[one]) out.push(String(a[one]));
        return out;
    }
    readonly property var media: {
        var out = [], lg = localGame, seen = {};
        function add(kind, src, label, pic, login) { if (src && !seen[src]) { seen[src] = true; out.push({ kind: kind, src: src, label: label, pic: pic || "", login: login || "" }); } }
        if (lg) {
            var a = lg.assets;
            listOf(a, "videoList", "video").forEach(function(v) { add("video", v, "Video"); });
            listOf(a, "screenshotList", "screenshot").forEach(function(s) { add("image", s, "Screenshot"); });
            listOf(a, "titlescreenList", "titlescreen").forEach(function(s) { add("image", s, "Title screen"); });
            listOf(a, "backgroundList", "background").forEach(function(s) { add("image", s, "Fanart"); });
        }
        // RetroAchievements' own pictures, when yours gave no picture.
        var pics = 0;
        for (var i = 0; i < out.length; i++) if (out[i].kind === "image") pics++;
        if (isRa && pics === 0 && det.Loaded) {
            var base = "https://media.retroachievements.org";
            if (det.ImageIngame && det.ImageIngame !== det.ImageTitle) add("image", base + det.ImageIngame, "In game (RetroAchievements)");
            if (det.ImageTitle)  add("image", base + det.ImageTitle, "Title screen (RetroAchievements)");
            if (det.ImageBoxArt) add("image", base + det.ImageBoxArt, "Box art (RetroAchievements)");
        }
        // An Xbox game with no picture of yours: the Store's screenshots.
        if (det.Source === "xbox" && pics === 0) {
            var ab = xboxData.gameAbout, sh = ab && ab.shots ? ab.shots : [];
            for (var j = 0; j < sh.length; j++) add("image", sh[j], "Screenshot (Xbox Store)");
        }
        // Twitch: who's streaming this game now (TwitchData; signed in only),
        // the channels you follow first. A opens the stream in the Twitch
        // app, or the browser when no app takes it (theme.qml openTwitchStream).
        if (twitchData.signedIn) {
            var st = twitchData.streamsFor(det.Title), fol = {}, fl = twitchData.followed, a2 = [], b2 = [];
            for (var f = 0; f < fl.length; f++) fol[fl[f].login] = true;
            for (var q = 0; q < st.length; q++) (fol[st[q].login] ? a2 : b2).push(st[q]);
            a2.concat(b2).forEach(function(x) { add("stream", x.url, x.name + "  \u00B7  " + cheevosData.raFmt(x.viewers) + " watching", x.thumb, x.login); });
        }
        return out;
    }
    // (asked when a game opens, so the tab can be there for streams alone)
    readonly property string streamTitle: raGameOpen && twitchData.signedIn ? String(det.Title || "") : ""
    onStreamTitleChanged: if (streamTitle !== "") twitchData.loadGameStreams(streamTitle)
    readonly property var filterNames: twitchData.signedIn ? ["Everything", "Videos", "Screenshots", "Streams"] : ["Everything", "Videos", "Screenshots"]
    property int filterIndex: 0
    readonly property var shown: {
        var m = media;
        if (filterIndex === 0) return m;
        var want = filterIndex === 1 ? "video" : filterIndex === 3 ? "stream" : "image";
        return m.filter(function(x) { return x.kind === want; });
    }
    onShownChanged: if (index >= shown.length) index = Math.max(0, shown.length - 1)

    // ── Focus ────────────────────────────────────────────────────────────
    property int zone: 1              // 0 the drop-down, 1 the tiles
    property int index: 0
    readonly property int cols: 3
    property bool menuOpen: false
    property int menuIndex: 0
    property bool viewing: false      // full screen
    readonly property bool popupOpen: menuOpen || viewing

    // ── Likes (build 478) ────────────────────────────────────────────────
    // AchievementsView's helpers and its "Feed likes" key (one list with the
    // Feed's, the newest 500), kept on this device; nothing is sent. Key:
    // "watch" + the item's src (a stream: its login, so a new stream URL
    // keeps the like). No source here has a count: the heart alone.
    property var likeStore: null
    function watchKey(it) { return it ? "watch" + (it.kind === "stream" && it.login ? it.login : it.src) : ""; }
    readonly property bool onTile: zone === 1 && !popupOpen && index < shown.length
    function toggleLike(i) {
        if (!likeStore || i < 0 || i >= shown.length) return;
        playAccept();
        likeStore.toggleLike(watchKey(shown[i]));
    }
    onVisibleChanged: if (!visible) { viewing = false; menuOpen = false; }
    onActiveFocusChanged: if (activeFocus && shown.length === 0) zone = 0

    // The video may play: Settings › Video previews on, the device not hot,
    // this screen in front and no earlier failure of the player.
    readonly property bool videoOk: previewsMaster && !videoUnsupported && playbackOwner === "achievementsscreen" && page.visible
    // (Its sound follows the media viewer's: Settings › Previews › Media viewer.
    // It followed the Game details background preview's, removed in build 278.)
    readonly property bool soundOk: settings.MediaViewerAudio !== "No"

    readonly property color cardColor: whiteBackground ? "#ffffff" : "#303030"

    // ── The drop-down ────────────────────────────────────────────────────
    Rectangle {
    id: filterBox
        readonly property bool hot: page.zone === 0 && page.activeFocus && !page.popupOpen
        x: vpx(100); y: page.topY + vpx(24)
        width: vpx(300); height: vpx(42)
        radius: vpx(4); color: page.cardColor
        RAFocus { on: filterBox.hot }
        Text {
            anchors { left: parent.left; leftMargin: vpx(14); verticalCenter: parent.verticalCenter }
            text: page.filterNames[page.filterIndex]
            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
        }
        RAIcon {
            anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
            source: "../assets/images/fluent/chevron_down.svg"
        }
        TapHandler { onTapped: { page.zone = 0; page.forceActiveFocus(); page.openMenu(); } }
    }
    Text {
        anchors { left: filterBox.right; leftMargin: vpx(16); verticalCenter: filterBox.verticalCenter }
        text: page.shown.length + (page.shown.length === 1 ? " item" : " items") + (page.filterIndex === 3 ? "  ·  live on Twitch" : page.localGame ? "  ·  from your library" : "")
        color: theme.text; opacity: 0.6
        font.family: bodyFont.name; font.pixelSize: fpx(15)
    }
    function openMenu() { menuIndex = filterIndex; menuOpen = true; playAccept(); }
    function pickMenu(i) { menuOpen = false; playAccept(); filterIndex = i; index = 0; }

    // ── The tiles ────────────────────────────────────────────────────────
    GridView {
    id: grid
        anchors { left: parent.left; leftMargin: vpx(86); right: parent.right; rightMargin: vpx(86); top: filterBox.bottom; topMargin: vpx(8); bottom: parent.bottom }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad
        clip: true
        model: page.visible ? page.shown : []      // nothing is decoded until the tab is looked at
        cellWidth: Math.floor((width - leftMargin - rightMargin) / page.cols)
        cellHeight: Math.round((cellWidth - vpx(14)) * 9 / 16) + vpx(14)
        keyNavigationEnabled: false
        currentIndex: page.index
        highlightMoveDuration: 120
        preferredHighlightBegin: vpx(14)
        preferredHighlightEnd: height - vpx(14) - helpPad
        highlightRangeMode: GridView.ApplyRange
        delegate: Item {
        id: cell
            width: grid.cellWidth; height: grid.cellHeight
            readonly property bool hot: index === page.index && page.zone === 1 && page.activeFocus && !page.popupOpen
            readonly property bool isVideo: modelData.kind === "video"
            Rectangle {
            id: tile
                anchors { fill: parent; rightMargin: vpx(14); bottomMargin: vpx(14) }
                radius: vpx(4); color: "#101010"
                clip: true
                // A picture: itself. A video at rest: a picture of the game
                // (its first screenshot, else its box art), dimmed.
                Image {
                    anchors.fill: parent
                    source: cell.isVideo ? (page.poster || "") : (modelData.pic || modelData.src)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true; smooth: true
                    sourceSize: Qt.size(decodePxFor(tile.width), decodePxFor(tile.height))
                    opacity: cell.isVideo ? 0.55 : 1
                }
                // The focused video plays here (made only then).
                Loader {
                    anchors.fill: parent
                    active: cell.isVideo && cell.hot && page.videoOk
                    sourceComponent: Component {
                        Video {
                            Component.onDestruction: stop()
                            onErrorChanged: reportVideoError(this)
                            source: modelData.src
                            fillMode: VideoOutput.PreserveAspectCrop
                            muted: !page.soundOk
                            loops: MediaPlayer.Infinite
                            autoPlay: true
                        }
                    }
                }
                // A stream: LIVE, top left.
                Rectangle {
                    visible: modelData.kind === "stream"
                    x: vpx(10); y: vpx(10)
                    width: liveText.implicitWidth + vpx(14); height: vpx(22); radius: vpx(3)
                    color: "#d22"
                    Text { id: liveText; anchors.centerIn: parent; text: "LIVE"; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(12) }
                }
                RAIcon {
                    visible: cell.isVideo && !(cell.hot && page.videoOk)
                    anchors.centerIn: parent
                    size: vpx(54); layer.enabled: false
                    source: "../assets/images/fluent/play_circle.svg"
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: vpx(44)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.0) }
                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.7) }
                    }
                    Text {
                    id: lbl
                        // (cut short before the heart, build 478)
                        anchors { left: parent.left; leftMargin: vpx(12); right: heart.left; rightMargin: vpx(10); bottom: parent.bottom; bottomMargin: vpx(8) }
                        elide: Text.ElideRight
                        text: modelData.label
                        color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(14)
                    }
                    // The heart, bottom right: filled once liked (build 478).
                    RAIcon {
                    id: heart
                        anchors { right: parent.right; rightMargin: vpx(12); verticalCenter: lbl.verticalCenter }
                        size: vpx(18); layer.enabled: false              // white over the picture
                        source: "../assets/images/fluent/" + (cell.liked ? "heart_filled" : "heart") + ".svg"
                    }
                }
            }
            readonly property bool liked: page.likeStore !== null && page.likeStore.likesRev >= 0 && page.likeStore.isLiked(page.watchKey(modelData))
            // A tap on the heart likes without opening the full-screen view.
            MouseArea {
                x: tile.width - width; y: tile.height - height
                width: vpx(48); height: vpx(44)
                onClicked: { page.zone = 1; page.index = index; page.forceActiveFocus(); page.toggleLike(index); }
            }
            RAFocus { anchors.fill: tile; on: cell.hot }
            TapHandler { onTapped: { page.zone = 1; page.index = index; page.forceActiveFocus(); page.openViewer(); } }
        }
    }
    // What a video shows while it isn't playing.
    readonly property string poster: {
        for (var i = 0; i < media.length; i++) if (media[i].kind === "image") return media[i].src;
        return progress ? progress.boxArt : "";
    }

    // The console's outlined empty box (a filter with nothing in it).
    Rectangle {
        visible: page.shown.length === 0
        anchors { horizontalCenter: parent.horizontalCenter; top: filterBox.bottom; topMargin: vpx(40) }
        width: parent.width * 0.5; height: vpx(170)
        color: "transparent"; radius: vpx(4)
        border.width: vpx(1); border.color: Qt.rgba(1, 1, 1, 0.55)
        Column {
            anchors.centerIn: parent
            spacing: vpx(8)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: page.filterIndex === 3 ? "Nobody is streaming this game on Twitch right now." : page.filterIndex === 1 ? "There are no videos of this game yet." : page.filterIndex === 2 ? "There are no screenshots of this game yet." : "There's nothing to watch for this game yet."
                color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(22)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "They come from your copy's media in Pegasus (video, screenshots, title screen)."
                color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
        }
    }

    RASortMenu {
        visible: page.menuOpen
        x: filterBox.x; y: filterBox.y
        width: filterBox.width
        names: page.filterNames
        index: page.menuIndex
        hasFocus: page.activeFocus
        onPicked: page.pickMenu(i)
    }

    // ── Full screen ──────────────────────────────────────────────────────
    function openViewer() {
        if (shown.length === 0) return;
        playAccept();
        if (shown[index].kind === "stream") { openTwitchStream(shown[index].login, shown[index].src); return; }      // the Twitch app, else the browser
        viewing = true;
    }
    function stepViewer(d) {
        var n = shown.length;
        if (n < 2) return;
        // (streams aren't shown here: step past them)
        for (var k = 0; k < n; k++) { index = (index + d + n) % n; if (shown[index].kind !== "stream") break; }
        playNav();
    }
    Rectangle {
    id: viewer
        visible: page.viewing
        parent: page.parent                    // over the page's header and tabs
        anchors.fill: parent
        z: 120
        color: "black"
        readonly property var item: page.viewing && page.index < page.shown.length ? page.shown[page.index] : null
        MouseArea { anchors.fill: parent; onClicked: page.viewing = false }
        Image {
            anchors.fill: parent
            visible: viewer.item !== null && viewer.item.kind === "image"
            source: visible ? viewer.item.src : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true; smooth: true
            sourceSize: Qt.size(decodePxFor(width), 0)
        }
        Loader {
            anchors.fill: parent
            active: viewer.item !== null && viewer.item.kind === "video" && page.videoOk
            sourceComponent: Component {
                Video {
                    Component.onDestruction: stop()
                    onErrorChanged: reportVideoError(this)
                    source: viewer.item ? viewer.item.src : ""
                    fillMode: VideoOutput.PreserveAspectFit
                    muted: !page.soundOk
                    loops: MediaPlayer.Infinite
                    autoPlay: true
                }
            }
        }
        Text {
            visible: viewer.item !== null && viewer.item.kind === "video" && !page.videoOk
            anchors.centerIn: parent
            text: deviceHot ? "Videos are off while the device is hot." : "Video previews are off (Settings)."
            color: "white"; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(18)
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: vpx(22) }
            width: vLabel.implicitWidth + vpx(32); height: vpx(36); radius: height / 2
            color: Qt.rgba(0, 0, 0, 0.55)
            Text {
            id: vLabel
                anchors.centerIn: parent
                text: viewer.item ? viewer.item.label + "   " + (page.index + 1) + " / " + page.shown.length : ""
                color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
        }
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onUpPressed: {
        event.accepted = true;
        if (viewing) return;
        if (menuOpen) { if (menuIndex > 0) { menuIndex--; playNav(); } return; }
        if (zone === 0) { exitUp(); return; }
        if (index - cols >= 0) { index -= cols; playNav(); } else { zone = 0; playNav(); }
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (viewing) return;
        if (menuOpen) { if (menuIndex < filterNames.length - 1) { menuIndex++; playNav(); } return; }
        if (zone === 0) { if (shown.length > 0) { zone = 1; playNav(); } return; }
        if (index + cols < shown.length) { index += cols; playNav(); }
        else if (Math.floor(index / cols) < Math.floor((shown.length - 1) / cols)) { index = shown.length - 1; playNav(); }
    }
    Keys.onLeftPressed: {
        event.accepted = true;
        if (viewing) { stepViewer(-1); return; }
        if (menuOpen || zone === 0) return;
        if (index % cols > 0) { index--; playNav(); }
    }
    Keys.onRightPressed: {
        event.accepted = true;
        if (viewing) { stepViewer(1); return; }
        if (menuOpen || zone === 0) return;
        if (index % cols < cols - 1 && index < shown.length - 1) { index++; playNav(); }
    }
    // B: closes the picture or the menu first (AchievementsView asks before
    // it leaves the game).
    function closePopup() {
        if (viewing) { viewing = false; playBack(); return true; }
        if (menuOpen) { menuOpen = false; playBack(); return true; }
        return false;
    }
    Keys.onPressed: {
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        if (event.isAutoRepeat) return;
        if (viewing) {
            if (api.keys.isPrevPage(event)) { event.accepted = true; stepViewer(-1); }
            else if (api.keys.isNextPage(event)) { event.accepted = true; stepViewer(1); }
            else if (api.keys.isAccept(event) || api.keys.isCancel(event)) { event.accepted = true; viewing = false; playBack(); }
            else if (api.keys.isDetails(event)) event.accepted = true;
            return;
        }
        if (api.keys.isCancel(event) && menuOpen) { event.accepted = true; menuOpen = false; playBack(); return; }
        // X: like or unlike the focused tile (build 478); nothing on the
        // drop-down or with its menu open.
        if (api.keys.isDetails(event)) { event.accepted = true; if (onTile) toggleLike(index); return; }
        if (api.keys.isAccept(event)) {
            event.accepted = true;
            if (menuOpen) pickMenu(menuIndex);
            else if (zone === 0) openMenu();
            else openViewer();
        }
    }
}
