// XBSX-Experience – OptionsSheet.qml
// Xbox's "More options" pop-up (Start on a tile), shared by Home: a dark
// card, the game's name large at the top, a row per action with its icon,
// a green frame on the row you're on, a rule above the last group. The same
// look as My games & apps' sheet (AllGamesMenu.qml), which keeps its own copy
// because its rows reach into that screen's lists.
//
// The host gives `items`: [{ act, text, icon, sub, value, on, rule }], sets
// `title` (and `subtitle` on a sub page), and answers `picked`. B sends
// `back` (the host steps out of a sub page or closes), Start `closed`.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../RetroAchievements"

FocusScope {
id: root

    property bool open: false
    property string title: ""
    property string subtitle: ""
    property var items: []
    property int pick: 0
    readonly property string fluentDir: "../assets/images/fluent/"

    signal picked(var item, int index)
    signal back()
    signal closed()

    visible: open
    anchors.fill: parent
    focus: open
    z: 35

    function show() { pick = 0; open = true; forceActiveFocus(); }
    function current() { return items[pick] || null; }

    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: root.closed() } }
    Rectangle {
    id: card
        anchors.centerIn: parent
        width: vpx(330); height: Math.min(parent.height - vpx(80), col.height + vpx(30))
        radius: vpx(8); color: menuPal.light ? "#F2F2F2" : "#2C2C2C"
        border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
        Flickable {
        id: flick
            // The focus frame and its glow reach about vpx(12) past a row,
            // and this clips: the rows sit that far inside it.
            readonly property real pad: vpx(13)
            anchors { fill: parent; topMargin: vpx(18) - pad; bottomMargin: vpx(12) - pad; leftMargin: vpx(14) - pad; rightMargin: vpx(14) - pad }
            contentHeight: col.height + pad * 2
            clip: true; interactive: false
            Behavior on contentY { NumberAnimation { duration: animMs(120) } }
            function keepRowVisible() {
                var it = rep.itemAt(root.pick); if (!it) return;
                var p = flick.pad, y = it.y + col.y, h = it.height, maxY = Math.max(0, contentHeight - height);
                if (y - p < contentY) contentY = Math.max(0, Math.min(y - p, maxY));
                else if (y + h + p > contentY + height) contentY = Math.min(y + h + p - height, maxY);
            }
            readonly property int watchRow: root.pick
            onWatchRowChanged: keepRowVisible()
            readonly property string watchTitle: root.title
            onWatchTitleChanged: contentY = 0
            Column {
            id: col
                x: flick.pad; y: flick.pad; width: flick.width - flick.pad * 2
                spacing: vpx(4)
                // The game's name: a long one wraps onto a second line (the
                // rows move down), as on the console.
                Text {
                    x: vpx(14); width: parent.width - vpx(28)
                    wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                    text: root.title
                    color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(24)
                }
                Text {
                    visible: root.subtitle !== ""
                    x: vpx(14); width: parent.width - vpx(28); elide: Text.ElideRight
                    text: root.subtitle
                    color: menuPal.dim; font.family: bodyFont.name; font.pixelSize: fpx(14)
                }
                Item { width: 1; height: vpx(8) }
                Repeater {
                id: rep
                    model: root.items.length
                    delegate: Item {
                        readonly property var it: root.items[index] || ({})
                        readonly property bool cur: index === root.pick && root.activeFocus
                        width: col.width; height: vpx(44) + (it.rule ? vpx(17) : 0)
                        Rectangle {
                            visible: !!it.rule
                            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: vpx(8); leftMargin: vpx(8); rightMargin: vpx(8) }
                            height: Math.max(1, vpx(1)); color: menuPal.ink; opacity: 0.12
                        }
                        Rectangle {
                        id: plate
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            height: vpx(44); radius: vpx(3)
                            color: cur ? (menuPal.light ? "#FFFFFF" : "#474747") : "transparent"
                            RAFocus { on: cur }
                            RAIcon {
                                x: vpx(14); anchors.verticalCenter: parent.verticalCenter
                                size: vpx(20)
                                source: it.icon || ""
                            }
                            Text {
                                x: vpx(48); anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - x - (side.visible ? side.width + vpx(24) : vpx(44))
                                elide: Text.ElideRight
                                text: it.text || ""
                                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(16)
                            }
                            Text {
                            id: side
                                visible: !!it.sub && (it.value || "") !== ""
                                anchors { right: chev.left; rightMargin: vpx(6); verticalCenter: parent.verticalCenter }
                                text: it.value || ""
                                color: menuPal.dim; font.family: bodyFont.name; font.pixelSize: fpx(14)
                            }
                            RAIcon {
                            id: chev
                                visible: !!it.sub
                                anchors { right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                                size: vpx(16); rotation: -90
                                source: root.fluentDir + "chevron_down.svg"
                            }
                            Image {
                                visible: !!it.on
                                anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                                width: vpx(18); height: width
                                source: root.fluentDir + "checkmark_circle.svg"
                                sourceSize: Qt.size(hrpx(36), hrpx(36))
                                layer.enabled: whiteBackground
                                layer.effect: ColorOverlay { color: menuPal.ink }
                            }
                        }
                        MouseArea { anchors.fill: plate; onClicked: { root.pick = index; root.picked(it, index); } }
                    }
                }
            }
        }
    }
    Keys.onUpPressed:    if (pick > 0) { pick--; playNav(); }
    Keys.onDownPressed:  if (pick < items.length - 1) { pick++; playNav(); }
    Keys.onRightPressed: { var it = current(); if (it && it.sub) picked(it, pick); }
    Keys.onLeftPressed:  if (subtitle !== "") back()
    Keys.onPressed: {
        if (event.isAutoRepeat) return;
        if (api.keys.isAccept(event))      { event.accepted = true; var it = current(); if (it) picked(it, pick); }
        else if (api.keys.isCancel(event)) { event.accepted = true; back(); }
        else if (event.key === 1048587)    { event.accepted = true; closed(); }
        else if (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right && event.key !== Qt.Key_Up && event.key !== Qt.Key_Down) event.accepted = true;
    }
}
