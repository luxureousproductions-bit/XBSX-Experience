// XBSX-Experience – SourceLogo.qml
// One source's logo: your file from assets/images/sources when there is one
// (SourceLogos.qml), drawn as it is; else the theme's placeholder icon in
// the text color. Nothing (and no width) when a source has neither (All).
import QtQuick 2.15

Item {
    id: logo
    property string key: ""            // "all" | "ra" | "steam" | "xbox"
    property real size: vpx(18)
    // A wide file (a mark with its wordmark, like the Xbox sphere + "XBOX")
    // is drawn whole where there is room (allowWide: the Gaming pills, which
    // then drop their own label); elsewhere only its left square shows (the
    // mark), so a badge stays a badge.
    property bool allowWide: false
    readonly property string custom: sourceLogos.url(key)
    readonly property string stock: sourceLogos.placeholder(key)
    readonly property real aspect: (img.status === Image.Ready && img.implicitHeight > 0)
                                   ? img.implicitWidth / img.implicitHeight : 1
    // Wider than 2.2:1 is a mark plus its wordmark. Anything narrower (a
    // lettermark like RA's) is just a logo, drawn whole at the full height.
    readonly property bool wide: custom !== "" && aspect > 2.2
    readonly property bool showsWordmark: wide && allowWide
    visible: custom !== "" || stock !== ""
    width: !visible ? 0 : custom === "" ? size
         : (wide && !allowWide) ? size : Math.round(size * aspect)
    height: size
    clip: wide && !allowWide
    Image {
        id: img
        visible: logo.custom !== ""
        height: logo.size
        width: Math.round(logo.size * logo.aspect)
        source: logo.custom
        fillMode: Image.PreserveAspectFit
        smooth: true; asynchronous: true
        sourceSize.height: Math.max(hrpx(48), Math.ceil(logo.size * 2))
    }
    RAIcon {
        visible: logo.custom === "" && logo.stock !== ""
        size: logo.size
        source: logo.stock
    }
}
