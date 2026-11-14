// XBSX-Experience – RAMythicCollection.qml
// Your Mythic collection (A on a game's Mythic card): every game you've
// taken to 100%, as art, newest first. Left: you, the Mythic star, how many
// and what's shown. Right: the art, laid out by how many there are:
//   up to 25      big tiles, five to a row
//   26 to ~80     the five newest big, the rest small beneath
//   more          all small, as many as fit (the newest)
// Art: your box art when the game is in your library, else RA's icon.
//
// Data: cheevosData.raLibrary (Award mastered / completed). Keys: A or B
// (or a tap) closes; Select still opens the App Drawer.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "raEmblems.js" as Emb

FocusScope {
id: col

    anchors.fill: parent
    visible: false
    z: 100

    signal closed()

    property var games: []
    function rebuild() {
        var m = cheevosData.raLibrary, out = [];
        for (var i = 0; i < m.count; i++) {
            var g = m.get(i);
            if (!cheevosData.isMastered(g)) continue;      // RA's mastered award only (Casual completed isn't Mythic)
            var local = cheevosData.findLocalGame(g.Title, g.ConsoleName, g.GameID);
            var box = local ? (local.assets.boxFront || local.assets.poster || "") : "";
            out.push({ title: g.Title, date: String(g.AwardDate || ""),
                       art: box !== "" ? box : (g.ImageIcon ? "https://media.retroachievements.org" + g.ImageIcon : "") });
        }
        out.sort(function(a, b) { return b.date.localeCompare(a.date); });
        games = out;
    }
    function open() {
        rebuild();
        visible = true;
        forceActiveFocus();
        playAccept();
    }
    function close() { visible = false; playBack(); closed(); }
    Connections {
        target: cheevosData
        onLibraryLoadedChanged: if (col.visible && cheevosData.libraryLoaded) col.rebuild()
    }

    readonly property color cAccent: theme.accent
    readonly property color cDark:   theme.accentDark
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    readonly property color lineColor: mixc(cAccent, Qt.rgba(1, 1, 1, 1), 0.55)

    // ── Layout by count ──────────────────────────────────────────────────
    readonly property int n: games.length
    readonly property string mode: n <= 25 ? "big" : (n <= 80 ? "mixed" : "small")
    readonly property real gap: vpx(10)
    readonly property real ratio: 1.33                    // box art: height / width

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: col.mixc(col.cDark, Qt.rgba(0, 0, 0, 1), 0.35) }
            GradientStop { position: 1.0; color: col.mixc(col.cDark, Qt.rgba(0, 0, 0, 1), 0.7) }
        }
        MouseArea { anchors.fill: parent; onClicked: col.close() }
    }

    // ── Left: you, the star, the count ───────────────────────────────────
    Column {
    id: left
        x: parent.width * 0.05; y: parent.height * 0.08
        width: parent.width * 0.3
        spacing: vpx(6)
        Row {
            spacing: vpx(14)
            Item {
                width: vpx(58); height: width
                Rectangle { anchors.fill: parent; anchors.margins: -vpx(3); radius: width / 2; color: col.lineColor }
                Image {
                id: av
                    anchors.fill: parent
                    source: cheevosData.avatarUrl
                    sourceSize: Qt.size(hrpx(96), hrpx(96))
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true; visible: false
                }
                OpacityMask {
                    anchors.fill: parent; source: av
                    visible: av.status === Image.Ready
                    maskSource: Rectangle { width: av.width; height: av.height; radius: width / 2 }
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: cheevosData.raUserName; color: "white"; font.family: titleFont.name; font.pixelSize: fpx(24) }
                Text { text: "Mythic collection"; color: col.lineColor; font.family: bodyFont.name; font.pixelSize: fpx(16) }
            }
        }
        Item { width: 1; height: vpx(22) }
        Image {
            width: vpx(150); height: width
            source: Emb.dataUrl(Emb.mythic(theme.accent, "mc"))
            sourceSize: Qt.size(hrpx(300), hrpx(300))
            smooth: true
        }
        Text {
            text: cheevosData.libraryLoaded ? cheevosData.raFmt(col.n) : "—"
            color: "white"; font.family: titleFont.name; font.pixelSize: fpx(110)
            lineHeight: 0.9
        }
        Text {
            text: "MYTHIC ACHIEVEMENTS"
            color: col.lineColor; font.family: titleFont.name; font.pixelSize: fpx(20); font.letterSpacing: vpx(1)
        }
        Text {
            topPadding: vpx(8)
            width: parent.width; wrapMode: Text.WordWrap
            text: !cheevosData.libraryLoaded ? "Loading your games…"
                  : col.n === 0 ? "No Mythic games yet: take a game to 100% and it lands here."
                  : col.mode === "big" ? "Showing all " + col.n + ", most recent first"
                  : col.mode === "mixed" ? "The five most recent, then the rest"
                  : "Showing the " + grid.shown + " most recent"
            color: "#d0d0d0"; font.family: bodyFont.name; font.pixelSize: fpx(16)
        }
    }

    // ── Right: the art ───────────────────────────────────────────────────
    Item {
    id: area
        x: parent.width * 0.4; y: parent.height * 0.07
        width: parent.width * 0.55; height: parent.height - y - helpMargin - vpx(10)

        // Big tiles: five to a row, as large as the rows allow.
        readonly property int bigRows: col.mode === "big" ? Math.max(1, Math.ceil(col.n / 5)) : 1
        readonly property real bigW: col.mode === "big"
            ? Math.min((width - col.gap * 4) / 5, (height - col.gap * (bigRows - 1)) / bigRows / col.ratio)
            : Math.min((width - col.gap * 4) / 5, height * 0.42 / col.ratio)
        // Small tiles: fifteen to a row under (or instead of) the big row.
        readonly property real smallW: (width - vpx(6) * 14) / 15
        readonly property real smallTop: col.mode === "small" ? 0 : bigW * col.ratio + col.gap * 2

        Grid {
        id: bigGrid
            visible: col.mode !== "small"
            columns: 5; spacing: col.gap
            // A plain x, not an anchor switched on and off: an anchor turned
            // off leaves the item where it was (it stayed centred, off-screen).
            x: col.mode === "big" ? (area.width - width) / 2 : 0
            Repeater {
                model: col.mode === "big" ? col.games : (col.mode === "mixed" ? col.games.slice(0, 5) : [])
                delegate: RAMythicTile { width: area.bigW; height: width * col.ratio; art: modelData.art; title: modelData.title; line: col.lineColor; big: true }
            }
        }
        Grid {
        id: grid
            readonly property int rowsFit: Math.max(0, Math.floor((area.height - area.smallTop + vpx(6)) / (area.smallW * col.ratio + vpx(6))))
            readonly property var rest: col.mode === "mixed" ? col.games.slice(5) : (col.mode === "small" ? col.games : [])
            readonly property int shown: Math.min(rest.length, rowsFit * 15) + (col.mode === "mixed" ? 5 : 0)
            visible: rest.length > 0
            y: area.smallTop
            columns: 15; spacing: vpx(6)
            Repeater {
                model: grid.rest.slice(0, grid.rowsFit * 15)
                delegate: RAMythicTile { width: area.smallW; height: width * col.ratio; art: modelData.art; title: modelData.title; line: col.lineColor; big: false }
            }
        }
    }

    Keys.onUpPressed:    event.accepted = true
    Keys.onDownPressed:  event.accepted = true
    Keys.onLeftPressed:  event.accepted = true
    Keys.onRightPressed: event.accepted = true
    Keys.onPressed: {
        // Select (the App Drawer) isn't ours: let it reach the theme.
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        event.accepted = true;
        if (event.isAutoRepeat) return;
        if (api.keys.isCancel(event) || api.keys.isAccept(event)) close();
    }
}
