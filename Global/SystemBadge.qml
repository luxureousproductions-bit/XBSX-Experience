// XBSX-Experience – SystemBadge.qml
// The game's system badge on a tile, bottom left, where Xbox puts its
// GAME PASS / Gold / X|S / EA Play marks.
//
// Build 333: Xbox-dashboard-style badges, drawn here in QML (rectangles,
// text, circles; no image files). Which look a system gets is in
// sysbadges.js, the one table to edit. Five looks:
//   xs     bare white letters split by a thin bar, soft shadow (G|B, P|S...)
//   gold   a crisp white block, one black bold word (NES, N64, ARCADE...)
//   pass   a white block, two stacked black lines (GAME BOY / COLOR...)
//   ea     a white roundel with a black mark, then the name in white
//   spine  a case spine down the tile's left edge, the console's colour,
//          a small sphere and the name turned up it (Xbox 360, GameCube...)
// Sizes come from the tile's own size, so they follow the tile-size setting.
// The shadows are a second copy of the text, offset (no blur layers).
//
// Focus: the badge fades out (150 ms) while the tile's name shows, and back
// in after; it no longer moves to the top left. Nothing runs per frame.
//
// `system` is the collection's shortName. With none (an app tile), the old
// ready-made plate (`source`, assets/images/sysbadge/cat_*.png) is used, as
// before: those are app categories, not systems.

import QtQuick 2.15
import "sysbadges.js" as SysBadges

