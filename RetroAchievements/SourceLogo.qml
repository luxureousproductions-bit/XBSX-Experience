// XBSX-Experience – SourceLogo.qml
// One source's logo: your file from assets/images/sources when there is one
// (SourceLogos.qml), drawn as it is; else the theme's placeholder icon in
// the text color. Nothing (and no width) when a source has neither (All).
import QtQuick 2.15

Item {
    property string key: ""            // "all" | "ra" | "steam" | "xbox"
    property real size: vpx(18)
    readonly property string custom: sourceLogos.url(key)
    readonly property string stock: sourceLogos.placeholder(key)
    visible: custom !== "" || stock !== ""
    width: visible ? size : 0; height: size
    Image {
        visible: parent.custom !== ""
        anchors.fill: parent
        source: parent.custom
        fillMode: Image.PreserveAspectFit
        smooth: true; asynchronous: true
        sourceSize: Qt.size(Math.max(hrpx(48), Math.ceil(parent.size * 2)), Math.max(hrpx(48), Math.ceil(parent.size * 2)))
    }
    RAIcon {
        visible: parent.custom === "" && parent.stock !== ""
        size: parent.size
        source: parent.stock
    }
}
