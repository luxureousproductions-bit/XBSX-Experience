// gameOS theme
// Copyright (C) 2018-2020 Seth Powell 
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <http://www.gnu.org/licenses/>.

import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtGraphicalEffects 1.15   // DropShadow: the rail's focused plate glow
import "../Global"
import "../RetroAchievements"
import "../utils.js" as Utils
import "../buildinfo.js" as BuildInfo
import "../Global/qrcode.js" as QR

FocusScope {
id: root

    // Touch/click blocker — full-screen page shown over the previous screen;
    // absorb pointer input so taps on empty areas can't fall through to it.
    // z:-100 keeps it behind all page content (z>=0) but in front of the
    // screen behind, so the page's own controls receive input first.
    MouseArea {
        anchors.fill: parent
        z: -100
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: mouse.accepted = true
        onWheel: wheel.accepted = true   // the wheel stops here too, not on the screen behind
        onClicked: mouse.accepted = true
        onReleased: mouse.accepted = true
    }

    // ── General ──
    // ═════════════════════════════════════════════════════════════════════
    // The console's Settings: a rail of categories, each a page of panels,
    // each panel a sub page of controls. Every row keeps the setting key it
    // always had (settingName), so saved values carry over; only where a
    // row lives, and what it's called, follows the console.
    // ═════════════════════════════════════════════════════════════════════

    // ── General › Personalization › My color & theme ──
    ListModel {
    id: colorThemeModel
        ListElement {
            settingName: "Color Layout"
            label: "My color"
            setting: "Xbox Green,Ocean Blue,Azure,Cobalt,Purple,Orchid,Magenta,Crimson,Red,Orange,Brown,Steel,Lime,Teal,Sea Teal,Flame,Pink,Graphite,Khaki,Sage,Gray,Custom"
        }
        // (Build 423) System theme under My color, as on the console (P16).
        // (Build 424) The Custom color row is gone: My color's grid has a
        // Custom tile (the Custom accent key and its picker are unchanged).
        ListElement {
            settingName: "Color Background"
            label: "System theme"
            setting: "Dark,Light"
        }
    }
    // ── General › Personalization › Games & apps (tiles) ──
    // (Build 489) A grid page like Home's (tilesCells). The Default layout
    // moved here from Preferences › Library; keys and values unchanged.
    ListModel {
    id: tilesModel
        ListElement { settingName: "Grid Tile size"; label: "Tile size"; setting: "Small,Medium,Large" }
        ListElement { settingName: "Grid Thumbnail"; label: "Layout"; setting: "Square,Tall,Wide" }
        ListElement { settingName: "Grid art"; label: "Tile art"; setting: "Fanart,Screenshot,Boxfront" }
        ListElement { settingName: "Grid Game Logo"; label: "Logo on tile"; setting: "Yes,No" }
        ListElement { settingName: "Systems Tile titles"; label: "Tile titles"; setting: "On focus,Always,Never" }
        ListElement {
            settingName: "Tile Halo"
            label: "Frame glow"
            setting: "Yes,No"
        }
        // (Build 445) Moved here from Home's rows; key, options and saved value unchanged.
        ListElement {
            settingName: "System sort"
            label: "System row order"
            setting: "Alphabetical (A-Z),Alphabetical (Z-A),Release year (oldest),Release year (newest),Manufacturer,Game count (most),Game count (fewest),Default"
        }
    }
    // ── General › Personalization › My background ──
    ListModel {
    id: backgroundModel
        ListElement { settingName: "Home background"; setting: ""; header: true }
        // (Build 425) A colour behind Home (Settings/ColorTileGrid.qml);
        // "Default" leaves Home's background as it was.
        ListElement { settingName: "Home background color"; label: "Solid colors"; setting: ""; action: true }
        ListElement {
            settingName: "Showcase Background Art"
            label: "Fanart background"
            setting: "Yes,No"
        }
        ListElement {
            settingName: "Screenshot Fallback"
            label: "Screenshot fallback"
            setting: "No,Yes"
        }
        ListElement {
            settingName: "Randomize System Tile Fanart"
            label: "Random system fanart"
            setting: "No,Yes"
        }
        ListElement {
            settingName: "Custom Background"
            label: "Custom background"
            setting: "No,Yes"
        }
        ListElement {
            settingName: "Dynamic Background"
            label: "Dynamic background"
            setting: "No,Yes"
        }
        ListElement {
            settingName: "Showcase Background Opacity"
            label: "Background opacity"
            setting: "0.55,0.60,0.65,0.70,0.75,0.80,0.85,0.90,0.95,1.00,0.10,0.15,0.20,0.25,0.30,0.35,0.40,0.45,0.50"
        }
    }

    // ── General › TV & display options ──
    // (Build 428: Text size lives only under Accessibility, as on the console.)
    ListModel {
    id: displayModel
        // (Build 431) Resolution, in place of High quality mode (theme.qml
        // qualityLevel), and Video sharpen, which High quality mode used to
        // switch on with everything else.
        ListElement {
            settingName: "Resolution"
            label: "Resolution"
            setting: "Ultra (4K),High (1080p),Base (720p)"
        }
        ListElement {
            settingName: "Video sharpen"
            label: "Video sharpen"
            setting: "No,Yes"
        }
        // (Build 442) Shown as Guide menu blur; the key stays, so saved values
        // carry over. (Build 467: here from Devices & connections › Apps & App drawer.)
        ListElement {
            settingName: "App drawer blur"
            label: "Guide menu blur"
            setting: "No,Yes"
        }
        ListElement {
            settingName: "Frame counter"
            label: "Frame rate counter"
            setting: "No,Yes"
        }
    }

    // ── General › Home ──
    ListModel {
    id: homeModel
        ListElement { settingName: "Jump back in"; setting: ""; header: true }
        ListElement {
            settingName: "Top row tiles"
            label: "Top row tiles"
            setting: "4,5,6,7,8,9"
        }
        ListElement {
            settingName: "Show apps in Jump back in"
            // (Build 471) Named as on the Home page; ticked means "No"
            // (checkOnValue), as there.
            label: "Hide system apps"
            setting: "Yes,No"
        }
        ListElement {
            settingName: "Hero box art"
            label: "Top row tile art"
            setting: "Fanart,Boxfront,Screenshot"
        }
        ListElement {
            settingName: "System badges on Home"
            label: "System badges on Home tiles"
            setting: "No,Yes"
        }
        // Promo tiles (called "boxes" before build 173; the saved keys keep
        // their old "Home box: …" names).
        ListElement { settingName: "Promo tiles"; setting: ""; header: true }
        // (Build 444) One dropdown per promo tile, None hides it. These names
        // are only the grid's and Search's: what they save is the old keys,
        // "Home box: …" (on/off) and "Home tile 2/3/4" (what it shows), which
        // theme.qml reads as before (promoCells, promoValue, setPromo).
        ListElement { settingName: "Promo tile 1"; label: "First promo tile";  setting: "Browse your library,None" }
        ListElement { settingName: "Promo tile 2"; label: "Second promo tile"; setting: "RetroAchievements,Random genre,None" }
        ListElement { settingName: "Promo tile 3"; label: "Third promo tile";  setting: "Retro Game Pass,Game Pass,None" }
        ListElement { settingName: "Promo tile 4"; label: "Fourth promo tile"; setting: "Xbox news,Play something new,None" }
        ListElement {
            settingName: "Browse your games: background"
            label: "Browse your games: background"
            setting: "Game art,Collage"
        }
        ListElement {
            settingName: "Retro Game Pass: games from"
            label: "Retro Game Pass: games from"
            setting: "All games,Favorites,Never played,Recently played"
        }
        ListElement {
            settingName: "Retro Game Pass: change every"
            label: "Retro Game Pass: change every"
            setting: "10 s,20 s,30 s"
        }
        ListElement {
            settingName: "Play cloud games with"
            label: "Play cloud games with"
            setting: "Better xCloud,Xbox app,Browser"
        }
        ListElement {
            settingName: "News tile: show Xbox Wire label"
            label: "News tile: show Xbox Wire label"
            setting: "No,Yes"
        }
        ListElement { settingName: "Rows"; setting: ""; header: true }
        ListElement {
            settingName: "Showcase Collections Art"
            label: "Row tile art"
            setting: "Fanart,Screenshot"
        }
        ListElement {
            settingName: "System tile titles"
            label: "System row titles"
            setting: "On focus,Always,Never"
        }
        ListElement {
            settingName: "Always show titles"
            label: "Collection row titles"
            setting: "On focus,Always,Never"
        }
        // (Build 445) Hide apps from Home and Hide emulators from Home are
        // gone: Hide system apps covers both (theme.qml omitAppsLive /
        // omitEmulatorsLive, migrateHomeHides). System row order moved to
        // Games & apps (tilesModel).
    }

    // ── General › Home rows ──
    ListModel {
    id: collectionsSettingsModel
        ListElement { settingName: "Collection 1"; setting: ""; header: true }
        ListElement { settingName: "Collection 1"; label: "Content"; setting: "Recently Played,Most Played,Recommended,Top by Publisher,Top by Developer,Top by Genre,System,None,Favorites" }
        ListElement { settingName: "Collection 1 - Thumbnail"; label: "Tile shape"; setting: "Wide,Tall,Square,Box Art" }
        ListElement { settingName: "Collection 2"; setting: ""; header: true }
        ListElement { settingName: "Collection 2"; label: "Content"; setting: "Most Played,Recommended,Top by Publisher,Top by Developer,Top by Genre,System,None,Favorites,Recently Played" }
        ListElement { settingName: "Collection 2 - Thumbnail"; label: "Tile shape"; setting: "Tall,Square,Wide,Box Art" }
        ListElement { settingName: "Collection 3"; setting: ""; header: true }
        ListElement { settingName: "Collection 3"; label: "Content"; setting: "Top by Publisher,Top by Developer,Top by Genre,System,None,Favorites,Recently Played,Most Played,Recommended" }
        ListElement { settingName: "Collection 3 - Thumbnail"; label: "Tile shape"; setting: "Wide,Tall,Square,Box Art" }
        ListElement { settingName: "Collection 4"; setting: ""; header: true }
        ListElement { settingName: "Collection 4"; label: "Content"; setting: "Top by Genre,System,Top by Developer,None,Favorites,Recently Played,Most Played,Recommended,Top by Publisher" }
        ListElement { settingName: "Collection 4 - Thumbnail"; label: "Tile shape"; setting: "Tall,Square,Wide,Box Art" }
        ListElement { settingName: "Collection 5"; setting: ""; header: true }
        ListElement { settingName: "Collection 5"; label: "Content"; setting: "None,Favorites,Recently Played,Most Played,Recommended,Top by Publisher,Top by Developer,Top by Genre,System" }
        ListElement { settingName: "Collection 5 - Thumbnail"; label: "Tile shape"; setting: "Wide,Tall,Square,Box Art" }
        ListElement { settingName: "Collection 6"; setting: ""; header: true }
        ListElement { settingName: "Collection 6"; label: "Content"; setting: "None,Favorites,Recently Played,Most Played,Recommended,Top by Publisher,Top by Developer,Top by Genre,System" }
        ListElement { settingName: "Collection 6 - Thumbnail"; label: "Tile shape"; setting: "Wide,Tall,Square,Box Art" }
        ListElement { settingName: "While a preview plays"; setting: ""; header: true }
        ListElement { settingName: "Hide logo when thumbnail video plays"; label: "Hide logo"; setting: "No,Yes" }
    }

    // ── Account › Sign-in & security (RetroAchievements) ──
    ListModel {
    id: signInModel
        // inputType: "text" marks rows that take free-form keyboard input.
        ListElement {
            settingName: "RA Username"
            label: "Username"
            setting:     ""
            inputType:   "text"
        }
        ListElement {
            settingName: "RA API Key"
            label: "Web API key"
            setting:     ""
            inputType:   "text"
            masked:      true
        }
        // (Build 361) Where the key is: retroachievements.org › Settings › Keys.
        ListElement { settingName: "RA: get key"; label: "Get your Web API key"; setting: ""; action: true }
        ListElement {
            settingName: "RA game art"
            label:       "Game art on the Gaming page"
            setting:     "Box art,Fanart + logo"
        }
        ListElement {
            settingName: "Progress header"
            label:       "A game's page header"
            setting:     "Game art,Plain"
        }
        // (Build 441) Unlink (unlinkRow): asks once, then forgets the sign-in.
        ListElement { settingName: "RA: unlink"; label: "Unlink"; setting: ""; action: true }
    }

    // ── Account › Steam (RetroAchievements/SteamData.qml) ──
    ListModel {
    id: steamModel
        ListElement {
            settingName: "Steam Web API key"
            label: "Web API key"
            setting: ""
            inputType: "text"
            masked: true
        }
        ListElement {
            settingName: "Steam profile"
            label: "Steam profile"
            setting: ""
            inputType: "text"
        }
        ListElement {
            settingName: "Steam: test connection"
            label: "Test connection"
            setting: ""
            action: true
        }
        // (Build 361) Where the key is: Steam's Web API key page.
        ListElement { settingName: "Steam: get key"; label: "Get a Web API key"; setting: ""; action: true }
        // (Build 441) Unlink (unlinkRow): asks once, then forgets the key and profile.
        ListElement { settingName: "Steam: unlink"; label: "Unlink"; setting: ""; action: true }
    }

    // ── Account › Xbox (RetroAchievements/XboxData.qml) ──
    ListModel {
    id: xboxModel
        ListElement { settingName: "Xbox sign-in"; label: "Xbox sign-in"; setting: "OpenXBL,Microsoft" }
        ListElement { settingName: "OpenXBL API key"; label: "OpenXBL API key"; setting: ""; inputType: "text"; masked: true }
        ListElement { settingName: "Xbox client ID"; label: "Microsoft: Application (client) ID"; setting: ""; inputType: "text" }
        // (Build 361) Where the credential the sign-in picked asks for is:
        // OpenXBL's sign-in (its API key), or the Microsoft Entra admin
        // center (App registrations › the app's Application (client) ID).
        ListElement { settingName: "Xbox: get key"; label: "Get your key or client ID"; setting: ""; action: true }
        ListElement { settingName: "Xbox: sign in"; label: "Microsoft: Sign in"; setting: ""; action: true }
        ListElement { settingName: "Xbox: test connection"; label: "Test connection"; setting: ""; action: true }
        ListElement { settingName: "Xbox: test social"; label: "Test social features"; setting: ""; action: true }
        // (Build 441) The sign-out row is the Unlink row now (unlinkRow); its key stays.
        ListElement { settingName: "Xbox: sign out"; label: "Unlink"; setting: ""; action: true }
    }

    // ── Account › Twitch ──
    ListModel {
    id: twitchModel
        ListElement { settingName: "Twitch client ID"; label: "Client ID"; setting: ""; inputType: "text" }
        // (Build 361) Where the Client ID is: Twitch's developer console.
        ListElement { settingName: "Twitch: get client ID"; label: "Get a Client ID"; setting: ""; action: true }
        ListElement { settingName: "Twitch: sign in"; label: "Sign in"; setting: ""; action: true }
        // (Build 441) The sign-out row is the Unlink row now (unlinkRow); its key stays.
        ListElement { settingName: "Twitch: sign out"; label: "Unlink"; setting: ""; action: true }
    }

    // ── Account › Discord ──
    ListModel {
    id: discordModel
        ListElement { settingName: "Discord webhook"; label: "Webhook URL"; setting: ""; inputType: "text"; masked: true }
        ListElement { settingName: "Discord: post achievements"; label: "Post achievements"; setting: "No,Yes" }
        ListElement { settingName: "Discord: post what you play"; label: "Post what you play"; setting: "No,Yes" }
        ListElement { settingName: "Discord: send test"; label: "Send a test message"; setting: ""; action: true }
        ListElement { settingName: "Discord server widgets"; label: "Server widgets"; setting: ""; inputType: "text" }
        // (Build 441) Unlink (unlinkRow): asks once, then forgets the webhook.
        ListElement { settingName: "Discord: unlink"; label: "Unlink"; setting: ""; action: true }
    }

    // ── Account › Your name ──
    // As the console's real name: shown on your profile page above your
    // RetroAchievements username. Saved in api.memory like every setting.
    ListModel {
    id: yourNameModel
        ListElement {
            settingName: "Your name"
            label: "Your name"
            setting: ""
            inputType: "text"
        }
        ListElement {
            settingName: "Show your name"
            label: "Show your name"
            setting: "No,Yes"
        }
    }

    // ── Account › Profile ──
    ListModel {
    id: profileModel
        ListElement {
            settingName: "Xbox Logo"
            label: "Top-left profile"
            setting: "Logo1,Logo2,RetroAchievements,None"
        }
        ListElement {
            settingName: "Profile shown on Home"
            label: "Profile shown on Home"
            setting: "RetroAchievements,Xbox,Steam,All"
        }
        ListElement {
            settingName: "Logo Color Match"
            label: "Tint logo to my color"
            setting: "No,Yes"
        }
    }

    // ── System › Console info ──
    ListModel {
    id: consoleInfoModel
        ListElement { settingName: "Diagnostics panel"; setting: ""; panel: true }
        ListElement { settingName: "Write diagnostics to log"; setting: ""; tip: true }
    }

    // ── System › Startup ──
    ListModel {
    id: startupModel
        ListElement {
            settingName: "Startup intro"
            label: "Startup intro"
            setting: "Yes,No"
        }
        ListElement {
            settingName: "Launch screen delay"
            label: "Launch screen delay"
            setting: "2.0,2.5,3.0,3.5,4.0,4.5,5.0,0.5,1.0,1.5"
        }
    }

    // ── System › Status bar ──
    ListModel {
    id: statusBarModel
        ListElement { settingName: "Show Clock"; label: "Clock"; setting: "12hr,24hr,No" }
        ListElement { settingName: "Clock pages"; label: "Clock: show on"; setting: ""; pages: true; item: "Clock" }
        ListElement { settingName: "Show WiFi Indicator"; label: "Wi-Fi indicator"; setting: "Yes,No" }
        ListElement { settingName: "Wi-Fi pages"; label: "Wi-Fi: show on"; setting: ""; pages: true; item: "Wi-Fi" }
        ListElement { settingName: "Show Battery Percentage"; label: "Battery indicator"; setting: "Battery Only,Percentage Only,Combined,No" }
        ListElement { settingName: "Battery pages"; label: "Battery: show on"; setting: ""; pages: true; item: "Battery" }
        // Pegasus X only: rows for its new symbols (stock Pegasus has
        // nothing to show for them, so the rows aren't there at all).
        // Build 397: Headset too (only Pegasus X reports the audio output);
        // first, where its row always was. Its saved value is kept either way.
        Component.onCompleted: {
            if (platform.onPegasusX) append({ settingName: "Headset pages", label: "Headset: show on", setting: "", pages: true, item: "Headset" });
            if (pgxBt) append({ settingName: "Bluetooth pages", label: "Bluetooth: show on", setting: "", pages: true, item: "Bluetooth" });
            if (pgx) {
                append({ settingName: "Controllers pages", label: "Controllers: show on", setting: "", pages: true, item: "Controllers" });
                append({ settingName: "Heat warning pages", label: "Heat warning: show on", setting: "", pages: true, item: "Heat warning" });
            }
        }
    }

    // ── Devices & connections › Apps & App drawer (Windows / Linux only) ──
    // (Build 467) Guide menu blur moved to General › TV & display options;
    // on Android the tile and its page are gone (desktopOnly, catsFor).
    // (Build 442) Added app launch and the two Hide … system tile rows are
    // gone, fixed at their old defaults (theme.qml): added apps launch
    // straight away, the Android apps / PC Apps tile stays off the system
    // row and the Android games tile on it.
    ListModel {
    id: appsModel
        // Windows / Linux only: the rows aren't in the Android list at all, so
        // nothing about them (navigation, the explanation) exists there.
        Component.onCompleted: {
            if (!onDesktop) return;
            // Which collection the drawer reads: Auto (PC Apps) or any
            // of yours by name (names with a comma can't be listed).
            var names = [];
            for (var c = 0; c < api.collections.count; c++) {
                var nm = api.collections.get(c).name || "";
                if (nm !== "" && nm.indexOf(",") < 0) names.push(nm);
            }
            names.sort(function(a, b) { return a.toLowerCase() < b.toLowerCase() ? -1 : 1; });
            // In the order they had: source, then PC games.
            insert(0, { settingName: "PC games in App Drawer", label: "PC games in the App Drawer",
                        setting: "No,Yes" });
            insert(0, { settingName: "App drawer source", label: "App drawer source", setting: ["Auto"].concat(names).join(",") });
        }
    }

    // ── Devices & connections › Controller & mouse ──
    ListModel {
    id: inputModel
        ListElement {
            settingName: "Enable mouse hover"
            label: "Mouse hover"
            setting: "No,Yes"
        }
        ListElement {
            settingName: "Hide button help"
            label: "Hide button prompts"
            setting: "No,Yes"
        }
    }

    // ── Preferences › Game Card (pageName "Game details") ──
    ListModel {
    id: gameSettingsModel
        ListElement { settingName: "Box Art"; label: "Box art style"; setting: "2D,3D,Miximage" }
        ListElement { settingName: "Game Background"; label: "Background art"; setting: "Screenshot,Fanart,Banner" }
        ListElement { settingName: "Blur Background"; label: "Blur background"; setting: "No,Yes" }
        ListElement { settingName: "Unrated games"; label: "Unrated games"; setting: "Not rated block,Hide" }
        ListElement { settingName: "More section"; label: "More section shows"; setting: "Developer,Publisher,Full Genre,Main Genre,Sub Genre" }
        ListElement { settingName: "More fallback"; label: "Fallback to more section"; setting: "Developer,Publisher,Full Genre,Main Genre,Sub Genre" }
    }

    // ── Preferences › Media carousel (build 448: was the end of Game details) ──
    // The same keys as before, so saved values carry over.
    ListModel {
    id: mediaCarouselModel
        ListElement { settingName: "Video"; label: "Video"; setting: "Yes,No" }
        ListElement { settingName: "Screenshots"; label: "Screenshots"; setting: "Yes,No" }
        ListElement { settingName: "Title Screen"; label: "Title screen"; setting: "Yes,No" }
        ListElement { settingName: "Fanart"; label: "Fanart"; setting: "Yes,No" }
        ListElement { settingName: "3D Box"; label: "3D box"; setting: "Yes,No" }
        ListElement { settingName: "2D Box"; label: "2D box"; setting: "Yes,No" }
        ListElement { settingName: "Back Box"; label: "Back box"; setting: "Yes,No" }
        ListElement { settingName: "Cartridge"; label: "Physical media"; setting: "Yes,No" }
        ListElement { settingName: "Miximage"; label: "Miximage"; setting: "Yes,No" }
        ListElement { settingName: "Banner"; label: "Banner"; setting: "Yes,No" }
        ListElement { settingName: "Logo"; label: "Logo"; setting: "Yes,No" }
    }

    // ── Accessibility › Magnifier (build 433; theme.qml openMagnifier) ──
    // No setting: one row that turns it on, and how it works.
    ListModel {
    id: magnifierModel
        ListElement { settingName: "Magnifier: turn on"; label: "Turn on the Magnifier"; setting: ""; action: true }
    }

    // ── Accessibility › Text size (UI Scale; its only place since build 428, as on the console) ──
    ListModel {
    id: textSizeModel
        ListElement {
            settingName: "UI Scale"
            label: "Text size"
            setting: "Standard,Large"                    // (build 466: was Small, Medium, Large)
        }
    }

    // Rows of the grid pages, kept as models so Search can find them and
    // the grid cells read their option lists (optsOf).
    ListModel {
    id: previewsSettingsModel
        ListElement { settingName: "Everywhere"; setting: ""; header: true }
        ListElement { settingName: "Video previews"; label: "All video previews"; setting: "Yes,No" }
        ListElement { settingName: "Preview sound"; label: "All preview sound"; setting: "Yes,No" }
        ListElement { settingName: "Home rows"; setting: ""; header: true }
        ListElement { settingName: "Allow video thumbnails"; label: "Preview"; setting: "Yes,No" }
        ListElement { settingName: "Video thumbnail audio"; label: "Sound"; setting: "No,Yes" }
        ListElement { settingName: "Library"; setting: ""; header: true }
        ListElement { settingName: "AllGames Video preview"; label: "Preview"; setting: "Yes,No" }
        ListElement { settingName: "All games menu video audio"; label: "Sound"; setting: "No,Yes" }
        ListElement { settingName: "Discover"; setting: ""; header: true }
        ListElement { settingName: "Media viewer video audio"; label: "Sound"; setting: "Yes,No" }
        ListElement { settingName: "Discover video audio"; label: "Sound"; setting: "No,Yes" }
        // (Build 437) "Menu sounds" (Mute) is gone: the navigation volume is
        // the one master (theme.qml migrateMenuSounds).
        ListElement { settingName: "Start up chime"; label: "Welcome & achievement toasts"; setting: "Yes,No" }
        ListElement { settingName: "Friend pop-ups"; label: "Friend sign-in pop-ups"; setting: "Yes,No" }
        // (Build 432) The master slider and each menu sound's switch
        // (theme.qml sfxLevel). The slider row found by Search opens the page
        // on it (root.isSliderKey). (Build 436) The per-sound volumes are gone.
        ListElement { settingName: "Menu Volume"; label: "Navigation volume"; setting: "" }
        ListElement { settingName: "Sound: navigate"; label: "Navigate sound"; setting: "Yes,No" }
        ListElement { settingName: "Sound: select"; label: "Select sound"; setting: "Yes,No" }
        ListElement { settingName: "Sound: back"; label: "Back sound"; setting: "Yes,No" }
        ListElement { settingName: "Sound: toggle"; label: "Toggle sound"; setting: "Yes,No" }
        ListElement { settingName: "Sound: tab left"; label: "Tab left sound"; setting: "Yes,No" }
        ListElement { settingName: "Sound: tab right"; label: "Tab right sound"; setting: "Yes,No" }
    }
    ListModel {
    id: librarySettingsModel
        // (Build 489) The Default layout is on Personalization › Games & apps
        // (tilesModel); here: the preview row and the overrides.
        ListElement { settingName: "While a preview plays"; setting: ""; header: true }
        ListElement { settingName: "AllGames Grid hide logo on video"; label: "Grid: hide logo"; setting: "Yes,No" }
    }

    // Search results: filled by searchFor(); every role the rows use, so
    // the same delegate draws them.
    ListModel { id: searchModel }

    // ── The categories and their panels ───────────────────────────────────
    // page: { pageName, listmodel } or { pageName, grid: "previews"|"library"|"home"|"background" }.
    // (Build 467) A panel with desktopOnly: true is left out on Android.
    function catsFor(cats) {
        if (onDesktop) return cats;
        return cats.map(function(c) {
            return { name: c.name, panels: c.panels.filter(function(p) { return !p.desktopOnly; }) };
        });
    }
    readonly property var categories: catsFor([
        { name: "General", panels: [
            // The console's Personalisation: a page of plain panels, each its own sub page.
            { title: "Personalization",       icon: "personalization", page: { pageName: "Personalization", hub: [
                // (Build 422) The console's Home page: columns (homeCells), panned sideways.
                { title: "Home",              page: { pageName: "Home",              grid: "home",                       lead: "The top row, the four promo tiles under it and the rows." } },
                // (Build 489) The console's Games & apps page: columns (tilesCells).
                { title: "Games & apps",      page: { pageName: "Games & apps",      listmodel: tilesModel, grid: "tiles", lead: "Tile size and style for My games & apps, what tiles show, and the order of the system row." } },
                { title: "Home rows",         page: { pageName: "Home rows",         listmodel: collectionsSettingsModel, lead: "What each Home row shows and how its tiles look." } },
                { title: "My profile",        page: { pageName: "My profile",        listmodel: profileModel,            lead: "What the top-left corner of Home shows." } },
                { title: "My color & theme",  page: { pageName: "My color & theme",  listmodel: colorThemeModel,         lead: "Your color and the theme." } },
                // (Build 426) The console's My background: columns (backgroundCells).
                { title: "My background",     page: { pageName: "My background",     grid: "background",                 lead: "What shows behind the tiles, and Home's background art." } },
                // (Build 421) No page of its own: A opens the Guide on Customize the guide.
                { title: "Guide",             page: { pageName: "Guide",             action: "guide",                    lead: "The order of the Guide's tabs." } }
            ], lead: "" } },
            { title: "TV & display options",  icon: "tv_display",      page: { pageName: "TV & display options",  listmodel: displayModel,         lead: "Picture quality and the frame rate counter." } },
            { title: "Volume & audio output", icon: "volume",          page: { pageName: "Volume & audio output", grid: "previews",                lead: "The menu's sounds, and where video previews play." } }
        ] },
        { name: "Account", panels: [
            // (Build 438) The console's Linked social accounts: one panel, a
            // grid page of service cards (linkedCells), Linked then Not
            // linked. Its hub holds the five service pages, so Search,
            // openPageNamed and settingsStartPage still reach them; B on one
            // comes back to its button here (closePanel).
            { title: "Linked accounts",       icon: "link",            page: { pageName: "Linked accounts", grid: "linked", hub: [
                // (Build 361) RetroAchievements by name and logo, not the console's
                // "Sign-in & security" (on purpose). pageName stays the page's key
                // (settingsStartPage, the notes under its rows); heading is what shows.
                // (Build 439) Shown as a grid page (serviceCells); its listmodel
                // stays for Search and the settings index.
                { title: "RetroAchievements",     icon: "retroachievements", page: { pageName: "Sign-in & security", heading: "RetroAchievements", listmodel: signInModel, grid: "ra", lead: "Your RetroAchievements account." } },
                { title: "Steam",                 icon: "steam",           page: { pageName: "Steam",                 listmodel: steamModel,           lead: "Your Steam achievements, beside RetroAchievements.\n\nWeb API key: get one at steamcommunity.com/dev/apikey (only for accounts that have spent $5). PASTE it here.\nProfile: your SteamID64, profile link or custom URL name.\nPrivacy settings: set Game details to Public and untick \u201CAlways keep my total playtime private\u201D.\nTest connection shows which step fails." } },
                { title: "Xbox",                  icon: "xbox",            page: { pageName: "Xbox",                  listmodel: xboxModel,            lead: "Your Xbox profile and achievements, through OpenXBL (xbl.io).\n\nSign up at xbl.io with your Xbox Microsoft account and verify your phone number.\nCopy the API key from your dashboard and PASTE it into OpenXBL API key.\nFree plan: 150 requests an hour; the theme stays well under it.\nUnlink forgets the key and everything saved from Xbox." } },
                { title: "Twitch",                icon: "play_circle",     page: { pageName: "Twitch",                listmodel: twitchModel,          lead: "Live channels you follow (Achievements \u203A Social) and who's streaming a game (its Watch tab).\n\nMake an app at dev.twitch.tv \u203A Your Console \u203A Applications \u203A Register Your Application (your account needs two-factor sign-in).\nAny name, OAuth Redirect URL http://localhost, any Category, Client Type Public.\nCopy its Client ID and PASTE it here.\nSign in shows a code: enter it at twitch.tv/activate. The theme only reads who you follow.\nUnlink forgets the sign-in." } },
                { title: "Discord",               icon: "people_community", page: { pageName: "Discord",              listmodel: discordModel,         lead: "Posts to your Discord channel through a webhook, and shows servers' public widgets on Social. No sign-in.\n\nWebhook URL: in your server, Edit channel \u203A Integrations \u203A Webhooks \u203A New webhook \u203A Copy webhook URL. PASTE it here. Anyone with it can post, so it's kept hidden and never logged.\nPost achievements: posted when the theme next sees them, not as you unlock them. Only new unlocks, never twice.\nPost what you play: a line when you launch a game from here.\nServer widgets: up to 5 server IDs, comma separated (Discord: Settings \u203A Advanced \u203A Developer Mode, then hold a server \u203A Copy Server ID). The server's admin must turn on Server Widget (Server Settings \u203A Widget).\nYour playing status on Discord (Rich Presence) isn't possible from Pegasus." } }
            ], lead: "Your RetroAchievements, Steam, Xbox, Twitch and Discord accounts." } },
            { title: "Your name",             icon: "person",          page: { pageName: "Your name",             listmodel: yourNameModel,        lead: "Your real name, shown on your profile. Type it, or use PASTE." } }
        ] },
        { name: "System", panels: [
            { title: "Console info",          icon: "console_info",    page: { pageName: "Console info",          listmodel: consoleInfoModel,     lead: "This build, the frontend and your library, for bug reports." } },
            { title: "Startup",               icon: "startup",         page: { pageName: "Startup",               listmodel: startupModel,         lead: "What happens when the theme starts and when a game launches." } },
            { title: "Status bar",            icon: "status_bar",      page: { pageName: "Status bar",            listmodel: statusBarModel,       lead: platform.onPegasusX ? "The clock, Wi-Fi, battery and headset in the top corner, and which pages show them." : "The clock, Wi-Fi and battery in the top corner, and which pages show them." } }
        ] },
        { name: "Devices & connections", panels: [
            // (Build 467) Windows / Linux only (desktopOnly: catsFor drops it on Android).
            { title: "Apps & App drawer",     icon: "apps",            desktopOnly: true, page: { pageName: "Apps & App drawer",     listmodel: appsModel,            lead: "The App Drawer's PC games and source." } },
            // (Build 443) The Guide's controller (icon_games.svg), as a full path, at 0.88 (tile icon).
            { title: "Controller & mouse",    icon: "../assets/images/icon_games.svg", iconScale: 0.88, page: { pageName: "Controller & mouse",    listmodel: inputModel,           lead: "Mouse hover and the button prompts." } }
        ] },
        { name: "Preferences", panels: [
            { title: "Library",               icon: "library",         page: { pageName: "Library",               grid: "library",                 lead: "Hide the logo while a preview plays, and give a system its own layout. Every other system uses Personalization › Games & apps." } },
            // (Build 448) Shown as Game Card; pageName stays "Game details"
            // (settingsStartPage, openPageNamed).
            { title: "Game Card",             icon: "../assets/images/icon_games.svg", iconScale: 0.88, page: { pageName: "Game details", heading: "Game Card", listmodel: gameSettingsModel, lead: "The Game Card page: art, background and the More section." } },
            { title: "Media carousel",        icon: "img",             page: { pageName: "Media carousel",        listmodel: mediaCarouselModel,   lead: "Which items show in the Game Card's media carousel." } }
        ] },
        { name: "Accessibility", panels: [
            // (Build 428) Audio is only under General › Volume & audio output.
            { title: "Text size",             icon: "text_size",       page: { pageName: "Text size",             listmodel: textSizeModel,        lead: "Bigger text for reading on a handheld." } },
            { title: "Magnifier",             icon: "search",          page: { pageName: "Magnifier",             listmodel: magnifierModel,       lead: "Zoom in on any screen to read it.\n\nTurn it on here, or from the Guide: Profile & system \u203A Magnifier.\nRT zooms in, LT zooms out. The D-pad and left stick move around.\nB turns it off. Nothing underneath moves while it's on." } }
        ] }
    ])

    // Where we are: a category on the rail; a panel open (its page) or not.
    property int  catIndex: 0
    property int  panelCur: 0
    property var  openPanel: null                     // the panel object, or null at the top level
    readonly property var  currentCat: categories[catIndex]
    readonly property var  currentPage: openPanel ? openPanel.page : null
    readonly property string gridPage: (currentPage && currentPage.grid) ? currentPage.grid : ""
    readonly property bool subOpen: openPanel !== null
    // A hub page (Personalization): plain panels, each opening its own page.
    // (Build 438) Linked accounts has a hub too, but shows it as a grid page.
    readonly property bool hubOpen: !!currentPage && !!currentPage.hub && !currentPage.grid
    property var hubParent: null                       // the hub a page was opened from (B goes back to it)
    property int hubCur: 0

    // Diagnostics on the System page: the panel's lines (name, value).
    function diagLines() {
        return [
            ["Theme build", "Version " + BuildInfo.version + " (build " + BuildInfo.build + ", " + BuildInfo.branch + ", " + BuildInfo.date + ")"],
            ["Frontend",    platform.frontendLine],
            ["Features",    platform.featureLine],
            ["Display",     platform.os + ", " + screenLine + ", text size " + settings.UiScale + ", resolution " + qualityLevel + (videoSharpen ? ", sharpen on" : "")],
            ["Library",     api.allGames.count + " games, " + api.collections.count + " collections"]
        ].concat(pgxLines());
    }
    // Pegasus X: the device, its storage (with a bar, as the console's
    // storage page draws it) and the connected Bluetooth devices.
    function gb(b) { return (b / 1073741824).toFixed(b >= 107374182400 ? 0 : 1) + " GB"; }
    function pgxLines() {
        if (!pgx) return [];
        var out = [], d = api.device, i;
        // Label and value on one line (the 4th field), so the panel stays
        // short enough for the page.
        if (d.deviceModel) out.push(["Device", String(d.deviceModel), -1, true]);
        var st = d.storage || [];
        for (i = 0; i < st.length; i++) {
            var e = st[i]; if (!e || !(e.total > 0)) continue;
            out.push([e.name || "Storage", gb(e.free) + " free of " + gb(e.total), 1 - e.free / e.total, true]);
        }
        if (pgxBt) {
            var bt = d.bluetoothDevices || [], names = [];
            for (i = 0; i < bt.length; i++) if (bt[i]) names.push(bt[i].name + (bt[i].battery >= 0 ? " (" + bt[i].battery + "%)" : ""));
            out.push(["Bluetooth", !d.bluetoothEnabled ? "Off" : names.length ? names.join(", ") : "On, nothing connected", -1, true]);
        }
        return out;
    }
    // Long-form labels (diagnosticsText and older callers).
    function diagLabel(name) {
        switch (name) {
        case "Theme build":  return "Theme build: " + "Version " + BuildInfo.version + " (build " + BuildInfo.build + ", " + BuildInfo.branch + ", " + BuildInfo.date + ")";
        case "Frontend":     return "Frontend: " + platform.frontendLine;
        case "Features":     return "Features: " + platform.featureLine;
        case "Display":      return "Display: " + platform.os + ", " + screenLine + ", text size " + settings.UiScale + ", resolution " + qualityLevel + (videoSharpen ? ", sharpen on" : "");
        case "Library size": return "Library: " + api.allGames.count + " games, " + api.collections.count + " collections";
        }
        return name;
    }

    // ── Grid pages (Settings/SettingsGrid.qml) ────────────────────────────
    // The option string of a row as its ListModel declares it, so a grid
    // card writes the same "<key>Index" the list row would.
    function optsOf(model, key) {
        for (var i = 0; i < model.count; i++) {
            var e = model.get(i);
            if (e.settingName === key && e.header !== true) return e.setting;
        }
        return "Yes,No";
    }
    readonly property var onOff: ({ "Yes": "On", "No": "Off" })

    // General › Volume & audio output, laid out as the console's
    // Additional options page (build 436, P51 / C08): a heading over each
    // column, then plain rows, no description cards; every column fits
    // without scrolling and the page pans sideways (panX). Columns sit on
    // the even indexes: the odd ones are empty spacers (colWidths), as on
    // My background, so the columns are 48 apart while the rows are 11.
    function previewsCells() {
        var m = previewsSettingsModel, out = [];
        var e = settingsEpoch;
        var rh = vpx(66);
        function head(col, text) { out.push({ kind: "colhead", row: 0, col: col * 2, text: text }); }
        function check(row, col, key, label, extra) {
            var c = { kind: "value", style: "check", row: row, col: col * 2, key: key, label: label, opts: optsOf(m, key), show: onOff, h: rh };
            for (var k in extra) c[k] = extra[k];
            out.push(c);
        }

        head(0, "Volume");
        // (Build 432) The master: a slider, 5% steps.
        out.push({ kind: "value", style: "slider", row: 1, col: 0, key: "Menu Volume", label: "Navigation volume", h: rh });
        // (Build 437) No Mute row: 0% is silent, and each sound has its own switch.

        // (Build 432) Each menu sound's switch (theme.qml sfxLevel).
        head(1, "Menu sounds");
        var sounds = [["navigate", "Navigate"], ["select", "Select"], ["back", "Back"], ["toggle", "Toggle"],
                      ["tab left", "Tab left"], ["tab right", "Tab right"]];
        for (var si = 0; si < sounds.length; si++)
            check(1 + si, 1, "Sound: " + sounds[si][0], sounds[si][1], { opts: "Yes,No" });

        head(2, "Startup & pop-ups");
        // (Build 469) The Startup chime switch is gone (theme.qml
        // migrateStartupChimeSwitch); the chime always plays, at the
        // navigation volume.
        check(1, 2, "Start up chime", "Welcome & achievement toasts");
        // A pop-up when an Xbox or Steam friend signs in (RAFriendPopups.qml):
        // off stops its checks and its pop-ups. (The key is build 244's.)
        check(2, 2, "Friend pop-ups", "Friend sign-in pop-ups");

        head(3, "Video previews");
        check(1, 3, "Video previews", "Video previews");
        check(2, 3, "Preview sound",  "Preview sound");

        var screens = [
            { t: "Home rows",      p: "Allow video thumbnails",      a: "Video thumbnail audio" },
            { t: "Library",        p: "AllGames Video preview",      a: "All games menu video audio" }
        ];
        head(4, "Previews play on");
        var r = 1;
        for (var i = 0; i < screens.length; i++, r++) check(r, 4, screens[i].p, screens[i].t);

        head(5, "Preview sound on");
        r = 1;
        for (var j = 0; j < screens.length; j++, r++) check(r, 5, screens[j].a, screens[j].t);
        check(r++, 5, "Media viewer video audio", "Media viewer");
        check(r++, 5, "Discover video audio", "Discover");
        return out;
    }

    // (Build 438) Account › Linked accounts, laid out as the console's Linked
    // social accounts (P59-P62, C09): a heading over each group, a card per
    // service with its button under it, panning sideways. Linked: the
    // services that are set up; Not linked: the rest; each in this order.
    // The cards aren't focusable; A on Manage or Link opens the service's
    // page (the panel's hub), B there comes back to the same button. Read
    // live, so a card moves group as soon as its service is set up or
    // signed out.
    readonly property var linkedServices: {
        var e = settingsEpoch;
        return [
            { hub: 0, logo: "ra",      name: "RetroAchievements", on: cheevosData.raUserName !== "", who: cheevosData.raUserName,
              adds: ["\u2022 Your RetroAchievements achievements, progress and profile"] },
            { hub: 1, logo: "steam",   name: "Steam",   on: steamData.configured, who: steamData.persona,
              adds: ["\u2022 Your Steam achievements, beside RetroAchievements"] },
            { hub: 2, logo: "xbox",    name: "Xbox",    on: xboxData.signedIn, who: xboxData.gamertag,
              adds: ["\u2022 Your Xbox profile and achievements, through OpenXBL"] },
            { hub: 3, logo: "twitch",  name: "Twitch",  on: twitchData.signedIn, who: String((twitchData.auth || {}).name || ""),
              adds: ["\u2022 Live channels you follow", "\u2022 Who's streaming a game"] },
            { hub: 4, logo: "discord", name: "Discord", on: discordData.configured, who: "",
              adds: ["\u2022 Post your achievements and what you play to your channel", "\u2022 Servers' public widgets on Social"] }
        ];
    }
    readonly property var linkedGroups: {
        var on = [], off = [];
        for (var i = 0; i < linkedServices.length; i++) (linkedServices[i].on ? on : off).push(linkedServices[i]);
        return [{ title: "Linked", list: on, linked: true }, { title: "Not linked", list: off, linked: false }]
               .filter(function(g) { return g.list.length > 0; });
    }
    // C09 at 720p: 293-wide cards 12 apart (a 305 pitch) in a group, and
    // 66 between groups (a 54 spacer column plus the gap).
    readonly property var linkedCols: {
        var w = Math.max(1, settingsGrid.width), out = [];
        for (var g = 0; g < linkedGroups.length; g++) {
            if (g > 0) out.push(vpx(54) / w);
            for (var i = 0; i < linkedGroups[g].list.length; i++) out.push(vpx(305) / w);
        }
        return out.length ? out : [1];
    }
    // (Build 440) Unlink asks once, on its row: the first A arms it
    // (unlinkArmed, its row says "Press A again to unlink"), the second
    // unlinks. B, or moving off the row, disarms. Unlinking does what the
    // service's own page did to sign out, or for those without a sign-out
    // clears the keys its page sets (asked for in build 440): Steam its key
    // and profile, Discord its webhook, RetroAchievements its username, key
    // and saved avatar. Their other settings and caches stay.
    // (Build 441) The row is on each service's own page, not under its card.
    property string unlinkArmed: ""
    function unlinkService(name) {
        if (name === "Xbox") xboxData.signOut();
        else if (name === "Twitch") twitchData.signOut();
        else if (name === "Steam") {
            api.memory.unset("Steam Web API key"); api.memory.unset("Steam profile");
            steamData.reload(); steamData.testState = "";
        } else if (name === "Discord") {
            api.memory.unset("Discord webhook");
            discordData.reload(); discordData.testState = "";
        } else if (name === "RetroAchievements") {
            api.memory.unset("RA Username"); api.memory.unset("RA API Key"); api.memory.unset("raAvatarPath");
            cheevosData.avatarUrl = "";
            cheevosData.reload(); cheevosData.verify();
        }
        memRevision++; settingsEpoch++;
        console.log("[settings] unlinked " + name);
    }
    // (Build 441) Each service page's Unlink row, by its key (Xbox's and
    // Twitch's keep their sign-out rows' keys).
    function unlinkName(key) {
        return key === "RA: unlink" ? "RetroAchievements" : key === "Steam: unlink" ? "Steam"
             : key === "Xbox: sign out" ? "Xbox" : key === "Twitch: sign out" ? "Twitch"
             : key === "Discord: unlink" ? "Discord" : "";
    }
    // Something to unlink: what each page's Unlink forgets is there.
    function unlinkHasSomething(name) {
        var r = memRevision, e = settingsEpoch;
        function has(k) { return String(settingsStore.get(k, "")).trim() !== ""; }
        if (name === "Xbox") return xboxData.configured || xboxData.signedIn;
        if (name === "Twitch") return twitchData.signedIn;
        if (name === "Steam") return has("Steam Web API key") || has("Steam profile");
        if (name === "Discord") return has("Discord webhook");
        if (name === "RetroAchievements") return has("RA Username") || has("RA API Key");
        return false;
    }
    // A on the row: nothing when there's nothing to unlink; else ask, then unlink.
    function unlinkRow(name) {
        if (!unlinkHasSomething(name)) { unlinkArmed = ""; return; }
        if (unlinkArmed !== name) { unlinkArmed = name; return; }
        unlinkArmed = "";
        unlinkService(name);
    }
    function unlinkText(key) {
        var n = unlinkName(key);
        if (!unlinkHasSomething(n)) return "Not linked";
        return n === "Xbox" ? "Forget the sign-in and all saved Xbox data"
             : n === "Twitch" ? "Forget the Twitch sign-in"
             : n === "Steam" ? "Forget the Web API key and profile"
             : n === "Discord" ? "Forget the webhook"
             : "Forget the username and Web API key";
    }
    // Opening Unlink from Search: its page, on that row (B goes back to the results).
    function openListHit(ci, pi, hi, key) {
        var back = { row: settingsList.currentIndex }, sb = searchBack;
        var m = categories[ci].panels[pi].page.hub[hi].page.listmodel, row = -1;
        for (var i = 0; i < m.count; i++) if (m.get(i).settingName === key) { row = i; break; }
        openPanelAt(ci, pi, row, hi);
        gridReturn = back; searchBack = sb;
    }
    function linkedCells() {
        var out = [], col = 0;
        for (var g = 0; g < linkedGroups.length; g++) {
            var gr = linkedGroups[g];
            if (g > 0) col++;                                        // the spacer
            out.push({ kind: "colhead", row: 0, col: col, text: gr.title });
            for (var i = 0; i < gr.list.length; i++, col++) {
                var sv = gr.list[i];
                out.push({ kind: "card", row: 1, col: col, logo: sv.logo, text: sv.name, h: vpx(299),
                           lines: gr.linked ? (sv.who !== "" ? [sv.who] : []) : sv.adds, bullets: !gr.linked });
                out.push({ kind: "item", row: 2, col: col, text: gr.linked ? "Manage" : "Link", key: "Linked account: " + sv.name,
                           hubIndex: sv.hub, h: vpx(66) });
                // (Build 440) Linked: Show on profile under Manage (P60, C09).
                // (Build 441) Unlink is on the service's own page now (unlinkRow).
                if (gr.linked)
                    out.push({ kind: "value", style: "check", row: 3, col: col, key: sv.name + ": show on profile", label: "Show on profile",
                               opts: "Yes,No", show: onOff, h: vpx(66) });
            }
        }
        return out;
    }

    // (Build 439) A service's page in the console's Sign-in, security & PIN
    // layout (P56 / P57, C11), for RetroAchievements now and Steam, Xbox,
    // Twitch and Discord later. Three columns on the Volume page's pitch
    // (vw, vs spacers): an info card (the logo, a title, the lead and any
    // notes) over five rows with button rows under it; then the typed
    // and option rows in the middle column; then more rows on the right.
    // The rows are the page's own list rows (its listmodel, which Search
    // and the settings index keep reading), by settingName:
    //   inputType "text" -> a typed-text row ("entry"; masked as the list),
    //   action           -> a button row (A runs it, as on the list),
    //   setting "A,B"    -> a dropdown row.
    // A spec: { model, logo, title, lines: [the page's lead, notes…], buttons: [names],
    //           mid: [names], right: [names] }. Row 0 is an empty heading
    // row, so the first rows sit at C11's y 175 vpx.
    function isServiceGrid(g) { return g === "ra"; }
    function serviceSpec(g) {
        var e = settingsEpoch;
        if (g === "ra") {
            var vs = cheevosData.verifyState;
            var title = vs === "checking" ? "Checking credentials\u2026"
                      : vs === "ok"       ? "Signed in as " + cheevosData.verifyName
                      : vs === "bad"      ? "Invalid username or API key"
                      : vs === "neterr"   ? "No network connection \u2014 try again"
                      : vs === "empty"    ? "Enter your username and API key"
                      : cheevosData.raUserName !== "" ? cheevosData.raUserName : "Not signed in";
            var lines = [String((currentPage && currentPage.lead) || "")];
            if (cheevosData.netNote !== "") lines.push(cheevosData.netNote);
            if (cheevosData.matchNote !== "") lines.push(cheevosData.matchNote);
            return { model: signInModel, logo: "ra", title: title, lines: lines,
                     buttons: ["RA: get key", "RA: unlink"], mid: ["RA Username", "RA API Key"], right: ["RA game art", "Progress header"] };
        }
        return null;
    }
    function serviceCells(sp) {
        if (!sp) return [];
        var out = [], rh = vpx(66);
        function row(name, r, col) {
            for (var i = 0; i < sp.model.count; i++) {
                var el = sp.model.get(i);
                if (el.settingName !== name || el.header === true) continue;
                var lab = el.label || name;
                // (Build 441) An Unlink row: its question while armed, and its line under.
                if (el.action === true && unlinkName(name) !== "")
                    out.push({ kind: "item", row: r, col: col, text: unlinkArmed === unlinkName(name) ? "Press A again to unlink" : lab,
                               sub: actionText(name), key: name, run: true, h: rh });
                else if (el.action === true) out.push({ kind: "item", row: r, col: col, text: lab, key: name, run: true, h: rh });
                else if (el.inputType === "text") out.push({ kind: "value", style: "entry", row: r, col: col, key: name, label: lab, masked: el.masked === true, h: rh });
                else out.push({ kind: "value", style: "drop", row: r, col: col, key: name, label: lab, opts: el.setting, h: rh });
                return;
            }
        }
        out.push({ kind: "colhead", row: 0, col: 0, text: "" });
        // The info card over five rows, as P56 / P57 (261 to 832 px); empty
        // "gap" cells (drawn as nothing) keep those rows 66 tall when the
        // other columns are shorter.
        out.push({ kind: "card", row: 1, rows: 5, col: 0, logo: sp.logo, text: sp.title, lines: sp.lines });
        for (var g = 1; g <= 5; g++) out.push({ kind: "gap", row: g, col: 1, h: rh });
        for (var b = 0; b < sp.buttons.length; b++) row(sp.buttons[b], 6 + b, 0);
        for (var m = 0; m < sp.mid.length; m++) row(sp.mid[m], 1 + m, 2);
        for (var r = 0; r < sp.right.length; r++) row(sp.right[r], 1 + r, 4);
        return out;
    }
    // (Build 439) A typed-text row's second line, as the list shows it.
    function entryText(name, masked) {
        var _r = memRevision, e = settingsEpoch;
        var v = String(settingsStore.get(name, ""));
        if (v === "") return "Not set";
        if (!masked) return v;
        if ((name === "Steam Web API key" || name === "OpenXBL API key") && v.length > 4) return Array(v.length - 3).join("\u25CF") + v.slice(-4);
        return Array(v.length + 1).join("\u25CF");
    }
    // A dropdown row's value: the saved option, else the first.
    function dropValue(c) {
        var opts = String(c.opts || "").split(","), v = String(settingsStore.get(c.key, ""));
        return opts.indexOf(v) >= 0 ? v : opts[0];
    }

    // Library: All Games and Systems side by side, then the list-view and
    // navigation rows, then every system that has its own settings.
    property int libraryRev: 0
    // (Build 446) Settings › Library in the Volume page's style (436): a
    // heading over each column, plain 66 rows, no descriptions. 1: the
    // Default layout (the Systems keys), for every system and All games.
    // 2: While a preview plays. 3+: Overrides: All games first when it has
    // its own, then each system with its own, six to a column; A sets one
    // back to the default. (Build 447: Add a system leads the column, and
    // A on an override opens its page, libOvCells.) Columns on the Volume pitch (vw, vs spacers);
    // the page pans when they don't fit.
    readonly property int libRowsPerCol: 6
    function libraryOverrides() {
        var e = libraryRev, s2 = settingsEpoch, out = [];
        for (var c = 0; c < api.collections.count; c++) {
            var coll = api.collections.get(c), sn = coll.shortName || "";
            if (!sn || settingsStore.get(sn + " - Use theme settings", "Yes") !== "No") continue;
            out.push({ text: coll.name, sys: sn,
                       sub: shownOption("", String(settingsStore.get(sn + " - Tile shape", libDefault(libOvRows[0])))) + " · " + settingsStore.get(sn + " - Tile size", libDefault(libOvRows[1])) });
        }
        return out;
    }
    // (Build 447) An override's own page, on the same grid: libEntry is ""
    // on the Library page, else the system's shortName (build 488: All games has no page).
    // It reads and writes the keys Full library's Y panel does (AllGamesMenu
    // sysPref / makeSysOwn): "<shortName> - <row>" and "<shortName> - Use
    // theme settings".
    property string libEntry: ""
    // Each row: the Default layout's key (d; Box ratio has none, it starts
    // at Auto) and a system's row name (s). (Build 488) All games has no
    // override any more: it is the Default.
    readonly property var libOvRows: [
        { d: "Grid Thumbnail",      s: "Tile shape",        label: "Layout",       opts: "Square,Tall,Wide,Box Art", style: "drop" },
        { d: "Grid Tile size",      s: "Tile size",         label: "Tile size",    opts: "Small,Medium,Large",       style: "drop" },
        { d: "",                    s: "Box ratio",         label: "Box ratio",    opts: libBoxRatios,               style: "" },     // stepped: 76 values
        { d: "Grid art",            s: "Tile art",          label: "Tile art",     opts: "Fanart,Screenshot,Boxfront", style: "drop" },
        { d: "Grid Game Logo",      s: "Show logo on tile", label: "Logo on tile", opts: "Yes,No",                   style: "check" },
        { d: "Systems Tile titles", s: "Game tile titles",  label: "Tile titles",  opts: "On focus,Always,Never",    style: "drop" }
    ]
    // Box ratio for a system on Box Art: Auto is its box shape; then the
    // existing ratio choices, 0.25-0.99 (build 490; the old Tile ratio's).
    readonly property string libBoxRatios: { var a = ["Auto"]; for (var i = 25; i <= 99; i++) a.push("0." + i); return a.join(","); }
    function libFlagKey(e) { return e + " - Use theme settings"; }
    function libOwnOf(e) { var s = settingsEpoch; return settingsStore.get(libFlagKey(e), "Yes") === "No"; }
    function libKeyOf(e, r) { return e + " - " + r.s; }
    function libRowOf(c) { for (var i = 0; i < libOvRows.length; i++) if (libOvRows[i].label === c.label) return libOvRows[i]; return null; }
    // What the Default layout uses for a row (the Default has no Box Art:
    // a saved one is Poster).
    function libDefault(r) {
        if (r.d === "") return "Auto";
        var v = String(settingsStore.get(r.d));
        return r.d === "Grid Thumbnail" && (v === "3D Box" || v === "Box Art") ? "Tall" : v;
    }
    function libEntryName(e) {
        for (var i = 0; i < api.collections.count; i++) { var c = api.collections.get(i); if (c.shortName === e) return c.name || e; }
        return e;
    }
    // An override page's value: its own when it has its own, else the default.
    function libOvRead(c) {
        var e = settingsEpoch, l = libraryRev;
        if (c.flag) return String(settingsStore.get(c.key, "Yes"));
        var r = libRowOf(c), d = libDefault(r);
        if (!libOwnOf(libEntry)) return d;
        var v = String(settingsStore.get(c.key, d));
        return v === "3D Box" ? "Box Art" : v;
    }
    // A write (a system's keys have no Index).
    function libWrite(e, r, v) { settingsStore.set(libKeyOf(e, r), v); }
    // Gives an entry its own layout. fresh: from the Default values, as
    // makeSysOwn does (Add a system, or changing a row while on the
    // default). Otherwise ("Its own" on Layout) its last values come back;
    // only a row it never had starts from the default.
    function libMakeOwn(e, fresh) {
        for (var i = 0; i < libOvRows.length; i++) {
            var r = libOvRows[i];
            if (fresh || !settingsStore.has(libKeyOf(e, r))) libWrite(e, r, libDefault(r));
        }
        settingsStore.set(libFlagKey(e), "No");
    }
    // Box-front art already carries the name: the logo row turns off.
    function libBoxfront(e, r, v) {
        if (r.s === "Tile art" && v === "Boxfront") libWrite(e, libOvRows[4], "No");   // Logo on tile
    }
    // A row changed on an override page (a pick, or the grid's own step,
    // which has already written the key and an Index).
    function libOvSet(c, v) {
        var e = libEntry;
        if (c.flag) {
            settingsStore.unset(c.key + "Index");
            if (v === "No") libMakeOwn(e, false); else settingsStore.set(c.key, "Yes");
        } else {
            var r = libRowOf(c);
            if (!libOwnOf(e)) libMakeOwn(e, true);
            libWrite(e, r, v);
            settingsStore.unset(c.key + "Index");
            libBoxfront(e, r, v);
        }
        settingsEpoch++; libraryRev++; settingsGrid.rev++;
    }
    // Same greying as the Default layout.
    function libOvDisabled(c) {
        if (c.flag) return false;
        var shape = libOvRead({ label: "Layout", key: libKeyOf(libEntry, libOvRows[0]) });
        if (c.label === "Tile art" || c.label === "Logo on tile") return shape === "Box Art";
        return false;
    }
    // Add a system: every Library tab (sortedColl, the Library's order) on
    // the default.
    function libAddable() {
        var e = libraryRev, out = [];
        for (var i = 0; i < sortedColl.length; i++) {
            var c = api.collections.get(sortedColl[i]), sn = c ? (c.shortName || "") : "";
            if (sn && !libOwnOf(sn)) out.push({ name: c.name || sn, e: sn });
        }
        return out;
    }
    function libOpenAdd(x, y) {
        var list = libAddable();
        if (list.length === 0) { playBack(); return; }
        playAccept();
        optionPicker.open("Add a system", list.map(function(a) { return a.name; }), 0, "__addSystem", function(i) {
            libMakeOwn(list[i].e, true);
            settingsEpoch++; libraryRev++;
            Qt.callLater(libOpen, list[i].e);
        }, x, y);
        optionPicker.was = -1;                                  // nothing is ticked: none of them is picked yet
    }
    function libOpen(e) {
        settingsGrid._focusKey = null;                          // a new page: its first row, unpanned
        libEntry = e;
        settingsGrid.forceActiveFocus();
        rebuildHelpbar();
    }
    // B: back to the Library page on that entry, or on Add a system when
    // it went back to the default.
    function libBack() {
        var e = libEntry, own = libOwnOf(e);
        settingsGrid._focusKey = null;
        libEntry = "";
        var cs = settingsGrid.cells;
        for (var i = 0; i < cs.length; i++) {
            var c = cs[i];
            if (own ? c.sys === e : c.addSys === true) { settingsGrid.wantCol = c.col; settingsGrid.current = i; break; }
        }
        rebuildHelpbar();
    }
    function libOvCells() {
        var e = libEntry, m = librarySettingsModel, out = [], rh = vpx(66);
        out.push({ kind: "colhead", row: 0, col: 0, text: "Layout" });
        out.push({ kind: "value", style: "drop", row: 1, col: 0, key: libFlagKey(e), label: "Layout", opts: "Yes,No",
                   show: { "Yes": "Use default", "No": "Its own" }, ov: true, flag: true, h: rh });
        // (Build 489) The default lives on Personalization › Games & apps.
        out.push({ kind: "item", row: 2, col: 0, text: "Reset to default", sub: "Use Personalization › Games & apps", libReset: true, h: rh });
        out.push({ kind: "colhead", row: 0, col: 2, text: "Tiles" });
        // (Build 488) Box ratio only while the system is on Box Art.
        var boxArt = libOvRead({ label: "Layout", key: libKeyOf(e, libOvRows[0]) }) === "Box Art", row = 1;
        for (var i = 0; i < libOvRows.length; i++) {
            var r = libOvRows[i];
            if (r.s === "Box ratio" && !boxArt) continue;
            var c = { kind: "value", style: r.style, row: row++, col: 2, key: libKeyOf(e, r), label: r.label, opts: r.opts, ov: true, h: rh };
            if (r.s === "Tile shape") c.show = { "Tall": "Poster", "3D Box": "Box Art" };
            if (r.s === "Show logo on tile") c.show = onOff;
            out.push(c);
        }
        return out;
    }
    readonly property var libraryCols: {
        if (libEntry !== "") { var w0 = Math.max(1, settingsGrid.width); return [vpx(306) / w0, vpx(37) / w0, vpx(306) / w0]; }
        var n = Math.max(1, Math.ceil((libraryOverrides().length + 1) / libRowsPerCol)), w = Math.max(1, settingsGrid.width);
        var out = [vpx(306) / w];
        for (var i = 0; i < n; i++) out.push(vpx(37) / w, vpx(306) / w);
        return out;
    }
    function libraryCells() {
        var e = libraryRev;
        if (libEntry !== "") return libOvCells();
        var m = librarySettingsModel, out = [], rh = vpx(66);
        function v(row, col, key, label, extra) {
            var c = { kind: "value", style: "drop", row: row, col: col, key: key, label: label, opts: optsOf(m, key), h: rh };
            for (var k in extra) c[k] = extra[k];
            out.push(c);
        }
        // (Build 489) The Default layout is on Personalization › Games & apps.
        out.push({ kind: "colhead", row: 0, col: 0, text: "While a preview plays" });
        v(1, 0, "AllGames Grid hide logo on video", "Hide the logo", { style: "check", show: onOff });
        out.push({ kind: "colhead", row: 0, col: 2, text: "Overrides" });
        // (Build 447) Add a system first; A on an override opens its page.
        var ov = libraryOverrides(), none = libAddable().length === 0;
        out.push({ kind: "item", row: 1, col: 2, text: "Add a system", sub: none ? "Every system has its own" : "", addSys: true, h: rh });
        for (var i = 0; i < ov.length; i++) {
            var col = 2 + 2 * Math.floor((i + 1) / libRowsPerCol), row = 1 + (i + 1) % libRowsPerCol;
            out.push({ kind: "item", row: row, col: col, text: ov[i].text, sub: ov[i].sub, sys: ov[i].sys, fit: true, h: rh });
        }
        if (ov.length === 0)
            out.push({ kind: "label", row: 2, col: 2, text: "None yet", h: rh });
        return out;
    }

    // (Build 422) General › Personalization › Home, as the console's Home
    // page (P03-P06): a column per subject, a description card over its
    // controls, wider than the screen (the grid pans, panX). homeModel stays
    // the source of the keys and options; Search finds its rows.
    function homeCells() {
        var m = homeModel, out = [];
        var e = settingsEpoch;
        var colN = -1;
        function desc(text) { colN++; out.push({ kind: "desc", row: 0, col: colN, text: text, h: vpx(214) }); }
        function check(row, key, label, extra) {
            var c = { kind: "value", style: "check", row: row, col: colN, key: key, label: label, opts: optsOf(m, key), show: onOff, h: vpx(67) };
            for (var k in extra) c[k] = extra[k];
            out.push(c);
        }
        function drop(row, key, label, extra) {
            var c = { kind: "value", style: "drop", row: row, col: colN, key: key, label: label, opts: optsOf(m, key), h: vpx(67) };
            for (var k in extra) c[k] = extra[k];
            out.push(c);
        }
        function edit(row, text, what) { out.push({ kind: "item", row: row, col: colN, text: text, edit: what, h: vpx(67) }); }

        // 1-4: the console's own columns.
        // (Build 445) Hide system apps covers apps and emulators on all of Home.
        desc("This will hide apps and emulators from Home. Anything you pin, and anything in your groups, will still appear.");
        // The console's "Hide system apps": Show apps in Jump back in, read the other way round.
        check(1, "Show apps in Jump back in", "Hide system apps", { onValue: "No" });
        desc("Choose the number of tiles to show in your recently played list in Home. Your pins count toward it.");
        drop(1, "Top row tiles", "Number of tiles", { show: { "4": "4 tiles", "5": "5 tiles", "6": "6 tiles", "7": "7 tiles", "8": "8 tiles", "9": "9 tiles" } });
        desc("The picture on the tiles in your recently played list, and a system badge on Home's tiles.");
        drop(1, "Hero box art", "Top row tile art");
        check(2, "System badges on Home", "System badges on Home tiles");
        desc("Edit and reorder groups and games you've added to Home.");
        edit(1, "Edit groups", "groups");
        edit(2, "Edit games", "games");

        // 5-9: the rest of Home's settings.
        // (Build 444) One dropdown per promo tile, with None (promoValue / setPromo).
        desc("The four promo tiles under your recently played list. Pick what each shows, or None.");
        drop(1, "Promo tile 1", "First tile");
        drop(2, "Promo tile 2", "Second tile");
        drop(3, "Promo tile 3", "Third tile");
        drop(4, "Promo tile 4", "Fourth tile");
        desc("What the promo tiles show.");
        drop(1, "Browse your games: background", "Browse your games: background");
        drop(2, "Retro Game Pass: games from", "Retro Game Pass: games from");
        drop(3, "Retro Game Pass: change every", "Retro Game Pass: change every");
        drop(4, "Play cloud games with", "Play cloud games with");
        desc("The fourth tile's Xbox news.");
        check(1, "News tile: show Xbox Wire label", "News tile: show Xbox Wire label");
        // (Build 445) System row order is on Games & apps now; the two hides
        // are Hide system apps (column 1).
        desc("How Home's rows look: the art on their tiles, and when tiles show their titles.");
        drop(1, "Showcase Collections Art", "Row tile art");
        drop(2, "System tile titles", "System row titles");
        drop(3, "Always show titles", "Collection row titles");
        return out;
    }

    // (Build 489) General › Personalization › Games & apps, as the console's
    // (G03, G12): Home's columns, a description card over each column's
    // controls. The Default layout (All games and every system on Use
    // default), then Frame glow and System row order.
    function tilesCells() {
        var m = tilesModel, out = [], e = settingsEpoch, colN = -1;
        function desc(text) { colN++; out.push({ kind: "desc", row: 0, col: colN, text: text, h: vpx(214) }); }
        function val(row, style, key, label, extra) {
            var c = { kind: "value", style: style, row: row, col: colN, key: key, label: label, opts: optsOf(m, key), h: vpx(67) };
            if (style === "check") c.show = onOff;
            for (var k in extra) c[k] = extra[k];
            out.push(c);
        }
        desc("Choose a tile size for My games & apps.");
        val(1, "drop", "Grid Tile size", "Tile size");
        desc("Choose a tile style for My games & apps.");
        val(1, "drop", "Grid Thumbnail", "Layout", { show: { "Tall": "Poster", "3D Box": "Poster", "Box Art": "Poster" } });
        desc("Choose what game tiles show.");
        val(1, "drop", "Grid art", "Tile art");
        val(2, "check", "Grid Game Logo", "Logo on tile");
        val(3, "drop", "Systems Tile titles", "Tile titles");
        desc("Choose how tiles look and how systems are ordered.");
        val(1, "check", "Tile Halo", "Frame glow");
        val(2, "drop", "System sort", "System row order");
        return out;
    }

    // (Build 426) General › Personalization › My background, as the
    // console's (P26): Solid colors and Custom image, then Show selected game
    // art and Restore default background, hub-sized tiles; the focused
    // tile's description as plain text in the next column (bgDescText); the
    // rest of backgroundModel after it, under a short card. The grid has one
    // gap, so empty spacer columns make the hub's 48 between columns.
    // backgroundModel stays the source of the keys and options (and Search's).
    readonly property bool bgIsDefault: {
        var e = settingsEpoch;
        return String(settingsStore.get("Home background color", "#3A3A3A")) === "Default"
            && homeValue({ key: "Custom Background", opts: optsOf(backgroundModel, "Custom Background") }) === "No";
    }
    function backgroundCells() {
        var m = backgroundModel, out = [], e = settingsEpoch, th = srow(66);
        function check(row, col, key, label) { out.push({ kind: "value", style: "check", row: row, col: col, key: key, label: label, opts: optsOf(m, key), show: onOff, h: th }); }
        out.push({ kind: "item", row: 0, col: 0, text: "Solid colors", key: "Home background color", bgAct: "solid", h: th });
        check(1, 0, "Custom Background", "Custom image");
        check(0, 2, "Showcase Background Art", "Show selected game art");
        // Greyed (a dim card) while the background is already the default.
        out.push({ kind: "item", row: 1, col: 2, text: "Restore default background", key: "Restore default background", bgAct: "restore", dim: bgIsDefault, h: th });
        out.push({ kind: "desc", row: 0, col: 6, text: "Home's background art: fallbacks, system tiles, motion and strength.", h: th });
        check(1, 6, "Screenshot Fallback", "Screenshot fallback");
        check(2, 6, "Randomize System Tile Fanart", "Random system fanart");
        check(3, 6, "Dynamic Background", "Dynamic background");
        out.push({ kind: "value", style: "drop", row: 4, col: 6, key: "Showcase Background Opacity", label: "Background opacity", opts: optsOf(m, "Showcase Background Opacity"), h: th });
        return out;
    }
    // The plain-text description beside the tiles: the focused control's.
    function bgDescText(c) {
        if (!c) return "";
        if (c.key === "Home background color") return "A plain colour behind Home: one of the console's, or your own. Fan art and your custom image cover it.";
        if (c.key === "Restore default background") return "Puts Home's background back to the theme's own: no solid colour and no custom image.";
        return hasInfo(c.key) ? infoText(c.key) : "";
    }

    // A Home value as its list row read it: the saved index, else the
    // default, so a setting never changed shows what Home uses.
    function homeValue(c) {
        if (promoBox(c.key) !== "") return promoValue(c.key);                  // (build 444)
        if (c.key === "Play cloud games with") return cloudPlayWith;
        var opts = c.opts.split(",");
        var i = settingsStore.has(c.key + "Index") ? (parseInt(settingsStore.get(c.key + "Index")) || 0)
                                                    : Math.max(0, opts.indexOf(String(settingDefaults[c.key])));
        return opts[Math.min(i, opts.length - 1)];
    }

    // (Build 444) Home's promo tile dropdowns. "Promo tile N" saves nothing
    // of its own: None is its "Home box: …" key at No (what it shows stays
    // saved); a choice is that key at Yes and, for tiles 2-4, "Home tile N"
    // at the choice. It shows None while the box key is No, else what
    // theme.qml shows (homeTile2/3/4), so every setup reads as before.
    function promoBox(key) {
        return key === "Promo tile 1" ? "Home box: Browse your games" : key === "Promo tile 2" ? "Home box: RetroAchievements"
             : key === "Promo tile 3" ? "Home box: Fanart slideshow" : key === "Promo tile 4" ? "Home box: Play something new" : "";
    }
    function promoValue(key) {
        var e = settingsEpoch;
        if (String(settingsStore.get(promoBox(key), "Yes")) !== "Yes") return "None";
        return key === "Promo tile 2" ? homeTile2 : key === "Promo tile 3" ? homeTile3 : key === "Promo tile 4" ? homeTile4 : "Browse your library";
    }
    function setPromo(key, value) {
        var box = promoBox(key);
        if (value === "None") { settingsStore.set(box, "No"); settingsStore.set(box + "Index", 1); return; }
        settingsStore.set(box, "Yes"); settingsStore.set(box + "Index", 0);
        var n = key.slice(-1);
        if (n === "1") return;
        var opts = optsOf(homeModel, key).split(",");                          // the tile's choices, then None
        settingsStore.set("Home tile " + n, value); settingsStore.set("Home tile " + n + "Index", opts.indexOf(value));
    }

    // ── Status bar: which pages show each item ──
    // The keys the theme reads (statusItemOn): "<item> on <page>" = Yes/No.
    readonly property var statusPages: ["Home", "Guide menu", "My games & apps", "Game details", "Settings", "RetroAchievements"]
    // (Build 448) What the list shows: the keys stay "<item> on Game details".
    readonly property var statusPageNames: ["Home", "Guide menu", "My games & apps", "Game Card", "Settings", "RetroAchievements"]
    function pagesSummary(item) {
        var e = settingsList.settingsVersion, on = [];
        for (var i = 0; i < statusPages.length; i++) if (settingsStore.get(item + " on " + statusPages[i], statusDefault(item, statusPages[i])) === "Yes") on.push(statusPageNames[i]);
        if (on.length === statusPages.length) return "All pages";
        if (on.length === 0) return "No pages";
        return on.length === 1 ? on[0] : on[0] + " +" + (on.length - 1);
    }

    // ── Moving about ──────────────────────────────────────────────────────
    function focusContent() {
        if (colorGrid.visible) { colorGrid.forceActiveFocus(); rebuildHelpbar(); return; }   // (build 424)
        if (!subOpen) { panelGrid.forceActiveFocus(); rebuildHelpbar(); return; }
        if (hubOpen) hubGrid.forceActiveFocus();
        else if (gridPage !== "") settingsGrid.forceActiveFocus();
        else settingsList.forceActiveFocus();
        rebuildHelpbar();
    }
    // Opens a panel's page (A on a panel, a deep link, a search result).
    function openPanelAt(ci, pi, row, hi) {
        if (ci < 0 || ci >= categories.length) return;
        var p = categories[ci].panels[pi]; if (!p) return;
        catIndex = ci; panelCur = pi;
        hubParent = null;
        startRow = -1;                                          // (build 472)
        libEntry = "";                                                          // (build 447) Library opens on its own page
        gridReturn = null; searchBack = null;                   // (build 422)
        if (p.page.hub && hi !== undefined && hi >= 0) { hubParent = p; hubCur = hi; p = p.page.hub[hi]; }
        openPanel = p;
        if (p.page.hub && !p.page.grid) { hubCur = 0; hubGrid.forceActiveFocus(); rebuildHelpbar(); return; }
        settingsList.settingsVersion++;
        settingsList.currentIndex = (row !== undefined && row >= 0) ? row : settingsList.firstSelectable();
        focusContent();
    }
    function openHubAt(hi) {
        var h = openPanel; if (!h || !h.page.hub || !h.page.hub[hi]) return;
        // (Build 421) Guide: the Guide on Customize the guide, over the hub.
        if (h.page.hub[hi].page.action === "guide") { hubCur = hi; openGuideCustomize(); return; }
        leaveOnClose = false;                                   // (build 417)
        hubParent = h; hubCur = hi;
        openPanel = h.page.hub[hi];
        settingsList.settingsVersion++;
        settingsList.currentIndex = settingsList.firstSelectable();
        focusContent();
    }
    function closePanel() {
        unlinkArmed = "";                                                        // (build 441)
        libEntry = "";                                                           // (build 447)
        // (Build 422) A Home setting opened from the results: back to them.
        if (gridReturn) {
            var g = gridReturn; gridReturn = null;
            hubParent = null; openPanel = searchPanel;
            settingsList.settingsVersion++;
            settingsList.currentIndex = g.row;
            focusContent();
            return;
        }
        // (Build 422) A page Search opened over Settings: back to Search.
        if (searchBack && openPanel === searchBack.target) { backToSearch(); return; }
        if (leaveOnClose) { leaveOnClose = false; previousScreen(); return; }     // (build 417)
        if (hubParent) {
            openPanel = hubParent; hubParent = null;
            // (Build 438) Back to Linked accounts: on that service's button.
            if (gridPage === "linked") {
                focusContent();
                var cs = settingsGrid.cells;
                for (var li = 0; li < cs.length; li++) if (cs[li].kind === "item" && cs[li].hubIndex === hubCur) { settingsGrid.current = li; break; }
                return;
            }
            hubGrid.forceActiveFocus(); rebuildHelpbar(); return;
        }
        openPanel = null;
        panelGrid.forceActiveFocus();
        rebuildHelpbar();
    }
    // A page by name (settingsStartPage: "Home", "Retro Achievements" …).
    // (Build 472) The open list page, on the row with this key. The list
    // can finish building after this (opened with Settings: it then starts
    // on its first row), so it also takes startRow as it completes.
    property int startRow: -1
    function focusRowNamed(key) {
        var m = currentPage ? currentPage.listmodel : null;
        if (!m) return;
        for (var i = 0; i < m.count; i++)
            if (m.get(i).settingName === key) {
                settingsList.currentIndex = i;
                startRow = i;
                return;
            }
    }
    function openPageNamed(name) {
        if (name === "Retro Achievements") name = "Sign-in & security";
        if (name === "Profile") name = "My profile";
        for (var c = 0; c < categories.length; c++)
            for (var p = 0; p < categories[c].panels.length; p++) {
                var pg = categories[c].panels[p].page;
                if (pg.pageName === name) { openPanelAt(c, p); return true; }
                if (pg.hub) for (var h = 0; h < pg.hub.length; h++)
                    if (pg.hub[h].page.pageName === name) {
                        // (build 421) Guide has no page: its hub, on its tile
                        if (pg.hub[h].page.action) { openPanelAt(c, p); hubCur = h; return true; }
                        openPanelAt(c, p, undefined, h); return true;
                    }
            }
        return false;
    }

    // (Build 432) The Volume page's slider: its search result opens the
    // page on the slider (there's no list form of one). (Build 436) Only
    // Menu Volume: the per-sound volumes are gone.
    function isSliderKey(k) { return k === "Menu Volume"; }
    // (Build 422) A of a Home result (grid "home"): the Home page, on that
    // setting; B comes back to the results (gridReturn).
    property var gridReturn: null
    function openGridHit(ci, pi, hi, key) {
        var back = { row: settingsList.currentIndex }, sb = searchBack;
        openPanelAt(ci, pi, -1, hi);
        gridReturn = back; searchBack = sb;
        for (var i = 0; i < settingsGrid.cells.length; i++) {
            var c = settingsGrid.cells[i];
            if (settingsGrid.interactive(c) && c.key === key) { settingsGrid.current = i; break; }
        }
    }

    // ── Search (Y) ────────────────────────────────────────────────────────
    // Every row of every panel, by its label; the matches open as a page
    // of their own, each row carrying where it lives.
    property string searchText: ""
    // (Build 471) A check row read the other way round, as its Home page cell
    // (onValue): Hide system apps is ticked when Show apps in Jump back in is No.
    function checkOnValue(name) { return name === "Show apps in Jump back in" ? "No" : "Yes"; }
    function searchFor(q) {
        q = (q || "").trim().toLowerCase();
        searchModel.clear();
        if (q === "") return;
        var seen = {};
        function add(m, ci, pi, grid, hub) {
            var where = categories[ci].name + " › " + categories[ci].panels[pi].title + (hub !== undefined ? " › " + categories[ci].panels[pi].page.hub[hub].title : "");
            for (var i = 0; i < m.count; i++) {
                var e = m.get(i);
                if (e.header === true || e.panel === true) continue;
                var lab = (e.label !== undefined && e.label !== "") ? e.label : e.settingName;
                var hay = (lab + " " + e.settingName + " " + where).toLowerCase();
                if (hay.indexOf(q) < 0) continue;
                var key = e.settingName + "|" + ci + "|" + pi;
                if (seen[key]) continue; seen[key] = true;
                searchModel.append({
                    settingName: e.settingName, label: lab, setting: e.setting || "",
                    header: false, panel: false, tip: e.tip === true, pages: e.pages === true,
                    item: e.item !== undefined ? e.item : "", inputType: e.inputType !== undefined ? e.inputType : "",
                    masked: e.masked === true, note: where,
                    ci: ci, pi: pi, grid: grid, hi: hub !== undefined ? hub : -1
                });
            }
        }
        for (var c = 0; c < categories.length; c++)
            for (var p = 0; p < categories[c].panels.length; p++) {
                var pg = categories[c].panels[p].page;
                if (pg.hub) {
                    for (var h = 0; h < pg.hub.length; h++) {
                        if (pg.hub[h].page.listmodel) add(pg.hub[h].page.listmodel, c, p, pg.hub[h].page.grid || "", h);   // (build 439) a service grid page
                        else if (pg.hub[h].page.grid === "home") add(homeModel, c, p, "home", h);     // (build 422)
                        else if (pg.hub[h].page.grid === "background") add(backgroundModel, c, p, "background", h);   // (build 426)
                    }
                    continue;
                }
                if (pg.listmodel) add(pg.listmodel, c, p, "");
                else if (pg.grid === "previews") add(previewsSettingsModel, c, p, "previews");
                else if (pg.grid === "library") add(librarySettingsModel, c, p, "library");
            }
    }
    readonly property var searchPanel: ({ title: "Search", icon: "search_round",
        page: { pageName: "Search results", listmodel: searchModel, lead: "Press A on a result to change it here (a Home setting opens the Home page on it); its row shows where the setting lives." } })
    // (Build 422) Y: the console's Search page (Global/XboxSearchPage.qml), as
    // everywhere else. Its Settings results open here (startReq below).
    function openSearch() {
        openLibrarySearch("");
    }
    // Settings' own search keyboard (before build 422; not reached from Y now).
    function openOwnSearch() {
        playAccept();
        editSettingName = "__search";
        editMasked = false;
        editText = searchText;
        kbOpen = true;
        var kb = credsKbLoader.item;
        kb.page = 0; kb.shifted = false; kb.row = 0; kb.col = 0;
        kb.forceActiveFocus();
    }
    function showSearch(q) {
        searchText = q;
        searchFor(q);
        openPanel = searchPanel;
        settingsList.settingsVersion++;
        settingsList.currentIndex = settingsList.firstSelectable();
        focusContent();
    }

    // Clickable prompts (theme.qml helpClick). B is left to mouseBack().
    function helpAction(button) {
        if (colorGrid.visible) return true;      // (build 424) its own keys
        if (kbOpen) return true;                  // the keyboard has its own keys
        if (xboxSignOpen) { if (button === "cancel") closeXboxSignIn(); return true; }
        if (infoOpen) { if (button === "cancel" || button === "details") { playBack(); closeInfo(); } return true; }
        if (optionPicker.visible) return true;
        if (button === "filters") { openSearch(); return true; }
        if (button === "details" && settingsList.activeFocus) {
            var i = settingsList.currentIndex, m = settingsList.model;
            var entry = (m && i >= 0 && i < m.count) ? m.get(i) : null;
            if (entry && hasInfo(entry.settingName)) {
                playToggle();
                openInfo(settingsList.currentItem ? settingsList.currentItem.displayLabel : entry.settingName, infoText(entry.settingName));
            }
            return true;
        }
        return false;
    }

    function mouseBack() {
        if (colorGrid.visible && !colorPicker.visible && !kbOpen) { playBack(); closeMyColor(); return; }   // (build 424)
        if (infoOpen)  { infoOpen = false; focusContent(); return; }
        if (optionPicker.visible) { playBack(); optionPicker.close(); return; }
        if (settingsGrid.editing) { playBack(); settingsGrid.editing = false; return; }
        if (subOpen) { playBack(); closePanel(); return; }
        if (!rail.activeFocus) { rail.forceActiveFocus(); rebuildHelpbar(); return; }   // panels -> rail
        previousScreen();
    }

    // What an option is called on screen. The stored value is unchanged.
    // Top-left profile: its "RetroAchievements" choice reads "Achievements"
    // (the profile it shows can be Xbox's, RA's or Steam's).
    function optionBlocked(name, v) {
        return name === "More fallback" && v === String(settingsStore.get("More section", "Developer"));
    }
    function shownOption(name, v) {
        if (name === "Xbox Logo" && v === "RetroAchievements") return "Achievements";
        // (build 383) Tall is shown as Poster; a saved 3D Box reads as Box Art.
        if (name === "Top row tiles") return v + " tiles";              // (build 422) as the console's dropdown
        if (v === "Tall") return "Poster";
        if (v === "3D Box") return "Box Art";
        return v === "Yes" ? "On" : v === "No" ? "Off" : v;
    }

    function infoText(name) {
        if (name === "Xbox sign-in")
            return "OpenXBL (default): sign up at xbl.io with your Microsoft account and PASTE the API key.\n\n"
                 + "Microsoft (advanced): signs in to Xbox Live directly, with a code at microsoft.com/link. Needs your own Azure app, which a personal account can't always create.";
        if (name === "Xbox client ID" || name === "Xbox: sign in")
            return "Microsoft sign-in (set Xbox sign-in to Microsoft). It needs your own Azure app:\n"
                 + "portal.azure.com › App registrations › New registration: Personal Microsoft accounts only, no redirect URI.\n"
                 + "Authentication › Allow public client flows: Yes.\n"
                 + "Copy the Application (client) ID from the app's Overview page and PASTE it here.\n\n"
                 + "Sign in shows a code to enter at microsoft.com/link (or scan the QR code).\n"
                 + "Unlink forgets the sign-in; you can also revoke it at account.microsoft.com › Privacy › Apps and services.";
        if (name === "Profile shown on Home")
            return "Whose profile the top-left of Home (with Top-left profile set to Achievements), the RetroAchievements page header and the Guide show.\n\n"
                 + "RetroAchievements: your RA username, avatar and Hardcore points.\nXbox: your gamertag, gamerpic and Gamerscore (Settings › Account › Xbox).\n"
                 + "Steam: your Steam name, avatar and achievements unlocked (Home only).\nAll: each profile you're signed in to, in turn, with a soft fade (Home only).\n\n"
                 + "A service you aren't signed in to is skipped. With Steam or All, the Achievements page header and the Guide show your RetroAchievements profile; on Achievements, Gaming's All view always shows each signed-in profile in turn.";
        // (Build 444) The promo tile dropdowns: what each choice shows, and None.
        if (name === "Promo tile 1")
            return "What the first promo tile under Jump back in shows\n\nBrowse your library: opens My games & apps\n\nNone: no tile here";
        if (/^Promo tile [234]$/.test(name))
            return infoText("Home tile " + name.slice(-1)) + "\n\nNone: no tile here";
        if (name === "Home tile 4") {
            return "What the fourth promo tile under Jump back in shows\n"
                 + "\n"
                 + "Xbox news: the latest posts from Xbox Wire, one at a time; A reads the story\n"
                 + "\n"
                 + "Play something new: a game from your library you've never played";
        }
        if (name === "News tile: show Xbox Wire label") {
            return "The news tile shows the story's picture and headline. On: the source's label (XBOX WIRE) in its corner too\n"
                 + "\n"
                 + "A opens the story in the reader";
        }
        if (name === "Browse your games: background") {
            return "What fills the first promo tile behind its controller\n"
                 + "\n"
                 + "Game art: one of your games' background art, a new one each time Home is built\n"
                 + "\n"
                 + "Collage: four of your games side by side (the ones you played last), as the console's tile does";
        }
        if (name === "Home tile 2") {
            return "What the second promo tile under Jump back in shows\n"
                 + "\n"
                 + "RetroAchievements: your RetroAchievements profile and the game you played last; A opens its progress\n"
                 + "\n"
                 + "Random genre: one of your library's genres, picked when Home opens, on Refresh and once a day, with its best-rated games; A opens Full library filtered to that genre";
        }
        if (name === "Home tile 3") {
            return "What the third promo tile under Jump back in shows\n"
                 + "\n"
                 + "Retro Game Pass: a slideshow of your own games' fanart; A opens the game. Choose which games and how often it changes below\n"
                 + "\n"
                 + "Game Pass: games just added to Xbox Cloud Gaming; A plays the game in the cloud (see Play cloud games with). Experimental: it reads Microsoft's unofficial catalog, which can change and stop working";
        }
        if (name === "Play cloud games with") {
            if (platform.isAndroid)
                return "How A on the Game Pass tile plays a game\n"
                     + "\n"
                     + "Better xCloud: the Better xCloud app (github.com/redphx/better-xcloud-android), if Pegasus lists it. It opens to its own home: find the game there\n"
                     + "\n"
                     + "Xbox app: the Xbox app, if Pegasus lists it. It opens to its home: find the game there\n"
                     + "\n"
                     + "Browser: xbox.com/play opens straight on the game\n"
                     + "\n"
                     + "Only the apps found on this device are offered";
            if (platform.isWindows)
                return "How A on the Game Pass tile plays a game\n"
                     + "\n"
                     + "Xbox app: opens the game's page in the Xbox app (msxbox://), where Play starts it in the cloud. If the link doesn't open, the browser is used\n"
                     + "\n"
                     + "Browser: xbox.com/play opens straight on the game";
            return "How A on the Game Pass tile plays a game\n"
                 + "\n"
                 + "Browser: xbox.com/play opens straight on the game. For a better experience, the Better xCloud userscript or extension (better-xcloud.github.io) adds controller and stream settings to it";
        }
        if (name === "UI Scale") {
            return "Makes the theme's text bigger and easier to read\n"
                 + "\n"
                 + "Standard fits everything on screen. Large makes labels, prompts and descriptions easier to read; headings and tile names grow less, so nothing runs out of room";
        }
        if (name === "Resolution") {
            return "How sharp the art is drawn, and how much the theme does ahead of time\n"
                 + "\n"
                 + "Ultra (4K): for big screens and powerful devices. Crisper art and icons, previews start sooner, smoother transitions\n"
                 + "High (1080p): the default\n"
                 + "Base (720p): lightest, for older or lower-powered devices. Art is a little softer\n"
                 + "\n"
                 + "Theme reload recommended";
        }
        if (name === "Video sharpen") {
            return "Sharpens Discover's video and the video in a game's media viewer\n"
                 + "\n"
                 + "Works at any resolution. Off by default";
        }
        if (name === "App drawer blur") {
            return "Blurs the screen behind the Guide while it's open\n"
                 + "\n"
                 + "The Xbox guide doesn't blur, so it's off by default. At Resolution Ultra the blur is drawn sharper; otherwise at half size (lighter on handhelds)";
        }
        if (name === "Launch screen delay") {
            return "How long the launch screen stays up before launching your game,app, or emulator";
        }
        if (name === "Hide button help") {
            return "Hides all help prompts";
        }
        if (name === "Xbox Logo") {
            return "Logo displayed on top left of the home page\n"
                 + "\n"
                 + " \u2022 Logo 1 - Xbox sphere and text\n"
                 + " \u2022 Logo 2 - Xbox sphere only\n"
                 + " \u2022 Achievements - Your profile: name, avatar and score (see Profile shown on Home; sign-in required)\n"
                 + " \u2022 None - Shows nothing";
        }
        if (name === "Logo Color Match") {
            return "Tints the Xbox logo in the top corner to match your accent color";
        }
        if (name === "Showcase Collections Art") {
            return "The picture used on Home page tiles\n"
                 + "\n"
                 + "The game's fanart or a screenshot";
        }
        if (name === "Hero box art") {
            return "The picture used on the large hero tile at the start of the Home page's system row";
        }
        if (name === "System sort") {
            return "How the system row is arranged";
        }
        if (name === "Showcase Background Art") {
            return "Shows the highlighted game's fanart as the Showcase background, crossfading as you move between games\n"
                 + "\n"
                 + "Turn it off for a plain background \u2014 or your own image, if Custom Background is on";
        }
        if (name === "Screenshot Fallback") {
            return "If a game has no fanart, shows one of its screenshots as the background instead\n"
                 + "\n"
                 + "Off leaves the background plain for those games \u2014 or shows your own image, if Custom Background is on";
        }
        if (name === "Randomize System Tile Fanart") {
            return "Picks a random image from the highlighted collection's own fanart each time, instead of always using the same one\n"
                 + "\n"
                 + "The pick comes from that collection's games, so it changes as you move along the system row\n"
                 + "\n"
                 + "Needs Showcase Background Art on";
        }
        if (name === "Custom Background") {
            return "Shows your own image behind the Showcase\n"
                 + "\n"
                 + "TO USE YOUR OWN\n"
                 + "Rename the image to background.png and put it in the theme's assets/images/backgrounds folder\n"
                 + "\n"
                 + "Entries that do have fanart cover it completely, so this works alongside Showcase Background Art rather than replacing it. Turn that off to see your image behind the whole Showcase";
        }
        if (name === "Dynamic Background") {
            return "Gives the fanart slow, gentle motion \u2014 a gradual zoom and drift\n"
                 + "\n"
                 + "Applies to custom background as well";
        }
        if (name === "Showcase Background Opacity") {
            return "Transparency of home page background art";
        }
        if (name === "Always show titles") {
            return "When a game's name shows on its tile, on the Home page and in the Library\n"
                 + "\n"
                 + "ON FOCUS shows the name only on the tile you're on\n"
                 + "\n"
                 + "ALWAYS shows every name\n"
                 + "\n"
                 + "NEVER shows none, even on the highlighted tile";
        }
        if (name === "System tile titles") {
            return "When a system's name shows on its tile in the Home page's system row\n"
                 + "\n"
                 + "ON FOCUS shows it only on the tile you're on\n"
                 + "\n"
                 + "ALWAYS shows every name\n"
                 + "\n"
                 + "NEVER shows none";
        }
        if (name === "Tile Halo") {
            return "The soft glow just outside the highlighted tile's frame, everywhere tiles appear";
        }
        if (name === "Frame counter") {
            return "Shows frames per second and the slowest frame in the top-left corner"
                 + "\n"
                 + "At 60 fps each frame has about 17 ms; a worst well past that is a visible stutter";
        }
        if (name === "Allow video thumbnails") {
            return "Plays a short preview video on the highlighted tile in the Home rows";
        }
        if (name === "Hide logo when thumbnail video plays" || name === "AllGames Grid hide logo on video"
            || name === "Systems Grid hide logo on video") {
            return "The tile's art always fades away when its preview plays; this hides the game's logo too";
        }
        if (name === "Systems Video preview") {
            return "Plays a short preview for the highlighted game when viewing a system (any system without its own settings)";
        }
        if (name === "AllGames Tile titles" || name === "Systems Tile titles") {
            return "When the game's name shows on its tile: on the highlighted tile, always, or never";
        }
        if (name === "AllGames Video preview") {
            return "Plays a short preview video on the highlighted tile in Full library";
        }
        if (name === "AllGames Tile Style") {
            return "The shape of each tile when viewing All Games";
        }
        if (name === "AllGames Tile Ratio") {
            return "How wide or tall All Games tiles are, as a proportion";
        }
        if (name === "AllGames Tile Art") {
            return "The picture used on All Games tiles";
        }
        if (name === "AllGames Tile Logo") {
            return "Shows the game's logo on each All Games tile";
        }
        if (name === "AllGames Items per row") {
            return "How many tiles fit across when viewing All Games. Fewer means bigger tiles";
        }
        if (name === "Grid Thumbnail") {
            return "The shape of each tile, for All games and every system that uses the default: square, poster or wide\n"
                 + "A system with its own settings can also use its box art";
        }
        if (name === "Grid Tile size") {
            return "How big the tiles are, for All games and every system that uses the default\n"
                 + "Smaller fits more across";
        }
        if (name === "Grid art") {
            return "The picture on the tiles, for All games and every system that uses the default";
        }
        if (name === "Grid Game Logo") {
            return "Shows the game's logo on each tile, for All games and every system that uses the default";
        }

        if (name === "Box Art") {
            return "How box art is drawn on the Game Card: flat, as a 3D box, or as a mix image";
        }
        if (name === "Media viewer video audio") {
            return "Sound for a video you open full screen from a game's card, and for the Watch tab on a game's achievements page. Off keeps it silent. Preview sound Off at the top mutes it too";
        }
        if (name === "Video previews") {
            return "Off stops every video preview at once: Home rows and the Library. Each screen keeps its own choice, so turning this back On restores them. Discover always plays";
        }
        if (name === "Preview sound") {
            return "Off mutes every preview, Discover included. Each screen keeps its own Sound choice, so turning this back On restores them";
        }
        if (name === "More section") {
            return "What the More panel on a game's card lists (20 games at most): other games by its developer or its publisher, or games of the same genre. For a genre like Action / Platformer, Full Genre matches the whole thing, Main Genre just Action, Sub Genre just Platformer. When there's nothing to list, Fallback to more section is tried next";
        }
        if (name === "More fallback") {
            return "What the More panel lists when More section shows finds nothing (or the game has no developer, publisher or genre to go by). If that finds nothing too, it keeps going: after Developer, Publisher then Full Genre; after Publisher, Developer then Full Genre; after a genre, Developer then Publisher; and last, Picked For You: random games from your library. The choice already picked in More section shows can't be picked here";
        }
        if (name === "Unrated games") {
            return "A game with no ESRB rating in its metadata (no valid x-esrb): Not rated block shows the NR (Not Rated) box and NOT RATED in the ESRB spot on its card; Hide shows nothing there";
        }
        if (name === "Game Background") {
            return "The picture behind the Game Card: a screenshot, the game's fanart, or its banner. A game with no banner shows its fanart instead";
        }
        if (name === "Blur Background") {
            return "Softens the background picture on the Game Card";
        }
        if (name === "Video thumbnail audio") {
            return "Audio played from preview videos on the Home page";
        }
        if (name === "Discover video audio") {
            return "Audio for the videos on the Discover page";
        }
        if (name === "All games menu video audio") {
            return "Audio played from preview videos in the All Games Menu (List & Grid modes)";
        }
        if (name === "App drawer source") {
            return "Which collection fills the App Drawer\n"
                 + "\n"
                 + "AUTO reads the collection named \u201cPC Apps\u201d (or with the shortname pcapps) \u2014 the starter files in extras/pc-apps make one\n"
                 + "\n"
                 + "Pick another collection if yours has a different name. It's always kept off the system row, and its genres pick the drawer tabs the same way";
        }
        if (name === "PC games in App Drawer") {
            return "Adds your PC game collections to the App Drawer's Games tab, so you can launch installed PC games from there too\n"
                 + "\n"
                 + "COVERS\n"
                 + "\u2022 What Pegasus imports from Steam, GOG and Lutris\n"
                 + "\u2022 Playnite's collections (named after the platform, like \u201cPC (Windows)\u201d)\n"
                 + "\u2022 Collections of your own with the shortname steam, gog, epic, heroic, lutris, pc, windows or linux\n"
                 + "\n"
                 + "Off by default: they're already in your library. Launchers themselves (the Steam app and so on) come from your PC Apps file, not from this";
        }
        if (name === "Show WiFi Indicator") {
            return "Shows a Wi-Fi symbol in the top corner";
        }
        if (name === "Show Battery Percentage") {
            return "What the battery shows in the top corner: just the icon, just the number, both, or nothing";
        }
        if (name === "Show Clock") {
            if (pgx) return "The clock in the top corner, on or off\n"
                          + "\n"
                          + "On Pegasus X the clock follows Android's own 12/24-hour setting, so 12hr and 24hr both show it as Android does";
            return "The clock in the top corner: 12-hour, 24-hour, or off";
        }
        if (name === "Headset pages") {
            if (pgx) return "Where the headset symbol shows while headphones, a Bluetooth headset or a USB headset is the audio output\n"
                          + "\n"
                          + "Crossed out while the sound is muted, with the headset's battery when Bluetooth reports it. Muted on the speaker shows a muted speaker";
            return "Where the headset symbol shows when a headset is connected\n"
                 + "\n"
                 + "Pegasus doesn't yet report the audio output, so the symbol stays off until a build does";
        }
        if (name === "Bluetooth pages") {
            return "Where the Bluetooth symbol shows while Bluetooth is on (with dots while something is connected)";
        }
        if (name === "Controllers pages") {
            return "Where a controller symbol shows for each controller you've connected (not the handheld's own), with its battery when Android reports it (Android 12 and later)";
        }
        if (name === "Heat warning pages") {
            return "Where the heat warning shows when the device runs severely hot\n"
                 + "\n"
                 + "While it's that hot the theme also turns off its heavier effects: the promo tiles' changes, the Guide menu blur and video previews";
        }
        if (name === "Theme build" || name === "Frontend" || name === "Features" || name === "Display" || name === "Library size")
            return diagnosticsText();
        if (name === "Write diagnostics to log")
            return "Writes the lines above to lastrun.log so you can send them with a bug report";
        return tipTexts.hasOwnProperty(name) ? tipTexts[name] : "";
    }

    // Text for a `tip: true` row with no text of its own in infoText(),
    // keyed by its settingName. infoText() falls back to this, and hasInfo()
    // checks it, so tips use the same More info panel as settings. (Build 429:
    // the Tips & tricks page is gone, and with it every entry here; Console
    // info's "Write diagnostics to log" has its own text in infoText().)
    readonly property var tipTexts: ({})

    // Cheap yes/no test. infoText() concatenates a lot of literals to build its
    // result, which is wasteful when all that's needed is whether one exists.
    // Mouse back button: mirrors B.
    // Clickable prompts (theme.qml helpClick). The grid answers its own
    // A and X; this is the list's More info. B is left to mouseBack().
    // A row's choices; most are fixed in its ListElement, a few depend on
    // the device.
    function rowOptions(name, setting) {
        if (name === "Play cloud games with") return cloudPlayOptions;
        // (Build 452) Home rows: Box Art only when the row's Content is System.
        var hm = /^Collection (\d) - Thumbnail$/.exec(name);
        if (hm) {
            var hv = settingsList.settingsVersion;
            if (String(settingsStore.get("Collection " + hm[1])) !== "System")
                return String(setting).split(',').filter(function(o) { return o !== "Box Art"; });
        }
        return String(setting).split(',');
    }
    // Rows that do something (action: true) and the line under their name.
    function runAction(name) {
        if (unlinkName(name) !== "") { unlinkRow(unlinkName(name)); return; }      // (build 441)
        if (name === "Magnifier: turn on") { openMagnifier(); return; }          // (build 433)
        if (name === "Home background color") { openSolidColors(); return; }      // (build 425)
        if (name === "Steam: test connection") steamData.testConnection();
        else if (name === "Xbox: sign in") openXboxSignIn();
        else if (name === "Twitch: sign in") { if (twitchData.signState === "code" || twitchData.signState === "starting") twitchData.cancelSignIn(); else twitchData.startSignIn(); }
        else if (name === "Discord: send test") discordData.sendTest();
        else if (name === "Xbox: test connection") xboxData.testConnection();
        // (Build 430) Once it has results, A copies them (X tests again).
        else if (name === "Xbox: test social") { if (probeReady) copyProbe(); else { probeCopied = false; xboxData.probeSocial(); } }
        // (Build 361) The page where each credential is got, in the browser.
        else if (keyUrl(name) !== "") Qt.openUrlExternally(keyUrl(name));
    }
    function keyUrl(name) {
        if (name === "RA: get key") return "https://retroachievements.org/settings";
        if (name === "Steam: get key") return "https://steamcommunity.com/dev/apikey";
        if (name === "Xbox: get key") return settingsStore.get("Xbox sign-in", "OpenXBL") === "Microsoft" ? "https://entra.microsoft.com" : "https://xbl.io/login";
        if (name === "Twitch: get client ID") return "https://dev.twitch.tv/console";
        return "";
    }
    function actionText(name) {
        if (name === "Magnifier: turn on") return "Or: Guide \u203A Profile & system \u203A Magnifier";
        if (name === "Home background color") {                                     // (build 425)
            var ep = settingsEpoch, hb = String(settingsStore.get("Home background color", "#3A3A3A"));
            return hb === "Custom" ? "Custom (" + (normalizeHex(settingsStore.get("Home background custom", "")) || "not set") + ")" : hb;
        }
        if (name === "RA: get key") return "retroachievements.org \u203A Settings \u203A Keys";
        if (name === "Steam: get key") return "steamcommunity.com/dev/apikey";
        if (name === "Xbox: get key") return settingsStore.get("Xbox sign-in", "OpenXBL") === "Microsoft"
            ? "entra.microsoft.com \u203A App registrations \u203A your app" : "xbl.io: sign in, then copy the API key";
        if (name === "Twitch: get client ID") return "dev.twitch.tv/console \u203A Applications";
        if (name === "Steam: test connection") {
            if (steamData.testState === "") return steamData.configured ? "Check the key and profile with Steam" : "Enter the key and profile first";
            return steamData.testText;          // the ✓ / ✗ is an icon (statusMark), not a glyph Android lacks
        }
        if (name === "Twitch: sign in") {
            if (twitchData.signState === "code") return "Enter " + twitchData.userCode + " at " + twitchData.verifyUrl + "  \u00B7  A cancels";
            if (twitchData.signState === "starting" || twitchData.signState === "fail") return twitchData.signText;
            return twitchData.signedIn ? "Signed in as " + (twitchData.auth.name || twitchData.auth.login) + "  \u00B7  sign in again"
                 : twitchData.configured ? "Shows a code to enter at twitch.tv/activate" : "Enter the Client ID first";
        }
        if (name === "Discord: send test")
            return discordData.testState !== "" ? discordData.testText : discordData.configured ? "Posts one line to your channel" : "Paste the webhook URL first";
        if (name === "Xbox: sign in")
            return xboxData.signedIn && !xboxData.useOpenxbl ? "Signed in as " + (xboxData.gamertag || xboxData.auth.gtg || "…") + "  ·  sign in again"
                 : xboxData.clientIdOk ? "Shows a code to enter at microsoft.com/link" : "Enter the client ID first";
        if (name === "Xbox: test connection") {
            if (xboxData.testState === "") return xboxData.useOpenxbl ? (xboxData.configured ? "Check the key (3 requests)" + (xboxData.rateLeft >= 0 ? "  \u00B7  " + xboxData.rateLeft + " left this hour" : "") : "Paste the OpenXBL key first")
                                                 : xboxData.signedIn ? "Check each sign-in step with Xbox Live" : "Sign in first";
            return xboxData.testText;
        }
        if (name === "Xbox: test social") {
            if (xboxData.probeState === "") return !xboxData.useOpenxbl ? "OpenXBL only" : xboxData.configured ? "Tries 8 OpenXBL routes once each" : "Paste the OpenXBL key first";
            if (probeReady) return probeCopied ? "Copied to the clipboard" : "A: copy results  X: test again";
            return xboxData.probeText;
        }
        if (unlinkName(name) !== "") return unlinkText(name);                     // (build 441)
        return "";
    }

    function settingDisabled(settingName) {
        // Nothing to show until there's a name.
        if (settingName === "Show your name") return yourName === "";
        // Xbox: the rows of the sign-in method not in use.
        if (settingName === "Xbox client ID" || settingName === "Xbox: sign in") return settingsStore.get("Xbox sign-in", "OpenXBL") !== "Microsoft";
        if (settingName === "OpenXBL API key") return settingsStore.get("Xbox sign-in", "OpenXBL") === "Microsoft";
        // Retro Game Pass' rows only matter while the third tile shows it;
        // the cloud-play row only while it shows Game Pass.
        if (settingName === "Retro Game Pass: games from" || settingName === "Retro Game Pass: change every")
            return settingsStore.get("Home tile 3", "Game Pass") === "Game Pass";
        if (settingName === "Play cloud games with")
            return settingsStore.get("Home tile 3", "Game Pass") !== "Game Pass";
        if (settingName === "News tile: show Xbox Wire label")
            return settingsStore.get("Home tile 4", "Xbox news") === "Play something new";
        // All games' tile rows: Box Art greys art + logo; Square greys ratio.
        if (settingName === "AllGames Tile Style" || settingName === "AllGames Tile Ratio"
            || settingName === "AllGames Tile Art" || settingName === "AllGames Tile Logo"
            || settingName === "AllGames Items per row" || settingName === "AllGames Tile titles") {
            var agShape = settingsStore.get("AllGames Tile Style", "Wide");
            if (settingName === "AllGames Tile Art" || settingName === "AllGames Tile Logo") return agShape === "Box Art" || agShape === "3D Box";
            if (settingName === "AllGames Tile Ratio") return agShape === "Square";
            return false;
        }

        if (settingName === "Randomize System Tile Fanart" || settingName === "Screenshot Fallback") {
            var bgArt  = settingsStore.get("Showcase Background Art", "Yes");
            return bgArt === "No";
        }

        // Small helper: current value of another row, with its default.
        function mem(k, d) { return settingsStore.get(k, d); }

        // Dynamic Background moves whichever background is showing — fanart
        // or the custom image — so it's only inert when neither is.
        if (settingName === "Dynamic Background")
            return mem("Showcase Background Art", "Yes") === "No" && mem("Custom Background", "No") === "No";
        // Opacity applies to fanart AND the custom image; inert only when neither shows.
        if (settingName === "Showcase Background Opacity")
            return mem("Showcase Background Art", "Yes") === "No" && mem("Custom Background", "No") === "No";

        // (Build 437) Nothing on the Volume page greys for the sound master:
        // Mute is gone, and the navigation volume at 0% greys nothing.

        // Logo tint only applies to the Xbox logos — not to None,
        // and not to the RetroAchievements logo, which keeps its own colors.
        if (settingName === "Logo Color Match") {
            var xl = mem("Xbox Logo", "Logo1");
            return xl === "None" || xl === "RetroAchievements";
        }

        // Previews & sound masters: Off greys every screen's row it covers.
        var previewKeys = ["Allow video thumbnails", "AllGames Video preview", "Systems Video preview"];
        var soundKeys = ["Video thumbnail audio", "All games menu video audio", "Systems video audio", "Discover video audio"];
        var hideKeys = ["Hide logo when thumbnail video plays", "AllGames Grid hide logo on video",
                        "AllGames List hide on video", "Systems Grid hide logo on video",
                        "Systems List hide on video"];
        var previewsOff = mem("Video previews", "No") === "No";
        if (previewsOff && (previewKeys.indexOf(settingName) !== -1 || hideKeys.indexOf(settingName) !== -1)) return true;
        if (soundKeys.indexOf(settingName) !== -1) {
            if (mem("Preview sound", "No") === "No") return true;
            if (previewsOff && settingName !== "Discover video audio") return true;   // Discover always plays
        }
        // Previews & sound: each screen's Sound and "while it plays"
        // rows do nothing while that screen's Preview is off.
        if (settingName === "Hide logo when thumbnail video plays" || settingName === "Video thumbnail audio")
            return mem("Allow video thumbnails") === "No";
        if (settingName === "All games menu video audio"
            || settingName === "AllGames Grid hide logo on video"
            || settingName === "AllGames List hide on video")
            return mem("AllGames Video preview") === "No";
        if (settingName === "Systems video audio"
            || settingName === "Systems Grid hide logo on video"
            || settingName === "Systems List hide on video")
            return mem("Systems Video preview") === "No";

        // A collection set to None has no thumbnail to configure.
        var cm = settingName.match(/^(Collection \d) - Thumbnail$/);
        if (cm && mem(cm[1], "") === "None") return true;
        // Grid art / Grid Game Logo only apply to the Wide/Tall/Square
        // tile styles — Box Art tiles always show the box art itself,
        // so there's no art-source or logo-overlay choice to make.
        // Box Art shape shows the box itself, so the art-source and logo
        // rows have nothing to act on. Ratio and tiles-per-row stay live.
        if (settingName === "Grid art" || settingName === "Grid Game Logo") {
            var gth2 = settingsStore.get("Grid Thumbnail");
            return gth2 === "Box Art" || gth2 === "3D Box";
        }
        return false;
    }

    function hasInfo(name) {
        return name === "Xbox sign-in" || name === "Xbox client ID" || name === "Xbox: sign in" || name === "Profile shown on Home"
            || name === "Home tile 4" || name === "Home tile 3" || name === "Home tile 2"
            || /^Promo tile [1-4]$/.test(name) || name === "News tile: show Xbox Wire label" || name === "Browse your games: background" || name === "Play cloud games with"
            || name === "Theme build" || name === "Frontend" || name === "Features"
            || name === "Display" || name === "Library size" || name === "Write diagnostics to log"
            || name === "UI Scale"
            || name === "Resolution" || name === "Video sharpen"
            || name === "App drawer blur"
            || name === "Launch screen delay"
            || name === "Hide button help"
            || name === "Xbox Logo"
            || name === "Logo Color Match"
            || name === "Showcase Collections Art"
            || name === "Hero box art"
            || name === "System sort"
            || name === "Showcase Background Art"
            || name === "Screenshot Fallback"
            || name === "Randomize System Tile Fanart"
            || name === "Custom Background"
            || name === "Dynamic Background"
            || name === "Showcase Background Opacity"
            || name === "Always show titles"
            || name === "System tile titles"
            || name === "Tile Halo"
            || name === "Frame counter"
            || name === "Allow video thumbnails"
            || name === "Hide logo when thumbnail video plays"
            || name === "AllGames Video preview"
            || name === "AllGames Grid hide logo on video" || name === "Systems Grid hide logo on video"
            || name === "Systems Video preview"
            || name === "AllGames Tile titles" || name === "Systems Tile titles"
            || name === "AllGames Tile Style"
            || name === "AllGames Tile Ratio"
            || name === "AllGames Tile Art"
            || name === "AllGames Tile Logo"
            || name === "AllGames Items per row"
            || name === "Grid Thumbnail"
            || name === "Grid Tile size"
            || name === "Grid art"
            || name === "Grid Game Logo"
            || name === "Box Art"
            || name === "Game Background"
            || name === "Unrated games"
            || name === "More section"
            || name === "More fallback"
            || name === "Blur Background"
            || name === "Video thumbnail audio"
            || name === "Discover video audio"
            || name === "All games menu video audio"
            || name === "PC games in App Drawer"
            || name === "App drawer source"
            || name === "Show WiFi Indicator"
            || name === "Show Battery Percentage"
            || name === "Show Clock"
            || name === "Headset pages" || name === "Bluetooth pages" || name === "Controllers pages" || name === "Heat warning pages"
            || tipTexts.hasOwnProperty(name);
    }

    property real itemheight: srow(45)   // ~68 px at 1080p; grows (less than the text) with UI Scale
    // Text drawn straight on the backdrop (title, rail, page lead); text on
    // the dark cards stays white.
    readonly property color settingsTextColor: settingsBgLight ? "#101010" : "white"
    readonly property color settingsDimColor:  settingsBgLight ? "#3a3a3a" : "#a9a9a9"

    // ── On-screen keyboard for text fields (RA credentials) ───────────────
    // Fully controller-driven. NO native Android TextInput/IME (no blue box).
    property bool   kbOpen:          false
    property string editText:        ""
    property string editSettingName: ""
    property bool   editMasked:      false
    property int    memRevision:     0   // bump to refresh displayed values
    // Only the two RA fields are text inputs, so an edit always means RA creds changed.
    onMemRevisionChanged: cheevosData.verify()

    function openEditor(name, masked, keyboard) {
        // Custom color opens the picker; its "Enter a hex code" comes back
        // here with keyboard set.
        if (name === "Custom accent" && !keyboard) {
            pickerFor = "accent";                                                   // (build 425)
            colorPicker.open(settingsStore.get("Custom accent", ""));
            rebuildHelpbar();
            return;
        }
        editSettingName = name;
        editMasked = masked;
        editText = settingsStore.get(name, "");
        kbOpen = true;             // builds the keyboard (credsKbLoader)
        var kb = credsKbLoader.item;
        kb.page = 0;               // always start on the letters page
        kb.shifted = false;
        kb.row = 0;
        kb.col = 0;
        kb.forceActiveFocus();
    }
    // Resolve a controller action to its glyph file (assets/images/controller/<hex>.png)
    function fpBtnArt(action) {
        var bm;
        if      (action === "accept")   bm = api.keys.accept;
        else if (action === "cancel")   bm = api.keys.cancel;
        else if (action === "filters")  bm = api.keys.filters;
        else if (action === "details")  bm = api.keys.details;
        else if (action === "pageUp")   bm = api.keys.pageUp;
        else if (action === "pageDown") bm = api.keys.pageDown;
        else                            bm = api.keys.accept;
        for (var i = 0; i < bm.length; i++) {
            if (bm[i].name().includes("Gamepad")) {
                var v = bm[i].key.toString(16);
                return v.substring(v.length - 1, v.length);
            }
        }
        return "0";
    }

    function closeEditor() {
        kbOpen = false;
        if (colorPicker.visible) colorPicker.forceActiveFocus();
        else focusContent();
    }

    // Settings background: your Color Background, live (the cards stay dark,
    // as on the Xbox; text drawn straight on the backdrop turns dark on the
    // light ones — settingsBgLight).
    Rectangle {
        anchors.fill: parent
        color: settingsBg
        z: -10
    }


    // ═════════════════════════════════════════════════════════════════════
    // Layout. Measured from the console (1080p): the rail is 480 wide, its
    // header line and the page title sit 86 px down, the rail's rows are
    // 67 px apart with their text 108 px in, the panels are 438 x 133 with
    // 15 px between them starting 195 px down, and a sub page is the panel's
    // name as its title, its controls on the left and the focused control's
    // description on the right.
    // ═════════════════════════════════════════════════════════════════════
    readonly property real railW:    vpx(320)
    readonly property real topLine:  vpx(57)      // the header line's centre
    readonly property real railTextX: vpx(72)
    readonly property real titleX:   railW + vpx(33)
    readonly property real panelsX:  railW + vpx(52)
    readonly property real panelW:   vpx(292)
    readonly property real panelH:   srow(89)
    readonly property real panelGap: vpx(10)
    readonly property real panelsTop: vpx(130)

    // ── The rail (top level) ──────────────────────────────────────────────
    Rectangle {
    id: railBg
        anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
        width: railW
        visible: !subOpen
        color: menuPal.light ? "#EAEAEA" : "#1B1B1B"
        Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: Math.max(1, vpx(1)); color: menuPal.divider }
    }
    // Gear + who's signed in, on the header line.
    Row {
    id: railHeader
        visible: !subOpen
        x: railTextX - vpx(2); y: topLine - height / 2
        spacing: vpx(10)
        // Signed in = credentials saved (verify() only runs after they're edited), as Home reads it.
        readonly property bool signedIn: cheevosData.raUserName !== ""
        readonly property string who: cheevosData.verifyState === "ok" && cheevosData.verifyName !== "" ? cheevosData.verifyName : cheevosData.raUserName
        Image {
            anchors.verticalCenter: parent.verticalCenter
            width: vpx(22); height: width
            source: "../assets/images/fluent/settings.svg"
            sourceSize: Qt.size(vpx(44), vpx(44))
            smooth: true
            layer.enabled: settingsBgLight
            layer.effect: ColorOverlay { color: settingsTextColor }
        }
        // The console's gamerpic: your RA avatar, round, beside the gear.
        Item {
            visible: railHeader.signedIn
            anchors.verticalCenter: parent.verticalCenter
            width: vpx(26); height: width
            Rectangle { anchors.fill: parent; radius: width / 2; color: menuPal.light ? "#D0D0D0" : "#3A3A3A"; visible: avatarImg.status !== Image.Ready
                Text { anchors.centerIn: parent; text: railHeader.signedIn ? railHeader.who.charAt(0).toUpperCase() : ""; color: menuPal.ink; font.family: subtitleFont.name; font.pixelSize: spx(13); font.bold: true } }
            Image {
            id: avatarImg
                anchors.fill: parent
                source: cheevosData.avatarUrl
                fillMode: Image.PreserveAspectCrop
                smooth: true; asynchronous: true
                sourceSize { width: hrpx(52); height: hrpx(52) }
                visible: status === Image.Ready
                layer.enabled: status === Image.Ready
                layer.effect: OpacityMask { maskSource: Rectangle { width: avatarImg.width; height: avatarImg.height; radius: width / 2 } }
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: railHeader.signedIn ? railHeader.who : "XBSX|Experience"
            color: settingsTextColor
            font.family: subtitleFont.name
            font.pixelSize: spx(16)
            width: railW - railTextX - vpx(20) - (railHeader.signedIn ? vpx(36) : 0)
            elide: Text.ElideRight
        }
    }
    ListView {
    id: rail
        visible: !subOpen
        focus: true
        anchors { top: parent.top; topMargin: vpx(117); bottom: parent.bottom; bottomMargin: helpMargin; left: parent.left }
        width: railW
        spacing: 0
        model: categories
        interactive: false
        delegate: Item {
            readonly property bool selected: ListView.isCurrentItem
            readonly property bool railFocused: selected && rail.activeFocus
            width: railW; height: srow(45)
            // The console: a solid block in your color, no frame; a little
            // darker while the page, not the rail, has focus.
            Rectangle { anchors.fill: parent; visible: selected; color: theme.accent; opacity: railFocused ? 1 : 0.62 }
            Text {
                anchors { left: parent.left; leftMargin: railTextX; verticalCenter: parent.verticalCenter }
                text: modelData.name
                color: selected ? (accentIsLight ? "#111111" : "white") : (settingsBgLight ? "#1a1a1a" : "#d2d2d2")
                width: parent.width - railTextX - vpx(12)
                elide: Text.ElideRight
                font.family: subtitleFont.name
                font.pixelSize: spx(17.5)
            }
            MouseArea {
            id: railMouse
                anchors.fill: parent
                hoverEnabled: settings.MouseHover == "Yes"
                // (a tap "enters" as it presses: onClicked plays its click)
                onEntered: if (!selected) { playNavHover(railMouse); rail.currentIndex = index; }
                onClicked: { playNav(); rail.currentIndex = index; focusContent(); }
            }
        }
        onCurrentIndexChanged: { catIndex = currentIndex; panelCur = 0; }
        Keys.onUpPressed:   { playNav(); if (currentIndex === 0) currentIndex = count - 1; else decrementCurrentIndex(); }
        Keys.onDownPressed: { playNav(); if (currentIndex === count - 1) currentIndex = 0; else incrementCurrentIndex(); }
        Keys.onRightPressed: { playNav(); focusContent(); }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; playAccept(); focusContent(); }
            else if (api.keys.isCancel(event)) { event.accepted = true; previousScreen(); }
            else if (api.keys.isFilters(event)) { event.accepted = true; openSearch(); }
        }
        onActiveFocusChanged: rebuildHelpbar()
    }
    readonly property color accentColor: theme.accent   // a color, so .r/.g/.b exist (theme.accent is a string)
    readonly property bool accentIsLight: (0.299 * accentColor.r + 0.587 * accentColor.g + 0.114 * accentColor.b) > 0.62

    // Clock / battery / Wi-Fi, top right, as on every other screen.
    StatusCluster { page: "Settings"; anchors.fill: parent; z: 50; dark: settingsBgLight }

    // ── The page title ────────────────────────────────────────────────────
    // On a sub page: the category in bold, then the page ("Accessibility Audio").
    Row {
    id: pageTitle
        x: subOpen ? railTextX : titleX
        y: topLine - height / 2
        spacing: vpx(12)
        Text {
            text: subOpen && openPanel !== searchPanel ? currentCat.name : (currentPage ? (currentPage.heading || currentPage.pageName) : currentCat.name)
            color: settingsTextColor
            font.family: titleFont.name
            font.pixelSize: spx(31)
            font.bold: subOpen && openPanel !== searchPanel
        }
        Text {
            visible: subOpen && openPanel !== searchPanel
            // (Build 447) An override's page: the system's name, or All games.
            text: gridPage === "library" && libEntry !== "" ? libEntryName(libEntry) : currentPage ? (currentPage.heading || currentPage.pageName) : ""
            color: settingsTextColor
            font.family: titleFont.name
            font.pixelSize: spx(31)
            width: Math.max(0, root.width - pageTitle.x - vpx(240) - x)
            elide: Text.ElideRight
        }
    }

    // ── The panels (top level) ────────────────────────────────────────────
    FocusScope {
    id: panelGrid
        visible: !subOpen
        x: panelsX; y: panelsTop
        width: parent.width - x - vpx(40)
        height: parent.height - y - helpMargin
        readonly property int cols: 2
        readonly property int n: currentCat.panels.length
        Repeater {
            model: currentCat.panels
            delegate: Item {
                readonly property bool cur: index === panelCur
                readonly property bool lit: cur && panelGrid.activeFocus
                x: (index % panelGrid.cols) * (panelW + panelGap)
                y: Math.floor(index / panelGrid.cols) * (panelH + panelGap)
                width: panelW; height: panelH
                Rectangle {
                    anchors.fill: parent
                    radius: vpx(3)
                    color: lit ? menuPal.cardSel : menuPal.card
                    // The icon's darker block on the left.
                    Rectangle {
                        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                        width: parent.height
                        radius: vpx(3)
                        color: menuPal.light ? "#E4E4E4" : "#232323"
                        Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: vpx(3); color: parent.color }
                        // A service's own logo file (assets/images/sources) in
                        // place of the plain icon, when there is one.
                        readonly property string logoKey: modelData.title === "RetroAchievements" ? "ra" : modelData.title === "Steam" ? "steam" : modelData.title === "Xbox" ? "xbox" : modelData.title === "Twitch" ? "twitch" : modelData.title === "Discord" ? "discord" : ""
                        readonly property bool hasLogo: logoKey !== "" && sourceLogos.url(logoKey) !== ""
                        // (The files are white: dark on the light menu, as the icons.)
                        SourceLogo { visible: parent.hasLogo; anchors.centerIn: parent; key: parent.logoKey; size: vpx(30)
                                     layer.enabled: menuPal.light; layer.effect: ColorOverlay { color: "#1A1A1A" } }
                        Image {
                            visible: !parent.hasLogo
                            anchors.centerIn: parent
                            // (Build 443) An icon with a "/" is a full path (the Guide's
                            // controller); else a fluent name, as before. iconScale: a
                            // per-tile size, for a file that fills more of its box.
                            width: vpx(30) * (modelData.iconScale || 1); height: width
                            source: modelData.icon.indexOf("/") >= 0 ? modelData.icon : "../assets/images/fluent/" + modelData.icon + ".svg"
                            sourceSize: Qt.size(vpx(60), vpx(60))
                            smooth: true
                            layer.enabled: menuPal.light
                            layer.effect: ColorOverlay { color: "#1A1A1A" }
                        }
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: parent.height + vpx(16); right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                        text: modelData.title
                        color: menuPal.ink
                        font.family: subtitleFont.name
                        font.pixelSize: spx(17)
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }
                Loader {
                    anchors.fill: parent
                    active: lit
                    z: 2
                    sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(3); glowStrength: tileHaloLive ? 0.45 : 0 } }
                }
                // Experimental (build 364): Steam, Xbox, Twitch (build 369)
                // and Discord say so in a tooltip above the panel while it's
                // focused (the Guide's tooltip: white outline, dark fill, the
                // pointer below). RetroAchievements doesn't.
                Loader {
                    active: lit && (modelData.title === "Steam" || modelData.title === "Xbox" || modelData.title === "Twitch" || modelData.title === "Discord")
                    z: 3
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.top
                    anchors.bottomMargin: vpx(3)
                    sourceComponent: Item {
                    id: expTip
                        readonly property real point: vpx(5)
                        readonly property real bodyH: Math.ceil(expText.implicitHeight + vpx(8))
                        width: Math.ceil(expText.implicitWidth + vpx(16))
                        height: bodyH + point
                        Canvas {
                            anchors.fill: parent
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()
                            onPaint: {
                                var c = getContext("2d"), lw = Math.max(1, Math.round(vpx(1)));
                                var th = lw / 2, r = vpx(3), p = expTip.point, tw = width - th, b = expTip.bodyH - th, q = width / 2;
                                c.reset();
                                c.beginPath();
                                c.moveTo(th + r, th);
                                c.lineTo(tw - r, th); c.quadraticCurveTo(tw, th, tw, th + r);
                                c.lineTo(tw, b - r); c.quadraticCurveTo(tw, b, tw - r, b);
                                c.lineTo(q + p, b); c.lineTo(q, b + p); c.lineTo(q - p, b);
                                c.lineTo(th + r, b); c.quadraticCurveTo(th, b, th, b - r);
                                c.lineTo(th, th + r); c.quadraticCurveTo(th, th, th + r, th);
                                c.closePath();
                                c.fillStyle = "#1E1E1E";
                                c.fill();
                                c.lineWidth = lw;
                                c.strokeStyle = "#FFFFFF";
                                c.stroke();
                            }
                        }
                        Text {
                        id: expText
                            x: vpx(8); y: vpx(4)
                            text: "Experimental"
                            color: "#FFFFFF"
                            font.family: subtitleFont.name
                            font.pixelSize: spx(14)
                        }
                    }
                }
                MouseArea {
                id: panelMouse
                    anchors.fill: parent
                    hoverEnabled: settings.MouseHover == "Yes"
                    // (a tap "enters" as it presses: onClicked plays the accept)
                    onEntered: { if (!panelGrid.activeFocus) panelGrid.forceActiveFocus(); if (panelCur !== index) { playNavHover(panelMouse); panelCur = index; } }
                    onClicked: { panelCur = index; playAccept(); openPanelAt(catIndex, index); }
                }
            }
        }
        function move(d) {
            var i = panelCur + d;
            if (i < 0 || i >= n) return false;
            panelCur = i; playNav(); return true;
        }
        Keys.onLeftPressed:  { if (panelCur % cols === 0) { playNav(); rail.forceActiveFocus(); rebuildHelpbar(); } else move(-1); }
        Keys.onRightPressed: { if (panelCur % cols !== cols - 1) move(1); }
        Keys.onUpPressed:    { move(-cols); }
        Keys.onDownPressed:  { move(cols); }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; playAccept(); openPanelAt(catIndex, panelCur); }
            else if (api.keys.isCancel(event)) { event.accepted = true; playBack(); rail.forceActiveFocus(); rebuildHelpbar(); }
            else if (api.keys.isFilters(event)) { event.accepted = true; openSearch(); }
        }
        onActiveFocusChanged: rebuildHelpbar()
    }

    // ── A sub page: controls left, description right ──────────────────────
    readonly property real subTop: panelsTop
    readonly property real listW: vpx(420)
    // (Build 423) My color & theme, as the console's (P16): one column of
    // hub-sized tiles, the focused tile's description as plain text beside it.
    readonly property bool colorPage: !!currentPage && currentPage.pageName === "My color & theme"
    readonly property real colorTileW: vpx(294)
    function colorTileDesc(name) {
        if (name === "Color Layout") return "Pick the accent colour used for focus, buttons and highlights.";
        if (name === "Color Background") return "Choose Dark or Light for the menus.";
        return "";
    }
    // The focus frame reaches this far past a control (Global/FocusFrame
    // reach, plus one): every clipping view pads by it.
    readonly property real glowPad: vpx(13)
    Item {
    id: content
        visible: subOpen
        x: railTextX; y: subTop
        width: parent.width - x - vpx(40)
        height: parent.height - y - helpMargin
    }

    // ── A hub page (the console's Personalisation, P02 / C01): plain panels
    // filled column by column, three to a column, each opening its own page.
    // Build 421: placed from a slot list, not the hub's order (which search
    // and the hub indexes keep): column 1 Home, Guide, Games & apps; column 2
    // My profile, My color & theme, My background; column 3 Home rows (where
    // the console has My home XBOX). 441 x 99 at 1080p, columns 513 apart,
    // rows 115 apart. A hub without a slot list fills columns in order. ───
    FocusScope {
    id: hubGrid
        visible: subOpen && hubOpen
        anchors.fill: content
        readonly property int rows: 3
        readonly property var items: hubOpen ? currentPage.hub : []
        readonly property int n: items.length
        readonly property real w: vpx(294)
        readonly property real h: srow(66)
        readonly property real colGap: vpx(48)
        readonly property real rowGap: vpx(10)
        // Each hub entry's [column, row], by its title.
        readonly property var slotOf: ({ "Home": [0, 0], "Guide": [0, 1], "Games & apps": [0, 2],
                                         "My profile": [1, 0], "My color & theme": [1, 1], "My background": [1, 2],
                                         "Home rows": [2, 0] })
        function slot(i) {
            var it = items[i], s = it ? slotOf[it.title] : undefined;
            return s !== undefined ? s : [Math.floor(i / rows), i % rows];
        }
        // The entry at [column, row], or -1.
        function at(c, r) {
            for (var i = 0; i < n; i++) { var s = slot(i); if (s[0] === c && s[1] === r) return i; }
            return -1;
        }
        // A column's last tile (its lowest row), or -1 when it's empty.
        function lastIn(c) {
            var best = -1, br = -1;
            for (var i = 0; i < n; i++) { var s = slot(i); if (s[0] === c && s[1] > br) { br = s[1]; best = i; } }
            return best;
        }
        Repeater {
            model: hubGrid.items
            delegate: Item {
                readonly property bool cur: index === hubCur
                readonly property bool lit: cur && hubGrid.activeFocus
                readonly property var sl: hubGrid.slot(index)
                x: sl[0] * (hubGrid.w + hubGrid.colGap)
                y: sl[1] * (hubGrid.h + hubGrid.rowGap)
                width: hubGrid.w; height: hubGrid.h
                Rectangle {
                    anchors.fill: parent
                    radius: vpx(3)
                    color: lit ? menuPal.cardSel : menuPal.card
                    Text {
                        anchors { left: parent.left; leftMargin: vpx(14); right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                        text: modelData.title
                        color: menuPal.ink
                        font.family: subtitleFont.name
                        font.pixelSize: spx(16.5)
                        elide: Text.ElideRight
                    }
                }
                Loader {
                    anchors.fill: parent
                    active: lit
                    z: 2
                    sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(3); glowStrength: tileHaloLive ? 0.45 : 0 } }
                }
                MouseArea {
                id: hubMouse
                    anchors.fill: parent
                    hoverEnabled: settings.MouseHover == "Yes"
                    // (a tap "enters" as it presses: onClicked plays the accept)
                    onEntered: { if (!hubGrid.activeFocus) hubGrid.forceActiveFocus(); if (hubCur !== index) { playNavHover(hubMouse); hubCur = index; } }
                    onClicked: { hubCur = index; playAccept(); openHubAt(index); }
                }
            }
        }
        // Up / Down within the column; Left / Right to the same row in the
        // next column, or that column's last tile when the row is empty
        // there. No wrap.
        function go(i) { if (i < 0 || i === hubCur) return false; hubCur = i; playNav(); return true; }
        function across(d) {
            var s = slot(hubCur), c = s[0] + d;
            if (c < 0 || lastIn(c) < 0) return false;
            var i = at(c, s[1]);
            return go(i >= 0 ? i : lastIn(c));
        }
        Keys.onLeftPressed:  { across(-1); }
        Keys.onRightPressed: { across(1); }
        Keys.onUpPressed:    { var s = slot(hubCur); go(at(s[0], s[1] - 1)); }
        Keys.onDownPressed:  { var s = slot(hubCur); go(at(s[0], s[1] + 1)); }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; playAccept(); openHubAt(hubCur); }
            else if (api.keys.isCancel(event)) { event.accepted = true; playBack(); closePanel(); }
            else if (api.keys.isFilters(event)) { event.accepted = true; openSearch(); }
        }
        onActiveFocusChanged: rebuildHelpbar()
    }

    // Grid pages: Volume & audio output, Library (full width, their own
    // More info on X).
    SettingsGrid {
    id: settingsGrid
        visible: subOpen && gridPage !== ""
        anchors { top: content.top; left: content.left; right: content.right; bottom: content.bottom }
        cells: gridPage === "previews" ? previewsCells() : gridPage === "library" ? libraryCells() : gridPage === "home" ? homeCells() : gridPage === "tiles" ? tilesCells()
             : gridPage === "background" ? backgroundCells() : gridPage === "linked" ? linkedCells()
             : isServiceGrid(gridPage) ? serviceCells(serviceSpec(gridPage)) : []
        // (Build 422) Home: nine columns, panned sideways.
        // (Build 436) Volume & audio output: six columns of C08's 295 x 66
        // rows on a 343 pitch (vw, then a vs spacer: 48 between columns,
        // 11 between rows), panned like Home.
        colWidths: gridPage === "previews" ? [vw, vs, vw, vs, vw, vs, vw, vs, vw, vs, vw] : gridPage === "home" ? [hw, hw, hw, hw, hw, hw, hw, hw, hw] : gridPage === "tiles" ? [hw, hw, hw, hw]
                 : gridPage === "background" ? [bt, bs, bt, bs, bd, bs, bt] : gridPage === "linked" ? linkedCols
                 : isServiceGrid(gridPage) ? [vw, vs, vw, vs, vw] : gridPage === "library" ? libraryCols : [0.5, 0.5]
        // (Build 426) My background: 294 tiles, 48 apart (a 38 spacer + the 10 gap); the description 250.
        readonly property real bt: vpx(304) / Math.max(1, width)
        readonly property real bs: vpx(38) / Math.max(1, width)
        readonly property real bd: vpx(260) / Math.max(1, width)
        readonly property real vw: vpx(306) / Math.max(1, width)
        readonly property real vs: vpx(37) / Math.max(1, width)
        // (Build 434) Home: C02's columns, 440 x 1080p-px on a 457 pitch.
        readonly property real hw: vpx(305) / Math.max(1, width)
        gap: gridPage === "home" || gridPage === "tiles" || gridPage === "previews" || gridPage === "library" || isServiceGrid(gridPage) ? vpx(11) : gridPage === "linked" ? vpx(12) : vpx(8)
        // (Build 436) Volume: the column headings' row, so the first rows
        // sit at C08's y 175 vpx.
        colHeadH: gridPage === "previews" || gridPage === "library" || isServiceGrid(gridPage) ? vpx(34) : gridPage === "linked" ? vpx(28) : srow(24)
        // The grid lays its rows out when its cells change, and those can
        // change before gap and colHeadH do on opening the page, which left
        // the old 8 between rows. Lay this page out again once they have.
        onGapChanged: if (gridPage === "previews" || gridPage === "linked" || gridPage === "library" || isServiceGrid(gridPage)) layout()
        onColHeadHChanged: if (gridPage === "previews" || gridPage === "linked" || gridPage === "library" || isServiceGrid(gridPage)) layout()
        // (Build 439) A service page pans too: it fits, so it never moves, but
        // Left/Right then go to the next column's nearest row and Up/Down
        // stay in the column.
        panX: gridPage === "home" || gridPage === "tiles" || gridPage === "background" || gridPage === "previews" || gridPage === "linked" || gridPage === "library" || isServiceGrid(gridPage)
        onPickRequested: {
            var opts = cell.opts.split(",");
            // (Build 447) An override page: its values and saving are its own (libOvSet).
            if (cell.ov) {
                var lshown = cell.flag ? ["Use default", "Its own"] : opts;
                optionPicker.open(cell.label, lshown, Math.max(0, opts.indexOf(root.libOvRead(cell))), cell.flag ? "__layout" : cell.key, function(i) {
                    root.libOvSet(cell, opts[i]);
                }, x, y);
                return;
            }
            // (Build 444) A promo tile: its value and saving are its own (setPromo).
            if (gridPage === "home" && root.promoBox(cell.key) !== "") {
                optionPicker.open(cell.label || cell.key, opts, Math.max(0, opts.indexOf(root.promoValue(cell.key))), cell.key, function(i) {
                    root.setPromo(cell.key, opts[i]);
                    settingsGrid.rev++; settingsEpoch++;
                }, x, y);
                return;
            }
            var cur = Math.max(0, opts.indexOf(String(settingsStore.get(cell.key))));
            optionPicker.open(cell.label || cell.key, opts, cur, cell.key, function(i) {
                settingsStore.set(cell.key, opts[i]); settingsStore.set(cell.key + "Index", i);
                settingsGrid.rev++; settingsEpoch++;
            }, x, y);
        }
        isDisabled: function(c) { return c.ov ? root.libOvDisabled(c) : root.settingDisabled(c.key); }
        readValue: function(c) { return c.ov ? root.libOvRead(c)                                              // (build 447)
                                      : (gridPage === "home" || gridPage === "background") ? root.homeValue(c)
                                      : c.style === "entry" ? root.entryText(c.key, c.masked)               // (build 439)
                                      : c.style === "drop" && isServiceGrid(gridPage) ? root.dropValue(c)
                                      : String(settingsStore.get(c.key)); }
        // (Build 439) A typed-text row: the same keyboard (and PASTE) as the list's.
        onEntryRequested: root.openEditor(cell.key, !!cell.masked)
        onChanged: {
            if (cell.ov) { root.libOvSet(cell, value); return; }            // (build 447)
            // Box-front art already carries the name: its logo row turns off.
            if (cell.key === "AllGames Tile Art" && value === "Boxfront") { settingsStore.set("AllGames Tile Logo", "No"); settingsStore.set("AllGames Tile LogoIndex", 1); }
            if (cell.key === "Grid art" && value === "Boxfront") { settingsStore.set("Grid Game Logo", "No"); settingsStore.set("Grid Game LogoIndex", 1); }
            settingsEpoch++;
        }
        onInfoRequested: { if (root.hasInfo(cell.key)) { playToggle(); root.openInfo(cell.label || cell.text || cell.key, root.infoText(cell.key)); } }
        onItemAction: {
            // (Build 447) Library: an override opens its page; Add a system its
            // list; Reset to default sets the page's Layout to Use default.
            if (cell.sys) { playAccept(); libOpen(cell.sys); }
            if (cell.addSys) { var acard = settingsGrid.cardAt(settingsGrid.current), apt = acard ? acard.mapToItem(null, 0, acard.height) : null;
                               libOpenAdd(apt ? apt.x : undefined, apt ? apt.y : undefined); }
            if (cell.libReset) { playToggle(); settingsStore.set(libFlagKey(libEntry), "Yes"); settingsEpoch++; libraryRev++; settingsGrid.rev++; }
            // (Build 422) Home's Edit groups / Edit games; B there comes back here (theme.qml).
            // (Build 426) My background's Solid colors and Restore default background.
            if (cell.bgAct === "solid") { playAccept(); openSolidColors(); }
            else if (cell.bgAct === "restore" && !bgIsDefault) {
                playToggle();
                settingsStore.set("Home background color", "Default");
                var co = optsOf(backgroundModel, "Custom Background").split(",");
                settingsStore.set("Custom BackgroundIndex", co.indexOf("No"));
                settingsStore.set("Custom Background", "No");
                settingsEpoch++; settingsGrid.rev++;
            }
            if (cell.edit === "groups") openHomeGroupsEdit("");
            else if (cell.edit === "games") openHomeGamesEdit("");
            // (Build 438) Linked accounts: Manage / Link opens the service's page.
            if (cell.hubIndex !== undefined) { unlinkArmed = ""; playAccept(); openHubAt(cell.hubIndex); }
            // (Build 439) A service page's button row: its action, as on the list.
            if (cell.run === true) { playAccept(); runAction(cell.key); }
        }
        // (Build 440) B (or Left out of the first column) with Unlink asking: it only stops asking.
        onLeave: { if (unlinkArmed !== "") { unlinkArmed = ""; return; } if (libEntry !== "") { libBack(); return; } closePanel(); }
        onCurrentChanged: {
            root.rebuildHelpbar();
            // (Build 440) Moving off an Unlink that is asking: it stops asking.
            if (unlinkArmed !== "" && (!currentCell || unlinkName(currentCell.key) !== unlinkArmed)) unlinkArmed = "";
        }
        onActiveFocusChanged: root.rebuildHelpbar()
        onEditingChanged: root.rebuildHelpbar()
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isFilters(event) && !editing) { event.accepted = true; openSearch(); }
        }
    }

    // (Build 426) My background: the focused tile's description, plain text
    // in the column after the tiles, panning with them.
    Text {
        visible: subOpen && gridPage === "background" && settingsGrid.activeFocus
        x: content.x + settingsGrid.colX(4) - settingsGrid.panOffset
        y: content.y
        width: vpx(250)
        text: { var e = settingsEpoch; return root.bgDescText(settingsGrid.cells[settingsGrid.current]); }
        color: settingsTextColor
        font.family: subtitleFont.name
        font.pixelSize: spx(16)
        lineHeight: 1.15
        wrapMode: Text.WordWrap
    }

    // Copy results: the last social test's lines, on the system clipboard
    // (a zero-size TextInput is the way to it from QML, as the keyboard's COPY).
    // (Build 430) No row of its own: A on Test social features, once it has
    // results (probeReady), copies them; X there tests again.
    property bool probeCopied: false
    readonly property bool probeReady: xboxData.probeState === "done" && xboxData.probeLog !== ""
    function testSocialAgain() { probeCopied = false; xboxData.probeSocial(); }
    TextInput { id: probeClip; visible: false; width: 0; height: 0 }
    function copyProbe() {
        if (xboxData.probeLog === "") return;
        probeClip.text = xboxData.probeLog;
        probeClip.selectAll(); probeClip.copy(); probeClip.deselect();
        probeClip.text = "";
        probeCopied = true;
        console.log("[xbox] probe results copied to the clipboard (" + xboxData.probeLog.length + " characters)");
    }

    // The description of the focused control, on the right.
    Item {
    id: describe
        // Longer than the panel (a test's results): LB / RB scroll it.
        clip: true
        property real scrollY: 0
        readonly property real maxScroll: Math.max(0, describeCol.height - height + vpx(80))
        function scrollBy(d) { scrollY = Math.max(0, Math.min(maxScroll, scrollY + d * height * 0.6)); }
        onEntryChanged: scrollY = 0
        onMaxScrollChanged: if (scrollY > maxScroll) scrollY = maxScroll
        visible: subOpen && gridPage === "" && !hubOpen
        anchors { top: content.top; topMargin: vpx(6); left: content.left; leftMargin: colorPage ? colorTileW + vpx(48) : listW + vpx(60); right: content.right; bottom: content.bottom }
        // (Build 423) My color / System theme: their description only, no heading.
        readonly property string tileDesc: (colorPage && entry) ? root.colorTileDesc(entry.settingName) : ""
        readonly property var entry: {
            var v = settingsList.settingsVersion, i = settingsList.currentIndex, m = settingsList.model;
            return (m && i >= 0 && i < m.count) ? m.get(i) : null;
        }
        readonly property string heading: settingsList.currentItem ? settingsList.currentItem.displayLabel : (entry ? entry.settingName : "")
        readonly property string body: {
            var e = entry; if (!e) return currentPage ? currentPage.lead : "";
            // Test connection: the whole result first (the row's line is cut short).
            // Twitch sign-in: where to go and the code, on their own lines.
            if (e.settingName === "Twitch: sign in" && twitchData.signState === "code")
                return "On your phone or computer, open\n\n        " + twitchData.verifyUrl + "\n\nand enter the code\n\n        " + twitchData.userCode + "\n\nWaiting for you to enter it (the code lasts 30 minutes). A cancels.";
            if (e.settingName === "Twitch: sign in" && (twitchData.signState === "fail" || twitchData.signState === "ok"))
                return twitchData.signText + "\n\n" + (currentPage ? currentPage.lead : "");
            // Test social features: every route's answer.
            if (e.settingName === "Xbox: test social" && xboxData.probeState === "done")
                return xboxData.probeDetail;
            if (e.settingName === "Xbox: test connection" && xboxData.testState !== "" && xboxData.testState !== "testing")
                return xboxData.testDetail + "\n\n" + (currentPage ? currentPage.lead : "");
            if (e.settingName === "Steam: test connection" && steamData.testState !== "" && steamData.testState !== "testing")
                return (steamData.testDetail !== "" ? steamData.testDetail : steamData.testText) + "\n\n" + (currentPage ? currentPage.lead : "");
            var t = root.hasInfo(e.settingName) ? root.infoText(e.settingName) : "";
            // (only a search result has a note: asking any other row's model
            // for one was a binding loop, once per row looked at)
            if (t === "" && openPanel === searchPanel && e.note !== undefined && e.note !== "") t = e.note;
            return t !== "" ? t : (currentPage ? currentPage.lead : "");
        }
        Column {
        id: describeCol
            anchors { left: parent.left; right: parent.right }
            y: -describe.scrollY
            Behavior on y { NumberAnimation { duration: 120 } }
            spacing: vpx(10)
            Text {
                visible: describe.tileDesc === ""
                width: parent.width
                text: describe.heading
                color: settingsTextColor
                font.family: titleFont.name
                font.pixelSize: spx(21)
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                text: describe.tileDesc !== "" ? describe.tileDesc : describe.body
                color: describe.tileDesc !== "" ? settingsTextColor : settingsDimColor
                font.family: subtitleFont.name
                font.pixelSize: spx(15)
                wrapMode: Text.WordWrap
                lineHeight: 1.15
            }
            // Where a search result lives.
            Text {
                visible: openPanel === searchPanel && describe.entry && describe.entry.note !== undefined && describe.entry.note !== ""
                width: parent.width
                text: visible ? "In " + describe.entry.note : ""
                color: theme.accent
                font.family: subtitleFont.name
                font.pixelSize: spx(14)
                wrapMode: Text.WordWrap
            }
            // RetroAchievements: the sign-in state under the description.
            Text {
                visible: !!currentPage && currentPage.pageName === "Sign-in & security"
                width: parent.width
                wrapMode: Text.WordWrap
                font.family: subtitleFont.name
                font.pixelSize: spx(16)
                // The check / cross: SVG icons (Android's fonts have no ✓ ✗).
                leftPadding: (cheevosData.verifyState === "ok" || cheevosData.verifyState === "bad") ? vpx(24) : 0
                StatusMark { kind: cheevosData.verifyState === "ok" ? "ok" : cheevosData.verifyState === "bad" ? "fail" : ""; size: vpx(17); y: vpx(2) }
                color: cheevosData.verifyState === "ok"  ? "#5fd36b"
                     : cheevosData.verifyState === "bad" ? "#e06c6c"
                     : settingsTextColor
                text: cheevosData.verifyState === "checking" ? "Checking credentials…"
                    : cheevosData.verifyState === "ok"       ? ("Signed in as " + cheevosData.verifyName)
                    : cheevosData.verifyState === "bad"      ? "Invalid username or API key"
                    : cheevosData.verifyState === "neterr"   ? "No network connection — try again"
                    : cheevosData.verifyState === "empty"    ? "Enter your username and API key"
                    : ""
            }
            Text {
                visible: !!currentPage && currentPage.pageName === "Sign-in & security" && (cheevosData.matchNote !== "" || cheevosData.netNote !== "")
                width: parent.width
                wrapMode: Text.WordWrap
                font.family: subtitleFont.name
                font.pixelSize: spx(14)
                color: cheevosData.netNote !== "" ? "#e0a96c" : settingsDimColor
                text: cheevosData.netNote !== "" ? cheevosData.netNote + "\n" + cheevosData.matchNote : cheevosData.matchNote
            }
        }
    }

    ListView {
    id: settingsList

        property int settingsVersion: 0   // increment to force delegate savedIndex refresh
        model: currentPage && currentPage.listmodel ? currentPage.listmodel : null
        delegate: settingsDelegate
        visible: subOpen && gridPage === "" && !hubOpen
        anchors { top: content.top; bottom: content.bottom; left: content.left; leftMargin: -glowPad }
        width: (colorPage ? colorTileW : listW) + glowPad * 2
        // Room for the focus frame and its glow, which reach vpx(12) past
        // the control (FocusFrame.reach); this view clips.
        topMargin: glowPad; bottomMargin: glowPad + vpx(40)      // the page runs to the bottom of the screen now
        leftMargin: glowPad; rightMargin: glowPad
        spacing: vpx(6)
        orientation: ListView.Vertical
        preferredHighlightBegin: settingsList.height / 2 - itemheight
        preferredHighlightEnd: settingsList.height / 2
        highlightRangeMode: ListView.ApplyRange
        highlightMoveDuration: 100
        clip: true

        Component {
        id: settingsDelegate

            Item {
            id: settingRow

                property bool selected: ListView.isCurrentItem && settingsList.focus
                readonly property bool isPages: (typeof pages !== 'undefined') && pages === true
                // (a model with no `item` role finds some other `item` up the
                // scope, an object: only a string is the row's own)
                readonly property string pagesItem: (typeof item === 'string') ? item : ""
                property variant settingList: root.rowOptions(settingName, setting)
                // A two-way Yes/No setting is a checkbox; anything else a dropdown.
                readonly property bool isAction: (typeof action !== 'undefined') && action === true
                // (Build 430) Test social features with results: a Test again button.
                readonly property bool testAgainShown: settingName === "Xbox: test social" && root.probeReady
                readonly property bool isCheck: !isDecor && !isTextInput && !isTip && !isPages && !isAction
                                                && settingList.length === 2 && settingList.indexOf("Yes") >= 0 && settingList.indexOf("No") >= 0
                readonly property bool isDrop: !isDecor && !isTextInput && !isTip && !isPages && !isCheck && !isAction
                // Fresh install: no Index key saved yet, so show whichever entry
                // matches the theme's first-run default for this row.
                function defaultIndex() {
                    var d = settingDefaults[settingName];
                    if (d === undefined) return 0;
                    var i = settingList.indexOf(String(d));
                    return i >= 0 ? i : 0;
                }
                // App drawer source lists your collections, whose order can
                // change between runs: it finds its value by name, not position.
                function restoredIndex() {
                    if (settingName === "Play cloud games with") return Math.max(0, settingList.indexOf(cloudPlayWith));
                    // (Build 444) A promo tile (Search results): what it shows, or None.
                    if (root.promoBox(settingName) !== "") return Math.max(0, settingList.indexOf(root.promoValue(settingName)));
                    // (by name: Publisher was added to these lists in build 329)
                    if (settingName === "More section" || settingName === "More fallback") {
                        var mi = settingList.indexOf(String(settingsStore.get(settingName, settingName === "More section" ? "Developer" : "Main Genre")));
                        return mi >= 0 ? mi : 0;
                    }
                    // (Build 452) Home rows by name: their lists lost Top by Genre 2,
                    // and Box Art comes and goes with System.
                    if (/^Collection \d( - Thumbnail)?$/.test(settingName)) {
                        var hv = String(settingsStore.get(settingName));
                        if (hv === "3D Box") hv = "Box Art";
                        var hi = settingList.indexOf(hv);
                        return hi >= 0 ? hi : Math.max(0, settingList.indexOf("Tall"));
                    }
                    if (settingName === "App drawer source") {
                        var j = settingList.indexOf(String(settingsStore.get(settingName, "Auto")));
                        return j >= 0 ? j : 0;
                    }
                    return Math.min(
                        settingsStore.has(settingName + 'Index') ? (settingsStore.get(settingName + 'Index') || 0) : defaultIndex(),
                        settingList.length - 1);
                }
                property int savedIndex: restoredIndex()
                Connections {
                    target: settingsList
                    onSettingsVersionChanged: savedIndex = restoredIndex()
                }
                property string itemNote: (typeof note !== 'undefined') ? note : ""
                readonly property bool isDiag: (typeof diag !== 'undefined') && diag === true
                property string displayLabel: isDiag ? root.diagLabel(settingName)
                                            : (root.unlinkArmed !== "" && root.unlinkName(settingName) === root.unlinkArmed) ? "Press A again to unlink"   // (build 441)
                                            : (typeof label !== 'undefined' && label !== "") ? label : settingName
                readonly property bool isHeader: (typeof header !== 'undefined') && header === true
                readonly property bool isPanel: (typeof panel !== 'undefined') && panel === true
                readonly property bool isDecor: isHeader || isPanel
                readonly property bool isTip: (typeof tip !== 'undefined') && tip === true
                property bool rowDisabled: {
                    if (isDecor || isTip) return false;
                    var _v = settingsList.settingsVersion;   // re-evaluate after any save
                    return root.settingDisabled(settingName);
                }
                property bool isTextInput: model.inputType === "text"   // optional role: model.x is undefined, bare x throws
                readonly property bool isOn: isCheck && settingList[savedIndex] === root.checkOnValue(settingName)
                readonly property string shownValue: {
                    if (isPages) return root.pagesSummary(pagesItem);
                    var v = settingList[savedIndex];
                    return root.shownOption(settingName, v);
                }

                // Writes another row's value AND its index, so the settings
                // screen displays it correctly on the next visit.
                function setOther(key, value, list) {
                    settingsStore.set(key, value);
                    var i = list.indexOf(value);
                    if (i >= 0) settingsStore.set(key + 'Index', i);
                }
                function saveSetting() {
                    if (isTextInput || rowDisabled || isTip) return;
                    settingsStore.set(settingName + 'Index', savedIndex);
                    settingsStore.set(settingName, settingList[savedIndex]);
                    // Box-front art already carries the game's name, so a logo on
                    // top is clutter: choosing it turns that grid's logo row off.
                    if (settingName === "Grid art" && settingList[savedIndex] === "Boxfront")
                        setOther("Grid Game Logo", "No", ["Yes", "No"]);
                    if (settingName === "AllGames Tile Art" && settingList[savedIndex] === "Boxfront")
                        setOther("AllGames Tile Logo", "No", ["Yes", "No"]);
                    // The More fallback can't be what More section shows: picking that
                    // there moves the fallback to the next in line (build 329).
                    // (Build 452) Leaving System on Box Art: Tall (same width, six to a row).
                    var hcm = /^Collection (\d)$/.exec(settingName);
                    if (hcm && settingList[savedIndex] !== "System") {
                        var htk = settingName + " - Thumbnail", hsh = String(settingsStore.get(htk));
                        if (hsh === "Box Art" || hsh === "3D Box") setOther(htk, "Tall", root.optsOf(collectionsSettingsModel, htk).split(","));
                    }
                    if (settingName === "More section" && String(settingsStore.get("More fallback", "Main Genre")) === settingList[savedIndex])
                        setOther("More fallback", settingList[savedIndex] === "Developer" ? "Publisher" : "Developer", settingList);
                    // Any row another row depends on refreshes the locks when saved.
                    var parents = ["Showcase Background Art", "Custom Background", "Home tile 3", "Home tile 4",
                                   "Xbox Logo", "Video previews", "Preview sound",
                                   "Allow video thumbnails", "AllGames Video preview",
                                   "Systems Video preview",
                                   "Grid Thumbnail", "AllGames Tile Style", "More section"];
                    if (parents.indexOf(settingName) !== -1 || /^Collection \d$/.test(settingName)
                        || /^Collection \d - Thumbnail$/.test(settingName))
                        settingsList.settingsVersion++;
                    // Wakes any binding that opted into live updates.
                    settingsEpoch++;
                }
                function toggleCheck() {
                    if (!isCheck || rowDisabled) return;
                    var onV = root.checkOnValue(settingName);
                    savedIndex = settingList.indexOf(isOn ? (onV === "Yes" ? "No" : "Yes") : onV);
                    playToggle();
                    saveSetting();
                }
                function pickAt(i) { savedIndex = i; saveSetting(); }
                // A on the row.
                function activate() {
                    // (Build 422) A Home result: the Home page, on that setting.
                    if (model.grid === "home" || model.grid === "background" || root.isServiceGrid(model.grid) || (model.grid === "previews" && root.isSliderKey(settingName))) { playAccept(); root.openGridHit(model.ci, model.pi, model.hi, settingName); return; }
                    // (Build 441) An Unlink result: its service's page, on that row.
                    if (model.ci !== undefined && model.hi !== undefined && model.hi >= 0 && root.unlinkName(settingName) !== "") { playAccept(); root.openListHit(model.ci, model.pi, model.hi, settingName); return; }
                    if (settingName === "Write diagnostics to log") {
                        playAccept();
                        var dtext = diagnosticsText();
                        console.log("[XBSX-Experience diagnostics]\n" + dtext);
                        root.openInfo("Written to lastrun.log", dtext + "\n\nSend lastrun.log (in the Pegasus folder) with your report.");
                    } else if (isTip) {
                        playToggle();
                        root.openInfo(displayLabel, root.infoText(settingName));
                    } else if (isAction) {
                        playAccept();
                        root.runAction(settingName);
                    } else if (isTextInput) {
                        playAccept();
                        root.openEditor(settingName, (typeof masked !== 'undefined' && masked));
                    } else if (isPages) {
                        playAccept();
                        pagesPicker.open(pagesItem);
                    } else if (isCheck) {
                        toggleCheck();
                    } else if (settingName === "Color Layout" && !rowDisabled) {
                        // (Build 424) My color: the console's grid of colour tiles.
                        playAccept();
                        root.openMyColor();
                    } else if (isDrop && !rowDisabled) {
                        playAccept();
                        var pt = valueBox.mapToItem(root, 0, valueBox.height);
                        optionPicker.open(displayLabel, settingList, savedIndex, settingName, function(i) { settingRow.pickAt(i); }, pt.x, pt.y);
                    }
                }

                width: ListView.view.width - glowPad * 2
                // (Build 423) My color and System theme: the hub's tile height.
                readonly property bool colorTile: root.colorPage && (settingName === "Color Layout" || settingName === "Color Background")
                readonly property real rowH: isHeader ? srow(36) : isPanel ? diagCol.height + vpx(26)
                                           : colorTile ? srow(66)
                                           : (isDrop || isTextInput || isPages || isAction) ? srow(68) : srow(46)
                height: rowH

                // Diagnostics panel
                Rectangle {
                    visible: isPanel
                    anchors.fill: parent
                    radius: vpx(4)
                    color: menuPal.card
                    border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
                    Column {
                    id: diagCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: vpx(13); leftMargin: vpx(16) }
                        spacing: vpx(5)
                        Repeater {
                            model: isPanel ? root.diagLines() : []
                            delegate: Column {
                                width: diagCol.width
                                readonly property bool compact: modelData.length > 3 && modelData[3] === true
                                Text { visible: !parent.compact; text: modelData[0]; color: menuPal.dim; font { family: subtitleFont.name; pixelSize: spx(13) } }
                                Text { width: parent.width; text: parent.compact ? "<font color='" + menuPal.dim + "'>" + modelData[0] + "</font>&nbsp;&nbsp;" + modelData[1] : modelData[1]
                                       textFormat: parent.compact ? Text.StyledText : Text.PlainText
                                       color: menuPal.ink; wrapMode: Text.WordWrap; font { family: subtitleFont.name; pixelSize: spx(15) } }
                                // A used/total bar (Pegasus X storage), the console's: accent on a dim track.
                                Item {
                                    visible: modelData.length > 2 && modelData[2] >= 0
                                    width: parent.width; height: visible ? vpx(8) : 0
                                    Rectangle {
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                                        height: vpx(4); radius: height / 2; color: menuPal.edge
                                        Rectangle { height: parent.height; radius: parent.radius; color: theme.accent
                                                    width: parent.width * Math.max(0, Math.min(1, modelData.length > 2 ? modelData[2] : 0)) }
                                    }
                                }
                            }
                        }
                    }
                }

                // Section header: a caption over the group.
                Text {
                    visible: isHeader
                    anchors { left: parent.left; leftMargin: vpx(2); bottom: parent.bottom; bottomMargin: vpx(6) }
                    text: settingName
                    color: settingsTextColor
                    font { family: subtitleFont.name; pixelSize: spx(16); bold: true }
                }

                // ── Checkbox row (Yes/No) and tip rows: one line ──
                Item {
                    visible: isCheck || isTip
                    anchors.fill: parent
                    opacity: rowDisabled ? 0.38 : 1
                    CheckBoxMark {
                        visible: isCheck
                        x: vpx(4); anchors.verticalCenter: parent.verticalCenter
                        on: isOn; light: menuPal.light
                    }
                    Text {
                        anchors { left: parent.left; leftMargin: isCheck ? vpx(40) : vpx(6); right: parent.right; rightMargin: vpx(30); verticalCenter: parent.verticalCenter }
                        text: displayLabel
                        color: settingsTextColor
                        font.family: subtitleFont.name
                        font.pixelSize: spx(16.5)
                        elide: Text.ElideRight
                    }
                    Image {
                        visible: isTip
                        anchors { right: parent.right; rightMargin: vpx(10); verticalCenter: parent.verticalCenter }
                        width: vpx(16); height: width
                        source: "../assets/images/fluent/chevron_right.svg"
                        sourceSize: Qt.size(vpx(32), vpx(32)); smooth: true
                        opacity: 0.7
                    }
                }

                // ── Dropdown, text and "show on" rows: the console's card, the
                // name over the value in grey, a chevron on the right ──
                Item {
                    visible: isDrop || isTextInput || isPages || isAction
                    anchors.fill: parent
                    opacity: rowDisabled ? 0.38 : 1
                    Rectangle {
                    id: valueBox
                        anchors.fill: parent
                        radius: vpx(3)
                        color: selected ? menuPal.cardSel : menuPal.card
                        Column {
                            anchors { left: parent.left; leftMargin: vpx(14); right: chevron.left; rightMargin: testAgainShown ? testAgainBtn.width + vpx(16) : vpx(8); verticalCenter: parent.verticalCenter }
                            spacing: vpx(2)
                            Text {
                                width: parent.width
                                text: displayLabel
                                color: settingsTextColor
                                font.family: subtitleFont.name
                                font.pixelSize: spx(16)
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                // Test connection: a green check or a red cross before the result.
                                readonly property string mark: !isAction ? ""
                                    : settingName === "Steam: test connection" ? (steamData.testState === "ok" ? "ok" : steamData.testState === "fail" ? "fail" : "")
                                    : settingName === "Xbox: test connection" ? (xboxData.testState === "ok" ? "ok" : xboxData.testState === "fail" ? "fail" : "")
                                    : settingName === "Discord: send test" ? (discordData.testState === "ok" ? "ok" : discordData.testState === "fail" ? "fail" : "")
                                    : settingName === "Xbox: sign in" && xboxData.signedIn && !xboxData.useOpenxbl ? "ok" : ""
                                leftPadding: mark !== "" ? vpx(22) : 0
                                StatusMark { kind: parent.mark; size: vpx(16); anchors.verticalCenter: parent.verticalCenter }
                                property string storedVal: { var _r = root.memRevision; return settingsStore.get(settingName, ""); }
                                text: isAction ? root.actionText(settingName)
                                      : isTextInput
                                      ? (settingName === "Discord server widgets" ? discordData.widgetNote(storedVal)      // what is set, what was left out, or how
                                         : storedVal === "" ? "Not set"
                                         : !(typeof masked !== 'undefined' && masked) ? storedVal
                                         // The Steam key: masked but its last 4, so you can tell keys apart.
                                         : (settingName === "Steam Web API key" || settingName === "OpenXBL API key") && storedVal.length > 4
                                         ? Array(storedVal.length - 3).join("●") + storedVal.slice(-4)
                                         : Array(storedVal.length + 1).join("●"))
                                      : shownValue
                                color: menuPal.dim
                                font.family: subtitleFont.name
                                font.pixelSize: spx(15)
                                elide: Text.ElideRight
                            }
                        }
                        // Test connection: your Steam avatar once it worked.
                        Image {
                            readonly property string pic: !isAction ? ""
                                : settingName === "Steam: test connection" && steamData.testState === "ok" ? steamData.avatar
                                : (settingName === "Xbox: test connection" && xboxData.testState === "ok") ? xboxData.gamerpic : ""
                            visible: pic !== "" && status === Image.Ready
                            anchors { right: chevron.left; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                            width: vpx(40); height: width
                            source: pic
                            sourceSize: Qt.size(hrpx(64), hrpx(64))
                            asynchronous: true; smooth: true; fillMode: Image.PreserveAspectCrop
                        }
                        // (Build 423) My color: a square of the current accent (Custom's own colour too).
                        Rectangle {
                            visible: colorTile && settingName === "Color Layout"
                            anchors.centerIn: chevron
                            width: vpx(16); height: width
                            color: theme.accent
                        }
                        Image {
                        id: chevron
                            visible: !(colorTile && settingName === "Color Layout")
                            anchors { right: parent.right; rightMargin: vpx(14); verticalCenter: parent.verticalCenter }
                            width: vpx(18); height: width
                            source: "../assets/images/fluent/" + (isTextInput ? "pencil" : (isPages || isAction) ? "chevron_right" : "chevron_down") + ".svg"
                            sourceSize: Qt.size(vpx(36), vpx(36)); smooth: true
                            opacity: 0.75
                            layer.enabled: menuPal.light
                            layer.effect: ColorOverlay { color: "#1A1A1A" }
                        }
                    }
                }
                // Focus: the console's frame, around the box or the whole row.
                Loader {
                    anchors.fill: parent      // valueBox fills the row too; anchoring to it (a nephew) fails and left a dot
                    active: selected && !isDecor
                    z: 2
                    sourceComponent: Item { FocusFrame { anchors.fill: parent; artRadius: vpx(3); glowStrength: tileHaloLive ? 0.45 : 0 } }
                }

                // ── Input handling ────────────────────────────────────────
                Keys.onLeftPressed:  { if (isCheck) { event.accepted = true; } }
                Keys.onRightPressed: { if (isCheck) { event.accepted = true; } }
                Keys.onPressed: {
                    if (event.isAutoRepeat) return;
                    if (api.keys.isAccept(event)) { event.accepted = true; activate(); }
                    // (Build 430) Test social features, with results: X tests again.
                    else if (api.keys.isDetails(event) && settingName === "Xbox: test social" && root.probeReady) {
                        event.accepted = true; playAccept(); root.testSocialAgain();
                    }
                    else if (api.keys.isDetails(event) && root.hasInfo(settingName)) {
                        event.accepted = true;
                        playToggle();
                        root.openInfo(displayLabel, root.infoText(settingName));
                    }
                    // (Build 441) B with Unlink asking: it only stops asking.
                    else if (api.keys.isCancel(event)) { event.accepted = true; playBack(); if (root.unlinkArmed !== "") root.unlinkArmed = ""; else closePanel(); }
                    else if (api.keys.isFilters(event)) { event.accepted = true; openSearch(); }
                    // LB / RB: scroll a description longer than its panel.
                    else if (describe.maxScroll > 0 && (api.keys.isPrevPage(event) || api.keys.isNextPage(event))) {
                        event.accepted = true; describe.scrollBy(api.keys.isNextPage(event) ? 1 : -1); playNav();
                    }
                }

                MouseArea {
                    visible: !isDecor
                    anchors.fill: parent
                    hoverEnabled: settings.MouseHover == "Yes"
                    function hoverPick() {
                        if (!pointerMoved()) return;
                        if (!settingsList.activeFocus) settingsList.forceActiveFocus();
                        if (settingsList.currentIndex !== index) { settingsList.currentIndex = index; playNav(); }
                    }
                    onEntered: hoverPick()
                    onPositionChanged: hoverPick()
                    onClicked: {
                        if (selected) activate();
                        else { settingsList.forceActiveFocus(); if (!isDecor) settingsList.currentIndex = index; }
                    }
                }
                // (Build 430) "Test again", left of the chevron, while Test social
                // features shows results (tap; X does the same from the pad).
                Rectangle {
                id: testAgainBtn
                    visible: testAgainShown
                    anchors { right: parent.right; rightMargin: vpx(40); verticalCenter: parent.verticalCenter }
                    width: testAgainText.implicitWidth + vpx(20); height: vpx(28)
                    radius: vpx(3)
                    color: testAgainMouse.containsMouse ? menuPal.cardSel : Qt.rgba(menuPal.ink.r, menuPal.ink.g, menuPal.ink.b, 0.12)
                    Text {
                    id: testAgainText
                        anchors.centerIn: parent
                        text: "Test again"
                        color: settingsTextColor
                        font.family: subtitleFont.name
                        font.pixelSize: spx(13)
                    }
                    MouseArea {
                    id: testAgainMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            settingsList.forceActiveFocus();
                            settingsList.currentIndex = index;
                            playAccept();
                            root.testSocialAgain();
                        }
                    }
                }
            }
        }

        onActiveFocusChanged: rebuildHelpbar()
        // (Build 441) Moving off an Unlink that is asking: it stops asking.
        onCurrentIndexChanged: { root.rebuildHelpbar(); if (root.unlinkArmed !== "") root.unlinkArmed = ""; }
        onFocusChanged: root.rebuildHelpbar()

        // Header rows are never landed on: step past them in either
        // direction, wrapping at both ends.
        function isHeaderAt(i) {
            var e = model ? model.get(i) : null;
            return !!e && (e.header === true || e.panel === true);   // headers and the diagnostics panel
        }
        function step(dir) {
            if (count === 0) return;
            var i = currentIndex, tries = 0;
            do { i = (i + dir + count) % count; tries++; }
            while (isHeaderAt(i) && tries < count);
            currentIndex = i;
        }
        function firstSelectable() {
            for (var i = 0; i < count; i++) if (!isHeaderAt(i)) return i;
            return 0;
        }
        Keys.onUpPressed:   { playNav(); step(-1); }
        Keys.onDownPressed: { playNav(); step(1);  }
        onModelChanged: currentIndex = firstSelectable()
        Component.onCompleted: { currentIndex = root.startRow >= 0 ? root.startRow : firstSelectable(); root.startRow = -1; }   // (build 472)

        // Nothing on the page: say so (Search with no matches).
        Text {
            visible: settingsList.count === 0 && openPanel === searchPanel
            x: vpx(14); y: vpx(10)
            text: searchText === "" ? "Type what you're looking for" : "No settings match “" + searchText + "”"
            color: settingsDimColor
            font.family: subtitleFont.name
            font.pixelSize: spx(16)
        }
    }

    // Wheel moves the selected row.
    WheelNav {
        anchors.fill: settingsList
        view: settingsList
        columns: 1
        active: subOpen && !infoOpen && gridPage === "" && !optionPicker.visible
        visible: subOpen && gridPage === ""
        onStepped: function(quiet) { if (!quiet) playNav(); }
    }

    // ── A dropdown's options ──────────────────────────────────────────────
    // The console's list: the options under the control's name, the current
    // one ticked; A picks, B leaves it as it was.
    Item {
    id: optionPicker
        anchors.fill: parent
        visible: false
        z: 60
        property string title: ""
        property var options: []
        property int cur: 0
        property int was: 0
        property string key: ""
        property var onPick: null
        property real ax: 0
        property real ay: 0
        function open(t, opts, current, k, cb, x, y) {
            title = t; options = opts; cur = current; was = current; key = k; onPick = cb;
            ax = x === undefined ? -1 : x; ay = y === undefined ? -1 : y;
            visible = true; forceActiveFocus(); rebuildHelpbar();
        }
        // (build 422: back to whatever page it was opened on; Home's grid drops open it too)
        function close() { visible = false; onPick = null; root.focusContent(); }
        function shown(v) { return root.shownOption(key, v); }
        // An option that can't be picked here (build 329: the More fallback's
        // copy of what More section shows): dimmed, skipped by Up / Down.
        function blocked(i) { return root.optionBlocked(key, options[i]); }
        function step(d) {
            for (var i = cur + d; i >= 0 && i < options.length; i += d)
                if (!blocked(i)) { cur = i; playNav(); return; }
        }
        function pick(i) { if (blocked(i)) return; cur = i; if (onPick) onPick(i); playToggle(); close(); }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.35
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: { playBack(); optionPicker.close(); } } }
        Rectangle {
        id: opanel
            // Under the control it opens from (clamped on screen), or centred.
            x: optionPicker.ax < 0 ? (parent.width - width) / 2 : Math.max(vpx(10), Math.min(parent.width - width - vpx(10), optionPicker.ax))
            y: optionPicker.ay < 0 ? (parent.height - height) / 2 : Math.max(vpx(10), Math.min(parent.height - height - helpMargin, optionPicker.ay + vpx(4)))
            width: listW; height: Math.min(parent.height - vpx(80), ocol.height + vpx(36))
            radius: vpx(4); color: menuPal.light ? "#F2F2F2" : "#2C2C2C"
            border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
            clip: true
            Column {
            id: ocol
                x: vpx(18); y: vpx(18); width: parent.width - vpx(36)
                spacing: vpx(2)
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: optionPicker.title
                    color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(19); font.bold: true
                }
                Item { width: 1; height: vpx(8) }
                ListView {
                id: olist
                    // This view clips: the rows sit glowPad inside it so the
                    // first and last keep their whole frame.
                    width: parent.width + glowPad * 2; x: -glowPad
                    height: Math.min(contentHeight + glowPad * 2, root.height - vpx(180))
                    topMargin: glowPad; bottomMargin: glowPad; leftMargin: glowPad; rightMargin: glowPad
                    clip: true
                    model: optionPicker.options
                    currentIndex: optionPicker.cur
                    highlightMoveDuration: 80
                    delegate: Rectangle {
                        readonly property bool cur: index === optionPicker.cur
                        readonly property bool on: index === optionPicker.was
                        width: olist.width - glowPad * 2; height: srow(40); radius: vpx(3)
                        color: cur ? (menuPal.light ? "#FFFFFF" : "#474747") : "transparent"
                        RAFocus { on: parent.cur }
                        Text {
                            x: vpx(12); anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - vpx(50); elide: Text.ElideRight
                            text: optionPicker.shown(modelData)
                            color: menuPal.ink; font.family: subtitleFont.name; font.pixelSize: fpx(16)
                            opacity: optionPicker.blocked(index) ? 0.35 : 1
                        }
                        Image {
                            visible: on
                            anchors { right: parent.right; rightMargin: vpx(12); verticalCenter: parent.verticalCenter }
                            width: vpx(18); height: width
                            source: "../assets/images/fluent/" + (menuPal.light ? "checkmark_dark" : "checkmark") + ".svg"
                            sourceSize: Qt.size(vpx(36), vpx(36)); smooth: true
                        }
                        MouseArea { anchors.fill: parent; onClicked: optionPicker.pick(index) }
                    }
                }
            }
        }
        Keys.onUpPressed:   step(-1)
        Keys.onDownPressed: step(1)
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; pick(cur); }
            else if (api.keys.isCancel(event)) { event.accepted = true; playBack(); close(); }
        }
    }

    Item {
    id: pagesPicker
        anchors.fill: parent
        visible: false
        z: 60
        property string item: ""
        property int cur: 0
        property int rev: 0
        function open(it) { item = it; cur = 0; visible = true; forceActiveFocus(); rebuildHelpbar(); }
        function close() { visible = false; settingsList.settingsVersion++; focusContent(); }
        function isOn(i) { var e = rev; return settingsStore.get(item + " on " + root.statusPages[i], statusDefault(item, root.statusPages[i])) === "Yes"; }
        function toggle(i) { settingsStore.set(item + " on " + root.statusPages[i], isOn(i) ? "No" : "Yes"); rev++; }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: pagesPicker.close() } }
        Rectangle {
            anchors.centerIn: parent
            width: vpx(330); height: col.height + vpx(36)
            radius: vpx(8); color: menuPal.light ? "#F2F2F2" : "#2C2C2C"
            border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
            Column {
            id: col
                x: vpx(18); y: vpx(18); width: parent.width - vpx(36)
                spacing: vpx(4)
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: pagesPicker.item === "Wi-Fi" ? "Wi-Fi indicator on" : pagesPicker.item === "Battery" ? "Battery on" : "Clock on"
                    color: menuPal.ink; font.family: bodyFont.name; font.pixelSize: fpx(20)
                }
                Item { width: 1; height: vpx(6) }
                Repeater {
                    model: root.statusPages.length
                    delegate: Rectangle {
                        readonly property bool cur: index === pagesPicker.cur
                        readonly property bool on: pagesPicker.isOn(index)
                        width: col.width; height: vpx(40); radius: vpx(3)
                        color: cur ? (menuPal.light ? "#FFFFFF" : "#474747") : "transparent"
                        RAFocus { on: parent.cur }
                        // The tick box, as a console toggle list draws it.
                        CheckBoxMark {
                            x: vpx(10); anchors.verticalCenter: parent.verticalCenter
                            width: vpx(20); height: vpx(20)
                            on: parent.on; light: menuPal.light
                        }
                        Text {
                            x: vpx(42); anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - vpx(52); elide: Text.ElideRight
                            text: root.statusPageNames[index]
                            color: menuPal.ink; font.family: subtitleFont.name; font.pixelSize: fpx(16)
                        }
                        MouseArea { anchors.fill: parent; onClicked: { pagesPicker.cur = index; playToggle(); pagesPicker.toggle(index); } }
                    }
                }
            }
        }
        Keys.onUpPressed:   { if (cur > 0) { cur--; playNav(); } }
        Keys.onDownPressed: { if (cur < root.statusPages.length - 1) { cur++; playNav(); } }
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            if (api.keys.isAccept(event)) { event.accepted = true; playToggle(); toggle(cur); }
            else if (api.keys.isCancel(event)) { event.accepted = true; playBack(); close(); }
        }
    }

    // ── My color: the console's grid of colour tiles (build 424) ──────────
    // The console's order (C03): two rows, column by column. Colours from
    // theme.qml accentPresets; Custom shows the saved custom colour.
    readonly property var myColorOrder: ["Custom", "Lime", "Xbox Green", "Teal", "Sea Teal", "Ocean Blue", "Azure", "Cobalt",
                                         "Purple", "Orchid", "Pink", "Magenta", "Crimson", "Red", "Flame", "Orange",
                                         "Brown", "Khaki", "Sage", "Steel", "Gray", "Graphite"]
    function myColorTiles() {
        var e = memRevision, out = [];
        for (var i = 0; i < myColorOrder.length; i++) {
            var n = myColorOrder[i];
            out.push(n === "Custom" ? { name: n, color: customAccent(settingsStore.get("Custom accent", ""))[0], custom: true }
                                    : { name: n, color: (accentPresets[n] || accentPresets["Xbox Green"])[0], custom: false });
        }
        return out;
    }
    function openMyColor() {
        tileMode = "accent";
        var i = myColorOrder.indexOf(String(settings.ColorLayout));
        colorGrid.open(i >= 0 ? i : myColorOrder.indexOf("Xbox Green"));
        rebuildHelpbar();
    }

    // ── Solid colors: a colour behind Home (build 425) ───────────────────
    // The same grid with the console's 24 background colours (C05, from the
    // video), two rows, column by column. The Custom tile (a spectrum) opens
    // the colour picker, saving to "Home background custom" (the accent's
    // custom colour isn't touched). Save writes "Home background color": a
    // "#RRGGBB" code or "Custom"; "Default" (no tile) is Home as before.
    // ShowcaseView/ShowcaseViewMenu.qml draws it, on Home only.
    property string tileMode: "accent"                 // which grid colorGrid is showing: "accent" or "homebg"
    readonly property var solidColorOrder: ["Custom", "#101010", "#3A3A3A", "#379618", "#106E10", "#107567", "#106E70", "#1071B5",
                                            "#115DA8", "#163576", "#5F3599", "#862B92", "#B6335F", "#93115B", "#750C1A", "#BF2831",
                                            "#C73E10", "#D57F10", "#68492C", "#79684A", "#345951", "#5A667A", "#656565", "#262626"]
    function solidColorTiles() {
        var out = [];
        for (var i = 0; i < solidColorOrder.length; i++) {
            var n = solidColorOrder[i];
            out.push(n === "Custom" ? { name: n, color: "#737373", custom: true, hue: true } : { name: n, color: n, custom: false });
        }
        return out;
    }
    function openSolidColors() {
        tileMode = "homebg";
        colorGrid.open(solidColorOrder.indexOf(String(settingsStore.get("Home background color", "#3A3A3A"))));   // Default: -1, no check
        rebuildHelpbar();
    }
    function closeMyColor() {
        colorGrid.close();
        focusContent();
    }
    ColorTileGrid {
    id: colorGrid
        anchors.fill: parent
        z: 45                                     // over the page, under the status bar (50), lists (60) and the picker (90)
        title: tileMode === "homebg" ? "Solid colors" : "My color"
        showName: tileMode !== "homebg"                  // the console's Solid colors title has no name (P27)
        colors: tileMode === "homebg" ? solidColorTiles() : myColorTiles()
        leftX: railTextX; titleY: topLine; bodyY: subTop
        bg: settingsBg; ink: settingsTextColor
        // Save: as the list row did (the index in its options, then the name).
        onSaved: {
            if (tileMode === "homebg") {
                if (index >= 0) { settingsStore.set("Home background color", colors[index].name); settingsEpoch++; }
                closeMyColor();
                return;
            }
            var name = colors[index].name;
            var opts = optsOf(colorThemeModel, "Color Layout").split(",");
            settingsStore.set("Color LayoutIndex", Math.max(0, opts.indexOf(name)));
            settingsStore.set("Color Layout", name);
            settingsEpoch++;
            settingsList.settingsVersion++;
            closeMyColor();
        }
        onCancelled: closeMyColor()
        onCustomRequested: {
            if (tileMode === "homebg") { pickerFor = "homebg"; colorPicker.open(settingsStore.get("Home background custom", "")); rebuildHelpbar(); }
            else openEditor("Custom accent", false);
        }
    }

    // ── Custom color picker ───────────────────────────────────────────────
    // Whose colour it is picking: the accent's ("Custom accent") or Solid
    // colors' ("Home background custom", build 425).
    property string pickerFor: "accent"
    ColorPicker {
    id: colorPicker
        onHexRequested: {
            root.openEditor("Custom accent", false, true);
            editText = hex;
        }
        onApplied: {
            // (Build 425) Solid colors' Custom: its own key; the grid's check
            // moves to Custom, and Save there makes it Home's colour.
            if (pickerFor === "homebg") {
                settingsStore.set("Home background custom", hex);
                settingsEpoch++;
                if (colorGrid.visible) colorGrid.selected = solidColorOrder.indexOf("Custom");
                focusContent();
                return;
            }
            // As typing one always did: save the code, pick Custom.
            api.memory.set("Custom accent", hex);
            settingsStore.set("Color Layout", "Custom");
            settingsStore.set("Color LayoutIndex", accentOrder.split(",").indexOf("Custom"));
            memRevision++;
            settingsList.settingsVersion++;
            if (colorGrid.visible) colorGrid.selected = myColorOrder.indexOf("Custom");   // (build 424) the check moves to Custom
            focusContent();
        }
        onClosed: focusContent()
        onAcceptLabelChanged: if (visible) rebuildHelpbar()
        onVisibleChanged: rebuildHelpbar()
    }

    // ── Xbox sign-in (Microsoft, advanced): code, QR of the link, countdown ──
    // XboxData does the device-code flow; this shows it. B cancels (or
    // closes once it's done); A tries again after a failure, closes after
    // a success.
    property bool xboxSignOpen: false
    function openXboxSignIn() {
        xboxSignOpen = true;
        xboxSignPanel.forceActiveFocus();
        xboxData.startSignIn();
        rebuildHelpbar();
    }
    function closeXboxSignIn() {
        playBack();
        xboxData.cancelSignIn();
        xboxSignOpen = false;
        memRevision++;
        rebuildHelpbar();
        focusContent();
    }
    Rectangle {
    id: xboxSignPanel
        visible: xboxSignOpen; z: 100
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.85)
        focus: xboxSignOpen
        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: closeXboxSignIn() }
        Keys.onPressed: {
            event.accepted = true;
            if (event.isAutoRepeat) return;
            if (api.keys.isCancel(event)) closeXboxSignIn();
            else if (api.keys.isAccept(event)) {
                if (xboxData.signState === "fail") { playAccept(); xboxData.startSignIn(); }
                else if (xboxData.signState === "ok") closeXboxSignIn();
            }
        }
        readonly property string st: xboxData.signState
        Rectangle {
            anchors.centerIn: parent
            width: vpx(760); height: panelCol.height + vpx(56)
            radius: vpx(8)
            color: menuPal.light ? "#F2F2F2" : "#262626"
            border.width: Math.max(1, vpx(1)); border.color: menuPal.edge
            Column {
            id: panelCol
                x: vpx(32); y: vpx(28); width: parent.width - vpx(64)
                spacing: vpx(14)
                Row {
                    spacing: vpx(12)
                    Image { width: vpx(28); height: width; anchors.verticalCenter: parent.verticalCenter
                            source: "../assets/images/fluent/xbox.svg"; sourceSize: Qt.size(vpx(56), vpx(56)); smooth: true
                            layer.enabled: menuPal.light; layer.effect: ColorOverlay { color: menuPal.ink } }
                    Text { text: "Sign in to Xbox"; color: menuPal.ink; font.family: titleFont.name; font.pixelSize: spx(26); anchors.verticalCenter: parent.verticalCenter }
                }
                Row {
                    visible: xboxSignPanel.st === "code"
                    spacing: vpx(28)
                    Column {
                        width: panelCol.width - qrBox.width - vpx(28)
                        spacing: vpx(12)
                        anchors.verticalCenter: parent.verticalCenter
                        Text { width: parent.width; wrapMode: Text.WordWrap; color: menuPal.ink; font.family: subtitleFont.name; font.pixelSize: spx(17)
                               text: "Go to microsoft.com/link on your phone and enter this code:" }
                        Text { text: xboxData.userCode; color: theme.accent; font.family: titleFont.name; font.pixelSize: spx(52); font.letterSpacing: vpx(4) }
                        Text { width: parent.width; wrapMode: Text.WordWrap; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: spx(15)
                               text: "Or scan the code with your phone's camera. Sign in with the Microsoft account you use on Xbox." }
                        Text { color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: spx(15)
                               text: "Code expires in " + Math.floor(xboxData.secondsLeft / 60) + ":" + ("0" + (xboxData.secondsLeft % 60)).slice(-2) }
                    }
                    // Drawn here from the link (Global/qrcode.js): never an online QR service.
                    Rectangle {
                    id: qrBox
                        width: vpx(220); height: width; color: "white"; radius: vpx(6)
                        Image {
                            anchors.fill: parent; anchors.margins: vpx(6)
                            source: xboxData.verifyUri !== "" ? QR.svgDataUrl(xboxData.verifyUri, "#000000", "#ffffff") : ""
                            sourceSize: Qt.size(Math.round(width), Math.round(height))
                            smooth: false; fillMode: Image.PreserveAspectFit
                        }
                    }
                }
                Row {
                    visible: xboxSignPanel.st !== "code"
                    spacing: vpx(10)
                    width: panelCol.width
                    StatusMark { kind: xboxSignPanel.st === "ok" ? "ok" : xboxSignPanel.st === "fail" ? "fail" : ""; size: vpx(22); y: vpx(3) }
                    Image { visible: xboxSignPanel.st === "ok" && xboxData.gamerpic !== ""; width: vpx(48); height: width
                            source: visible ? xboxData.gamerpic : ""; sourceSize: Qt.size(hrpx(96), hrpx(96)); asynchronous: true; smooth: true }
                    Text { width: parent.width - vpx(100); wrapMode: Text.WordWrap; color: menuPal.ink; font.family: subtitleFont.name; font.pixelSize: spx(17)
                           text: xboxData.signText }
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap; color: menuPal.dim; font.family: subtitleFont.name; font.pixelSize: spx(14)
                    text: xboxSignPanel.st === "code" ? "Waiting for you to sign in…   B: cancel"
                        : xboxSignPanel.st === "fail" ? "A: try again   B: close"
                        : xboxSignPanel.st === "ok" ? "A or B: close" : "B: cancel"
                }
            }
        }
    }

    // ── On-screen keyboard overlay ────────────────────────────────────────
    // Uses the shared VirtualKeyboard (Global/) so the RA credential fields
    // match every other keyboard in the theme. This host keeps owning
    // editText; the keyboard reports edits back via onTextEdited.
    Rectangle {
    id: kbOverlay

        visible: kbOpen; z: 100
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.82)
        focus: kbOpen

        MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: closeEditor(); }

        // Built only while open: an 890-line keyboard used to be created
        // with every visit to Settings for the two RA text fields.
        Loader {
        id: credsKbLoader
            anchors.centerIn: parent
            active: kbOpen
            focus: kbOpen
            sourceComponent: Component {
        VirtualKeyboard {
            focus: kbOpen
            title: editSettingName === "Custom accent" ? "Hex code" : editSettingName === "__search" ? "Search settings" : editSettingName
            text: editText
            masked: editMasked
            allowClipboard: true        // COPY / PASTE for the API key

            onTextEdited:  editText = newText
            onAccepted: {
                // Search: the matches open as a page.
                if (editSettingName === "__search") { kbOpen = false; showSearch(editText); return; }
                // Custom color: only a real hex code is saved, and saving one
                // switches the accent to Custom (like typing one on the Xbox).
                if (editSettingName === "Custom accent") {
                    var hex = normalizeHex(editText);
                    if (hex === "") {
                        kbOpen = false;     // the info panel sits under the keyboard (z 60 vs 100)
                        root.openInfo("Not a color", "Type 6 hex digits, like 107C10 or #EB4910 (3 digits work too: #1C1).");
                        return;
                    }
                    // From the color picker: the code goes back into it, to
                    // preview before applying.
                    if (colorPicker.visible) {
                        colorPicker.setHex(hex);
                        kbOpen = false;
                        colorPicker.forceActiveFocus();
                        return;
                    }
                    editText = hex;
                    settingsStore.set("Color Layout", "Custom");
                    settingsStore.set("Color LayoutIndex", accentOrder.split(",").indexOf("Custom"));
                }
                // The Steam key: the spaces and line breaks a paste brings along go.
                if (editSettingName === "Steam Web API key") editText = steamData.normKey(editText);
                if (editSettingName === "Xbox client ID") editText = String(editText).replace(/[^0-9A-Za-z-]/g, "");
                if (editSettingName === "OpenXBL API key") editText = String(editText).replace(/[^0-9A-Za-z_-]/g, "");
                api.memory.set(editSettingName, editText);
                memRevision++;
                // Your name: the profile shows it at once, and its toggle unlocks.
                settingsEpoch++; settingsList.settingsVersion++;
                // Steam: the new key or profile is read at once; an old test result goes.
                if (editSettingName === "Steam Web API key" || editSettingName === "Steam profile") { steamData.reload(); steamData.testState = ""; }
                if (editSettingName === "Twitch client ID") twitchData.reload();
                if (editSettingName === "Discord webhook") { discordData.reload(); discordData.testState = ""; }
                if (editSettingName === "Discord server widgets") discordData.reloadWidgets();
                if (editSettingName === "Xbox client ID" || editSettingName === "OpenXBL API key") { xboxData.reload(); xboxData.testState = ""; xboxData.probeState = ""; }
                kbOpen = false;
                focusContent();
            }
            onCancelled:   closeEditor()
        }
            }   // Component
        }   // credsKbLoader
    }

    // Helpbar buttons
    // Helpbar buttons
    ListModel { id: settingsHelpModel }

    // Only rebuilt when the answer actually changes: clearing and repopulating
    // the model recreates the help bar's delegates, and doing that on every
    // cursor move is a hitch on every keypress.
    property int helpState: -1

    function rebuildHelpbar() {
        var want = 0;
        if (colorPicker.visible) {
            var lab = colorPicker.acceptLabel;
            want = lab === "Select" ? 7 : (lab === "Cancel" ? 8 : 9);
            if (want === helpState) return;
            helpState = want;
            settingsHelpModel.clear();
            settingsHelpModel.append({ name: "Cancel", button: "cancel", keep: false });
            if (want !== 8) settingsHelpModel.append({ name: lab, button: "accept", keep: false });
            return;
        }
        if (kbOpen || optionPicker.visible || pagesPicker.visible || infoOpen || xboxSignOpen || colorGrid.visible) want = 10;
        else if (gridPage !== "" && settingsGrid.activeFocus) {
            var gc = settingsGrid.cells[settingsGrid.current];   // currentCell lags inside onCurrentChanged
            if (settingsGrid.editing) want = 6;
            else if (gc && gc.kind === "item") want = 0;                 // (build 447: Library's items open a page or list; Home's Edit cards have no X action)
            else want = (gc && hasInfo(gc.key)) ? 1 : 0;
        } else want = 0;
        if (want === helpState) return;
        helpState = want;
        settingsHelpModel.clear();
        if (want === 10) return;                 // an overlay: its own keys
        if (want === 6) {                        // editing a grid value
            settingsHelpModel.append({ name: "Done", button: "accept", keep: false });
            return;
        }
        // The bar lays out right-to-left, so the LAST entry appended is the
        // one furthest left. Search (Y) sits on the right, as on the console.
        settingsHelpModel.append({ name: "Search", button: "filters", keep: true });
        if (want === 1) settingsHelpModel.append({ name: "More info", button: "details", keep: false });
    }

    Component.onCompleted: {
        rebuildHelpbar();
        applyStart();
        started = true;
    }
    // (Build 422) Search opened over Settings (Y) and a Settings result
    // chosen: XboxSearchPage sets settingsStartPage ("page:" / "search:")
    // without opening Settings again; it opens here, and B on that page
    // puts Settings back as it was and reopens Search (searchBack).
    property bool started: false
    readonly property string startReq: settingsStartPage
    onStartReqChanged: {
        if (!started || (startReq.indexOf("page:") !== 0 && startReq.indexOf("search:") !== 0)) return;
        var sb = { panel: openPanel, hub: hubParent, ci: catIndex, pi: panelCur, hc: hubCur, rail: rail.activeFocus,
                   row: settingsList.currentIndex, gcur: settingsGrid.current, text: searchText,
                   guide: guideReturnTab };                    // (build 472) from the Guide: back to it
        guideReturnTab = "";
        applyStart();
        leaveOnClose = false;
        sb.target = openPanel;
        searchBack = sb;
    }
    property var searchBack: null
    function backToSearch() {
        var sb = searchBack; searchBack = null; gridReturn = null;
        catIndex = sb.ci; panelCur = sb.pi; hubCur = sb.hc;
        openPanel = sb.panel; hubParent = sb.hub;
        if (sb.panel === searchPanel) { searchText = sb.text; searchFor(sb.text); }
        settingsList.settingsVersion++;
        if (!sb.panel) { (sb.rail ? rail : panelGrid).forceActiveFocus(); rebuildHelpbar(); }
        else {
            settingsList.currentIndex = sb.row;
            focusContent();
            if (gridPage !== "") settingsGrid.current = sb.gcur;
        }
        if (sb.guide) reopenGuideOn(sb.guide);              // (build 472)
        else reopenLibrarySearch();
    }
    function applyStart() {
        // Opened on a page (Customise Home, the Home page's RA box).
        // (Build 417) From Search (Global/XboxSearchPage.qml): "page:<name>"
        // opens that page, "search:<text>" these results for the text; B on
        // it then goes straight back to Search (leaveOnClose).
        var sp = settingsStartPage;
        if (sp.indexOf("search:") === 0) {
            settingsStartPage = "";
            showSearch(sp.slice(7));
            leaveOnClose = true;
        } else if (sp.indexOf("page:") === 0) {
            settingsStartPage = "";
            // (Build 472) "page:<name>#<setting>": the page, on that row.
            var hash = sp.indexOf("#"), rowKey = hash > 0 ? sp.slice(hash + 1) : "";
            leaveOnClose = openPageNamed(hash > 0 ? sp.slice(5, hash) : sp.slice(5));
            if (leaveOnClose && rowKey !== "") focusRowNamed(rowKey);
        } else if (sp !== "") {
            openPageNamed(sp);
            settingsStartPage = "";
        }
    }
    // (Build 417) Opened from Search on a page: closing it leaves Settings
    // (back to Search) instead of stepping out to the panels. Moving to
    // another page inside Settings clears it.
    property bool leaveOnClose: false

    onFocusChanged: { if (focus) currentHelpbarModel = settingsHelpModel; }


    // ── Info panel ────────────────────────────────────────────────────────
    property bool   infoOpen:  false
    property string infoTitle: ""
    property string infoBody:  ""

    function openInfo(title, body) {
        infoTitle = title;
        infoBody  = body;
        infoOpen  = true;
        infoPanel.forceActiveFocus();
    }
    function closeInfo() {
        infoOpen = false;
        focusContent();
    }

    FocusScope {
    id: infoPanel

        anchors.fill: parent
        visible: root.infoOpen
        enabled: root.infoOpen
        z: 60

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: 0.65
            MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: wheel.accepted = true; onClicked: root.closeInfo() }
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.6, vpx(600))
            height: infoCol.height + vpx(44)
            radius: vpx(10)
            color: menuPal.surface
            border.width: vpx(1)
            border.color: menuPal.edge

            Column {
            id: infoCol

                anchors { top: parent.top; topMargin: vpx(22)
                          left: parent.left; leftMargin: vpx(26)
                          right: parent.right; rightMargin: vpx(26) }
                spacing: vpx(12)

                Text {
                    width: parent.width
                    text: root.infoTitle
                    color: theme.accent
                    font.family: titleFont.name
                    font.pixelSize: vpx(21)
                    font.bold: true
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    text: root.infoBody
                    color: root.settingsTextColor
                    font.family: subtitleFont.name
                    font.pixelSize: vpx(15)
                    wrapMode: Text.WordWrap
                }
                // Footer: the B glyph and "Back". Hidden: no screen shows A or
                // B prompts any more (everyone knows B goes back).
                Row {
                    visible: false
                    anchors.right: parent.right
                    spacing: vpx(6)
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: vpx(18); height: vpx(18)
                        source: "../assets/images/controller/" + Utils.processButtonArt("cancel") + ".png"
                        sourceSize { width: Math.round(vpx(18) * 2); height: Math.round(vpx(18) * 2) }
                        smooth: true
                        opacity: 0.7
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Back"
                        color: menuPal.dim
                        font.family: subtitleFont.name
                        font.pixelSize: vpx(12)
                    }
                }
            }
        }

        // Swallows input so the list underneath can't move while it's open.
        Keys.onPressed: {
            if (event.isAutoRepeat) return;
            event.accepted = true;
            if (api.keys.isCancel(event) || api.keys.isAccept(event)
                || api.keys.isDetails(event)) {
                playBack();
                root.closeInfo();
            }
        }
    }

}
