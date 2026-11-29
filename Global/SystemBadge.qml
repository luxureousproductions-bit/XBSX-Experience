// XBSX-Experience – SystemBadge.qml
// The game's system badge on a tile, bottom left, where Xbox puts its
// GAME PASS / Gold / X|S / EA Play marks.
//
// Build 333: Xbox-dashboard-style badges drawn in QML (no image files);
// which look a system gets is in sysbadges.js, the one table to edit.
// Build 334: the lettering pass. Four looks are painted once on a Canvas
// (core QtQuick, no extra module), which lets the letters be real knockouts:
//   xs     heavy boxy letters (badgeglyphs.js) tight around a thin bar, white,
//          soft shadow, no plate (G|B, P|S, M|D...)
//   gold   a white block with one condensed heavy word cut out of it
//   pass   a white block with two stacked lines cut out of it, the shorter
//          centred over / under the longer
//   ea     a white roundel with its mark cut out (boxy cut-corner GB / DC /
//          SS, plain PS / PC, or for PS2 the PlayStation symbol from the
//          repo's own logo, assets/images/logospng/psx.png), then the name:
//          its first capital big and bold, the rest smaller
// "Cut out": the Canvas draws white, then erases the letters (composite
// "destination-out"), so the tile's art shows through them.
// The Xbox 360 look (a case spine down the left edge) is plain QML, as in 333.
// Sizes are shares of the tile's short side (they follow the tile size).
// The Canvas paints when the badge is built or resized, never per frame.
//
// Focus: the badge fades out (150 ms) while the tile's name shows, and back
// in after.
//
// `system` is the collection's shortName, or "@androidgames" / "@emulators"
// for Android app tiles (theme.systemShortOf). With none (an app), the
// category plate (`source`, assets/images/sysbadge/cat_app.png) as before.

import QtQuick 2.15
import "sysbadges.js" as SysBadges
import "badgeglyphs.js" as Glyphs

