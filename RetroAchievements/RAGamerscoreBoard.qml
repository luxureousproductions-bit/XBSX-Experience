// XBSX-Experience – RAGamerscoreBoard.qml
// The Gamerscore leaderboard: you and your Xbox friends, highest first, in
// the Gaming tab's Leaderboards place while the Xbox source is picked
// (RAGamingTab). After the console's own board, which is monthly: OpenXBL
// has no monthly number, so this one is all-time Gamerscore.
//
// Data, with no request of its own kind: xboxData.friends (the one OpenXBL
// "friends" read Social and the sign-in pop-ups share, kept 5 minutes) and
// your own gamertag, picture and Gamerscore (xboxData, read at sign-in).
//
// Ranks: highest Gamerscore first; equal scores share a rank (1, 1, 3). A
// hidden or 0 Gamerscore has no rank: listed last, with a dash. Your row is
// in the accent. The rows look and move as RALeaderboardPanel's do.
//
// It takes no keys itself: the tab drives it (step, skip, toTop, toBottom,
// current). The theme's standard for a long list, from build 251: the
// bumpers skip 10 rows (LB up, RB down, stopping at the ends), the triggers
// go to the top (LT) and the bottom (RT). It shows no button prompts.

import QtQuick 2.15

Item {
id: board

    property bool focused: false               // the tab's focus is in the board
    readonly property bool socialOn: xboxData.socialOn
    readonly property var rows: {
        var out = [], f = xboxData.friends, i;
        if (!socialOn) return out;
        out.push({ me: true, id: String(xboxData.auth.xuid || ""), name: xboxData.gamertag || "You", avatar: xboxData.gamerpic, gs: Math.max(0, xboxData.gamerscore) });
        for (i = 0; i < f.length; i++) out.push({ me: false, id: f[i].id, name: f[i].name, avatar: f[i].avatar, gs: Math.max(0, parseInt(f[i].gs) || 0) });
        // Highest first; no score last (by name).
        out.sort(function(a, b) { return a.gs !== b.gs ? b.gs - a.gs : a.name.toLowerCase() < b.name.toLowerCase() ? -1 : 1; });
        for (i = 0; i < out.length; i++)
            out[i].rank = out[i].gs <= 0 ? 0 : (i > 0 && out[i - 1].gs === out[i].gs ? out[i - 1].rank : i + 1);
        return out;
    }
    readonly property int friendCount: xboxData.friends.length
    readonly property int ranked: { var n = 0; for (var i = 0; i < rows.length; i++) if (rows[i].rank > 0) n++; return n; }
    readonly property int myRow: { for (var i = 0; i < rows.length; i++) if (rows[i].me) return i; return -1; }
    // What there is to say in place of the list.
    readonly property string note: !socialOn ? "Add an OpenXBL key in Settings to see your friends' Gamerscore"
        : friendCount > 0 ? ""
        : xboxData.friendsState === 3 ? (xboxData.friendsNote !== "" ? xboxData.friendsNote : "Couldn't read your friends")
        : xboxData.friendsState === 2 ? "No Xbox friends to rank yet"
        : "Loading…"
    readonly property bool listed: note === ""
    // "You're #3 of 12 · 1,250 G behind Marrowind" (the nearest higher score).
    readonly property string standing: {
        if (!listed || myRow < 0) return "";
        var me = rows[myRow];
        if (me.rank <= 0) return "You're not ranked";
        var s = "You're #" + me.rank + " of " + ranked;
        for (var i = myRow - 1; i >= 0; i--)
            if (rows[i].gs > me.gs) return s + "  ·  " + cheevosData.raFmt(rows[i].gs - me.gs) + " G behind " + rows[i].name;
        return s;
    }

    // Shown: read the friends (nothing is asked inside the 5 minutes they're kept).
    onVisibleChanged: if (visible) xboxData.loadFriends(false)
    // Opens on your row; it stays wherever you then move it.
    property bool moved: false
    function place() { moved = false; if (myRow >= 0) { list.currentIndex = myRow; list.positionViewAtIndex(myRow, ListView.Center); } else list.currentIndex = 0; }
    onMyRowChanged: if (!moved) place()
    readonly property var current: listed && list.currentIndex >= 0 && list.currentIndex < rows.length ? rows[list.currentIndex] : null
    readonly property bool canOpen: current !== null && !current.me
    readonly property bool atTop: !listed || list.currentIndex <= 0
    function step(d) {
        var i = list.currentIndex + d;
        if (!listed || i < 0 || i >= rows.length) return false;
        moved = true; list.currentIndex = i; playNav(); return true;
    }
    function toTop() { if (listed && rows.length > 0) { moved = true; list.currentIndex = 0; list.positionViewAtBeginning(); playNav(); } }
    function toBottom() { if (listed && rows.length > 0) { moved = true; list.currentIndex = rows.length - 1; list.positionViewAtEnd(); playNav(); } }
    // d rows up (under 0) or down, stopping at the first / last row.
    function skip(d) {
        if (!listed || rows.length === 0) return;
        var i = Math.max(0, Math.min(rows.length - 1, list.currentIndex + d));
        if (i === list.currentIndex) return;
        moved = true; list.currentIndex = i; playNav();
    }

    readonly property color rowColor: whiteBackground ? "#ffffff" : "#353535"
    readonly property color cAccent: theme.accent
    readonly property color mineColor: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, whiteBackground ? 0.18 : 0.28)

    // Heading (where Leaderboards has its own).
    Item {
    id: head
        anchors { left: parent.left; right: parent.right }
        y: vpx(24); height: vpx(78)
        Column {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: "Gamerscore leaderboard"
                color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(22)
            }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: "All-time Gamerscore" + (board.standing !== "" ? "  ·  " + board.standing : "")
                color: theme.text; opacity: 0.6
                font.family: bodyFont.name; font.pixelSize: fpx(14)
            }
        }
    }

    Text {
        visible: !board.listed
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: vpx(60) }
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: board.note
        color: theme.text; opacity: 0.55
        font.family: bodyFont.name; font.pixelSize: fpx(16)
    }

    ListView {
    id: list
        visible: board.listed
        // (Build 505) framePad of room round the rows, so the one in focus keeps
        // its whole frame at the ends and sides; the rows stay where they were.
        anchors { left: parent.left; leftMargin: vpx(8) - framePad; right: parent.right; rightMargin: vpx(8) - framePad
                  top: head.bottom; topMargin: vpx(12) - framePad; bottom: parent.bottom }
        leftMargin: framePad; rightMargin: framePad; topMargin: framePad; bottomMargin: framePad + helpPad      // (the last row comes up clear of the prompt pill)
        clip: true
        model: board.listed ? board.rows : []
        spacing: vpx(5)
        keyNavigationEnabled: false
        highlightMoveDuration: 100
        preferredHighlightBegin: height * 0.3
        preferredHighlightEnd: height * 0.7
        highlightRangeMode: ListView.ApplyRange
        // (the model is a new list each time the friends are read: keep the row)
        property int keep: -1
        onModelChanged: { if (!board.moved) Qt.callLater(board.place); else if (keep >= 0 && keep < count) currentIndex = keep; }
        onCurrentIndexChanged: if (currentIndex >= 0) keep = currentIndex
        // (the page's header folds and unfolds as you leave and reach the top,
        // which resizes the list mid-move: keep the focused row in sight)
        onHeightChanged: if (currentIndex >= 0) frameInView(list, currentIndex)

        delegate: Item {
            readonly property bool mine: modelData.me === true
            readonly property bool hot: ListView.isCurrentItem && board.focused
            width: list.width - list.leftMargin - list.rightMargin
            height: vpx(48)
            Rectangle {
                anchors.fill: parent
                radius: vpx(4)
                color: parent.mine ? board.mineColor : board.rowColor
                RAFocus { on: parent.parent.hot }
                Rectangle {
                    visible: parent.parent.mine
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    width: vpx(4); radius: vpx(2); color: theme.accent
                }
                Text {
                id: rankText
                    anchors { left: parent.left; leftMargin: vpx(16); verticalCenter: parent.verticalCenter }
                    width: vpx(64)
                    text: modelData.rank > 0 ? "#" + modelData.rank : "—"
                    color: theme.text; opacity: modelData.rank > 0 ? 1 : 0.55
                    font.family: titleFont.name; font.pixelSize: fpx(17)
                }
                XImg {
                id: av
                    anchors { left: rankText.right; verticalCenter: parent.verticalCenter }
                    width: vpx(32); height: width
                    want: String(modelData.avatar || "")
                    sourceSize: Qt.size(hrpx(64), hrpx(64))
                    smooth: true
                    fillMode: Image.PreserveAspectCrop
                }
                Text {
                    anchors { left: av.right; leftMargin: vpx(12); right: scoreText.left; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: modelData.name + (parent.parent.mine ? " (you)" : "")
                    color: theme.text
                    font.family: bodyFont.name; font.pixelSize: fpx(16)
                }
                Text {
                id: scoreText
                    anchors { right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                    text: modelData.rank > 0 ? cheevosData.raFmt(modelData.gs) + " G" : "—"
                    color: theme.text; opacity: modelData.rank > 0 ? 1 : 0.55
                    font.family: bodyFont.name; font.pixelSize: fpx(17)
                }
                TapHandler { onTapped: { board.moved = true; list.currentIndex = index; board.tapped(); } }
            }
        }
    }
    signal tapped()
}
