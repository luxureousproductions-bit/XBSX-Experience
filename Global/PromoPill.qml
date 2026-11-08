// XBSX-Experience – PromoPill.qml
// The console's mark on a promo tile ("GAME PASS"): a small dark pill,
// top-left, the Xbox sphere and the word in regular weight. At 1080p the
// console's is 30 px tall with 18 px text, 16 px in from the tile's corner
// (measured on a 1920x1080 console capture, build 178).
import QtQuick 2.15

Rectangle {
id: pill
    property string text: ""
    x: vpx(11); y: vpx(11)
    width: row.width + vpx(14); height: vpx(20)
    radius: vpx(3); color: "#B3000000"
    Row {
    id: row
        anchors.centerIn: parent
        spacing: vpx(6)
        Image {
            source: "../assets/images/Xbox-logo2.png"
            sourceClipRect: Qt.rect(0, 0, 165, 165)
            height: vpx(13.5); width: height
            fillMode: Image.PreserveAspectFit
            asynchronous: true; smooth: true
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: pill.text
            color: "white"; font.family: subtitleFont.name; font.pixelSize: fpxCurve(11.5, "promoPill")   // Small at every step (theme.qml textCurves)
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
