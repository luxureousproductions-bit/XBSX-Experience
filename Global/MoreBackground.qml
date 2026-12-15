// Copyright (C) 2026 Esteban / XBSX-Experience
//
// MoreBackground (build 414): the More pages' default background, moved out
// of Global/CollectionMorePage.qml unchanged so the Search page can share it
// (plain, with shapes: false, as on the console's search).
//
// Build 391 (refs 01-06): the console's More games background. Two native
// gradients (no Canvas, no shader): teal on the left to muted purple on the
// right along the middle (sampled #0B2E34, #19262C, #22202E), darker along the
// top, darkest top left, a little bluer along the bottom. Over it, the moving
// triangles and streaks (build 391; art since build 401).
//
// The caller fills its page with it (anchors.fill) and sets:
//   live    false pauses the drift (the page hidden, under a game card, the
//           app not active, a preview video playing)
//   shapes  false: no triangles or streaks (none built: the Loader unloads)
//   the art sources and the gradient colours, defaulting to the More page's.
// Sizes are reference pixels at 1920 wide, scaled to this item's width.

import QtQuick 2.15

Item {
id: bg

    property bool live: true
    property bool shapes: true
    // The art. With either source "", nothing is built or animated:
    //   assets/images/triangle.png  56 x 56, transparent, a thin
    //     triangle outline, 4 px stroke (2 px at 1080p), #C8D4E0, opaque
    //   assets/images/streak.png    500 x 4, transparent, a white
    //     line, soft ends (fading over the last 15-20 % each side)
    property string triSrc: "../assets/images/triangle.png"
    property string streakSrc: "../assets/images/streak.png"
    // The gradient: left, middle and right along the middle; a tint along the
    // top and one along the bottom; the darker top-left corner.
    property color colLeft: "#0B2E34"
    property color colMid: "#19262C"
    property color colRight: "#22202E"
    property color topTint: Qt.rgba(0, 0.06, 0.03, 0.32)
    property color bottomTint: Qt.rgba(0.02, 0.07, 0.2, 0.22)
    property color cornerShade: Qt.rgba(0, 0, 0, 0.32)

    function sx(px) { return px * bg.width / 1920; }
    function rnd(i, k) { var v = Math.sin(i * 12.9898 + k * 78.233) * 43758.5453; return v - Math.floor(v); }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: bg.colLeft }
            GradientStop { position: 0.5; color: bg.colMid }
            GradientStop { position: 1.0; color: bg.colRight }
        }
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0;  color: bg.topTint }
            GradientStop { position: 0.42; color: Qt.rgba(0, 0, 0, 0) }
            GradientStop { position: 1.0;  color: bg.bottomTint }
        }
    }
    // Top left, darker still (#051512 against #0B2E34 below it).
    Rectangle {
        width: parent.width * 0.45; height: parent.height * 0.4
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: bg.cornerShade }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0) }
        }
    }
    // The moving triangles and streaks over it: plain Images, animated on
    // x, y, rotation and opacity only (no layer, shader or blur, no timers or
    // per-frame script). Built only while `shapes` is on (the Loader unloads
    // otherwise) and paused while `live` is off. Each piece fades in, drifts
    // down and left (or slides along its slant), turns, fades out and starts
    // again while unseen, each on its own 20-30 s, so no loop shows.
    Loader {
        anchors.fill: parent
        // (not before it has its size: each piece's run is set from it when
        // its animation starts)
        active: bg.shapes && bg.width > 0 && bg.height > 0 && (bg.triSrc !== "" || bg.streakSrc !== "")
        sourceComponent: Item {
            Repeater {
                model: bg.triSrc !== "" ? 14 : 0
                delegate: Image {
                id: tri
                    // spread over the screen (a grid with a jitter), each its own pace
                    readonly property real x0: bg.width * ((index % 5) / 5 + bg.rnd(index, 1) * 0.2) + bg.sx(260)
                    readonly property real y0: bg.height * (Math.floor(index / 5) / 3 + bg.rnd(index, 2) * 0.33) - bg.sx(140)
                    readonly property int dur: 20000 + Math.round(bg.rnd(index, 3) * 10000)
                    readonly property real dx: -bg.sx(9) * dur / 1000      // about 9 px/s left
                    readonly property real dy: bg.sx(6) * dur / 1000       // about 6 px/s down
                    readonly property real r0: bg.rnd(index, 4) * 360
                    readonly property real turn: (bg.rnd(index, 5) > 0.5 ? 1 : -1) * (40 + bg.rnd(index, 6) * 50)
                    readonly property real a: 0.35 + bg.rnd(index, 7) * 0.15
                    readonly property real p: bg.rnd(index, 8)               // where in its run it starts
                    source: bg.triSrc
                    width: bg.sx(22 + bg.rnd(index, 9) * 8); height: width
                    sourceSize: Qt.size(56, 56); smooth: true; asynchronous: true
                    x: x0; y: y0; rotation: r0; opacity: 0
                    SequentialAnimation {
                        running: true; paused: !bg.live
                        // the first run starts part way through, so the screen isn't empty at first
                        ParallelAnimation {
                            NumberAnimation { target: tri; property: "x"; from: tri.x0 + tri.dx * tri.p; to: tri.x0 + tri.dx; duration: tri.dur * (1 - tri.p) }
                            NumberAnimation { target: tri; property: "y"; from: tri.y0 + tri.dy * tri.p; to: tri.y0 + tri.dy; duration: tri.dur * (1 - tri.p) }
                            NumberAnimation { target: tri; property: "rotation"; from: tri.r0 + tri.turn * tri.p; to: tri.r0 + tri.turn; duration: tri.dur * (1 - tri.p) }
                            SequentialAnimation {
                                PropertyAction { target: tri; property: "opacity"; value: tri.a }
                                PauseAnimation { duration: Math.max(0, tri.dur * (0.85 - tri.p)) }
                                NumberAnimation { target: tri; property: "opacity"; to: 0; duration: tri.dur * Math.min(0.15, 1 - tri.p) }
                            }
                        }
                        ParallelAnimation {
                            loops: Animation.Infinite
                            NumberAnimation { target: tri; property: "x"; from: tri.x0; to: tri.x0 + tri.dx; duration: tri.dur }
                            NumberAnimation { target: tri; property: "y"; from: tri.y0; to: tri.y0 + tri.dy; duration: tri.dur }
                            NumberAnimation { target: tri; property: "rotation"; from: tri.r0; to: tri.r0 + tri.turn; duration: tri.dur }
                            SequentialAnimation {
                                NumberAnimation { target: tri; property: "opacity"; from: 0; to: tri.a; duration: tri.dur * 0.15 }
                                PauseAnimation { duration: tri.dur * 0.7 }
                                NumberAnimation { target: tri; property: "opacity"; to: 0; duration: tri.dur * 0.15 }
                            }
                        }
                    }
                }
            }
            Repeater {
                model: bg.streakSrc !== "" ? 9 : 0
                delegate: Image {
                id: stk
                    readonly property real ang: -(25 + bg.rnd(index, 11) * 5)          // rising left to right
                    readonly property real len: bg.sx(100 + bg.rnd(index, 12) * 150)
                    readonly property real x0: bg.width * ((index % 3) / 3 + bg.rnd(index, 13) * 0.3)
                    readonly property real y0: bg.height * (Math.floor(index / 3) / 3 + bg.rnd(index, 14) * 0.3)
                    readonly property int dur: 20000 + Math.round(bg.rnd(index, 15) * 10000)
                    readonly property real run: bg.sx(220)                              // how far it slides along its slant
                    readonly property real ux: Math.cos(ang * Math.PI / 180)
                    readonly property real uy: Math.sin(ang * Math.PI / 180)
                    readonly property real a: 0.2 + bg.rnd(index, 16) * 0.15
                    readonly property real p: bg.rnd(index, 17)
                    source: bg.streakSrc
                    width: len; height: Math.max(1, bg.sx(1 + bg.rnd(index, 18)))
                    sourceSize: Qt.size(500, 4); smooth: true; asynchronous: true
                    rotation: ang; x: x0; y: y0; opacity: 0
                    SequentialAnimation {
                        running: true; paused: !bg.live
                        ParallelAnimation {
                            NumberAnimation { target: stk; property: "x"; from: stk.x0 - stk.ux * stk.run * stk.p; to: stk.x0 - stk.ux * stk.run; duration: stk.dur * (1 - stk.p) }
                            NumberAnimation { target: stk; property: "y"; from: stk.y0 - stk.uy * stk.run * stk.p; to: stk.y0 - stk.uy * stk.run; duration: stk.dur * (1 - stk.p) }
                            SequentialAnimation {
                                NumberAnimation { target: stk; property: "opacity"; from: 0; to: stk.a; duration: stk.dur * Math.min(0.3, 1 - stk.p) }
                                PauseAnimation { duration: Math.max(0, stk.dur * (0.6 - stk.p)) }
                                NumberAnimation { target: stk; property: "opacity"; to: 0; duration: stk.dur * Math.min(0.3, 1 - stk.p) }
                            }
                        }
                        ParallelAnimation {
                            loops: Animation.Infinite
                            NumberAnimation { target: stk; property: "x"; from: stk.x0; to: stk.x0 - stk.ux * stk.run; duration: stk.dur }
                            NumberAnimation { target: stk; property: "y"; from: stk.y0; to: stk.y0 - stk.uy * stk.run; duration: stk.dur }
                            SequentialAnimation {
                                NumberAnimation { target: stk; property: "opacity"; from: 0; to: stk.a; duration: stk.dur * 0.3 }
                                PauseAnimation { duration: stk.dur * 0.4 }
                                NumberAnimation { target: stk; property: "opacity"; to: 0; duration: stk.dur * 0.3 }
                            }
                        }
                    }
                }
            }
        }
    }
}
