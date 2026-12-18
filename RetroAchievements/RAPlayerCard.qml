// XBSX-Experience – RAPlayerCard.qml
// A person's profile: a full page in their colour, after the console's
// friend profile (build 255; builds 248-254 had a small grey pop-up). A
// RetroAchievements player, a Steam friend or an Xbox friend, each with what
// its service gives and nothing else. Opened from Social's Friends and
// Playing now and from the Gamerscore leaderboard (A on someone).
//
// The page
//   colour   the whole screen is washed in the person's colour: Xbox's own
//            (preferredColor), else one taken from their picture
//            (ArtColors), else your accent. Dark and light both.
//   tabs     Welcome, Social, Gaming across the top (RATabBar).
//   Welcome  picture with an online dot, Friend / Favorite, name, real name,
//            what they're doing, bio and location, the service's numbers;
//            on the right the game they're in, when they're in one.
//            RA: Hardcore points, Softcore points (apart, never added), site
//            rank, member since, and the motto. Xbox: Gamerscore, followers
//            and following when the friends list has them, reputation.
//            Steam: real name and country when their profile shows them.
//   Social   Recent achievements, newest first.
//   Gaming   Recently played. (Steam gives none for a friend: one line.)
// Nothing here sends or changes anything (no message, invite, mute, ...),
// and the page shows no button prompts.
//
// Data, with one request of its own beyond RA's:
//   RA     cheevosData.player (CheevosData.loadPlayer: one GetUserSummary)
//   Steam  steamData.friends and steamData.friendFeed
//   Xbox   xboxData.friends (their colour, real name, reputation, "detail"),
//          xboxData.activity, your own games (art, your Gamerscore), the
//          "Find friends who play" cache (their Gamerscore in a game you
//          have too, when it has them), and xboxData.loadAccount: the one
//          new read (bio, location), only when the friends list came
//          without them; kept a day.
//
// Keys: LB / RB switch tabs from anywhere; on the tab row Left / Right do
// too. Down from the tab row goes into the tab, Up from its first row goes
// back. A opens a row that opens something (interactive: an unlock as the
// single achievement view, a game as its Progress page; the page that hosts
// this does both, and B there comes back to the same tab and row). B closes.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../Global"

