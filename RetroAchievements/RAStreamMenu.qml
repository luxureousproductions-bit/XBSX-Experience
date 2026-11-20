// XBSX-Experience – RAStreamMenu.qml
// "Play with streaming": the small pop-up that lists the streaming apps this
// device has, for a Steam or Xbox game you have no copy of (the single
// achievement view's main action; RAProgressTab owns it). The look of the
// console's More options sheet (Global/OptionsSheet.qml), with a second line
// under a row for what it can't do ("Find <title> there").
//
// rows: streamplan.js rows(): { service, kind, text, sub }. A picks a row
// (picked), B closes (closed). It shows no button prompts.

import QtQuick 2.15
import "../Global"

FocusScope {
id: menu

    property bool open: false
    property string title: ""
    property var rows: []
    property int pick: 0
    signal picked(var row)
    signal closed()

    visible: open
    anchors.fill: parent
    z: 140

    function show() { pick = 0; open = true; forceActiveFocus(); }
    onRowsChanged: if (pick >= rows.length) pick = Math.max(0, rows.length - 1)

    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: menu.closed() } }
    Rectangle {
        anchors.centerIn: parent
        width: vpx(400); height: col.height + vpx(34)
        radius: vpx(8); color: menuPal.light ? "#F2F2F2" : "#2C2C2C"
        border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
        Column {
        id: col
            x: vpx(14); y: vpx(18); width: parent.width - vpx(28)
            spacing: vpx(4)
            Text {
                x: vpx(14); width: parent.width - vpx(28); elide: Text.ElideRight
                text: "Play with streaming"
                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(24)
            }
            Text {
                x: vpx(14); width: parent.width - vpx(28); elide: Text.ElideRight
                text: menu.title
                color: menuPal.dim; font.family: bodyFont.name; font.pixelSize: fpx(14)
            }
            Item { width: 1; height: vpx(8) }
            Repeater {
                model: menu.rows.length
                delegate: Rectangle {
                    readonly property var it: menu.rows[index] || ({})
                    readonly property bool cur: index === menu.pick && menu.activeFocus
                    width: col.width; height: vpx(58); radius: vpx(3)
                    color: cur ? (menuPal.light ? "#FFFFFF" : "#474747") : "transparent"
                    RAFocus { on: parent.cur }
                    RAIcon {
                        x: vpx(14); anchors.verticalCenter: parent.verticalCenter
                        size: vpx(22)
                        source: it.kind === "game" ? "../assets/images/fluent/play_circle.svg" : "../assets/images/fluent/apps.svg"
                    }
                    Column {
                        x: vpx(50); anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - vpx(14)
                        spacing: vpx(2)
                        Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: it.text || ""; color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                        Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: it.sub || ""; color: menuPal.dim; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { menu.pick = index; menu.picked(parent.it); } }
                }
            }
        }
    }
    Keys.onUpPressed:   { event.accepted = true; if (pick > 0) { pick--; playNav(); } }
    Keys.onDownPressed: { event.accepted = true; if (pick < rows.length - 1) { pick++; playNav(); } }
    Keys.onPressed: {
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        event.accepted = true;
        if (event.isAutoRepeat) return;
        if (api.keys.isAccept(event)) { if (rows[pick]) picked(rows[pick]); }
        else if (api.keys.isCancel(event)) closed();
    }
}
