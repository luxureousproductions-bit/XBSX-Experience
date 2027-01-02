// gameOS theme
// Copyright (C) 2018-2020 Seth Powell 
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by the
// Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <http://www.gnu.org/licenses/>.

// This file contains some helper scripts for formatting data


// For multiplayer games, show the player count as '1-N'
function formatPlayers(playerCount) {
    if (playerCount === 1)
        return playerCount

    return "1-" + playerCount;
}


// Show dates in Y-M-D format
function formatDate(date) {
    return Qt.formatDate(date, "yyyy-MM-dd");
}


// Show last played time as text. Based on the code of the default Pegasus theme.
// Note to self: I should probably move this into the API.
function formatLastPlayed(lastPlayed) {
    if (isNaN(lastPlayed))
        return "never";

    var now = new Date();

    var elapsedHours = (now.getTime() - lastPlayed.getTime()) / 1000 / 60 / 60;
    if (elapsedHours < 24 && now.getDate() === lastPlayed.getDate())
        return "today";

    var elapsedDays = Math.round(elapsedHours / 24);
    if (elapsedDays <= 1)
        return "yesterday";

    return elapsedDays + " days ago"
}


// Display the play time (provided in seconds) with text.
// Based on the code of the default Pegasus theme.
// Note to self: I should probably move this into the API.
function formatPlayTime(playTime) {
    var minutes = Math.ceil(playTime / 60)
    if (minutes <= 90)
        return Math.round(minutes) + " minutes";

    return parseFloat((minutes / 60).toFixed(1)) + " hours"
}

// Process the platform name to make it friendly for the logo
// Unfortunately necessary for LaunchBox
function processPlatformName(platform) {
  // Asset files are lowercase. Windows and Android ignore case in file names;
  // Linux doesn't, so a shortname like "SNES" found no logo there.
  platform = String(platform || "").toLowerCase();
  switch (platform) {
    case "panasonic 3do":
      return "3do";
      break;
    case "3do interactive multiplayer":
      return "3do";
      break;
    case "amstrad cpc":
      return "amstradcpc";
      break;
    case "apple ii":
      return "apple2";
      break;
    case "atari 800":
      return "atari800";
      break;
    case "atari 2600":
      return "atari2600";
      break;
    case "atari 5200":
      return "atari5200";
      break;
    case "atari 7800":
      return "atari7800";
      break;
    case "atari jaguar":
      return "atarijaguar";
      break;
    case "atari jaguar cd":
      return "atarijaguarcd";
      break;
    case "atari lynx":
      return "atarilynx";
      break;
    case "atari st":
      return "atarist";
      break;
    case "commodore 64":
      return "c64";
      break;
    case "tandy trs-80":
      return "coco";
      break;
    case "commodore amiga":
      return "amiga";
      break;
    case "sega dreamcast":
      return "dreamcast";
      break;
    case "final burn alpha":
      return "fba";
      break;
    case "sega game gear":
      return "gamegear";
      break;
    case "nintendo game boy":
      return "gb";
      break;
    case "nintendo game boy advance":
      return "gba";
      break;
    case "nintendo game boy color":
      return "gbc";
      break;
    case "nintendo gamecube":
      return "gc";
      break;
    case "sega genesis":
      return "genesis";
      break;
    case "mattel intellivision":
      return "intellivision";
      break;
    case "sammy atomiswave":
      return "atomiswave";
      break;
    case "sega master system":
      return "mastersystem";
      break;
    case "sega mega drive":
      return "megadrive";
      break;
    case "microsoft msx":
      return "msx";
      break;
    case "nintendo 64":
      return "n64";
      break;
    case "nintendo ds":
      return "nds";
      break;
    case "snk neo geo aes":
      return "neogeo";
      break;
    case "snk neo geo mvs":
      return "neogeo";
      break;
    case "snk neo geo cd":
      return "neogeocd";
      break;
    case "nintendo entertainment system":
      return "nes";
      break;
    case "snk neo geo pocket":
      return "ngp";
      break;
    case "snk neo geo pocket color":
      return "ngpc";
      break;
    case "sega cd":
      return "segacd";
      break;
    case "nec turbografx-16":
      return "turbografx16";
      break;
    case "sony psp":
      return "psp";
      break;
    case "sony playstation":
      return "psx";
      break;
    case "sony playstation 2":
      return "ps2";
      break;
    case "sony playstation 3":
      return "ps3";
      break;
    case "sony playstation vita":
      return "psvita";
      break;
    case "sega saturn":
      return "saturn";
      break;
    case "sega 32x":
      return "sega32x";
      break;
    case "super nintendo entertainment system":
      return "snes";
      break;
    case "nintendo wii":
      return "wii";
      break;
    case "nintendo wii u":
      return "wiiu";
      break;
    case "nintendo 3ds":
      return "3ds";
      break;
    case "microsoft xbox":
      return "xbox";
      break;
    case "microsoft xbox 360":
      return "xbox360";
      break;
    case "nintendo switch":
      return "switch";
      break;
    case "nintendo switch 2":      // (build 420)
      return "switch2";
      break;
    default:
      return platform;
  }
}

