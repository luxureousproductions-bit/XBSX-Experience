// XBSX-Experience – SystemBadge.qml
// The game's system badge, small, in the bottom-left corner of a tile: where
// Xbox puts its GAME PASS / EA Play marks. Full library shows it on the All
// games tab, where the tiles mix systems; a system's own tab doesn't.
//
// The badge is a ready-made plate (assets/images/sysbadge/<system>.png, made
// by tools/make_sysbadges.py from the system logo): compact for an emblem,
// wide for a wordmark. A system with no badge falls back to its plain logo
// over a soft dark corner. Built only where it's shown (a Loader in the
// tiles), so Home and the system tabs pay nothing for it. Every tile of one
// system asks for the same file at the same size, so it's decoded once.

import QtQuick 2.15

Item {
id: badge

    property string source: ""       // the badge plate
    property string fallback: ""     // the plain logo, if there is no plate
    property string mark: ""         // a number beside it (switch2: "2"), SystemMark.qml
    // On focus the badge fades out of the bottom-left corner and in at the
    // top-left, leaving the corner to the name bar. Two copies of the same
    // (cached) plate, cross-faded; no layout animates.
    property bool atTop: false
    property bool reduceMotion: false
    // The badge's height: about a quarter of the tile, within limits.
    readonly property real badgeH: Math.max(vpx(20), Math.min(vpx(30), height * 0.24))
    readonly property bool usePlate: source !== "" && plate.status !== Image.Error

    Image {
    id: plate
        anchors { left: parent.left; leftMargin: vpx(6); bottom: parent.bottom; bottomMargin: vpx(6) }
        height: badge.badgeH
        width: Math.min(parent.width * 0.6, height * (implicitHeight > 0 ? implicitWidth / implicitHeight : 1.25))
        source: badge.source
        visible: badge.usePlate && status === Image.Ready && opacity > 0
        opacity: badge.atTop ? 0 : 1
        Behavior on opacity { enabled: !badge.reduceMotion; NumberAnimation { duration: animMs(160) } }
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        sourceSize.height: Math.round(badge.badgeH * 2)
        asynchronous: true; cache: true; smooth: true
    }
    Image {
    id: plateTop
        anchors { left: parent.left; leftMargin: vpx(6); top: parent.top; topMargin: vpx(6) }
        height: plate.height; width: plate.width
        source: badge.atTop || opacity > 0 ? badge.source : ""
        visible: badge.usePlate && opacity > 0
        opacity: badge.atTop ? 1 : 0
        Behavior on opacity { enabled: !badge.reduceMotion; NumberAnimation { duration: animMs(160) } }
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        sourceSize.height: Math.round(badge.badgeH * 2)
        asynchronous: true; cache: true; smooth: true
    }

    // (the bottom plate's, and the top copy's: each follows its own fade)
    SystemMark { target: plate; label: badge.mark; plate: true }
    SystemMark { target: plateTop; label: badge.mark; plate: true }

    // Fallback: the logo over a dark corner.
    Rectangle {
        visible: !badge.usePlate && logo.status === Image.Ready
        anchors { left: parent.left; bottom: parent.bottom }
        width: Math.min(parent.width, logo.paintedWidth + vpx(36))
        height: badge.badgeH + vpx(16)
        opacity: 0.85
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.5) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0) }
        }
    }
    Image {
    id: logo
        anchors { left: parent.left; leftMargin: vpx(7); bottom: parent.bottom; bottomMargin: vpx(7) }
        width: parent.width * 0.5
        height: badge.badgeH * 0.7
        source: badge.usePlate ? "" : badge.fallback
        visible: !badge.usePlate
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        sourceSize.height: Math.round(badge.badgeH * 1.4)
        asynchronous: true; cache: true; smooth: true
    }
    SystemMark { target: logo; label: badge.mark }
}
