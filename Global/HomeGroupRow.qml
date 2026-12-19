// XBSX-Experience – HomeGroupRow.qml
// One group on Home (theme.qml homeGroups[slot]), the way the console shows
// a group added to Home (build 376): its name, then its games and apps as
// square tiles in a grid six to a line (build 392: Home's square tile and
// gap, 277 and 13 px at 1080p, from the collection rows' left edge; was
// eight), in the group's own order (at most 40, groupItemCap). Build 407:
// no plus tile (Home's row ends at its last game; an empty group shows
// none). Adding stays on the Groups page in My games & apps.
// Beside the first line, two small stacked buttons, on
// the focused group only: Edit (Edit groups on Home, build 377) and
// Go to group (the library's Groups page, at this group). Moving onto them
// from a full line slides the grid left a column so they're in view; on a
// short group they follow its last tile. An empty slot is disabled and 0
// high.
// Up / Down move between the lines; Up from the first line and Down from
// the last are Home's (the row above / below). The tiles are built only
// while their line is near the screen.
// Lives in Home's row list, so it wires itself to that list the way the
// collection rows there do (mainList, highlightedGame, the stored indices).
import QtQuick 2.15
import QtQml.Models 2.15
import QtGraphicalEffects 1.15
import "../RetroAchievements"

