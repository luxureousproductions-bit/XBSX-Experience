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
import "../Lists"
import "sysbadges.js" as SysBadges

FocusScope {
id: root

    property var collectionData
    property int itemWidth: vpx(150)
    property int itemHeight: itemWidth*1.5
    // Box Art / 3D Box rows use the box-art tile instead of the dynamic one.
    property bool boxArt: false
    property string boxStyle: "Box Art"
    property alias currentIndex: collectionList.currentIndex
    property alias savedIndex: collectionList.savedIndex
    property alias title: collectiontitle.text
    property alias model: collectionList.model
    property alias delegate: collectionList.delegate
    property alias collectionList: collectionList
    property var search

    // ── Home's collection rows (build 381; sizes and More tile, build 383) ─
    // homeLimit > 0: the row shows only its first homeLimit games, doesn't
    // wrap, and when the collection has more a More tile follows them (the
    // console's: M02, M03): while the row has focus, its left 76 px peek in
    // at the right edge with a dot grid; Right from the last game moves onto
    // it and the row slides one pitch left ("Show more", the focus ring).
    // A opens the collection's More page (build 382, moreActivated).
    // 0 (any other host): the row as it always was.
    // Sizes are the console's at 1080p, cx(px) in the theme's 720p vpx.
    property int homeLimit: 0
    property real homeGap: vpx(5)
    readonly property bool limited: homeLimit > 0
    // (A list's games are a model with a count, or a plain array.)
    readonly property int srcCount: {
        if (!search) return 0;
        var g = search.games;
        if (!g) return api.allGames.count;
        if (g.count !== undefined) return g.count;
        return g.length !== undefined ? g.length : 0;
    }
    readonly property bool hasMore: limited && srcCount > homeLimit
    // (Build 458) A on a Home row's game or app opens its Game Card (X plays,
    // ShowcaseViewMenu); elsewhere openGame keeps its own rule.
    function openTile(g) { if (!g) return; if (limited) gameDetails(g); else openGame(g); }
    property bool onMore: false
    function cx(px) { return vpx(px / 1.5); }
    // Box Art rows: the box tile draws its art inside a margin (its container
    // vpx(6), the art vpx(2) more); on Home the tile is made that much bigger
    // and the gap that much smaller, so the art itself is 277 wide with the
    // 13 px gap and 290 px pitch.
    readonly property real boxPad: (limited && boxArt) ? vpx(6) + vpx(2) : 0
    readonly property real moreW: cx(277)            // always a poster's width; the row's height
    // ── Home's Box art rows (build 480): width-led, never scrolling ──────
    // A box is never wider than the row's Square tile (itemWidth: Home's
    // homeSquare): width = min(itemWidth, itemHeight / ratio), height =
    // width * ratio (the ratio from sysbadges.js, held to 0.5 - 2.0). That
    // per-box cap IS the fit check: six boxes are never wider than six
    // Square tiles, so the row holds what a Square row holds, plus the More
    // tile, and only the same slight slide reaches More. Nothing comes from
    // the image's own size (the art is cropped to the box). A box shorter
    // than the row sits at its top; the row's height doesn't change.
    readonly property bool boxRow: limited && boxArt
    function boxW(g) {
        var r = SysBadges.boxRatio(g ? systemShortOf(g) : "");
        return Math.max(1, Math.round(Math.min(itemWidth, itemHeight / r)));
    }
    function boxH(g) {
        var r = SysBadges.boxRatio(g ? systemShortOf(g) : "");
        return Math.max(1, Math.min(itemHeight, Math.round(boxW(g) * r)));
    }
    // The More tile: the boxes' height (a System row's boxes are one system's).
    readonly property real moreH: boxRow && srcCount > 0 && search ? boxH(search.currentGame(0)) : itemHeight
    property real moreFromX: 0                       // where the row was before it slid to the More tile
    // Leaving the row from the More tile (Up / Down): it slides back.
    onFocusChanged: if (!focus && onMore) { onMore = false; slideList(moreFromX); tileFocus(); }
    onHasMoreChanged: if (!hasMore) onMore = false
    // The slide (M08, M09): one contentX, the console's ease-out (about 38 %
    // of the way at 50 ms, 63 % at 100, 89 % at 200, 97 % at 300, settled by
    // about 450), the same both ways. Started again from wherever it is when
    // the direction changes mid-slide (no `from`: the current position).
    NumberAnimation { id: slideTo; target: collectionList; property: "contentX"; duration: animMs(575); easing.type: Easing.OutQuint }
    function slideList(x) {
        var maxX = collectionList.originX + Math.max(0, collectionList.contentWidth - collectionList.width);
        x = Math.max(collectionList.originX, Math.min(maxX, x));
        slideTo.stop(); slideTo.to = x; slideTo.start();
    }
    // Build 385: on the More tile the keys go to the tile itself (the
    // footer), not to the game under it. A game tile's A and its click are
    // the same signal (activated), so with the game holding the keys a click
    // on any game opened the More page. Now a game tile only hears A while a
    // game is focused, and its activated on the More tile is always a click.
    function tileFocus() {
        if (!collectionList.currentItem) return;
        if (collectionList.activeFocus) collectionList.currentItem.forceActiveFocus();
        else collectionList.currentItem.focus = true;      // (scoped: for when the row gets focus back)
    }
    function enterMore() {
        if (!hasMore || onMore) return;
        onMore = true; playNav();
        if (collectionList.activeFocus && collectionList.footerItem) collectionList.footerItem.forceActiveFocus();
        // (mid-slide back, the row's resting place is still moreFromX)
        if (!slideTo.running) moreFromX = collectionList.contentX;
        // exactly one pitch: the More tile and the gap before it
        slideList(moreFromX + moreW + homeGap);
    }
    function leaveMore(quiet) {
        if (!onMore) return;
        onMore = false; if (quiet !== true) playNav();
        tileFocus();
        slideList(moreFromX);
    }
    // A click (or hover) on a game while the More tile has focus: that game.
    function pickFromMore(i) {
        collectionList.currentIndex = i; collectionList.savedIndex = i;
        leaveMore(true);
        listHighlighted();
    }

    // ── HQ: fanart prefetch ─────────────────────────────────────────────
    // While this row has focus, quietly decode the previous and next games'
    // backgrounds into Qt's image cache, at exactly the size the Showcase
    // crossfade layers decode at (theme.fanartDecodeSize). When the cursor
    // moves, the incoming fanart is already decoded and the fade starts at
    // once instead of after a decode. Two hidden Images, never displayed.
    function neighbourBg(offset) {
        if (!search || !hqPrefetch || !collectionList.focus) return "";
        var i = collectionList.currentIndex + offset;
        if (i < 0 || i >= collectionList.count) return "";
        // Same resolver the crossfade uses, so a screenshot-fallback image is
        // prefetched too, and never a different file from the one shown.
        return fanartFor(search.currentGame(i));
    }
    Image { visible: false; asynchronous: true; cache: true
            sourceSize: fanartDecodeSize
            source: neighbourBg(-1) }
    Image { visible: false; asynchronous: true; cache: true
            sourceSize: fanartDecodeSize
            source: neighbourBg(+1) }
    // Set by the hosting screen ("showcasescreen", "gameviewscreen").
    property string ownScreen: ""
    // System badges on the tiles (Home rows: Settings › Home › System badges).
    property bool badges: false
    // Preview settings for this row, from its host: Home rows use Home's,
    // Game details' rows their own (Settings > Previews & sound).
    property bool previewOn:       settings.AllowThumbVideo === "Yes"
    property bool previewSound:    settings.AllowThumbVideoAudio !== "No"
    property bool hideLogoOnVideo: settings.HideLogo === "Yes"
    // Tile titles for this row (Home: the collection-rows setting).
    property string titleMode: gameTitleMode

    // A held Left/Right: the highlight skips its preview warm-up while this
    // holds (see ItemHighlight.racing). Released 200 ms after the last repeat.
    property bool held: false
    // PC: presses closer than 250 ms count too (fast tapping or a keyboard
    // with its own repeat), so the same light drawing applies while the
    // cursor races. Android: only the held repeat, as before.
    property double lastStepMs: 0
    function noteHeld(event) {
        var now = Date.now();
        if (event.isAutoRepeat || (onDesktop && now - lastStepMs < 250)) { held = true; heldRelease.restart(); }
        lastStepMs = now;
    }
    Timer { id: heldRelease; interval: 200; onTriggered: root.held = false }

    signal activate(int activeIndex)
    signal moreActivated                              // A on the More tile (build 382: its More page)
    signal activateSelected
    signal listHighlighted

    Text {
    id: collectiontitle

        text: collectionData.name
        font.family: subtitleFont.name
        font.pixelSize: fpx(18)
        font.bold: true
        // Over fanart / a custom image the text stays light; only when the
        // Light background itself is showing does it follow theme.text. On
        // Game details the rows sit on the page's own fade, so Light counts.
        color: (ownScreen === "gameviewscreen" ? whiteBackground : showcaseWhiteBackground) ? theme.text : "#ebebeb"
        opacity: root.focus ? 1 : 0.2
        // (Home's rows: over the tiles' left edge, the console's 105 px)
        anchors { left: parent.left; leftMargin: root.limited ? 0 : vpx(10) }

        // Shadow so the title stays legible over bright fanart. Only behind
        // light text: under black text (Light background) it smudged it.
        readonly property bool darkInk: ownScreen === "gameviewscreen" ? whiteBackground : showcaseWhiteBackground
        layer.enabled: !darkInk
        layer.effect: DropShadow {
            cached: true   // static: blur once, not every frame
            transparentBorder: true
            horizontalOffset: 0
            verticalOffset: vpx(1)
            radius: 7
            samples: 15
            color: Qt.rgba(0, 0, 0, 0.9)
        }
    }

    ListView {
    id: collectionList

        focus: root.focus
        anchors {
            top: collectiontitle.bottom; topMargin: root.limited ? cx(19) - root.boxPad : vpx(10)
            left: parent.left; leftMargin: -root.boxPad
            right: parent.right; rightMargin: -root.boxPad
            bottom: parent.bottom
        }
        spacing: root.homeGap - 2 * root.boxPad
        orientation: ListView.Horizontal
        preferredHighlightBegin: vpx(0)
        // Home's rows (build 381): to the edge, so the sixth game doesn't
        // move the row (the More tile keeps peeking in, the console's).
        preferredHighlightEnd: root.limited ? width : parent.width - vpx(60)   // (its own width: wider than the row on Box Art rows)
        highlightRangeMode: ListView.ApplyRange
        snapMode: ListView.SnapOneItem 
        highlightMoveDuration: animMs(100)
        highlight: highlightcomponent
        displayMarginEnd: itemWidth
        // (Home's rows: the first game stays drawn as the row slides to More)
        displayMarginBeginning: root.limited ? root.cx(400) : 0
        cacheBuffer: itemWidth * hqCacheTiles
        // Recycle tiles that scroll off instead of destroying them and
        // building new ones (ListView honours this; GridView doesn't).
        reuseItems: true
        keyNavigationWraps: !root.limited               // Home's rows stop at the ends (build 381)
        
        property int savedIndex: 0

        onFocusChanged: {
            if (focus) {
                currentIndex = savedIndex;
            } else {
                savedIndex = currentIndex;
                currentIndex = -1;
            }
        }

        currentIndex: focus ? savedIndex : -1
        Component.onCompleted: positionViewAtIndex(savedIndex, ListView.Visible)

        // Home's rows: the first homeLimit games only (rows by index; the
        // tiles read their game from the list, as the rest of Home does).
        model: root.limited ? Math.min(root.srcCount, root.homeLimit) : (search.games ? search.games : api.allGames)
        // Same pairing the grids use: the box-art tile for Box Art rows, the
        // dynamic tile otherwise. Both wire the same highlight/activate logic.
        delegate: root.boxArt ? boxArtDelegate : dynamicDelegate

        Component {
        id: dynamicDelegate
            DynamicGridItem {
                selected: ListView.isCurrentItem && collectionList.focus && !root.onMore
                gameData: root.limited ? (root.search ? root.search.currentGame(index) : null) : modelData
                ListView.onReused: resetForReuse()
                systemBadge: (root.badges && gameData) ? systemBadgeSource(gameData) : ""
                systemLogo: (root.badges && gameData) ? tileSystemLogo(gameData) : ""
                systemName: (root.badges && gameData) ? systemShortOf(gameData) : ""
                playVideo: root.previewOn && gameData ? gameData.assets.videoList.length > 0 : false
                hideLogoOnVideo: root.hideLogoOnVideo
                titleMode: root.titleMode
                // While Left/Right is held: no tile animations, and art only
                // for tiles that keep their game a moment (raceArtMs).
                reduceMotion: root.held
                deferArt: root.held
                width: itemWidth
                height: itemHeight
                // Home's rows (build 383): one size, focused or not.
                scale: root.limited ? 1 : (selected ? 1 : hqRestScale)
                // Same relay the highlight gets, so the tile knows when its
                // preview has actually been torn down and restores its art.
                ownScreen: root.ownScreen

                onHighlighted: {
                    if (root.onMore) { root.pickFromMore(index); return; }
                    collectionList.savedIndex = index;
                    collectionList.currentIndex = index;
                    listHighlighted();
                }
                onActivated: {
                    if (root.onMore) { root.pickFromMore(index); return; }   // (build 385: only a click gets here on More)
                    if (selected) {
                        activateSelected();
                        root.openTile(search.currentGame(currentIndex));
                    } else {
                        activate(index);
                        collectionList.currentIndex = index;
                    }
                }
            }
        }
        Component {
        id: boxArtDelegate
            BoxArtGridItem {
                selected: ListView.isCurrentItem && collectionList.focus && !root.onMore
                ListView.onReused: resetForReuse()
                titleMode: root.titleMode
                reduceMotion: root.held
                deferArt: root.held
                // Unlike the dynamic tile, this one has no default for gameData —
                // without it the art has no game to draw (the title still showed,
                // as it reads modelData directly).
                gameData: root.limited ? (root.search ? root.search.currentGame(index) : null) : modelData
                // (Build 465) On Home each box is its system's box shape
                // (sysbadges.js boxRatio), the art filling it. (Build 480)
                // Width-led: never wider than a Square tile, the height
                // following (boxW / boxH), top-aligned in the row.
                width: (root.boxRow ? root.boxW(gameData) : itemWidth) + 2 * root.boxPad
                height: (root.boxRow ? root.boxH(gameData) : itemHeight) + 2 * root.boxPad
                fillArt: root.limited
                scale: root.limited ? 1 : (selected ? 1.1 : 1)   // (build 383: Home's rows don't grow)
                artStyle: root.boxStyle

                onHighlighted: {
                    if (root.onMore) { root.pickFromMore(index); return; }
                    collectionList.savedIndex = index;
                    collectionList.currentIndex = index;
                    listHighlighted();
                }
                onActivate: {
                    if (root.onMore) { root.pickFromMore(index); return; }
                    if (selected) {
                        activateSelected();
                        root.openTile(search.currentGame(currentIndex));
                    } else {
                        activate(index);
                        collectionList.currentIndex = index;
                    }
                }
            }
        }

        Component {
        id: highlightcomponent

            ItemHighlight {
                width: collectionList.cellWidth
                height: collectionList.cellHeight
                game: search ? search.currentGame(collectionList.currentIndex) : ""
                selected: collectionList.focus && !root.onMore
                visible: !root.onMore
                boxArt: root.boxArt          // no video preview on box-art rows
                // Relayed from whichever screen owns this row, so a preview
                // stops when THAT screen is left — the Showcase and GameView
                // both use this component and must not keep each other alive.
                ownScreen: root.ownScreen
                racing: root.held
                playVideo: root.previewOn && !root.boxArt
                allowAudio: root.previewSound
            }
        }

        Keys.onLeftPressed: {
            if (root.onMore) { root.leaveMore(); return; }
            if (root.limited && currentIndex <= 0) return;           // no wrap on Home
            playNav(); noteHeld(event);
            collectionList.decrementCurrentIndex();
        }
        Keys.onRightPressed: {
            if (root.onMore) return;
            if (root.limited && currentIndex >= count - 1) { root.enterMore(); return; }
            playNav(); noteHeld(event);
            collectionList.incrementCurrentIndex();
        }
        Keys.onPressed: {
            // A on the More tile: the collection's More page (build 382).
            if (root.onMore && api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; root.moreActivated(); }
        }

        // ── The More tile (Home, build 381; redone build 383) ─────────────
        footer: root.hasMore ? moreComponent : null
        Component {
        id: moreComponent
            Item {
            id: more
                readonly property bool hot: root.onMore && collectionList.focus
                readonly property bool lightBg: root.ownScreen === "gameviewscreen" ? whiteBackground : showcaseWhiteBackground
                // (a little slack past the tile, so the slide's one pitch is
                // never cut short by the end of the list, e.g. on Wide rows)
                width: root.homeGap - root.boxPad + root.moreW + root.cx(40); height: root.itemHeight + 2 * root.boxPad
                // Only while the row has focus (M01: no peek otherwise).
                visible: collectionList.focus
                Rectangle {
                id: morePlate
                    x: root.homeGap - root.boxPad; y: root.boxPad
                    width: root.moreW; height: root.moreH          // (build 480: the boxes' height on a Box art row)
                    radius: vpx(6)                                   // the game tiles' artRadius
                    color: more.lightBg ? "#A5A5A5" : "#2F2F2F"
                    readonly property color ink: more.lightBg ? "#1A1A1A" : "#FFFFFF"
                    // The title bar (M10), with focus only: square on top,
                    // the plate's rounding below.
                    Rectangle {
                    id: moreBar
                        visible: more.hot
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: root.cx(51)
                        radius: morePlate.radius
                        color: more.lightBg ? "#8C8C8C" : "#0F0F0F"
                        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top }
                                    height: parent.radius; color: parent.color }
                        Text {
                            anchors { left: parent.left; leftMargin: root.cx(12); right: parent.right; rightMargin: root.cx(12); verticalCenter: parent.verticalCenter }
                            elide: Text.ElideRight
                            text: "Show more"
                            color: morePlate.ink; font.family: bodyFont.name; font.pixelSize: fpx(14)
                        }
                    }
                    // The dot grid: 19 px centred in the 76 px that peek in;
                    // 28 px centred over the title bar once it has focus.
                    // (dot_grid.svg's dots fill 15.2 of its 24: the box is
                    // sized so the dots come out at those sizes)
                    Image {
                        width: Math.round((more.hot ? root.cx(28) : root.cx(19)) * 24 / 15.2); height: width
                        x: more.hot ? (parent.width - width) / 2 : (root.cx(76) - width) / 2
                        y: ((more.hot ? parent.height - moreBar.height : parent.height) - height) / 2
                        source: "../assets/images/fluent/dot_grid.svg"
                        sourceSize: Qt.size(Math.ceil(root.cx(45) * 2), Math.ceil(root.cx(45) * 2))
                        smooth: true
                        layer.enabled: true
                        layer.effect: ColorOverlay { color: morePlate.ink }
                    }
                    MouseArea {
                        anchors.fill: parent
                        // Build 385: the first click opens the More page (moving onto
                        // the tile slid it out from under the pointer, so a second
                        // click missed). B comes back onto the More tile.
                        onClicked: { if (!more.hot) { root.listHighlighted(); root.enterMore(); } root.moreActivated(); }
                    }
                }
                // The game tiles' focus ring, outside the plate (anchors.fill:
                // the frame reaches past it by its own margins).
                FocusFrame {
                    anchors.fill: morePlate
                    visible: more.hot
                    artRadius: morePlate.radius
                }
            }
        }
    }

}