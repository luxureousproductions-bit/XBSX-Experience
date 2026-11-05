// XBSX-Experience – RAMythicTile.qml
// One game's art in the Mythic collection (RAMythicCollection): cropped to
// a box shape, a thin light accent edge with a soft glow, and the title on
// a dark fade when there's no art. Big tiles get a wider edge and glow.

import QtQuick 2.15

Item {
id: tile

    property string art: ""
    property string title: ""
    property color line: "white"
    property bool big: false

    // Glow: two translucent rims, no blur.
    Rectangle { anchors.fill: parent; anchors.margins: -vpx(big ? 6 : 3); radius: vpx(big ? 10 : 5); color: tile.line; opacity: 0.14 }
    Rectangle { anchors.fill: parent; anchors.margins: -vpx(big ? 3 : 1.5); radius: vpx(big ? 8 : 4); color: tile.line; opacity: 0.35 }
    Rectangle { anchors.fill: parent; radius: vpx(big ? 6 : 3); color: tile.line }          // the edge
    Rectangle { anchors.fill: parent; anchors.margins: vpx(big ? 2 : 1); radius: vpx(big ? 5 : 2); color: "#1c1c1c" }
    Image {
    id: img
        anchors.fill: parent; anchors.margins: vpx(big ? 2 : 1)
        source: tile.art
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
        asynchronous: true; smooth: true
    }
    Text {
        visible: img.status !== Image.Ready && tile.big
        anchors { fill: parent; margins: vpx(8) }
        wrapMode: Text.WordWrap; verticalAlignment: Text.AlignBottom; elide: Text.ElideRight
        text: tile.title
        color: "white"; font.family: titleFont.name; font.pixelSize: fpx(14)
    }
}
