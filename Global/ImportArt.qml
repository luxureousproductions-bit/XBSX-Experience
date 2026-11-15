// XBSX-Experience – ImportArt.qml
// The tile of an Android app Pegasus X imported, built from the art YOU
// picked for it there (theme.qml: importOwnArt, importLogo). Used in place
// of the app poster (AppArt.qml) only when importCustom() says so; with no
// logo and no fanart of yours the tile is AppArt, exactly as before, and on
// stock Pegasus it always is.
//
//   boxMode (a box art setting): your logo centred on one solid colour, the
//           same colour AppArt samples from the app's icon (AppColors). Box
//           art is not used for imports and fanart isn't shown here.
//   otherwise: your fanart fills the tile, cropped to fill, never stretched,
//           as fanart is for a game, with the logo centred on top: yours,
//           else the app icon. No fanart of yours: the solid colour.
//
// Your logo is decoded near the tile's real size with its shape kept (not
// at appIconPx, the small size the icon is decoded at), sits where a game's
// logo sits on a tile, and keeps a margin so it never touches the edges.
// Rectangles and two images; the fanart's corners are rounded by RoundedArt.

import QtQuick 2.15

Item {
id: art

    property var game: null
    property bool armed: true            // the host's "load art now" (off while scrolling fast)
    property bool boxMode: false
    property real radius: vpx(6)
    property bool selected: false
    property bool reduceMotion: false
    property real logoBottomInset: 0      // room the host's name bar takes at the bottom (the logo stays clear of it)
    readonly property bool showsName: false       // the host's own name bar stays

    readonly property string icon: importIcon(game)
    readonly property string ownLogo: importOwnArt(game, "logo")
    readonly property string fanart: boxMode ? "" : importOwnArt(game, "background")

    // The solid colour: AppArt's own sampling, from the app icon.
    readonly property var plate: { var v = appColors.version; return appColors.plateOf(icon); }
    readonly property color plateColor: plate ? (plate.rim || plate.c) : "#2b2b2b"

    Rectangle {
        anchors.fill: parent
        radius: art.radius
        visible: !fanFx.visible
        color: art.plateColor
        Behavior on color { ColorAnimation { duration: 160 } }
    }

    // Your fanart, cropped to fill, decoded at the tile's size as a game's is.
    Image {
    id: fan
        anchors.fill: parent
        visible: false
        source: art.armed ? art.fanart : ""
        fillMode: Image.PreserveAspectCrop
        readonly property int decodePx: Math.max(96, Math.min(hqTileArtPx, Math.round(Math.max(art.width, art.height) * hqTileDecodeScale)))
        sourceSize { width: fan.decodePx; height: fan.decodePx }
        asynchronous: true; smooth: true
    }
    RoundedArt {
    id: fanFx
        anchors.fill: parent
        source: fan
        crop: true
        radius: art.radius
        visible: fan.status === Image.Ready && !failed
    }

    // Your logo: placed as a game's logo is on a tile (a tenth of the tile's
    // width clear on every side), whole, decoded for this tile.
    Image {
        visible: art.ownLogo !== "" && status === Image.Ready
        anchors.fill: parent
        anchors.margins: Math.max(vpx(8), art.width / 10)
        anchors.bottomMargin: Math.max(vpx(8), art.width / 10) + art.logoBottomInset
        source: art.armed ? art.ownLogo : ""
        // Width only: the height follows the picture's own shape.
        sourceSize.width: Math.max(96, Math.ceil(width * 1.25))
        fillMode: Image.PreserveAspectFit
        asynchronous: true; smooth: true
        scale: art.selected ? 1.1 : 1
        Behavior on scale { enabled: !reduceMotion; NumberAnimation { duration: animMs(100) } }
    }
    // No logo of yours: the app icon, centred (over your fanart).
    Image {
        visible: art.ownLogo === ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: (art.height - art.logoBottomInset - height) / 2
        width: Math.min(art.width, art.height - art.logoBottomInset) * 0.5; height: width
        source: art.armed && art.ownLogo === "" ? art.icon : ""
        sourceSize { width: appIconPx; height: appIconPx }      // the theme-wide icon request: one cached decode per app
        fillMode: Image.PreserveAspectFit
        asynchronous: true; smooth: true
    }
}
