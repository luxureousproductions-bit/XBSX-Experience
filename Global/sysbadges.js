// XBSX-Experience – sysbadges.js (build 333)
// Which Xbox-dashboard-style badge each system gets on a game tile. THE one
// place to edit: keyed by the collection's Pegasus shortName (lowercase),
// with aliases. SystemBadge.qml draws them, in QML (no image files).
//
// Families (as on the Xbox dashboard's Full library tiles):
//   xs    - the X|S look: bare white letters split by a thin bar, no plate.
//           a / b: the two sides ("G", "B" draws G|B).
//   gold  - the Gold look: a white block, one black bold word. t: the word.
//   pass  - the Game Pass look: a white block, two stacked black lines.
//           t / t2: the lines.
//   ea    - the EA Play look: a white roundel with a mark cut out of it,
//           then the name in white, no plate. mark / name; markStyle:
//           "glyph" (boxy cut-corner letters, badgeglyphs.js), "font" (plain
//           letters) or "ps" (the PlayStation symbol, PS2 only).
//   spine - the Xbox 360 look: a case spine down the tile's left edge, in the
//           console's colour, with a sphere and the name turned up the spine.
//           name, color, ink (the name's colour), edge (the thin light edge);
//           or img: the console's own spine art (the Xbox family), with
//           pw / ph, its size in pixels; reach (build 395, curved strips):
//           how deep the tile's art starts under it (see stripReach).
//
// Build 335: PlayStation systems all EA Play with the PlayStation symbol;
// Game Boy, Game Boy Advance and Dreamcast moved to the Game Pass look.
//
// Build 340: cover strips (E's art, assets/images/sysbadge/spine/<img>.png,
// in the Xbox spine format) for GameCube, Wii, Wii U, Switch, Switch 2,
// 3DS, GBA, GBC, SNES, Master System, Sega CD, Saturn, Dreamcast, PSX,
// PS2, PS3, PS4, PSP, PS Vita and Atari 2600 (their drawn strips and
// Game Pass / EA / Gold badges replaced).
//
// A system not listed gets the Gold look with its shortName in capitals.
.pragma library

var table = {};
function add(keys, badge) { for (var i = 0; i < keys.length; i++) table[keys[i]] = badge; }

// 1. X|S look (two letters)
add(["gamegear", "gg"],                                 { f: "xs", a: "G", b: "G" });
add(["nds", "ds"],                                      { f: "xs", a: "D", b: "S" });
add(["genesis", "megadrive", "megadrivejp", "md"],      { f: "xs", a: "M", b: "D" });
add(["neogeo", "neogeocd", "ng"],                       { f: "xs", a: "N", b: "G" });
add(["wonderswan", "wonderswancolor", "wswan", "wswanc", "ws", "wsc"], { f: "xs", a: "W", b: "S" });
add(["pc", "windows", "win", "steam"],                  { f: "xs", a: "P", b: "C" });

