// Copyright (C) 2026 Esteban / XBSX-Experience
//
// MoreCard (build 411): a game card in the console's "More from" look (E's
// reference, "More from Nintendo"). The More page's grid uses it
// (Global/CollectionMorePage.qml); it is its own file so the Search page can
// use the same card later.
//
//   ┌──────────────┐
//   │  fanart      │  the art area (build 420, was the box front first):
//   │ (badge)      │  the game's fanart cropped to fill with its logo on it,
//   ├──────────────┤  rounded on top, with the system badge on it, as the
//   │ System       │  game card's More from page (GameView.qml devCard). A
//   │ Title, up to │  cover strip: the art starts beside it (below it when
//   │ two lines    │  the area is taller than wide). No fanart: the box
//   │ 1998         │  front; neither: the title.
//   └──────────────┘  the title box: the system's name (small, top left), the
//                     title under it, the year at the bottom left (none: no
//                     line, nothing in its place).
//
// The caller sizes it (width, artH, capH: card height = artH + capH) and
// draws the focus ring and handles the pointer; this is only the picture.
// Sizes are reference pixels at 1920 x 1080 times `unit`, text times
// `textMul` too (CollectionMorePage's sx and fx).

import QtQuick 2.15
import "sysbadges.js" as SysBadges

Rectangle {
id: card

    property var game: null
    // Build 513: the real cover first; a box front whose own folder is
    // "images" is a mix image, used only when there's no other.
    property string boxSrc: game ? frontOf(game) : ""
    function frontOf(g) {
        var l = g.assets.boxFrontList, b3 = g.extra ? g.extra.box3d : null;
        if (typeof b3 === "string") b3 = [b3];
        var mix = /[\/\\]images[\/\\][^\/\\]+$/i, d3 = /box3d|box_3d|3dbox/i;
        function is3d(u) { return d3.test(u) || (b3 && b3.indexOf(u) >= 0); }
        var i;
        if (l) for (i = 0; i < l.length; i++) if (l[i] && !is3d(String(l[i])) && !mix.test(String(l[i]))) return String(l[i]);
        if (l) for (i = 0; i < l.length; i++) if (l[i] && !is3d(String(l[i]))) return String(l[i]);
        return String(g.assets.boxFront || "");
    }
    property string fanSrc: ""           // the art (fanart, else a screenshot)
    property string logoSrc: ""          // its logo
    property string systemName: ""       // the caption's top line
    property string system: game ? systemShortOf(game) : ""   // the badge
    property string badgeSource: game ? systemBadgeSource(game) : ""   // (an app's category plate)
    // (Build 496) "more" on a collection's More page (sysbadges.js
    // badgeScaleMore); search leaves it "", the size used everywhere else.
    property string badgePlace: ""
    property string year: ""
    property real artH: 258
    property real capH: 142
    property real unit: 1
    property real textMul: 1
    property color ink: "#FFFFFF"
    function u(v) { return v * unit; }
    function t(v) { return v * unit * textMul; }

    height: artH + capH
    radius: vpx(6)                       // the game tiles' corner

    // (Build 420) The fanart with its logo; the box front only when there's
    // no fanart (or it fails to load), and then only it is loaded.
    readonly property bool fanGone: fanSrc === "" || fan.status === Image.Error
    readonly property bool useBox: fanGone && boxSrc !== "" && boxArt.status !== Image.Error

    // ── The art area ─────────────────────────────────────────────────────
    Item {
    id: artBox
        width: parent.width; height: card.artH
        clip: true
        // A cover strip (sysbadges.js): the art starts at the strip's reach,
        // beside it (below it when the area is taller than wide).
        readonly property var stripSpec: card.system !== "" ? SysBadges.badgeFor(card.system) : null
        readonly property real stripW: SysBadges.stripThick(stripSpec, Math.max(1, Math.min(width, height)), vpx(12))
        readonly property bool stripAcross: height > width
        readonly property real stripArt: Math.round(stripW * SysBadges.stripReach(stripSpec))
        // (Build 464) The art tucks under the strip by the corner radius, as
        // on the tiles (DynamicGridItem), so its rounded corner on the
        // strip's side is under the strip: only the card's own four corners
        // are round. No strip: the art starts at the edge, corner round.
        readonly property real tuck: stripArt > 0 ? Math.max(0, stripArt - card.radius) : 0
        Item {
        id: artArea
            anchors.fill: parent
            anchors.leftMargin: artBox.stripAcross ? 0 : artBox.tuck
            anchors.topMargin: artBox.stripAcross ? artBox.tuck : 0
            Image {
            id: boxArt
                width: parent.width; height: parent.height + card.radius   // (the rounding below falls under the clip)
                visible: card.useBox && boxFx.failed
                source: card.fanGone ? card.boxSrc : ""
                sourceSize: Qt.size(Math.ceil(width * 1.2), Math.ceil(height * 1.2))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            RoundedArt { id: boxFx; anchors.fill: boxArt; source: boxArt; crop: true; radius: card.radius
                         visible: card.useBox && !failed && boxArt.status === Image.Ready }
            // No box front: the fanart cropped to fill, its logo in the middle.
            Image {
            id: fan
                width: parent.width; height: parent.height + card.radius
                visible: !card.useBox && fanFx.failed
                source: card.fanSrc
                sourceSize: Qt.size(Math.ceil(width * 1.2), Math.ceil(height * 1.2))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            RoundedArt { id: fanFx; anchors.fill: fan; source: fan; crop: true; radius: card.radius
                         visible: !card.useBox && !failed && fan.status === Image.Ready }
            Image {
            id: logo
                anchors { fill: parent; margins: parent.width / 10 }
                source: card.useBox ? "" : card.logoSrc
                sourceSize: Qt.size(240, 180)
                fillMode: Image.PreserveAspectFit
                asynchronous: true; smooth: true
            }
            // Neither box front nor logo: the title, as the game tiles do.
            Text {
                visible: !card.useBox && logo.status !== Image.Ready
                anchors { fill: parent; margins: card.u(16) }
                text: card.game ? card.game.title : ""
                wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: card.t(27); font.bold: true
                style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.35)
            }
        }
        // The system badge (Global/SystemBadge.qml) on the art, as the game
        // card's More from page: it stays on focus.
        SystemBadge {
            anchors.fill: parent
            system: card.system
            source: card.badgeSource
            artRadius: card.radius
            roundFoot: false        // (build 464) the strip stops at the title box: square foot
            outlined: true          // (build 412) a thin dark edge on the Game Pass look
            place: card.badgePlace  // (build 496) "more" on a More page: smaller
        }
    }

    // ── The title box ────────────────────────────────────────────────────
    Item {
        anchors { top: artBox.bottom; left: parent.left; right: parent.right; bottom: parent.bottom
                  leftMargin: card.u(16); rightMargin: card.u(16) }
        Text {
        id: sysLine
            y: card.u(12)
            width: parent.width; elide: Text.ElideRight
            text: card.systemName
            color: card.ink; opacity: 0.75
            font.family: subtitleFont.name; font.pixelSize: card.t(17)
        }
        Text {
            anchors.top: sysLine.bottom; anchors.topMargin: card.u(4)
            width: parent.width
            text: card.game ? card.game.title : ""
            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
            lineHeightMode: Text.FixedHeight; lineHeight: card.u(27)
            color: card.ink; font.family: subtitleFont.name; font.pixelSize: card.t(22)
        }
        Text {
            visible: text !== ""
            anchors.bottom: parent.bottom; anchors.bottomMargin: card.u(10)
            width: parent.width; elide: Text.ElideRight
            text: card.year
            color: card.ink; opacity: 0.85
            font.family: subtitleFont.name; font.pixelSize: card.t(17)
        }
    }
}
