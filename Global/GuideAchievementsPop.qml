// XBSX-Experience – GuideAchievementsPop.qml (build 350)
// What the Game activity tab's Achievements pop-out holds, under its title
// (Global/GuidePanel.qml draws the panel; Global/AppDrawer.qml routes the
// keys here): the game's name; two rings (achievements, score); the Mythic
// Achievement tile; the Achievement tracker row (switch + gear); the
// Default row (box + lock, placeholders); the game's locked achievements,
// the focused one opened up. Sizes: E's console footage at 1080p (R03-R05)
// in the theme's 720p vpx.
//
// Focus: at = -3 Mythic tile, -2 tracker row, -1 Default row, 0… the list;
// col = 0 / 1 on the two rows with a second stop (switch / gear, box / lock).

import QtQuick 2.15
import QtGraphicalEffects 1.15
import "../RetroAchievements" as RAx
import "../RetroAchievements/raEmblems.js" as Emb

Item {
id: pop

    property var ad: null                 // GuideActivityData
    property bool trackerOn: false
    property int at: -3
    property int col: 0
    property color ink: menuPal.ink
    property color dim: menuPal.dim
    property color rowSel: menuPal.cardSel
    property color panelColor: menuPal.panel
    // The bars' and rings' track (the achievements page's own).
    readonly property color track: menuPal.light ? "#d8d8d8" : "#3e3e3e"
    readonly property real inset: vpx(21)
    signal trackerToggled()
    signal gearPressed()

    readonly property var info: ad ? ad.info : null
    readonly property bool hasData: !!ad && ad.has
    // Build 351: the list is the locked achievements (lockMode "locked", the
    // lock closed) or the unlocked ones ("unlocked", the lock open), in the
    // sort the Default box picks (sortKey: sortNames). Neither is kept:
    // each opening starts Locked and Default.
    property string lockMode: "locked"
    property int sortKey: 0
    readonly property var sortNames: ["Default", "Progress", "Gamerscore", "Most Common", "Most Rare"]
    property bool sortOpen: false
    property Item sortAnchor: null
    property int sortPick: 0
    // The game's order (DisplayOrder), and the other sorts on it: ties keep
    // that order. Progress: neither RetroAchievements (GetGameInfoAndUser-
    // Progress) nor Steam (GetPlayerAchievements) gives per-achievement
    // progress, so it is the game's order. Gamerscore: RA points, most
    // first (Steam has none: the game's order). Most Common / Most Rare: the
    // unlock rate each one has (HasRate; none: last).
    readonly property var locked: {
        var src = ad ? (lockMode === "unlocked" ? ad.unlocked : ad.locked) : [], k = sortKey, out = [], i;
        for (i = 0; i < src.length; i++) out.push({ a: src[i], i: i });
        var score = !!ad && ad.hasScore;
        out.sort(function(x, y) {
            if (k === 2 && score) { var d = (y.a.Points || 0) - (x.a.Points || 0); if (d !== 0) return d; }
            if (k === 3 || k === 4) {
                var hx = x.a.HasRate === true, hy = y.a.HasRate === true;
                if (hx !== hy) return hx ? -1 : 1;
                if (hx && x.a.Rarity !== y.a.Rarity) return k === 3 ? y.a.Rarity - x.a.Rarity : x.a.Rarity - y.a.Rarity;
            }
            return x.i - y.i;
        });
        var r = [];
        for (i = 0; i < out.length; i++) r.push(out[i].a);
        return r;
    }
    // The one grey line in place of the content, or "".
    readonly property string note: !ad || !ad.game ? "This game doesn't have achievements"
        : ad.phase === 2 && !ad.has ? "This game doesn't have achievements"
        : (ad.phase === 3 || ad.slow) && !ad.has ? "Couldn't load achievements" : ""
    readonly property int firstStop: -3
    readonly property int lastStop: hasData ? locked.length - 1 : -3

    function reset() { at = -3; col = 0; lockMode = "locked"; sortKey = 0; sortOpen = false; list.positionViewAtBeginning(); }
    // Up / Down / Left / Right: true when the cursor moved.
    function up() {
        if (sortOpen) { if (sortPick > 0) { sortPick--; return true; } return false; }
        if (!hasData || at <= firstStop) return false;
        at--; col = 0; ensure(); return true;
    }
    function down() {
        if (sortOpen) { if (sortPick < sortNames.length - 1) { sortPick++; return true; } return false; }
        if (!hasData || at >= lastStop) return false;
        at++; col = 0; ensure(); return true;
    }
    function side(step) {
        if (sortOpen) return false;
        if (!hasData || (at !== -2 && at !== -1)) return false;
        var c = col + step;
        if (c < 0 || c > 1) return false;
        col = c; return true;
    }
    // A: "toggle" (the switch), "gear", or "" (a placeholder: nothing).
    // A: "toggle" / "gear" (the tracker's switch / gear), "sortOpen" (the
    // Default box's list opened), "sort" (a sort picked), "lock" (the lock
    // switched Locked / Unlocked), or "" (a placeholder: nothing).
    function accept() {
        if (sortOpen) {
            sortKey = sortPick; sortOpen = false;
            list.positionViewAtBeginning();
            return "sort";
        }
        if (!hasData) return "";
        if (at === -2) return col === 0 ? "toggle" : "gear";
        if (at === -1 && col === 0) { sortPick = sortKey; sortOpen = true; return "sortOpen"; }
        if (at === -1 && col === 1) {
            lockMode = lockMode === "locked" ? "unlocked" : "locked";
            list.positionViewAtBeginning();          // back to the top; the cursor stays on the lock
            return "lock";
        }
        return "";
    }
    // B with the Default box's list open: closed, nothing changed.
    function back() { if (sortOpen) { sortOpen = false; return true; } return false; }

    readonly property var focusedAch: hasData && at >= 0 ? locked[at] : null
    function ensure() {
        Qt.callLater(function() {
            if (pop.at < 0) list.positionViewAtBeginning();
            else frameInView(list, pop.at);          // (build 505) the row's ring and halo whole at the ends
        });
    }

    function rare(a) { return !!a && a.HasRate === true && cheevosData.rarityTier(a.Rarity).rank >= 3; }   // Very / Ultra Rare (the page's diamond)

    // The game's name.
    Text {
    id: gameName
        x: pop.inset; width: parent.width - pop.inset * 2
        y: 0
        text: pop.ad && pop.ad.game ? String(pop.ad.game.title).toUpperCase() : ""
        color: pop.dim
        font.family: subtitleFont.name
        font.pixelSize: fpx(17)
        elide: Text.ElideRight
    }
    Text {
        visible: pop.note !== ""
        x: pop.inset; width: parent.width - pop.inset * 2
        anchors { top: gameName.bottom; topMargin: vpx(24) }
        text: pop.note
        color: pop.dim
        font.family: subtitleFont.name
        font.pixelSize: fpx(16)
        wrapMode: Text.WordWrap
    }

    // A ring: track, then the accent arc from 12 o'clock clockwise. Drawn
    // when its value changes.
    component Ring: Canvas {
        property real value: 0
        property color arc: theme.accent
        property color trackColor: pop.track
        width: Math.round(vpx(47)); height: width
        onValueChanged: requestPaint()
        onArcChanged: requestPaint()
        onTrackColorChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"), w = width, lw = vpx(6.7), r = (w - lw) / 2;
            c.reset();
            c.lineWidth = lw;
            c.strokeStyle = trackColor;
            c.beginPath(); c.arc(w / 2, w / 2, r, 0, Math.PI * 2); c.stroke();
            if (value > 0) {
                c.strokeStyle = arc;
                c.beginPath(); c.arc(w / 2, w / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.min(1, value)); c.stroke();
            }
        }
    }

    ListView {
    id: list
        anchors { fill: parent; topMargin: gameName.height }
        visible: pop.hasData
        clip: true
        interactive: false
        model: pop.hasData ? pop.locked.length : 0
        cacheBuffer: vpx(200)
        highlightMoveDuration: 0
        header: Item {
            width: list.width
            height: hdrCol.height
            Column {
            id: hdrCol
                width: parent.width
                Item { width: 1; height: vpx(22) }
                // The rings.
                Row {
                    x: pop.inset
                    height: Math.round(vpx(47))
                    spacing: 0
                    Ring {
                        value: pop.info && pop.info.total > 0 ? pop.info.earned / pop.info.total : 0
                        Image {
                            anchors.centerIn: parent
                            width: Math.round(vpx(15)); height: width
                            source: "../assets/images/trophy_outline.svg"
                            sourceSize: Qt.size(Math.round(vpx(30)), Math.round(vpx(30)))
                            layer.enabled: menuPal.light
                            layer.effect: ColorOverlay { color: pop.ink }
                        }
                    }
                    Item { width: vpx(10); height: 1 }
                    Text {
                    id: ring1Label
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.StyledText
                        text: pop.info ? "<font color='" + pop.ink + "'>" + pop.info.earned + "</font>/" + pop.info.total : ""
                        color: pop.dim
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(17)
                    }
                    Item { width: vpx(64); height: 1; visible: pop.ad && pop.ad.hasScore }
                    Ring {
                        visible: !!pop.ad && pop.ad.hasScore
                        value: pop.info && pop.info.scoreTotal > 0 ? pop.info.score / pop.info.scoreTotal : 0
                        RAx.PointsGlyph {
                            anchors.centerIn: parent
                            letter: "P"
                            size: vpx(15)
                            fill: pop.ink
                            textColor: pop.panelColor
                        }
                    }
                    Item { width: vpx(10); height: 1; visible: pop.ad && pop.ad.hasScore }
                    Text {
                        visible: !!pop.ad && pop.ad.hasScore
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.StyledText
                        text: pop.info ? "<font color='" + pop.ink + "'>" + pop.info.score + "</font>/" + pop.info.scoreTotal : ""
                        color: pop.dim
                        font.family: subtitleFont.name
                        font.pixelSize: fpx(17)
                    }
                }
                Item { width: 1; height: vpx(11) }
                // The Mythic Achievement tile.
                Item {
                id: mythic
                    width: parent.width; height: vpx(91)
                    readonly property bool hot: pop.at === -3
                    FocusRing { cur: mythic.hot }
                    Image {
                    id: mythicIcon
                        x: pop.inset - vpx(6); anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(vpx(51)); height: width
                        source: pop.info && pop.info.mythic ? Emb.dataUrl(Emb.mythic(theme.accent, "g")) : Emb.dataUrl(Emb.mythicLocked(theme.accent, "q"))
                        sourceSize: Qt.size(Math.round(vpx(102)), Math.round(vpx(102)))
                        smooth: true
                    }
                    Column {
                        anchors { left: mythicIcon.right; leftMargin: vpx(8); right: parent.right; rightMargin: vpx(22)
                                  verticalCenter: parent.verticalCenter; verticalCenterOffset: -vpx(4) }
                        spacing: vpx(4)
                        Text { text: "Mythic Achievement"; color: pop.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                        Item {
                            width: parent.width; height: vpx(20)
                            Text { text: pop.info ? pop.info.earned + "/" + pop.info.total : ""; color: pop.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16) }
                            Text { anchors.right: parent.right; text: pop.info ? pop.info.pct + "%" : ""; color: pop.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16) }
                        }
                    }
                    Rectangle {
                        x: pop.inset; width: parent.width - pop.inset * 2 - vpx(1)
                        anchors { bottom: parent.bottom; bottomMargin: vpx(11) }
                        height: vpx(2.7); color: pop.track
                        Rectangle { width: parent.width * (pop.info ? pop.info.pct : 0) / 100; height: parent.height; color: theme.accent }
                    }
                }
                // Achievement tracker: the switch, then the gear.
                Item {
                id: tracker
                    width: parent.width; height: vpx(48)
                    readonly property bool hot: pop.at === -2
                    Item {
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: gearBox.left; rightMargin: vpx(2) }
                        FocusRing { cur: tracker.hot && pop.col === 0; rightInset: 0 }
                        Text {
                            x: pop.inset; anchors.verticalCenter: parent.verticalCenter
                            text: "Achievement tracker"; color: pop.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                        }
                        Row {
                            anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                            spacing: vpx(8)
                            Text { anchors.verticalCenter: parent.verticalCenter; text: pop.trackerOn ? "On" : "Off"; color: pop.dim; font.family: subtitleFont.name; font.pixelSize: fpx(17) }
                            // The switch: an outline with the knob on the left
                            // (Off); filled in the accent, knob right (On).
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: vpx(31); height: vpx(15); radius: height / 2
                                color: pop.trackerOn ? theme.accent : "transparent"
                                border.width: pop.trackerOn ? 0 : Math.max(1, vpx(1.4))
                                border.color: pop.ink
                                Rectangle {
                                    width: vpx(8.5); height: width; radius: width / 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: pop.trackerOn ? parent.width - width - vpx(3.5) : vpx(3.5)
                                    color: pop.trackerOn ? "#1A1A1A" : pop.ink
                                }
                            }
                        }
                    }
                    Item {
                    id: gearBox
                        anchors { right: parent.right; rightMargin: vpx(5); verticalCenter: parent.verticalCenter }
                        width: vpx(47); height: width
                        FocusRing { cur: tracker.hot && pop.col === 1; leftInset: 0; rightInset: 0 }
                        Image {
                            anchors.centerIn: parent
                            width: Math.round(vpx(16)); height: width
                            source: "../assets/images/fluent/settings.svg"
                            sourceSize: Qt.size(Math.round(vpx(32)), Math.round(vpx(32)))
                            layer.enabled: menuPal.light
                            layer.effect: ColorOverlay { color: pop.ink }
                        }
                    }
                }
                // The sort box (its list: below), then the lock (Locked /
                // Unlocked). Build 351.
                Item {
                id: deflt
                    width: parent.width; height: vpx(49)
                    Component.onCompleted: pop.sortAnchor = deflt
                    readonly property bool hot: pop.at === -1
                    Item {
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: lockBox.left; rightMargin: vpx(2) }
                        FocusRing { cur: deflt.hot && pop.col === 0; rightInset: 0 }
                        Text {
                            x: pop.inset; anchors.verticalCenter: parent.verticalCenter
                            text: pop.sortNames[pop.sortKey]; color: pop.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                        }
                        Image {
                            anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                            width: Math.round(vpx(12)); height: width
                            source: "../assets/images/fluent/chevron_down.svg"
                            sourceSize: Qt.size(Math.round(vpx(24)), Math.round(vpx(24)))
                            layer.enabled: menuPal.light
                            layer.effect: ColorOverlay { color: pop.ink }
                        }
                    }
                    Item {
                    id: lockBox
                        anchors { right: parent.right; rightMargin: vpx(5); verticalCenter: parent.verticalCenter }
                        width: vpx(47); height: width
                        FocusRing { cur: deflt.hot && pop.col === 1; leftInset: 0; rightInset: 0 }
                        Image {
                            anchors.centerIn: parent
                            width: Math.round(vpx(15)); height: width
                            source: pop.lockMode === "unlocked" ? "../assets/icons/guide/lock_open.svg" : "../assets/images/fluent/lock.svg"
                            sourceSize: Qt.size(Math.round(vpx(30)), Math.round(vpx(30)))
                            layer.enabled: menuPal.light
                            layer.effect: ColorOverlay { color: pop.ink }
                        }
                    }
                }
                Item { width: 1; height: vpx(8) }
            }
        }
        footer: Item {
            width: list.width; height: vpx(60)
            Text {
                visible: pop.hasData && pop.locked.length === 0
                x: pop.inset; y: vpx(12)
                text: pop.lockMode === "unlocked" ? "No unlocked achievements yet" : "You've unlocked every achievement"
                color: pop.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16)
            }
        }
        // A locked achievement: 103 px apart; the focused one opens to 234.
        delegate: Item {
        id: ach
            width: list.width
            readonly property var a: pop.locked[index] || ({})
            readonly property bool hot: pop.at === index
            readonly property bool hasRate: a.HasRate === true
            // Open: vpx(156) when the description is one line (with the
            // rarity line under it); more lines add their height, the
            // bottom padding staying the same (build 352).
            readonly property real lineH: rateText.height
            readonly property real openH: vpx(156) + (descText.height + (hasRate ? vpx(4) + rateText.height : 0)) - (lineH * 2 + vpx(4))
            height: hot ? Math.max(vpx(156), openH) : vpx(69)
            FocusRing { cur: ach.hot; topInset: vpx(1); bottomInset: vpx(1) }
            Text {
                x: pop.inset; y: ach.hot ? vpx(14) : vpx(16)
                width: pointsRow.x - x - vpx(10)
                text: ach.a.Title || ""
                color: pop.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                elide: Text.ElideRight
            }
            Row {
            id: pointsRow
                anchors { right: parent.right; rightMargin: vpx(22) }
                y: ach.hot ? vpx(16) : vpx(18)
                spacing: vpx(5)
                Image {
                    visible: pop.rare(ach.a)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(vpx(13)); height: width
                    source: "../assets/images/fluent/diamond.svg"
                    sourceSize: Qt.size(Math.round(vpx(26)), Math.round(vpx(26)))
                    layer.enabled: menuPal.light
                    layer.effect: ColorOverlay { color: pop.ink }
                }
                RAx.PointsGlyph {
                    visible: !!pop.ad && pop.ad.hasScore
                    anchors.verticalCenter: parent.verticalCenter
                    letter: "P"; size: vpx(13); fill: pop.ink; textColor: pop.panelColor
                }
                Text {
                    visible: !!pop.ad && pop.ad.hasScore
                    anchors.verticalCenter: parent.verticalCenter
                    text: ach.a.Points || 0
                    color: pop.ink; font.family: subtitleFont.name; font.pixelSize: fpx(17)
                }
            }
            // Open: the lock and its progress (locked); the unlock date
            // (unlocked, build 351).
            Text {
                visible: ach.hot && pop.lockMode === "unlocked"
                x: pop.inset; y: vpx(40)
                text: ach.a.DateEarned > 0 ? "Unlocked on " + Qt.formatDate(new Date(ach.a.DateEarned), "M/d/yyyy") : ""
                color: pop.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16)
            }
            Item {
                visible: ach.hot && pop.lockMode !== "unlocked"
                x: pop.inset; width: parent.width - pop.inset * 2 - vpx(1)
                y: vpx(40); height: vpx(18)
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(vpx(13)); height: width
                    source: "../assets/images/fluent/lock.svg"
                    sourceSize: Qt.size(Math.round(vpx(26)), Math.round(vpx(26)))
                    layer.enabled: menuPal.light
                    layer.effect: ColorOverlay { color: pop.ink }
                }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "0%"; color: pop.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16) }
            }
            // The bar (the divider when closed).
            Rectangle {
                x: pop.inset; width: parent.width - pop.inset * 2 - vpx(1)
                y: ach.hot ? vpx(70) : vpx(46)
                height: Math.max(1, vpx(2))
                // Unlocked: filled in the accent (build 352); locked: the track.
                color: ach.a.DateEarned > 0 ? theme.accent : pop.track
            }
            Column {
                visible: ach.hot
                x: pop.inset; width: parent.width - pop.inset * 2
                y: vpx(85)
                spacing: vpx(4)
                Text {
                id: descText
                    width: parent.width
                    text: ach.a.Description || ""
                    color: pop.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16)
                    wrapMode: Text.WordWrap
                }
                Text {
                id: rateText
                    visible: ach.hasRate
                    text: (ach.a.Rarity || 0).toFixed(2) + "% of gamers unlocked this"
                    color: pop.dim; font.family: subtitleFont.name; font.pixelSize: fpx(16)
                }
            }
        }
    }

    // The Default box's list (build 351): the tracker settings' Number of
    // achievements list, under the box.
    Rectangle {
        visible: pop.sortOpen && !!pop.sortAnchor
        z: 10
        readonly property point at: { var c = list.contentY; return pop.sortAnchor ? pop.sortAnchor.mapToItem(pop, 0, pop.sortAnchor.height) : Qt.point(0, 0); }
        x: vpx(5); y: at.y + vpx(2)
        width: parent.width - vpx(5) - vpx(52); height: sortCol.height + vpx(8)
        color: menuPal.surface
        border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
        Column {
        id: sortCol
            y: vpx(4); width: parent.width
            Repeater {
                model: pop.sortNames
                delegate: Rectangle {
                    readonly property bool cur: pop.sortPick === index
                    width: sortCol.width; height: vpx(30)
                    color: cur ? menuPal.cardSel : "transparent"
                    border.width: cur ? vpx(2) : 0; border.color: theme.accent
                    Text { x: vpx(10); anchors.verticalCenter: parent.verticalCenter; text: modelData; color: pop.ink; font.family: subtitleFont.name; font.pixelSize: fpx(16) }
                    MouseArea { anchors.fill: parent; onClicked: { pop.sortPick = index; pop.accept(); playToggle(); } }
                }
            }
        }
    }

    // The theme's focus ring for a row here (8 px in from the panel).
    component FocusRing: Rectangle {
        property bool cur: false
        property real leftInset: vpx(5)
        property real rightInset: vpx(5)
        property real topInset: 0
        property real bottomInset: 0
        anchors { fill: parent; leftMargin: leftInset; rightMargin: rightInset; topMargin: topInset; bottomMargin: bottomInset }
        visible: cur
        radius: vpx(6)
        color: pop.rowSel
        border.width: vpx(2)
        border.color: theme.accent
        AccentHalo { active: parent.cur; targetRadius: parent.radius }
    }
}
