// XBSX-Experience – RAAchievementDetail.qml
// A on an achievement: the single achievement view, laid out as the Xbox's
// (measured from recordings of the console, 1920x1080):
//   left    the achievement's art in a wide panel, about 5% to 67% of the
//           width. Xbox One/Series art: whole, in its own shape, crisp. An
//           RA badge, a Steam icon or an Xbox 360 tile is a small square:
//           drawn at its real size times a whole number, centered, never
//           smoothed or stretched, over the game's own fanart, dimmed (a
//           plain dark panel when there is none); inside the Mythic frame
//           when the game is Mythic under the existing rules. No blur.
//   right   the details column, about 67% to 96%, from 18% down: the game's
//           icon and title; the achievement's name with its points (G / P)
//           and the diamond for a Very or Ultra Rare one; the description;
//           Tips from players; "X% of gamers unlocked this"; RA's type
//           (missable ...); the lock with its bar, or "Unlocked on <date>";
//           a divider; "Required for Mythic Achievement" when it counts
//           toward Mythic; then the actions it always had (Launch game /
//           Find in your library, Change match).
//   tracker the game's rings, Mythic card and achievement list. Not on the
//           Xbox's view, so it is put away: Right from the details column
//           slides it in over the column, Left (or B) puts it back. LB/RB
//           step to the previous / next achievement either way.
//
// Tips from players (RetroAchievements achievements, on Pegasus X): the
// achievement's comments on RA (cheevosData.loadTips: asked for when the
// achievement is shown here, 20 at a time, kept an hour). A section under
// the description, newest first, with Load more at its end; Up from the
// actions goes into it. X asks again, skipping the cache. No tips, no key,
// no network, an error, an Xbox or Steam achievement, stock Pegasus: no
// section, and nothing else changes.
//
// Keys: Up/Down move through the tips and the actions (or the tracker's
// list when it is out), Right / Left bring the tracker out and put it
// away, LB/RB previous / next achievement, A does the action (Load more on
// that row), X refreshes the tips, B closes (the tracker first).
// Icons: Fluent UI System Icons (assets/images/fluent, MIT).

// cache. No tips, no key, no network, an error, an Xbox or Steam
// achievement: no button, and nothing else changes.
//
// Keys: Up/Down move in the column you're in, Left/Right switch columns,
// LB/RB previous / next achievement, A on a button does it, B closes (in
// the tips: back to the tracker).
// Icons: Fluent UI System Icons (assets/images/fluent, MIT).

