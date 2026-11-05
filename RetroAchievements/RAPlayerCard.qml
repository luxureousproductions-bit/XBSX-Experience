// XBSX-Experience – RAPlayerCard.qml
// A player's card, over the Social tab (A on someone in its lists): their
// avatar, name, whether they're online and what they're doing, their motto,
// then points, softcore points, RetroPoints, site rank and when they joined,
// and their three most recent games with how far they've got.
//
// Data: cheevosData.player (CheevosData.loadPlayer, one GetUserSummary).
// Keys: A or B (or a tap outside) closes.

import QtQuick 2.15
import QtGraphicalEffects 1.15

FocusScope {
id: card

    anchors.fill: parent
    visible: false
    z: 100

    signal closed()

    readonly property var p: cheevosData.player
    readonly property bool ready: cheevosData.playerState === 2
    property string user: ""
    readonly property bool online: ready && String(p.status).toLowerCase() === "online"

    readonly property color panelColor: whiteBackground ? "#f4f4f4" : "#2b2b2b"
    readonly property color tileColor:  whiteBackground ? "#ffffff" : "#353535"
    readonly property color cAccent: theme.accent       // a color, so it has channels

    function open(u) {
        user = u;
        cheevosData.loadPlayer(u);
        visible = true;
        forceActiveFocus();
        playAccept();
    }
    function close() { visible = false; playBack(); closed(); }
    function since(d) {
        var ms = Date.parse((d || "").replace(" ", "T"));
        return isNaN(ms) ? "—" : Qt.formatDate(new Date(ms), "MMM yyyy");
    }

    Rectangle {
        anchors.fill: parent
        color: "black"; opacity: 0.6
        MouseArea { anchors.fill: parent; onClicked: card.close() }
    }

    Rectangle {
    id: box
        anchors.horizontalCenter: parent.horizontalCenter
        width: vpx(780)
        height: Math.min(parent.height - helpMargin - vpx(40), body.height + vpx(56))
        y: (parent.height - helpMargin - height) / 2
        radius: vpx(6)
        color: card.panelColor
        clip: true
        MouseArea { anchors.fill: parent }

        Column {
        id: body
            x: vpx(28); y: vpx(28)
            width: parent.width - vpx(56)
            spacing: vpx(20)

            // ── Who ──────────────────────────────────────────────────────
            Row {
                spacing: vpx(20)
                Item {
                    width: vpx(96); height: width
                    Rectangle { anchors.fill: parent; radius: width / 2; color: whiteBackground ? "#dddddd" : "#1c1c1c" }
                    Image {
                    id: pic
                        anchors.fill: parent
                        source: "https://media.retroachievements.org" + (card.ready ? card.p.pic : "/UserPic/" + card.user + ".png")
                        sourceSize: Qt.size(hrpx(128), hrpx(128))
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true; smooth: true
                        visible: false
                    }
                    OpacityMask {
                        anchors.fill: parent
                        source: pic
                        visible: pic.status === Image.Ready
                        maskSource: Rectangle { width: pic.width; height: pic.height; radius: width / 2 }
                    }
                    // Online dot
                    Rectangle {
                        visible: card.online
                        anchors { right: parent.right; bottom: parent.bottom; margins: vpx(4) }
                        width: vpx(18); height: width; radius: width / 2
                        color: "#3fbf4f"
                        border.width: vpx(3); border.color: card.panelColor
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: body.width - vpx(116)
                    spacing: vpx(3)
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: card.ready ? card.p.user : card.user
                        color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(28)
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        visible: text !== ""
                        text: !card.ready ? (cheevosData.playerState === 3 ? "Couldn't load this player" : "Loading…")
                              : (card.p.presence !== "" ? card.p.presence : (card.online ? "Online" : ""))
                        color: theme.text; opacity: 0.75
                        font.family: bodyFont.name; font.pixelSize: fpx(16)
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        visible: card.ready && card.p.motto !== ""
                        text: card.ready ? "“" + card.p.motto + "”" : ""
                        color: theme.text; opacity: 0.6
                        font.family: bodyFont.name; font.pixelSize: fpx(15); font.italic: true
                    }
                }
            }

            // ── Numbers ──────────────────────────────────────────────────
            Row {
            id: tiles
                visible: card.ready
                spacing: vpx(10)
                readonly property real tileW: (body.width - spacing * 4) / 5
                Repeater {
                    model: card.ready ? [
                        [cheevosData.raFmt(card.p.points), "Points"],
                        [cheevosData.raFmt(card.p.softcore), "Softcore"],
                        [cheevosData.raFmt(card.p.retro), "RetroPoints"],
                        [card.p.rank > 0 ? "#" + cheevosData.raFmt(card.p.rank) : "—", "Site rank"],
                        [card.since(card.p.memberSince), "Member since"]
                    ] : []
                    delegate: Rectangle {
                        width: tiles.tileW; height: vpx(78)
                        radius: vpx(4); color: card.tileColor
                        Column {
                            x: vpx(14); anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - vpx(28)
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData[0]; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(24) }
                            Text { text: modelData[1]; color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                        }
                    }
                }
            }

            // ── Recently played ──────────────────────────────────────────
            Text {
                visible: card.ready && card.p.recent.length > 0
                text: "Recently played"
                color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(17)
            }
            Column {
                visible: card.ready
                width: body.width
                spacing: vpx(8)
                Repeater {
                    model: card.ready ? card.p.recent : []
                    delegate: Rectangle {
                        readonly property int pct: modelData.total > 0 ? Math.floor(modelData.got * 100 / modelData.total) : 0
                        width: body.width; height: vpx(64)
                        radius: vpx(4); color: card.tileColor
                        Image {
                        id: gIcon
                            x: vpx(6); anchors.verticalCenter: parent.verticalCenter
                            width: vpx(52); height: width
                            source: modelData.icon ? "https://media.retroachievements.org" + modelData.icon : ""
                            sourceSize: Qt.size(64, 64)
                            asynchronous: true; smooth: false
                        }
                        Column {
                            anchors { left: gIcon.right; leftMargin: vpx(14); right: pctText.left; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                            spacing: vpx(3)
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.title; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                            Text { text: modelData.console + "  ·  " + modelData.got + "/" + modelData.total; color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(12) }
                            Item {
                                width: parent.width; height: vpx(4)
                                Rectangle { anchors.fill: parent; color: theme.text; opacity: 0.15 }
                                Rectangle { width: parent.width * parent.parent.parent.pct / 100; height: parent.height; color: card.cAccent }
                            }
                        }
                        Text {
                        id: pctText
                            anchors { right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                            text: parent.pct + "%"
                            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(22)
                        }
                    }
                }
            }
        }
    }

    Keys.onUpPressed:    event.accepted = true
    Keys.onDownPressed:  event.accepted = true
    Keys.onLeftPressed:  event.accepted = true
    Keys.onRightPressed: event.accepted = true
    Keys.onPressed: {
        // Select (the App Drawer) isn't ours: let it reach the theme, which
        // opens the drawer over this pop-up.
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        event.accepted = true;
        if (event.isAutoRepeat) return;
        if (api.keys.isCancel(event) || api.keys.isAccept(event)) close();
    }
}
