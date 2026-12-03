// XBSX-Experience – PromoTile.qml
// One of Home's four promo tiles (the console's wide tiles under Jump back
// in; called "boxes" before build 173): the rounded plate, a label along the
// bottom with an optional icon, the focus frame when you're on it. Put the
// tile's own art inside it; the label band draws over that.
import QtQuick 2.15

Item {
id: plate
    property bool selected: false
    property string label: ""
    property string icon: ""
    property int labelLines: 1               // a headline may take two
    // A large glyph centred on the tile, as the console's Browse your games
    // tile carries its controller.
    property string glyph: ""
    default property alias content: inner.data
    // The art: one image, cropped and rounded in one shader pass; a second
    // for a cross-fade (art2 shows while art2On).
    property string art: ""
    property real artOpacity: 1
    property string art2: ""
    property bool art2On: false
    property int fadeMs: 900                 // the cross-fade between art and art2
    // The label changes with the picture (build 181): the old text fades
    // out, the new one fades in, so two headlines are never on screen
    // together. Off: the label just changes.
    property bool fadeLabel: false
    property string shownLabel: label
    onLabelChanged: {
        if (!fadeLabel || shownLabel === "" || label === "") { labelSwap.stop(); labelLine.opacity = 1; shownLabel = label; return; }
        labelSwap.restart();
    }
    SequentialAnimation {
    id: labelSwap
        NumberAnimation { target: labelLine; property: "opacity"; to: 0; duration: plate.fadeMs * 0.4; easing.type: Easing.InQuad }
        ScriptAction { script: plate.shownLabel = plate.label }
        NumberAnimation { target: labelLine; property: "opacity"; to: 1; duration: plate.fadeMs * 0.4; easing.type: Easing.OutQuad }
    }
    readonly property real r: vpx(6)
    Rectangle { anchors.fill: parent; radius: plate.r; color: "#2A2A2E"; border.width: vpx(1); border.color: "#19FFFFFF" }
    Image {
    id: artImg
        anchors.fill: parent
        source: plate.art
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(decodePxFor(width), decodePxFor(height))
        asynchronous: true; smooth: true; cache: true
        visible: status === Image.Ready && artFx.failed
        opacity: (status === Image.Ready ? plate.artOpacity : 0) * (plate.art2On ? 0 : 1)
        Behavior on opacity { NumberAnimation { duration: plate.fadeMs } }
    }
    RoundedArt { id: artFx; anchors.fill: artImg; source: artImg; crop: true; radius: plate.r; opacity: artImg.opacity; visible: artImg.status === Image.Ready && !failed }
    Image {
    id: art2Img
        anchors.fill: parent
        source: plate.art2
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(decodePxFor(width), decodePxFor(height))
        asynchronous: true; smooth: true; cache: true
        visible: status === Image.Ready && art2Fx.failed
        opacity: (status === Image.Ready && plate.art2On) ? plate.artOpacity : 0
        Behavior on opacity { NumberAnimation { duration: plate.fadeMs } }
    }
    RoundedArt { id: art2Fx; anchors.fill: art2Img; source: art2Img; crop: true; radius: plate.r; opacity: art2Img.opacity; visible: art2Img.status === Image.Ready && !failed }
    Item { id: inner; anchors.fill: parent }
    Image {
        visible: plate.glyph !== ""
        source: plate.glyph
        height: Math.round(plate.height * 0.22); width: height
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -plate.height * 0.08
        sourceSize: Qt.size(hrpx(96), hrpx(96))
        fillMode: Image.PreserveAspectFit
        smooth: true; asynchronous: true
    }
    // The label's band, square top, rounded bottom corners. A tile with no
    // label (the news tile, picture only) has none.
    Item {
        visible: plate.shownLabel !== ""
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        // At the scale of the tiles' name bars and the row titles (build
        // 171; the label was 19 and read much bigger than everything else).
        // A two-line headline gets a taller band than a one-line label.
        // (Build 355: a label that wraps to a second line gets a band tall
        // enough for it, 10 px over its first line.)
        height: plate.labelLines > 1 ? parent.height * 0.6
              : labelText.lineCount > 1 ? Math.max(vpx(36), parent.height * 0.26, labelText.height + vpx(18) + vpx(10))
              : Math.max(vpx(36), parent.height * 0.26)
        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: parent.height - plate.r
            // A headline (two lines) gets a deeper band: a story picture
            // often carries its own words right where the headline sits.
            gradient: Gradient { GradientStop { position: 0; color: "#00000000" }
                                 GradientStop { position: plate.labelLines > 1 ? 0.4 : 0.45; color: plate.labelLines > 1 ? "#C0000000" : "#50000000" }
                                 GradientStop { position: 1; color: plate.labelLines > 1 ? "#E6000000" : "#B3000000" } } }
        Item { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: plate.r; clip: true
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: plate.r * 2; radius: plate.r; color: plate.labelLines > 1 ? "#E6000000" : "#B3000000" } }
        Row {
        id: labelLine
            // The console's: 26 px text at 1080p, 29 px in from the left, its
            // baseline 25 px above the tile's bottom (build 178). Build 355,
            // from E's Xbox capture (1536x864): 15 px in (23 before), the
            // last baseline 21 px up (15 before); vpx(19) / vpx(13) before.
            anchors { left: parent.left; leftMargin: vpx(15 / 1.2); bottom: parent.bottom; bottomMargin: vpx(13 + 6 / 1.2) }
            spacing: vpx(8)
            Image {
                visible: plate.icon !== ""
                width: vpx(14); height: vpx(14)
                anchors.verticalCenter: parent.verticalCenter
                source: plate.icon
                sourceSize: Qt.size(hrpx(44), hrpx(44))
                smooth: true; asynchronous: true
            }
            Text {
            id: labelText
                anchors.verticalCenter: parent.verticalCenter
                width: plate.width - vpx(15 / 1.2 + 12) - (plate.icon !== "" ? vpx(22) : 0)     // (build 355: the same 12 on the right)
                text: plate.shownLabel
                color: "white"; font.family: subtitleFont.name; font.pixelSize: plate.labelLines > 1 ? fpxCurve(15, "promoLabel") : fpxCurve(16, "promoLabel")
                // Build 355: two lines, as the console's (one before, unless a headline).
                wrapMode: Text.WordWrap
                maximumLineCount: Math.max(2, plate.labelLines)
                elide: Text.ElideRight
            }
        }
    }
    Loader {
        anchors.fill: parent
        active: plate.selected
        z: 30
        sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: plate.r } }
    }
}

