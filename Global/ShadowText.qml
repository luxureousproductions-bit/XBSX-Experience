// XBSX-Experience – ShadowText.qml (build 333)
// White text with a cheap soft shadow: a second copy of the text, offset and
// darkened, under it (no blur layer). For the system badges that have no
// plate (the X|S and EA Play looks).

import QtQuick 2.15

Item {
id: st
    property string text: ""
    property real size: 12
    property real off: 1
    property string family: subtitleFont.name
    property bool bold: true
    property color color: "white"

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight
    width: implicitWidth; height: implicitHeight

    Text {
        x: st.off; y: st.off
        text: st.text
        color: "black"; opacity: 0.55
        font.family: st.family; font.pixelSize: st.size; font.bold: st.bold
    }
    Text {
    id: face
        text: st.text
        color: st.color
        font.family: st.family; font.pixelSize: st.size; font.bold: st.bold
    }
}
