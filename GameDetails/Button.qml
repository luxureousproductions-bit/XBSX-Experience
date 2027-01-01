// gameOS theme
// Copyright (C) 2018-2020 Seth Powell 
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <http://www.gnu.org/licenses/>.

import QtQuick 2.15
import "../Global"

FocusScope {
id: root

    property bool selected
    property alias text: buttonlabel.text
    property alias icon: buttonicon.source
    property alias buttonWidth: container.width
    property real buttonMargin: vpx(25)
    property real iconPadding: vpx(30)
    property bool iconVisible: true   // caller can hide the icon (and reclaim its space)
    // The game page's button bar (build 274): a wide button has a least
    // width and its content centred (PLAY, GAME DETAILS); an icon button can
    // carry a small label that shows under it only while it is highlighted.
    property real minWidth: 0
    property string label: ""
    readonly property real contentW: (buttonicon.visible ? buttonicon.width + vpx(15) : 0) + buttonlabel.contentWidth
    readonly property real centreInset: Math.max(0, (container.width - contentW) / 2)
    width: container.width

    signal activated
    signal highlighted

    Rectangle {
    id: container

        width: {
            if (buttonlabel.text === "") return height;
            if (minWidth > 0) return Math.max(minWidth, contentW + buttonMargin * 2);
            var leftEdge = buttonicon.visible ? (buttonicon.x + buttonicon.width + vpx(15)) : buttonMargin;
            return leftEdge + buttonlabel.contentWidth + buttonMargin;
        }
        Behavior on width { NumberAnimation { duration: 100 } }
        height: root.height > 0 ? root.height : vpx(50)
        // A bar of plates, as on the Xbox game page: the highlighted one is
        // the accent colour, the others a dark see-through plate the white
        // icon or text reads on, over art and over the light page alike.
        color: selected ? theme.accent : (whiteBackground ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(0.2, 0.2, 0.2, 0.85))
        radius: vpx(4)

        // The Xbox focus look, on the highlighted button only (build 275):
        // from the plate outward, a thin dark line, a bright ring in a
        // lighter tint of the accent, then a soft accent glow. All of it sits
        // BEHIND the plate (z -1) and outside its edge. The glow is the
        // theme's own Tile Halo (Global/AccentHalo.qml): it fades in as that
        // component always does and follows the Tile Halo setting.
        Item {
        id: focusFrame
            readonly property real gap: Math.max(2, vpx(2))
            readonly property real ring: Math.max(2, vpx(3))
            z: -1
            visible: root.selected
            anchors { fill: parent; margins: -(gap + ring) }
            AccentHalo { active: root.selected; targetRadius: frameRing.radius }
            Rectangle {
            id: frameRing
                anchors.fill: parent
                radius: container.radius + focusFrame.gap + focusFrame.ring
                color: "#0b0b0b"                                   // shows only in the gap
                border.width: focusFrame.ring
                border.color: Qt.lighter(theme.accent, 1.55)
            }
        }
        
        Image {
        id: buttonicon

            source: "../assets/images/icon_play.svg"
            visible: iconVisible
            width: iconVisible ? parent.height - iconPadding : 0
            height: parent.height - iconPadding
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            //opacity: selected ? 1 : 0.2
            Behavior on opacity { NumberAnimation { duration: 100 } }
            scale: (selected ? 1.2 : 1) * togglePop
            Behavior on scale { enabled: !buttonicon.togglePopping; NumberAnimation { duration: 100 } }

            // Pop bounce whenever the icon itself changes (e.g. favorite pin
            // toggling between outline/filled) — kept as a separate multiplier
            // so it doesn't fight the selected-state hover scale above.
            property real togglePop: 1
            property bool togglePopping: false
            onSourceChanged: toggleBounce.restart()
            SequentialAnimation {
                id: toggleBounce
                ScriptAction { script: buttonicon.togglePopping = true }
                NumberAnimation { target: buttonicon; property: "togglePop"; to: 0.55; duration: 90; easing.type: Easing.OutCubic }
                NumberAnimation { target: buttonicon; property: "togglePop"; to: 1.0; duration: 220; easing.type: Easing.OutBack; easing.overshoot: 4 }
                ScriptAction { script: buttonicon.togglePopping = false }
            }

            property real iconMargin: (buttonlabel.text === "") ? iconPadding / 2 : (root.minWidth > 0 ? root.centreInset : buttonMargin)
            anchors { left: parent.left; leftMargin: visible ? iconMargin : 0 }
            //anchors.horizontalCenter: (buttonlabel.text === "") ? parent.horizontalCenter : parent.left
            anchors.verticalCenter: parent.verticalCenter
        }
        
        Text {
        id: buttonlabel

            font.family: subtitleFont.name
            font.pixelSize: fpx(18)
            font.bold: true
            // Always light: the button face is the accent color (or a white
            // outline on transparent), never the page background.
            color: "#ebebeb"
            //opacity: selected ? 1 : 0.2
            visible: text !== ""
            
            anchors {
                left: buttonicon.visible ? buttonicon.right : parent.left
                leftMargin: buttonicon.visible ? vpx(15) : (root.minWidth > 0 ? root.centreInset : buttonMargin)
            }
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // The icon button's name, as the console's tooltip (build 284): a black
    // rounded box above the button, white text, a notch pointing down at
    // the button's centre. Only while it is highlighted.
    Item {
    id: tooltip
        visible: root.label !== "" && root.selected
        z: 20
        width: tipBox.width; height: tipBox.height
        anchors { bottom: container.top; bottomMargin: vpx(14); horizontalCenter: container.horizontalCenter }
        Rectangle {
        id: tipNotch
            width: vpx(10); height: width
            rotation: 45
            color: "#000000"
            // Build 356: the Guide's tooltip outline (build 353): thin white.
            border.width: Math.max(1, Math.round(vpx(1)))
            border.color: "#FFFFFF"
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.bottom }
        }
        Rectangle {
        id: tipBox
            width: tipText.implicitWidth + vpx(16); height: tipText.implicitHeight + vpx(10)
            radius: vpx(3)
            color: "#000000"
            border.width: Math.max(1, Math.round(vpx(1)))
            border.color: "#FFFFFF"
            // (Build 356) The outline runs round the notch, not across it:
            // the box's bottom edge is covered where the notch meets it.
            Rectangle {
                readonly property real lw: Math.max(1, Math.round(vpx(1)))
                width: tipNotch.width * Math.SQRT2 - lw * 3; height: lw
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                color: "#000000"
            }
            Text {
            id: tipText
                anchors.centerIn: parent
                text: root.label
                color: "white"
                font.family: subtitleFont.name; font.pixelSize: fpx(14)
            }
        }
    }

    // Input handling
    Keys.onPressed: {
        if (api.keys.isAccept(event) && !event.isAutoRepeat) {
            event.accepted = true;
            activated();
        }
    }
    // Clickable prompts (theme.qml helpClick): A on the focused item.
    function helpAction(button) {
        if (button !== "accept") return false;
        activated();
        return true;
    }

    // Mouse/touch functionality
    MouseArea {
    id: buttonMouse
        anchors.fill: parent
        hoverEnabled: settings.MouseHover == "Yes"
        // (a tap "enters" as it presses: its own sound follows, no nav click)
        // (Build 503) With hover on, only a pointer that really moved: Qt also
        // "enters" when the bar shifts under a pointer sitting still (Play's
        // text changing, a launch redrawing the page), and that took the
        // focus off the button you pressed (often onto Manage). With hover
        // off, "entered" only comes from a press, so taps are as before.
        function hoverPick() {
            if (hoverEnabled && (!pointerMoved() || root.selected)) return;
            playNavHover(buttonMouse); highlighted();
        }
        onEntered: hoverPick()
        // entered can arrive before the pointer tracker updates (theme.qml
        // pointerMoved); the next nudge counts, as in MediaItem.qml
        onPositionChanged: if (hoverEnabled) hoverPick()
        onExited: {}
        onClicked: activated();
    }
}
