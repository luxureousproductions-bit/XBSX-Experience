// XboxOSv2 – SystemBadge.qml
// The game's system logo, small and in full color, in the bottom-left corner
// of a tile: where Xbox puts its X|S mark. Full library shows it on the
// All games tab, where the tiles mix systems; a system's own tab doesn't.
//
// A soft dark corner sits under it so a light logo still reads on light art.
// The tiles build this only when they're given a logo (a Loader), so Home and
// the system tabs pay nothing for it. Every tile of one system asks for the
// same file at the same size, so Qt decodes each logo once and shares it.

import QtQuick 2.15

Item {
id: badge

    property string source: ""
    // The logo's height; its width follows the logo, up to half the tile.
    readonly property real logoH: Math.max(vpx(13), Math.min(vpx(20), height * 0.11))

    Rectangle {
        visible: logo.status === Image.Ready
        anchors { left: parent.left; bottom: parent.bottom }
        width: Math.min(parent.width, logo.paintedWidth + vpx(36))
        height: badge.logoH + vpx(22)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.5) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0) }
        }
        // Fades upward too: a second, vertical pass would be another node per
        // tile, so the box is just kept short.
        opacity: 0.85
    }
    Image {
    id: logo
        anchors { left: parent.left; leftMargin: vpx(7); bottom: parent.bottom; bottomMargin: vpx(7) }
        width: parent.width * 0.5
        height: badge.logoH
        source: badge.source
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        sourceSize.height: Math.round(badge.logoH * 2)
        asynchronous: true; cache: true; smooth: true
    }
}
