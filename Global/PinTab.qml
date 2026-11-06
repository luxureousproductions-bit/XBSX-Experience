// XBSX-Experience – PinTab.qml
// The console's mark on a tile pinned to Home: a dark tab in the tile's
// top-right corner, rounded on the tile's corner and its own bottom-left,
// with a white pin. Fill the corner square you want it in.
import QtQuick 2.15

Item {
id: tab
    property real radius: vpx(6)
    readonly property color plate: "#1F1F1F"
    Rectangle { anchors.fill: parent; radius: tab.radius; color: tab.plate }
    // Square off the top-left and bottom-right corners.
    Rectangle { anchors { left: parent.left; top: parent.top } width: tab.radius; height: tab.radius; color: tab.plate }
    Rectangle { anchors { right: parent.right; bottom: parent.bottom } width: tab.radius; height: tab.radius; color: tab.plate }
    Image {
        anchors.centerIn: parent
        width: parent.width * 0.56; height: width
        source: "../assets/images/fluent/pin.svg"
        sourceSize: Qt.size(hrpx(48), hrpx(48))
        smooth: true; asynchronous: true
    }
}