// ── System metadata for sorting the showcase system tiles ──────────────────
// Keyed by the normalized short name (the output of processPlatformName, i.e.
// the same key used for the logo/background filenames). Unknown systems fall
// back to year 9999 / maker "zzz" so they sort to the end without breaking
// anything — just add a line here when you add a new system.
var systemData = {
  // Nintendo
  "nes":          { year: 1983, maker: "Nintendo" },
  "snes":         { year: 1990, maker: "Nintendo" },
  "n64":          { year: 1996, maker: "Nintendo" },
  "gc":           { year: 2001, maker: "Nintendo" },
  "wii":          { year: 2006, maker: "Nintendo" },
  "wiiu":         { year: 2012, maker: "Nintendo" },
  "switch":       { year: 2017, maker: "Nintendo" },
  "switch2":      { year: 2025, maker: "Nintendo" },   // (build 420)
  "gb":           { year: 1989, maker: "Nintendo" },
  "gbc":          { year: 1998, maker: "Nintendo" },
  "gba":          { year: 2001, maker: "Nintendo" },
  "nds":          { year: 2004, maker: "Nintendo" },
  "3ds":          { year: 2011, maker: "Nintendo" },
  "virtualboy":   { year: 1995, maker: "Nintendo" },
  // Sega
  "sg1000":       { year: 1983, maker: "Sega" },
  "mastersystem": { year: 1985, maker: "Sega" },
  "genesis":      { year: 1988, maker: "Sega" },
  "megadrive":    { year: 1988, maker: "Sega" },
  "segacd":       { year: 1991, maker: "Sega" },
  "sega32x":      { year: 1994, maker: "Sega" },
  "saturn":       { year: 1994, maker: "Sega" },
  "dreamcast":    { year: 1998, maker: "Sega" },
  "gamegear":     { year: 1990, maker: "Sega" },
  // Sony
  "psx":          { year: 1994, maker: "Sony" },
  "ps2":          { year: 2000, maker: "Sony" },
  "ps3":          { year: 2006, maker: "Sony" },
  "psp":          { year: 2004, maker: "Sony" },
  "psvita":         { year: 2011, maker: "Sony" },
  "ps4":          { year: 2013, maker: "Sony" },        // (build 420)
  // Microsoft
  "xbox":         { year: 2001, maker: "Microsoft" },
  "xbox360":      { year: 2005, maker: "Microsoft" },
  "xboxone":      { year: 2013, maker: "Microsoft" },   // (build 420)
  "xboxseries":   { year: 2020, maker: "Microsoft" },   // (build 420)
  "msx":          { year: 1983, maker: "Microsoft" },
  // Atari
  "atari2600":    { year: 1977, maker: "Atari" },
  "atari5200":    { year: 1982, maker: "Atari" },
  "atari7800":    { year: 1986, maker: "Atari" },
  "atari800":     { year: 1979, maker: "Atari" },
  "atarist":      { year: 1985, maker: "Atari" },
  "atarilynx":    { year: 1989, maker: "Atari" },
  "atarijaguar":  { year: 1993, maker: "Atari" },
  "atarijaguarcd":{ year: 1995, maker: "Atari" },
  // SNK
  "neogeo":       { year: 1990, maker: "SNK" },
  "neogeocd":     { year: 1994, maker: "SNK" },
  "ngp":          { year: 1998, maker: "SNK" },
  "ngpc":         { year: 1999, maker: "SNK" },
  // NEC
  "turbografx16": { year: 1987, maker: "NEC" },
  "pcengine":     { year: 1987, maker: "NEC" },
  "pcenginecd":   { year: 1988, maker: "NEC" },
  "supergrafx":   { year: 1989, maker: "NEC" },
  // Commodore
  "c64":          { year: 1982, maker: "Commodore" },
  "amiga":        { year: 1985, maker: "Commodore" },
  "vic20":        { year: 1980, maker: "Commodore" },
  // Others
  "3do":          { year: 1993, maker: "Panasonic" },
  "intellivision":{ year: 1979, maker: "Mattel" },
  "colecovision": { year: 1982, maker: "Coleco" },
  "amstradcpc":   { year: 1984, maker: "Amstrad" },
  "apple2":       { year: 1977, maker: "Apple" },
  "coco":         { year: 1980, maker: "Tandy" },
  "atomiswave":   { year: 2003, maker: "Sammy" },
  "wonderswan":   { year: 1999, maker: "Bandai" },
  "wonderswancolor":{ year: 2000, maker: "Bandai" },
  "fba":          { year: 1985, maker: "Arcade" },
  "arcade":       { year: 1980, maker: "Arcade" },
  "mame":         { year: 1980, maker: "Arcade" },
  // PC (build 420): PC and Windows as the IBM PC's year, Steam its own
  "pc":           { year: 1981, maker: "PC" },
  "steam":        { year: 2003, maker: "PC" }
};

