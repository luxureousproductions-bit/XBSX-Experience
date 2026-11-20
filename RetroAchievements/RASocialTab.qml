// XBSX-Experience – RASocialTab.qml
// The Social tab of the Achievements page, after the console's. People and
// unlocks come from RetroAchievements (who you follow), Steam (your friends
// list, SteamData.loadFriends) and Xbox (your friends and activity feed
// through OpenXBL, XboxData.loadFriends / loadActivity), in one list: a
// source logo on each when two or more are set up, "Playing now" first, and
// the rail's Show row to look at one source only. Without an RA sign-in
// there are the first three views.
//   header  the newest activity (who, what they unlocked, in which game) on
//           the band, with View (that player's card) and the achievement's
//           badge faint behind it
//   rail    Activity feed, Playing now, Friends, Following, Followers,
//           Leaderboard, Top 10 worldwide; then Show (All / RA / Steam)
//   feed    the last 7 days of unlocks by you and the people you follow, as
//           cards two to a row (CheevosData.loadFeed, read the first time
//           this tab is shown)
//   lists   Friends (people you follow who follow you back: RA has no
//           friends as such), Following and Followers by name; Leaderboard
//           is you and the people you follow by points, with your rank among
//           them, who's next up and your site rank above it; Top 10 is RA's
//   A on a person in the lists opens their profile (RAPlayerCard): RA's,
//   Steam's or Xbox's, with rows that open (an unlock, a game: the page does
//   both, and B from there comes back to the same row). RA has no posts,
//   blocking or muting, so the console's share box, Blocked and Muted stay out.
//
// Data: cheevosData.feed / followingList / followersList / topTenList.
// Icons: Fluent UI System Icons (assets/images/fluent, MIT).
//
// Keys: Left from the content reaches the rail, where Up / Down switch views
// straight away, Right goes back. Up from the top of the content reaches
// View, then the tab row (exitUp).

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../Global"

