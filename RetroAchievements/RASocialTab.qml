// XBSX-Experience – RASocialTab.qml
// The Social tab of the RetroAchievements page, after the console's:
//   header  the newest activity (who, what they unlocked, in which game) on
//           the band, with View (that player's card) and the achievement's
//           badge faint behind it
//   rail    Activity feed, Friends, Following, Followers, Leaderboard,
//           Top 10 worldwide
//   feed    the last 7 days of unlocks by you and the people you follow, as
//           cards two to a row (CheevosData.loadFeed, read the first time
//           this tab is shown)
//   lists   Friends (people you follow who follow you back: RA has no
//           friends as such), Following and Followers by name; Leaderboard
//           is you and the people you follow by points, with your rank among
//           them, who's next up and your site rank above it; Top 10 is RA's
//   A on anything opens that player's card (RAPlayerCard). RA has no posts,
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
    readonly property var railNames: ["Activity feed", "Friends", "Following", "Followers", "Leaderboard", "Top 10 worldwide"]
    property int railIndex: 0
    property bool railFocus: false
    property bool viewFocus: false             // on the header's View button
    readonly property bool isFeed: railIndex === 0
    readonly property bool isBoard: railIndex === 4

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
    readonly property var friends: byName(cheevosData.followingList.filter(function(p) { return p.mutual; }))
    readonly property bool ranked: railIndex === 4 || railIndex === 5
    readonly property var rows: railIndex === 1 ? friends
                              : railIndex === 2 ? byName(cheevosData.followingList)
                              : railIndex === 3 ? byName(cheevosData.followersList)
                              : railIndex === 4 ? board
                              : railIndex === 5 ? cheevosData.topTenList : []
    readonly property int myRank: { for (var i = 0; i < board.length; i++) if (isMe(board[i].user)) return i + 1; return 0; }
    readonly property var nextUp: myRank > 1 ? board[myRank - 2] : null

    // The featured activity: the newest in the feed.
    readonly property var featured: cheevosData.feed.length > 0 ? cheevosData.feed[0] : null

    readonly property color cardColor: whiteBackground ? "#ffffff" : "#2e2e2e"
    readonly property color railSel:   whiteBackground ? "#ffffff" : "#2b2b2b"
    readonly property color cAccent:   theme.accent
    readonly property bool  accentIsLight: (0.299 * cAccent.r + 0.587 * cAccent.g + 0.114 * cAccent.b) > 0.62
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function badgeUrl(b) { return b ? "https://media.retroachievements.org/Badge/" + b + ".png" : ""; }

    onRailIndexChanged: { list.currentIndex = 0; feedGrid.currentIndex = 0; }

    // The feed loads the first time this tab is shown (it's a request per
    // person you follow, so not on every visit to RA), once follows are known.
    function maybeLoadFeed() {
        if (visible && cheevosData.feedState === 0 && cheevosData.followingTotal >= 0) cheevosData.loadFeed();
    }
    onVisibleChanged: maybeLoadFeed()
    Connections {
        target: cheevosData
        onFollowingTotalChanged: tab.maybeLoadFeed()
        onFeedStateChanged: tab.maybeLoadFeed()
    }

    // For the page's prompts (AchievementsView): "player" while a card is
    // open, "people" in the content (A opens a card).
    readonly property string helpState: playerCard.visible ? "player" : (!railFocus ? "people" : "")
    function openPlayer() {
        if (viewFocus) { if (featured) playerCard.open(featured.user); return; }
        if (isFeed) {
            if (feedGrid.currentIndex >= 0 && feedGrid.currentIndex < cheevosData.feed.length)
                playerCard.open(cheevosData.feed[feedGrid.currentIndex].user);
            return;
        }
        if (list.currentIndex >= 0 && list.currentIndex < rows.length) playerCard.open(rows[list.currentIndex].user);
    }
    function helpAction(b) {
        if (playerCard.visible) { if (b === "cancel" || b === "accept") playerCard.close(); return true; }
        if (b === "accept" && !railFocus) { openPlayer(); return true; }
        return false;
    }
    onActiveFocusChanged: if (activeFocus) (isFeed ? feedGrid : list).forceActiveFocus()

    // ── Header: the newest activity ──────────────────────────────────────
    Item {
    id: feature
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: tab.bandHeight
        // The achievement's badge, big and faint, fading out to the left so
        // it has no hard edge on the band.
        Image {
        id: featBadge
            anchors { right: parent.right; rightMargin: parent.width * 0.06; verticalCenter: parent.verticalCenter; verticalCenterOffset: vpx(12) }
            width: vpx(180); height: width
            source: tab.featured ? tab.badgeUrl(tab.featured.badge) : ""
            sourceSize: Qt.size(64, 64)
            smooth: false; asynchronous: true
            visible: false
        }
        OpacityMask {
            anchors.fill: featBadge
            source: featBadge
            visible: featBadge.status === Image.Ready
            opacity: 0.3
            maskSource: Rectangle {
                width: featBadge.width; height: featBadge.height
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.7; color: "white" }
                }
            }
        }
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: vpx(84) }
            width: parent.width * 0.6
            spacing: vpx(4)
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: tab.featured ? (tab.isMe(tab.featured.user) ? "You" : tab.featured.user)
                      : (cheevosData.feedState === 1 ? "" : "Social")
                color: "white"; font.family: titleFont.name; font.pixelSize: fpx(40)
            }
            Text {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                textFormat: Text.StyledText
                text: tab.featured ? "unlocked <b>" + tab.featured.title + "</b> in " + tab.featured.game
                      : (cheevosData.feedState === 1 ? "Loading activity…" : "No activity in the last 7 days")
                color: "#f0f0f0"; font.family: bodyFont.name; font.pixelSize: fpx(18)
            }
            Item { width: 1; height: vpx(10) }
            Rectangle {
            id: viewBtn
                visible: tab.featured !== null
                readonly property bool hot: tab.viewFocus && tab.activeFocus && !playerCard.visible
                anchors.horizontalCenter: parent.horizontalCenter
                width: vpx(250); height: vpx(44)
                radius: vpx(4)
                color: Qt.rgba(0, 0, 0, 0.35)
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
                    readonly property bool hot: on && tab.railFocus && tab.activeFocus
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
                        text: modelData
                        color: parent.ink; opacity: parent.on ? 1 : 0.8
                        font.family: bodyFont.name; font.pixelSize: fpx(17)
                    }
                    TapHandler { onTapped: { tab.railIndex = index; tab.railFocus = true; tab.viewFocus = false; tab.forceActiveFocus(); playNav(); } }
                }
            }
        }
    }
    Rectangle {
        anchors { left: rail.right; top: rail.top; bottom: parent.bottom }
        width: vpx(1); color: theme.text; opacity: 0.12
    }

    // ── Activity feed ────────────────────────────────────────────────────
    GridView {
    id: feedGrid
        visible: tab.isFeed
        anchors { left: rail.right; leftMargin: vpx(31); right: parent.right; rightMargin: vpx(39); top: rail.top; topMargin: vpx(10); bottom: parent.bottom }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
        clip: true
        focus: tab.isFeed && !tab.railFocus
        model: tab.isFeed ? cheevosData.feed : []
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
            visible: cheevosData.feed.length === 0
            text: cheevosData.feedState === 1 ? "Loading activity…"
                  : "No unlocks from you or the people you follow in the last 7 days"
            color: theme.text; opacity: 0.55
            font.family: bodyFont.name; font.pixelSize: fpx(16)
        }

        delegate: Item {
            width: feedGrid.cellWidth; height: feedGrid.cellHeight
            Rectangle {
            id: card
                readonly property bool hot: index === feedGrid.currentIndex && !tab.railFocus && !tab.viewFocus && tab.activeFocus && !playerCard.visible
                anchors { fill: parent; rightMargin: vpx(14); bottomMargin: vpx(14) }
                radius: vpx(4)
                color: tab.cardColor
                clip: true
                // The picture is the card's whole header, edge to edge, as
                // the console's feed cards have it: the achievement's badge
                // whole and crisp in the middle of the strip, its edge colors
                // carried out to the sides (RoundedArt's widescreen patch,
                // as on a game's Progress rows). Who and when sit over it.
                Item {
                id: pic
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: vpx(124)
                    clip: true
                    Image {
                    id: badgeSrc
                        source: tab.badgeUrl(modelData.badge)
                        sourceSize: Qt.size(64, 64)
                        smooth: false; asynchronous: true
                        visible: false
                    }
                    RoundedArt {
                        width: parent.width; height: parent.height + vpx(8)      // only the top corners round
                        source: badgeSrc
                        stretchEdges: true
                        radius: vpx(4)
                        visible: badgeSrc.status === Image.Ready
                    }
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; top: parent.top }
                        height: vpx(52)
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.62) }
                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.0) }
                        }
                    }
                }
                Image {
                id: av
                    x: vpx(12); y: vpx(10)
                    width: vpx(26); height: width
                    source: "https://media.retroachievements.org/UserPic/" + modelData.user + ".png"
                    sourceSize: Qt.size(hrpx(48), hrpx(48))
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                Text {
                    anchors { left: av.right; leftMargin: vpx(8); verticalCenter: av.verticalCenter; right: ago.left; rightMargin: vpx(8) }
                    elide: Text.ElideRight
                    text: tab.isMe(modelData.user) ? "You" : modelData.user
                    color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(15)
                    style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.6)
                }
                Text {
                id: ago
                    anchors { right: parent.right; rightMargin: vpx(12); verticalCenter: av.verticalCenter }
                    text: cheevosData.timeAgo(modelData.ms)
                    color: "white"; opacity: 0.9; font.family: bodyFont.name; font.pixelSize: fpx(14)
                    style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.6)
                }
                Column {
                    anchors { left: parent.left; leftMargin: vpx(14); right: parent.right; rightMargin: vpx(14); top: pic.bottom; topMargin: vpx(9) }
                    spacing: vpx(2)
                    Row {
                        width: parent.width
                        spacing: vpx(6)
                        PointsGlyph { size: vpx(15); fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: card.color; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            width: parent.width - vpx(21); elide: Text.ElideRight
                            text: modelData.points + "  ·  " + modelData.title
                            color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(17)
                        }
                    }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: "Unlocked in " + modelData.game + (modelData.hardcore ? "" : "  ·  softcore")
                        color: theme.text; opacity: 0.65; font.family: bodyFont.name; font.pixelSize: fpx(13)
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
        visible: !tab.isFeed
        anchors { left: rail.right; leftMargin: vpx(31); right: parent.right; rightMargin: vpx(53); top: rail.top; topMargin: tab.isBoard ? vpx(86) : vpx(10); bottom: parent.bottom }
        leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(14); bottomMargin: vpx(14) + helpPad      // helpPad: the last row comes up clear of the prompt pill
        clip: true
        focus: !tab.isFeed && !tab.railFocus
        model: tab.isFeed ? [] : tab.rows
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
            visible: tab.rows.length === 0 || (tab.isBoard && tab.rows.length === 1)
            text: tab.railIndex === 5 ? "Loading…"
                  : cheevosData.followingTotal < 0 ? "Loading…"
                  : tab.railIndex === 1 ? "No friends yet: people you follow who follow you back show here"
                  : tab.railIndex === 3 ? "No followers yet"
                  : "You don't follow anyone yet: follow players on retroachievements.org"
            color: theme.text; opacity: 0.55
            font.family: bodyFont.name; font.pixelSize: fpx(16)
        }

        delegate: Rectangle {
        id: row
            readonly property bool mine: tab.isMe(modelData.user)
            readonly property bool hot: ListView.isCurrentItem && !tab.railFocus && !tab.viewFocus && tab.activeFocus && !playerCard.visible
            width: list.width - list.leftMargin - list.rightMargin
            height: vpx(64)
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
            Image {
            id: av2
                anchors { left: rankText.right; leftMargin: tab.ranked ? vpx(8) : vpx(20); verticalCenter: parent.verticalCenter }
                width: vpx(42); height: width
                source: modelData.user ? "https://media.retroachievements.org/UserPic/" + modelData.user + ".png" : ""
                sourceSize: Qt.size(hrpx(84), hrpx(84))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true; smooth: true
            }
            Column {
                anchors { left: av2.right; leftMargin: vpx(14); right: ptsCol.left; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: modelData.user + (row.mine ? " (you)" : "")
                    color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(18)
                }
                Text {
                    visible: text !== ""
                    text: row.mine || tab.railIndex === 5 ? ""
                          : tab.railIndex === 1 ? "You follow each other"
                          : tab.railIndex === 3 ? (modelData.mutual ? "You follow each other" : "Follows you")
                          : (modelData.mutual ? "Follows you" : "You follow")
                    color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
            }
            Column {
            id: ptsCol
                anchors { right: parent.right; rightMargin: vpx(20); verticalCenter: parent.verticalCenter }
                Row {
                    anchors.right: parent.right
                    spacing: vpx(6)
                    PointsGlyph { size: vpx(16); fill: whiteBackground ? "#303030" : "#e6e6e6"; textColor: row.color; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: cheevosData.raFmt(modelData.points); color: theme.text; font.family: bodyFont.name; font.pixelSize: fpx(20) }
                }
                Text {
                    anchors.right: parent.right
                    text: tab.railIndex === 5 ? cheevosData.raFmt(modelData.retro) + " RetroPoints"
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
    WheelNav {
        anchors.fill: tab.isFeed ? feedGrid : list
        view: tab.isFeed ? feedGrid : list
        columns: tab.isFeed ? 2 : 1
        active: tab.visible && !playerCard.visible && !searchOpen
        onStepped: function(quiet) { if (!quiet) playNav(); }
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    readonly property int count: isFeed ? cheevosData.feed.length : rows.length
    readonly property int cursor: isFeed ? feedGrid.currentIndex : list.currentIndex
    function setCursor(i) { if (isFeed) feedGrid.currentIndex = i; else list.currentIndex = i; }
    readonly property int cols: isFeed ? 2 : 1
    function upFromTop() {
        if (featured) { viewFocus = true; playNav(); }
        else exitUp();
    }
    Keys.onUpPressed: {
        event.accepted = true;
        if (playerCard.visible) return;
        if (railFocus) { if (railIndex > 0) { railIndex--; playNav(); } else exitUp(); return; }
        if (viewFocus) { exitUp(); return; }
        if (cursor - cols >= 0) setCursor(cursor - cols);
        else upFromTop();
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (railFocus) { if (railIndex < railNames.length - 1) { railIndex++; playNav(); } return; }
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
        if (railFocus) { railFocus = false; playNav(); return; }
        if (cols > 1 && cursor % cols < cols - 1 && cursor + 1 < count) setCursor(cursor + 1);
    }
    Keys.onPressed: {
        if (api.keys.isAccept(event) && !event.isAutoRepeat) {
            event.accepted = true;
            if (railFocus) { railFocus = false; playNav(); }
            else openPlayer();
        }
    }

    // A player's card, over the tab.
    RAPlayerCard {
    id: playerCard
        onClosed: { playerCard.focus = false; tab.forceActiveFocus(); }
    }
}
