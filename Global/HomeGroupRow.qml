// XBSX-Experience – HomeGroupRow.qml
// One group on Home (theme.qml homeGroups[slot]): its name, then its games
// as square tiles, the way the console shows a pinned group. An empty slot
// is disabled and 0 high. "fav" reads the Favorites list the Home rows
// already keep (favList); any other group its ids (ListIds).
// Lives in Home's row list, so it wires itself to that list the way the
// collection rows there do (mainList, highlightedGame, the stored indices).
import QtQuick 2.15
import QtQml.Models 2.15
import "../Lists"

HorizontalCollection {
id: row

    property int slot: 0
    readonly property string key: { var e = homeEpoch; return homeGroups[slot] || ""; }
    property bool selected: ListView.isCurrentItem
    readonly property int myIndex: ObjectModel.index
    property var favList: null

    ListIds {
    id: ids
        ids: row.key !== "" && row.key !== "fav" ? homeGroupIds(row.key) : []
        max: 10
        hideRows: homeHideRows
        title: row.key !== "" ? homeGroupName(row.key) : ""
    }

    ownScreen: "showcasescreen"
    badges: homeBadges
    // Not `visible: enabled`: Pegasus disables the theme while its menu is
    // open, and the inherited enabled=false would collapse the row.
    readonly property bool hasKey: key !== ""
    enabled: hasKey
    visible: hasKey
    readonly property real tileW: (homeContentW - vpx(5) * 5) / 6.3
    itemWidth: tileW
    itemHeight: tileW
    height: hasKey ? itemHeight + vpx(40) + globalMargin : 0
    title: key !== "" ? homeGroupName(key) : ""
    search: key === "fav" ? favList : ids
    focus: selected
    width: homeContentW + vpx(16)
    x: homeMargin - vpx(8)

    savedIndex: (storedHomePrimaryIndex === myIndex) ? storedHomeSecondaryIndex : 0
    onActivateSelected: storedHomeSecondaryIndex = currentIndex
    onActivate: { if (!selected) mainList.currentIndex = myIndex; }
    onListHighlighted: mainList.currentIndex = myIndex      // (the tile played the click: hoverSelect)
    onCurrentIndexChanged: { if (selected) highlightedGame = search ? search.currentGame(currentIndex) : null; }
    onSelectedChanged: { if (selected) { sysTileBgActive = false; highlightedGame = search ? search.currentGame(currentIndex) : null; } }
}
