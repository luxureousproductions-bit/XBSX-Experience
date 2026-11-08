// XBSX-Experience – what we're running on, answered once.
//
// The OS, and which Pegasus this is: stock, or Pegasus X with its extra
// features (api.frontendInfo, present on Pegasus X build 90+). Screens ask
// this object instead of probing `typeof api.x` themselves, so a feature
// check reads the same everywhere and a new one is added in one place.
// Every answer is a plain value on stock Pegasus, so nothing here can throw.
import QtQuick 2.15

QtObject {
id: platform

    // ── OS ────────────────────────────────────────────────────────────────
    readonly property string os: Qt.platform.os
    readonly property bool isAndroid: os === "android"
    readonly property bool isWindows: os === "windows"
    readonly property bool isLinux:   os === "linux"
    readonly property bool isMac:     os === "osx"

    // ── Pegasus / Pegasus X ───────────────────────────────────────────────
    readonly property var  frontendInfo: (typeof api.frontendInfo !== "undefined" && api.frontendInfo) ? api.frontendInfo : null
    readonly property bool isPegasusX: !!frontendInfo && frontendInfo.name === "Pegasus X"
    readonly property string frontendName:    frontendInfo ? (frontendInfo.name || "Pegasus") : "Pegasus"
    readonly property string frontendVersion: frontendInfo ? String(frontendInfo.version || "") : ""
    readonly property int    frontendBuild:   frontendInfo ? (parseInt(frontendInfo.build) || 0) : 0
    readonly property var    features: (frontendInfo && frontendInfo.features) ? frontendInfo.features : []
    function has(feature) { return features.indexOf(feature) >= 0; }

    // Feature checks. The API probes stay as the fallback for a Pegasus X
    // older than frontendInfo, and for anything a stock build might add.
    readonly property bool hasPdf:        has("pdf")        || typeof api.pdfPageCount === "function"
    readonly property bool hasFindManual: has("findManual") || typeof api.findManual === "function"
    readonly property bool instantReturn: has("instantReturn")   // the theme stays loaded while a game runs
    readonly property bool atomicMemory:  has("atomicMemory")    // settings saves are coalesced + atomic

    // ── Audio output (headset) ────────────────────────────────────────────
    // Stock Pegasus exposes nothing about audio devices (api.device has only
    // the battery), and no public Pegasus X build does either. The status
    // bar's headset icon therefore waits on a property the frontend would
    // have to add; this probe reads it the moment it exists:
    //   api.device.audioOutput = { kind: "bluetooth" | "wired" | "speaker" | "hdmi",
    //                              name: "WH-1000XM5" }
    // (or a "audioOutput" entry in frontendInfo.features). TODO(pegasus-fork):
    // expose it from Android's AudioManager (getDevices(GET_DEVICES_OUTPUTS)
    // + ACTION_HEADSET_PLUG / BluetoothHeadset) with a notify signal.
    readonly property var audioOutput: (typeof api.device !== "undefined" && api.device
                                        && typeof api.device.audioOutput !== "undefined") ? api.device.audioOutput : null
    // Pegasus X (build 2210+) ships it as a plain string: "speaker",
    // "headphones", "bluetooth", "usb", "hdmi". The object form above stays
    // readable, in case a build ever sends one.
    readonly property string audioKind: !audioOutput ? "" : (typeof audioOutput === "string" ? audioOutput : String(audioOutput.kind || ""))
    readonly property bool headsetOn: ["headphones", "bluetooth", "usb", "wired"].indexOf(audioKind) >= 0

    // One line for lastrun.log and the Diagnostics page.
    readonly property string frontendLine: isPegasusX
        ? frontendName + " " + frontendVersion + (frontendBuild ? " build " + frontendBuild : "")
        : "stock Pegasus"
    readonly property string featureLine: features.length ? features.join(", ") : "none"
}
