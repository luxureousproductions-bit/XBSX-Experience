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
// in after. Build 395: a cover strip stays (the tile's art starts beside it,
// so it's part of the box); the other looks fade as before.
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
    // Build 412: a thin dark edge (about 1 px at 1080p, black at 60%) round
    // the Game Pass block, so it holds on light art; build 413: round the
    // Gold block and the EA Play roundel too (over its shadow). Just inside
    // the edge, so nothing grows. Off unless asked for (the More page's
    // cards, Global/MoreCard.qml); painted with the rest, never per frame.
    property bool outlined: false
    property bool reduceMotion: false
    // Where the tile's art sits inside the tile, and its corner radius
    // (build 335): the Xbox spines sit flush with the art, rounded like it.
    property real artInset: 0
    property real artRadius: 0
    // (Build 464) Round the cover strip's foot too. Off where the strip
    // stops at a title box (MoreCard, the Game Card's More from), so only
    // the card's outer corners are round. A strip across the top (a tile
    // taller than wide) has outer corners at both ends: both stay round.
    property bool roundFoot: true
    // The tile's short side to decode a cover strip for (build 395). 0: the
    // badge's own. A tile that grows on focus (Home's top row) passes its
    // big size, so the strip is decoded once, not on every animation frame.
    property real decodeSide: 0

    readonly property var spec: system !== "" ? SysBadges.badgeFor(system) : null
    // The tile's short side: every size below is a share of it.
    readonly property real s: Math.max(1, Math.min(width, height))
    readonly property real m: Math.round(s * 0.05)              // the corner margin
    // (Build 496) Where the badge is: "more" on a collection's More page and
    // a Game Card's More from (smaller), "" everywhere else. The painted
    // looks and the category plate are sized from bs: the tile's short side
    // times sysbadges.js's badge scale for that place, the one shared value.
    // The corner margin (m) and cover strips stay shares of the tile itself.
    property string place: ""
    readonly property real bs: s * SysBadges.badgeScaleFor(place)
    function px(v) { return Math.max(vpx(7), Math.round(v)); }   // a font size, never tiny

    readonly property bool isStrip: !!spec && spec.f === "spine"
    opacity: (focused && !isStrip) ? 0 : 1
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
            readonly property real s: badge.bs                 // (build 496: the scaled size)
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
            readonly property bool outlined: badge.outlined
            onOutlinedChanged: requestPaint()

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

            // (Builds 412, 413) The outline: its width, and a block's edge.
            function edgeW() { return Math.max(1, Math.round(vpx(2) / 3)); }
            function edgeRect(ctx, x, y, w, h) {
                var lw = edgeW();
                ctx.strokeStyle = "rgba(0,0,0,0.6)"; ctx.lineWidth = lw;
                ctx.strokeRect(x + lw / 2, y + lw / 2, w - lw, h - lw);
            }
            // Gold: one condensed heavy word cut from a white block.
            function paintGold(ctx, H) {
                var bh = Math.round(s * 0.14), px = bh * 0.8, sx = 0.88, fat = Math.max(1, px * 0.05);
                var cap = px * 0.7, pad = Math.round(bh * 0.26);
                var tw = Math.min(textW(ctx, sp.t, px, sx, fat), width - 2 * pad);
                var bw = Math.round(tw + 2 * pad), top = H - bh;
                ctx.fillStyle = "white";
                ctx.fillRect(0, top, bw, bh);
                if (outlined) edgeRect(ctx, 0, top, bw, bh);     // (build 413)
                cutText(ctx, sp.t, pad + fat / 2, top + Math.round((bh + cap) / 2), px, sx, fat);
            }
            // Game Pass: two stacked lines cut from a white block, the
            // shorter centred on the longer. One line (build 335: DREAMCAST,
            // GAME BOY): the same letters, centred in the same block.
            function paintPass(ctx, H) {
                var bh = Math.round(s * 0.21), px = bh * 0.42, sx = 0.88, fat = Math.max(1, px * 0.06);
                var cap = px * 0.7, gap = Math.round(cap * 0.3), pad = Math.round(bh * 0.13);
                var two = !!sp.t2;
                var w1 = textW(ctx, sp.t, px, sx, fat), w2 = two ? textW(ctx, sp.t2, px, sx, fat) : 0;
                var tw = Math.max(w1, w2), bw = Math.round(tw + 2 * pad), top = H - bh;
                ctx.fillStyle = "white";
                ctx.fillRect(0, top, bw, bh);
                if (outlined) edgeRect(ctx, 0, top, bw, bh);     // (build 412)
                if (!two) {
                    cutText(ctx, sp.t, pad + fat / 2, top + Math.round((bh + cap) / 2), px, sx, fat);
                    return;
                }
                var b1 = top + Math.round((bh - (2 * cap + gap)) / 2 + cap), b2 = b1 + gap + Math.round(cap);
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
                if (outlined) {                                  // (build 413) over the shadow
                    var ew = edgeW();
                    ctx.strokeStyle = "rgba(0,0,0,0.6)"; ctx.lineWidth = ew;
                    ctx.beginPath(); ctx.arc(cx, cy, r - ew / 2, 0, 2 * Math.PI); ctx.stroke();
                }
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
                // the name: its first capital big and bold, the rest smaller.
                // Build 335: the rest is bold too and thickened by an outline
                // in its own colour, so its strokes are as heavy as the
                // capital's (a bold face's strokes scale with its size: the
                // smaller letters get the difference added back); the capital
                // a little bigger.
                var big = sp.name.charAt(0), rest = sp.name.substring(1);
                var bpx = d * 0.9, rpx = d * 0.6, nx = d + Math.round(d * 0.22), base = cy + bpx * 0.35;
                var extra = Math.max(1, (bpx - rpx) * 0.16);
                ctx.font = fontOf(bpx, true);
                var bw = ctx.measureText(big).width;
                ctx.lineJoin = "round";
                for (var pass = 0; pass < 2; pass++) {
                    var o = pass === 0 ? off : 0;
                    var col = pass === 0 ? "rgba(0,0,0,0.55)" : "white";
                    ctx.fillStyle = col; ctx.strokeStyle = col;
                    ctx.font = fontOf(bpx, true);
                    ctx.fillText(big, nx + o, base + o);
                    ctx.font = fontOf(rpx, true);
                    ctx.lineWidth = extra;
                    var rx = nx + bw + Math.round(extra / 2 + d * 0.03) + o;
                    ctx.fillText(rest, rx, base + o);
                    ctx.strokeText(rest, rx, base + o);
                }
            }
            // X|S: heavy boxy letters tight around a thin bar, white, shadow.
            // Build 335: each letter carries the real mark's cut (slit, about
            // 0.4 of the stroke; badgeglyphs.js), and the bar is a whole
            // pixel wide at least and kept clear of the letters.
            function paintXs(ctx, H) {
                var lh = Math.round(s * 0.12), t = Math.max(2, lh * 0.22), off = Math.max(1, Math.round(lh * 0.06));
                var slit = Math.max(1, Math.round(t * 0.4));
                // (the cut around a letter's outer stroke reaches `slit` past
                // its box: the gap to the bar is always wider, so it stays whole)
                // the bar: as the real X|S mark's, about 0.055 of the letter
                // height (about 2 px on a Home "Tall" tile; build 339: was
                // 0.15, 5 px, E: "way too thick"). The gaps beside it as before.
                var gap = Math.max(slit + 1, Math.round(lh * 0.13)), bar = Math.max(1, Math.round(lh * 0.055));
                var a = sp.a, b = sp.b;
                var wa = Glyphs.widthOf(a, lh), wb = Glyphs.widthOf(b, lh);
                // Build 337: the letters at their own proportions, in the same
                // total width: drawn shorter (h) only if they don't fit, their
                // bottom edge where it was; the bar as tall as they are, its
                // width and the gaps around it unchanged. (Build 338: the
                // letters are traced shapes, badgeglyphs.js.)
                var h = lh;
                if (Glyphs.xsHas(a) && Glyphs.xsHas(b)) {
                    h = Math.min(lh, Math.round((wa + wb) / ((Glyphs.xsWidthOf(a, 1) + Glyphs.xsWidthOf(b, 1)))));
                    wa = Glyphs.xsWidthOf(a, h); wb = Glyphs.xsWidthOf(b, h);
                    t = Math.max(2, h * 0.23);
                    slit = Math.max(1, Math.round(t * 0.4));
                }
                var top = H - off - h;
                var xb = Math.round(wa + gap), xr = xb + bar + gap;
                for (var pass = 0; pass < 2; pass++) {
                    var o = pass === 0 ? off : 0;
                    var col = pass === 0 ? "rgba(0,0,0,0.5)" : "white";
                    ctx.strokeStyle = col; ctx.fillStyle = col;
                    drawLetter(ctx, a, o, top + o, h, t, slit);
                    ctx.fillRect(xb + o, top + o, bar, h);
                    drawLetter(ctx, b, xr + o, top + o, h, t, slit);
                }
            }
            function drawLetter(ctx, ch, x, y, h, t, slit) {
                if (Glyphs.xsHas(ch)) { Glyphs.drawXs(ctx, ch, x, y, h, t, slit); return; }   // E's reference letters (traced, build 338)
                if (Glyphs.has(ch)) { Glyphs.draw(ctx, ch, x, y, h, t, 0, slit); return; }
                ctx.font = fontOf(h / 0.7, true);
                ctx.fillText(ch, x, y + h);
            }
        }
        }
    }

    // ── Cover strips (build 334, E's art) ─────────────────────────────────
    // assets/images/sysbadge/spine/<img>.png: the spine strip of a square
    // box (pw x ph pixels, in sysbadges.js), its width the same share of
    // the tile's short side as of the box, its foot (the logo) at the bottom.
    // It sits flush with the tile's art (artInset in), its outer corners
    // rounded with the art's radius (build 335). On a Tall tile (taller than
    // wide) it runs across the top, turned a quarter, its foot at the left
    // so the name reads left to right (build 337).
    // Build 395: no Canvas. The file is decoded once at the size it's drawn
    // (shared by every tile of that system and size) and drawn by one small
    // shader that rounds only the outer corners, with a pixel of
    // anti-aliasing, like the art's own corners (Global/RoundedArt.qml). The
    // Canvas clipped its corners without anti-aliasing (stair-stepped edges)
    // and repainted for every tile it built while scrolling. The strip covers
    // its box: scaled to fill it, outer edge and foot kept (every file is
    // within a pixel of its box's shape, so nothing visible is cut). If the
    // shader can't run, the plain image shows instead (square corners).
    Component {
    id: spineArtLook
        Item {
        id: sa
            readonly property real w: SysBadges.stripThick(badge.spec, badge.s, vpx(12))
            readonly property bool across: parent && parent.height > parent.width
            // the strip's length: the tile's side along it
            readonly property real len: Math.max(1, (across ? parent.width : parent.height) - 2 * badge.artInset)
            readonly property real decodeW: SysBadges.stripThick(badge.spec, badge.decodeSide > 0 ? badge.decodeSide : badge.s, vpx(12))
            // upright (outer edge left, foot at the bottom); on a Tall tile
            // turned a quarter clockwise: outer edge on top, foot at the left
            Item {
                width: sa.w; height: sa.len
                x: badge.artInset + (sa.across ? sa.len : 0)
                y: badge.artInset
                rotation: sa.across ? 90 : 0
                transformOrigin: Item.TopLeft
                Image {
                id: saImg
                    anchors.fill: parent
                    visible: saFx.failed && status === Image.Ready
                    source: Qt.resolvedUrl("../assets/images/sysbadge/spine/" + badge.spec.img + ".png")
                    sourceSize.width: Math.max(1, Math.round(sa.decodeW))
                    fillMode: Image.PreserveAspectCrop
                    horizontalAlignment: Image.AlignLeft
                    verticalAlignment: Image.AlignBottom
                    asynchronous: true; cache: true; smooth: true
                }
                ShaderEffect {
                id: saFx
                    anchors.fill: parent
                    property variant source: saImg
                    property size itemSize: Qt.size(Math.max(1, width), Math.max(1, height))
                    property real r: Math.max(0, Math.min(badge.artRadius, width / 2, height / 2))
                    property real foot: (badge.roundFoot || sa.across) ? 1 : 0     // (build 464)
                    // the share of the file shown on each axis (it covers the box)
                    property size frac: {
                        var iw = Math.max(1, saImg.implicitWidth), ih = Math.max(1, saImg.implicitHeight);
                        var k = Math.max(width / iw, height / ih);
                        return Qt.size(Math.min(1, width / (iw * k)), Math.min(1, height / (ih * k)));
                    }
                    // a real failure carries a log (see RoundedArt.qml)
                    readonly property bool failed: status === ShaderEffect.Error && log.length > 0
                    onFailedChanged: if (failed) console.warn("Cover strip shader failed:", log)
                    visible: saImg.status === Image.Ready && !failed
                    fragmentShader: "
                        uniform sampler2D source;
                        uniform lowp float qt_Opacity;
                        uniform highp vec2 itemSize;
                        uniform highp float r;
                        uniform highp float foot;
                        uniform highp vec2 frac;
                        varying highp vec2 qt_TexCoord0;
                        void main() {
                            // outer edge (left) and foot (bottom) kept
                            highp vec2 uv = vec2(qt_TexCoord0.x * frac.x, 1.0 - frac.y + qt_TexCoord0.y * frac.y);
                            lowp vec4 c = texture2D(source, uv);
                            // distance to the outer edge's two rounded corners;
                            // the inner edge stays square, under the art's edge
                            highp vec2 p = qt_TexCoord0 * itemSize;
                            // (foot 0: the foot's corner stays square, build 464)
                            highp vec2 q = vec2(r - p.x, foot > 0.5 ? max(r - p.y, p.y - (itemSize.y - r)) : r - p.y);
                            highp float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
                            lowp float a = 1.0 - smoothstep(-0.5, 0.5, d);
                            gl_FragColor = c * (a * qt_Opacity);
                        }
                    "
                }
            }
        }
    }

    // ── Xbox 360: a case spine down the left edge ──────────────────────────
    Component {
    id: spineLook
        Item {
            readonly property real w: SysBadges.stripThick(badge.spec, badge.s, vpx(12))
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
        height: Math.round(badge.bs * 0.14)
        width: Math.min(parent.width * 0.6, height * (implicitHeight > 0 ? implicitWidth / implicitHeight : 1.25))
        source: !badge.spec ? badge.source : ""
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        sourceSize.height: Math.max(1, Math.round(height))  // (build 496) decoded at the drawn size
        asynchronous: true; cache: true; smooth: true
    }
}