FocusScope {
id: card

    anchors.fill: parent
    z: 100

    signal closed()
    signal unlockOpened(var item)             // a feed item (CheevosData.feed's shape, or Steam's / Xbox's)
    signal gameOpened(var game)               // { source, gameId, name }
    property bool interactive: false
    // The tab it belongs to: hidden with it (the page is drawn over the
    // whole screen, outside that tab).
    property Item host: null
    readonly property Item pageParent: host !== null ? host.parent : card.parent
    property bool shown: false
    visible: shown && (host === null || host.visible)

    property string src: "ra"                 // "ra" | "steam" | "xbox"
    property string user: ""
    property var who: null                    // the row it was opened from (Steam, Xbox)
    property var snap: null                   // the friend as they were when it opened
    readonly property bool isRa: src === "ra"
    readonly property bool isXbox: src === "xbox"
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
    readonly property string avatar: isRa ? "https://media.retroachievements.org" + (ready ? p.pic : "/UserPic/" + user + ".png")
                                     : !f ? "" : String(src === "steam" && f.avatarFull ? f.avatarFull : f.avatar || "")
    // Xbox: what the friends list carries (more), and the account read for
    // what it doesn't (acct; asked only when the list came without "detail").
    readonly property var more: isXbox && f && f.more ? f.more : null
    readonly property var acct: isXbox && f ? (xboxData.accountsRev, xboxData.accountOf(f.id)) : null
    function xb(k) { return more && more[k] ? String(more[k]) : acct && acct.ok && acct[k] ? String(acct[k]) : ""; }
    readonly property string realName: isXbox ? xb("real") : src === "steam" && f ? String(f.real || "") : ""
    readonly property string bio: isXbox ? xb("bio") : ""
    readonly property string place: isXbox ? xb("location") : src === "steam" && f ? String(f.country || "") : ""
    readonly property string tag: isXbox && f ? (f.fav ? "Favorite" : "Friend") : src === "steam" && f ? "Friend" : isRa && who && who.mutual === true ? "Friend" : ""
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
    function repText(r) { return r === "GoodPlayer" ? "Good player" : r === "AvoidMe" ? "Avoid me" : r === "NeedsWork" ? "Needs work" : r === "InDanger" ? "In danger" : String(r || "").replace(/([a-z])([A-Z])/g, "$1 $2"); }
    // The service's own numbers: [value, label].
    readonly property var numbers: {
        var out = [];
        if (isRa) {
            if (!ready) return out;
            out.push([cheevosData.raFmt(p.points), "Hardcore points"]);
            out.push([cheevosData.raFmt(p.softcore), "Softcore points"]);
            out.push([p.rank > 0 ? "#" + cheevosData.raFmt(p.rank) : "—", "Site rank"]);
            out.push([since(p.memberSince), "Member since"]);
            return out;
        }
        if (isXbox && f) {
            if (f.gs > 0) out.push([cheevosData.raFmt(f.gs), "Gamerscore"]);
            if (more && more.following >= 0) out.push([cheevosData.raFmt(more.following), "Following"]);
            if (more && more.followers >= 0) out.push([cheevosData.raFmt(more.followers), "Followers"]);
            if (xb("rep") !== "") out.push([repText(xb("rep")), "Reputation"]);
        }
        return out;
    }

    // ── What the tabs list ───────────────────────────────────────────────
    function ago(ms) { return ms > 0 ? cheevosData.timeAgo(ms) + " ago" : ""; }
    function dot(a, b) { return a !== "" && b !== "" ? a + "  ·  " + b : a + b; }
    // Your own entry for an Xbox title (its art, your Gamerscore in it), or null.
    function myXbox(titleId) {
        var g = xboxData.games, r = xboxData.gamesRev;
        for (var i = 0; i < g.length; i++) if (String(g[i].titleId) === String(titleId)) return g[i];
        return null;
    }
    function xboxName(titleId, text) {
        var m = myXbox(titleId);
        return m && m.name ? String(m.name) : String(text || "").replace(/^Last seen[^:]*:\s*/i, "");
    }
    // The game they're in: { title, sub, icon, wide, open, game } or null.
    readonly property var nowGame: {
        if (isRa) {
            if (!ready || !online || !(p.lastGameId > 0) || p.lastGame === "") return null;
            return { title: p.lastGame, sub: p.presence, icon: p.lastIcon ? "https://media.retroachievements.org" + p.lastIcon : "", wide: false,
                     open: interactive, game: { source: "ra", gameId: p.lastGameId, name: p.lastGame } };
        }
        if (!f) return null;
        if (src === "steam") {
            if (f.gameId === "") return null;
            var appid = /^[0-9]+$/.test(f.gameId) ? parseInt(f.gameId) : 0;
            // (a game that isn't Steam's own has no page to open)
            return { title: f.game || "A game", sub: "", wide: true, icon: appid > 0 ? "https://cdn.cloudflare.steamstatic.com/steam/apps/" + appid + "/header.jpg" : "",
                     open: interactive && appid > 0, game: { source: "steam", gameId: appid, name: f.game || "" } };
        }
        if (!f.playing) return null;
        var tid = parseInt(f.titleId) || 0, mine = myXbox(tid);
        return { title: f.game, sub: "", wide: false, icon: mine && mine.image ? String(mine.image) : "",
                 open: interactive && tid > 0, game: { source: "xbox", gameId: tid, name: f.game } };
    }
    // Social: their recent unlocks, newest first. achNote: the one line when there are none.
    readonly property var achs: {
        var out = [], l, i;
        if (isRa) {
            l = ready ? (p.achs || []) : [];
            for (i = 0; i < l.length; i++)
                out.push({ title: l[i].title, sub: dot(l[i].game, ago(l[i].ms)), wide: false,
                           icon: l[i].badge ? "https://media.retroachievements.org/Badge/" + l[i].badge + ".png" : "",
                           value: l[i].points > 0 ? String(l[i].points) : "", open: interactive && l[i].gameId > 0, it: l[i] });
            return out;
        }
        if (!f) return out;
        if (src === "steam") {
            if (f.priv) return out;
            l = steamData.friendFeed.filter(function(x) { return x.steamId === f.id; });
            for (i = 0; i < l.length && i < 10; i++)
                out.push({ title: l[i].title, sub: dot(l[i].game, ago(l[i].ms)), wide: true, icon: l[i].pic || "", value: "", open: interactive && parseInt(l[i].appid) > 0, it: l[i] });
            return out;
        }
        l = xboxData.activity.filter(function(x) { return x.kind === "achievement" && (x.xuid !== "" ? x.xuid === f.id : x.user === f.name); });
        for (i = 0; i < l.length && i < 10; i++)
            out.push({ title: l[i].title, sub: dot(l[i].game, ago(l[i].ms)), wide: true, icon: l[i].pic || "",
                       value: l[i].gs > 0 ? l[i].gs + " G" : "", open: interactive && parseInt(l[i].titleId) > 0, it: l[i] });
        return out;
    }
    readonly property string achNote: {
        if (achs.length > 0) return "";
        if (isRa) return failed ? "Couldn't load this player" : !ready ? "Loading…" : "No recent achievements";
        if (!f) return "";
        if (src === "steam")
            return f.priv ? "This profile is private"
                 : steamData.friendsState === 3 ? "Couldn't load recent achievements"
                 : f.gameId !== "" ? "No achievements in the last 7 days"
                 : "Recent achievements show while they're in a game";
        return xboxData.activityState === 3 ? "Couldn't load recent achievements"
             : xboxData.activityState === 1 ? "Loading…" : "No recent achievements";
    }
    // Gaming: what they played recently.
    readonly property var games: {
        var out = [], i;
        if (isRa) {
            var rp = ready ? (p.recent || []) : [];
            for (i = 0; i < rp.length; i++) {
                var pct = rp[i].total > 0 ? Math.floor(rp[i].got * 100 / rp[i].total) : 0;
                out.push({ title: rp[i].title, sub: dot(rp[i].console, rp[i].got + "/" + rp[i].total), wide: false,
                           icon: rp[i].icon ? "https://media.retroachievements.org" + rp[i].icon : "", value: pct + "%", sub2: "", bar: pct,
                           open: interactive && rp[i].gameId > 0, game: { source: "ra", gameId: rp[i].gameId, name: rp[i].title } });
            }
            return out;
        }
        if (!isXbox || !f) return out;
        // Xbox: the game they're in, then the games in their presence (they
        // come with the friends list). Art and your Gamerscore from your own
        // list where you have the title; theirs from the "Find friends who
        // play" cache when it has them (nothing is asked for it here).
        var ftr = xboxData.friendTitlesRev, ft = xboxData.friendTitles[f.id], theirs = ft && ft.titles ? ft.titles : {};
        var seen = (f.playing ? [{ titleId: String(f.titleId), text: f.game, now: true }] : []).concat(f.seen || []), had = {};
        for (i = 0; i < seen.length; i++) {
            var st = String(seen[i].titleId), nm = xboxName(st, seen[i].text), mine = myXbox(st), t = theirs[st];
            if (had[st] || nm === "" || !(parseInt(st) > 0)) continue;
            had[st] = true;
            var when = /^(Last seen[^:]*):/i.exec(String(seen[i].text || ""));
            out.push({ title: nm, sub: seen[i].now ? "Playing now" : when ? when[1] : "", wide: false, icon: mine && mine.image ? String(mine.image) : "",
                       value: t && mine ? cheevosData.raFmt(t[0]) + " G" : "", sub2: t && mine ? "You: " + cheevosData.raFmt(mine.hg) + " G" : "",
                       open: interactive, game: { source: "xbox", gameId: parseInt(st), name: nm } });
        }
        return out;
    }
    readonly property string gamesNote: {
        if (games.length > 0) return "";
        if (isRa) return failed ? "Couldn't load this player" : !ready ? "Loading…" : "No recent games";
        if (src === "steam") return f && f.priv ? "This profile is private" : "Steam doesn't share a friend's recent games";
        return "No recent games to show";
    }

    // ── Where the focus is ───────────────────────────────────────────────
    readonly property var tabNames: ["Welcome", "Social", "Gaming"]
    property int tabIndex: 0
    property bool inTabs: true
    property int achIndex: 0
    property int gameIndex: 0
    readonly property int count: tabIndex === 0 ? (nowGame ? 1 : 0) : tabIndex === 1 ? achs.length : games.length
    readonly property int index: tabIndex === 0 ? 0 : tabIndex === 1 ? achIndex : gameIndex
    function setIndex(i) { if (tabIndex === 1) achIndex = i; else if (tabIndex === 2) gameIndex = i; }
    onCountChanged: { if (count === 0) inTabs = true; else if (index >= count) setIndex(count - 1); }
    readonly property var current: inTabs || count === 0 ? null : tabIndex === 0 ? nowGame : tabIndex === 1 ? achs[achIndex] : games[gameIndex]
    readonly property bool canOpen: interactive && current !== null && current !== undefined && current.open === true
    function activate() {
        if (!canOpen) return;
        if (tabIndex === 1) unlockOpened(current.it); else gameOpened(current.game);
    }
    function setTab(i) {
        i = Math.max(0, Math.min(tabNames.length - 1, i));
        if (i === tabIndex) return;
        tabIndex = i; playNav();
        if (count === 0) inTabs = true;
    }

    // u: an RA user name, or a row ({ source, user, id }).
    function open(u) {
        if (typeof u === "string") { src = "ra"; who = null; user = u; }
        else { src = u.source === "steam" || u.source === "xbox" ? u.source : "ra"; who = u; user = String(u.user || ""); }
        snap = findFriend();
        if (isRa) cheevosData.loadPlayer(user);
        if (isXbox) {
            xboxData.loadFriendTitlesCache();                           // (read from what is kept: no request)
            xboxData.readAccounts();
            // The one new read: only when the friends list came without their bio and location.
            if (snap && !(snap.more && snap.more.hasDetail)) xboxData.loadAccount(snap.id);
        }
        tabIndex = 0; inTabs = true; achIndex = 0; gameIndex = 0;
        shown = true;
        forceActiveFocus();
        playAccept();
    }
    function close() { shown = false; playBack(); closed(); }
    // Put away without a sound (the page is going somewhere else).
    function hide() { if (!shown) return; shown = false; focus = false; }
    // Back on it from a game it opened: RA's player may have been read for
    // someone else meanwhile (a game's Social tab).
    onActiveFocusChanged: if (activeFocus && shown && isRa && cheevosData.playerFor !== user) cheevosData.loadPlayer(user)
    function since(d) {
        var ms = Date.parse((d || "").replace(" ", "T"));
        return isNaN(ms) ? "—" : Qt.formatDate(new Date(ms), "MMM yyyy");
    }

    // ── Their colour ─────────────────────────────────────────────────────
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function lum(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b; }
    // c, no brighter than `most` (so white words stay readable on it).
    function capped(c, most) { var l = lum(c), k = l > most ? most / l : 1; return Qt.rgba(c.r * k, c.g * k, c.b * k, 1); }
    readonly property string sampled: !shown || avatar === "" ? "" : (artColors.version, artColors.colorOf(avatar, false))
    readonly property string tintHex: isXbox && xb("color") !== "" ? xb("color") : sampled !== "" ? sampled : ""
    readonly property color cAccent: theme.accent
    readonly property color tint: tintHex !== "" ? tintHex : cAccent
    readonly property color cBlack: "#0b0b0b"
    readonly property color cPaper: "#f4f4f4"
    readonly property color bandColor: capped(mixc(cBlack, tint, 0.62), 0.26)
    readonly property color washTop: whiteBackground ? mixc(cPaper, tint, 0.26) : capped(mixc(cBlack, tint, 0.46), 0.20)
    readonly property color washEnd: whiteBackground ? mixc(cPaper, tint, 0.10) : capped(mixc(cBlack, tint, 0.20), 0.10)
    readonly property color ink: whiteBackground ? "#161616" : "#f4f4f4"
    readonly property color tile: whiteBackground ? Qt.rgba(1, 1, 1, 0.62) : Qt.rgba(1, 1, 1, 0.08)

    // The page itself: over the whole screen (the tab's parent), shown with the tab.
    Item {
    id: page
        parent: card.pageParent
        anchors.fill: parent
        z: 120
        visible: card.visible
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: wheel.accepted = true }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: card.washTop }
                GradientStop { position: 1.0; color: card.washEnd }
            }
        }
        // The band the tabs sit on: the colour's dark shade, in both modes.
        Rectangle {
        id: band
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: vpx(72)
            color: card.bandColor
            RATabBar {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: vpx(22) }
                tabs: card.tabNames
                current: card.tabIndex
                focused: card.inTabs && card.activeFocus
                onTabClicked: { card.inTabs = true; card.setTab(index); card.forceActiveFocus(); }
            }
            StatusCluster { page: "RetroAchievements"; anchors.fill: parent; z: 50; dark: false }
        }

        // ── Welcome ──────────────────────────────────────────────────────
        Item {
            visible: card.tabIndex === 0
            anchors { left: parent.left; right: parent.right; top: band.bottom; bottom: parent.bottom; leftMargin: vpx(70); rightMargin: vpx(70); topMargin: vpx(56) }
            Item {
            id: av
                // (never drawn larger than the picture is, so it stays sharp)
                readonly property real side: pic.status === Image.Ready && pic.implicitWidth > 0 ? Math.max(vpx(84), Math.min(vpx(128), pic.implicitWidth)) : vpx(128)
                width: vpx(128); height: width
                Item {
                    anchors.centerIn: parent
                    width: av.side; height: width
                    Rectangle { anchors.fill: parent; radius: width / 2; color: whiteBackground ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(0, 0, 0, 0.35) }
                    RAIcon { visible: pic.status !== Image.Ready; anchors.centerIn: parent; size: vpx(52); opacity: 0.5; source: "../assets/images/fluent/person.svg" }
                    XImg {
                    id: pic
                        anchors.fill: parent
                        px: 424
                        want: card.shown ? card.avatar : ""
                        sourceSize: Qt.size(hrpx(256), hrpx(256))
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
                    Rectangle {
                        visible: card.online
                        anchors { right: parent.right; bottom: parent.bottom; margins: vpx(5) }
                        width: vpx(22); height: width; radius: width / 2
                        color: "#3fbf4f"
                        border.width: vpx(3); border.color: card.washTop
                    }
                }
            }
            Column {
            id: whoCol
                anchors { left: av.right; leftMargin: vpx(30); top: parent.top; right: nowTile.visible ? nowTile.left : parent.right; rightMargin: vpx(40) }
                spacing: vpx(4)
                Row {
                    spacing: vpx(10)
                    visible: card.tag !== "" || !card.isRa
                    Rectangle {
                        visible: card.tag !== ""
                        width: tagText.implicitWidth + vpx(18); height: vpx(22); radius: height / 2
                        color: "transparent"; border.width: vpx(1); border.color: card.ink; opacity: 0.8
                        Text { id: tagText; anchors.centerIn: parent; text: card.tag; color: card.ink; font.family: bodyFont.name; font.pixelSize: fpx(12) }
                    }
                    // Whose profile it is. (The logo files are light: on the light wash each sits on a dark disc.)
                    Item {
                        visible: !card.isRa
                        width: vpx(24); height: width; anchors.verticalCenter: parent.verticalCenter
                        Rectangle { visible: whiteBackground; anchors.fill: parent; radius: width / 2; color: card.bandColor }
                        SourceLogo { anchors.centerIn: parent; key: card.src; size: whiteBackground ? vpx(15) : vpx(20) }
                    }
                }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: card.shownName
                    color: card.ink; font.family: titleFont.name; font.pixelSize: fpx(44)
                }
                Text {
                    visible: text !== ""
                    width: parent.width; elide: Text.ElideRight
                    text: card.realName
                    color: card.ink; opacity: 0.9; font.family: bodyFont.name; font.pixelSize: fpx(19)
                }
                Text {
                    visible: text !== ""
                    width: parent.width; elide: Text.ElideRight
                    text: card.statusLine
                    color: card.ink; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(17)
                }
                Text {
                    visible: card.isRa && card.ready && card.p.motto !== ""
                    width: parent.width; elide: Text.ElideRight
                    text: visible ? "“" + card.p.motto + "”" : ""
                    color: card.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(16); font.italic: true
                }
                Item { width: 1; height: vpx(6); visible: bioText.visible || placeText.visible }
                Text {
                id: bioText
                    visible: text !== ""
                    width: Math.min(parent.width, vpx(620)); wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                    text: card.bio
                    color: card.ink; opacity: 0.85; font.family: bodyFont.name; font.pixelSize: fpx(15)
                }
                Text {
                id: placeText
                    visible: text !== ""
                    width: parent.width; elide: Text.ElideRight
                    text: card.place
                    color: card.ink; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(14)
                }
                Item { width: 1; height: vpx(18); visible: card.numbers.length > 0 }
                Row {
                    visible: card.numbers.length > 0
                    spacing: vpx(44)
                    Repeater {
                        model: card.numbers
                        delegate: Column {
                            Text { text: modelData[0]; color: card.ink; font.family: bodyFont.name; font.pixelSize: fpx(28) }
                            Text { text: modelData[1]; color: card.ink; opacity: 0.75; font.family: bodyFont.name; font.pixelSize: fpx(15) }
                        }
                    }
                }
            }
            // The game they're in.
            Rectangle {
            id: nowTile
                visible: card.nowGame !== null
                readonly property var g: card.nowGame || ({})
                readonly property bool hot: !card.inTabs && card.tabIndex === 0 && card.activeFocus
                anchors { right: parent.right; top: parent.top }
                width: vpx(400); height: vpx(124)
                radius: vpx(6); color: card.tile
                RAFocus { on: nowTile.hot; radius: vpx(6) }
                Item {
                id: nowArt
                    x: vpx(14); anchors.verticalCenter: parent.verticalCenter
                    height: vpx(96); width: nowTile.g.wide === true && nowTile.g.icon ? Math.round(height * 460 / 215) : height
                    clip: true
                    Rectangle { anchors.fill: parent; radius: vpx(4); color: Qt.rgba(0, 0, 0, 0.25); visible: nowImg.status !== Image.Ready }
                    // (Build 443) The Guide's controller, at 0.88 of the old 34 (it fills more of its box)
                    RAIcon { visible: nowImg.status !== Image.Ready; anchors.centerIn: parent; size: vpx(30); opacity: 0.6; source: "../assets/images/icon_games.svg" }
                    XImg {
                    id: nowImg
                        anchors.fill: parent
                        want: nowTile.visible && card.shown ? String(nowTile.g.icon || "") : ""
                        sourceSize: Qt.size(decodePxFor(vpx(224)), 0)
                        fillMode: Image.PreserveAspectCrop
                        smooth: nowTile.g.wide === true || !card.isRa
                    }
                }
                Column {
                    anchors { left: nowArt.right; leftMargin: vpx(16); right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                    spacing: vpx(3)
                    Text { text: "Playing now"; color: card.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                    Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: nowTile.g.title || ""; color: card.ink; font.family: titleFont.name; font.pixelSize: fpx(19) }
                    Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; text: nowTile.g.sub || ""; color: card.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                }
                TapHandler { onTapped: { card.inTabs = false; card.forceActiveFocus(); card.activate(); } }
            }
        }

        // ── Social, Gaming: one list each ────────────────────────────────
        Repeater {
            model: 2
            delegate: Item {
            id: pane
                readonly property bool social: index === 0
                readonly property var rows: social ? card.achs : card.games
                readonly property string note: social ? card.achNote : card.gamesNote
                visible: card.tabIndex === index + 1
                anchors { left: parent.left; right: parent.right; top: band.bottom; bottom: parent.bottom; leftMargin: vpx(70); rightMargin: vpx(70); topMargin: vpx(34) }
                Text {
                id: paneHead
                    text: pane.social ? "Recent achievements" : "Recently played"
                    color: card.ink; font.family: titleFont.name; font.pixelSize: fpx(22)
                }
                Text {
                    visible: pane.rows.length === 0
                    anchors { left: parent.left; top: paneHead.bottom; topMargin: vpx(18) }
                    text: pane.note
                    color: card.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(16)
                }
                ListView {
                id: lv
                    anchors { left: parent.left; leftMargin: -vpx(10); top: paneHead.bottom; topMargin: vpx(8); bottom: parent.bottom }
                    width: Math.min(parent.width, vpx(860)) + vpx(20)
                    leftMargin: vpx(10); rightMargin: vpx(10); topMargin: vpx(10); bottomMargin: vpx(10) + helpPad
                    clip: true
                    model: pane.rows
                    spacing: vpx(8)
                    keyNavigationEnabled: false
                    highlightMoveDuration: 120
                    preferredHighlightBegin: vpx(10)
                    preferredHighlightEnd: height - vpx(10) - helpPad
                    highlightRangeMode: ListView.ApplyRange
                    // (the rows are a new list when a feed is read again: the row is kept)
                    readonly property int want: pane.social ? card.achIndex : card.gameIndex
                    onWantChanged: currentIndex = want
                    onModelChanged: currentIndex = Math.min(want, count - 1)
                    Component.onCompleted: currentIndex = want
                    delegate: Rectangle {
                    id: rowBox
                        readonly property var d: modelData
                        readonly property bool hot: ListView.isCurrentItem && !card.inTabs && pane.visible && card.activeFocus
                        width: lv.width - lv.leftMargin - lv.rightMargin
                        height: vpx(72)
                        radius: vpx(4); color: card.tile
                        RAFocus { on: rowBox.hot }
                        Item {
                        id: iconBox
                            x: vpx(8); anchors.verticalCenter: parent.verticalCenter
                            height: vpx(56); width: rowBox.d.wide === true && rowBox.d.icon ? Math.round(height * 16 / 9) : height
                            clip: true
                            Rectangle { anchors.fill: parent; radius: vpx(3); color: Qt.rgba(0, 0, 0, 0.25); visible: iconImg.status !== Image.Ready }
                            RAIcon {
                                visible: iconImg.status !== Image.Ready
                                // (Build 443) A recent game: the Guide's controller, at 0.88 of the 24
                                anchors.centerIn: parent; size: pane.social ? vpx(24) : vpx(21); opacity: 0.6
                                source: pane.social ? "../assets/images/fluent/trophy.svg" : "../assets/images/icon_games.svg"
                            }
                            XImg {
                            id: iconImg
                                anchors.fill: parent
                                want: card.shown ? String(rowBox.d.icon || "") : ""
                                sourceSize: rowBox.d.wide === true || card.isXbox ? Qt.size(decodePxFor(vpx(112)), 0) : Qt.size(96, 96)
                                fillMode: Image.PreserveAspectCrop
                                smooth: rowBox.d.wide === true || card.isXbox
                            }
                        }
                        Column {
                            anchors { left: iconBox.right; leftMargin: vpx(16); right: rightSide.left; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                            spacing: vpx(3)
                            Text { width: parent.width; elide: Text.ElideRight; text: rowBox.d.title || ""; color: card.ink; font.family: bodyFont.name; font.pixelSize: fpx(18) }
                            Text { visible: text !== ""; width: parent.width; elide: Text.ElideRight; text: rowBox.d.sub || ""; color: card.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                            Item {
                                visible: rowBox.d.bar !== undefined
                                width: parent.width; height: vpx(4)
                                Rectangle { anchors.fill: parent; color: card.ink; opacity: 0.18 }
                                Rectangle { width: parent.width * (rowBox.d.bar || 0) / 100; height: parent.height; color: whiteBackground ? card.bandColor : Qt.lighter(card.tint, 1.5) }
                            }
                        }
                        Column {
                        id: rightSide
                            anchors { right: parent.right; rightMargin: vpx(18); verticalCenter: parent.verticalCenter }
                            Text {
                                visible: text !== ""
                                anchors.right: parent.right
                                text: rowBox.d.value || ""
                                color: card.ink; font.family: bodyFont.name; font.pixelSize: pane.social ? fpx(18) : fpx(21)
                            }
                            Text {
                                visible: text !== ""
                                anchors.right: parent.right
                                text: rowBox.d.sub2 || ""
                                color: card.ink; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(12)
                            }
                        }
                        TapHandler { onTapped: { card.inTabs = false; card.setIndex(index); card.forceActiveFocus(); card.activate(); } }
                    }
                }
            }
        }
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onUpPressed: {
        event.accepted = true;
        if (inTabs) return;
        if (index > 0) { setIndex(index - 1); playNav(); }
        else { inTabs = true; playNav(); }
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (inTabs) { if (count > 0) { inTabs = false; playNav(); } }
        else if (index < count - 1) { setIndex(index + 1); playNav(); }
    }
    Keys.onLeftPressed:  { event.accepted = true; if (inTabs) setTab(tabIndex - 1); }
    Keys.onRightPressed: { event.accepted = true; if (inTabs) setTab(tabIndex + 1); }
    Keys.onPressed: {
        // Select (the App Drawer) isn't ours: let it reach the theme, which
        // opens the drawer over this page.
        if (appDrawerKeys.indexOf(event.key) !== -1) return;
        event.accepted = true;
        if (event.isAutoRepeat) return;
        if (api.keys.isCancel(event)) close();
        else if (api.keys.isPrevPage(event)) setTab(tabIndex - 1);
        else if (api.keys.isNextPage(event)) setTab(tabIndex + 1);
        else if (api.keys.isAccept(event)) { if (inTabs) { if (count > 0) { inTabs = false; playNav(); } } else activate(); }
    }
}
