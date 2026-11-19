// XBSX-Experience – RAPlayerCard.qml
// A person's profile, over the Social tab (A on someone in its lists): a
// RetroAchievements player, a Steam friend or an Xbox friend, each with
// what its service gives and nothing else:
//   who      picture, name, whether they're online and what they're doing
//            (RA: their motto too)
//   numbers  RA: points, softcore points, RetroPoints, site rank, joined;
//            Xbox: Gamerscore; Steam: none
//   rows     Playing now (the game they're in), Recent achievements (newest
//            first), Recently played. A section with nothing in it is left
//            out; a private Steam profile, no recent unlocks or a failed
//            read get one short line.
//
// Data, with no request of its own beyond RA's one:
//   RA     cheevosData.player (CheevosData.loadPlayer: one GetUserSummary,
//          which carries the last games and the recent unlocks)
//   Steam  steamData.friends (the friend) and steamData.friendFeed (their
//          unlocks: Steam gives those only for the game a friend is in)
//   Xbox   xboxData.friends (the friend, and the games in their presence)
//          and xboxData.activity (their unlocks in your activity feed)
//
// Keys: Up / Down through the rows (the card scrolls with them), A opens a
// row that opens something (interactive: an unlock as the single
// achievement view, a game as its Progress page; the page does both), B or
// a tap outside closes. Where it isn't interactive (a game's Social tab), A
// closes it as before.

import QtQuick 2.15
import QtGraphicalEffects 1.15

