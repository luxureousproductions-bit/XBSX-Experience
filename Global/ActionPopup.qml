// XBSX-Experience – ActionPopup.qml (build 507)
// The Xbox action pop-up: a dimmed screen, a band across it with a title and
// a line of detail at the top left, the choices as large rounded tiles (an
// icon over a label, the focused one in the accent frame) and CANCEL at the
// bottom left. One look for every "are you sure / choose one" question.
//
//   ActionPopup {
//       id: pop
//       title: "You're about to remove …"; details: "…"
//       choices: [{ text: "Remove", icon: "dismiss" }]   // icon: a fluent/*.svg name
//       onPicked: …index…;  onCanceled: …put focus back…
//   }
//   pop.open()            focus starts on CANCEL (startOnCancel), as on the console
//   pop.open(0)           …or on a tile
//
// Keys: left/right move between tiles, down goes to CANCEL and up comes back
// to the tile you left; A picks, B cancels. A click or tap on a tile picks it,
// on CANCEL cancels, and a tap on the dimmed screen counts as B. While it's
// open it takes focus; a screen whose own key handling must stay in charge
// (the Guide) can call move(), accept() and cancel() instead.
// Closing never moves focus by itself: the screen that opened it puts focus
// back where it was, in its onPicked / onCanceled.
import QtQuick 2.15
import "../RetroAchievements"       // RAFocus (the accent frame), RAIcon (icons dark on Light)

