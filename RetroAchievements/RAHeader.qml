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
    // Points milestones: RA has none, so every 5,000 points is one.
    readonly property int pts: cheevosData.hardcorePoints
    readonly property int nextMilestone: (Math.floor(pts / 5000) + 1) * 5000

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
    Item {
    id: avatar
        visible: header.mode !== "compact" && !header.gameShown   // Welcome shows you big instead
        x: vpx(69); y: vpx(23)
        width: vpx(48); height: width
        Rectangle { anchors.fill: parent; radius: width / 2; color: header.cDark }
        Image {
        id: avatarImg
            anchors.fill: parent
            source: header.steamOnly ? steamData.avatar : header.xboxOnly || profileXbox ? xboxData.gamerpic : cheevosData.avatarUrl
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
        Text {
            text: header.steamOnly ? steamData.persona : header.xboxOnly || profileXbox ? xboxData.gamertag : cheevosData.raUserName
            color: "#f2f2f2"
            style: header.heroOn ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.6)    // Social: over a picture's colour
            font.family: bodyFont.name
            font.pixelSize: fpx(18)
        }
        // Steam has no points: your Steam achievements instead.
        Text {
            visible: header.steamOnly
            text: cheevosData.raFmt(steamData.totalUnlocked) + " Steam achievements"
            color: "#c8c8c8"; font.family: bodyFont.name; font.pixelSize: fpx(15)
        }
        Row {
            visible: !header.steamOnly
            spacing: vpx(6)
            PointsGlyph { size: vpx(15); fill: header.fillLight ? "#ffffff" : "#c8c8c8"; textColor: header.fillLight ? "#404040" : header.fill; letter: header.xboxOnly || profileXbox ? "G" : "P"; anchors.verticalCenter: parent.verticalCenter }
            Text {
                text: header.xboxOnly || profileXbox ? cheevosData.raFmt(Math.max(0, xboxData.gamerscore)) : cheevosData.raFmt(header.pts)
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
        pillAlways: header.mode === "band"      // Social: the band can be any colour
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
            // All: its first figure is your RetroAchievements points (Total
            // points, the next 5,000 and your RA rank), so it's RA's medal.
            readonly property string ownFolder: header.steamOnly ? "steam" : header.xboxOnly ? "" : "ra"
            readonly property string xboxMedal: header.xboxOnly ? xboxEmblems.medal(xboxData.gamerscore) : ownFolder !== "" ? xboxEmblems.ownMedal(ownFolder) : ""
            fillMode: Image.PreserveAspectFit
            scale: xboxMedal !== "" ? 0.86 : 1          // the files fill their square; ours have room for a glow
            // The file follows your accent, as our own emblems do.
            layer.enabled: xboxMedal !== "" && xboxEmblems.tintOn
            layer.smooth: true
            layer.effect: XboxEmblemTint { fileHue: statPoints.ownFolder !== "" ? xboxEmblems.ownHue(statPoints.ownFolder) : xboxEmblems.medalHue(xboxData.gamerscore) }
            opacity: xboxMedal === "" ? 1 : (ownFolder !== "" ? xboxEmblems.ownDim(ownFolder) : xboxData.gamerscore < xboxEmblems.tiers[0]) ? 0.45 : 1
            source: xboxMedal !== "" ? xboxMedal
                  : header.steamOnly ? Emb.dataUrl(Emb.medallion(theme.accent, "s", "S"))
                  : header.xboxOnly ? Emb.dataUrl(Emb.medallion(theme.accent, "g", "G")) : Emb.dataUrl(Emb.medallion(theme.accent, "m"))
        }
        Column {
            anchors { left: statPoints.right; leftMargin: vpx(6); verticalCenter: statPoints.verticalCenter }
            spacing: vpx(2)
            visible: !header.steamOnly && !header.xboxOnly
            Text { text: "Total points"; color: "#f5f5f5"; font.family: titleFont.name; font.pixelSize: fpx(17) }
            Row {
                spacing: vpx(6)
                PointsGlyph { size: vpx(18); fill: "#ececec"; textColor: header.band; anchors.verticalCenter: parent.verticalCenter }
                Text { text: cheevosData.raFmt(header.pts); color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28) }
            }
            Item {
                width: vpx(234); height: vpx(4)
                Rectangle { anchors.fill: parent; color: header.cDark }
                Rectangle { width: parent.width * ((header.pts % 5000) / 5000); height: parent.height; color: "#eeeeee" }
            }
            Text {
                topPadding: vpx(4)
                text: cheevosData.raFmt(header.nextMilestone - header.pts) + " until " + cheevosData.raFmt(header.nextMilestone)
                      + (cheevosData.userRank > 0 ? "  ·  Rank #" + cheevosData.raFmt(cheevosData.userRank) : "")
                color: "#d4ddd4"
                font.family: bodyFont.name
                font.pixelSize: fpx(13)
            }
        }

        // 1, Steam: no points, so how complete your Steam games are.
        Column {
            visible: header.steamOnly
            anchors { left: statPoints.right; leftMargin: vpx(6); verticalCenter: statPoints.verticalCenter }
            spacing: vpx(2)
            Text { text: "Steam completion"; color: "#f5f5f5"; font.family: titleFont.name; font.pixelSize: fpx(17) }
            Text { text: steamData.overviewState >= 2 || steamData.games.length > 0 ? steamData.percentComplete + "%" : "\u2014"; color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28) }
            Item {
                width: vpx(234); height: vpx(4)
                Rectangle { anchors.fill: parent; color: header.cDark }
                Rectangle { width: parent.width * steamData.percentComplete / 100; height: parent.height; color: "#eeeeee" }
            }
            Text {
                topPadding: vpx(4)
                text: steamData.games.length + " games" + (steamData.pendingCounts > 0 ? "  \u00B7  reading " + steamData.pendingCounts + " more\u2026" : "")
                color: "#d4ddd4"; font.family: bodyFont.name; font.pixelSize: fpx(13)
            }
        }

        // 1, Xbox: your Gamerscore (G), how much of your games' Gamerscore it is.
        Column {
            visible: header.xboxOnly
            anchors { left: statPoints.right; leftMargin: vpx(6); verticalCenter: statPoints.verticalCenter }
            spacing: vpx(2)
            Text { text: "Total gamerscore"; color: "#f5f5f5"; font.family: titleFont.name; font.pixelSize: fpx(17) }
            Row {
                spacing: vpx(6)
                PointsGlyph { size: vpx(18); fill: "#ececec"; textColor: header.band; letter: "G"; anchors.verticalCenter: parent.verticalCenter }
                Text { text: xboxData.gamerscore >= 0 ? cheevosData.raFmt(xboxData.gamerscore) : "-"; color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28) }
            }
            // The bar to the next milestone, that milestone's small medal at
            // its right end; under it a small G and "N until next milestone",
            // as on the console.
            Item {
                width: vpx(234); height: vpx(4)
                Rectangle { anchors.fill: parent; anchors.rightMargin: nextMedal.visible ? vpx(30) : 0; color: header.cDark }
                Rectangle { width: (parent.width - (nextMedal.visible ? vpx(30) : 0)) * header.xboxMilestoneFill; height: parent.height; color: "#eeeeee" }
                Image {
                id: nextMedal
                    readonly property string file: header.xboxNext > 0 ? xboxEmblems.url("gamerscore_" + header.xboxNext) : ""
                    visible: file !== ""
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: vpx(26); height: width
                    source: file
                    sourceSize: Qt.size(Math.max(hrpx(48), Math.ceil(width * 2)), Math.max(hrpx(48), Math.ceil(height * 2)))
                    smooth: true; asynchronous: true
                    layer.enabled: visible && xboxEmblems.tintOn
                    layer.smooth: true
                    layer.effect: XboxEmblemTint { fileHue: xboxEmblems.medalHue(header.xboxNext) }
                }
            }
            Row {
                topPadding: vpx(6)
                spacing: vpx(5)
                PointsGlyph { visible: header.xboxNext > 0 && xboxData.gamerscore >= 0; size: vpx(13); fill: "#d4ddd4"; textColor: header.band; letter: "G"; anchors.bottom: parent.bottom; anchors.bottomMargin: vpx(1) }
                Text {
                    text: xboxData.gamerscore < 0 ? ""
                        : header.xboxNext > 0 ? cheevosData.raFmt(header.xboxNext - xboxData.gamerscore) + " until next milestone"
                        : "Every milestone reached"
                    color: "#d4ddd4"; font.family: bodyFont.name; font.pixelSize: fpx(13)
                }
            }
        }

        // 2. Achievements unlocked, of everything in the games you've played.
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
                    : cheevosData.raFmt(cheevosData.totalAwarded + (header.steamIn ? steamData.totalUnlocked : 0) + (header.xboxIn ? xboxData.totalUnlocked : 0))
                color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28)
            }
            Text {
                text: header.src === "steam" ? "of " + cheevosData.raFmt(steamData.totalPossible) + " in " + steamData.games.length + " Steam games"
                    // Xbox: earned of total where totals are known; the title
                    // history leaves many at 0 until a game's page is opened.
                    : header.src === "xbox" ? (xboxData.gamesWithTotal >= xboxData.games.length && xboxData.games.length > 0
                                               ? "of " + cheevosData.raFmt(xboxData.totalPossible) + " in " + xboxData.games.length + " Xbox games"
                                               : xboxData.gamesWithTotal > 0
                                               ? cheevosData.raFmt(xboxData.unlockedWithTotal) + " of " + cheevosData.raFmt(xboxData.totalPossible) + " in " + xboxData.gamesWithTotal + " games with totals"
                                               : "in " + xboxData.games.length + " Xbox games")
                    : !cheevosData.libraryLoaded ? ""
                    : header.steamIn || header.xboxIn
                    ? "RA " + cheevosData.raFmt(cheevosData.totalAwarded) + (header.steamIn ? "   Steam " + cheevosData.raFmt(steamData.totalUnlocked) : "") + (header.xboxIn ? "   Xbox " + cheevosData.raFmt(xboxData.totalUnlocked) : "")
                    : "of " + cheevosData.raFmt(cheevosData.totalPossible) + " in games you've played"
                color: "#d4ddd4"; font.family: bodyFont.name; font.pixelSize: fpx(13)
            }
        }

        // 3. Mythic games: 100% of a game, as on the Xbox. RA splits it into
        //    Mastered (hardcore) and Completed (softcore); both count here.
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
                : cheevosData.masteredCount + cheevosData.completedCount + (header.steamIn ? steamData.perfectGames : 0) + (header.xboxIn ? xboxData.completedGames : 0)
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
                text: header.src === "steam" ? cheevosData.raFmt(steamData.perfectGames)
                    : header.src === "xbox" ? cheevosData.raFmt(xboxData.completedGames)
                    : cheevosData.awardsLoaded ? cheevosData.raFmt(cheevosData.masteredCount + cheevosData.completedCount + (header.steamIn ? steamData.perfectGames : 0) + (header.xboxIn ? xboxData.completedGames : 0)) : "—"
                color: "white"; font.family: bodyFont.name; font.pixelSize: fpx(28)
            }
            Text {
                text: header.src === "steam" ? "Steam games with every achievement"
                      : header.src === "xbox" ? "Xbox games with all their Gamerscore"
                      : !cheevosData.awardsLoaded ? ""
                      : header.steamIn || header.xboxIn
                      ? "RA " + cheevosData.raFmt(cheevosData.masteredCount + cheevosData.completedCount) + (header.steamIn ? "   Steam " + cheevosData.raFmt(steamData.perfectGames) : "") + (header.xboxIn ? "   Xbox " + cheevosData.raFmt(xboxData.completedGames) : "")
                      : cheevosData.raFmt(cheevosData.masteredCount) + " in hardcore  ·  " + cheevosData.raFmt(cheevosData.beatenCount) + " beaten"
                color: "#d4ddd4"; font.family: bodyFont.name; font.pixelSize: fpx(13)
            }
        }
    }
}