Item {
id: badge

    property string system: ""       // Pegasus shortName: the drawn badge
    property string source: ""       // an app category's plate (no system)
    property string fallback: ""     // (kept for callers; unused by drawn badges)
    property bool focused: false
    property bool reduceMotion: false

    readonly property var spec: system !== "" ? SysBadges.badgeFor(system) : null
    // The tile's short side: every size below is a share of it.
    readonly property real s: Math.max(1, Math.min(width, height))
    readonly property real m: Math.round(s * 0.05)              // the corner margin
    function px(v) { return Math.max(vpx(7), Math.round(v)); }   // a font size, never tiny

    opacity: focused ? 0 : 1
    visible: opacity > 0
    Behavior on opacity { enabled: !badge.reduceMotion; NumberAnimation { duration: animMs(150) } }

    Loader {
        anchors.fill: parent
        active: !!badge.spec
        sourceComponent: !badge.spec ? null
                       : badge.spec.f === "xs" ? xsLook
                       : badge.spec.f === "pass" ? passLook
                       : badge.spec.f === "ea" ? eaLook
                       : badge.spec.f === "spine" ? spineLook
                       : goldLook
    }

    // ── X|S: bare letters and a thin bar, no plate ─────────────────────────
    Component {
    id: xsLook
        Item {
            readonly property real fs: badge.px(badge.s * 0.15)
            readonly property real off: Math.max(1, Math.round(fs * 0.06))
            Row {
            id: xsRow
                x: badge.m; y: parent.height - badge.m - height
                spacing: Math.round(fs * 0.32)
                ShadowText { text: badge.spec.a; size: fs; off: off }
                Item {
                    width: Math.max(1, Math.round(fs * 0.07)); height: fs
                    anchors.verticalCenter: parent.verticalCenter
                    Rectangle { x: off; y: off + Math.round(fs * 0.1); width: parent.width; height: Math.round(fs * 0.8); color: "black"; opacity: 0.45 }
                    Rectangle { y: Math.round(fs * 0.1); width: parent.width; height: Math.round(fs * 0.8); color: "white" }
                }
                ShadowText { text: badge.spec.b; size: fs; off: off }
            }
        }
    }

    // ── Gold: a white block, one black bold word ───────────────────────────
    Component {
    id: goldLook
        Item {
            readonly property real bh: Math.round(badge.s * 0.14)
            Rectangle {
                x: badge.m; y: parent.height - badge.m - height
                height: parent.bh
                width: Math.min(parent.width - 2 * badge.m, Math.round(goldText.implicitWidth + parent.bh * 0.56))
                color: "white"
                Text {
                id: goldText
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - parent.height * 0.4)
                    text: badge.spec.t
                    color: "black"
                    font.family: subtitleFont.name; font.bold: true
                    font.pixelSize: badge.px(parent.height * 0.62)
                    elide: Text.ElideRight
                }
            }
        }
    }

    // ── Game Pass: a white block, two stacked black lines ──────────────────
    Component {
    id: passLook
        Item {
            readonly property real bh: Math.round(badge.s * 0.21)
            readonly property real fs: badge.px(bh * 0.37)
            Rectangle {
                x: badge.m; y: parent.height - badge.m - height
                height: parent.bh
                width: Math.round(Math.max(passA.implicitWidth, passB.implicitWidth) + parent.bh * 0.36)
                color: "white"
                Column {
                    anchors.centerIn: parent
                    spacing: -Math.round(parent.parent.fs * 0.12)
                    Text { id: passA; text: badge.spec.t;  color: "black"; font.family: subtitleFont.name; font.bold: true; font.pixelSize: parent.parent.parent.fs; lineHeight: 0.92 }
                    Text { id: passB; text: badge.spec.t2; color: "black"; font.family: subtitleFont.name; font.bold: true; font.pixelSize: parent.parent.parent.fs; lineHeight: 0.92 }
                }
            }
        }
    }

    // ── EA Play: a white roundel with a mark, then the name, no plate ──────
    Component {
    id: eaLook
        Item {
            readonly property real d: Math.round(badge.s * 0.16)
            readonly property real off: Math.max(1, Math.round(d * 0.05))
            Row {
                x: badge.m; y: parent.height - badge.m - height
                spacing: Math.round(parent.d * 0.22)
                Item {
                    width: parent.parent.d; height: width
                    anchors.verticalCenter: parent.verticalCenter
                    Rectangle { x: parent.parent.parent.off; y: x; width: parent.width; height: width; radius: width / 2; color: "black"; opacity: 0.4 }
                    Rectangle {
                        width: parent.width; height: width; radius: width / 2; color: "white"
                        Text {
                            anchors.centerIn: parent
                            text: badge.spec.mark
                            color: "black"
                            font.family: subtitleFont.name; font.bold: true
                            font.pixelSize: badge.px(parent.width * 0.42)
                        }
                    }
                }
                ShadowText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: badge.spec.name; size: badge.px(parent.parent.d * 0.56); off: parent.parent.off
                    family: bodyFont.name; bold: false
                }
            }
        }
    }

    // ── Xbox 360: a case spine down the left edge ──────────────────────────
    Component {
    id: spineLook
        Item {
            readonly property real w: Math.max(vpx(12), Math.round(badge.s * 0.13))
            Rectangle {
            id: spine
                width: parent.w; height: parent.height
                color: badge.spec.color
                // The thin light edge on the case's open side
                Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: Math.max(1, Math.round(parent.width * 0.06)); color: badge.spec.edge }
                // The sphere: a disc lit from above (a plain gradient)
                Rectangle {
                id: sphere
                    width: Math.round(parent.width * 0.62); height: width; radius: width / 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: -Math.round(parent.width * 0.03)
                    y: parent.height - Math.round(parent.width * 0.35) - height
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.lighter(badge.spec.color, 1.9) }
                        GradientStop { position: 0.55; color: Qt.lighter(badge.spec.color, 1.15) }
                        GradientStop { position: 1.0; color: Qt.darker(badge.spec.color, 1.5) }
                    }
                    border.width: Math.max(1, Math.round(width * 0.06))
                    border.color: Qt.darker(badge.spec.color, 1.3)
                }
                // The name, turned to read up the spine, above the sphere
                Text {
                    text: badge.spec.name
                    color: badge.spec.ink
                    font.family: subtitleFont.name; font.bold: true
                    font.pixelSize: badge.px(spine.width * 0.5)
                    font.letterSpacing: Math.round(spine.width * 0.03)
                    rotation: -90
                    transformOrigin: Item.TopLeft
                    x: Math.round((spine.width - height) / 2) - Math.round(spine.width * 0.03)
                    y: sphere.y - Math.round(spine.width * 0.35)
                }
            }
        }
    }

    // ── An app category's plate (no system): as before ─────────────────────
    Image {
        visible: !badge.spec && badge.source !== "" && status === Image.Ready
        anchors { left: parent.left; leftMargin: badge.m; bottom: parent.bottom; bottomMargin: badge.m }
        height: Math.round(badge.s * 0.14)
        width: Math.min(parent.width * 0.6, height * (implicitHeight > 0 ? implicitWidth / implicitHeight : 1.25))
        source: !badge.spec ? badge.source : ""
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        sourceSize.height: Math.round(height * 2)
        asynchronous: true; cache: true; smooth: true
    }
}