FocusScope {
id: pop
    property string title: ""
    property string details: ""
    property var choices: []                 // [{ text, icon }]
    property string cancelText: "CANCEL"
    property bool startOnCancel: true
    // (Build 508) false: the screen keeps focus and drives it with move(),
    // accept() and cancel() (the Guide, whose own key handling stays in charge).
    property bool takeFocus: true
    property bool shown: false
    // (Build 511) A grid: tiles in rows of `columns` (0 = all in one row, as
    // before); up and down also move between rows. wideTiles: the console's
    // power-screen look, an icon on the left with the label beside it.
    property int columns: 0
    property bool wideTiles: false
    readonly property int cols: columns > 0 ? columns : Math.max(1, choices.length)
    readonly property bool live: shown && (takeFocus ? activeFocus : true)
    // pick: a tile's index, or choices.length for CANCEL
    property int pick: 0
    property int lastTile: 0
    readonly property bool onCancel: pick >= choices.length
    signal picked(int index)
    signal canceled()

    anchors.fill: parent
    visible: shown
    z: 36
    focus: shown && takeFocus

    function open(start) {
        lastTile = 0;
        pick = (start === undefined || start === null) ? (startOnCancel ? choices.length : 0)
                                                       : Math.max(0, Math.min(start, choices.length));
        if (pick < choices.length) lastTile = pick;
        shown = true;
        if (takeFocus) forceActiveFocus();
    }
    function close() { shown = false; }
    function move(dx, dy) {
        if (!shown) return;
        if (dy > 0 && !onCancel) {
            // the tile below, or (from the last row) the button
            var below = pick + cols;
            pick = below < choices.length && Math.floor(below / cols) > Math.floor(pick / cols) ? below : choices.length;
            if (pick < choices.length) lastTile = pick;
            playNav();
        }
        else if (dy < 0 && onCancel && choices.length > 0) { pick = lastTile; playNav(); }
        else if (dy < 0 && !onCancel && pick - cols >= 0) { pick -= cols; lastTile = pick; playNav(); }
        else if (dx !== 0 && !onCancel) {
            var n = pick + dx;
            // within the row
            if (n >= 0 && n < choices.length && Math.floor(n / cols) === Math.floor(pick / cols)) { pick = n; lastTile = n; playNav(); }
        }
    }
    function accept() {
        if (!shown) return;
        if (onCancel) { cancel(); return; }
        var i = pick;
        shown = false;
        picked(i);
    }
    function cancel() {
        if (!shown) return;
        shown = false;
        playBack();
        canceled();
    }

    // The dimmed screen: a tap or click on it is B; the wheel stops here.
    Rectangle {
        anchors.fill: parent; color: "#000000"; opacity: 0.6
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: pop.cancel() }
    }
    Rectangle {
    id: band
        x: 0; width: parent.width
        y: vpx(90); height: parent.height - vpx(180)
        color: menuPal.panel
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }

        Text {
        id: titleText
            x: vpx(92); y: vpx(50); width: parent.width - vpx(184)
            text: pop.title
            elide: Text.ElideRight
            color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(34)
        }
        Text {
        id: detailText
            x: titleText.x; anchors { top: titleText.bottom; topMargin: vpx(10) }
            width: titleText.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
            text: pop.details
            visible: text !== ""
            color: menuPal.dim; font.family: bodyFont.name; font.pixelSize: fpx(16)
        }

        // The choices: tiles in a row (or rows of `columns`), under the text.
        Grid {
        id: tileRow
            x: titleText.x
            anchors { top: detailText.visible ? detailText.bottom : titleText.bottom; topMargin: vpx(28) }
            spacing: vpx(12)
            columns: pop.cols
            // wide tiles share the band's width, `cols` to a row (build 511)
            readonly property real wideW: Math.floor((titleText.width - spacing * (pop.cols - 1)) / pop.cols)
            Repeater {
                model: pop.choices.length
                delegate: Rectangle {
                id: tile
                    readonly property var c: pop.choices[index] || ({})
                    readonly property bool cur: pop.pick === index && pop.live
                    width: pop.wideTiles ? tileRow.wideW : vpx(168); height: pop.wideTiles ? vpx(72) : vpx(132)
                    radius: vpx(6)
                    color: cur ? menuPal.cardSel : menuPal.card
                    RAFocus { radius: vpx(6); on: tile.cur }
                    RAIcon {
                    id: tileIcon
                        visible: !!tile.c.icon
                        size: pop.wideTiles ? vpx(28) : vpx(34)
                        x: pop.wideTiles ? vpx(26) : vpx(16)
                        y: pop.wideTiles ? Math.round((parent.height - size) / 2) : vpx(18)
                        source: tile.c.icon ? "../assets/images/fluent/" + tile.c.icon + ".svg" : ""
                    }
                    Text {
                        x: pop.wideTiles ? vpx(80) : vpx(16); width: parent.width - x - vpx(16)
                        anchors.bottom: pop.wideTiles ? undefined : parent.bottom
                        anchors.bottomMargin: pop.wideTiles ? 0 : vpx(14)
                        anchors.verticalCenter: pop.wideTiles ? parent.verticalCenter : undefined
                        text: tile.c.text || ""
                        wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                        color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: pop.wideTiles ? fpx(18) : fpx(16)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { pop.pick = index; pop.lastTile = index; pop.accept(); }
                    }
                }
            }
        }

        // CANCEL, bottom left.
        Rectangle {
        id: cancelBtn
            readonly property bool cur: pop.onCancel && pop.live
            x: titleText.x
            anchors { bottom: parent.bottom; bottomMargin: vpx(40) }
            width: Math.max(vpx(160), cancelLabel.implicitWidth + vpx(56)); height: vpx(44)
            radius: vpx(6)
            color: cur ? menuPal.cardSel : menuPal.surfaceSel
            RAFocus { radius: vpx(6); on: cancelBtn.cur }
            Text {
            id: cancelLabel
                anchors.centerIn: parent
                text: pop.cancelText
                color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(15); font.bold: true
            }
            MouseArea { anchors.fill: parent; onClicked: pop.cancel() }
        }
    }

    // The help bar's prompts, when they're clicked or tapped (as the old dialogs had).
    function helpAction(button) {
        if (button === "accept") { accept(); return true; }
        if (button === "cancel") { cancel(); return true; }
        return false;
    }
    Keys.onLeftPressed:  { event.accepted = true; move(-1, 0); }
    Keys.onRightPressed: { event.accepted = true; move(1, 0); }
    Keys.onUpPressed:    { event.accepted = true; move(0, -1); }
    Keys.onDownPressed:  { event.accepted = true; move(0, 1); }
    Keys.onPressed: {
        if (event.isAutoRepeat) { event.accepted = true; return; }
        if (api.keys.isAccept(event))      { event.accepted = true; accept(); }
        else if (api.keys.isCancel(event)) { event.accepted = true; cancel(); }
        else if (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right && event.key !== Qt.Key_Up && event.key !== Qt.Key_Down)
            event.accepted = true;           // nothing behind it reacts while it's open (arrows go on to the handlers above)
    }
}
