// XBSX-Experience – a grid of game tiles built as a ListView of ROWS.
//
// Why not a GridView: in Qt 5.15 GridView never recycles its delegates.
// Its removeItem() releases every tile that scrolls out with NotReusable
// (qquickgridview.cpp), whatever `reuseItems` says, so a held D-pad builds
// and destroys a full row of tiles on every step — a tile is several
// Images, Texts, Loaders and a shader, and the destroyed ones pile up as
// garbage until the JS engine stops to collect it. That is the scrolling
// that got slower the longer the key was held. ListView DOES recycle: a
// row that scrolls out is handed back in at the other edge with a new
// index, and its tiles only rebind.
//
// The host sees a flat grid: `currentIndex` and `count` are GAME indices,
// exactly as GridView gave them, so the letter jumps, the wheel, the
// restore and the key handlers are unchanged. The host supplies:
//   model      the games model (its count is used; `0` for none)
//   resolve    function(i) -> game, for the tile at flat index i
//   tile       the tile Component. It is created inside a row by a
//              Repeater, so `index` is its COLUMN and `parent` the row
//              (parent.rowIndex). The host binds gameData from
//              gameAt(flatIndex) and `selected` from currentIndex.
//   highlightItem  the ItemHighlight Component; this positions it over the
//              current cell (y by the ListView, x by the column).
import QtQuick 2.15

