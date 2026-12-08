// XBSX-Experience – HomeGroupsEdit.qml
// Edit groups on Home (build 377, the console's: H15-H19). A full-screen
// page over whichever screen opened it (a Home group row's Edit, or the
// library's "make room" dialog's MANAGE GROUPS), loaded by theme.qml only
// while open.
// Left: the title, what the page does and the count (N/10). Right: Home's
// groups (theme.qml homeGroups) in Home's order, a wide row each: a blue
// square with a pin, then the name. The text shows first; the list fades
// in a moment later.
// A picks a row up (it grows past the list's edges, the rest dim); Up /
// Down carry it a place at a time, the others making way; A puts it down
// there (saved: Home follows at once), B puts it back where it was. X
// takes the focused group off Home (the group and its games stay). B with
// nothing picked up leaves for Home, at the top (as the console does).
// Build 378: the same page is Edit games on Home (mode "games"):
// the games set to Home (homeGames), each row the game's box art and its
// full title (cut short with an ellipsis); X takes the game off Home only.
import QtQuick 2.15
import QtGraphicalEffects 1.15

FocusScope {
id: page

    property string startKey: ""                           // the row focus starts on ("" = the top)
    property string mode: "groups"                         // or "games"
    readonly property bool games: mode === "games"
    readonly property var homeList: games ? homeGames : homeGroups
    readonly property int cap: games ? homeGameCap : homeGroupCap
    signal closed

    anchors.fill: parent

    // ── The list, a copy of Home's order ─────────────────────────────────
    ListModel { id: rows }
    property int cur: 0
    property int picked: -1                                // the row picked up, or -1
    property var pickOrder: []                             // the order to put back on B
    readonly property bool empty: rows.count === 0
    readonly property color accentC: theme.accent
    readonly property bool accentLight: (0.299 * accentC.r + 0.587 * accentC.g + 0.114 * accentC.b) > 0.6

    function keysNow() { var a = []; for (var i = 0; i < rows.count; i++) a.push(rows.get(i).key); return a; }
    function nameOf(k) {
        if (!games) return homeGroupName(k);
        var g = homeGameAt(k); if (g) return g.title;
        var j = k.lastIndexOf("|"); return j >= 0 ? k.substring(j + 1) : k;
    }
    function artOf(k) {
        if (!games) return "";
        var g = homeGameAt(k); if (!g) return "";
        var a = g.assets;
        return a.boxFront || a.poster || a.tile || a.logo || a.background || "";
    }
    function fill(keys) { rows.clear(); for (var i = 0; i < keys.length; i++) rows.append({ key: keys[i], name: nameOf(keys[i]), art: artOf(keys[i]) }); }
    Component.onCompleted: {
        fill(homeList.slice());
        var i = startKey !== "" ? homeList.indexOf(startKey) : 0;
        cur = Math.max(0, i);
        list.positionViewAtIndex(cur, ListView.Contain);
        listIn.start();
        refreshHints();
        forceActiveFocus();
    }

    // ── Hints (A Move, X Remove; picked up: A Confirm, X Remove, B Cancel) ─
    ListModel {
    id: hintsIdle
        ListElement { name: "Remove"; button: "details" }
        ListElement { name: "Move";   button: "accept" }
    }
    ListModel {
    id: hintsPicked
        ListElement { name: "Cancel";  button: "cancel" }
        ListElement { name: "Remove";  button: "details" }
        ListElement { name: "Confirm"; button: "accept" }
    }
    ListModel { id: hintsNone }
    function refreshHints() { currentHelpbarModel = empty ? hintsNone : picked >= 0 ? hintsPicked : hintsIdle; }
    onPickedChanged: refreshHints()
    onEmptyChanged: refreshHints()

    // ── Actions ──────────────────────────────────────────────────────────
    function pickUp() {
        if (empty) return;
        playAccept();
        pickOrder = keysNow(); picked = cur;
    }
    function confirm() {
        playAccept();
        picked = -1;
        saveOrder();
    }
    function cancelPick() {
        playBack();
        var k = rows.get(picked).key;
        picked = -1;
        fill(pickOrder);
        cur = Math.max(0, pickOrder.indexOf(k));
    }
    function step(d) {
        var to = cur + d;
        if (to < 0 || to >= rows.count) return;
        playNav();
        if (picked >= 0) { rows.move(cur, to, 1); picked = to; }
        cur = to;
    }
    // Off Home: the group and its games stay (theme.qml toggleHomeGroup).
    function removeCur() {
        if (empty) return;
        if (picked >= 0) {                                 // picked up: it goes from where it was
            var pk = rows.get(picked).key;
            picked = -1; fill(pickOrder); cur = Math.max(0, pickOrder.indexOf(pk));
        }
        var k = rows.get(cur).key;
        playToggle();
        if (games) { if (homeGameOn(k)) toggleHomeGame(k); }
        else if (homeGroupOn(k)) toggleHomeGroup(k);
        rows.remove(cur, 1);
        cur = Math.min(cur, Math.max(0, rows.count - 1));
    }
    function saveOrder() {
        var l = keysNow();
        if (games) { saveHomeGames(l); return; }
        homeGroups = l; homeEpoch++; api.memory.set("HomeGroups", l);
    }
    function backPress() {
        if (picked >= 0) { cancelPick(); return; }
        playBack();
        closed();
    }
    // Clickable prompts (theme.qml helpClick).
    function helpAction(button) {
        if (button === "accept")  { if (picked >= 0) confirm(); else pickUp(); return true; }
        if (button === "details") { removeCur(); return true; }
        if (button === "cancel")  { backPress(); return true; }
        return false;
    }

    Keys.onUpPressed:   step(-1)
    Keys.onDownPressed: step(1)
    Keys.onLeftPressed:  {}
    Keys.onRightPressed: {}
    Keys.onPressed: {
        if (event.isAutoRepeat) return;
        if (api.keys.isAccept(event))  { event.accepted = true; helpAction("accept"); }
        else if (api.keys.isCancel(event))  { event.accepted = true; backPress(); }
        else if (api.keys.isDetails(event)) { event.accepted = true; removeCur(); }
    }

    // ── The page ─────────────────────────────────────────────────────────
    Rectangle { anchors.fill: parent; color: theme.main
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true } }

    Column {
    id: intro
        x: homeMargin; y: vpx(96)
        width: vpx(360)
        spacing: vpx(16)
        Text {
            text: page.games ? "Edit games on Home" : "Edit groups on Home"
            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(28)
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            text: page.games ? "Remove or reorder games you've added to Home. You can add up to " + homeGameCap + " games total."
                             : "Remove or reorder groups you've added to Home. You can add up to " + homeGroupCap + " groups total."
            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16); lineHeight: 1.1
        }
        Text {
            text: rows.count + "/" + page.cap
            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
        }
    }

    // PLACEHOLDER wording (build 377; games 378): Home has no groups (games) left.
    Text {
        visible: page.empty
        x: list.x; y: list.y + vpx(8)
        width: list.width; wrapMode: Text.WordWrap
        text: page.games ? "You haven't set any games to Home. Set one from a game's More options › Set to Home."
                         : "You haven't added any groups to Home. Add one from a group's Add to Home button in My games & apps › Groups."
        color: theme.text; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(16)
    }

    ListView {
    id: list
        x: vpx(533); y: vpx(98)
        width: vpx(390); height: parent.height - y - vpx(70)
        visible: !page.empty
        opacity: 0
        model: rows
        currentIndex: page.cur
        spacing: vpx(10)
        interactive: false
        // Room for the picked row to grow past the edges, and for the frame.
        leftMargin: 0; topMargin: vpx(12); bottomMargin: vpx(12)
        clip: false
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: vpx(12); preferredHighlightEnd: height - vpx(12)
        highlightMoveDuration: animMs(160)
        // The list comes in just after the text.
        SequentialAnimation {
        id: listIn
            PauseAnimation { duration: 220 }
            NumberAnimation { target: list; property: "opacity"; to: 1; duration: animMs(180) }
        }
        move: Transition { NumberAnimation { property: "y"; duration: animMs(140); easing.type: Easing.OutCubic } }
        moveDisplaced: Transition { NumberAnimation { property: "y"; duration: animMs(140); easing.type: Easing.OutCubic } }
        removeDisplaced: Transition { NumberAnimation { property: "y"; duration: animMs(160); easing.type: Easing.OutCubic } }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: animMs(120) } }

        delegate: Item {
        id: rowItem
            readonly property bool here: index === page.cur
            readonly property bool up: index === page.picked
            width: list.width; height: vpx(84)
            z: up ? 3 : here ? 2 : 1
            opacity: page.picked >= 0 && !up ? 0.5 : 1
            Behavior on opacity { NumberAnimation { duration: animMs(120) } }
            Item {
                anchors.fill: parent
                scale: rowItem.up ? 1.12 : 1
                Behavior on scale { NumberAnimation { duration: animMs(120); easing.type: Easing.OutCubic } }
                Rectangle {
                    anchors.fill: parent
                    radius: vpx(2)
                    color: rowItem.here ? (menuPal.light ? "#FFFFFF" : "#474747") : (menuPal.light ? "#E2E2E2" : "#333333")
                }
                Rectangle {
                id: pinSq
                    width: height; height: parent.height
                    color: page.games ? (menuPal.light ? "#D0D0D0" : "#262626") : theme.accent
                    // Edit games on Home: the game's box art, whole.
                    Image {
                        visible: page.games
                        anchors { fill: parent; margins: vpx(8) }
                        source: page.games ? model.art : ""
                        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true; smooth: true
                    }
                    Image {
                        visible: !page.games
                        anchors.centerIn: parent
                        width: vpx(22); height: width
                        source: "../assets/images/fluent/pin.svg"
                        sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                        smooth: true
                        layer.enabled: page.accentLight
                        layer.effect: ColorOverlay { color: "#111111" }
                    }
                }
                Text {
                    anchors { left: pinSq.right; leftMargin: vpx(12); right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                    text: model.name
                    elide: Text.ElideRight
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
                }
                FocusFrame { anchors.fill: parent; visible: rowItem.here; artRadius: vpx(2); glowStrength: tileHaloLive ? 0.45 : 0 }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: { if (page.picked >= 0) return; if (page.cur === index) page.pickUp(); else { page.cur = index; playNav(); } }
            }
        }
    }
}
