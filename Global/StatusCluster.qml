import QtQuick 2.15
import QtGraphicalEffects 1.15   // ColorOverlay: the white icons on a light page

// The status cluster, as on the console's dashboard: Wi-Fi · headset ·
// battery · clock in one small line at the top-right. Every page shows the
// same component, driven by the same settings (ShowClock / ShowBattery /
// ShowWifi) and by Settings › Status bar's "show on" lists (statusItemOn).
//
//     StatusCluster { page: "Home"; anchors.fill: parent; z: 50 }
//
// The Guide menu (App drawer) shows the console's other form instead
// (guide: true): RA points · headset · battery on the first line and a large
// clock under it. Pages fade their own cluster out while the drawer is open,
// so the two cross-fade rather than stack.
//
// Sizes are the console's at 1080p, in vpx (720-based): small text 21 px
// (vpx 14), the big clock 50 px (vpx 33), icons about 23 px, 19 px apart.
Item {
    id: statusCluster

    // When true (set by a page with a white background), normally-white
    // chrome flips to black so it stays visible. Status colors (charging
    // green, low-battery red) are left alone.
    property bool dark: false
    property color fg: dark ? "black" : "white"
    // The page this bar is on ("Home", "My games & apps", "Game details",
    // "Settings", "RetroAchievements", "Guide"): Settings › Status bar can
    // turn each item off per page (theme.qml statusItemOn). "" = always on.
    property string page: ""
    // Top offset: Home's bar sits lower, on the console's line.
    property real topInset: vpx(12)
    // Right inset: pages pass their own margin; the console's Home uses the
    // content margin.
    property real rightInset: vpx(25)
    // The Guide menu's two-line form.
    property bool guide: false
    // Pages fade out while the drawer shows its own cluster.
    property bool hideWhileDrawer: !guide

    // Text sizes per theme.qml textCurves: Home's own curve, the Guide's
    // slight bump; other pages the plain step.
    readonly property real smallPx: guide ? fpxCurve(14, "guideStatus") : page === "Home" ? fpxCurve(14, "homeStatus") : fpx(14)
    readonly property real bigPx: guide ? fpxCurve(33, "guideStatus") : fpx(33)
    readonly property real iconPx: vpx(15)
    readonly property real gapPx: vpx(13)

    readonly property bool clockOn:   settings.ShowClock !== "No" && statusItemOn(page, "Clock")
    readonly property bool wifiOn:    settings.ShowWifi !== "No" && statusItemOn(page, "Wi-Fi")
    readonly property bool battOn:    settings.ShowBattery !== "No" && batteryDisplay.batteryAvailable && statusItemOn(page, "Battery")
    // Only when the frontend reports one (Global/Platform.qml headsetOn);
    // never guessed.
    readonly property bool headsetOn: platform.headsetOn && statusItemOn(page, "Headset")
    readonly property bool pointsOn:  guide && (profileXbox ? xboxData.gamerscore >= 0 : cheevosData.raUserName !== "" && (cheevosData.hardcorePoints + cheevosData.softcorePoints) > 0)
    readonly property string clockFormat: settings.ShowClock === "24hr" ? "HH:mm" : "h:mm AP"
    // Pegasus X formats the clock as Android is set (12/24 h) and changes it
    // right on the minute; stock Pegasus: the theme's own, on a timer.
    property string ownClockText: Qt.formatTime(new Date(), clockFormat)
    readonly property string clockText: pgx ? String(api.device.clockText) : ownClockText
    onClockFormatChanged: ownClockText = Qt.formatTime(new Date(), clockFormat)
    Timer {
        interval: 60000; repeat: true; running: !pgx; triggeredOnStart: true
        onTriggered: statusCluster.ownClockText = Qt.formatTime(new Date(), statusCluster.clockFormat)
    }

    // ── Pegasus X only (theme.qml pgx / pgxBt) ──────────────────────────
    // Wi-Fi from Android: bars, no internet, airplane mode.
    readonly property string pgxWifiIcon: {
        if (!pgx) return "";
        var d = api.device;
        if (d.airplaneMode) return "airplane";
        if (d.wifiConnected) return d.internet ? "wifi_" + Math.max(0, Math.min(4, d.wifiLevel)) : "wifi_nointernet";
        if (d.network === "none" || !d.network) return d.wifiEnabled ? "wifi_0" : "";
        return d.internet ? "" : "wifi_nointernet";      // mobile / ethernet: no Wi-Fi symbol
    }
    readonly property bool btOn: pgxBt && api.device.bluetoothEnabled && statusItemOn(page, "Bluetooth")
    // External controllers (gamepads); headsets come from bluetoothDevices
    // only, so nothing shows twice.
    readonly property var pads: {
        if (!pgx || !statusItemOn(page, "Controllers")) return [];
        var g = api.device.gamepads || [], out = [];
        for (var i = 0; i < g.length; i++) if (g[i] && !g[i].builtIn) out.push(g[i]);
        return out;
    }
    readonly property int headsetBattery: {
        if (!pgxBt) return -1;
        var b = api.device.bluetoothDevices || [];
        for (var i = 0; i < b.length; i++) if (b[i] && b[i].kind === "audio" && b[i].battery >= 0) return b[i].battery;
        return -1;
    }
    readonly property bool muted: pgx && api.device.muted
    readonly property bool hotOn: deviceHot && statusItemOn(page, "Heat warning")

    opacity: (hideWhileDrawer && drawerOpen) ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: animMs(180) } }

    // ── Line 1 ───────────────────────────────────────────────────────────
    Row {
        id: line1
        anchors { top: parent.top; topMargin: statusCluster.topInset; right: parent.right; rightMargin: statusCluster.rightInset }
        height: Math.max(statusCluster.smallPx * 1.25, statusCluster.iconPx)
        spacing: statusCluster.gapPx

        // RA points, "P 4,740"-style: the console's gamerscore badge with a P (the Guide menu only).
        Row {
            visible: statusCluster.pointsOn
            spacing: vpx(5)
            anchors.verticalCenter: parent.verticalCenter
            Image {
                source: "../assets/images/fluent/" + (profileXbox ? "gamerscore" : "points") + ".svg"
                width: statusCluster.iconPx; height: width
                sourceSize: Qt.size(Math.round(hrpx(24)), Math.round(hrpx(24)))
                anchors.verticalCenter: parent.verticalCenter
                opacity: statusCluster.dark ? 0.85 : 1
            }
            Text {
                // RA: Hardcore points alone, as on Home (never Hardcore and Casual added)
                text: profileXbox ? cheevosData.raFmt(xboxData.gamerscore) : cheevosData.raFmt(cheevosData.hardcorePoints)
                color: statusCluster.fg
                font.pixelSize: statusCluster.smallPx
                font.family: subtitleFont.name
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Pegasus X: heat warning (orange), controllers with battery,
        // Bluetooth.
        Image {
            visible: statusCluster.hotOn
            source: "../assets/images/fluent/hot.svg"
            width: statusCluster.iconPx * 1.15; height: width
            sourceSize: Qt.size(Math.round(hrpx(28)), Math.round(hrpx(28)))
            anchors.verticalCenter: parent.verticalCenter
            layer.enabled: true
            layer.effect: ColorOverlay { color: "#FF9F1A" }
        }
        Repeater {
            model: statusCluster.pads
            delegate: Row {
                spacing: vpx(3)
                anchors.verticalCenter: parent.verticalCenter
                Image {
                    source: "../assets/images/icon_games.svg"
                    width: statusCluster.iconPx * 1.25; height: width
                    sourceSize: Qt.size(Math.round(hrpx(32)), Math.round(hrpx(32)))
                    anchors.verticalCenter: parent.verticalCenter
                    layer.enabled: statusCluster.dark
                    layer.effect: ColorOverlay { color: "black" }
                }
                Text {
                    visible: modelData.battery >= 0
                    text: modelData.battery + "%"
                    color: (modelData.battery <= 20 && !modelData.charging) ? "#EF5350" : statusCluster.fg
                    font.pixelSize: statusCluster.smallPx * 0.85
                    font.family: subtitleFont.name
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
        Image {
            visible: statusCluster.btOn
            source: "../assets/images/fluent/" + (api.device.bluetoothConnected ? "bluetooth_connected" : "bluetooth") + ".svg"
            width: statusCluster.iconPx * 1.1; height: width
            sourceSize: Qt.size(Math.round(hrpx(28)), Math.round(hrpx(28)))
            anchors.verticalCenter: parent.verticalCenter
            layer.enabled: statusCluster.dark
            layer.effect: ColorOverlay { color: "black" }
        }

        // Wi-Fi (the console's small line only; the Guide form has none).
        // Pegasus X: bars from Android, no internet, airplane mode.
        Image {
            visible: pgx && statusCluster.wifiOn && !statusCluster.guide && statusCluster.pgxWifiIcon !== ""
            source: statusCluster.pgxWifiIcon !== "" ? "../assets/images/fluent/" + statusCluster.pgxWifiIcon + ".svg" : ""
            width: statusCluster.iconPx * 1.15; height: width
            sourceSize: Qt.size(Math.round(hrpx(28)), Math.round(hrpx(28)))
            anchors.verticalCenter: parent.verticalCenter
            layer.enabled: statusCluster.dark
            layer.effect: ColorOverlay { color: "black" }
        }
        // Stock Pegasus: the theme's own reachability check.
        Image {
            id: wifiIndicator
            visible: !pgx && statusCluster.wifiOn && !statusCluster.guide
            source: "../assets/images/fluent/wifi.svg"
            width: statusCluster.iconPx * 1.15; height: width
            sourceSize: Qt.size(Math.round(hrpx(28)), Math.round(hrpx(28)))
            anchors.verticalCenter: parent.verticalCenter
            // One poll for the whole theme (theme.qml netOnline): dimmed when
            // offline.
            opacity: netOnline ? 1 : 0.35
            // A white-stroke SVG; on a light page it's drawn through a dark
            // tint instead of a second asset.
            layer.enabled: statusCluster.dark
            layer.effect: ColorOverlay { color: "black" }
        }

        // Headset: shown only while the frontend reports a headset; crossed
        // out while muted (Pegasus X), with its battery when Bluetooth
        // reports one. Muted with no headset: a muted speaker.
        Image {
            visible: statusCluster.muted && !statusCluster.headsetOn && statusItemOn(statusCluster.page, "Headset")
            source: "../assets/images/fluent/speaker_muted.svg"
            width: statusCluster.iconPx * 1.15; height: width
            sourceSize: Qt.size(Math.round(hrpx(28)), Math.round(hrpx(28)))
            anchors.verticalCenter: parent.verticalCenter
            layer.enabled: statusCluster.dark
            layer.effect: ColorOverlay { color: "black" }
        }
        Image {
            visible: statusCluster.headsetOn
            source: "../assets/images/fluent/" + (statusCluster.muted ? "headset_muted" : "headset") + ".svg"
            width: statusCluster.iconPx * 1.15; height: width
            sourceSize: Qt.size(Math.round(hrpx(28)), Math.round(hrpx(28)))
            anchors.verticalCenter: parent.verticalCenter
            layer.enabled: statusCluster.dark
            layer.effect: ColorOverlay { color: "black" }
        }

        // The headset's battery (Bluetooth), after its symbol.
        Text {
            visible: statusCluster.headsetOn && statusCluster.headsetBattery >= 0
            text: statusCluster.headsetBattery + "%"
            color: statusCluster.fg
            font.pixelSize: statusCluster.smallPx * 0.85
            font.family: subtitleFont.name
            anchors.verticalCenter: parent.verticalCenter
        }
        // Battery — the console's icon: outlined body + terminal cap, a
        // proportional fill, the charge bolt or percentage inside. Plain
        // Rectangles only.
        Item {
            id: batteryDisplay
            property bool batteryAvailable: !isNaN(api.device.batteryPercent) && api.device.batteryPercent >= 0
            property int  pct: batteryAvailable ? Math.round(api.device.batteryPercent * 100) : 0
            property bool charging: api.device.batteryCharging
            property color fillColor: charging ? "#3DD13D" : (pct <= 20 ? "#EF5350" : statusCluster.fg)
            // "Battery Only" (icon), "Percentage Only" (text), "Combined"
            // (icon with the % inside). A legacy "Yes" maps to Battery Only.
            property string mode: settings.ShowBattery === "Percentage Only" ? "Percentage Only"
                                : settings.ShowBattery === "Combined" ? "Combined" : "Battery Only"
            visible: statusCluster.battOn
            width: mode === "Percentage Only" ? pctRow.width : vpx(24)
            height: mode === "Percentage Only" ? pctRow.height : vpx(12)
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                id: batteryBody
                visible: batteryDisplay.mode !== "Percentage Only"
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                width: parent.width - vpx(3)
                radius: vpx(2.5)
                color: "transparent"
                border.color: statusCluster.fg
                border.width: vpx(1.4)
                Rectangle {
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: vpx(2.2) }
                    width: Math.max(0, (batteryBody.width - vpx(4.4)) * (batteryDisplay.pct / 100))
                    radius: vpx(1.5)
                    color: batteryDisplay.fillColor
                    opacity: 0.9
                    Behavior on width { NumberAnimation { duration: 300 } }
                }
                Text {
                    anchors.centerIn: parent
                    visible: batteryDisplay.mode === "Combined" && !batteryDisplay.charging
                    text: batteryDisplay.pct + "%"
                    color: "white"
                    style: Text.Outline
                    styleColor: Qt.rgba(0, 0, 0, 0.75)
                    font.pixelSize: statusCluster.guide ? fpxCurve(8, "guideStatus") : statusCluster.page === "Home" ? fpxCurve(8, "homeStatus") : fpx(8)
                    font.family: subtitleFont.name
                    font.bold: true
                }
                // Charging bolt: an SVG (the ⚡ glyph is a fixed yellow
                // emoji on Android, and Canvas is unreliable there).
                Image {
                    visible: batteryDisplay.charging
                    anchors.centerIn: parent
                    width: vpx(7); height: vpx(9)
                    source: "../assets/images/fluent/bolt.svg"
                    sourceSize: Qt.size(Math.round(hrpx(14)), Math.round(hrpx(18)))
                    layer.enabled: statusCluster.dark
                    layer.effect: ColorOverlay { color: "black" }
                }
            }
            // Terminal cap
            Rectangle {
                visible: batteryDisplay.mode !== "Percentage Only"
                anchors { left: batteryBody.right; leftMargin: vpx(0.8); verticalCenter: parent.verticalCenter }
                width: vpx(2.2)
                height: parent.height * 0.45
                radius: vpx(1)
                color: statusCluster.fg
            }
            // Percentage Only — text in the clock's size.
            Row {
                id: pctRow
                visible: batteryDisplay.mode === "Percentage Only"
                spacing: vpx(4)
                Image {
                    visible: batteryDisplay.charging
                    width: vpx(8); height: vpx(11)
                    anchors.verticalCenter: parent.verticalCenter
                    source: "../assets/images/fluent/bolt.svg"
                    sourceSize: Qt.size(Math.round(hrpx(16)), Math.round(hrpx(22)))
                    layer.enabled: statusCluster.dark
                    layer.effect: ColorOverlay { color: "black" }
                }
                Text {
                    text: batteryDisplay.pct + "%"
                    color: (batteryDisplay.pct <= 20 && !batteryDisplay.charging) ? "#EF5350" : statusCluster.fg
                    font.pixelSize: statusCluster.smallPx
                    font.family: subtitleFont.name
                }
            }
        }

        // The small clock (not in the Guide form, which has the big one).
        Text {
            id: sysTime
            visible: statusCluster.clockOn && !statusCluster.guide
            text: statusCluster.clockText
            color: statusCluster.fg
            font.pixelSize: statusCluster.smallPx
            font.family: subtitleFont.name
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // ── Line 2: the Guide menu's big clock ────────────────────────────────
    Text {
        visible: statusCluster.guide && statusCluster.clockOn
        text: statusCluster.clockText
        color: statusCluster.fg
        font.pixelSize: statusCluster.bigPx
        font.family: subtitleFont.name
        font.bold: true
        anchors { top: line1.bottom; topMargin: vpx(2); right: line1.right }
    }
}
