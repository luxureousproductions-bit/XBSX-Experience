// Harness only (androidrun.sh PGX=1): a stand-in for Pegasus X's api.device
// (build 2210+), so the theme's pgx / pgxBt paths can be seen without a
// device. androidrun copies this into the harness copy of the theme, points
// every "api.device" there at it, and fills `cfg` from PGXSTATE (JSON):
//   wifi: 0-4 | "nonet" | "air" | "off"   bt: "off" | "on" | "connected"
//   muted, audio ("speaker", "headphones", "bluetooth"...), thermal 0-6,
//   pad (external pad battery, -1 = none)
import QtQuick 2.15

QtObject {
    property var cfg: ({})
    // Android's Home button (Pegasus X build with it). The harness fires it
    // with xkeys' "home" token (F12, a Shortcut androidrun adds).
    signal homePressed()
    function c(k, d) { return cfg[k] !== undefined ? cfg[k] : d; }
    // Stock values, passed through from the real api.device.
    readonly property real batteryPercent: api.device.batteryPercent
    readonly property bool batteryCharging: api.device.batteryCharging
    readonly property real batterySeconds: api.device.batterySeconds
    // Wi-Fi / network
    readonly property var wifiSetting: c("wifi", 3)
    readonly property bool airplaneMode: wifiSetting === "air"
    readonly property bool wifiEnabled: wifiSetting !== "off" && wifiSetting !== "air"
    readonly property bool wifiConnected: wifiEnabled
    readonly property int wifiLevel: typeof wifiSetting === "number" ? wifiSetting : 3
    readonly property int wifiRssi: -60
    readonly property string network: wifiConnected ? "wifi" : "none"
    readonly property bool internet: wifiConnected && wifiSetting !== "nonet"
    // Clock: Android's format (24 h when cfg.h24)
    property date now: new Date()
    readonly property bool use24Hour: c("h24", false)
    readonly property string clockText: Qt.formatTime(now, use24Hour ? "HH:mm" : "h:mm AP")
    property Timer tick: Timer { interval: 1000; running: true; repeat: true; onTriggered: parent_now() }
    function parent_now() { now = new Date(); }
    // Sound
    readonly property real volume: 0.6
    readonly property bool muted: c("muted", false)
    readonly property string audioOutput: c("audio", "bluetooth")
    // Battery extras
    readonly property real batteryTemperature: 41.5
    readonly property string batterySource: ""
    readonly property string batteryHealth: "good"
    // Heat, system
    readonly property int thermalStatus: c("thermal", 0)
    readonly property bool darkMode: true
    readonly property string deviceModel: "Retroid Pocket 5 (harness)"
    readonly property var gamepads: c("pad", 40) >= 0
        ? [{ name: "Built-in controller", builtIn: true, battery: -1, charging: false },
           { name: "Xbox Wireless Controller", builtIn: false, battery: c("pad", 40), charging: false }]
        : [{ name: "Built-in controller", builtIn: true, battery: -1, charging: false }]
    readonly property var storage: [
        { name: "Internal storage", path: "/storage/emulated/0", free: 41.2 * 1073741824, total: 128 * 1073741824, removable: false },
        { name: "SD card", path: "/storage/1234-ABCD", free: 312 * 1073741824, total: 512 * 1073741824, removable: true }
    ]
    // Bluetooth
    readonly property string btSetting: c("bt", "connected")
    readonly property bool bluetoothEnabled: btSetting !== "off"
    readonly property bool bluetoothConnected: btSetting === "connected"
    readonly property var bluetoothDevices: bluetoothConnected
        ? [{ name: "WH-1000XM5", kind: "audio", battery: 60 }, { name: "Xbox Wireless Controller", kind: "controller", battery: 40 }]
        : []
}
