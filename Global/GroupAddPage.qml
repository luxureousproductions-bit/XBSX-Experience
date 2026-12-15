// XBSX-Experience – GroupAddPage.qml
// "Add to <group>" (build 392, the console's: refs 12-15). A full page
// over Home or My games & apps, opened by a group's plus tile:
//   - the title and "<N> items in group", a line under them;
//   - the type dropdown: Games and apps / Games / Apps (no second one:
//     Pegasus has no installed / ready to install);
//   - every game and app not in the group yet (and not hidden from the
//     library), A-Z, two to a line: box art, title, a checkbox. A ticks or
//     unticks; ticks are kept in the order made, across the dropdown;
//   - Add (dimmed until something is ticked) and Cancel on the right, and
//     under them "<n> items selected" and "You can add <m> more", m being
//     the group's cap (40) less what's in it and what's ticked. At 0 the
//     unticked boxes are dimmed and don't tick.
// (Build 408) Also Go-to games' Add page (My games & apps: the Games
// page's "+" and More options › Add to Go-to games, that game ticked), with
// Go-to games' own cap (goToCap).
// Add puts the ticked ones in, in that order (theme.qml toggleGroupKey,
// the same save as More options › Add to a group), says how many through
// `added`, and closes; Cancel and B close with nothing changed.
// Keys: the arrows move (Left / Right between the two columns, Right from
// the second to Add / Cancel, Up from the top line to the dropdown), A
// selects, B goes back (closing the dropdown first), LB / RB 10 lines,
// LT / RT the top and the bottom. The mouse clicks everything as A and the
// wheel scrolls the list; a tap is A and a swipe scrolls it.
// The checkbox is drawn until its art comes (as the Filter panel's).
import QtQuick 2.15
import QtGraphicalEffects 1.15