import QtQuick 2.15
import QtGraphicalEffects 1.15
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
    property bool inList: false                // focus: false = buttons, true = the list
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
    readonly property int buttonCount: canChange ? 2 : 1
    property bool showTips: false              // the focus is in the tips section
    property int tipIndex: 0                   // the tip (or Load more, last) you're on
    onAchIdChanged: { showTips = false; tipIndex = 0; tipTimer.restart(); }
    onButtonCountChanged: if (button >= buttonCount) button = buttonCount - 1
    onTipsOnChanged: if (!tipsOn) showTips = false
    // (a moment after you land on an achievement, so stepping through a
    // list with LB/RB doesn't ask for every one on the way)
    Timer { id: tipTimer; interval: 350; onTriggered: if (pop.visible && pop.tipsAllowed) cheevosData.loadTips(pop.achId, false, false) }
    function refreshTips() { if (tipsAllowed) { cheevosData.loadTips(achId, false, true); playAccept(); } }
    function tipDate(ms) { return ms > 0 ? Qt.formatDate(new Date(ms), "d MMM yyyy") : ""; }

    // Counts toward the game's Mythic: RA's core set (not a subset, not
    // unofficial); every Steam achievement; every Xbox one (the theme can't
    // tell Xbox DLC achievements apart yet).
    readonly property bool forMythic: ach !== null && (ext || !ach.Set)

    signal closed()

    readonly property color pageColor:  whiteBackground ? "#ececec" : "#101010"
    readonly property color artColor:   whiteBackground ? "#d2d2d2" : "#1b1b1b"
    readonly property color cardColor:  whiteBackground ? "#f4f4f4" : "#262626"
    readonly property color panelColor: whiteBackground ? "#ffffff" : "#2b2b2b"
    readonly property color trackColor: whiteBackground ? "#d6d6d6" : "#4a4a4a"
    readonly property color fillColor:  host ? host.light(host.cAccent, whiteBackground ? 0 : 0.2) : "white"

    function open() {
        inList = false; button = 0; showTips = false; tipIndex = 0;
        visible = true;
        forceActiveFocus();
        tracker.positionViewAtIndex(index, ListView.Center);
        tipTimer.restart();
        playAccept();
    }
    function close() { visible = false; playBack(); closed(); }
    function step(d) {
        var i = index + d;
        if (i < 0 || i >= list.length) return;
        host.currentIndex = i;
        playNav();
    }
    function press() {
        if (inList) { inList = false; playNav(); return; }
        if (showTips) {
            if (tipsMore && tipIndex >= tipItems.length) { cheevosData.loadTips(achId, true, false); playAccept(); }
            return;
        }
        if (button === 1) { visible = false; closed(); host.changeMatch(); }
        else if (host.localGame) { host.launchOwnGame(); }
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
    Rectangle { anchors.fill: parent; color: pop.pageColor }
    MouseArea { anchors.fill: parent; onClicked: pop.close() }

    // ── Left: the achievement's art ──────────────────────────────────────
    readonly property bool tile360: !!pop.ach && pop.ach.Source === "xbox" && pop.ach.BadgeName === "x360tile"
    readonly property bool xboxArt: !!pop.ach && pop.ach.Source === "xbox" && pop.ach.BadgeName !== "x360tile"
    readonly property string artUrl: !pop.ach ? ""
        : pop.ach.Source === "steam" || pop.ach.Source === "xbox" ? (pop.earned ? pop.ach.Icon : pop.ach.IconLocked)
        : pop.ach.BadgeName ? "https://media.retroachievements.org/Badge/" + pop.ach.BadgeName + (pop.earned ? "" : "_lock") + ".png" : ""
    // The game's own fanart, behind a small badge: your library game's
    // (fanart first), else the picture Steam / Xbox give for the game. "":
    // the plain panel.
    readonly property string fanUrl: !host || pop.xboxArt ? ""
        : host.localGame && host.localGame.assets ? (host.localGame.assets.background || host.localArt || "")
        : pop.ext ? (host.det.Hero || "") : ""
    Rectangle {
    id: artPanel
        x: Math.round(parent.width * 0.05); y: Math.round(parent.height * 0.18)
        width: Math.round(parent.width * 0.62)
        height: Math.min(Math.round(width * 9 / 16), parent.height - y - Math.max(helpMargin, vpx(44)))
        color: pop.artColor
        clip: true
        MouseArea { anchors.fill: parent }

        // A small badge: the game's fanart behind it, sharp and dimmed.
        Image {
        id: fanImg
            anchors.fill: parent
            visible: status === Image.Ready
            source: pop.visible ? pop.fanUrl : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(decodePxFor(artPanel.width), decodePxFor(artPanel.height))
            smooth: true; asynchronous: true
        }
        Rectangle { anchors.fill: parent; visible: fanImg.visible; color: "black"; opacity: 0.62 }

        // Xbox One/Series art: whole, in its own shape, decoded for the panel.
        Image {
            visible: pop.xboxArt
            anchors.fill: parent
            source: pop.xboxArt && pop.visible ? pop.artUrl : ""
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(decodePxFor(artPanel.width), decodePxFor(artPanel.height))
            smooth: true; asynchronous: true
        }

        // An RA badge, a Steam icon, an Xbox 360 tile: its real size times
        // the largest whole number that keeps it within about half the
        // panel, centered, pixels kept square (no smoothing). In the Mythic
        // frame (RAMythicFrame's own overlay, raEmblems.js) when the game is
        // Mythic: the frame is drawn around it, the badge inside its border.
        Item {
        id: badgeBox
            visible: !pop.xboxArt && badge.status === Image.Ready
            anchors.centerIn: parent
            readonly property int natural: Math.max(1, Math.max(badge.implicitWidth, badge.implicitHeight))
            readonly property int times: Math.max(1, Math.floor(Math.min(artPanel.height * 0.56, artPanel.width * 0.4) / natural))
            readonly property bool framed: !!host && host.mythic && !pop.xbox
            readonly property int inset: framed ? Math.round(badge.width * 9 / 182) : 0     // the frame's border, as RAMythicFrame's 9/200
            width: badge.width + inset * 2; height: badge.height + inset * 2
            Image {
            id: badge
                anchors.centerIn: parent
                width: implicitWidth * badgeBox.times; height: implicitHeight * badgeBox.times
                source: !pop.xboxArt && pop.visible ? pop.artUrl : ""
                smooth: false; asynchronous: true
            }
            Image {
                visible: badgeBox.framed
                anchors.fill: parent
                source: badgeBox.framed ? Emb.dataUrl(Emb.mythicFrameArt(theme.accent, "mfa",
                                                                         200 * vpx(6) / Math.max(1, parent.width),
                                                                         200 * parent.height / Math.max(1, parent.width))) : ""
                sourceSize: Qt.size(Math.ceil(width * 1.5), Math.ceil(height * 1.5))
                smooth: true
            }
        }
    }

    // ── Right: the details column ────────────────────────────────────────
    Item {
    id: col
        x: Math.round(parent.width * 0.67) + vpx(22); y: artPanel.y
        width: Math.round(parent.width * 0.96) - x
        height: parent.height - y - Math.max(helpMargin, vpx(52)) - vpx(8)
        MouseArea { anchors.fill: parent }

        Column {
        id: topCol
            width: parent.width
            spacing: vpx(10)
            Row {
                spacing: vpx(12)
                width: parent.width
                Image {
                id: gameIcon
                    width: vpx(46); height: width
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
                    wrapMode: Text.WordWrap; maximumLineCount: pop.tipsOn ? 2 : 3; elide: Text.ElideRight
                    color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(22)
                }
                Row {
                id: pts
                    anchors { right: parent.right; top: parent.top; topMargin: vpx(4) }
                    spacing: vpx(6)
                    RAIcon { visible: pop.rare; size: vpx(16); source: "../assets/images/fluent/diamond.svg"; anchors.verticalCenter: parent.verticalCenter }
                    PointsGlyph { visible: !pop.steam; letter: pop.xbox ? "G" : "P"; size: vpx(16); fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: pop.pageColor; anchors.verticalCenter: parent.verticalCenter }
                    Text { visible: !pop.steam; text: pop.ach ? pop.ach.Points : ""; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(18) }
                }
            }
            Text {
                width: parent.width
                text: pop.ach ? pop.ach.Description : ""
                // (shorter beside tips, so a long description leaves them room)
                wrapMode: Text.WordWrap; maximumLineCount: pop.tipsOn ? 3 : 6; elide: Text.ElideRight
                color: theme.text; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
        }

        // Tips from players: under the description, as tall as its tips up
        // to the room the rest of the column leaves.
        Item {
        id: tipsBox
            visible: pop.tipsOn
            anchors { left: parent.left; right: parent.right; top: topCol.bottom; topMargin: visible ? vpx(12) : 0 }
            readonly property real room: col.height - topCol.height - bottomCol.height - vpx(12) - vpx(12)
            height: !visible ? 0 : Math.max(vpx(74), Math.min(tipsTitle.height + vpx(6) + tipList.contentHeight, room))
            Row {
            id: tipsTitle
                spacing: vpx(8)
                RAIcon { size: vpx(18); source: "../assets/images/fluent/lightbulb.svg"; anchors.verticalCenter: parent.verticalCenter }
                Text { text: "Tips from players"; color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(16); anchors.verticalCenter: parent.verticalCenter }
                Text { text: pop.tipItems.length + " of " + (pop.tips ? pop.tips.total : 0); color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(13); anchors.verticalCenter: parent.verticalCenter }
            }
            ListView {
            id: tipList
                anchors { left: parent.left; right: parent.right; top: tipsTitle.bottom; topMargin: vpx(6); bottom: parent.bottom }
                clip: true
                spacing: vpx(4)
                // the tips, then one last row for Load more while there are more
                model: pop.tipsOn ? pop.tipRows : 0
                currentIndex: pop.tipIndex
                keyNavigationEnabled: false
                highlightMoveDuration: 120
                highlightRangeMode: ListView.NoHighlightRange
                // (more tips arriving rebuilds the list: stay on the row you were on)
                onCountChanged: positionViewAtIndex(Math.max(0, Math.min(pop.tipIndex, count - 1)), ListView.Contain)
                delegate: Rectangle {
                    readonly property bool moreRow: index >= pop.tipItems.length
                    readonly property var tip: moreRow ? null : pop.tipItems[index]
                    readonly property bool cur: pop.showTips && index === pop.tipIndex
                    width: tipList.width
                    height: (moreRow ? moreText.height : tipCol.height) + vpx(14)
                    radius: vpx(4)
                    color: cur ? (whiteBackground ? "#dedede" : "#303030") : "transparent"
                    RAFocus { on: parent.cur && pop.activeFocus }
                    Column {
                    id: tipCol
                        visible: !parent.moreRow
                        x: vpx(8); y: vpx(7)
                        width: parent.width - vpx(16)
                        spacing: vpx(2)
                        Item {
                            width: parent.width; height: who.height
                            Text {
                            id: who
                                anchors { left: parent.left; right: when.left; rightMargin: vpx(8) }
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: tip ? tip.user : ""
                                color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(14)
                            }
                            Text {
                            id: when
                                anchors { right: parent.right; baseline: who.baseline }
                                text: tip ? pop.tipDate(tip.ms) : ""
                                color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(12)
                            }
                        }
                        Text {
                            width: parent.width
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText        // a comment is shown as written, never as markup
                            text: tip ? tip.text : ""
                            color: theme.text; opacity: 0.88; font.family: bodyFont.name; font.pixelSize: fpx(14)
                        }
                    }
                    Text {
                    id: moreText
                        visible: parent.moreRow
                        anchors.centerIn: parent
                        text: pop.tips && pop.tips.busy ? "Loading\u2026" : "Load more"
                        color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(15)
                    }
                    TapHandler { onTapped: { pop.inList = false; pop.showTips = true; pop.tipIndex = index; if (parent.moreRow) pop.press(); } }
                }
            }
        }

        Column {
        id: bottomCol
            anchors { left: parent.left; right: parent.right; top: tipsBox.bottom; topMargin: vpx(12) }
            spacing: vpx(9)
            Text {
                visible: text !== ""
                text: pop.ach && pop.ach.Rarity > 0 ? pop.ach.Rarity + "% of gamers unlocked this" : ""
                color: theme.text; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
            // RetroAchievements' type (missable, progression, win condition) and set.
            Row {
                visible: pop.typeText(pop.ach) !== ""
                spacing: vpx(8)
                RAIcon { size: vpx(16); source: "../assets/images/fluent/flag.svg"; anchors.verticalCenter: parent.verticalCenter }
                Text { text: pop.typeText(pop.ach); color: theme.text; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(14) }
            }
            // Locked: the lock and its bar (the services give no part-way
            // figure for one achievement, so it is empty until unlocked).
            // Unlocked: when.
            Row {
                spacing: vpx(8)
                RAIcon {
                    size: vpx(18); anchors.verticalCenter: parent.verticalCenter
                    source: pop.earned ? "../assets/images/fluent/checkmark_circle.svg" : "../assets/images/fluent/lock.svg"
                }
                Text {
                    text: pop.earned ? "Unlocked on " + host.fmtDate(pop.ach.DateEarned) + (pop.ext ? "" : pop.ach.Hardcore ? "  \u00B7  hardcore" : "  \u00B7  softcore")
                                     : (pop.ach && pop.ach.Secret ? "Locked  \u00B7  secret" : "Locked")
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(15)
                }
            }
            Rectangle {
                visible: !pop.earned
                width: parent.width; height: vpx(3); color: pop.trackColor
            }
            Rectangle { width: parent.width; height: vpx(1); color: theme.text; opacity: 0.18 }
            Row {
                visible: pop.forMythic
                spacing: vpx(8)
                Image {
                    width: vpx(22); height: width
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property string file: xboxEmblems.mythic(true)
                    source: file !== "" ? file : Emb.dataUrl(Emb.mythic(theme.accent, "rq"))
                    sourceSize: Qt.size(hrpx(44), hrpx(44))
                    fillMode: Image.PreserveAspectFit; smooth: true
                    layer.enabled: file !== "" && xboxEmblems.tintOn
                    layer.smooth: true
                    layer.effect: XboxEmblemTint { fileHue: xboxEmblems.mythicHue }
                }
                Text { text: "Required for Mythic Achievement"; color: theme.text; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(14); anchors.verticalCenter: parent.verticalCenter }
            }

            // The actions the view always had.
            Repeater {
                model: pop.buttonCount
                delegate: Rectangle {
                    readonly property bool hot: !pop.inList && !pop.showTips && pop.button === index && pop.activeFocus
                    width: parent.width; height: vpx(44)
                    radius: vpx(4)
                    color: hot ? (whiteBackground ? "#dcdcdc" : "#343434") : (whiteBackground ? "#e2e2e2" : "#1e1e1e")
                    RAFocus { on: parent.hot }
                    Row {
                        anchors { left: parent.left; leftMargin: vpx(14); verticalCenter: parent.verticalCenter }
                        spacing: vpx(12)
                        RAIcon {
                            size: vpx(22); anchors.verticalCenter: parent.verticalCenter
                            source: index === 1 ? "../assets/images/fluent/link.svg"
                                  : (host && host.localGame ? "../assets/images/icon_games.svg" : "../assets/images/fluent/search_list.svg")   // the App Drawer's Games icon
                        }
                        Text {
                            text: index === 1 ? "Change match" : (host && host.localGame ? "Launch game" : pop.ext ? "Not in your library" : "Find in your library")
                            color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(17)
                        }
                    }
                    TapHandler { onTapped: { pop.inList = false; pop.showTips = false; pop.button = index; pop.press(); } }
                }
            }
        }
    }
    // Where the tracker is: a quiet pointer above the column (tap, or Right).
    Row {
        visible: !pop.inList
        anchors { right: col.right; bottom: col.top; bottomMargin: vpx(14) }
        spacing: vpx(4)
        opacity: 0.6
        Text { text: "All achievements"; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(13); anchors.verticalCenter: parent.verticalCenter }
        RAIcon { size: vpx(14); source: "../assets/images/fluent/chevron_right.svg"; anchors.verticalCenter: parent.verticalCenter }
        TapHandler { onTapped: { pop.showTips = false; pop.inList = true; playNav(); } }
    }

    // ── The tracker, put away: Right brings it out over the column ────────
    Rectangle {
    id: panel
        // Out: over the details column. Away: just off the right edge.
        x: pop.inList ? Math.round(parent.width * 0.66) : parent.width + vpx(8)
        Behavior on x { NumberAnimation { duration: animMs(160); easing.type: Easing.OutCubic } }
        visible: x < parent.width
        y: parent.height * 0.054
        // Stops above the button prompts (the console runs it to the edge,
        // but here the prompts sit at the bottom).
        width: Math.round(parent.width * 0.32); height: parent.height - y - helpMargin
        radius: vpx(7)
        color: pop.panelColor
        MouseArea { anchors.fill: parent }

        Column {
        id: head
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

        ListView {
        id: tracker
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
                    RAFocus { on: parent.parent.cur && pop.inList && pop.activeFocus }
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
                TapHandler { onTapped: { host.currentIndex = index; pop.inList = true; playNav(); } }
            }
        }
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onUpPressed: {
        event.accepted = true;
        if (inList) step(-1);
        else if (showTips) { if (tipIndex > 0) { tipIndex--; playNav(); } }
        else if (button > 0) { button--; playNav(); }
        else if (tipsOn) { showTips = true; tipIndex = Math.max(0, Math.min(tipIndex, tipRows - 1)); playNav(); }     // into the tips, where you left them
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (inList) step(1);
        else if (showTips) {
            if (tipIndex < tipRows - 1) { tipIndex++; playNav(); }
            else { showTips = false; button = 0; playNav(); }                // past the last tip: the actions
        }
        else if (button < buttonCount - 1) { button++; playNav(); }
    }
    Keys.onLeftPressed:  { event.accepted = true; if (inList) { inList = false; playNav(); } }
    Keys.onRightPressed: { event.accepted = true; if (!inList) { inList = true; tracker.positionViewAtIndex(index, ListView.Center); playNav(); } }
    Keys.onPressed: {
        // Select (the App Drawer) isn't ours: let it reach the theme, which
        // opens the drawer over this view.
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        if (event.isAutoRepeat && !api.keys.isPrevPage(event) && !api.keys.isNextPage(event)) { event.accepted = true; return; }
        if (api.keys.isCancel(event)) { if (inList) { inList = false; playBack(); } else close(); }
        else if (api.keys.isDetails(event)) refreshTips();        // X: the tips again, skipping the cache
        else if (api.keys.isAccept(event)) press();
        else if (api.keys.isPrevPage(event)) step(-1);
        else if (api.keys.isNextPage(event)) step(1);
        event.accepted = true;
    }
}
