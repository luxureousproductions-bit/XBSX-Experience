// XBSX-Experience – RAWelcomeTab.qml
// The Welcome tab of the RetroAchievements page, after the console's
// profile Welcome: your name and points, your username big, what you're
// playing and your motto, rank / following / followers / member since, a
// strip of your latest awards, your avatar in the middle, and a column of
// buttons on the right. It's what the RA page opens on from Home and the
// App Drawer (a game's own page still opens straight to its progress).
//
// The page is your accent, from bright to dark, under a dark top strip
// for the tabs. Icons: Fluent UI System Icons (assets/images/fluent, MIT).
//
// The awards strip opens a side panel (after the console's Badge showcase):
// every award, newest first, with its game, console, kind and date; A on one
// opens that game's progress, B closes.
//
// Keys: Left / Right between the awards strip and the buttons, Up / Down
// in the buttons, A does it.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "raEmblems.js" as Emb

FocusScope {
id: tab

    signal goTab(string name)
    // Up at the very top: the page moves focus up onto the tab row.
    signal exitUp()

    property bool inButtons: false
    property int button: 0
    readonly property var buttons: [
        { label: "Recently played", icon: "history",         value: "" },
        { label: "Awards",          icon: "ribbon",          value: cheevosData.awardsLoaded ? cheevosData.raFmt(cheevosData.awardsList.length) : "" },
        { label: "Search games",    icon: "search",          value: "" },
        { label: "Refresh",         icon: "arrow_clockwise", value: "" },
        { label: "RA settings",     icon: "settings",        value: "" }
    ]
    // Ten awards, two rows of five, like the console's badges: RA's own
    // badges first (site awards: Achievement Unlocks / Points Yield, Patreon
    // Supporter, Certified Legend; and event awards), then your newest game
    // awards (awardsList is newest first). The console lets you pick these;
    // that menu comes later.
    function isGameAward(a) { return a.AwardType === "Mastery/Completion" || a.AwardType === "Game Beaten"; }
    readonly property var latest: {
        var src = cheevosData.awardsList || [], out = [], pass, i;
        for (pass = 0; pass < 2; pass++)
            for (i = 0; i < src.length && out.length < 10; i++) {
                var a = src[i];
                if (isGameAward(a) === (pass === 0)) continue;     // badges first, games second
                out.push({ icon: a.ImageIcon || "", mythic: a.AwardType === "Mastery/Completion", src: i });
            }
        return out;
    }
    // Friends: RA has none as such, only follows; a mutual follow is the
    // nearest thing.
    // Friends, Following, Followers: across what's connected. RA's own
    // (friends = people you follow who follow you back), Steam's friends
    // list, and Xbox's people (peoplehub: you follow them / they follow you /
    // both). Steam's and Xbox's lists are read when this page is shown.
    // (Build 440) Settings › Account › Linked accounts › Show on profile: a
    // service turned off there isn't counted or shown on this profile (its
    // name, points, picture, people, chip). It keeps working everywhere else.
    function shownOnProfile(svc) { var e = settingsEpoch; return settingsStore.get(svc + ": show on profile", "Yes") !== "No"; }
    readonly property bool raShown:     shownOnProfile("RetroAchievements")
    readonly property bool steamShown:  shownOnProfile("Steam")
    readonly property bool xboxShown:   shownOnProfile("Xbox")
    readonly property bool twitchShown: shownOnProfile("Twitch")
    readonly property bool discordShown: shownOnProfile("Discord")
    // Whose name, points and picture: Xbox when it's the one chosen for
    // Home (profileXbox), else RetroAchievements, else Xbox if that's
    // shown; "" when neither is.
    readonly property string who: profileXbox && xboxShown ? "xbox" : raShown ? "ra"
        : (xboxShown && xboxData.signedIn && xboxData.gamertag !== "") ? "xbox" : ""
    readonly property int allFriends: (raShown ? friendsCount : 0) + (steamShown && steamData.friendsState === 2 ? steamData.friends.length : 0) + (xboxShown ? xboxData.friendsMutual : 0)
    readonly property int allFollowing: (raShown ? Math.max(0, cheevosData.followingTotal) : 0) + (xboxShown ? xboxData.friendsFollowing : 0)
    readonly property int allFollowers: (raShown ? Math.max(0, cheevosData.followersTotal) : 0) + (xboxShown ? xboxData.friendsFollowers : 0)
    function loadPeople() { if (!visible) return; if (steamData.configured) steamData.loadFriends(false); if (xboxData.socialOn) xboxData.loadFriends(false); }
    onVisibleChanged: loadPeople()
    Component.onCompleted: loadPeople()
    readonly property int friendsCount: {
        var l = cheevosData.followingList || [], c = 0;
        for (var i = 0; i < l.length; i++) if (l[i].mutual) c++;
        return c;
    }

    readonly property color cAccent: theme.accent
    readonly property color cMid:    theme.accentMid
    readonly property color cDark:   theme.accentDark

    // ── The awards panel ─────────────────────────────────────────────────
    property bool panelOpen: false
    property int panelIndex: 0
    readonly property string helpState: panelOpen ? "awards" : ""
    function openPanel(i) {
        if (!cheevosData.awardsLoaded || cheevosData.awardsList.length === 0) return;
        panelIndex = Math.max(0, Math.min(i, cheevosData.awardsList.length - 1));
        panelOpen = true;
        playAccept();
    }
    function closePanel() { panelOpen = false; playBack(); }
    function kindText(a) {
        var hard = parseInt(a.AwardDataExtra) === 1, n = parseInt(a.AwardData) || 0;
        if (a.AwardType === "Mastery/Completion") return hard ? "Mastered" : "Completed";
        if (a.AwardType === "Game Beaten") return hard ? "Beaten" : "Beaten \u00B7 softcore";
        if (a.AwardType === "Achievement Unlocks Yield" && n > 0) return "Unlocked " + cheevosData.raFmt(n) + " achievements";
        if (a.AwardType === "Achievement Points Yield" && n > 0) return "Earned " + cheevosData.raFmt(n) + " points";
        return a.AwardType || "Award";
    }
    function dateText(d) {
        var ms = Date.parse((d || "").replace(" ", "T"));
        return isNaN(ms) ? "" : Qt.formatDate(new Date(ms), "MMM d, yyyy");
    }
    function openAwardGame() {
        var a = cheevosData.awardsList[panelIndex];
        var id = a ? parseInt(a.AwardData) || 0 : 0;
        if (id <= 0 || (a.AwardType !== "Mastery/Completion" && a.AwardType !== "Game Beaten")) return;
        playAccept();
        panelOpen = false;
        cheevosData.loadGameAchievements(id);
        raOpenProgress();
    }

    function press() {
        if (panelOpen) { openAwardGame(); return; }
        if (!inButtons) { openPanel(0); return; }
        // (Search and Settings play the accept themselves: Gaming's
        // openSearch, theme.qml settingsScreen)
        if (button !== 2 && button !== 4) playAccept();
        switch (button) {
        case 0: goTab("Gaming"); break;
        case 1: goTab("Awards"); break;
        case 2: goTab("Search"); break;
        case 3: cheevosData.refreshAll(); break;
        case 4: settingsScreen(); break;
        }
    }

    // ── The page: your accent, bright to dark ────────────────────────────
    LinearGradient {
        anchors.fill: parent
        start: Qt.point(0, 0)
        end: Qt.point(width, height * 0.6)
        gradient: Gradient {
            GradientStop { position: 0.0;  color: tab.cAccent }
            GradientStop { position: 0.35; color: tab.cMid }
            GradientStop { position: 1.0;  color: tab.cDark }
        }
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: parent.height * 0.3
        gradient: Gradient {
            GradientStop { position: 0.0; color: mainA(0.0) }
            GradientStop { position: 1.0; color: theme.main }
        }
    }

    // ── You ──────────────────────────────────────────────────────────────
    Column {
    id: you
        x: parent.width * 0.073; y: parent.height * 0.21
        width: parent.width * 0.4
        spacing: vpx(2)
        // As the console: your real name on top, small (hidden with no
        // name or "Show your name" off), the gamertag (RA username) big
        // under it, then your points.
        Text {
            width: Math.min(parent.width, avatar.x - you.x - vpx(24)); elide: Text.ElideRight
            text: shownName
            visible: text !== ""
            color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(22)
        }
        Text {
            // Clear of the avatar, which starts just past this column. A
            // long username steps down to fit (as far as 60 %), then elides.
            width: Math.min(parent.width, avatar.x - you.x - vpx(24)); elide: Text.ElideRight
            text: tab.who === "xbox" ? xboxData.gamertag : tab.who === "ra" ? cheevosData.raUserName : ""      // (Settings › Profile shown on Home)
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.round(fpx(70) * 0.6)
            color: "white"; font.family: titleFont.name; font.pixelSize: fpx(70)
        }
        Row {
            spacing: vpx(6)
            visible: tab.who !== ""
            PointsGlyph { size: vpx(22); fill: "white"; textColor: tab.cMid; letter: tab.who === "xbox" ? "G" : "P"; anchors.verticalCenter: parent.verticalCenter }
            Text { text: tab.who === "xbox" ? cheevosData.raFmt(Math.max(0, xboxData.gamerscore)) : cheevosData.raFmt(cheevosData.hardcorePoints); color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(21) }
        }
        Text {
            width: parent.width; elide: Text.ElideRight
            text: tab.raShown ? cheevosData.richPresence : ""            // (RetroAchievements' own)
            visible: text !== ""
            color: "#ededed"; font.family: bodyFont.name; font.pixelSize: fpx(17)
        }
        Text {
            width: parent.width; elide: Text.ElideRight
            text: tab.raShown && cheevosData.motto !== "" ? "“" + cheevosData.motto + "”" : ""
            visible: text !== ""
            color: "#dcdcdc"; font.family: bodyFont.name; font.pixelSize: fpx(15); font.italic: true
        }
        Item { width: 1; height: vpx(22) }
        Row {
            spacing: vpx(40)
            Repeater {
                model: [
                    [!tab.raShown || cheevosData.followingTotal >= 0 ? cheevosData.raFmt(tab.allFriends) : "—", "Friends"],
                    [!tab.raShown || cheevosData.followingTotal >= 0 ? cheevosData.raFmt(tab.allFollowing) : "—", "Following"],
                    [!tab.raShown || cheevosData.followersTotal >= 0 ? cheevosData.raFmt(tab.allFollowers) : "—", "Followers"]
                ]
                delegate: Column {
                    Text { text: modelData[0]; color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28) }
                    Text { text: modelData[1]; color: "#e2e2e2"; font.family: bodyFont.name; font.pixelSize: fpx(16) }
                }
            }
        }
        // Connected accounts, where the console shows its linked-account
        // icons: a chip per service that is set up; one that isn't is not
        // shown at all (Settings › Account sets them up). The logo is your file from
        // assets/images/sources when there is one, else the theme's
        // placeholder icon; Twitch and Discord have none, so the name alone.
        // Shown, not focusable.
        Item { width: 1; height: vpx(18) }
        Row {
            spacing: vpx(24)                    // (build 251 and before: vpx(14), the logos sat close)
            Repeater {
                model: [
                    { key: "ra",      name: "RetroAchievements", on: cheevosData.raUserName !== "" && tab.raShown },
                    { key: "steam",   name: "Steam",   on: steamData.configured && tab.steamShown },
                    { key: "xbox",    name: "Xbox",    on: (xboxData.configured || xboxData.signedIn) && tab.xboxShown },
                    { key: "twitch",  name: "Twitch",  on: twitchData.signedIn && tab.twitchShown },
                    { key: "discord", name: "Discord", on: discordData.configured && tab.discordShown }
                ]
                // A service with a logo file: the logo alone, all at one
                // height. One without: its name in a chip.
                delegate: Item {
                    readonly property bool hasFile: sourceLogos.url(modelData.key) !== ""
                    height: vpx(30)
                    width: hasFile ? fileLogo.width : nameChip.width
                    visible: modelData.on               // (a Row leaves no gap for a hidden one)
                    // (allowWide off: a mark with its wordmark, like Xbox's file, shows only its mark here, as on the card badges)
                    // Sized by weight, not height alone: a logo wider than it is
                    // tall (RA's lettermark, 1.8:1) at the round ones' height
                    // covered twice their area and stood out, so it is drawn
                    // lower, to about the area of a square one (26 / the root
                    // of its shape; never under four fifths). Whole, in
                    // its own shape, scaled down from the file. A square one,
                    // and a mark cut from a wordmark (Xbox's), stay vpx(26).
                    SourceLogo {
                    id: fileLogo
                        visible: parent.hasFile; key: modelData.key; allowWide: false
                        size: Math.round(vpx(26) * (wide || aspect <= 1 ? 1 : Math.max(0.8, 1 / Math.sqrt(aspect))))
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Rectangle {
                    id: nameChip
                        visible: !parent.hasFile
                        height: parent.height; radius: height / 2
                        width: chipText.implicitWidth + vpx(24)
                        color: Qt.rgba(0, 0, 0, 0.3)
                        border.width: vpx(1); border.color: Qt.rgba(1, 1, 1, 0.3)
                        Text { id: chipText; anchors.centerIn: parent; text: modelData.name; color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                    }
                }
            }
        }
        Item { width: 1; height: vpx(16) }
        // Latest awards: two rows of five
        Rectangle {
        id: strip
            readonly property bool hot: !tab.inButtons && tab.activeFocus
            width: vpx(56) * 5 + vpx(14) * 4 + vpx(32)
            height: tab.latest.length > 0 ? stripGrid.height + vpx(28) : vpx(92)
            radius: vpx(6)
            color: Qt.rgba(1, 1, 1, 0.08)
            RAFocus { on: strip.hot; radius: vpx(6) }
            Grid {
            id: stripGrid
                x: vpx(16); y: tab.latest.length > 0 ? vpx(14) : (strip.height - height) / 2
                columns: 5
                spacing: vpx(14)
                Repeater {
                    model: tab.latest
                    delegate: Item {
                        width: vpx(56); height: width
                        TapHandler { onTapped: { tab.inButtons = false; tab.forceActiveFocus(); tab.openPanel(modelData.src); } }
                        Image {
                            anchors.fill: parent
                            source: modelData.icon ? "https://media.retroachievements.org" + modelData.icon : ""
                            sourceSize: Qt.size(hrpx(96), hrpx(96))
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; smooth: true
                        }
                        // A site award without an image of its own: a ribbon.
                        Image {
                            visible: !modelData.icon
                            anchors.centerIn: parent
                            width: parent.width * 0.6; height: width
                            source: "../assets/images/fluent/ribbon.svg"
                            sourceSize: Qt.size(hrpx(76), hrpx(76))
                        }
                        Rectangle {
                            visible: modelData.mythic
                            anchors.fill: parent
                            color: "transparent"
                            border.width: vpx(2); border.color: Qt.lighter(tab.cAccent, 1.4)
                        }
                        Image {
                            visible: modelData.mythic
                            anchors { right: parent.right; top: parent.top; margins: -vpx(9) }
                            width: vpx(26); height: width
                            sourceSize: Qt.size(hrpx(52), hrpx(52))
                            source: modelData.mythic ? Emb.dataUrl(Emb.mythic(theme.accent, "s")) : ""
                        }
                    }
                }
                Text {
                    visible: tab.latest.length === 0
                    text: cheevosData.awardsLoaded ? "No awards yet" : "Loading your awards…"
                    color: "#e0e0e0"; font.family: bodyFont.name; font.pixelSize: fpx(15)
                }
            }
            TapHandler { onTapped: { tab.inButtons = false; tab.forceActiveFocus(); tab.openPanel(0); } }
        }
    }

    // ── Avatar ───────────────────────────────────────────────────────────
    Item {
    id: avatar
        width: vpx(220); height: width
        x: parent.width * 0.545 - width / 2; y: parent.height * 0.305
        Rectangle { anchors.fill: parent; anchors.margins: -vpx(4); radius: width / 2; color: Qt.rgba(1, 1, 1, 0.12) }
        Rectangle { anchors.fill: parent; radius: width / 2; color: "#0d0d0d" }
        Image {
        id: avatarImg
            anchors.fill: parent
            source: tab.who === "xbox" && xboxData.gamerpic !== "" ? xboxData.gamerpic : tab.who === "ra" || (tab.who === "xbox" && tab.raShown) ? cheevosData.avatarUrl : ""
            sourceSize: Qt.size(hrpx(256), hrpx(256))
            fillMode: Image.PreserveAspectCrop
            asynchronous: true; smooth: true
            visible: false
        }
        OpacityMask {
            anchors.fill: parent
            source: avatarImg
            visible: avatarImg.status === Image.Ready
            maskSource: Rectangle { width: avatar.width; height: avatar.height; radius: width / 2 }
        }
    }

    // ── Buttons ──────────────────────────────────────────────────────────
    Column {
        x: parent.width * 0.724; y: parent.height * 0.324
        width: parent.width * 0.208
        spacing: vpx(8)
        Repeater {
            model: tab.buttons
            delegate: Rectangle {
                readonly property bool hot: tab.inButtons && tab.button === index && tab.activeFocus
                width: parent.width; height: vpx(44)
                radius: vpx(3)
                color: Qt.rgba(0.16, 0.16, 0.18, 0.85)
                RAFocus { on: parent.hot }
                RAIcon {
                id: bIcon
                    anchors { left: parent.left; leftMargin: vpx(14); verticalCenter: parent.verticalCenter }
                    size: vpx(20)
                    layer.enabled: false            // always light: the buttons are dark on any background
                    source: "../assets/images/fluent/" + modelData.icon + ".svg"
                }
                Text {
                    anchors { left: bIcon.right; leftMargin: vpx(12); right: bValue.left; rightMargin: vpx(8); verticalCenter: parent.verticalCenter }
                    elide: Text.ElideRight
                    text: modelData.label
                    color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(17)
                }
                Text {
                id: bValue
                    anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                    text: modelData.value
                    color: "#d0d0d0"; font.family: bodyFont.name; font.pixelSize: fpx(16)
                }
                TapHandler { onTapped: { tab.inButtons = true; tab.button = index; tab.forceActiveFocus(); tab.press(); } }
            }
        }
    }

    // ── Awards panel (over the page, from the left) ──────────────────────
    // Drawn on the RA page itself (parent: tab.parent), so it covers the
    // tabs above this tab (z 4-6: over the header, under the prompts).
    Rectangle {
        parent: tab.parent
        z: 4
        anchors.fill: parent
        color: "black"
        opacity: tab.panelOpen ? 0.55 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
        MouseArea { anchors.fill: parent; onClicked: tab.closePanel() }
    }
    Rectangle {
    id: panel
        parent: tab.parent
        z: 6
        width: vpx(470)
        anchors { top: parent.top; bottom: parent.bottom }
        x: tab.panelOpen ? vpx(70) : -width - vpx(10)
        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        visible: x > -width
        color: whiteBackground ? "#f4f4f4" : "#262626"
        MouseArea { anchors.fill: parent }
        Column {
        id: panelHead
            x: vpx(26); y: vpx(30)
            width: parent.width - vpx(52)
            spacing: vpx(6)
            Text { text: "Awards"; color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(28) }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: cheevosData.raFmt(cheevosData.awardsTotal) + " awards: " + cheevosData.raFmt(cheevosData.masteredCount) + " mastered, "
                      + cheevosData.raFmt(cheevosData.completedCount) + " completed, " + cheevosData.raFmt(cheevosData.beatenCount) + " beaten. Newest first; A opens the game."
                color: theme.text; opacity: 0.7; font.family: bodyFont.name; font.pixelSize: fpx(14)
            }
        }
        ListView {
        id: awardList
            anchors { left: parent.left; right: parent.right; top: panelHead.bottom; topMargin: vpx(16); bottom: parent.bottom }
            leftMargin: vpx(14); rightMargin: vpx(14); topMargin: vpx(8); bottomMargin: vpx(8) + helpPad      // helpPad: the last row comes up clear of the prompt pill
            clip: true
            model: tab.panelOpen || panel.visible ? cheevosData.awardsList : []
            currentIndex: tab.panelIndex
            keyNavigationEnabled: false
            highlightMoveDuration: 100
            preferredHighlightBegin: height * 0.25
            preferredHighlightEnd: height * 0.75
            highlightRangeMode: ListView.ApplyRange
            spacing: vpx(4)
            delegate: Item {
            id: awardRow
                readonly property bool hot: index === tab.panelIndex && tab.panelOpen && tab.activeFocus
                readonly property bool mythic: modelData.AwardType === "Mastery/Completion"
                width: awardList.width - awardList.leftMargin - awardList.rightMargin
                height: vpx(92)
                Rectangle { anchors.fill: parent; radius: vpx(4); color: whiteBackground ? "#ffffff" : "#323232"; visible: awardRow.hot }
                RAFocus { on: awardRow.hot }
                Image {
                id: awardIcon
                    anchors { left: parent.left; leftMargin: vpx(12); verticalCenter: parent.verticalCenter }
                    width: vpx(64); height: width
                    source: modelData.ImageIcon ? "https://media.retroachievements.org" + modelData.ImageIcon : ""
                    sourceSize: Qt.size(64, 64)
                    asynchronous: true; smooth: false
                }
                Rectangle {
                    visible: awardRow.mythic
                    anchors.fill: awardIcon
                    color: "transparent"
                    border.width: vpx(2); border.color: Qt.lighter(tab.cAccent, 1.4)
                }
                Column {
                    anchors { left: awardIcon.right; leftMargin: vpx(16); right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                    spacing: vpx(2)
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.Title || tab.kindText(modelData); color: theme.text; font.family: titleFont.name; font.pixelSize: fpx(17) }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: tab.kindText(modelData) + (tab.dateText(modelData.AwardedAt) !== "" ? " \u00B7 " + tab.dateText(modelData.AwardedAt) : "")
                        color: awardRow.mythic ? Qt.lighter(tab.cAccent, whiteBackground ? 1.0 : 1.5) : theme.text
                        font.family: bodyFont.name; font.pixelSize: fpx(14)
                    }
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.ConsoleName || ""; color: theme.text; opacity: 0.6; font.family: bodyFont.name; font.pixelSize: fpx(13) }
                }
                TapHandler { onTapped: { if (tab.panelIndex === index) tab.openAwardGame(); else { tab.panelIndex = index; playNav(); } } }
            }
        }
    }

    // ── Keys ─────────────────────────────────────────────────────────────
    Keys.onUpPressed: {
        event.accepted = true;
        if (panelOpen) { if (panelIndex > 0) { panelIndex--; playNav(); } }
        else if (inButtons && button > 0) { button--; playNav(); }
        else exitUp();                          // the strip, or the first button
    }
    Keys.onDownPressed: {
        event.accepted = true;
        if (panelOpen) { if (panelIndex < cheevosData.awardsList.length - 1) { panelIndex++; playNav(); } }
        else if (inButtons && button < buttons.length - 1) { button++; playNav(); }
    }
    Keys.onLeftPressed:  { event.accepted = true; if (!panelOpen && inButtons) { inButtons = false; playNav(); } }
    Keys.onRightPressed: { event.accepted = true; if (!panelOpen && !inButtons) { inButtons = true; playNav(); } }
    Keys.onPressed: {
        if (event.isAutoRepeat) return;
        if (api.keys.isAccept(event)) { event.accepted = true; press(); }
        else if (panelOpen && api.keys.isCancel(event)) { event.accepted = true; closePanel(); }
        else if (panelOpen && (api.keys.isPrevPage(event) || api.keys.isNextPage(event))) event.accepted = true;
    }
    // Clickable prompts (the page's help bar).
    function helpAction(b) {
        if (b === "accept") { press(); return true; }
        if (b === "cancel" && panelOpen) { closePanel(); return true; }
        return false;
    }
}
