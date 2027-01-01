// XBSX-Experience – RAGameWelcome.qml
// A game's Welcome tab: its overview, after the console's game hub. Shown in
// place of your own Welcome while a game is open (its Progress page is the
// third tab), for a RetroAchievements, Steam or Xbox game alike.
//
//   top     the game's fan art (build 475: in your library, with fan art or,
//           with Screenshot Fallback, a screenshot: theme.qml fanartFor;
//           build 484: else the Xbox, Steam or RA picture, RAArtBand),
//           dimmed; else your accent, as a band: the game's box art, its title, where
//           it's from and how far you are; then a row of buttons:
//             Add to Home / Remove from Home   (the game is in your library)
//             Launch game                      (the game is in your library)
//             See on xbox.com / in the Steam Store / on RetroAchievements
//             Refresh
//   bottom  the page's own background (build 481): Recent activity (your last unlocks in this game, up to
//           four) on the left, About (description and who made it) on the
//           right: from your library's metadata, else the source's own
//           (Microsoft's catalog, the Steam Store, RA).
//
// It reads what the Progress page loaded (cheevosData.currentGameDetails and
// raGameCheevos) and uses that page's own actions (`progress`: launch,
// refresh, back), so the two always agree. Left / Right move along the
// buttons, Up goes to the tabs, B goes back to the list as from Progress.
// (Build 476) The page scrolls under the tabs (they stay put, drawn on top):
// Down from the buttons goes to Recent activity (or About), Down / Up along
// its rows, Right to About, Left back to the same row, Up from the first
// row back to the same button. The view follows focus; a long About scrolls
// by a third of the screen at a time. Wheel and drag scroll it too.

import QtQuick 2.15
import "../Global"
import "streamplan.js" as StreamPlan

