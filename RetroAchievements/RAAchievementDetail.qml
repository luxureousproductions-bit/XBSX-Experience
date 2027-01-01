// XBSX-Experience – RAAchievementDetail.qml
// A on an achievement: the single achievement view, laid out as the Xbox's
// (measured from the console at 1920x1080): one card, 80 to 1840 across and
// 197 to 883 down, over the page it was opened from, dimmed.
// One piece, like a bigger Progress list tile: art left, details right, no
// gap, the outer corners rounded with the list tile's radius.
//   art     the card's left, a 16:9 panel, drawn as the list tile draws it.
//           Xbox One/Series art fills it, crisp. An RA badge, a Steam icon
//           or an Xbox 360 tile is a small square: whole, as tall as the
//           card, in the middle of a panel of its own edge colour, with the
//           list tile's soft blend at its sides.
//   details the card's right 28%, a panel whose column scrolls with the
//           focus: the game's icon and title; the achievement's name with
//           its points (G / P) and the diamond for a Very or Ultra Rare
//           one; the description; "X% of gamers unlocked this"; RA's type
//           (missable ...); the lock and 0%, or "Unlocked on <date>"; a
//           divider; "Required for Mythic Achievement" when it counts
//           toward Mythic; then the actions as plain rows: Launch game /
//           Find in your library (a Steam / Xbox game you have no copy
//           of: Play with streaming, when this device has a streaming app,
//           else Not in your library), Change match, Achievement tracker,
//           Search for help. Opened from a friend's unlock, and on that
//           achievement: "<friend> unlocked this <time> ago" under the
//           unlock line, and a last action, "<friend>'s recent
//           achievements" (back to Social's feed, only theirs).
//   side    put away until asked for, and only by its action row and A.
//   panel   Achievement tracker: the game's rings, Mythic card and
//           achievement list. Search for help: Tips from players. Either
//           slides the whole card left (its art off the edge) and the panel
//           in at the right, the focus in the panel. Left moves the focus
//           back to the card, Right into the panel again; the panel stays
//           out until B. LB/RB step through the achievements either way.
//
// Tips from players (RetroAchievements achievements, on Pegasus X): the
// achievement's comments on RA (cheevosData.loadTips: asked for when the
// achievement is shown here, 20 at a time, kept an hour; RA's own "Server"
// log entries left out), newest first, Load more at the end. X asks again,
// skipping the cache, with the tips panel focused only. An Xbox or Steam
// achievement, stock Pegasus: no Search for help action.
//
// Keys: Up/Down move through the actions, or the side panel's list when
// the focus is in it; Left / Right move the focus between the card and a
// panel that is out; LB/RB previous / next achievement; A does the action
// (Load more on that row of the tips); X refreshes the tips (tips panel
// focused); B puts the panel away, then closes the view.
// Icons: Fluent UI System Icons (assets/images/fluent, MIT).

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../Global"
import "raEmblems.js" as Emb

