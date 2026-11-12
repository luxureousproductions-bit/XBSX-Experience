// XBSX-Experience – RAGameSocial.qml
// A game's Social tab: who else plays it, from what each source really has.
//
//   Playing now      Steam friends in this game right now (their presence,
//                    already read for Social); on RetroAchievements, people
//                    you follow who unlocked something in it in the last
//                    half hour (Social's feed, when it has been read).
//   RA               Top players: the game's high scores
//                    (API_GetGameRankAndScore, one request, kept a day).
//                    RA has no "which of the people I follow played this".
//   Steam            Friends who play: your friends who own the game, with
//                    how long they've played and when last
//                    (SteamData.loadFriendGames: one GetOwnedGames per
//                    friend, a second apart, once a day).
//   Xbox             Playing now: friends whose presence is this title (the
//                    friends list carries it). Friends who play: friends
//                    with an unlock, screenshot or clip from this title in
//                    your activity feed. (Each friend's own title history
//                    would say more, at a request a friend: not asked.)
//
// Nobody is invented: with nothing to show the tab isn't there
// (AchievementsView asks `rows`). A on an RA player opens their card.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../Global"

FocusScope {
id: page

    signal exitUp()
    readonly property var det: cheevosData.currentGameDetails
    readonly property string pageKey: raGameOpen ? cheevosData.pageKey : ""
    function kindOf(k) { return k.indexOf("steam:") === 0 ? "steam" : k.indexOf("xbox:") === 0 ? "xbox" : k.indexOf("ra:") === 0 ? "ra" : ""; }
    readonly property string kind: kindOf(pageKey)
    readonly property string gameId: pageKey.slice(pageKey.indexOf(":") + 1)
    readonly property string me: cheevosData.raUserName
    function isMe(u) { return me !== "" && String(u || "").toLowerCase() === me.toLowerCase(); }

    // ── RA: the game's top players ───────────────────────────────────────
    property var topPlayers: []               // [{ user, score, count }]
    property bool loading: false
    property var _cache: ({})          // pageKey -> { at, top }
    onPageKeyChanged: load(false)
    function load(force) {
        // (from the key itself: its dependent bindings haven't caught up yet)
        var k = pageKey, kd = kindOf(k), id = k.slice(k.indexOf(":") + 1), c = _cache[k];
        topPlayers = []; loading = false; index = 0;
        if (kd === "steam") { steamData.loadFriends(false); steamData.loadFriendGames(); return; }
        if (kd === "xbox") { xboxData.loadFriendTitlesCache(); xboxData.loadFriends(false); xboxData.loadActivity(false); return; }
        if (kd !== "ra" || me === "") return;
        if (!force && c && Date.now() - c.at < 24 * 3600 * 1000) { topPlayers = c.top; return; }
        loading = true;
        cheevosData.raRequest("GetGameRankAndScore", "g=" + id + "&t=0", function(resp) {
            var r = resp && resp.length !== undefined ? resp : [], out = [];
            for (var i = 0; i < r.length && i < 20; i++)
                if (r[i].User) out.push({ user: String(r[i].User), score: parseInt(r[i].TotalScore) || 0, count: parseInt(r[i].NumAchievements) || 0 });
            var cc = _cache; cc[k] = { at: Date.now(), top: out }; _cache = cc;
            if (pageKey !== k) return;
            topPlayers = out; loading = false;
            console.log("[gamesocial] " + k + ": " + out.length + " top players");
        }, function() { if (pageKey === k) loading = false; });
    }
    // Steam's friends arrive (or were cached): then who owns what.
    Connections {
        target: steamData
        onFriendsStateChanged: if (page.kind === "steam" && steamData.friendsState === 2) steamData.loadFriendGames()
    }
    function refresh() {
        playAccept();
        if (kind === "steam") { steamData.loadFriends(true); return; }
        if (kind === "xbox") { xboxData.loadFriends(true); xboxData.loadActivity(true); return; }
        load(true);
    }

    // ── The rows: a heading, then its people ─────────────────────────────
    function hours(min) { return min >= 60 ? Math.floor(min / 60) + " h" : min + " min"; }
    readonly property var rows: {
        var out = [], i;
        if (kind === "ra") {
            var f = cheevosData.feed, now = Date.now(), seen = {}, live = [];
            for (i = 0; i < f.length; i++) {
                var u = String(f[i].user).toLowerCase();
                if (String(f[i].gameId) !== gameId || seen[u] || isMe(f[i].user) || now - f[i].ms > 30 * 60 * 1000) continue;
                seen[u] = true;
                live.push({ source: "ra", user: f[i].user, sub: "Unlocked " + f[i].title + " " + cheevosData.timeAgo(f[i].ms) + " ago", playing: true });
            }
            if (live.length > 0) out = out.concat([{ head: "Playing now" }], live);
            if (topPlayers.length > 0) {
                out.push({ head: "Top players" });
                for (i = 0; i < topPlayers.length; i++)
                    out.push({ source: "ra", user: topPlayers[i].user, rank: i + 1, sub: topPlayers[i].count + " achievements", value: cheevosData.raFmt(topPlayers[i].score), points: true });
            }
        } else if (kind === "steam") {
            var fr = steamData.friendsWithGame(gameId), nowIn = [], rest = [];
            for (i = 0; i < fr.length; i++) {
                var p = fr[i];
                if (p.playing) nowIn.push({ source: "steam", user: p.name, avatar: p.avatar, sub: "In the game now", playing: true });
                else rest.push({ source: "steam", user: p.name, avatar: p.avatar,
                                 sub: p.last > 0 ? "Last played " + cheevosData.timeAgo(p.last) + " ago" : (p.minutes > 0 ? "" : "Owns it, hasn't played"),
                                 value: p.minutes > 0 ? hours(p.minutes) : "" });
            }
            if (nowIn.length > 0) out = out.concat([{ head: "Playing now" }], nowIn);
            if (rest.length > 0) out = out.concat([{ head: "Friends who play" }], rest);
        } else if (kind === "xbox") {
            // In this title now (the friends list's presence); then friends
            // with something from this title in your activity feed.
            var xf = xboxData.friends, xa = xboxData.activity, inNow = [], seenX = {}, act = [];
            for (i = 0; i < xf.length; i++) if (xf[i].online && (xf[i].titleId === gameId || (xf[i].titleIds || []).indexOf(gameId) >= 0)) {
                seenX[xf[i].name.toLowerCase()] = true;
                inNow.push({ source: "xbox", user: xf[i].name, avatar: xf[i].avatar, sub: "In the game now", playing: true });
            }
            for (i = 0; i < xa.length; i++) {
                var un = String(xa[i].user).toLowerCase();
                if (xa[i].titleId !== gameId || seenX[un] || un === String(xboxData.gamertag).toLowerCase()) continue;
                seenX[un] = true;
                act.push({ source: "xbox", user: xa[i].user, avatar: xa[i].avatar,
                           sub: (xa[i].kind === "achievement" ? "Unlocked " + xa[i].title : xa[i].kind === "screenshot" ? "Took a screenshot" : xa[i].kind === "clip" ? "Recorded a clip" : "Posted")
                                + (xa[i].ms > 0 ? " " + cheevosData.timeAgo(xa[i].ms) + " ago" : "") });
            }
            // Friends whose title history has it (Find friends who play), then
            // friends whose presence last had them in it (free, with the list).
            var ft = xboxData.friendsWithTitle(gameId);
            for (i = 0; i < ft.length; i++) {
                var fn = ft[i].name.toLowerCase();
                if (seenX[fn]) continue;
                seenX[fn] = true;
                act.push({ source: "xbox", user: ft[i].name, avatar: ft[i].avatar, value: ft[i].total > 0 ? ft[i].gs + " / " + ft[i].total + " G" : "",
                           sub: ft[i].last > 0 ? "Last played " + cheevosData.timeAgo(ft[i].last) + " ago" : "Has played it" });
            }
            for (i = 0; i < xf.length; i++) {
                var sn = xf[i].name.toLowerCase(), sl = xf[i].seen || [];
                if (seenX[sn]) continue;
                for (var z = 0; z < sl.length; z++) if (sl[z].titleId === gameId) {
                    seenX[sn] = true;
                    act.push({ source: "xbox", user: xf[i].name, avatar: xf[i].avatar, sub: xf[i].text || sl[z].text });
                    break;
                }
            }
            if (inNow.length > 0) out = out.concat([{ head: "Playing now" }], inNow);
            if (act.length > 0) out = out.concat([{ head: "Friends who play" }], act);
            // Ask each friend's title history (a request a friend): on request only.
            if (xboxData.socialOn && xf.length > 0) {
                var todo = xboxData.findList().length;
                out.push({ head: act.length > 0 || inNow.length > 0 ? "" : "Friends who play" });
                out.push({ action: "find", source: "xbox", user: "Find friends who play",
                           sub: xboxData.findBusy ? "Asking Xbox\u2026 " + xboxData.findDone + " of " + xboxData.findTotal
                              : confirmFind ? "Uses " + todo + (todo === 1 ? " request" : " requests") + " of this hour's 150" + (xboxData.rateLeft >= 0 ? " (" + xboxData.rateLeft + " left)" : "") + ".  A: go ahead   B: cancel"
                              : todo === 0 ? "Every friend was asked in the last week" : "Looks through " + todo + (todo === 1 ? " friend's" : " friends'") + " games for this one (" + todo + " requests)" });
            }
        }
        return out;
    }
    onRowsChanged: if (index >= rows.length || (rows.length > 0 && rows[index].head !== undefined)) index = firstRow()
    function firstRow() { for (var i = 0; i < rows.length; i++) if (rows[i].head === undefined) return i; return 0; }
    function step(d) {
        for (var i = index + d; i >= 0 && i < rows.length; i += d) if (rows[i].head === undefined) { index = i; playNav(); return true; }
        return false;
    }
    property int index: 0
    readonly property var current: index < rows.length ? rows[index] : null
    readonly property bool canOpen: current !== null && (current.source === "ra" || current.action !== undefined)
    // Find friends who play: A asks first (how many requests), A again goes.
    property bool confirmFind: false
    onIndexChanged: confirmFind = false
    function cancelConfirm() { if (!confirmFind) return false; confirmFind = false; playBack(); return true; }
    readonly property bool cardOpen: playerCard.visible
    function openItem() {
        if (!canOpen) return;
        if (current.action === "find") {
            if (xboxData.findBusy || xboxData.findList().length === 0) return;
            playAccept();
            if (!confirmFind) confirmFind = true;
            else { confirmFind = false; xboxData.findFriendsWhoPlay(); }
            return;
        }
        playerCard.open(current.user);
    }
    onActiveFocusChanged: if (activeFocus && !playerCard.visible && rows.length > 0 && rows[index].head !== undefined) index = firstRow()

    readonly property color cardColor: whiteBackground ? "#ffffff" : "#2e2e2e"
    readonly property color cAccent: theme.accent
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }

    ListView {
    id: list
        anchors { fill: parent; leftMargin: parent.width * 0.16; rightMargin: parent.width * 0.16 }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad
        clip: true
        model: page.visible ? page.rows : []
        spacing: vpx(8)
        keyNavigationEnabled: false
        currentIndex: page.index
        highlightMoveDuration: 120
        preferredHighlightBegin: vpx(60)
        preferredHighlightEnd: height - vpx(14) - helpPad
        highlightRangeMode: ListView.ApplyRange
        delegate: Item {
        id: cell
            readonly property bool isHead: modelData.head !== undefined
            readonly property bool mine: !isHead && modelData.source === "ra" && page.isMe(modelData.user)
            readonly property bool hot: index === page.index && page.activeFocus && !playerCard.visible
            width: list.width - list.leftMargin - list.rightMargin
            height: isHead ? vpx(48) : vpx(86)
            Text {
                visible: cell.isHead
                anchors { left: parent.left; bottom: parent.bottom; bottomMargin: vpx(4) }
                text: cell.isHead ? modelData.head : ""
                color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(20)
            }
            Rectangle {
            id: row
                visible: !cell.isHead
                anchors.fill: parent
                radius: vpx(4)
                color: cell.mine ? page.mixc(page.cardColor, page.cAccent, whiteBackground ? 0.14 : 0.22) : page.cardColor
                RAFocus { on: cell.hot }
                Text {
                id: rankText
                    visible: modelData.rank !== undefined
                    anchors { left: parent.left; leftMargin: vpx(20); verticalCenter: parent.verticalCenter }
                    width: visible ? vpx(52) : 0
                    text: visible ? "#" + modelData.rank : ""
                    color: visible && modelData.rank <= 3 ? Qt.lighter(page.cAccent, whiteBackground ? 1.0 : 1.5) : theme.text
                    font.family: titleFont.name; font.pixelSize: fpx(26)
                }
                // Round, as the console's people; a dot for in the game now.
                Item {
                id: av
                    anchors { left: rankText.right; leftMargin: rankText.visible ? vpx(8) : vpx(22); verticalCenter: parent.verticalCenter }
                    width: modelData.action !== undefined ? 0 : vpx(60); height: vpx(60)
                    visible: modelData.action === undefined
                    XImg {
                    id: avImg
                        anchors.fill: parent
                        placeholder: !cell.isHead && modelData.source !== "ra"
                        want: cell.isHead || modelData.action !== undefined ? "" : modelData.source !== "ra" ? (modelData.avatar || "") : "https://media.retroachievements.org/UserPic/" + modelData.user + ".png"
                        sourceSize: Qt.size(hrpx(120), hrpx(120))
                        fillMode: Image.PreserveAspectCrop; smooth: true
                        visible: false
                    }
                    OpacityMask {
                        anchors.fill: parent
                        source: avImg
                        maskSource: Rectangle { width: av.width; height: av.height; radius: width / 2 }
                    }
                    Rectangle {
                        visible: modelData.playing === true
                        anchors { right: parent.right; bottom: parent.bottom; rightMargin: vpx(1); bottomMargin: vpx(1) }
                        width: vpx(16); height: width; radius: width / 2
                        color: Qt.lighter(theme.accent, 1.4); border.width: vpx(2); border.color: row.color
                    }
                }
                Column {
                    anchors { left: av.right; leftMargin: vpx(18); right: valueRow.left; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                    spacing: vpx(3)
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: cell.isHead ? "" : modelData.user + (cell.mine ? " (you)" : "")
                        color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(23)
                    }
                    Text {
                        visible: text !== ""
                        width: parent.width; elide: Text.ElideRight
                        text: modelData.sub || ""
                        color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(16)
                    }
                }
                Row {
                id: valueRow
                    anchors { right: parent.right; rightMargin: vpx(20); verticalCenter: parent.verticalCenter }
                    spacing: vpx(6)
                    PointsGlyph { visible: modelData.points === true; size: vpx(16); fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: row.color; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: modelData.value || ""; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(20) }
                }
            }
            TapHandler {
                enabled: !cell.isHead
                onTapped: { page.forceActiveFocus(); if (page.index === index) page.openItem(); else page.index = index; }
            }
        }
    }
    Text {
        anchors { top: parent.top; topMargin: vpx(120); horizontalCenter: parent.horizontalCenter }
        visible: page.rows.length === 0
        text: page.loading || (page.kind === "steam" && (steamData.friendsState === 1 || steamData.friendGamesBusy)) ? "Loading…" : "Nobody to show for this game yet"
        color: theme.text; opacity: 0.55; font.family: bodyFont.name; font.pixelSize: fpx(16)
    }

    Keys.onUpPressed: { event.accepted = true; if (!step(-1)) exitUp(); }
    Keys.onDownPressed: { event.accepted = true; step(1); }
    Keys.onLeftPressed: event.accepted = true
    Keys.onRightPressed: event.accepted = true
    Keys.onPressed: {
        if (event.isAutoRepeat) return;
        if (api.keys.isAccept(event)) { event.accepted = true; openItem(); }
        else if (api.keys.isDetails(event)) { event.accepted = true; refresh(); }
    }

    RAPlayerCard {
    id: playerCard
        parent: page.parent                     // over the page's header too
        z: 120
        onClosed: { playerCard.focus = false; page.forceActiveFocus(); }
    }
}
