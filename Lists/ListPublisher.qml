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

    // (Build 453) A plain array, like ListRecommended: the visible games of
    // one name group (Utils.homeGroups, picked by the Showcase), best rated
    // first, at most `max`. It used to be a RegExpFilter over every game in
    // the library. Built only when the group or the hides change, never on
    // focus, scroll or draw.
    property var games: []
    function currentGame(index) { return (index >= 0 && index < games.length) ? games[index] : null; }
    property int max: 50

    property string publisher: ""                // the row's title: the group's most common spelling
    property var rows: []                      // the group's api.allGames rows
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
        games = publisher !== "" ? out.slice(0, max) : [];
    }
    onRowsChanged: rebuild()
    onPublisherChanged: rebuild()
    onHideRowsChanged: rebuild()
    onHideTitlesChanged: rebuild()
    onMaxChanged: rebuild()

    property var collection: {
        return {
            name:       "Top Games by " + publisher,
            shortName:  "publisher",
            games:      games
        }
    }
}
