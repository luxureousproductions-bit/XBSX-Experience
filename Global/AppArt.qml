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
    readonly property color plateColor: plate ? plate.c : "#2b2b2b"
    readonly property bool uniform: plate ? plate.u : false
    readonly property color textColor: plate && plate.light ? "#1a1a1a" : "#ffffff"
    readonly property bool bannerOn: shape === "wide" && banner !== "" && bannerImg.status !== Image.Error

    // Square (build 181): the icon fills the tile, its own colour reaching
    // the corners (Global/AppSquare.qml), so no plate shows around a
    // squircle or circle. Tall and wide keep the plate.
    // Wide tiles (My games & apps) too, when there's no banner: the icon at
    // 78 % of the height in the middle, its colour carried out to the sides.
    readonly property bool squareOn: (shape === "square" || (shape === "wide" && !bannerOn)) && iconImg.status === Image.Ready && !appSq.failed
    Image {
    id: iconImg
        visible: false
        source: art.shape !== "tall" ? art.icon : ""
        sourceSize { width: art.iconPx; height: art.iconPx }
        asynchronous: true; smooth: true
    }
    AppSquare {
    id: appSq
        anchors.fill: parent
        visible: art.squareOn
        source: iconImg
        radius: art.radius
        plate: art.plateColor
        fgSide: art.shape === "wide" ? height * 0.78 : Math.min(width, height)
    }

    Rectangle {
    id: plateRect
        anchors.fill: parent
        radius: art.radius
        visible: !art.squareOn && (!art.bannerOn || bannerImg.status !== Image.Ready)
        color: art.plateColor
        Behavior on color { ColorAnimation { duration: 160 } }
    }

    // The icon. With a flat background, only its middle (the square inside
    // the circle) is drawn, so no edge shows against the plate.
    Item {
    id: iconBox
        visible: !art.bannerOn && !art.squareOn
        readonly property real side: art.shape === "tall" ? art.width * 0.62
                                   : Math.min(art.width, art.height) * (art.uniform ? 0.62 : 0.56)
        width: side; height: side
        x: (art.width - side) / 2
        y: art.shape === "tall" ? art.height * 0.17 : (art.height - side) / 2
        clip: art.uniform
        Image {
            anchors.centerIn: parent
            // The middle 70% of the icon is inside its circle; drawn 1.42x so
            // that middle fills the box.
            width: parent.width * (art.uniform ? 1.42 : 1)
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