FocusScope {
id: pop

    anchors.fill: parent
    visible: false
    z: 100

    property var host: null                    // RAProgressTab
    readonly property var list: host ? host.displayList : []
    readonly property int index: host ? host.currentIndex : 0
    readonly property var ach: (index >= 0 && index < list.length) ? list[index] : null
    readonly property bool earned: ach !== null && ach.DateEarned > 0
    readonly property var tier: cheevosData.rarityTier(ach ? ach.Rarity : 0)
    readonly property bool rare: tier.rank >= 3          // Very / Ultra Rare: the diamond
    property bool inList: false                // the side panel is out, showing the tracker
    property int button: 0                     // 0 Launch / Find, 1 Change match
    readonly property bool steam: host !== null && host.isSteam      // a Steam game: no points, no RA match
    readonly property bool xbox: host !== null && host.isXbox        // an Xbox title: Gamerscore (G), no RA match
    readonly property bool ext: steam || xbox
    readonly property bool canChange: host !== null && !ext && (host.localGame !== null || host.raFromDetailsGame !== null)

    // ── Tips from players ────────────────────────────────────────────────
    readonly property string achId: ach && !ext && ach.ID ? String(ach.ID) : ""
    readonly property bool tipsAllowed: pgx && achId !== ""            // RA achievements, Pegasus X
    readonly property var tips: tipsAllowed ? cheevosData.tipsFor(achId) : null
    readonly property var tipItems: tips && tips.ok ? tips.items : []
    readonly property bool tipsOn: tipItems.length > 0                 // the section exists
    readonly property bool tipsMore: tipsOn && tips.items.length < tips.total
    readonly property int tipRows: tipItems.length + (tipsMore ? 1 : 0)
    // Opened from a friend's unlock (Social's feed, a game's Feed tab), and
    // on that achievement: the feed's entry { user, ms, ... }, else null.
    // It adds one line ("<friend> unlocked this 5h ago", from the entry: no
    // request) and one action ("<friend>'s recent achievements"). Your own
    // unlock in the feed opens the view too, without either.
    readonly property var friend: host && host.friendUnlock && !host.friendUnlock.self && ach !== null && host.friendMatches(ach) ? host.friendUnlock : null
    // The actions, in order: the two the view always had, then the two that
    // bring the side panel out (the tracker; the tips, as the console's
    // "Search for help": RA achievements on Pegasus X), then the friend's.
    // Build 397: picking a match by hand (Change match; Find in your library
    // for an RA game you have no copy of) is Pegasus X only: on stock
    // Pegasus neither row is there, and the rows below move up.
    readonly property var actions: {
        var a = [];
        if (host && (host.localGame || ext || platform.onPegasusX)) a.push("main");
        if (canChange && platform.onPegasusX) a.push("match");
        a.push("tracker");
        if (tipsAllowed) a.push("help");
        if (friend) a.push("friend");
        return a;
    }
    readonly property int buttonCount: actions.length
    readonly property bool sideOut: inList || showTips     // the side panel is out: the card is slid left
    property bool showTips: false              // the side panel is out, showing the tips
    // Where the focus is: false = the card's actions, true = the side panel
    // (only while it is out). Left / Right move it; the panel stays out.
    property bool panelFocus: false
    onSideOutChanged: if (!sideOut) panelFocus = false
    // (for the host's button hints: changes whenever they should)
    readonly property string helpState: (sideOut ? "o" : "c") + (panelFocus ? "p" : "k") + (showTips ? "t" : "")
                                        + (panelFocus && showTips && tipsMore && tipIndex >= tipItems.length ? "m" : "")
                                        + (tips && tips.busy ? "b" : "")
    property int tipIndex: 0                   // the tip (or Load more, last) you're on
    onAchIdChanged: { tipIndex = 0; if (achId === "") showTips = false; tipTimer.restart(); }
    onButtonCountChanged: if (button >= buttonCount) button = buttonCount - 1
    // (a moment after you land on an achievement, so stepping through a
    // list with LB/RB doesn't ask for every one on the way)
    Timer { id: tipTimer; interval: 350; onTriggered: if (pop.visible && pop.tipsAllowed) cheevosData.loadTips(pop.achId, false, false) }
    // X, and only with the tips panel out and focused: nothing is asked for
    // again behind your back from anywhere else in the view.
    readonly property bool canRefresh: tipsAllowed && showTips && panelFocus
    function refreshTips() { if (canRefresh) { cheevosData.loadTips(achId, false, true); playAccept(); } }
    function tipDate(ms) { return ms > 0 ? Qt.formatDate(new Date(ms), "d MMM yyyy") : ""; }

    // Counts toward the game's Mythic: RA's core set (not a subset, not
    // unofficial); every Steam achievement; every Xbox one (the theme can't
    // tell Xbox DLC achievements apart yet).
    readonly property bool forMythic: ach !== null && (ext || !ach.Set)

    signal closed()

    readonly property color cardColor:  whiteBackground ? "#f4f4f4" : "#262626"
    readonly property color panelColor: whiteBackground ? "#ffffff" : "#2b2b2b"
    readonly property color trackColor: whiteBackground ? "#d6d6d6" : "#4a4a4a"
    readonly property color fillColor:  host ? host.light(host.cAccent, whiteBackground ? 0 : 0.2) : "white"

    function open(quiet) {
        inList = false; button = 0; showTips = false; panelFocus = false; tipIndex = 0;
        visible = true;
        forceActiveFocus();
        tracker.positionViewAtIndex(index, ListView.Center);
        tipTimer.restart();
        if (quiet !== true) playAccept();
    }
    function close() { visible = false; playBack(); closed(); }
    function step(d) {
        var i = index + d;
        if (i < 0 || i >= list.length) return;
        host.friendHeld = false;          // (you moved off the friend's achievement yourself)
        host.currentIndex = i;
        playNav();
    }
    // B: the side panel away first (the card slides back, the focus on the
    // action that opened it), then the view.
    function back() {
        if (!sideOut) { close(); return; }
        var i = actions.indexOf(showTips ? "help" : "tracker");
        inList = false; showTips = false; panelFocus = false;
        if (i >= 0) button = i;
        playBack();
    }
    function press() {
        if (panelFocus) {
            // In the panel: A is Load more on that row of the tips; nothing else.
            if (showTips && tipsMore && tipIndex >= tipItems.length) { cheevosData.loadTips(achId, true, false); playAccept(); }
            return;
        }
        // On the card. The two panel actions bring their panel out (in
        // place of the other one, if that is out) and put the focus in it.
        var act = actions[button];
        if (act === "tracker") { showTips = false; inList = true; panelFocus = true; tracker.positionViewAtIndex(index, ListView.Center); playAccept(); }
        else if (act === "help") { inList = false; if (!showTips) tipIndex = 0; showTips = true; panelFocus = true; playAccept(); }
        else if (act === "match") { visible = false; closed(); host.changeMatch(); }
        else if (act === "friend") { playAccept(); visible = false; closed(); host.friendRecent(); }
        else if (host.localGame) { host.launchOwnGame(); }
        // No copy of a Steam / Xbox game, and a streaming app on this device:
        // the pop-up of those apps, over this view (B there comes back here).
        else if (ext && host.canStream) { host.openStreamMenu(); }
        else { visible = false; closed(); host.launchOrFind(); }
    }
    function typeText(a) {
        if (!a) return "";
        var t = a.Type === "progression" ? "Progression  ·  needed to beat the game"
              : a.Type === "win_condition" ? "Win condition  ·  beats the game"
              : a.Type === "missable" ? "Missable  ·  can be missed for good" : "";
        var set = a.Set === "Unofficial" ? "Unofficial" : (a.Set ? a.Set + " subset" : "");
        return t !== "" && set !== "" ? t + "  ·  " + set : (t || set);
    }

    // ── The page: plain and dark, as the console's (no blurred backdrop) ──
    // ── Over the page it was opened from: that page stays where it is,
    // behind a dark see-through layer, so this reads as a panel on top ───
    Rectangle { anchors.fill: parent; color: "black"; opacity: 0.72 }
    MouseArea { anchors.fill: parent; onClicked: pop.close() }

    // ── The card: the art and the details, one piece ─────────────────────
    // Measured from the console at 1920x1080: the card runs from 80 to 1840
    // across and 197 to 883 down; its details panel is the right 538.
    // With the tracker out the whole card slides left, off the edge, until
    // its details panel sits beside the tracker (where the card was before
    // build 236); the art keeps to the part of its panel still on screen.
    readonly property bool tile360: !!pop.ach && pop.ach.Source === "xbox" && pop.ach.BadgeName === "x360tile"
    readonly property bool xboxArt: !!pop.ach && pop.ach.Source === "xbox" && pop.ach.BadgeName !== "x360tile"
    readonly property string artUrl: !pop.ach ? ""
        : pop.ach.Source === "steam" || pop.ach.Source === "xbox" ? (pop.earned ? pop.ach.Icon : pop.ach.IconLocked)
        : pop.ach.BadgeName ? "https://media.retroachievements.org/Badge/" + pop.ach.BadgeName + (pop.earned ? "" : "_lock") + ".png" : ""
    Item {
    id: card
        readonly property real detW: Math.round(pop.width * 0.28)
        readonly property real homeX: Math.round(pop.width * 0.042)
        // One card, as a Progress list tile is: art on the left, details on
        // the right, no gap; its outer corners rounded with the list tile's
        // radius, the seam straight.
        readonly property real corner: vpx(4)
        readonly property real artW: width - detW
        // Side panel out: the whole card slides left, the art's left part
        // off the screen's edge. Its details end where the old card's did,
        // or a little further right when that is what it takes to leave a
        // full-height square of the art on screen for a badge (never into
        // the side panel).
        readonly property real awayRight: Math.max(Math.round(pop.width * 0.622),
                                                   Math.min(height + detW, Math.round(pop.width * 0.657) - vpx(8)))
        readonly property real awayX: awayRight - width
        x: pop.sideOut ? awayX : homeX
        Behavior on x { NumberAnimation { id: slide; duration: animMs(200); easing.type: Easing.OutCubic } }
        y: Math.round(pop.height * 0.182)
        width: Math.round(pop.width * 0.916); height: Math.round(pop.height * 0.636)

        // ── Left: the achievement's art ──────────────────────────────────
        // Drawn as the Progress list tile draws it (RAProgressTab's card),
        // only bigger. It never changes size: it slides with the card. Its
        // left corners are rounded; on the right it reaches a little under
        // the details panel, so the seam is straight and has no gap. Nothing
        // is clipped by a rectangle, so no square corner shows mid-slide.
        Item {
        id: artPanel
            width: card.artW; height: parent.height
            // A small square picture (RA badge, Steam icon, Xbox 360 tile).
            readonly property bool square: !pop.xboxArt
            // Its own edge colour (ArtColors, in AchievementsView; the card's
            // colour until that is known), as the list tile's panel.
            readonly property string sampled: square && pop.visible && pop.artUrl !== "" && typeof artColors !== "undefined"
                                              ? (artColors.version, artColors.colorOf(pop.artUrl, false)) : ""
            readonly property color fill: sampled !== "" ? sampled : pop.cardColor
            // How much of it is off the screen's left edge (the card slid).
            readonly property real off: Math.max(0, -card.x)
            MouseArea { anchors.fill: parent }

            Image {
            id: artSrc
                source: pop.visible ? pop.artUrl : ""
                visible: pop.xboxArt && wideArt.failed            // decoder for RoundedArt (shown itself only if the shader didn't compile)
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: pop.ext                  // crisp pixels, as RA draws them; Steam's icons and Xbox's art are pictures (the list tile's rule)
                sourceSize: pop.xboxArt ? Qt.size(decodePxFor(card.artW), decodePxFor(card.height)) : Qt.size(hrpx(64), hrpx(64))
            }
            // Square badge: the panel in its edge colour, the badge whole
            // and square in the middle, as tall as the card (top edge to
            // bottom edge), a short soft blend at its sides (the list
            // tile's: an eighth of the badge). With the card slid left the
            // badge keeps to the middle of the part still on screen, so it
            // is never cut; on a screen too narrow to leave a full-height
            // square there, it is as large as that part allows.
            Rectangle {                          // (also what shows while wide art loads)
                width: parent.width + card.corner; height: parent.height
                radius: card.corner
                color: artPanel.fill
            }
            Item {
                visible: artPanel.square && artSrc.status === Image.Ready
                readonly property real side: Math.min(card.height, card.artW - artPanel.off)
                width: side; height: side
                x: artPanel.off + (card.artW - artPanel.off - side) / 2
                y: (parent.height - side) / 2
                RoundedArt { anchors.fill: parent; source: artSrc; radius: 0 }
                Rectangle {
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    width: Math.ceil(parent.width / 8) + 1
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: artPanel.fill }
                        GradientStop { position: 1.0; color: Qt.rgba(artPanel.fill.r, artPanel.fill.g, artPanel.fill.b, 0) } }
                }
                Rectangle {
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    width: Math.ceil(parent.width / 8) + 1
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.rgba(artPanel.fill.r, artPanel.fill.g, artPanel.fill.b, 0) }
                        GradientStop { position: 1.0; color: artPanel.fill } }
                }
            }
            // Xbox One/Series art: 16:9, as the panel is; fills it, decoded
            // for it, rounded in the same draw. It only slides.
            RoundedArt {
            id: wideArt
                width: parent.width + card.corner; height: parent.height
                visible: pop.xboxArt && artSrc.status === Image.Ready && !failed
                source: artSrc; crop: true; radius: card.corner
            }
        }

        // ── Right: the details panel ─────────────────────────────────────
        // One column that scrolls inside the panel (as the console's does):
        // it follows the focus, so nothing is squeezed and nothing runs
        // under the button prompts. The focus frame and its glow have room
        // inside the panel's edges.
        Rectangle {
        id: det
            x: card.artW
            width: card.detW; height: parent.height
            color: pop.cardColor
            radius: card.corner                 // the card's right corners
            // (square on the left, where it meets the art)
            Rectangle { width: card.corner * 2; height: parent.height; color: parent.color }
            MouseArea { anchors.fill: parent }

            Flickable {
            id: flick
                anchors.fill: parent
                clip: true
                interactive: false
                contentWidth: width
                contentHeight: inner.y + inner.height + vpx(12)
                readonly property real rowH: vpx(42)
                readonly property real maxY: Math.max(0, contentHeight - height)
                // Far enough down to show the action you're on whole, and no further.
                readonly property real want: inner.y + acts.y + (pop.button + 1) * rowH + vpx(10) - height
                contentY: Math.max(0, Math.min(maxY, want))
                Behavior on contentY { NumberAnimation { duration: animMs(140); easing.type: Easing.OutCubic } }

                Column {
                id: inner
                    x: vpx(22); y: vpx(16)
                    width: det.width - vpx(44)
                    spacing: vpx(7)

                    Row {
                        spacing: vpx(12)
                        width: parent.width
                        Image {
                        id: gameIcon
                            width: vpx(42); height: width
                            source: host ? host.boxArt : ""
                            sourceSize: Qt.size(hrpx(92), hrpx(92))
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true
                        }
                        Text {
                            width: parent.width - gameIcon.width - parent.spacing
                            anchors.verticalCenter: parent.verticalCenter
                            text: host ? (host.det.Title || "") : ""
                            elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.WordWrap
                            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
                        }
                    }
                    Item {
                        width: parent.width; height: achTitle.height
                        Text {
                        id: achTitle
                            anchors { left: parent.left; right: pts.left; rightMargin: vpx(10) }
                            text: pop.ach ? pop.ach.Title : ""
                            wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                            color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(17)
                        }
                        Row {
                        id: pts
                            anchors { right: parent.right; top: parent.top; topMargin: vpx(2) }
                            spacing: vpx(6)
                            RAIcon { visible: pop.rare; size: vpx(15); source: "../assets/images/fluent/diamond.svg"; anchors.verticalCenter: parent.verticalCenter }
                            PointsGlyph { visible: !pop.steam; letter: pop.xbox ? "G" : "P"; size: vpx(15); fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: pop.cardColor; anchors.verticalCenter: parent.verticalCenter }
                            Text { visible: !pop.steam; text: pop.ach ? pop.ach.Points : ""; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                        }
                    }
                    Text {
                        width: parent.width
                        text: pop.ach ? pop.ach.Description : ""
                        wrapMode: Text.WordWrap; maximumLineCount: 6; elide: Text.ElideRight
                        color: theme.text; opacity: 0.9; font.family: bodyFont.name; font.pixelSize: fpx(16)
                    }

                    Text {
                        visible: text !== ""
                        text: pop.ach && pop.ach.Rarity > 0 ? pop.ach.Rarity + "% of gamers unlocked this" : ""
                        color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(16)
                    }
                    // RetroAchievements' type (missable, progression, win condition) and set.
                    Row {
                        visible: pop.typeText(pop.ach) !== ""
                        spacing: vpx(8)
                        RAIcon { size: vpx(16); source: "../assets/images/fluent/flag.svg"; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: pop.typeText(pop.ach); color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                    }
                    // Locked: the lock and 0% (the services give no part-way
                    // figure for one achievement). Unlocked: when.
                    Row {
                        spacing: vpx(8)
                        opacity: pop.earned ? 1 : 0.7
                        RAIcon {
                            size: vpx(17); anchors.verticalCenter: parent.verticalCenter
                            source: pop.earned ? "../assets/images/fluent/checkmark_circle.svg" : "../assets/images/fluent/lock.svg"
                        }
                        Text {
                            text: pop.earned ? "Unlocked on " + host.fmtDate(pop.ach.DateEarned) + (pop.ext ? "" : pop.ach.Hardcore ? "  ·  hardcore" : "  ·  softcore")
                                             : (pop.ach && pop.ach.Secret ? "0%  ·  secret" : "0%")
                            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
                        }
                    }
                    // From a friend's unlock: who, and how long ago (the feed's entry).
                    Row {
                        visible: pop.friend !== null
                        width: parent.width
                        spacing: vpx(8)
                        RAIcon { id: friendIcon; size: vpx(17); source: "../assets/images/fluent/person.svg"; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            width: parent.width - friendIcon.width - parent.spacing
                            textFormat: Text.PlainText
                            wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                            text: pop.friend ? pop.friend.user + " unlocked this" + (pop.friend.ms > 0 ? " " + cheevosData.timeAgo(pop.friend.ms) + " ago" : "") : ""
                            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
                        }
                    }
                    Rectangle { width: parent.width; height: vpx(2); color: theme.text; opacity: 0.16 }
                    Row {
                        visible: pop.forMythic
                        topPadding: vpx(2); bottomPadding: vpx(2)
                        spacing: vpx(10)
                        Image {
                            width: vpx(20); height: width
                            anchors.verticalCenter: parent.verticalCenter
                            readonly property string file: xboxEmblems.mythic(true)
                            source: file !== "" ? file : Emb.dataUrl(Emb.mythic(theme.accent, "rq"))
                            sourceSize: Qt.size(hrpx(40), hrpx(40))
                            fillMode: Image.PreserveAspectFit; smooth: true
                            layer.enabled: file !== "" && xboxEmblems.tintOn
                            layer.smooth: true
                            layer.effect: XboxEmblemTint { fileHue: xboxEmblems.mythicHue }
                        }
                        Text { text: "Required for Mythic Achievement"; color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(16); anchors.verticalCenter: parent.verticalCenter }
                    }

                    // The actions the view always had: plain rows, as the
                    // console's, the one you're on boxed.
                    Column {
                    id: acts
                        width: parent.width
                        Repeater {
                            model: pop.actions
                            delegate: Item {
                                width: acts.width; height: flick.rowH
                                readonly property bool hot: !pop.panelFocus && pop.button === index && pop.activeFocus
                                Rectangle {
                                    anchors { fill: parent; leftMargin: -vpx(12); rightMargin: -vpx(12); topMargin: vpx(2); bottomMargin: vpx(2) }
                                    radius: vpx(4)
                                    color: parent.hot ? (whiteBackground ? "#dcdcdc" : "#343434") : "transparent"
                                    RAFocus { on: parent.parent.hot }
                                }
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: vpx(10)
                                    RAIcon {
                                        size: vpx(20); anchors.verticalCenter: parent.verticalCenter
                                        source: modelData === "match" ? "../assets/images/fluent/link.svg"
                                              : modelData === "tracker" ? "../assets/images/fluent/trophy.svg"
                                              : modelData === "help" ? "../assets/images/fluent/search.svg"
                                              : modelData === "friend" ? "../assets/images/fluent/person.svg"
                                              : (host && host.localGame ? "../assets/images/icon_games.svg"
                                                 : pop.ext && host && host.canStream ? "../assets/images/fluent/play_circle.svg" : "../assets/images/fluent/search_list.svg")   // the App Drawer's Games icon
                                    }
                                    Text {
                                        width: acts.width - vpx(30); elide: Text.ElideRight; textFormat: Text.PlainText
                                        text: modelData === "match" ? "Change match" : modelData === "tracker" ? "Achievement tracker" : modelData === "help" ? "Search for help"
                                              : modelData === "friend" ? (pop.friend ? pop.friend.user + "\u2019s recent achievements" : "")
                                              : (host && host.localGame ? "Launch game" : pop.ext ? (host && host.canStream ? "Play with streaming" : "Not in your library") : "Find in your library")
                                        color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16)
                                    }
                                }
                                TapHandler { onTapped: { pop.panelFocus = false; pop.button = index; pop.press(); } }
                            }
                        }
                    }
                }
            }
        }
    }
    // ── The side panel, put away: the tracker (its action, or Right) or the
    // tips (Search for help). Out, the card slides left ───────────────────
    Rectangle {
    id: panel
        // Out: where it always was, the card slid left to make room. Away:
        // just off the right edge.
        x: pop.sideOut ? Math.round(parent.width * 0.657) : parent.width + vpx(8)
        Behavior on x { NumberAnimation { duration: animMs(200); easing.type: Easing.OutCubic } }
        visible: x < parent.width
        y: parent.height * 0.054
        // Stops above the button prompts (the console runs it to the edge,
        // but here the prompts sit at the bottom).
        width: Math.round(parent.width * 0.281); height: parent.height - y - helpMargin
        radius: vpx(7)
        color: pop.panelColor
        MouseArea { anchors.fill: parent }

        Column {
        id: head
            visible: !pop.showTips
            x: vpx(22); y: vpx(22)
            width: parent.width - vpx(44)
            spacing: vpx(14)
            Column {
                Text { text: "Achievements"; color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(26) }
                Text { width: head.width; elide: Text.ElideRight; text: host ? (host.det.Title || "") : ""; color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(15) }
            }
            // Points and achievements, as rings.
            Row {
                spacing: vpx(28)
                Repeater {
                    model: 2
                    delegate: Row {
                    id: ringRow
                        visible: !(index === 0 && pop.steam)     // Steam has no points
                        spacing: vpx(12)
                        readonly property real frac: index === 0
                            ? (host && host.det.PossibleScore > 0 ? host.det.ScoreAchieved / host.det.PossibleScore : 0)
                            : (host && host.total > 0 ? host.unlocked / host.total : 0)
                        Item {
                            width: vpx(50); height: width
                            Rectangle { id: ringShape; anchors.fill: parent; radius: width / 2; visible: false }
                            ConicalGradient {
                                anchors.fill: parent
                                source: ringShape
                                angle: 0
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: pop.fillColor }
                                    GradientStop { position: Math.max(0.0001, Math.min(0.9999, ringRow.frac)); color: pop.fillColor }
                                    GradientStop { position: Math.min(1, ringRow.frac + 0.0001); color: pop.trackColor }
                                    GradientStop { position: 1.0; color: pop.trackColor }
                                }
                            }
                            Rectangle {
                                anchors { fill: parent; margins: vpx(5) }
                                radius: width / 2; color: pop.panelColor
                                PointsGlyph {
                                    visible: index === 0; letter: pop.xbox ? "G" : "P"; anchors.centerIn: parent; size: vpx(18)
                                    fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: pop.panelColor
                                }
                                Image {
                                    visible: index === 1; anchors.centerIn: parent
                                    width: vpx(20); height: width
                                    source: "../assets/images/trophy_outline.svg"; sourceSize: Qt.size(hrpx(40), hrpx(40))
                                    layer.enabled: whiteBackground
                                    layer.effect: ColorOverlay { color: theme.text }
                                }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: index === 0 ? (host ? (host.det.ScoreAchieved || 0) + "/" + (host.det.PossibleScore || 0) : "")
                                              : (host ? host.unlocked + "/" + host.total : "")
                            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(19)
                        }
                    }
                }
            }
            // Mythic
            Row {
                spacing: vpx(12)
                width: head.width
                Image {
                id: myth
                    width: vpx(56); height: width
                    sourceSize: Qt.size(hrpx(112), hrpx(112))
                    readonly property string xboxFile: host ? xboxEmblems.mythic(host.mythic) : ""      // every source (build 204)
                    fillMode: Image.PreserveAspectFit
                    scale: xboxFile !== "" ? 0.82 : 1
                    layer.enabled: xboxFile !== "" && !!host && host.mythic && xboxEmblems.tintOn
                    layer.smooth: true
                    layer.effect: XboxEmblemTint { fileHue: xboxEmblems.mythicHue }
                    source: xboxFile !== "" ? xboxFile
                          : host ? (host.mythic ? Emb.dataUrl(Emb.mythic(theme.accent, "d")) : Emb.dataUrl(Emb.mythicLocked(theme.accent, "e"))) : ""
                }
                Column {
                    width: head.width - myth.width - parent.spacing
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: vpx(4)
                    Text { text: "Mythic Achievement"; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(17) }
                    Item {
                        width: parent.width; height: vpx(18)
                        Text { text: host ? host.unlocked + "/" + host.total : ""; color: theme.text; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                        Text { anchors.right: parent.right; text: host ? host.pct + "%" : ""; color: theme.text; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                    }
                    Rectangle {
                        width: parent.width; height: vpx(3); color: pop.trackColor
                        Rectangle { width: parent.width * (host ? host.pct : 0) / 100; height: parent.height; color: pop.fillColor }
                    }
                }
            }
        }

        // Tips from players, in the tracker's place (Search for help).
        Column {
        id: tipsHead
            visible: pop.showTips
            x: vpx(22); y: vpx(22)
            width: parent.width - vpx(44)
            Text { text: "Tips from players"; color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(26) }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: (pop.ach ? pop.ach.Title : "") + (pop.tipsOn ? "  \u00B7  " + pop.tipItems.length + " of " + pop.tips.total : "")
                color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
        }
        Text {
            visible: pop.showTips && !pop.tipsOn
            anchors { left: tipsHead.left; right: tipsHead.right; top: tipsHead.bottom; topMargin: vpx(18) }
            wrapMode: Text.WordWrap
            text: pop.tips && pop.tips.busy ? "Loading\u2026" : "No tips from players for this achievement yet."
            color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
        ListView {
        id: tipList
            visible: pop.showTips
            // (Build 505) framePad of room above and below the rows, so the tip in
            // focus keeps its whole frame at the ends; the rows stay where they were.
            anchors { left: parent.left; right: parent.right; top: tipsHead.bottom; topMargin: vpx(18) - framePad; bottom: parent.bottom; bottomMargin: vpx(22) - framePad }
            leftMargin: vpx(14); rightMargin: vpx(14); topMargin: framePad; bottomMargin: framePad
            clip: true
            spacing: vpx(6)
            // the tips, then one last row for Load more while there are more
            model: pop.showTips ? pop.tipItems.length + (pop.tipsMore ? 1 : 0) : 0
            currentIndex: pop.tipIndex
            // (more tips arriving rebuilds the list: stay on the row you were on)
            onCountChanged: frameInView(tipList, Math.min(pop.tipIndex, count - 1))
            // room under the last row, so it clears the button prompts
            footer: Item { width: 1; height: vpx(44) }
            keyNavigationEnabled: false
            highlightMoveDuration: 120
            preferredHighlightBegin: height * 0.15
            preferredHighlightEnd: height * 0.85
            highlightRangeMode: ListView.ApplyRange
            delegate: Rectangle {
                readonly property bool moreRow: index >= pop.tipItems.length
                readonly property var tip: moreRow ? null : pop.tipItems[index]
                readonly property bool cur: index === pop.tipIndex
                width: tipList.width - tipList.leftMargin - tipList.rightMargin
                height: (moreRow ? moreText.height : tipCol.height) + vpx(20)
                radius: vpx(4)
                color: cur ? (whiteBackground ? "#ececec" : "#363636") : "transparent"
                RAFocus { on: parent.cur && pop.panelFocus && pop.activeFocus }
                Column {
                id: tipCol
                    visible: !parent.moreRow
                    x: vpx(10); y: vpx(10)
                    width: parent.width - vpx(20)
                    spacing: vpx(4)
                    Item {
                        width: parent.width; height: who.height
                        Text {
                        id: who
                            anchors { left: parent.left; right: when.left; rightMargin: vpx(8) }
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: tip ? tip.user : ""
                            color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(16)
                        }
                        Text {
                        id: when
                            anchors { right: parent.right; baseline: who.baseline }
                            text: tip ? pop.tipDate(tip.ms) : ""
                            color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(13)
                        }
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText        // a comment is shown as written, never as markup
                        text: tip ? tip.text : ""
                        color: theme.text; opacity: 0.9; font.family: bodyFont.name; font.pixelSize: fpx(15)
                    }
                }
                Text {
                id: moreText
                    visible: parent.moreRow
                    anchors.centerIn: parent
                    text: pop.tips && pop.tips.busy ? "Loading\u2026" : "Load more"
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(17)
                }
                TapHandler { onTapped: { pop.panelFocus = true; pop.tipIndex = index; if (parent.moreRow) pop.press(); } }
            }
        }

        ListView {
        id: tracker
            visible: !pop.showTips
            anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: vpx(10); bottom: parent.bottom; bottomMargin: vpx(14) }
            leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(8); bottomMargin: vpx(8)
            clip: true
            model: pop.visible ? pop.list : []
            currentIndex: pop.index
            keyNavigationEnabled: false
            highlightMoveDuration: 120
            preferredHighlightBegin: height * 0.3
            preferredHighlightEnd: height * 0.7
            highlightRangeMode: ListView.ApplyRange
            delegate: Item {
                readonly property bool cur: index === pop.index
                width: tracker.width - tracker.leftMargin - tracker.rightMargin
                height: vpx(54)
                Rectangle {
                    anchors.fill: parent
                    radius: vpx(4)
                    color: parent.cur ? (whiteBackground ? "#ececec" : "#363636") : "transparent"
                    RAFocus { on: parent.parent.cur && pop.inList && pop.panelFocus && pop.activeFocus }
                }
                Text {
                    anchors { left: parent.left; leftMargin: vpx(8); right: listPts.left; rightMargin: vpx(8); top: parent.top; topMargin: vpx(10) }
                    elide: Text.ElideRight
                    text: modelData.Title
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(17)
                }
                Row {
                id: listPts
                    anchors { right: parent.right; rightMargin: vpx(8); top: parent.top; topMargin: vpx(11) }
                    spacing: vpx(5)
                    RAIcon { visible: cheevosData.rarityTier(modelData.Rarity).rank >= 3; size: vpx(14); source: "../assets/images/fluent/diamond.svg"; anchors.verticalCenter: parent.verticalCenter }
                    PointsGlyph { visible: !pop.steam; letter: pop.xbox ? "G" : "P"; size: vpx(14); fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: pop.panelColor; anchors.verticalCenter: parent.verticalCenter }
                    Text { visible: !pop.steam; text: modelData.Points; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(15) }
                }
                Rectangle {
                    anchors { left: parent.left; leftMargin: vpx(8); right: parent.right; rightMargin: vpx(8); bottom: parent.bottom; bottomMargin: vpx(8) }
                    height: vpx(3); color: pop.trackColor
                    Rectangle { width: modelData.DateEarned > 0 ? parent.width : 0; height: parent.height; color: pop.fillColor }
                }
                TapHandler { onTapped: { host.friendHeld = false; host.currentIndex = index; pop.panelFocus = true; playNav(); } }
            }
        }
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onUpPressed: {
        event.accepted = true;
        if (panelFocus && showTips) { if (tipIndex > 0) { tipIndex--; playNav(); } }
        else if (panelFocus) step(-1);
        else if (button > 0) { button--; playNav(); }
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (panelFocus && showTips) { if (tipIndex < tipRows - 1) { tipIndex++; playNav(); } }
        else if (panelFocus) step(1);
        else if (button < buttonCount - 1) { button++; playNav(); }
    }
    // Left / Right: only move the focus between the card and a panel that
    // is out. They never open or close one.
    Keys.onLeftPressed:  { event.accepted = true; if (sideOut && panelFocus) { panelFocus = false; playNav(); } }
    Keys.onRightPressed: { event.accepted = true; if (sideOut && !panelFocus) { panelFocus = true; playNav(); } }
    Keys.onPressed: {
        // Select (the App Drawer) isn't ours: let it reach the theme, which
        // opens the drawer over this view.
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        if (event.isAutoRepeat && !api.keys.isPrevPage(event) && !api.keys.isNextPage(event)) { event.accepted = true; return; }
        if (api.keys.isCancel(event)) back();
        else if (api.keys.isDetails(event)) refreshTips();        // X: the tips again, skipping the cache (tips panel focused only)
        else if (api.keys.isAccept(event)) press();
        else if (api.keys.isPrevPage(event)) step(-1);
        else if (api.keys.isNextPage(event)) step(1);
        event.accepted = true;
    }
}
