// XBSX-Experience – CardFocus.qml
// The game card's focus look, the same as on the button bar under it
// (GameDetails/Button.qml, build 275): from the item outward, a thin dark
// line, a bright ring in a lighter tint of the accent, then the theme's soft
// Tile Halo glow. Place it inside the tile or panel it frames:
//
//   CardFocus { active: tile.selected; targetRadius: tile.radius }
//
// It sits BEHIND its parent (z -1) and outside its edge, so the parent must
// be opaque while it is highlighted (the glow is a solid shape).

import QtQuick 2.15
import "../Global"

Item {
id: focusFrame

    property bool active: false
    property real targetRadius: 0
    readonly property real gap: Math.max(2, vpx(2))
    readonly property real ring: Math.max(2, vpx(3))

    z: -1
    visible: active
    anchors { fill: parent; margins: -(gap + ring) }

    AccentHalo { active: focusFrame.active; targetRadius: frameRing.radius }
    Rectangle {
    id: frameRing
        anchors.fill: parent
        radius: focusFrame.targetRadius + focusFrame.gap + focusFrame.ring
        color: "#0b0b0b"                                   // shows only in the gap
        border.width: focusFrame.ring
        border.color: Qt.lighter(theme.accent, 1.55)
    }
}
