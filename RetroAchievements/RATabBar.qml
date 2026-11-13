// XBSX-Experience – RATabBar.qml
// The tabs across the top of every RetroAchievements page, as on the
// console: plain white labels, the selected one bold with an accent line
// under it; while the tab row itself has focus (`focused`: Up from the top
// of a tab) the selected one is a pill filled with the bright accent instead. LB /
// RB move between them (the page handles the keys); a tap emits
// tabClicked. Used by RAHeader and the Progress tab's hero.

import QtQuick 2.15

Row {
id: bar

    property var tabs: []
    property int current: 0
    property bool focused: false
    // The selected tab is always a pill filled with your accent, not the
    // line (Social: its band takes a picture's colour, so a line could be
    // lost on it). The focused look adds the glow and the lighter border.
    property bool pillAlways: false
    signal tabClicked(int index)
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function light(t) { return mixc(cAccent, Qt.rgba(1, 1, 1, 1), t); }

    readonly property color cAccent: theme.accent
    // The line is your accent, lifted toward white so it reads on the dark bands.
    readonly property color lineColor: Qt.rgba(cAccent.r + (1 - cAccent.r) * 0.25,
                                               cAccent.g + (1 - cAccent.g) * 0.25,
                                               cAccent.b + (1 - cAccent.b) * 0.25, 1)

    // The focused tab's fill: your accent at full strength, lifted a little
    // (the bands behind the tabs are its dark shades).
    readonly property color bright: light(0.16)
    readonly property bool brightIsLight: (0.299 * bright.r + 0.587 * bright.g + 0.114 * bright.b) > 0.66
    readonly property bool accentIsLight: (0.299 * cAccent.r + 0.587 * cAccent.g + 0.114 * cAccent.b) > 0.66
    spacing: vpx(34)
    Repeater {
        model: bar.tabs
        delegate: Item {
            readonly property bool on: index === bar.current
            readonly property bool lit: on && bar.focused
            readonly property bool pill: lit || (on && bar.pillAlways)
            width: label.implicitWidth; height: vpx(34)
            // Focused: the lit pill, two soft halos behind it (no blur pass).
            Item {
                visible: parent.pill
                anchors { fill: label; leftMargin: -vpx(12); rightMargin: -vpx(12); topMargin: -vpx(5); bottomMargin: -vpx(5) }
                // The console's: a pill filled with the bright accent, white
                // label, a soft glow of the same color round it.
                Rectangle { visible: lit; anchors.fill: parent; anchors.margins: -vpx(6); radius: vpx(9); color: bar.bright; opacity: 0.18 }
                Rectangle { visible: lit; anchors.fill: parent; anchors.margins: -vpx(3); radius: vpx(6); color: bar.bright; opacity: 0.34 }
                Rectangle {
                    anchors.fill: parent; radius: vpx(4)
                    color: lit ? bar.bright : bar.cAccent
                    border.width: lit ? vpx(1) : 0; border.color: bar.light(0.45)
                }
            }
            Text {
            id: label
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                text: modelData
                color: parent.pill && (parent.lit ? bar.brightIsLight : bar.accentIsLight) ? "#111111" : "white"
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
