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
import QtGraphicalEffects 1.15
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

    // Hollow (build 327): nothing inside the frame, for a picture with see-
    // through parts (the box art's 3D box or Miximage), so the art behind
    // the card shows there: the glow's middle is cut out, the ring is
    // drawn without a fill, and the dark gap is a thin ring of its own.
    property bool hollow: false

    // The glow spreads past the frame, so the hollow one is drawn in a box
    // `haloPad` bigger all round (cut there, it would lose its outside).
    readonly property real haloPad: Math.max(vpx(24), Math.min(width, height) * 0.15)
    Item {
    id: haloBox
        anchors.fill: parent; anchors.margins: focusFrame.hollow ? -focusFrame.haloPad : 0
        layer.enabled: focusFrame.hollow
        layer.effect: OpacityMask { maskSource: haloHole; invert: true }
        Item {
            anchors.fill: parent; anchors.margins: focusFrame.hollow ? focusFrame.haloPad : 0
            AccentHalo { active: focusFrame.active; targetRadius: frameRing.radius }
        }
    }
    Item {
    id: haloHole
        visible: false
        anchors.fill: haloBox
        Rectangle {
            anchors.fill: parent; anchors.margins: focusFrame.haloPad + focusFrame.ring
            radius: Math.max(0, frameRing.radius - focusFrame.ring)
            color: "black"
        }
    }
    Rectangle {
    id: frameRing
        anchors.fill: parent
        radius: focusFrame.targetRadius + focusFrame.gap + focusFrame.ring
        color: focusFrame.hollow ? "transparent" : "#0b0b0b"   // shows only in the gap
        border.width: focusFrame.ring
        border.color: Qt.lighter(theme.accent, 1.55)
    }
    Rectangle {
        visible: focusFrame.hollow                          // the gap, on its own
        anchors.fill: parent; anchors.margins: focusFrame.ring
        radius: Math.max(0, frameRing.radius - focusFrame.ring)
        color: "transparent"
        border.width: focusFrame.gap
        border.color: "#0b0b0b"
    }
}
