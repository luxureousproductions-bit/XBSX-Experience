// XBSX-Experience — VirtualKeyboard
//
// Shared on-screen keyboard, laid out to match the official Xbox virtual
// keyboard: a centre QWERTY grid flanked by two columns of command keys that
// span multiple rows, with controller badges drawn on the keys themselves.
//
//     [ #+= LT ] [ 1 2 3 4 5 6 7 8 9 0 ] [ DEL  X  ]
//     [  <  LB ] [ q w e r t y u i o p ] [  >  RB  ]
//     [        ] [ a s d f g h j k l ' ] [        ]
//     [  ^     ] [ z x c v b n m , . ? ] [  ->  ≡  ]
//     [        ] [       SPACE   Y     ] [        ]
//
// The HOST owns the string being edited — this component only reports edits
// back — so it can drop into places with different state models (a live
// filter, a search query, a settings field) without any of them changing how
// they store their text.
//
//   VirtualKeyboard {
//       title: "Filter Library"
//       text: root.nameFilter                 // current value in
//       showTextField: false                  // host already draws its own
//       masked: false                         // true = show bullets (API keys)
//       allowClipboard: false                 // true = show COPY / PASTE
//       onTextEdited:  root.nameFilter = newText
//       onAccepted:    root.applyFilter()
//       onCancelled:   root.closeKeyboard()
//   }
//
// Controls: A type · X delete · Y space · Menu accept · B close ·
//           LB/RB move the caret · LT change page.
//
// Suggestions (optional): a host that sets `suggestions` gets the console's
// strip of words above the keys. Up from the top row of keys moves into it,
// Left/Right pick, A emits suggestionPicked(word), Down goes back to the
// keys; a tap picks too. (The console moves it with the right stick, which
// Pegasus doesn't pass to themes.)
// Focus: give this item focus; it handles all navigation internally.

import QtQuick 2.15
import "../utils.js" as Utils

