// A labelled stat pill (build 319): the Description chips' pill (grey,
// fully rounded ends) holding "Label: value", the label dimmed, the value
// white and bold. With no label it is a plain chip (the value alone, as
// Player modes and "+N" use it). Its width comes from the caller, worked
// out with the same font metrics (GameView's pillW), so nothing is cut.
// When the caller allows wrapping (maxW > 0 and the text is wider), the
// value wraps onto more lines and the pill grows taller instead.
import QtQuick 2.15

Rectangle {
id: pill
    property string label: ""
    property string value: ""
    property string labelFont: ""
    property string valueFont: ""
    property real fontSize: 12
    property real pad: 9
    property real lineH: 26
    property real naturalW: 0          // the one-line width (GameView.pillW)
    property real maxW: 0              // 0: one line, always
    readonly property bool wraps: maxW > 0 && naturalW > maxW

    width: wraps ? maxW : naturalW
    height: wraps ? Math.max(lineH, wrapText.paintedHeight + lineH - fontSize * 1.4) : lineH
    radius: Math.min(lineH, height) / 2
    color: Qt.rgba(0.55, 0.55, 0.55, 0.45)          // the chips' grey

    Row {
        visible: !pill.wraps
        anchors.centerIn: parent
        Text {
            visible: pill.label !== ""
            text: pill.label + ": "
            color: "white"; opacity: 0.7
            font.family: pill.labelFont; font.pixelSize: pill.fontSize
        }
        Text {
            text: pill.value
            color: "white"
            font.family: pill.valueFont; font.pixelSize: pill.fontSize; font.bold: true
        }
    }
    // Wider than allowed: the same text, wrapping (rich text keeps the two
    // styles on one flowing line).
    Text {
    id: wrapText
        visible: pill.wraps
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: pill.pad; rightMargin: pill.pad }
        wrapMode: Text.Wrap
        textFormat: Text.StyledText
        text: (pill.label !== "" ? "<font color='#b3ffffff'>" + pill.esc(pill.label) + ": </font>" : "") + "<b>" + pill.esc(pill.value) + "</b>"
        color: "white"
        font.family: pill.valueFont; font.pixelSize: pill.fontSize
    }
    function esc(t) { return String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }
}