// (Build 420) Other short names for the systems above, the ones the system
// badges already answer to (Global/sysbadges.js), so a collection named with
// any of them sorts with its system and maker, not at the end.
var systemAliases = {
  "nswitch2": "switch2", "ns2": "switch2",
  "nswitch": "switch", "ns": "switch",
  "famicom": "nes", "fc": "nes",
  "sfc": "snes", "superfamicom": "snes", "snes_widescreen": "snes",
  "nintendo64": "n64",
  "gamecube": "gc", "ngc": "gc",
  "gameboy": "gb", "gameboycolor": "gbc", "gameboyadvance": "gba",
  "ds": "nds", "n3ds": "3ds", "vb": "virtualboy",
  "sms": "mastersystem", "md": "megadrive", "megadrivejp": "megadrive",
  "megacd": "segacd", "scd": "segacd", "32x": "sega32x",
  "ss": "saturn", "segasaturn": "saturn", "dc": "dreamcast", "gg": "gamegear",
  "ps1": "psx", "playstation": "psx", "ps": "psx",
  "playstation2": "ps2", "playstation3": "ps3", "playstation4": "ps4",
  "vita": "psvita", "psv": "psvita",
  "x360": "xbox360", "xone": "xboxone",
  "xboxseriesx": "xboxseries", "xboxseriess": "xboxseries", "xboxseriesxs": "xboxseries",
  "xsx": "xboxseries", "xss": "xboxseries",
  "2600": "atari2600", "lynx": "atarilynx", "jaguar": "atarijaguar",
  "ng": "neogeo", "neogeopocket": "ngp", "neogeopocketcolor": "ngpc",
  "pce": "pcengine", "tg16": "turbografx16", "turbografx": "turbografx16", "tg-cd": "pcenginecd",
  "wswan": "wonderswan", "ws": "wonderswan", "wswanc": "wonderswancolor", "wsc": "wonderswancolor",
  "fbneo": "arcade", "cps": "arcade", "cps1": "arcade", "cps2": "arcade", "cps3": "arcade", "naomi": "arcade",
  "windows": "pc", "win": "pc"
};
function systemInfo(shortName) {
  var k = processPlatformName(shortName);
  return systemData[k] || systemData[systemAliases[k]] || null;
}

function systemYear(shortName) {
  var d = systemInfo(shortName);
  return d ? d.year : 9999;
}

function systemMaker(shortName) {
  var d = systemInfo(shortName);
  return d ? d.maker : "zzz";
}

