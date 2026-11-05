// XBSX-Experience – RATabBar.qml
// The tabs across the top of every RetroAchievements page, as on the
// console: plain white labels, the selected one bold with an accent line
// under it; while the tab row itself has focus (`focused`: Up from the top
// of a tab) the selected one is a lit pill with a soft glow instead. LB /
// RB move between them (the page handles the keys); a tap emits
// tabClicked. Used by RAHeader and the Progress tab's hero.

import QtQuick 2.15

Row {
id: bar

    property var tabs: []
    property int current: 0
    property bool focused: false
    signal tabClicked(int index)
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function light(t) { return mixc(cAccent, Qt.rgba(1, 1, 1, 1), t); }

    readonly property color cAccent: theme.accent
    // The line is your accent, lifted toward white so it reads on the dark bands.
    readonly property color lineColor: Qt.rgba(cAccent.r + (1 - cAccent.r) * 0.25,
                                               cAccent.g + (1 - cAccent.g) * 0.25,
                                               cAccent.b + (1 - cAccent.b) * 0.25, 1)

    spacing: vpx(34)
    Repeater {
        model: bar.tabs
        delegate: Item {
            readonly property bool on: index === bar.current
            readonly property bool pill: on && bar.focused
            width: label.implicitWidth; height: vpx(34)
            // Focused: the lit pill, two soft halos behind it (no blur pass).
            Item {
                visible: parent.pill
                anchors { fill: label; leftMargin: -vpx(12); rightMargin: -vpx(12); topMargin: -vpx(5); bottomMargin: -vpx(5) }
                Rectangle { anchors.fill: parent; anchors.margins: -vpx(6); radius: vpx(9); color: bar.light(0.5); opacity: 0.16 }
                Rectangle { anchors.fill: parent; anchors.margins: -vpx(3); radius: vpx(6); color: bar.light(0.55); opacity: 0.32 }
                Rectangle {
                    anchors.fill: parent; radius: vpx(4)
                    color: bar.light(0.62)
                    border.width: vpx(1); border.color: bar.light(0.85)
                }
            }
            Text {
            id: label
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                text: modelData
                color: parent.pill ? bar.mixc(bar.cAccent, Qt.rgba(0, 0, 0, 1), 0.7) : "white"
                opacity: parent.on ? 1 : 0.85
                font.family: parent.on ? titleFont.name : bodyFont.name
                font.pixelSize: fpx(19)
            }
            Rectangle {
                visible: parent.on && !parent.pill
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: vpx(3); radius: vpx(1)
                color: bar.lineColor
            }
            TapHandler { onTapped: bar.tabClicked(index) }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }
}
