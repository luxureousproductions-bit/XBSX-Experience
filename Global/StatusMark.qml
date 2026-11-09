// XBSX-Experience – StatusMark.qml
// A result mark as an icon, not a font glyph (Android's fonts have no ✓ or
// ✗, which drew as empty boxes): kind "ok" is a green check, "fail" a red
// cross, "" nothing. Sized by `size`; place it like any item.

import QtQuick 2.15
import QtGraphicalEffects 1.15

Image {
    property string kind: ""
    property real size: vpx(16)
    visible: kind !== ""
    width: size; height: size
    source: kind === "ok" ? "../assets/images/fluent/checkmark.svg" : kind === "fail" ? "../assets/images/fluent/dismiss.svg" : ""
    sourceSize: Qt.size(Math.ceil(size * 2), Math.ceil(size * 2))
    smooth: true
    layer.enabled: visible
    layer.effect: ColorOverlay { color: kind === "ok" ? "#5fd36b" : "#e06c6c" }
}