FocusScope {
id: row

    property int slot: 0
    readonly property string key: { var e = homeEpoch; return homeGroups[slot] || ""; }
    readonly property bool groupRow: true                 // (Home's sheetContext / nav look for it)
    property bool selected: ListView.isCurrentItem
    readonly property int myIndex: ObjectModel.index
    readonly property bool hasKey: key !== ""
    // Not `visible: enabled`: Pegasus disables the theme while its menu is
    // open, and the inherited enabled=false would collapse the row.
    enabled: hasKey
    visible: hasKey
    focus: selected
    // (build 392: from the collection rows' left edge, six tiles wide)
    width: homeSquare * cols + homeTileGap * (cols - 1)
    x: homeTileX

    // The group's api.allGames rows, in its order: the id index (no pass
    // over the library), the library's and Home's hides left out. Build 385:
    // except "Hide apps from Home": a group is your own choice, so its apps
    // stay in its row (the option still hides them everywhere it did).
    // (Build 445) That's Hide system apps now, and emulators stay too.
    readonly property var rows: {
        var e = homeEpoch;
        if (!hasKey || !idRowsReady) return [];
        var ids = homeGroupIds(key), m = idRowMap, hr = homeHideRows, lib = libraryHideRows, out = [];
        for (var i = 0; i < ids.length && out.length < groupItemCap; i++) {
            var r = m[ids[i]];
            if (r === undefined || lib[r] === true) continue;
            if (hr[r] === true && !onlyAppHidden(api.allGames.get(r))) continue;
            out.push(r);
        }
        return out;
    }
    // Hidden from Home only by Hide system apps (theme.qml homeHideRows:
    // homeAppTitleSet / emulatorTitleSet or the Application / Emulator
    // genre). (Build 445) It covers emulators too, and a group keeps both.
    function onlyAppHidden(g) {
        if (!g || !omitAppsLive) return false;
        return homeAppTitleSet[g.title] === true || hasGenre(g, "application")
            || emulatorTitleSet[g.title] === true || hasGenre(g, "emulator");
    }
    readonly property int count: rows.length
    function gameAt(i) { return i >= 0 && i < count ? api.allGames.get(rows[i]) : null; }
    // (Build 407: no plus tile on Home, so the tiles are the games alone.)
    readonly property int items: count

    // ── Layout: six square tiles a line, Home's tile and gap ─────────────
    readonly property int cols: 6
    readonly property real gap: homeTileGap
    readonly property real tileW: homeSquare
    readonly property real step: tileW + gap
    readonly property int lines: Math.max(1, Math.ceil(items / cols))
    readonly property real gridTop: title.height + vpx(10)
    height: hasKey ? vpx(40) + lines * tileW + (lines - 1) * gap + globalMargin : 0

    // ── Where the cursor is ──────────────────────────────────────────────
    property int cur: 0                                    // the tile
    property int btn: -1                                   // 0 Edit, 1 Go to group, -1 on the tiles
    property int entryCur: -1                              // Home's Up / Down seat it (navPreset)
    readonly property int line: Math.floor(cur / cols)
    readonly property bool onTiles: btn < 0 && count > 0 && cur < count
    // The buttons follow the first line's last tile; a full line puts
    // them past the edge, so the grid slides left to show them.
    readonly property real btnX: Math.min(items, cols) * step
    readonly property real shiftX: btn >= 0 ? Math.max(0, btnX + tileW - width) : 0
    // How much of the Edit / Go to group column is on screen (build 389):
    // past a full first line only a sliver shows, so the icons sit in the
    // middle of what shows (the whole tile once it slides in or fits).
    readonly property real btnVis: Math.max(0, Math.min(tileW, homeContentW + homeMargin * 2 - (x + btnX - shiftX)))

    function syncGame() { if (selected && onTiles) highlightedGame = gameAt(cur); }
    onCurChanged: { syncGame(); if (selected) seeSoon(); }
    onBtnChanged: if (selected) seeSoon()
    onSelectedChanged: {
        if (!selected) { btn = -1; return; }
        sysTileBgActive = false;
        if (entryCur >= 0) { cur = Math.min(entryCur, Math.max(0, items - 1)); entryCur = -1; }
        else if (storedHomePrimaryIndex === myIndex) cur = Math.min(storedHomeSecondaryIndex, Math.max(0, items - 1));
        else cur = Math.min(cur, Math.max(0, items - 1));
        btn = items > 0 ? -1 : 0;
        syncGame();
        seeSoon();
    }
    onItemsChanged: { if (cur > items - 1) cur = Math.max(0, items - 1); if (items === 0 && selected) btn = 0; }

    // Home's Up / Down: the column nearest the screen x, on the first line
    // coming down, the last coming up.
    function seatFrom(screenX, dir) {
        if (items === 0) { entryCur = 0; return; }
        var local = screenX < 0 ? 0 : grid.mapFromItem(null, screenX, 0).x;
        var c = Math.max(0, Math.min(cols - 1, Math.round((local - tileW / 2) / step)));
        var ln = dir < 0 ? lines - 1 : 0;
        entryCur = Math.min(ln * cols + c, items - 1);
    }
    function centerX() {
        if (btn >= 0 || items === 0) return -1;
        var p = grid.mapToItem(null, (cur % cols) * step + tileW / 2, 0);
        return p.x;
    }

    // ── A tall group: the page follows the line ──────────────────────────
    // Home's list keeps the row in view as a whole; a group taller than the
    // screen scrolls with the cursor's line, after the list's own move.
    Timer { id: seeTimer; interval: animMs(210) + 10; onTriggered: row.seeLine() }
    function seeSoon() { seeTimer.restart(); }
    function seeLine() {
        if (!selected || !mainList) return;
        var ln = btn >= 0 ? 0 : line;
        var top = row.y + gridTop + ln * step, bot = top + tileW;
        if (ln === 0) top = row.y;                         // the first line shows the name too
        var to = mainList.contentY;
        if (bot > to + mainList.preferredHighlightEnd) to = bot - mainList.preferredHighlightEnd;
        if (top < to + mainList.preferredHighlightBegin) to = top - mainList.preferredHighlightBegin;
        var maxY = mainList.originY + Math.max(0, mainList.contentHeight - mainList.height);
        to = Math.max(mainList.originY, Math.min(maxY, to));
        if (Math.abs(to - mainList.contentY) < 1) return;
        pageMove.stop(); pageMove.to = to; pageMove.start();
    }
    NumberAnimation { id: pageMove; target: mainList; property: "contentY"; duration: animMs(200); easing.type: Easing.OutCubic }

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onLeftPressed: {
        if (btn >= 0) { if (items > 0) { btn = -1; cur = Math.min(items, cols) - 1; playNav(); } return; }
        if (cur % cols > 0) { cur--; playNav(); }
    }
    Keys.onRightPressed: {
        if (btn >= 0) return;
        if (cur % cols < cols - 1 && cur + 1 < items) { cur++; playNav(); }
        else if (line === 0) { btn = 0; playNav(); }     // the first line's end: the buttons
    }
    Keys.onUpPressed: {
        if (btn === 1) { btn = 0; playNav(); return; }
        if (btn < 0 && line > 0) { cur -= cols; playNav(); return; }
        event.accepted = false;                            // Home: the row above
    }
    Keys.onDownPressed: {
        if (btn === 0) { btn = 1; playNav(); return; }
        // Go to group sits beside the first line: Down goes on to the
        // second (its last column), when there is one.
        if (btn === 1 && items > cols) { btn = -1; cur = Math.min(items - 1, cols * 2 - 1); playNav(); return; }
        if (btn < 0 && cur + cols < items) { cur += cols; playNav(); return; }
        if (btn < 0 && line < lines - 1) { cur = items - 1; playNav(); return; }   // onto a short last line
        event.accepted = false;                            // Home: the row below
    }
    Keys.onPressed: {
        if (!api.keys.isAccept(event) || event.isAutoRepeat) return;
        event.accepted = true;
        activateCurrent();
    }
    function activateCurrent() {
        if (btn === 0) { openHomeGroupsEdit(key); return; }   // Edit groups on Home (build 377), on this group
        if (btn === 1) { goToGroupScreen(key); return; }
        var g = gameAt(cur); if (!g) return;
        storedHomeSecondaryIndex = cur;
        gameDetails(g);                                    // (build 458: the Game Card; X plays)
    }

    // ── The name ─────────────────────────────────────────────────────────
    // As the collection rows' titles (HorizontalCollection).
    Text {
    id: title
        text: row.hasKey ? homeGroupName(row.key) : ""
        font.family: subtitleFont.name
        font.pixelSize: fpx(18)
        font.bold: true
        color: showcaseWhiteBackground ? theme.text : "#ebebeb"
        opacity: row.focus ? 1 : 0.2
        anchors { left: parent.left; leftMargin: 0 }                 // (build 392: over the first tile, as the collection rows' names)
        layer.enabled: !showcaseWhiteBackground
        layer.effect: DropShadow {
            cached: true
            transparentBorder: true
            horizontalOffset: 0
            verticalOffset: vpx(1)
            radius: 7
            samples: 15
            color: Qt.rgba(0, 0, 0, 0.9)
        }
    }

    // ── The grid ─────────────────────────────────────────────────────────
    // Only the lines near the screen have tiles (a group's 40 would cost
    // ~40 tiles for every group on Home otherwise).
    readonly property real viewTop: mainList ? mainList.contentY - mainList.height * 0.5 : 0
    readonly property real viewBot: mainList ? mainList.contentY + mainList.height * 1.5 : 0
    readonly property int firstLive: Math.floor((viewTop - y - gridTop) / step)
    readonly property int lastLive: Math.floor((viewBot - y - gridTop) / step)

    Item {
    id: grid
        y: row.gridTop
        x: -row.shiftX
        width: row.width; height: row.lines * row.step
        Behavior on x { NumberAnimation { duration: animMs(150); easing.type: Easing.OutCubic } }

        // The preview under the focused tile (the collection rows' highlight).
        ItemHighlight {
            x: (row.cur % row.cols) * row.step; y: row.line * row.step
            width: row.tileW; height: row.tileW
            visible: row.onTiles
            game: row.onTiles ? row.gameAt(row.cur) : null
            selected: row.focus && row.onTiles
            ownScreen: "showcasescreen"
            playVideo: settings.AllowThumbVideo === "Yes"
            allowAudio: settings.AllowThumbVideoAudio !== "No"
        }

        Repeater {
            model: row.count
            delegate: Loader {
                readonly property int ln: Math.floor(index / row.cols)
                x: (index % row.cols) * row.step; y: ln * row.step
                width: row.tileW; height: row.tileW
                z: 1
                active: row.visible && ln >= row.firstLive && ln <= row.lastLive
                sourceComponent: DynamicGridItem {
                    gameData: row.gameAt(index)
                    selected: row.focus && row.btn < 0 && index === row.cur
                    systemBadge: (homeBadges && gameData) ? systemBadgeSource(gameData) : ""
                    systemLogo: (homeBadges && gameData) ? tileSystemLogo(gameData) : ""
                    systemName: (homeBadges && gameData) ? systemShortOf(gameData) : ""
                    playVideo: settings.AllowThumbVideo === "Yes" && gameData ? gameData.assets.videoList.length > 0 : false
                    hideLogoOnVideo: settings.HideLogo === "Yes"
                    width: row.tileW; height: row.tileW
                    ownScreen: "showcasescreen"
                    onHighlighted: { row.btn = -1; row.cur = index; if (!row.selected) mainList.currentIndex = row.myIndex; }
                    onActivated: {
                        if (selected) row.activateCurrent();
                        else { row.btn = -1; row.cur = index; if (!row.selected) mainList.currentIndex = row.myIndex; }
                    }
                }
            }
        }

        // ── Edit and Go to group ──────────────────────────────────────────
        // At rest, the Set to Home rows' plate (#2F2F2F, Light #A5A5A5) and
        // their 18 px icon (HomeGameRow.qml). Build 389: both only on the
        // focused group, as the collection rows' More tile (388 left the
        // pencil on every group); an unfocused group shows no action tiles.
        // (Build 465) The two halves sit vpx(4) apart (they were a tile gap
        // apart). (Build 479) The pair is as tall as a RESTING tile, edge to
        // edge: a tile at rest is drawn at hqRestScale of its tileW slot,
        // centred (DynamicGridItem's scale; 1 only when focused), so the
        // pair starts restTop down and is restH tall. (It was the full
        // tileW slot from y 0: the focused tile's size, so it stood out
        // above and below the resting tiles.) Width as before.
        Column {
        id: sideCol
            readonly property real btnGap: vpx(4)
            readonly property real restH: Math.round(row.tileW * hqRestScale)
            readonly property real restTop: Math.round((row.tileW - restH) / 2)
            x: row.btnX; y: restTop
            spacing: btnGap
            z: 2
            visible: row.focus
            Repeater {
                model: 2
                delegate: Rectangle {
                id: sideBtn
                    readonly property bool hot: row.focus && row.btn === index
                    // (top half floored, the bottom one takes the rest: the pair is exactly restH)
                    width: row.tileW
                    height: index === 0 ? Math.floor((sideCol.restH - sideCol.btnGap) / 2)
                                        : sideCol.restH - sideCol.btnGap - Math.floor((sideCol.restH - sideCol.btnGap) / 2)
                    radius: vpx(4)
                    color: showcaseWhiteBackground ? (hot ? "#FFFFFF" : "#A5A5A5")
                                                   : (hot ? "#3C3C3C" : "#2F2F2F")
                    readonly property color ink: showcaseWhiteBackground ? "#1A1A1A" : "#FFFFFF"
                    RAFocus { on: sideBtn.hot }
                    // Edit: the pencil; Go to group: the dot grid.
                    Image {
                        visible: index === 0
                        readonly property real s: vpx(18)
                        width: s; height: s
                        x: sideBtn.hot ? parent.width - width - vpx(8) : Math.round((row.btnVis - width) / 2)   // (build 389: in the part on screen)
                        y: sideBtn.hot ? vpx(7) : (parent.height - height) / 2
                        source: "../assets/images/fluent/pencil.svg"
                        sourceSize: Qt.size(Math.ceil(s * 2), Math.ceil(s * 2))
                        smooth: true
                        layer.enabled: showcaseWhiteBackground
                        layer.effect: ColorOverlay { color: sideBtn.ink }
                    }
                    // (build 383: the dot_grid.svg asset, not drawn dots)
                    Image {
                        visible: index === 1
                        readonly property real s: Math.round(vpx(15) * 24 / 15.2)   // (the dots: vpx(15), as before)
                        width: s; height: s
                        x: sideBtn.hot ? parent.width - width - vpx(9) + (s - vpx(15)) / 2 : Math.round((row.btnVis - width) / 2)
                        y: sideBtn.hot ? vpx(8) - (s - vpx(15)) / 2 : (parent.height - height) / 2
                        source: "../assets/images/fluent/dot_grid.svg"
                        sourceSize: Qt.size(Math.ceil(s * 2), Math.ceil(s * 2))
                        smooth: true
                        layer.enabled: true
                        layer.effect: ColorOverlay { color: sideBtn.ink }
                    }
                    Text {
                        visible: sideBtn.hot
                        anchors { left: parent.left; leftMargin: vpx(8); bottom: parent.bottom; bottomMargin: vpx(5) }
                        width: parent.width - vpx(16); elide: Text.ElideRight
                        text: index === 0 ? "Edit" : "Go to group"
                        color: sideBtn.ink; font.family: bodyFont.name; font.pixelSize: fpx(13)
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: settings.MouseHover == "Yes"
                        onEntered: { if (row.focus && row.btn !== index && pointerMoved()) { row.btn = index; playNav(); } }
                        // (build 388: the row is focused first, then the button,
                        // so a click on a group that isn't focused lands on it)
                        onClicked: { if (row.focus && row.btn === index) row.activateCurrent(); else { if (!row.selected) mainList.currentIndex = row.myIndex; row.btn = index; playNav(); } }
                    }
                }
            }
        }
    }
}
