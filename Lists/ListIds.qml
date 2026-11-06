// XBSX-Experience – ListIds.qml
// The games of a list of game ids (shelfId: "system|path|title"), for a
// group row on Home. Found cheaply: a title pattern in C++ picks the few
// candidates, then the exact id check runs on those alone. Shown A–Z.
import QtQuick 2.15
import SortFilterProxyModel 0.2

Item {
id: root

    property var ids: []
    property int max: 10
    property var hideRows: ({})
    property string title: ""

    readonly property alias games: capped
    function currentGame(index) { return api.allGames.get(cand.mapToSource(exact.mapToSource(capped.mapToSource(index)))); }

    readonly property var idSet: { var m = {}; for (var i = 0; i < ids.length; i++) m[ids[i]] = true; return m; }
    readonly property string pattern: {
        var t = [];
        for (var i = 0; i < ids.length; i++) {
            var id = ids[i], j = id.lastIndexOf("|");
            if (j >= 0 && j < id.length - 1) t.push(id.substring(j + 1).replace(/[.*+?^${}()|[\]\\]/g, "\\$&"));
        }
        return t.length ? "^(" + t.join("|") + ")$" : "^$";
    }

    SortFilterProxyModel {
    id: cand
        sourceModel: homeDataReady ? api.allGames : null
        filters: RegExpFilter { roleName: "title"; pattern: root.pattern; caseSensitivity: Qt.CaseSensitive }
        sorters: RoleSorter { roleName: "sortBy" }
    }
    SortFilterProxyModel {
    id: exact
        sourceModel: cand
        filters: ExpressionFilter {
            expression: {
                var set = root.idSet, hr = root.hideRows;
                var row = cand.mapToSource(index);
                if (hr[row] === true) return false;
                var g = api.allGames.get(row);
                return !!g && set[shelfId(g)] === true;
            }
        }
    }
    SortFilterProxyModel {
    id: capped
        sourceModel: exact
        filters: IndexFilter { maximumIndex: root.max - 1 }
    }

    property var collection: ({ name: root.title, shortName: "group", games: capped })
}
