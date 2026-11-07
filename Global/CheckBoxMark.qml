// XBSX-Experience – CheckBoxMark.qml
// The console's check box: an outlined square; when on, filled white with a
// dark tick. The tick is an SVG, not a font glyph: the Android fonts lack
// ✓ and ⌄ and drew boxes instead.
import QtQuick 2.15

Rectangle {
    property bool on: false
    property bool light: false          // on a light panel: dark fill, light tick
    width: vpx(22); height: vpx(22); radius: vpx(3)
    color: on ? (light ? "#1A1A1A" : "#FFFFFF") : "transparent"
    border.width: Math.max(1, vpx(1.5))
    border.color: on ? color : (light ? "#666666" : "#C8C8C8")
    Image {
        anchors.centerIn: parent
        visible: parent.on
        width: parent.width * 0.78; height: width
        source: light ? "../assets/images/fluent/checkmark.svg" : "../assets/images/fluent/checkmark_dark.svg"
        sourceSize: Qt.size(vpx(36), vpx(36))
        smooth: true
    }
}
