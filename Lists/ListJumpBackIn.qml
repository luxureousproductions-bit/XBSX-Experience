// XBSX-Experience – ListJumpBackIn.qml
// Home's top row, as on the console: the last played games, newest first.
// Pinned games (theme.qml homePins) come first on the row itself, so they're
// left out here; so are games taken off the row ("Remove from this list",
// homeHidden) and, with the option off, apps.
//
// Cheap on purpose: the played games are picked in C++ (playCount), sorted
// in C++ (lastPlayed), and only those few hundred rows see the JavaScript
// check. An ExpressionFilter runs on EVERY row of its model, so it never
// sits on api.allGames here.
import QtQuick 2.15
import SortFilterProxyModel 0.2

Item {
id: root

    property alias games: capped
    property int max: 9
    property var hideRows: ({})       // theme.qml homeHideRows
    property var excludeIds: ({})     // pinned + hidden game ids
    property bool showApps: true

    function currentGame(index) { return api.allGames.get(played.mapToSource(exact.mapToSource(capped.mapToSource(index)))); }

    SortFilterProxyModel {
    id: played
        sourceModel: homeDataReady ? api.allGames : null
        filters: RangeFilter { roleName: "playCount"; minimumValue: 1 }
        sorters: RoleSorter { roleName: "lastPlayed"; sortOrder: Qt.DescendingOrder }
    }
    SortFilterProxyModel {
    id: exact
        sourceModel: played
        filters: ExpressionFilter {
            expression: {
                var hr = root.hideRows, ex = root.excludeIds, apps = root.showApps;
                var row = played.mapToSource(index);
                if (hr[row] === true) return false;
                var g = api.allGames.get(row);
                if (!g) return false;
                if (ex[shelfId(g)] === true) return false;
                if (!apps && isAppEntry(g)) return false;
                return true;
            }
        }
    }
    SortFilterProxyModel {
    id: capped
        sourceModel: exact
        filters: IndexFilter { maximumIndex: root.max - 1 }
    }

    property var collection: ({ name: "Jump back in", shortName: "jumpbackin", games: capped })
}
