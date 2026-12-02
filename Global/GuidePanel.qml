// XBSX-Experience – GuidePanel.qml (build 346)
// One of the console's panels that stack over the Guide (My games & apps,
// Move groups; Global/AppDrawer.qml places them): flat in the menu's panel
// colour, rounded at the top, running off the foot of the screen, its
// title top left. t (0 hidden … 1 in) fades it in and slides it in from the
// right (build 349, as on the console): t is linear time, and the slide
// eases out of it (cubic) while the fade is done in the first fadeFrac of
// it. shift moves it sideways while it's parked under another panel; dim
// darkens it while another panel stacks over it. What it holds
// sits under the title. (Sizes: the console's at 1080p, in the theme's
// 720p vpx.)

import QtQuick 2.15

Rectangle {
id: gp

    property string title: ""
    property real t: 0
    property real dim: 0
    // How far right of its spot it starts (build 349).
    property real slideFrom: vpx(33)
    // The part of t the fade-in takes.
    property real fadeFrac: 0.36
    // Sideways offset while parked under another panel (px; negative = left).
    property real shift: 0
    default property alias content: body.data
    // A click on it while it is dimmed (the host goes back to it).
    signal dimClicked()

    radius: vpx(14)
    color: menuPal.panel
    // Only opacity and a translate move (no re-layout).
    opacity: Math.min(1, t / fadeFrac)
    visible: t > 0.001
    transform: Translate { x: gp.slideFrom * Math.pow(1 - gp.t, 3) + gp.shift }

    // Clicks and the wheel stop here, so the Guide's scrim under the panel
    // doesn't take them (it closes the Guide).
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onWheel: wheel.accepted = true
    }

    Text {
    id: head
        x: vpx(19); y: vpx(12)
        width: gp.width - x - vpx(16)
        text: gp.title
        color: menuPal.ink
        font.family: titleFont.name
        font.pixelSize: fpx(22)
        elide: Text.ElideRight
    }

    Item {
    id: body
        anchors { fill: parent; topMargin: vpx(50) }
    }

    Rectangle {
        anchors.fill: parent
        radius: gp.radius
        color: "#000000"
        opacity: 0.5 * gp.dim
        visible: opacity > 0.001
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onWheel: wheel.accepted = true
            onClicked: gp.dimClicked()
        }
    }
}
