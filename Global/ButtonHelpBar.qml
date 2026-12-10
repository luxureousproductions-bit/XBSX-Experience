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
import QtQuick.Layouts 1.15

Item {
id: root

    // Clicking (or tapping) a prompt does what pressing its button does.
    // The bar only reports which one; theme.qml routes it down the focus
    // chain, the same path the key itself takes.
    signal promptClicked(string button)
    signal leftPromptClicked()

    // What the bar shows, from the screen's model: no A, B or Y (like the
    // console, everyone knows A selects, B goes back and Y searches), and
    // More options (Start) always leftmost of the screen's prompts, so it
    // sits to the left of X. Re-read when a screen edits its model in place.
    //
    // Build 385 (Odin fan log): this was a binding that returned a NEW array
    // every time anything it read changed, and the Repeater below rebuilds
    // every prompt for a new array, even an identical one. On Home the
    // collection rows' More options reads the focused tile (menuOff), so
    // every move re-made the bar; reading that during the binding could
    // also change it (the "Binding loop detected for property shown"
    // warnings). And the model was watched with a Connections whose target
    // followed the screen's model: each switch logged a deprecation warning
    // (ButtonHelpBar.qml:34 in lastrun.log, once a move). Now: the model's
    // change signals are wired in script (no Connections, no warning), the
    // list is worked out after the change (Qt.callLater, not a binding: no
    // loop), and handed to the Repeater only when what it shows changed.
    property var shown: []
    property string shownSig: ""
    readonly property var watchModel: (currentHelpbarModel && typeof currentHelpbarModel === "object") ? currentHelpbarModel : null
    property var wired: null
    property bool refreshPending: false
    function bump() {
        if (refreshPending) return;
        refreshPending = true;
        Qt.callLater(root.refresh);
    }
    function wire(m) {
        var sigs = ["dataChanged", "rowsInserted", "rowsRemoved", "modelReset", "menuOffChanged"], k;
        if (wired) for (k = 0; k < sigs.length; k++) { try { if (wired[sigs[k]]) wired[sigs[k]].disconnect(root.bump); } catch (e) {} }
        wired = m;
        if (m) for (k = 0; k < sigs.length; k++) { try { if (m[sigs[k]]) m[sigs[k]].connect(root.bump); } catch (e2) {} }
    }
    onWatchModelChanged: { wire(watchModel); bump(); }
    onShowAllChanged: bump()
    Component.onCompleted: { wire(watchModel); refresh(); }
    Component.onDestruction: wire(null)
    function refresh() {
        refreshPending = false;
        var m = watchModel, out = [], menu = [];
        if (m && m.count !== undefined) {
            // A model can drop its More options prompt while what's focused has
            // none (menuOff: Start then goes to Pegasus' own menu).
            var menuOff = m.menuOff === true;
            for (var i = 0; i < m.count; i++) {
                var it = m.get(i); if (!it) continue;
                var b = it.button;
                // A screen can keep one (keep: true): Settings shows Y Search, as the console does.
                // (and a screen can show them all: showAll, Discover)
                if ((b === "accept" || b === "cancel" || b === "filters") && it.keep !== true && !root.showAll) continue;
                var o = { name: it.name, button: b, icon: (it.icon !== undefined && it.icon !== null) ? it.icon : "",
                          // A second glyph, for a prompt that pairs two buttons
                          // (LB / RB, the D-pad's left / right): build 316.
                          button2: (it.button2 !== undefined && it.button2 !== null) ? it.button2 : "",
                          icon2: (it.icon2 !== undefined && it.icon2 !== null) ? it.icon2 : "" };
                if (b === "menu") { if (!menuOff) menu.push(o); } else out.push(o);
            }
        }
        out = out.concat(menu);   // right to left: the last is leftmost
        var sig = JSON.stringify(out);
        if (sig === shownSig) return;
        shownSig = sig;
        shown = out;
    }

    Component {
        id: buttonhelpDelegate
        Item {
        readonly property string button: modelData.button
        readonly property string name: modelData.name
        readonly property string icon: modelData.icon
        readonly property string button2: modelData.button2 || ""
        readonly property string icon2: modelData.icon2 || ""
        width: promptRow.width
        height: promptRow.height
        opacity: promptMouse.pressed ? 0.6 : 1
        MouseArea {
        id: promptMouse
            anchors.fill: parent
            anchors.margins: -vpx(6)          // a little easier to hit
            cursorShape: Qt.PointingHandCursor
            onClicked: root.promptClicked(button)
        }
        Row {
        id: promptRow
            spacing: 10
            Image {
                // An entry may supply its own icon instead of a controller
                // glyph — used for buttons Pegasus has no mapping for, like
                // Select. Only the taken branch of the ternary evaluates, so
                // processButtonArt() isn't called for custom-icon entries.
                source: icon !== ""
                        ? icon
                        : "../assets/images/controller/" + processButtonArt(button) + ".png"
                width: vpx(30)
                height: vpx(30)
                sourceSize { width: Math.round(vpx(30) * 2); height: Math.round(vpx(30) * 2) }
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: true
            }
            Image {
                visible: button2 !== "" || icon2 !== ""
                source: !visible ? "" : icon2 !== ""
                        ? icon2
                        : "../assets/images/controller/" + processButtonArt(button2) + ".png"
                width: vpx(30)
                height: vpx(30)
                sourceSize { width: Math.round(vpx(30) * 2); height: Math.round(vpx(30) * 2) }
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: true
            }
            Text { 
                text: name
                font.family: subtitleFont.name
                font.pixelSize: fpx(16)
                color: promptColor
                height: vpx(30)   // the icon's height: parent.height was circular (the Row takes its height from this)
                verticalAlignment: Text.AlignVCenter
            }
        }
        }
    }

    // Xbox's prompt pill (My games & apps): the right-hand prompts on one
    // dark rounded plate, so they read over tiles. Off unless the screen
    // asks for it (theme.qml: Full library).
    property bool pill: false
    // Every prompt of the model, A, B and Y included (Discover).
    property bool showAll: false
    Rectangle {
        visible: root.pill && promptList.width > 0
        anchors { right: parent.right; rightMargin: -vpx(14); top: parent.top; topMargin: -vpx(7) }
        width: promptList.contentWidth + vpx(28); height: vpx(40)
        radius: vpx(6)
        // The console's: black, a little over half opaque (measured 45-55 %
        // over its dashboard; 0.45 is the console's, measured over its art and its dark
        // Settings background).
        color: "#000000"; opacity: 0.45
    }

    // Right-aligned, first entry rightmost. A Row, not a ListView: A and B
    // aren't shown (like the console, everyone knows A selects and B goes
    // back), and a Row skips hidden prompts without leaving their spacing.
    // Screens keep them in their models; the bar just leaves them out.
    Row {
    id: promptList
        anchors { right: parent.right; top: parent.top }
        layoutDirection: Qt.RightToLeft
        spacing: vpx(20)
        readonly property real contentWidth: width
        Repeater {
            model: root.shown
            delegate: buttonhelpDelegate
        }
        // In the pill, Guide (Select) is its first prompt: leftmost.
        Item {
            visible: root.pill && root.leftPromptText !== ""
            width: pillGuide.width; height: pillGuide.height
            opacity: pillGuideMouse.pressed ? 0.6 : 1
            Row {
            id: pillGuide
                spacing: 10
                Image {
                    source: root.leftPromptIcon
                    width: vpx(30); height: vpx(30)
                    sourceSize { width: Math.round(vpx(30) * 2); height: Math.round(vpx(30) * 2) }
                    fillMode: Image.PreserveAspectFit
                    smooth: true; asynchronous: true
                    visible: root.leftPromptIcon !== ""
                }
                Text {
                    text: root.leftPromptText
                    font.family: subtitleFont.name; font.pixelSize: fpx(16)
                    color: promptColor
                    height: vpx(30); verticalAlignment: Text.AlignVCenter
                }
            }
            MouseArea {
            id: pillGuideMouse
                anchors.fill: parent; anchors.margins: -vpx(6)
                cursorShape: Qt.PointingHandCursor
                onClicked: root.leftPromptClicked()
            }
        }
    }

    // Standalone prompt pinned to the far left, clear of the right-aligned
    // group above. Set leftPromptText to show it; empty hides it entirely.
    property string leftPromptText: ""
    property string leftPromptIcon: ""
    property real   leftPromptNudge: 0
    // Prompt text color, set by theme.qml (see helpPromptColor there).
    property color  promptColor: theme.text

    // Mirrors buttonhelpDelegate exactly: same spacing, same sizes, and the
    // same vertical treatment. The ListView above anchors.fill and lays its
    // rows out from the TOP of the bar, so centring this one instead is what
    // made "Apps" sit lower than everything else.
    Row {
    id: leftPrompt
        opacity: leftMouse.pressed ? 0.6 : 1
        anchors {
            left: parent.left
            top: parent.top
            // Level with the right-hand prompts everywhere except the three
            // RetroAchievements pages, where those prompts sit lower and the
            // Apps prompt has to follow them.
            // Set by theme.qml per screen (this file's own id is `root`, so
            // the theme's state isn't reachable from here).
            topMargin: leftPromptNudge
        }
        spacing: 10
        visible: leftPromptText !== "" && !root.pill    // in the pill it's the pill's first prompt

        Image {
            source: leftPromptIcon
            width: vpx(30); height: vpx(30)
            sourceSize { width: Math.round(vpx(30) * 2); height: Math.round(vpx(30) * 2) }
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: true
            visible: leftPromptIcon !== ""
        }
        Text {
            text: leftPromptText
            font.family: subtitleFont.name
            font.pixelSize: fpx(16)
            color: promptColor
            height: vpx(30)   // the icon's height (see above)
            verticalAlignment: Text.AlignVCenter
        }
    }
    // Click area for Apps: a sibling over the Row, so the Row doesn't lay
    // it out as one more item.
    MouseArea {
    id: leftMouse
        anchors.fill: leftPrompt
        anchors.margins: -vpx(6)
        enabled: leftPrompt.visible
        cursorShape: Qt.PointingHandCursor
        onClicked: root.leftPromptClicked()
    }

    visible: currentHelpbarModel ? true : false

    // Processes the button and will display the correct art based on the button mappings set in Pegasus
    // Necessary as we can't use script in the ListModel
    function processButtonArt(button) {
        var buttonModel;
        switch (button) {
            case "accept":
            buttonModel = api.keys.accept;
            break;
            case "cancel":
            buttonModel = api.keys.cancel;
            break;
            case "filters":
            buttonModel = api.keys.filters;
            break;
            case "details":
            buttonModel = api.keys.details;
            break;
            case "nextPage":
            buttonModel = api.keys.nextPage;
            break;
            case "prevPage":
            buttonModel = api.keys.prevPage;
            break;
            case "pageUp":
            buttonModel = api.keys.pageUp;
            break;
            case "pageDown":
                buttonModel = api.keys.pageDown;
                break;
            case "menu":   // Start (controller/11.png)
                buttonModel = api.keys.menu;
                break;
            default:
            buttonModel = api.keys.accept;
        }

        // `i < length`: the loop used to test `buttonModel.length` alone, so a
        // key with no controller binding ran past the end and threw.
        for (var i = 0; i < buttonModel.length; i++) {
            if (buttonModel[i].name().includes("Gamepad")) {
            var buttonValue = buttonModel[i].key.toString(16)
            // Last hex digit of the gamepad key = button index (A 0 ... Select a,
            // Start b); the glyph files are named in decimal (10.png, 11.png)
            return String(parseInt(buttonValue.substring(buttonValue.length-1, buttonValue.length), 16));
            }
        }
        // A key with no controller binding (keyboard-only on PC) gets the
        // default controller glyph instead of no icon.
        return defaultButtonArt[button] || "0";
    }
    // Default glyph per action (Pegasus's default controller layout).
    readonly property var defaultButtonArt: ({ accept: "0", cancel: "1", details: "2", filters: "3",
                                               prevPage: "4", nextPage: "5", pageUp: "6", pageDown: "7", menu: "11" })
    
}