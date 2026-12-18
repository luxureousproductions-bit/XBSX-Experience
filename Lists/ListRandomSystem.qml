// Copyright (C) 2026 Esteban / XBSX-Experience
//
// "Play Something New For <System>": picks one system at random, then a
// handful of its games at random — Recommended, but scoped to a single
// collection. Built the same way as ListRecommended: refresh() hands over a
// plain array of the picked games, so there is never a library-wide pass.
//
// Two rows set to this are given different systems (the Showcase passes the
// first pick's shortName as `avoid` when refreshing the second).

import QtQuick 2.15

Item {
id: root

    property int max: 15
    property bool active: false

    // Skipped when picking: the drawer's app collection, and anything with
    // fewer games than this (a two-game system makes a poor "something new").
    property string skipShortName: "android"
    property int minGames: 10

    property var  games: []
    property var  system: null          // the picked collection
    property string avoid: ""           // shortName of a system to not pick

    // (Build 456) Only games Home shows count and show: showsFn(g) is the
    // Showcase's check, the same rules as theme.qml homeHideRows (library
    // hides, Home's hidden titles, apps and emulators with Hide system
    // apps). Short of `minimum` (Home sets 10), `fill` games (Recommended's)
    // are appended, as the other rows do (build 455).
    property var showsFn: null
    property int minimum: 0
    property var fill: []
    property int realShown: 0
    function isFill(index) { return index >= realShown; }

    function currentGame(index) {
        return (index >= 0 && index < games.length) ? games[index] : null;
    }
    function shows(g) { return !!g && (!showsFn || showsFn(g)); }

    // A system's games: not played first, then played, each best rated
    // first, at most `max`; then all of them by rating, as before. The same
    // system gives the same games, so it looks the same after a game.
    function gamesOf(col) {
        var fresh = [], played = [], n = col.games.count;
        for (var i = 0; i < n; i++) {
            var g = col.games.get(i);
            if (!shows(g)) continue;
            if (g.playCount > 0) played.push(g); else fresh.push(g);
        }
        var byRating = function(a, b) { return (b.rating || 0) - (a.rating || 0); };
        fresh.sort(byRating); played.sort(byRating);
        var out = fresh.concat(played).slice(0, max);
        out.sort(byRating);
        return out;
    }
    function setSystem(col) {
        var out = col ? gamesOf(col) : [];
        realShown = out.length;
        var f = fill || [];
        for (var k = 0; k < f.length && out.length < minimum; k++) if (f[k] && out.indexOf(f[k]) < 0) out.push(f[k]);
        system = col;
        games = out;
    }

    // A system with `minGames` or more games Home shows; none: the one with
    // the most. Counting stops at minGames for each system.
    function refresh() {
        var eligible = [], best = null, bestN = -1;
        for (var c = 0; c < api.collections.count; c++) {
            var col = api.collections.get(c);
            if (!col) continue;
            var sn = (col.shortName || "").toLowerCase();
            if (sn === skipShortName || sn === avoid.toLowerCase()) continue;
            if (col.games.count < 1) continue;
            var seen = 0, n = col.games.count;
            for (var i = 0; i < n && seen < minGames; i++) if (shows(col.games.get(i))) seen++;
            if (seen >= minGames) eligible.push(col);
            else if (seen > bestN) { bestN = seen; best = col; }
        }
        var picked = eligible.length > 0 ? eligible[Math.floor(Math.random() * eligible.length)] : (bestN > 0 ? best : null);
        if (eligible.length === 0) console.log("[home] no system with " + minGames + "+ visible games: " + (picked ? picked.name + " (" + bestN + ")" : "none"));
        setSystem(picked);
    }
    // Back from a game: the saved system again (by shortName); gone or now
    // under minGames visible: a new pick.
    function restore(shortName) {
        var want = String(shortName || "").toLowerCase();
        for (var c = 0; c < api.collections.count && want !== ""; c++) {
            var col = api.collections.get(c);
            if (!col || (col.shortName || "").toLowerCase() !== want) continue;
            var seen = 0, n = col.games.count;
            for (var i = 0; i < n && seen < minGames; i++) if (shows(col.games.get(i))) seen++;
            if (seen >= minGames) { setSystem(col); return true; }
            break;
        }
        refresh();
        return false;
    }
    onFillChanged: if (system && games.length < minimum) setSystem(system)

    // First pick at load, like Recommended (the Showcase starts it inactive
    // when it restores a saved system instead).
    Component.onCompleted: if (active) refresh()

    property var collection: {
        return {
            name:       system ? ("Play Something New For " + system.name) : "Play Something New",
            shortName:  system ? system.shortName : "randomsystem",
            games:      games
        }
    }
}