Item {
id: badge

    property string system: ""       // Pegasus shortName: the drawn badge
    property string source: ""       // an app category's plate (no system)
    property string fallback: ""     // (kept for callers; unused by drawn badges)
    property bool focused: false
    property bool reduceMotion: false

    readonly property var spec: system !== "" ? SysBadges.badgeFor(system) : null
    // The tile's short side: every size below is a share of it.
    readonly property real s: Math.max(1, Math.min(width, height))
    readonly property real m: Math.round(s * 0.05)              // the corner margin
    function px(v) { return Math.max(vpx(7), Math.round(v)); }   // a font size, never tiny

    opacity: focused ? 0 : 1
    visible: opacity > 0
    Behavior on opacity { enabled: !badge.reduceMotion; NumberAnimation { duration: animMs(150) } }

    Loader {
        anchors.fill: parent
        active: !!badge.spec
        sourceComponent: !badge.spec ? null
                       : badge.spec.f === "spine" ? (badge.spec.img ? spineArtLook : spineLook)
                       : paintedLook
    }

    // ── X|S, Gold, Game Pass, EA Play: painted once ────────────────────────
    // (In a plain Item: the Loader sizes its item to the whole tile, and the
    // Canvas keeps its own size and place inside it.)
    Component {
    id: paintedLook
        Item {
        Canvas {
        id: cv
            readonly property var sp: badge.spec
            readonly property real s: badge.s
            // The painted area: the bottom-left of the tile, tall enough for
            // the look (the art above stays untouched).
            readonly property real bandH: Math.ceil(s * (sp.f === "pass" ? 0.25 : sp.f === "ea" ? 0.2 : 0.18))
            x: badge.m
            y: parent.height - badge.m - bandH
            width: Math.max(1, parent.width - 2 * badge.m)
            height: bandH
            renderTarget: Canvas.Image
            readonly property url psLogo: Qt.resolvedUrl("../assets/images/logospng/psx.png")
            Component.onCompleted: { if (sp.markStyle === "ps") loadImage(psLogo); }
            onImageLoaded: requestPaint()
            // Another tile may be loading the same image: this one then gets
            // no imageLoaded, so it looks again shortly (a few tries, then stops).
            property int psTries: 0
            Timer {
            id: psRetry
                interval: 120
                onTriggered: { cv.psTries++; cv.requestPaint(); }
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onSpChanged: requestPaint()

            function fontOf(px, bold) {
                return (bold ? "bold " : "") + Math.round(px) + "px \"" + (bold ? subtitleFont.name : bodyFont.name) + "\"";
            }
            // Erase `text` from what's painted: condensed (sx), fattened by an
            // outline stroke (fat), its left baseline at (x, y).
            function cutText(ctx, text, x, y, px, sx, fat) {
                ctx.save();
                ctx.globalCompositeOperation = "destination-out";
                ctx.translate(x, y); ctx.scale(sx, 1);
                ctx.font = fontOf(px, true);
                ctx.fillStyle = "black"; ctx.strokeStyle = "black";
                ctx.lineWidth = fat / sx; ctx.lineJoin = "miter";
                // a letter at a time, a little apart: condensed and fattened,
                // whole words would run their letters together
                var cx = 0, tr = track(px, fat) / sx;
                for (var i = 0; i < text.length; i++) {
                    var ch = text.charAt(i);
                    ctx.fillText(ch, cx, 0);
                    if (fat > 0) ctx.strokeText(ch, cx, 0);
                    cx += ctx.measureText(ch).width + (ch === " " ? 0 : tr);
                }
                ctx.restore();
            }
            function track(px, fat) { return fat + px * 0.03; }
            function textW(ctx, text, px, sx, fat) {
                ctx.font = fontOf(px, true);
                var w = 0, tr = track(px, fat) / sx;
                for (var i = 0; i < text.length; i++)
                    w += ctx.measureText(text.charAt(i)).width + (i < text.length - 1 && text.charAt(i) !== " " ? tr : 0);
                return w * sx + fat;
            }

            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var f = sp.f, H = height;
                if (f === "gold") paintGold(ctx, H);
                else if (f === "pass") paintPass(ctx, H);
                else if (f === "ea") paintEa(ctx, H);
                else paintXs(ctx, H);
            }

            // Gold: one condensed heavy word cut from a white block.
            function paintGold(ctx, H) {
                var bh = Math.round(s * 0.14), px = bh * 0.8, sx = 0.88, fat = Math.max(1, px * 0.05);
                var cap = px * 0.7, pad = Math.round(bh * 0.26);
                var tw = Math.min(textW(ctx, sp.t, px, sx, fat), width - 2 * pad);
                var bw = Math.round(tw + 2 * pad), top = H - bh;
                ctx.fillStyle = "white";
                ctx.fillRect(0, top, bw, bh);
                cutText(ctx, sp.t, pad + fat / 2, top + Math.round((bh + cap) / 2), px, sx, fat);
            }
            // Game Pass: two stacked lines cut from a white block, the
            // shorter centred on the longer.
            function paintPass(ctx, H) {
                var bh = Math.round(s * 0.21), px = bh * 0.42, sx = 0.88, fat = Math.max(1, px * 0.06);
                var cap = px * 0.7, gap = Math.round(cap * 0.3), pad = Math.round(bh * 0.13);
                var w1 = textW(ctx, sp.t, px, sx, fat), w2 = textW(ctx, sp.t2, px, sx, fat);
                var tw = Math.max(w1, w2), bw = Math.round(tw + 2 * pad), top = H - bh;
                var b1 = top + Math.round((bh - (2 * cap + gap)) / 2 + cap), b2 = b1 + gap + Math.round(cap);
                ctx.fillStyle = "white";
                ctx.fillRect(0, top, bw, bh);
                cutText(ctx, sp.t,  pad + (tw - w1) / 2 + fat / 2, b1, px, sx, fat);
                cutText(ctx, sp.t2, pad + (tw - w2) / 2 + fat / 2, b2, px, sx, fat);
            }
            // EA Play: a white roundel with its mark cut out, then the name.
            function paintEa(ctx, H) {
                var d = Math.round(s * 0.16), r = d / 2, off = Math.max(1, Math.round(d * 0.05));
                var cx = r, cy = H - off - r;
                // the roundel and its shadow
                ctx.fillStyle = "rgba(0,0,0,0.4)";
                ctx.beginPath(); ctx.arc(cx + off, cy + off, r, 0, 2 * Math.PI); ctx.fill();
                ctx.fillStyle = "white";
                ctx.beginPath(); ctx.arc(cx, cy, r, 0, 2 * Math.PI); ctx.fill();
                // the mark, cut out
                if (sp.markStyle === "ps") {
                    // (a Canvas not yet ready ignores loadImage: ask again here)
                    if (!isImageLoaded(psLogo) && !isImageLoading(psLogo)) loadImage(psLogo);
                    if (!isImageLoaded(psLogo) && psTries < 25) psRetry.restart();
                    if (isImageLoaded(psLogo)) {
                        // the PlayStation symbol: the left 165 x 126 of psx.png
                        var lh = d * 0.56, lw = lh * 165 / 126;
                        ctx.save(); ctx.globalCompositeOperation = "destination-out";
                        ctx.drawImage(psLogo, 0, 0, 165, 126, cx - lw / 2, cy - lh / 2, lw, lh);
                        ctx.restore();
                    }
                } else if (sp.markStyle === "glyph" && Glyphs.has(sp.mark[0]) && Glyphs.has(sp.mark[1])) {
                    var gh = d * 0.44, t = gh * 0.22, gg = gh * 0.14;
                    var gw = Glyphs.widthOf(sp.mark[0], gh) + gg + Glyphs.widthOf(sp.mark[1], gh);
                    var gx = cx - gw / 2, gy = cy - gh / 2;
                    ctx.save(); ctx.globalCompositeOperation = "destination-out"; ctx.strokeStyle = "black";
                    Glyphs.draw(ctx, sp.mark[0], gx, gy, gh, t, t * 0.55);
                    Glyphs.draw(ctx, sp.mark[1], gx + Glyphs.widthOf(sp.mark[0], gh) + gg, gy, gh, t, t * 0.55);
                    ctx.restore();
                } else {
                    var mpx = d * 0.5, msx = 0.9, mfat = Math.max(1, mpx * 0.05);
                    var mw = textW(ctx, sp.mark, mpx, msx, mfat);
                    cutText(ctx, sp.mark, cx - mw / 2 + mfat / 2, cy + mpx * 0.35, mpx, msx, mfat);
                }
                // the name: its first capital big and bold, the rest smaller
                var big = sp.name.charAt(0), rest = sp.name.substring(1);
                var bpx = d * 0.82, rpx = d * 0.56, nx = d + Math.round(d * 0.22), base = cy + bpx * 0.35;
                ctx.font = fontOf(bpx, true);
                var bw = ctx.measureText(big).width;
                for (var pass = 0; pass < 2; pass++) {
                    var o = pass === 0 ? off : 0;
                    ctx.fillStyle = pass === 0 ? "rgba(0,0,0,0.55)" : "white";
                    ctx.font = fontOf(bpx, true);
                    ctx.fillText(big, nx + o, base + o);
                    ctx.font = fontOf(rpx, false);
                    ctx.fillText(rest, nx + bw + Math.round(d * 0.02) + o, base + o);
                }
            }
            // X|S: heavy boxy letters tight around a thin bar, white, shadow.
            function paintXs(ctx, H) {
                var lh = Math.round(s * 0.12), t = Math.max(2, lh * 0.22), off = Math.max(1, Math.round(lh * 0.06));
                var gap = Math.max(1, Math.round(lh * 0.13)), bar = Math.max(1, Math.round(lh * 0.07));
                var a = sp.a, b = sp.b, top = H - off - lh;
                var wa = Glyphs.widthOf(a, lh), wb = Glyphs.widthOf(b, lh);
                var xb = Math.round(wa + gap), xr = xb + bar + gap;
                for (var pass = 0; pass < 2; pass++) {
                    var o = pass === 0 ? off : 0;
                    var col = pass === 0 ? "rgba(0,0,0,0.5)" : "white";
                    ctx.strokeStyle = col; ctx.fillStyle = col;
                    drawLetter(ctx, a, o, top + o, lh, t);
                    ctx.fillRect(xb + o, top + o, bar, lh);
                    drawLetter(ctx, b, xr + o, top + o, lh, t);
                }
            }
            function drawLetter(ctx, ch, x, y, h, t) {
                if (Glyphs.has(ch)) { Glyphs.draw(ctx, ch, x, y, h, t, 0); return; }
                ctx.font = fontOf(h / 0.7, true);
                ctx.fillText(ch, x, y + h);
            }
        }
        }
    }

    // ── The Xbox family's own case spines (build 334, E's art) ─────────────
    // assets/images/sysbadge/spine/<img>.png: the spine strip of a square
    // box (pw x ph pixels, in sysbadges.js), its width the same share of
    // the tile's short side as of the box, its foot (the logo) at the tile's
    // bottom. On a tile taller than wide the strip is shorter than the
    // tile: its top few rows stretch up to fill the rest.
    Component {
    id: spineArtLook
        Item {
        id: sa
            readonly property real w: Math.max(vpx(12), Math.round(badge.s * badge.spec.pw / badge.spec.ph))
            readonly property string src: "../assets/images/sysbadge/spine/" + badge.spec.img + ".png"
            Image {
            id: saFoot
                anchors { left: parent.left; bottom: parent.bottom }
                width: sa.w
                height: Math.min(parent.height, Math.round(sa.w * badge.spec.ph / badge.spec.pw))
                source: sa.src
                fillMode: Image.PreserveAspectCrop
                verticalAlignment: Image.AlignBottom
                sourceSize.width: Math.round(sa.w)
                asynchronous: true; cache: true; smooth: true
            }
            Image {
                visible: saFoot.y > 0
                anchors { left: parent.left; top: parent.top; bottom: saFoot.top }
                width: sa.w
                source: visible ? sa.src : ""
                sourceClipRect: Qt.rect(0, 0, badge.spec.pw, Math.round(badge.spec.ph * 0.06))
                fillMode: Image.Stretch
                asynchronous: true; cache: true; smooth: true
            }
        }
    }

    // ── Xbox 360: a case spine down the left edge ──────────────────────────
    Component {
    id: spineLook
        Item {
            readonly property real w: Math.max(vpx(12), Math.round(badge.s * 0.13))
            Rectangle {
            id: spine
                width: parent.w; height: parent.height
                color: badge.spec.color
                // The thin light edge on the case's open side
                Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: Math.max(1, Math.round(parent.width * 0.06)); color: badge.spec.edge }
                // The sphere: a disc lit from above (a plain gradient)
                Rectangle {
                id: sphere
                    width: Math.round(parent.width * 0.62); height: width; radius: width / 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: -Math.round(parent.width * 0.03)
                    y: parent.height - Math.round(parent.width * 0.35) - height
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.lighter(badge.spec.color, 1.9) }
                        GradientStop { position: 0.55; color: Qt.lighter(badge.spec.color, 1.15) }
                        GradientStop { position: 1.0; color: Qt.darker(badge.spec.color, 1.5) }
                    }
                    border.width: Math.max(1, Math.round(width * 0.06))
                    border.color: Qt.darker(badge.spec.color, 1.3)
                }
                // The name, turned to read up the spine, above the sphere
                Text {
                    text: badge.spec.name
                    color: badge.spec.ink
                    font.family: subtitleFont.name; font.bold: true
                    font.pixelSize: badge.px(spine.width * 0.5)
                    font.letterSpacing: Math.round(spine.width * 0.03)
                    rotation: -90
                    transformOrigin: Item.TopLeft
                    x: Math.round((spine.width - height) / 2) - Math.round(spine.width * 0.03)
                    y: sphere.y - Math.round(spine.width * 0.35)
                }
            }
        }
    }

    // ── An app category's plate (no system): as before ─────────────────────
    Image {
        visible: !badge.spec && badge.source !== "" && status === Image.Ready
        anchors { left: parent.left; leftMargin: badge.m; bottom: parent.bottom; bottomMargin: badge.m }
        height: Math.round(badge.s * 0.14)
        width: Math.min(parent.width * 0.6, height * (implicitHeight > 0 ? implicitWidth / implicitHeight : 1.25))
        source: !badge.spec ? badge.source : ""
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        sourceSize.height: Math.round(height * 2)
        asynchronous: true; cache: true; smooth: true
    }
}