function processButtonArt(button) {
  var buttonModel;
  switch (button) {
    case "accept":
      buttonModel = api.keys.accept;
      break;
    case "cancel":
      buttonModel = api.keys.cancel;
      break;
    case "filters":
      buttonModel = api.keys.filters;
      break;
    case "details":
      buttonModel = api.keys.details;
      break;
    case "nextPage":
      buttonModel = api.keys.nextPage;
      break;
    case "prevPage":
      buttonModel = api.keys.prevPage;
      break;
    case "pageUp":
      buttonModel = api.keys.pageUp;
      break;
      case "pageDown":
        buttonModel = api.keys.pageDown;
        break;
    case "menu":   // Start (controller/11.png)
      buttonModel = api.keys.menu;
      break;
    default:
      buttonModel = api.keys.accept;
  }

  // `i < length`: see the same function in Global/ButtonHelpBar.qml.
  for (var i = 0; i < buttonModel.length; i++) {
    if (buttonModel[i].name().includes("Gamepad")) {
      var buttonValue = buttonModel[i].key.toString(16)
      // Last hex digit of the gamepad key = button index (A 0 ... Select a,
      // Start b); the glyph files are named in decimal (10.png, 11.png)
      return String(parseInt(buttonValue.substring(buttonValue.length-1, buttonValue.length), 16));
    }
  }
  // Unbound (keyboard-only): the default controller glyph.
  var fallback = { accept: "0", cancel: "1", details: "2", filters: "3",
                   prevPage: "4", nextPage: "5", pageUp: "6", pageDown: "7", menu: "11" };
  return fallback[button] || "0";
}

function steamAppID (gameData) {
  var str = gameData.assets.boxFront.split("header");
  return str[0];
}

function steamBoxArt(gameData) {
  return steamAppID(gameData) + '/library_600x900_2x.jpg';
}

function steamLogo(gameData) {
  return steamAppID(gameData) + "/logo.png"
}

function steamHero(gameData) {
  return steamAppID(gameData) + "/library_hero.jpg"
}

// Just use boxFront?
function steamHeader(gameData) {
  return steamAppID(gameData) + "/header.jpg"
}

function is3dPath(path) {
  if (!path) return false;
  var p = path.toLowerCase();
  return p.includes("box3d") || p.includes("box_3d") || p.includes("3dbox");
}

// Pegasus X (build 2124+) lists a game's 3D box renders in extra.box3d
// (file:/// URLs), decided from folder/file names in any spelling. Stock
// Pegasus doesn't, so the file-name test above stays as the fallback.
function urlKey(u) {
  var s = String(u || "");
  if (s.indexOf("file://") === 0) s = s.substring(7);
  try { s = decodeURIComponent(s); } catch (e) {}
  return s;
}
function box3dList(game) {
  var l = (game && game.extra) ? game.extra.box3d : null;
  if (!l) return [];
  return (typeof l === "string") ? [l] : l;
}
function is3dFor(game, path) {
  if (!path) return false;
  var l = box3dList(game);
  if (l.length) {
    var k = urlKey(path);
    for (var i = 0; i < l.length; i++) if (urlKey(l[i]) === k) return true;
  }
  return is3dPath(String(path));
}

function get3dBoxArt(data) {
  if (data != null) {
    var px = box3dList(data);
    if (px.length) return px[0];             // Pegasus X: known 3D box
    // In Pegasus, box3d and box2dFront are NOT separate QML properties — both are stored in
    // the single BOX_FRONT slot. boxFrontList holds ALL box images for this game.
    // Scan the list for the first entry whose file path identifies it as 3D box art
    // (same logic MediaItem.qml already uses for the "3D Box" label).
    var list = data.assets.boxFrontList;
    if (list) {
      for (var i = 0; i < list.length; i++) {
        if (is3dFor(data, list[i])) return list[i];
      }
    }
    // No 3D art found in the list.
    if (is3dFor(data, data.assets.boxFront)) return data.assets.boxFront;
  }
  return "";
}

// ── /images/ art is a mix image (build 513) ─────────────────────────────
// Skraper / ES-style setups keep mix images in an images/ folder; Pegasus
// hands them over as box front (a gamelist.xml <image>, or metadata's
// assets.box_front), where they used to win over real covers. An entry
// whose OWN folder is "images" (any case) counts as a mix image; a library
// merely stored under some "Images" folder higher up doesn't.
function isImagesPath(url) {
  var p = urlKey(url).replace(/\\/g, "/");
  return /\/images\/[^\/]+$/i.test(p);
}
function isMixPath(url) {
  var p = String(url || "").toLowerCase();
  return p.includes("miximage") || p.includes("mix_image") || isImagesPath(url);
}
// The 2D box front: the first box front that's neither 3D nor a mix image;
// only when there's no other box art, an /images/ one.
function box2dFront(data) {
  if (data == null) return "";
  var a = data.assets;
  if (a.boxFront && a.boxFront.includes("/header.jpg")) return steamBoxArt(data);
  var list = a.boxFrontList && a.boxFrontList.length ? a.boxFrontList : (a.boxFront ? [a.boxFront] : []);
  var i;
  for (i = 0; i < list.length; i++) if (list[i] && !is3dFor(data, list[i]) && !isMixPath(list[i])) return list[i];
  for (i = 0; i < list.length; i++) if (list[i] && !is3dFor(data, list[i]) && isImagesPath(list[i])) return list[i];
  return "";
}