FocusScope {
id: card

    anchors.fill: parent
    visible: false
    z: 100

    signal closed()
    signal unlockOpened(var item)             // a feed item (CheevosData.feed's shape, or Steam's / Xbox's)
    signal gameOpened(var game)               // { source, gameId, name }
    property bool interactive: false

    property string src: "ra"                 // "ra" | "steam" | "xbox"
    property string user: ""
    property var who: null                    // the Social row it was opened from (Steam, Xbox)
    property var snap: null                   // the friend as they were when it opened
    readonly property bool isRa: src === "ra"
    readonly property var p: cheevosData.player
    readonly property bool ready: !isRa || (cheevosData.playerState === 2 && cheevosData.playerFor === user)
    readonly property bool failed: isRa && cheevosData.playerState === 3 && cheevosData.playerFor === user
    // The friend as they are now (the lists are read again while the page is open).
    function findFriend() {
        if (!who || isRa) return null;
        var l = src === "steam" ? steamData.friends : xboxData.friends, id = String(who.id || "");
        for (var i = 0; i < l.length; i++) if (id !== "" ? l[i].id === id : l[i].name === who.user) return l[i];
        return null;
    }
    readonly property var f: isRa ? null : (findFriend() || snap)
    readonly property bool online: isRa ? (ready && String(p.status).toLowerCase() === "online") : (f !== null && f.online === true)
    readonly property string shownName: isRa ? (ready ? p.user : user) : (f ? f.name : user)
    readonly property string avatar: isRa ? "https://media.retroachievements.org" + (ready ? p.pic : "/UserPic/" + user + ".png") : (f ? String(f.avatar || "") : "")
    readonly property string statusLine: {
        if (isRa) return failed ? "Couldn't load this player" : !ready ? "Loading…" : (p.presence !== "" ? p.presence : (online ? "Online" : ""));
        if (!f) return "";
        if (src === "steam")
            return f.gameId !== "" ? "Playing " + (f.game || "a game")
                 : f.online ? (f.state === 3 || f.state === 4 ? "Away" : "Online")
                 : f.priv ? "Private profile"
                 : f.lastSeen > 0 ? "Last online " + cheevosData.timeAgo(f.lastSeen) + " ago" : "Offline";
        return f.playing ? "Playing " + f.game : (f.text || (f.online ? "Online" : "Offline"));
    }
    readonly property var tilesModel: {
        if (isRa) return !ready ? [] : [
            [cheevosData.raFmt(p.points), "Points"],
            [cheevosData.raFmt(p.softcore), "Softcore"],
            [cheevosData.raFmt(p.retro), "RetroPoints"],
            [p.rank > 0 ? "#" + cheevosData.raFmt(p.rank) : "—", "Site rank"],
            [since(p.memberSince), "Member since"]];
        if (src === "xbox" && f && f.gs > 0) return [[cheevosData.raFmt(f.gs), "Gamerscore"]];
        return [];
    }

    // ── The rows ─────────────────────────────────────────────────────────
    // { head } a section's name, { note } one line, or a row: { kind "now" |
    // "ach" | "game", title, sub, icon, wide, value, open, ... }.
    function ago(ms) { return ms > 0 ? cheevosData.timeAgo(ms) + " ago" : ""; }
    function dot(a, b) { return a !== "" && b !== "" ? a + "  ·  " + b : a + b; }
    // An Xbox game's name: yours for that title when you have it, else the
    // presence line without its "Last seen 2d ago: ".
    function xboxName(titleId, text) {
        var g = xboxData.games, r = xboxData.gamesRev;
        for (var i = 0; i < g.length; i++) if (String(g[i].titleId) === String(titleId) && g[i].name) return String(g[i].name);
        return String(text || "").replace(/^Last seen[^:]*:\s*/i, "");
    }
    readonly property var entries: {
        var out = [], i, achs = [], note = "";
        if (isRa) {
            if (!ready) return out;
            if (online && p.lastGameId > 0 && p.lastGame !== "") {
                out.push({ head: "Playing now" });
                out.push({ kind: "now", title: p.lastGame, sub: p.presence, icon: p.lastIcon ? "https://media.retroachievements.org" + p.lastIcon : "", wide: false, value: "",
                           open: interactive, game: { source: "ra", gameId: p.lastGameId, name: p.lastGame } });
            }
            out.push({ head: "Recent achievements" });
            achs = p.achs || [];
            if (achs.length === 0) out.push({ note: "No recent achievements" });
            for (i = 0; i < achs.length; i++)
                out.push({ kind: "ach", title: achs[i].title, sub: dot(achs[i].game, ago(achs[i].ms)), wide: false,
                           icon: achs[i].badge ? "https://media.retroachievements.org/Badge/" + achs[i].badge + ".png" : "",
                           value: achs[i].points > 0 ? String(achs[i].points) : "", open: interactive && achs[i].gameId > 0, it: achs[i] });
            var rp = p.recent || [];
            if (rp.length > 0) out.push({ head: "Recently played" });
            for (i = 0; i < rp.length; i++) {
                var pct = rp[i].total > 0 ? Math.floor(rp[i].got * 100 / rp[i].total) : 0;
                out.push({ kind: "game", title: rp[i].title, sub: dot(rp[i].console, rp[i].got + "/" + rp[i].total), wide: false,
                           icon: rp[i].icon ? "https://media.retroachievements.org" + rp[i].icon : "", value: pct + "%", bar: pct,
                           open: interactive && rp[i].gameId > 0, game: { source: "ra", gameId: rp[i].gameId, name: rp[i].title } });
            }
            return out;
        }
        if (!f) return out;
        if (src === "steam") {
            var appid = /^[0-9]+$/.test(f.gameId) ? parseInt(f.gameId) : 0;
            if (f.gameId !== "") {
                out.push({ head: "Playing now" });
                // (a game that isn't Steam's own has no page to open)
                out.push({ kind: "now", title: f.game || "A game", sub: "", wide: true, value: "",
                           icon: appid > 0 ? "https://cdn.cloudflare.steamstatic.com/steam/apps/" + appid + "/header.jpg" : "",
                           open: interactive && appid > 0, game: { source: "steam", gameId: appid, name: f.game || "" } });
            }
            if (f.priv) { out.push({ note: "This profile is private" }); return out; }
            achs = steamData.friendFeed.filter(function(x) { return x.steamId === f.id; });
            note = steamData.friendsState === 3 ? "Couldn't load recent achievements"
                 : achs.length > 0 ? ""
                 : f.gameId !== "" ? "No achievements in the last 7 days"
                 : "Recent achievements show while they're in a game";
            out.push({ head: "Recent achievements" });
            if (note !== "") out.push({ note: note });
            else for (i = 0; i < achs.length && i < 10; i++)
                out.push({ kind: "ach", title: achs[i].title, sub: dot(achs[i].game, ago(achs[i].ms)), wide: true, icon: achs[i].pic || "", value: "",
                           open: interactive && parseInt(achs[i].appid) > 0, it: achs[i] });
            return out;
        }
        // Xbox
        var tid = parseInt(f.titleId) || 0;
        if (f.playing) {
            out.push({ head: "Playing now" });
            out.push({ kind: "now", title: f.game, sub: "", wide: false, icon: "", value: "",
                       open: interactive && tid > 0, game: { source: "xbox", gameId: tid, name: f.game } });
        }
        achs = xboxData.activity.filter(function(x) { return x.kind === "achievement" && (x.xuid !== "" ? x.xuid === f.id : x.user === f.name); });
        note = achs.length > 0 ? ""
             : xboxData.activityState === 3 ? "Couldn't load recent achievements"
             : xboxData.activityState === 1 ? "Loading…"
             : "No recent achievements";
        out.push({ head: "Recent achievements" });
        if (note !== "") out.push({ note: note });
        else for (i = 0; i < achs.length && i < 10; i++)
            out.push({ kind: "ach", title: achs[i].title, sub: dot(achs[i].game, ago(achs[i].ms)), wide: true, icon: achs[i].pic || "",
                       value: achs[i].gs > 0 ? achs[i].gs + " G" : "", open: interactive && parseInt(achs[i].titleId) > 0, it: achs[i] });
        // Recently played: the games in their presence (they come with the
        // friends list), the one they're in now aside.
        var seen = f.seen || [], had = {}, games = [];
        for (i = 0; i < seen.length; i++) {
            var st = String(seen[i].titleId), nm = xboxName(st, seen[i].text);
            if (had[st] || nm === "" || (f.playing && st === String(f.titleId))) continue;
            had[st] = true;
            var when = /^(Last seen[^:]*):/i.exec(String(seen[i].text || ""));
            games.push({ kind: "game", title: nm, sub: when ? when[1] : "", wide: false, icon: "", value: "",
                         open: interactive && parseInt(st) > 0, game: { source: "xbox", gameId: parseInt(st) || 0, name: nm } });
        }
        if (games.length > 0) out = out.concat([{ head: "Recently played" }], games);
        return out;
    }
    property int index: -1
    function isRow(i) { return i >= 0 && i < entries.length && entries[i].kind !== undefined; }
    function nextRow(from, d) { for (var i = from + d; i >= 0 && i < entries.length; i += d) if (isRow(i)) return i; return -1; }
    function firstRow() { return nextRow(-1, 1); }
    // The rows change under it (a list read again, RA's reply): stay on the
    // same row where there still is one. (Nothing yet: wait for it.)
    onEntriesChanged: if (entries.length > 0 && !isRow(index)) index = firstRow()
    readonly property bool canOpen: interactive && isRow(index) && entries[index].open === true
    function activate() {
        if (!canOpen) return;
        var e = entries[index];
        if (e.kind === "ach") unlockOpened(e.it); else gameOpened(e.game);
    }

    readonly property color panelColor: whiteBackground ? "#f4f4f4" : "#2b2b2b"
    readonly property color tileColor:  whiteBackground ? "#ffffff" : "#353535"
    readonly property color cAccent: theme.accent       // a color, so it has channels

    // u: an RA user name, or a Social row ({ source, user, id }).
    function open(u) {
        if (typeof u === "string") { src = "ra"; who = null; user = u; }
        else { src = u.source === "steam" || u.source === "xbox" ? u.source : "ra"; who = u; user = String(u.user || ""); }
        snap = findFriend();
        if (isRa) cheevosData.loadPlayer(user);
        scrollAnim.stop(); flick.contentY = 0;
        index = firstRow();
        visible = true;
        forceActiveFocus();
        playAccept();
    }
    function close() { visible = false; playBack(); closed(); }
    // Put away without a sound (the page is going somewhere else).
    function hide() { if (!visible) return; visible = false; focus = false; }
    // Back on it from a game it opened: RA's player may have been read for
    // someone else meanwhile (a game's Social tab).
    onActiveFocusChanged: if (activeFocus && visible && isRa && cheevosData.playerFor !== user) cheevosData.loadPlayer(user)
    function since(d) {
        var ms = Date.parse((d || "").replace(" ", "T"));
        return isNaN(ms) ? "—" : Qt.formatDate(new Date(ms), "MMM yyyy");
    }

    // ── Scrolling with the focus ─────────────────────────────────────────
    readonly property real maxY: Math.max(0, flick.contentHeight - flick.height)
    NumberAnimation { id: scrollAnim; target: flick; property: "contentY"; duration: animMs(160); easing.type: Easing.OutCubic }
    function scrollTo(y) {
        y = Math.max(0, Math.min(maxY, y));
        if (Math.abs(y - flick.contentY) < 1) return;
        scrollAnim.stop(); scrollAnim.from = flick.contentY; scrollAnim.to = y; scrollAnim.start();
    }
    // The focused row in sight; the first row brings the top (who they
    // are) with it, the last the bottom edge.
    function reveal() {
        var it = isRow(index) ? rep.itemAt(index) : null;
        if (!it) return;
        if (index === firstRow()) { scrollTo(0); return; }
        if (nextRow(index, 1) < 0) { scrollTo(maxY); return; }
        var top = it.mapToItem(body, 0, 0).y + body.y, m = vpx(14);
        if (top - m < flick.contentY) scrollTo(top - m);
        else if (top + it.height + m > flick.contentY + flick.height) scrollTo(top + it.height + m - flick.height);
    }
    function move(d) {
        var i = nextRow(index, d);
        if (i >= 0) { index = i; playNav(); reveal(); }
        else if (!isRow(index)) scrollTo((scrollAnim.running ? scrollAnim.to : flick.contentY) + d * vpx(140));      // (no rows: the card itself)
        else if (d < 0) scrollTo(0);
        else scrollTo(maxY);
    }

    Rectangle {
        anchors.fill: parent
        color: "black"; opacity: 0.6
        MouseArea { anchors.fill: parent; onClicked: card.close() }
    }

    Rectangle {
    id: box
        anchors.horizontalCenter: parent.horizontalCenter
        width: vpx(780)
        // (clear of the prompts at the bottom, whatever the page's own margin is)
        readonly property real foot: Math.max(helpMargin, vpx(62))
        height: Math.min(parent.height - foot - vpx(40), body.height + vpx(56))
        y: (parent.height - foot - height) / 2
        radius: vpx(6)
        color: card.panelColor
        clip: true
        MouseArea { anchors.fill: parent }

        Flickable {
        id: flick
            anchors.fill: parent
            contentWidth: width
            contentHeight: body.height + vpx(56)
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

        Column {
        id: body
            x: vpx(28); y: vpx(28)
            width: flick.width - vpx(56)
            spacing: vpx(20)

            // ── Who ──────────────────────────────────────────────────────
            Row {
                spacing: vpx(20)
                Item {
                    width: vpx(96); height: width
                    Rectangle { anchors.fill: parent; radius: width / 2; color: whiteBackground ? "#dddddd" : "#1c1c1c" }
                    RAIcon { visible: pic.status !== Image.Ready; anchors.centerIn: parent; size: vpx(44); opacity: 0.5; source: "../assets/images/fluent/person.svg" }
                    XImg {
                    id: pic
                        anchors.fill: parent
                        want: card.visible ? card.avatar : ""
                        sourceSize: Qt.size(hrpx(128), hrpx(128))
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        visible: false
                    }
                    OpacityMask {
                        anchors.fill: parent
                        source: pic
                        visible: pic.status === Image.Ready
                        maskSource: Rectangle { width: pic.width; height: pic.height; radius: width / 2 }
                    }
                    // Online dot
                    Rectangle {
                        visible: card.online
                        anchors { right: parent.right; bottom: parent.bottom; margins: vpx(4) }
                        width: vpx(18); height: width; radius: width / 2
                        color: "#3fbf4f"
                        border.width: vpx(3); border.color: card.panelColor
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: body.width - vpx(116)
                    spacing: vpx(3)
                    Row {
                        width: parent.width
                        spacing: vpx(12)
                        Text {
                            width: Math.min(implicitWidth, parent.width - srcLogo.width - parent.spacing); elide: Text.ElideRight
                            text: card.shownName
                            color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(28)
                        }
                        // Whose profile it is (Steam's and Xbox's; RA's card had none).
                        SourceLogo { id: srcLogo; visible: !card.isRa; key: card.src; size: vpx(22); anchors.verticalCenter: parent.verticalCenter }
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        visible: text !== ""
                        text: card.statusLine
                        color: theme.text; opacity: 0.75
                        font.family: bodyFont.name; font.pixelSize: fpx(16)
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        visible: card.isRa && card.ready && card.p.motto !== ""
                        text: visible ? "“" + card.p.motto + "”" : ""
                        color: theme.text; opacity: 0.6
                        font.family: bodyFont.name; font.pixelSize: fpx(15); font.italic: true
                    }
                }
            }

            // ── Numbers ──────────────────────────────────────────────────
            Row {
            id: tiles
                visible: card.tilesModel.length > 0
                spacing: vpx(10)
                readonly property real tileW: (body.width - spacing * 4) / 5
                Repeater {
                    model: card.tilesModel
                    delegate: Rectangle {
                        width: tiles.tileW; height: vpx(78)
                        radius: vpx(4); color: card.tileColor
                        Column {
                            x: vpx(14); anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - vpx(28)
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData[0]; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(24) }
                            Text { text: modelData[1]; color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                        }
                    }
                }
            }

            // ── Playing now, recent achievements, recently played ────────
            Column {
                visible: card.entries.length > 0
                width: body.width
                spacing: vpx(8)
                Repeater {
                id: rep
                    model: card.entries
                    delegate: Item {
                    id: entry
                        readonly property var d: modelData
                        readonly property bool row: d.kind !== undefined
                        readonly property bool hot: row && index === card.index && card.activeFocus
                        width: body.width
                        height: row ? vpx(64) : d.head !== undefined ? vpx(32) : vpx(26)
                        Text {
                            visible: entry.d.head !== undefined
                            anchors { left: parent.left; bottom: parent.bottom; bottomMargin: vpx(2) }
                            text: entry.d.head || ""
                            color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(17)
                        }
                        Text {
                            visible: entry.d.note !== undefined
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                            elide: Text.ElideRight
                            text: entry.d.note || ""
                            color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(15)
                        }
                        Rectangle {
                            visible: entry.row
                            anchors.fill: parent
                            radius: vpx(4); color: card.tileColor
                            RAFocus { on: entry.hot }
                            Item {
                            id: iconBox
                                x: vpx(6); anchors.verticalCenter: parent.verticalCenter
                                height: vpx(52); width: entry.d.wide === true && entry.d.icon ? Math.round(height * 16 / 9) : height
                                clip: true
                                Rectangle { anchors.fill: parent; radius: vpx(3); color: whiteBackground ? "#e4e4e4" : "#262626"; visible: iconImg.status !== Image.Ready }
                                RAIcon {
                                    visible: iconImg.status !== Image.Ready
                                    anchors.centerIn: parent; size: vpx(24); opacity: 0.55
                                    source: entry.d.kind === "ach" ? "../assets/images/fluent/trophy.svg" : "../assets/images/fluent/games.svg"
                                }
                                XImg {
                                id: iconImg
                                    anchors.fill: parent
                                    want: entry.row && card.visible ? String(entry.d.icon || "") : ""
                                    sourceSize: entry.d.wide === true ? Qt.size(decodePxFor(vpx(96)), 0) : Qt.size(64, 64)
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: entry.d.wide === true
                                }
                            }
                            Column {
                                anchors { left: iconBox.right; leftMargin: vpx(14); right: rightSide.left; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                                spacing: vpx(3)
                                Text { width: parent.width; elide: Text.ElideRight; text: entry.d.title || ""; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                                Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; text: entry.d.sub || ""; color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(12) }
                                Item {
                                    visible: entry.d.bar !== undefined
                                    width: parent.width; height: vpx(4)
                                    Rectangle { anchors.fill: parent; color: theme.text; opacity: 0.15 }
                                    Rectangle { width: parent.width * (entry.d.bar || 0) / 100; height: parent.height; color: card.cAccent }
                                }
                            }
                            Row {
                            id: rightSide
                                anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                                spacing: vpx(10)
                                Text {
                                    visible: text !== ""
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: entry.d.value || ""
                                    color: theme.text; font.family: bodyFont.name; font.pixelSize: entry.d.kind === "game" ? fpx(22) : fpx(17)
                                }
                                // A row that opens something says so.
                                RAIcon {
                                    visible: entry.d.open === true
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: vpx(16); opacity: 0.7
                                    source: "../assets/images/fluent/chevron_right.svg"
                                }
                            }
                            TapHandler { enabled: entry.row; onTapped: { card.index = index; card.activate(); } }
                        }
                    }
                }
            }
        }
        }
    }

    Keys.onUpPressed:    { event.accepted = true; move(-1); }
    Keys.onDownPressed:  { event.accepted = true; move(1); }
    Keys.onLeftPressed:  event.accepted = true
    Keys.onRightPressed: event.accepted = true
    Keys.onPressed: {
        // Select (the App Drawer) isn't ours: let it reach the theme, which
        // opens the drawer over this pop-up.
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        event.accepted = true;
        if (event.isAutoRepeat) return;
        if (api.keys.isCancel(event)) close();
        else if (api.keys.isAccept(event)) { if (interactive) activate(); else close(); }
    }
}
