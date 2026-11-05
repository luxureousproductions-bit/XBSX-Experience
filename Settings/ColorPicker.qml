// XBSX-Experience – ColorPicker.qml
// Settings › Appearance › Custom color: picking a color with the controller
// instead of typing one. Xbox's Custom color (2026) is a hex box, Match my
// gamerpic and a preview; this keeps all three and adds a picker you move:
//   Color      Left / Right slides round the colors (hold to sweep)
//   Shade      Left / Right: seven, light to deep
//   Richness   Left / Right: vivid to grey
//   Match my RA avatar / Match a game's art (Left / Right picks one of your
//              last 10 games): reads the picture and offers its five
//              strongest colors as chips
//   Enter a hex code: the theme's keyboard, for anyone who has one
// The preview on the right shows the pick with the mid and dark shades the
// theme makes from it (theme.qml customAccent). Apply saves it and picks
// Custom; B leaves without changing anything.
//
// The host (SettingsScreen) opens it with open(hex), listens for applied(hex)
// and closed(), and routes "Enter a hex code" through its keyboard
// (hexRequested -> setHex).
//
// Reading a picture's colors needs pixels, which only a Canvas gives QML: one
// 32x32 Canvas, built only while a match is being read.

import QtQuick 2.15

FocusScope {
id: picker

    anchors.fill: parent
    visible: false
    z: 90

    signal applied(string hex)
    signal closed()
    signal hexRequested(string hex)

    // ── State ────────────────────────────────────────────────────────────
    property string hex: "#107C10"           // the pick, as saved
    property int hueStep: 12                  // 0..35, 10 degrees each
    property int shadeStep: 3                 // 0..6, light to deep
    property int richStep: 0                  // 0..4, vivid to grey
    readonly property var shadeL: [0.72, 0.62, 0.53, 0.45, 0.38, 0.31, 0.24]
    readonly property var richS:  [0.80, 0.62, 0.45, 0.28, 0.10]
    readonly property var richNames: ["Vivid", "Rich", "Soft", "Muted", "Grey"]

    property int row: 0                       // see rowNames
    readonly property var rowNames: ["color", "shade", "rich", "avatar", "game", "hex", "chips", "buttons"]
    property int btn: 0                       // 0 Apply, 1 Cancel
    property var chips: []                    // up to five "#RRGGBB"
    property int chip: 0
    property string chipsFrom: ""             // "your avatar" / a game's title
    property string matchNote: ""             // "Reading…" / "No colors found"

    property var games: []                    // [{ title, art }], your last 10
    property int game: 0

    readonly property var trio: customAccent(hex)   // [main, mid, dark] (theme.qml)
    readonly property bool hasAvatar: cheevosData.avatarUrl !== ""
    // Dark text on a light pick (on the Apply button and the preview).
    readonly property bool lightPick: {
        var x = normalizeHex(trio[0]);
        if (x === "") return false;
        return (0.299 * parseInt(x.substr(1, 2), 16) + 0.587 * parseInt(x.substr(3, 2), 16) + 0.114 * parseInt(x.substr(5, 2), 16)) / 255 > 0.62;
    }

    function rowVisible(r) { return r !== 6 || chips.length > 0; }

    // ── Color maths ──────────────────────────────────────────────────────
    function toHex(r, g, b) {
        function h2(v) { var n = Math.max(0, Math.min(255, Math.round(v * 255))); return (n < 16 ? "0" : "") + n.toString(16); }
        return ("#" + h2(r) + h2(g) + h2(b)).toUpperCase();
    }
    function hslToHex(h, s, l) {
        var c = (1 - Math.abs(2 * l - 1)) * s, x = c * (1 - Math.abs((h / 60) % 2 - 1)), m = l - c / 2;
        var rgb = h < 60 ? [c, x, 0] : h < 120 ? [x, c, 0] : h < 180 ? [0, c, x]
                : h < 240 ? [0, x, c] : h < 300 ? [x, 0, c] : [c, 0, x];
        return toHex(rgb[0] + m, rgb[1] + m, rgb[2] + m);
    }
    function rgbToHsl(r, g, b) {
        var mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2, h = 0, s = 0, d = mx - mn;
        if (d > 0) {
            s = d / (1 - Math.abs(2 * l - 1));
            h = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
            h = (h * 60 + 360) % 360;
        }
        return [h, s, l];
    }
    function hexToHsl(t) {
        var x = normalizeHex(t);
        if (x === "") return [120, 0.77, 0.27];
        return rgbToHsl(parseInt(x.substr(1, 2), 16) / 255, parseInt(x.substr(3, 2), 16) / 255, parseInt(x.substr(5, 2), 16) / 255);
    }
    function nearest(list, v) {
        var best = 0;
        for (var i = 1; i < list.length; i++) if (Math.abs(list[i] - v) < Math.abs(list[best] - v)) best = i;
        return best;
    }
    // The sliders show where an exact color (a match, a typed code) sits,
    // without changing it until you move one.
    function placeSliders(t) {
        var h = hexToHsl(t);
        hueStep = Math.round(h[0] / 10) % 36;
        shadeStep = nearest(shadeL, h[2]);
        richStep = nearest(richS, h[1]);
    }
    function fromSliders() { hex = hslToHex(hueStep * 10, richS[richStep], shadeL[shadeStep]); }
    function swatch(h, si, li) { return hslToHex(h, richS[si], shadeL[li]); }
    function hueName(h) {
        var n = [[15, "Red"], [40, "Orange"], [62, "Gold"], [80, "Yellow-green"], [150, "Green"], [175, "Teal"],
                 [200, "Cyan"], [225, "Blue"], [255, "Indigo"], [285, "Purple"], [320, "Magenta"], [345, "Pink"], [361, "Red"]];
        for (var i = 0; i < n.length; i++) if (h < n[i][0]) return n[i][1];
        return "Red";
    }

    // ── Open / close ─────────────────────────────────────────────────────
    function open(current) {
        hex = normalizeHex(current) !== "" ? normalizeHex(current) : theme.accent.toString().toUpperCase();
        placeSliders(hex);
        chips = []; chipsFrom = ""; matchNote = "";
        loadGames();
        row = 0; btn = 0;
        visible = true;
        forceActiveFocus();
    }
    function close() { visible = false; reader.active = false; closed(); }
    function setHex(t) {
        var x = normalizeHex(t);
        if (x === "") return false;
        hex = x; placeSliders(x);
        return true;
    }
    function apply() { var h = hex; visible = false; reader.active = false; applied(h); }

    // Your last 10 games with art, newest first (one pass over the library).
    function loadGames() {
        var best = [];
        for (var i = 0; i < api.allGames.count; i++) {
            var g = api.allGames.get(i);
            if (!g || !g.lastPlayed) continue;
            var t = g.lastPlayed.getTime();
            if (isNaN(t) || t <= 0) continue;
            var art = g.assets.boxFront || g.assets.poster || g.assets.screenshot || g.assets.background || "";
            if (art === "") continue;
            best.push({ t: t, title: g.title, art: art });
            if (best.length > 30) { best.sort(function(a, b) { return b.t - a.t; }); best.length = 10; }
        }
        best.sort(function(a, b) { return b.t - a.t; });
        games = best.slice(0, 10);
        game = 0;
    }

    // ── Matching: the picture's strongest colors ─────────────────────────
    function matchFrom(url, label) {
        if (url === "") return;
        chips = []; chipsFrom = label; matchNote = "Reading…";
        reader.url = url;
        reader.active = false;
        reader.active = true;
    }
    // 24 hue bins; each pixel counts by how colorful it is, so a big grey
    // sky loses to a small bright logo. Too dark or too light pixels are
    // skipped, and each chip is lifted into a range that works as an accent.
    function strongest(data) {
        var bins = [], i;
        for (i = 0; i < 24; i++) bins.push({ w: 0, r: 0, g: 0, b: 0 });
        var grey = { w: 0, r: 0, g: 0, b: 0 };
        for (i = 0; i + 3 < data.length; i += 4) {
            if (data[i + 3] < 128) continue;
            var r = data[i] / 255, g = data[i + 1] / 255, b = data[i + 2] / 255;
            var hsl = rgbToHsl(r, g, b);
            if (hsl[2] < 0.1 || hsl[2] > 0.94) continue;
            var target = hsl[1] < 0.18 ? grey : bins[Math.floor(hsl[0] / 15) % 24];
            var w = hsl[1] < 0.18 ? 0.15 : hsl[1] * (1 - Math.abs(hsl[2] - 0.5));
            target.w += w; target.r += r * w; target.g += g * w; target.b += b * w;
        }
        var order = [];
        for (i = 0; i < 24; i++) if (bins[i].w > 0) order.push(i);
        order.sort(function(a, b) { return bins[b].w - bins[a].w; });
        var out = [], used = [];
        for (i = 0; i < order.length && out.length < 5; i++) {
            var k = order[i], near = false;
            for (var j = 0; j < used.length; j++) {
                var dd = Math.abs(used[j] - k); if (Math.min(dd, 24 - dd) < 2) near = true;
            }
            if (near) continue;
            used.push(k);
            out.push(usable(bins[k]));
        }
        if (out.length < 5 && grey.w > 0) out.push(usable(grey));
        return out;
    }
    function usable(bin) {
        var hsl = rgbToHsl(bin.r / bin.w, bin.g / bin.w, bin.b / bin.w);
        return hslToHex(hsl[0], Math.min(hsl[1], 0.9), Math.max(0.3, Math.min(0.62, hsl[2])));
    }
    Loader {
    id: reader
        property string url: ""
        active: false
        // Under the panel (declared before it): a Canvas only paints while
        // it's visible, so it can't simply be hidden.
        x: (picker.width - 32) / 2; y: (picker.height - 32) / 2
        sourceComponent: Canvas {
            width: 32; height: 32
            renderTarget: Canvas.Image
            Component.onCompleted: loadImage(reader.url)
            onImageLoaded: requestPaint()
            onPaint: {
                if (!isImageLoaded(reader.url)) {
                    if (isImageError(reader.url)) { picker.matchNote = "Couldn't read that picture"; reader.active = false; }
                    return;
                }
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, 32, 32);
                ctx.drawImage(reader.url, 0, 0, 32, 32);
                var found = picker.strongest(ctx.getImageData(0, 0, 32, 32).data);
                picker.chips = found;
                picker.chip = 0;
                picker.matchNote = found.length > 0 ? "" : "No colors found in that picture";
                if (found.length > 0) { picker.hex = found[0]; picker.placeSliders(found[0]); picker.row = 6; }
                reader.active = false;
            }
        }
    }

    // ── Look ─────────────────────────────────────────────────────────────
    // Light on the Light background, like every menu (theme menuPal).
    readonly property color ink: menuPal.ink
    readonly property color dim: menuPal.dim
    readonly property color cardC: menuPal.card
    readonly property color rowC: menuPal.light ? "#EBEBEB" : "#363636"
    function hot(r) { return picker.activeFocus && row === r; }

    Rectangle {
        anchors.fill: parent
        color: "#000000"; opacity: 0.7
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: picker.close() }
    }

    // A white ring with a soft halo: the picker's focus.
    component Ring: Item {
        property bool on: false
        property real r: vpx(6)
        anchors.fill: parent
        anchors.margins: -vpx(4)
        visible: on
        Rectangle { anchors.fill: parent; anchors.margins: -vpx(3); radius: parent.r + vpx(3); color: "transparent"; border.width: vpx(3); border.color: menuPal.light ? Qt.rgba(0, 0, 0, 0.2) : Qt.rgba(1, 1, 1, 0.25) }
        Rectangle { anchors.fill: parent; radius: parent.r; color: "transparent"; border.width: vpx(3); border.color: picker.ink }
    }

    Rectangle {
    id: panel
        anchors.centerIn: parent
        width: Math.min(parent.width - vpx(80), vpx(1080))
        height: Math.min(parent.height - vpx(60), body.height + vpx(110))
        radius: vpx(10)
        color: menuPal.surface
        border.width: vpx(1); border.color: menuPal.edge
        MouseArea { anchors.fill: parent }

        Text {
        id: heading
            x: vpx(28); y: vpx(20)
            text: "Custom color"
            color: picker.ink; font.family: titleFont.name; font.pixelSize: spx(24); font.bold: true
        }

        Item {
        id: body
            anchors { left: parent.left; leftMargin: vpx(28); right: parent.right; rightMargin: vpx(28); top: heading.bottom; topMargin: vpx(16) }
            height: Math.max(controls.height, preview.height)

            // ── Controls ─────────────────────────────────────────────────
            Column {
            id: controls
                width: parent.width - preview.width - vpx(28)
                spacing: vpx(6)

                // Color: the hue bar.
                Item {
                    width: parent.width; height: vpx(66)
                    Text { y: 0; text: "Color"; color: picker.dim; font.family: subtitleFont.name; font.pixelSize: spx(14) }
                    Text { anchors.right: parent.right; y: 0; text: picker.hueName(picker.hueStep * 10); color: picker.dim; font.family: subtitleFont.name; font.pixelSize: spx(14) }
                    Rectangle {
                    id: hueBar
                        y: vpx(30); width: parent.width; height: vpx(22); radius: height / 2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.000; color: "#ff3333" }
                            GradientStop { position: 0.167; color: "#ffff33" }
                            GradientStop { position: 0.333; color: "#33ff33" }
                            GradientStop { position: 0.500; color: "#33ffff" }
                            GradientStop { position: 0.667; color: "#3333ff" }
                            GradientStop { position: 0.833; color: "#ff33ff" }
                            GradientStop { position: 1.000; color: "#ff3333" }
                        }
                        Rectangle {
                            x: Math.round((parent.width - width) * picker.hueStep / 35)
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(24); height: vpx(32); radius: vpx(7)
                            color: picker.swatch(picker.hueStep * 10, 0, 3)
                            border.width: vpx(3); border.color: "white"
                            Ring { on: picker.hot(0); r: vpx(9) }
                        }
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -vpx(8)
                            function pick(mx) { picker.row = 0; picker.hueStep = Math.max(0, Math.min(35, Math.round(mx / width * 35))); picker.fromSliders(); }
                            onPressed: pick(mouse.x); onPositionChanged: if (pressed) pick(mouse.x)
                        }
                    }
                }

                // Shade and Richness: rows of swatches.
                Repeater {
                    model: [{ label: "Shade", n: 7 }, { label: "Richness", n: 5 }]
                    delegate: Item {
                    id: swRow
                        readonly property int r: index + 1
                        // The inner Repeater's own modelData hides this one.
                        readonly property int n: modelData.n
                        width: controls.width; height: vpx(78)
                        Text { text: modelData.label; color: picker.dim; font.family: subtitleFont.name; font.pixelSize: spx(14) }
                        Text {
                            anchors.right: parent.right
                            text: r === 1 ? (picker.shadeStep + 1) + " of 7" : picker.richNames[picker.richStep]
                            color: picker.dim; font.family: subtitleFont.name; font.pixelSize: spx(14)
                        }
                        Row {
                            y: vpx(28); spacing: vpx(8)
                            Repeater {
                                model: swRow.n
                                delegate: Rectangle {
                                    readonly property bool sel: (swRow.r === 1 ? picker.shadeStep : picker.richStep) === index
                                    width: (controls.width - vpx(8) * (swRow.n - 1)) / swRow.n; height: vpx(40)
                                    radius: vpx(5)
                                    color: swRow.r === 1 ? picker.swatch(picker.hueStep * 10, picker.richStep, index)
                                                   : picker.swatch(picker.hueStep * 10, index, picker.shadeStep)
                                    Rectangle { visible: parent.sel; anchors.fill: parent; anchors.margins: -vpx(3); radius: vpx(7); color: "transparent"; border.width: vpx(2); border.color: Qt.rgba(picker.ink.r, picker.ink.g, picker.ink.b, 0.7) }
                                    Ring { on: parent.sel && picker.hot(swRow.r) }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: { picker.row = swRow.r; if (swRow.r === 1) picker.shadeStep = index; else picker.richStep = index; picker.fromSliders(); playNav(); }
                                    }
                                }
                            }
                        }
                    }
                }

                Item { width: 1; height: vpx(6) }

                // The buttons: avatar, game art, hex code.
                Repeater {
                    model: 3
                    delegate: Rectangle {
                        readonly property int r: 3 + index
                        readonly property bool off: index === 0 && !picker.hasAvatar || index === 1 && picker.games.length === 0
                        width: controls.width; height: vpx(46); radius: vpx(4)
                        color: picker.rowC
                        opacity: off ? 0.45 : 1
                        Ring { on: picker.hot(parent.r); r: vpx(6) }
                        Rectangle {
                        id: ic
                            x: vpx(12); anchors.verticalCenter: parent.verticalCenter
                            width: vpx(26); height: width; radius: width / 2
                            color: menuPal.plate; clip: true
                            border.width: index === 2 ? vpx(1) : 0; border.color: "#888888"
                            Image {
                                visible: index < 2; anchors.fill: parent
                                source: index === 0 ? cheevosData.avatarUrl : (picker.games.length > 0 ? picker.games[picker.game].art : "")
                                sourceSize: Qt.size(hrpx(52), hrpx(52))
                                fillMode: Image.PreserveAspectCrop; asynchronous: true
                            }
                            Text { visible: index === 2; anchors.centerIn: parent; text: "#"; color: picker.ink; font.family: titleFont.name; font.pixelSize: spx(15) }
                        }
                        Text {
                            anchors { left: ic.right; leftMargin: vpx(12); verticalCenter: parent.verticalCenter }
                            text: index === 0 ? "Match my RA avatar" : index === 1 ? "Match a game's art" : "Enter a hex code"
                            color: picker.ink; font.family: subtitleFont.name; font.pixelSize: spx(16)
                        }
                        Text {
                            anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                            width: parent.width * 0.48; horizontalAlignment: Text.AlignRight; elide: Text.ElideMiddle
                            text: index === 0 ? (picker.hasAvatar ? "" : "Sign in to RA first")
                                  : index === 1 ? (picker.games.length === 0 ? "Play a game first"
                                                   : "‹  " + picker.games[picker.game].title + "  ›")
                                  : picker.hex
                            color: picker.dim; font.family: subtitleFont.name; font.pixelSize: spx(14)
                        }
                        MouseArea { anchors.fill: parent; onClicked: { picker.row = parent.r; picker.press(); } }
                    }
                }

                // Chips from a match. The space is always kept, so the
                // panel doesn't change size when they appear.
                Item {
                    opacity: picker.chips.length > 0 || picker.matchNote !== "" ? 1 : 0
                    width: controls.width; height: vpx(62)
                    Text {
                        y: vpx(4)
                        text: picker.matchNote !== "" ? picker.matchNote : "From " + picker.chipsFrom
                        color: picker.dim; font.family: subtitleFont.name; font.pixelSize: spx(14)
                    }
                    Row {
                        anchors.right: parent.right; y: vpx(8); spacing: vpx(10)
                        Repeater {
                            model: picker.chips
                            delegate: Rectangle {
                                width: vpx(44); height: vpx(44); radius: vpx(5); color: modelData
                                Rectangle { visible: picker.hex === modelData; anchors.fill: parent; anchors.margins: -vpx(3); radius: vpx(7); color: "transparent"; border.width: vpx(2); border.color: Qt.rgba(picker.ink.r, picker.ink.g, picker.ink.b, 0.7) }
                                Ring { on: picker.hot(6) && picker.chip === index }
                                MouseArea { anchors.fill: parent; onClicked: { picker.row = 6; picker.chip = index; picker.press(); } }
                            }
                        }
                    }
                }
            }

            // ── Preview ──────────────────────────────────────────────────
            Rectangle {
            id: preview
                anchors.right: parent.right
                width: vpx(330); height: pvCol.height
                radius: vpx(8); color: menuPal.panel; clip: true
                Column {
                id: pvCol
                    width: parent.width
                    Rectangle {
                        width: parent.width; height: vpx(100)
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: picker.trio[1] }
                            GradientStop { position: 1.0; color: picker.trio[2] }
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter; y: vpx(12); spacing: vpx(16)
                            Repeater {
                                model: ["Welcome", "Social", "Gaming"]
                                delegate: Column {
                                    spacing: vpx(3)
                                    Text { text: modelData; color: "white"; opacity: index === 0 ? 1 : 0.8; font.family: subtitleFont.name; font.pixelSize: spx(13) }
                                    Rectangle { visible: index === 0; width: parent.width; height: vpx(2); color: "white" }
                                }
                            }
                        }
                        Text { x: vpx(16); y: vpx(52); text: "Live preview"; color: "white"; font.family: titleFont.name; font.pixelSize: spx(22); font.bold: true }
                    }
                    Item { width: 1; height: vpx(16) }
                    Row {
                        x: vpx(16); spacing: vpx(10)
                        Repeater {
                            model: 4
                            delegate: Rectangle {
                                width: vpx(60); height: vpx(78); radius: vpx(4); color: menuPal.light ? "#D8D8D8" : "#333333"
                                Rectangle {
                                    visible: index === 1
                                    anchors.fill: parent; anchors.margins: -vpx(5); radius: vpx(7)
                                    color: "transparent"; border.width: vpx(3); border.color: picker.trio[0]
                                }
                            }
                        }
                    }
                    Item { width: 1; height: vpx(16) }
                    Rectangle {
                        x: vpx(16); width: pvBtn.implicitWidth + vpx(28); height: vpx(34); radius: vpx(4)
                        color: picker.trio[0]
                        Text {
                        id: pvBtn
                            anchors.centerIn: parent; text: "Accent button"
                            color: picker.lightPick ? "#111111" : "white"
                            font.family: subtitleFont.name; font.pixelSize: spx(14)
                        }
                    }
                    Item { width: 1; height: vpx(14) }
                    Row {
                        x: vpx(16); spacing: vpx(6)
                        Repeater {
                            model: ["main", "mid", "dark"]
                            delegate: Rectangle {
                                width: (preview.width - vpx(32) - vpx(12)) / 3; height: vpx(34); radius: vpx(4)
                                color: picker.trio[index]
                                Text { anchors { left: parent.left; leftMargin: vpx(6); bottom: parent.bottom; bottomMargin: vpx(3) } text: modelData; color: Qt.rgba(1, 1, 1, 0.85); font.family: subtitleFont.name; font.pixelSize: spx(11) }
                            }
                        }
                    }
                    Item { width: 1; height: vpx(16) }
                }
            }
        }

        // Apply / Cancel.
        Row {
            anchors { right: parent.right; rightMargin: vpx(28); bottom: parent.bottom; bottomMargin: vpx(20) }
            spacing: vpx(12)
            Repeater {
                model: ["Apply", "Cancel"]
                delegate: Rectangle {
                    width: vpx(150); height: vpx(40); radius: vpx(4)
                    color: index === 0 ? picker.trio[0] : picker.rowC
                    Ring { on: picker.hot(7) && picker.btn === index }
                    Text {
                        anchors.centerIn: parent; text: modelData
                        color: index === 0 ? (picker.lightPick ? "#111111" : "white") : picker.ink
                        font.family: subtitleFont.name; font.pixelSize: spx(16)
                    }
                    MouseArea { anchors.fill: parent; onClicked: { picker.row = 7; picker.btn = index; picker.press(); } }
                }
            }
        }
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    function step(d) {
        var r = row;
        do { r += d; } while (r >= 0 && r < rowNames.length && !rowVisible(r));
        if (r < 0 || r >= rowNames.length) return;
        row = r; playNav();
    }
    function side(d) {
        if (row === 0) { hueStep = (hueStep + d + 36) % 36; fromSliders(); }
        else if (row === 1) { var s = Math.max(0, Math.min(6, shadeStep + d)); if (s === shadeStep) return; shadeStep = s; fromSliders(); }
        else if (row === 2) { var c = Math.max(0, Math.min(4, richStep + d)); if (c === richStep) return; richStep = c; fromSliders(); }
        else if (row === 4) { if (games.length < 2) return; game = (game + d + games.length) % games.length; }
        else if (row === 6) { var k = Math.max(0, Math.min(chips.length - 1, chip + d)); if (k === chip) return; chip = k; hex = chips[k]; placeSliders(hex); }
        else if (row === 7) { var b = Math.max(0, Math.min(1, btn + d)); if (b === btn) return; btn = b; }
        else return;
        playNav();
    }
    // A: the buttons do their thing; anywhere else it applies.
    function press() {
        if (row === 3) { if (hasAvatar) { playAccept(); matchFrom(cheevosData.avatarUrl, "your RA avatar"); } return; }
        if (row === 4) { if (games.length > 0) { playAccept(); matchFrom(games[game].art, games[game].title); } return; }
        if (row === 5) { playAccept(); hexRequested(hex); return; }
        if (row === 6) { if (chips.length > 0) { hex = chips[chip]; placeSliders(hex); } }
        if (row === 7 && btn === 1) { playBack(); close(); return; }
        playAccept();
        apply();
    }
    readonly property string acceptLabel: row >= 3 && row <= 5 ? "Select" : (row === 7 && btn === 1 ? "Cancel" : "Apply")

    Keys.onUpPressed:    { event.accepted = true; step(-1); }
    Keys.onDownPressed:  { event.accepted = true; step(1); }
    Keys.onLeftPressed:  { event.accepted = true; side(-1); }
    Keys.onRightPressed: { event.accepted = true; side(1); }
    Keys.onPressed: {
        if (appDrawerKeys.indexOf(event.key) !== -1) return;   // Select still opens the App Drawer
        if (api.keys.isAccept(event)) { event.accepted = true; if (!event.isAutoRepeat) press(); return; }
        if (api.keys.isCancel(event)) { event.accepted = true; if (!event.isAutoRepeat) { playBack(); close(); } return; }
        event.accepted = true;
    }
}