function getMiximage(data) {
  if (data != null) {
    // In Pegasus Frontend, steamgrid/miximage images are stored as UI_STEAMGRID,
    // exposed in QML as data.assets.steam / data.assets.steamList.
    // Folder names 'steam', 'steamgrid', and 'grid' all map to this slot.
    // Skyscraper outputs these in a 'steamgrid' folder; some setups use 'miximage'.
    if (data.assets.steamList) {
      // Prefer any entry whose file path specifically identifies it as a miximage.
      for (var i = 0; i < data.assets.steamList.length; i++) {
        var p = data.assets.steamList[i].toLowerCase();
        if (p.includes("miximage") || p.includes("mix_image"))
          return data.assets.steamList[i];
      }
      // Fall back to the first steamgrid/steam entry.
      if (data.assets.steam) return data.assets.steam;
    }
    // Also scan boxFrontList for paths that look like miximage
    // (some scrapers file miximage under the box front slot), then for
    // /images/ entries (build 513).
    if (data.assets.boxFrontList) {
      for (var j = 0; j < data.assets.boxFrontList.length; j++) {
        var bp = data.assets.boxFrontList[j].toLowerCase();
        if (bp.includes("miximage") || bp.includes("mix_image"))
          return data.assets.boxFrontList[j];
      }
      for (var k = 0; k < data.assets.boxFrontList.length; k++)
        if (isImagesPath(data.assets.boxFrontList[k])) return data.assets.boxFrontList[k];
    }
  }
  return "";
}

function boxArt(data, style) {
  if (style === undefined) style = "2D";
  if (data != null) {
    if (style === "3D") {
      var art3d = get3dBoxArt(data);
      if (art3d) return art3d;
      // No 3D art found — fall through to 2D
    } else if (style === "Miximage") {
      var mix = getMiximage(data);
      if (mix) return mix;
      // No miximage found: 2D, then 3D (build 513)
      var m2d = box2dFront(data);
      if (m2d) return m2d;
      var m3d = get3dBoxArt(data);
      if (m3d) return m3d;
    }
    // "2D" (default) or fallback from 3D/Miximage. (Build 513: the 2D front
    // skips /images/ mix images unless they're the only box art.)
    var b2d = box2dFront(data);
    if (b2d) return b2d;
    if (data.assets.boxFront)
      return data.assets.boxFront;
    if (data.assets.boxBack)
      return data.assets.boxBack;
    if (data.assets.poster)
      return data.assets.poster;
    if (data.assets.banner)
      return data.assets.banner;
    if (data.assets.tile)
      return data.assets.tile;
    if (data.assets.cartridge)
      return data.assets.cartridge;
    var mix = getMiximage(data);
    if (mix)
      return mix;
    if (data.assets.logo)
      return data.assets.logo;
  }
  return "";
}

function logo(data) {
  if (data != null) {
    if (data.assets.boxFront && data.assets.boxFront.includes("/header.jpg")) 
      return steamLogo(data);
    else {
      if (data.assets.logo != "")
        return data.assets.logo;
    }
  }
  return "";
}

function fanArt(data) {
  if (data != null) {
    if (data.assets.boxFront && data.assets.boxFront.includes("/header.jpg")) 
      return steamHero(data);
    else {
      if (data.assets.background != "")
        return data.assets.background;
      else if (data.assets.screenshots[0])
        return data.assets.screenshots[0];
    }
  }
  return "";
}

// Place Steam collections at the beginning of the list
function reorderCollection(model) {
  for(var i=0; i<model.count; i++) {
    if (model.get(i).name == "Steam") {
      model.move(i,0);
      return model;
    }
  }
  return model;
}

