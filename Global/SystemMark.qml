// XBSX-Experience – SystemMark.qml
// A number drawn beside a system's logo or badge (build 263).
//
// A system with no artwork of its own borrows another's and says which one
// it is in text: switch2 shows Switch's logo and badge with a "2" beside
// them (theme.qml: systemArtName, systemMark). No image is made or changed.
//
// Put it next to the Image it belongs to (the same parent) and give it that
// Image: it sits just right of what the Image really painted, whatever the
// Image's alignment, sized from the painted height so it never outgrows it.

import QtQuick 2.15

Text {
id: mark

    property Item target: null       // the logo or badge Image
    property string label: ""        // "2"; nothing: nothing drawn
    // A logo: the digit stands on the wordmark's baseline, about as tall as
    // its letters. A badge plate: centred beside the plate, with a soft
    // dark edge (it lies over artwork there).
    property bool plate: false

    readonly property real ph: target ? target.paintedHeight : 0
    readonly property real pw: target ? target.paintedWidth : 0
    readonly property real offX: !target ? 0
        : target.horizontalAlignment === Image.AlignLeft  ? 0
        : target.horizontalAlignment === Image.AlignRight ? target.width - pw
        : (target.width - pw) / 2
    readonly property real offY: target ? (target.height - ph) / 2 : 0

    visible: label !== "" && target !== null && target.visible && target.status === Image.Ready && ph > 0
    text: label
    color: "white"
    opacity: target ? target.opacity : 1
    font.family: titleFont.name
    font.bold: true
    font.pixelSize: Math.max(8, Math.round(ph * (plate ? 0.78 : 0.74)))
    style: plate ? Text.Outline : Text.Normal
    styleColor: Qt.rgba(0, 0, 0, 0.55)

    x: target ? target.x + offX + pw + ph * (plate ? 0.12 : 0.15) : 0
    y: !target ? 0
       : plate ? target.y + offY + (ph - height) / 2
       : target.y + offY + ph * 0.97 - baselineOffset
}
