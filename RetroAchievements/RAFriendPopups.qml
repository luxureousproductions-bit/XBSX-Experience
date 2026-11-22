// XBSX-Experience – RAFriendPopups.qml
// The theme's toast, theme-wide (theme.qml owns the one instance), after
// the console's: "Welcome back <name>" at a cold start, and a pop-up when
// an Xbox or a Steam friend signs in. (Builds 244-246 popped friends'
// unlocks, screenshots and clips; build 247 took those out: no pop-up for
// what friends unlock, and nothing here asks RetroAchievements or reads
// Xbox's activity feed any more.)
//
// Friend sign-ins. A friend who was offline at the last look and is online
// now. Presence is what the theme already loads for Social:
//   Xbox   xboxData.loadFriends  (online comes with the friends list: one
//          OpenXBL request), asked at most every 10 minutes
//   Steam  steamData.loadFriends (personastate: one request per 100
//          friends; then, as that function always does, the unlocks of up
//          to 8 friends who are in a game, kept 10 minutes), asked at most
//          every 5 minutes
// Only signed-in services, only while the theme is on screen (not during
// the intro, not while a game runs). Those functions keep their own
// throttles; Social's timers are untouched, and whatever fills a friends
// list (these checks, or Social itself) is looked at here when it arrives.
// Steam's Away / Busy / Snooze all count as online: Away to Online is not a
// sign-in.
//
// Rules. The first look at a service after the theme starts pops nothing
// (it only notes who is online). The same friend pops at most once every
// two hours. More than 3 at once: one summary ("Sam and 4 others are
// online"). One toast at a time, queued; the Welcome back toast goes
// first. Each stays fully open for 6 seconds, counted from when its words
// are in (longer words: a little more, to 9), and the next waits until it
// has closed.
//
// Opening. The right stick's click (R3: nothing else uses it) while a
// pop-up is up, or a tap on it: Social's Friends list, on that friend
// (theme.qml openFriendPopup, AchievementsView.takePopup). The summary
// opens the Friends list. The toast never takes the focus.
//
// Settings > Audio > Friend sign-in pop-ups (on by default; the key is
// still "Friend pop-ups"): off stops these checks and pop-ups. The Welcome
// back toast doesn't depend on it. The sound is the theme's toast chime,
// only with "Welcome & achievement toasts" on.

import QtQuick 2.15
import "../Global"