// Shuffle function
function shuffle(model){
  var currentIndex = model.count, temporaryValue, randomIndex;

  // While there remain elements to shuffle...
  while (0 !== currentIndex) {
      // Pick a remaining element...
      randomIndex = Math.floor(Math.random() * currentIndex)
      currentIndex -= 1
      // And swap it with the current element.
      // the dictionaries maintain their reference so a copy should be made
      // https://stackoverflow.com/a/36645492/6622587
      temporaryValue = JSON.parse(JSON.stringify(model.get(currentIndex)))
      model.set(currentIndex, model.get(randomIndex))
      model.set(randomIndex, temporaryValue);
  }
  
  return model;
}

// ── Home's Publisher and Developer rows: name groups (build 453) ──────
// "Nintendo", "Nintendo EAD" and "Nintendo Co., Ltd." are one group. A
// name's key is worked out once per distinct name (cached), never per game.
const HG_DROP = new Set(["inc","co","corp","corporation","company","ltd","limited","llc","plc","gmbh","kk",
  "entertainment","studio","studios","games","interactive","software","soft","publishing","productions",
  "digital","media","of","america","europe","usa","japan","ead","epd","spd","rd"]);
const HG_ALIAS = { "ea": ["electronic", "arts"], "sce": ["sony"], "scea": ["sony"], "scee": ["sony"], "sie": ["sony"] };
// First words too common to tell companies apart: these bucket by two.
const HG_GENERIC = new Set(["electronic","data","game","super","team","big","little","new","next","first",
  "red","blue","black","white","green","golden","digital","art","pixel","mega","bit"]);

