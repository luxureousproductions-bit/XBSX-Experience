// XBSX-Experience – ColorTileGrid.qml (build 424)
// The console's colour page (refs P18-P22): a grid of plain colour tiles in
// two rows, filled column by column, sliding sideways to keep the focused
// tile in view, a Save button under it, and the page title naming the
// selected tile ("My color - Azure").
//
// Reusable: the host gives the colours, the title and what Save does.
//   colors      [{ name, color, custom, hue }]; a custom tile shows the
//               pencil (or, with hue, a colour spectrum: build 425's Solid
//               colors) and asks the host to open its own picker
//               (customRequested)
//   title       "My color"; the selected tile's name follows it (showName)
//   open(sel)   shows it with tile `sel` selected and focused; -1 = none
//               selected yet (the first tile focused, no check)
//   saved(i)    Save: the host writes tile i and calls close()
//   cancelled() B: nothing changes; the host calls close()
//
// Controls: the D-pad moves (Left / Right a column, Up / Down a row; Down
// from the second row goes to Save, Up comes back); A selects a tile (the
// corner check moves) or opens the custom tile's picker; A on Save saves;
// B leaves. Mouse / touch: hover (if on) focuses, a tap selects, the wheel
// and a flick slide the grid.
import QtQuick 2.15
import "../Global"

