// XBSX-Experience – GuideNotificationsPop.qml (build 353)
// What the Guide's Notifications pop-out holds, under its title
// (Global/GuidePanel.qml draws the panel; Global/AppDrawer.qml opens it
// from the Home tab's bell tile and routes the keys here): stacked cards,
// the console's (B2): a square icon tile, one or two lines, the age on the
// right. v1: your own achievement unlocks, newest first, up to 20. A on a
// card does nothing yet.
//
// Data: only what the theme already asks, read when the pop-out opens
// (kept 5 minutes, so opening it again doesn't ask again). Nothing polls,
// and nothing shows outside the theme.
// - RetroAchievements: GetUserRecentAchievements for you (Social's feed
//   asks the same for you and the people you follow), the last 30 days
//   (the Guide's Recent achievements' window).
// - Steam: the games whose last unlock (the Steam overview's counts,
//   steamData.games lastUnlock) is in the last 30 days, the newest five,
//   each read by steamData.loadRecent (the game card's Recent Achievements:
//   its newest three).
// Sizes: E's console photo (B2), in the theme's 720p vpx.

import QtQuick 2.15
import QtGraphicalEffects 1.15

Item {
id: np

    property int current: 0
    property color ink: menuPal.ink
    property color dim: menuPal.dim
    readonly property int maxItems: 20
    readonly property int windowDays: 30
    // [{ ms, line1, line2 }], newest first.
    property var items: []
    // 0 idle, 1 loading, 2 loaded
    property int phase: 0
    property real loadedAt: 0
    property int gen: 0
    property var _ra: []
    property var _steam: []
    property int _left: 0
    property bool _waitSteam: false

    readonly property bool raOn: cheevosData.raUserName !== "" && cheevosData.raApiKey !== ""

    // The pop-out opened: read (or keep what was read in the last 5 minutes).
    function open() {
        current = 0;
        list.contentY = 0;
        if (phase === 1) return;
        if (phase === 2 && Date.now() - loadedAt < 5 * 60 * 1000) return;
        load();
    }
    function load() {
        var g = ++gen;
        _ra = []; _steam = []; _waitSteam = false;
        phase = 1;
        _left = 2;
        loadRa(g);
        loadSteam(g);
    }
    function part(g) {
        if (g !== gen) return;
        if (--_left > 0) return;
        var all = _ra.concat(_steam);
        all.sort(function(a, b) { return b.ms - a.ms; });
        items = all.slice(0, maxItems);
        phase = 2; loadedAt = Date.now();
        if (current >= items.length) current = Math.max(0, items.length - 1);
    }
    function line2(ach, game) {
        return ach !== "" && game !== "" ? ach + " · " + game : (ach !== "" ? ach : game);
    }

    function loadRa(g) {
        if (!raOn) { part(g); return; }
        cheevosData.raRequest("GetUserRecentAchievements",
            "u=" + encodeURIComponent(cheevosData.raUserName) + "&m=" + (windowDays * 1440),
            function(r) {
                if (g !== np.gen) return;
                var arr = Array.isArray(r) ? r : [], out = [];
                for (var i = 0; i < arr.length; i++) {
                    var a = arr[i];
                    out.push({ ms: cheevosData.raDateMs(a.Date), line1: "You unlocked an achievement",
                               line2: np.line2(a.Title || "", a.GameTitle || "") });
                }
                np._ra = out;
                np.part(g);
            },
            function() { np.part(g); });
    }

    function loadSteam(g) {
        if (!steamData.configured) { part(g); return; }
        if (steamData.games.length === 0 && !_waitSteam) {
            // Not read yet this session: the overview first (as Game activity).
            _waitSteam = true;
            steamData.loadOverview();
            steamWait.restart();
            return;
        }
        _waitSteam = false;
        var since = Date.now() - windowDays * 86400000, games = [];
        for (var i = 0; i < steamData.games.length; i++)
            if (steamData.games[i].lastUnlock >= since) games.push(steamData.games[i]);
        games.sort(function(a, b) { return b.lastUnlock - a.lastUnlock; });
        games = games.slice(0, 5);
        var left = games.length, out = [];
        if (left === 0) { part(g); return; }
        games.forEach(function(gm) {
            steamData.loadRecent(gm.appid, function(list) {
                for (var j = 0; j < list.length; j++)
                    if (list[j].when >= since)
                        out.push({ ms: list[j].when, line1: "You unlocked an achievement", line2: np.line2(list[j].title || "", gm.name || "") });
                if (--left === 0) { if (g === np.gen) np._steam = out; np.part(g); }
            });
        });
    }
    // The overview's list and its counts (each game's last unlock) came in,
    // or didn't in 8 s: Steam goes on with whatever it has.
    Connections {
        target: steamData
        onGamesRevChanged: if (np._waitSteam && np.phase === 1) Qt.callLater(np.steamReady)
    }
    function steamReady() {
        if (!_waitSteam || phase !== 1 || steamData.overviewState === 1 || steamData.pendingCounts > 0) return;
        steamWait.stop(); loadSteam(gen);
    }
    Timer { id: steamWait; interval: 8000; onTriggered: if (np._waitSteam && np.phase === 1) np.loadSteam(np.gen) }

    // The console's ages: 5m, 1h, 101d, 2y.
    function age(ms) {
        if (!ms) return "";
        var m = Math.floor((Date.now() - ms) / 60000);
        if (m < 60) return Math.max(1, m) + "m";
        var h = Math.floor(m / 60);
        if (h < 24) return h + "h";
        var d = Math.floor(h / 24);
        if (d < 365) return d + "d";
        return Math.floor(d / 365) + "y";
    }

    // Up / Down, LB / RB (10 cards, stopping at the ends), LT / RT (first /
    // last): true when the cursor moved.
    function step(n) {
        if (items.length === 0) return false;
        var c = Math.max(0, Math.min(items.length - 1, current + n));
        if (c === current) return false;
        current = c;
        ensure();
        return true;
    }

    // The focused card kept whole in view (at most 20 cards, all made: a
    // long jump scrolls to where the card really is).
    function ensure() {
        var it = cards.itemAt(current);
        if (!it) return;
        var top = it.y, bot = it.y + it.height, y = list.contentY;
        if (top < y) y = top;
        else if (bot > y + list.height) y = bot - list.height;
        list.contentY = Math.max(0, Math.min(y, list.contentHeight - list.height));
    }

    Text {
        visible: np.phase === 2 && np.items.length === 0
        x: vpx(21); y: vpx(10)
        width: parent.width - vpx(42)
        text: "No new notifications"
        color: np.dim
        font.family: subtitleFont.name
        font.pixelSize: fpx(16)
        wrapMode: Text.WordWrap
    }

    Flickable {
    id: list
        // (The panel runs off the screen's foot by its radius: the list
        // stops above it, so the last card shows whole.)
        anchors { fill: parent; topMargin: vpx(4); bottomMargin: vpx(14) + vpx(10) }
        clip: true
        interactive: false
        contentWidth: width
        contentHeight: cardCol.height
        Column {
        id: cardCol
            width: list.width
            spacing: vpx(10)
            Repeater {
            id: cards
                model: np.items.length
                delegate: Item {
                id: card
                    readonly property var n: np.items[index] || ({})
                    readonly property bool hot: np.current === index
                    x: vpx(10); width: list.width - vpx(20)
                    // One or two lines: 79 px; longer text (the first line wraps to
                    // two, as the console's does) grows it.
                    height: Math.max(vpx(79), texts.height + vpx(26))
                    Rectangle {
                        anchors.fill: parent
                        radius: vpx(6)
                        color: card.hot ? menuPal.cardSel : menuPal.surface
                        border.width: card.hot ? vpx(2) : 0
                        border.color: theme.accent
                        AccentHalo { active: card.hot; targetRadius: parent.radius }
                    }
                    // The icon tile.
                    Rectangle {
                    id: tile
                        x: vpx(13); anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(vpx(53)); height: width
                        radius: vpx(3)
                        color: theme.accent
                        Image {
                            anchors.centerIn: parent
                            width: Math.round(vpx(26)); height: width
                            source: "../assets/images/trophy_outline.svg"
                            sourceSize: Qt.size(Math.round(vpx(52)), Math.round(vpx(52)))
                            smooth: true
                        }
                    }
                    Text {
                    id: ageText
                        anchors { right: parent.right; rightMargin: vpx(12); top: parent.top; topMargin: vpx(15) }
                        text: np.age(card.n.ms)
                        color: np.dim
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(14)
                    }
                    Column {
                    id: texts
                        anchors { left: tile.right; leftMargin: vpx(12); right: ageText.left; rightMargin: vpx(8)
                                  verticalCenter: parent.verticalCenter }
                        spacing: vpx(3)
                        Text {
                            width: parent.width
                            text: card.n.line1 || ""
                            color: np.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(16)
                            wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: card.n.line2 || ""
                            color: np.dim
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(15)
                            wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: if (np.current !== index) { np.current = index; playNav(); }
                    }
                }
            }
        }
    }
}
