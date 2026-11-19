// XBSX-Experience – RAFriendPopups.qml
// Friend pop-ups, theme-wide (theme.qml owns the one instance): a small
// notification, after the console's, when someone you follow on
// RetroAchievements, an Xbox friend or a Steam friend unlocks an
// achievement, or an Xbox friend shares a screenshot or a clip.
//
// Checks. While the theme is on screen (not during the intro, not while a
// game runs) each signed-in service is read with the function Social
// already uses, no oftener than:
//   Xbox   every 10 min  xboxData.loadActivity (one OpenXBL request)
//   Steam  every 5 min   steamData.loadFriends (presence, one request per
//                        100 friends; then, as always, the unlocks of up
//                        to 8 friends who are in a game, kept 10 minutes)
//   RA     every 15 min  cheevosData.loadFeed (one request per person you
//                        follow, at most 40, and one for you); the follow
//                        list is read once (loadSocial) when the RA page
//                        hasn't been opened yet this session
// Those functions keep their own throttles and caches; Social's timers and
// the feeds' parsing are untouched. A service that isn't signed in is never
// asked. Whatever fills a feed (these checks, or Social itself) is looked
// at here when it arrives.
//
// What pops. Friends' unlocks (RA, Xbox, Steam) and Xbox friends'
// screenshots and clips; never your own, never posts or who is online. Only
// items newer than the newest one seen for that service and under 15
// minutes old. The first look at a service after the theme starts pops
// nothing (it only notes the newest). The newest seen is kept per service
// in api.memory ("Friend pop-ups: seen"), so it holds across restarts.
//
// No spam. One at a time, about 6 seconds each, queued. More than 3 new in
// one look: one summary ("Sam and 4 others unlocked achievements"), which
// opens Social's Activity feed.
//
// Opening. The right stick's click (R3: nothing else uses it) while a
// pop-up is up, or a tap on it. theme.qml routes it (openFriendPopup): an
// unlock opens as A on it in Social does (AchievementsView.openFriendUnlock),
// a screenshot or clip in Social's viewer. The pop-up never takes focus.
//
// Settings > Audio > Friend pop-ups (on by default): off stops the checks
// and the pop-ups. The sound is the theme's own toast chime, only with
// "Achievement/Welcome Toast" on.

import QtQuick 2.15
import "../Global"