FocusScope {
id: cgrid

    visible: false

    property string title: ""
    property bool showName: true
    property var colors: []
    property int selected: 0
    property int current: 0
    property bool onSave: false
    // Where the host's page title and content sit, so this lines up with them.
    property real leftX: 0
    property real titleY: 0
    property real bodyY: 0
    property color bg: "#000000"
    property color ink: "#ffffff"

    readonly property int rows: 2
    readonly property real tileW: vpx(166)
    readonly property real tileH: vpx(142)
    readonly property real gap: vpx(8)
    readonly property real edge: vpx(13)                 // the focus frame's reach (FocusFrame.reach + 1)
    readonly property real rightPad: vpx(40)             // a strip of the next column shows, as on the console (P19)
    readonly property real viewW: flick.width - edge * 2 - rightPad
    readonly property int cols: Math.ceil(colors.length / rows)
    readonly property real contentW: cols * tileW + (cols - 1) * gap

    signal saved(int index)
    signal cancelled()
    signal customRequested(int index)

    function nameOf(i) { var c = colors[i]; return c ? c.name : ""; }
    function open(sel) {
        selected = Math.max(-1, Math.min(colors.length - 1, sel));
        current = Math.max(0, selected);
        onSave = false;
        visible = true;
        forceActiveFocus();
        panAnim.stop();
        flick.contentX = 0;
        keepVisible(false);
    }
    function close() { visible = false; }

    // ── Moving ───────────────────────────────────────────────────────────
    function go(i) {
        if (i < 0 || i >= colors.length) return false;
        onSave = false;
        if (i !== current) { current = i; playNav(); }
        keepVisible(true);
        return true;
    }
    function moveBy(dx, dy) {
        if (onSave) {
            if (dy < 0) { onSave = false; playNav(); keepVisible(true); }
            return;
        }
        var col = Math.floor(current / rows), row = current % rows;
        if (dx !== 0) { go(current + dx * rows) || (dx > 0 && go(colors.length - 1)); return; }
        if (dy > 0) {
            if (row < rows - 1 && current + 1 < colors.length) go(current + 1);
            else { onSave = true; playNav(); }
        } else if (row > 0) go(current - 1);
    }
    function activate(i) {
        var c = colors[i]; if (!c) return;
        if (c.custom) { playAccept(); customRequested(i); return; }
        if (selected !== i) selected = i;
        playToggle();
    }
    // Just enough sideways that the focused column (and its frame) is whole.
    function keepVisible(animate) {
        var x = Math.floor(current / rows) * (tileW + gap);
        var vis = viewW, left = flick.contentX, to = left;
        if (x < left) to = x;
        else if (x + tileW > left + vis) to = x + tileW - vis;
        to = Math.max(0, Math.min(Math.max(0, contentW - vis), to));
        if (Math.abs(to - left) < 0.5) return;
        panAnim.stop();
        if (animate) { panAnim.to = to; panAnim.start(); } else flick.contentX = to;
    }
    // Wheel: a column per notch, without moving the focus.
    property int wheelAcc: 0
    function wheelBy(dy) {
        wheelAcc += dy;
        var step = 0;
        while (wheelAcc >= 120)  { wheelAcc -= 120; step--; }
        while (wheelAcc <= -120) { wheelAcc += 120; step++; }
        if (step === 0) return;
        var vis = viewW;
        var to = Math.max(0, Math.min(Math.max(0, contentW - vis), flick.contentX + step * (tileW + gap)));
        panAnim.stop(); panAnim.to = to; panAnim.start();
    }

    Keys.onLeftPressed:  { event.accepted = true; if (!onSave) moveBy(-1, 0); }
    Keys.onRightPressed: { event.accepted = true; if (!onSave) moveBy(1, 0); }
    Keys.onUpPressed:    { event.accepted = true; moveBy(0, -1); }
    Keys.onDownPressed:  { event.accepted = true; moveBy(0, 1); }
    Keys.onPressed: {
        if (api.keys.isAccept(event)) {
            event.accepted = true;
            if (event.isAutoRepeat) return;
            if (onSave) { playAccept(); saved(selected); } else activate(current);
        } else if (api.keys.isCancel(event)) {
            event.accepted = true;
            if (!event.isAutoRepeat) { playBack(); cancelled(); }
        } else if (api.keys.isFilters(event) || api.keys.isDetails(event)
                   || api.keys.isPrevPage(event) || api.keys.isNextPage(event)) {
            event.accepted = true;                         // nothing else here
        }
    }

    // The page under it doesn't show through.
    Rectangle {
        anchors.fill: parent
        color: cgrid.bg
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: { wheel.accepted = true; cgrid.wheelBy(wheel.angleDelta.y); } }
    }

    // "My color - Azure"
    Text {
        x: cgrid.leftX
        y: cgrid.titleY - height / 2
        width: parent.width - x - vpx(240)
        text: (cgrid.showName && cgrid.selected >= 0) ? cgrid.title + " - " + cgrid.nameOf(cgrid.selected) : cgrid.title
        color: cgrid.ink
        font.family: titleFont.name
        font.pixelSize: spx(31)
        elide: Text.ElideRight
    }

    Flickable {
    id: flick
        // Outset by `edge` so the focus frame isn't clipped; runs to the
        // screen's right edge, as on the console.
        x: cgrid.leftX - cgrid.edge
        y: cgrid.bodyY - cgrid.edge
        width: cgrid.width - x
        height: cgrid.rows * cgrid.tileH + (cgrid.rows - 1) * cgrid.gap + cgrid.edge * 2
        contentWidth: cgrid.contentW + cgrid.edge * 2 + vpx(40)
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        onMovementStarted: panAnim.stop()
        NumberAnimation { id: panAnim; target: flick; property: "contentX"; duration: animMs(200); easing.type: Easing.OutQuad }

        Repeater {
            model: cgrid.colors.length
            delegate: Item {
            id: tile
                readonly property var c: cgrid.colors[index] || ({})
                readonly property bool focused: cgrid.activeFocus && !cgrid.onSave && index === cgrid.current
                x: cgrid.edge + Math.floor(index / cgrid.rows) * (cgrid.tileW + cgrid.gap)
                y: cgrid.edge + (index % cgrid.rows) * (cgrid.tileH + cgrid.gap)
                width: cgrid.tileW; height: cgrid.tileH

                Rectangle { visible: tile.c.hue !== true; anchors.fill: parent; color: tile.c.color || "#737373" }
                // (Build 425) A spectrum in place of the colour: the hues
                // across, lighter at the top and deeper at the bottom.
                Rectangle {
                    visible: tile.c.hue === true
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0;   color: "#ff0000" }
                        GradientStop { position: 0.167; color: "#ffff00" }
                        GradientStop { position: 0.333; color: "#00ff00" }
                        GradientStop { position: 0.5;   color: "#00ffff" }
                        GradientStop { position: 0.667; color: "#0000ff" }
                        GradientStop { position: 0.833; color: "#ff00ff" }
                        GradientStop { position: 1.0;   color: "#ff0000" }
                    }
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.55) }
                            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0) }
                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.3) }
                        }
                    }
                }
                // The custom tile: the pencil in the middle.
                Image {
                    visible: tile.c.custom === true && tile.c.hue !== true
                    anchors.centerIn: parent
                    width: vpx(24); height: width
                    source: "../assets/images/fluent/pencil.svg"
                    sourceSize: Qt.size(vpx(48), vpx(48)); smooth: true
                }
                // Selected: a white corner with the check in it.
                Item {
                    visible: index === cgrid.selected
                    anchors { top: parent.top; right: parent.right }
                    width: vpx(44); height: width
                    clip: true
                    Rectangle {
                        width: parent.width * 1.4142; height: width
                        x: parent.width - width / 2; y: -height / 2
                        rotation: 45
                        antialiasing: true
                        color: "#ffffff"
                    }
                    Image {
                        anchors { top: parent.top; right: parent.right; topMargin: vpx(3); rightMargin: vpx(3) }
                        width: vpx(19); height: width
                        source: "../assets/images/fluent/checkmark_dark.svg"
                        sourceSize: Qt.size(vpx(38), vpx(38)); smooth: true
                    }
                }
                Loader {
                    anchors.fill: parent
                    active: tile.focused
                    z: 2
                    sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: 0; glowStrength: tileHaloLive ? 0.45 : 0 } }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: settings.MouseHover == "Yes"
                    function hoverPick() {
                        if (!pointerMoved()) return;
                        if (!cgrid.activeFocus) cgrid.forceActiveFocus();
                        cgrid.go(index);
                    }
                    onEntered: hoverPick()
                    onPositionChanged: hoverPick()
                    onClicked: {
                        cgrid.forceActiveFocus();
                        cgrid.onSave = false;
                        cgrid.current = index;
                        cgrid.keepVisible(true);
                        cgrid.activate(index);
                    }
                    onWheel: { wheel.accepted = true; cgrid.wheelBy(wheel.angleDelta.y); }
                }
            }
        }
    }

    // SAVE, under the grid at the left.
    Rectangle {
    id: saveBtn
        x: cgrid.leftX
        y: flick.y + flick.height - cgrid.edge + vpx(18)
        width: vpx(102); height: vpx(34)
        color: (cgrid.activeFocus && cgrid.onSave) ? menuPal.cardSel : menuPal.card
        Text {
            anchors.centerIn: parent
            text: "SAVE"
            color: menuPal.ink
            font.family: subtitleFont.name
            font.pixelSize: spx(13)
            font.bold: true
        }
        Loader {
            anchors.fill: parent
            active: cgrid.activeFocus && cgrid.onSave
            z: 2
            sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: 0; glowStrength: tileHaloLive ? 0.45 : 0 } }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: settings.MouseHover == "Yes"
            function hoverPick() {
                if (!pointerMoved()) return;
                if (!cgrid.activeFocus) cgrid.forceActiveFocus();
                if (!cgrid.onSave) { cgrid.onSave = true; playNav(); }
            }
            onEntered: hoverPick()
            onPositionChanged: hoverPick()
            onClicked: { cgrid.forceActiveFocus(); cgrid.onSave = true; playAccept(); cgrid.saved(cgrid.selected); }
        }
    }
}