FocusScope {
id: root

    // ── Host interface ────────────────────────────────────────────────────
    property string title: ""
    property var suggestions: []
    property bool inSuggest: false
    property int suggestIndex: 0
    signal suggestionPicked(string word)
    onSuggestionsChanged: {
        if (!suggestions || suggestions.length === 0) inSuggest = false;
        suggestIndex = Math.min(suggestIndex, Math.max(0, (suggestions || []).length - 1));
    }
    property string text: ""
    property bool masked: false
    property bool allowClipboard: false
    // Hosts that already draw their own title + query box (the RA search
    // overlay does) should set this false so the field isn't drawn twice.
    property bool showTextField: true

    // On the real Xbox keyboard Y is the spacebar and Menu submits. Pegasus
    // exposes no Menu binding (only accept/cancel/details/filters/pages), so
    // the submit key has no shortcut by default — it's reached by navigating
    // to it. Set this true to put Y on submit instead, matching how the old
    // inline keyboards in this theme behaved. The badges follow the setting,
    // so a drawn badge always corresponds to a button that actually works.
    property bool submitOnY: false

    // Emitted on every character change; the host assigns this to its own
    // property. (Not a two-way binding, so a host can filter/transform.)
    signal textEdited(string newText)
    signal accepted()
    signal cancelled()

    // ── Sizing — proportions taken from the Xbox keyboard ─────────────────
    // Reference: 148px key pitch, 110px row pitch, 242px side columns.
    property real keyW: vpx(58)
    property real keyH: vpx(44)
    property real keyGap: vpx(5)
    readonly property real sideW: keyW * 1.6
    readonly property real gridW: (keyW * 10) + (keyGap * 9)
    readonly property real panelW: gridW + (keyGap * 2) + (sideW * 2)

    // Backing panel behind the keyboard. Hosts can override or switch it off
    // with panelOpacity: 0.
    property real  panelPad:     vpx(18)
    // Light on the Light background, as Xbox's keyboard is (theme menuPal).
    property color panelColor:   menuPal.light ? "#E8E8E8" : "#0D0D0D"
    readonly property color ink: menuPal.ink
    // The glyphs are white SVGs; Light uses their dark twins (*_dark.svg).
    // Listed so tools/assetcheck.py sees the twins are used.
    readonly property var darkIcons: ["kb_badge_lt_dark", "kb_chev_left_dark", "kb_badge_lb_dark", "kb_shift_dark",
        "kb_badge_l3_dark", "kb_space_dark", "kb_backspace_dark", "kb_chev_right_dark", "kb_badge_rb_dark",
        "kb_enter_dark", "kb_badge_start_dark"]
    function kbIcon(n) { return "../assets/images/" + n + (menuPal.light ? "_dark" : "") + ".svg"; }
    property real  panelOpacity: 0.94

    // Include the backing panel's padding, so a host that sizes or anchors to
    // this item doesn't clip the panel's edges.
    implicitWidth: panelW + (panelOpacity > 0 ? panelPad * 2 : 0)
    implicitHeight: layout.height + (panelOpacity > 0 ? panelPad * 2 : 0)

    // ── Caret ─────────────────────────────────────────────────────────────
    // Insertion point within `text`. LB / RB (and the < > keys) move it, so
    // characters land mid-string like the real Xbox keyboard rather than
    // always appending.
    property int caret: 0
    onTextChanged: if (caret > text.length) caret = text.length
    // Build 264: the keyboard opens with the caret after the text that is
    // already there (it started at 0, so typing went in front of it). Twice
    // over, for the two ways it is used: built on demand (a Loader: the text
    // is bound by the time this completes) and kept and given focus (Settings,
    // library search). An empty field is 0 either way, as before.
    Component.onCompleted: caret = text.length
    onActiveFocusChanged: if (activeFocus) caret = text.length

    // ── Pages ─────────────────────────────────────────────────────────────
    // The LT key cycles letters -> symbols -> accents. Xbox itself only has
    // two pages; the accent page is kept from the previous keyboard so the
    // theme doesn't lose characters it already supported.
    property int page: 0        // 0 letters, 1 symbols, 2 accents
    property bool shifted: false

    readonly property var letterRows: [
        ["1","2","3","4","5","6","7","8","9","0"],
        ["q","w","e","r","t","y","u","i","o","p"],
        ["a","s","d","f","g","h","j","k","l","'"],
        ["z","x","c","v","b","n","m",",",".","?"]
    ]
    readonly property var symbolRows: [
        ["1","2","3","4","5","6","7","8","9","0"],
        ["!","@","#","$","%","^","&","*","(",")"],
        ["-","_","=","+","[","]","{","}","\\","|"],
        [";",":","\"","/","<",">","~","`","€","£"]
    ]
    readonly property var accentRows: [
        ["à","á","â","ã","ä","å","æ","ç","è","é"],
        ["ê","ë","ì","í","î","ï","ñ","ò","ó","ô"],
        ["õ","ö","ø","ù","ú","û","ü","ý","ÿ","ß"],
        ["œ","¢","£","¥","™","©","®","°","¡","¿"]
    ]
    readonly property var rows:
        (page === 1) ? symbolRows : (page === 2 ? accentRows : letterRows)

    // Label on the page key — shows what the NEXT press switches to, the way
    // Xbox flips between "#+=" and "ABC".
    readonly property string pageLabel:
        (page === 0) ? "#+=" : (page === 1 ? "áé" : "ABC")

    // ── Grid addressing ───────────────────────────────────────────────────
    // col -1 = left command column, 0..9 = centre grid, 10 = right column.
    // row 0..3 = character rows, 4 = spacebar, 5 = clipboard strip.
    readonly property bool hasClipRow: allowClipboard
    readonly property int clipRow: 5

    property int row: 1
    property int col: 0

    // The side columns hold three cells each; the middle and bottom ones span
    // two grid rows, so navigation collapses them to a single stop.
    function sideSlot(r) { return (r <= 0) ? 0 : (r <= 2 ? 1 : 2); }
    function slotRow(s)  { return (s === 0) ? 0 : (s === 1 ? 1 : 3); }

    function keyAt(r, c) {
        if (c === -1) {
            var sl = sideSlot(r);
            return (sl === 0) ? "CMD_PAGE" : (sl === 1 ? "CMD_LEFT" : "CMD_SHIFT");
        }
        if (c === 10) {
            var sr = sideSlot(r);
            return (sr === 0) ? "CMD_DEL" : (sr === 1 ? "CMD_RIGHT" : "CMD_ENTER");
        }
        if (r === clipRow) return (c === 0) ? "CMD_COPY" : "CMD_PASTE";
        if (r === 4)       return "CMD_SPACE";
        return rows[r][c];
    }

    // Highlight tests, one per region of the layout.
    function selCentre(r, c) { return !inSuggest && row === r && col === c; }
    function selSpace()      { return !inSuggest && row === 4 && col >= 0 && col <= 9; }
    function selSide(left, slot) {
        return !inSuggest && col === (left ? -1 : 10) && sideSlot(row) === slot;
    }
    function selClip(c) { return !inSuggest && row === clipRow && col === c; }
    readonly property bool hasSuggestions: !!suggestions && suggestions.length > 0

    function pickSuggestion(i) {
        if (!hasSuggestions || i < 0 || i >= suggestions.length) return;
        playAccept();
        inSuggest = false;
        suggestionPicked(suggestions[i]);
        caret = suggestions[i].length;        // the host sets the text: caret to its end
    }

    // ── Editing ───────────────────────────────────────────────────────────
    // Both of these compute the caret's ABSOLUTE target before emitting, then
    // assign it afterwards. Relative moves (caret++ / caret--) were unsafe:
    // textEdited updates the host, the host's binding writes `text` back, and
    // onTextChanged clamps the caret to the new length — so a backspace
    // clamped 5 -> 4 and then decremented again to 3, deleting one character
    // too far left. Assigning an absolute value is immune to that clamp.
    function insert(str) {
        var t = root.text;
        var target = caret + str.length;
        textEdited(t.slice(0, caret) + str + t.slice(caret));
        caret = Math.min(target, root.text.length);
    }
    function backspace() {
        if (caret <= 0) return;
        var t = root.text;
        var target = caret - 1;
        textEdited(t.slice(0, caret - 1) + t.slice(caret));
        caret = Math.max(0, Math.min(target, root.text.length));
    }
    function caretLeft()  { if (caret > 0) caret--; }
    function caretRight() { if (caret < root.text.length) caret++; }

    // Real system clipboard. A zero-size TextInput is the only way to reach
    // Android's clipboard from QML — an internal string would not let the user
    // paste an API key copied from a browser, which is the whole point here.
    TextInput {
        id: clipProxy
        width: 0; height: 0; opacity: 0
        activeFocusOnPress: false
    }
    function doCopy() {
        clipProxy.text = root.text;
        clipProxy.selectAll();
        clipProxy.copy();
        clipProxy.deselect();
    }
    function doPaste() {
        clipProxy.text = "";
        clipProxy.paste();
        if (clipProxy.text.length > 0) insert(clipProxy.text);
    }

    // Every key action funnels through here, whether it arrived from the A
    // button or a tap, so this is the one place sound effects belong.
    function press(k) {
        if (k === "CMD_PAGE")  { playToggle(); page = (page + 1) % 3; return; }
        if (k === "CMD_LEFT")  { playNav();    caretLeft(); return; }
        if (k === "CMD_RIGHT") { playNav();    caretRight(); return; }
        if (k === "CMD_SHIFT") { playToggle(); shifted = !shifted; return; }
        if (k === "CMD_DEL")   { playBack();   backspace(); return; }
        if (k === "CMD_ENTER") { playAccept(); accepted(); return; }
        if (k === "CMD_SPACE") { playAccept(); insert(" "); return; }
        if (k === "CMD_COPY")  { playToggle(); doCopy(); return; }
        if (k === "CMD_PASTE") { playToggle(); doPaste(); return; }
        // Shift is a one-shot, the way on-screen keyboards normally behave.
        playAccept();
        insert(shifted ? k.toUpperCase() : k);
        if (shifted) shifted = false;
    }

    // ── Styling ───────────────────────────────────────────────────────────
    // Xbox keyboard palette: flat dark-grey keys, a lighter grey for the
    // focused key, and a mid-grey for the surrounding command keys (shift,
    // space, backspace, enter). Solid rather than translucent so the color
    // stays constant whatever screen the keyboard is opened over.
    readonly property color keyFill:    menuPal.light ? "#FFFFFF" : "#2B2B2B"   // letter/number keys
    readonly property color keyFillSel: menuPal.light ? "#BDBDBD" : "#6E6E6E"   // focused key
    readonly property color keyFillCmd: menuPal.light ? "#DCDCDC" : "#3F3F3F"   // command keys around the letters
    readonly property color badgeGrey: menuPal.light ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(1, 1, 1, 0.55)
    // X and Y are drawn with the help prompts' own button images
    // (Utils.processButtonArt), so they follow the controller layout setting.

    // ── Drawn glyphs ──────────────────────────────────────────────────────
    // The chevrons, arrows, space mark and button badges are SVG assets in
    // assets/images/ rather than font characters or Canvas drawings. Font
    // characters for these come out short, thick and baseline-aligned (and
    // U+232B is missing outright, which is why backspace showed as a blank),
    // while Canvas items were not rendering here at all. Image + SVG renders
    // reliably and scales cleanly with UI Scale.

    // ── Backing panel ─────────────────────────────────────────────────────
    // Sits behind everything below, sized to the layout with a margin, so the
    // keyboard reads against a flat surface instead of whatever is on screen.
    // Drawn first, so it is underneath without needing z-order.
    Rectangle {
    id: kbPanel

        anchors.centerIn: layout
        width:  layout.width  + root.panelPad * 2
        height: layout.height + root.panelPad * 2
        radius: vpx(8)
        color: root.panelColor
        opacity: root.panelOpacity
        visible: root.panelOpacity > 0
        border.width: vpx(1)
        border.color: menuPal.edge
    }

    Column {
    id: layout

        anchors.horizontalCenter: parent.horizontalCenter
        spacing: vpx(10)

        // Title + current text. Hosts that draw their own set showTextField
        // false (and leave title empty) so nothing is duplicated.
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: vpx(6)
            visible: root.showTextField || root.title !== ""

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.title
                visible: root.title !== ""
                color: root.ink
                font.family: titleFont.name
                font.pixelSize: fpx(22)
                font.bold: true
            }

            Rectangle {
            id: fieldBox
                // What's typed can be longer than the field (a webhook URL,
                // as dots): the field clips, and the text slides left so the
                // caret is always in view.
                clip: true

                width: root.panelW
                height: vpx(46)
                visible: root.showTextField
                radius: vpx(4)
                color: menuPal.light ? "#FFFFFF" : "#1C1C1C"
                border.width: vpx(2)
                border.color: theme.accent

                readonly property string shown:
                    root.masked ? "\u2022".repeat(root.text.length) : root.text

                // How far the text has slid left to keep the caret inside.
                readonly property real shift: Math.max(0, caretMetrics.width - (width - vpx(28)))
                Text {
                id: fieldText
                    x: vpx(12) - fieldBox.shift
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.text === "" ? "Type to search..." : fieldBox.shown
                    color: root.text === "" ? menuPal.dim : root.ink
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(20)
                }
                // Caret sits at the insertion point, not the end of the string.
                // TextMetrics is not an Item, so it refers to fieldBox by id.
                TextMetrics {
                    id: caretMetrics
                    font.family: subtitleFont.name
                    font.pixelSize: fpx(20)
                    // TextMetrics ignores TRAILING whitespace, so "Mario " and
                    // "Mario" measured the same and the caret appeared not to
                    // move when space was pressed. Swap trailing spaces for a
                    // glyph of comparable width purely for measurement — the
                    // visible field still shows the real string.
                    text: {
                        var upto = fieldBox.shown.slice(0, root.caret);
                        var trimmed = upto.replace(/ +$/, "");
                        var spaces = upto.length - trimmed.length;
                        return trimmed + "n".repeat(spaces);
                    }
                }
                Rectangle {
                    width: vpx(2)
                    height: fieldBox.height * 0.55
                    color: theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                    x: vpx(12) + caretMetrics.width - fieldBox.shift
                    visible: root.text !== ""
                }
                // The field's own padding, kept clear of text that has slid
                // under it (left) or runs on past it (right).
                Rectangle { visible: fieldBox.shift > 0; x: vpx(2); y: vpx(2); width: vpx(8); height: parent.height - vpx(4); color: fieldBox.color }
                Rectangle { visible: fieldText.x + fieldText.implicitWidth > fieldBox.width - vpx(10); x: parent.width - vpx(10); y: vpx(2); width: vpx(8); height: parent.height - vpx(4); color: fieldBox.color }
            }
        }

        // ── Suggestions: the black strip above the keys ──────────────────
        Item {
            visible: root.hasSuggestions
            width: root.panelW; height: vpx(40)
            clip: true                              // as many as fit; the rest are cut off
            Row {
                anchors { left: parent.left; leftMargin: vpx(8); verticalCenter: parent.verticalCenter }
                spacing: vpx(6)
                Repeater {
                    model: root.suggestions
                    delegate: Rectangle {
                        readonly property bool hot: root.inSuggest && index === root.suggestIndex
                        width: Math.min(sgText.implicitWidth, vpx(190)) + vpx(24); height: vpx(36)
                        radius: vpx(4)
                        color: hot ? root.keyFillSel : "transparent"
                        border.color: theme.accent
                        border.width: hot ? vpx(3) : 0
                        Text {
                        id: sgText
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, vpx(190))
                            elide: Text.ElideRight
                            text: modelData
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(18)
                        }
                        TapHandler { onTapped: root.pickSuggestion(index) }
                    }
                }
            }
        }

        // ── Keyboard block ────────────────────────────────────────────────
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.keyGap

            // Left command column
            Column {
                spacing: root.keyGap

                // #+= page switch (LT)
                Rectangle {
                    width: root.sideW; height: root.keyH
                    radius: vpx(6)
                    color: root.selSide(true, 0) ? root.keyFillSel : root.keyFillCmd
                    border.color: theme.accent
                    border.width: root.selSide(true, 0) ? vpx(3) : 0
                    Row {
                        anchors.centerIn: parent
                        spacing: vpx(7)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.pageLabel
                            color: root.ink
                            font.family: subtitleFont.name
                            font.pixelSize: fpx(17)
                            font.bold: true
                        }
                        // LT — the trigger silhouette: straight top edge, a
                        // shoulder bulging right, and an S-curved left side.
                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(23); height: vpx(25)
                            Image {
                                anchors.fill: parent
                                source: root.kbIcon("kb_badge_lt")
                                sourceSize { width: Math.round(parent.width * 2); height: Math.round(parent.height * 2) }
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.col = -1; root.row = 0; root.press("CMD_PAGE"); }
                    }
                }

                // Caret left (LB) — spans the q and a rows
                Rectangle {
                    width: root.sideW; height: (root.keyH * 2) + root.keyGap
                    radius: vpx(6)
                    color: root.selSide(true, 1) ? root.keyFillSel : root.keyFillCmd
                    border.color: theme.accent
                    border.width: root.selSide(true, 1) ? vpx(3) : 0
                    Column {
                        anchors.centerIn: parent
                        spacing: vpx(6)
                        // Chevron drawn rather than typed: the guillemet glyph
                        // is short, thick and centred on the text baseline,
                        // where the Xbox mark is a tall thin stroke with a
                        // sharp mitred point.
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: vpx(18); height: vpx(32)
                            source: root.kbIcon("kb_chev_left")
                            sourceSize { width: Math.round(vpx(18) * 2); height: Math.round(vpx(32) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: vpx(31); height: vpx(22)
                            Image {
                                anchors.fill: parent
                                source: root.kbIcon("kb_badge_lb")
                                sourceSize { width: Math.round(parent.width * 2); height: Math.round(parent.height * 2) }
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.col = -1; root.row = 1; root.press("CMD_LEFT"); }
                    }
                }

                // Shift — spans the z and space rows
                Rectangle {
                    width: root.sideW; height: (root.keyH * 2) + root.keyGap
                    radius: vpx(6)
                    color: root.selSide(true, 2) ? root.keyFillSel
                           : (root.shifted ? (menuPal.light ? "#A8A8A8" : "#5A5A5A") : root.keyFillCmd)
                    border.color: theme.accent
                    border.width: root.selSide(true, 2) ? vpx(3) : 0
                    Column {
                        anchors.centerIn: parent
                        spacing: vpx(4)
                        // Open-headed arrow, drawn so the head is two straight
                        // strokes meeting in a point — font arrows have a
                        // solid triangular head and a much shorter stem.
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: vpx(24); height: vpx(30)
                            source: root.kbIcon("kb_shift")
                            sourceSize { width: Math.round(vpx(24) * 2); height: Math.round(vpx(30) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            // Shift state reads from the key's own fill tint
                            // above, so the asset stays a single white glyph.
                            opacity: root.shifted ? 1.0 : 0.85
                        }
                        // L3 — the stick plate seen head-on with its two legs
                        // and a small down-facing triangle above (press the
                        // stick), as drawn on the Xbox keyboard.
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: vpx(22); height: vpx(24)
                            source: root.kbIcon("kb_badge_l3")
                            sourceSize { width: Math.round(vpx(22) * 2); height: Math.round(vpx(24) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.col = -1; root.row = 3; root.press("CMD_SHIFT"); }
                    }
                }
            }

            // Centre grid
            Column {
                spacing: root.keyGap

                Repeater {
                    model: 4
                    Row {
                        property int rowIndex: index
                        spacing: root.keyGap
                        Repeater {
                            model: 10
                            Rectangle {
                                property string key: root.rows[rowIndex][index]
                                width: root.keyW; height: root.keyH
                                radius: vpx(6)
                                color: root.selCentre(rowIndex, index) ? root.keyFillSel : root.keyFill
                                border.color: theme.accent
                                border.width: root.selCentre(rowIndex, index) ? vpx(3) : 0
                                Text {
                                    anchors.centerIn: parent
                                    text: (root.shifted && rowIndex > 0) ? key.toUpperCase() : key
                                    color: root.ink
                                    font.family: subtitleFont.name
                                    font.pixelSize: fpx(20)
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        root.row = rowIndex; root.col = index;
                                        root.press(key);
                                    }
                                }
                            }
                        }
                    }
                }

                // Spacebar
                Rectangle {
                    width: root.gridW; height: root.keyH
                    radius: vpx(6)
                    color: root.selSpace() ? root.keyFillSel : root.keyFillCmd
                    border.color: theme.accent
                    border.width: root.selSpace() ? vpx(3) : 0
                    Row {
                        anchors.centerIn: parent
                        spacing: vpx(10)
                        // Wide bottom bracket. U+2423 draws a full open box in
                        // most fonts, which is taller and boxier than the mark
                        // on the Xbox spacebar.
                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(32); height: vpx(9)
                            source: root.kbIcon("kb_space")
                            sourceSize { width: Math.round(vpx(32) * 2); height: Math.round(vpx(9) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        // Y face-button badge
                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !root.submitOnY
                            width: vpx(22); height: vpx(22)
                            source: "../assets/images/controller/" + Utils.processButtonArt("filters") + ".png"
                            sourceSize { width: hrpx(44); height: hrpx(44) }
                            smooth: true
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.row = 4; root.col = 0; root.press("CMD_SPACE"); }
                    }
                }
            }

            // Right command column
            Column {
                spacing: root.keyGap

                // Backspace (X)
                Rectangle {
                    width: root.sideW; height: root.keyH
                    radius: vpx(6)
                    color: root.selSide(false, 0) ? root.keyFillSel : root.keyFillCmd
                    border.color: theme.accent
                    border.width: root.selSide(false, 0) ? vpx(3) : 0
                    Row {
                        anchors.centerIn: parent
                        spacing: vpx(8)
                        // Backspace: pointed pentagon with an X inside. This is
                        // the glyph that was coming out blank — the font has no
                        // U+232B, and the Canvas fallback never painted.
                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(26); height: vpx(20)
                            source: root.kbIcon("kb_backspace")
                            sourceSize { width: Math.round(vpx(26) * 2); height: Math.round(vpx(20) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: vpx(22); height: vpx(22)
                            source: "../assets/images/controller/" + Utils.processButtonArt("details") + ".png"
                            sourceSize { width: hrpx(44); height: hrpx(44) }
                            smooth: true
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.col = 10; root.row = 0; root.press("CMD_DEL"); }
                    }
                }

                // Caret right (RB)
                Rectangle {
                    width: root.sideW; height: (root.keyH * 2) + root.keyGap
                    radius: vpx(6)
                    color: root.selSide(false, 1) ? root.keyFillSel : root.keyFillCmd
                    border.color: theme.accent
                    border.width: root.selSide(false, 1) ? vpx(3) : 0
                    Column {
                        anchors.centerIn: parent
                        spacing: vpx(6)
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: vpx(18); height: vpx(32)
                            source: root.kbIcon("kb_chev_right")
                            sourceSize { width: Math.round(vpx(18) * 2); height: Math.round(vpx(32) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: vpx(31); height: vpx(22)
                            Image {
                                anchors.fill: parent
                                source: root.kbIcon("kb_badge_rb")
                                sourceSize { width: Math.round(parent.width * 2); height: Math.round(parent.height * 2) }
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.col = 10; root.row = 1; root.press("CMD_RIGHT"); }
                    }
                }

                // Submit (Menu)
                Rectangle {
                    width: root.sideW; height: (root.keyH * 2) + root.keyGap
                    radius: vpx(6)
                    color: root.selSide(false, 2) ? root.keyFillSel : root.keyFillCmd
                    border.color: theme.accent
                    border.width: root.selSide(false, 2) ? vpx(3) : 0
                    Column {
                        anchors.centerIn: parent
                        spacing: vpx(6)
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: vpx(32); height: vpx(26)
                            source: root.kbIcon("kb_enter")
                            sourceSize { width: Math.round(vpx(32) * 2); height: Math.round(vpx(26) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                        // The reference puts a Menu badge here, but Pegasus has
                        // no Menu binding — so a badge is only drawn when Y is
                        // actually mapped to submit.
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: root.submitOnY
                            width: vpx(22); height: vpx(22)
                            source: "../assets/images/controller/" + Utils.processButtonArt("filters") + ".png"
                            sourceSize { width: hrpx(44); height: hrpx(44) }
                            smooth: true
                        }

                        // Start — three bars in a circle, with rounded bar ends
                        // as on the Xbox keyboard.
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: vpx(20); height: vpx(20)
                            source: root.kbIcon("kb_badge_start")
                            sourceSize { width: Math.round(vpx(20) * 2); height: Math.round(vpx(20) * 2) }
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { root.col = 10; root.row = 3; root.press("CMD_ENTER"); }
                    }
                }
            }
        }

        // ── Clipboard strip ───────────────────────────────────────────────
        // Not part of the Xbox keyboard; added below the block only when the
        // host opts in, so the layout above stays faithful.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: root.keyGap
            visible: root.hasClipRow

            Repeater {
                model: [ { t: "COPY", c: 0 }, { t: "PASTE", c: 1 } ]
                Rectangle {
                    width: (root.panelW - root.keyGap) / 2
                    height: vpx(34)
                    radius: vpx(6)
                    color: root.selClip(modelData.c) ? root.keyFillSel : root.keyFillCmd
                    border.color: theme.accent
                    border.width: root.selClip(modelData.c) ? vpx(3) : 0
                    Text {
                        anchors.centerIn: parent
                        text: modelData.t
                        color: root.ink
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(15)
                        font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.row = root.clipRow; root.col = modelData.c;
                            root.press(modelData.c === 0 ? "CMD_COPY" : "CMD_PASTE");
                        }
                    }
                }
            }
        }
    }

    // ── Navigation ────────────────────────────────────────────────────────
    // The side columns are single stops even though they span two rows, so
    // movement between regions is remapped rather than using raw indices.
    Keys.onUpPressed: {
        event.accepted = true;
        if (inSuggest) return;
        playNav();
        if (col === -1 || col === 10) {
            var s = sideSlot(row);
            if (s > 0) row = slotRow(s - 1);
            else if (hasSuggestions) inSuggest = true;
            return;
        }
        if (row === clipRow) { row = 4; return; }
        if (row > 0) row--;
        else if (hasSuggestions) inSuggest = true;       // top row: up into the suggestions
    }
    Keys.onDownPressed: {
        event.accepted = true;
        playNav();
        if (inSuggest) { inSuggest = false; return; }
        if (col === -1 || col === 10) {
            var s = sideSlot(row);
            if (s < 2) row = slotRow(s + 1);
            else if (hasClipRow) { row = clipRow; col = (col === 10) ? 1 : 0; }
            return;
        }
        if (row === clipRow) return;
        if (row < 4) { row++; return; }
        if (hasClipRow) { row = clipRow; col = Math.min(col, 1); }
    }
    Keys.onLeftPressed: {
        event.accepted = true;
        playNav();
        if (inSuggest) { if (suggestIndex > 0) suggestIndex--; return; }
        if (col === -1) return;
        if (row === clipRow) { if (col > 0) col--; return; }
        if (col === 10) { col = 9; return; }
        // The spacebar is one key, so left from anywhere on it exits the grid.
        if (row === 4 || col === 0) { col = -1; row = slotRow(sideSlot(row)); return; }
        col--;
    }
    Keys.onRightPressed: {
        event.accepted = true;
        playNav();
        if (inSuggest) { if (suggestIndex < suggestions.length - 1) suggestIndex++; return; }
        if (col === 10) return;
        if (row === clipRow) { if (col < 1) col++; return; }
        if (col === -1) { col = 0; return; }
        if (row === 4 || col === 9) { col = 10; row = slotRow(sideSlot(row)); return; }
        col++;
    }

    Keys.onPressed: {
        // ── Physical keyboard, handled FIRST ─────────────────────────────
        // Pegasus maps some letters to controller actions, so a typed "f"
        // arrived as Filters, "i" as Details, Q/E as page changes and
        // Backspace as Cancel — typing inserted spaces, deleted characters
        // and closed the keyboard. A real key press carries text (or is
        // Backspace); a gamepad button never does, so handling these before
        // anything else leaves controller behaviour untouched.
        //
        // Deliberately before the auto-repeat guard, so held keys repeat.
        if (event.key === Qt.Key_Backspace) {
            event.accepted = true;
            backspace();
            return;
        }
        if (event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 0x20
            && !(event.modifiers & Qt.ControlModifier) && !(event.modifiers & Qt.AltModifier)) {
            event.accepted = true;
            insert(event.text);
            return;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            event.accepted = true;
            if (inSuggest) { pickSuggestion(suggestIndex); return; }   // Enter on a suggestion picks it
            playAccept();
            accepted();
            return;
        }
        if (event.key === Qt.Key_Escape) {
            event.accepted = true;
            playBack();
            cancelled();
            return;
        }

        if (event.isAutoRepeat) return;

        // Raw-code buttons are checked FIRST so the event is marked accepted
        // before anything upstream reacts — Start otherwise opens Pegasus's
        // own menu while the keyboard is open.
        if (startKeys.indexOf(event.key) !== -1) {       // Start — submit
            event.accepted = true;
            playAccept();
            accepted();
            return;
        }
        if (shiftKeys.indexOf(event.key) !== -1) {       // L3 — shift
            event.accepted = true;
            playToggle();
            shifted = !shifted;
            return;
        }

        if (api.keys.isAccept(event)) {                  // A — press the key
            event.accepted = true;
            if (inSuggest) { pickSuggestion(suggestIndex); return; }
            press(keyAt(row, col));
            return;
        }
        if (api.keys.isDetails(event)) {                 // X — backspace
            event.accepted = true;
            playBack();
            backspace();
            return;
        }
        if (api.keys.isFilters(event)) {                 // Y — space or submit
            event.accepted = true;
            playAccept();
            if (submitOnY) accepted();
            else insert(" ");
            return;
        }
        if (api.keys.isPrevPage(event)) {                // LB — caret left
            event.accepted = true;
            playNav();
            caretLeft();
            return;
        }
        if (api.keys.isNextPage(event)) {                // RB — caret right
            event.accepted = true;
            playNav();
            caretRight();
            return;
        }
        if (api.keys.isCancel(event)) {                  // B — close
            event.accepted = true;
            playBack();
            cancelled();
            return;
        }

        // ── Triggers / Start / stick-click ───────────────────────────────
        // Pegasus only exposes eight key predicates (accept, cancel, details,
        // filters, prev/nextPage, page up/down) — there is nothing for Start
        // or the stick clicks. LT/RT normally arrive as page up/down, so those
        // are safe; Start and L3 have to be matched on raw key codes, which is
        // why they're listed below and easy to adjust if a pad differs.
        if (api.keys.isPageUp(event) || api.keys.isPageDown(event)) {   // LT / RT
            event.accepted = true;
            press("CMD_PAGE");                          // cycle ABC -> #+= -> áé
            return;
        }
        // Nothing matched. Start and the stick clicks aren't exposed by
        // api.keys, so their raw codes have to be discovered per device —
        // press the button and read the code out of lastrun.log, then add it
        // to startKeys / shiftKeys above.
        if (logUnhandledKeys)
            console.log("[VirtualKeyboard] unhandled key code:", event.key);
    }

    // Flip to false once the codes are filled in.
    property bool logUnhandledKeys: false

    // Raw key codes, since api.keys has no predicate for these. Qt maps the
    // gamepad's Start to Return/Enter and the stick clicks into the gamepad
    // key range; extra codes are listed so a pad that reports differently
    // still works. Add to these arrays if a controller isn't picked up.
    // Captured from the device log (Pegasus forwards gamepad buttons in the
    // 0x100000-- range). Keyboard equivalents kept for desktop testing.
    // Confirmed on device: 1048587 = Start, 1048582 = left stick click.
    readonly property var startKeys: [ 1048587, Qt.Key_Return, Qt.Key_Enter ]   // Start -> submit
    readonly property var shiftKeys: [ 1048582, Qt.Key_Shift ]                  // L3    -> shift
}
