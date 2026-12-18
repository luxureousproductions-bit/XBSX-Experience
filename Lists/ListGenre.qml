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

Item {
id: root

    // (Build 454) A plain array, like the Publisher and Developer rows: the
    // visible games of one main genre (Utils.homeGroups: "Action /
    // Platformer" counts as Action), best rated first, at most `max`. It
    // used to be an ExpressionFilter over every game in the library. Built
    // only when the genre or the hides change, never on focus, scroll or draw.
    property var games: []
    function currentGame(index) { return (index >= 0 && index < games.length) ? games[index] : null; }
    property int max: 50

    property string genre: ""                  // the row's title: the genre's most common spelling
    property var rows: []                      // the genre's api.allGames rows
    property bool omitApplication: true
    property bool omitEmulator: true
    // Titles Home should hide (theme.qml homeHideTitles) and api.allGames
    // rows to skip (homeHideRows: library hides, Hide system apps).
    property var hideTitles: ({})
    property var hideRows: ({})

    function rebuild() {
        var out = [], rs = rows || [], all = api.allGames;
        for (var i = 0; i < rs.length; i++) {
            if (hideRows[rs[i]] === true) continue;
            var g = all.get(rs[i]);
            if (!g || hideTitles[g.title] === true) continue;
            if (omitApplication || omitEmulator) {
                var gl = g.genreList, skip = false;
                for (var j = 0; j < gl.length; j++) {
                    var l = gl[j].toLowerCase();
                    if ((omitApplication && l === "application") || (omitEmulator && l === "emulator")) { skip = true; break; }
                }
                if (skip) continue;
            }
            out.push(g);
        }
        out.sort(function(a, b) { return (b.rating || 0) - (a.rating || 0); });
        games = genre !== "" ? out.slice(0, max) : [];
    }
    onRowsChanged: rebuild()
    onGenreChanged: rebuild()
    onHideRowsChanged: rebuild()
    onHideTitlesChanged: rebuild()
    onMaxChanged: rebuild()

    property var collection: {
        return {
            name:       "Top " + genre + " Games",
            shortName:  genre + "games",
            games:      games
        }
    }
}
