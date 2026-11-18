// XBSX-Experience – RAHeader.qml
// The top of the RetroAchievements page, after the Xbox Series "Gaming" tab:
// a band in your accent's dark shades with your profile, the tabs and three
// stats (points, achievements, mastered games). Shared by the RA tabs.
//
// Colors: the band mixes Xbox's dark and mid shades of the accent
// (theme.accentDark / theme.accentMid), which is how the console's own
// header reads. Everything on it is light text: the band is always dark.
// The emblems are drawn as SVG from the accent (raEmblems.js: metal,
// facets, glows), rendered once at their size, again only if the accent
// changes.

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../Global"
import "raEmblems.js" as Emb
import "milestones.js" as Milestones

Item {
id: header

    property var  tabs: []          // tab names, left to right
    property int  current: 0        // selected tab
    // "stats": the band with the three emblems (Gaming, Awards)
    // "band":  the band alone; the tab draws its own figures on it (Social)
    // "compact": just the tabs over the page (Welcome draws its own page)
    property string mode: "stats"
    // Whose totals: "ra", "steam" (SteamData) or "all" (both added up).
    // Without an RA sign-in it's Steam's whatever the source.
    property string source: "ra"
    readonly property bool raOn: cheevosData.raUserName !== ""
    readonly property string src: raOn ? source
        : (source === "xbox" || (source === "all" && !steamData.configured && xboxData.configured)) ? "xbox" : "steam"
    readonly property bool steamOnly: src === "steam"
    readonly property bool xboxOnly: src === "xbox"
    readonly property bool extOnly: steamOnly || xboxOnly     // one source that isn't RA
    readonly property bool xboxIn: src === "all" && xboxData.configured
    readonly property bool steamIn: src === "all" && steamData.configured
    signal tabClicked(int index)
    // Inside a game: its icon, title and system line in the profile's place.
    property string gameTitle: ""
    property string gameIcon: ""
    property string gameLine: ""
    readonly property bool gameShown: gameTitle !== ""
    property bool gameMarkAlways: false         // also over a compact header (a game's Watch)
    // Gaming folds the band up to the slim strip while you search or scroll
    // its list, as on the console, and unfolds it back at the top. fold
    // animates 0 (full) to 1 (slim); the stats fade out as it goes.
    property bool collapsed: false
    // Social's featured picture, drawn in the band under the tabs (below):
    // its address, and whether it is a wide picture (not a square badge).
    property string heroSource: ""
    property bool heroWide: false
    // The colour sampled from that picture's edges (ArtColors), "" while it
    // is unknown: on Social the band is filled with it, not your accent.
    property string heroColor: ""
    readonly property bool heroOn: mode === "band" && heroColor !== ""
    readonly property color fill: heroOn ? heroColor : band
    readonly property bool fillLight: heroOn && (0.2126 * fill.r + 0.7152 * fill.g + 0.0722 * fill.b) > 0.6
    property bool tabsFocused: false            // the tab row has focus: the pill
    property real fold: collapsed ? 1 : 0
    Behavior on fold { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    height: mode === "compact" ? vpx(80) : vpx(269) - (vpx(269) - vpx(80)) * fold
    clip: fold > 0

    // ── Colors ──────────────────────────────────────────────────────────
    readonly property color cAccent: theme.accent
    readonly property color cMid:    theme.accentMid
    readonly property color cDark:   theme.accentDark
    function mixc(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1); }
    function light(c, t)   { return mixc(c, Qt.rgba(1, 1, 1, 1), t); }
    readonly property color band: mixc(cDark, cMid, 0.45)

    // Gamerscore milestones (Xbox's own: XboxEmblems.tiers): the next one,
    // and how far along from the last one you are.
    readonly property int xboxNext: xboxEmblems.nextTier(Math.max(0, xboxData.gamerscore))
    readonly property real xboxMilestoneFill: {
        var gs = Math.max(0, xboxData.gamerscore);
        if (xboxNext === 0) return 1;
        var from = gs >= xboxEmblems.tiers[0] ? xboxEmblems.tierFor(gs) : 0;
        return Math.max(0, Math.min(1, (gs - from) / (xboxNext - from)));
    }
    readonly property int pts: cheevosData.hardcorePoints

    // ── The first tile: what it shows ────────────────────────────────────
    // One service's own figure at a time; points, Gamerscore and counts are
    // never added together. You pick it per page (Start on the tile:
    // AchievementsView keeps the choice and hands it in).
    //   RA:    "hardcore" (default) | "casual" | "retro"
    //   Steam: "unlocked" (default: milestone progress) | "level"
    //   Xbox:  Gamerscore
    //   All:   "rotate" (default: RA, Steam, Xbox in turn) | "ra" | "steam" | "xbox"
    property string tileRa: "hardcore"
    property string tileSteam: "unlocked"
    property string tileAll: "rotate"
    property bool tileFocused: false          // the focus frame (AchievementsView moves focus here)
    property bool tilePaused: false           // focused, or its menu is open: All's rotation waits
    property bool active: true                // the theme's appActive: false while a game runs or Pegasus is in the background
    // Completions, each service by its own rule: RA's mastered award (never
    // a subset, never Casual "completed"), Steam games at 100% of their
    // list as it is now, Xbox Mythic.
    readonly property int raMythic: cheevosData.mythicCount
    readonly property int completionsAll: raMythic + (steamIn ? steamData.perfectGames : 0) + (xboxIn ? xboxData.completedGames : 0)
    readonly property int unlockedAll: cheevosData.totalAwarded + (steamIn ? steamData.totalUnlocked : 0) + (xboxIn ? xboxData.totalUnlocked : 0)
    readonly property bool steamKnown: steamData.overviewState >= 2 || steamData.games.length > 0

    // All: the services the tile can show there (signed in, with something
    // to show), in their order; the one showing now.
    readonly property var allSvcs: {
        var l = [];
        if (src !== "all") return l;
        if (raOn) l.push("ra");
        if (steamIn && steamKnown) l.push("steam");
        if (xboxIn && xboxData.gamerscore >= 0) l.push("xbox");
        return l;
    }
    readonly property bool rotating: src === "all" && tileAll === "rotate" && allSvcs.length > 1
    property string rotSvc: "ra"              // rotation's current service
    property real rotFade: 1                  // the words' opacity while one service gives way to the next
    readonly property string tileSvc: src !== "all" ? src
        : allSvcs.length === 0 ? "ra"
        : tileAll !== "rotate" ? (allSvcs.indexOf(tileAll) >= 0 ? tileAll : allSvcs[0])
        : allSvcs.indexOf(rotSvc) >= 0 ? rotSvc : allSvcs[0]

    // What one service's tile says. On All each service shows its default
    // figure (RA Hardcore points, Steam milestone progress, Xbox
    // Gamerscore), exactly as on its own page.
    //   kind: has a milestone countdown (the bar, the upcoming badge, the line)
    // The countdown (Milestones: milestones.js; Xbox: XboxEmblems.tiers).
    // RA: Hardcore points only, on RA's set-request thresholds. Steam:
    // achievements unlocked on the theme's own ladder (THEME-DEFINED, not an
    // official Steam feature); its figure is the next step alone, so the
    // tile doesn't repeat Total achievements beside it.
    function tileInfo(svc, onAll) {
        var o = { label: "", value: "", letter: "", kind: false, at: 0, next: 0, fill: 0, line: "" };
        if (svc === "xbox") {
            var gs = xboxData.gamerscore;
            o.label = "Total gamerscore"; o.letter = "G";
            o.value = gs >= 0 ? cheevosData.raFmt(gs) : "-";
            o.kind = true; o.at = Math.max(0, gs); o.next = xboxNext; o.fill = xboxMilestoneFill;
            o.line = gs < 0 ? "" : o.next > 0 ? cheevosData.raFmt(o.next - gs) + " until next milestone" : "Every milestone reached";
            return o;
        }
        if (svc === "steam") {
            if (!onAll && tileSteam === "level") {
                o.label = "Steam Level";
                o.value = steamData.steamLevel >= 0 ? cheevosData.raFmt(steamData.steamLevel) : "\u2014";
                return o;
            }
            o.label = "Milestone progress"; o.letter = "S";
            if (!steamKnown) { o.value = "\u2014"; return o; }
            o.kind = true; o.at = steamData.totalUnlocked; o.next = Milestones.steamNext(o.at);
            o.fill = Milestones.fill(o.at, Milestones.steamReached(o.at), o.next);
            // (the next step alone; past the last one, your count)
            o.value = cheevosData.raFmt(o.next > 0 ? o.next : o.at);
            o.line = o.next > 0 ? cheevosData.raFmt(o.next - o.at) + " until next milestone" : "Every milestone reached";
            return o;
        }
        var pick = onAll ? "hardcore" : tileRa;
        o.letter = "P";
        if (pick === "casual") { o.label = "Casual points"; o.value = cheevosData.raFmt(cheevosData.softcorePoints); return o; }
        if (pick === "retro")  { o.label = "RetroPoints";   o.value = cheevosData.raFmt(cheevosData.totalTruePoints); return o; }
        o.label = "Hardcore points"; o.value = cheevosData.raFmt(pts);       // the label names the figure picked
        o.kind = true; o.at = pts; o.next = Milestones.raNext(pts);
        o.fill = Milestones.fill(pts, Milestones.raReached(pts), o.next);
        o.line = cheevosData.raFmt(o.next - pts) + " until next milestone";
        return o;
    }
    readonly property var tile: tileInfo(tileSvc, src === "all")

    // The upcoming milestone's badge: always the NEXT one up, never the
    // medal you hold now. Xbox: the picture for its next Gamerscore
    // milestone (XboxEmblems, assets/images/emblems/xbox/gamerscore_<n>.png).
    // RA and Steam have their own ladders and no pictures of their own
    // numbers, so they borrow Xbox's, by size: RA the first Xbox milestone
    // at or above its next one (next 1,250 -> the 3,000 picture; 25,000 ->
    // 35,000); Steam the same with its count times ten, the scale
    // XboxEmblems already uses for Steam (next 100 -> the 1,000 picture).
    // Past Xbox's last picture, the last one. The service's own medal.png
    // only when that picture file is missing. Nothing is drawn or edited.
    function badgeTier(svc, next) {
        if (svc === "xbox") return next;
        var n = svc === "steam" ? next * 10 : next, t = xboxEmblems.tiers;
        for (var i = 0; i < t.length; i++) if (t[i] >= n) return t[i];
        return t[t.length - 1];
    }
    function badgeFile(svc, next) {
        if (!(next > 0)) return "";
        var f = xboxEmblems.url("gamerscore_" + badgeTier(svc, next));
        if (f !== "" || svc === "xbox") return f;
        return xboxEmblems.ownMedal(svc);
    }
    function badgeHue(svc, next) {
        var t = badgeTier(svc, next);
        return xboxEmblems.url("gamerscore_" + t) !== "" || svc === "xbox" ? xboxEmblems.medalHue(t) : xboxEmblems.ownHue(svc);
    }
    readonly property string tileBadge: tile.kind ? badgeFile(tileSvc, tile.next) : ""
    readonly property real tileBadgeHue: tile.kind ? badgeHue(tileSvc, tile.next) : 120

    // All, rotating: each service about 5 seconds; the words fade out, the
    // next service's fade in; the upcoming badge crosses over to the next
    // one only when it is a different picture. Waits while the tile is
    // focused or its menu is open. Unhurried (about half a second out, a
    // beat, half a second in), but only opacity animates: nothing moves,
    // nothing is redrawn in between.
    property string prevBadge: ""             // the badge being left, while it crosses over
    property real prevBadgeHue: 120
    property real badgeIn: 1                  // the new badge's opacity during that
    Timer {
        interval: 5000; repeat: true
        running: header.rotating && header.active && !header.tilePaused && header.mode === "stats" && !header.collapsed && header.visible && !rotAnim.running
        onTriggered: rotAnim.start()
    }
    SequentialAnimation {
    id: rotAnim
        NumberAnimation { target: header; property: "rotFade"; to: 0; duration: 420; easing.type: Easing.InOutQuad }
        PauseAnimation { duration: 90 }
        ScriptAction { script: {
            var l = header.allSvcs, i = l.indexOf(header.tileSvc);
            var was = header.tileBadge, wasHue = header.tileBadgeHue;
            if (l.length > 0) header.rotSvc = l[(i + 1) % l.length];
            if (header.tileBadge !== was) { header.prevBadge = was; header.prevBadgeHue = wasHue; header.badgeIn = 0; }
        } }
        ParallelAnimation {
            NumberAnimation { target: header; property: "rotFade"; to: 1; duration: 480; easing.type: Easing.InOutQuad }
            NumberAnimation { target: header; property: "badgeIn"; to: 1; duration: 600; easing.type: Easing.InOutQuad }
        }
        ScriptAction { script: header.prevBadge = "" }
    }
    // Not rotating (another page, a service picked, focused mid-way): whole again, at once.
    onRotatingChanged: if (!rotating) { rotAnim.stop(); rotFade = 1; badgeIn = 1; prevBadge = ""; }
    onTilePausedChanged: if (tilePaused) { rotAnim.stop(); rotFade = 1; badgeIn = 1; prevBadge = ""; }

    Rectangle {
    id: bandRect
        anchors.fill: parent
        color: header.mode === "compact" ? Qt.rgba(0, 0, 0, 0.25) : header.fill
        // Social only: the band eases to the next featured picture's colour.
        Behavior on color { enabled: header.mode === "band"; ColorAnimation { duration: 200 } }
    }

    // ── Social's featured picture ("band" only) ─────────────────────────
    // As on the console: the band is the picture's own edge colour (fill,
    // above) and the picture sits centered in it, as tall as the band from
    // its top edge, cropped and never squeezed: a badge square and crisp, a
    // wide picture (an Xbox screenshot, Steam art) up to three times as wide
    // as the band is tall. A short soft blend at its sides into the band.
    // The avatar, tabs and clock stay on top.
    Item {
    id: hero
        visible: header.mode === "band" && heroImg.status === Image.Ready
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        height: parent.height
        width: header.heroWide ? Math.round(Math.min(parent.width * 0.66, height * 3)) : height
        clip: true
        XImg {
        id: heroImg
            anchors.fill: parent
            want: header.mode === "band" ? header.heroSource : ""
            fillMode: Image.PreserveAspectCrop
            smooth: header.heroWide                 // an RA badge is pixel art: scaled up crisp
            sourceSize: header.heroWide ? Qt.size(hrpx(520), 0) : Qt.size(0, 0)
        }
        Rectangle {
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: Math.ceil(parent.width / (header.heroWide ? 10 : 8)) + 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: bandRect.color }
                GradientStop { position: 1.0; color: Qt.rgba(bandRect.color.r, bandRect.color.g, bandRect.color.b, 0) }
            }
        }
        Rectangle {
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            width: Math.ceil(parent.width / (header.heroWide ? 10 : 8)) + 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(bandRect.color.r, bandRect.color.g, bandRect.color.b, 0) }
                GradientStop { position: 1.0; color: bandRect.color }
            }
        }
    }
    // Light shades for the white words over it: behind the top row (you,
    // the tabs, the clock) and behind the name, line and View that Social
    // writes lower down. Across the whole band, so the picture and the band
    // beside it stay one colour; stronger when that colour is light.
    Rectangle {
        visible: header.mode === "band" && (header.heroOn || hero.visible)
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: vpx(84)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, header.fillLight ? 0.60 : 0.26) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0) }
        }
    }
    Rectangle {
        visible: header.mode === "band" && (header.heroOn || hero.visible)
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0;  color: Qt.rgba(0, 0, 0, 0) }
            GradientStop { position: 0.26; color: Qt.rgba(0, 0, 0, 0) }
            GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, header.fillLight ? 0.46 : 0.28) }
            GradientStop { position: 1.0;  color: Qt.rgba(0, 0, 0, header.fillLight ? 0.52 : 0.36) }
        }
    }

    // ── Profile, top left ────────────────────────────────────────────────
    // One service's page: that service's you. Gaming's All: each profile
    // you're signed in to, in turn (Xbox, RetroAchievements, Steam), about 7
    // seconds each with a soft fade of the whole profile, as Home's
    // top-left does with "All" (opacity only; the other avatars are kept
    // decoded so nothing pops in). Its own beat: it doesn't follow the
    // first tile's rotation. Stops while the app isn't in front.
    // Elsewhere: Settings' "Profile shown on Home" (Xbox, else RA).
    readonly property var whoList: {
        var l = [];
        if (src !== "all") return l;
        if (xboxIn && xboxData.signedIn && xboxData.gamertag !== "") l.push("xbox");
        if (raOn) l.push("ra");
        if (steamIn && steamData.persona !== "") l.push("steam");
        return l;
    }
    readonly property bool whoRotating: whoList.length > 1
    property string whoSvc: "xbox"
    property real whoFade: 1
    readonly property string who: steamOnly ? "steam" : xboxOnly ? "xbox"
        : whoList.length > 0 ? (whoList.indexOf(whoSvc) >= 0 ? whoSvc : whoList[0])
        : profileXbox ? "xbox" : "ra"
    Timer {
        interval: 7000; repeat: true
        running: header.whoRotating && header.active && avatar.visible && header.visible && !whoAnim.running
        onTriggered: whoAnim.start()
    }
    SequentialAnimation {
    id: whoAnim
        NumberAnimation { target: header; property: "whoFade"; to: 0; duration: 450; easing.type: Easing.InOutQuad }
        ScriptAction { script: {
            var l = header.whoList, i = l.indexOf(header.who);
            if (l.length > 0) header.whoSvc = l[(i + 1) % l.length];
        } }
        PauseAnimation { duration: 80 }
        NumberAnimation { target: header; property: "whoFade"; to: 1; duration: 500; easing.type: Easing.InOutQuad }
    }
    onWhoRotatingChanged: if (!whoRotating) { whoAnim.stop(); whoFade = 1; }
    Repeater {
        model: header.whoRotating ? header.whoList : []
        Image {
            visible: false
            source: modelData === "xbox" ? xboxData.gamerpic : modelData === "steam" ? steamData.avatar : cheevosData.avatarUrl
            sourceSize { width: hrpx(64); height: hrpx(64) }
            asynchronous: true
        }
    }
    Item {
    id: avatar
        visible: header.mode !== "compact" && !header.gameShown   // Welcome shows you big instead
        x: vpx(69); y: vpx(23)
        width: vpx(48); height: width
        opacity: header.whoFade
        Rectangle { anchors.fill: parent; radius: width / 2; color: header.cDark }
        Image {
        id: avatarImg
            anchors.fill: parent
            source: header.who === "steam" ? steamData.avatar : header.who === "xbox" ? xboxData.gamerpic : cheevosData.avatarUrl
            visible: status === Image.Ready
            fillMode: Image.PreserveAspectCrop
            smooth: true
            asynchronous: true
            sourceSize { width: hrpx(64); height: hrpx(64) }
            layer.enabled: true
            layer.smooth: true
            layer.effect: OpacityMask {
                maskSource: Rectangle { width: avatarImg.width; height: avatarImg.height; radius: width / 2 }
            }
        }
    }
    Column {
        visible: avatar.visible
        anchors { left: avatar.right; leftMargin: vpx(12); verticalCenter: avatar.verticalCenter }
        spacing: vpx(1)
        opacity: header.whoFade
        Text {
            text: header.who === "steam" ? steamData.persona : header.who === "xbox" ? xboxData.gamertag : cheevosData.raUserName
            color: "#f2f2f2"
            style: header.heroOn ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.6)    // Social: over a picture's colour
            font.family: bodyFont.name
            font.pixelSize: fpx(18)
        }
        // Steam has no points: your Steam achievements instead.
        Text {
            visible: header.who === "steam"
            text: cheevosData.raFmt(steamData.totalUnlocked) + " Steam achievements"
            color: "#c8c8c8"; font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
        Row {
            visible: header.who !== "steam"
            spacing: vpx(6)
            PointsGlyph { size: vpx(15); fill: header.fillLight ? "#ffffff" : "#c8c8c8"; textColor: header.fillLight ? "#404040" : header.fill; letter: header.who === "xbox" ? "G" : "P"; anchors.verticalCenter: parent.verticalCenter }
            Text {
                text: header.who === "xbox" ? cheevosData.raFmt(Math.max(0, xboxData.gamerscore)) : cheevosData.raFmt(header.pts)
                color: header.fillLight ? "#ffffff" : "#c8c8c8"
                style: header.heroOn ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.6)
                font.family: bodyFont.name
                font.pixelSize: fpx(15)
            }
        }
    }

    Item {
    id: gameMark
        visible: header.gameShown && (header.mode !== "compact" || header.gameMarkAlways)
        x: vpx(67); y: vpx(16)
        height: vpx(62)
        width: gameMarkImg.status === Image.Ready && gameMarkImg.implicitHeight > 0
               ? Math.min(vpx(110), Math.round(height * gameMarkImg.implicitWidth / gameMarkImg.implicitHeight)) : vpx(46)
        Image {
        id: gameMarkImg
            anchors.fill: parent
            source: header.gameIcon
            fillMode: Image.PreserveAspectFit
            asynchronous: true; smooth: true; mipmap: true
            sourceSize: Qt.size(hrpx(128), hrpx(128))
        }
    }
    Column {
        visible: gameMark.visible
        anchors { left: gameMark.right; leftMargin: vpx(12); verticalCenter: gameMark.verticalCenter }
        width: Math.max(vpx(80), tabRow.x - x - vpx(24))
        spacing: vpx(1)
        Text { width: parent.width; elide: Text.ElideRight; text: header.gameTitle; color: "#f2f2f2"; font.family: titleFont.name; font.pixelSize: fpx(19) }
        Text { text: header.gameLine; color: "#c8c8c8"; font.family: bodyFont.name; font.pixelSize: fpx(13) }
    }

    // ── Tabs, centred (RATabBar: the accent line under the selected one) ──
    RATabBar {
    id: tabRow
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: vpx(22) }
        tabs: header.tabs
        current: header.current
        focused: header.tabsFocused
        onTabClicked: header.tabClicked(index)
    }

    // Clock / battery / wifi: the shared cluster, always light on the band.
    StatusCluster { page: "RetroAchievements"; anchors.fill: parent; z: 50; dark: false }

    // ── Stats ── (only in "stats" mode)
    Item {
        anchors.fill: parent
        visible: header.mode === "stats" && opacity > 0
        opacity: Math.max(0, 1 - header.fold * 1.6)

        // ── Stats ────────────────────────────────────────────────────────────
        // 1. Points, with the next 5,000-point milestone and your rank.
        Image {
        id: statPoints
            x: parent.width * 0.068 - vpx(12); y: vpx(96)
            width: vpx(124); height: width
            sourceSize: Qt.size(Math.max(hrpx(124), Math.ceil(width)), Math.max(hrpx(124), Math.ceil(height)))
            smooth: true
            // Every source's medal is a picture file (XboxEmblems): Xbox the
            // Gamerscore milestone medal for your score (G; dimmed below the
            // first milestone), RA assets/images/emblems/ra (P), Steam
            // assets/images/emblems/steam (S). The theme's own drawn medal
            // only when a file is missing.
            // All: the medal of the service the tile is showing (it fades
            // with the words when the tile moves on to the next service).
            readonly property bool forXbox: header.tileSvc === "xbox"
            readonly property bool forSteam: header.tileSvc === "steam"
            readonly property string ownFolder: forSteam ? "steam" : forXbox ? "" : "ra"
            readonly property string xboxMedal: forXbox ? xboxEmblems.medal(xboxData.gamerscore) : ownFolder !== "" ? xboxEmblems.ownMedal(ownFolder) : ""
            fillMode: Image.PreserveAspectFit
            scale: xboxMedal !== "" ? 0.86 : 1          // the files fill their square; ours have room for a glow
            // The file follows your accent, as our own emblems do.
            layer.enabled: xboxMedal !== "" && xboxEmblems.tintOn
            layer.smooth: true
            layer.effect: XboxEmblemTint { fileHue: statPoints.ownFolder !== "" ? xboxEmblems.ownHue(statPoints.ownFolder) : xboxEmblems.medalHue(xboxData.gamerscore) }
            opacity: (xboxMedal === "" ? 1 : (ownFolder !== "" ? xboxEmblems.ownDim(ownFolder) : xboxData.gamerscore < xboxEmblems.tiers[0]) ? 0.45 : 1) * header.rotFade
            source: xboxMedal !== "" ? xboxMedal
                  : forSteam ? Emb.dataUrl(Emb.medallion(theme.accent, "s", "S"))
                  : forXbox ? Emb.dataUrl(Emb.medallion(theme.accent, "g", "G")) : Emb.dataUrl(Emb.medallion(theme.accent, "m"))
        }
        // The tile's words, the same on every service and laid out as the
        // console's: the label; the figure behind its letter (G, P, S); the
        // bar to the next milestone, that milestone's badge sitting above
        // its right end; and one line under it, a small letter and "N until
        // next milestone". Nothing else under it.
        Column {
        id: tileCol
            anchors { left: statPoints.right; leftMargin: vpx(6); verticalCenter: statPoints.verticalCenter }
            spacing: vpx(2)
            Text { text: header.tile.label; opacity: header.rotFade; color: "#f5f5f5"; font.family: titleFont.name; font.pixelSize: fpx(17) }
            Item {
                width: vpx(234); height: figure.height
                Row {
                id: figure
                    spacing: vpx(6)
                    opacity: header.rotFade
                    PointsGlyph { visible: header.tile.letter !== ""; size: vpx(18); fill: "#ececec"; textColor: header.band; letter: header.tile.letter || "P"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: header.tile.value; color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28) }
                }
                // The upcoming milestone's badge, above the bar's right end.
                // (Two pictures only while one crosses over to the next.)
                Image {
                    visible: header.prevBadge !== ""
                    anchors { right: parent.right; bottom: parent.bottom; bottomMargin: vpx(1) }
                    width: vpx(26); height: width
                    opacity: 1 - header.badgeIn
                    source: header.prevBadge
                    sourceSize: Qt.size(Math.max(hrpx(48), Math.ceil(width * 2)), Math.max(hrpx(48), Math.ceil(height * 2)))
                    smooth: true
                    layer.enabled: visible && xboxEmblems.tintOn
                    layer.smooth: true
                    layer.effect: XboxEmblemTint { fileHue: header.prevBadgeHue }
                }
                Image {
                id: nextMedal
                    visible: header.tileBadge !== ""
                    anchors { right: parent.right; bottom: parent.bottom; bottomMargin: vpx(1) }
                    width: vpx(26); height: width
                    opacity: header.badgeIn
                    source: header.tileBadge
                    sourceSize: Qt.size(Math.max(hrpx(48), Math.ceil(width * 2)), Math.max(hrpx(48), Math.ceil(height * 2)))
                    smooth: true; asynchronous: true
                    layer.enabled: visible && xboxEmblems.tintOn
                    layer.smooth: true
                    layer.effect: XboxEmblemTint { fileHue: header.tileBadgeHue }
                }
            }
            Item {
                visible: header.tile.kind
                width: vpx(234); height: vpx(4)
                Rectangle { anchors.fill: parent; color: header.cDark }
                Rectangle { width: parent.width * header.tile.fill; height: parent.height; color: "#eeeeee"; opacity: header.rotFade }
            }
            Row {
                visible: header.tile.kind
                topPadding: vpx(6)
                spacing: vpx(5)
                opacity: header.rotFade
                PointsGlyph { visible: header.tile.next > 0 && header.tile.line !== ""; size: vpx(13); fill: "#d4ddd4"; textColor: header.band; letter: header.tile.letter || "P"; anchors.bottom: parent.bottom; anchors.bottomMargin: vpx(1) }
                Text { text: header.tile.line; color: "#d4ddd4"; font.family: bodyFont.name; font.pixelSize: fpx(13) }
            }
        }
        // The focus frame around the first tile (Start there: what it shows).
        Item {
            x: statPoints.x; y: statPoints.y + vpx(8)
            width: statPoints.width + vpx(6) + vpx(250); height: statPoints.height - vpx(16)
            RAFocus { on: header.tileFocused }
        }

        // 2. Achievements unlocked: the label and the figure, nothing under them.
        Image {
        id: statAch
            x: parent.width * 0.415 - vpx(18); y: vpx(102)
            width: vpx(120); height: width
            sourceSize: Qt.size(hrpx(120), hrpx(120))
            smooth: true
            // Xbox: the trophy from its file (XboxEmblems), turned to your
            // accent; without the file, and for RA and Steam, the theme's own.
            readonly property string xboxFile: xboxEmblems.url("trophy")      // every source (build 204)
            fillMode: Image.PreserveAspectFit
            scale: xboxFile !== "" ? 0.8 : 1
            layer.enabled: xboxFile !== ""
            layer.smooth: true
            layer.effect: XboxEmblemTint { shift: xboxEmblems.trophyShift; satMul: xboxEmblems.trophySat }
            source: xboxFile !== "" ? xboxFile : Emb.dataUrl(Emb.hexgem(theme.accent, "h"))
        }
        Column {
            anchors { left: statAch.right; leftMargin: vpx(4); verticalCenter: statAch.verticalCenter }
            spacing: vpx(2)
            Text { text: "Total achievements"; color: "#f5f5f5"; font.family: titleFont.name; font.pixelSize: fpx(17) }
            Text {
                text: header.src === "steam" ? cheevosData.raFmt(steamData.totalUnlocked)
                    : header.src === "xbox" ? cheevosData.raFmt(xboxData.totalUnlocked)
                    : !cheevosData.libraryLoaded ? "—"
                    : cheevosData.raFmt(header.unlockedAll)
                color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28)
            }
        }

        // 3. Mythic: each service by its own rule (RA the mastered award,
        //    Steam 100% of a game's list as it is now, Xbox Mythic); All
        //    counts the three. Steam's is called Mythic too: that is this
        //    theme's own naming, not an official Steam feature. The
        //    figure alone under the label: no breakdowns, no extra lines.
        Image {
        id: statMastery
            x: parent.width * 0.69 - vpx(12); y: vpx(93)
            width: vpx(150); height: width
            sourceSize: Qt.size(Math.max(hrpx(150), Math.ceil(width)), Math.max(hrpx(150), Math.ceil(height)))
            smooth: true
            // The Mythic emblem's file, on every source and whatever the
            // count (build 211: the theme's own star only when the file is
            // missing).
            readonly property int mythicCount: header.src === "steam" ? steamData.perfectGames
                : header.src === "xbox" ? xboxData.completedGames
                : header.src === "all" ? header.completionsAll : header.raMythic
            readonly property string xboxFile: xboxEmblems.mythic(true)
            fillMode: Image.PreserveAspectFit
            scale: xboxFile !== "" ? 0.7 : 1
            layer.enabled: xboxFile !== "" && xboxEmblems.tintOn
            layer.smooth: true
            layer.effect: XboxEmblemTint { fileHue: xboxEmblems.mythicHue }
            source: xboxFile !== "" ? xboxFile : Emb.dataUrl(Emb.mythic(theme.accent, "y"))
        }
        Column {
            anchors { left: statMastery.right; leftMargin: vpx(0); verticalCenter: statMastery.verticalCenter }
            spacing: vpx(2)
            Text { text: "Mythic Achievements"; color: "#f5f5f5"; font.family: titleFont.name; font.pixelSize: fpx(17) }
            Text {
                text: header.src === "steam" || header.src === "xbox" || cheevosData.libraryLoaded ? cheevosData.raFmt(statMastery.mythicCount) : "\u2014"
                color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28)
            }
        }
    }
}
