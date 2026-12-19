// XBSX-Experience – a Settings page laid out as cards on a grid (Xbox 2023 style).
//
// Used where a single column of rows doesn't fit the content: Previews &
// sound (one row per screen, one column per setting) and Library (All
// Games and Systems side by side). The page describes its cells; this lays
// them out, moves the focus between them in two dimensions, and changes
// values.
//
// Controls: the D-pad moves between cards; A or RB steps a value forward,
// LB back; X opens More info (or, on an "item" card, its action); B goes
// back to the page list. Left from the first column also goes back.
//
// A cell is a plain object:
//   kind   "header" | "colhead" | "label" | "value" | "item"
//   row, col, span       grid position (span defaults to 1)
//   text                 header / colhead / label text, or an item's title
//   sub                  second line on label and item cards
//   key, opts            value cells: the setting and its options ("A,B,C");
//                        written with "<key>Index" in that order, as the
//                        list rows do, so both stay in step
//   label                value cells: a name on the left (else value only)
//   show                 value cells: display names, e.g. {Yes: "On"}
//   action               item cells: the X prompt's text
//   style                value cells, the console's control rows:
//                          "check"  label left, a checkbox right (A toggles)
//                          "drop"   label over the value in grey, chevron
//                                   right (A opens the host's picker)
//                          "pct"    a 0-100 % value, moved by 1 (hold to run)
//                          "slider" (build 432) a 0-100 % value as a bar:
//                                   a thin track, the filled part in the
//                                   accent, the % at its end; the name over
//                                   it when there is one. A edits, then
//                                   Left/Right move 5% (hold to run); a tap
//                                   or a drag on the bar sets it.
//                          "entry"  (build 439) typed text: the name over
//                                   the value in grey (the host's
//                                   readValue: "Not set", masked …); A or a
//                                   tap asks the host for its keyboard
//                                   (entryRequested)
//   kind "desc"          a tall description card over a column's controls
//                        (text; not focusable)
//   kind "card"          (build 438, Linked accounts) a service card, not
//                        focusable: its logo top left (logo: a SourceLogo
//                        key), its name (text) in bold, then lines (an array
//                        of strings: the account, or bullets)
//   rows                 (build 439) a card over several rows (the info
//                        card of a service page): it doesn't set those rows'
//                        heights, it fills them and the gaps between
//
// panX (build 422, the Home page): more columns than fit. The page pans
// sideways so the focused column stays in view, Left/Right go to the next
// column (its nearest control when that row is empty), Up/Down stay in the
// column, a touch flick pans and the wheel moves a column at a time. Off,
// everything is as before (Volume & audio output, Library).
import QtQuick 2.15
import QtGraphicalEffects 1.15   // (build 438) the card logo's dark tint on the light menu
import "../Global"
import "../RetroAchievements"   // (build 438) SourceLogo
import "../utils.js" as Utils