Item {
id: grid

    property var model: null
    property var resolve: null
    property Component tile: null
    property Component highlightItem: null
    property int columns: 4
    property real cellWidth: columns > 0 ? width / columns : width
    property real cellHeight: cellWidth
    // Space under the art inside each cell (box-art titles); the highlight
    // and the tiles are cellHeight minus this.
    property real titleMargin: 0
    property int highlightMoveDuration: 200
    property real cacheBuffer: 0
    // (Build 373) A strip at the foot the rows may run under (the hints sit
    // there) but the focused row keeps clear of: the last row scrolls up
    // past it. 0: as before.
    property real bottomReserve: 0
    property int populateDuration: 200
    property int populateEasing: Easing.Linear

    // Flat game index, as a GridView's currentIndex. Plain (not readonly):
    // the host both binds it and assigns it, as it did with the GridView.
    property int currentIndex: -1
    readonly property int count: (model && model.count !== undefined) ? model.count : 0
    // Cells after the games that aren't games (the Games page's "+"): drawn
    // by extraTile at flat index count, count + 1, ... The cursor can stand
    // on them (navCount); gameAt() gives null there.
    property int extraCells: 0
    property Component extraTile: null
    readonly property int navCount: count + extraCells
    readonly property int rows: columns > 0 ? Math.ceil(navCount / columns) : 0
    readonly property int currentRow: currentIndex < 0 ? -1 : Math.floor(currentIndex / columns)
    readonly property int currentColumn: currentIndex < 0 ? 0 : currentIndex % columns

    // Bumped whenever the model's ORDER may have changed without its count
    // (a re-sort, a filter, a scope swap to a same-sized system). Every
    // tile's gameAt() reads it, so they all re-resolve.
    property int epoch: 0
    function gameAt(i) {
        var e = epoch;   // dependency
        if (!resolve || i < 0 || i >= count) return null;
        return resolve(i);
    }
    onModelChanged: { epoch++; syncRows(); }
    onResolveChanged: epoch++
    Connections {
        target: (grid.model && typeof grid.model === "object") ? grid.model : null
        ignoreUnknownSignals: true
        onLayoutChanged: grid.epoch++
        onModelReset:    grid.epoch++
        onRowsInserted:  grid.epoch++
        onRowsRemoved:   grid.epoch++
        onRowsMoved:     grid.epoch++
    }

    // The rows themselves: a ListModel kept at `rows` entries, grown and
    // shrunk in place. An integer model would do, but every change to an
    // integer model is a NEW model to the view: it tears every row down,
    // rebuilds, resets its current index and scroll position and replays the
    // populate fade — on every keystroke of a name filter. A ListModel's
    // inserts and removals are incremental, and rows that leave go to the
    // recycle pool and come straight back.
    ListModel { id: rowModel }
    function syncRows() {
        var want = model ? rows : 0;
        var have = rowModel.count;
        if (want > have) { for (var i = have; i < want; i++) rowModel.append({ r: i }); }
        else if (want < have) rowModel.remove(want, have - want);
        // The view may have moved its own current index while rows came and
        // went (or reset it); put it back on the current game's row.
        syncCurrent();
    }
    onRowsChanged: syncRows()
    Component.onCompleted: syncRows()
    // Imperative, not a binding: the view writes its own currentIndex from
    // C++ on resets and removals, which leaves a binding stale.
    function syncCurrent() { if (list.currentIndex !== currentRow) list.currentIndex = currentRow; }
    onCurrentRowChanged: syncCurrent()

    function forceLayout() { list.forceLayout(); }
    // True while a swipe is scrolling the rows (build 385).
    readonly property bool moving: list.moving
    // After a swipe comes to rest (build 385): if the focused row went out
    // of view, focus moves to the nearest row that's fully in view (same
    // column), so the D-pad carries on from what's on screen and the range
    // mode has nothing to scroll back.
    function focusInView() {
        if (currentIndex < 0 || columns <= 0 || rows <= 0) return;
        var top = list.contentY, bottom = list.contentY + list.height - bottomReserve;
        var y = currentRow * cellHeight;
        if (y >= top - 1 && y + cellHeight <= bottom + 1) return;
        var r = y < top ? Math.ceil((top - 1) / cellHeight) : Math.floor((bottom + 1) / cellHeight) - 1;
        r = Math.max(0, Math.min(rows - 1, r));
        currentIndex = Math.min(navCount - 1, r * columns + currentColumn);
    }
    // Scrolls so the current row sits at the top of the view (used after a
    // restore, where the range mode alone can leave it anywhere in range).
    function positionAtCurrent(mode) {
        if (currentRow >= 0) list.positionViewAtIndex(currentRow, mode === undefined ? ListView.Contain : mode);
    }

    ListView {
    id: list
        anchors.fill: parent
        model: rowModel
        orientation: ListView.Vertical
        // Build 385: a swipe scrolls the rows (normal flick speed); taps
        // still reach the tiles. Focus follows when it comes to rest.
        interactive: true
        onMovementEnded: grid.focusInView()
        keyNavigationEnabled: false
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: grid.cacheBuffer
        reuseItems: true

        highlightFollowsCurrentItem: true
        highlightMoveDuration: grid.highlightMoveDuration
        highlightMoveVelocity: -1
        highlightResizeDuration: 0
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: 0
        preferredHighlightEnd: height - grid.bottomReserve
        bottomMargin: grid.bottomReserve

        populate: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1.0
                              duration: grid.populateDuration; easing.type: grid.populateEasing }
        }

        // The highlight spans the row; the host's item sits at the column.
        // Under the tiles, as the GridView's was: the tile fades its own art
        // to reveal the preview playing in the highlight beneath it.
        highlight: Item {
            width: list.width
            height: grid.cellHeight
            z: 0
            Loader {
                sourceComponent: grid.highlightItem
                x: grid.currentColumn * grid.cellWidth
                Behavior on x { NumberAnimation { duration: grid.highlightMoveDuration } }
            }
        }

        delegate: Item {
        id: row
            readonly property int rowIndex: index
            // Inside the visible area (not a look-ahead row in the cache
            // buffer). Tiles use it to take art mid-race only where it's seen.
            readonly property bool onScreen: y + height > list.contentY && y < list.contentY + list.height
            width: list.width
            height: grid.cellHeight
            // A selected tile pops above its row-mates by its own z, but its
            // frame and glow also reach into the rows above and below, so
            // the current row sits above the others.
            z: rowIndex === grid.currentRow ? 2 : 1
            // Recycled: the tiles already follow their new games through
            // gameData; this is for whatever else a tile resets (its art's
            // opacity after a preview, say).
            ListView.onReused: {
                for (var i = 0; i < row.children.length; i++) {
                    var c = row.children[i];
                    if (c && typeof c.resetForReuse === "function") c.resetForReuse();
                }
            }
            Repeater {
                model: grid.columns
                delegate: grid.tile
            }
            // The extra cell, on the row it falls in (one Loader per row,
            // inactive everywhere else).
            Loader {
                readonly property int flatIndex: grid.count
                active: grid.extraCells > 0 && grid.extraTile !== null && grid.columns > 0
                        && row.rowIndex === Math.floor(grid.count / grid.columns)
                x: (grid.count % Math.max(1, grid.columns)) * grid.cellWidth
                width: grid.cellWidth; height: grid.cellHeight - grid.titleMargin
                sourceComponent: grid.extraTile
            }
        }
    }
}