FocusScope {
id: page

    property string groupKey: ""
    property string groupName: ""
    // (Build 408) Rows ticked as it opens (More options › Add to Go-to games:
    // that game), in api.allGames rows.
    property var preRows: []
    signal closed
    signal added(int n, string title)

    anchors.fill: parent
    Component.onCompleted: { build(); page.forceActiveFocus(); }

    // ── Size: the console's at 1920 x 1080, by the screen's width ─────────
    function sx(px) { return px * page.width / 1920; }
    readonly property real textMul: vpx(20) > 0 ? fpx(20) / vpx(20) : 1
    function fx(px) { return sx(px) * textMul; }
    readonly property bool light: menuPal.light
    readonly property color ink: light ? "#101010" : "#FFFFFF"
    readonly property color bg: light ? "#F2F2F2" : "#1F1F1F"
    readonly property color rowCol: light ? "#FFFFFF" : "#2B2B2B"
    readonly property color hotCol: light ? "#E2E2E2" : "#3A3A3A"
    readonly property real ringRoom: vpx(2) + vpx(3) + vpx(6) + 1         // FocusFrame's reach

    // ── What can be added ─────────────────────────────────────────────────
    readonly property int cap: groupKey === "list:goto" ? goToCap : groupItemCap   // (build 408: Go-to games' own)
    readonly property int inGroup: { var e = homeEpoch; return homeGroupIds(groupKey).length; }
    property var base: []                   // every candidate: { row, app, t }
    property var shown: []                  // the dropdown's part of it
    property var picked: []                 // api.allGames rows, in the order ticked
    property int pickEpoch: 0
    readonly property int room: Math.max(0, cap - inGroup - picked.length)
    property int typeMode: 0                // 0 Games and apps, 1 Games, 2 Apps
    readonly property var typeNames: ["Games and apps", "Games", "Apps"]
    function isApp(g) { return isAppEntry(g) && !hasTag(g, "game"); }
    // (Build 406) The library is read a few milliseconds at a time (scan,
    // below) instead of all at once as the page opens: 4,000+ games read and
    // sorted in one go held the page's first frame (most on a Snapdragon
    // 845). The page shows at once; the list fills when the read is done,
    // sorted exactly as before (A-Z on the sort title, then the dropdown).
    property bool loading: true
    property int scanAt: 0
    property var scanOut: []
    property var scanHave: ({})
    function build() {
        // (the group's ids once, not a memory read per game)
        var have = {}, ids = homeGroupIds(groupKey);
        for (var k = 0; k < ids.length; k++) have[ids[k]] = true;
        scanHave = have; scanOut = []; scanAt = 0; loading = true;
        if (preRows.length > 0) { picked = preRows.slice(); pickEpoch++; }
        scan.restart();
    }
    function scanStep() {
        var n = api.allGames.count, hide = libraryHideRows, out = scanOut, have = scanHave;
        var stopAt = Date.now() + 6, i = scanAt;            // about a third of a frame
        for (; i < n; i++) {
            if ((i & 15) === 0 && i > scanAt && Date.now() > stopAt) break;
            if (hide[i] === true) continue;
            var g = api.allGames.get(i);
            if (!g || have[shelfId(g)] === true) continue;
            out.push({ row: i, app: isApp(g), t: String(g.sortBy || g.title || "").toLowerCase() });
        }
        scanOut = out; scanAt = i;
        if (i < n) return;
        scan.stop();
        out.sort(function(a, b) { return a.t < b.t ? -1 : a.t > b.t ? 1 : 0; });
        base = out; scanOut = []; scanHave = ({});
        loading = false;
        applyType();
        // (it opens on "list", as before; moved off it while reading, it stays)
        if (zone === "list" && shown.length === 0) zone = "drop";
        console.log("[groupadd] " + groupName + ": " + out.length + " to pick from, " + inGroup + " in it");
    }
    Timer { id: scan; interval: 1; repeat: true; onTriggered: page.scanStep() }
    function applyType() {
        var out = [];
        for (var i = 0; i < base.length; i++) if (typeMode === 0 || (typeMode === 1) === !base[i].app) out.push(base[i].row);
        shown = out;
        listIdx = 0;
        list.positionViewAtBeginning();
    }
    function isPicked(row) { var e = pickEpoch; return picked.indexOf(row) >= 0; }
    function toggle(row) {
        var p = picked.slice(), i = p.indexOf(row);
        if (i >= 0) p.splice(i, 1);
        else { if (room <= 0) { playBack(); return; } p.push(row); }
        picked = p; pickEpoch++;
        playToggle();
    }
    function addNow() {
        if (picked.length === 0) return;
        var n = 0, title = "";
        for (var i = 0; i < picked.length; i++) {
            var g = api.allGames.get(picked[i]);
            if (!g || groupKeyHas(groupKey, g)) continue;
            if (toggleGroupKey(groupKey, g) === "added") { n++; if (title === "") title = g.title; }
            else break;                                    // (full)
        }
        playAccept();
        console.log("[groupadd] added " + n + " to " + groupName);
        added(n, title);
        closed();
    }
    function cancel() { playBack(); closed(); }
    function restoreFocus() { page.forceActiveFocus(); }

    // ── Where the cursor is ──────────────────────────────────────────────
    property string zone: "list"            // "drop", "list", "btn"
    property int listIdx: 0
    property int btnIdx: 0                  // 0 Add, 1 Cancel
    property bool dropOpen: false
    property int dropIdx: 0
    onShownChanged: if (shown.length === 0 && zone === "list" && !loading) zone = "drop"

    Keys.onPressed: {
        if (event.isAutoRepeat && !(event.key === Qt.Key_Up || event.key === Qt.Key_Down || event.key === Qt.Key_Left || event.key === Qt.Key_Right)) { event.accepted = true; return; }
        // The Guide's key goes on to the theme (as on every page).
        if (appDrawerKeys.indexOf(event.key) >= 0) return;
        event.accepted = true;
        if (api.keys.isCancel(event)) { if (dropOpen) { dropOpen = false; playBack(); } else cancel(); return; }
        if (dropOpen) {
            if (event.key === Qt.Key_Up && dropIdx > 0) { dropIdx--; playNav(); }
            else if (event.key === Qt.Key_Down && dropIdx < 2) { dropIdx++; playNav(); }
            else if (api.keys.isAccept(event)) { pickType(dropIdx); }
            return;
        }
        if (api.keys.isAccept(event)) { accept(); return; }
        if (zone === "list" && (api.keys.isPrevPage(event) || api.keys.isNextPage(event))) {
            var to = Math.max(0, Math.min(shown.length - 1, listIdx + (api.keys.isNextPage(event) ? 20 : -20)));
            if (to !== listIdx) { listIdx = to; playNav(); }
            return;
        }
        if (zone === "list" && (api.keys.isPageUp(event) || api.keys.isPageDown(event))) {
            var to2 = api.keys.isPageDown(event) ? shown.length - 1 : 0;
            if (to2 !== listIdx && shown.length > 0) { listIdx = to2; playNav(); }
            return;
        }
        if (event.key === Qt.Key_Up) up();
        else if (event.key === Qt.Key_Down) down();
        else if (event.key === Qt.Key_Left) leftKey();
        else if (event.key === Qt.Key_Right) rightKey();
    }
    function up() {
        if (zone === "list") { if (listIdx >= 2) { listIdx -= 2; playNav(); } else { zone = "drop"; playNav(); } }
        else if (zone === "btn") { if (btnIdx === 1) { btnIdx = 0; playNav(); } }
    }
    function down() {
        if (zone === "drop") { if (shown.length > 0) { zone = "list"; listIdx = Math.min(listIdx, shown.length - 1); playNav(); } }
        else if (zone === "list") { if (listIdx + 2 < shown.length) { listIdx += 2; playNav(); } else if (listIdx % 2 === 0 && listIdx + 1 < shown.length) { listIdx++; playNav(); } }
        else if (zone === "btn") { if (btnIdx === 0) { btnIdx = 1; playNav(); } }
    }
    function leftKey() {
        if (zone === "list") { if (listIdx % 2 === 1) { listIdx--; playNav(); } }
        else if (zone === "btn") { if (shown.length > 0) { zone = "list"; playNav(); } else { zone = "drop"; playNav(); } }
    }
    function rightKey() {
        if (zone === "list") { if (listIdx % 2 === 0 && listIdx + 1 < shown.length) { listIdx++; playNav(); } else { zone = "btn"; playNav(); } }
        else if (zone === "drop") { zone = "btn"; playNav(); }
    }
    function accept() {
        if (zone === "drop") { dropOpen = true; dropIdx = typeMode; playAccept(); return; }
        if (zone === "list") { if (listIdx >= 0 && listIdx < shown.length) toggle(shown[listIdx]); return; }
        if (btnIdx === 0) { if (picked.length > 0) addNow(); else playBack(); }
        else cancel();
    }
    function pickType(i) {
        dropOpen = false;
        if (i !== typeMode) { typeMode = i; applyType(); }
        playAccept();
    }

    // ── The page ─────────────────────────────────────────────────────────
    Rectangle { anchors.fill: parent; color: page.bg
        MouseArea { anchors.fill: parent; onWheel: wheel.accepted = true; onClicked: if (page.dropOpen) page.dropOpen = false } }

    Text {
        x: page.sx(99); y: page.sx(58)
        text: "Add to " + page.groupName
        color: page.ink; font.family: bodyFont.name; font.pixelSize: page.fx(46)
        width: page.sx(1720); elide: Text.ElideRight
    }
    Text {
        x: page.sx(99); y: page.sx(136)
        text: page.inGroup + (page.inGroup === 1 ? " item in group" : " items in group")
        color: page.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: page.fx(24)
    }
    Rectangle { x: page.sx(99); y: page.sx(200); width: page.sx(1723); height: Math.max(1, page.sx(2)); color: page.ink; opacity: 0.2 }

    // ── The list: two to a line ──────────────────────────────────────────
    // (it clips as it scrolls: ringRoom wider and taller than its rows on
    // every side, so a focus ring is never cut)
    GridView {
    id: list
        x: page.sx(99) - page.ringRoom; y: page.sx(336) - page.ringRoom
        width: page.sx(1214) + page.sx(18) + page.ringRoom * 2; height: parent.height - y
        leftMargin: page.ringRoom; rightMargin: page.ringRoom; topMargin: page.ringRoom; bottomMargin: page.ringRoom + page.sx(40)
        clip: true
        cellWidth: page.sx(616); cellHeight: page.sx(223)
        model: page.shown.length
        currentIndex: page.listIdx
        highlightRangeMode: GridView.ApplyRange
        preferredHighlightBegin: page.ringRoom; preferredHighlightEnd: height - page.ringRoom - page.sx(40)
        highlightMoveDuration: animMs(150)
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: page.sx(223) * 2
        // (Build 400) Open at the top margin: the view started flush with
        // its clip, so the first row's focus ring lost its top edge until
        // focus moved (the highlight range only applies on a move).
        function toTop() { contentY = originY - topMargin; }
        Component.onCompleted: Qt.callLater(toTop)
        onModelChanged: Qt.callLater(toTop)
        delegate: Rectangle {
        id: prow
            readonly property int row: page.shown[index]
            readonly property var g: api.allGames.get(row)
            readonly property bool on: page.isPicked(row)
            readonly property bool dim: !on && page.room <= 0
            readonly property bool hot: page.zone === "list" && page.listIdx === index && page.activeFocus && !page.dropOpen
            width: page.sx(598); height: page.sx(207)
            radius: vpx(3)
            color: hot ? page.hotCol : page.rowCol
            Image {
            id: art
                width: parent.height; height: parent.height
                source: prow.g ? (prow.g.assets.boxFront || prow.g.assets.poster || prow.g.assets.background || "") : ""
                sourceSize: Qt.size(Math.ceil(page.sx(207)), Math.ceil(page.sx(207)))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true; cache: true; smooth: true
            }
            Text {
                anchors { left: art.right; leftMargin: page.sx(25); right: box.left; rightMargin: page.sx(20); verticalCenter: parent.verticalCenter }
                text: prow.g ? prow.g.title : ""
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                color: page.ink; font.family: bodyFont.name; font.pixelSize: page.fx(26)
            }
            // The checkbox: drawn until its art comes; ticked, the theme's checkmark.
            Rectangle {
            id: box
                anchors { right: parent.right; rightMargin: page.sx(22); verticalCenter: parent.verticalCenter }
                width: page.sx(34); height: width; radius: vpx(1)
                color: "transparent"
                border.width: Math.max(1, page.sx(2)); border.color: page.ink
                opacity: prow.dim ? 0.35 : 1
                Image {
                    visible: prow.on
                    anchors { fill: parent; margins: page.sx(4) }
                    source: "../assets/images/fluent/checkmark.svg"
                    sourceSize: Qt.size(48, 48); smooth: true
                    layer.enabled: page.light; layer.effect: ColorOverlay { color: page.ink }
                }
            }
            FocusFrame { anchors.fill: parent; visible: prow.hot; artRadius: parent.radius }
            MouseArea {
                anchors.fill: parent
                onClicked: { page.forceActiveFocus(); page.dropOpen = false; page.zone = "list"; page.listIdx = index; page.toggle(prow.row); }
            }
        }
    }
    Text {
        visible: page.shown.length === 0 && !page.loading
        x: page.sx(99); y: page.sx(350)
        text: "There's nothing more to add here."
        color: page.ink; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: page.fx(24)
    }

    // ── Add, Cancel and the count ────────────────────────────────────────
    Column {
        x: page.sx(1415); y: page.sx(335)
        spacing: page.sx(16)
        Repeater {
            model: 2
            delegate: Rectangle {
            id: btn
                readonly property bool hot: page.zone === "btn" && page.btnIdx === index && page.activeFocus && !page.dropOpen
                readonly property bool off: index === 0 && page.picked.length === 0
                width: page.sx(407); height: page.sx(74); radius: vpx(3)
                color: hot ? page.hotCol : page.rowCol
                Text {
                    anchors { left: parent.left; leftMargin: page.sx(20); verticalCenter: parent.verticalCenter }
                    text: index === 0 ? "Add" : "Cancel"
                    color: page.ink; opacity: btn.off ? 0.4 : 1
                    font.family: bodyFont.name; font.pixelSize: page.fx(26)
                }
                FocusFrame { anchors.fill: parent; visible: btn.hot; artRadius: parent.radius }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { page.forceActiveFocus(); page.dropOpen = false; page.zone = "btn"; page.btnIdx = index; page.accept(); }
                }
            }
        }
        Item { width: 1; height: page.sx(40) }
        Text {
            visible: page.picked.length > 0
            text: page.picked.length + (page.picked.length === 1 ? " item selected" : " items selected")
            color: page.ink; font.family: bodyFont.name; font.pixelSize: page.fx(26)
        }
        Text {
            visible: page.picked.length > 0
            text: "You can add " + page.room + " more"
            color: page.ink; font.family: bodyFont.name; font.pixelSize: page.fx(26)
        }
    }

    // ── The dropdown (over the list when open) ───────────────────────────
    Rectangle {
    id: drop
        readonly property bool hot: page.zone === "drop" && page.activeFocus && !page.dropOpen
        x: page.sx(99); y: page.sx(235)
        width: page.sx(402); height: page.sx(63); radius: vpx(3)
        color: hot ? page.hotCol : page.rowCol
        z: 3
        Text {
            anchors { left: parent.left; leftMargin: page.sx(24); verticalCenter: parent.verticalCenter }
            text: page.typeNames[page.typeMode]
            color: page.ink; font.family: bodyFont.name; font.pixelSize: page.fx(24)
        }
        Image {
            visible: !page.dropOpen
            anchors { right: parent.right; rightMargin: page.sx(26); verticalCenter: parent.verticalCenter }
            width: page.sx(22); height: width
            source: "../assets/images/fluent/chevron_down.svg"; sourceSize: Qt.size(44, 44); smooth: true
            layer.enabled: page.light; layer.effect: ColorOverlay { color: page.ink }
        }
        FocusFrame { anchors.fill: parent; visible: drop.hot; artRadius: parent.radius }
        MouseArea {
            anchors.fill: parent
            onClicked: { page.forceActiveFocus(); page.zone = "drop"; if (page.dropOpen) { page.dropOpen = false; playBack(); } else page.accept(); }
        }
        Column {
            visible: page.dropOpen
            anchors { top: parent.bottom; left: parent.left }
            Repeater {
                model: 3
                delegate: Rectangle {
                id: opt
                    readonly property bool hot: page.dropOpen && page.dropIdx === index
                    // (Build 400) The focused option over the ones after it, so
                    // its focus ring isn't cut by the option below.
                    z: hot ? 1 : 0
                    width: drop.width; height: drop.height
                    color: hot ? page.hotCol : page.rowCol
                    Text {
                        anchors { left: parent.left; leftMargin: page.sx(24); verticalCenter: parent.verticalCenter }
                        text: page.typeNames[index]
                        color: page.ink; font.family: bodyFont.name; font.pixelSize: page.fx(24)
                    }
                    FocusFrame { anchors.fill: parent; visible: opt.hot; artRadius: vpx(3) }
                    MouseArea { anchors.fill: parent; onClicked: page.pickType(index) }
                }
            }
        }
    }
}
