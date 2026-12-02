// XBSX-Experience – GuideTrackerDialog.qml (build 350)
// The achievement tracker's settings (the gear on the Achievements pop-out,
// R06): a preview on the left (the game's screenshot with a mock tracker
// where it would sit), and on the right Location (3 x 3, the centre can't
// be chosen), Number of achievements (1-5), Transparency (0-90 %, 10 % a
// step) and Done. Done saves (api.memory achTrackerLocation /
// achTrackerCount / achTrackerTransparency); B leaves without saving.
// The theme can't draw over a running emulator: for now these are only
// the saved settings. Keys come from Global/AppDrawer.qml.
// Sizes: E's console footage at 1080p, in the theme's 720p vpx.

import QtQuick 2.15
import QtGraphicalEffects 1.15

Item {
id: dlg
    anchors.fill: parent
    visible: false

    property var ad: null                 // GuideActivityData
    property color ink: menuPal.ink
    property color dim: menuPal.dim

    // The settings being edited.
    property int location: 3              // 0…8 row by row; 3 = middle left
    property int count: 5
    property int transparency: 0          // %
    // Focus: "grid" (cell), "count", "slider", "done"; the count's list.
    property string zone: "grid"
    property int cell: 3
    property bool listOpen: false
    property int listPick: 4

    function mem(k, d) { return api.memory.has(k) ? api.memory.get(k) : d; }
    function open() {
        location = Math.max(0, Math.min(8, parseInt(mem("achTrackerLocation", 3)) || 0));
        if (location === 4) location = 3;
        count = Math.max(1, Math.min(5, parseInt(mem("achTrackerCount", 5)) || 5));
        transparency = Math.max(0, Math.min(90, parseInt(mem("achTrackerTransparency", 0)) || 0));
        zone = "grid"; cell = location; listOpen = false;
        visible = true;
    }
    function close() { visible = false; listOpen = false; }
    function save() {
        api.memory.set("achTrackerLocation", location);
        api.memory.set("achTrackerCount", count);
        api.memory.set("achTrackerTransparency", transparency);
    }

    // Keys: true when something moved / changed (the caller plays the sound).
    function up() {
        if (listOpen) { if (listPick > 0) { listPick--; return true; } return false; }
        if (zone === "grid") {
            var r = Math.floor(cell / 3), c = cell % 3;
            if (r === 0) return false;
            var n = (r - 1) * 3 + c;
            if (n === 4) n = r - 2 >= 0 ? (r - 2) * 3 + c : -1;
            if (n < 0) return false;
            cell = n; return true;
        }
        if (zone === "count")  { zone = "grid"; cell = 6 + (cell % 3); return true; }
        if (zone === "slider") { zone = "count"; return true; }
        if (zone === "done")   { zone = "slider"; return true; }
        return false;
    }
    function down() {
        if (listOpen) { if (listPick < 4) { listPick++; return true; } return false; }
        if (zone === "grid") {
            var r = Math.floor(cell / 3), c = cell % 3;
            if (r === 2) { zone = "count"; return true; }
            var n = (r + 1) * 3 + c;
            if (n === 4) n = 7;
            cell = n; return true;
        }
        if (zone === "count")  { zone = "slider"; return true; }
        if (zone === "slider") { zone = "done"; return true; }
        return false;
    }
    function side(step) {
        if (listOpen) return false;
        if (zone === "grid") {
            var c = cell % 3 + step;
            if (c < 0 || c > 2) return false;
            var n = Math.floor(cell / 3) * 3 + c;
            if (n === 4) { n += step; if (n % 3 === (step > 0 ? 0 : 2)) return false; }
            cell = n; return true;
        }
        if (zone === "slider") {
            var t = transparency + step * 10;
            if (t < 0 || t > 90) return false;
            transparency = t; return true;
        }
        return false;
    }
    // A: "chose" (a cell / a number), "list" (opened), "done" (saved, closed), "".
    function accept() {
        if (listOpen) { count = listPick + 1; listOpen = false; return "chose"; }
        if (zone === "grid")  { location = cell; return "chose"; }
        if (zone === "count") { listPick = count - 1; listOpen = true; return "list"; }
        if (zone === "done")  { save(); close(); return "done"; }
        return "";
    }
    // B: "list" (the count's list closed) or "close" (left without saving).
    function back() {
        if (listOpen) { listOpen = false; return "list"; }
        close(); return "close";
    }

    readonly property var g: ad ? ad.game : null
    readonly property var lines: {
        var out = [], l = ad ? ad.locked : [];
        for (var i = 0; i < count; i++) out.push(i < l.length ? l[i] : null);
        return out;
    }

    // Behind it: the Guide and its pop-out stay dimmed.
    Rectangle {
        anchors.fill: parent
        color: "#000000"; opacity: 0.5
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true }
    }

    Rectangle {
    id: box
        x: Math.round((parent.width - width) / 2)
        y: vpx(110)
        width: parent.width * 0.896
        height: vpx(500)
        radius: vpx(8)
        color: menuPal.panel
        clip: true
        MouseArea { anchors.fill: parent }

        // ── The preview ──────────────────────────────────────────────────
        Item {
        id: preview
            x: 0; y: 0; height: parent.height
            width: parent.width * 1220 / 1720
            clip: true
            Rectangle { anchors.fill: parent; color: "#2a2a2a" }
            Image {
                anchors.fill: parent
                source: dlg.g ? (dlg.g.assets.screenshot || dlg.g.assets.background || "") : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: Math.round(width)
            }
            // The mock tracker, where Location puts it.
            Rectangle {
            id: mock
                readonly property real m: vpx(45)
                readonly property int r: Math.floor(dlg.location / 3)
                readonly property int c: dlg.location % 3
                width: vpx(167)
                height: mockCol.height + vpx(14)
                x: c === 0 ? m : c === 1 ? (preview.width - width) / 2 : preview.width - width - m
                y: r === 0 ? m : r === 1 ? (preview.height - height) / 2 : preview.height - height - m
                color: "#1A1A1A"
                opacity: 1 - dlg.transparency / 100
                Column {
                id: mockCol
                    x: vpx(9); y: vpx(7); width: parent.width - vpx(18)
                    spacing: vpx(5)
                    // The game: its icon, name, trophy count.
                    Row {
                        spacing: vpx(5)
                        Image {
                            width: vpx(14); height: width
                            source: dlg.g ? (dlg.g.assets.boxFront || dlg.g.assets.logo || "") : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(Math.round(vpx(28)), Math.round(vpx(28)))
                            asynchronous: true
                        }
                        Text {
                            width: mockCol.width - vpx(60)
                            anchors.verticalCenter: parent.verticalCenter
                            text: dlg.g ? dlg.g.title : ""
                            color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: fpx(9); elide: Text.ElideRight
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: dlg.ad && dlg.ad.info ? dlg.ad.info.earned + "/" + dlg.ad.info.total : ""
                            color: "#CCCCCC"; font.family: subtitleFont.name; font.pixelSize: fpx(9)
                        }
                    }
                    Repeater {
                        model: dlg.lines
                        delegate: Item {
                            width: mockCol.width; height: vpx(24)
                            readonly property var a: modelData
                            Image {
                            id: mIcon
                                visible: !!parent.a
                                width: vpx(16); height: width
                                source: !parent.a ? "" : parent.a.BadgeName ? "https://media.retroachievements.org/Badge/" + parent.a.BadgeName + "_lock.png"
                                      : (parent.a.IconLocked || parent.a.Icon || "")
                                sourceSize: Qt.size(Math.round(vpx(32)), Math.round(vpx(32)))
                                asynchronous: true
                            }
                            Column {
                                anchors { left: parent.left; leftMargin: parent.a ? vpx(21) : 0; right: parent.right }
                                spacing: vpx(2)
                                Text { visible: !!parent.parent.a; width: parent.width; text: parent.parent.a ? parent.parent.a.Title : ""; color: "#FFFFFF"; font.family: subtitleFont.name; font.pixelSize: fpx(8.5); elide: Text.ElideRight }
                                Text { visible: !!parent.parent.a; width: parent.width; text: parent.parent.a ? parent.parent.a.Description : ""; color: "#BBBBBB"; font.family: subtitleFont.name; font.pixelSize: fpx(7.5); elide: Text.ElideRight }
                                // No data: grey filler bars, as the console's mock.
                                Rectangle { visible: !parent.parent.a; width: parent.width * 0.4; height: vpx(4); color: "#DDDDDD" }
                                Rectangle { width: parent.width; height: vpx(1.5); color: "#555555"
                                            Rectangle { width: parent.width * 0.15; height: parent.height; color: "#DDDDDD" } }
                            }
                        }
                    }
                }
            }
        }

        // ── The settings ─────────────────────────────────────────────────
        Item {
        id: side
            anchors { left: preview.right; right: parent.right; top: parent.top; bottom: parent.bottom }
            readonly property real px: vpx(24)
            readonly property real cellW: (width - px * 2 - vpx(14)) / 3

            Text { x: side.px; y: vpx(24); text: "Location"; color: dlg.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
            Grid {
                x: side.px - vpx(4); y: vpx(52)
                columns: 3; spacing: vpx(7)
                Repeater {
                    model: 9
                    delegate: Rectangle {
                        readonly property bool cur: dlg.zone === "grid" && !dlg.listOpen && dlg.cell === index
                        width: side.cellW; height: vpx(50)
                        radius: vpx(3)
                        color: index === 4 ? (menuPal.light ? "#cfcfcf" : "#242424") : (cur ? menuPal.cardSel : menuPal.surfaceSel)
                        border.width: cur ? vpx(2) : 0
                        border.color: theme.accent
                        AccentHalo { active: parent.cur; targetRadius: parent.radius }
                        Image {
                            visible: dlg.location === index
                            anchors.centerIn: parent
                            width: Math.round(vpx(14)); height: width
                            source: "../assets/images/fluent/checkmark.svg"
                            sourceSize: Qt.size(Math.round(vpx(28)), Math.round(vpx(28)))
                            layer.enabled: menuPal.light
                            layer.effect: ColorOverlay { color: dlg.ink }
                        }
                        MouseArea { anchors.fill: parent; enabled: index !== 4; onClicked: { dlg.zone = "grid"; dlg.cell = index; dlg.location = index; playToggle(); } }
                    }
                }
            }
            Text { x: side.px; y: vpx(250); text: "Number of achievements"; color: dlg.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
            Rectangle {
            id: countBox
                readonly property bool cur: dlg.zone === "count" && !dlg.listOpen
                x: side.px - vpx(6); y: vpx(275); width: side.width - side.px * 2 + vpx(12); height: vpx(32)
                radius: vpx(3)
                color: cur ? menuPal.cardSel : "transparent"
                border.width: cur ? vpx(2) : 0; border.color: theme.accent
                AccentHalo { active: parent.cur; targetRadius: parent.radius }
                Text { x: vpx(6); anchors.verticalCenter: parent.verticalCenter; text: dlg.count; color: dlg.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                Image {
                    anchors { right: parent.right; rightMargin: vpx(6); verticalCenter: parent.verticalCenter }
                    width: Math.round(vpx(12)); height: width
                    source: "../assets/images/fluent/chevron_down.svg"
                    sourceSize: Qt.size(Math.round(vpx(24)), Math.round(vpx(24)))
                    layer.enabled: menuPal.light
                    layer.effect: ColorOverlay { color: dlg.ink }
                }
                MouseArea { anchors.fill: parent; onClicked: { dlg.zone = "count"; dlg.accept(); playAccept(); } }
            }
            Text { x: side.px; y: vpx(327); text: "Transparency"; color: dlg.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
            Item {
            id: slider
                readonly property bool cur: dlg.zone === "slider" && !dlg.listOpen
                x: side.px; y: vpx(355); width: side.width - side.px * 2; height: vpx(22)
                Rectangle {
                    anchors.fill: parent; anchors.margins: -vpx(6)
                    visible: slider.cur; radius: vpx(3); color: "transparent"
                    border.width: vpx(2); border.color: theme.accent
                    AccentHalo { active: slider.cur; targetRadius: parent.radius }
                }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: vpx(2.7); color: menuPal.light ? "#bdbdbd" : "#6a6a6a" }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * dlg.transparency / 90; height: vpx(2.7); color: theme.accent }
                Rectangle {
                    x: parent.width * dlg.transparency / 90 - width / 2; anchors.verticalCenter: parent.verticalCenter
                    width: vpx(5); height: vpx(15); radius: vpx(2); color: dlg.ink
                }
            }
            Text { x: side.px; y: vpx(382); text: "–"; color: dlg.ink; font.family: subtitleFont.name; font.pixelSize: fpx(20) }
            Text { anchors.right: parent.right; anchors.rightMargin: side.px; y: vpx(380); text: "+"; color: dlg.ink; font.family: subtitleFont.name; font.pixelSize: fpx(22) }
            Rectangle {
            id: doneBtn
                readonly property bool cur: dlg.zone === "done" && !dlg.listOpen
                x: side.px - vpx(6); y: vpx(452); width: side.width - side.px * 2 + vpx(12); height: vpx(34)
                radius: vpx(3)
                color: cur ? menuPal.cardSel : "transparent"
                border.width: cur ? vpx(2) : 0; border.color: theme.accent
                AccentHalo { active: parent.cur; targetRadius: parent.radius }
                Text { x: vpx(6); anchors.verticalCenter: parent.verticalCenter; text: "Done"; color: dlg.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                MouseArea { anchors.fill: parent; onClicked: { dlg.zone = "done"; dlg.accept(); playAccept(); } }
            }
            // Number of achievements: its list, under the box.
            Rectangle {
                visible: dlg.listOpen
                x: countBox.x; y: countBox.y + countBox.height + vpx(2)
                width: countBox.width; height: listCol.height + vpx(8)
                color: menuPal.surface
                border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
                z: 5
                Column {
                id: listCol
                    y: vpx(4); width: parent.width
                    Repeater {
                        model: 5
                        delegate: Rectangle {
                            readonly property bool cur: dlg.listPick === index
                            width: listCol.width; height: vpx(30)
                            color: cur ? menuPal.cardSel : "transparent"
                            border.width: cur ? vpx(2) : 0; border.color: theme.accent
                            Text { x: vpx(10); anchors.verticalCenter: parent.verticalCenter; text: index + 1; color: dlg.ink; font.family: subtitleFont.name; font.pixelSize: fpx(16) }
                            MouseArea { anchors.fill: parent; onClicked: { dlg.listPick = index; dlg.accept(); playToggle(); } }
                        }
                    }
                }
            }
        }
    }
}