FocusScope {
id: page

    signal exitUp()
    // The game's Progress page (RAProgressTab), loaded while a game is open.
    property var progress: null

    readonly property var det: cheevosData.currentGameDetails
    readonly property bool isSteam: det.Source === "steam"
    readonly property bool isXbox: det.Source === "xbox"
    readonly property bool isRa: !isSteam && !isXbox
    readonly property var localGame: progress ? progress.localGame : null
    readonly property string boxArt: progress ? progress.boxArt : ""

    // ── Colors: the accent band on top, a darker area below ──────────────
    readonly property color cAccent: theme.accent
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    readonly property bool accentIsLight: (0.299 * cAccent.r + 0.587 * cAccent.g + 0.114 * cAccent.b) > 0.62
    // (Build 475) The game's fan art fills the band when it's in your library
    // and has some (fanartFor: Screenshot Fallback too).
    // Over the art (and its dimming, drawn at once) the ink is always white.
    // (Build 484) For every game: the band's art (RAArtBand: fan art in your
    // library, else the Xbox, Steam or RetroAchievements picture the game
    // page already has). White ink over it; black only on a light accent
    // band with no art at all.
    readonly property bool withArt: !artBand.failed
    readonly property color ink: !withArt && accentIsLight ? "#111111" : "#ffffff"
    // (Build 481) The lower area is the page's own background (theme.main,
    // as Progress and the rest of the Achievements pages), dark or light,
    // never the accent; its text is the page's ink (theme.text) and its
    // rows the Feed's card colour (white in light mode, #2e2e2e in dark).
    // Only focus uses the accent. (It was the accent mixed with near-black.)
    readonly property color lower: theme.main
    readonly property color lowInk: theme.text
    readonly property color lowInk2: Qt.rgba(lowInkRgb.r, lowInkRgb.g, lowInkRgb.b, 0.72)
    readonly property color lowInk3: Qt.rgba(lowInkRgb.r, lowInkRgb.g, lowInkRgb.b, 0.6)
    readonly property color lowInkRgb: theme.text
    // (Build 506) Rows take the menus' card colour (theme.qml menuPal): white
    // on the light page, #2B2B2B on the dark one. The page stays theme.main,
    // which is menuPal.panel's colour in both modes.
    readonly property color rowColor: menuPal.card
    // (Build 506) One corner radius for the page: buttons, box art, rows and
    // their focus frames.
    readonly property real corner: vpx(6)
    // (Build 506) The buttons' focus ring: the accent over art; on the plain
    // accent band (no art) an accent ring would vanish, so the band's ink
    // (white, or near-black on a light accent) draws it there.
    readonly property color ringColor: withArt ? theme.accent : ink
    // (Build 482) Xbox's proportions, measured at 1080p (vpx = px / 1.5):
    // the band ends at 614 px (about 57% of the screen). (Build 485: no
    // darker strip under the tabs.)
    readonly property real bandH: vpx(409)

    // ── What's shown ─────────────────────────────────────────────────────
    readonly property string sourceName: isSteam ? "Steam" : isXbox ? "Xbox" : "RetroAchievements"
    readonly property string platformLine: {
        var c = det.ConsoleName || "";
        return c === "" || c === sourceName ? sourceName : c + "  ·  " + sourceName;
    }
    readonly property string progressLine: {
        if (!det.Loaded) return cheevosData.statusText !== "" && !det.Title ? cheevosData.statusText : "";
        var n = det.NumAwardedToUser || 0, t = det.NumAchievements || 0;
        var s = n + (t > 0 && !det.Partial ? " of " + t : "") + (n === 1 && !(t > 0) ? " achievement" : " achievements");
        if (isXbox) s += "  ·  " + cheevosData.raFmt(det.ScoreAchieved || 0) + (det.PossibleScore > 0 ? "/" + cheevosData.raFmt(det.PossibleScore) : "") + " G";
        return s;
    }
    // Your last unlocks here, newest first, up to four.
    // Worked out a moment after the list or the game changes, not as a
    // binding: reading the list's rows inside one was a binding loop (62 in
    // one session's log).
    property var recent: []
    function refreshRecent() {
        var m = cheevosData.raGameCheevos, n = m.count, out = [];
        for (var i = 0; i < n; i++) { var a = m.get(i); if (a.DateEarned > 0) out.push({ Title: a.Title, Description: a.Description, DateEarned: a.DateEarned, Source: a.Source, Icon: a.Icon, BadgeName: a.BadgeName, Points: a.Points }); }
        out.sort(function(p, q) { return q.DateEarned - p.DateEarned; });
        recent = out.slice(0, 4);
    }
    function recentSoon() { Qt.callLater(refreshRecent); }
    Connections { target: cheevosData.raGameCheevos; onCountChanged: page.recentSoon() }
    Connections { target: cheevosData; onCurrentGameDetailsChanged: page.recentSoon() }
    // (and, build 476, back at the top, on the buttons)
    onVisibleChanged: if (visible) { recentSoon(); zone = "buttons"; scrollAnim.stop(); flick.contentY = 0; }
    Component.onCompleted: recentSoon()
    function badgeOf(a) {
        if (a.Source === "steam" || a.Source === "xbox") return a.Icon || "";
        return a.BadgeName ? "https://media.retroachievements.org/Badge/" + a.BadgeName + ".png" : "";
    }
    // DateEarned 1: unlocked, date unknown (some Xbox 360 unlocks).
    function whenOf(a) { return a.DateEarned > 1 ? cheevosData.timeAgo(a.DateEarned) : ""; }

    // About: your library's metadata first, then the source's.
    readonly property var srcAbout: isXbox ? (xboxData.gameAbout || {}) : isSteam ? (steamData.gameAbout || {})
        : { desc: "", dev: det.Developer || "", pub: det.Publisher || "", rel: det.Released || "", genre: det.Genre || "" }
    function clean(t) { return String(t || "").replace(/\s+/g, " ").trim(); }
    readonly property string aboutText: {
        var lg = localGame;
        var t = lg ? clean(lg.description || lg.summary) : "";
        return t !== "" ? t : clean(srcAbout.desc);
    }
    function yearOf(v) {
        var s = String(v || "");
        var m = s.match(/(19|20)\d\d/);
        return m ? m[0] : "";
    }
    readonly property var facts: {
        var lg = localGame, a = srcAbout, out = [];
        var dev = (lg && lg.developer) || a.dev || "", pub = (lg && lg.publisher) || a.pub || "";
        var rel = lg && lg.releaseYear > 0 ? String(lg.releaseYear) : yearOf(a.rel);
        var genre = (lg && lg.genre) || a.genre || "";
        if (dev) out.push({ k: "Developer", v: dev });
        if (pub && pub !== dev) out.push({ k: "Publisher", v: pub });
        if (rel) out.push({ k: "Released", v: rel });
        if (genre) out.push({ k: "Genre", v: genre });
        return out;
    }

    // ── Buttons ──────────────────────────────────────────────────────────
    readonly property string pinKey: localGame ? shelfId(localGame) : ""
    readonly property bool pinned: homePinned(pinKey)
    property string pinNote: ""
    Timer { id: pinNoteTimer; interval: 2600; onTriggered: page.pinNote = "" }
    readonly property string webUrl: isSteam ? "https://store.steampowered.com/app/" + (det.AppID || "")
        : isXbox ? xboxData.storeUrl(det.Title)
        : cheevosData.currentGameID > 0 ? "https://retroachievements.org/game/" + cheevosData.currentGameID : ""
    readonly property var buttons: {
        var out = [];
        if (localGame) out.push({ act: "pin", label: pinNote !== "" ? pinNote : pinned ? "Unpin from Home" : "Pin to Home", icon: "home_add" });   // (build 378: the pins' own words)
        if (localGame) out.push({ act: "launch", label: "Launch game", icon: "play_circle" });
        // (Build 486) An Xbox or Steam game you have no copy of: Launch game
        // hands it to an app on this device that plays it (streamRows).
        else if (streamRows.length > 0) out.push({ act: "stream", label: "Launch game", icon: "play_circle" });
        if (webUrl !== "") out.push({ act: "web", label: isSteam ? "See in Steam Store" : isXbox ? "See on xbox.com" : "See on RetroAchievements", icon: "link" });
        out.push({ act: "refresh", label: "Refresh", icon: "arrow_clockwise" });
        return out;
    }
    property int button: 0
    onButtonsChanged: if (button >= buttons.length) button = Math.max(0, buttons.length - 1)
    function press(i) {
        var b = buttons[i];
        if (!b) return;
        if (b.act === "pin") {
            var r = toggleHomePin(pinKey);
            playAccept();
            pinNote = r === "full" ? "Home is full (" + homePinCap + " pins)" : r === "added" ? "Pinned to Home" : r === "removed" ? "Unpinned from Home" : "";
            pinNoteTimer.restart();
        } else if (b.act === "launch") {
            if (progress) progress.launchOwnGame();
        } else if (b.act === "stream") {
            openStream();
        } else if (b.act === "web") {
            playAccept();
            console.log("[welcome] opening " + webUrl);
            Qt.openUrlExternally(webUrl);
        } else if (b.act === "refresh") {
            if (progress) progress.refresh();
        }
    }

    // ── Launch game for a game you have no copy of (build 486) ──────────
    // The single achievement view's "Play with streaming", reused: the apps
    // Pegasus imported that play it (theme.qml streamApps, read with the
    // app list, not here; streamplan.js rows: Xbox: Better xCloud, Xbox Game
    // Pass, the Xbox app, GeForce NOW; Steam: Steam Link, Steam, GeForce
    // NOW; the single achievement view's pop-up offers the same), opened
    // by theme.qml launchStream: Better xCloud straight to an Xbox Cloud
    // Gaming game (its bxc://play link, when the game is in the cloud list),
    // every other app on its home (no other app has a documented link). One
    // app: it opens at once; more: RAStreamMenu, the More options look. On
    // Android only: elsewhere there are no such apps (streamAny's rule).
    readonly property bool isExt: isSteam || isXbox
    property string streamFor: ""
    property string streamPid: ""
    property var streamInCloud: null
    readonly property var streamGame: ({ source: isXbox ? "xbox" : "steam", title: String(det.Title || ""), productId: streamPid,
                                         inCloud: !isXbox ? false : streamFor === cheevosData.pageKey ? streamInCloud : null })
    readonly property var streamRows: platform.isAndroid && isExt && !localGame && StreamPlan.anyFor(isXbox ? "xbox" : "steam", streamApps)
                                      ? StreamPlan.rows(streamGame, streamApps) : []
    function openStream() {
        var rows = streamRows;
        if (rows.length === 0) return;
        playAccept();
        // Is it in Xbox Cloud Gaming (for Better xCloud's game link)? Asked
        // once per game, as the pop-up does (XboxData.cloudCheck).
        if (isXbox && streamApps.bxc >= 0 && streamFor !== cheevosData.pageKey) {
            var key = cheevosData.pageKey;
            streamFor = key; streamPid = ""; streamInCloud = null;
            xboxData.cloudCheck(parseInt(det.TitleID) || 0, function(pid, yes) { if (page.streamFor !== key) return; page.streamPid = pid; page.streamInCloud = yes; });
        }
        if (rows.length === 1) { launchStream(rows[0], streamGame); return; }
        streamMenu.show();
    }
    // (Build 487) While it's open the pill shows nothing, as the single
    // achievement view's pop-up (AchievementsView), and X doesn't refresh.
    readonly property bool menuOpen: streamMenu.open
    RAStreamMenu {
    id: streamMenu
        parent: page.parent
        title: page.streamGame.title
        rows: open ? page.streamRows : []
        onPicked: { streamMenu.open = false; streamMenu.focus = false; page.forceActiveFocus(); launchStream(row, page.streamGame); }
        onClosed: { streamMenu.open = false; streamMenu.focus = false; playBack(); page.forceActiveFocus(); }
    }

    // ── Background ───────────────────────────────────────────────────────
    Rectangle { anchors.fill: parent; color: page.lower }

    // ── Focus and scrolling (build 476) ──────────────────────────────────
    // zone: "buttons", "recent" (row recentIdx) or "about". Everything below
    // scrolls in one Flickable; the tabs (AchievementsView's header, about
    // vpx(80)) and the pill (helpPad) sit over it, so "shown" means between
    // those, with a vpx(24) margin.
    property string zone: "buttons"
    property int recentIdx: 0
    onRecentChanged: if (recentIdx >= recent.length) recentIdx = Math.max(0, recent.length - 1)
    readonly property real topInset: vpx(80)
    readonly property real edge: vpx(24)
    function maxY() { return Math.max(0, flick.contentHeight - flick.height); }
    function scrollTo(y) {
        y = Math.max(0, Math.min(maxY(), y));
        scrollAnim.stop();
        if (Math.abs(y - flick.contentY) < 1) return;
        scrollAnim.from = flick.contentY; scrollAnim.to = y; scrollAnim.start();
    }
    // Just enough to show all of it (its top first when it's taller than the view).
    function ensureShown(it) {
        if (!it) return;
        var y = it.mapToItem(content, 0, 0).y;
        var top = y - edge - topInset, bottom = y + it.height + edge + helpPad - flick.height;
        if (top < flick.contentY) scrollTo(top);
        else if (bottom > flick.contentY) scrollTo(Math.min(bottom, top));
    }
    function focusZone(z, sound) {
        zone = z;
        if (sound) playNav();
        if (z === "buttons") ensureShown(buttonRow);
        else if (z === "about") ensureShown(aboutBlock);
        else ensureShown(recentRep.itemAt(recentIdx));
    }
    // A new game (or back on the page): its top, on the buttons.
    Connections { target: cheevosData; onPageKeyChanged: { page.zone = "buttons"; scrollAnim.stop(); flick.contentY = 0; } }

    Flickable {
    id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.height
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        clip: true
        NumberAnimation { id: scrollAnim; target: flick; property: "contentY"; duration: 200; easing.type: Easing.OutQuad }
    Item {
    id: content
        width: flick.width
        height: Math.max(flick.height, Math.max(recentCol.y + recentCol.height, aboutBlock.y + aboutBlock.height) + edge + helpPad)
    // (Build 483) The band: RAArtBand.qml, shared with the Feed (the fan
    // art soft and dimmed, the accent band with no art).
    RAArtBand {
    id: artBand
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: page.bandH
        game: page.localGame
        details: page.det
        topBlurH: vpx(80)                                 // (build 487: blurred behind the tab bar)
    }

    // ── The game ─────────────────────────────────────────────────────────
    Item {
    id: art
        // (Build 482) 227 px tall at 1080p, its top at 240 px, its left edge
        // in line with the content column below (vpx(100)).
        x: vpx(100); y: vpx(160)
        height: vpx(151)
        // As wide as the picture's own shape makes it (a tall box, a square
        // tile, a wide header), within reason.
        width: artImg.status === Image.Ready && artImg.implicitHeight > 0
               ? Math.max(vpx(101), Math.min(vpx(270), Math.round(height * artImg.implicitWidth / artImg.implicitHeight))) : vpx(151)
        Rectangle { anchors.fill: parent; radius: page.corner; color: Qt.rgba(0, 0, 0, 0.22); visible: artImg.status !== Image.Ready }
        Image {
        id: artImg
            anchors.fill: parent
            source: page.boxArt
            fillMode: Image.PreserveAspectFit
            asynchronous: true; smooth: true
            sourceSize: Qt.size(decodePxFor(vpx(270)), decodePxFor(vpx(151)))
            visible: artRound.failed                  // (build 506) drawn rounded below; square only if the shader can't run
        }
        RoundedArt { id: artRound; anchors.fill: artImg; source: artImg; radius: page.corner
                     visible: !failed && artImg.status === Image.Ready }
    }
    Column {
        // (Build 482) The title's capitals start level with the box art's top
        // (the text box has its ascent above them, hence the pull up).
        anchors { left: art.right; leftMargin: vpx(22); right: parent.right; rightMargin: vpx(100); top: art.top; topMargin: -vpx(13) }
        spacing: vpx(6)
        Text {
            width: parent.width; elide: Text.ElideRight
            text: det.Title || (raDetailsGame ? raDetailsGame.title : "Loading…")      // from a details page while RA looks the game up: that game's own title
            color: page.ink
            font.family: titleFont.name; font.pixelSize: fpx(41); font.bold: true      // (482: capitals ~45 px at 1080p, as Xbox's)
        }
        Row {
            spacing: vpx(8)
            SourceLogo {
                key: page.isSteam ? "steam" : page.isXbox ? "xbox" : "ra"; size: vpx(18)
                anchors.verticalCenter: parent.verticalCenter
                opacity: 0.9
            }
            Text {
                text: page.platformLine
                color: page.ink; opacity: 0.9
                font.family: bodyFont.name; font.pixelSize: fpx(15)          // (482: ~16 px capitals)
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Text {
            text: page.progressLine
            visible: text !== ""
            color: page.ink; opacity: 0.8
            font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
    }

    Row {
    id: buttonRow
        // (Build 482) Top at 519 px at 1080p, 66 px tall, 12 px apart.
        x: vpx(100); y: vpx(346)
        spacing: vpx(8)
        Repeater {
            model: page.buttons
            delegate: Rectangle {
                readonly property bool hot: page.zone === "buttons" && page.button === index && page.activeFocus
                width: bRow.implicitWidth + vpx(36); height: vpx(44)
                radius: page.corner
                // (Build 506) The focused one: the theme's focus frame (ring,
                // gap, glow), in page.ringColor (was a square white border).
                color: hot ? Qt.rgba(0, 0, 0, 0.46) : Qt.rgba(0, 0, 0, 0.30)
                Loader {
                    anchors.fill: parent; z: 5
                    active: parent.hot
                    // (the frame reaches outward from the Item it fills, as RAFocus)
                    sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: page.corner; accent: page.ringColor; glowStrength: tileHaloLive ? 0.45 : 0 } }
                }
                Row {
                id: bRow
                    anchors.centerIn: parent
                    spacing: vpx(10)
                    RAIcon {
                        size: vpx(20); anchors.verticalCenter: parent.verticalCenter
                        layer.enabled: false            // always light: the button is dark on any accent
                        source: "../assets/images/fluent/" + modelData.icon + ".svg"
                    }
                    Text {
                        text: modelData.label
                        color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(16)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                TapHandler { onTapped: { page.button = index; page.zone = "buttons"; page.forceActiveFocus(); page.press(index); } }
            }
        }
    }

    // ── Recent activity ──────────────────────────────────────────────────
    Text {
    id: recentHead
        // (Build 482) Capitals ~25 px, starting ~34 px under the band, as Xbox's.
        x: vpx(100); y: page.bandH + vpx(13)
        text: "Recent activity"
        color: page.lowInk; font.family: titleFont.name; font.pixelSize: fpx(23)
    }
    Column {
    id: recentCol
        anchors { left: recentHead.left; top: recentHead.bottom; topMargin: vpx(12) }
        width: parent.width * 0.36
        spacing: vpx(8)
        Repeater {
        id: recentRep
            model: page.recent
            delegate: Rectangle {
                width: recentCol.width; height: vpx(62)
                radius: page.corner; color: page.rowColor
                // (Build 476) Focusable, framed as the Feed's cards; a tap focuses it.
                RAFocus { radius: page.corner; on: page.zone === "recent" && page.recentIdx === index && page.activeFocus }
                TapHandler { onTapped: { page.forceActiveFocus(); page.recentIdx = index; page.focusZone("recent", true); } }
                Image {
                id: rIcon
                    x: vpx(6); anchors.verticalCenter: parent.verticalCenter
                    width: vpx(50); height: width
                    source: page.badgeOf(modelData)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true; smooth: modelData.Source === "steam" || modelData.Source === "xbox"
                    sourceSize: Qt.size(hrpx(128), hrpx(128))
                }
                Column {
                    anchors { left: rIcon.right; leftMargin: vpx(14); right: rWhen.left; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
                    spacing: vpx(1)
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.Title; color: page.lowInk; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: modelData.Description
                        color: page.lowInk2; font.family: bodyFont.name; font.pixelSize: fpx(13)
                    }
                }
                Text {
                id: rWhen
                    anchors { right: parent.right; rightMargin: vpx(12); top: parent.top; topMargin: vpx(8) }
                    text: page.whenOf(modelData)
                    color: page.lowInk2; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
            }
        }
        Text {
            visible: page.recent.length === 0
            width: parent.width; wrapMode: Text.WordWrap
            text: !det.Loaded ? (cheevosData.statusText !== "" && cheevosData.statusText.length < 60 ? cheevosData.statusText : "Loading…")
                              : "Nothing unlocked in this game yet."
            color: page.lowInk2; font.family: bodyFont.name; font.pixelSize: fpx(16)
        }
    }

    // ── About ────────────────────────────────────────────────────────────
    Text {
    id: aboutHead
        x: parent.width * 0.47; y: recentHead.y
        text: "About this game"
        color: page.lowInk; font.family: titleFont.name; font.pixelSize: fpx(23)
    }
    // (Build 476) One focusable block: the whole description and every fact.
    Column {
    id: aboutBlock
        anchors { left: aboutHead.left; top: aboutHead.bottom; topMargin: vpx(12); right: parent.right; rightMargin: vpx(100) }
        spacing: vpx(14)
        TapHandler { onTapped: { page.forceActiveFocus(); page.focusZone("about", true); } }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            lineHeight: 1.12
            text: page.aboutText !== "" ? page.aboutText : "No description for this game."
            color: page.aboutText !== "" ? page.lowInk : page.lowInk2
            font.family: bodyFont.name; font.pixelSize: fpx(16)
        }
        Column {
            width: parent.width
            spacing: vpx(4)
            Repeater {
                model: page.facts
                delegate: Row {
                    spacing: vpx(10)
                    Text { width: vpx(96); text: modelData.k; color: page.lowInk3; font.family: bodyFont.name; font.pixelSize: fpx(14) }
                    Text {
                        width: Math.min(implicitWidth, aboutHead.parent.width * 0.53 - vpx(210)); elide: Text.ElideRight
                        text: modelData.v; color: page.lowInk; font.family: bodyFont.name; font.pixelSize: fpx(14)
                    }
                }
            }
        }
    }

    RAFocus { anchors.fill: aboutBlock; anchors.margins: -vpx(10); radius: page.corner; on: page.zone === "about" && page.activeFocus }
    }   // content
    }   // flick

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onLeftPressed: {
        event.accepted = true;
        if (zone === "buttons") { if (button > 0) { button--; playNav(); } }
        else if (zone === "about" && recent.length > 0) focusZone("recent", true);       // the row you left
    }
    Keys.onRightPressed: {
        event.accepted = true;
        if (zone === "buttons") { if (button < buttons.length - 1) { button++; playNav(); } }
        else if (zone === "recent") focusZone("about", true);
    }
    Keys.onUpPressed: {
        event.accepted = true;
        if (zone === "buttons") { scrollTo(0); page.exitUp(); return; }
        if (zone === "recent") {
            if (recentIdx > 0) { recentIdx--; focusZone("recent", true); }
            else focusZone("buttons", true);                                              // the button you left
            return;
        }
        // About: back up through it first, then out to the buttons.
        var top = aboutBlock.mapToItem(content, 0, 0).y - edge - topInset;
        if (top < flick.contentY - 1) scrollTo(Math.max(top, flick.contentY - flick.height / 3));
        else focusZone("buttons", true);
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (zone === "buttons") { if (recent.length > 0) { recentIdx = 0; focusZone("recent", true); } else focusZone("about", true); return; }
        if (zone === "recent") { if (recentIdx < recent.length - 1) { recentIdx++; focusZone("recent", true); } return; }
        // About taller than the view: down through it a third of the screen at a time.
        var bottom = aboutBlock.mapToItem(content, 0, 0).y + aboutBlock.height + edge + helpPad - flick.height;
        if (bottom > flick.contentY + 1) scrollTo(Math.min(bottom, flick.contentY + flick.height / 3));
    }
    Keys.onPressed: {
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        // A: the focused button. (A Recent activity row: nothing; the Progress
        // page has no call to open a given achievement's details.)
        if (api.keys.isAccept(event) && !event.isAutoRepeat) { event.accepted = true; if (zone === "buttons") press(button); }
    }
}
