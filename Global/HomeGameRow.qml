// XBSX-Experience – HomeGameRow.qml
// One game set to Home (theme.qml homeGames[slot]), the way the console
// shows a game's own row on Home (build 378; build 380 to the console's
// size and order, S01-S24). Its title (full white), then four tiles of one
// height filling Home's content width, all from what the theme has:
//   - the game's square tile (Home's tile);
//   - three wide tiles, 1.75 as wide: its first screenshot, else its
//     fanart (its captures page: Coming soon); one achievement, the newest
//     unlock (RetroAchievements: theme.qml raCardCache, which the row's own
//     once-a-session request fills, raHomeTimer); Official club (its Welcome
//     page, as the game card's club button; matched nowhere: Coming soon);
//     Looking for group (Coming soon) only for a slot still empty.
// Beside them, on the focused row only, two small stacked buttons, a
// sliver at the screen's edge until focus moves onto them: Edit (Edit
// games on Home, on this game) and the Store button's spot (Pegasus has
// no store: Coming soon). Moving onto them slides the row left a square.
// Up / Down keep the column (the buttons count as the last tile).
// Lives in Home's row list as the group rows do (HomeGroupRow.qml).
import QtQuick 2.15
import QtQml.Models 2.15
import QtGraphicalEffects 1.15
import "../RetroAchievements" as RAx

