// XBSX-Experience – XImg.qml
// An Image for pictures that may come from Xbox: it tries the address's
// loadable forms in turn (xboxImg.js: the https twin with a size where one
// is needed, the same without the padding options, the address as it came)
// and moves to the next when one fails. Any other address is tried as it is.
// With `placeholder` on, a plain person tile shows while nothing has loaded.
import QtQuick 2.15
import "xboxImg.js" as XI

Image {
id: im
    property string want: ""
    property int px: 208                      // the size asked of a padded gamerpic
    property bool placeholder: false
    readonly property var forms: XI.chain(want, px)
    property int step: 0
    onWantChanged: step = 0
    source: step < forms.length ? forms[step] : ""
    onStatusChanged: if (status === Image.Error && step < forms.length) step++
    asynchronous: true
    Rectangle {
        visible: im.placeholder && im.status !== Image.Ready
        anchors.fill: parent
        color: "#3a3a3a"
        RAIcon { anchors.centerIn: parent; size: parent.width * 0.55; source: "../assets/images/fluent/person.svg" }
    }
}