// The first name of a field ("A; B", "A / B", "A | B": A).
function homeFirstName(v) {
  if (!v) return "";
  return String(v).split(/[;|\/]/)[0].trim();
}
// A name's key: lower case, no . or ', no (…) text, punctuation as spaces,
// no leading "the", the company words after the first word dropped, and
// the aliases (EA, SCE…) spelled out.
function homeGroupKey(name) {
  let s = String(name).toLowerCase().replace(/[.'\u2019]/g, "").replace(/\([^)]*\)/g, " ");
  s = s.replace(/[^0-9a-z\u00c0-\uffff]+/g, " ").trim();
  if (s === "") return "";
  let w = s.split(" ");
  if (w.length > 1 && w[0] === "the") w.shift();
  if (HG_ALIAS[w[0]]) w = HG_ALIAS[w[0]].concat(w.slice(1));
  const out = [w[0]];
  for (let i = 1; i < w.length; i++) if (!HG_DROP.has(w[i])) out.push(w[i]);
  return out.join(" ");
}
function homeBucketOf(key) {
  const w = key.split(" ");
  return (w.length > 1 && HG_GENERIC.has(w[0])) ? w[0] + " " + w[1] : w[0];
}

// ── Home's Genre row: a main genre with its sub-genres (build 454) ─────
// "Action / Platformer" counts as Action; "Platformer" and "Platform" are
// one genre. Worked out once per distinct genre string (cached).
const HG_GENRE_SYN = {
  "platformer": "platform", "platformers": "platform",
  "rpg": "role-playing", "role playing": "role-playing", "role playing game": "role-playing",
  "role-playing game": "role-playing", "role-playing games": "role-playing",
  "shmup": "shoot 'em up", "shoot em up": "shoot 'em up", "shoot-em-up": "shoot 'em up", "shoot-'em-up": "shoot 'em up", "shootem up": "shoot 'em up",
  "beat em up": "beat 'em up", "beat-em-up": "beat 'em up", "beat-'em-up": "beat 'em up",
  "sport": "sports", "driving": "racing", "shooting": "shooter", "simulator": "simulation", "fighter": "fighting"
};
// One main genre's key: lower case, trimmed, curly quotes as ', spaces
// collapsed, synonyms spelled one way. Application and Emulator: "".
function homeGenreKey(main) {
  let k = String(main).toLowerCase().replace(/[\u2018\u2019`]/g, "'").replace(/\s+/g, " ").trim();
  const sq = k.replace(/['-]/g, " ").replace(/\s+/g, " ").trim();      // "shoot'em-up" -> "shoot em up"
  if (HG_GENRE_SYN[k] !== undefined) k = HG_GENRE_SYN[k];
  else if (HG_GENRE_SYN[sq] !== undefined) k = HG_GENRE_SYN[sq];
  if (k === "application" || k === "emulator") return "";
  return k;
}
// A genre string ("Action / Platformer, Puzzle") as its main genres, each
// once: [{ key, main }] (main: the original spelling of the main part).
function homeGenreMains(str) {
  const out = [], seen = {};
  String(str).split(/[,;]/).forEach(part => {
    const main = part.split(/\/| - |:/)[0].trim();
    if (main === "") return;
    const key = homeGenreKey(main);
    if (key === "" || seen[key]) return;
    seen[key] = true;
    out.push({ key: key, main: main });
  });
  return out;
}

// ONE pass over api.allGames for the given fields ("publisher",
// "developer"): each field's groups, as
//   { groups: [{ key, title, rows }], root: { memberKey: groupKey }, byKey: { groupKey: group } }
// rows are api.allGames row numbers. Inside a bucket (the key's first word,
// or two when that word is generic) a longer key joins a shorter one it
// starts with ("ubisoft montreal" joins "ubisoft"); a one-word key only
// takes others in when 3+ games carry it as their whole name, so
// "David Games" never swallows every David. The title is the group's most
// common original spelling. A field no game uses is skipped.
function homeGroups(fields) {
  const t0 = Date.now();
  const all = api.allGames, n = all.count;
  // Per game only a Map lookup and a push: each distinct raw value
  // (publisher, developer or genre string) keeps its own row list, and the
  // keys, spellings and counts are worked out once per value afterwards.
  const fieldOn = { publisher: fields.indexOf("publisher") >= 0, developer: fields.indexOf("developer") >= 0, genre: fields.indexOf("genre") >= 0 };
  const pubVals = new Map(), devVals = new Map(), genVals = new Map();
  function addTo(m, raw, i) { let r = m.get(raw); if (r === undefined) { r = []; m.set(raw, r); } r.push(i); }
  for (let i = 0; i < n; i++) {
    const g = all.get(i);
    if (!g) continue;
    if (fieldOn.publisher) { const v = g.publisher; if (v) addTo(pubVals, v, i); }
    if (fieldOn.developer) { const v = g.developer; if (v) addTo(devVals, v, i); }
    if (fieldOn.genre)     { const v = g.genre;     if (v) addTo(genVals, v, i); }
  }
  const per = {};
  fields.forEach(f => { per[f] = { rows: {}, lent: {}, spell: {}, used: false }; });
  const nameKeys = new Map();            // a first name -> its key (publisher and developer share the rules)
  function fold(f, vals) {
    const P = per[f];
    vals.forEach((rows, raw) => {
      const mains = [];
      if (f === "genre") homeGenreMains(raw).forEach(m => mains.push(m));
      else {
        const nm = homeFirstName(raw);
        if (nm === "") return;
        let k = nameKeys.get(nm);
        if (k === undefined) { k = homeGroupKey(nm); nameKeys.set(nm, k); }
        if (k !== "") mains.push({ key: k, main: nm });
      }
      for (let mi = 0; mi < mains.length; mi++) {
        const k = mains[mi].key, nm = mains[mi].main;
        P.used = true;
        // The first value for a key lends its own list (no copy); a second
        // one starts the key's own list.
        const cur = P.rows[k];
        if (cur === undefined) { P.rows[k] = rows; P.lent[k] = true; }
        else {
          const dst = P.lent[k] ? (P.rows[k] = cur.slice()) : cur;
          P.lent[k] = false;
          for (let j = 0; j < rows.length; j++) dst.push(rows[j]);
        }
        const sp = P.spell[k] || (P.spell[k] = {});
        sp[nm] = (sp[nm] || 0) + rows.length;
      }
    });
  }
  if (fieldOn.publisher) fold("publisher", pubVals);
  if (fieldOn.developer) fold("developer", devVals);
  if (fieldOn.genre)     fold("genre", genVals);
  const out = { ms: 0, games: n, groups: 0 };
  fields.forEach(f => {
    const P = per[f];
    const res = { groups: [], root: {}, byKey: {} };
    out[f] = res;
    if (!P.used) return;
    // A key joins its longest shorter key that starts it, word by word, in
    // the same bucket (looked up directly: no key-against-key loop, which
    // was quadratic in big buckets like "indie 1", "indie 2"…).
    const keys = Object.keys(P.rows).sort((x, y) => x.length - y.length);
    const parent = {};
    // Genre: a hyphen key whose first part is a genre too joins it
    // ("action-adventure" joins "action"). One loop over the keys.
    if (f === "genre") for (let i = 0; i < keys.length; i++) {
      const k = keys[i], h = k.indexOf("-"), first = h > 0 ? homeGenreKey(k.substring(0, h)) : "";   // "rpg-adventure" joins "role-playing"
      parent[k] = (first !== "" && first !== k && P.rows[first]) ? first : k;
    }
    else for (let i = 0; i < keys.length; i++) {
      const k = keys[i], w = k.split(" "), b = homeBucketOf(k);
      let best = null;
      for (let m = w.length - 1; m >= 1 && !best; m--) {
        const s2 = w.slice(0, m).join(" ");
        if (!P.rows[s2] || homeBucketOf(s2) !== b) continue;
        if (m === 1 && P.rows[s2].length < 3) continue;           // a one-word key needs 3+ games
        best = s2;
      }
      parent[k] = best ? (parent[best] || best) : k;
    }
    const groups = {};
    for (let i = 0; i < keys.length; i++) {
      const k = keys[i], r = parent[k];
      res.root[k] = r;
      const rk = P.rows[k];
      let G = groups[r];
      // A key on its own (most of them): its list as it is, no copy.
      if (!G && r === k) { G = groups[r] = { key: r, rows: rk, spell: {}, has: null, own: false }; }
      else {
        if (!G) G = groups[r] = { key: r, rows: [], spell: {}, has: null, own: true };
        if (!G.own) { G.rows = G.rows.slice(); G.own = true; }
      }
      if (G.rows === rk) { /* the key's own list */ }
      else if (r !== k || G.has) {
        // A joined key: a game in both counts once.
        if (!G.has) { G.has = {}; for (let j = 0; j < G.rows.length; j++) G.has[G.rows[j]] = true; }
        for (let j = 0; j < rk.length; j++) if (!G.has[rk[j]]) { G.has[rk[j]] = true; G.rows.push(rk[j]); }
      } else for (let j = 0; j < rk.length; j++) G.rows.push(rk[j]);
      const sp = P.spell[k];
      for (const nm in sp) G.spell[nm] = (G.spell[nm] || 0) + sp[nm];
    }
    Object.keys(groups).forEach(r => {
      const G = groups[r];
      let title = "", best = -1;
      // Ties: the spelling that reads as the key, else the shorter.
      for (const nm in G.spell) {
        const c = G.spell[nm];
        if (c > best || (c === best && (nm.toLowerCase() === r) > (title.toLowerCase() === r))
            || (c === best && (nm.toLowerCase() === r) === (title.toLowerCase() === r) && nm.length < title.length)) { best = c; title = nm; }
      }
      const grp = { key: r, title: title, rows: G.rows };
      res.groups.push(grp);
      res.byKey[r] = grp;
    });
    out.groups += res.groups.length;
  });
  out.ms = Date.now() - t0;
  return out;
}
// A saved key or an old saved name: the group it belongs to now, or "".
// (genre: true reads it with the genre rules.)
function homeGroupOf(res, saved, genre) {
  if (!res || !saved) return "";
  if (res.byKey[saved]) return saved;
  const k = genre ? homeGenreKey(String(saved).split(/[\/:]| - /)[0]) : homeGroupKey(saved);
  return res.root[k] || "";
}

// Escapes a string for literal use in a RegExp. Genre and publisher names carry
// characters that are regex syntax — "Role-Playing (RPG)" as a raw pattern
// becomes a capture group and matches nothing, which is why some rows came up
// empty.
function escapeRegExp(str) {
  return String(str).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function shuffleArray(array) {
  var currentIndex = array.length, temporaryValue, randomIndex;

  // While there remain elements to shuffle...
  while (0 !== currentIndex) {

      // Pick a remaining element...
      randomIndex = Math.floor(Math.random() * currentIndex);
      currentIndex -= 1;

      // And swap it with the current element.
      temporaryValue = array[currentIndex];
      array[currentIndex] = array[randomIndex];
      array[randomIndex] = temporaryValue;
  }

  return array;
}

function returnRandom(array) {
  return array[Math.floor(Math.random() * array.length)];
}


// True for any common video file, any capitals (.MP4, .mkv and .avi are usual on PC).
function isVideoFile(path) {
  return /\.(mp4|webm|mkv|avi|mov|m4v|wmv|flv|mpe?g|ogv)$/i.test(String(path || ""));
}