FocusScope {
id: row

    property int slot: 0
    readonly property string gid: { var e = homeEpoch; return homeGames[slot] || ""; }
    readonly property var game: homeGameAt(gid)
    readonly property bool gameRow: true
    property bool selected: ListView.isCurrentItem
    readonly property int myIndex: ObjectModel.index
    readonly property bool hasGame: !!game
    enabled: hasGame
    visible: hasGame
    focus: selected
    width: homeContentW + vpx(16)
    x: homeMargin - vpx(8)

    // ── What the row has ─────────────────────────────────────────────────
    readonly property string shotSrc: {
        if (!game) return "";
        var a = game.assets;
        return (a.screenshotList && a.screenshotList.length ? a.screenshotList[0] : "") || a.background || "";
    }
    readonly property string sysShort: game && game.collections && game.collections.count > 0 ? game.collections.get(0).shortName : ""
    readonly property int raId: { var e = homeEpoch; if (!game || cheevosData.raUserName === "") return 0; var r = cheevosData.quickGameId(game.title, sysShort, game); return r > 0 ? r : 0; }
    readonly property int steamId: { var r = steamData.gamesRev; return game ? steamData.appIdForTitle(game.title) : 0; }
    // The newest unlock (theme.qml raCardCache: the game card's or the
    // row's own request, raHomeTimer). No unlock: no tile (PLACEHOLDER).
    readonly property var ach: { var c = raCardCache[raId]; return raId > 0 && c && c.recent && c.recent.length > 0 ? c.recent[0] : null; }
    readonly property bool clubLive: raId > 0 || steamId > 0
    // The tiles (build 380, the console's): the art tile, then three wide
    // ones: capture, achievement, Official club (always), and Looking for
    // group only for a slot still empty. Capture before achievement is a
    // PLACEHOLDER (the console's order varies). A game with neither keeps
    // three tiles: art, club, Looking for group.
    readonly property var kinds: {
        var k = ["art"];
        if (shotSrc !== "") k.push("shot");
        if (ach) k.push("ach");
        k.push("club");
        if (k.length < 4) k.push("lfg");
        return k;
    }

    // ── Layout (build 380, the console's): one height for every tile; the
    // art tile a square of it, three wide tiles 1.75 as wide, the group
    // grid's gap: four tiles fill Home's content width, so every row ends
    // at the same right edge. The buttons sit past that edge, the same x
    // on every row.
    readonly property real gap: vpx(5)
    // (build 392: the square is Home's square tile, theme.qml homeSquare,
    // 277 px at 1080p; the wide tiles still fill the row's width)
    readonly property real tileW: homeSquare                                     // the height, and the square
    readonly property real wideW: Math.floor((width - tileW - gap * 3) / 3)
    function tileX(i) { return i === 0 ? 0 : tileW + gap + (i - 1) * (wideW + gap); }
    function tileWidth(i) { return i === 0 ? tileW : wideW; }
    readonly property real btnX: width + gap
    // How much of the Edit / Store column is on screen (build 389): Home is
    // the full screen wide (homeContentW + both margins); a slid-out row
    // shows only a sliver past its last tile, so the icons sit in the middle
    // of what shows, and back in the tile's middle once it slides fully in.
    readonly property real btnVis: Math.max(0, Math.min(tileW, homeContentW + homeMargin * 2 - (x + btnX - shiftX)))
    height: hasGame ? vpx(40) + tileW + globalMargin : 0

    // ── The cursor ───────────────────────────────────────────────────────
    property int cur: 0                                    // the tile
    property int btn: -1                                   // 0 Edit, 1 Store, -1 on the tiles
    property int entryCur: -1
    readonly property real curRight: btn >= 0 ? btnX + tileW : tileX(cur) + tileWidth(cur)
    readonly property real shiftX: Math.max(0, curRight - width)
    readonly property string curKind: btn >= 0 ? "" : (kinds[cur] || "")

    function syncGame() { if (selected && game) highlightedGame = game; }
    onSelectedChanged: {
        if (!selected) { btn = -1; return; }
        sysTileBgActive = false;
        if (entryCur >= 0) { cur = Math.min(entryCur, kinds.length - 1); entryCur = -1; }
        else if (storedHomePrimaryIndex === myIndex) cur = Math.min(storedHomeSecondaryIndex, kinds.length - 1);
        else cur = Math.min(cur, kinds.length - 1);
        btn = -1;
        syncGame();
    }
    onKindsChanged: if (cur > kinds.length - 1) cur = kinds.length - 1
    // Home's Up / Down: the tile nearest the screen x, so a column stays a
    // column (the art tiles down the left, the last tiles down the right).
    // Measured as the row sits unslid, the buttons count as the last tile:
    // Up from Edit and Down from Store land on the next row's last tile.
    function seatFrom(screenX, dir) {
        if (screenX < 0) { entryCur = 0; return; }
        var local = row.mapFromItem(null, screenX, 0).x, best = 0, bd = 1e9;
        for (var i = 0; i < kinds.length; i++) { var d = Math.abs(tileX(i) + tileWidth(i) / 2 - local); if (d < bd) { bd = d; best = i; } }
        entryCur = best;
    }
    function centerX() {
        var i = btn >= 0 ? kinds.length - 1 : cur;
        return row.mapToItem(null, tileX(i) + tileWidth(i) / 2, 0).x;
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onLeftPressed: {
        if (btn >= 0) { btn = -1; cur = kinds.length - 1; playNav(); return; }
        if (cur > 0) { cur--; playNav(); }
    }
    Keys.onRightPressed: {
        if (btn >= 0) return;
        if (cur < kinds.length - 1) cur++; else btn = 0;
        playNav();
    }
    Keys.onUpPressed:   { if (btn === 1) { btn = 0; playNav(); return; } event.accepted = false; }
    Keys.onDownPressed: { if (btn === 0) { btn = 1; playNav(); return; } event.accepted = false; }
    Keys.onPressed: {
        if (!api.keys.isAccept(event) || event.isAutoRepeat) return;
        event.accepted = true;
        activateCurrent();
    }
    function activateCurrent() {
        if (!game) return;
        if (btn === 0) { openHomeGamesEdit(gid); return; }
        if (btn === 1) return;                             // Store: Coming soon (its tooltip says so)
        var k = curKind;
        storedHomeSecondaryIndex = cur;
        if (k === "art")  { gameDetails(game); return; }        // (build 458: the Game Card; X plays)
        // The achievement: the game's achievement progress (the game card's
        // and the Guide's page for it).
        if (k === "ach") { if (raId > 0) { playAccept(); currentGame = game; raEntryScreen(); } return; }
        if (k === "club") {
            if (raId > 0) { playAccept(); currentGame = game; raEntryScreen("Welcome"); }
            else if (steamId > 0) { playAccept(); steamEntryScreen(steamId, "Welcome"); }
            return;                                        // not matched: Coming soon (its tooltip)
        }
        // The screenshot (build 385): the game's media carousel, over Home.
        if (k === "shot") { openCarousel(); return; }
        // "lfg": Coming soon (its tooltip)
    }

    // ── The media carousel (build 385) ───────────────────────────────────
    // A on the big screenshot tile opens the game card's media viewer over
    // Home (ShowcaseViewMenu.qml openMediaCarousel) with, in order:
    //   a game with achievements: its screenshot, an achievement, Official
    //     club (the row's tiles, full size);
    //   a game without: its video, its screenshot, its fanart.
    // The achievement: the newest unlock; none yet, the locked one the most
    // players have; RA gave no counts, a random one (theme.qml raCardLoad).
    // A slide the game has nothing for is left out, never shown empty.
    property bool carouselWaiting: false
    function mediaSlides() {
        if (!game) return [];
        var a = game.assets, out = [];
        var c = raId > 0 ? raCardCache[raId] : null;
        var hasAch = !!c && c.of > 0;
        if (hasAch) {
            if (shotSrc !== "") out.push(shotSrc);
            var pick = c.recent && c.recent.length > 0 ? { ach: c.recent[0], label: "Latest achievement" }
                     : c.closest ? { ach: c.closest, label: "Closest to unlock" }
                     : c.random ? { ach: c.random, label: "Achievement" } : null;
            if (pick) out.push({ kind: "ach", ach: pick.ach, label: pick.label });
            if (clubLive) out.push({ kind: "club" });
            else if (a.background && a.background !== shotSrc) out.push(a.background);   // (no club: its fanart)
        } else {
            var v = a.videoList && a.videoList.length > 0 ? a.videoList[0] : "";
            if (v) out.push(v);
            if (shotSrc !== "") out.push(shotSrc);
            if (a.background && a.background !== shotSrc) out.push(a.background);
        }
        return out;
    }
    function openCarousel() {
        // Matched on RetroAchievements but its list not read yet: read it
        // first (the row's own request), then open.
        if (raId > 0 && !raCardCache[raId]) {
            if (carouselWaiting) return;
            carouselWaiting = true;
            var me = row, id = raId;
            raCardLoad(id, function() { if (!me.carouselWaiting) return; me.carouselWaiting = false; carouselWait.stop(); if (me.selected && me.raId === id) openMediaCarousel(me.mediaSlides(), me); });
            // (no answer within 3 s: open with what's here)
            carouselWait.restart();
            return;
        }
        openMediaCarousel(mediaSlides(), row);
    }
    Timer { id: carouselWait; interval: 3000; onTriggered: if (row.carouselWaiting) { row.carouselWaiting = false; if (row.selected) openMediaCarousel(row.mediaSlides(), row); } }

    // ── The title ────────────────────────────────────────────────────────
    Text {
    id: title
        text: row.game ? row.game.title : ""
        width: parent.width - vpx(20); elide: Text.ElideRight
        font.family: subtitleFont.name
        font.pixelSize: fpx(18)
        font.bold: true
        // Full white, focused or not (the console's; build 380).
        color: showcaseWhiteBackground ? theme.text : "#FFFFFF"
        anchors { left: parent.left; leftMargin: vpx(10) }
        layer.enabled: !showcaseWhiteBackground
        layer.effect: DropShadow { cached: true; transparentBorder: true; horizontalOffset: 0; verticalOffset: vpx(1); radius: 7; samples: 15; color: Qt.rgba(0, 0, 0, 0.9) }
    }

    // Built only while the row is near the screen.
    readonly property bool live: visible && !!mainList && y + height > mainList.contentY - mainList.height * 0.5 && y < mainList.contentY + mainList.height * 1.5

    Item {
    id: line
        y: title.height + vpx(10)
        x: -row.shiftX
        width: row.width; height: row.tileW
        Behavior on x { NumberAnimation { duration: animMs(150); easing.type: Easing.OutCubic } }

        ItemHighlight {
            width: row.tileW; height: row.tileW
            visible: row.curKind === "art"
            game: row.curKind === "art" ? row.game : null
            selected: row.focus && row.curKind === "art"
            ownScreen: "showcasescreen"
            playVideo: settings.AllowThumbVideo === "Yes"
            allowAudio: settings.AllowThumbVideoAudio !== "No"
        }

        Repeater {
            model: row.live ? row.kinds : []
            delegate: Item {
            id: tile
                readonly property string kind: modelData
                readonly property bool hot: row.focus && row.btn < 0 && row.cur === index
                x: row.tileX(index); width: row.tileWidth(index); height: row.tileW
                z: 1
                // The game's own tile.
                Loader {
                    anchors.fill: parent
                    active: tile.kind === "art"
                    sourceComponent: DynamicGridItem {
                        gameData: row.game
                        selected: tile.hot
                        systemBadge: (homeBadges && gameData) ? systemBadgeSource(gameData) : ""
                        systemLogo: (homeBadges && gameData) ? tileSystemLogo(gameData) : ""
                        systemName: (homeBadges && gameData) ? systemShortOf(gameData) : ""
                        playVideo: settings.AllowThumbVideo === "Yes" && gameData ? gameData.assets.videoList.length > 0 : false
                        hideLogoOnVideo: settings.HideLogo === "Yes"
                        width: row.tileW; height: row.tileW
                        ownScreen: "showcasescreen"
                        onHighlighted: row.hoverTo(0)
                        onActivated: { if (selected) row.activateCurrent(); else row.hoverTo(0); }
                    }
                }
                // The wide tiles: a plate (grey while a picture loads).
                Rectangle {
                id: plate
                    visible: tile.kind !== "art"
                    anchors.fill: parent
                    radius: vpx(4)
                    clip: true
                    // Official club and Looking for group (build 383): the
                    // More tile's #2F2F2F (Light: #A5A5A5), focused or not.
                    color: (tile.kind === "club" || tile.kind === "lfg") ? (showcaseWhiteBackground ? "#A5A5A5" : "#2F2F2F")
                         : tile.hot ? (showcaseWhiteBackground ? "#FFFFFF" : "#474747")
                         : (showcaseWhiteBackground ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
                    // A screenshot (else the fanart), cropped to the tile.
                    Image {
                    id: shot
                        visible: tile.kind === "shot"
                        anchors.fill: parent
                        source: tile.kind === "shot" ? row.shotSrc : ""
                        sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true; smooth: true
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: animMs(150) } }
                    }
                    // One achievement (build 380, the console's): its picture
                    // filling the tile.
                    Image {
                        visible: tile.kind === "ach"
                        anchors.fill: parent
                        source: tile.kind === "ach" && row.ach ? row.ach.badge : ""
                        sourceSize { width: hrpx(64); height: hrpx(64) }
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        asynchronous: true
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: animMs(150) } }
                    }
                    Rectangle {
                        visible: tile.kind === "shot" || tile.kind === "ach"
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: parent.height * 0.5
                        gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.7) } }
                    }
                    // Its points, top right, by the theme's score glyph.
                    Row {
                        visible: tile.kind === "ach" && !!row.ach
                        anchors { right: parent.right; rightMargin: vpx(12); top: parent.top; topMargin: vpx(10) }
                        spacing: vpx(5)
                        Image {                                  // (build 383: the points.svg asset, not a drawn glyph)
                            width: vpx(15); height: width; anchors.verticalCenter: parent.verticalCenter
                            source: "../assets/images/fluent/points.svg"
                            sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2)); smooth: true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.ach ? String(row.ach.points || 0) : ""
                            color: "#FFFFFF"; style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.35)
                            font.family: bodyFont.name; font.pixelSize: fpx(14)
                        }
                    }
                    // Club and Looking for group: an icon, top left.
                    Image {
                        visible: tile.kind === "club" || tile.kind === "lfg"
                        x: vpx(12); y: vpx(12)
                        width: vpx(20); height: width
                        source: tile.kind === "club" ? "../assets/icons/guide/club.svg" : tile.kind === "lfg" ? "../assets/images/fluent/people.svg" : ""
                        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                        smooth: true
                        layer.enabled: showcaseWhiteBackground
                        layer.effect: ColorOverlay { color: "#1A1A1A" }
                    }
                    Column {
                        anchors { left: parent.left; leftMargin: vpx(12); right: parent.right; rightMargin: vpx(12); bottom: parent.bottom; bottomMargin: vpx(10) }
                        spacing: vpx(1)
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: tile.kind === "shot" ? (row.game ? row.game.title : "")
                                : tile.kind === "ach" ? "Common Achievement"   // PLACEHOLDER: every one, for now
                                : tile.kind === "club" ? "Official club" : "Looking for group"
                            color: tile.kind === "shot" || tile.kind === "ach" || !showcaseWhiteBackground ? "#FFFFFF" : "#1A1A1A"
                            style: tile.kind === "ach" ? Text.Outline : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.35)
                            font.family: bodyFont.name; font.pixelSize: fpx(14)
                        }
                        Text {
                            visible: tile.kind === "ach"
                            width: parent.width; elide: Text.ElideRight
                            text: row.ach ? row.ach.title : ""
                            color: "#FFFFFF"; opacity: 0.85
                            style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.35)
                            font.family: bodyFont.name; font.pixelSize: fpx(12)
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: settings.MouseHover == "Yes"
                        onEntered: if (pointerMoved()) row.hoverTo(index)
                        onClicked: { if (tile.hot) row.activateCurrent(); else row.hoverTo(index); }
                    }
                }
                RAx.RAFocus { on: tile.hot && tile.kind !== "art" }
                // Coming soon: Looking for group and Official club for a game
                // matched nowhere. (Build 385: the screenshot opens the
                // game's media carousel now.)
                Rectangle {
                    visible: tile.hot && (tile.kind === "lfg" || (tile.kind === "club" && !row.clubLive))
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: vpx(8) }
                    width: lfgSoon.implicitWidth + vpx(16); height: lfgSoon.implicitHeight + vpx(8)
                    radius: vpx(3)
                    color: "#1E1E1E"; border.width: Math.max(1, Math.round(vpx(1))); border.color: "#FFFFFF"
                    z: 6
                    Text { id: lfgSoon; anchors.centerIn: parent; text: "Coming soon"; color: "#FFFFFF"; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                }
            }
        }

        // ── Edit and the Store's spot ─────────────────────────────────────
        // Build 389: only on the focused row, as the collection rows' More
        // tile; an unfocused row shows no action tiles at all.
        Column {
            x: row.btnX; y: 0
            spacing: row.gap
            z: 2
            visible: row.focus
            Repeater {
                model: 2
                delegate: Rectangle {
                id: sideBtn
                    readonly property bool hot: row.focus && row.btn === index
                    width: row.tileW; height: Math.floor((row.tileW - row.gap) / 2)
                    radius: vpx(4)
                    color: showcaseWhiteBackground ? "#A5A5A5" : "#2F2F2F"    // (build 383, the More tile's)
                    readonly property color ink: showcaseWhiteBackground ? "#1A1A1A" : "#FFFFFF"
                    RAx.RAFocus { on: sideBtn.hot }
                    // The label's band (focused): dark, under the icon.
                    readonly property real band: Math.round(height * 0.4)
                    Rectangle {
                        visible: sideBtn.hot
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: sideBtn.band; radius: parent.radius
                        color: showcaseWhiteBackground ? "#E4E4E4" : "#1A1A1A"
                        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: parent.radius; color: parent.color }
                    }
                    // Edit: the pencil; the Store's spot: the theme's tiles icon.
                    Image {
                        readonly property real s: vpx(18)
                        width: s; height: s
                        x: Math.round((row.btnVis - width) / 2)         // (build 389: in the part on screen)
                        Behavior on x { NumberAnimation { duration: animMs(150); easing.type: Easing.OutCubic } }
                        y: sideBtn.hot ? (parent.height - sideBtn.band - height) / 2 : (parent.height - height) / 2
                        source: index === 0 ? "../assets/images/fluent/pencil.svg" : "../assets/images/fluent/tiles.svg"
                        sourceSize: Qt.size(Math.ceil(s * 2), Math.ceil(s * 2))
                        smooth: true
                        layer.enabled: showcaseWhiteBackground
                        layer.effect: ColorOverlay { color: sideBtn.ink }
                    }
                    Text {
                        visible: sideBtn.hot
                        anchors { left: parent.left; leftMargin: vpx(8); bottom: parent.bottom }
                        height: sideBtn.band; verticalAlignment: Text.AlignVCenter
                        width: parent.width - vpx(16); elide: Text.ElideRight
                        text: index === 0 ? "Edit" : "Store"
                        color: sideBtn.ink; font.family: bodyFont.name; font.pixelSize: fpx(13)
                    }
                    // The Store's spot: Coming soon (Pegasus has no store).
                    Rectangle {
                        visible: sideBtn.hot && index === 1
                        anchors { right: parent.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                        width: storeSoon.implicitWidth + vpx(16); height: storeSoon.implicitHeight + vpx(8)
                        radius: vpx(3)
                        color: "#1E1E1E"; border.width: Math.max(1, Math.round(vpx(1))); border.color: "#FFFFFF"
                        z: 6
                        Text { id: storeSoon; anchors.centerIn: parent; text: "Coming soon"; color: "#FFFFFF"; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: settings.MouseHover == "Yes"
                        onEntered: { if (row.focus && row.btn !== index && pointerMoved()) { row.btn = index; playNav(); } }
                        onClicked: { if (row.btn === index) row.activateCurrent(); else { row.btn = index; if (!row.selected) mainList.currentIndex = row.myIndex; } }
                    }
                }
            }
        }
    }
    function hoverTo(i) {
        if (!selected) mainList.currentIndex = myIndex;
        if (btn < 0 && cur === i) return;
        btn = -1; cur = i; playNav();
    }
}
