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

    // (Build 455) Under `minimum` played games (Home sets 10), games is an
    // array: the played games first, in their order, then `fill` games
    // (Recommended's) until there are `minimum`; with none, the fill alone,
    // titled Picked For You. Built when the count settles, the fill or the
    // pick changes, and on Home refresh (rebuildFill); never on focus or
    // scroll. minimum 0 (the default) is the plain model.
    readonly property var games: filled !== null ? filled : gamesFiltered
    function currentGame(index) {
        if (filled !== null) return (index >= 0 && index < filled.length) ? filled[index] : null;
        return api.allGames.get(mostPlayedGames.mapToSource(index));
    }
    property int max: mostPlayedGames.count
    // Off while no Home row uses it: no filtering of the library at all.
    property bool active: true
    property int minimum: 0
    property var fill: []
    property var filled: null
    property int realShown: 0
    readonly property int realCount: Math.min(mostPlayedGames.count, max)
    function isFill(index) { return filled !== null && index >= realShown; }
    function rebuildFill() {
        if (minimum <= 0 || !active) { filled = null; return; }
        var n = realCount;
        if (n >= minimum) { filled = null; realShown = n; return; }
        var arr = [], i;
        for (i = 0; i < n; i++) { var g = api.allGames.get(mostPlayedGames.mapToSource(i)); if (g) arr.push(g); }
        realShown = arr.length;
        var f = fill || [];
        for (i = 0; i < f.length && arr.length < minimum; i++) if (f[i] && arr.indexOf(f[i]) < 0) arr.push(f[i]);
        filled = arr;
    }
    onRealCountChanged: Qt.callLater(rebuildFill)
    onFillChanged: Qt.callLater(rebuildFill)
    onMinimumChanged: Qt.callLater(rebuildFill)
    onActiveChanged: Qt.callLater(rebuildFill)

    property bool omitApplication: true
    property bool omitEmulator: true
    // Titles Home should hide, already combined by the theme for the
    // current Hide apps / Hide emulators options (theme.qml homeHideTitles).
    // One property, so a change re-filters the row once; it only changes
    // when its contents do. Genre tags are still checked below.
    property var hideTitles: ({})
    // api.allGames rows to skip outright (theme.qml libraryHideRows):
    // duplicate Pegasus imports, plus anything hidden from the library.
    property var hideRows: ({})

    SortFilterProxyModel {
    id: mostPlayedGames

        sourceModel: (homeDataReady && root.active) ? api.allGames : null   // theme.qml homeDataReady
        // Primary: total time played (seconds), most first.
        // Tie-break: number of launches, most first (covers games with equal or
        // zero playTime so they still order sensibly).
        // "Most played" means most OFTEN: launches first, hours only to break
        // ties. It used to be the other way round, so one long session beat a
        // game you kept coming back to — and play time is fragile anyway (an
        // emulator left open counts as play).
        sorters: [
            RoleSorter { roleName: "playCount"; sortOrder: Qt.DescendingOrder },
            RoleSorter { roleName: "playTime";  sortOrder: Qt.DescendingOrder }
        ]
        filters: ExpressionFilter {
            expression: {
                // Only games actually played. Without this every unplayed game
                // passed too and padded the row with titles sorted by nothing.
                if (!(model.playCount > 0)) return false;
                if (root.hideRows[index] === true) return false;
                if (root.hideTitles[model.title] === true) return false;
                if (!root.omitApplication && !root.omitEmulator) return true;   // no genre walk needed
                var genres = model.genreList;
                for (var i = 0; i < genres.length; i++) {
                    var g = genres[i].toLowerCase();
                    if (root.omitApplication && g === "application") return false;
                    if (root.omitEmulator && g === "emulator") return false;
                }
                return true;
            }
        }
    }

    SortFilterProxyModel {
    id: gamesFiltered

        sourceModel: mostPlayedGames
        filters: IndexFilter { maximumIndex: max - 1 }
    }

    property var collection: {
        return {
            name:       (filled !== null && realShown === 0) ? "Picked For You" : "Most Popular",
            shortName:  "mostplayed",
            games:      gamesFiltered
        }
    }
}