FocusScope {
id: grid

    property var cells: []
    // Column widths as fractions of the width (gaps come out of them).
    property var colWidths: [1]
    property real gap: vpx(8)
    readonly property real edge: vpx(13)   // the focus frame's reach (FocusFrame.reach + 1): this grid clips
    property real rowH: srow(45)
    property real headerH: srow(34)
    property real colHeadH: srow(24)
    property color accent: theme.accent
    property bool panX: false
    readonly property real panOffset: flick.contentX     // (build 426) how far it has panned, for the host's own text beside it
    // The columns' full width (panX: wider than the grid).
    readonly property real contentW: { var w = width, t = 0; for (var i = 0; i < colWidths.length; i++) t += colWidths[i] * w; return t; }
    // Host hooks
    property var isDisabled: function(cell) { return false; }
    property var readValue: function(cell) { return String(settingsStore.get(cell.key)); }
    signal changed(var cell, string value)
    signal infoRequested(var cell)
    signal itemAction(var cell)
    signal leave()
    // A "drop" cell: the host opens its dropdown list under the card.
    signal pickRequested(var cell, real x, real y)
    // (Build 439) An "entry" cell: the host opens its keyboard for it.
    signal entryRequested(var cell)

    // Index into `cells` of the focused card; -1 = none yet.
    property int current: -1
    // Bumped on every change so value texts and greying re-read.
    property int rev: 0
    readonly property var currentCell: (current >= 0 && current < cells.length) ? cells[current] : null

    // Focusable cards. A dim placeholder ("—", "Always") is focusable too, so
    // Up/Down/Left/Right walk every column of a table page in straight
    // lines; it just has nothing to change.
    function interactive(c) { return c && (c.kind === "value" || c.kind === "item" || (c.kind === "label" && c.dim === true)); }
    function firstInteractive() {
        for (var i = 0; i < cells.length; i++) if (interactive(cells[i])) return i;
        return -1;
    }
    // The cell list is rebuilt whenever a value it shows changes (the Library
    // page re-reads the systems with their own settings), so a rebuild must
    // keep the focus where it was: the same setting, else the same spot.
    // It used to jump to the first card every time — A on Tile ratio landed
    // on All Games View.
    property var _focusKey: null
    onCellsChanged: {
        var k = _focusKey, keep = -1;
        if (k) {
            for (var i = 0; i < cells.length && keep < 0; i++) {
                var c = cells[i];
                if (interactive(c) && c.key === k.key && c.sys === k.sys && c.col === k.col) keep = i;
            }
            for (var j = 0; j < cells.length && keep < 0; j++)
                if (interactive(cells[j]) && cells[j].row === k.row && covers(cells[j], k.col)) keep = j;
        }
        layout();      // first: keepVisible (via current) reads the new row tops
        if (keep < 0) { keep = firstInteractive(); wantCol = -1; panAnim.stop(); flick.contentX = 0; }   // a new page starts unpanned
        current = keep;
    }
    onCurrentChanged: {
        var c = cells[current];
        _focusKey = c ? { key: c.key, sys: c.sys, row: c.row, col: c.col } : null;
        editing = false;
        keepVisible();
    }

    // ── Layout ────────────────────────────────────────────────────────────
    property var rowTops: []
    property real contentH: 0
    function rowHeightOf(r) {
        var h = 0;
        for (var i = 0; i < cells.length; i++) {
            var c = cells[i]; if (c.row !== r || (c.rows || 1) > 1) continue;
            var ch = c.kind === "header" ? headerH : c.kind === "colhead" ? colHeadH : (c.h || rowH);
            if (ch > h) h = ch;
        }
        return h;
    }
    function layout() {
        var maxRow = -1;
        for (var i = 0; i < cells.length; i++) if (cells[i].row > maxRow) maxRow = cells[i].row;
        var tops = [], y = 0;
        for (var r = 0; r <= maxRow; r++) {
            tops.push(y);
            var h = rowHeightOf(r);
            if (h > 0) y += h + gap;
        }
        rowTops = tops;
        contentH = y;
    }
    function colX(col) {
        var x = 0;
        for (var i = 0; i < col; i++) x += colWidths[i] * width;
        return x;
    }
    function cellW(c) {
        var w = 0, span = c.span || 1;
        for (var i = c.col; i < c.col + span && i < colWidths.length; i++) w += colWidths[i] * width;
        return w - gap;
    }
    function cellH(c) {
        // (Build 439) Over several rows: from its row's top to the last one's bottom.
        var n = c.rows || 1;
        if (n > 1 && rowTops.length >= c.row + n) { var last = c.row + n - 1; return rowTops[last] + rowHeightOf(last) - rowTops[c.row]; }
        return c.kind === "header" ? headerH : c.kind === "colhead" ? colHeadH : (c.h || rowH);
    }
    function cellX(c) { return colX(c.col); }
    function cellY(c) { return rowTops.length > c.row ? rowTops[c.row] : 0; }

    // ── Values ────────────────────────────────────────────────────────────
    function display(c) {
        var e = rev;
        if (!c || !c.key) return "";
        if (c.style === "pct" || c.style === "slider") return pctOf(c) + "%";
        var v = readValue(c);
        return (c.show && c.show[v] !== undefined) ? c.show[v] : v;
    }
    // A percent value is kept as the 0.0-1.0 number the theme reads
    // ("0.91"); the card shows and moves it as 0-100.
    function pctOf(c) {
        var v = parseFloat(readValue(c));
        if (isNaN(v)) v = 1;
        return Math.max(0, Math.min(100, Math.round(v * 100)));
    }
    function stepPct(c, dir) {
        if (!c || isDisabled(c)) return;
        var n = Math.max(0, Math.min(100, pctOf(c) + dir));
        if (n === pctOf(c)) return;
        var v = (n / 100).toFixed(2);
        settingsStore.set(c.key, v);
        rev++;
        changed(c, v);
    }
    // (Build 432) A slider moves in 5% steps. A value saved between them
    // (0.73) is shown as it is and lands on the step that way (75 / 70) on
    // the next change; nothing is rewritten on load.
    function stepSlider(c, dir) {
        if (!c || isDisabled(c)) return;
        var p = pctOf(c);
        setSlider(c, dir > 0 ? Math.floor(p / 5) * 5 + 5 : Math.ceil(p / 5) * 5 - 5);
    }
    function setSlider(c, n) {
        if (!c || isDisabled(c)) return false;
        n = Math.max(0, Math.min(100, Math.round(n)));
        if (n === pctOf(c)) return false;
        var v = (n / 100).toFixed(2);
        settingsStore.set(c.key, v);
        rev++;
        changed(c, v);
        return true;
    }
    function stepRange(c, dir) { if (c && c.style === "slider") stepSlider(c, dir); else stepPct(c, dir); }
    // Held Left/Right on a percent: one step at once, then after 600 ms a
    // step every 40 ms, so 0 to 100 isn't a hundred taps.
    property int holdDir: 0
    Timer {
    id: holdTimer
        repeat: true
        onTriggered: { interval = grid.isSlider() ? 90 : 40; grid.stepRange(grid.cells[grid.current], grid.holdDir); }
    }
    function holdStart(dir) {
        holdDir = dir; stepRange(cells[current], dir); if (isSlider()) playToggle();
        holdTimer.interval = 600; holdTimer.restart();
    }
    function holdStop() { holdTimer.stop(); holdDir = 0; }
    Keys.onReleased: { if (holdDir !== 0 && !event.isAutoRepeat) { event.accepted = true; holdStop(); } }
    function step(c, dir) {
        if (!c || c.kind !== "value" || isDisabled(c)) return;
        if (c.style === "pct") { stepPct(c, dir); playToggle(); return; }
        if (c.style === "slider") { stepSlider(c, dir); playToggle(); return; }
        if (c.style === "entry") return;                                   // (build 439) typed, not stepped
        var opts = c.opts.split(",");
        var i = opts.indexOf(readValue(c)); if (i < 0) i = 0;
        var v = opts[(i + dir + opts.length) % opts.length];
        settingsStore.set(c.key, v);
        settingsStore.set(c.key + "Index", opts.indexOf(v));
        rev++;
        playToggle();
        changed(c, v);
    }

    // ── Focus movement ────────────────────────────────────────────────────
    // By rows and columns, like a table — not by on-screen distance, which
    // picked odd cards around wide (spanning) ones and could refuse Right.
    //   Left/Right: the next card in the same row.
    //   Up/Down:    the next row that has a card; in it, the card under the
    //               column you're travelling in (wantCol), else the nearest.
    // wantCol only changes on Left/Right, so passing through a wide card
    // and on down brings you back to the column you were in.
    property int wantCol: -1
    // Mouse wheel: one card per notch, focus moves into the grid first.
    property int wheelAcc: 0
    function wheelStep(dy) {
        if (!activeFocus) forceActiveFocus();
        editing = false;
        wheelAcc += dy;
        // panX: a column per notch (down = right).
        while (wheelAcc >= 120)  { wheelAcc -= 120; if (panX) move(-1, 0); else move(0, -1); }
        while (wheelAcc <= -120) { wheelAcc += 120; if (panX) move(1, 0); else move(0, 1); }
    }
    function span(c) { return c.span || 1; }
    function covers(c, col) { return col >= c.col && col < c.col + span(c); }
    function colDist(c, col) { return col < c.col ? c.col - col : (col >= c.col + span(c) ? col - (c.col + span(c) - 1) : 0); }
    function move(dx, dy) {
        var c = cells[current];
        if (!c) { current = firstInteractive(); return current >= 0; }
        var best = -1, i, o;
        if (panX && dx !== 0) {
            // The nearest column that way with a control; in it, the same
            // row, else the nearest row.
            var tc = -1;
            for (i = 0; i < cells.length; i++) {
                o = cells[i];
                if (!interactive(o) || (dx > 0 ? o.col <= c.col : o.col >= c.col)) continue;
                if (tc < 0 || (dx > 0 ? o.col < tc : o.col > tc)) tc = o.col;
            }
            if (tc < 0) return false;
            var bd = 1e9;
            for (i = 0; i < cells.length; i++) {
                o = cells[i];
                if (o.col !== tc || !interactive(o)) continue;
                var rd = Math.abs(o.row - c.row);
                if (rd < bd) { bd = rd; best = i; }
            }
            wantCol = tc;
        } else if (dx !== 0) {
            for (i = 0; i < cells.length; i++) {
                o = cells[i];
                if (i === current || !interactive(o) || o.row !== c.row) continue;
                if (dx > 0 ? o.col < c.col + span(c) : o.col >= c.col) continue;
                if (best < 0 || (dx > 0 ? o.col < cells[best].col : o.col > cells[best].col)) best = i;
            }
            if (best < 0) return false;
            wantCol = cells[best].col;
        } else {
            var want = wantCol >= 0 ? wantCol : c.col;
            var maxRow = -1;
            for (i = 0; i < cells.length; i++) if (cells[i].row > maxRow) maxRow = cells[i].row;
            for (var r = c.row + dy; r >= 0 && r <= maxRow && best < 0; r += dy) {
                var bestD = 1e9;
                for (i = 0; i < cells.length; i++) {
                    o = cells[i];
                    if (o.row !== r || !interactive(o)) continue;
                    if (panX && o.col !== c.col) continue;          // panX: Up/Down stay in the column
                    var d = colDist(o, want);
                    if (d < bestD) { bestD = d; best = i; }
                }
            }
            if (best < 0) return false;
            if (wantCol < 0) wantCol = c.col;
        }
        current = best;
        playNav();
        return true;
    }
    function keepVisible() {
        // cells[current], not currentCell: this runs from onCurrentChanged,
        // before that binding has caught up, so it would be one move behind.
        var c = cells[current]; if (!c) return;
        if (panX) panTo(c);
        var y = cellY(c), h = cellH(c), top = flick.contentY, vis = flick.height - edge * 2;
        // Show the section header above a card too, when there is one.
        var pad = headerH + gap;
        // On the last card, show whatever sits below it too (a closing note).
        var last = true;
        for (var k = current + 1; k < cells.length; k++) if (interactive(cells[k])) { last = false; break; }
        // (The card's own bottom, or the content's if a note follows, lands
        // at the visible bottom; the edge below keeps the frame whole.)
        if (last && current >= 0) { flick.contentY = Math.max(0, Math.max(y + h, contentH) - vis); return; }
        // (Build 435) panX pages: on a column's first control, show the
        // column from its top (its description card) too. Before, Up only
        // scrolled far enough to show the control, the card above it (not
        // focusable) stayed hidden, and Up from there had nowhere to go, so
        // the view stayed scrolled down with the cards cut off.
        if (panX) {
            var colTop = -1, firstHere = true;
            for (var q = 0; q < cells.length; q++) {
                var o = cells[q];
                if (o.col !== c.col) continue;
                if (colTop < 0 || cellY(o) < colTop) colTop = cellY(o);
                if (interactive(o) && o.row < c.row) firstHere = false;
            }
            if (firstHere && colTop >= 0 && colTop < top) {
                flick.contentY = Math.max(0, Math.max(colTop, y + h - vis));
                return;
            }
        }
        if (y - pad < top) flick.contentY = Math.max(0, y - pad);
        else if (y + h > top + vis) flick.contentY = Math.min(Math.max(0, contentH - gap - vis), y + h - vis);
    }

    // panX: just enough sideways that the card (and its frame) is whole.
    function panTo(c) {
        var x = cellX(c), w = cellW(c), left = flick.contentX, to = left;
        if (x < left) to = x;
        else if (x + w > left + width) to = x + w - width;
        to = Math.max(0, Math.min(Math.max(0, contentW - gap - width), to));
        if (Math.abs(to - left) < 0.5) return;
        panAnim.stop(); panAnim.to = to; panAnim.start();
    }

    // ── Editing a value ───────────────────────────────────────────────────
    // A on a value card starts editing: Left/Right then change the value
    // (the arrows light up), and A or B finishes. Up/Down finish and move
    // on. Outside editing the D-pad only moves. RB / LB still change the
    // focused value directly, edit or not.
    property bool editing: false
    function editableHere() { var c = cells[current]; return c && c.kind === "value" && !isDisabled(c); }
    function toggleEdit() {
        if (editing) { editing = false; playToggle(); return; }
        var c = cells[current];
        if (!editableHere()) return;
        if (c.style === "check") { step(c, 1); return; }                 // a tick: A toggles it
        if (c.style === "entry") { playAccept(); entryRequested(c); return; }   // (build 439) the host's keyboard
        if (c.style === "drop") {                                        // a dropdown: the host's list
            playAccept();
            var card = cardAt(current); if (!card) return;
            var pt = card.mapToItem(null, 0, card.height);
            pickRequested(c, pt.x, pt.y); return;
        }
        editing = true; playAccept();
    }
    function cardAt(i) {
        for (var k = 0; k < cardRep.count; k++) { var it = cardRep.itemAt(k); if (it && it.cardIndex === i) return it; }
        return null;
    }
    onActiveFocusChanged: { if (!activeFocus) { editing = false; holdStop(); } }
    onEditingChanged: if (!editing) holdStop()

    Keys.onUpPressed:    { editing = false; move(0, -1); }
    Keys.onDownPressed:  { editing = false; move(0, 1); }
    // (Keys.onLeftPressed runs before Keys.onPressed and accepts the key, so
    // the percent's hold-to-run lives here.) A percent being edited runs
    // while Left/Right is held: its own timer, so Qt's key repeat is ignored.
    Keys.onRightPressed: { if (editing) { if (isPct()) { if (!event.isAutoRepeat) holdStart(1); } else step(cells[current], 1); } else move(1, 0); }
    Keys.onLeftPressed:  {
        if (editing) { if (isPct()) { if (!event.isAutoRepeat) holdStart(-1); } else step(cells[current], -1); return; }
        if (!move(-1, 0)) { playBack(); leave(); }
    }
    function isPct() { var c = cells[current]; return !!c && (c.style === "pct" || c.style === "slider"); }
    function isSlider() { var c = cells[current]; return !!c && c.style === "slider"; }
    // Clickable prompts (theme.qml helpClick): A and X as the keys do; B is
    // left to the screen's mouseBack().
    function helpAction(button) {
        var c = cells[current];
        if (button === "accept") { if (c && c.kind === "item") itemAction(c); else toggleEdit(); return true; }
        if (button === "cancel" && editing) { editing = false; playBack(); return true; }
        if (button === "details") { if (c && c.kind === "item") itemAction(c); else if (c) infoRequested(c); return true; }
        return false;
    }

    Keys.onPressed: {
        if (event.isAutoRepeat && api.keys.isAccept(event)) return;
        var c = currentCell;
        if (api.keys.isAccept(event)) {
            event.accepted = true;
            if (c && c.kind === "item") itemAction(c); else toggleEdit();
            return;
        }
        if (api.keys.isNextPage(event)) { event.accepted = true; step(c, 1);  return; }
        if (api.keys.isPrevPage(event)) { event.accepted = true; step(c, -1); return; }
        if (api.keys.isDetails(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (c && c.kind === "item") itemAction(c); else if (c) infoRequested(c);
            return;
        }
        if (api.keys.isCancel(event) && !event.isAutoRepeat) {
            event.accepted = true; playBack();
            if (editing) editing = false; else leave();
        }
    }

    onWidthChanged: layout()
    onPanXChanged: { panAnim.stop(); flick.contentX = 0; }

    Flickable {
    id: flick
        // Outset by `edge` so the focus frame, which sits just outside a
        // card, isn't clipped at the grid's sides, top or bottom.
        anchors.fill: parent
        anchors.margins: -grid.edge
        contentHeight: grid.contentH + grid.edge * 2
        // panX: as wide as the columns, and a touch flick pans them.
        contentWidth: grid.panX ? grid.contentW + grid.edge * 2 : width
        interactive: grid.panX
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: panAnim.stop()
        clip: true
        // Wheel anywhere over the grid (gaps and headings included).
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; z: -1; onWheel: { wheel.accepted = true; grid.wheelStep(wheel.angleDelta.y); } }
        Behavior on contentY { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
        // (An animation, not a Behavior: a flick sets contentX every frame.)
        NumberAnimation { id: panAnim; target: flick; property: "contentX"; duration: animMs(200); easing.type: Easing.OutQuad }

        Repeater {
        id: cardRep
            model: grid.cells.length
            delegate: Item {
            id: card
                readonly property int cardIndex: index
                // A model swap can leave a delegate briefly past the new end.
                readonly property var c: grid.cells[index] || ({})
                readonly property string style: c.style || ""
                readonly property bool focused: grid.activeFocus && index === grid.current
                readonly property bool editing: focused && grid.editing
                readonly property bool dis: { var e = grid.rev; var ee = settingsEpoch; return grid.interactive(c) && c.kind === "value" && grid.isDisabled(c); }
                x: grid.cellX(c) + grid.edge; y: grid.cellY(c) + grid.edge
                width: grid.cellW(c); height: grid.cellH(c)

                // Section header: accent caps, sitting on the bottom of its row.
                Text {
                    visible: c.kind === "header"
                    anchors { left: parent.left; bottom: parent.bottom; bottomMargin: vpx(6) }
                    text: (c.text || "").toUpperCase()
                    color: grid.accent
                    font { family: subtitleFont.name; pixelSize: spx(13); bold: true; letterSpacing: vpx(1.2) }
                }
                // Column heading (Previews & sound): grey caps.
                Text {
                    visible: c.kind === "colhead"
                    anchors { left: parent.left; leftMargin: vpx(6); bottom: parent.bottom; bottomMargin: vpx(2) }
                    text: (c.text || "").toUpperCase()
                    color: settingsBgLight ? "#3a3a3a" : "#8e8e8e"
                    font { family: subtitleFont.name; pixelSize: spx(12); bold: true; letterSpacing: vpx(1.2) }
                }

                // Card
                Rectangle {
                id: plate
                    visible: c.kind === "label" || c.kind === "value" || c.kind === "item" || c.kind === "desc" || c.kind === "card"
                    anchors.fill: parent
                    radius: vpx(4)
                    color: c.dim ? (menuPal.light ? "#e9e9e9" : "#1a1a1a") : card.editing ? menuPal.surfaceSel : card.focused ? menuPal.cardSel : menuPal.card
                    opacity: card.dis ? 0.38 : 1
                }
                // Description card: the help for the controls under it.
                Text {
                    visible: c.kind === "desc"
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: vpx(16) }
                    text: c.text || ""
                    color: menuPal.ink
                    wrapMode: Text.WordWrap
                    lineHeight: 1.18
                    font { family: subtitleFont.name; pixelSize: spx(15) }
                }
                // (Build 438) Service card (Linked accounts): the logo, the name
                // in bold, then its lines. Only built for card cells.
                Loader {
                    active: c.kind === "card"
                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(10) }
                    clip: true                             // (build 439) long notes stop at the card's edge
                    sourceComponent: Column {
                        spacing: vpx(4)
                        Item {
                            width: vpx(43); height: vpx(43)
                            visible: !!card.c.logo
                            SourceLogo { anchors.verticalCenter: parent.verticalCenter; key: card.c.logo || ""; size: vpx(43)
                                         layer.enabled: menuPal.light; layer.effect: ColorOverlay { color: "#1A1A1A" } }
                        }
                        Item { width: 1; height: vpx(14) }
                        Text {
                            width: parent.width
                            text: card.c.text || ""
                            color: menuPal.ink
                            elide: Text.ElideRight
                            font { family: subtitleFont.name; pixelSize: spx(17); bold: true }
                        }
                        Item { width: 1; height: vpx(6) }
                        Repeater {
                            model: card.c.lines || []
                            Text {
                                width: parent.width
                                text: modelData
                                color: card.c.bullets ? menuPal.ink : menuPal.dim
                                wrapMode: Text.WordWrap
                                lineHeight: 1.12
                                font { family: subtitleFont.name; pixelSize: spx(card.c.bullets ? 16 : 15) }
                            }
                        }
                    }
                }
                // Focus: the same Xbox frame the tiles use.
                Loader {
                    anchors.fill: parent
                    active: card.focused
                    sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(4); glowStrength: tileHaloLive ? 0.45 : 0 } }   // glow honours Frame glow
                    z: 2
                }

                // Label card (and the name of an item card)
                Column {
                    visible: c.kind === "label" || c.kind === "item"
                    // A dim label is a "not here" filler: grey and centred.
                    anchors.left: c.dim ? undefined : parent.left
                    anchors.leftMargin: vpx(16)
                    anchors.horizontalCenter: c.dim ? parent.horizontalCenter : undefined
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: vpx(2)
                    // (Build 492) A card marked fit (Library's overrides) keeps its
                    // title and subtitle inside it: the card's width less its padding, "…" at the end.
                    readonly property real fitW: c.fit ? parent.width - vpx(32) : -1
                    Text { width: parent.fitW > 0 ? parent.fitW : implicitWidth; elide: parent.fitW > 0 ? Text.ElideRight : Text.ElideNone
                           text: c.text || ""; color: c.dim ? (menuPal.light ? "#9a9a9a" : "#5c5c5c") : menuPal.ink; font { family: subtitleFont.name; pixelSize: spx(17) } }
                    Text { visible: !!c.sub; width: parent.fitW > 0 ? parent.fitW : implicitWidth; elide: parent.fitW > 0 ? Text.ElideRight : Text.ElideNone
                           text: c.sub || ""; color: menuPal.dim; font { family: subtitleFont.name; pixelSize: spx(12) } }
                }
                // Item action prompt (e.g. "X  Back to Systems")
                Row {
                    visible: c.kind === "item" && !!c.action
                    anchors { right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                    spacing: vpx(6)
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: vpx(18); height: vpx(18)
                        source: "../assets/images/controller/" + Utils.processButtonArt("details") + ".png"
                        sourceSize { width: 36; height: 36 }
                        asynchronous: true
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: c.action || ""; color: menuPal.ink; font { family: subtitleFont.name; pixelSize: spx(14) } }
                }

                // Value card: optional name left, value right (or centred)
                Text {
                    visible: c.kind === "value" && !!c.label && card.style !== "drop" && card.style !== "slider" && card.style !== "entry"
                    anchors { left: parent.left; leftMargin: vpx(16); right: parent.right; rightMargin: card.style === "check" ? vpx(48) : vpx(110); verticalCenter: parent.verticalCenter }
                    text: c.label || ""
                    color: menuPal.ink; opacity: card.dis ? 0.38 : 1
                    elide: Text.ElideRight
                    font { family: subtitleFont.name; pixelSize: spx(17) }
                }
                // The console's checkbox row: a square on the right, ticked when on.
                CheckBoxMark {
                    visible: card.style === "check"
                    anchors { right: parent.right; rightMargin: vpx(16); verticalCenter: parent.verticalCenter }
                    on: { var e = grid.rev; var ee = settingsEpoch; return card.style === "check" && grid.readValue(c) === (c.onValue || "Yes"); }
                    light: menuPal.light
                    opacity: card.dis ? 0.38 : 1
                }
                // The console's dropdown row: the name over the value in grey, a chevron right.
                // (Build 439) A typed-text row ("entry") the same, without the chevron.
                Column {
                    visible: card.style === "drop" || card.style === "entry"
                    anchors { left: parent.left; leftMargin: vpx(16); right: parent.right; rightMargin: vpx(44); verticalCenter: parent.verticalCenter }
                    spacing: vpx(2)
                    opacity: card.dis ? 0.38 : 1
                    Text { width: parent.width; text: c.label || ""; color: menuPal.ink; elide: Text.ElideRight; font { family: subtitleFont.name; pixelSize: spx(16) } }
                    Text { width: parent.width; text: { var e = grid.rev; var ee = settingsEpoch; return (card.style === "drop" || card.style === "entry") ? grid.display(c) : ""; } color: menuPal.dim; elide: Text.ElideRight; font { family: subtitleFont.name; pixelSize: spx(15) } }
                }
                Image {
                    visible: card.style === "drop"
                    anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                    width: vpx(18); height: width
                    source: "../assets/images/fluent/chevron_down.svg"
                    sourceSize: Qt.size(vpx(36), vpx(36)); smooth: true; opacity: 0.75
                }
                Row {
                    visible: c.kind === "value" && card.style !== "check" && card.style !== "drop" && card.style !== "slider" && card.style !== "entry"
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: c.label ? parent.right : undefined
                    anchors.rightMargin: vpx(14)
                    anchors.horizontalCenter: c.label ? undefined : parent.horizontalCenter
                    spacing: vpx(10)
                    opacity: card.dis ? 0.38 : 1
                    // Editing: the arrows light up — Left/Right now change the value.
                    Text { id: leftArrow; text: "‹"; color: card.editing ? grid.accent : "#8a8a8a"; font { family: subtitleFont.name; pixelSize: spx(17); bold: card.editing } anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: { var e = grid.rev; var ee = settingsEpoch; return c.kind === "value" ? grid.display(c) : ""; }
                        color: menuPal.ink
                        font { family: subtitleFont.name; pixelSize: spx(16); bold: true }
                    }
                    Text { id: rightArrow; text: "›"; color: card.editing ? grid.accent : "#8a8a8a"; font { family: subtitleFont.name; pixelSize: spx(17); bold: card.editing } anchors.verticalCenter: parent.verticalCenter }
                }

                // (Build 432) The slider: the name over a thin track, the
                // filled part in the accent, the % at its end. Editing (A)
                // lights the % in the accent, as the arrows do elsewhere.
                Item {
                id: sliderBox
                    visible: card.style === "slider"
                    anchors.fill: parent
                    z: 3                                  // its bar's MouseArea over the card's
                    opacity: card.dis ? 0.38 : 1
                    readonly property real frac: { var e = grid.rev; var ee = settingsEpoch; return card.style === "slider" ? grid.pctOf(c) / 100 : 0; }
                    Text {
                        visible: !!c.label
                        anchors { left: parent.left; leftMargin: vpx(16); right: parent.right; rightMargin: vpx(16); top: parent.top; topMargin: vpx(10) }
                        text: c.label || ""
                        color: menuPal.ink
                        elide: Text.ElideRight
                        font { family: subtitleFont.name; pixelSize: spx(16) }
                    }
                    Text {
                    id: sliderPct
                        anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: sliderTrack.verticalCenter }
                        width: vpx(46)
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(sliderBox.frac * 100) + "%"
                        color: card.editing ? grid.accent : menuPal.ink
                        font { family: subtitleFont.name; pixelSize: spx(15); bold: true }
                    }
                    Rectangle {
                    id: sliderTrack
                        anchors { left: parent.left; leftMargin: vpx(16); right: sliderPct.left; rightMargin: vpx(12) }
                        y: c.label ? parent.height - vpx(18) - height / 2 : (parent.height - height) / 2
                        height: vpx(4)
                        radius: height / 2
                        color: menuPal.light ? "#c8c8c8" : "#4a4a4a"
                        Rectangle {
                            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                            width: parent.width * sliderBox.frac
                            radius: parent.radius
                            color: grid.accent
                        }
                        Rectangle {                      // the thumb
                            x: parent.width * sliderBox.frac - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(12); height: width; radius: width / 2
                            color: card.editing ? grid.accent : menuPal.ink
                        }
                    }
                    // Tap or drag on the bar: the value jumps there (to the
                    // nearest 5%) and is saved; a drag keeps going. Steals the
                    // drag from the page's sideways flick.
                    MouseArea {
                        z: 3
                        x: sliderTrack.x - vpx(8); width: sliderTrack.width + vpx(16)
                        y: sliderTrack.y - vpx(14); height: vpx(32)
                        enabled: card.style === "slider" && grid.interactive(c) && !card.dis
                        preventStealing: true
                        function setAt(mx) {
                            var f = (mx - vpx(8)) / Math.max(1, sliderTrack.width);
                            if (grid.setSlider(c, Math.round(Math.max(0, Math.min(1, f)) * 20) * 5)) playToggle();
                        }
                        onPressed: {
                            grid.forceActiveFocus();
                            if (index !== grid.current) { grid.wantCol = c.col; grid.current = index; }
                            setAt(mouse.x);
                        }
                        onPositionChanged: if (pressed) setAt(mouse.x)
                        onWheel: { wheel.accepted = true; grid.wheelStep(wheel.angleDelta.y); }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: grid.interactive(c)
                    hoverEnabled: settings.MouseHover == "Yes"
                    // Hover picks the card AND moves focus into the grid (from the
                    // page list), else the pick happened but showed no ring.
                    // onPositionChanged too: Qt delivers "entered" before the theme's
                    // pointer tracker updates, so the first check can see a stale
                    // time — the next nudge inside the card then counts (as on tiles).
                    function hoverPick() {
                        if (!pointerMoved() || grid.editing) return;
                        if (!grid.activeFocus) grid.forceActiveFocus();
                        if (index !== grid.current) { grid.wantCol = c.col; grid.current = index; playNav(); }
                    }
                    onEntered: hoverPick()
                    onPositionChanged: hoverPick()
                    onClicked: {
                        grid.forceActiveFocus();
                        if (index !== grid.current) { grid.wantCol = c.col; grid.current = index; playNav(); return; }
                        // Mouse: the ‹ arrow steps back, anywhere else forward.
                        if (c.kind === "value" && card.style === "slider") { }        // the bar takes taps (sliderBox)
                        else if (c.kind === "value" && (card.style === "check" || card.style === "drop" || card.style === "entry")) { grid.toggleEdit(); }
                        else if (c.kind === "value") {
                            var p = mapToItem(leftArrow, mouse.x, mouse.y);
                            grid.step(c, (p.x > -vpx(10) && p.x < leftArrow.width + vpx(10)) ? -1 : 1);
                        }
                        else if (c.kind === "item") grid.itemAction(c);
                    }
                    onWheel: { wheel.accepted = true; grid.wheelStep(wheel.angleDelta.y); }
                }
            }
        }
    }
}