FocusScope {
id: tab

    // Up at the very top: the page moves focus up onto the tab row.
    signal exitUp()

    property real bandHeight: vpx(269)         // the header band above the rail
    // Sources: RetroAchievements (the people you follow) and Steam (your
    // friends list: SteamData.loadFriends). One list, a source logo on each
    // person when both are set up, and "Show" to look at one source only.
    readonly property bool raOn: cheevosData.raUserName !== ""
    readonly property bool steamOn: steamData.configured
    readonly property bool xboxOn: xboxData.socialOn
    readonly property var showOrder: { var o = ["all"]; if (raOn) o.push("ra"); if (steamOn) o.push("steam"); if (xboxOn) o.push("xbox"); return o; }
    readonly property bool both: showOrder.length > 2            // two sources or more: logos and the Show row
    property string show: "all"                // "all" | "ra" | "steam" | "xbox"
    readonly property bool raShown: raOn && (show === "all" || show === "ra")
    readonly property bool steamShown: steamOn && (show === "all" || show === "steam")
    readonly property bool xboxShown: xboxOn && (show === "all" || show === "xbox")
    readonly property var showNames: ({ "all": "All", "ra": "RetroAchievements", "steam": "Steam", "xbox": "Xbox" })
    function cycleShow() { onlyFriend = null; show = showOrder[(showOrder.indexOf(show) + 1) % showOrder.length]; list.currentIndex = 0; feedGrid.currentIndex = 0; playAccept(); }
    // ── A friend's unlock, and one friend's unlocks ──────────────────────
    // A on an unlock in the feed (a card, or the header's View) opens that
    // achievement: the page (AchievementsView) opens its game's Progress and
    // the single achievement view on it. Screenshots, clips, posts and
    // Twitch keep what they did.
    signal unlockOpened(var item)
    function isUnlock(it) {
        if (!it || it.url || (it.kind || "achievement") !== "achievement") return false;
        return it.source === "steam" ? !!it.appid : it.source === "xbox" ? !!it.titleId : it.gameId > 0;
    }
    // onlyFriend: { user, source } while the feed shows one friend's unlocks
    // only (the achievement view's "<friend>'s recent achievements"); B
    // shows everyone again. Made of what the feeds already hold.
    property var onlyFriend: null
    function showFriend(f) {
        playerCard.hide();
        onlyFriend = { user: String(f.user || ""), source: f.source || "ra" };
        railIndex = 0; railFocus = false; viewFocus = false; showFocus = false;
        list.currentIndex = 0; feedGrid.currentIndex = 0;
    }
    // From a friend's sign-in pop-up: the Friends list, on that friend
    // (by service and name; "": the top of the list). A Show that leaves
    // that service out goes back to All, so the friend is in the list.
    function showFriendsList(svc, name) {
        playerCard.hide();
        onlyFriend = null;
        if (show !== "all" && show !== svc) show = "all";
        var fi = railNames.indexOf("Friends");
        if (fi >= 0) railIndex = fi;
        railFocus = false; viewFocus = false; showFocus = false;
        // (a moment later: the list has just changed)
        Qt.callLater(function() {
            var l = tab.rows, at = 0;
            for (var i = 0; name !== "" && i < l.length; i++) if (l[i].source === svc && l[i].user === name) { at = i; break; }
            list.currentIndex = at;
            list.positionViewAtIndex(at, ListView.Center);
        });
    }
    function clearFriend() {
        if (!onlyFriend) return false;
        onlyFriend = null; feedGrid.currentIndex = 0; playBack();
        return true;
    }
    // What an item is, in words: an unlock, or (Xbox's feed) a screenshot, clip or post.
    function bandLine(it) {
        var k = it.kind || "achievement", g = it.game ? " in " + it.game : "";
        return k === "screenshot" ? "shared a screenshot" + (it.game ? " from " + it.game : "")
             : k === "clip" ? "shared a clip: <b>" + it.title + "</b>" + (it.game ? " from " + it.game : "")
             : k === "post" ? "posted: " + it.title
             : "unlocked <b>" + it.title + "</b>" + g;
    }
    function cardLine(it) {
        var k = it.kind || "achievement";
        var line = k === "screenshot" ? (it.game ? "From " + it.game : "") : k === "clip" ? "Clip" + (it.game ? " from " + it.game : "")
                 : k === "post" ? "Post" : "Unlocked in " + it.game;
        // Xbox: the caption its author gave it, and its likes.
        if (it.caption) line = "\u201C" + it.caption + "\u201D" + (line !== "" ? "  \u00B7  " + line : "");
        if (it.likes > 0) line += "  \u00B7  " + it.likes + (it.likes === 1 ? " like" : " likes");
        return line;
    }
    // A on an Xbox screenshot: the picture, full screen (B or A closes).
    property var viewItem: null
    function closeView() { viewItem = null; playBack(); tab.forceActiveFocus(); }
    function ext(it) { return !!it && (it.source === "steam" || it.source === "xbox" || it.source === "twitch"); }
    property bool showFocus: false             // (the rail's Show row, builds 208-215: now in More options)
    // How the featured item's picture sits in the header: "behind" the words, or "above" them.
    property string heroStyle: "behind"

    readonly property var railNames: {
        var n = ["Activity feed", "Playing now", "Friends"];
        if (twitchData.signedIn) n.push("Live on Twitch");
        if (discordData.widgetIds.length > 0) n.push("Discord");        // (only once a server is set: Settings › Account › Discord)
        if (raOn) n = n.concat(["Following", "Followers"]);
        return n;
    }
    property int railIndex: 0
    property bool railFocus: false
    property bool viewFocus: false             // on the header's View button
    readonly property string view: railNames[Math.min(railIndex, railNames.length - 1)]
    readonly property bool isFeed: view === "Activity feed"
    // Discord: your servers' public widgets (DiscordData), a look only. Read
    // when the view first shows, then at most every five minutes while it
    // is shown; never while it is hidden.
    readonly property bool isDiscord: view === "Discord"
    readonly property bool discordShown: visible && isDiscord
    onDiscordShownChanged: if (discordShown) discordData.loadWidgets(false)
    Timer { interval: 5 * 60 * 1000 + 4000; repeat: true; running: tab.discordShown; onTriggered: discordData.loadWidgets(false) }
    readonly property bool isBoard: view === "Leaderboard"

    readonly property string me: cheevosData.raUserName
    function isMe(u) { return (u || "").toLowerCase() === me.toLowerCase(); }
    function byName(list) {
        var out = list.slice(0);
        out.sort(function(a, b) { return String(a.user).toLowerCase().localeCompare(String(b.user).toLowerCase()); });
        return out;
    }
    function withMe(list) {
        var out = list.slice(0), have = false;
        for (var i = 0; i < out.length; i++) if (isMe(out[i].user)) have = true;
        if (!have && me !== "") out.push({ user: me, points: cheevosData.hardcorePoints, softcore: cheevosData.softcorePoints, mutual: false, self: true });
        out.sort(function(a, b) { return b.points - a.points; });
        return out;
    }
    readonly property var board: withMe(cheevosData.followingList)
    // A Steam friend as a row: what they're doing in place of points.
    function steamRow(f) {
        return { source: "steam", id: f.id, user: f.name, avatar: f.avatar, points: -1, playing: f.gameId !== "", online: f.online,
                 sub: f.gameId !== "" ? "Playing " + (f.game || "a game")
                    : f.online ? (f.state === 3 || f.state === 4 ? "Away" : "Online")
                    : f.priv ? "Private profile"
                    : f.lastSeen > 0 ? "Last online " + cheevosData.timeAgo(f.lastSeen) + " ago" : "Offline" };
    }
    // RA has no "in a game now" without a request per person: someone who
    // unlocked something in the last 30 minutes (the feed has it) is playing.
    readonly property var raRecent: {
        var out = {}, f = cheevosData.feed, now = Date.now();
        for (var i = 0; i < f.length; i++) {
            var k = String(f[i].user).toLowerCase();
            if (!isMe(f[i].user) && !out[k] && now - f[i].ms < 30 * 60 * 1000) out[k] = f[i];
        }
        return out;
    }
    // An Xbox friend as a row: what they're in, else their presence line.
    function xboxRow(f) {
        return { source: "xbox", id: f.id, user: f.name, avatar: f.avatar, points: -1, playing: f.playing, online: f.online,
                 sub: f.playing ? "Playing " + f.game : (f.text || (f.online ? "Online" : "Offline")) };
    }
    function raRow(p) {
        var r = raRecent[String(p.user).toLowerCase()];
        return { source: "ra", user: p.user, points: p.points, softcore: p.softcore, mutual: p.mutual, playing: !!r, online: !!r,
                 sub: r ? "Playing " + r.game + "  \u00B7  unlocked " + r.title + " " + cheevosData.timeAgo(r.ms) + " ago" : "You follow each other" };
    }
    function byPresence(l) {
        l.sort(function(a, b) {
            var ra = a.playing ? 0 : a.online ? 1 : 2, rb = b.playing ? 0 : b.online ? 1 : 2;
            return ra !== rb ? ra - rb : String(a.user).toLowerCase().localeCompare(String(b.user).toLowerCase());
        });
        return l;
    }
    // Friends: RA's (people you follow who follow you back) and Steam's.
    readonly property var friends: {
        var out = [];
        if (raShown) out = cheevosData.followingList.filter(function(p) { return p.mutual; }).map(raRow);
        if (steamShown) out = out.concat(steamData.friends.map(steamRow));
        if (xboxShown) out = out.concat(xboxData.friends.map(xboxRow));
        return byPresence(out);
    }
    // Playing now: Steam friends in a game; anyone you follow on RA who
    // unlocked something in the last half hour.
    readonly property var playingNow: {
        var out = [];
        if (raShown) out = cheevosData.followingList.filter(function(p) { return !!raRecent[String(p.user).toLowerCase()]; }).map(raRow);
        if (steamShown) out = out.concat(steamData.friends.filter(function(f) { return f.gameId !== ""; }).map(steamRow));
        if (xboxShown) out = out.concat(xboxData.friends.filter(function(f) { return f.playing; }).map(xboxRow));
        return byPresence(out);
    }
    // The feed: RA's unlocks and Steam friends' (in the game they're in), newest first.
    readonly property var feedAll: {
        var out = [], of = onlyFriend;
        if (of) {
            // One friend's unlocks: from their service's feed, whatever Show says.
            var src = of.source === "steam" ? steamData.friendFeed : of.source === "xbox" ? xboxData.activity : cheevosData.feed;
            return src.filter(function(x) { return x.user === of.user && (x.kind || "achievement") === "achievement"; });
        }
        if (raShown) out = out.concat(cheevosData.feed);
        if (steamShown) out = out.concat(steamData.friendFeed);
        if (xboxShown) out = out.concat(xboxData.activity);
        if (show === "all") out.sort(function(a, b) { return b.ms - a.ms; });
        return out;
    }
    readonly property bool feedLoading: (raShown && cheevosData.feedState === 1) || (steamShown && steamData.friendsState === 1) || (xboxShown && xboxData.activityState === 1)
    readonly property bool ranked: isBoard || view === "Top 10 worldwide"
    // Twitch: the channels you follow that are live now (A opens the stream).
    readonly property var liveRows: twitchData.followed.map(function(x) {
        return { source: "twitch", user: x.name, login: x.login, avatar: x.thumb, points: -1, playing: true, online: true, url: x.url,
                 sub: (x.game !== "" ? x.game + "  \u00B7  " : "") + cheevosData.raFmt(x.viewers) + " watching  \u00B7  " + x.title };
    })
    readonly property var rows: view === "Live on Twitch" ? liveRows
                              : view === "Playing now" ? playingNow
                              : view === "Friends" ? friends
                              : view === "Following" ? byName(cheevosData.followingList)
                              : view === "Followers" ? byName(cheevosData.followersList)
                              : isBoard ? board
                              : view === "Top 10 worldwide" ? cheevosData.topTenList : []
    readonly property int myRank: { for (var i = 0; i < board.length; i++) if (isMe(board[i].user)) return i + 1; return 0; }
    readonly property var nextUp: myRank > 1 ? board[myRank - 2] : null

    // The featured activity: the newest in the feed.
    readonly property var featured: feedAll.length > 0 ? feedAll[0] : null
    // The featured picture for the header band ("behind": RAHeader draws it,
    // under the tabs and clock), and whether it is wide (not a square badge).
    readonly property bool heroWide: featured !== null && ext(featured)
    readonly property string heroSource: heroStyle !== "behind" || !featured ? ""
                                         : heroWide ? String(featured.pic || "") : badgeUrl(featured.badge)

    // The featured picture's edge colour (ArtColors, in AchievementsView):
    // the band is filled with it. "" until it is known.
    readonly property string heroColor: heroSource === "" ? "" : (artColors.version, artColors.colorOf(heroSource, heroWide))

    readonly property color cardColor: whiteBackground ? "#ffffff" : "#2e2e2e"
    readonly property color railSel:   whiteBackground ? "#ffffff" : "#2b2b2b"
    readonly property color cAccent:   theme.accent
    readonly property bool  accentIsLight: (0.299 * cAccent.r + 0.587 * cAccent.g + 0.114 * cAccent.b) > 0.62
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function badgeUrl(b) { return b ? "https://media.retroachievements.org/Badge/" + b + ".png" : ""; }

    onRailIndexChanged: { list.currentIndex = 0; feedGrid.currentIndex = 0; dList.keep = 0; dList.currentIndex = 0; if (railIndex !== 0) onlyFriend = null; }

    // The feed loads the first time this tab is shown (it's a request per
    // person you follow, so not on every visit to RA), once follows are known.
    function maybeLoadFeed() {
        if (visible && raOn && cheevosData.feedState === 0 && cheevosData.followingTotal >= 0) cheevosData.loadFeed();
        if (visible && steamOn) steamData.loadFriends(false);
        if (visible && xboxOn) { xboxData.loadFriends(false); xboxData.loadActivity(false); }
        if (visible) twitchData.loadFollowed(false);
    }
    Timer { interval: 2 * 60 * 1000 + 5000; repeat: true; running: tab.visible && twitchData.signedIn; onTriggered: twitchData.loadFollowed(false) }
    // Xbox: friends (their presence comes with the list) and the feed, at
    // most every five minutes each while the page is open.
    Timer { interval: 5 * 60 * 1000 + 3000; repeat: true; running: tab.visible && tab.xboxOn; onTriggered: { xboxData.loadFriends(false); xboxData.loadActivity(false); } }
    // Who's in a game changes: Steam's presence is read again every two
    // minutes while the page is open (one request per 100 friends).
    Timer { interval: 2 * 60 * 1000 + 2000; repeat: true; running: tab.visible && tab.steamOn; onTriggered: steamData.loadFriends(false) }
    onVisibleChanged: maybeLoadFeed()
    Connections {
        target: cheevosData
        onFollowingTotalChanged: tab.maybeLoadFeed()
        onFeedStateChanged: tab.maybeLoadFeed()
    }

    // For the page's prompts (AchievementsView): "player" while a card is
    // open ("playerOpen" on a row of it that opens something), "people" in
    // the content (A opens a card).
    // (a profile is a page of its own with no prompts: "keyboard" is the page's state for none)
    readonly property string helpState: sheet.open ? "menu" : playerCard.shown ? "keyboard"
                                        : viewItem !== null ? "player" : (!railFocus ? "people" : "")
    // A row of a profile was opened: an unlock (a feed item) or a game
    // ({ source, gameId, name }). The page opens it, and B there comes back
    // to the profile, which stays as it was.
    signal profileUnlockOpened(var item)
    signal profileGameOpened(var game)
    function openPlayer() {
        // Discord: A on a server's header opens its invite link (the Discord
        // app or the browser, as the system has it); its other rows open nothing.
        if (isDiscord && !viewFocus) {
            var d = dList.currentIndex >= 0 && dList.currentIndex < discordData.widgetRows.length ? discordData.widgetRows[dList.currentIndex] : null;
            if (d && d.kind === "head" && d.url) { playAccept(); console.log("[discord] open the server's invite"); Qt.openUrlExternally(d.url); }
            return;
        }
        var it = viewFocus ? featured
               : isFeed ? (feedGrid.currentIndex >= 0 && feedGrid.currentIndex < feedAll.length ? feedAll[feedGrid.currentIndex] : null)
               : (list.currentIndex >= 0 && list.currentIndex < rows.length ? rows[list.currentIndex] : null);
        // (a stream: the Twitch app first, else the browser: theme.qml openTwitchStream)
        if (it && it.url && it.source === "twitch") { playAccept(); openTwitchStream(it.login, it.url); }
        else if (it && it.url) { playAccept(); Qt.openUrlExternally(it.url); }
        else if (it && it.source === "xbox" && (it.kind === "screenshot" || it.kind === "clip") && (it.full || it.pic)) { playAccept(); viewItem = it; shotView.forceActiveFocus(); }
        // An unlock in the feed: that achievement (people in the lists still open their card).
        else if ((viewFocus || isFeed) && isUnlock(it)) unlockOpened(it);
        // A person: their profile (RA's; a Steam or Xbox friend's from Friends and Playing now).
        else if (it && !ext(it)) playerCard.open(it.user);
        else if (it && !viewFocus && !isFeed && (it.source === "steam" || it.source === "xbox")) playerCard.open(it);
    }
    function helpAction(b) {
        if (sheet.open) { if (b === "cancel" || b === "menu") closeSheet(); return true; }
        if (b === "menu") { openSheet(); return true; }
        if (viewItem !== null) { if (b === "cancel" || b === "accept") closeView(); return true; }
        if (playerCard.visible) { if (b === "cancel") playerCard.close(); else if (b === "accept") playerCard.activate(); return true; }
        if (b === "accept" && !railFocus) { openPlayer(); return true; }
        if (b === "details" && discordShown) discordData.loadWidgets(true);      // (X: the page refreshes too)
        return false;
    }
    // (back from a game a profile opened: the profile is still up, and takes the keys again)
    onActiveFocusChanged: if (activeFocus) (playerCard.shown ? playerCard : isFeed ? feedGrid : isDiscord ? dList : list).forceActiveFocus()

    // ── Header: the newest activity ──────────────────────────────────────
    Item {
    id: feature
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: tab.bandHeight
        // The featured item's picture (heroStyle). "behind": RAHeader draws
        // it in the band, under the tabs and clock, as tall as the band and
        // faded into it at the sides (heroSource / heroWide above), with a
        // light shade toward its bottom so the words here read over it. "above":
        // a crisp tile over the words; an RA badge is 64 px, scaled up sharp.
        XImg {
        id: featBadge
            readonly property bool wide: tab.heroWide
            want: tab.heroStyle !== "above" || !tab.featured ? "" : wide ? tab.featured.pic : tab.badgeUrl(tab.featured.badge)
            sourceSize: wide ? Qt.size(decodePxFor(vpx(520)), 0) : Qt.size(64, 64)
            smooth: wide
            visible: false
        }
        RoundedArt {
            visible: tab.heroStyle === "above" && featBadge.status === Image.Ready
            anchors.horizontalCenter: parent.horizontalCenter
            y: vpx(58); height: vpx(104); width: featBadge.wide ? Math.round(height * 16 / 9) : height
            source: featBadge; stretchEdges: !featBadge.wide; crop: featBadge.wide; radius: vpx(6)
        }
        Column {
            readonly property bool low: tab.heroStyle === "above" && featBadge.status === Image.Ready
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: low ? vpx(166) : vpx(92) }
            width: parent.width * 0.6
            spacing: low ? vpx(0) : vpx(4)
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: tab.featured ? (tab.isMe(tab.featured.user) ? "You" : tab.featured.user)
                      : (tab.feedLoading ? "" : "Social")
                color: "white"; font.family: titleFont.name; font.pixelSize: parent.low ? fpx(26) : fpx(40)
                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.5)
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                textFormat: Text.StyledText
                text: tab.featured ? tab.bandLine(tab.featured)
                      : (tab.feedLoading ? "Loading activity…" : "No activity in the last 7 days")
                color: "#f0f0f0"; font.family: bodyFont.name; font.pixelSize: parent.low ? fpx(15) : fpx(18)
                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.5)
            }
            Item { width: 1; height: parent.low ? vpx(4) : vpx(10) }
            Rectangle {
            id: viewBtn
                visible: tab.featured !== null && (!tab.ext(tab.featured) || tab.isUnlock(tab.featured))
                readonly property bool hot: tab.viewFocus && tab.activeFocus && !playerCard.visible
                anchors.horizontalCenter: parent.horizontalCenter
                width: vpx(250); height: parent.low ? vpx(32) : vpx(44)
                radius: vpx(4)
                color: Qt.rgba(0, 0, 0, 0.45)
                RAFocus { on: viewBtn.hot }
                Text { anchors.centerIn: parent; text: "View"; color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(17) }
                TapHandler { onTapped: { tab.viewFocus = true; tab.railFocus = false; tab.forceActiveFocus(); tab.openPlayer(); } }
            }
        }
    }

    // ── Rail ─────────────────────────────────────────────────────────────
    Item {
    id: rail
        anchors { left: parent.left; top: parent.top; topMargin: tab.bandHeight; bottom: parent.bottom }
        width: vpx(322)
        Column {
            y: vpx(41); width: parent.width
            Repeater {
                model: tab.railNames
                delegate: Rectangle {
                    readonly property bool on: index === tab.railIndex
                    readonly property bool hot: on && tab.railFocus && !tab.showFocus && tab.activeFocus
                    width: rail.width; height: vpx(42)
                    color: hot ? Qt.lighter(theme.accent, 1.28) : (on ? tab.railSel : "transparent")      // focused: the bright accent, as the tab pill
                    readonly property color ink: hot ? (tab.accentIsLight ? "#111111" : "white") : theme.text
                    Rectangle {
                        visible: parent.on && !parent.hot
                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                        width: vpx(5); color: theme.accent
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(74); verticalCenter: parent.verticalCenter }
                        text: modelData + (modelData === "Playing now" && tab.playingNow.length > 0 ? " (" + tab.playingNow.length + ")"
                                         : modelData === "Live on Twitch" && tab.liveRows.length > 0 ? " (" + tab.liveRows.length + ")" : "")
                        color: parent.ink; opacity: parent.on ? 1 : 0.8
                        font.family: bodyFont.name; font.pixelSize: fpx(17)
                    }
                    TapHandler { onTapped: { tab.railIndex = index; tab.railFocus = true; tab.showFocus = false; tab.viewFocus = false; tab.forceActiveFocus(); playNav(); } }
                }
            }
            // Show: which source's people and unlocks (A steps through them).
            Item { width: 1; height: vpx(14); visible: false }
            Rectangle {
            id: showRow
                visible: false               // (More options has Show now)
                readonly property bool hot: tab.railFocus && tab.showFocus && tab.activeFocus
                x: vpx(60); width: rail.width - vpx(76); height: vpx(40)
                radius: vpx(4); color: tab.cardColor
                RAFocus { on: showRow.hot }
                Text {
                    anchors { left: parent.left; leftMargin: vpx(14); verticalCenter: parent.verticalCenter }
                    text: "Show: " + tab.showNames[tab.show]
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(15)
                }
                TapHandler { onTapped: { tab.railFocus = true; tab.showFocus = true; tab.viewFocus = false; tab.forceActiveFocus(); tab.cycleShow(); } }
            }
            // Why Steam's people are missing (a private friends list, mostly).
            Item { width: 1; height: vpx(10); visible: steamNote.visible }
            Text {
            id: steamNote
                visible: (tab.steamOn && steamData.friendsState === 3 && steamData.friendsNote !== "") || (tab.xboxOn && xboxData.friendsState === 3 && xboxData.friendsNote !== "")
                x: vpx(60); width: rail.width - vpx(76)
                wrapMode: Text.WordWrap
                text: (tab.steamOn && steamData.friendsState === 3 ? "Steam: " + steamData.friendsNote + "\n" : "") + (tab.xboxOn && xboxData.friendsState === 3 ? "Xbox: " + xboxData.friendsNote : "")
                color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(12)
            }
        }
    }
    Rectangle {
        anchors { left: rail.right; top: rail.top; bottom: parent.bottom }
        width: vpx(1); color: theme.text; opacity: 0.12
    }

    // One friend's unlocks only: who, and how to get everyone back.
    Row {
        visible: tab.isFeed && tab.onlyFriend !== null
        anchors { left: feedGrid.left; leftMargin: vpx(14); bottom: feedGrid.top; bottomMargin: vpx(2) }
        spacing: vpx(8)
        RAIcon { size: vpx(17); source: "../assets/images/fluent/person.svg"; anchors.verticalCenter: parent.verticalCenter }
        Text {
            textFormat: Text.PlainText
            text: tab.onlyFriend ? tab.onlyFriend.user + "\u2019s recent achievements" : ""
            color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(16); anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: "\u00B7  B shows everyone"
            color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(14); anchors.verticalCenter: parent.verticalCenter
        }
    }

    // ── Activity feed ────────────────────────────────────────────────────
    GridView {
    id: feedGrid
        visible: tab.isFeed
        anchors { left: rail.right; leftMargin: vpx(31); right: parent.right; rightMargin: vpx(39); top: rail.top; topMargin: tab.onlyFriend ? vpx(44) : vpx(10); bottom: parent.bottom }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
        clip: true
        focus: tab.isFeed && !tab.railFocus
        model: tab.isFeed ? tab.feedAll : []
        cellWidth: (width - leftMargin - rightMargin) / 2
        cellHeight: vpx(204)
        keyNavigationEnabled: false
        highlightMoveDuration: 120
        preferredHighlightBegin: vpx(14)
        preferredHighlightEnd: height - vpx(14) - helpPad
        highlightRangeMode: GridView.ApplyRange
        property bool navReady: false
        Component.onCompleted: navReady = true
        onCurrentIndexChanged: if (navReady && tab.activeFocus && !tab.railFocus && !tab.viewFocus) playNav()

        Text {
            anchors { top: parent.top; topMargin: vpx(100); horizontalCenter: parent.horizontalCenter }
            visible: tab.feedAll.length === 0
            text: tab.onlyFriend ? "Nothing from " + tab.onlyFriend.user + " in the feed right now"
                  : tab.feedLoading ? "Loading activity…"
                  : tab.show === "xbox" ? "Nothing in your Xbox activity feed"
                  : tab.show === "steam" || !tab.raOn ? "No unlocks from Steam friends in the games they're playing now"
                  : "No unlocks from you or the people you follow in the last 7 days"
            color: theme.text; opacity: 0.55
            font.family: bodyFont.name; font.pixelSize: fpx(16)
        }

        delegate: Item {
            width: feedGrid.cellWidth; height: feedGrid.cellHeight
            readonly property bool isSteam: tab.ext(modelData)        // Steam or Xbox: its own picture, no RA points
            Rectangle {
            id: card
                readonly property bool hot: index === feedGrid.currentIndex && !tab.railFocus && !tab.viewFocus && tab.activeFocus && !playerCard.visible
                // (a Steam unlock: the game's picture; the Web API gives a friend's unlock no icon)
                readonly property string picUrl: isSteam ? String(modelData.pic || "") : tab.badgeUrl(modelData.badge)
                // The picture's edge colour (ArtColors): the card is filled
                // with it. "" until known, or when the picture can't be read:
                // the card's normal colour then.
                readonly property string sampled: picUrl === "" ? "" : (artColors.version, artColors.colorOf(picUrl, isSteam))
                readonly property bool arted: sampled !== "" || badgeSrc.status === Image.Ready
                readonly property color ink: arted ? "white" : theme.text
                anchors { fill: parent; rightMargin: vpx(14); bottomMargin: vpx(14) }
                radius: vpx(4)
                color: sampled !== "" ? sampled : tab.cardColor
                clip: true
                // As the console's feed cards: the picture is the card. A
                // wide picture (Steam art, an Xbox screenshot) fills it,
                // cropped and never squeezed. A RetroAchievements badge stays
                // square and crisp, as tall as the card and centered, the
                // card's colour (its own edge colour) either side, with a
                // short soft blend. Who and when sit over it at the top,
                // what at the bottom, each over a light shade.
                XImg {
                id: badgeSrc
                    want: card.picUrl
                    sourceSize: isSteam ? Qt.size(460, 0) : Qt.size(64, 64)
                    smooth: isSteam; asynchronous: true
                    visible: false
                }
                RoundedArt {      // wide: the whole card, cropped
                    visible: badgeSrc.status === Image.Ready && isSteam
                    anchors.fill: parent
                    source: badgeSrc
                    crop: true
                    radius: card.radius
                }
                Item {            // badge: square, centered
                    visible: badgeSrc.status === Image.Ready && !isSteam
                    anchors.centerIn: parent
                    width: parent.height; height: parent.height
                    RoundedArt { anchors.fill: parent; source: badgeSrc; radius: 0 }
                    Rectangle {
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                        width: Math.ceil(parent.width / 8) + 1
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: card.color }
                            GradientStop { position: 1.0; color: Qt.rgba(card.color.r, card.color.g, card.color.b, 0) } }
                    }
                    Rectangle {
                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                        width: Math.ceil(parent.width / 8) + 1
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.rgba(card.color.r, card.color.g, card.color.b, 0) }
                            GradientStop { position: 1.0; color: card.color } }
                    }
                }
                Rectangle {       // light shade behind the name and time
                    visible: card.arted
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: vpx(56); radius: card.radius
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.46) }
                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.0) }
                    }
                }
                Rectangle {       // and behind the two lines at the bottom
                    visible: card.arted
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: vpx(96); radius: card.radius
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.0) }
                        GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.50) }
                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.62) }
                    }
                }
                XImg {
                id: av
                    placeholder: isSteam
                    x: vpx(12); y: vpx(10)
                    width: vpx(26); height: width
                    want: isSteam ? modelData.avatar : "https://media.retroachievements.org/UserPic/" + modelData.user + ".png"
                    sourceSize: Qt.size(hrpx(48), hrpx(48))
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Text {
                    anchors { left: av.right; leftMargin: vpx(8); verticalCenter: av.verticalCenter; right: ago.left; rightMargin: vpx(8) }
                    elide: Text.ElideRight
                    text: !isSteam && tab.isMe(modelData.user) ? "You" : modelData.user
                    color: card.ink; font.family: bodyFont.name; font.pixelSize: fpx(15)
                    style: card.arted ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.6)
                }
                Text {
                id: ago
                    anchors { right: srcChip.visible ? srcChip.left : parent.right; rightMargin: srcChip.visible ? vpx(8) : vpx(12); verticalCenter: av.verticalCenter }
                    text: cheevosData.timeAgo(modelData.ms)
                    color: card.ink; opacity: 0.9; font.family: bodyFont.name; font.pixelSize: fpx(14)
                    style: card.arted ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.6)
                }
                SourceLogo {
                id: srcChip
                    visible: tab.both
                    anchors { right: parent.right; rightMargin: vpx(12); verticalCenter: av.verticalCenter }
                    key: modelData.source || "ra"; size: vpx(16)
                }
                Column {
                    anchors { left: parent.left; leftMargin: vpx(14); right: parent.right; rightMargin: vpx(14); bottom: parent.bottom; bottomMargin: vpx(11) }
                    spacing: vpx(2)
                    Row {
                        width: parent.width
                        spacing: vpx(6)
                        PointsGlyph { visible: !isSteam; size: vpx(15); fill: card.arted || !whiteBackground ? "#e6e6e6" : "#303030"; textColor: card.arted ? "#202020" : card.color; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            width: parent.width - (isSteam ? 0 : vpx(21)); elide: Text.ElideRight
                            text: isSteam ? modelData.title : modelData.points + "  ·  " + modelData.title
                            color: card.ink; font.family: titleFont.name; font.pixelSize: fpx(17)
                            style: card.arted ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.6)
                        }
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: tab.cardLine(modelData) + (isSteam || modelData.hardcore ? "" : "  ·  softcore")
                        color: card.ink; opacity: card.arted ? 0.86 : 0.65; font.family: bodyFont.name; font.pixelSize: fpx(13)
                        style: card.arted ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.6)
                    }
                }
            }
            RAFocus { anchors.fill: card; on: card.hot }
            TapHandler {
                onTapped: {
                    tab.railFocus = false; tab.viewFocus = false; tab.forceActiveFocus();
                    if (feedGrid.currentIndex === index) tab.openPlayer(); else feedGrid.currentIndex = index;
                }
            }
        }
    }

    // ── Leaderboard: your figures above the ranking ──────────────────────
    Row {
    id: figures
        visible: tab.isBoard
        anchors { left: rail.right; leftMargin: vpx(45); top: rail.top; topMargin: vpx(26) }
        spacing: vpx(54)
        Repeater {
            model: [
                { icon: "people_community", title: "Your rank among people you follow",
                  value: tab.myRank > 0 ? "#" + tab.myRank + " of " + tab.board.length : "—" },
                { icon: "arrow_trending", title: "Next up",
                  value: tab.nextUp ? tab.nextUp.user + "  ·  " + cheevosData.raFmt(tab.nextUp.points - cheevosData.hardcorePoints) + " ahead"
                                    : (tab.myRank === 1 && tab.board.length > 1 ? "You're on top" : "—") },
                { icon: "trophy", title: "Site rank",
                  value: cheevosData.userRank > 0 ? "#" + cheevosData.raFmt(cheevosData.userRank) : "—" }
            ]
            delegate: Row {
                spacing: vpx(10)
                RAIcon { anchors.verticalCenter: parent.verticalCenter; size: vpx(36); source: "../assets/images/fluent/" + modelData.icon + ".svg" }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: modelData.title; color: theme.text; opacity: 0.75; font.family: titleFont.name; font.pixelSize: fpx(14) }
                    Text { text: modelData.value; color: theme.text; font.family: bodyFont.name; font.pixelSize: index === 1 ? fpx(18) : fpx(24) }
                }
            }
        }
    }

    // ── The lists ────────────────────────────────────────────────────────
    ListView {
    id: list
        visible: !tab.isFeed && !tab.isDiscord
        anchors { left: rail.right; leftMargin: vpx(31); right: parent.right; rightMargin: vpx(53); top: rail.top; topMargin: tab.isBoard ? vpx(86) : vpx(10); bottom: parent.bottom }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
        clip: true
        focus: !tab.isFeed && !tab.isDiscord && !tab.railFocus
        model: tab.isFeed || tab.isDiscord ? [] : tab.rows
        spacing: vpx(8)
        keyNavigationEnabled: false
        highlightMoveDuration: 120
        preferredHighlightBegin: vpx(14)
        preferredHighlightEnd: height - vpx(14) - helpPad
        highlightRangeMode: ListView.ApplyRange
        property bool navReady: false
        Component.onCompleted: navReady = true
        onCurrentIndexChanged: if (navReady && tab.activeFocus && !tab.railFocus && !tab.viewFocus) playNav()

        Text {
            anchors { top: parent.top; topMargin: vpx(100); horizontalCenter: parent.horizontalCenter }
            visible: !tab.isDiscord && (tab.rows.length === 0 || (tab.isBoard && tab.rows.length === 1))
            text: tab.view === "Top 10 worldwide" ? "Loading…"
                  : (tab.raShown && cheevosData.followingTotal < 0) || (tab.steamShown && steamData.friendsState === 1) || (tab.xboxShown && xboxData.friendsState === 1) ? "Loading…"
                  : tab.view === "Live on Twitch" ? (twitchData.followedState === 1 ? "Loading…" : twitchData.followedState === 3 ? "Twitch didn't answer: X tries again" : "Nobody you follow on Twitch is live right now")
                  : tab.view === "Playing now" ? "Nobody is playing right now"
                  : tab.view === "Friends" ? (tab.show === "xbox" ? (xboxData.friendsState === 3 ? xboxData.friendsNote : "No Xbox friends to show")
                                              : tab.show === "steam" || !tab.raOn ? (steamData.friendsState === 3 ? steamData.friendsNote : "No Steam friends to show")
                                              : "No friends yet: people you follow on RetroAchievements who follow you back show here")
                  : tab.view === "Followers" ? "No followers yet"
                  : "You don't follow anyone yet: follow players on retroachievements.org"
            color: theme.text; opacity: 0.55
            font.family: bodyFont.name; font.pixelSize: fpx(16)
        }

        delegate: Rectangle {
        id: row
            readonly property bool isSteam: tab.ext(modelData)
            readonly property bool mine: !isSteam && tab.isMe(modelData.user)
            readonly property bool hasPts: modelData.points !== undefined && modelData.points >= 0
            readonly property bool hot: ListView.isCurrentItem && !tab.railFocus && !tab.viewFocus && tab.activeFocus && !playerCard.visible
            width: list.width - list.leftMargin - list.rightMargin
            height: vpx(86)
            radius: vpx(4)
            color: mine ? tab.mixc(tab.cardColor, tab.cAccent, whiteBackground ? 0.14 : 0.22) : tab.cardColor
            RAFocus { on: row.hot }
            Rectangle {
                visible: row.mine
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                width: vpx(4); radius: vpx(2); color: theme.accent
            }
            Text {
            id: rankText
                visible: tab.ranked
                anchors { left: parent.left; leftMargin: vpx(20); verticalCenter: parent.verticalCenter }
                width: tab.ranked ? vpx(52) : 0
                text: "#" + (index + 1)
                color: index < 3 ? Qt.lighter(tab.cAccent, whiteBackground ? 1.0 : 1.5) : theme.text
                font.family: titleFont.name; font.pixelSize: fpx(26)
            }
            // The picture, round (as the console's people), with a dot on
            // its edge for in a game (bright) or online (gray).
            Item {
            id: av2
                anchors { left: rankText.right; leftMargin: tab.ranked ? vpx(8) : vpx(22); verticalCenter: parent.verticalCenter }
                width: vpx(60); height: width
                XImg {
                id: av2Img
                    anchors.fill: parent
                    placeholder: row.isSteam
                    want: row.isSteam ? (modelData.avatar || "") : modelData.user ? "https://media.retroachievements.org/UserPic/" + modelData.user + ".png" : ""
                    sourceSize: Qt.size(hrpx(120), hrpx(120))
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    visible: false
                }
                OpacityMask {
                    anchors.fill: parent
                    source: av2Img
                    maskSource: Rectangle { width: av2.width; height: av2.height; radius: width / 2 }
                }
                Rectangle {
                    visible: modelData.online === true
                    anchors { right: parent.right; bottom: parent.bottom; rightMargin: vpx(1); bottomMargin: vpx(1) }
                    width: vpx(16); height: width; radius: width / 2
                    color: modelData.playing === true ? Qt.lighter(theme.accent, 1.4) : "#bdbdbd"
                    border.width: vpx(2); border.color: row.color
                }
            }
            SourceLogo {
            id: rowChip
                visible: (tab.both && (tab.view === "Friends" || tab.view === "Playing now")) || tab.view === "Live on Twitch"
                anchors { right: parent.right; rightMargin: vpx(20); verticalCenter: parent.verticalCenter }
                key: modelData.source || "ra"; size: vpx(26)
            }
            Column {
                anchors { left: av2.right; leftMargin: vpx(18); right: ptsCol.left; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                spacing: vpx(3)
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: modelData.user + (row.mine ? " (you)" : "")
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(23)
                }
                Text {
                    visible: text !== ""
                    width: parent.width; elide: Text.ElideRight
                    text: modelData.sub !== undefined ? modelData.sub
                          : row.mine || tab.view === "Top 10 worldwide" ? ""
                          : tab.view === "Followers" ? (modelData.mutual ? "You follow each other" : "Follows you")
                          : (modelData.mutual ? "Follows you" : "You follow")
                    color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(16)
                }
            }
            Column {
            id: ptsCol
                visible: row.hasPts
                width: row.hasPts ? implicitWidth : 0
                anchors { right: rowChip.visible ? rowChip.left : parent.right; rightMargin: rowChip.visible ? vpx(16) : vpx(20); verticalCenter: parent.verticalCenter }
                Row {
                    anchors.right: parent.right
                    spacing: vpx(6)
                    PointsGlyph { size: vpx(16); fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: row.color; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: row.hasPts ? cheevosData.raFmt(modelData.points) : ""; color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(20) }
                }
                Text {
                    anchors.right: parent.right
                    text: !row.hasPts ? "" : tab.view === "Top 10 worldwide" ? cheevosData.raFmt(modelData.retro) + " RetroPoints"
                                              : (modelData.softcore > 0 ? cheevosData.raFmt(modelData.softcore) + " softcore" : "")
                    visible: text !== ""
                    color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(12)
                }
            }
            TapHandler {
                onTapped: {
                    tab.railFocus = false; tab.viewFocus = false; tab.forceActiveFocus();
                    if (list.currentIndex === index) tab.openPlayer(); else list.currentIndex = index;
                }
            }
        }
    }
    // ── Discord: your servers' widgets ───────────────────────────────────
    // One list across the servers: a server's header (its name, how many
    // are online, "Open in Discord" when it has an invite link), then one
    // line (loading, the widget is off, ...) or its voice channels and who
    // is online. Rows as Social's other lists; only a header opens anything.
    ListView {
    id: dList
        visible: tab.isDiscord
        anchors { left: rail.right; leftMargin: vpx(31); right: parent.right; rightMargin: vpx(53); top: rail.top; topMargin: vpx(10); bottom: parent.bottom }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad
        clip: true
        focus: tab.isDiscord && !tab.railFocus
        model: tab.isDiscord ? discordData.widgetRows : []
        spacing: vpx(8)
        keyNavigationEnabled: false
        highlightMoveDuration: 120
        preferredHighlightBegin: vpx(14)
        preferredHighlightEnd: height - vpx(14) - helpPad
        highlightRangeMode: ListView.ApplyRange
        // (the rows are a new list after every read: stay on the row)
        property int keep: 0
        property bool navReady: false
        Component.onCompleted: navReady = true
        onModelChanged: if (count > 0) currentIndex = Math.min(keep, count - 1)
        onCurrentIndexChanged: { if (count > 0 && currentIndex >= 0) keep = currentIndex; if (navReady && tab.activeFocus && !tab.railFocus && !tab.viewFocus && tab.isDiscord) playNav(); }

        delegate: Rectangle {
        id: drow
            readonly property string kind: modelData.kind
            readonly property bool head: kind === "head"
            readonly property bool hot: ListView.isCurrentItem && !tab.railFocus && !tab.viewFocus && tab.activeFocus && !playerCard.visible
            width: dList.width - dList.leftMargin - dList.rightMargin
            height: head ? vpx(86) : kind === "mem" ? vpx(64) : vpx(48)
            radius: vpx(4)
            color: head ? tab.mixc(tab.cardColor, tab.cAccent, whiteBackground ? 0.10 : 0.16) : tab.cardColor
            RAFocus { on: drow.hot }
            // What the row is: the server (Discord's logo), a voice channel, a person, a line.
            Item {
            id: dIcon
                anchors { left: parent.left; leftMargin: drow.head ? vpx(22) : vpx(30); verticalCenter: parent.verticalCenter }
                width: drow.head ? vpx(60) : drow.kind === "note" ? 0 : vpx(44); height: drow.kind === "note" ? 0 : width
                SourceLogo { visible: drow.head; anchors.centerIn: parent; key: "discord"; size: vpx(36) }
                RAIcon { visible: drow.kind === "chan"; anchors.centerIn: parent; size: vpx(22); opacity: 0.75; source: "../assets/images/fluent/headset.svg" }
                XImg {
                id: dAv
                    anchors.fill: parent
                    placeholder: true                           // (a picture that doesn't load: the plain person tile)
                    want: drow.kind === "mem" ? String(modelData.avatar || "") : ""
                    sourceSize: Qt.size(hrpx(96), hrpx(96))
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    visible: false
                }
                OpacityMask {
                    visible: drow.kind === "mem"
                    anchors.fill: parent
                    source: dAv
                    maskSource: Rectangle { width: dAv.width; height: dAv.height; radius: width / 2 }
                }
                // Online (green), idle (amber), do not disturb (red).
                Rectangle {
                    visible: drow.kind === "mem"
                    anchors { right: parent.right; bottom: parent.bottom }
                    width: vpx(14); height: width; radius: width / 2
                    color: modelData.status === "idle" ? "#f0b232" : modelData.status === "dnd" ? "#f23f43" : "#3fbf4f"
                    border.width: vpx(2); border.color: drow.color
                }
            }
            Column {
                anchors { left: dIcon.right; leftMargin: drow.kind === "note" ? 0 : vpx(18); right: dOpen.left; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                spacing: vpx(3)
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: modelData.title || ""
                    color: theme.text; opacity: drow.kind === "note" ? 0.65 : 1
                    font.family: bodyFont.name; font.pixelSize: drow.head ? fpx(23) : drow.kind === "note" ? fpx(16) : fpx(18)
                }
                Text {
                    visible: text !== ""
                    width: parent.width; elide: Text.ElideRight
                    text: modelData.sub || ""
                    color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: drow.head ? fpx(16) : fpx(14)
                }
            }
            // A server with an invite link: A opens it.
            Text {
            id: dOpen
                visible: drow.head && !!modelData.url
                width: visible ? implicitWidth : 0
                anchors { right: parent.right; rightMargin: vpx(22); verticalCenter: parent.verticalCenter }
                text: "Open in Discord"
                color: theme.text; opacity: 0.8; font.family: bodyFont.name; font.pixelSize: fpx(16)
            }
            TapHandler {
                onTapped: {
                    tab.railFocus = false; tab.viewFocus = false; tab.forceActiveFocus();
                    if (dList.currentIndex === index) tab.openPlayer(); else dList.currentIndex = index;
                }
            }
        }
    }
    WheelNav {
        anchors.fill: tab.isFeed ? feedGrid : tab.isDiscord ? dList : list
        view: tab.isFeed ? feedGrid : tab.isDiscord ? dList : list
        columns: tab.isFeed ? 2 : 1
        active: tab.visible && !playerCard.visible && !searchOpen
        onStepped: function(quiet) { if (!quiet) playNav(); }
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    readonly property int count: isFeed ? feedAll.length : isDiscord ? discordData.widgetRows.length : rows.length
    readonly property int cursor: isFeed ? feedGrid.currentIndex : isDiscord ? dList.currentIndex : list.currentIndex
    function setCursor(i) { if (isFeed) feedGrid.currentIndex = i; else if (isDiscord) dList.currentIndex = i; else list.currentIndex = i; }
    readonly property int cols: isFeed ? 2 : 1
    function upFromTop() {
        if (featured) { viewFocus = true; playNav(); }
        else exitUp();
    }
    Keys.onUpPressed: {
        event.accepted = true;
        if (playerCard.visible) return;
        if (railFocus) {
            if (showFocus) { showFocus = false; playNav(); }
            else if (railIndex > 0) { railIndex--; playNav(); } else exitUp();
            return;
        }
        if (viewFocus) { exitUp(); return; }
        if (cursor - cols >= 0) setCursor(cursor - cols);
        else upFromTop();
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (railFocus) {
            if (railIndex < railNames.length - 1) { railIndex++; playNav(); }
            return;
        }
        if (viewFocus) { viewFocus = false; playNav(); return; }
        if (cursor + cols < count) setCursor(cursor + cols);
        else if (cols > 1 && Math.floor(cursor / cols) < Math.floor((count - 1) / cols)) setCursor(count - 1);
    }
    Keys.onLeftPressed: {
        event.accepted = true;
        if (railFocus || viewFocus) return;
        if (cols > 1 && cursor % cols > 0) setCursor(cursor - 1);
        else { railFocus = true; playNav(); }
    }
    Keys.onRightPressed: {
        event.accepted = true;
        if (viewFocus) return;
        if (railFocus) { railFocus = false; showFocus = false; playNav(); return; }
        if (cols > 1 && cursor % cols < cols - 1 && cursor + 1 < count) setCursor(cursor + 1);
    }
    Keys.onPressed: {
        // Start: More options (here it's the theme's, not Pegasus's menu).
        // (Start on a controller; F1 on a keyboard, Pegasus's own menu key)
        if ((event.key === 1048587 || event.key === Qt.Key_F1) && !event.isAutoRepeat) { event.accepted = true; if (!playerCard.visible) openSheet(); return; }
        // X on Discord: its servers again (not accepted: the page's own refresh follows).
        if (api.keys.isDetails(event) && !event.isAutoRepeat && discordShown) discordData.loadWidgets(true);
        if (api.keys.isAccept(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (railFocus && showFocus) cycleShow();
            else if (railFocus) { railFocus = false; playNav(); }
            else openPlayer();
        }
    }

    // ── More options (Start) ─────────────────────────────────────────────
    // Show: whose people and unlocks (the services that are set up), and
    // Refresh. Start is the theme's on this page; B or Start closes.
    signal refreshAsked()
    readonly property var sheetItems: {
        var out = [], icons = { "all": "people_community", "ra": "retroachievements", "steam": "steam", "xbox": "xbox" };
        for (var i = 0; i < showOrder.length; i++)
            out.push({ act: "show:" + showOrder[i], text: "Show: " + showNames[showOrder[i]], icon: icons[showOrder[i]], on: show === showOrder[i] });
        out.push({ act: "refresh", text: "Refresh", icon: "arrow_clockwise", rule: true });
        return out;
    }
    function openSheet() { playAccept(); sheet.show(); }
    function closeSheet() { sheet.open = false; playBack(); tab.forceActiveFocus(); }
    OptionsSheet {
    id: sheet
        parent: tab.parent
        z: 130
        title: "More options"
        items: tab.sheetItems
        onPicked: {
            if (item.act === "refresh") { sheet.open = false; tab.forceActiveFocus(); if (tab.discordShown) discordData.loadWidgets(true); tab.refreshAsked(); return; }
            tab.onlyFriend = null;
            tab.show = item.act.slice(5); list.currentIndex = 0; feedGrid.currentIndex = 0; playAccept();
            sheet.open = false; tab.forceActiveFocus();
        }
        onBack: tab.closeSheet()
        onClosed: tab.closeSheet()
    }

    // An Xbox screenshot, full screen (its full-size picture when the item
    // has one, else the card's).
    FocusScope {
    id: shotView
        visible: tab.viewItem !== null
        parent: tab.parent
        anchors.fill: parent
        z: 120
        Rectangle { anchors.fill: parent; color: "black" }
        XImg {
            anchors.fill: parent
            want: tab.viewItem ? (tab.viewItem.kind === "screenshot" && tab.viewItem.full ? tab.viewItem.full : tab.viewItem.pic) : ""
            fillMode: Image.PreserveAspectFit; smooth: true
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: vpx(22) }
            width: shotLabel.implicitWidth + vpx(32); height: vpx(36); radius: height / 2
            color: Qt.rgba(0, 0, 0, 0.55)
            Text {
            id: shotLabel
                anchors.centerIn: parent
                text: tab.viewItem ? (tab.viewItem.user !== "" ? tab.viewItem.user + "  \u00B7  " : "") + (tab.viewItem.game || "") : ""
                color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(15)
            }
        }
        MouseArea { anchors.fill: parent; onClicked: tab.closeView() }
        Keys.onPressed: {
            event.accepted = true;
            if (!event.isAutoRepeat && (api.keys.isCancel(event) || api.keys.isAccept(event))) tab.closeView();
        }
    }

    // A person's profile, over the tab.
    RAPlayerCard {
    id: playerCard
        host: tab                               // (drawn over the whole page, shown with this tab)
        interactive: true
        onUnlockOpened: tab.profileUnlockOpened(item)
        onGameOpened: tab.profileGameOpened(game)
        onClosed: { playerCard.focus = false; tab.forceActiveFocus(); }
    }
}