Item {
id: pops

    // theme.qml: the intro is up, a game is launching or running.
    property bool blocked: false
    readonly property bool on: { var e = settingsEpoch; return settingsStore.get("Friend pop-ups", "Yes") !== "No"; }
    readonly property bool active: on && !blocked && appActive

    // How often each service is asked, and how old an item may be.
    readonly property int raEvery:    15 * 60 * 1000
    readonly property int steamEvery:  5 * 60 * 1000
    readonly property int xboxEvery:  10 * 60 * 1000
    readonly property int freshMs:    15 * 60 * 1000
    readonly property int tickMs:     30 * 1000
    readonly property int showMs:     6000
    readonly property string seenKey: "Friend pop-ups: seen"

    // ── Checks ───────────────────────────────────────────────────────────
    property var lastAsk: ({ ra: 0, steam: 0, xbox: 0 })
    property bool raWant: false               // the follow list is on its way: the feed follows it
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
        cheevosData.reload(); steamData.reload(); xboxData.reload();
        if (xboxData.socialOn && due("xbox", xboxEvery)) { console.log("[popups] asking Xbox"); xboxData.loadActivity(false); }
        if (steamData.configured && due("steam", steamEvery)) { console.log("[popups] asking Steam"); steamData.loadFriends(false); }
        if (cheevosData.raUserName !== "" && cheevosData.raApiKey !== "" && due("ra", raEvery)) {
            console.log("[popups] asking RetroAchievements");
            if (!cheevosData.socialLoaded) { raWant = true; cheevosData.loadSocial(); }
            else if (cheevosData.followingTotal < 0) raWant = true;
            else if (cheevosData.feedState !== 1) cheevosData.loadFeed();
        }
    }
    Connections {
        target: cheevosData
        onFollowingTotalChanged: if (pops.raWant && cheevosData.followingTotal >= 0) { pops.raWant = false; if (pops.active && cheevosData.feedState !== 1) cheevosData.loadFeed(); }
        onFeedChanged: pops.look("ra", cheevosData.feed)
    }
    Connections { target: steamData; onFriendFeedChanged: pops.look("steam", steamData.friendFeed) }
    Connections { target: xboxData;  onActivityChanged:   pops.look("xbox", xboxData.activity) }

    // ── What's new ───────────────────────────────────────────────────────
    property var primed: ({})                 // service -> looked at once this session
    function seenOf(svc) {
        var m = api.memory.has(seenKey) ? api.memory.get(seenKey) : null;
        return m && m[svc] ? m[svc] : 0;
    }
    function saveSeen(svc, ms) {
        var m = api.memory.has(seenKey) ? api.memory.get(seenKey) : null, o = { ra: 0, steam: 0, xbox: 0 };
        if (m) for (var k in o) o[k] = m[k] || 0;
        o[svc] = ms;
        api.memory.set(seenKey, o);
    }
    function kindOf(it) { return it.kind || "achievement"; }
    function mine(svc, it) {
        if (svc === "ra") return String(it.user || "").toLowerCase() === cheevosData.raUserName.toLowerCase();
        if (svc === "xbox") return (xboxData.auth && xboxData.auth.xuid && String(it.xuid) === String(xboxData.auth.xuid))
                                   || (xboxData.gamertag !== "" && it.user === xboxData.gamertag);
        return false;          // Steam's feed is friends only
    }
    function wanted(svc, it) {
        var k = kindOf(it);
        if (svc === "xbox") return k === "achievement" || k === "screenshot" || k === "clip";
        return k === "achievement";
    }
    function look(svc, list) {
        if (!on) return;
        var newest = 0, i, seen = seenOf(svc), now = Date.now();
        for (i = 0; i < list.length; i++) if (list[i].ms > newest) newest = list[i].ms;
        if (!primed[svc]) {
            // The first look after the theme starts: nothing pops.
            var p = primed; p[svc] = true; primed = p;
            if (newest > seen) saveSeen(svc, newest);
            console.log("[popups] " + svc + ": first look, " + list.length + " items noted, nothing popped");
            return;
        }
        var fresh = [];
        for (i = 0; i < list.length; i++) {
            var it = list[i];
            if (it.ms > seen && now - it.ms < freshMs && wanted(svc, it) && !mine(svc, it)) fresh.push(it);
        }
        if (newest > seen) saveSeen(svc, newest);
        if (fresh.length === 0) return;
        fresh.sort(function(a, b) { return a.ms - b.ms; });
        console.log("[popups] " + svc + ": " + fresh.length + " new");
        var q = queue.slice();
        if (fresh.length > 3) q.push(summaryOf(svc, fresh));
        else for (i = 0; i < fresh.length; i++) q.push({ svc: svc, item: fresh[i], summary: false, ms: fresh[i].ms });
        queue = q;
        next();
    }
    function nameOf(it) { return String(it.user || "") !== "" ? String(it.user) : "A friend"; }
    function summaryOf(svc, fresh) {
        var names = [], unlocks = true, i;
        for (i = fresh.length - 1; i >= 0; i--) {            // newest first
            if (names.indexOf(nameOf(fresh[i])) < 0) names.push(nameOf(fresh[i]));
            if (kindOf(fresh[i]) !== "achievement") unlocks = false;
        }
        var others = names.length - 1;
        var line = others === 0 ? names[0] + (unlocks ? " unlocked " + fresh.length + " achievements" : " shared " + fresh.length + " new things")
                 : names[0] + " and " + others + (others === 1 ? " other" : " others") + (unlocks ? " unlocked achievements" : " have new activity");
        return { svc: svc, item: fresh[fresh.length - 1], summary: true, line: line, ms: fresh[fresh.length - 1].ms };
    }

    // ── One at a time ────────────────────────────────────────────────────
    property var queue: []
    property var current: null
    readonly property bool showing: current !== null
    function next() {
        if (current !== null || !active || queue.length === 0) return;
        var q = queue.slice(), c = q.shift(), now = Date.now();
        while (c && now - c.ms >= freshMs) c = q.shift();      // (waited too long behind a game: not news any more)
        queue = q;
        if (!c) return;
        current = c;
        hideTimer.restart();
        popupSound();
        console.log("[popups] showing: " + line1(c) + " / " + line2(c));
    }
    function dismiss() { hideTimer.stop(); current = null; gap.restart(); }
    Timer { id: hideTimer; interval: pops.showMs; onTriggered: pops.dismiss() }
    Timer { id: gap; interval: 500; onTriggered: pops.next() }
    onActiveChanged: {
        if (active) next();
        else if (!on) { queue = []; hideTimer.stop(); current = null; }      // turned off: nothing waits
    }
    // R3 or a tap: where it goes (theme.qml).
    function open() {
        var c = current;
        if (!c) return;
        dismiss();
        openFriendPopup(c);
    }

    function line1(c) {
        if (!c) return "";
        if (c.summary) return c.line;
        var k = kindOf(c.item);
        return nameOf(c.item) + (k === "screenshot" ? " shared a screenshot" : k === "clip" ? " shared a clip" : " unlocked an achievement");
    }
    function line2(c) {
        if (!c) return "";
        if (c.summary) return "Open the Activity feed";
        var it = c.item, k = kindOf(it), g = String(it.game || "");
        if (k === "screenshot") return g;
        return String(it.title || "") + (g !== "" ? "  ·  " + g : "");
    }
    function avatarOf(c) {
        if (!c) return "";
        if (c.svc === "ra") return "https://media.retroachievements.org/UserPic/" + c.item.user + ".png";
        return String(c.item.avatar || "");
    }

    // ── The pop-up ───────────────────────────────────────────────────────
    // Bottom centre, clear of the button prompts. It slides up and fades in,
    // and fades out. It is never given the focus.
    Rectangle {
    id: card
        // (what it last showed, so the words stay while it fades out)
        property var shown: null
        readonly property bool up: pops.showing && pops.active
        onUpChanged: if (up) shown = pops.current
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - vpx(74) + (up ? 0 : vpx(26))
        Behavior on y { NumberAnimation { duration: animMs(220); easing.type: Easing.OutCubic } }
        opacity: up ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: animMs(180) } }
        visible: opacity > 0
        width: Math.min(parent.width - vpx(60), Math.max(vpx(420), row.implicitWidth + vpx(36)))
        height: vpx(66)
        radius: vpx(6)
        color: theme.accentMid
        border.width: Math.max(1, vpx(1)); border.color: Qt.rgba(1, 1, 1, 0.18)
        readonly property color ink: "white"

        Row {
        id: row
            anchors { left: parent.left; leftMargin: vpx(14); verticalCenter: parent.verticalCenter }
            spacing: vpx(12)
            // The friend's picture, the service's logo on its corner.
            Item {
                width: vpx(44); height: width
                anchors.verticalCenter: parent.verticalCenter
                Rectangle { anchors.fill: parent; radius: width / 2; color: Qt.rgba(0, 0, 0, 0.3) }
                XImg {
                id: face
                    anchors.fill: parent
                    visible: false
                    want: card.shown ? pops.avatarOf(card.shown) : ""
                    px: 96
                    sourceSize: Qt.size(hrpx(88), hrpx(88))
                    fillMode: Image.PreserveAspectCrop
                }
                RoundedArt { anchors.fill: parent; source: face; crop: true; radius: width / 2; visible: face.status === Image.Ready }
                RAIcon { visible: face.status !== Image.Ready; anchors.centerIn: parent; size: vpx(24); source: "../assets/images/fluent/person.svg" }
                Rectangle {
                    anchors { right: parent.right; bottom: parent.bottom; rightMargin: -vpx(5); bottomMargin: -vpx(3) }
                    width: vpx(22); height: width; radius: width / 2
                    color: "#1c1c1c"
                    SourceLogo { anchors.centerIn: parent; key: card.shown ? card.shown.svc : ""; size: vpx(13) }
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: vpx(1)
                width: Math.min(implicitWidth, pops.width - vpx(60) - vpx(240))
                Text {
                    width: Math.min(implicitWidth, pops.width - vpx(60) - vpx(240)); elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: pops.line1(card.shown)
                    color: card.ink; font.family: titleFont.name; font.pixelSize: fpx(16)
                }
                Text {
                    visible: text !== ""
                    width: Math.min(implicitWidth, pops.width - vpx(60) - vpx(240)); elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: pops.line2(card.shown)
                    color: card.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(14)
                }
            }
            // How to open it: the right stick's click (the glyph is Pegasus'
            // own for a stick click; "R3" says which stick).
            Row {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: vpx(8)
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
        MouseArea { anchors.fill: parent; enabled: card.up; onClicked: pops.open() }
    }
}
