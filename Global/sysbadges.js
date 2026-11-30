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
//           pw / ph, its size in pixels.
//
// Build 335: PlayStation systems all EA Play with the PlayStation symbol;
// Game Boy, Game Boy Advance and Dreamcast moved to the Game Pass look.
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
add(["snes", "sfc", "superfamicom", "snes_widescreen"], { f: "gold", t: "SNES" });
add(["n64", "nintendo64"],                              { f: "gold", t: "N64" });
add(["3ds", "n3ds"],                                    { f: "gold", t: "3DS" });
add(["32x", "sega32x"],                                 { f: "gold", t: "32X" });
add(["lynx", "atarilynx"],                              { f: "gold", t: "LYNX" });
add(["jaguar", "atarijaguar", "atarijaguarcd"],         { f: "gold", t: "JAGUAR" });
add(["atari2600", "2600"],                              { f: "gold", t: "2600" });
add(["arcade", "mame", "fbneo", "fba", "cps", "cps1", "cps2", "cps3", "naomi", "atomiswave"], { f: "gold", t: "ARCADE" });

// 3. Game Pass look (two stacked words)
add(["gb", "gameboy"],                                  { f: "pass", t: "GAME BOY" });
add(["gbc", "gameboycolor"],                            { f: "pass", t: "GAME BOY", t2: "COLOR" });
add(["gba", "gameboyadvance"],                          { f: "pass", t: "GAME BOY", t2: "ADVANCE" });
add(["dreamcast", "dc"],                                { f: "pass", t: "DREAMCAST" });
add(["ngp", "ngpc", "neogeopocket", "neogeopocketcolor"], { f: "pass", t: "NEO GEO", t2: "POCKET" });
add(["segacd", "megacd", "scd"],                        { f: "pass", t: "SEGA", t2: "CD" });
add(["mastersystem", "sms"],                            { f: "pass", t: "MASTER", t2: "SYSTEM" });
add(["virtualboy", "vb"],                               { f: "pass", t: "VIRTUAL", t2: "BOY" });
// Android (build 334): app tiles the drawer knows as games or emulators (the
// theme passes "@androidgames" / "@emulators"), and an Android collection.
add(["@androidgames", "android", "androidgames"],       { f: "pass", t: "ANDROID", t2: "GAMES" });
add(["@emulators"],                                     { f: "pass", t: "ANDROID", t2: "EMULATORS" });
add(["@apps"],                                          { f: "pass", t: "APPS" });   // other Android apps (build 339; were the APPS plate)

// 4. EA Play look (family mark + name)
// Every PlayStation system (build 335): the PlayStation symbol in the
// roundel, then the system's own name.
add(["psx", "ps1", "playstation", "ps"],                { f: "ea", mark: "PS", markStyle: "ps",    name: "PSX" });
add(["ps2", "playstation2"],                            { f: "ea", mark: "PS", markStyle: "ps",    name: "PS2" });
add(["ps3", "playstation3"],                            { f: "ea", mark: "PS", markStyle: "ps",    name: "PS3" });
add(["psp"],                                            { f: "ea", mark: "PS", markStyle: "ps",    name: "PSP" });
add(["psvita", "vita", "psv"],                          { f: "ea", mark: "PS", markStyle: "ps",    name: "Vita" });
add(["pcengine", "pce", "tg16", "turbografx16", "turbografx", "pcenginecd", "tg-cd"], { f: "ea", mark: "PC", markStyle: "font", name: "Engine" });
add(["saturn", "ss", "segasaturn"],                     { f: "ea", mark: "SS", markStyle: "glyph", name: "Saturn" });

// 5. Xbox 360 look (case spine)
// The Xbox family (build 334): E's own spine art, img: the file in
// assets/images/sysbadge/spine (the drawn spine is not used for these).
add(["xbox"],                                           { f: "spine", img: "xbox",       pw: 179, ph: 1024 });
add(["xbox360", "x360"],                                { f: "spine", img: "xbox360",    pw: 179, ph: 1024 });
add(["xboxone", "xone"],                                { f: "spine", img: "xboxone",    pw: 112, ph: 640 });
add(["xboxseries", "xboxseriesx", "xboxseriess", "xboxseriesxs", "xsx", "xss"], { f: "spine", img: "xboxseries", pw: 114, ph: 640 });
add(["gc", "gamecube", "ngc"],                          { f: "spine", name: "GAMECUBE", color: "#5b4a9e", ink: "#ffffff", edge: "#9688d0" });
add(["wii"],                                            { f: "spine", name: "Wii",      color: "#e8e8e8", ink: "#3a3a3a", edge: "#ffffff" });
add(["wiiu"],                                           { f: "spine", name: "Wii U",    color: "#0096c8", ink: "#ffffff", edge: "#6cc8e8" });
add(["switch", "nswitch", "ns"],                        { f: "spine", name: "SWITCH",   color: "#e60012", ink: "#ffffff", edge: "#ff7a82" });

// The badge for a shortName (any case; spaces, dashes and dots ignored for
// the lookup, so "Master System", "master-system" and "mastersystem" match).
function badgeFor(shortName) {
    var raw = String(shortName || "").trim();
    if (raw === "") return null;
    var k = raw.toLowerCase();
    if (table[k]) return table[k];
    var squashed = k.replace(/[\s\-_.]/g, "");
    if (table[squashed]) return table[squashed];
    return { f: "gold", t: raw.toUpperCase() };
}
