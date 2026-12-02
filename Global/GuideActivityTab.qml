// XBSX-Experience – GuideActivityTab.qml (build 350)
// The Guide's Game activity tab, under its heading (Global/AppDrawer.qml
// places it and moves the cursor): Achievements (two lines: the trophy
// count and the score), More achievements, Stats, a divider, Friends who
// play, Looking for Group, Events, Go to official club; the game's art in
// a band along the panel's foot with its name over it.
// Sizes: E's console footage at 1080p (R01), in the theme's 720p vpx.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../RetroAchievements" as RAx

Item {
id: tab

    property var ad: null                // GuideActivityData
    property int current: 0              // focused row (0 … 6)
    property bool focused: false         // the cursor is in the tab
    property bool behind: false          // a pop-out is open over the Guide
    property real inset: vpx(22)         // the heading's text inset
    property real panelRadius: vpx(14)
    property color ink: menuPal.ink
    property color rowSel: menuPal.cardSel
    property color panelColor: menuPal.panel
    // How far down the rows start (under the heading).
    property real rowsTop: 0
    signal rowClicked(int i)

    readonly property var rows: [
        { label: "Achievements" }, { label: "More achievements" }, { label: "Stats" },
        { label: "Friends who play" }, { label: "Looking for Group" }, { label: "Events" },
        { label: "Go to official club", icon: "../assets/icons/guide/club.svg" }
    ]
    readonly property var g: ad ? ad.game : null
    readonly property real rowH: vpx(50)          // 75 px apart
    readonly property real achH: vpx(78)          // the two-line row (117 px)
    readonly property real sepH: vpx(20)          // the divider's gap (Stats → Friends: 105 px)

    // ── The game's art along the foot ─────────────────────────────────────
    // Background (fanart), else a screenshot: cropped to fill, from the
    // panel's colour (y 660) to clear (880), darkened to about 35%. Static:
    // drawn once (the mask follows the panel's rounded foot).
    readonly property string artSource: g ? (g.assets.background || g.assets.screenshot || "") : ""
    Item {
    id: band
        visible: !!tab.g && artSource !== ""
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * 388 / 1016
        layer.enabled: visible
        layer.effect: OpacityMask { maskSource: bandMask }
        Image {
            anchors.fill: parent
            source: tab.artSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: Math.round(width)
            smooth: true
        }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.65 }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0;  color: tab.panelColor }
                GradientStop { position: 0.57; color: Qt.rgba(tab.panelColor.r, tab.panelColor.g, tab.panelColor.b, 0) }
            }
        }
        Text {
            anchors { left: parent.left; right: parent.right; leftMargin: tab.inset; rightMargin: tab.inset }
            y: parent.height - vpx(70)
            horizontalAlignment: Text.AlignHCenter
            text: tab.g ? String(tab.g.title).toUpperCase() : ""
            color: "#FFFFFF"
            font.family: titleFont.name
            font.pixelSize: fpx(24)
            elide: Text.ElideRight
        }
    }
    Rectangle {
    id: bandMask
        visible: false
        width: band.width; height: band.height
        radius: tab.panelRadius
        // Square at the top: only the foot is rounded.
        Rectangle { width: parent.width; height: parent.radius * 2; color: "white" }
        color: "white"
    }

    // ── The rows ──────────────────────────────────────────────────────────
    Column {
    id: rowsCol
        y: tab.rowsTop
        width: parent.width
        Repeater {
            model: tab.rows
            delegate: Item {
            id: row
                width: rowsCol.width
                readonly property bool cur: tab.focused && tab.current === index
                height: (index === 0 ? tab.achH : tab.rowH) + (index === 3 ? tab.sepH : 0)

                // The divider between Stats and Friends who play.
                Rectangle {
                    visible: index === 3
                    x: tab.inset; width: parent.width - tab.inset * 2
                    y: (tab.sepH - height) / 2
                    height: Math.max(1, Math.round(vpx(1.4)))
                    color: menuPal.divider
                }
                Item {
                id: body
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: index === 0 ? tab.achH : tab.rowH
                    // The focus ring, 8 px in from the panel's edges (79 px
                    // tall on a one-line row). Dim while a pop-out is open.
                    Rectangle {
                        anchors { fill: parent; leftMargin: vpx(5); rightMargin: vpx(5)
                                  topMargin: index === 0 ? 0 : -vpx(1.5); bottomMargin: index === 0 ? 0 : -vpx(1.5) }
                        radius: vpx(6)
                        visible: row.cur
                        color: tab.rowSel
                        border.width: vpx(2)
                        border.color: theme.accent
                        opacity: tab.behind ? 0.35 : 1
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        AccentHalo { active: row.cur && !tab.behind; targetRadius: parent.radius }
                    }
                    Row {
                        visible: index !== 0
                        x: tab.inset
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: vpx(10)
                        Image {
                            visible: !!modelData.icon
                            anchors.verticalCenter: parent.verticalCenter
                            width: visible ? Math.round(vpx(16)) : 0; height: width
                            source: modelData.icon || ""
                            sourceSize: Qt.size(Math.round(vpx(32)), Math.round(vpx(32)))
                            smooth: true
                            layer.enabled: visible && menuPal.light
                            layer.effect: ColorOverlay { color: tab.ink }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: tab.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                        }
                    }
                    // Achievements: two lines.
                    Column {
                        visible: index === 0
                        x: tab.inset
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: vpx(4)
                        Text {
                            text: "Achievements"
                            color: tab.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                        }
                        Item {
                            width: line2.width; height: line2.height
                            Text {
                                visible: !line2.visible
                                text: tab.ad && tab.ad.phase === 2 && !tab.ad.has ? "No achievements"
                                    : !tab.g ? "No achievements" : ""
                                color: menuPal.dim
                                font.family: subtitleFont.name
                                font.pixelSize: fpx(15.6)
                            }
                            Row {
                            id: line2
                                visible: !!tab.ad && tab.ad.has
                                spacing: vpx(6)
                                Image {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.round(vpx(14)); height: width
                                    source: "../assets/images/trophy_outline.svg"
                                    sourceSize: Qt.size(Math.round(vpx(28)), Math.round(vpx(28)))
                                    layer.enabled: menuPal.light
                                    layer.effect: ColorOverlay { color: menuPal.dim }
                                    opacity: menuPal.light ? 1 : 0.7
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tab.ad && tab.ad.info ? tab.ad.info.earned + "/" + tab.ad.info.total : ""
                                    color: menuPal.dim
                                    font.family: subtitleFont.name
                                    font.pixelSize: fpx(15.6)
                                }
                                Item { width: vpx(10); height: 1; visible: tab.ad && tab.ad.hasScore }
                                RAx.PointsGlyph {
                                    visible: !!tab.ad && tab.ad.hasScore
                                    anchors.verticalCenter: parent.verticalCenter
                                    letter: "P"
                                    size: vpx(14)
                                    fill: menuPal.dim
                                    textColor: tab.panelColor
                                }
                                Text {
                                    visible: !!tab.ad && tab.ad.hasScore
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tab.ad && tab.ad.info ? tab.ad.info.score + "/" + tab.ad.info.scoreTotal : ""
                                    color: menuPal.dim
                                    font.family: subtitleFont.name
                                    font.pixelSize: fpx(15.6)
                                }
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: tab.rowClicked(index)
                    }
                }
            }
        }
    }
}