Item {
id: pops

    // theme.qml: the intro is up, a game is launching or running.
    property bool blocked: false
    readonly property bool on: { var e = settingsEpoch; return settingsStore.get("Friend pop-ups", "Yes") !== "No"; }
    readonly property bool active: on && !blocked && appActive
    // The toast itself can show (the welcome toast doesn't depend on the
    // setting; friends' sign-ins and the checks do: `active`).
    readonly property bool ready: !blocked && appActive

    // How often each service is asked; how long one friend stays quiet
    // after popping; how long a sign-in may wait (behind a game) and still
    // be news.
    readonly property int steamEvery:  5 * 60 * 1000
    readonly property int xboxEvery:  10 * 60 * 1000
    readonly property int quietMs:     2 * 60 * 60 * 1000
    readonly property int freshMs:    15 * 60 * 1000
    readonly property int tickMs:     30 * 1000
    // How long a toast stays fully open, counted from when its words are in
    // (not from when it starts: the way in takes 1.7 s of its own). Six
    // seconds for up to four words; 300 ms more for each word past that (a
    // steady reader's pace), to nine at most. Real time: not animMs.
    readonly property int showMs:     6000
    readonly property int wordMs:     300
    readonly property int showMaxMs:  9000
    function holdFor(c) {
        var n = (line1(c) + " " + line2(c)).trim().split(/\s+/).length;
        return Math.min(showMaxMs, showMs + Math.max(0, n - 4) * wordMs);
    }
    // (builds 244-246 kept the newest unlock seen per service: not used any more)
    Component.onCompleted: if (api.memory.has("Friend pop-ups: seen")) api.memory.unset("Friend pop-ups: seen")

    // ── Checks ───────────────────────────────────────────────────────────
    property var lastAsk: ({ steam: 0, xbox: 0 })
    Timer {
        interval: pops.tickMs; repeat: true
        running: pops.active
        onTriggered: pops.checkDue()
    }
    function due(svc, every) {
        var now = Date.now();
        if (now - lastAsk[svc] < every) return false;
        var l = lastAsk; l[svc] = now; lastAsk = l;
        return true;
    }
    function checkDue() {
        if (!active) return;
        steamData.reload(); xboxData.reloadIfChanged();      // (both skip when nothing saved has changed)
        if (xboxData.socialOn && due("xbox", xboxEvery)) { console.log("[popups] asking Xbox who is online"); xboxData.loadFriends(false); }
        if (steamData.configured && due("steam", steamEvery)) { console.log("[popups] asking Steam who is online"); steamData.loadFriends(false); }
    }
    // (a list has just been read: its state turns to 2 right after the list is set)
    Connections { target: steamData; onFriendsStateChanged: if (steamData.friendsState === 2) pops.look("steam", steamData.friends) }
    Connections { target: xboxData;  onFriendsStateChanged: if (xboxData.friendsState === 2) pops.look("xbox", xboxData.friends) }

    // ── Who signed in ────────────────────────────────────────────────────
    property var wasOnline: ({})              // service -> { friend id: online at the last look }; absent: not looked at yet
    property var lastPop: ({})                // "service:id" -> when that friend last popped
    function gameOf(svc, f) { return svc === "xbox" ? (f.playing ? String(f.game || "") : "") : (f.gameId ? String(f.game || "") : ""); }
    function look(svc, list) {
        if (!on) return;
        var before = wasOnline[svc], nowOn = {}, i, now = Date.now(), fresh = [];
        for (i = 0; i < list.length; i++) nowOn[list[i].id] = list[i].online === true;
        var w = wasOnline; w[svc] = nowOn; wasOnline = w;
        if (before === undefined) {
            // The first look after the theme starts: nothing pops.
            var n = 0; for (var k in nowOn) if (nowOn[k]) n++;
            console.log("[popups] " + svc + ": first look, " + n + " of " + list.length + " online noted, nothing popped");
            return;
        }
        for (i = 0; i < list.length; i++) {
            var f = list[i], key = svc + ":" + f.id;
            // Offline at the last look, online now. (Someone new to the
            // list is only noted; so is anyone who popped in the last two hours.)
            if (!f.online || before[f.id] !== false) continue;
            if (lastPop[key] && now - lastPop[key] < quietMs) { console.log("[popups] " + svc + ": " + f.name + " is online again, popped less than two hours ago: quiet"); continue; }
            fresh.push({ svc: svc, id: String(f.id), name: String(f.name || "") !== "" ? String(f.name) : "A friend", avatar: String(f.avatar || ""),
                         game: gameOf(svc, f), summary: false, ms: now });
        }
        if (fresh.length === 0) return;
        var lp = lastPop; for (i = 0; i < fresh.length; i++) lp[svc + ":" + fresh[i].id] = now; lastPop = lp;
        console.log("[popups] " + svc + ": " + fresh.length + " signed in");
        var q = queue.slice();
        if (fresh.length > 3) {
            var others = fresh.length - 1;
            q.push({ svc: svc, id: "", name: fresh[0].name, avatar: fresh[0].avatar, game: "", summary: true, ms: now,
                     line: fresh[0].name + " and " + others + (others === 1 ? " other" : " others") + " are online" });
        } else for (i = 0; i < fresh.length; i++) q.push(fresh[i]);
        queue = q;
        next();
    }

    // ── One at a time ────────────────────────────────────────────────────
    property var queue: []
    property var current: null
    readonly property bool showing: current !== null
    function next() {
        if (current !== null || !ready || queue.length === 0) return;
        var q = queue.slice(), c = q.shift(), now = Date.now();
        // (waited too long behind a game: not news any more; sign-ins with the setting off: dropped)
        while (c && (now - c.ms >= freshMs || (!c.welcome && !on))) c = q.shift();
        queue = q;
        if (!c) return;
        current = c;                           // (the card comes in, and says when its words are in: wordsIn)
        if (!c.welcome) popupSound();          // (the welcome toast's sound is the startup chime, already playing)
        console.log("[popups] showing: " + line1(c) + " / " + line2(c) + stamp());
    }
    // ── Welcome back (theme.qml, with the startup chime) ─────────────────
    // The same toast at a cold start: "Welcome back <name>", your picture
    // on the disc. Nothing to open: no R3, no tap. First in line.
    function welcome() {
        var q = queue.slice();
        q.unshift({ welcome: true, summary: false, ms: Date.now() });
        queue = q;
        next();
    }
    // The hold starts when the card is fully open, and the next toast only
    // once this one has closed (builds 244-248: the six seconds ran from
    // the start, the way in included, and the next came 500 ms after the
    // hold, under a 700 ms close).
    property real heldAt: 0
    function stamp() { return " [t " + (Date.now() % 1000000) + "]"; }      // (ms, for timing a log by)
    function wordsIn() {
        if (current === null) return;
        hideTimer.interval = holdFor(current); hideTimer.restart(); heldAt = Date.now();
        console.log("[popups] words in: holding " + hideTimer.interval + " ms" + stamp());
    }
    function closed() {
        console.log("[popups] closed" + (queue.length > 0 ? " (" + queue.length + " waiting)" : "") + stamp());
        if (current === null) gap.restart();
    }
    function dismiss() {
        hideTimer.stop();
        if (current !== null && heldAt > 0) console.log("[popups] closing after " + (Date.now() - heldAt) + " ms fully open" + stamp());
        heldAt = 0; current = null;
        // (it closes, then says so: closed. Not on screen, behind a game: nothing to wait for.)
        if (!card.visible) gap.restart();
    }
    Timer { id: hideTimer; interval: pops.showMs; onTriggered: pops.dismiss() }
    Timer { id: gap; interval: 300; onTriggered: pops.next() }
    onReadyChanged: if (ready) next()
    // The setting turned off: no sign-in waits or stays up (and who is
    // online is forgotten, so turning it back on starts with a first look).
    onOnChanged: if (!on) {
        queue = queue.filter(function(c) { return c.welcome === true; });
        if (current && !current.welcome) { hideTimer.stop(); heldAt = 0; current = null; }
        wasOnline = ({});
    }
    // R3 or a tap: where it goes (theme.qml).
    function open() {
        var c = current;
        if (!c || c.welcome) return;
        dismiss();
        openFriendPopup(c);
    }

    function line1(c) {
        if (!c) return "";
        if (c.welcome) { var n = welcomeProfile().name; return n !== "" ? "Welcome back " + n : "Welcome back"; }
        return c.summary ? c.line : c.name + " is online";
    }
    function line2(c) {
        if (!c || c.welcome) return "";
        if (c.summary) return "Open the Friends list";
        return c.game !== "" ? "Playing " + c.game : "";
    }
    function svcOf(c) { return !c ? "" : c.welcome ? welcomeProfile().svc : c.svc; }
    function avatarOf(c) {
        if (!c) return "";
        return c.welcome ? welcomeProfile().avatar : String(c.avatar || "");
    }

    // ── The pop-up ───────────────────────────────────────────────────────
    // After the console's "Achievement unlocked" toast (a recording of it
    // was the reference), bottom centre, clear of the button prompts:
    //   in   a disc grows out of nothing behind a bright ring, a little past
    //        its size and back, with the service's logo on it; then the pill
    //        opens out of the disc to both sides; the friend's picture takes
    //        the logo's place and the words fade in;
    //   out  the words fade, the pill closes back into the disc, the disc
    //        shrinks away.
    // A pill with round ends in accentMid, the disc at its left end in the
    // accent itself, the ring a lighter accent (the console's three greens,
    // in your accent's own). At about two thirds of the console's pace.
    // It is never given the focus.
    Item {
    id: card
        // (what it last showed, so the words stay while it closes)
        property var shown: null
        readonly property bool up: pops.showing && pops.ready
        onUpChanged: {
            if (up) { shown = pops.current; outAnim.stop(); inAnim.restart(); }
            else if (visible) { inAnim.stop(); outAnim.restart(); }
        }
        visible: false
        readonly property color ink: "white"
        // The pill is as wide as its words (build 247 and before: never
        // under vpx(400), so a short name sat in a long pill), up to maxW;
        // past that the words are cut short with "…".
        readonly property bool welcome: shown !== null && shown.welcome === true
        readonly property real maxW: Math.min(parent.width - vpx(60), vpx(640))
        readonly property real textMax: maxW - height - vpx(34) - (r3Row.visible ? r3Row.width + words.spacing : 0)
        readonly property real fullW: Math.min(maxW, height + words.implicitWidth + vpx(34))
        // The animation's four dials.
        property real disc: 0            // the disc's size, 0..1 (past 1 on the way in)
        property real ring: 0            // the ring: its size (of the disc's) ...
        property real ringGlow: 0        // ... and how much of it shows
        property real open: 0            // the pill: 0 the disc alone, 1 full width
        property real ink1: 0            // the words
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - vpx(74)
        height: vpx(64)
        width: height + (fullW - height) * open

        SequentialAnimation {
        id: inAnim
            ScriptAction { script: { card.disc = 0; card.ring = 0.4; card.ringGlow = 1; card.open = 0; card.ink1 = 0; card.visible = true; } }
            ParallelAnimation {
                NumberAnimation { target: card; property: "disc"; from: 0.25; to: 1.1; duration: animMs(480); easing.type: Easing.OutCubic }
                NumberAnimation { target: card; property: "ring"; from: 0.4; to: 1.32; duration: animMs(520); easing.type: Easing.OutCubic }
                SequentialAnimation {
                    PauseAnimation { duration: animMs(300) }
                    NumberAnimation { target: card; property: "ringGlow"; to: 0; duration: animMs(220) }
                }
            }
            NumberAnimation { target: card; property: "disc"; to: 1; duration: animMs(240); easing.type: Easing.InOutQuad }
            PauseAnimation { duration: animMs(60) }
            NumberAnimation { target: card; property: "open"; to: 1; duration: animMs(640); easing.type: Easing.OutCubic }
            NumberAnimation { target: card; property: "ink1"; to: 1; duration: animMs(260) }
            ScriptAction { script: pops.wordsIn() }
        }
        SequentialAnimation {
        id: outAnim
            NumberAnimation { target: card; property: "ink1"; to: 0; duration: animMs(140) }
            NumberAnimation { target: card; property: "open"; to: 0; duration: animMs(360); easing.type: Easing.InCubic }
            NumberAnimation { target: card; property: "disc"; to: 0; duration: animMs(200); easing.type: Easing.InCubic }
            ScriptAction { script: { card.visible = false; pops.closed(); } }
        }

        // The ring, behind everything.
        Rectangle {
            x: card.height / 2 - width / 2; y: card.height / 2 - height / 2
            width: card.height * card.ring; height: width; radius: width / 2
            color: Qt.lighter(theme.accent, 1.7)
            opacity: card.ringGlow
        }
        // The pill (it opens out of the disc, which is drawn over its left end).
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            visible: card.open > 0
            color: theme.accentMid
        }
        // The disc at its left end: the service's logo first, then the
        // friend's picture (the logo moves to its corner).
        Item {
        id: discItem
            width: card.height; height: width
            scale: card.open > 0 ? 1 : card.disc
            visible: card.disc > 0
            Rectangle { anchors.fill: parent; radius: width / 2; color: theme.accent }
            SourceLogo {
                anchors.centerIn: parent
                key: pops.svcOf(card.shown); size: vpx(30)
                // (the Welcome back toast has no service logo: it isn't a service's news)
                opacity: card.welcome ? 0 : 1 - Math.min(1, card.open * 2.5)
            }
            Item {
            id: faceBox
                anchors { fill: parent; margins: vpx(5) }
                opacity: Math.max(0, Math.min(1, card.open * 2.5 - 0.6))
                Rectangle { anchors.fill: parent; radius: width / 2; color: Qt.rgba(0, 0, 0, 0.3) }
                XImg {
                id: face
                    anchors.fill: parent
                    visible: false
                    want: card.shown ? pops.avatarOf(card.shown) : ""
                    px: 96
                    sourceSize: Qt.size(hrpx(108), hrpx(108))
                    fillMode: Image.PreserveAspectCrop
                }
                RoundedArt { anchors.fill: parent; source: face; crop: true; radius: width / 2; visible: face.status === Image.Ready }
                RAIcon { visible: face.status !== Image.Ready; anchors.centerIn: parent; size: vpx(26); source: "../assets/images/fluent/person.svg" }
                Rectangle {
                    visible: !card.welcome
                    anchors { right: parent.right; bottom: parent.bottom; rightMargin: -vpx(4); bottomMargin: -vpx(2) }
                    width: vpx(22); height: width; radius: width / 2
                    color: "#1c1c1c"
                    SourceLogo { anchors.centerIn: parent; key: pops.svcOf(card.shown); size: vpx(13) }
                }
            }
        }
        // The words, and how to open it.
        Row {
        id: words
            x: card.height + vpx(12)
            anchors.verticalCenter: parent.verticalCenter
            opacity: card.ink1
            spacing: vpx(14)
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: vpx(1)
                Text {
                    width: Math.min(implicitWidth, card.textMax); elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: pops.line1(card.shown)
                    color: card.ink; font.family: titleFont.name; font.pixelSize: fpx(16)
                }
                Text {
                    visible: text !== ""
                    width: Math.min(implicitWidth, card.textMax); elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: pops.line2(card.shown)
                    color: card.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(14)
                }
            }
            // The right stick's click (the glyph is Pegasus' own for a stick
            // click; "R3" says which stick).
            Row {
            id: r3Row
                visible: !card.welcome                                // (the welcome toast opens nothing)
                anchors.verticalCenter: parent.verticalCenter
                spacing: vpx(6)
                Image {
                    width: vpx(28); height: width
                    anchors.verticalCenter: parent.verticalCenter
                    source: "../assets/images/controller/9.png"
                    sourceSize: Qt.size(hrpx(48), hrpx(48))
                    smooth: true
                }
                Text { text: "R3  Open"; color: card.ink; font.family: bodyFont.name; font.pixelSize: fpx(14); anchors.verticalCenter: parent.verticalCenter }
            }
        }
        MouseArea { anchors.fill: parent; enabled: card.up && !(card.shown && card.shown.welcome); onClicked: pops.open() }
    }
}