// 2. Gold look (one word)
add(["nes", "famicom", "fc"],                           { f: "gold", t: "NES" });
add(["snes", "sfc", "superfamicom", "snes_widescreen"], { f: "spine", img: "snes", pw: 128, ph: 732, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["n64", "nintendo64"],                              { f: "gold", t: "N64" });
add(["3ds", "n3ds"],                                    { f: "spine", img: "3ds", pw: 239, ph: 1370, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["32x", "sega32x"],                                 { f: "gold", t: "32X" });
add(["lynx", "atarilynx"],                              { f: "gold", t: "LYNX" });
add(["jaguar", "atarijaguar", "atarijaguarcd"],         { f: "gold", t: "JAGUAR" });
add(["atari2600", "2600"],                              { f: "spine", img: "atari2600", pw: 88, ph: 506, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["arcade", "mame", "fbneo", "fba", "cps", "cps1", "cps2", "cps3", "naomi", "atomiswave"], { f: "gold", t: "ARCADE" });

// 3. Game Pass look (two stacked words)
add(["gb", "gameboy"],                                  { f: "pass", t: "GAME BOY" });
add(["gbc", "gameboycolor"],                            { f: "ea", mark: "GB", markStyle: "glyph", name: "Color" });   // build 342
add(["gba", "gameboyadvance"],                          { f: "spine", img: "gba_clean", pw: 414, ph: 1788, reach: 0.86 });   // build 342 (395: reach; 396: the cleaned copy, gba.png kept)
add(["dreamcast", "dc"],                                { f: "spine", img: "dreamcast", pw: 165, ph: 887, reach: 0.61 });   // build 342 (395: reach)
add(["ngp", "ngpc", "neogeopocket", "neogeopocketcolor"], { f: "pass", t: "NGP", t2: "COLOR" });   // build 342
add(["segacd", "megacd", "scd"],                        { f: "spine", img: "segacd", pw: 232, ph: 1325, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["mastersystem", "sms"],                            { f: "pass", t: "MASTER", t2: "SYSTEM" });   // build 342
add(["virtualboy", "vb"],                               { f: "pass", t: "VIRTUAL", t2: "BOY" });
// Android (build 334): app tiles the drawer knows as games or emulators (the
// theme passes "@androidgames" / "@emulators"), and an Android collection.
add(["@androidgames", "android", "androidgames"],       { f: "pass", t: "ANDROID", t2: "GAMES" });
add(["@emulators"],                                     { f: "pass", t: "ANDROID", t2: "EMULATORS" });
add(["@apps"],                                          { f: "pass", t: "APPS" });   // other Android apps (build 339; were the APPS plate)

// 4. EA Play look (family mark + name)
// Every PlayStation system (build 335): the PlayStation symbol in the
// roundel, then the system's own name.
add(["psx", "ps1", "playstation", "ps"],                { f: "spine", img: "psx", pw: 113, ph: 645, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["ps2", "playstation2"],                            { f: "spine", img: "ps2", pw: 93, ph: 531, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["ps3", "playstation3"],                            { f: "spine", img: "ps3", pw: 116, ph: 662, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["ps4", "playstation4"],                            { f: "spine", img: "ps4", pw: 81, ph: 463, share: 179 / 1024 });   // build 340: new row, cover strip (E's art)
add(["psp"],                                            { f: "spine", img: "psp", pw: 214, ph: 1222, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["psvita", "vita", "psv"],                          { f: "spine", img: "psvita", pw: 78, ph: 448, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["pcengine", "pce", "tg16", "turbografx16", "turbografx", "pcenginecd", "tg-cd"], { f: "ea", mark: "PC", markStyle: "font", name: "Engine" });
add(["saturn", "ss", "segasaturn"],                     { f: "xs", a: "S", b: "S" });   // build 342

// 5. Xbox 360 look (case spine)
// The Xbox family (build 334): E's own spine art, img: the file in
// assets/images/sysbadge/spine (the drawn spine is not used for these).
add(["xbox"],                                           { f: "spine", img: "xbox",       pw: 179, ph: 1024 });
add(["xbox360", "x360"],                                { f: "spine", img: "xbox360",    pw: 179, ph: 1024 });
add(["xboxone", "xone"],                                { f: "spine", img: "xboxone",    pw: 112, ph: 640 });
add(["xboxseries", "xboxseriesx", "xboxseriess", "xboxseriesxs", "xsx", "xss"], { f: "spine", img: "xboxseries", pw: 114, ph: 640 });
add(["gc", "gamecube", "ngc"],                          { f: "spine", img: "gc", pw: 176, ph: 1036, reach: 0.56 });   // build 342 (395: reach)
add(["wii"],                                            { f: "spine", img: "wii", pw: 105, ph: 518, reach: 0.22 });   // build 340: cover strip (E's art) (395: reach)
add(["wiiu"],                                           { f: "spine", img: "wiiu", pw: 76, ph: 410, reach: 0.57 });   // build 342 (395: reach)
add(["switch", "nswitch", "ns"],                        { f: "spine", img: "switch", pw: 217, ph: 1240, share: 179 / 1024 });   // build 340: cover strip (E's art)
add(["switch2", "nswitch2", "ns2"],                     { f: "spine", img: "switch2", pw: 217, ph: 1240, share: 179 / 1024 });   // build 340: new row, cover strip (E's art)

// Build 395: a cover strip on a tile. stripThick: its thickness, in pixels,
// on a tile whose short side is s (never under minPx); 0 for any other
// badge. stripReach: how deep into the strip the tile's art starts, as a
// share of that thickness: 1 for a straight strip (the art begins at its
// inner edge), less for a curved one (reach: the curve's shallowest point,
// measured from the file with alpha above 128, so the curve overlaps the
// art as on the real boxes).
function stripThick(spec, s, minPx) {
    if (!spec || spec.f !== "spine") return 0;
    return Math.max(minPx, Math.round(s * (spec.img ? (spec.share || spec.pw / spec.ph) : 0.13)));
}
function stripReach(spec) { return (spec && spec.reach) ? spec.reach : 1; }

// The badge for a shortName (any case; spaces, dashes and dots ignored for
// the lookup, so "Master System", "master-system" and "mastersystem" match).
// ── Badge size (build 496) ─────────────────────────────────────────────
// THE one place for how big the painted badges (Game Pass, EA Play, Gold,
// X|S, an app's category plate) are against their tile. Every badge is a
// share of its tile's short side (SystemBadge.qml), times one of these.
// The corner margin, outlines and cover strips don't change with them.
//   badgeScale     Home, My games & apps, search: 0.83 (17% under the
//                  sizes of builds 333-495)
//   badgeScaleMore a collection's More page and a Game Card's More from:
//                  noticeably smaller (0.62)
var badgeScale = 0.83;
var badgeScaleMore = 0.62;
function badgeScaleFor(place) { return place === "more" ? badgeScaleMore : badgeScale; }

function badgeFor(shortName) {
    var raw = String(shortName || "").trim();
    if (raw === "") return null;
    var k = raw.toLowerCase();
    if (table[k]) return table[k];
    var squashed = k.replace(/[\s\-_.]/g, "");
    if (table[squashed]) return table[squashed];
    return { f: "gold", t: raw.toUpperCase() };
}

// ── Box shapes (build 465) ────────────────────────────────────────────────
// Home's Box art rows: each system's front cover, height / width, so a tile
// is the row's height and this share of it wide. From the cases' sizes;
// anything not listed keeps the old 388 / 277 (1.40). Same short names and
// aliases as the badges above.
var boxRatios = {};
function addRatio(keys, r) { for (var i = 0; i < keys.length; i++) boxRatios[keys[i]] = r; }
addRatio(["switch", "nswitch", "ns", "switch2", "nswitch2", "ns2"], 1.62);   // case 170 x 105 mm
addRatio(["3ds", "n3ds", "nds", "ds"],                                1.10);   // 136 x 124 mm
addRatio(["gb", "gameboy", "gbc", "gameboycolor", "gba", "gameboyadvance"], 1.00);   // 125 x 125 mm
addRatio(["n64", "nintendo64", "snes", "sfc", "superfamicom", "snes_widescreen"], 0.71);   // 127 x 178 mm, the wide box
addRatio(["genesis", "megadrive", "megadrivejp", "md"],               1.38);   // 180 x 130 mm, without the hanging tab
addRatio(["psx", "ps1", "playstation", "ps"],                         0.88);   // jewel case 125 x 142 mm
var defaultBoxRatio = 388 / 277;
// (Build 480) Every ratio is held to 0.5 - 2.0, so a bad value can't make a
// box huge or a sliver.
function clampRatio(r) { r = Number(r); return isFinite(r) && r > 0 ? Math.max(0.5, Math.min(2.0, r)) : defaultBoxRatio; }
function boxRatio(shortName) {
    var k = String(shortName || "").trim().toLowerCase();
    if (k === "") return clampRatio(defaultBoxRatio);
    if (boxRatios[k] !== undefined) return clampRatio(boxRatios[k]);
    var squashed = k.replace(/[\s\-_.]/g, "");
    return clampRatio(boxRatios[squashed] !== undefined ? boxRatios[squashed] : defaultBoxRatio);
}
