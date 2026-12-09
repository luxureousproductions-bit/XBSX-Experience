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

    // ── Home's collection rows (build 381) ───────────────────────────────
    // homeLimit > 0: the row shows only its first homeLimit games, doesn't
    // wrap, and when the collection has more a More tile follows them (the
    // console's: R04, R05): a tall, narrow tile peeking in at the right edge
    // with a dot grid; Right from the last game moves onto it and the row
    // slides it fully in ("Show more", the focus outline). The More page is
    // a later build: for now it says Coming soon and A does nothing.
    // 0 (any other host): the row as it always was.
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
    property bool onMore: false
    readonly property real moreW: Math.min(itemWidth, Math.round(itemHeight * 0.66))
    property real moreFromX: 0                       // where the row was before it slid to the More tile
    // Leaving the row from the More tile (Up / Down): it slides back.
    onFocusChanged: if (!focus && onMore) { onMore = false; slideList(moreFromX); }
    onHasMoreChanged: if (!hasMore) onMore = false
    NumberAnimation { id: slideTo; target: collectionList; property: "contentX"; duration: animMs(150); easing.type: Easing.OutCubic }
    function slideList(x) {
        var maxX = collectionList.originX + Math.max(0, collectionList.contentWidth - collectionList.width);
        x = Math.max(collectionList.originX, Math.min(maxX, x));
        slideTo.stop(); slideTo.to = x; slideTo.start();
    }
    function enterMore() {
        if (!hasMore || onMore) return;
        onMore = true; playNav();
        moreFromX = collectionList.contentX;
        var f = collectionList.footerItem;
        if (f) slideList(f.x + f.width - collectionList.width + vpx(8));
    }
    function leaveMore() {
        if (!onMore) return;
        onMore = false; playNav();
        slideList(moreFromX);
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
        anchors { left: parent.left; leftMargin: vpx(10) }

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
            top: collectiontitle.bottom; topMargin: vpx(10)
            left: parent.left; 
            right: parent.right;
            bottom: parent.bottom
        }
        spacing: root.homeGap
        orientation: ListView.Horizontal
        preferredHighlightBegin: vpx(0)
        // Home's rows (build 381): to the edge, so the sixth game doesn't
        // move the row (the More tile keeps peeking in, the console's).
        preferredHighlightEnd: root.limited ? parent.width : parent.width - vpx(60)
        highlightRangeMode: ListView.ApplyRange
        snapMode: ListView.SnapOneItem 
        highlightMoveDuration: animMs(100)
        highlight: highlightcomponent
        displayMarginEnd: itemWidth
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
                // Same relay the highlight gets, so the tile knows when its
                // preview has actually been torn down and restores its art.
                ownScreen: root.ownScreen

                onHighlighted: {
                    collectionList.savedIndex = index;
                    collectionList.currentIndex = index;
                    listHighlighted();
                }
                onActivated: {
                    if (selected) {
                        activateSelected();
                        openGame(search.currentGame(currentIndex));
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
                width: itemWidth
                height: itemHeight
                artStyle: root.boxStyle

                onHighlighted: {
                    collectionList.savedIndex = index;
                    collectionList.currentIndex = index;
                    listHighlighted();
                }
                onActivate: {
                    if (selected) {
                        activateSelected();
                        openGame(search.currentGame(currentIndex));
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
            // A on the More tile: Coming soon (the More page is a later build).
            if (root.onMore && api.keys.isAccept(event) && !event.isAutoRepeat) event.accepted = true;
        }

        // ── The More tile (Home, build 381) ──────────────────────────────
        footer: root.hasMore ? moreComponent : null
        Component {
        id: moreComponent
            Item {
            id: more
                readonly property bool hot: root.onMore && collectionList.focus
                width: root.moreW + root.homeGap; height: root.itemHeight
                Rectangle {
                id: morePlate
                    x: root.homeGap; width: root.moreW; height: parent.height
                    radius: vpx(4)
                    // At rest the size the tiles rest at (hqRestScale), full size focused.
                    scale: more.hot ? 1 : hqRestScale
                    Behavior on scale { NumberAnimation { duration: animMs(100) } }
                    color: (root.ownScreen === "gameviewscreen" ? whiteBackground : showcaseWhiteBackground)
                           ? (more.hot ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.75))
                           : (more.hot ? "#474747" : Qt.rgba(0.2, 0.2, 0.2, 0.85))
                    readonly property color ink: (root.ownScreen === "gameviewscreen" ? whiteBackground : showcaseWhiteBackground) ? "#1A1A1A" : "#FFFFFF"
                    // The dot grid: near the left edge while it only peeks in,
                    // centred once it has focus.
                    Image {
                        width: vpx(18); height: width
                        x: more.hot ? (parent.width - width) / 2 : vpx(14)
                        anchors.verticalCenter: parent.verticalCenter
                        source: "../assets/images/fluent/dot_grid.svg"
                        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                        smooth: true
                        layer.enabled: true
                        layer.effect: ColorOverlay { color: morePlate.ink }
                    }
                    Text {
                        visible: more.hot
                        anchors { left: parent.left; leftMargin: vpx(10); right: parent.right; rightMargin: vpx(10); bottom: parent.bottom; bottomMargin: vpx(10) }
                        elide: Text.ElideRight
                        text: "Show more"
                        color: morePlate.ink; font.family: bodyFont.name; font.pixelSize: fpx(14)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.listHighlighted(); root.enterMore(); }
                    }
                }
                // The tiles' focus outline.
                FocusFrame {
                    x: morePlate.x; width: morePlate.width; height: morePlate.height
                    visible: more.hot
                    artRadius: morePlate.radius
                }
                // Coming soon (the More page is a later build).
                Rectangle {
                    visible: more.hot
                    anchors { horizontalCenter: morePlate.horizontalCenter; bottom: morePlate.top; bottomMargin: vpx(8) }
                    width: moreSoon.implicitWidth + vpx(16); height: moreSoon.implicitHeight + vpx(8)
                    radius: vpx(3)
                    color: "#1E1E1E"; border.width: Math.max(1, Math.round(vpx(1))); border.color: "#FFFFFF"
                    z: 6
                    Text { id: moreSoon; anchors.centerIn: parent; text: "Coming soon"; color: "#FFFFFF"; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                }
            }
        }
    }

}