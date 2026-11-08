// XBSX-Experience – AppArt.qml
// An app's tile art, Xbox style: the app's brand color with its icon on it,
// laid out for the tile's shape. Apps have only an icon (sometimes a
// banner), never box art or a screenshot, so the game look can't apply.
//
//   square  the plate, icon centred. When the icon sits on one flat color
//           (most Android icons: a circle or squircle on their brand color)
//           the plate IS that color and only the icon's middle is drawn, so
//           the tile reads as the brand color with the logo on it; otherwise
//           the whole icon sits on a darker plate of its main color.
//   tall    a box shot: the plate as a soft top-to-bottom gradient, the icon
//           large in the upper part, the name set below it.
//   wide    the app's banner (Android TV banners) when it has one; otherwise
//           the plate with the icon centred, as on Xbox's wide app tiles.
//           (Icon and name side by side was tried: at 5-6 tiles a row the
//           name had room for 4 letters.)
//
// No layers, masks or blurs: rectangles, one or two images and a text. The
// tile's corners: the plate rounds itself; the icon never reaches a corner;
// the banner is drawn by RoundedArt.

import QtQuick 2.15

Item {
id: art

    property string icon: ""
    property string banner: ""
    property string title: ""
    property real radius: vpx(6)
    property int iconPx: appIconPx // the theme-wide icon request (one cache entry per app)
    readonly property string shape: width > height * 1.25 ? "wide" : (height > width * 1.25 ? "tall" : "square")
    // Tall prints the name; the tile's own name bar would repeat it.
    readonly property bool showsName: shape === "tall"

    // The plate, from AppColors (null until measured: a neutral plate).
    readonly property var plate: { var v = appColors.version; return appColors.plateOf(icon); }
    // The plate is ONE flat colour for the whole tile (build 183): the
    // average of the icon's own rim (AppColors.rim, worked out once per
    // icon), so a squircle or circle icon's rounded edge melts into it.
    // (Build 181 stretched the icon's rim outward per pixel instead, which
    // drew streaks and rays from real icons.)
    readonly property color plateColor: plate ? (plate.rim || plate.c) : "#2b2b2b"
    readonly property bool uniform: plate ? plate.u : false
    readonly property color textColor: plate && (plate.rl !== undefined ? plate.rl : plate.light) ? "#1a1a1a" : "#ffffff"
    readonly property bool bannerOn: shape === "wide" && banner !== "" && bannerImg.status !== Image.Error

    Rectangle {
    id: plateRect
        anchors.fill: parent
        radius: art.radius
        visible: !art.bannerOn || bannerImg.status !== Image.Ready
        color: art.plateColor
        Behavior on color { ColorAnimation { duration: 160 } }
    }

    // The icon, whole and centred, on the plate. An icon on one flat colour
    // is drawn at the size its middle had before (0.88 of the tile: the
    // glyph as big as in build 180), its rounded edge the plate's colour;
    // any other at 0.62.
    Item {
    id: iconBox
        visible: !art.bannerOn
        readonly property real side: art.shape === "tall" ? art.width * 0.62
                                   : Math.min(art.width, art.height) * (art.uniform ? 0.88 : 0.62)
        width: side; height: side
        x: (art.width - side) / 2
        y: art.shape === "tall" ? art.height * 0.17 : (art.height - side) / 2
        Image {
            anchors.centerIn: parent
            width: parent.width
            height: width
            source: art.icon
            sourceSize { width: art.iconPx; height: art.iconPx }
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
        }
    }

    // Tall: a soft top-to-bottom light over plate and icon alike, like a
    // store box shot. Over both, so an icon drawn on a flat plate of its
    // own color shades with it and shows no edge.
    Rectangle {
        visible: art.shape === "tall"
        anchors.fill: parent
        radius: art.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.10) }
            GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.38) }
        }
    }

    Text {
        visible: art.showsName
        text: art.title
        color: art.textColor
        font.family: subtitleFont.name
        font.bold: true
        font.pixelSize: Math.max(fpx(12), art.width * 0.105)
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        anchors { left: parent.left; leftMargin: art.width * 0.08; right: parent.right; rightMargin: art.width * 0.08 }
        y: art.height * 0.70
        height: art.height * 0.22
    }

    // Wide with a banner: the banner, cropped to the tile.
    Image {
    id: bannerImg
        anchors.fill: parent
        visible: false
        source: art.shape === "wide" ? art.banner : ""
        sourceSize { width: art.width; height: art.height }
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    RoundedArt {
        anchors.fill: parent
        visible: art.bannerOn && bannerImg.status === Image.Ready && !failed
        source: bannerImg
        crop: true
        radius: art.radius
    }
}
