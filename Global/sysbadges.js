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
//   ea    - the EA Play look: a white roundel with a short black mark, then
//           the name in white, no plate. mark / name.
//   spine - the Xbox 360 look: a case spine down the tile's left edge, in the
//           console's colour, with a sphere and the name turned up the spine.
//           name, color, ink (the name's colour), edge (the thin light edge).
//
// A system not listed gets the Gold look with its shortName in capitals.
.pragma library

var table = {};
function add(keys, badge) { for (var i = 0; i < keys.length; i++) table[keys[i]] = badge; }

// 1. X|S look (two letters)
add(["gb", "gameboy"],                                  { f: "xs", a: "G", b: "B" });
add(["gamegear", "gg"],                                 { f: "xs", a: "G", b: "G" });
add(["nds", "ds"],                                      { f: "xs", a: "D", b: "S" });
add(["psx", "ps1", "playstation", "ps"],                { f: "xs", a: "P", b: "S" });
add(["genesis", "megadrive", "megadrivejp", "md"],      { f: "xs", a: "M", b: "D" });
add(["neogeo", "neogeocd", "ng"],                       { f: "xs", a: "N", b: "G" });
add(["wonderswan", "wonderswancolor", "wswan", "wswanc", "ws", "wsc"], { f: "xs", a: "W", b: "S" });
add(["pc", "windows", "win", "steam"],                  { f: "xs", a: "P", b: "C" });

// 2. Gold look (one word)
add(["nes", "famicom", "fc"],                           { f: "gold", t: "NES" });
add(["snes", "sfc", "superfamicom", "snes_widescreen"], { f: "gold", t: "SNES" });
add(["n64", "nintendo64"],                              { f: "gold", t: "N64" });
add(["3ds", "n3ds"],                                    { f: "gold", t: "3DS" });
add(["psp"],                                            { f: "gold", t: "PSP" });
add(["32x", "sega32x"],                                 { f: "gold", t: "32X" });
add(["lynx", "atarilynx"],                              { f: "gold", t: "LYNX" });
add(["jaguar", "atarijaguar", "atarijaguarcd"],         { f: "gold", t: "JAGUAR" });
add(["atari2600", "2600"],                              { f: "gold", t: "2600" });
add(["arcade", "mame", "fbneo", "fba", "cps", "cps1", "cps2", "cps3", "naomi", "atomiswave"], { f: "gold", t: "ARCADE" });

// 3. Game Pass look (two stacked words)
add(["gbc", "gameboycolor"],                            { f: "pass", t: "GAME BOY", t2: "COLOR" });
add(["psvita", "vita", "psv"],                          { f: "pass", t: "PS", t2: "VITA" });
add(["ngp", "ngpc", "neogeopocket", "neogeopocketcolor"], { f: "pass", t: "NEO GEO", t2: "POCKET" });
add(["segacd", "megacd", "scd"],                        { f: "pass", t: "SEGA", t2: "CD" });
add(["mastersystem", "sms"],                            { f: "pass", t: "MASTER", t2: "SYSTEM" });
add(["pcengine", "pce", "tg16", "turbografx16", "turbografx", "pcenginecd", "tg-cd"], { f: "pass", t: "PC", t2: "ENGINE" });
add(["virtualboy", "vb"],                               { f: "pass", t: "VIRTUAL", t2: "BOY" });

// 4. EA Play look (family mark + name)
add(["gba", "gameboyadvance"],                          { f: "ea", mark: "GB", name: "Advance" });
add(["ps2", "playstation2"],                            { f: "ea", mark: "PS", name: "PlayStation 2" });
add(["ps3", "playstation3"],                            { f: "ea", mark: "PS", name: "PlayStation 3" });
add(["dreamcast", "dc"],                                { f: "ea", mark: "DC", name: "Dreamcast" });
add(["saturn", "ss", "segasaturn"],                     { f: "ea", mark: "SS", name: "Saturn" });

// 5. Xbox 360 look (case spine)
add(["xbox"],                                           { f: "spine", name: "XBOX",     color: "#1d5b1d", ink: "#ffffff", edge: "#4f9a4f" });
add(["xbox360", "x360"],                                { f: "spine", name: "XBOX 360", color: "#8cc63f", ink: "#ffffff", edge: "#c8ec8e" });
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
