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
import SortFilterProxyModel 0.2

Item {
id: root
    
    readonly property alias games: gamesFiltered
    function currentGame(index) { return api.allGames.get(lastplayedFavorites.mapToSource(index)) }
    property int max: lastplayedFavorites.count
    property var hideRows: ({})
    readonly property bool hasHideRows: Object.keys(hideRows).length > 0

    SortFilterProxyModel {
    id: lastplayedFavorites

        sourceModel: homeDataReady ? api.allGames : null   // theme.qml homeDataReady
        filters: [
            ValueFilter { roleName: "favorite"; value: true },
            // The same rows the other Home rows leave out (hidden, duplicate imports).
            ExpressionFilter { enabled: root.hasHideRows; expression: root.hideRows[index] !== true }
        ]
        sorters: RoleSorter { roleName: "lastPlayed"; sortOrder: Qt.DescendingOrder; }
    }

    SortFilterProxyModel {
    id: gamesFiltered

        sourceModel: lastplayedFavorites
        filters: IndexFilter { maximumIndex: max - 1}
    }

    property var collection: {
        return {
            name:       "My Favorites",
            shortName:  "favorites",
            games:      gamesFiltered
        }
    }
}
