# Changelog

All notable changes to XBSX|Experience, newest first. Dates are when each update was finished.

XBSX|Experience is a separate theme from [XboxOSv2](https://github.com/luxureousproductions-bit/XboxOSv2). It started as XboxOSv2's seriesSX branch, the Xbox Series dashboard redesign branched from refresh build 63, and moved into its own repository at build 150. It has its own version number per major update (theme.cfg `version`, starting at 1.0). Build numbers carry on from seriesSX. Entries below build 150 are that branch's history, kept as it was; entries from the XboxOSv2 era are under its own name.

---

## build 513 · 2027-01-02

- **Fix: mix images from an `images/` folder no longer replace your 2D and 3D box art.** Root cause: Pegasus has no "images" art type, so a Skraper / EmulationStation mix image arrives as box front, from a gamelist.xml `<image>` (Windows / Linux) or a metadata `assets.box_front: images/…` line (any platform, Android included). The theme took box front at face value, so whichever came first won, and its Miximage style only knew steamgrid and file names containing miximage / mix_image. Now a box front whose own folder is `images` (any case) counts as a mix image; a library that is merely stored under some "Images" folder higher up doesn't. The rule is a path test in the theme, so Windows, Linux and Android behave the same, and the Miximage option stays on Android.
  - **Miximage:** steamgrid first (renamed steamgrid folders work as before), then miximage / mix_image names, then `images/`. With no mix image: 2D, then 3D.
  - **2D box art:** the first box front that's neither 3D nor `images/`; an `images/` one only when the game has no other 2D box art. **3D:** unchanged, falling back to that same 2D choice.
  - **Media:** `images/` entries sit under the Miximage toggle instead of 2D box, labeled Miximage.
  - The same 2D rule is used by Box Art tiles, tiles on Box art art, Home's hero art on Boxfront, and the search / More cards. A setup that keeps real covers in `images/` still shows them as 2D when there's nothing else, but they're labeled and picked as Miximage.
  - Files: utils.js, Global/BoxArtGridItem.qml, Global/DynamicGridItem.qml, Global/MoreCard.qml, GameDetails/GameView.qml, GameDetails/MediaItem.qml, ShowcaseView/ShowcaseViewMenu.qml.

## 1.2.1 · released 2027-01-01 · build 512

From 1.2: Windows/Linux get an Xbox-style power menu in the Guide, Exit to desktop that closes Pegasus, and the Apps & App drawer settings page is removed.

## build 512 · 2027-01-01

- **Fix: Exit to desktop in the Guide's power menu (Windows / Linux) no longer opens Pegasus again.** Root cause: the tile launched the PC Apps entry like a game, so Pegasus put its theme away, ran the entry's `taskkill` / `pkill` (which couldn't end Pegasus while it was waiting on it) and brought the theme straight back when that finished, so it looked as if Pegasus closed and opened again. Now Exit to desktop asks Pegasus itself to quit, with the call its own Quit uses (`Internal.system.quit()`), only when the frontend has it; otherwise the entry launches as before. It's the tile whose title says exit, log out or sign out. Sleep, Restart and Shut down still launch their entries. Android is unchanged. File: Global/AppDrawer.qml.

## build 511 · 2027-01-01

- **A power menu in the Guide (Windows / Linux).** Profile & system's Power row, which said Coming soon, now opens the console's power screen in the Xbox action pop-up: "What do you want to do?", wide tiles three to a row (an icon on the left, the label beside it; the first one focused), and CLOSE under them. The tiles are your PC Apps collection's Power entries, in the order Sleep, Restart, Shut down, then the rest (the starter files add Exit to desktop); picking one runs it. With no Power entries, the menu says how to add them and shows only CLOSE. The Guide keeps focus throughout, so CLOSE, Back or a tap outside leave you on the Power row. The Power tile at the end of the Guide's bottom bar, and its small pop-out list, are gone. Android is unchanged: the row still says Coming soon on stock Pegasus FE, and opens Android's power menu when the frontend has one (api.device.openPowerMenu).
- **ActionPopup:** new `columns` (a grid, with up and down between rows) and `wideTiles` (the power screen's tile look). Existing pop-ups are unchanged.
- **New icons:** `assets/images/fluent/sleep.svg` (moon) and `exit.svg` (door and arrow), drawn like the other Fluent line icons. Restart and Shut down use the existing `arrow_clockwise.svg` and `power.svg`.

## build 510 · 2027-01-01

- **Devices & connections › Apps & App drawer removed (Windows / Linux only).** Its two rows did nothing useful on a PC, where stock Pegasus has no desktop app scanner. Each is fixed at its old default, as build 442 did for the page's other three rows; a saved other value is ignored from now on, with no migration.
  - **App drawer source:** always Auto, so Apps reads your "PC Apps" collection (or shortname pcapps). A collection you had picked instead now shows as a normal system.
  - **PC games in the App Drawer:** always off. PC games stay in the library and the system row, not in Apps' Games tab.
  - The page, its rows, their More info texts and defaults are gone, and Settings search no longer finds them (settingsindex.js rebuilt). Support for the "PC Apps" collection (Apps and the Guide's Power tile) is unchanged. Nothing changes on Android.
- **extras/pc-apps:** the README and both metadata headers say Apps instead of App Drawer, and the README no longer names keys.
- **Version:** buildinfo.js says 1.2, matching theme.cfg.

## 1.2 · released 2027-01-01 · build 509

From 1.1: system badges on/off in My games & apps, Favorites and Steam trophies as game-page buttons, steadier focus, the Xbox-style action pop-up for the remaining old dialogs, and two QML syntax checks in CI.

## build 509 · 2027-01-01

- **Favorites and Steam trophies on the game page's button bar.** **Steam trophies** (Steam icon) sits next to RetroAchievements for a Steam-matched game and opens its Steam trophies, as the Manage sheet's row does. **Add to favorites / Remove from favorites** (the heart+ icon) sits after Manage; it toggles in place, its label follows, and it keeps the Favorites group in step. Both stay in the Manage sheet too. Each is hidden (and skipped by left and right) when it doesn't apply, as the Manual button is. The bar still fits at 4:3. File: GameDetails/GameView.qml.

## build 508 · 2027-01-01

- **The Xbox action pop-up (part 2: the Guide and Make room for a game).** The three prompts left on the old full-width dialog now use `Global/ActionPopup.qml`: the Guide's **Delete group** (Delete group tile; CANCEL first), **Link your account to Discord** (Go to settings tile, focused first; B, CANCEL or a tap outside closes it and the pop-out) and **Make room for a game** (Manage games tile; CANCEL first), which opens over the library, Home's More options or Game details. The Guide keeps focus and drives the pop-up with its own keys (new `takeFocus: false`), so its key handling stays as it was; Make room still puts focus back on whatever asked. The pop-up's help-bar prompts work when clicked or tapped. Icons are existing ones (dismiss, settings, home). Files: Global/ActionPopup.qml, Global/AppDrawer.qml, theme.qml.

## build 507 · 2027-01-01

- **The Xbox action pop-up (part 1: My games & apps).** New `Global/ActionPopup.qml`: a dimmed screen, a band with the title and a line of detail at the top left, the choices as large rounded tiles (icon over label, the focused one in the accent frame) and CANCEL at the bottom left. Left and right move between tiles, down goes to CANCEL and up comes back; A picks, B cancels, a click or tap on a tile picks it, on CANCEL cancels, and a tap on the dimmed screen counts as B. Light and dark from the menus' palette; icons turn dark on Light. It replaces My games & apps' old full-width confirmation for Remove (a game; an app: from library, from apps, from both), Delete group, Delete all groups and the room prompt for an eleventh Home group (Manage groups). Focus still starts on CANCEL and goes back where it did before (the grid, or the toolbar, empty page or Manage it came from). Icons are existing ones (dismiss, library, apps, groups). The Guide's Delete group, Link to Discord and Make room for a game come in part 2. Files: Global/ActionPopup.qml (new), ShowcaseView/AllGamesMenu.qml.

## build 506 · 2027-01-01

- **A game's Welcome page: rounded corners and the accent focus frame.** Root cause: the page kept its own square look from before the shared frame existed: 3 px buttons with a square white border for focus, 4 px rows and square box art. Now one 6 px radius for the buttons, the box art (RoundedArt; square only if its shader can't run), the Recent activity rows and their frames, and the About block's frame. The focused button gets the theme's focus frame (ring, gap and glow, following Frame glow): in the accent over art, and in the band's ink (white, or near-black on a light accent) on the plain accent band with no art, where an accent ring would vanish. Rows use the menus' card colour (white on the light page, #2B2B2B on the dark one); the page colour is unchanged. File: RetroAchievements/RAGameWelcome.qml.

## build 505 · 2027-01-01

- **Focus frames stay whole at the ends of lists.** Root cause: these lists scrolled to the focused row with `positionViewAtIndex(..., ListView.Contain)`, which fits only the row itself, while the accent frame is drawn up to ~12 px outside it; with 8 px margins, a row at the top or bottom of the clipped list lost part of its frame. Now one shared helper in theme.qml, `frameInView(list, index)`, keeps `framePad` (13 px) between the focused row and the list's edges, and the lists have that much room around their rows. The rows and names stay exactly where they were. Lists: the Guide's achievements, My games & apps › Jump to a group (top, bottom and left), the gamerscore board (ends and sides) and an achievement's tips (top and bottom). Keys, mouse, wheel and touch unchanged. Files: theme.qml, Global/GuideAchievementsPop.qml, ShowcaseView/AllGamesMenu.qml, RetroAchievements/RAGamerscoreBoard.qml, RetroAchievements/RAAchievementDetail.qml.

## build 504 · 2027-01-01

- **Go-to games names its Customize.** On My games & apps' Go-to games page, More options and the Manage rail now say **Customize Go-to games** (was "Customize games & apps"). It opens the same layout panel. Other pages are unchanged. File: ShowcaseView/AllGamesMenu.qml.

## build 503 · 2027-01-01

- **Game page: A on Play no longer jumps to Manage.** Root cause: with mouse hover on, the game page's buttons and middle-row cards took focus on any "entered" from Qt, and Qt also sends one when the layout moves under a pointer that is sitting still (Play's text changing, a launch redrawing the page). A press could land on Manage instead. Now, with hover on, only a pointer that really moved takes focus (the theme's `pointerMoved()`, as other screens use), checked again as the pointer moves because "entered" can arrive before the pointer tracker updates. With hover off, "entered" only comes from a press, so taps and clicks behave exactly as before. Keyboard and controller unchanged. Files: GameDetails/Button.qml, GameDetails/GameView.qml.

## build 502 · 2027-01-01

- **Two more QML syntax checks in CI.** `tools/qml_semicolon.py` finds a `;` straight after the `}` of a QML object or grouped property (such as `anchors { fill: parent };`), and `tools/qml_trailcomma.py` finds a comma before `]`, or an empty `[ ]`, in a `property list<...>`. QML refuses both when the file loads, so until now they only showed on the device. Both run in `.github/workflows/checks.yml` (new "QML syntax" step) over every QML file; the theme passes both today. `tools/qmlsyntax_common.py` holds the part they share. No theme code changed.

## build 501 · 2027-01-01

- **System badges on/off in My games & apps.** A new **System badges** row, right after Logo on tile, in the layout panel (Customize games & apps). Full library: on by default, so nothing changes; Games, Apps and Play history follow it unless set on their own page. Each system: off by default, saved for that system only, and it doesn't follow Full library. Off hides the badge, the drawn badge and the cover strip (the art fills the tile); on a system's page, On shows that system's badge on its tiles. App category badges (emulator, game, app) follow the same row, so a system with Android apps or games now shows none until it's turned on there. Greyed out on Box Art, which has no badges. The row is in the panel only (not in Settings or its search). Home's "System badges on Home tiles" is unchanged.

## build 500

- **Download cleanup.** assets/images/icon_emulator.svg (source art for the system badge tool, not used by the theme) stays in the repo but is left out of the ZIP, through .gitattributes. Two dead lines there for files removed in build 499 are gone. No theme code changed.

## build 499

- **Repo cleanup: dev-only notes removed.** docs/ (CONSOLE_AUDIT.md, HUB_PLAN.md, PEGASUS_X.md, STEAM_SIGNIN.md, XBOX_PROFILE.md), ROADMAP.md and TESTING-windows.txt are deleted. None of them was in the theme you download (all were already left out of the ZIP), and no theme code changed.

## 1.1 · released 2026-12-22 · build 498

From 1.0: favorites are a group, smaller and even system badges, a fix for long system names, and updated Pegasus X notes.

## build 498

- **Hotfix: long system names in a system's view settings.** The title of the panel opened from Customize <system> (or the view button) now wraps to two lines and then ends in "…", inside the panel. Before, it had no width limit, so a long name such as "Nintendo Entertainment System" ran under the FOLLOWS SYSTEMS / OWN SETTINGS tag and past the panel's edge. The tag now lines up with the title's first line.

## build 497

- **Old favorite pin removed.** assets/images/favicon.svg (the pin favorited tiles showed until build 495) is deleted; nothing uses it. Home's pin icon (assets/images/fluent/pin.svg) is unchanged.

## build 496

- **System badges: one size, a little smaller.** The painted badges (the Game Pass, EA Play, Gold and X|S looks, and an app's category plate) are sized from one shared value in Global/sysbadges.js (`badgeScale`, `badgeScaleMore`), as a share of the tile's short side, everywhere they're drawn: Home's top row and rows, My games & apps, search, a collection's More page and a Game Card's More from. They're 17% smaller than before (0.83). On a More page and a Game Card's More from they're noticeably smaller (0.62); the More from page no longer has its own 75% box for Game Pass and EA Play. Corner margin, outlines (Gold too), placement, badge art and cover strips are unchanged. The category plate is decoded at its drawn size. Nothing shows in the Guide, as before.

## build 495

- **Favorites are a group.** Adding a game or app to favorites also puts it in your group named "Favorites", made the first time it's needed and never twice; removing it from favorites takes it out of that group. Ticking or unticking that group in Move to a group / Add to a group does the same as favoriting. Games that were favorites before this build aren't added until they're favorited again.
- **No favorite pin on tiles.** The pin on favorited tiles' title bars (and the one on 3D box art) is gone everywhere. Home's pins are unchanged.
- **Add to favorites / Remove from favorites** in Manage on the Game Card and in My games & apps, with a new heart+ icon (assets/images/fluent/heart_add.svg). A collection's More page uses the same icon for its favorites row.

## build 494

- **docs/PEGASUS_X.md brought up to date.** The Home button section now describes `homeButtonSupported`, `homeButtonPressed` and `homeButtonClosedMenu` and where theme.qml hooks them up. New notes cover the power menu (`openPowerMenu`) and each other Pegasus X-only feature and what stock Pegasus FE does without it. Docs only; no code, artwork or settings changed.

## 1.0 · released 2026-12-19 · build 493

The first official release. From here, each release gets its own heading with its version number (theme.cfg `version` is raised to match), and changes after it are listed above this one.


- **New fresh-install defaults (D01).** They apply only where nothing is saved: no migration runs, nothing is written at startup, and saved setups look the same.
  - **Library:** Layout is Poster (Grid Thumbnail Tall). The Apps page is Poster at Small, and Play history is Square. The Games page still follows the Default.
  - **Home:** the background is #3A3A3A. Restore default still writes "Default". The promo tiles are Random genre and Game Pass. Play cloud games with uses Browser when it's offered, else the first app offered.
  - **Home rows:**
    - Row 1: Poster
    - Row 2: Top by Publisher, Square
    - Row 3: Wide
    - Row 4: Top by Developer
    - Row 5: Box Art (row 5 is System)
    - Row 6: None
  - **Video previews:** all off, with no preview sound, including Home rows and Library.
  - **Game Card:** 2D box art, blurred background, and Main Genre as the fallback for More. The More page auto-plays video.
  - **Status bar:**
    - Clock, battery and headset on Home and in the Guide.
    - Wi-Fi on Home.
    - Controllers in the Guide.
    - Bluetooth nowhere.
    - Nothing else on other pages.
    - One shared default (theme.qml statusDefault) is read by the theme and by Settings.
- **First run no longer saves All games' old defaults over the Default layout.** migrateTileSize copies only values All games actually saved.
- **Files:** theme.qml, Settings/SettingsScreen.qml, ShowcaseView/AllGamesMenu.qml, ShowcaseView/ShowcaseViewMenu.qml, Global/CollectionMorePage.qml.

## build 492

- **Version 1.0.** buildinfo.js gains `var version = "1.0"`, which tools/bump_build.py leaves alone. Settings > Diagnostics (Theme build), the diagnostics text and the first lastrun.log line now read "Version 1.0 (build N, branch, date)".
- **lastrun.log is shorter.** These repeating lines are gone; the startup line, errors and one-time summaries stay.
  - [appcolors], one per app icon (AppColors)
  - [artcolors], one per picture (ArtColors)
  - [feed] rotate, [feed] og:image and [feed] picture (XboxFeed)
  - [home] focus re-seated, twice, and [promo] fade, twice (ShowcaseViewMenu)
  - [popups] words in, closed and closing after (RAFriendPopups)
  - [reader] hero (NewsReader)
- **theme.qml:** the temporary collection dump and the key-code log are removed, along with the logKeys and logCollections switches, which were both off. Ctrl+F still toggles the frame counter.
- **Social's full-screen screenshot** is decoded no bigger than the screen (RASocialTab sourceSize).
- **The 19 emblem PNGs are recompressed losslessly,** with identical pixels: 1,444,312 bytes down to 1,175,660.
- **Preferences > Library > Overrides:** a long system name and its subtitle now stay inside the card, ending in "…", focused or not. A card marked fit gets the card's width less its padding (SettingsGrid). An override with no saved shape or size now shows the Default's in its subtitle (was " · Medium").
- **Files:** Global/AppColors.qml, RetroAchievements/ArtColors.qml, Global/XboxFeed.qml, ShowcaseView/ShowcaseViewMenu.qml, RetroAchievements/RAFriendPopups.qml, Global/NewsReader.qml, theme.qml, RetroAchievements/RASocialTab.qml, Settings/SettingsScreen.qml, Settings/SettingsGrid.qml (agreed), assets/images/emblems/*/*.png.

## build 491

- **1.0 cleanup: removed six unused components and one icon.** Before deleting each, the whole repo was searched: the file name with and without extension, the type name as a whole word, path pieces and string-built paths. There is no qmldir, and theme.cfg doesn't name them. Nothing live used any of them.
  - Global/FavoriteFrame.qml, Global/ScrollingText.qml, Global/ShadowText.qml
  - Lists/ListGenreExpanded.qml, Lists/ListPublisherDeveloper.qml, Lists/ListTopGames.qml
  - assets/images/fluent/bookmark.svg. bookmark_filled.svg stays.
- **README.md is cut down to the title and its first paragraph.** The rest of the text and the screenshots (GitHub-hosted image links) are gone.
- tools/assetcheck.py: 0 missing, 1 unreferenced (icon_emulator.svg, which tools/make_sysbadges.py uses).

## build 490

- **Box ratio keeps the existing ratio control** (updated prompt 488, item 4). It's still shown only for a system on Box Art.
  - **Choices:** Auto, which is the system's box shape (the default), then the existing 0.25-0.99 ratio choices. They replace build 488's new 0.50-2.00 list.
  - **Same formula as before:** a typical box shape (1.4 tall) scaled by the ratio, with 0.66 neutral. A saved ratio looks exactly as it did.
- **A system already on Box Art keeps its saved ratio** (theme.qml migrateBoxRatio, once, with one lastrun.log line).
  - A system with its own settings on Box Art takes its saved Tile ratio as its Box ratio.
  - A Box ratio of 1.00 or more, saved by builds 488-489 as height / width, is converted back to the old scale.
- **Files:** ShowcaseView/AllGamesMenu.qml, Settings/SettingsScreen.qml, theme.qml.

## build 489

- **The Default layout moved to General > Personalization > Games & apps**, now a page of columns like Personalization > Home: a description card over each column's controls. Left and right move across the columns (the page pans like Home's), up and down move within one, and B goes back.
  - "Choose a tile size for My games & apps.": Tile size.
  - "Choose a tile style for My games & apps.": Layout.
  - "Choose what game tiles show.": Tile art, Logo on tile, Tile titles.
  - "Choose how tiles look and how systems are ordered.": Frame glow, System row order.
  - The keys and saved values are unchanged; no new keys.
- **Preferences > Library** keeps only "While a preview plays" (Hide the logo) and Overrides (Add a system and each override's page). Its lead text points to Personalization > Games & apps. An override's "Reset to default" now says "Use Personalization > Games & apps".
- **The Customize panel** (All games, and a system on Use default) says the Default layout is set in Personalization > Games & apps.
- **Search:** the moved rows are listed under General > Personalization > Games & apps. "Tile style" also finds Layout.
- **Files:** Settings/SettingsScreen.qml, Settings/settingsindex.js (regenerated), ShowcaseView/AllGamesMenu.qml (panel note text), tools/settings_index.py ("Tile style" added to Layout's old names).

## build 488

- **Full library tiles: Layout and Tile size replace Tile shape, Tile ratio and Tiles per row.**
  - **Layout:** Square (1:1), Poster (2:3) or Wide (16:9). Box Art is for a system with its own settings only.
  - **Tile size:** Small, Medium or Large, 6, 5 or 4 across. Wide tiles fit two fewer across: 4, 3 or 2. New installs start at Medium.
  - **Box ratio:** only for a system on Box Art. Auto uses that system's box shape; otherwise pick 0.50-2.00 in steps of 0.05 (height / width). It replaces Tile ratio, whose old values aren't carried over.
- **All games is the Default layout:** it has no settings of its own. Customize on Full library edits the Default, and the Overrides list on the Library settings page (and Manage's "Their own tile layout") shows only systems.
- **More options on a system now says "Customize <system name>"**, in the Start menu and on Manage. Everywhere else it still says "Customize games & apps". Both open the layout panel as before.
- **Preferences > Library** has the same rows: Layout and Tile size for the Default. An override page has Layout (with Box Art), Tile size, and Box ratio while that system is on Box Art. Search still finds Tile size as "Tiles per row" or "Tile ratio", and Layout as "Tile shape".
- **Saved values are moved once** (theme.qml migrateTileSize; one lastrun.log line). The old keys stay as they were.
  - If All games had its own settings, its shape, tiles per row, art, logo and titles become the Default first.
  - Tiles per row 3-4 becomes Large, 5 Medium, 6-8 Small, for the Default, each system and each of the Games, Apps and Play history pages.
  - A Default or page on Box Art becomes Poster. Systems keep their own shape, Box Art included.
- **Files:** ShowcaseView/AllGamesMenu.qml, theme.qml, Settings/SettingsScreen.qml, Settings/settingsindex.js, tools/settings_index.py (old names for search, agreed).

## build 487

- **Xbox Game Pass, Better xCloud and the Xbox app are separate choices** when playing an Xbox game you have no copy of.
  - **Xbox Game Pass:** com.gamepass, and com.microsoft.xcloud, the older cloud app. It's the cloud catalogue.
  - **The Xbox app:** com.microsoft.xboxone.smartglass and its beta, for remote play and cloud.
  - Game Pass and the Xbox app used to share one "Xbox app" row.
- **Only apps that play the game are offered:** Xbox games get Better xCloud, Xbox Game Pass, the Xbox app and GeForce NOW. Steam games get Steam Link, Steam and GeForce NOW.
- **The single achievement view launches the same way as a game's Welcome page:** the same apps, including Steam Link and Steam, and with one app it opens straight away.
- **Welcome's Launch game menu:** while it's open, the pill shows nothing and X doesn't refresh the page.
- **A game's Welcome page keeps its dark bar under the tabs** (the header's 25% bar, as before build 485). It has no drop shadow, and the art behind just that bar is blurred much more: RAArtBand's topBlurH, a tiny decode of the same art in the same cached layer.
- **Feed:** a card's focus frame is no longer cut off at the edges. The grid has room either side.
- **Files:** RetroAchievements/streamplan.js, RAGameWelcome.qml, RAProgressTab.qml, AchievementsView.qml, RAArtBand.qml, RAGameFeed.qml; tools/harness/test_streamplan.js (56 checks), tools/harness/androidrun.sh (CLOUDAPPS=pass).

## build 486

- **Launch game for Xbox and Steam games you have no copy of** (prompt 484). A game's Welcome page now has Launch game (the play icon) after Pin to Home and before See on …, for an Xbox or Steam game too.
  - **In your library** (a Steam import, an app tile or a Pegasus game): launches it as A on its tile does, as before (Progress launchOwnGame).
  - **Otherwise:** it hands the game to an app on this device that plays it. With one such app, that app opens at once. With more, a small menu lists them (RAStreamMenu, the More options look; B closes it and focus goes back to the button). With none, there's no button.
- **Reused, not rebuilt:**
  - the single achievement view's "Play with streaming": streamplan.js's rows, theme.qml's streamApps (the apps Pegasus imported, read with the app list, not on this page) and launchStream (which opens the app as Pegasus launches any app tile, on stock Pegasus and Pegasus X alike);
  - XboxData.cloudCheck, asked once per game when the button is pressed.
- **The apps:**
  - **Xbox games:** Better xCloud, the Xbox app (com.gamepass and the Xbox app packages) and GeForce NOW.
  - **Steam games:** Steam Link and Steam, both new to streamplan.js (com.valvesoftware.steamlink and com.valvesoftware.android.steam.community, Steam games only), then GeForce NOW and the other two, as before.
- **Links:** only Better xCloud's existing bxc://play link opens one Xbox Cloud Gaming game directly. Every other app opens on its home, because none documents a link for one game.
- **Where it shows:** Android only, where Pegasus imports the apps; elsewhere nothing changes.
- **Unchanged:** the single achievement view's pop-up still uses the three cloud apps it had (streamAny unchanged).
- **Tests:** tools/harness/test_streamplan.js covers the Steam apps (51 checks). tools/harness/androidrun.sh can import them (CLOUDAPPS=slink,steam).
- **Files:** RetroAchievements/RAGameWelcome.qml, RetroAchievements/streamplan.js, tools/harness/test_streamplan.js, tools/harness/androidrun.sh.

## build 485

- **No drop shadows on the Welcome and Feed bands.** Two dark strips sat under the tabs: the compact header's own 25% bar (0–120 px) and the band's darker tab strip from 481 (0–125 px), with their edges 5 px apart. There was also the soft step under the band.
  - All three are gone from a game's Welcome and Feed.
  - The header keeps its bar on the other tabs that use it (RAHeader's new `bar`, off for a game's Welcome and Feed in AchievementsView).
  - The art's dimming (darker to the left or evenly, and to the bottom) is unchanged.
- **The Feed's focus starts on the band's button again, and stays there.** It was a flag set as the posts arrived. A load that emptied the list first (Start › Refresh, or a slow read) switched it off, so the first card showed the accent focus frame instead of the button. Focus is now on the button unless you've moved into the cards.
- **The band no longer uses the game's small icon as its picture.** RetroAchievements' "mastered the game" posts carry the game's small icon; the band now skips it and shows the game's own art instead, as Welcome does.
- **Files:** RetroAchievements/RAArtBand.qml, RetroAchievements/RAGameFeed.qml, RetroAchievements/RAGameWelcome.qml, RetroAchievements/RAHeader.qml, RetroAchievements/AchievementsView.qml.

## build 484

- **Xbox, Steam and RetroAchievements games all get band art on Welcome and Feed** (prompt 483).
  - **Before:** the band used only fan art from your Pegasus library, so Xbox and Steam games (and RA games you don't have) got the plain accent band.
  - **Now:** RAArtBand tries a list in order, and a picture that fails to load moves on to the next.
  - **Feed only:** the newest post's picture comes first (482).
  - **Every game:** the game's fan art in your library (fanartFor).
  - **Xbox:** the title's hero or wide art from the Store and title data the game page already loads (det.Hero, not when it's only the box art), else the Store's first screenshot (xboxData.gameAbout, the Watch tab's fallback).
  - **Steam:** the library hero (det.Hero), else the header (det.Header). SteamData already builds both from the app id; no key is needed.
  - **RetroAchievements:** RA's in-game picture, else its title screen (the ones Watch uses).
  - **None:** the plain band, as before.
- **Nothing new is asked for.** These are URLs the game page already has. Which one loaded is remembered per game for the session, so reopening a game goes straight to it, and the picture comes back from the image cache.
  - The page shows at once with the plain band, and the art fades in over 200 ms once ready.
  - A slow or failed download never holds up the page or its buttons, and a new game never shows the last game's art.
- **The same look for every game:** Xbox, Steam and RA games use the same Welcome and Feed code, so 480's page colour below and 481/482's sizes apply to all of them.
  - Text on the band is white whenever there's art. It's black only on a light accent band with no art at all.
- **Unchanged:** achievements data, the buttons and what they do, likes, the Start menu and scrolling.
- **Files:** RetroAchievements/RAArtBand.qml, RetroAchievements/RAGameWelcome.qml, RetroAchievements/RAGameFeed.qml.

## build 483

- **A game's Feed: art at the top, no accent colour, Xbox sizes** (prompt 482). Measured on R19 (x 1.52, vpx = px / 1.5).
  - **The band** reaches from the top of the screen (behind the tabs) to 403 px (vpx(269)), with a darker tab strip to 125 px. Its art is the newest post's picture or clip thumbnail, else the game's fan art (fanartFor), else the accent band as today. It's soft and dimmed as the Welcome band (481), evenly here since the text is centred.
  - **On the band, centred:**
    - the newest post's source name (fpx(41), as the Welcome title);
    - its line ("made a game clip in <game>" for a clip, else the post's type);
    - its text (fpx(15), up to two lines, cut short);
    - one button, 70 × 315 px (vpx(47) × vpx(210)) with its top at 313 px: "View clip" or "View post". It opens the post as A on it does, so a post with nothing to open does nothing, as today.
  - **No posts:** just the game's name on the art.
  - **Scrolling:** the band scrolls away with the cards, and its words and button fade out before reaching the tabs.
- **Below the band:**
  - **Background:** the page's own colour in dark and light mode (as Welcome since 480), never the accent.
  - **Cards:** two centred columns of 637 × 313 px cards (vpx(425) × vpx(209)), 15 px apart, starting 547 px from the top (about 144 px under the band). Cards scroll under the band's room, never behind the tabs.
  - **Unchanged:** hearts and likes (473), and Refresh in the Start menu.
- **Focus:** the Feed opens on the band's button. Down goes to the first card, Up from the top row goes back to the button, and Up again goes to the tabs, with the page back at the top. X on the button likes the band's post. The page follows focus; wheel and drag scroll it.
- **Shared band (RetroAchievements/RAArtBand.qml, new):** the art band, used by both the Welcome page and the Feed.
  - It draws the picture 480 px wide, scaled up soft, fading in over 200 ms.
  - It dims it, draws the darker tab strip and the accent band with no art, and adds the soft step under the band.
  - It draws all that once into one cached texture.
  - The Welcome page now uses it with no visible change.
- **AchievementsView.qml:** one line hands the Feed the game's library match (progress), for its fan art.
- **Files:** RetroAchievements/RAGameFeed.qml, RetroAchievements/RAGameWelcome.qml, RetroAchievements/RAArtBand.qml (new), RetroAchievements/AchievementsView.qml.

## build 482

- **A game's Welcome page: the top band at Xbox's sizes, with soft art** (prompt 481). Measured on the 1080p Xbox capture (A01) and checked against R18; vpx = px / 1.5, so it scales with every screen and both text sizes.
  - **Tab strip:** 0–125 px, about 28% darker than the art, folded into the existing bottom gradient (no extra layer).
  - **Band:** ends at 614 px (vpx(409)), about 57% of the screen; it was vpx(318), about 44%.
  - **Box art:** 227 px tall (vpx(151)), its top at 240 px, its width still following the picture's shape. Its left edge stays in line with the content column below (vpx(100)); Xbox's column is 91 px in, ours 150, and the column wasn't moved.
  - **Title:** fpx(41), capitals about 44 px like Xbox's 45, level with the box art's top.
  - **Lines under the title:** fpx(15), capitals about 16 px.
  - **Buttons:** top at 519 px, 66 px tall (Xbox's in A01; R18 suggested ~73), 12 px apart (vpx(8)), text fpx(16) with about 17 px capitals.
  - **Headings:** Recent activity and About this game at fpx(23) (about 25 px capitals), starting about 34 px under the band.
- **Soft art:** the fan art is decoded only 480 px wide and scaled up smoothly, which softens it for nothing (no blur effect). The 474 dimming stays.
- **Speed:**
  - The art and its two dimming layers are drawn once into one texture (layer.enabled) and reused, so each frame paints the band once.
  - The accent band under it isn't drawn once the art is up.
  - The art decode is smaller than before.
- **Unchanged:** the lower area's colours (480), the buttons' actions and focus, scrolling and the pill.
- **Files:** RetroAchievements/RAGameWelcome.qml.

## build 481

- **A game's Welcome page: the lower area follows light and dark, never the accent** (prompt 480).
  - **Before:** the area behind Recent activity and About this game was the accent mixed with near-black, so it came out green with a green accent.
  - **Now:** it's the page's own background, theme.main, the same as Progress and the rest of the Achievements pages: dark grey in dark mode, the light colour in light mode.
  - **Text** there is the page's ink (theme.text): full strength for titles, about 72% for secondary lines and about 60% for the facts' names. It's white-ish in dark mode and dark in light mode, whatever the accent.
  - **Recent activity rows** use the Feed's card colour (white in light mode, #2e2e2e in dark), not a tint.
  - **Focus** still uses the accent.
- **Unchanged:** the top band, fan art, scrolling, buttons, pill and speed.
- **Other Achievements pages with accent fills** (not changed, listed in the report): your own Welcome tab's whole background (an accent gradient); a game's Progress header on a Mythic game (accent band); the tinted cards for your own entries on Social and a game's Social. Feed and Watch have none.
- **Files:** RetroAchievements/RAGameWelcome.qml.

## build 480

- **Home Box art rows never scroll** (prompt 479). Build 465 made every box the row's full height with its width from the box shape, so nearly square boxes (DS, 3DS, Game Boy family, PlayStation) came out wider than a Square tile: fewer fit, and the row scrolled.
  - **Sizing is now width-led** (HorizontalCollection boxW / boxH): width = min(Square tile width, row height / ratio) and height = width × ratio. A Box art row's itemWidth is now Home's Square tile width itself (homeSquare). No box is ever wider than a Square tile, and that per-box cap is the fit check: six boxes are never wider than six Square tiles. So a Box art row holds what a Square row holds, plus the More tile, and reaching More is the same slight slide.
  - **The size never comes from the image** (the art is cropped to the box).
- **Ratios:** a system missing from the table uses the default (1.40). Every ratio is held to 0.5–2.0 (sysbadges.js clampRatio).
- **Layout:** a box shorter than the row sits at the row's top. The row's height and the rows below don't move, and the gaps are the row's normal gap. The art still fills its box (cropped, centred, rounded).
- **The More tile** is the boxes' height (a System row's boxes are one system's), at its usual narrow width.
- **The focused title bar** on a filled box is now the box's own size, not the whole scaled picture's, so it stays inside the box (BoxArtGridItem).
- **Unchanged:** Square, Poster, Wide, Set to Home rows, group rows, More pages and the library.
- **Files:** Global/HorizontalCollection.qml, Global/BoxArtGridItem.qml, Global/sysbadges.js, ShowcaseView/ShowcaseViewMenu.qml.

## build 479

- **Home group rows: the Edit and Go to group buttons are as tall as a resting tile** (prompt 478). Global/HomeGroupRow.qml.
  - **Before:** each button was floor((tileW − 4) / 2) tall, and the pair started at y 0 of the row's grid. So the pair filled the whole tileW slot, the size of a focused tile. A resting tile is drawn at hqRestScale of that slot (0.95, or 0.92 in high-quality mode), centred (DynamicGridItem's scale). That left the pair sticking out above and below the resting tiles.
  - **Now:** the pair starts at restTop = round((tileW − restH) / 2), where restH = round(tileW × hqRestScale). The top button is floor((restH − 4) / 2) tall and the bottom one takes the rest, so the pair is exactly restH, level with a resting tile's top and bottom edges. The gap is still 4 px and the width is unchanged.
  - **Unchanged:** the buttons' own focus look, the row's spacing, scrolling and focus order, and Set to Home rows. Group rows on Home are always square tiles (homeSquare), so it's the same for every group row; no other row has these buttons.
- **Files:** Global/HomeGroupRow.qml.

## build 478

- **Like items in a game's Watch tab** (prompt 477).
  - **The heart:** every Watch tile has one at its bottom right, inside the bottom gradient: heart.svg, or heart_filled.svg when liked, white, the same size as the Feed's. There's never a count: none of Watch's sources has one, so the heart filling is the only sign. The label is cut short before the heart.
  - **Liking:** X on a focused tile likes or unlikes it, with the accept sound. A video keeps playing. Tapping or clicking the heart does the same without opening the full-screen view; a tap on the rest of the tile opens it as before.
  - **Where X does nothing:** on the filter drop-down, with its menu open, and in full screen, as before.
- **Storage:** the Feed's helpers in AchievementsView (handed to Watch as likeStore) and the same "Feed likes" memory key, one list with the newest 500. The key is "watch" + the item's src; for a stream it's "watch" + its login, so a new stream URL keeps the like. It's written only when a like changes. Nothing is sent and there are no new requests.
- **Pill:** on a focused tile it shows Select, Like (X), Back. On the drop-down, with its menu open, or in full screen it's as before. Clicking Like likes the focused tile. The comment that said X does nothing on Watch is fixed.
- **Files:** RetroAchievements/RAGameWatch.qml, RetroAchievements/AchievementsView.qml.

## build 477

- **Progressing, Backlogged and Completed are gone** (prompt 476). Putting a game in one did nothing useful (the Groups page never listed them), so they're removed everywhere:
  - **Add to a group sheets:** the Full library's, a Home tile's More options and the Game Card's.
  - **The Guide:** its group picker.
  - **Tiles:** the tile chip's colours.
  - **Launching:** a Backlogged game no longer moves to Progressing.
  - **theme.qml:** shelfMap, shelfEpoch, setShelf, shelfStatus, shelfCount and shelfNames, and every "shelf:" branch: group name, Home group ids, groupKeyHas and toggleGroupKey.
  - **AllGamesMenu:** shelfTabs, shelfRows and groupsBuiltShelf, plus its own "shelf:" branches.
  - **Bindings:** shelfEpoch is gone from every binding that read it.
- **Kept:** shelfId (game ids for pins, groups and Home), the sheet itself (shelfPage, shelfSheet, openShelfSheet, closeShelfSheet, pickShelf, shelfPick, shelfOpen, shelfEmpty), the "In <group>" chip (shelfLabel) and the empty card.
- **Saved data isn't wiped.** The "Shelf" memory key is no longer read or written and stays where it was. A "shelf:" key saved in HomeGroups is skipped as Home's group list is read, so no empty or misnamed row appears; the list isn't rewritten to remove it. GroupOrder already kept only your own groups.
- **Icons:** fluent/bookmark.svg is now unused (left in place). play_circle.svg and trophy.svg are still used elsewhere.
- **Files:** theme.qml, ShowcaseView/AllGamesMenu.qml, ShowcaseView/ShowcaseViewMenu.qml, GameDetails/GameView.qml, Global/AppDrawer.qml, Global/DynamicGridItem.qml, Global/CollectionMorePage.qml, Global/HomeGroupRow.qml.

## build 476

- **A game's Welcome page scrolls down** (prompt 475).
  - **Layout:** the band, buttons, Recent activity and About are now in one vertical Flickable. The tabs (AchievementsView's header) stay put and are drawn on top. Nothing changes while focus is on the buttons with the page at the top.
  - **Moving around:**
    - Down from the buttons goes to the first Recent activity row, or to About when there are none.
    - Down and Up move through the rows. Right from a row goes to About, and Left comes back to the row you left.
    - Up from the first row goes back to the button you left. Up from About goes back to the buttons.
    - Up from the buttons goes to the tabs, as before, and the page goes back to the top.
  - **Focus:** rows and About get the Feed cards' focus frame. About is one block with the full description (no 6-line limit) and all its facts.
  - **Scrolling:** the view follows focus, scrolling just enough to show all of it with a vpx(24) margin, clear of the tabs and the pill. It's animated over 200 ms (OutQuad). When About is taller than the view, Down scrolls by a third of the screen and Up scrolls back; once its top is showing, Up leaves it.
  - **Mouse and touch:** the mouse wheel and touch drag scroll the page, with no bounce past the ends. Tapping a row or About focuses it. Tapping a button works as before.
  - **On a new game, or coming back to the page:** it starts at the top, on the buttons.
- **A on a Recent activity row does nothing.** The Progress page has no call to open a given achievement's details: its openDetail opens the row selected on its own list. X stays Refresh, B goes back as before, and the pill is unchanged.
- **Speed:** no timers and no bindings that run while idle. The scroll animation runs only on a move.
- **Files:** RetroAchievements/RAGameWelcome.qml.

## build 475

- **A game's Welcome page shows its fan art** (prompt 474).
  - **Which games:** a game in your library with fan art now has it across the whole top band, behind the box art, title and buttons. It uses theme.qml's fanartFor, the same as the Showcase, so with Screenshot Fallback on a game with only screenshots shows one. The art fills the band's width, cropped, aligned to the top and clipped to the band. The band keeps its height.
  - **Dimming:** a gradient darkens the art from the left (about 64% black behind the box art and title, about 35% over the rest), and a second gradient darkens it toward the bottom edge, where it meets the step under the band. Two layers in all.
  - **Text colour:** over the art the band's text is always white, whatever your accent colour. Only the accent band still turns its text black on a light accent. The buttons keep their dark fill and focus frame.
- **No fan art, or not in your library** (Xbox, Steam or RetroAchievements games you don't own): the accent band exactly as before. Nothing is fetched from the web.
- **Speed:** the art loads in the background, decoded at the band's width (decodePxFor, as the Feed's pictures), and fades in over 200 ms once ready, so the band shows first and nothing jumps. A new game's art starts hidden, so the last game's never shows. No timers, nothing running while the page is idle.
- **Light mode:** the band looks the same as in dark mode; the area below follows light mode as before.
- **Files:** RetroAchievements/RAGameWelcome.qml.

## build 474

- **Like posts in a game's Feed** (prompt 473).
  - **The heart:** every Feed card has one at its bottom right: heart.svg, or heart_filled.svg when you've liked it. It's white over a picture, and the page's text colour on a card without one.
  - **The count:** an Xbox post shows its own like count from Xbox beside the heart, in the card's small text, when it has any. It moved out of the post's text ("· N likes"). Your like never changes it.
  - **Steam, RetroAchievements and other items** (Xbox Wire, Store pictures) show the heart alone.
- **X likes or unlikes** the focused card, with the accept sound. Tapping or clicking the heart does the same without opening the post. A, or a tap anywhere else on the card, works as before.
- **Likes stay on this device; nothing is sent.** OpenXBL's docs list no like call, Steam news and RetroAchievements comments have none, and XboxData has no like request.
  - **Storage:** one memory key, "Feed likes" { postKey: true }, written only when a like changes. The newest 500 are kept.
  - **postKey** = source, who, time and the first 40 characters of the title (or text).
  - **Helpers:** likeKey, isLiked and toggleLike are in AchievementsView, which hands them to the Feed (likeStore), so other tabs can reuse them.
- **Refresh moved to Start.** Start on a game's Feed opens More options with one item, Refresh (the shared OptionsSheet, set up like Social's). Refresh closes it and reloads; B or Start closes it.
  - **Where there's nothing to reload** (an Xbox game with the Microsoft sign-in), Start stays as before.
  - **Y is unchanged.**
- **Pill:** More options (Start), Select, Like (X), Back. More options is left out where Refresh isn't offered; Select and Like are left out on an empty Feed. With the sheet open it shows Select and Close. Each prompt does what its button does when clicked.
- **New icons:** assets/images/fluent/heart.svg and heart_filled.svg, Fluent Heart 24, recoloured white. The Fluent credit in THIRD_PARTY_NOTICES.md already covers them.
- **Files:** RetroAchievements/RAGameFeed.qml, RetroAchievements/AchievementsView.qml, the two icons.

## build 473

- **No Guide prompt on the Achievements pages** (prompt 472). The pill no longer shows its first prompt, "Guide" with the View icon, anywhere on Achievements. That covers your own tabs, a game's tabs, achievement details, filters and pop-ups opened from there. The pill only shows what the focused thing does, as the console does. Done by adding the achievementsscreen state to the list in theme.qml's leftPromptText.
- **Unchanged:** View still opens the Guide from these pages, every other prompt there stays, and every other screen keeps its Guide prompt.
- **No page draws a Guide prompt of its own.** The pages' own help lists (AchievementsView, RAProgressTab) have only "Select" (A) and their page prompts.
- **Files:** theme.qml.

## build 472

- **Guide People says which friends it's showing** (prompt 470). When Xbox is signed in with OpenXBL but Profile shown on Home isn't Xbox, People follows that other profile. It now says so: the Friends row's second line and the Friends pop-out's message show "Showing RetroAchievements friends. Change in My profile" (or Steam). With no list at all it says "Xbox friends are off. Change in My profile".
  - **A on the row or the note, or a tap or click,** opens Settings › General › Personalization › My profile with Profile shown on Home focused. B there reopens the Guide on People. If the Guide was opened over Settings, B first puts Settings back as it was, then reopens the Guide.
  - **Every other case is unchanged:** "Sign in to see your friends", "No friends to show", the rows, avatars, order and refresh pace. With Profile shown on Home on Xbox, nothing changes. The note is worked out from what's already loaded, so there are no new requests and nothing loads earlier.
- **How it opens:**
  - **Guide:** AppDrawer.pplNote / pplOpenProfile.
  - **theme.qml:** openSettingsFromGuide, plus guideReturnDepth / guideReturnTab, which reopen the Guide when B unwinds to that depth (as searchReturnDepth does for Search). Home and the RA launch, which rewrite the stack, turn it off.
  - **SettingsScreen:** a start page can name a row ("page:<name>#<setting>", focusRowNamed and startRow). B over Settings returns to the Guide instead of Search (searchBack.guide).
- **Files:** Global/AppDrawer.qml, theme.qml, Settings/SettingsScreen.qml (both approved).

## build 471

- **Search shows Hide system apps by its name.** Home's switch (key "Show apps in Jump back in") was listed as "Apps in Jump back in" in Search and in Settings' search results, an old label. It now says Hide system apps, as on the Home page.
  - **Its tick matches the Home page:** ticked when apps are hidden (the saved value is No). The new checkOnValue gives the value that means ticked for that one row; every other check row is unchanged.
  - **Old names:** "Apps in Jump back in", "Hide apps from Home" and "Hide emulators from Home" still find it (OLD_NAMES).
- **Files:** Settings/SettingsScreen.qml, tools/settings_index.py, Settings/settingsindex.js.

## build 470

- **Search finds old setting names** (prompt 469). Index entries can now carry "a", their old names (comma-separated), written by tools/settings_index.py from one table (OLD_NAMES). The script stops with an error if any entry in the table matches nothing. Search matches pages on their title or an old name, and rows on label, key, place or an old name. Results still show today's name and place.
  - **The table:**
    - Game Card page: Game details.
    - Text size, page and row: UI scale, Small, Medium.
    - Guide menu blur: App drawer blur.
    - Resolution: High quality mode.
    - Navigation volume: Menu sounds, Mute, Mute navigation sounds.
    - Xbox Unlink: Sign out, Sign out / clear. Twitch Unlink: Sign out.
    - Home's Hide system apps row: Hide system apps, Hide apps from Home, Hide emulators from Home.
    - Welcome & achievement toasts: Achievement/Welcome Toast.
    - First to Fourth promo tile: First tile, First tile (Browse your library); Second tile, Second tile shows; Third tile, Third tile shows; Fourth tile, Fourth tile shows.
  - **Page results:** a page whose old name starts with the text is listed first, as a title match would be.
  - **Row results found only by an old name** open Settings' own results for that row's key, since Settings' list doesn't know old names. That shows the one row, not an empty list.
- **Media carousel rows open their page.** A row result in Preferences › Media carousel goes to "page:Media carousel", the same way the page result does. B goes back to Search with the text and the result still selected. Every other row result opens Settings' own results as before.
- **Speed:** still one pass over each list per keystroke.
- **Files:** tools/settings_index.py, Settings/settingsindex.js, Global/XboxSearchPage.qml.

## build 469

- **The Startup chime switch is gone** (prompt 468). General › Volume & audio output › Startup & pop-ups now has Welcome & achievement toasts on row 1 and Friend sign-in pop-ups on row 2, with no gap.
- **The chime itself stays on.** It plays when the theme starts and as the toast sound, as before. The navigation volume is now its only control (sfxStartupVol = sfxVolume), so 0% still silences it. "Sound: startup chime" is out of settingDefaults, and the log lines now say "the navigation volume is 0%".
- **Once, on start:** a saved "Sound: startup chime" (and its Index) is cleared, and the log says "[sound] startup chime switch removed (was <value>)". If you had it off, the chime plays again.
- **Unchanged:** the Welcome & achievement toasts switch and its default, Friend sign-in pop-ups, when the chime plays, every other sound, and assets/sfx/startup.wav.
- **Search:** regenerated without "Startup chime sound". "chime" still finds the toasts row (its key is "Start up chime"). It is now listed as "Welcome & achievement toasts", the name shown on the page; it used to be "Achievement/Welcome Toast".
- **Files:** theme.qml, Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 468

- **Harness: the guideswitch tour follows today's Settings.** It still walked to Devices & connections and opened that page's first tile, which build 467 turned from Apps & App drawer into Controller & mouse, so it ended on the wrong page. The Guide Menu switch it was written for has been gone since build 429. It now goes to General › Personalization › Guide instead. It opens Customize the guide and closes it with B, opens it again and closes it with A on Close, opens and closes the Guide with the Guide button, then opens Customize once more from the tile. It checks for one sound per press throughout. No theme change.
- **Files:** tools/harness/clicktours/guideswitch.txt.

## build 467

- **Personalization › Guide opens Customize the guide straight away.**
  - **No Guide slides out first.** The Guide now opens already at rest and hidden, with Customize the guide shown at once. Its panel, dimming, status corner, hints and blur aren't drawn underneath (AppDrawer.openCustOnly; custOnly turns off the slide animation).
  - **B, or A on Close, shuts both at once**, with no slide and no slide sound. Focus goes back to the Guide tile in Personalization.
  - **Opening the Guide normally is unchanged.** The Guide button and Home still slide it out, and it still opens on Home.
- **Guide menu blur moved to General › TV & display options**, the row after Video sharpen. Same description. The saved key ("App drawer blur") is unchanged, so your setting carries over.
- **Devices & connections starts with Controller & mouse on Android.** The Apps & App drawer tile and its page are gone there. A panel marked desktopOnly is dropped by SettingsScreen's catsFor. On Windows and Linux the tile stays, with only its two rows (App drawer source, PC games in the App Drawer) and a new lead: "The App Drawer's PC games and source."
- **Search:** regenerated.
  - Guide menu blur is now under General › TV & display options.
  - The Apps & App drawer page is marked desktop-only (tools/settings_index.py reads desktopOnly). Search skips it on Android (XboxSearchPage checks pages the same way it checks rows).
- **theme.qml:** the Guide menu blur comment now names its new place.
- **Files:** theme.qml, Global/AppDrawer.qml, Settings/SettingsScreen.qml, Settings/settingsindex.js, tools/settings_index.py, Global/XboxSearchPage.qml.

## build 466

- **Text size: Standard and Large.**
  - **Two options instead of three:** Standard (the old Small, 1.08, the default) and Large (the old Medium, 1.25). The old Large (1.5) is gone. Nothing on screen changes size at either step.
  - **Your choice carries over.** The saved key is still "UI Scale" (with its Index). A one-time migration (migrateTextSize2, its own done flag, run after migrateTextSize) turns Small into Standard, and Medium and the old Large into Large, and snaps anything else to the nearest step. Build 156's names still land correctly: Default becomes Standard, Largest becomes Large. migrateTextSize keeps its own three-step table, so it works as before.
  - **New installs start on Standard.** Small screens no longer start on the bigger step. smallScreen is gone; screenInches and screenLine stay for the [screen] log line and the Display row.
  - **Two steps throughout:** textStepIdx, fpxAt(n, standard, large) and the textCurves scales and mult arrays now have two entries, today's Small and Medium values. fpxLocked stays Standard's size.
  - **The description is new:** "Makes the theme's text bigger and easier to read. Standard fits everything on screen. Large makes labels, prompts and descriptions easier to read; headings and tile names grow less, so nothing runs out of room."
- **Search:** regenerated; unchanged (it doesn't hold the option names). Searching "Text size" still opens the row.
- **Files:** theme.qml, Settings/SettingsScreen.qml.

## build 465

- **Home Box art rows sized to each system's box; group buttons closer together.**
  - **Box art rows on Home:**
    - Every tile is the row's full height (the same height as before, so the row and Home don't move). Its width comes from its system's box shape (front cover height / width, the new boxRatio in Global/sysbadges.js, same short names and aliases as the badges): Switch 1.62; 3DS and DS 1.10; Game Boy, Game Boy Color and Game Boy Advance 1.00; N64 and SNES 0.71; Genesis / Mega Drive 1.38; PlayStation 0.88. Anything else keeps the old 1.40.
    - The art fills the tile (cropped, centred) instead of being fitted inside a fixed slot, so there's no empty band, and the More tile is now the same height as the boxes. A row that mixes systems keeps the height, and each tile takes its own width.
    - Only Home's Box art rows change. Set to Home rows, group rows, Poster, Square, Wide, the More pages and the library are as before.
  - **Group rows on Home:** Edit and Go to group sit vpx(4) apart (they were a whole tile gap apart), each (tile − gap) / 2 tall, so the pair still lines up with the tile. The Set to Home rows' buttons are unchanged.
- **Files:** Global/sysbadges.js, Global/HorizontalCollection.qml, Global/BoxArtGridItem.qml, Global/HomeGroupRow.qml.

## build 464

- **Tile corners, and no strips in the Guide.**
  - **More pages and search (MoreCard):** only the card's four outer corners are round (vpx(6)). The cover strip's foot is now square where it meets the title box, through SystemBadge's new roundFoot (default true, so Home and library tiles don't change; a strip across the top keeps both ends round, since both are outer corners). The art tucks under the strip by the corner radius, as on the tiles, so its corner on the strip's side is hidden. With no strip, the art's top-left stays round.
  - **The Game Card's More from (devCard)** now matches:
    - Round outer corners, with the art's backdrop rounded on top.
    - The fanart through RoundedArt (its shader, no layer; plain Image if the shader can't run).
    - The strip with the card's radius and a square foot.
    - The title box's foot rounded, and the focus frame's corners to match (targetRadius).
    - The 75% Game Pass and EA Play badge rule is unchanged.
  - **The Guide menu shows no system badge or strip on any tile,** whatever Home's badge setting: the recent tiles and the pop-up group tiles pass no system name, badge or logo. Those two are the Guide's only tiles that take a system badge. Home, library, More pages and Game Cards keep theirs.
- **Files:** Global/MoreCard.qml, Global/SystemBadge.qml, GameDetails/GameView.qml, Global/AppDrawer.qml.

## build 463

- **Cleanup: unused assets removed.** Nothing in any .qml, .js, qmldir or theme.cfg names these, and no path the code builds can reach them. The files: 
  - assets/images: scanlines_v3.png, background.jpg, and icon_apps, icon_heart, icon_hidden, icon_launchers, icon_other, icon_reset, icon_system, icon_tools (.svg).
  - fluent: support, manage, accessibility, clock, lightbulb, updates (.svg).
  - sysbadge/spine/gba.png (the table uses gba_clean).
  - controller: 0, 1, 2, 3, up, down, left, right and controllerDpadDirections (.svg); the four "N - Copy.png"; and input_DPAD-D, input_DPAD-U, input_MOUSE, input_STCK-D, input_STCK-L, input_STCK-R, input_STCK-U and input_TURBO (.png).
- **Kept:** controller/0.png to 11.png (prompts load them by number), input_DPAD-L and input_DPAD-R (the manual), the Wi-Fi and keyboard icons, img.svg, icon_emulator.svg (tools/make_sysbadges.py), and every system badge, spine, logo, background, rating, genre, emblem and source image.
- GameView.qml: the Game Card's Manage icon comment now says the My games & apps rail uses briefcase.svg (since build 459). Comment only.
- tools/assetcheck.py is unchanged and passes (0 missing; icon_emulator.svg is the one unreferenced file, kept on purpose). No behaviour changes.

## build 462

- **Friend sign-in toasts show no controller prompt.** The stick-click glyph and "R3  Open" are gone from the toast (r3Row), on friend sign-ins and on summaries ("Sam and 4 others are online"). The words take that room: the pill is as wide as its words, up to its full width, and cut with … only past that.
  - R3, F2 and a tap still open Social's Friends list on that friend; only the hint is gone.
  - Welcome back, the timing, queue, animation, sound and the Friend sign-in pop-ups setting are unchanged. assets/images/controller/9.png stays.
  - The file's Opening comment and theme.qml's comment now say the toast shows no prompt.
- **Files:** RetroAchievements/RAFriendPopups.qml, theme.qml (comment only).

## build 461

- **Guide: XBOX Support goes; Magnifier takes its place.** Guide › Profile & system now reads: account, Add or switch, Sign out | Settings, Customize the guide | Magnifier, Power. That's one Magnifier row, and no XBOX Support (it was Coming soon, and nothing else used it).
  - The second divider and its gap move to row 5, over Magnifier (profRowTop: r >= 5; the divider: index === 3 || index === 5).
  - **Magnifier** stays row 5 with its own action (the Guide closes, and zoom comes on centred on what had focus). **Power** is now row 6, with the same rules as build 460.
  - The comments naming the old rows are updated (profRow, the tab's description, soonSpot's list).
  - fluent/support.svg is no longer used anywhere, but it stays in this build.
  - Settings › Accessibility › Magnifier and its search entry are unchanged. It's the same on Pegasus X and stock Pegasus.
- **Files:** Global/AppDrawer.qml.

## build 460

- **Guide Power comes back on stock Pegasus FE (power menu API).** Guide › Profile & system ends with Power on both frontends again, after XBOX Support (build 397 had hidden it on stock Pegasus).
  - **With the power menu API** (api.device.openPowerMenu: Pegasus X 2300+, or stock Pegasus with upstream PR #1198), A or a tap opens Android's power menu, or Accessibility settings when its service is off. It's one code path for both frontends, and the Guide stays behind it.
  - **Without it** (every released stock Pegasus today), Power shows "Coming soon" while focused, and A or a tap does nothing. The API is only checked with typeof (theme.qml pgxPower) and never called or read when it isn't there, so there's no warning in the log.
  - Pegasus X is unchanged. The comments that said Power was Pegasus X only now say it follows the API, and pgxPower's comment covers stock Pegasus with #1198 (the name stays). The Guide's PC Power tile is unchanged.
- **Files:** Global/AppDrawer.qml, theme.qml (comment only).

## build 459

- **My games & apps: Settings moves inside Manage; Manage gets Xbox's briefcase.**
  - **The rail's Settings item is gone,** along with goRail's branch for it and the comments about it. The rail ends with Manage, under its divider, and Down stops there.
  - **Settings is the last tile on the Manage page,** after Their own tile layout: gear icon, no count, the same panel style as the others. A, a tap or a click opens the Settings screen the rail item opened. B comes back to the Manage page on the Settings tile (snapshotPage keeps manageRow, and restorePage sets it again, clamped).
  - **Icon:** the rail's Manage uses the new assets/images/fluent/briefcase.svg, Fluent UI System Icons' Briefcase (briefcase_24_regular, white, unchanged; from the same Fluent icon set THIRD_PARTY_NOTICES already credits). The Game Card's Manage keeps icon_manage.svg (controller with gear). fluent/manage.svg is unchanged.
  - The other tiles, rail pages and counts are unchanged.
- **Files:** ShowcaseView/AllGamesMenu.qml, assets/images/fluent/briefcase.svg (new).

## build 458

- **On Home, A opens the Game Card and X plays.**
  - **A** on any Home game or app tile opens its Game Card (gameDetails). That covers the top row (Jump back in and pinned games and apps), Collection rows 1–6, group rows and a Set to Home row's art tile. Apps and Pegasus imports open their card too. A pinned system still opens its system.
  - **X** on the same tiles launches straight away (launchGame, as More options' Play game does, with the same accept sound).
  - **X does nothing elsewhere on Home** and is taken: More tiles, group row buttons, systems, live tiles, the nav bar, Back to top.
  - **Help bar:** "Play" on X on a collection row's game tile, next to More options (More options, Play, Search). It isn't shown on a More tile. Clicking it plays.
  - **Unchanged:**
    - A on More tiles, group row buttons, the Set to Home row's achievement, club and screenshot tiles, systems and promo tiles.
    - Start's Play game and Game card.
    - The More page, Search results, My games & apps and the library keep openGame's rule (HorizontalCollection only uses the card on Home's rows).
- **Files:** ShowcaseView/ShowcaseViewMenu.qml, Global/HorizontalCollection.qml, Global/HomeGroupRow.qml, Global/HomeGameRow.qml.

## build 457

- **Home refresh moves to More options; X stops refreshing.**
  - **Refresh Home** (arrow_clockwise) is in the More options sheet on every Home spot, just above Customise Home. It picks Home's rows again and keeps focus on the same row and tile, where that tile still exists.
  - **Start opens More options everywhere on Home.** A spot with no options of its own (the nav bar, Back to top, the other promo tiles, a row's More tile) gets a sheet with Refresh Home and Customise Home. Closing it from the nav bar goes back to the button it was opened from. B still opens Pegasus's own menu.
  - **X does nothing on Home** in this build (build 458 gives it Play). It is taken, so Pegasus doesn't act on it.
  - **Help bar:** "Refresh" on X is gone. "More options" shows wherever Start opens the sheet, now everywhere on Home, the More tile included. Clicking it opens the sheet.
  - The live tile's and the genre tile's own Refresh items are unchanged.
- **Files:** ShowcaseView/ShowcaseViewMenu.qml.

## build 456

- **System row ("Play Something New For"): only games you can see, and it stays put after a game.**
  - **Counts and shows only games Home shows,** by homeHideRows' rules: library hides and duplicate imports, Home's hidden titles, and apps and emulators while Hide system apps is on. The check runs on each game as the system's games are read (homeGameShows), so it needs no row index. A system needs 10 or more visible games to be picked. Counting stops at 10 for each system.
  - **Not played first:** visible games not played yet come first, then played ones, each best rated first, up to 50. Then the row is sorted by rating as before. The same system always gives the same games.
  - **Returning from a game,** the picked system (saved by shortName in "Showcase randoms") comes back with its games instead of a new pick. Home refresh picks again.
  - **A hide change** rebuilds the row from its system, so newly hidden games drop out, and picks again only if the system is now under 10 visible games. The hide set also changes once while Home starts, and re-picking on that would undo the restore after a game.
  - **No system with 10 visible games:** the one with the most, logged, filled to 10 from Recommended's list as in build 455. Never an empty row.
  - Box Art and the other shapes, the title, the More tile and the 50 cap are unchanged. It refreshes at startup, on Home refresh and on a hide change, never on focus.
- **Files:** Lists/ListRandomSystem.qml, ShowcaseView/ShowcaseViewMenu.qml.

## build 455

- **Favorites, Most Played and short rows fill up to 10.** Favorites, Most Played, Top by Genre, Top by Publisher and Top by Developer each show at least 10 games:
  - **10 or more of their own:** no change (Favorites and Most Played keep their model).
  - **1 to 9:** the row's own games come first, in their order, then games from Recommended's list (random visible games, already built) until there are 10. No game shows twice. A library too small for 10 shows what there is.
  - **None:** the row shows Recommended's games, titled "Picked For You", never an empty row.
  - **When the fill is built:** when the list's count settles (Qt.callLater), when the pick or the fill changes, and on Home refresh; never on focus or scrolling. It's kept in the list, and currentGame(index) returns the right game for both kinds.
  - **Fill games behave like the row's own:** A, More options, the More tile and the More page list them after the real games. Home's collection rows don't offer "Remove from this list" anyway.
  - **Returning from a game,** Recommended now comes back as it was (its picks are saved in "Showcase randoms" and checked against each game's id), so the filled rows do too. Before this, Recommended was picked again after every game.
  - **Favorites and Most Played** do no filtering at all while no Home row (Collection 1–6) uses them.
- **Fix: returning from a game now restores Home's rows.** fromGame in theme.qml was a live binding (api.memory notifies), so it went false as soon as returnedFromGame() cleared the "Resume" key, before Home was built. Home re-picked Publisher, Developer and Genre after every game. Startup now keeps its first value. The same fix stops the Welcome back toast from showing after a game, as its own check intended.
- Recommended, Recently played, Set to Home rows, group rows and the Guide's Favorites are unchanged.
- **Files:** Lists/ListFavorites.qml, Lists/ListMostPlayed.qml, Lists/ListGenre.qml, Lists/ListPublisher.qml, Lists/ListDeveloper.qml, ShowcaseView/ShowcaseViewMenu.qml, theme.qml (fromGame, approved).

## build 454

- **Top by Genre: a main genre with its sub-genres, 10+ visible games.**
  - **Genre joins the Publisher and Developer pass** (Utils.homeGroups), in the same single pass. Each distinct genre string is worked out once.
    - The string is split at "," and ";", and each genre's main part is the text before "/", " - " or ":". So "Action / Platformer" counts as Action, and a game counts once per main genre.
    - Lower case and trimmed, curly quotes as '. Synonyms are spelled one way: Platformer = Platform; RPG and Role Playing (Game) = Role-Playing; Shmup and Shoot em up = Shoot 'em up; Beat em up = Beat 'em up; Sport = Sports; Driving = Racing; Shooting = Shooter; Simulator = Simulation; Fighter = Fighting.
    - A hyphen key whose first part is also a genre joins it ("Action-Adventure" joins Action). This is one loop over the genres, not the games.
    - Application and Emulator never become genres. The row's title is the most common spelling of the main part.
  - **Picks:** only genres with 10+ visible games. If none has 10, the biggest is used and logged.
  - **ListGenre is a plain array** like the Publisher and Developer rows: visible games by rating, at most 50. Its full-library ExpressionFilter is gone.
  - **"Showcase randoms"** saves the genre key, restored after a game. An older build's saved genre is read through its key, and picked again if under 10. A hide change re-picks only a row now under 10.
  - **Speed:** the pass now keeps each distinct value's own row list, and works out keys and spellings once per value afterwards. The old candidate pools (homePools) and its separate genre pass are gone.
  - The [homeGroups] log line now also gives the genre count.
- The Random genre promo tile, row titles, the More tile, the More page and X refresh are unchanged.
- **Files:** utils.js, Lists/ListGenre.qml, ShowcaseView/ShowcaseViewMenu.qml.

## build 453

- **Publisher and Developer rows: close names count as one, 10+ visible games.**
  - **One pass (Utils.homeGroups):** a single pass over the library reads each game's publisher and developer (the first name before ; / |) into name groups. Each distinct name's key is worked out once and cached. The key rules:
    - Lower case, no . or ', no text in brackets, and other punctuation becomes spaces. A leading "the" is dropped.
    - After the first word, company words are dropped (Inc, Co, Ltd, Entertainment, Studios, Games, of America, EAD, R&D and the like).
    - Aliases are spelled out: EA = Electronic Arts; SCE, SCEA, SCEE and SIE = Sony.
    - Keys are bucketed by their first word, or the first two when the first is generic (Data, Game, Super, Team…). In a bucket, a longer key joins a shorter one that starts it (Ubisoft Montreal joins Ubisoft). A one-word key takes others in only when 3+ games use it as their whole name, so "David Games" never swallows every David.
    - The row's title is the group's most common spelling.
    - Nintendo, Nintendo EAD and Nintendo Co., Ltd. are one Nintendo group.
  - **When it builds:** on startup, on Home refresh and when the library's size changes; never on focus, scroll or draw. A hide change only recounts each group's visible games, and re-picks a row only if its group is now under 10.
  - **Picks:** only groups with 10+ visible games. If none has 10 (a small library), the biggest is used and logged.
  - **The rows are plain arrays** (like Recommended): the group's visible games, best rated first, at most 50. The full-library regex filters are gone.
  - **"Showcase randoms"** saves each row's group key, which is restored after a game. An older build's saved name is read through its key, and picked again if its group has under 10 visible games.
  - Log line: "[homeGroups] N games, M groups, X ms".
- Genre rows, titles, the More tile and X refresh are unchanged.
- **Files:** utils.js, Lists/ListPublisher.qml, Lists/ListDeveloper.qml, ShowcaseView/ShowcaseViewMenu.qml.

## build 452

- **Home rows: Top by Genre 2 goes; Box Art only for System.**
  - **Top by Genre 2 is gone** from all six Content lists; the other choices keep their order. Home no longer picks a second random genre. An old "Showcase randoms" that still holds genre2 loads fine (the value is ignored). Collection 5's default is now System.
  - **Box Art is for System rows only.** Tile shape offers Box Art only when that row's Content is System; other sources offer Wide, Poster (Tall) and Square. Changing Content away from System while on Box Art sets the shape to Tall (same width, six to a row). Changing back to System doesn't bring Box Art back by itself.
  - **One-time migration (migrateHomeRows, its own done key):**
    - A row saved as Top by Genre 2 takes the first of System, Most Played, Favorites, Top by Developer, Top by Publisher that no other row uses, or None if all are used.
    - A row that isn't System and is on Box Art (or the old 3D Box) becomes Tall.
    - Every saved Content Index is rewritten, since the lists lost an entry. Each change is logged with [home].
  - **Safety nets in getCollection:** Top by Genre 2 takes the source the migration would pick, so it is never an empty row or the whole library. Box Art or 3D Box on a row that isn't System draws as Tall.
  - **Settings › Home rows** finds each row's value by name, so the shorter lists show the right entry.
  - Set to Home rows, group rows and the More page are unchanged.
- **Search:** regenerated; unchanged.
- **Files:** Settings/SettingsScreen.qml, ShowcaseView/ShowcaseViewMenu.qml, theme.qml.

## build 451

- **Remove from Apps replaces Remove from App drawer.** Removing an app now offers REMOVE FROM LIBRARY, REMOVE FROM APPS, REMOVE FROM BOTH and CANCEL. The line under the title reads: "Choose where it goes. You can bring it back from Filter › Hidden or Manage › Hidden apps."
  - **Remove from Apps** takes the app off My games & apps › Apps (it used to leave that page only when removed from both). Remove from library alone keeps it on Apps. Both use the same saved hide as before, so nothing needs migrating.
  - Pins and groups aren't touched by either, as before.
- **Apps page, empty:** "Apps from your Android collections show up here, A to Z." It no longer mentions the App Drawer.
- **Files:** ShowcaseView/AllGamesMenu.qml.

## build 450

- **Manage: one section, and games and apps are no longer listed twice.**
  - **Hidden games** lists only games: ROMs, and Android games (the Android games collection, or what the Apps page files under Games). An app hidden from the library is no longer listed here as well.
  - **Hidden apps** lists every other Android entry that is hidden, from Apps, from the library or from both, with a line saying which. An Android game hidden from Apps alone is listed here, since it isn't in Hidden games. Unhide still clears both.
  - **RetroAchievements matched by hand** only shows on Pegasus X, the only frontend that saves a match by hand.
  - **Reset groups is gone,** along with its two resets (groups, and Progressing, Backlogged and Completed). Each group still has its own Delete.
  - **The Settings heading is gone:** Customize games & apps and Their own tile layout are now panels in Manage.
- **Files:** ShowcaseView/AllGamesMenu.qml.

## build 449

- **No device names in the theme's text.** Resolution's More info (Settings › General › TV & display options) no longer names a device:
  - Ultra (4K): "for docked and PC use" is now "for big screens and powerful devices".
  - Base (720p): "the lightest, for the original Odin" is now "lightest, for older or lower-powered devices".
  - The lead, High (1080p) and "Theme reload recommended" are unchanged.
- **Searched every shown string** for device and handheld brand names. Resolution was the only one. The other matches are code comments and the Android package list in AppLibrary, which are never shown.
- **Settings search:** unchanged (it holds no descriptions). Regenerated and confirmed current.
- **Files:** Settings/SettingsScreen.qml.

## build 448

- **Game details becomes Game Card (display only).** In Preferences the panel and page are called Game Card. The page title comes from heading, as on the RetroAchievements panel. pageName stays "Game details", so start pages and links still find it. Lead: "The Game Card page: art, background and the More section." The panel keeps build 443's icon, and every settingName is unchanged.
  - The More info texts for Box art style, Background art and Blur background say "Game Card".
  - **Status bar › show on:** the list and its summary show "Game Card" (a separate display list, statusPageNames). The saved keys are still "<item> on Game details", so your choices carry over.
- **Media carousel gets its own panel,** after Game Card, using the existing img icon. Lead: "Which items show in the Game Card's media carousel." It is a plain list page with the same 11 switches, in the same order (new listmodel mediaCarouselModel). Game Card keeps its six rows. The keys are unchanged, so saved values carry over with no migration, and nothing that reads them changed.
- **Search:** regenerated. The six rows show "Preferences › Game Card", the 11 switches show "Preferences › Media carousel", and the Game Card page is listed by its new name.
- **Files:** Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 447

- **Library overrides: add and edit a system in Settings (step 2 of 2).** Settings › Library's Overrides column now starts with **Add a system**, and A on an override opens its own page instead of setting it back.
  - **Add a system** lists every Library tab still on the default, in the Library's system order, with All games first when it uses the default. Picking one gives it its own layout, starting from the Default values (as makeSysOwn does), and opens its page. When nothing is left, its line says "Every system has its own".
  - **An override's page**, titled with the system's name or "All games", in the Library page's style:
    - **Layout:** Use default / Its own.
    - **Tiles:** Tile shape, Tile ratio, Tiles per row, Tile art, Logo on tile, Tile titles. A system uses its "<shortName> - <row>" keys and All games its AllGames keys (with the same Index the Y panel writes). On Use default they show the Default values; changing one gives the entry its own layout, starting from what it shows, as the Y panel does.
    - **Reset to default:** sets Layout back to Use default. Nothing is deleted, so Its own brings back the last values.
    - The same greying as the Default layout (Box Art greys Tile art and Logo on tile, Square greys Tile ratio). Box-front art turns the logo off.
  - **B** goes back to the Library page on that entry, or on Add a system if the entry went back to the default.
  - Same keys as Full library's Y panel, so each page and the system's tab show the same values. No new keys: the Index the grid writes next to a system's key or a Layout flag is removed.
  - Override rows no longer show the old "Back to Systems" hint.
- **Search:** unchanged. The six Default layout rows still open the Library page, and the override pages have no entries (the list is regenerated and stays the same).
- **CHANGELOG:** build 443's entry now names the two deleted icons in words instead of by path, so searching for those paths finds nothing.
- **Files:** Settings/SettingsScreen.qml, Settings/settingsindex.js (regenerated, no change).

## build 446

- **Library: one Default layout, All games becomes an override (step 1 of 2).** The old Systems tile settings are now the Default layout for every system and for All games. A new flag, All Games - Use theme settings, decides whether Full library uses the default ("Yes") or its own six All Games values ("No").
  - **AllGamesMenu:** Full library reads the All Games values only when the flag is No; otherwise it uses the Default layout. Games, Apps and Play history still fall back to whatever Full library uses.
  - **Y panel in Full library:** its top row is now the same as a system's: "Use default" / "Its own". Changing any value while on the default copies the default values across first (3D Box saved as Box Art), then sets the flag to No. The systems' "Follow Systems" option is now "Use default".
  - **Manage › Their own tile layout** (previously the layouts row) lists All games first when it has its own layout. Setting it back turns the flag back to Yes.
  - **Migration, once (migrateAllGamesOverride, its own flag):** if all six All Games values match the Systems values (3D Box counts as Box Art), the flag is set to Yes; otherwise it is set to No. Nothing else is written, so Full library and every system look exactly as they did. It runs straight after migrateSettingsV2 instead of next to migrateMenuSounds, because V2 can rewrite the Grid keys it compares.
- **Settings › Library, in the Volume page's layout:** Default layout (Tile shape, Tile ratio, Tiles per row, Tile art, Logo on tile, Tile titles); While a preview plays (Hide the logo); Overrides (All games first if it has its own, then each system with its own, 6 per column; tap one to set it back; "None yet" when empty). Lead: "One default layout for All games and every system. Y on a system's tab gives it its own." The All Games section is gone.
- **Search:** regenerated; the All Games rows are gone and the Default layout rows point to Library.
- **Files:** theme.qml, Settings/SettingsScreen.qml, ShowcaseView/AllGamesMenu.qml, Settings/settingsindex.js.

## build 445

- **One hide on Home: Hide system apps now covers apps and emulators** (Settings › Personalization › Home). The two separate hides, Hide apps from Home and Hide emulators from Home, are gone, along with their column, their More info and their defaults.
  - **What it hides:** with Hide system apps on, apps and emulators leave Jump back in and Home's rows. theme.qml's omitAppsLive and omitEmulatorsLive both read it now, so Home's row filtering works as before.
  - **What it never hides:** games, anything pinned to Jump back in, and apps and emulators in your groups (HomeGroupRow keeps emulators now as well as apps).
  - **Migration, once (migrateHomeHides):** if either old hide was on, Hide system apps is turned on, and it's logged.
  - **Column 1's card:** "This will hide apps and emulators from Home. Anything you pin, and anything in your groups, will still appear."
- **System row order moves to Games & apps,** after Frame glow, with the same key, options and saved value. Games & apps' lead: "How tiles are drawn, and the order of the system row.". Home's rows card no longer mentions it, and Home has 8 columns, still flush with no vertical scroll.
- **Search:** System row order is listed under Games & apps; the two old hides are gone.
- **Files:** theme.qml, Settings/SettingsScreen.qml, Global/HomeGroupRow.qml, Settings/settingsindex.js.

## build 444

- **Home's promo tiles: one dropdown per tile, each with None** (Settings › Personalization › Home, column 5). These replace the four on/off checks and the three "shows" pickers:
  - **First tile:** Browse your library, None.
  - **Second tile:** RetroAchievements, Random genre, None.
  - **Third tile:** Retro Game Pass, Game Pass, None.
  - **Fourth tile:** Xbox news, Play something new, None.
- **Saved under the existing keys, so no migration:**
  - **None:** that tile's "Home box: …" key is set to No, and its "Home tile N" choice is kept.
  - **A choice:** the box key is set to Yes, and "Home tile N" to the choice.
  - **What the dropdown shows:** None while the box key is No, else what Home shows. So every setup reads as before, and a tile that was off shows None. theme.qml is unchanged.
- **Columns:**
  - **Column 6, "What the promo tiles show.":** Browse your games: background; Retro Game Pass: games from; Retro Game Pass: change every; Play cloud games with.
  - **Column 7, "The fourth tile's Xbox news.":** News tile: show Xbox Wire label.
  - **Columns 8 and 9:** unchanged. The page stays flush with no vertical scroll, and panning still starts at column 4.
- **Search:** lists First to Fourth promo tile in place of the seven old rows; each opens Home on its row, and the results show each tile's current value. More info gives each tile's choices and None.
- **Files:** Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 443

- **One controller icon everywhere: the Guide's.** Every plain controller icon is now assets/images/icon_games.svg, the Guide's Game activity tab icon. It replaces the two look-alike Fluent controller icons, which are deleted.
  - **Guide › a game's More options:** the Game card row (App card keeps tiles.svg).
  - **Settings › Devices & connections:** the Controller & mouse tile.
  - **Settings › Preferences:** the Game details tile.
  - **RetroAchievements player card:** the now-playing and recent-game placeholders for a game with no art (the social pane's trophy stays).
- **Sizes:** icon_games.svg fills more of its box than the fluent icons, so it's drawn at 0.88 in each of these places, the same width as the old games.svg. That's a per-row scale in the Guide pop-up, iconScale on the two Settings tiles, and 30 and 21 vpx on the player card.
- **Settings tiles:** a tile icon with a "/" is now taken as a full path; any other icon is a fluent name, as before.
- **Files:** Global/AppDrawer.qml, Settings/SettingsScreen.qml, RetroAchievements/RAPlayerCard.qml; deleted the two Fluent controller icons.

## build 442

- **Three app settings removed from Devices & connections › Apps & App drawer,** each fixed at its old default. A saved other value is ignored from now on, with no migration.
  - **Hide Android apps system tile (Hide PC Apps system tile on Windows/Linux):** the Android apps / PC Apps tile always stays off the system row.
  - **Hide Android games system tile:** the Android games tile always stays on the system row.
  - **Added app launch:** apps and Android games you added yourself always launch straight away. addedAppLaunchLive is fixed at Instant; the Details Page code path stays in place, unused.
  - Their defaults, their settings-object entries and their More info texts are gone.
- **"App drawer blur" is now "Guide menu blur"** ("Blurs the screen behind the Guide while it's open…"). The key is unchanged, so saved values carry over.
- **The page:** on Android it holds only Guide menu blur, with the lead "The Guide menu's blur.". On Windows/Linux, App drawer source and PC games in the App Drawer come first, in the same order as before. App drawer source's More info now says its collection is always kept off the system row.
- **Search:** finds Guide menu blur; the removed rows are gone.
- **Files:** theme.qml, Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 441

- **Unlink moves into each service's own page.** Linked accounts cards now keep only Manage and Show on profile (Not linked cards keep Link). Each service's page has one Unlink row, with build 440's ask-once behaviour:
  - The first A changes the row to "Press A again to unlink", and a second A unlinks. B, or moving off the row, cancels.
  - It runs the same unlink as 440.
  - Afterwards you stay on the page with focus on Unlink; the page shows its signed-out state, and the service's card is under Not linked.
  - With nothing to unlink, the row's second line says "Not linked" and A does nothing.
- **Which row is Unlink, per service:**
  - **Xbox and Twitch:** their sign-out rows became the Unlink row, so each page has one row, not two. The keys "Xbox: sign out" and "Twitch: sign out" stay.
  - **Steam, Discord and RetroAchievements:** a new last row ("Steam: unlink", "Discord: unlink", "RA: unlink").
  - **RetroAchievements:** Unlink sits under "Get your Web API key" in the first column, and the page still fits without scrolling.
- **Search:** an Unlink result opens its service's page on that row, and B goes back to the results.
- **Wording:** the Xbox and Twitch descriptions say "Unlink" in place of "Sign out".
- **Files:** Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 440

- **Linked accounts: Show on profile and Unlink (P60, C09).** Each Linked card now has three 66 vpx buttons under it: Manage, Show on profile (a check) and Unlink. Not linked cards keep only Link.
- **Unlink asks once, on the button.** The first A changes the button to "Press A again to unlink", and a second A unlinks. B, or moving off the button, cancels. Unlinking does what each service does today:
  - **Xbox and Twitch:** their own sign-out actions.
  - **Steam:** clears its Web API key and profile.
  - **Discord:** clears its webhook.
  - **RetroAchievements:** clears its username, key and saved avatar.

  Their other settings and caches stay. The card moves to Not linked, and focus goes to its Link button.
- **Show on profile:** a new setting per service ("RetroAchievements: show on profile", "Steam: …", "Xbox: …", "Twitch: …", "Discord: …"), on by default, so nothing changes until it's turned off. Off hides that service on Guide › Profile & system and on My full profile (Achievements › Welcome). The service keeps working everywhere else.
  - **Guide › Profile & system (Global/AppDrawer.qml):** the account card's name, picture, score and badges move to the next shown service, and the service's logo leaves the card's corner.
  - **Achievements › Welcome (RetroAchievements/RAWelcomeTab.qml):** its name, points and picture (and RetroAchievements' playing line and motto) go, its share of Friends / Following / Followers goes, and so does its chip in the linked-services row.
- **Files:** Settings/SettingsScreen.qml, theme.qml (defaults), Global/AppDrawer.qml, RetroAchievements/RAWelcomeTab.qml, Settings/settingsindex.js (regenerated, unchanged).

## build 439

- **RetroAchievements page in Xbox's Sign-in, security & PIN layout (P56 / P57, C11).** The page is now a grid page, in three columns on a 343 vpx pitch, with no scrolling:
  - **Column 1:** an info card with the RetroAchievements logo, the sign-in state as its title (Signed in as …, Invalid username or API key, Not signed in …), the page's lead and the RA network/matching notes. Under it, the Get your Web API key button (the same action as before).
  - **Column 2:** Username and Web API key. A or a tap opens the same keyboard with PASTE; the saved value shows on the row's second line, and the key stays masked.
  - **Column 3:** Game art on the Gaming page and A game's page header. These are dropdowns as before, with the value on the second line.
- **Sizes:** rows are 66 vpx on a 77 pitch, the first at 175 vpx. The info card runs five rows, as on P56 / P57, with its button under it.
- **Navigation:** Left/Right go to the next column's nearest row, and Up/Down stay in a column. B goes back to Linked accounts on the RetroAchievements button.
- **Names and search unchanged:** the settingNames, pageName "Sign-in & security", heading, settingsStartPage and listmodel all stay. A Settings search result for one of its rows (Username, Web API key …) now opens this page on that row; B goes back to the results.
- **Reusable layout:** serviceCells / serviceSpec in SettingsScreen take a model, logo, title, lines, button rows, middle rows and right rows, so Steam, Xbox, Twitch and Discord can use it later. Those pages are unchanged.
- **Grid additions:** a text-entry row style ("entry", which asks the host for its keyboard) and cards over several rows ("rows") in Settings/SettingsGrid.qml. A card's text now stops at its edge.
- **Files:** Settings/SettingsScreen.qml, Settings/SettingsGrid.qml, Settings/settingsindex.js (regenerated, unchanged).

## build 438

- **Account › Linked accounts, in Xbox's Linked social accounts layout (P59-P62, C09).** The Account tab now has two panels: Linked accounts (the theme's link icon) and Your name. Linked accounts opens a new grid page with a heading over each group, a card per service and a button under each card, and it pans sideways.
  - **Linked:** the services that are set up (RetroAchievements has a username, Steam is configured, Xbox and Twitch are signed in, Discord has a webhook). Each card shows the service's logo, its name in bold, and the account: RA username, Steam persona, Xbox gamertag or Twitch name.
  - **Not linked:** the rest, each with one or two short bullets of what it adds.
  - **Order:** RetroAchievements, Steam, Xbox, Twitch, Discord in both groups.
  - **Sizes (C09):** cards 293 x 299 vpx with their top at 170 vpx, 12 apart in a group and 66 between groups; 66-tall buttons under them.
- **Buttons:** "Manage" on Linked cards, "Link" on Not linked. A (or a tap) opens that service's page, unchanged, and B there comes back to the same button. The cards aren't focusable; Left/Right moves between buttons and the view follows. A card's group is read live, so signing in or out moves it by the time you come back.
- **Service pages keep their names.** The five pages are now the Linked accounts panel's hub, so settingsStartPage, the notes under their rows and Search still reach them; Search shows them under "Account › Linked accounts".
- **Grid:** a new non-focusable "card" cell kind (logo, title, lines) in Settings/SettingsGrid.qml.
- **Files:** Settings/SettingsScreen.qml, Settings/SettingsGrid.qml, Settings/settingsindex.js.

## build 437

- **One control per menu sound.** The "Mute navigation sounds" row is gone. The Navigation volume slider is the one master (0% is silent), and each sound's own switch is its only on/off. The sound master (theme.qml sfxVolume) reads Menu Volume only; it no longer reads Menu sounds.
- **Carry-over, once at load (migrateMenuSounds).** If Menu sounds was "No" (saved, or the Windows default), Menu Volume is set to 0% and Menu sounds is saved as "Yes" so this never runs again. Anyone who had sound on hears no change. The key stays in the defaults only for this.
- **Startup chime vs toasts.** The Startup chime switch alone (with the master) silences the startup chime and the toast chime. "Welcome & achievement toasts" only shows or hides toasts: with toasts off, the startup chime still plays if its switch is on; with toasts on and the chime off, toasts show silently.
- **Nothing on the Volume page greys for the sound master any more.** The Menu sounds rules are gone from settingDisabled, and the hidden "Menu sounds" model rows are removed. Search no longer lists Menu sounds.
- **StartupIntro still plays at the master volume.**
- **Files:** theme.qml, Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 436

- **Volume & audio output in Xbox's Additional options layout (P51 / C08).** No description cards now: a heading over each column, then plain rows. Rows are 295 x 66 vpx on a 77 pitch, columns on a 343 pitch, and the first row sits at y 175 vpx, as in C08. Six columns: Volume (Navigation volume slider, Mute navigation sounds), Menu sounds (Navigate, Select, Back, Toggle, Tab left, Tab right), Startup & pop-ups (Startup chime, Welcome & achievement toasts, Friend sign-in pop-ups), Video previews (Video previews, Preview sound), Previews play on (Home rows, Library) and Preview sound on (Home rows, Library, Media viewer, Discover). Every column fits with no vertical scroll; the page pans sideways from column 4, like Home. These values only apply to this page (Settings/SettingsScreen.qml); the shared grid defaults stay.
- **No per-sound volume sliders.** Each menu sound keeps its on/off switch, and the master Navigation volume slider stays. A sound now plays at the master volume when its switch is on and is silent when it's off. A saved "Sound: <name> volume" from builds 432-435 is ignored (not deleted or converted), and those keys are gone from the defaults and from Search. Every row keeps its key, value and greying, except that the per-sound volume greying is gone with the sliders.
- **Row spacing fix for this page.** The grid lays out its rows when its cells change, which can happen before its gap and heading height switch to this page's values. That left 8 vpx between rows instead of 11. The page now lays itself out again once they've changed.
- **Files:** theme.qml, Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 435

- **Home page flush again (Settings › Personalization › Home).** The description cards are back to build 433's 214 vpx and the Home grid starts at the same top as the other grid pages again (build 434's extra 48 vpx top margin is gone). Build 434's 305 column pitch, 11 gap and 67-tall controls stay, because everything still fits: every column, its card and all its controls are on screen with no vertical scroll. Panning still starts at column 4. Home-only values stay in Settings/SettingsScreen.qml.
- **View follows focus on panning grid pages.** Cause: in build 434 the taller cards made the Home page taller than the screen, so it scrolled down to show lower controls. The grid only scrolled far enough to show the focused control, and the description card above a column's first control can't take focus, so it never came back into view. Up from a column's first control has nowhere to go on panning pages, so the view stayed scrolled down with the cards cut off and focus looked lost. Now, when focus lands on a column's first control, the grid scrolls back so that column shows from its top, card included. This is shared SettingsGrid code and only runs on panning pages; Volume & audio output and Library look the same as in build 434.
- **Other grid pages checked:** Volume & audio output (its menu sounds column scrolls) had the same problem and is fixed by the same change. Library doesn't pan and is unaffected. Solid colors is unchanged.
- **Files:** Settings/SettingsScreen.qml, Settings/SettingsGrid.qml.

## build 434

- **Home page matched to C02 (Settings › Personalization › Home).** The measured references for builds 422 and 425 arrived. Home-only values in Settings/SettingsScreen.qml; Volume & audio output and Library are unchanged.
  - **Columns:** 293 vpx wide on a 305 pitch, 11 apart (was 293 on 303, 10 apart). That's C02's 440 px on a 457 pitch.
  - **Description cards:** 358 tall (was 214), from y 267 to 804 px at 1080p, as in C02. The Home grid starts 48 vpx lower than the other grid pages to put them there.
  - **Controls:** 67 tall (was 64), C02's 100 px.
  - **Lower controls:** as chosen, the cards are C02's height for every column, so the lower controls of columns 5-9 (and column 4's Edit games, one row under Edit groups) scroll into view when focused.
  - **Panning:** the page pans when focus reaches column 4, as in C02 and P05.
- **Solid colors checked against C05: no change.** The 24 tiles were already in C05's order (two rows, column by column, Custom first) with its colours, at 166 × 142 with gaps of 8.
- **Files:** Settings/SettingsScreen.qml.

## build 433

- **Magnifier (zoom mode), like the console's.** A look-only zoom over any screen, the Guide and toasts included.
  - **Turning it on:**
    - A new Magnifier row in the Guide's Profile & system tab, after Customize the guide (Global/AppDrawer.qml). A closes the Guide and turns it on, centred on what had focus.
    - The new Settings › Accessibility › Magnifier page, whose one row turns it on and whose description says how it works.
  - **While on:**
    - RT zooms in and LT zooms out through 1.5x, 2x, 3x and 4x; held, they repeat every 350 ms. It starts at 2x.
    - The D-pad and left stick pan; it never shows past the edges.
    - B turns it off, and focus goes back where it was.
    - Every other key is swallowed, so nothing underneath moves.
    - A "Magnifier on · 2x · B Exit" label in the help bar's pill style sits top right, not magnified. A tap on it turns the Magnifier off.
    - Zoom and pan are smooth (short animations, half length on PC).
    - Mouse and touch: the wheel zooms, a drag pans, and a pinch zooms a step.
  - **Not included:** the View + Menu combo. View opens the Guide on press, so a held combo can't be caught without slowing View. The right stick doesn't reach themes either, so panning uses the D-pad and left stick.
  - **How it's built (theme.qml):** one Loader, active only while zoom is on, so with it off nothing exists and nothing costs.
    - A ShaderEffectSource renders the part of the theme in view at the screen's full size, so text is redrawn crisp rather than stretched.
    - The theme itself isn't drawn to the screen meanwhile.
    - It sits just outside the theme's root item (its sibling in Pegasus' loader), so it doesn't capture itself.
  - **Unchanged:** outside zoom mode, LT, RT and everything else work as before.
- **Settings search list:** Settings/settingsindex.js regenerated (25 pages, 158 rows: the Magnifier page and its row added).
- **Files:** theme.qml, Global/AppDrawer.qml, Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 432

- **Volume: a master slider, plus on/off and volume for each menu sound (Settings › General › Volume & audio output).**
- **Master:** Navigation volume (Menu Volume) is now a slider in its row card: a thin track, the filled part in the accent, the % at the end.
  - **Range and steps:** 0 to 100%, in 5% steps. A edits, then Left/Right move it and holding runs. A tap or drag on the bar sets it.
  - **Saved values:** one between steps (0.73) shows as it is and lands on a step (75 / 70) on the next change. Nothing is rewritten on load.
- **Each menu sound:** Navigate, Select, Back, Toggle, Tab left, Tab right and Startup chime each have their own switch and volume. The keys are "Sound: <name>" (Yes/No, default Yes) and "Sound: <name> volume" (0-1, default 1.00).
  - **How they play:** each SoundEffect in theme.qml plays at the master times its own volume, and at 0 when its switch is off. Each playX() skips when that is 0. Hover follows Navigate.
  - **Startup chime:** its switch turns off only the chime, including on the toasts. "Welcome & achievement toasts" still turns the toasts themselves on or off.
  - **Unchanged:** Mute navigation sounds still silences everything, and the startup intro keeps the master volume.
- **The page:** a new Menu sounds column after the first, with its own description card. Each sound is a check row (its switch) over a slider row (its volume): a check and a slider didn't fit on one row with a key for each. The video columns move right, unchanged.
  - **Panning:** with five columns the page now pans sideways like Home. Left/Right go to the next column's nearest control, and Up/Down stay in the column.
  - **Greying:** with Mute on, the master and every sound are greyed. A sound's volume is also greyed while its switch is off.
- **SettingsGrid:** a new "slider" style (5% steps, hold to run, tap or drag on the bar). "pct" is kept, unchanged.
- **Search:** finds the master and every sound. A volume found by Search opens the page on its slider.
- **Unchanged:** video sound (Preview sound and each screen's audio check).
- **Settings search list:** Settings/settingsindex.js regenerated (24 pages, 157 rows: the master and the 14 sound rows added).
- **Files:** theme.qml, Settings/SettingsScreen.qml, Settings/SettingsGrid.qml, Settings/settingsindex.js.

## build 431

- **Resolution replaces High Quality Mode (Settings › General › TV & display options).** The new row has three levels: Ultra (4K), High (1080p) and Base (720p). Its description says Ultra is for docked and PC use, and Base is the lightest, for the original Odin.
  - **How it works:** theme.qml has a `qualityLevel`. `hqMode` is now `qualityLevel === "Ultra"`, and one `baseScale` (2/3 at Base) scales the art decode caps. No other file that reads hqMode changed.
  - **Ultra:** exactly High Quality Mode on, and `decodePxFor()` decodes for the real screen up to 4K.
  - **High (the default):** exactly High Quality Mode off.
  - **Base:** High, with the art decode caps at about 2/3: hqFanartScale, hqTileDecodeScale, hqTileArtPx, appIconPx, hqAppBlurSrcPx and decodePxFor().
- **Migration:** a saved High Quality Mode "Yes" becomes Ultra, and "No" or never set becomes High. It's saved once at load, and the settings snapshot reads the old key until then, so an upgrade looks and feels as before from the first frame.
- **Removed and updated:** the old row's description, hasInfo entry and default are gone. Console info's Display line, the diagnostics and the first lastrun.log line show the resolution and Video sharpen instead of HQ. The App drawer blur description now says "Ultra".
- **Video sharpen (new, off by default)** sits under Resolution. The sharpen pass over Discover's video and the media viewer's video (ShowcaseView/DiscoverView.qml, GameDetails/MediaView.qml) now runs when this is on, at any resolution, instead of with High Quality Mode.
  - **Stock Pegasus FE:** the row stays there too. The shader is plain Qt Quick, and if it doesn't compile on a GPU, the plain video shows.
- **Settings search list:** Settings/settingsindex.js regenerated (24 pages, 142 rows: High quality mode is gone; Resolution and Video sharpen are added).
- **Files:** Settings/SettingsScreen.qml, theme.qml, ShowcaseView/DiscoverView.qml, GameDetails/MediaView.qml, Settings/settingsindex.js.

## build 430

- **Shorter sign-in descriptions (Settings › Account).** The page leads for Steam, Xbox, Twitch, Discord and Your name, and the Xbox sign-in and Microsoft client ID descriptions, are now short plain sentences, one line per step. Every setup step stays:
  - where to get each key or ID (site and menu path), and PASTE it here;
  - Steam's privacy settings;
  - the Twitch app settings and twitch.tv/activate;
  - the Discord webhook path and the Server Widget switch, and that the webhook URL is kept hidden;
  - the Microsoft app setup;
  - what Sign out forgets.
  - **Cut:** repeats and extra detail. Xbox's request-rate paragraph is now one line, and Steam's test line is now "Test connection shows which step fails."
  - **Unchanged:** RetroAchievements' lead was already one line.
  - **Row hints:** three that ran past their row are shorter: Xbox's Microsoft key path, Xbox Test connection's "Check the key (3 requests)", and Xbox Sign out / clear's "Forget the sign-in and all saved Xbox data".
  - **Untouched:** labels, keys, actions and the steamData / xboxData / twitchData / discordData result text.
- **Copy results merged into Test social features (Account › Xbox).** The Copy results row is gone.
  - **Before and during a test:** Test social features behaves as before.
  - **Once it has results:** the row reads "A: copy results  X: test again" (then "Copied to the clipboard"). A copies them (copyProbe(), unchanged), X runs the test again, and a small Test again button on the row does the same by tap. The right side still shows each route's answer.
  - **Copied:** clears whenever a test starts.
  - **Help bar:** unchanged.
- **Settings search list:** Settings/settingsindex.js regenerated (24 pages, 141 rows: Copy results is gone).
- **Files:** Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 429

- **The classic App drawer option is gone.** Everyone gets the XBSX Guide, and a saved "App drawer" choice is ignored.
  - **Settings/SettingsScreen.qml:** the Guide Menu row, its description and its hasInfo entry are gone.
  - **theme.qml:** the setting's default, `guideClassic` and `appDrawerClassicComponent` are gone, and the Guide's Loader always uses `appDrawerComponent`.
  - **Global/AppDrawerClassic.qml** is deleted (nothing references it), and Global/AppDrawer.qml's comments no longer name it.
- **Show scanlines is gone.**
  - **Settings:** the Game details row, its description and its hasInfo entry are gone.
  - **theme.qml:** the "Show scanlines" and "AllGames Show scanlines" defaults and `ShowScanlines` in the snapshot are gone.
  - **Game details and the launch screen:** their scanline overlays are gone (GameDetails/GameView.qml, GameDetails/LaunchGame.qml).
- **Tips & tricks is gone.** Its Preferences panel and tipsSettingsModel are removed, so Preferences shows Library and Game details.
  - **Kept:** tipTexts and the `tip: true` handling stay. No remaining row used any of tipTexts' entries, so it's now empty; Console info's "Write diagnostics to log" has its own text.
- **Files no longer used, kept for now:** assets/images/scanlines_v3.png, the classic drawer's icons (assets/images/icon_apps, icon_emulator, icon_heart, icon_hidden, icon_launchers, icon_other, icon_reset, icon_system, icon_tools .svg) and assets/images/fluent/lightbulb.svg (the Tips & tricks panel's icon).
- **Settings search list:** Settings/settingsindex.js regenerated (24 pages, 142 rows). Guide Menu, Show scanlines, and Tips & tricks with its 12 tips are gone.
- **Files:** Settings/SettingsScreen.qml, theme.qml, Global/AppDrawerClassic.qml (deleted), Global/AppDrawer.qml, GameDetails/LaunchGame.qml, GameDetails/GameView.qml, Settings/settingsindex.js.

## build 428

- **Settings that did nothing, removed.**
  - **Tile size (Collections 1-6):** nothing read it.
    - Settings/SettingsScreen.qml: the six "Collection N - Size" rows are gone, and settingDisabled() now greys only Thumbnail for a collection set to None.
    - theme.qml: their defaults and the `ShowcaseCollectionN_Size` snapshot entries are gone.
    - ShowcaseView/ShowcaseViewMenu.qml: getCollection() no longer takes the size.
    - Tile shape (Thumbnail) and Ratio stay.
  - **Show game count (Game Counter):** nothing read it either. Its row, description and hasInfo entry, the theme.qml default and `GameCounter` in the snapshot are gone. Games & apps keeps Frame glow.
- **Duplicates, now in one place each, as on the console:**
  - **Text size (UI Scale)** lives only under Accessibility › Text size. It's gone from General › TV & display options, whose lead now reads "Picture quality and the frame rate counter."
  - **Audio** lives only under General › Volume & audio output. The Accessibility › Audio panel is gone, so Accessibility has just Text size.
- **Unchanged:** nothing opens these pages by name (settingsStartPage, Search's "page:" links come from the regenerated list), so nothing needed pointing elsewhere. Saved values are simply ignored.
- **Settings search list:** Settings/settingsindex.js regenerated (25 pages, 157 rows). The six Tile size rows, Show game count, TV & display's Text size, and the Accessibility › Audio page with its 11 rows are gone. "Text size" now finds only Accessibility.
- **Files:** Settings/SettingsScreen.qml, theme.qml, ShowcaseView/ShowcaseViewMenu.qml, Settings/settingsindex.js.

## build 427

- **Home collections fixed at 50 games; the "Games per row" setting is gone.** Every Home collection list now holds a fixed 50: All games, Favorites, Recently played, Most played, Recommended, the random system row, and the Top by publisher, developer and genre rows (twice for genre). It's one value, `showcaseMax` in ShowcaseView/ShowcaseViewMenu.qml, in place of the "Number of games showcased" setting (default 20). The More page reads the same lists, so a collection with more than 50 games shows 50 there, and a smaller one shows all of its games.
  - **Home rows unchanged:** they still draw only their first tiles and the More tile, so Home costs the same.
  - **Removed:**
    - theme.qml: the setting's default and the `ShowcaseColumns` snapshot entry.
    - Settings/SettingsScreen.qml: the row, its description, its hasInfo entry, and the Home page's Games per row control. Column 9 keeps the two Hide checks, and its card now just reads "Keep apps and emulators off Home's rows."
  - **Saved values:** a saved value is simply ignored.
  - **Comments:** Lists/ListRecommended.qml's comments no longer mention the setting. There's no logic change.
- **Settings search list:** Settings/settingsindex.js regenerated (26 pages, 176 rows: Games per row is gone).
- **Files:** ShowcaseView/ShowcaseViewMenu.qml, theme.qml, Settings/SettingsScreen.qml, Lists/ListRecommended.qml, Settings/settingsindex.js.

## build 426

- **Settings › Personalization › My background laid out like the console (ref P26).** It's a grid page now (grid "background", `backgroundCells()` in Settings/SettingsScreen.qml), with hub-sized tiles (294 × 66, 48 between columns). backgroundModel is still where the keys, labels and options come from, and every key and value is unchanged.
  - **Column 1:**
    - **Solid colors** opens build 425's colour grid.
    - **Custom image** is a check for Custom Background (background.png in assets/images/backgrounds; its description says where the file goes).
  - **Column 2:**
    - **Show selected game art** is a check for Showcase Background Art.
    - **Restore default background** sets Home background color back to Default and Custom Background to No. It is greyed (a dim card) when both already are.
  - **Description column:** the focused tile's description as plain text, as on the console. Settings that already had one show it.
  - **Column 3, after the description:** a short card over Screenshot fallback, Random system fanart, Dynamic background and Background opacity, with their current labels. The page pans to it, as Home's page does.
  - **Moving and greying:** Left and Right go to the next column's nearest control, Up and Down stay in the column, and the wheel moves a column at a time. settingDisabled() greys the same settings as before.
- **Search:** the page's settings are found as before (searchFor, and tools/settings_index.py's GRID_MODEL "background"). A on one in Settings' results list opens this page on that control, and B returns to the list. The regenerated Settings/settingsindex.js is unchanged.
- **SettingsGrid:** one added line, `panOffset` (how far the grid has panned), so the description text pans with the tiles.
- **Files:** Settings/SettingsScreen.qml, Settings/SettingsGrid.qml, tools/settings_index.py.

## build 425

- **Solid colors: a colour behind Home (refs P27-P30, C05).** A new setting, "Home background color", defaults to "Default" (theme.qml), and Default leaves Home exactly as it was.
  - **Where it shows:** the colour sits behind Home only (ShowcaseView/ShowcaseViewMenu.qml), under the custom image, the fan art and the dimming and opacity layers, so they cover it as they covered the theme colour.
  - **Where it doesn't:** the More page, Settings, the Guide, the library, the game card and every other page keep the theme background. In light mode it is still Home only, and Home's text colours are unchanged.
- **The Solid colors row:** Settings › Personalization › My background has a "Solid colors" row at the top, under its Home background caption. It shows the colour in use ("Default", a code, or "Custom (code)").
- **The grid:** A on the row opens build 424's grid (Settings/ColorTileGrid.qml) with the console's 24 colours, approximated from the video: two rows, filled column by column, Custom / #101010, #3A3A3A / #379618, #106E10 / #107567, #106E70 / #1071B5, #115DA8 / #163576, #5F3599 / #862B92, #B6335F / #93115B, #750C1A / #BF2831, #C73E10 / #D57F10, #68492C / #79684A, #345951 / #5A667A, #656565 / #262626.
  - **Same as My color:** the tile size, sliding, focus, corner check and SAVE.
  - **Title:** just "Solid colors".
  - **Default isn't a tile:** with it in use, the grid opens with no check. The way back comes in the next build.
  - **Save** writes the tile's code (or "Custom"). B leaves without changing anything.
- **The Custom tile** shows a colour spectrum (a gradient) and opens the existing colour picker. Apply there saves to its own key, "Home background custom", and moves the check to Custom. The accent's custom colour isn't touched.
- **ColorTileGrid additions:** a `hue` flag for a spectrum tile, `showName` (off for this title), and opening with nothing selected. My color is unchanged.
- **Settings search list:** Settings/settingsindex.js regenerated (26 pages, 177 rows: Solid colors added).
- **Files:** Settings/SettingsScreen.qml, Settings/ColorTileGrid.qml, ShowcaseView/ShowcaseViewMenu.qml, theme.qml, Settings/settingsindex.js.

## build 424

- **My color as the console's grid of colour tiles (refs P18-P22).** A on My color (on its page or in Settings' search results) opens a new reusable page, Settings/ColorTileGrid.qml, in place of the list. It takes its colours, title and save action from the host, so the next build can reuse it for background colours.
  - **Layout:** tiles in two rows, filled column by column, in the console's order: Custom / Lime, Xbox Green / Teal, Sea Teal / Ocean Blue, Azure / Cobalt, Purple / Orchid, Pink / Magenta, Crimson / Red, Flame / Orange, Brown / Khaki, Sage / Steel, Gray / Graphite. The colours come from theme.qml accentPresets, and the tiles have no names.
  - **Size:** tiles are 166 × 142 with square corners and gaps of 8. About seven columns show, and the grid slides sideways just enough to keep the focused column whole, with a strip of the next one showing.
  - **Focus and selection:** focus is the usual FocusFrame. The selected tile has a white corner triangle with the dark check (fluent/checkmark_dark.svg).
  - **Custom tile:** filled with the saved custom colour (Xbox Green until one is saved), with the pencil (fluent/pencil.svg). A opens the existing colour picker, and Apply there saves and selects Custom, as before.
  - **Title and Save:** the title reads "My color - <selected tile>", with a SAVE button under the grid at the left.
  - **Controller:** A on a tile moves the check and the name in the title. Save writes Color Layout and Color LayoutIndex, as the list did, and goes back. B goes back without changing anything. Down from the second row goes to Save, and Up comes back.
  - **Mouse and touch:** hover (if on) focuses, a tap selects, a tap on SAVE saves, and the wheel or a flick slides the grid.
- **The Custom color row is gone** from My color & theme: the Custom tile replaces it. The Custom accent key, the colour picker, its hex keyboard and its save path are unchanged.
- **Settings search list:** Settings/settingsindex.js regenerated (26 pages, 176 rows: the Custom color row is gone).
- **Files:** Settings/ColorTileGrid.qml (new), Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 423

- **Settings › Personalization › My color & theme laid out like the console (refs P16, P17).** One column of tiles on the left, and the focused tile's description as plain text beside it (Settings/SettingsScreen.qml). The page's own rows are restyled. It's still a list page, not a grid, so search lands on these rows as before.
  - **My color:** the label on top, the color's name under it in grey, and a small square of the current accent on the right (theme.accent, so Custom shows the custom color). Picking a color updates the name and the square at once. A still opens the color list for now.
  - **System theme:** the label on top, Dark or Light under it, and a down chevron. A opens the Dark / Light list.
  - **Order:** System theme now sits right under My color, and Custom color under them, as before.
  - **Size:** the two tiles are the Personalization tiles' size, 294 × 66 (srow), with the same card colors and focus frame. Custom color is narrowed to the same column, and its own look and description are unchanged.
  - **Descriptions:** My color: "Pick the accent colour used for focus, buttons and highlights." System theme: "Choose Dark or Light for the menus." They show without a heading, 48 to the right of the column.
- **Unchanged:** every key, every value and the Custom color save path. No other Settings page changes.
- **Settings search list:** Settings/settingsindex.js regenerated. Only the order of this page's rows moved (26 pages, 177 rows).
- **Files:** Settings/SettingsScreen.qml, Settings/settingsindex.js.

## build 422

- **Settings › Personalization › Home laid out like the console (refs P03-P06).** The Home page is now a grid page like Volume & audio output: new grid "home" (`homeCells()` in Settings/SettingsScreen.qml), with the same column width (303) and gap (10). Each column is a description card over its controls. homeModel is still where the keys, labels and options come from, and every key and saved value is unchanged.
  - **Columns 1-4, as on the console:**
    1. **Hide system apps:** Show apps in Jump back in, read the other way round (ticked = No).
    2. **Number of tiles:** Top row tiles, a dropdown of "4 tiles" to "9 tiles".
    3. **Top row tile art and System badges on Home tiles.** The console's play history tile has no match here.
    4. **Edit groups and Edit games:** they open the Home Edit pages, and B comes back to the card (theme.qml).
  - **Columns 5-9, the rest of Home's settings with their current labels:**
    5. The promo tile on/off checks.
    6. Browse your games: background and the second, third and fourth tile choices.
    7. Retro Game Pass, Play cloud games with and the Xbox Wire label.
    8. The row settings.
    9. The two Hide checks and Games per row.
  - **Greying:** settingDisabled() greys the same settings as before.
  - **Values:** a setting never changed shows its default, as its list row did.
- **The page pans sideways.** Nine columns don't fit, so the page moves just enough to keep the focused column in view, as on the console (SettingsGrid `panX`, used by this page only).
  - **D-pad:** Left and Right go to the next column, landing on the nearest control when that row is empty. Up and Down stay in the column. Left from the first column goes back.
  - **Mouse and touch:** the wheel moves a column per notch, and a touch flick pans.
  - **Unchanged:** Volume & audio output and Library.
- **Y in Settings opens the Search page.** Settings' Y (and its Search prompt) opens the same Search page as everywhere else (Global/XboxSearchPage.qml), in place of Settings' own search keyboard.
  - **Picking a Settings result:** it opens right there in Settings. B goes back to Search, and B again puts Settings back where you were.
  - **Search's Settings rows:** they still open Settings' results list. A on a Home setting there opens the Home page on that control, and B returns to the list.
- **Dropdowns on grid pages:** closing a dropdown's list gives focus back to the grid card it came from. Before, it went to the list.
- **Settings search list:** tools/settings_index.py reads grid "home" (GRID_MODEL). The regenerated Settings/settingsindex.js is unchanged (26 pages, 177 rows): the Home rows are the same, now found through the grid.
- **Files:** Settings/SettingsScreen.qml, Settings/SettingsGrid.qml, theme.qml, Global/XboxSearchPage.qml, tools/settings_index.py.

## build 421

- **Personalization laid out like the console.** Settings › General › Personalization (Settings/SettingsScreen.qml) now fills its tiles column by column, three to a column:
  - **Order:** Home, Guide, Games & apps down the first column. My profile, My color & theme, My background down the second. Home rows starts the third.
  - **Size and spacing:** tiles are 294 × 66 (srow for the height). The gap between columns is 48 and the gap between tiles in a column is 10. The tile look is unchanged.
  - **D-pad:** Up and Down move within a column. Left and Right go to the same row in the next column, or to that column's last tile when the row is empty (Right from My background lands on Home rows). Nothing wraps. Hover and tap are as before.
- **A Guide tile.** The new Guide tile, after the six existing ones, opens the Guide on Profile & system with Customize the guide already open (new theme.qml `openGuideCustomize()`). B backs out of Customize the guide and then the Guide, and focus is back on the Guide tile.
- **Search:** the Guide tile has no settings of its own, so Settings' own search (Y in Settings) leaves it out. It's in the generated list (Settings/settingsindex.js, regenerated: 26 pages, 177 rows), so typing "Guide" in Search's Settings tab finds it and opens Personalization on the Guide tile. tools/settings_index.py is unchanged.
- **Files:** Settings/SettingsScreen.qml, theme.qml, Settings/settingsindex.js.

## build 420

- **Nothing plays under Search.** A video preview playing with sound (a Home row, the More page, the library, a game card's media) kept playing under Search, because Search is an overlay that doesn't change the screen. The theme's single playback rule (`playbackOwner`) now gives no screen playback while Search is open, so every preview stops and unloads, sound included. They start again as usual when Search closes. That covers the RA search too.
- **Fan art with the logo on the More pages and in Search.** Home's More pages (Show more on a row, the Genre tile) and Search's results and Recently played (Global/MoreCard.qml) now show the game's fan art cropped to fill with its logo on it, as the game card's More from page already does. The box front shows only for a game with no fan art (or fan art that fails to load), and the title when there's neither. Only that one image is loaded. The system badge and cover strips are as before.
- **Switch 2 and other systems in the system order.** The order table behind Settings › System order (utils.js) had no Switch 2, so under Manufacturer it sorted to the very end instead of with Nintendo:
  - **Switch 2:** added (Nintendo, 2025, short names `switch2`, `nswitch2`, `ns2`, and "Nintendo Switch 2").
  - **Other missing systems:** PS4 (Sony, 2013), Xbox One (Microsoft, 2013), Xbox Series (Microsoft, 2020), PC / Windows (PC, 1981) and Steam (PC, 2003).
  - **Other short names:** the ones the system badges already answer to (`ps1`, `nswitch`, `gamecube`, `md`, `sfc`, `famicom`, `ds`, `n3ds`, `dc`, `sms`, `gg`, `32x`, `lynx`, `vita`, `pce`, `tg16`, `segasaturn`, `x360`, `gameboy`, `fbneo`, `cps`, `naomi` and more) now find their system. A collection named with any of them sorts with its system under Manufacturer and Release year, not at the end.
- **Files:** theme.qml, Global/MoreCard.qml, utils.js.

## build 419

- **Club icon.** assets/icons/guide/club.svg is now the club banner with a controller inside (your reference), in place of the plain shield. The game card's club button uses it too, in place of the people icon stand-in (GameDetails/GameView.qml). It also shows on the Set to Home Official club tile, the Guide's Go to official club row and the Media viewer's Official club slide, which already read that file.
- **Guide People tab icon.** The People tab uses Fluent's People (24, regular), assets/images/fluent/people_regular.svg (new), in place of the theme's own two-person drawing (Global/AppDrawer.qml). fluent/people.svg stays for the Looking for Group tile. Covered by the existing Fluent notice in THIRD_PARTY_NOTICES.md (same commit, MIT).
- **Files:** assets/icons/guide/club.svg, assets/images/fluent/people_regular.svg (new), GameDetails/GameView.qml, Global/AppDrawer.qml.

## build 418

- **Search step 5: polish to match the console.** In Global/XboxSearchPage.qml (refs S02-S05, S14, C4, S16):
  - **Recently played:** with the box empty, a "Recently played" row of your last six played games (no apps, never-played left out) as More page cards, where the console has Trending. It comes from the theme's own list (Lists/ListLastPlayed.qml, Pegasus' lastPlayed), built once the title index is done (or when the page first opens), not as the page opens. Clearing the text brings the row back and hides the tabs.
  - **The keyboard slides:** it slides up from the bottom just after the page shows, and down as it closes (`animMs(250)`, so 125 ms on PC). Y brings it back up the same way.
  - **Capitals first:** the keyboard starts on capitals and drops to lower case after the first letter, typed on its keys or on a physical keyboard. It goes back to capitals when the box is emptied.
  - **Suggestions:** a strip of the first four matching titles sits above the keys (VirtualKeyboard `suggestions`). Picking one (Up into the strip and A, or a tap) fills the box.
  - **Empty card shapes:** a game card waiting for its art shows the empty card shape, a dark art area over the title box, not a gap.
  - **The game card fades:** opening a game card fades the page out over it (`transitionTime`), as Home crossfades under a card opened from the More page. Apps, Settings and My games & apps still leave at once.
- **Unchanged:** the 150 ms delay, the 60-result cap and the idle-built index.
- **Files:** Global/XboxSearchPage.qml.

## build 417

- **Search step 4: a Settings tab.** Search (Global/XboxSearchPage.qml) has a Settings tab after Apps (refs S10, S12b).
  - **What it finds:** the theme's own Settings pages by title (panels and hub pages, like "My background"), then rows whose label, key or place has the text, as Settings' own search (`searchFor()`) matches them.
  - **The tile:** the settings icon on #134D89, the name, and under it where it lives ("General › Personalization").
  - **A on a page** opens Settings there. **A on a row** opens Settings on its own search results for the text. B on that page goes straight back to Search.
  - **Top results:** the matching settings (6 at most) come after the games and apps and before the My games & apps tile.
  - **Setup-only rows:** rows Settings only adds on some setups (Headset, Bluetooth, Controllers and Heat warning on Pegasus X; the PC-only App drawer rows) follow the same rule here, so stock Pegasus FE doesn't show them. Pegasus X's own Settings menu isn't searched.
- **Where the list comes from:** the Settings screen is built only when it's opened, so Search reads a plain list of its pages and rows, Settings/settingsindex.js. That's generated from SettingsScreen.qml by the new tools/settings_index.py. A new CI step (`settings_index.py --check`) fails when the list is out of date: run the script after changing Settings' pages or rows.
- **Settings/SettingsScreen.qml:** as it opens, it reads two new kinds of start page from Search. "page:<name>" opens that page; "search:<text>" opens its search results for the text. Closing either goes straight back (`leaveOnClose`, cleared when you move to another page inside Settings). Its other start pages, its own Y search and everything else are unchanged.
- **Files:** Global/XboxSearchPage.qml, Settings/SettingsScreen.qml, Settings/settingsindex.js (new, generated), tools/settings_index.py (new), .github/workflows/checks.yml.

## build 416

- **Search step 3: result tabs, Top results, Games and Apps.** In Global/XboxSearchPage.qml, once there's text, a tab row sits under the search box as on the console (refs C1, S07-S15): Top results, Games, Apps.
  - **Look:** the open tab has a #186FC9 underline, and a focused tab is a filled #2780D4 box. The box and tabs stay put while the results scroll under them.
  - **What each tab shows:**
    - **Top results:** games and apps together, best matches first (titles starting with the text, then a word starting with it, then the rest).
    - **Games:** library entries that aren't apps.
    - **Apps:** the theme's `isAppEntry` (Android apps, emulators, app collections), drawn with the App drawer's art (the icon on its plate, Global/AppArt.qml) and the name only. It's hidden when the library has no apps; the app flag is worked out once per title as the index is built.
    - **The last tile:** Top results and Games end with one "My games & apps" tile (the theme's My games & apps icon on #035C2B). It opens the Full library, and B there comes back to Search on that tile.
  - **Keys:** Up from the first line of results goes to the tabs. Left / Right open the next tab as focus moves, Up again goes to the box, Down (or A) back to the results. LB / RB switch tabs from the box, the tabs or the results; on the keyboard they still move its caret. Reopening the keyboard (Y) keeps the open tab. A on an app does what A does on it in the App drawer (`launchAppFromDrawer`).
  - **Mouse and touch:** a tap on a tab opens it. Hover, when it's on, focuses one.
- **Files:** Global/XboxSearchPage.qml.

## build 415

- **Search step 2: the console's search page, games only.** Search now opens Global/XboxSearchPage.qml, built after E's Xbox reference (S01-S06, S16, C2, C3).
  - **The page:**
    - **Background:** Global/MoreBackground.qml, plain (no triangles or streaks), in the search colours: a dark green glow top left (#00261F), a dark blue-teal one top right (#001A23), near black from the middle down.
    - **The box:** "Search for games & apps", 1042 x 68 at the top, round ends. A blue outline with a soft glow while it's in use; #2F3337 with no outline while the results have focus. The hint on its right: "Press ≡ to show all results" with the keyboard up, "Press Y to open keyboard" on the results, "Press A to open keyboard" on the box.
    - **Results:** the More page's cards (Global/MoreCard.qml: box art, system badge, system, title, year) on a #35383F title box, 282 wide, six a line from y 238.
    - **No match:** "No results for "<text>"" where the cards go.
  - **Typing:** it opens with the keyboard (Global/VirtualKeyboard.qml) at the bottom, over the lower part, with the first line of results above it. Results follow the text 150 ms after the last key: titles starting with it first, then a word starting with it, then the rest, 60 at most. The titles are normalised once, a few milliseconds at a time while the theme is idle (as LibrarySearch.qml does it, cheevosData.normalizeTitle). That starts after LibrarySearch's own index is done, so the two never run at once. Nothing reads the whole library as the page opens or per key; a search before the index is done looks through what's there and again when it's done.
  - **Keys:**
    - **Keyboard up:** Menu or its Enter closes it onto the first result, and B closes it too.
    - **Keyboard closed:** Y opens it again with the text kept. A opens the focused game's card, and B on the card comes back to the same result (searchReturnDepth / reopenLibrarySearch, as before). Up from the first line goes to the box (A opens the keyboard). B closes Search, back where it was opened.
    - **Mouse and touch:** a tap on the box opens the keyboard. A tap on a card focuses it (closing the keyboard), and a second tap opens it. The wheel moves a line, a swipe scrolls, and the mouse's back button acts as B.
- **Where it opens:** the Guide's Search, Home's Search button and now Y on Home (was Settings; Settings stays on the nav bar and in the Guide). Home's prompts say "Search" on Y. The RA search (Achievements, `openLibrarySearch("ra")`) still uses LibrarySearch.qml, unchanged.
- **Files:** Global/XboxSearchPage.qml (new), theme.qml, ShowcaseView/ShowcaseViewMenu.qml.

## build 414

- **Search step 1: the More page background is a shared piece (no visual change).** The More page's default background has moved, unchanged, from Global/CollectionMorePage.qml into the new Global/MoreBackground.qml, so the Search page can use it next: there, plain, without the triangles and streaks, as on the console's search. That's the three gradient Rectangles (and the wheel catcher under them) and the triangles-and-streaks Loader with its two Repeaters and `rnd`. Its properties:
  - `live`: false pauses the drift.
  - `shapes`: false turns the triangles and streaks off; none are built.
  - `triSrc` / `streakSrc`: still assets/images/triangle.png and streak.png.
  - The gradient colours: `colLeft`, `colMid`, `colRight`, `topTint`, `bottomTint`, `cornerShade`, defaulting to today's.
  The More page uses it with `live` set to its old pause rules (`mbgLive`: the page hidden, a card over Home, the app not active, a preview video playing) and `shapes` set to the default background (none under fan art). The counts (14 triangles, 9 streaks), sizes, speeds, turns and fades are the same, with the same piece-by-piece numbers. The shapes are built only once the background has its size, as they were on the page.
- **Files:** Global/MoreBackground.qml (new), Global/CollectionMorePage.qml.

## build 413

- **The thin dark edge on every Game Pass, Gold and EA Play badge, More page cards only.** Build 412's outline (1 px at 1080p, black at 60%, just inside the edge so no badge grows) is now on all three looks when a badge has `outlined` on:
  - **Game Pass:** every variant (GAME BOY, MASTER SYSTEM, NGP COLOR, VIRTUAL BOY, the Android plates), as in build 412.
  - **Gold:** every variant (NES, N64, 32X, LYNX, JAGUAR, ARCADE …).
  - **EA Play:** every variant (PC Engine, Game Boy Color, the PlayStation roundels …), round the edge of the roundel, on top of its drop shadow, which stays. The name beside it keeps its own shadow and gets no outline.
  It's painted once on the Canvas with the rest of the badge. Only the More page's cards (Global/MoreCard.qml, since build 412) turn it on. Home, library and the game card's More from page paint exactly as before. X|S and cover strips are unchanged.
- **Files:** Global/SystemBadge.qml.

## build 412

- **Thin dark edge on the Game Pass badge, More page cards only.** On light cover art, the white Game Pass look (`pass`, e.g. GAME BOY, MASTER SYSTEM) got lost. Global/SystemBadge.qml has a new opt-in property, `outlined` (off by default). When it's on, a thin dark line (1 px at 1080p, black at 60%) runs along the edge of the Game Pass block. It's painted once on the badge's Canvas with the rest, never per frame. Only the More page's cards (Global/MoreCard.qml) turn it on. Every other badge (Home, library, the game card's More from page) is painted exactly as before. The other looks (EA Play, Gold, X|S, cover strips) are unchanged everywhere.
- **Files:** Global/SystemBadge.qml, Global/MoreCard.qml.

## build 411

- **More page cards look like the console's "More from" cards.** Each card on a Home row's More page (also the Genre tile's) is now the new Global/MoreCard.qml, built after E's "More from Nintendo" reference:
  - **The art area:** the game's box front, cropped to fill, rounded on top, with the system badge on it (Global/SystemBadge.qml, the same as the tiles). A cover strip is part of the box, as on the game card's More from page: the art starts beside it. A game with no box front (or one that fails to load) keeps the old tile: its fanart with its logo, or the title when there's no logo.
  - **The title box:** the system's name small at the top left, the title under it (up to two lines), and the release year at the bottom left. A game with no year shows nothing there, with no "0". The system logo image is gone from the caption.
- **Size:** the art area is now square (257 x 257 at 1080p, was 257 x 258) so cover strips run down the side. The title box is 143 px (was a 96 px caption strip), so a card is 47 px taller. The cards are still six a line, 34 px apart, with the next line peeking in under the first. The No results page's six empty cards follow the new height.
- **Unchanged:** the focus ring, the hero area, Filter and Sort, Quick actions, No results with Reset filters, the drifting triangles and streaks, the D-pad, the wheel (a line a notch), tap to focus and tap again to open, swipe scrolling, and hover.
- **Reuse:** MoreCard takes the game, its fallback art, logo, system name and year, and the page's scale, so the Search page can use the same card later.
- **Files:** Global/MoreCard.qml (new), Global/CollectionMorePage.qml.

## build 410

- **Smaller Game Pass and EA Play badges on the game card's More from page.** On the "More from <developer>" / "More <genre> Games" page opened from a game card (Show all), the system badge filled the whole 440 px art square, so the Game Pass look (`pass`, e.g. GAME BOY, MASTER SYSTEM) and the EA Play look (`ea`, e.g. the Game Boy Color "Color" roundel, PC Engine) came out too big. On this page only, those two looks are now drawn at 75% of their old size, in the same bottom-left corner with the same margin (5% of the art's short side). The page gives the badge a box 75% of the art's size, anchored bottom-left; SystemBadge.qml is unchanged. Cover strips (`spine`), Gold and X|S keep the whole art and look exactly as before. Home, library and More page tiles don't change.
- **Files:** GameDetails/GameView.qml.

## build 409

- **The Full library's collection tabs scroll by hand.** The strip of collection tabs (All games, Android Games, Atari 2600 …) couldn't be scrolled directly. The cause was in the strip itself: it's a ListView set to `interactive: false`, so a touch swipe or a mouse drag did nothing, and off-screen collections appeared only once the selection reached the last visible tab. Nothing else was catching the input. Now:
  - **Touch and mouse:** a swipe or a click-drag scrolls the strip both ways, stopping at its ends. A drag never picks a tab, because past the drag threshold the strip takes the press and the tab doesn't count it as a tap. A tap or click still picks the tab under it.
  - **Mouse wheel:** with the pointer over the strip, the wheel scrolls it sideways (either wheel direction, or a sideways wheel or touchpad). When every tab fits, the wheel goes on to what's under the strip as before. The game grid's wheel scrolling is unchanged.
  - **Unchanged:** the auto-scroll that brings the picked tab into view (tap, LB / RB, the arrows on the tab row), keyboard and controller navigation, the layout.
- **Files:** ShowcaseView/AllGamesMenu.qml.

## build 408

- **Go-to games uses the groups' Add page.** In My games & apps, adding to Go-to games now opens the same "Add to" page that groups use (Global/GroupAddPage.qml), titled "Add to Go-to games": the same layout, box art, checkboxes, type dropdown, count ("<n> items selected", "You can add <m> more") and navigation, with Go-to games' own limit (`goToCap`, 40). It opens two ways:
  - **The "+ Add games" cell on the Games page** (A, a click or a tap on it once it's focused). It was a pick mode over the library. Add or Cancel come back onto the "+" cell, or onto the last game when the list has just filled.
  - **More options › Add to Go-to games** on any game not in the list yet. That game is already ticked, so Add puts it in and you can tick more. Add or Cancel come back onto that game's tile. "Remove from Go-to games" still removes at once, and a full list still just says it's full.
  The Games page and its count follow the change as soon as the page closes (also after adding to Go-to games from the Groups page). The groups' Add page is unchanged.
- **Files:** ShowcaseView/AllGamesMenu.qml, Global/GroupAddPage.qml.

## build 407

- **No plus tile on Home's group rows.** A group row on Home now ends at its last game. An empty group shows no tile, only its Edit and Go to group buttons, with Edit focused when you move onto it. The plus / "Add more" tile and "Add to <group>" stay where they belong, on the Groups page in My games & apps, unchanged. Focus and navigation on the row (the tiles, Edit and Go to group beside the first line, Up / Down to the rows around it), the More tile and the Set to Home rows are unchanged.
- **Files:** Global/HomeGroupRow.qml. (ShowcaseView/ShowcaseViewMenu.qml wasn't needed. Its `openGroupAdd(row)`, which only the Home plus tile called, is left in place unused.)

## build 406

- **Add to <group> opens without reading the whole library first.** The page used to read and sort every game (4,000+) as it opened, which held its first frame. It now opens at once and reads the library a few milliseconds at a time (about a third of a frame per step), then sorts the list once, exactly as before (A-Z on the sort title, then the dropdown's Games and apps / Games / Apps). The list fills when that's done. Until then, "There's nothing more to add here." doesn't show and the cursor stays where it opens. In the harness, with 4,401 games, the slowest frame as the page opened went from 222 ms to 69 ms. The order, "<n> items selected", "You can add <m> more", the 40 limit, ticking, Add / Cancel and the keys, mouse and touch are unchanged.
- **Files:** Global/GroupAddPage.qml.

## build 405

- **Friends list builds only the rows on screen.** In the People › Friends pop-out, the list now uses a small, fixed set of row slots: the rows in view plus two above and two below (16 at 1080p). Before, it kept one slot per friend, and since build 372 it built the rows and loaded the pictures for a screen's worth above and below as well. The slots are handed on as the list moves: each keeps friend number k mod n, so a one-row move changes one slot and the others keep their row and picture. A picture loads only for a row in that set. The look, the order (Online, then Offline), the section labels, focus, scrolling, the mouse and touch (a tap focuses, a second tap opens the card) and keeping focus on the same person after a refresh (by id, build 372) are unchanged.
- **Files:** Global/AppDrawer.qml.

## build 404

- **Home from Pegasus X's Settings menu goes Home** (Pegasus X 2309+). Pressing the device's Home button with Pegasus X's own menu open (Settings, a screen or dialog in it) makes Pegasus X close its menu and send `api.device.homeButtonClosedMenu()`. The theme now listens for it and closes everything: the Guide, search, Edit groups on Home, the make-room dialog, and anything open over Home (a More page and its panels, Add to <group>, the media carousel, the news reader, More options). It then lands on Home from the top with focus. Before, focus came back but the theme stayed on whatever page it was on, with the Guide still open if it had been. It listens only behind the existing Pegasus X Home-button check (`pgxHomeButton`), with no handler target on stock Pegasus FE, so nothing changes there. Logged as `[home] Pegasus X menu closed by Home -> home from <screen>`.
- **Dead code removed:** the old listener for `api.device.homePressed`, a signal no Pegasus X build sends, and its `pgxHome` flag. Its "close everything and go Home" part is what the new handler reuses. The working Home-button path from build 379 (`homeButtonPressed()` opens or closes the Guide) is unchanged.
- **Files:** theme.qml.

## build 403

- **Manage icon on the game details page**: the Manage button on the game card now shows the controller-with-gear (`assets/images/icon_manage.svg`, build 402) in place of the toolbox, matching the Manage entry on the My games & apps rail. `assets/images/fluent/manage.svg` is now unused and is kept for now. No other changes.

## build 402

- **Play game and Manage icons**: two new icons, `assets/images/icon_play_game.svg` (controller with a play badge) and `assets/images/icon_manage.svg` (controller with a gear badge), flat white 48 x 48 SVGs drawn in the text colour like the other menu icons (dark on Light). Play game, which build 388 left as an empty icon slot, now shows the controller-with-play in More options on Home and in My games & apps. The Manage entry on the My games & apps rail now shows the controller-with-gear in place of the toolbox. The game details Manage button and `assets/images/fluent/manage.svg` are unchanged (build 403 changes the button). No other changes.

## build 401

- **More page background art: path**: the triangle and streak art is in `assets/images/` (`triangle.png`, 56 x 56; `streak.png`, 500 x 4), not `assets/images/morebg/` where build 391 expected it. The More page now points at `assets/images/triangle.png` and `assets/images/streak.png`. Build 391 had left both sources empty until the art arrived, so with them set the moving triangles and streaks now show over the default More page background, built and paused exactly as build 391 set up. No `morebg` folder existed (git keeps no empty folders), so there was nothing to remove. No other changes.

## build 400

- **Apps on the Groups page as square app tiles**: the Groups page drew an app from its art, which for an app is its round icon, cropped to the square with its name on top. Apps there are now drawn as on every other grid (Play history, the Home rows): the app's colour with its icon (Global/AppArt.qml), or on Pegasus X the art you picked for it (Global/ImportArt.qml). Games are unchanged.
- **Plus tiles coloured only when focused**: on the Groups page and on Home's group rows, the plus tile is the plain card when not focused and your accent when focused, with "Add more". In Light it keeps the accent (the plus is white and would vanish on the light card).
- **Add to <group>: focus rings no longer cut**: the list opened flush with its clip, so the first row's ring lost its top edge until focus moved; it now opens at its margin. In the dropdown, the option below covered the focused option's ring; the focused option is now drawn over the others.
- **Name bar over a cover strip**: on a tile with a cover strip down its side, the name bar again runs the tile's full width, now drawn over the strip, with the name from the tile's left edge as on other tiles (build 395 had started it beside the strip). Everywhere tiles show it: Full library, My games & apps, the Home rows and group rows, and Home's top row. The art still starts beside the strip.

## build 399

- **The Guide's Home goes Home from anywhere**: with a collection's More page open (or a Genre More page, Add to <group>, the More page's filter panel or Quick actions), the Guide's Home closed the Guide and left the page up: the page isn't a screen of its own, so the theme thought it was already on Home and did nothing. It now closes everything open over Home (the More / Add page with its panels, a Set to Home row's media carousel, the news reader, More options) and puts focus back where B would: the More tile, Genre tile or plus tile the page came from, the carousel's tile, or the current row. Everywhere else the Guide's Home works as before. Pegasus X's Android Home button is unchanged.
- **The Guide opens over the More page's filter panel and Quick actions**: their own keys took every button but the arrows, the Guide's Select included (the page itself already let it through, build 385), so the Guide couldn't open over them. Select now goes on to the theme from both, as from the page.

## build 398

- **Video previews without HQ: no corner layer (test build)**: the tile preview (Global/ItemHighlight.qml) rounded its corners through a layer effect (RoundedArt) whether HQ was on or not. It now does that only with HQ on; with HQ off the video plays as it is, with square corners and no layer. On the original Odin (Snapdragon 845) previews on Home rows, Set to Home rows and the More page showed a black box while their audio played; this tests whether that layer was the cause. It applies wherever the tile preview is used: Home rows, Set to Home rows, Home group rows, Full library and the More page. HQ on is unchanged. The media viewer, Discover and the preview timing are untouched. Unconfirmed until it's tested on the original Odin.

## build 397

- **Stock Pegasus shows nothing that only works on Pegasus X**: one shared check, `platform.onPegasusX` (Global/Platform.qml: Pegasus X naming itself, or any of its own api.device values), decides what stock Pegasus shows. On stock Pegasus these are simply not there, and the lists close up:
  - Guide › Profile & system › **Power** (it said "Coming soon"). The list ends at XBOX Support.
  - Settings › System › Status bar › **Headset: show on** (only Pegasus X reports the audio output), and the page's intro no longer mentions the headset. Its saved value is kept.
  - RetroAchievements **picking a match by hand**: Change match and Find in your library in an achievement's view, and on a game RetroAchievements doesn't match, the "Press A to pick its RetroAchievements game yourself" line, A / tap and its help prompt. Settings › Retro Achievements' matching note drops "Pick the game by hand". Matches picked earlier keep working.
- Pegasus X: everything as before (Power with its own checks, the Headset row where it was, the pickers).
- Already absent on stock Pegasus before this build, unchanged: the Bluetooth, controller and heat-warning symbols and rows, the Diagnostics device lines, the Manual button, Search for help, the Home button, Pegasus X's own art for Android imports. Kept on stock Pegasus because they work there: the theme's own clock and Wi-Fi symbol, and the Diagnostics frontend lines.

## build 396

- **Cleaned GBA cover strip**: a new file, `assets/images/sysbadge/spine/gba_clean.png` (414 x 1788, the same shape at twice the size), made from `gba.png` without redrawing: upscaled 2x, the JPEG blocking and halos around the letters and panel removed with an edge-preserving clean-up, lightly sharpened, and the outline re-smoothed. The original's outline carried a 1 px light halo along the strip's inner edge; the edge is pulled in by one original pixel so it is a clean anti-aliased line. GBA tiles use the new file (`sysbadges.js`: img gba_clean, pw / ph 414 / 1788, reach 0.86, measured from it). `gba.png` is unchanged and stays until it's confirmed unused.

## build 395

- **Cover strips read like a real box**: on tiles with a system's cover strip (Xbox, Xbox 360, GBA, GameCube, Wii U and the rest), the art now starts beside the strip (below it on Tall tiles) instead of running behind it. On curved strips (GameCube, Wii, Wii U, Dreamcast, GBA) it starts at the curve's shallowest point, so the curve overlaps the art as on the real boxes. The focused tile's name bar text, the game logo and the centre title move clear of the strip. This covers Full library's All games tab, Home and Guide rows and groups (with System badges on Home), Home's top row, and the game card's developer cards.
- **Strips stay on focus**: a cover strip no longer fades out when its tile is focused; the other badges (X|S, Gold, Game Pass, EA Play) still do.
- **Smooth strip edges, no Canvas**: strips were painted on a Canvas whose rounded corners were clipped without anti-aliasing (stair-stepped, with a few art pixels showing round them). Each strip is now its image file decoded once at the size it's drawn (shared by every tile of that system and size), drawn by one small shader that rounds only the outer corners with a pixel of anti-aliasing, like the art's own corners. If the shader can't run, the plain image shows (square corners). Home's top row decodes its strips at the big tile size, so growing on focus doesn't decode again. No image files changed.
- `Global/sysbadges.js`: `reach` for the five curved strips (measured from the files), and `stripThick` / `stripReach`, shared by the badge and the tiles.

## build 394

- **Even system logos in the Full library header**: a system's logo above the tabs now shows at the same visual size for every system, with GameCube's logo (as it showed before) as the reference: each logo gets GameCube's artwork area, measured from its trimmed artwork so transparent padding no longer makes it look small, scaled only with its shape kept, and at most vpx(60) (90 px at 1080p) tall. Left edge and bottom line stay where GameCube's are, so taller logos grow upward. Light mode keeps build 388's dark logos. A collection's own logo (Pegasus X) isn't measured and fills the box as before.
- **Game card system logo in the top right**: the logo moved from under the developer / genre / stars line to the card's top right corner, its right edge on the card's right margin (1840 at 1080p) and its top level with the ESRB box's (177). Every logo gets the Xbox logo's artwork area as it showed there (163 x 26 at 1080p), trimmed and scaled the same way, at most c1080(44) tall; it keeps the header's shadow and shows only at the top of the card, as before. On Light it takes its dark version where one exists (build 388's list). The ESRB block, text, pills, art and media strip are unchanged.
- **tools/logo_bounds.py → logobounds.js**: measures each bundled logo's artwork box (alpha above 16) and lists the 35 logos that have transparent padding. Run it again after adding or replacing a logo.

## build 393

- **Go-to games, 40 in the Guide too**: the Guide's My games & apps pop-out read Go-to games with the old cap of 20; it now uses the same 40 as the Games page, Home and Add to a group (build 392).

## build 392

- **Home group rows: the console's size and spacing**: six tiles to a line at Home's square tile size (277 px at 1080p, 13 px apart, from the collection rows' left edge, 105 px), the same values the Square collection rows use (theme.qml homeSquare, homeTileGap, homeTileX; one shared set). Was eight to a line at 211 px. Lines, Edit / Go to group beside the first line, the slide onto them, the build 389 sliver icons and Up / Down between lines work with six.
- **Set to Home rows**: the square is Home's square tile (277 px, was 275); the wide tiles still fill the row's old width (482 px, unchanged), and the Edit / Store tiles follow the square.
- **My games & apps › Groups: the console's layout** (refs 10, 11): every game in a group, five to a line (252 px tiles, 16 px apart at 1080p), wrapping, then the plus tile; it no longer scrolls sideways, stops at ten or needs See all. Up / Down move a line (Up from the first line to the group's header, Down from the last to the next group), Left / Right stay on the line, and a tall group scrolls with the cursor.
- **The plus tile** (refs 10, 11): the last tile of every group of yours, on the Groups page and in a group row on Home, in your accent colour with a white plus (the theme's add.svg); focused, the focus ring and an "Add more" bar along its foot. An empty group shows only the plus tile; a group with 40 has none. Home's Go-to games row has one too.
- **Add to <group>** (refs 12-15), A (a tap, a click) on the plus tile: a full page with the group's name and "<N> items in group", the Games and apps / Games / Apps dropdown (no second one: Pegasus has no installed / ready to install), every game and app not in the group yet, A-Z, two to a line with box art, title and a checkbox (drawn until its art comes); games already in the group aren't listed. Add (dimmed until something's ticked) and Cancel on the right, with "<n> items selected" and "You can add <m> more" (m = 40 less what's in the group and what's ticked; at 0 the unticked boxes are dimmed). Add puts them in in the order ticked and comes back onto the plus tile ("Add more"; the last game if the group just filled) with "Multiple items added to <group>" or "<game> added to <group>"; Cancel and B change nothing. LB / RB move 10 lines, LT / RT to the top and bottom; the wheel and a swipe scroll the list.
- **Go-to games holds 40** (was 20), like a group. Pins no longer becomes a group the first time groups are set up (Home's pins stay pins; a Pins group made before stays until you delete it).
- More options › Add to a group is unchanged (one game, any number of groups, the full-group message).

## build 391

- **More page: the console's own More games background** (refs 01-06), whenever the focused game has no fan art and always on No results, on Dark and Light alike (the console has no light version; over it the header, title, text, pills and prompts are light on dark, the cards keep their palette). A dark gradient, teal on the left to muted purple on the right, darker along the top and darkest top left, in native QML gradients (no Canvas, no shader); it replaces the flat #15181A.
- **Moving triangles and streaks** over it: about 14 small triangle outlines drifting slowly down and left, turning as they go, and 9 thin streaks rising left to right that slide along their slant and fade in and out; each on its own 20-30 s run that fades out and back in while unseen, so no loop shows. Plain Images animated on position, rotation and opacity only (no layer, shader, blur, timer or per-frame script); built only while the default background shows, and paused when the page is hidden or under a game card, when the app isn't active and while a preview video plays. **Art not in yet**: assets/images/morebg/triangle.png and streak.png are empty slots, so until they're added only the gradient shows and nothing animates.
- **Never Home's custom or Dynamic background on the More page**: build 387's No results path (Home's background.png layer lifted under the page) is removed. Home and every other page keep theirs as before.
- The blurred fan art of a game that has it is unchanged.

## build 390

- **Achievements › Gaming, Steam games' art**: a Steam game with no box art or fanart of yours now fills its art box edge to edge, cropped and centred, like RetroAchievements and Xbox rows, with no fill colour and no side blends (build 364 drew the 600x900 portrait library picture whole on its edge colour, blended at the sides). The picture is Steam's library hero (library_hero.jpg, a wide background with no logo) with Steam's transparent logo (logo.png) drawn whole over it, in the frame's usual logo spot (bottom left; top left on a Mythic card), so no logo is cut. No hero: header.jpg cropped to fill, then the Store's header, then the icon, as before, with no logo over them (the header has its own). No logo file: the hero alone. RetroAchievements and Xbox rows, Steam games with your own box art or fanart, and the Mythic frame are unchanged.

## build 389

- **Home Set to Home rows and group rows: the action tiles follow row focus**, like the collection rows' More tile. On the focused row, the Edit (pencil) and Store tiles (on a group, Edit and Go to group) show at the right edge, and while only a sliver of them is on screen their icons sit in the middle of that sliver, so they show; once the row slides onto them the icons are back in the middle of the tile. An unfocused row shows no action tiles at all (388 left the group's pencil on every group; that's gone). The slide, Edit, Store (Coming soon), Go to group, labels and animations are as before. Icons: the theme's fluent/pencil.svg, fluent/tiles.svg (the Store spot, unchanged) and fluent/dot_grid.svg.

## build 388

- **More page: Players split pill** (ref 05, the console's BUNDLE pill): under the star rating, the player count in a grey part (#424248; Light: #DCDCDC) and PLAYER / PLAYERS in a black part (#111214; Light: white), 47 px tall, 6 px corners, bold, with 387's thin outline. FAVORITE and the age rating stay beside the stars.
- **More page: developer and publisher** as pills beside the Players pill (the publisher left out when it's the developer; a long name is cut short).
- **More page card name bars**: every system logo scaled to about the Genesis logo's size (the same area whatever its shape, at most 52 px tall) and centred, so wide and tall logos look even. A system with no logo keeps its name, centred.
- **More page Quick actions**: Auto-play video and Auto-play sound work. With Auto-play video on, the focused game's preview video plays in the hero art (the theme's own tile preview: one video, after focus settles, never mid-swipe; it stops when focus moves, when Quick actions, the panel, a game card or the Guide open, and when the page closes); Sound lets it play with sound. This page only, kept in Pegasus's theme memory ("More page auto-play video", "More page sound"), both off at first. Add to wishlist removed. Add to favorites gets the console's heart+ icon (an empty slot until its art comes).
- **Light-mode system logos**: a logo on a white bar can use a dark version (assets/images/logospng/dark/, same name) once that file exists; until then it shows as before. Wired for the More page name bars and the library's system page title.
- **Home groups**: the Edit (pencil) tile shows on every group row, focused or not, as the console's, in the Set to Home rows' plate (#2F2F2F, Light #A5A5A5) with their 18 px icon; Go to group still shows on the focused group. A click or tap on the pencil of a group that isn't focused focuses that group on its Edit tile; again opens Edit.
- **Play game** in Home's and the library's game menus (games only, not apps), first in the list; it starts the game. Its icon, the console's controller-with-play, is an empty slot until its art comes.
- **Genre promo tile** (Home tile 2 set to Random genre): opens the genre's games on the More page (every game with that genre, no apps), headed with the tile's label ("Sports games"); B comes back to the tile. It opened the library's Groups page, which on the device showed a Nintendo collection instead.

## build 387

- **More page: Filter and Sort panel, the console's layout** (refs 02, 03). Left: "N applied", Clear filters, then a chip for each filter picked (funnel, value, X) and one for a sort other than Relevance (sort arrows, name, X); A, a tap or a click on a chip removes it, on Clear filters clears everything. N counts the filter chips and the sort chip (Relevance, the collection's own order, is the default and isn't counted). Nothing applied: the helper line, as before. Right: LB FILTER SORT RB, the accent line under the open tab; LB / RB (or a tap on a tab or its glyph) switch. Filter lists the categories this collection has data for (Genre, Players, Age rating, Release year, System); A opens one: "< Genre" (the chevron goes back), Any (clears that category), then its values with a checkbox, ticked when applied; A toggles and the chip changes at once. Several values in one category widen the results; different categories narrow them. Sort: Relevance, Release date: newest, Most played, Last played, Rating, Title: A-Z, Title: Z-A, with a radio. Left moves to the left side, Right back; B steps out of a category, then closes; X closes. X CLOSE and B BACK at the top left, outside the panel. A thin scrollbar with a round thumb when a list runs past the panel. The mouse wheel steps either list, a swipe scrolls it. Same open and close animation.
- **Focus ring no longer cut off** in the panel (ref 01). The list clipped to the rows' own width, and the ring is drawn outside its row, so its sides (and the top and bottom while scrolled) were cut. Each list is now as much wider and taller than its rows as the ring reaches (its margins), and rows are spaced so a ring never reaches the next one. Same for the chips and Clear filters.
- **FILTER (N)**: the page's Filter prompt shows how many are applied.
- **No results** (ref 04): when the filters leave nothing, the collection's name, "No results.", "Looks like the filters you applied didn't return any results. Try being less restrictive or resetting them." and a focused RESET FILTERS (A, Enter, a tap or a click clears every filter and focuses the first card); a "?" where the hero art is and six empty grey cards (not focusable). FILTER (N) stays; Quick actions is hidden (there's no game). B goes back to the More tile. Behind it, Home's own default background: with Custom Background on, Home's background.png layer, drifting when Dynamic Background is on (the same layer, lifted over Home's rows while this shows, never a second copy; it stops when the page is covered or Home is hidden); off, the theme's colour.
- **Thinner pill outline** (ref 05): the More page pills (stars, FAVORITE, age rating, players, genres) and the applied chips: 1.5 px at 1080p (never under 1), white at 22 % (Light: #9E9E9E), was 2 px #424242. The square pills' side padding is 14 px (was 17).

## build 386

- **Game card: GAME DETAILS / GAME HUB.** The wide button names where it takes you: GAME DETAILS on the achievements panel view (it opens the description and media view), GAME HUB on the description and media view (it goes back to the achievements panel).

## build 385

- **More page background** (MR03–MR05): the focused game's fanart, heavily blurred and darkened, crossfading (300 ms) when focus moves to another card; a game with no fanart shows the flat #15181A (Light: #E9EBEC). Light on the device: the art is decoded small (192 x 108), blurred once and cached (not redrawn every frame), drawn scaled up, and only asked for 180 ms after focus settles, never mid-swipe.
- **More page system logos**: the system line under the description is gone; each card's caption shows its system's logo (the theme's own, or a collection's own logo), the name only for a system the theme has no logo for.
- **Game card**: the game's system logo, small, under the developer line.
- **Hide apps from Home** no longer empties your groups: apps in a group that's on Home stay in its row. The option still hides apps everywhere it did before.
- **Set to Home rows: media carousel.** A or a tap on the big screenshot tile opens the game card's media viewer over Home. A game with achievements: its screenshot, an achievement (the newest unlock; none yet, the locked one the most players have; RetroAchievements gave no counts, a random one), Official club (and its fanart when it has no club). A game without: its video, its screenshot, its fanart. Missing media is skipped. Left / Right move, B (or a tap) closes back onto the same tile on Home. The screenshot tile's Coming soon tip is gone.
- **Touch and mouse**: a swipe scrolls the More page grid and the Full library grid at the normal flick speed; taps still select and open like A; after a swipe the focus moves onto what's in view, so the D-pad carries on from there. The mouse wheel scrolls the More page grid, a line a notch, anywhere on the page.
- **Home collection rows**: clicking a game while the More tile has focus now focuses that game (it opened the More page); one click on the More tile opens the More page (it slid out from under the pointer, so the second click missed). A on the More tile works as before.
- **Home button from the More page** (Pegasus X): lands on the main Home page with the Guide closed and focus on Home, as from every other page (the More page sits over Home without a screen change, so the Home handler didn't know it was open). Select now opens the Guide over the More page too.
- **Help bar**: no longer rebuilt on every move (it re-made all its prompts whenever anything it read changed, even to the same prompts), no "Binding loop detected for property shown", and no "Implicitly defined onFoo properties" warning in lastrun.log on every screen change.

## build 384

- **The More page, the console's look** (R08, R12; sizes at 1920 x 1080, scaled by the screen's width):
  - Flat near-black background, #15181A (Light: #E9EBEC).
  - Grid: six cards a line, 257 wide (a 257 x 258 art area over a 96 px caption strip), first at x 109, 291 apart, 34 px between lines; body #262A2C (Light: white), the game tiles' corners. The art is the game's fanart (else its first screenshot) cropped to fill with its logo centred (the title when it has none), as the game tiles do; no box art. The caption shows the game's system where the console shows the price, white, bold, 19 px in. The focus ring now wraps the whole card, art and caption, outside its edge (it was drawn inside the tile).
  - Hero: the collection's name (x 108), the game's title (baselines at the console's), then pills 47 px tall with a 2 px #424242 outline: the rating as five stars (new star_filled.svg / star_outline.svg; half stars), Favorite, age rating and players; the genres in a second row, round-ended. Two grey lines of the description, then the game's system where the console shows the price. Its fanart 695 x 388 at (1122, 100). X FILTER and Menu QUICK ACTIONS top right. Genres written "Action, Adventure" count as two.
  - Filter and Quick actions: the ✕, › and ✓ text marks are now the dismiss, chevron and checkmark icons.
- **Navigation**: only the grid takes focus; Up / Down keep the column, Down into a shorter last line lands on its last card, Up from the top line stays, Left / Right stop at the ends. Filter, Sort and Quick actions close back onto the same card, and a filter or sort keeps the focused game when it's still shown. Fixed: coming back from a game's details left focus on Home under the page (keys then went to Home and B opened Pegasus's menu); it now lands back on the same card. B still returns to the More tile.

## build 383

- **Home collections 1 to 6, the console's sizes** (M02, M04, M06, at 1080p): Poster 277 x 416, Square 277 x 277, Box Art 277 wide (art) at the box's 1.4 (388), six to a row; Wide 566 x 318, three to a row. Gap 13 px (pitch 290, Wide 579). The tiles start at 105 px, under the row's name, and six posters (or three Wide) end at 1832 px, so nothing scrolls before More. The name sits about 23 px over the tiles and about 105 px under the row above. A focused tile no longer grows (and an unfocused one no longer shrinks).
- **The More tile, redone** (M02, M03, M10, M11): always 277 wide, the row's height, #2F2F2F (Light: #A5A5A5), the game tiles' corner. While the row has focus its left 76 px peek in at the right edge with a 19 px dot grid; with the row unfocused nothing shows. Right onto it: the row slides exactly one pitch (290 px) left, with the console's ease-out (Easing.OutQuint, about 575 ms: about 38 % of the way at 50 ms, 63 % at 100, 89 % at 200, 97 % at 300, settled by about 450), the same back, picking up from wherever it is if the direction changes mid-slide. Focused: a 28 px dot grid over a 51 px #0F0F0F title bar (Light: #8C8C8C) with "Show more", and the game tiles' outer focus ring (it was drawn inset inside a grey frame, M13).
- **Prompts on the collection rows** (M12): a game tile shows More options (Start) and Y Settings; the More tile only Y Settings. They change as a cut 200 ms after focus moves. The rest of Home still shows none. Start on the More tile no longer opens the sixth game's sheet.
- **Set to Home rows**: Edit and Store show at all times; Official club, Looking for group, Edit and Store are #2F2F2F (Light: #A5A5A5). The achievement tile's points glyph is the points.svg asset.
- **Group rows**: Go to group's dots are the dot_grid.svg asset (they were drawn in code).
- **Settings**: Tile ratio is gone from Home rows. 3D Box is gone from the Home rows' and the Library's tile shapes (Settings and the Full library / system options panel); a saved 3D Box shows and draws as Box Art. Tall is shown as Poster everywhere (still saved as Tall). The 3D box artwork and its other uses (the carousel's 3D box) are unchanged.

## build 382

- **A collection's More page** (the console's "Show more", R08-R12): A on the More tile at the end of a Home collection row opens it (it said Coming soon); B comes back to Home on that More tile. A short "Loading…" while it builds.
  - Header: the collection's name, small, top left; top right, X FILTER and Menu QUICK ACTIONS.
  - Hero, following the focus: the title; stars (Pegasus's rating); pills for the system, Favorite, the ESRB rating (x-esrb) and players; genre pills; two lines of the description; and, where the console shows a price, the game's play time ("Played 3 h 20 min" / "Not played yet"). Its art top right, 16:9 (fanart, else a screenshot, else the box).
  - Every game of the collection below, six square tiles a line (about 260 px at 1080p), each with an always-shown caption strip (the same play time) and the theme's focus frame; it scrolls.
  - X: Filter and Sort, sliding in from the right over the dimmed page (CLOSE at its top; LB / RB switch tabs). Left: "N applied", Clear filters and a line of help (or what's applied). Filter: only categories the collection has data for, among Genre, Players, Age rating, Release year and System (fewer than two values: left out). Sort: Relevance (the collection's order), Release date: newest, Most played, Last played, Rating, Title: A-Z, Title: Z-A. The grid and the hero follow at once.
  - Start: Quick actions over the blurred page: Add to a group (Go-to games and your groups), Add to / Remove from Favorites, Pin to Home / Unpin from Home, Set to Home / Remove from Home (an eleventh: the make-room dialog); Add to wishlist and Autoplay video / sound say Coming soon.
- A on the More tile did nothing in build 381 because the tile under it took the press; it now reaches the More tile.

## build 381

- **Home collections 1 to 6: six games, then More** (the console's, R04, R05, R07): each collection row shows its first 6 games and stops (no wrap, no endless scrolling); with more than 6 a More tile follows. Six or fewer: no More tile.
- **One size a shape**: each collection keeps its shape; Tall (poster) is now six across Home's content width with the console's gap (about 275 x 418 at 1080p, 2:3, gap about 15 px); Box Art / 3D Box the poster width at the box's height (about 275 x 385); Square and Wide fixed at what Medium was (about 313 x 313 and 492 x 325). The collections' Size and Ratio settings no longer change Home's rows (still shown in Settings for now).
- **The More tile**: tall and narrow, the row's own height and alignment, peeking in at the right edge with a dot grid (new assets/images/fluent/dot_grid.svg, recoloured in code). Right from the sixth game moves onto it and the row slides it fully in: the dot grid centred, "Show more" bottom left, the tiles' focus outline. Left, Up or Down leave it and the row slides back. The More page is a later build: for now a Coming soon tooltip, and A does nothing.
- Tiles, their footers and the focused title caption are unchanged. Game details' rows (the same component) are unchanged.

## build 380

- **Set to Home rows, to the console's size** (S08, S23): every row is the game's square tile and three wide tiles of one height, filling Home's content width with the group grid's gap, so every row ends at the same right edge (about 275 px tall at 1080p, wide tiles 1.75 as wide). The art tile's artwork and system strip are unchanged; only its size is.
- **Which tiles**: capture (first screenshot, else fanart), achievement, Official club (always), then Looking for group only if a slot is still empty. Capture before achievement is a placeholder (the console's order varies). A game with neither a capture nor an achievement keeps three tiles (art, Official club, Looking for group).
- **Achievements without opening the card**: each game set to Home asks RetroAchievements for its achievements itself, once a session, one game every few seconds (ten at most), only for a game matched on RetroAchievements and only with a login; never from scrolling. Same request and cache as the game card (its loader now lives in theme.qml and both use it). The tile shows the newest unlock (none: no tile, placeholder): its picture filling the tile, the points glyph and points top right, "Common Achievement" (placeholder, every one) and its name bottom left.
- **A on tiles**: the achievement opens that game's achievement progress page; the capture tile says Coming soon (its captures page); Official club for a game matched on neither RetroAchievements nor Steam says Coming soon. The rest as before.
- **Navigation**: Up / Down keep the column (the art tiles a lane down the left, the last tiles one down the right). Up from Edit goes to the row above's last tile, Down from Store to the next row's last tile, Left from either back to this row's last tile; the row slides back as you leave.
- **Edit and Store**: a sliver at the screen's edge on the focused row; focused, the label sits in a dark band under the icon.
- **Row title**: full white, focused or not (group rows unchanged).

## build 379

- **The device's Home button opens the Guide** (Pegasus X 2306+, as the default home app): api.device.homeButtonPressed() opens the Guide on the tab it always opens on, or closes it if it's open, through the same toggle the Guide button uses (so, like that button, nothing while search's keyboard is up). It also comes when Home brings Pegasus X back from a game. Only when api.device.homeButtonSupported exists and is true: stock Pegasus and older Pegasus X builds don't listen at all (no target, no warnings) and nothing changes there. The Guide button, the Guide itself, Power and the older Home bridge (api.device.homePressed) are unchanged.

## build 378

- **Pin to Home and Set to Home are separate** (H25-H40b). Pin to Home is unchanged: the top row, four pins. Its entries now say so everywhere: library More options "Add to Home / Remove from Home" became **"Pin to Home / Unpin from Home"** (a system: "Pin <system> to Home / Unpin <system> from Home"), Home's More options the same (a pinned system tile: "Unpin from Home"), and the RetroAchievements game Welcome page's button "Add to Home / Remove from Home" became **"Pin to Home / Unpin from Home"** (its notes "Pinned to Home / Unpinned from Home"). Game details' Manage already said Pin to Home / Unpin from Home.
- **Set to Home** (new: under Pin to Home in the library's and Home's More options, under Move to a group in Game details' Manage; "Remove from Home" once set) gives one game or app its own row on Home, right after the group rows. Ten at most, kept with the other per-game Home data ("HomeGames", game ids in Home's order); a newly set game goes to the top of the game rows (unverified). The eleventh: "You need to make room for this game" / "You can add up to 10 games to Home. Replace a game to make room for "<title>."" with MANAGE GAMES and CANCEL (focused), in the groups' dialog look, from any of the three menus (all PLACEHOLDER wording: no reference for the games version).
- **A game row** (H26, H32, H36): the game's title, then its square tile (the group rows' size), then wide tiles from what the theme already has (no new requests): its first screenshot, else its fanart; one achievement, the newest the game card has already read this session (RetroAchievements, on the card's achievement-tile colours); Official club (its Welcome page, as the card's club button; only for a game matched on RetroAchievements or Steam); Looking for group (Coming soon). A tile with no data is left out. Pictures fade in over a grey plate. Edit (pencil) and the Store button's spot (the tiles icon, "Store", Coming soon: Pegasus has no store) peek in at the right on the focused row; moving onto them slides the row left. No new hints (Home shows none).
- **Edit games on Home** (H28-H30): the Edit groups on Home page in a games mode (same component): "Edit games on Home", "Remove or reorder games you've added to Home. You can add up to 10 games total.", N/10, each row the box art and the full title (ellipsis). Moving, confirming, cancelling, removing (off Home only) and leaving for Home's top work as for groups. A game row's Edit (focus on that game) and MANAGE GAMES (focus on the top row) open it. Empty: a short note (placeholder wording).
- **Back to top**: unchanged. Home already has it under the last row (build 360), going to the top row's first tile without wrapping.

## build 377

- **Edit groups on Home** (the console's, H15-H21): a full-screen page. Left: "Edit groups on Home", "Remove or reorder groups you've added to Home. You can add up to 10 groups total." and the count (N/10). Right: Home's groups in Home's order, a wide row each (an accent square with a pin, then the name); the text shows first and the list fades in a moment later. Focus starts on the group whose Edit opened it (from the make-room dialog, on the top row). A picks a row up (it grows past the list's edges, the others dim); Up / Down carry it a place at a time while the others make way; A puts it down (saved, and Home follows at once), B puts it back. X takes the focused group off Home only (the group and its games stay), the list closes up and the count drops. With none left, a short note says so (placeholder wording). B leaves for Home, at the top. Hints: A Move, X Remove; picked up, A Confirm, X Remove, B Cancel.
- A Home group row's **Edit** and the make-room dialog's **MANAGE GROUPS** open it (they said Coming soon).
- **The group-name jump list** (H09-H14): on the Groups page, Up from a group's tiles goes to its name, and Right from there to Add to Home. A on the name shrinks and fades the groups away and lists every group by name, in the page's order, on the one you were on. Up / Down move (LB / RB ten, LT / RT first / last); the list scrolls with the focus. A goes to that group's first tile; B goes back to the same group's first tile. The list slides left and fades as it closes. Its A / B hints go without saying, as on the rest of the library.

## build 376

- **Home group rows** (the console's, H03-H06, H22, H24): the groups added to Home now sit after Collection 2 (Collections 1-2 above them, 3-6 below, unchanged). Each is its plain name, then its games and apps as square tiles in a grid eight to a line, in the group's own order (Home's tile, focus frame and tile gap). D-pad moves through the grid; Down from the last line goes to the next group and Up from the first back to the row above; A launches or opens as anywhere else. Tiles are built only while their line is near the screen, and a group taller than the screen scrolls with the cursor's line.
- **Edit and Go to group**: two small stacked buttons beside the first line, on the focused group only, their label shown while focused. Moving onto them from a full line slides the grid left a column; on a short group they follow its last tile. Edit says Coming soon and does nothing yet. Go to group opens My games & apps on the Groups page, scrolled to that group with its first tile focused (Go-to games, if it's on Home, opens the Games page).
- **Ten groups on Home** (it was six), each group at most 40 games and apps. A new group goes to the top of Home's groups (unverified against the console). Every add checks the 40: a full group says "This group is full. A group can have up to 40 games and apps." (placeholder wording) in the library, on Home, on Game details and in the Guide. Groups that already hold more keep them; Home shows their first 40.
- **Groups page header** (H08): a group on Home has a small home before its name, and its Add to Home button is round, with "Add to Home" or "Remove from Home" in a tooltip while focused (the tooltip text is an assumption). Taking a group off Home deletes nothing.
- **The eleventh group** (H41): "You need to make room for this group", in Delete group's full-width confirmation, with MANAGE GROUPS and CANCEL (focused). CANCEL or B closes it with nothing changed; MANAGE GROUPS says Coming soon. Nothing is added.
- No new hints (Home shows none).

## build 375

- **Guide › Parties & chats** (the console's, PC01-PC37): Start a party (its label over a plus in a thin circle), Discord ("Talk and stream", the official Discord mark), Chats, New chat, Chat requests, and Report in-game voice chat (a person with a flag), with the console's dividers. Focus starts on Start a party; Up / Down, LT / RT (first / last), LB / RB, the accent fade and Highlight my color as on the other tabs. Parties, voice, Xbox chats, chat requests and reports aren't possible from a theme: those rows say Coming soon while focused and A does nothing. No new hints.
- **Discord** says Experimental while focused. The theme has no Discord sign-in (Settings › Account › Discord is a webhook and public server widgets), so it's never linked: A opens the Discord pop-out (the Guide's pop-out slide, the Discord mark and "Discord" on top) with the console's "Link your account to Discord" dialog over it, in Delete group's confirmation look. GO TO SETTINGS opens Settings › Account › Discord; CANCEL or B closes both and goes back to the Discord row.

## build 374

- **Guide › Profile & system › Power opens Android's power menu on Pegasus X 2300 or later.** A calls Pegasus X's api.device.openPowerMenu(): Android's Power off / Restart menu, or, with Pegasus X's "Pegasus X power menu" accessibility service off, Android's Accessibility settings to switch it on. Found by asking whether api.device.openPowerMenu is there (theme.qml pgxPower), as the other Pegasus X features are. On stock Pegasus and older Pegasus X it stays as it was: Coming soon while focused, A does nothing. (The Guide's Home tab Power tile on Windows, your PC Apps power list, is unchanged.)

## build 373

- **Groups: no built-in groups.** As on the console, every group is one you made. Favorites and Pins, which the theme made for you, became groups of yours once on update (same names, same games, same place in your order, still on Home if they were): from now on they can be renamed, moved and deleted like any group. Nothing is taken away: favourite flags and Home's pins stay as they are, they just no longer make groups (an empty one isn't made). Go-to games isn't a group any more either; it stays My games & apps' Games page, whole, and a Home row if it was one. The "Add to a group" lists on Home, the game page, the Guide and the library no longer offer Favorites or Pins (Go-to games stays: it's the Games page).
- **Groups page: the empty state and More options.** With no group: "When you create groups, you'll see them here.", CREATE A GROUP (focused) and SYNC MY GROUPS (Coming soon), and a placeholder where the console's picture goes; no count beside Groups. With groups: More options after the last one, with CREATE A GROUP, SYNC MY GROUPS and DELETE ALL GROUPS (Delete group's confirmation, then the empty state).
- **New group: "Group N", selected, up to 40 characters** (the lowest number free; typing replaces it; the count shows under it), from CREATE A GROUP and from a game's New group.
- **My games & apps: Manage shows as soon as the rail reaches it,** like the other pages (Settings still opens on A).
- **All games and the group views run to the bottom edge.** The strip the old prompt bar kept is gone from the grids; the focused row stays above the hints and the last row still scrolls fully into view.

## build 372

- **Guide › People › Friends: focus stays on the same friend when the list refreshes.** The list re-sorts (online, playing, then name) whenever Xbox or Steam data comes in, even with the pop-out or a card open; focus and the open card followed a place in the list, so they could jump to someone else, or past the end if the list shrank. They now follow the friend (by their account id, or name). After a refresh, focus finds them again; if they're gone, the card closes and focus stays on a row that exists.
- **Guide › People › Friends: only the rows in view are built.** Each friend's row and picture are made when the row is on screen or within a screen of it, not all at once. Looks, scrolling, LT / RT and the grey placeholders unchanged.
- **Home: the promo tiles rest while Home isn't showing.** The Retro Game Pass slideshow, Game Pass and Xbox news stop changing and stop reading their feeds while the Guide is open or Pegasus is in the background (theme.qml's appActive). Each keeps its picture; on return, their turns carry on from where they were, so nothing changes the moment you come back.

## build 371

- **Cleanup: the installed theme is smaller.** Removed reference pictures the theme never loads: the five mockups and their generator (`docs/mockups/`), the ten console photos (`docs/reference/console/`), and a committed Python cache file (`tools/__pycache__/`). They stay in git history up to build 370; `docs/CONSOLE_AUDIT.md` and `docs/HUB_PLAN.md` say so where they pointed at them. `.gitignore` now keeps `__pycache__/` out.
- **Dev files no longer land in your theme folder.** A new `.gitattributes` marks `tools/` (checks, harness, sound tours, generators), `docs/`, `.github/`, `ROADMAP.md` and `TESTING-windows.txt` as export-ignore: they stay in the repo (CI and every check unchanged), but Code › Download ZIP and release archives, which GitHub makes with git archive, leave them out. Theme download: 1,067 entries, 45.7 MB before; 946 entries, 42.8 MB after.

## build 370

- **Guide › People** (the console's, F01-F28): Friends ("Friends - N online, N in game", the online friends' faces and the first one's name), Friend requests, the Gamerscore leaderboard (RetroAchievements: "Points leaderboard"), a divider, then Friends & community updates, Looking for Group, Recently played with and Find someone. Friends come from the profile's service (Profile shown on Home, as Profile & system picks it), read as the achievements hub's Social tab already reads them: Xbox (OpenXBL), Steam or RetroAchievements (people who follow you back). No new service or request. No hints on its rows. Up / Down, LT / RT (Friends / Find someone), LB / RB, the accent fade and Highlight my color as on the other tabs.
- **Friends pop-out:** Online and Offline sections; each friend's picture with the green dot (a favourite: a star), name, real name when the service gives one, and what they're in or when they were last seen (the service's own words; RetroAchievements has no presence, so nobody shows online). Opens at once, grey rounds while the list loads. Signed in to nothing: "Sign in to see your friends"; nobody: "No friends to show".
- **A friend's card** (A on a friend): Gamerscore or points, Friend / Favorite, the picture, name and presence, then Invite, Message, Favorite, Go to full profile, Mute, Report or block, Remove friend, Can they see my real name?, all Coming soon (the theme can't do them; Mutual friends and the badge row are left out: no service gives them). B goes back to the list.
- **Friend requests pop-out:** Received (0) / Sent (0) (no service gives requests), "No pending requests", and View suggested friends / Recently played with (Coming soon).
- Coming soon: the leaderboard (no service gives monthly gains), Friends & community updates, Looking for Group, Recently played with, Find someone (the theme's Search finds games, not people).
- **Guide tab icons:** People and Parties & chats now use the console's glyphs (F02: two people, two chat bubbles; new fluent/people.svg, fluent/chat_multiple.svg). Home, Game activity, Capture & share and Profile unchanged.
- **Game activity:** the "Turn achievement tracker on / off" hint beside the Guide is gone; the tracker row is unchanged.
- **Removed unused images:** icon_back.svg, icon_details.svg, icon_home_fill.svg, icon_unheart.svg.
- (Harness: the guide sound tour presses RB once more to get back to Home in the six-tab order.)

## build 369

- **Guide: a sixth tab, Capture & share,** in the console's place between Game activity and Profile & system, with the console's share glyph (new: assets/images/fluent/share.svg). It's meant as a gallery of the screenshots and clips on this device, but a theme can't list a folder's files on stock Pegasus or Pegasus X, so for now it shows the console's three actions (Take screenshot, Record what happened, Start recording) as Coming soon rows and Recent captures' empty line. Nothing on it acts. D-pad up / down, LT / RT (first / last row), LB / RB, the accent fade and Highlight my color work as on the other tabs; it's in Customize the guide and can be moved.
- **The console's six-tab order is the default everywhere:** Home, People, Parties & chats, Game activity, Capture & share, Profile & system. A fresh install, Reset to default and the repair of a broken saved order all use it (367: Reset alone did). Anyone who never customized sees the tabs reorder. A saved order stays as it is; one without Capture & share gets it in its default (fifth) place, the rest unmoved.
- **Settings › Account: Twitch has its Experimental tooltip back,** as Steam, Xbox and Discord (on focus). RetroAchievements has none.
- **Removed:** a second copy of the Experimental tooltip (build 364) in the Settings hub's tiles, which never showed.

## build 368

- **Guide: LT / RT jump to the top / bottom of the tab.** RT goes straight to the tab's last item and LT straight back to its first, never row by row. Home: Home at the top, the Notifications tile (where Down off the last row lands) at the bottom. Profile & system: its first and last rows. Game activity: Achievements and Go to official club. People, Parties & chats and Game activity's empty message take them and do nothing. Pop-outs keep their own keys (Notifications: first / last, as before).
- **Home: LT / RT move one row, exactly as Up / Down.** On the rows the same move as the D-pad (one row per press); on the nav bar RT is its Down (into the rows) and LT, like Up there, does nothing. Not a jump to the top or bottom.

## build 367

- **Customize the guide › Reset to default puts back the console's order:** Home, People, Parties & chats, Game activity, Profile & system (the console's Capture & share, which the theme doesn't have, left out). It was the theme's own Profile-first order. The check box isn't touched, and an order you've arranged stays until you press Reset. A fresh install, and a saved order that needs repairing (a missing tab put back at its place), still use the theme's own order, so the Guide doesn't change for anyone who hasn't pressed Reset.
- **B on a picked-up tile (puts it back) is provisional:** it follows the console's B Cancel hint; what B does there isn't confirmed on the Xbox yet. Unchanged from 365.

## build 366

- **Guide: the button hints stay readable in Light.** The hints beside the Guide and its pop-outs (A Move, A Confirm / B Cancel, Game card, More options, Turn achievement tracker on…) were drawn in the light menu's dark ink, but they sit on the page behind the Guide, darkened by its scrim, never on the panel: over dark art they disappeared. They're now white in Light as in Dark, as the Guide's status and clock over the same scrim already were (and as the console's light Guide does). Dark mode, positions and wording unchanged. Customize the guide's hint, on its own light band, keeps the menu's ink.

## build 365

- **Guide › Profile & system › Customize the guide works** (the console's, C01-C12). A full-width band over everything, the Guide dimmed behind it: one tile per Guide tab in the Guide's order (its strip icon; your gamerpic for Profile & system), Highlight my color in the Guide, Close and Reset to default. Focus starts on the first tile each time. A on a tile picks it up (it grows, A Confirm / B Cancel); Left / Right slide it past its neighbours; A saves the order, B puts it back. Down goes to the check box, then the buttons; Up comes back. Close (or B) is a cut back to the Customize the guide row; the Guide's tabs and LB / RB take the new order then. Reset to default puts the built-in order back at once. LB / RB do nothing while it's open.
- **The Guide's tabs are known by key, not by place**, so the Guide still opens on Home, and every tab check (Home, Game activity, Profile & system) finds its tab wherever it sits. A saved order that is missing, broken, has an unknown tab or lacks one falls back cleanly (unknown ones dropped, missing ones put back at their built-in place).
- **Highlight my color in the Guide** (on by default): the accent fade at the foot of the Guide and of Customize the guide. Off: the plain panel. Saved at once, shown at once. (No Settings option set the fade before; this is its only switch.)
- **Game activity shows the last game with achievements.** It followed the last thing played, even an app, an emulator or a game with none. Now it's the most recent played game that RetroAchievements or Steam has achievements for (the tab's own test, as the game card's), in the Guide's recents' play order, skipping apps, emulators and frontends. While a game's answer isn't in yet (a console's RetroAchievements list, Steam's game counts) that game shows, and the next is taken once it turns out to have none. With none ever played: "Play a game with achievements to see them here.", nothing else (B and LB / RB as usual).

## build 364

- **Achievements › Gaming: Steam art whole, and sharper.** A Steam game's own art is no longer cropped in the nearly square box (logos like The Room's or Watch_Dogs' were cut): it's drawn whole on its own edge colour with a soft blend, as Gaming's narrow art was before 362. It's now Steam's portrait library picture (600x900 at 2x), else the header, else, for newer games whose pictures live at a hashed address (Gears of War: Reloaded fell back to its 32 px icon), the header the Store's appdetails gives (asked once per game, only after both failed; kept, a miss asked again after a week), else the icon. Your own box art or fanart for a Steam game, RetroAchievements and Xbox art: unchanged.
- **Settings › Account: "Experimental" is a tooltip.** Steam, Xbox and Discord show it above the panel while it's focused (the Guide's tooltip); it's gone from the pages' descriptions. RetroAchievements and Twitch aren't marked.
- **Settings › Account: RetroAchievements' official logo** (assets/images/sources/ra.png) on its panel, like Steam, Xbox, Twitch and Discord. On the light menu the logos are drawn dark, like the icons (they were white on light grey).

## build 363

- **Home: LB / RB do nothing on the rows.** They jumped up to the nav bar, but below the promo row the header stays faded and switched off (build 360), so the nav showed and couldn't be used. Up reaches the nav, as before. (LT / RT, which on the Odin move a row down / up, are unchanged.)
- **Guide › Profile & system: the same profile as Home.** The tab's picture, the account row and the account card follow Settings › Account › Profile › "Profile shown on Home", picked as Home's header does: RetroAchievements; Xbox when signed in; Steam when set up (achievements unlocked behind a trophy, as Home). A choice that isn't ready falls back to RetroAchievements; All shows the first ready in Home's order (Xbox, RetroAchievements, Steam), without taking turns. Steam's profile is read when the Guide opens if it hasn't been yet. Nobody signed in: the person silhouette. My account opens the chosen service's page; Steam has no badges.
- **Guide › account card: the services' official logos** (assets/images/sources: Steam, RetroAchievements, Xbox's mark) in the top right, in place of the theme's own icons.

## build 362

- **Achievements › Gaming: RetroAchievements and Steam games in Xbox's box.** Every game's art on the Gaming list now sits in the console's nearly square box (1.12:1, as Xbox games already did), filled edge to edge and cropped, with no fade (RA and Steam had a 16:9 box fitting the art whole on its edge colour). Box art is still cropped from the top, where its title is; the text follows the box.

## build 361

- **Settings › Account: RetroAchievements by name.** The RetroAchievements sign-in panel and page are titled "RetroAchievements" with its logo (they said "Sign-in & security" with a lock, the console's wording). On purpose, not the console's.
- **Settings › Account: Steam, Xbox and Twitch are marked Experimental** (the first line of each page's description). RetroAchievements isn't.
- **Settings › Account: where to get each credential.** A row on each page opens the page where it's got, in the browser: RetroAchievements, retroachievements.org/settings (Keys); Steam, steamcommunity.com/dev/apikey; Xbox, OpenXBL's sign-in (xbl.io/login) for the API key, or the Microsoft Entra admin center (entra.microsoft.com, App registrations) for the client ID, as the Xbox sign-in picked; Twitch, its developer console (dev.twitch.tv/console, Applications). The pages' instructions and sign-in are unchanged.

## build 360

- **Home: the header fades below the promo row.** The whole header (the profile or logo top left, the nav icons, the clock and the other indicators) fades out once you move below the ads / Game Pass / news tiles, and back in on them, the top row or the nav.
- **Home: no LB / RB across the nav icons.** The D-pad / stick moves along them; the bumpers do nothing there. (LB / RB from the rows still jump up to the nav, as before; the Guide's bumpers are unchanged.)
- **Home: Back to top.** Down on it does nothing (it wrapped to the top row). A always lands at the very top on the top row's first tile, however many collection rows are on: it glided to where the top had been when the glide began, and from far down (more rows) that left the page scrolled above the top, with nothing on screen.

## build 359

- **RetroAchievements shortcuts open Gaming.** Home's RetroAchievements nav icon and the Guide's Achievements tile open the Achievements page on its Gaming tab with RetroAchievements picked (when you're signed in to it), not Welcome. The Guide's My full profile and a game's Go to official club still open Welcome. B goes back as before.
- **Gaming: RetroAchievements shows your RA profile.** With RetroAchievements picked, the top left shows your RetroAchievements avatar, username and points, whatever "Profile shown on Home" says (as Steam and Xbox show theirs). All, Steam, Xbox and the other tabs are unchanged.

## build 358

- **Guide: "Coming soon" is a tooltip.** Everything not built yet says "Coming soon" while it's focused, in the Home tiles' white-outlined tooltip (build 353): beside the panel in front, level with the row, its pointer on the left aimed at the row (the console's). A on it does nothing; the box that A opened and B had to close is gone. Game activity: Looking for Group, Events, the achievement tracker's switch and gear. Profile & system: below.
- **Guide › Profile & system (the console's, P01-P18).**
  - **Tab icon:** your gamerpic in a small ringed circle (the person glyph without one).
  - **The tab:** the account row (your name, then your gamerpic and gamertag: the profile Home shows, Xbox or RetroAchievements), Add or switch, Sign out | Settings, Customize the guide | XBOX Support, Power. Focus starts on the account row. Settings opens the theme's Settings; Sign out, Customize the guide, XBOX Support and Power are Coming soon.
  - **Account card** (A on the account row; My games & apps' animation): your Gamerscore / points, the services you're signed in to, your gamerpic, gamertag and name, your badges, then My full profile (the Achievements page), My account (Settings › Account, the shown profile's page), and My subscriptions, Cloud playtime, My Rewards, Appear online (Coming soon). No status line (the theme has no presence of your own).
  - **Badges:** the Achievements page header's emblems you've earned: the milestone medal for your score (from 1,000) and Mythic Achievements (from one). A opens the Badge showcase (over the card, Move groups' animation; X Add to showcase and View Hide from profile are Coming soon); A on a badge opens its detail (fades in; Hide from profile Coming soon, Close).
  - **Who are you?** (A on Add or switch): you, signed in; Add guest and Add new (Coming soon).
  - New icons: power, customize the guide, XBOX Support, add guest (assets/images/fluent).

## build 357

- **Home: the focused tile's title no longer jumps.** The name is laid out once, at the focused tile's full width, and doesn't re-wrap while the tile grows or shrinks (it re-broke at every width in between, then settled; since 355's 1 px shift, a title like "Legend of Zelda, The: Tears of the Kingdom" settled on a different break than the in-between ones, so it visibly jumped). While the tile changes size, the bar cuts the name off at its edge.

## build 356

- **Guide › Home: recent games as big as recent apps.** A game's art in the recent rows now fills its square the way an app's icon does (it was drawn at the resting tiles' 0.95 scale and 2 px inside its frame), cropped as before, so all the rows line up. The corners of both are 28% less round (17 px at 1080p; apps 23, games 9 before). Global/DynamicGridItem.qml: artRadius and the new artInset are settable, with the same defaults everywhere else.
- **Game card: tooltips with a white outline.** The buttons' tooltips have the Guide tooltips' thin white outline (1 px, radius vpx(3)), running round the notch.
- **Home: the focused tile and its title back to build 354's size.** The rest of 355's layout stays.

## build 355

- **Home: the console's layout (from E's Xbox capture, D1-D3, 1536x864).**
  - **Top row:** lower, its bottom at 631 (vpx(526); vpx(496) before with button help showing). The small tiles keep their size and gaps.
  - **Focused tile:** 5 px smaller (201; 206 before), still bottom-aligned, with the same focus ring.
  - **Focused tile's title:** 18% smaller, 10 px above and below it in its band (65 px for two lines; 70 before), 1 px further left. Still two lines at most.
  - **Rows:** both 5 px further right (left edges 84; 79 before). The gaps are unchanged.
  - **Wide row:** lower, 29 px under the top row (25 before). Its size and gaps are unchanged.
  - **Wide tiles' text:** 15 px in from the left (23 before), the last baseline 6 px higher, and a label may wrap to two lines (same font size; the band grows to fit the second line).
  - **Profile:** the avatar 3 px lower and without the accent ring; the gamertag 10% smaller and its text 4 px further right; the gamerscore line bigger (icon 16 px, from 11; number about 23% bigger).
  - **Button help** (Guide / More options / Refresh) is hidden on Home, as on the console; everywhere else it shows as before. The news reader on Home keeps its own. The hint code stays.

## build 354

- **Game card: a softer header shadow.** The title block's and the ESRB block's shadow: radius vpx(8) → vpx(4), samples 17 → 9, spread 0.3 → 0, strength 0.85 → 0.5 (black under light text, white under dark text); offset vpx(1) and cached as before.
- **Game card: a light dim over the art.** One plain layer over the fanart / screenshot, under the header and the scanlines: black at 0.18 under light text, white at 0.18 under dark text (artDimAlpha / artDimColor in GameView.qml). The dim behind the card is unchanged.
- **Home: the nav's resting plate, as on the console (C1).** Each nav icon sits in a soft see-through circle at rest: black at 33% (white at 33% on the Light background, where the icons are black), no outline. The icons at rest are smaller (17 px box, about 0.4 of the circle; 2/3 before), the centres closer (vpx(52); vpx(58.7) before) and a touch lower (vpx(73); vpx(72) before). Focused, a button looks as before. Other screens' nav is unchanged.

## build 353

- **Guide › Home: Notifications (first working version).** A fifth tile along the foot, first: Notifications, with a bell (new icon, assets/icons/guide/bell.svg). The five tiles share the row. A opens the Notifications pop-out over the Guide (349's timing: in from the right, the Guide dims, B closes at once): stacked cards, the console's look, each with an icon tile, its text and its age (5m, 1h, 101d, 2y). Up / Down move; LB / RB 10 cards (stopping at the ends), LT / RT the first / last. A on a card does nothing yet.
  - **What's in it:** your own achievement unlocks of the last 30 days, newest first, up to 20: RetroAchievements (GetUserRecentAchievements, as Social's feed asks it) and Steam (the newest unlocks of the five games with the latest, read as a game card's Recent Achievements). Read when the pop-out opens, kept 5 minutes. "No new notifications" when there are none. Nothing polls, and nothing shows outside the theme (no toasts over a game, no Android notifications). No friend cards yet.
- **Guide › Home: tooltips.** The focused tile's name shows above it: a dark label with a thin white outline and a pointer centred on the tile.

## build 352

- **Guide › Game activity › Achievements: the open row fits its text.** The focused achievement grows to fit a description of two or more lines (with the rarity line under it), keeping the same bottom padding; a one-line description looks as before (vpx(156) is the least). The rows below move down, and the focused row stays in view. The description wraps in full (it was cut at two lines).
- **Achievements: unlocked bars in the accent.** The bar under an unlocked achievement's title is filled the whole way in the theme's accent (open or closed rows); locked ones keep the grey track.
- **Guide: the accent fade.** Every Guide tab but Game activity (Home, People, Parties & chats, Profile & system) has the console's accent fade behind it: plain panel down to 48% of the panel's height, the accent rising to full strength by 90% and flat to the foot (58% in dark, 40% in light). One plain gradient; the pop-outs don't have it, and Game activity keeps its art band.

## build 351

- **Guide › Game activity: Achievements pop-out revisions.**
  - **Sort:** the Default box opens a list (the tracker settings' look): Default, Progress, Gamerscore, Most Common, Most Rare. A picks and the list goes back to the top; B closes it unchanged. The choice isn't kept: each opening starts at Default.
    - Progress has no data: neither RetroAchievements nor Steam reports per-achievement progress, so it keeps the game's order.
    - Gamerscore uses RA points, most first. Steam has no points, so it keeps the game's order.
    - Most Common and Most Rare use each achievement's real unlock rate. Those with no rate go last.
    - Ties keep the game's order.
  - **Lock:** A switches between Locked (the closed lock, as before, the default) and Unlocked (an open lock, new `assets/icons/guide/lock_open.svg`, the same weight as the closed one). The sort applies to either list. The list goes to the top and the cursor stays on the lock. An empty Unlocked list says "No unlocked achievements yet". An open unlocked row shows its unlock date in place of the lock and 0%.
  - **Unlock rate:** an achievement only has a rate when its service gives one: RA's count of unlocks (softcore and hardcore) over its players in either mode (NumDistinctPlayersCasual), or Steam's global percentage. RA's 100% stand-in for a game with no player count is no longer treated as a rate.
  - **Coming soon:** A on the tracker switch and its gear, and on Looking for Group and Events, shows a small "Coming soon" box (the More options pop-up's look); A or B closes it. The gear no longer dims while the tracker is Off. The settings dialog and the saved achTracker settings stay in the code. View on the Achievements row still turns the tracker on or off.
- **Go to official club** opens the game's Welcome tab in the achievements hub, as the game card's own club button does: RetroAchievements first, else Steam. There is nothing for no game or a game on neither.
- **The tab's icon** is the App drawer's Games icon (`icon_games.svg`). The Fluent controller outline stays, because More options' Game card row uses it.
- Files: `Global/AppDrawer.qml`, `Global/GuideAchievementsPop.qml`, `Global/GuideActivityData.qml`, new `assets/icons/guide/lock_open.svg`.

## build 350

- **Guide: the Game activity tab, first working pass** (E's console footage 3:17.5–4:25.6, R01–R10). Its game is your most recently played (Home's recents, first).
  - **The tab:** "Game activity", then rows for Achievements (trophy count and score, or "No achievements"), More achievements, Stats, a divider, Friends who play, Looking for Group, Events and Go to official club. The game's art fills the panel's foot, darkened under its name in capitals. The tab icon is now the controller outline.
  - **Hints:** on Achievements, View turns the achievement tracker on or off.
  - **Pop-outs** (in from the right, as My games & apps; the Guide dims to 0.6; B closes at once and returns to the row):
    - Achievements: two rings, the Mythic Achievement tile, the Achievement tracker row (switch + gear), the Default row and the game's locked achievements. The focused one opens with its description and unlock rate, with Y / X / View hints.
    - Recent achievements: All achievements opens the game's own RetroAchievements or Steam page; Next achievements; the last 30 days' unlocks.
    - Stats: time played.
    - Friends who play.
  - **Achievement tracker settings** (the gear): location, number of achievements, transparency, and a preview. They are only saved settings for now, because the theme can't draw over a running game.
  - **Data:** loaded when the tab first opens and kept for the session. It uses the same requests the game card and the Steam page make (RetroAchievements, Steam), without changing what the achievements page shows.
  - **Placeholders:** Looking for Group, Events, Go to official club, the Mythic tile, Default and its lock, Next achievements, A on an achievement, X and View on an achievement.
  - Files: `Global/AppDrawer.qml`, new `Global/GuideActivityData.qml`, `Global/GuideActivityTab.qml`, `Global/GuideAchievementsPop.qml`, `Global/GuideTrackerDialog.qml`, new `assets/icons/guide/club.svg`.

## build 349

- **Guide: My games & apps and Move groups slide in from the right, as on the console** (E's frame sheets A–C). Timing and direction only; no layout, position, dim strength or navigation changed.
  - **My games & apps opens:** the panel starts about vpx(33) right of its spot and slides left over 0.28 s with a strong ease-out, fading in over the first 0.1 s. The Guide stays put and dims over 0.15 s from the same moment (it used to dim first, then the panel came in from the left).
  - **Move groups opens:** it starts about vpx(64) right and slides left over 0.3 s, fading in over the first 0.07 s. At the same moment My games & apps slides vpx(24) left (0.28 s, ease-out) and parks there, dimming over 0.15 s. Move groups' resting spot is unchanged.
  - **B in Move groups:** Move groups goes in one frame. My games & apps slides back right (0.23 s) and brightens (0.15 s).
  - **B in My games & apps:** the pop-out goes in one frame and the Guide brightens over 0.15 s; nothing slides left.
  - Only translate and opacity animate. Each animation runs from wherever it is, and an open always restarts from the start, so mashing A/B mid-way leaves nothing stuck, shifted or half-dimmed. HQ mode doesn't change these timings.
  - Files: `Global/GuidePanel.qml`, `Global/AppDrawer.qml`.

## build 348

- **Guide: no name bar on group tiles.** In My games & apps, a game tile in an open group no longer shows its title bar, focused or not (`titleMode: "Never"`, as the recent rows already have). The library's and Home's tiles keep the Game tile titles setting.
  - Files: `Global/AppDrawer.qml`.

## build 347

- **Guide: My games & apps showed no groups (bug in 346).** The pop-out read `homeGroups` (memory `HomeGroups`, theme.qml), which is the Add to Home list. It is empty until a group is added to Home, so on E's Odin the pop-out had no groups. The library's Groups page didn't read a stored list either: it was a fixed `pageGroups: ["fav", "list:goto", "list:pins"]` (AllGamesMenu.qml), so your own groups never showed there and its order couldn't be changed.
  - **One group list.** `theme.qml groupListKeys()` builds it: Favorites, Go-to games, Pins, then your own groups (memory `Groups`). The order is saved in one new memory key, `GroupOrder`. With nothing saved it defaults to the three, then your own A–Z, and a new group goes last. The library's Groups page (`buildGroups`, its rail count) and the Guide pop-out both use it. Every group shows in the Guide with no opt-in, empty ones with 0. Progressing, Backlogged and Completed stay out, as before. The groups' contents stay where they were. `HomeGroups` / Add to Home is separate and unchanged. No data is moved or copied.
  - **Create** (Guide and library) saves through `theme.qml addOwnGroup`; the library's `newOwnGroup` now calls it. The group shows in both. Home's 6-group limit no longer applies. An empty name or one already used (including Favorites, Go-to games, Pins) is refused. The library has no limit of its own on the number of groups.
  - **Move groups** saves to `GroupOrder` from the Guide's panel and from the library's new Move groups page, so both show the new order.
  - **Tiles:** an open group in the Guide shows all of its games (346 stopped at 20).
- **Rename and Delete group.** Menu on a group header (Guide pop-out), or on a group's header line (the library's Add to Home button row), opens Rename, Move groups and Delete group; Rename and Delete appear on your own groups only.
  - **Rename** uses the Create box with its rules (Guide) or the library's keyboard. It is limited to 40 characters there too, and an empty or used name is refused. It keeps the games and the group's place in the order, and its Home row if it has one (`theme.qml renameOwnGroup`). The library's Manage › Your groups rename uses it too.
  - **Delete group** asks first with the library's Remove confirmation (DELETE GROUP / CANCEL, on CANCEL). It removes only the group, never the games, takes it out of the order and off Home (`theme.qml deleteOwnGroup`). Manage's delete uses it too.
  - **Remove from group:** in one of your own groups, a tile's More options has this extra row (Guide and library).
- **Bigger recent tiles.** The Guide's four recent rows follow E's footage (image 02). The box art or app plate is a square about 17% of the panel's width (94 px at 1080p), inset 15 px. Rows are at least 108 px apart and grow to fit. The name stays centred beside the tile, and the outline hugs the row, 9 px in from the panel and 6 px round the tile. All sizes scale with the panel's width. The rest of the Guide is unchanged.
  - Files: `theme.qml`, `ShowcaseView/AllGamesMenu.qml`, `Global/AppDrawer.qml`.

## build 346

- **Guide, Home tab: recents and the My games & apps pop-out** (step 1 of the Guide build-out, from E's Xbox Series X footage).
  - **Recents.** The app list under Home / My games & apps is now your last four played, games and Android apps together, newest first (the theme's recently-played list, `Lists/ListLastPlayed.qml`, Pegasus' lastPlayed across all collections, apps and emulators left in). Fewer than four played shows only those, with no empty rows. Each row keeps the drawer's row height and icon size: a game is the theme's square tile on its box art, with the system badge when Settings › Home › System badges is on; an app is its icon on its plate (`AppArt.qml`). The focused row has the accent outline, A launches through the drawer's launch path, X opens a recent game's Game card, and Menu opens More options. The divider and the quick buttons row are unchanged.
  - **My games & apps.** A on the row no longer leaves the Guide. A panel stacks over it (the Guide's width and top, its left edge 4% of the screen right of the Guide's, flat panel colour, running off the foot). The Guide dims, then the panel fades and slides in over about 0.15 s, with focus on See all. The rows are See all (the full library, where the row went before), one header per Home group (`homeGroups`, in Home's order, Favorites included, each with its name, count and an up/down chevron), Create a new group, and Move groups. A on a header opens it and closes the one that was open; the first group is open on arrival. An open group's games show as the theme's square tile, four a row, and the D-pad moves through them. A on a tile launches it, Menu opens More options, and B returns to the My games & apps row.
  - **Create a new group.** A box over the pop-out: "Create new group", the name field prefilled "Group N" (the next free number) and selected so typing replaces it, a counter (max 40), and the theme's keyboard docked under it. Confirm adds an empty group to the "Groups" store and puts it last on Home's list; B makes nothing. When Home already shows its 6 groups, the box says so and Confirm does nothing.
  - **Move groups.** A third panel, about 40 px further right, listing the groups by name. A picks one up, Up/Down moves it, A drops it there (saved to HomeGroups, so Home has the same order), and B puts it back. B with nothing picked up returns to the pop-out in the new order, with the first group open.
  - **More options** (Menu on a recent or a tile): the drawer's quick menu, titled with the item's name. The rows are Game card (App card for an app: the same game details page) and Add to a group (Go-to games, Pins, the shelf and your own groups, with a check on the ones the item is in, as the library lists them). The app list's old quick menu (Favorites, Hide, Move to …) went with the list; those stay in the library.
  - **Hints** beside the topmost panel follow focus: a recent game shows X Game card and Menu More options; a recent app or a tile shows More options; Move groups shows A Move group, then A Confirm and B Cancel. They moved down beside the panel, clear of the page's top row. The category and count line went with the app list.
  - Not in this build: remote play, Move within group, More options on group headers, Add to Home, Manage, Quit, XBOX Support.
  - Files: `Global/AppDrawer.qml`, `Global/GuidePanel.qml` (new: the stacked panel).

## build 345

- **Guide: "Quit game" row removed** (E dropped the idea). Build 344's change to `Global/AppDrawer.qml` is reverted: the row, its detection (api.device.quitLastGame / lastGameQuittable) and its A handler are gone, and the Guide's Home tab has its two rows again (Home, My games & apps), as in build 343. The file is identical to build 343's.
  - Files: `Global/AppDrawer.qml`.

## build 344

- **Guide: "Quit game" row (proof of concept, Pegasus X).** A plain row under Home and My games & apps in the Guide's Home tab, in the existing row style (no icon). Shown only while `api.device.quitLastGame` is a function and `api.device.lastGameQuittable` is true (detected the way homePressed is), read afresh each time the Guide opens and live while it's open. On stock Pegasus FE, or a Pegasus X without these, the row doesn't exist and the Guide works as before; if it goes away under the cursor, the cursor moves to the last row there is. A on it calls `api.device.quitLastGame()`, logs `XBSX Quit game: <status>` and closes the Guide (no confirm, no toast).
  - Files: `Global/AppDrawer.qml`.

## build 343

- **K-A (Kids to Adults) ESRB rating.** `x-esrb: K-A` (also KA, K A or Kids to Adults, any case) now shows E's K-A box (`assets/images/esrb/KA.png`, 275 x 385, from `xbsx_build343_esrb_ka.zip`, sha256 79186e5e…8c3c, checked against its SHA256SUMS and committed byte for byte) with KIDS TO ADULTS beside it, the descriptors and interactive lines as for any rating, and an ESRB pill reading Kids To Adults. Before, K-A was not a known code, so those games showed the Not Rated block. The other ratings, NR and the Unrated games setting are unchanged.
  - Files: `GameDetails/GameView.qml`, `assets/images/esrb/KA.png` (new).

## build 342

- **Badges and strips** (E's art from `xbsx_build342_strips.zip`, sha256 363e6490…38e0e, each PNG checked against its SHA256SUMS and committed byte for byte):
  - Master System: back to the Game Pass badge MASTER / SYSTEM (`mastersystem.png` removed).
  - Game Boy Advance: new brushed-metal curved strip, 207 x 894, no share.
  - Game Boy Color: EA Play badge, GB roundel + Color (`gbc.png` removed).
  - Wii U: new strip (whole logo, no rating box), 76 x 410, no share.
  - Saturn: X|S badge S|S, drawn with the current X|S letters (`saturn.png` removed).
  - PlayStation: new strip (PlayStation centred), 113 x 645, share kept.
  - Dreamcast: new black curved strip, 165 x 887, no share.
  - Neo Geo Pocket (Color): Game Pass badge NGP / COLOR.
  - GameCube: new 2x clean rebuild, 176 x 1036, no share.
- **Fix: a game in more than one collection showed the wrong system's strip or badge** (e.g. Crash Bandicoot and Castlevania showing GBA). Cause: the tile took the game's first collection, and Pegasus lists a game's collections A-Z, so a PSX game also in a GBA collection came back GBA first (confirmed in the harness: gba,psx). Not tile reuse. A shared helper now picks the system: a system ticked in the Filter wins, else the collection whose short name is a folder in the game's file path, else the first as before. Used by the Full library and Home.
- **All games A-Z / Z-A sort by the shown title** (any case), the sort name only to break ties; they sorted by the sort name alone, which can differ from the title (a game whose sort name is a short name lands in the wrong place). The fast A-Z path and the other sorts are unchanged.
  - Files: `Global/sysbadges.js`, `theme.qml`, `ShowcaseView/AllGamesMenu.qml`, `assets/images/sysbadge/spine/` (gba, wiiu, psx, dreamcast, gc replaced; mastersystem, gbc, saturn removed).

## build 341

- **The 17 straight cover strips from build 340 are now exactly as thick as the Xbox headers** (Switch, Switch 2, 3DS, GBA, GBC, SNES, Master System, Sega CD, Saturn, Dreamcast, PSX, PS2, PS3, PS4, PSP, PS Vita, Atari 2600). Cause: a strip's thickness was its own file's width / height times the tile's short side, and the 340 files had their own ratios (PSX 0.124, PS2 0.158; Xbox 0.1748). E's new files are all 179:1024 (nothing scaled: background added evenly on both long edges, white added at Master System's far end), committed byte for byte from `xbsx_cover_strips_v3_341.zip` (sha256 71ba3679…bcc60, every file checked against its SHA256SUMS). Their rows take the new pw / ph and `share: 179 / 1024`, and the strip uses a row's share when it has one (else pw / ph as before), so they match the Xbox 360 strip at every tile size. GameCube, Wii, Wii U, the Xbox family and everything else unchanged.
  - Files: `Global/sysbadges.js`, `Global/SystemBadge.qml`, `assets/images/sysbadge/spine/` (17 PNGs replaced).

## build 340

- **Cover-header strips for 20 more systems** (E's art, in the Xbox spine format): GameCube, Wii, Wii U, Switch, Switch 2, 3DS, Game Boy Advance, Game Boy Color, SNES, Master System, Sega CD, Saturn, Dreamcast, PlayStation (PSX), PS2, PS3, PS4, PSP, PS Vita and Atari 2600. Drawn by the existing spine code: down the left on Square / Wide tiles, across the top on Tall tiles. GameCube, Wii, Wii U and Switch replace their drawn colour strips; the others replace their Game Pass / EA Play / Gold badges. New table rows for Switch 2 (switch2, nswitch2, ns2) and PS4 (ps4, playstation4).
- The 20 PNGs are committed byte for byte from E's zip (`xbsx_cover_strips_v2.zip`, sha256 21e1b8c0…14b8b8), each checked against its SHA256SUMS; pw / ph from its SIZES.txt (equal to each file's pixel size). Xbox family strips, X|S badges, N64 and every other system unchanged.
  - Files: `Global/sysbadges.js`, `assets/images/sysbadge/spine/` (20 new PNGs).

## build 339

- **X|S letters thinner, to match the S** (E: "love the way the S looks"): the traced stencil letters (P C G D M N W) were thinned evenly to the S's stroke weight (about 0.16 of the letter height, were about 0.21) and re-traced; their shapes and stencil gaps are kept. The S is unchanged.
- **X|S divider bar much thinner** (E: "way too thick"): about 0.055 of the letter height, as on the real X|S mark (about 2 px on a Home Tall tile, 1 px in the grid; was 5 px). The gaps beside it are unchanged.
- **Android apps get a Game Pass style APPS badge** (one line, the letters knocked out of the white block), instead of the old grey APPS plate: on the Apps page and in the Full library (apps the drawer files as anything other than games or emulators) and on Home (Pegasus-imported Android apps). ANDROID / GAMES and ANDROID / EMULATORS unchanged.
  - Files: `Global/badgeglyphs.js`, `Global/SystemBadge.qml`, `Global/sysbadges.js`, `theme.qml`, `ShowcaseView/AllGamesMenu.qml`.

## build 338

- **X|S badge letters replaced with traced reference letters** (E: the 337 letters "look horrible"). P, C, G, D, M, N and W are traced from E's condensed stencil lettering (IMG_1207: heavy, narrow, rounded bowls, stencil gaps); S is traced from the real X|S mark's S in E's Xbox Series X|S spine art (E: "same S as X|S icon"). The letters are outlines now (traced at 8x, smoothed, simplified to within 0.4 % of the letter height), filled in one go, no longer drawn from strokes. Being narrow, they fit the badges at full height again (W|S about 94 %, P|C about 98 %). Badge width, place, the thin 5 px bar and its gaps, and which systems use X|S: unchanged. Saturn's roundel letters: unchanged.
  - Files: `Global/badgeglyphs.js`, `Global/SystemBadge.qml` (comments only).

## build 337

- **Xbox jewel-case strip on Tall tiles runs across the top.** On a tile taller than wide (the Tall tile shape), the Xbox family's strip (Xbox, Xbox 360, Xbox One, Xbox Series X|S) is turned a quarter and runs along the top of the art: its logo at the left, the name reading left to right, flush with the art and its top corners rounded. Every other tile shape is unchanged (the strip down the left side). The drawn strips of other systems (GameCube, Wii, Wii U, Switch) are unchanged.
- **X|S letters rebuilt to E's reference font** (G|G, D|S, M|D, N|G, W|S, P|C): the letters take the sheet's own proportions (width / height, measured: C 0.90, D 0.93, G 0.94, M 1.03, N 0.89, P 0.82, S 0.78, W 1.49) and weight (strokes 0.23 of the letter height), and closer shapes: G's bar from the middle to the right edge with a slanted end and a straight right side under it; D's cut leaves a short foot, P's starts at the stem; M's V shallower; N's diagonal heavier; C's opening narrower; the cuts drawn as exact slanted bands. Each badge keeps its width, place and its thin 5 px bar (E's choice): the letters are drawn shorter to fit, their bottom edge where it was, the bar as tall as them. Which systems use X|S is unchanged; Saturn's roundel letters are unchanged.
  - Files: `Global/SystemBadge.qml`, `Global/badgeglyphs.js`.

## build 336

- **X|S badge lettering from E's reference alphabet** (the six X|S systems only: G|G Game Gear, D|S DS, M|D Genesis / Mega Drive, N|G Neo Geo, W|S WonderSwan, P|C PC). New letter shapes for G, D, S, M, N, W, P, C after the reference face: round C, D, G, P and S bowls, flat-topped diagonals, and its slanted cuts (G's bar ends on a slant; D and P are cut on a slant through the bowl's lower bar, just right of the stem; S is broken on a slant through its middle; M's left leg and both of N's legs stop a gap short of the diagonal; C and W uncut). Each letter keeps its width, so every badge keeps its size, position, spacing and colours. Drawn on the same Canvas, clipped to each letter's box.
- **The divider bar** on all six is thin but visible: about 5 px on a Home "Tall" tile (was 3 px; 0.15 of the letter height, was 0.08).
- Nothing else changes: the EA Play roundel's letters (Saturn's SS) keep the old shapes (they're a separate set), and no other badge, mapping or artwork changed.
  - Files: `Global/badgeglyphs.js`, `Global/SystemBadge.qml`.

## build 335

- **System badge fixes from E's Odin photos of 334.**
  - **Xbox spines sit flush with the tile's art** (top, bottom, left): they filled the whole tile, while the art is inset 2 px in it, so the strip poked out past the art. Their left corners are now rounded with the art's own radius (the grid's, or Home's on Home tiles). The spine art is unchanged; it is painted once on a Canvas clipped to that shape.
  - **X|S letters get the real mark's cuts** (from E's Xbox Series X|S spine and Xbox reference photos): the X keeps one diagonal whole and stops the other short on both sides of it with a thin gap; the S is broken through its middle by a slanted gap. The same two rules per letter: B, D, G, P keep their upright whole and stop the rest short of it; M and W keep both uprights whole; N keeps its diagonal; S (and C) get the slanted break. **The bar** is at least a pixel wide and always clear of the letters (the M's sharp points used to reach across it, so MD showed no bar).
  - **EA Play names are heavier:** the letters after the big capital are bold and thickened to match its weight, and the capital is a little bigger. The roundel keeps its knockout.
  - **Systems re-sorted so families match:**
    - Every PlayStation system is EA Play with the PlayStation symbol in the roundel (from the repo's psx.png, unchanged), then its name: PSX (PS1, was X|S), PS2, PS3, PSP (was Gold), Vita.
    - Game Boy (was X|S G|B) is Game Pass, one line: GAME BOY. Game Boy Advance (was EA Play) is GAME BOY / ADVANCE. Dreamcast (was EA Play) is Game Pass, one line: DREAMCAST. The Game Pass look now takes a one-line name.
    - PC Engine and Saturn stay EA Play (PC + Engine, SS + Saturn).
- Harness, Full library grid, two runs each, average fps: idle 33.5 / 31.8 (334) vs 33.8 / 33.8 (335); scrolling 30.5 / 30.8 vs 31.3 / 31.5. No cost found.
  - Files: `Global/SystemBadge.qml`, `Global/badgeglyphs.js`, `Global/sysbadges.js`, `Global/DynamicGridItem.qml`, `ShowcaseView/ShowcaseViewMenu.qml`.

## build 334

- **System badges: lettering and spacing pass** (E, after build 333 on the Odin). Same looks; four of them are now painted once per tile on a Canvas (core QtQuick, no new module), which allows real knockouts (the letters are erased from the white, so the tile's art shows through them). Nothing is painted per frame.
  - **X|S look:** letters and bar pulled tight together; the letters are heavy, boxy, geometric strokes drawn per letter (`Global/badgeglyphs.js`: B, C, D, G, M, N, P, S, W), not the font. The S has cut corners and the G an open middle bar, so they don't read as 5 and 6.
  - **Gold look:** one condensed heavy word knocked out of the white block (Segoe Pro Display Bold, narrowed and fattened with an outline stroke, letters spaced so they don't run together).
  - **Game Pass look:** the same, two stacked lines, the shorter centred over / under the longer.
  - **EA Play look:** the roundel's mark is knocked out too; then the name with its first capital big and bold and the rest smaller. GB, DC, SS in boxy cut-corner letters; PS (PS3, PS Vita) and PC (PC Engine) in plain letters; PS2 has the PlayStation symbol, taken from the repo's own logo (the left 165 x 126 of `assets/images/logospng/psx.png`, unchanged), and its name is PS2. PS Vita (PS + Vita) and PC Engine (PC + Engine) move here from the Game Pass look. PS3 keeps the name PlayStation 3.
  - **Android:** Android games now get ANDROID / GAMES and emulators ANDROID / EMULATORS, in the Game Pass look (were the GAMES / EMULATORS plates); other apps keep their APPS plate. An Android collection's tiles get ANDROID / GAMES.
  - **Xbox family spines: E's own art** (sent with this build): `assets/images/sysbadge/spine/xbox.png`, `xbox360.png`, `xboxone.png`, `xboxseries.png` (E's images with only their transparent area cropped off). The strip is the same share of the tile's short side as of a square box, its foot (logo) at the bottom; on a tile taller than wide, its top rows stretch up to fill. Xbox One and Xbox Series X|S added to the table. GameCube, Wii, Wii U and Switch keep the drawn spine.
- Unchanged: the fade on focus, where badges show, `Global/sysbadges.js` as the one mapping table.
- Harness, Full library All games grid, two runs each, average fps: idle 33.8 / 34.7 (333) vs 33.5 / 31.8 (334); scrolling 31.8 / 32.8 (333) vs 30.5 / 30.8 (334), lowest reading 31 vs 26. About 1.5 fps lower while scrolling, likely the Canvas painting as tiles come in.
  - Files: `Global/SystemBadge.qml`, `Global/sysbadges.js`, `Global/badgeglyphs.js` (new), `theme.qml`, `ShowcaseView/AllGamesMenu.qml`, `assets/images/sysbadge/spine/*.png` (new, E's art).

## build 333

- **Xbox-dashboard-style system badges on game tiles** (Full library's All games tab, Home rows with System badges on Home, the card's More page). The picture plates (`assets/images/sysbadge/<system>.png`) are replaced by badges drawn in QML (rectangles, text, circles; no image files added), in five looks after the Xbox Full library's marks:
  - **X|S look** (bare white letters split by a thin bar, soft shadow, no plate): G|B Game Boy, G|G Game Gear, D|S DS, P|S PlayStation, M|D Genesis / Mega Drive, N|G Neo Geo, W|S WonderSwan, P|C PC.
  - **Gold look** (crisp white block, black bold word, square corners): NES, SNES, N64, 3DS, PSP, 32X, LYNX, JAGUAR, 2600, ARCADE.
  - **Game Pass look** (white block, two stacked black lines): GAME BOY / COLOR, PS / VITA, NEO GEO / POCKET, SEGA / CD, MASTER / SYSTEM, PC / ENGINE, VIRTUAL / BOY.
  - **EA Play look** (white roundel with a black mark, then the name in white, no plate): GB Advance, PS PlayStation 2, PS PlayStation 3, DC Dreamcast, SS Saturn.
  - **Xbox 360 look** (a case spine down the tile's left edge in the console's colour, a thin light edge, a small lit sphere near the bottom, the name turned up the spine): Xbox (dark green), Xbox 360 (lime), GameCube (purple), Wii (light grey, dark name), Wii U (blue), Switch (red).
  - Any other system: the Gold look with its shortName in capitals.
- The system-to-look mapping is one table, `Global/sysbadges.js`, keyed by the collection's Pegasus shortName with aliases (e.g. megadrive / genesis / md; spaces, dashes and dots ignored).
- Bottom left, as on the dashboard (the spine takes the left edge). Every size is a share of the tile's short side, so badges follow the tile-size setting. Theme fonts, bold / semibold; shadows are an offset second copy of the text (no blur layers).
- **Focus:** the badge fades out (150 ms) while the tile's name shows and fades back in after; it no longer moves to the top left.
- App tiles (emulator, game, app categories) keep their category plate, which is not a system badge. The System badges on Home setting and where badges show (not in box-art grids or on a system's own tab) are unchanged.
- Harness, Full library All games grid: idle 37 to 45 fps (old plates 31 to 43); while scrolling 32 to 41 (old 38 to 45), a possible small cost building badges for tiles scrolling in, within the harness's run-to-run spread.
  - Files: `Global/SystemBadge.qml` (rewritten), `Global/sysbadges.js` (new), `Global/ShadowText.qml` (new), `Global/DynamicGridItem.qml`, `Global/HorizontalCollection.qml`, `ShowcaseView/AllGamesMenu.qml`, `ShowcaseView/ShowcaseViewMenu.qml`, `GameDetails/GameView.qml`, `theme.qml`.

## build 332

- **3D box and Miximage box art sit on the panels' own fill** (E, instead of build 327's see-through): the box art panel gets the other panels' colour (the same as Your game stats beside it, focused and not), their rounded corners and their focus frame, so the picture's see-through parts show that fill rather than the art behind the card or black. Build 327's hollow focus frame is gone again (nothing uses it). 2D box art is unchanged.
  - Files: `GameDetails/GameView.qml`, `GameDetails/CardFocus.qml` (back as before build 327).

## build 331

- **Fix: back from a game's achievements, the card changed to the first game of the list.** Seen with a card opened from the Full library on a system's tab (E's video: Aladdin's card, A on Your game stats, B, and the card showed 10-Yard Fight). Cause: while the achievements page showed, the Full library under the card was unloaded; B rebuilt it, the rebuilt library re-applied its system tab, which puts its cursor on the first game and makes that the current game, and the card follows the current game. Now a page a card was opened from (the Full library, Discover) stays loaded, hidden and untouched, while that card is anywhere in the back history, so nothing is rebuilt: the card keeps its game, and B again returns to the library on the same tile. (A first try still failed: on B the navigator updates its history a moment before it switches screens, and in that moment the library looked free to unload. The hold is now only let go once the switch has finished.) Home was never unloaded.
  - Files: `theme.qml`.

## build 330

- **Steam achievement icons in "Your game stats".** The Recent Achievements tiles (your two newest unlocks, build 295) only ever showed RetroAchievements' badges: for a Steam game the card read no unlock list at all, only the count (build 321). Now a Steam game's card reads your unlocks in that game (with their icons, from Steam's achievement list) and shows the two newest in the same tiles, each on its icon's own edge colour as RA's are. A game on both shows RetroAchievements' when it has some there, else Steam's. Read once per game per session, and again after a new unlock; nothing on the achievements pages changes. Steam's icons are scaled smoothly (RA's badges stay crisp pixels).
  - Files: `GameDetails/GameView.qml`, `RetroAchievements/SteamData.qml`.

## build 329

- **Publisher in "More section shows"**: Developer, **Publisher**, Full Genre, Main Genre, Sub Genre. Publisher works as Developer does, on the publisher field ("More from <publisher>").
- **New setting "Fallback to more section"** (Game details), with the same five choices; default **Publisher**. The choice already picked in More section shows is dimmed in its list and can't be picked (Up / Down skip it). Picking in More section shows the same thing the fallback holds moves the fallback to the next in line (Publisher, or Developer after Publisher).
- **What the More panel tries, in order** (each once, the first with games wins): More section shows; Fallback to more section; then, for a game missing fields, E's order: after Developer: Publisher, Full Genre; after Publisher: Developer, Full Genre (Publisher's own order is a choice, as Developer's mirrored); after Full / Main / Sub Genre: Developer, Publisher; last, Picked For You.
- The two rows find their saved value by name, so adding Publisher doesn't shift anyone's saved choice.
  - Files: `GameDetails/GameView.qml`, `Settings/SettingsScreen.qml`, `theme.qml`.

## build 328

- **The More page's title reads on light art.** The title top left of the Show all page ("More from …", "More … Games", "Picked For You") sits on the focused game's art; it now has the card header's soft shadow (build 326): dark under light text, light under dark text, blurred once, only while the page is open.
  - Files: `GameDetails/GameView.qml`.

## build 327

- **3D box and Miximage box art: the card's art shows around them.** Their pictures have see-through parts, but with the box art focused they sat on near-black (a fill put under the art in build 277, plus the focus frame's own dark fill, meant only for its thin gap). With Box art style set to 3D or Miximage, both are gone: the see-through parts show the art behind the card, focused or not. The focus frame is drawn hollow there (the ring, the thin dark gap and the glow outside, nothing inside). 2D box art is unchanged.
  - Files: `GameDetails/GameView.qml`, `GameDetails/CardFocus.qml`.

## build 326

- **The card's header reads on light art.** The title, the developer / genre line with its dot and stars, and the ESRB block's text sit straight on the game's own picture, so a light picture washed them out. They now have a soft drop shadow: a dark halo under light text, a light one under dark text (the Light background's), so they read on any picture. One shadow for the title group and one for the ESRB block, blurred once when they change, not every frame, and only while the header shows. Harness, card idle: about 56 to 60 fps with it, 37 to 50 without (the harness's numbers vary from run to run; no cost found).
  - Files: `GameDetails/GameView.qml`.

## build 325

- **Pill labels, as E asked after build 322.** On the card's "Details & Game stats" panel the pills are "Label: value" again (Developer, Publisher, Genre, Release, Players, Rating, ESRB, Last played, Time played), as in build 320. On the full description page's Details, each detail's label is now separate from its pill: the label on its own line, dimmed, then its value in a pill under it (one pill per developer and per publisher). Developer, Publisher, Release, Last played ("Never" too) and Time played, as before.
  - Files: `GameDetails/GameView.qml`.

## build 324

- **Unrated games use E's NR picture.** The drawn white "NR" box (build 318) is replaced by E's Not Rated badge (`assets/images/esrb/NR.png`, from E's image, cropped to the badge and sized like the other ESRB pictures, 275 x 385). Next to it, laid out as a rated game's lines: **NOT RATED** in bold (as a rating's name), "No ESRB rating available" (as the content descriptors), the thin rule under it (the same rule rated games have), then "Not available for games prior to 1994" (as the interactive elements). The same text for every unrated game (the release-year line from build 318 is gone). Unrated games' Hide setting and RP as before.
  - Files: `GameDetails/GameView.qml`, `Settings/SettingsScreen.qml` (help text), `assets/images/esrb/NR.png` (new, E's image).

## build 323

- **The card's More panel can list games by genre.** New setting **"More section shows"** (Game details): **Developer** (default: "More from <developer>", as before), **Full Genre**, **Main Genre** or **Sub Genre**. The genre choices bring back what the old "More by genre uses" setting did (removed with the old details rows in build 278): games whose genre matches the card game's first genre — Full Genre the whole entry, Main Genre the part before "/" or "," (Action in "Action / Platformer"), Sub Genre the part after (Platformer) — best rated first, titled "More <genre> Games" ("More Applications" / "More Emulators" for those). The old setting's saved value was being wiped at every start, so this is a new setting.
- **20 games at most** in the More panel and on its Show all page.
- **"Picked For You" when there's nothing to list.** A game with no other games by its developer (or none of its genre, in a genre mode) now gets "Picked For You" in that spot: up to 20 random games from your library, best rated first, apps, emulators and hidden games left out, a fresh pick for each game, as XboxOSv2 does. Coming back with B from a game opened from its Show all page returns to the same list (not a new pick).
  - Files: `GameDetails/GameView.qml`, `Settings/SettingsScreen.qml`, `theme.qml`.

## build 322

- **Detail pills show the information alone.** On the "Details & Game stats" panel and on the full description page's Details, the detail pills no longer say what they are ("Developer:", "Publisher:", "Genre:", "Release:", "Players:", "Rating:", "ESRB:" are gone); each holds just its value, white and bold. Last played and Time played keep their label, since "Never" or "3h 20m" alone wouldn't say what they are. Order, wrapping and "+N" as before.
  - Files: `GameDetails/GameView.qml`.

## build 321

- **Fix: Steam achievements didn't show in a game's "Your game stats".** Cause: the card matches a game to Steam against your Steam game list (and each game's achievement count), but it never asked Steam for that list itself. The list was only read on the achievements pages, or once for Home's Steam profile, so a game wasn't matched until you'd visited those pages since playing it, and a game whose count hadn't been read yet matched nothing. On top of that, the counts were only saved once every game in the list had been read, so a read cut short (Pegasus closed partway) saved none of them. Now:
  - Opening a game card asks for your Steam list when it's due (at most every 15 minutes, as the achievements pages do).
  - If the card's game is in your Steam list but its count isn't read yet, the card reads that one game straight away, ahead of the rest, and shows its Steam progress when it arrives.
  - Counts are saved every few games while the list is read, not only at the end.
  - Files: `GameDetails/GameView.qml`, `RetroAchievements/SteamData.qml`.

## build 320

- **"Details & Game stats":** for a game not on RetroAchievements or Steam, the card's stats panel is now headed "Details & Game stats" (was "Your game stats") and shows everything the library knows, as pills, in this order: Developer, Publisher (or one "Developer & publisher"), Genre (the first), Release, Players, Rating (the review score, as the metadata's %), ESRB (the rating's name, e.g. "Teen"; "Not rated" when there's none, left out when Unrated games is Hide), Last played ("Never" when there's no date), Time played (left out at 0). Empty fields are left out; "+N" when they overflow, as before. Games on RetroAchievements or Steam keep "Your game stats" as it was.
  - Files: `GameDetails/GameView.qml`.

## build 319

- **"Your game stats" as pills for games not on RetroAchievements or Steam.** When a game has no RetroAchievements match and no Steam match (and no Steam progress), the card's stats panel shows labelled pills instead of the Time played / Last played lines, in the Description chips' style: grey, rounded ends, label dimmed, value white and bold. In order: Developer, Publisher, Release, Players, Last played, Time played. Empty fields are left out, except Last played, which shows "Last played: Never" when there's no date. When the developer and publisher are the same, one "Developer & publisher" pill. Only the first developer is used. Time played is left out when it's 0. Release is the card's release text. The pills wrap into rows; if they overflow, the last one becomes "+N" — no pill is ever cut short (a single name too wide for the panel wraps inside its own pill instead).
- **A on that panel opens the full description on its Details panel.**
- **Full description page:** Player modes is one unlabelled pill (the players text); Details is labelled pills, one per line: one per developer and one per publisher, then Release, Last played (including "Never") and Time played. This applies to every game.
- Games matched to RetroAchievements or Steam (including Steam-only games) keep the stats panel as it was.
  - Files: `GameDetails/GameView.qml`, `GameDetails/StatPill.qml` (new).

## build 318

- **A "not rated" block for games with no ESRB rating.** When a game has no valid `x-esrb`, the ESRB spot on its card (same place and height as a rating) shows a box the theme draws itself — no image file: white, a big black "NR" with a small "NOT RATED" under it, no ESRB logo or wordmark. Next to it, a bold "NOT RATED" (styled like a rating's name), then "Released before ESRB ratings (1994)" when the game's release year is above 0 and below 1994, else "No ESRB rating on file". No interactive-elements line. The RP picture is never used as a fallback; a game whose `x-esrb` is RP keeps it.
- **New setting "Unrated games"** (Game details): **Not rated block** (default) or **Hide** (nothing in the ESRB spot, as before).
  - Files: `GameDetails/GameView.qml`, `Settings/SettingsScreen.qml`, `theme.qml`.

## build 317

- **The page behind a game card is dimmed much more**: 0.8 black over it (was 0.5), so it only just shows through in the strips above and below the card — dark, not black. The same on every page (Home, the Full library, the achievements pages, Discover); where the card falls back to a copy of Home's background, 0.85 in all (Home's own 0.25 plus 0.8), the same look. 0.8 is a choice from "significantly, not completely black", not a measurement.
  - Files: `GameDetails/GameView.qml`.

## build 316

- **Game manual: the card's buttons no longer show over it.** Cause: build 284 raised the card's button bar above the rest of the page (for its tooltips), which put it above the manual reader too — the same cause as the media viewer's bug (build 291), whose fix covered only the viewer. The bar now hides while the manual is open (the box art, panels and header already did); closing the manual brings the card back with the focus on the Manual button, as before.
- **Game manual: its help prompts are back, with every control.** Cause: the card rework didn't remove them. Since build 145 (no A / B prompts) and 153 (no Y) the theme's help bar leaves A, B and Y out on every screen, as the console does, unless a screen keeps them; the manual never kept any, so only "X View" was left (and the "LB Zoom RB" hint at the top). Now, left to right: Turn page (D-pad left / right), 5 pages (LT / RT), Zoom (LB / RB), Bookmark / Remove bookmark (A), View (X), Pages (Y), Back (B); in the page overview: Bookmarks / All pages (X), Go to page (A), Back (B). The theme's controller glyphs; the help bar can now show two glyphs on one prompt (used for the pairs). The "LB Zoom RB" hint at the top stays.
- **Game manual: the blue line is gone.** It was the reader's progress bar: how far through the manual you are, in the theme's accent colour (blue on E's), with the bookmarks as small ticks on it. The page counter top right (e.g. 10-11 / 32) stays.
  - Files: `GameDetails/GameView.qml`, `GameDetails/ManualView.qml`, `Global/ButtonHelpBar.qml`.

## build 315

- **Discover: the card goes over it, and B comes back to the same game** (E's item: B returns to the exact place on every page, Discover included). Discover used to *replace* itself with the card (a navigation "jump", on purpose: B skipped Discover and went to Home), so its card had Home under it and B landed on Home. Now the card is stacked on Discover like on every other page: Discover stays under the card, dimmed in the strips (its video paused — Discover only plays while it is the screen), and B returns to Discover on the game it was on, D-pad working at once.
- **Fix: a page kept under the card could be drawn over it.** The theme draws its pages in the order they are declared; the achievements pages and Discover come after the card's, so once they stayed under the card (build 307) they covered it (Discover showed instead of the card; the card was up, but invisible). While one of them is under the card it now goes behind it (z −1), and the theme's plain background moves to the very back (z −2) so it doesn't cover them in turn. Home and the Full library were already behind.
  - Files: `theme.qml`.

## build 314

- **Fix: the developer page's background flashed the page underneath between games** (E). Cause: the card's art is one picture; when its address changed (build 310: the focused game's fanart), the picture cleared while the new file loaded, so for a frame or more the panel was empty and the dimmed page under the card showed through. Now the next picture loads off screen first and the panel keeps the one it has until it is ready; then the new one is shown and the old one fades out over it in 200 ms, and is let go. Cheap: the loader and the panel use the same address and decode size, so the new picture is decoded once and the panel takes it from Qt's image cache; the fading copy is the picture that was just on screen (also from the cache) and only exists for those 200 ms; no blur, no extra layer kept. The same applies anywhere the card's art changes (another game's card).
  - Measured (harness, screen recorded while stepping 8 times across the developer page): before, 7 frames dropped to the page's dim level (brightness 42 against the art's 71–75), one per step; after, none.
  - Estimated: the 200 ms fade (chosen, not taken from footage; the console's page doesn't change its background).
  - Files: `GameDetails/GameView.qml`.

## build 313

- **Fix: no focus after closing a game card opened from the Full library's More options** (E: couldn't move in All games; had to press B to Home to find the cursor). Cause: the More options sheet's "Game card" closed the sheet and opened the card without handing the focus back to the grid (every other choice there does, through `focusGames()`). Until build 307 that didn't show: the Full library was destroyed when it faded out and rebuilt on the way back, and the rebuild focused the grid. Since 307 it stays loaded under the card, so on the way back its focus was still on the closed, invisible sheet. Now "Game card" gives the grid the focus first, on the same tile, then opens the card; B lands on that tile and the D-pad works at once. Checked every other way a card opens: A / X on a tile and the Manage list keep the focus where it was; Home's own sheet already put its focus back (unchanged); the achievements pages don't open game cards; Discover replaces itself with the card (as before), so B there goes to Home's tile as before.
  - Files: `ShowcaseView/AllGamesMenu.qml`.

## build 312

- **GAME DETAILS swap: the box art stays still and always lines up with PLAY.** As the console does it (E's footage, 0:49.26–0:49.36, 120 fps): the box art doesn't move; the panels after it slide right while fading out, then the other view's panels are there. Here: the panels slide right 24 px while fading out over 85 ms, then the other view's panels fade in over 30 ms, in place; same both ways. Also, the row's start is now set outright: the box art sits exactly at the page margin, in line with PLAY's left edge, every time the row goes back to the start (opening the card, each swap). Before, the details view could open with the row shifted by the margin, cutting the box art at the screen's edge. After the row scrolls right (to the description or the art grid), moving back to the box art settles it at that same margin.
  - Measured: the box art doesn't move; the fade-out takes about 85 ms; the new panels don't slide in (they show within one or two frames, about 30 ms). Estimated: the slide's distance (tracked to 18 px before the fade hid the panels; about 24 px by the frames) and its ease (OutCubic).
  - Files: `GameDetails/GameView.qml`.

## build 311

- **The star rating sits on the line like its other parts**: a "•" divider before the stars (the same dot and spacing as between developer and genre), and the stars centred on the line's capitals (half the capital height above the baseline) instead of on the text box, whose space for descenders set them off-centre. With no developer or genre, the stars sit alone under the title as before.
  - Files: `GameDetails/GameView.qml`.

## build 310

- **On the developer page, the background is the focused game's fanart**: the card's panel art switches to the fanart of the game the focus is on (else its screenshot), and follows the focus; back on the card, it is the card game's own art again. The blur and scanline settings apply as before.
  - Files: `GameDetails/GameView.qml`.

## build 309

- **More from art is the game's fanart with its logo**, in the panel's rows and on the developer page's cards: the fanart fills the square (cropped, never stretched) and the game's logo sits whole in the middle, with a tenth of the square as margin (the tiles' "fanart + logo" layout). A game with no fanart keeps build 303/304's box art in its edge colour; one with no logo shows the fanart alone. The system badge on the page's cards stays.
  - Files: `GameDetails/GameView.qml`.

## build 308

- **Show all only shows while the More from panel has the focus**, as the tiles' title bars do: it fades in when the panel is focused and out when the focus leaves (the title bars' 120 ms fade; half that on desktop, as theirs), over the rows. Unfocused, the rows run to the panel's bottom. A tap on Show all (while it shows) still opens the developer page; a tap on the unfocused panel focuses it first.
  - Files: `GameDetails/GameView.qml`.

## build 307

- **The game card is an overlay on whichever page it was opened from** (E's video: opened from the Full library, the whole screen was the game's fanart, with no Library around it). Build 299 kept only Home under the card; every other page still faded out, so its strips showed build 290's copy of Home's background. Now the page right under the card in the navigation — Home, the Full library, the achievements pages or Discover — stays drawn, untouched and taking no input, dimmed by 0.5 in the strips above and below the card. B goes back to it as it was: same scroll, same focused tile. (The Full library, achievements pages and Discover used to be unloaded when they faded out; under the card they now stay loaded until you leave the card for another page.) Opened from any other screen, the strips keep build 290's dimmed copy of Home's background.
  - Files: `theme.qml` (`cardUnder`, `cardOverPage`), `GameDetails/GameView.qml`.

## build 306

- **The game page's sound tour follows the developer page's new keys** (`tools/harness/clicktours/details.txt`): two Rights along the row (was Right, Down in the old grid), and Down / Up on the page, which now do nothing and make no sound. Theme files unchanged.
  - Files: `tools/harness/clicktours/details.txt`.

## build 305

- **The card's row slides like the console's.** Measured off E's footage (120 fps; 2:40.31 and 2:42.48, the row sliding to Your captures and back): the row moves 66 px in about 10 frames at 60 fps, 29 % of the way after the first frame and 80 % after the fourth, with a long gentle finish. Qt's `Easing.OutExpo` over 270 ms fits that to within 1 % of the distance (the visible move is over in about 170 ms). The row now uses exactly that, instead of the list's own highlight move (150 ms, a smoothed ease-in-out that starts slowly). Which panels the row keeps in view is unchanged (the current one within the page margins); only the motion changes. The focus frame already jumped straight to the next panel, as on the console (a single-frame change in the footage).
  - Not measured: our own slide on screen (the harness draws in software at about 40 fps, too coarse to time it); the result was checked by its end positions only.
  - Files: `GameDetails/GameView.qml`.

## build 304

- **The developer page in the look of Xbox's Add-ons page** (E's Kakarot screenshot and footage 2:44–2:53), titled "More from [developer]". The title sits top left; under it, one row of tall cards: the game's box art whole in a square (filled with the art's own edge colour), the system's badge in its bottom-left corner, then a darker info area with the title on two lines and a smaller line (release year, else the system; Xbox shows a price there). Focus: the accent frame around the whole card. It sits on the card's panel, over the dimmed dashboard, like the game card. Left / Right move (nothing past an end), LB / RB ten cards, LT / RT the first / last; A opens that game's card and B there comes back to the page on that game; B on the page goes back to the card on the More from panel. Pointer: moving onto a card highlights it, a tap on the highlighted card opens it; the row can also be dragged. (The Full library's tile settings no longer apply here.)
  - Measured (1080p, from the screenshot and the footage): the title in the card title's place and size but 154 px in; cards 440 px wide, 16 px apart, starting at x 154; art 440 px square from y 218; info area 181 px tall, down to y 838; info text 18 px in, title lines at about y 697 and 733, the smaller line at about y 810; badge about 8 px from the art's bottom-left corner. Moving right, the row scrolls so the focused card's right edge stays 196 px from the screen's edge, with the next card peeking in (footage 2:50–2:52). The scroll is an ease-out of about 450 ms (OutExpo; fitted to two scrolls in the footage, to about 3 %).
  - Estimated: type sizes (24 / 20 px, from letter heights); moving left, the row keeps the focused card 154 px from the left edge (the footage has no scroll back); square card corners.
  - Not built: the page's opening cross-fade in the footage (about 0.2 s out, then in).
  - Files: `GameDetails/GameView.qml`.

## build 303

- **More from [developer] on the card: the "Available add-ons" layout.** The 2×2 cover grid becomes a list of rows, as on E's Kakarot screenshot: each row a small square picture on the left, the game's title (two lines at most) and a smaller line under it — the release year, else the system's name (Xbox shows a price there). The last row runs under a near-black **Show all** bar across the panel's bottom. A on the panel, or a tap on Show all, opens the developer page. The square picture is the game's box art whole, the square filled with the art's own edge colour (no crop, no stretch).
  - Measured off the screenshot (1080p): the panel is 500 px wide (ours stays 501); pictures 94 px square, 15 px in, the first 62 px below the panel's top, one row every 116 px; the text 13 px right of the picture, title lines 34 px apart; the Show all bar 52 px tall, colour about #141414. Estimated from letter heights (about 17 px for capitals): title and "Show all" at 24 px, the smaller line at 20 px.
  - Files: `GameDetails/GameView.qml`.

## build 302

- **The Box art panel is now "Media"** and holds all of the game's media: the box art first (as before: 3D box, 2D fronts, back, spine, full box, cartridge, mix images, poster, tile, marquee, logo), then the screenshots, fanart, title screen and banner, then its videos (when this build plays them), each once. The panel shows its first four pictures (videos aren't drawn as thumbnails), the fourth with "+n" counting everything else. A opens the full-screen viewer on the first item and steps through all of them. A game with no media at all: no panel.
  - Files: `GameDetails/GameView.qml`.

## build 301

- **The two achievement tiles look like the achievement page's small badge panels.** Each 16:9 tile is filled with the badge's own edge colour — worked out by the same helper the achievement page uses (`ArtColors`, once per picture, kept for the session) — and the badge sits whole and square in the middle, as tall as the tile, with the page's short soft blend at its sides. No stretching, no fanart, no black. Until the colour is worked out, the tile shows the panel's plain tile colour.
  - Files: `GameDetails/GameView.qml`.

## build 300

- **Your game stats: "Recent Achievements" above the two achievement tiles**, in the panel's label style (as "Time played"), capitalised as on E's Kakarot screenshot. Measured off that screenshot (1920×1080 once scaled): the tile row now ends 30 px above the panel's bottom (was 15), with 16 px between the tiles (was 12) — each tile then comes out 190×107, the console's — and the label sits 12 px above the tiles. Nothing else in the panel changes.
  - Files: `GameDetails/GameView.qml`.

## build 299

- **Fix: the game card is an overlay on Home again** (E: "When game card is open the bg doesn't show properly. Sometimes shows fanart but all tiles in bg disappear"). Opened from Home, the card now sits over the live Home screen, which stays exactly as it was — same background, same tile rows, same scroll position and highlighted tile, nothing unloaded or swapped — and shows dimmed in the strips above and below the card (Kakarot footage 0:36–0:58). Home takes no input while the card is up (pointer and taps in the strips do nothing). B goes back to Home with the focus where it was.
  - Cause: when any screen other than Home was in front, the theme faded Home out (opacity 0, then hidden), so under the card there was no Home at all. Build 290 filled the strips with a copy of only Home's background picture (`homeBgArt`, Home's on-screen background layer) over the page colour: no tiles, ever. And Home's background layer is usually the highlighted game's fanart — the game you just opened — which is why the strips "sometimes" showed that game's fanart (Background art on), and other times the custom background or the plain page colour. The card's own art always stayed inside its panel.
  - Now: the theme keeps Home drawn while the card is up and Home is the screen right under it in the navigation (`cardOverHome`); the card puts 0.5 black over it — on top of Home's own look, the same 0.625 in all as build 290. The panel geometry (80 px from the top, bottom at 1000, scaled, flush to the sides), the media viewer fixes and builds 295–298 are unchanged.
  - Opened from anywhere else (Library, search, the achievements pages…), the screen under the card is not Home, so the strips keep build 290's dimmed copy of Home's background.
  - Harness: `tools/harness/clicktours/cardoverhome.txt` (the card from Home: Home in the strips takes no input; one sound per press).
  - Files: `theme.qml`, `GameDetails/GameView.qml`, `tools/harness/clicktours/cardoverhome.txt` (new).

## build 298

- **No system logo badge on the card's box art** (both views). It isn't placed anywhere else yet: E wants to see how the ESRB block sits and looks first. The ESRB block doesn't move. Tiles elsewhere (Home, Library, the developer grid) keep their badges.
  - Files: `GameDetails/GameView.qml`.

## build 297

- **Star rating next to the genre.** The card's grey developer / genre line is followed by five stars with partial fills showing the game's review score (the number the old details page showed, e.g. 8.2). Source, checked in the code: Pegasus' `game.rating`, a value from 0 to 1 — the metadata's `rating: 82%` arrives as 0.82, and the old page showed it ×10 (8.2). Stars = rating × 5, so 0.82 is 4.1 stars and 0.90 is 4.5 (four full, one half). A game with no rating (Pegasus reports 0) shows no stars at all, never a default. The stars are drawn (`GameDetails/StarRating.qml`, a Canvas), not a font glyph, in the line's colour; the unfilled part of a star is the same colour, faint. When the developer / genre line is too long, it now ends early ("…") to leave the stars their room. The ESRB block is unchanged.
  - Note: the old page multiplied a Steam game's score by another 5; Pegasus gives Steam games the same 0–1 rating, so the card treats every game the same.
  - Files: `GameDetails/GameView.qml`, `GameDetails/StarRating.qml` (new).

## build 296

- **The stats panel's heading is "Your game stats" again for every game**, RetroAchievements games included (build 293's "Achievements" heading is dropped).
  - Files: `GameDetails/GameView.qml`.

## build 295

- **Stats panel (normal view): two achievement tiles, no text.** Build 293's three-row list of recent unlocks (badge, name, time ago, and the "Recent achievements" label), whose text E saw overlapping on his Odin, is replaced by your two newest unlocks as two wide 16:9 tiles side by side along the panel's bottom, as Xbox shows them. No names, no times, no label. Each badge keeps its square shape, fitted inside its tile. A game with one unlock shows one tile and leaves the other spot empty; none: no tiles. (Same data as 293: the game's own RA list, loaded once per game per session.)
  - Files: `GameDetails/GameView.qml`.

## build 294

- **Description panel chips are never cut short** (E's Odin photo, Bugs Bunny Crazy Castle: "Platfo...", "Kemco", "Single ..."). The chips sit in one row under the text. When they all fit, all show. When not, as many whole chips as fit show, in their order (genres, publisher, developer, players), followed by a "+N" chip that counts every chip left out (the real count, worked out from the text widths). If only one whole chip fits with the "+N", that one shows with it; if none does, the "+N" alone. Chips are pills with fully rounded ends, as on Xbox. (Build 284's "each chip at most a quarter of the row" cap, which did the cutting, is gone.)
  - Files: `GameDetails/GameView.qml`.

## build 293

- **The stats panel for a RetroAchievements game**: its heading is "Achievements" (not "Your game stats"; a game with no RetroAchievements match keeps "Your game stats"), and its bottom half shows **Recent achievements**: your three newest unlocks in that game, newest first, each with its badge, name and how long ago (the hub's short form: 30d, 5h).
  - Why they were missing: the card never had the game's achievement list. It only read the RA library list (counts per game: got / of), which has no achievements in it, and the list with the unlocks (GetGameInfoAndUserProgress) was only ever loaded by the achievements page. The card now asks for it itself — once per game per session, only for a matched game while the card is up, through the same RA request queue, without touching the achievements page's own state. The progress line also takes its numbers from that list when it is in, so a matched game you haven't played yet (not in the library list) gets its 0 / N line too.
  - Harness: `tools/harness/sync.sh` also points the card's badge pictures at the fake RA server.
  - Files: `GameDetails/GameView.qml`, `tools/harness/sync.sh`.

## build 292

- **PLAY without the triangle**: the bar's PLAY button shows the word alone, centred on the button (OPEN for apps and emulators, as before). Width, height and focus look unchanged.
  - Files: `GameDetails/GameView.qml`.

## build 291

- **Fix: the card's controls showed on top of the media viewer** (E's Odin, GTA III – The Definitive Edition: a screenshot open, with the box art, PLAY, the icon buttons and GAME DETAILS drawn over it). Cause: build 284 raised the button bar above the rest of the page (z 3, so an icon button's tooltip can rise over the row), and that put it above the viewer too; the row (box art, panels) and the header were left visible under the viewer and showed through it. Now, while the viewer is open (box art, screenshots, the trailer), the bar, the middle row and the header are hidden; closing it brings them back as they were, with the focus on the tile the viewer was opened from. Moving inside the viewer is unchanged.
  - Files: `GameDetails/GameView.qml`.

## build 290

- **The game card is a panel over the dimmed dashboard** (replaces build 279's art over the whole page; Kakarot footage 0:36–0:58, both views). The card's art now fills a panel whose top edge is 80 px from the top of a 1080p screen and whose bottom edge is at 1000, flush with the left and right edges (80/1080 of the screen's height on any screen, so the Odin's 1080p matches). Behind it, showing in the two 80 px strips: Home's background as Home shows it at that moment (its art, else its custom background, over the page colour), dimmed — Home's own 0.25 dim plus 0.5 more, 0.625 black in all. The clock / battery / Wi-Fi cluster no longer shows on the game page (the dashboard header is hidden on Xbox). The card's measurements from build 284 are screen positions and all fall inside the panel (title at 92, bar bottom at 968), so they don't move. The full description and the developer grid sit inside the panel too; the screenshot viewer and the manual stay full screen.
  - Files: `GameDetails/GameView.qml`, `theme.qml` (`homeBgArt`: Home's on-screen background art).

## build 289

- **Full description: a still pointer no longer moves the focus.** With mouse hover on, the row of panels slid under a pointer that wasn't moving, which counted as hovering the panel now under it. Hover now needs the pointer to have moved (as the tiles do).
- **The game page's sound tour** (`tools/harness/clicktours/details.txt`) covers builds 286–288: the stats panel's A with no match (no sound), the developer grid (open, moves, an edge, LT / RT, a game's card and back, closing), the Box art viewer, the description's three panels (Left / Right, the ends) — and its description step now really opens the description: since the art grid has two columns, one Left from the viewer landed on another screenshot and reopened the viewer.
  - Files: `GameDetails/GameView.qml`, `tools/harness/clicktours/details.txt`.

## build 288

- **More from <developer>: every game of theirs.** A on the panel opens a page of all the developer's other games in the library — the panel's own rule (developer exactly as written, any case; the game itself left out) — titled "More from <developer>" where the card's title sits. The card's header, bar and row hide. Tiles are the Full library's tiles (its tile art, logo on tile, tiles per row and ratio; a Box Art / 3D Box choice there shows the wide tile here), with the system badge, no previews. D-pad moves (nothing past an edge, no sound), LB / RB ten rows, LT / RT the first / last game; pointer: hover highlights, a tap on the highlighted game opens it. A on a game opens that game's card; B on that card comes back to the grid, on that game (any depth). B on the grid goes back to the card on the More from panel. Local library only. The exact Xbox look of this page comes later from E's reference; the big box art still has no action.
  - Files: `GameDetails/GameView.qml`.

## build 287

- **Box art panel**: the dark tile behind each thumbnail is gone (the art itself is unchanged; the "+n" badge stays). A (or a tap on the focused panel) opens the existing full-screen viewer on the first of the game's arts; Left / Right step through all of them, B goes back to the panel.
- **Your game stats panel**: A opens the existing achievements page — RetroAchievements Progress when the game is matched, else the Steam game's Progress; a game matched to neither: nothing, and no sound. B there comes back to the card (which, as on every visit, starts on PLAY).
  - Files: `GameDetails/GameView.qml`.

## build 286

- **Full description: the Xbox layout** (A on the Description panel). The title, subtitle, ESRB block, the bar and the middle row hide; three panels of one height sit in a row, measured off E's 1920×1080 footage: Description (x 146–1311, y 120–959), Player modes (20 px on, 420 wide) and Details (20 px on, 420 wide, running off the right edge; publisher, developer, release date, last played, in place of the console's Accessibility). Headings top left. Each panel takes focus whole (accent outline and glow); Left / Right move between them (one sound; nothing at the ends) and the row slides so the focused panel shows. On Description, Up / Down scroll the text, LB / RB a page, LT / RT top / bottom. B, the mouse back button or a tap outside the panels goes back to the card on its Description panel. Pointer: moving onto a panel focuses it, as on the card's row. The dark scrim behind the old box is gone. Panels 2 and 3 were measured off blurry footage, so their sizes are approximate.
  - Files: `GameDetails/GameView.qml`.

## build 285

- **Fix for build 284: the asset check failed** (`tools/assetcheck.py`: 2 missing). Build 284's club button looked for E's icon at `assets/images/club.svg` / `club.png` before the file exists, and the check requires every asset the code names to be in the repo. The button keeps the people icon; E's club icon is wired in once its file is added. Nothing else changes.
  - Files: `GameDetails/GameView.qml`.

## build 284

- **Game card: sizes from E's side-by-side with the Xbox (Kakarot frame, 1920 × 1080); Xbox tooltips on the bar; Favorite leaves the card; Manage's labels.**
  - **Sizes** (1080p pixels, scaled to the screen), all measured on the Kakarot frame: left margin 80; title regular weight, capitals about 43 px tall starting near y 112 (54 px font), grey line under it 21 px; ESRB box x 820, y 177 to 255, text to 1313, rating name 16 px bold, descriptors and interactive 18 px (20 on Xbox; 18 keeps the usual descriptor line on one line in the theme's font); middle row y 305 to 838 (533 tall; the box art is that tall, width from its shape); Your game stats 426 wide, the add-ons spot (More from …) 501, the captures spot (Box art) 461, 17 apart; panel text 15 in from the left, heading 20 px bold, labels and values 25 px; bar y 870 to 968 (98 tall), PLAY 354 wide, icon buttons 98 square with about a 32 px icon, GAME DETAILS 259 wide, 16 apart. The Description panel (details view) takes the add-ons width (501; not measured).
  - **Tooltips** (every icon button, E's choice): the name in a black rounded box above the highlighted button, white text, a notch pointing down at its centre. It replaces the small label under the button. The bar now draws above the middle row so the tooltip shows over it.
  - **Club button**: tooltip "Go to official club"; still opens the game's Welcome page. Its icon is E's to supply (the theme doesn't draw the Xbox club glyph itself); build 284 looked for the file ahead of time, which build 285 undoes.
  - **Favorite** leaves the card (E): the bar button and the card's X shortcut are gone. Saved favorites are untouched: they are still the **Favorites** group (My games & apps › Groups, and Manage › Move to a group, where it can be ticked), and still the Guide's Favorites. The favorites **frame on tiles** is removed with its setting; the small pin on a favorite's tile name bar stays.
  - **Removed setting**: "Favorited Tile Accent" (Personalization › Favorite tile accent); its saved value is dropped once on start-up. `Global/FavoriteFrame.qml` is now unused, left in place.
  - **Manage**: "Add to Home" / "Remove from Home" now read **Pin to Home** / **Unpin from Home**, with the pin icon (`fluent/pin.svg`); "Add to a group" reads **Move to a group** (the sheet's title too). Both use the same Home pins and groups as before. The groups page ticks and unticks: it adds the game to a group without taking it out of the others (groups can share a game), so it is not a move.
  - Files: `GameDetails/GameView.qml`, `GameDetails/Button.qml`, `Global/DynamicGridItem.qml`, `Global/BoxArtGridItem.qml`, `theme.qml`, `Settings/SettingsScreen.qml`, `tools/harness/clicktours/details.txt`.

## build 283

- **Game card: the old details page is gone; GAME DETAILS toggles the two views; RA progress shows without visiting the hub first.**
  - **GAME DETAILS** swaps the middle row to the details view as before, and now swaps it back too; it reads GAME DETAILS in both views (E's choice). **MORE DETAILS** and the old full-page details panel it opened are removed, with `Global/GameInfo.qml` (only that panel used it) and the theme's one-shot "open with full details" flag (`forceFullDetails` / `gameDetailsFull`, which nothing called). B leaves the card from either view.
  - **Only on the old page, not moved** (as asked): the review score ("Rating", e.g. 8.2); the genre as one string exactly as written (the card shows the first genre in the subtitle and each genre as a chip); the players as a bare number (the card says "Single player" / "1-n players"); a release date of January 1 in full (the card shows the year alone for that day).
  - **Removed setting**: "Default to full details" (Game details › Open full details first). It only opened that page; its saved value is dropped once on start-up.
  - **RetroAchievements on Your game stats (E's Odin test: games with RA showed no RA line)**. Cause: the line is read from the RA library list (every game you have progress in), and the card only used that list when it was already loaded. Only the achievements hub (its Gaming or Awards tab, or a game's Progress) loads it, so after a fresh start the card never had it, whatever the match. Now a card for a game matched on RA asks for the list itself, once a session (the hub's own request; nothing when you aren't signed in to RA), and the line appears when it arrives. A matched game you have no progress in is not in that list, so it still shows no RA line.
  - Files: `GameDetails/GameView.qml`, `theme.qml`, `Settings/SettingsScreen.qml`, `Global/GameInfo.qml` (deleted).

## build 282

- **Fix for build 281: the repo's scope check failed** (`tools/scopecheck.py`: TOTAL 2). The full description box declared a property named `fill`, the same name as `anchors.fill` used by the boxes inside it. Renamed to `boxFill`; nothing on screen changes. Build 281 was pushed before the check was read; this restores it to 0.
  - Files: `GameDetails/GameView.qml`.

## build 281

- **Game card round 2, step 4: the middle row's panels, the art grid, the chips, the full description.**
  - **Normal view**, left to right: box art, **Your game stats** (unchanged), **More from <developer>** (the add-ons spot), **Box art** (the captures spot).
    - **More from <developer>**: up to four other games in the library whose developer is written the same (any case), their box fronts in a 2 × 2 grid. A game with no developer, or none other by them: no panel.
    - **Box art**: every box art the game has (the 3D box, each 2D front, back, spine, full box), its cartridge or disc, mix images, poster, tile, marquee and logo, four at a time in a 2 × 2 grid, the fourth with "+n" when there are more. None: no panel.
    - Both light up whole when highlighted, like the stats; A does nothing on them yet (their actions are still to be decided).
  - **Details view**, left to right: box art, trailer (only with a video), Description, the **art grid**.
    - **Art grid**: the screenshot, the fanart, the title screen and the banner, whichever the game has (a picture used twice counts once), as even 16:9 rectangles: one fills the row, two stack, three or four make the 2 × 2 grid. A (or a tap) opens one full screen in the viewer, which shows the B "Back" prompt (build 279). The trailer tile's still is the grid's first picture.
    - **Description chips**: grey chips under the text: the genres, the publisher, the developer, then the players; three show, then a "+n" chip with how many more. Chips are never highlighted on their own; the panel lights up whole.
  - **The full description**: A on the Description panel opens, over the card, a large box with the whole text and, to its right, a smaller **Player modes** box ("Single player", or "1-n players") and, under it, **Details** in place of the console's Accessibility box: Publisher, Developer, Release date and Last played, each only when the game has it.
    - **Release date**: the year alone unless Pegasus has a month and day that aren't January 1 (Pegasus turns a year-only date into January 1, so that day can't be trusted); then MM/DD/YYYY.
    - Up / Down scroll the text, LB / RB a page, LT / RT to the top / bottom; a press that can't move it makes no sound. B, a tap outside or the mouse's back button closes it; the cursor is back on the Description panel.
  - Files: `GameDetails/GameView.qml`, `tools/harness/clicktours/details.txt` (opens and closes the full description).

## build 280

- **Game card round 2, step 3: the bar's buttons in the console's spots, and Manage.**
  - Order: **PLAY**, **Favorite** (the wishlist spot, unchanged), **Achievements** (the club spot), **RetroAchievements** (the store spot), **Manual** (the share spot), **Manage** (the console's "..."), **GAME DETAILS**. Icon buttons still show their name only while highlighted.
  - **Achievements** (new, `fluent/people_community.svg`): opens the game's **Welcome** page in the achievements hub, the game's overview: its RetroAchievements one when the game is matched on RA, else its Steam one. Hidden for a game with neither (what goes there then is still open).
  - **RetroAchievements**: unchanged action (the game's RA Progress), now in the store spot.
  - **Manual**: unchanged, now in the share spot.
  - **Steam trophies** leaves the bar: it is now in Manage (E's choice), for a Steam-matched game, and opens the same Steam Progress as before.
  - **Manage** (new, `fluent/manage.svg`): the theme's More options sheet, as on Home: **Add to Home / Remove from Home** (the Home pins; when Home already has its 4 pins the row says so and A does nothing but the back sound), **Add to a group** (a page of Favorites, Go-to games, Progressing / Backlogged / Completed and your own groups, ticked where the game is; A ticks and unticks), **Steam trophies**. The sheet stays open while you tick; B steps back, then closes.
  - **Not done, not possible today**: opening Pegasus X's metadata editor for the game. No Pegasus X build gives a theme a call for that (none in `docs/PEGASUS_X.md` or anywhere the theme can see), so it is not in Manage rather than faked. It would need a Pegasus X addition (for example `Internal.settings.openGameEditor(game)`).
  - `theme.qml`: `raEntryScreen(tab)` and `steamEntryScreen(appid, tab)` take the tab to open (Progress when none is given), for the Welcome page.
  - Files: `GameDetails/GameView.qml`, `theme.qml`, `tools/harness/clicktours/details.txt` (Manage steps; GAME DETAILS is now three Rights from PLAY).

## build 279

- **Game card round 2, step 2: the Xbox card's layout, title header, ESRB block, system badge, no prompts.**
  - **Background art fills the whole page**, edge to edge: the bottom-half gradient and the solid colour under it are gone (and the HQ cover that faded the art away when the old rows scrolled, unused since build 276).
  - **Header**: the system logo (and its platform-name fallback) is gone from the top-left corner. In its place, the game's **title**, large, top left (always text, as on Xbox; the clear logo is no longer drawn on the card), with a **grey line** under it: the developer and the first genre ("Test Works  •  Sports"), whichever the game has. B still goes back; tapping the old logo no longer does.
  - **ESRB block**, level with the title: the rating's box, then its name in small bold capitals, the content descriptors, a thin rule and the interactive elements. Not selectable; the same in both views. The review score (8.2 RATING) is no longer in the header (it is still on the MORE DETAILS page).
    - **Data**: read from the game's metadata extras (`game.extra`, stock Pegasus and Pegasus X alike), in the game's entry in its `metadata.pegasus.txt`:
      - `x-esrb: M` — one of `EC`, `E`, `E10+`, `T`, `M`, `AO`, `RP` (`E10` and the full names also work: `Everyone`, `Everyone 10+`, `Teen`, `Mature 17+`, `Adults Only 18+`, `Rating Pending`, `Early Childhood`; any case)
      - `x-esrb-descriptors: Blood and Gore, Intense Violence, Strong Language` — shown as written, up to two lines
      - `x-esrb-interactive: In-Game Purchases, Users Interact` — shown as written, under the rule
    - **Art**: `assets/images/esrb/` — `EC.png`, `E.png`, `E10.png`, `T.png`, `M.png`, `AO.png`, `RP.png`. These are E's own ESRB sheet (posted in the chat) cut into its seven boxes, with nothing changed but the crop; a replacement file with the same name is picked up as is.
    - No `x-esrb`, or a value not listed: no ESRB block. A missing picture: the block's text alone.
  - **Box art badge**: the game's system badge (the theme's own, `assets/images/sysbadge`, as on the tiles) in the bottom-left corner of the box art as drawn.
  - **No prompt bar on the card** (the bottom-right Guide / Toggle Favorite pill and the Guide prompt). The full-screen viewer shows one prompt, the B glyph with "Back", in the theme's glyphs; MORE DETAILS and the manual reader keep their prompts.
  - **Sizes and spacing**, written in pixels of a 1080p screen and scaled to the screen (the Odin 2 Portal's 1920 × 1080 gets them exactly):
    - title top 180 (E's Kakarot footage: the ESRB box spans about 180 to 260; the title is level with it); title 48 px bold, up to two lines, ending 40 px before the ESRB box; grey line 22 px, 8 px under the title
    - ESRB box left 820, 80 tall (180 to 260), about 57 wide (the art's shape); its text 16 px to the right, running to 1310 (all from the footage); name 18 px bold, descriptors and interactive 17 px
    - left margin 105 (the theme's existing page margin, kept; not measured)
    - box art 430 tall, about 300 wide on a 2D box (from the first round's footage measurement); middle row 430 tall
    - panels 400 wide (Your game stats), Description 520 wide; 20 between items and inside the screenshot grid; corner radius 8 (estimates: not measured)
    - buttons 75 tall (unchanged), 10 apart (unchanged); the bar's bottom 96 up from the screen's bottom edge, the row 40 above the bar (estimates)
  - **Removed setting**: "Game Logo" (Game details › Game logo: Show / Text only / Hide). The card's header is always the text title now, so it did nothing. Its saved value is dropped once on start-up.
  - Files: `GameDetails/GameView.qml`, `GameDetails/MediaView.qml`, `theme.qml`, `Settings/SettingsScreen.qml`, `assets/images/esrb/*.png` (new), `tools/harness/clicktours/details.txt` (tap positions moved with the layout).

## build 278

- **Game card round 2, step 1: no video behind the card, no dimming or bottom fade anywhere, dead settings removed.**
  - The game card no longer plays the game's preview video behind itself; the background art stays still. (The trailer tile in the details view still opens the video full screen.) The whole preview machinery on that page is gone: the player, its start-up and fade timers, and the HQ sharpen over it.
  - **Background dimming and Bottom fade are removed theme-wide**, as E asked ("It's not needed"): no dim layer, no shadow under the header band and no fade under the button prompts on the Library, the Achievements pages (and a game's Progress), Settings and the game card (and its details page).
  - **Settings removed** (rows, defaults, help text and saved values, which are dropped once on start-up):
    1. "Grid background dimming" (shown as Personalization › My background › Background dimming)
    2. "Bottom fade" (My background › Bottom fade); the "Behind the tiles" heading went with them
    3. "Video preview" (Previews › Game details › Preview)
    4. "Game details video preview audio" (Previews › Game details › Sound)
    5. "More by Genre Display" (Game details › More by genre uses), dead since build 276
    6. "Details rows video preview" (Previews › More like this › Preview), dead since build 276
    7. "Details rows video audio" (Previews › More like this › Sound), dead since build 276
    8. "Details rows hide logo on video" (Game details › More like this › Hide logo while a preview plays), dead since build 276
  - The Watch tab on a game's achievements page took its sound from setting 4; it now follows "Media viewer video audio" (Previews › Media viewer › Sound), whose help text now says so.
  - Files: `theme.qml`, `Settings/SettingsScreen.qml`, `GameDetails/GameView.qml`, `ShowcaseView/AllGamesMenu.qml`, `RetroAchievements/AchievementsView.qml`, `RetroAchievements/RAProgressTab.qml`, `RetroAchievements/RAGameWatch.qml`.

## build 277

- **Game page: the Xbox game card. GAME DETAILS swaps the card's middle row in place.**
  - **Layout**, top to bottom: the header (the game's clear logo at header size, or its title as text when the Game logo setting is "Text only" or the game has no logo; a rating block on the right when the game has a rating), ONE middle row, the button bar. The background is as before.
  - **Normal view** (every visit starts here, PLAY highlighted): the box art, drawn as the details page draws it (same picture, same Box art style setting, aspect kept, nothing cropped or stretched), then **Your game stats**: time played (Pegasus' play time, when above zero), last played (the date, or "Never"), a RetroAchievements line with a bar (when the game is matched AND your RA library has already been loaded this session; no request is made for it), a Steam line with a bar (when the Steam button's own match has counts). A line with no data is left out.
  - **GAME DETAILS** no longer opens a page: the header, the box art and the bar stay put and the panels are replaced at once (no slide, no fade). **Details view**: the box art; a 16:9 trailer tile with a play icon, only when the game has a video (A opens it in the page's full-screen viewer, where videos play); **Description** (cut off where the panel ends, with tags under it from the game's genres and players), only when the game has a description; up to four screenshots (one fills the row's height, two stack, three or four make the 2 × 2 grid; A opens one in the viewer). The row is wider than the screen: Right scrolls it so the box art slides off to the left, Left brings it back.
  - In the details view the wide button reads **MORE DETAILS** (one string, `moreDetailsLabel` in `GameDetails/GameView.qml`) and opens, and closes, the details page GAME DETAILS used to open.
  - **Controller:** Up from the bar goes to the middle row, Down comes back. Left / Right move along the row (and inside the screenshot grid, with Up / Down). The box art, the stats and the description can be highlighted but A does nothing on them yet. B leaves the page from either view and from the row; in the viewer it closes the viewer and returns to the tile.
  - **Touch / mouse:** a tap on a tile is A on it, as on the bar (trailer and screenshots open; a second tap in the viewer closes it). A tap on a bar button works whichever part had focus.
  - The focus look on the row is the bar's (dark line, bright accent ring, the Tile Halo glow), from the new `GameDetails/CardFocus.qml`. One sound per press, none where a press does nothing.
  - Also fixed on the way: a game with no clear logo showed no title at all on this page (the check compared a url with ""); it now shows its title as text.
  - Reopening the page also shuts the details page if it was left open (unless "Default to full details" is on).
  - Files: `GameDetails/GameView.qml`, `GameDetails/CardFocus.qml` (new), `tools/harness/clicktours/details.txt`. The bar's buttons, order, icons, labels, halo and actions are unchanged (each button now also takes focus back to the bar when tapped).

## build 276

- **Game page, step 1 of the Xbox game card: the page ends at the button bar.** Two things are removed, as decided for the card (the card itself is the next build).
  - **The page's own top bar is gone**: the Home / Discover / Settings buttons in the middle of the header, their labels, Up from the bar and LB / RB jumping to them. The system logo (top left, tap to go back) and the clock / battery / wifi cluster stay.
  - **The rows under the bar are gone**: Media, "More games by …" / "Picked For You", and "More … Games", with the three game lists and the timer that filled them (they scanned the library on every game change).
  - On the bar, Up, Down, LB and RB now do nothing and make no sound. Left / Right, A, B, X (favorite), Start (Settings) and touch are unchanged.
  - Not removed, only unused for now: the full-screen media viewer (the card's details view opens it again in the next build), and the settings that fed the removed rows (the Media row's picture types, "More by genre" display, the "Details rows" preview settings).
  - Files: `GameDetails/GameView.qml`, and the harness tour `tools/harness/clicktours/details.txt` (its top-bar steps removed).

## build 275

- **Game page button bar: the Xbox focus halo on the highlighted button.** Only the button under the cursor has it; resting buttons are the plain dark plates of build 274. From the plate outward: a thin dark line hugging the plate, a bright ring about 3 px thick in a lighter tint of the accent colour, then a soft accent glow. The plate keeps its solid accent fill and white icon or text, and the corners follow the plate's small radius, on the wide buttons and the square ones alike, in Dark and in Light.
  - The glow is the theme's own Tile Halo (`Global/AccentHalo.qml`), so it uses the accent colour, fades in over 180 ms as that component does everywhere else (no new animation was written), and is hidden when Settings › Tiles › Frame glow is off. The dark line and the ring show either way.
  - One file: `GameDetails/Button.qml`. No change to actions, order, icons, labels or layout.
- **Future idea, not built:** the pin control on this bar (today the Favorite button, with the pin icon) is to become the icon Xbox uses and to work differently, for example pinning the game to Home. The behaviour is not decided; no code or icon changed for it.

## build 274

- **Game page: the button row is now an Xbox-style button bar (first pass).**
  - Order: a wide **PLAY** (OPEN for Android apps and emulators; it does what Play game / Open did), then the icon buttons **Favorite**, **RetroAchievements**, **Steam trophies**, **Manual**, then a wide **GAME DETAILS**, which opens the details page exactly as the old Details button did.
  - An icon button's name shows under it only while that button is highlighted ("Add favorite" / "Unfavorite", "RetroAchievements", "Steam trophies", "Manual"). Each icon button does what it did and shows only when it did: Manual with a manual, RetroAchievements and Steam when the game has them.
  - The on-screen Back button is gone. B backs out as before.
  - The look: plates with a small corner radius instead of pills. The highlighted one is the accent colour as before; the others are a dark see-through plate with a white icon or text, in Dark and in Light.
  - Left / Right, wrap-around, skipping hidden buttons, tap and click are the same code as before. No new pages, cards, transitions or animations (the label has none).
  - Files: `GameDetails/GameView.qml` (the button list only), `GameDetails/Button.qml` (used only by this row), and the harness tour `tools/harness/clicktours/details.txt` (its two tap positions moved with the buttons).

## build 273

- **My games & apps, left rail: only one row is lit while the rail has focus.** Moving the cursor down from Full library onto Manage or Settings left the grey current-page plate and its accent edge on Full library, next to the accent plate on the cursor's row, so two rows looked focused. Root cause: Manage and Settings do not open their page on highlight, so the page marker stays on the row above while the cursor moves on, and the marker was drawn whether or not the rail had focus. The marker now shows only while focus is away from the rail (in the grid, list or tools); on the rail, the cursor's row alone is highlighted. One styling condition in `ShowcaseView/AllGamesMenu.qml`; rail navigation, pages, touch, colours and sizes are untouched.

## build 272

- **System badges: the lettering is lighter (Montserrat SemiBold, weight 600, instead of ExtraBold 800).** `tools/make_textbadges.py` still measures text size and plate width at weight 800, so every one of the 140 badges keeps its exact width and height; only the drawn letters changed. Labels, plate, opacity, spacing and QML are untouched. This run printed `140 badges, pixel digest 349b76a50eb6e396dfdb75eff7be0dae40ca786aee1f6f15a240ba00a47003bd`, the expected value.

## build 271

- **System badges are now text only: every badge is the system's name, no logos.** All 140 files in `assets/images/sysbadge/` (the 139 system badges and `switch2.png`) are rewritten; same filenames and paths, nothing added, removed or renamed.
  - The look: white Montserrat ExtraBold capitals on a black plate at 55%, corner radius 22, a faint 3 px white edge. Every badge is 160 px tall and 200 to 384 px wide (the plate hugs the text), one or two lines.
  - `tools/make_textbadges.py` (supplied by the user, saved as written) makes them from a name table inside the script. The font is not in the repo; the script's header says where it comes from and its checksum. This run printed `140 badges, pixel digest 807728db7ef3dc6c6240ec276a32be3e6c44205e3402ebecaf1c2d0d2ab7b128`, the expected value.
  - `tools/make_sysbadges.py` gets one comment line saying it is superseded; nothing else in it changed.
  - No QML change: `Global/SystemBadge.qml` sizes a badge by height and takes the width from the file's shape, and these shapes stay inside the range the logo badges used.

## build 270

- **System badge `neogeo`: a wide badge with the real NEO GEO wordmark.** It is 384×160 like the other wide badges (it was a compact 200×160 with the name in the bold face), so the wordmark from the logo has room to read, and it matches `neogeocd`. Recipe replaced as supplied in `tools/make_sysbadges.py`; only `neogeo.png` changed, same filename and path.

## build 269

- **System badges: six recipe fixes after the batch 2 check.** Recipes replaced as supplied in `tools/make_sysbadges.py`; 7 badge files changed, everything else is byte-identical.
  - `nes`: the small registered-mark sign inside the oval is dropped.
  - `neogeo`: the name in the bold face (NEO GEO); the logo's letters ran together at badge size.
  - `saturn` (and its identical aliases `saturn2`, `saturnjp`): the dotted hairline across the planet is closed.
  - `n64`: the mark is cut by darkness instead of colour, so the hairline edges inside the shape are gone.
  - `atomiswave`: the mark comes from the whole logo instead of its left edge.
  - `gba`: the recipe now allows 2 px of thickening, but the script's thin-line test stops after 1 px as before, so `gba.png` did not change.

## build 268

- **System badges, batch 2 (the last): every remaining badge is now in the white-on-black plate style.** 92 badge files changed: the 91 that were still in the old style, plus `atarixe`, which becomes plain text (ATARI XE SYSTEM) like the other name badges. The other 47 batch 1 badges and `switch2.png` are byte-identical.
  - `tools/make_sysbadges.py`: 91 new `BATCH` recipes (supplied by the user, entered as written), so every badge except `switch2` is now in `BATCH`. `logo_mask()` can take a mark from one of the theme's own SVG glyphs (`src='svg:<file>'`, used by `cat_emulator` and `cat_game`), always through the built-in rasteriser so every machine gets the same pixels. The old-style code path is left in place, unused.
  - Name badges in this batch: `cave` / `cave-alt` (CAVE), `genesis` (GENESIS), `pcengine` (PC ENGINE), `scummvm` / `scummvm-alt` (SCUMMVM), `atarixe` (ATARI XE SYSTEM).
  - Aliases are identical files: `androidapps` = `android`, `dreamcast2` = `dreamcast`, `gc-alt` = `gc`, `saturn2` = `saturnjp` = `saturn`, `sg1000` = `sg-1000`, `turbografx16` = `turbografx16_1` = `tg16`, `vita` = `psvita`.
  - No logo, SVG, QML, layout or settings change. Canvas sizes are the same 200×160 and 384×160, so `Global/SystemBadge.qml` shows them at the size it always did.

## build 267

- **System badges, batch 1: five fixes from the badge-by-badge check.** Only these five files and `tools/make_sysbadges.py` changed.
  - `sega32xalt` is now the same file as `sega32x` (same system); the spaced GENESIS bar is gone.
  - `ngpc`: COLOR is set tight instead of letter-spaced, and the NEOGEO POCKET mark now fills the badge's full width (336 px, was 259) with its strokes thickened by a pixel. The three small rays over the P figure are left out so the mark can be that wide.
  - `nec turbografx-cd`: the TurboGrafx wordmark of the TurboGrafx family (from `logospng/turbografxcd.png`, without its roundel) in white, then CD in the bold face, as tall as the wordmark.
  - `atari800`: the Fuji over 800, the same layout, sizes and canvas as 2600 / 5200 / 7800. Its own logo is only 141×20, so the Fuji is the family's, from `logospng/atari2600.png`.
  - `zxspectrum`: ZX SPECTRUM is larger and set tighter; its stems are 7 px. The Sinclair mark is unchanged.

## build 266

- **System badges, batch 1 of the move to one style: 48 badges redrawn as a white mark on a black plate.**
  - The style is the plate of the Switch 2 badge: black, corner radius 22, a 3 px inner stroke of white at 14%, no gradient or gloss. Compact badges are 200×160 and wide ones 384×160, exactly twice the old files, so `Global/SystemBadge.qml` (which sizes a badge by height and takes the width from the file's shape) shows them at the size it always did. It was not changed.
  - `tools/make_sysbadges.py` now writes only the names in its `BATCH` table, in the new style; the other 92 badge files are not opened or written. The old builder stays in the file as `main_old()` until the remaining badges move over.
  - Every mark is taken from the system's own logo in `assets/images/logospng/` by a rule (everything opaque, the light part, the coloured part, a hue), cut to the part that names the system, made white and scaled once. Nothing is drawn by hand. Taglines and small print are cut away ("Play System", "Fantasy Console", "Nintendo", "TIGER", "HARTUNG", "Microsoft", "Entertainment System", "NEC", "Mattel Electronics", "PlayStation 2", "PlayStation Portable", the sideways SEGA and GENESIS).
  - Text set by the script in Segoe Pro Display Bold: 2600 / 5200 / 7800 under the Atari Fuji, I / II / III after CAPCOM, COLOR under NEOGEO POCKET, ZX SPECTRUM under the Sinclair mark.
  - Where the logo could not be made one colour and still read, the badge is the system's name in the same face: `atari800` (ATARI 800), `megadrive` (MEGA DRIVE), `model2` (MODEL 2), `model3` (MODEL 3), `vectrex` (VECTREX), `nec turbografx-cd` (TURBOGRAFX-CD).
  - Aliases are identical files: `cps1-alt` = `cps1`, `cps2-alt` = `cps2`, `cps3-alt` = `cps3`, `pc98-alt` = `pc98`, and `switch` = `switch-alt` = `switch-alt2` (the whole Joy-Con icon, no longer clipped). `switch2.png` is untouched.

## build 265

- **Switch 2: its own logo and badge files; build 263's text "2" is gone.**
  - `assets/images/logospng/switch2.png` (640×141) and `assets/images/sysbadge/switch2.png` (200×160, the 2x size the badges are moving to), made by `tools/make_switch2.py` from the Switch logo already in the repo and Montserrat Bold (the font is not in the repo). A collection whose short name is `switch2` picks them up by name, as every system does: no mapping was needed. The badge is drawn at the same height as the other badges.
  - Build 263's fallback is reverted in full: `Global/SystemMark.qml` is deleted, and `systemArtName()` / `systemMark()` and the lines that used them are out of `theme.qml`, the badge, the tiles, Full library, Home, Discover, the details page and library search. Those files are as they were before build 263.
  - The original Switch logo and badge, and all other artwork, are untouched.

## build 264

- **Keyboard: the caret starts after the text that is already there.**
  - Cause: the theme's keyboard keeps its own insertion point (`caret` in `Global/VirtualKeyboard.qml`), which started at 0 and was never moved when the keyboard opened on a field that already had text. Typing went in at the front ("ab" + c gave "cab").
  - Fix, in the keyboard itself, so every place that uses it gets it: the caret goes to the end of the text when the keyboard is built and whenever it takes focus. An empty field starts at 0, as before. Layout, keys, look, controls and sounds are untouched.
  - Covers: Settings (every text setting, the hex code for a custom accent, and Search settings), Full library (search, and naming or renaming a group), library search, Achievements › Gaming search, a game's Progress search, and the RetroAchievements match picker's search.

## build 263

- **Switch 2: Switch's logo and badge, with a "2" beside them.** No new artwork and no image changed.
  - A collection whose short name is `switch2` (any case) has no logo or badge file of its own. It now shows the existing Switch logo (`assets/images/logospng/switch.png`) and badge (`assets/images/sysbadge/switch.png`) with a "2" drawn next to each as text: white and bold like the wordmark, sized from the logo's or badge's painted height, standing on the wordmark's baseline (beside a badge: centred, with a soft dark edge since it lies over artwork).
  - Everywhere the logo or badge is shown: the system's tab title in Full library, tile badges in All games and on Home, the details page, Discover, a system tile on Home, and the logo on a search result.
  - `Global/SystemMark.qml` (new) draws the digit; `theme.qml` `systemArtName()` says whose artwork a short name uses and `systemMark()` what goes beside it. Both answer nothing for every other system, so Switch and all the rest are exactly as they were. A switch2 collection given a logo of its own in Pegasus shows that logo, with no "2" added.
  - Not covered: there is no Switch 2 background image or year/maker entry (none was asked for).

## build 262

- **Friend pop-ups: the Xbox data is no longer reloaded every 30 seconds for nothing.**
  - Cause: while friend sign-in pop-ups are on, their 30-second check calls `reload()` on the Steam and Xbox data, to pick up a key or a sign-in typed in Settings. Steam's `reload()` does nothing unless its key or profile changed. Xbox's re-read and re-parsed the whole saved title history every time and handed it out as new, so the Gaming page, the Gamerscore leaderboard and the profile rebuilt from it every 30 seconds, changed or not (on the Gaming page the list was rebuilt under you).
  - Fix: `XboxData.reloadIfChanged()`. It compares what is saved now (the sign-in method, the key and client ID, and the saved sign-in, profile and title history, as raw text, unparsed) with what the last reload read, and reloads only when something differs. The pop-ups' check calls that. `reload()` itself, and everything else that calls it, is unchanged.
  - Pop-ups are otherwise untouched: timing, which ones show, sounds and looks.

## build 261

- **Settings › Guide Menu: the new Guide or the old App drawer.** For comparing the two. In Settings › Devices & connections › Apps & App drawer, under "App drawer blur". Saved like every other theme setting.
  - **XBSX(default):** build 260's Guide frame, with one change: the category strip (All, Favorites, Games, Emulators, System, Other) that build 260 put in Home's first row is gone. Home lists every app, and Up stops at Home's first row. Everything else in the frame is as it was.
  - **App drawer:** the drawer exactly as it was in build 259: the category strip as its top bar, LB / RB changing category, its size, icons and contents, and its Hidden tile at the foot. It is build 259's file, kept whole as `Global/AppDrawerClassic.qml` (identical apart from a four-line note at the top), so it cannot drift from what it was.
  - Changing the setting rebuilds the panel (it is closed at that moment). Dimming, the open and close sounds, the slide and the focus coming back are the same code for both. Hidden apps, favorites, categories and launching are untouched: both panels read the same saved lists.
  - Full library › Manage › Hidden apps is there in both modes.
  - `theme.qml`: what the panel asks for (launch an app, go Home, Search ...) moved from handlers on the one AppDrawer to a Connections that serves whichever of the two is loaded. Same code, same order.
  - Harness: `clicktours/appdrawer.txt` (the old drawer), `clicktours/guideswitch.txt` (switching both ways in Settings); `clicktours/guide.txt` updated for the missing strip.

## build 260

- **The Guide frame, first pass.** The App drawer becomes the Guide's frame; what it held is the Home tab.
  - **Frame:** the floating panel is now about 28% of the screen's width (it was a fixed size, 31% at 16:9), with the same gaps at the left, top and bottom, the same dimming and the same slide.
  - **Tabs:** five along the top, with icons the theme already had: Profile & system, Home (the Xbox logo), People, Parties & chats, Game activity. The active one is lit with the accent under it, and its name is the heading under the bar.
  - **LB / RB** change Guide tab from anywhere in the panel (they wrap), only while the Guide is open; the page underneath never sees them. A tab can also be tapped. The Guide always opens on Home.
  - **Home** is the drawer as it was: the category strip (All, Favorites, Games ...), Home and My games & apps, the app list with More options and its Hide panel, and the tiles along the foot. One difference in how you reach things: the category strip used to be the top bar and moved with LB / RB; it is now Home's first row, reached with Up and changed with Left / Right (or a tap).
  - **The other four tabs** are empty: a heading and nothing else. D-pad and A do nothing there; LB / RB and B work.
  - **B** closes the Guide and gives focus back to where it was opened from, as before.
  - **Hidden apps moved to Full library › Manage.** The Guide's Hidden tile (which showed a Hidden category) is gone from the foot of the panel. Manage has a new "Hidden apps" panel next to "Hidden games": the apps hidden from the Guide, with A to unhide. It reads and writes the same saved list through the same function as the Guide's Hide panel, so nothing stored changes, and hiding is still More options › Hide in the Guide.
  - Light and Dark follow the shared menu palette, as the drawer did. No new setting, no new button hints.
  - Harness: `tools/harness/clicktours/guide.txt` (one sound per press and tap in the Guide).

## build 259

- **Full library: two taps that did the wrong thing.** Taps only; keys, sounds and the sort itself are as they were.
  - **The sort box and its menu.** The menu opens over the sort box, and a tap reaches every tap handler under it. A tap on the menu's first row picked that sort and then, from the box underneath, opened the menu again (two accepts). The box now ignores taps while the menu is open. The other way round is closed off too: the tap that opens the menu can't pick from it (its rows answer from the next turn on), so opening never changes the order.
  - **The rail.** A tapped rail entry moved the rail's cursor and then ran "A", which acts on wherever the focus is: with the focus on the toolbar it opened Sort, and in the games it did nothing. A tap now runs the entry that was tapped (the same thing A does on the rail), wherever the focus was. If the sort menu is open it closes quietly, so the tap still plays one sound.
  - Harness: `tools/harness/clicktours/librarytaps.txt` taps the sort box, two menu rows and four rail entries from the toolbar, the games and with the menu open; `tools/harness/statecheck.py` checks what each tap did (menu open or not, sort order, rail page) and `clickrun.sh` counts its sounds.

## build 258

- **One sound per press, everywhere.** Build 257 fixed the first visit to Social and Gaming; this is the same fix across the theme, plus every place found where one press or tap played two sounds. Only sound triggers changed.
  - **Sounds the page played by itself** (no press behind them):
    - Awards: the grid clicked from its current row, which the page moves too. Changing the filter after moving in the grid clicked twice (the filter's click, and the grid going back to its first tile); the same handler would click when the awards arrived on a first visit. The click is now played where a key or a tap moves the tile.
    - Home's top bar and the details page's top bar: the buttons clicked whenever they took focus, and code hands focus back to them (closing search with B played back and a click). The click is now played where a press moves onto a button: Left / Right, LB / RB, Up from the rows, hover.
    - A friend's unlock: the game's page opens the achievement itself once its list has arrived, and played a second accept about half a second after yours. That one is now silent.
  - **One press, two sounds:**
    - Home's top bar: LB / RB played the click twice (the key and the button taking focus).
    - Library search: Enter / Start / Y and a picked suggestion played accept twice; LB / RB letter jumps played the toggle and a click; A on a result played accept twice; a tapped result played a click and two accepts.
    - Achievements: A on Welcome's Gaming, Awards and Search buttons played accept and the tab's click (Search: a second accept as well); Settings played accept twice; B from Awards played the click and back. Gaming's "set this up" row and a game's Launch button played accept twice.
    - Full library: X (Game card), the rail's Settings, Manage's list, More options › Game card, the Discover button and "Surprise me" played accept twice.
    - Home's More options: Game card played accept twice; Pin, Remove from Jump back in and Remove from Home played the toggle and back; the Xbox and Better xCloud apps played back and accept.
    - Multi-disc games: choosing a disc played accept twice. The Guide's quick menu › Launch played accept twice.
  - **Taps:** with mouse hover off, a tap "enters" a button as it presses it, and that played a click before the tap's own sound: Home's top bar buttons, the details page's top bar and action buttons, Settings' categories and tiles. A tap on the selected tile in a row or the library played a click and then the launch's accept. A tap now plays its own sound only. Hover still clicks once.
  - **Mouse hover:** a tile in a Home or details row clicked twice when the pointer came onto it (the tile and its row); once now.
  - Left as they are: the Guide's two notes when it opens and closes (deliberate, theme.qml), and the back sound when a launch fails.
  - `tools/navclick.py` now checks the whole theme for a sound played from a change handler (10 before this build, 0 now). `tools/harness/clickrun.sh` counts the sounds each key, tap and click really plays, over the tours in `tools/harness/clicktours/`. Neither is in the GitHub checks.

## build 257

- **Achievements page: the first visit to Social and to Gaming played the navigation click twice.**
  - Cause: the lists in both tabs played the click whenever their current row changed, and code changes the row too. On the first visit the tab starts reading its data; when the feed or the games arrived a moment later the list went from no row to row 0 while the tab had focus, and that played a second click (Social: once per feed that arrived; Gaming: when the games list was rebuilt). Later visits already had the data, so the row didn't change.
  - Fix: the click is now played where a key or a tap moves the row (Social's `setCursor()` and row taps; Gaming's Up/Down and card taps), and no longer from the lists' `currentIndex`. A row change made by code (data arriving, a refresh, a restore, a filter) is silent.
  - Moving in the lists still clicks once per move. No other sound changed.
  - `tools/navclick.py`: fails if either tab plays the click from a change handler again (not added to the GitHub checks).

## build 256

- **Play with streaming: a Steam or Xbox game that isn't in your library.**
  - The single achievement view's main action read "Not in your library"
    on a Steam or Xbox game with no copy of yours. It now reads "Play with
    streaming" when this device has a streaming app Pegasus imported, and
    A opens a small pop-up of the ones it has (RAStreamMenu). A on a row
    launches; B closes, back on the same row. No such app: the old text
    and behaviour.
  - Better xCloud (com.redphx.betterxc, also found by its name as before):
    for an Xbox game that Xbox Cloud Gaming has, "Better xCloud: play
    <title>", which opens bxc://play/<product id> (the path is a community
    setup's, not documented). Qt reports whether an app took the link; none
    did: the app is launched. Any other game: "Open Better xCloud" with
    "Find <title> there".
  - The Xbox app and GeForce NOW (com.nvidia.geforcenow,
    com.nvidia.tegrazone3): "Open the Xbox app" / "Open GeForce NOW" with
    "Find <title> there". Neither has a link known to open one game.
  - Xbox Cloud Gaming is checked only when the pop-up opens on an Xbox game
    with Better xCloud there: the title's product id (the catalog lookup the
    theme already makes, kept with its art) and Game Pass' public list of
    cloud games (catalog.gamepass.com sigls, kept a day). Not listed, or
    either read failed: Better xCloud is offered as the app. A Steam game:
    every row is the app (GeForce NOW first).
  - What is offered and what a row opens is apart from QML
    (RetroAchievements/streamplan.js), tested by
    tools/harness/test_streamplan.js, which the checks now run. The log has
    "[stream] <service> <game|app> <title>" and any fallback. No prompts,
    toasts or settings; playCloud and the Game Pass tile are as they were
    (betterXcloudEntry also knows the package now). Plain Qt.
  - Harness: CLOUDAPPS takes a list (xbox,bxc,gfn); fake_xbox answers the
    cloud list (FAKE_XBOX_NOCLOUD, FAKE_XBOX_CLOUDFAIL) and gives each
    fixture title its own product id.

## build 255

- **A friend's profile is a full page in their colour, with tabs.**
  - The small grey pop-up (RAPlayerCard, builds 248-254) is now a page over
    the whole screen, after the console's friend profile: washed in the
    person's colour, with Welcome, Social and Gaming tabs. It opens from
    the same places (Social's Friends and Playing now, the Gamerscore
    leaderboard, a game's Social tab) and B returns to the same row.
  - Colour: Xbox's own (preferredColor, when the friends list carries it,
    or the account read gives a colour), else one taken from their picture
    (ArtColors, as Social's band), else your accent. A dark wash in dark
    mode, a light one in light mode; the tabs sit on the colour's dark
    shade in both. No picture is blurred or stretched; the avatar is never
    drawn larger than it is.
  - Welcome: picture with an online dot, Friend / Favorite, name, real
    name, what they're doing, bio, location, the service's numbers, and on
    the right the game they're in (A opens its Progress page). RA:
    Hardcore points, Softcore points (apart), site rank, member since, the
    motto. Xbox: Gamerscore, following and followers when the friends list
    has them, reputation. Steam: real name and country when their profile
    shows them (kept from the answer already read). Nothing sends or
    changes anything.
  - Social: Recent achievements, newest first, with art; A opens the
    single achievement view with "<friend> unlocked this". Gaming:
    Recently played with art; RA's games with progress; Xbox's from their
    presence, with your own list's art, and their Gamerscore beside yours
    where "Find friends who play" already has them; Steam has one line.
    A tab with nothing to list says so in one line.
  - Keys: LB / RB switch tabs; Down from the tab row goes into the tab, Up
    from its first row goes back; A opens a row; B from what it opened
    returns to the same tab and row. The page shows no button prompts (the
    chevrons and "A Open" of build 248 are gone).
  - Xbox: the friends list is read for more of what it already carries
    (real name, reputation, colour, and "detail": bio, location, follower
    counts), and says once in the log what came filled. One new request,
    account/<xuid>, only for a friend whose entry came without "detail":
    once when their profile opens, kept a day ("Xbox: accounts"), not
    asked with no OpenXBL key or signed out, counted in the hour's
    requests. A failed read or an empty field: the field is not shown. The
    PreferredColor setting is used only when it is a colour, not the
    address of a colour file (that file is not fetched).
  - Harness: fake_xbox has a friend who comes whole, account/<xuid>
    answers (a colour file's address, a hex colour, a failed read, a
    private one) and FAKE_XBOX_ACCOUNTFAIL.

## build 254

- **Discord server widgets in Social (read-only).**
  - Social's rail has a "Discord" view after Live on Twitch, once a server
    is set. For each server: its name and how many are online, its voice
    channels, and who is online (picture, name, a dot for online / idle /
    do not disturb, the game under the name). A look only: no chat,
    history, friends list or joining voice.
  - Data: the public widget alone, GET
    discord.com/api/guilds/<id>/widget.json. No token, bot, sign-in or
    scraping; it answers only where the server's admin turned Server Widget
    on. The count is presence_count; when fewer are listed than are online
    a line says so ("Showing 100 of 13,755 online"). Voice channels are in
    position order; a member is named under a channel only when their
    channel_id is that channel's, never guessed.
  - Settings › Account › Discord › Server widgets: up to 5 server IDs,
    comma separated, digits only. The row says how many are set and which
    entries were ignored. The webhook settings are as they were, and the
    webhook is not used for this.
  - Requests: one per server when the view first shows, then at most every
    five minutes while it is shown; none while it is hidden or with no
    server set; a second apart. The last good answer stays through a
    failed read. A 429 waits Discord's retry_after and asks once more. X
    (and More options › Refresh) asks again for a server whose last read
    failed. Logged: "[discord] widget <n of N> -> <status>".
  - One line in place of a server's people: Loading…, "This server's
    widget is off." (403, code 50004), "Discord doesn't know this server
    ID." (404, code 10004), "Nobody is online right now.", "Discord didn't
    answer: X tries again".
  - A on a server's header opens its invite link when it has one ("Open in
    Discord" is shown then); the system picks the Discord app or the
    browser. A on a channel, a person or a line does nothing. Up / Down,
    Left, Up at the top and B are Social's.
  - What an answer means is apart from QML
    (RetroAchievements/discordwidget.js), tested by
    tools/harness/test_discordwidget.js, which the checks now run.
    fake_discord.py answers widgets beside its webhook.

## build 253

- **Twitch streams: the Twitch app first, the browser when no app takes the link.**
  - One helper, theme.qml openTwitchStream(login, webUrl), now opens every
    Twitch stream: Social's Live on Twitch rows (RASocialTab.openPlayer)
    and the stream cards in a game's Watch (RAGameWatch.openViewer). Both
    used to hand the twitch.tv web link to the system, which chose the app
    or the browser by its own link settings.
  - On Android the Twitch app's own link goes first
    (twitch://stream/<login>). Qt hands it to Android as a view intent and
    reports whether an app took it. That is the result of the hand-over,
    not a check that the app is installed: taken means an app answered the
    link, not taken normally means the Twitch app isn't there, and then the
    stream's web page is opened. Off Android the web page is opened, as
    before. The log has "[twitch] app <login>" or "[twitch] no app:
    browser <login>" ("[twitch] browser <login>" off Android).
  - The login is the channel's login name (Helix user_login, which
    TwitchData already kept), lower case and encoded, never the display
    name. No new request, prompt, toast or setting; plain Qt, the same on
    stock Pegasus.
  - The order of links is a small function apart from QML
    (RetroAchievements/twitchlink.js twitchOpenPlan), tested by
    tools/harness/test_twitchlink.js, which the checks now run.

## build 252

- **Welcome: the linked-profile logos, evened out.**
  - RetroAchievements' logo is drawn lower: vpx(21) high (about vpx(38)
    wide) in place of vpx(26) (about vpx(47) wide). At the round logos'
    height its 1.8:1 lettermark covered twice their area. It is sized by
    its shape (the height of a square logo over the root of its width to
    height, never under four fifths), whole and in its own proportions,
    scaled down from the file. Steam, Xbox, Twitch and Discord stay
    vpx(26).
  - The logos sit further apart: vpx(24) between them, from vpx(14). The
    row starts where it did and is about vpx(31) longer with all five.
  - In RAWelcomeTab only: SourceLogo, the logo files and every other place
    they are drawn are as they were.

## build 251

- **Gamerscore leaderboard: no button prompts; bumpers skip, triggers jump.**
  - The board shows no prompts of its own any more: A Profile, LB Top and
    RB You are gone (build 250's lines in AchievementsView, deleted; the
    board reports the page's state for no prompts). The theme-wide Guide
    prompt stays.
  - Nothing jumps to your row any more (your row is still the one focused
    when the board opens).
  - LB skips 10 rows up and RB 10 rows down, stopping at the first / last
    row; holding repeats. LT goes to the top of the list, RT to the bottom
    (the unranked rows included). None of the four switches tabs from the
    board; from the rail LB / RB still do. This is the theme's standard
    for long lists from here on (bumpers skip 10, triggers top / bottom);
    no other list is changed in this build.
  - The focused row is still kept in sight when the header folds or
    unfolds after a jump.

## build 250

- **An Xbox Gamerscore leaderboard, in Gaming.**
  - With the Xbox source chip picked, the rail's Leaderboards is "Gamerscore
    leaderboard": you and your Xbox friends, highest Gamerscore first
    (RAGamerscoreBoard, new). With All, RetroAchievements or Steam,
    Leaderboards is as it was. With Xbox picked but not set up, the rail
    has Achievements only (the list keeps its how-to).
  - All-time Gamerscore: the console's board is monthly, and OpenXBL has no
    monthly number. Equal scores share a rank (1, 1, 3). A hidden or 0
    Gamerscore has no rank: listed last, with a dash. Your row is in the
    accent and focused when the board opens. The heading says "All-time
    Gamerscore", "You're #N of M" and how far the nearest higher score is.
  - Rows look, focus and scroll as a leaderboard's top 100 does
    (RALeaderboardPanel, untouched); LB the top, RB your row.
  - A on a friend opens their build 248 profile: a second RAPlayerCard, in
    the Gaming tab (the card itself is unchanged). Its rows open as on
    Social; B from the achievement or game comes back to the profile, and
    B again to the same row of the board. AchievementsView.friendBack has
    one more origin, "board", which returns to Gaming; Social's routes are
    as they were. A on your own row does nothing.
  - No new request: the board reads xboxData.friends (loadFriends, kept 5
    minutes, shared with Social and the sign-in pop-ups) and a profile
    reads the activity feed as Social does (loadActivity, kept 5 minutes).
  - One line in place of the list: no OpenXBL key ("Add an OpenXBL key in
    Settings to see your friends' Gamerscore"), loading, a failed read
    (Xbox's own note), no friends.
  - Harness: fake_xbox FAKE_XBOX_BOARD (ties, hidden scores, enough to
    scroll), FAKE_XBOX_NOFRIENDS, FAKE_XBOX_FRIENDSFAIL.

## build 249

- **Toasts stay up long enough to read (timing only).**
  - The hold now starts when the toast is fully open with its words in.
    It ran from the moment the toast started, so the 1.7 s way in came out
    of its six seconds and the words were readable for about 4.3 s.
  - Fully open for 6 seconds with up to four words, 300 ms more for each
    word past that, 9 seconds at most ("Welcome back <name>": 6 s; "<friend>
    is online" with "Playing <a three-word game>": 6.9 s).
  - Queued toasts: the next one starts 300 ms after the one before has
    finished closing. It used to start 500 ms after the hold, under a
    700 ms close, so it could cut the close short.
  - The Welcome back toast and the friend sign-in toasts are the same
    component and timer, so both follow this. There is no toast for your
    own unlocks to give it to. Look, width, chime, the two animations and
    what triggers a toast are as they were.
  - The log says when a toast's words are in, how long it stayed fully
    open, and when it has closed.

## build 248

- **A friend's profile on Social, with rows that open; two toast fixes.**
  - A on a person in Social's Friends or Playing now opens their profile:
    a RetroAchievements player's as before, and now a Steam or an Xbox
    friend's too (openPlayer skipped those). It is the same card
    (RAPlayerCard), grown: picture, name, status or the game they're in,
    the service's own numbers (RA: points, softcore, RetroPoints, site
    rank, member since; Xbox: Gamerscore; Steam: none), then Playing now,
    Recent achievements (newest first) and Recently played. A section with
    nothing in it is left out.
  - No new request. RA: the card's one GetUserSummary now asks for the
    recent unlocks too (a=10 in place of a=0; RA sends those from the last
    three games it lists) and keeps each game's id. Steam: the friend from
    steamData.friends and their unlocks from steamData.friendFeed (Steam
    gives a friend's unlocks only for the game they are in, last 7 days).
    Xbox: the friend from xboxData.friends, their unlocks from
    xboxData.activity, and Recently played from the games in their presence
    (they come with the friends list). Steam has no Recently played: it is
    not loaded.
  - Up / Down move through the rows and the card scrolls with them (the
    first row brings the top back, the last the bottom). A on an unlock
    opens the single achievement view through build 243's path, with its
    "<friend> unlocked this" line; A on a game (Playing now, Recently
    played) opens its Progress page. B from there returns to the same row
    of the profile, and B again to the same friend in the list. Rows that
    open something have a chevron, and the prompts show A Open on them
    only.
  - One line where there is nothing to list: "This profile is private"
    (Steam), "No recent achievements" (RA, Xbox), "No achievements in the
    last 7 days" / "Recent achievements show while they're in a game"
    (Steam), "Couldn't load recent achievements" (Steam's or Xbox's read
    failed), "Couldn't load this player" (RA). The card closes with B in
    every one.
  - The card keeps clear of the prompts at the bottom of the page. On a
    game's Social tab it is the same card without rows that open (A closes
    it there, as before).
  - Welcome back toast: no service logo on it (the disc, then the corner of
    your picture). Friend sign-in toasts keep theirs.
  - Toast width: the pill now fits its words. It had a floor of vpx(400),
    so a short name sat in a long pill; the floor is gone, the most it
    grows to is vpx(640), and past that the words end in "…".
  - Harness: fake_ra's GetUserSummary sends RecentAchievements, LastGameID
    and LastGame (FAKE_RA_NOACH, FAKE_RA_PLAYERFAIL); fake_xbox has a
    friend last seen in a game, FAKE_XBOX_FEEDFAIL and
    FAKE_XBOX_SIGNIN_AS.

## build 247

- **Friend sign-in pop-ups replace the friend achievement pop-ups.**
  - Removed (builds 244-245): the pop-ups for friends' unlocks
    (RetroAchievements, Xbox, Steam) and for Xbox friends' screenshots and
    clips; the RetroAchievements feed check they added
    (cheevosData.loadFeed / loadSocial from the pop-ups) and the Xbox
    activity check (xboxData.loadActivity from the pop-ups); the "Friend
    pop-ups: seen" memory (the saved key is cleared); the pop-up's way back
    in AchievementsView (friendPopupReturn and its branch in friendBack);
    Social's two pop-up entry points (showFeed, openMedia). Social's own
    loading of those feeds, and build 243's interactive unlock cards, are
    as they were.
  - Added: a pop-up when an Xbox or a Steam friend goes from offline to
    online, from the presence the theme already loads:
    xboxData.loadFriends (at most every 10 minutes) and
    steamData.loadFriends (at most every 5), only for signed-in services,
    only while the theme is on screen (never during the intro or while a
    game runs). No RetroAchievements. Steam's Away, Busy and Snooze count
    as online, so Away to Online is not a sign-in.
  - The first look at a service after the theme starts pops nothing (it
    notes who is online). The same friend pops at most once every two
    hours. More than 3 at once: one summary ("Sam and 4 others are
    online"). The Welcome back toast still goes first.
  - The toast is build 245's (disc, ring, pill, animation) with the chime
    ("Welcome & achievement toasts" on): "<friend> is online", and "Playing
    <game>" under it when they are in one; the friend's picture with the
    service's logo.
  - R3 or a tap: Social's Friends list, on that friend (RASocialTab
    showFriendsList; a Show that leaves the friend's service out goes back
    to All). The summary opens the Friends list. B from there leaves the RA
    page as always.
  - Settings > Audio: "Friend pop-ups" is now "Friend sign-in pop-ups"
    (the same setting, so your choice is kept; on by default). Off stops
    these checks and pop-ups.
- Harness: FAKE_XBOX_SIGNIN / FAKE_STEAM_SIGNIN make offline friends come
  online a set time after the first request (":many", ":flap").

## build 246

- **Welcome toast at startup**: the friend pop-ups' toast (build 245: the
  disc, the ring, the pill opening out) says "Welcome back <name>" as the
  startup chime plays, with your picture on the disc.
  - The name is Settings > Account > Your name when it is set and shown;
    else the name of the profile shown on Home (RetroAchievements, Xbox or
    Steam, as Settings' "Profile shown on Home" says; with All, Xbox when
    it is signed in). The picture and the logo are that profile's. No name
    known: "Welcome back".
  - A cold start only: not on the way back from a game. With the startup
    intro on, it follows the intro (the chime plays as the intro fades, as
    before). It stays six seconds, opens nothing (no R3, no tap), and goes
    ahead of any friend pop-up that is waiting.
  - "Welcome & achievement toasts" (Settings > Audio) switches it together
    with the chime. It does not depend on "Friend pop-ups". With only the
    menu sounds off it shows without the chime.
  - The chime itself is unchanged: once at startup, never a second time
    for the toast.

## build 245

- **Friend pop-ups look and move like the console's toast**
  (RAFriendPopups.qml), after a recording of the Xbox "Achievement unlocked"
  toast. (The theme had no on-screen Welcome or achievement toast to match:
  "Welcome & achievement toasts" is a sound; Home's showToast is a small
  text note, and is unchanged.)
  - Shape: a pill with round ends, a disc at its left end, the words to its
    right, bottom centre as before. The pill is accentMid, the disc the
    accent itself, the ring a lighter accent: the console's three greens in
    your accent's own.
  - In: the disc grows out of nothing behind a bright ring, a little past
    its size and back, with the service's logo on it; the pill opens out of
    the disc to both sides; the friend's picture takes the logo's place
    (the logo moves to its corner) and the words fade in. Out: the words
    fade, the pill closes into the disc, the disc shrinks away. About two
    thirds of the console's pace (the pop-up has six seconds).
  - Kept: the friend's picture, the service logo, both lines, "R3 Open",
    the text sizes, the position, the tap area.
- Sound: unchanged. It already was the theme's toast chime (startup.wav,
  the sound "Welcome & achievement toasts" switches), once as each pop-up
  appears, the summary included, never with that setting off. The log now
  says so each time ("[popups] chime played" / "no chime").

## build 244

- **Friend pop-ups** (RetroAchievements/RAFriendPopups.qml, one instance in
  theme.qml): a notification after the console's when someone you follow on
  RetroAchievements, an Xbox friend or a Steam friend unlocks an
  achievement, or an Xbox friend shares a screenshot or a clip. Bottom
  centre, in accentMid: the friend's picture with the service's logo,
  "<friend> unlocked an achievement", the achievement and game, and how to
  open it. It slides up and fades in; it never takes the focus.
  - Checks, while the theme is on screen (never during the intro or while a
    game runs), with the functions Social already uses and their own
    throttles and caches: Xbox at most every 10 minutes
    (xboxData.loadActivity), Steam every 5 (steamData.loadFriends), RA
    every 15 (cheevosData.loadFeed; the follow list is read once,
    loadSocial, when the RA page hasn't been opened this session). A
    service that isn't signed in is never asked. Social's timers and the
    feeds' parsing are unchanged.
  - What pops: friends' unlocks, and Xbox friends' screenshots and clips.
    Never your own, never posts or who is online. Only items newer than the
    newest seen for that service and under 15 minutes old. The first look
    at a service after the theme starts pops nothing. The newest seen is
    kept per service across restarts (api.memory "Friend pop-ups: seen").
  - One at a time, 6 seconds each, queued. More than 3 new in one look: one
    summary ("Sam and 4 others unlocked achievements") that opens Social's
    Activity feed.
  - Opening: the right stick's click (R3, which nothing else uses; F2 on a
    keyboard) while a pop-up is up, or a tap on it. An unlock opens as A on
    it in Social does (build 243's openFriendUnlock); a screenshot or clip
    opens in Social's viewer. B, B from an unlock goes back to the screen
    it was opened on; from the RA page, to the tab that was showing (to
    Social's feed if a game's page was open, since this one replaced it).
    From the viewer or the summary you are on Social's feed, and B leaves
    the RA page as always.
  - Settings > Audio: "Friend pop-ups", on by default; off stops the checks
    and the pop-ups. The sound is the theme's toast chime, only with
    "Welcome & achievement toasts" on.
  - The theme has no Reduce motion setting, so there is none to follow.
- Harness: FAKE_XBOX_LATE / FAKE_STEAM_LATE / FAKE_RA_LATE make new friend
  items appear a set time after the first request; xkeys knows F2.

## build 243

- **A friend's unlock opens as an achievement.** A on a friend's unlock (a
  card in Social's Activity feed, the header's View, or an unlock card on a
  game's Feed tab) opens that game's Progress page, the way Gaming does,
  moves to that achievement and opens the single achievement view on it.
  Screenshots, clips, posts and Twitch do what they did. People in Social's
  lists (Friends, Following ...) still open their player card.
  - The feeds now keep which achievement and whose it was: RA's
    AchievementID (CheevosData.loadFeed), Steam's apiname and the friend's
    Steam ID (SteamData.loadFriendFeed), Xbox's achievementId
    (XboxData.loadActivity; the xuid was kept already). How and how often
    the feeds are fetched is unchanged; nothing new is asked for.
  - The achievement is found by that id, else by its name in that game
    (the game's rows carry Steam's apiname / Xbox's id as "Key"; RA's is
    ID). A game that was already open with a search or filter hiding it has
    them cleared so it can be reached. Not found: the page stays on the
    list.
  - Only when opened this way, and only on that achievement, the view adds
    one line under the unlock line, "<friend> unlocked this 5h ago" (from
    the feed's entry), and one last action, "<friend>'s recent
    achievements": back to Social's Activity feed showing only that
    friend's unlocks (a line above the cards says so); B shows everyone
    again. Your own unlock in the feed opens the view without either.
  - B closes the view; B again goes back where it was opened from, on the
    same card (Social, or the game's Feed tab), not to Gaming.
  - Games that aren't yours open the same way: SteamData.loadGame and
    XboxData.loadGame take the game's name from the feed for the header
    when the game isn't in your list (an optional argument; Gaming's calls
    are unchanged).
- Progress page: the list is no longer sent back to its top when the focus
  returns while the achievement view is open (the game's tabs changing
  under it did that).
- Harness: the fake RA feed's unlocks are that game's real achievements
  (FAKE_RA_NOACHID=1 leaves the id out); a Steam schema for a game that
  isn't yours; Xbox activity items with achievementId, one in a title
  that isn't in the history.

## build 242

- **Single achievement view: controls** (RAAchievementDetail.qml, and its
  button hints and pointer buttons in RAProgressTab.qml).
  - Right no longer opens the tracker. A panel opens only from its action
    row with A: "Achievement tracker", or "Search for help" for the tips.
    The focus goes into the panel.
  - With a panel out, Left moves the focus back to the card and Right into
    the panel again; the panel stays out. Left never closes it. (A on the
    other panel's row swaps the panel.)
  - B puts the panel away, slides the card back and returns the focus to
    the action row that opened it. B again closes the view. A in the
    tracker's list no longer puts it away.
  - LB/RB step through the achievements as before, panel out or not.
  - X (Refresh tips) works only with the tips panel out and focused, and
    its hint shows only then. Anywhere else in the view X does nothing, so
    tips are never asked for again in the background.
  - Button hints by state: on the card, A Select and B Close (B Close panel
    while a panel is out); in the tracker, B Close panel; in the tips, X
    Refresh tips, A Load more on that row, B Close panel. (The theme's hint
    bar leaves A and B out on every screen, so on screen only X shows.)

## build 241

- **Single achievement view: one card, like a bigger Progress list tile**
  (RAAchievementDetail.qml only).
  - The art and the details are joined with no gap. Only the card's outer
    corners are rounded (the art's left two, the details panel's right two),
    with the Progress list tile's radius, vpx(4); the seam is straight.
  - Tracker or Search for help out: the art is no longer shrunk to a square
    (build 239). The whole card slides left, the left part of the art off
    the screen's edge, at the slide's own timing, and slides back when the
    panel closes. Xbox One / Series art only slides.
  - RetroAchievements badges, Steam icons and Xbox 360 tiles are drawn the
    way the list tile draws them (the same decode, smoothing rule, sampled
    edge colour and soft blend an eighth of the badge wide at each side):
    square, whole, as tall as the card, top edge to bottom edge. This
    replaces build 239's whole-number scale and flat fill. With the card
    slid left the badge keeps to the part of the art still on screen, still
    full height, never cut.
  - So that a full-height square fits beside the details, the slid card
    stops a little further right than before when it has to (31 px at
    1920x1080), never into the side panel. On a screen too narrow for that,
    the badge is as large as the visible part allows.
  - Nothing is clipped by a rectangle, so no square corner or gap shows at
    any point of the slide.

## build 240

- **Achievements header, the milestone countdown line** (RAHeader.qml; one
  line shared by Xbox, RetroAchievements and Steam): the small letter icon
  left of "N until next milestone" was pinned to the bottom of its row with
  a fixed 1 px lift, so the number sat high beside it, and more so at larger
  text sizes (the text grows, the icon doesn't). It is now anchored to the
  vertical centre of that line's text, so it stays centred at every text
  size. Nothing else in the tile changed.
- **Welcome page, connected accounts** (RAWelcomeTab.qml): a service that
  isn't signed in is no longer shown dimmed; it isn't shown at all, and the
  others close up. How each service's state is detected is unchanged.

## build 239

- **Single achievement view: the art panel** (RAAchievementDetail.qml only).
  - Small square art (RetroAchievements badges, Steam icons, Xbox 360
    tiles) is no longer stretched and cropped to fill the box. The wide
    panel is filled with one colour sampled from the picture itself
    (ArtColors, the sampler Social's header uses; the plain panel colour
    until it is known), and the whole picture sits in the middle at its
    real size times a whole number, nothing cut off.
    - RetroAchievements badges: the largest whole number that fits, no
      smoothing (sharp pixels). The same size with the side panel in or out.
    - Steam icons and Xbox 360 tiles: at most 4x, smoothed. They are 64 px
      pictures, not pixel art: unsmoothed their soft edges turn to stairs,
      and larger only gets softer.
  - With the tracker or Search for help out, the art panel shrinks from
    wide to about a square beside the details (what was on screen there
    before build 238), and grows back when the panel closes, at the slide's
    own timing.
  - Xbox One / Series art is unchanged: it fills the wide panel, crisp.
  - The art panel is rounded at every corner (the side panel's radius,
    vpx(7)), with a small gap from the details panel. The colour fill is a
    rounded rectangle and wide art is rounded in its own draw (RoundedArt),
    so no square corner shows, during the slide either.
  - The blurred fanart backdrop is gone. The page the view was opened from
    shows behind it through a dark see-through layer.
  - The Mythic frame is gone from this view (the "Required for Mythic
    Achievement" line and its rules are unchanged; the frame is unchanged
    everywhere else).

## build 238

- **Single achievement view: closer to the console** (RAAchievementDetail.qml).
  - Two new action rows under the ones it had: **Achievement tracker**
    slides the card left and the tracker in; **Search for help** does the
    same with **Tips from players** in the side panel (RetroAchievements
    achievements on Pegasus X; not shown for Xbox or Steam achievements or
    on stock Pegasus FE). The tips are no longer inside the details panel.
    With no tips the panel says so. Left or B puts the panel away. The "All
    achievements" pointer above the card is gone (the action replaces it;
    Right still opens the tracker).
  - The backdrop is the game's fanart blurred again, as before build 236
    (plain page when there is none).
  - The achievement's art fills the whole art box (a small square badge is
    scaled up to cover it, an RA badge unsmoothed); the dimmed fanart inside
    the box is gone. The Mythic frame goes round the box.

## build 237

- **Single achievement view: fixes to build 236's layout**
  (RAAchievementDetail.qml), measured against the console at 1920x1080.
  - Cause of the cut-off rows: the details were a free column squeezed
    between the art's top and the button prompts, with the tips given
    "whatever room is left", so a tip was cut mid-row and the Mythic line ran
    into the first action. Now the art and the details are **one card** (80
    to 1840 across, 197 to 883 down, the console's own numbers), the details
    are a panel in its right 28%, and the column **scrolls inside the panel**
    following the focus, as the console's does. Nothing is squeezed and
    nothing sits under the prompts. The focus frame and glow have room inside
    the panel.
  - Text sizes are the console's: the name is no longer oversized, the
    actions are plain rows with only the focused one boxed, locked shows the
    lock and 0%.
  - Tips from players: at rest the title and the newest tip, whole. Up from
    the actions opens it into a list.
  - **RA's own log entries are no longer shown as tips** ("Scott edited this
    achievement's logic", posted as the user Server). The count and Load
    more allow for the ones left out (CheevosData.qml).
  - **Tracker:** Right slides the whole card left (art off the left edge)
    and the tracker in at the right, at its old place and size, so with the
    tracker out the view looks as it did before build 236. Left or B slides
    it back.
  - Fanart behind a small badge is dimmed a little less.
- Harness: FAKE_RA_SERVER=1 makes every second fake comment a Server entry.

## build 236

- **The single achievement view is rebuilt to the Xbox layout**
  (RAAchievementDetail.qml). Build 235's tips are kept, moved into it.
  - Left: one art panel (about 5% to 67% of the width, 16:9, starting about
    18% down), thin dark margins around it. No large blurred backdrop any
    more.
    - Xbox One / Series achievement art fills the panel whole, at its own
      shape, decoded at the panel's size: no stretch, no blur.
    - RetroAchievements and Steam badges are drawn at their real size times
      the largest whole number that fits (never a fraction), centered,
      unsmoothed, over the game's own fanart dimmed. A game with no fanart
      gets a plain dark panel. The Mythic frame goes round the badge when
      the game is Mythic (mastered on RetroAchievements, 100% on Steam).
  - Right: the details column (about 67% to 96%), in this order: game icon
    and title; the achievement's name with its Gamerscore (Xbox), points
    (RetroAchievements) or the diamond on the right; the description;
    "Tips from players"; "X% of gamers unlocked this"; the type line
    (RetroAchievements: Progression, Win condition, Missable); the lock with
    a progress bar when locked, or "Unlocked on <date>" (softcore / hardcore
    after it on RetroAchievements); a thin divider; "Required for Mythic
    Achievement" with its small icon when it applies (RetroAchievements core
    set, every Steam and Xbox achievement); then the same actions as before.
    The rarity name is gone (the percentage says it).
  - Tips from players: the same fetching, caching, Load more and Refresh (X)
    as build 235, now a section under the description instead of a button
    that swapped the tracker panel. Up from the actions goes into the tips,
    Down past the last one comes back. Hidden when there are none, for Xbox
    and Steam achievements, and on stock Pegasus FE. With tips showing, the
    name is held to two lines and the description to three so a long
    description still leaves them room.
  - The tracker (rings, Mythic progress, the achievement list) is no longer
    on screen all the time: Right from the details column slides it in over
    the right side ("All achievements ›"), Left or B puts it away.
  - Not changed: achievement art anywhere else, lists, Gaming, Social, Home,
    milestones.js, the Combined rotation, the Mythic and milestone rules.
- Harness: FAKE_RA_LONG=1 gives every fake achievement a long name and
  description.

## build 235

- **Tips from players in the single achievement view** (RetroAchievements
  achievements only). The section did not exist before; it is built as a
  button and a panel.
  - The tips are the achievement's comments on RetroAchievements:
    `cheevosData.raRequest("GetComments", "i=<achievement id>&t=2&c=20&o=<offset>&sort=-submitted")`,
    the helper the feed tab's game wall uses, with your own RA key. Asked
    for only when an RA achievement is shown in the pop-up (a third of a
    second after you land on it, so LB/RB through a list doesn't ask for
    each one), never at startup.
  - When there are tips, the middle card gains "Tips from players (N)".
    A on it swaps the tracker on the right for the tips: newest first, 20
    at a time, each with User, the date it was Submitted and CommentText as
    plain text (`textFormat: Text.PlainText`). "Load more" adds 20 while
    fewer than Total are loaded. Left or B goes back to the tracker.
  - Kept in memory per achievement for the session, an hour at most (as
    TwitchData keeps its lists). X ("Refresh tips") asks again, skipping
    that.
  - No tips, no key, no network, an error, an Xbox or Steam achievement:
    no button, and the pop-up is exactly as before. Nothing waits on it.
  - To ask by achievement, each achievement row now carries RA's `ID`
    (CheevosData; nothing else reads it). The log gets one line per fetch:
    `[RA] tips for achievement <id>: ...`.
  - Files: `RAAchievementDetail.qml`, `CheevosData.qml`, two help-prompt
    lines in `RAProgressTab.qml`; test server: `FAKE_RA_TIPS`.
- **Achievements › Gaming › All: the top-left profile is locked to the
  first tile.** It shows the profile of the service the tile is showing and
  fades with it, instead of rotating on its own 7-second beat (build 234).
  With the tile's Start menu set to one service, the profile is that
  service's. (`RAHeader.qml`)

## build 234

- **Achievements › Gaming › All: the top-left profile rotates, as Home's
  does.** Each profile you're signed in to (Xbox, RetroAchievements,
  Steam) shows in turn, about 7 seconds each, with the same soft fade of
  the whole profile (opacity only; the other avatars are kept decoded).
  A service that isn't signed in or has no name yet is skipped; with one
  profile nothing rotates. It keeps its own beat and does not follow the
  first tile's rotation. It stops while the app isn't in front. The single
  service pages, Welcome and Social are unchanged. (`RAHeader.qml`)
- **Settings › My profile › Top-left profile**: the "RetroAchievements"
  choice reads "Achievements", in the row, the picker and the description.
  Only the wording: the stored value is the same, so nothing needs
  setting again. (`SettingsScreen.qml`)
- The medal option stays out, as decided.

## build 233

- **Home's top-left profile: no medal, and Steam and All as choices.**
  - The medal at the far right of the profile is gone. The avatar, name
    and score line are as they were; the name now has the medal's room.
    Its switch, Settings › Account › Profile › Show medal on Home, is
    removed with it (it had nothing left to switch).
  - Settings › Account › Profile › **Profile shown on Home** is now
    RetroAchievements, Xbox, **Steam**, **All**. Steam shows your Steam
    name, avatar and achievements unlocked (a trophy; Steam has no
    points). All shows each profile you're signed in to in turn (Xbox,
    RetroAchievements, Steam), about 7 seconds each, with a soft fade of
    the whole profile (opacity only); the other avatars are kept decoded
    so nothing pops in. A service that isn't signed in or has no name yet
    is skipped (a single choice falls back to RetroAchievements, as Xbox
    always did). The rotation stops while Home is hidden or the app isn't
    in front. A pick takes effect at once, without a fade, and is kept
    like every setting. Nothing here needs Pegasus X.
  - Steam and All are Home only: the achievement pages' header and the
    Guide still follow RetroAchievements / Xbox, as before.
  - Files: `ShowcaseView/ShowcaseViewMenu.qml`, `Settings/SettingsScreen.qml`,
    `theme.qml` (the removed default).

## build 232

- **Pegasus X import art: four fixes to build 231.** Stock Pegasus is
  unchanged.
  1. **Home's row no longer blinks on an import with your art.** Root
     cause: the row's tiles grow on focus (180 ms), and ImportArt decoded
     your fanart and logo at the tile's live size, so both were decoded
     again on every frame of the grow; the tile could fall back to its
     plate color or lose the logo. ImportArt has `decodeSide` (0 by
     default); the Showcase row passes `decodePxFor(topRow.big)`, the size
     its other art decodes at, so they are decoded once. The grids pass
     nothing and are as they were.
  2. **Media carousel labels for imports say what each picture is.** Root
     cause, in the theme (not Pegasus X): `GameView.mediaArray()` pushes
     `assets.tile` (and `assets.poster`, and every `boxFrontList` entry)
     with no slot of its own, and `MediaItem`'s label falls through to
     "Screenshot" for any address it doesn't recognize; an
     `image://androidicons/` address matches none of its rules. Build 231
     also labelled the logo slot "Icon" even when it held your logo. Now,
     for an import on Pegasus X: your logo is "Logo"; the launcher icon is
     one item, "Icon", in the logo slot when you picked no logo and right
     after your logo when you did; it is kept out of the tile, poster and
     box art slots, so it isn't listed twice. Your box art is "Box Art"
     and your fanart "Fanart" by their asset, whatever the file is called;
     box art you didn't pick is the icon again (`importOwnBox`). Other
     games' labels are unchanged.
  3. **The icon that stands in for a missing logo is the launcher icon**:
     `importLauncherIcon(game)` is `assets.tile` when it is an
     `image://androidicons/` address, else `importIcon(game)`. Used by
     `importLogo`'s fallback and ImportArt's centered icon, so an import
     with your box art and fanart but no logo no longer shows the box art
     shrunk down. `importIcon`, the plate color and the app poster are
     unchanged.
  4. **Fanart shows without the shader**: ImportArt's fanart image is shown
     itself when RoundedArt fails on a GPU, as the Showcase row's art is.

## build 231

- **Pegasus X: imported Android app tiles are built from the logo and
  fanart you pick.** Stock Pegasus is unchanged: there every import is the
  app poster, as before.
  - `theme.qml`: `importOwnArt(game, "logo" | "background")` returns art
    you picked for an import, and only that. With
    `game.extra["pegasusx-user-art"]` (the kinds you picked) the asset
    counts only when its kind is listed; without the field (older Pegasus
    X) only when it is a `file:` address. Never a Play Store web address or
    an `image://androidicons/` icon. `importLogo(game)` is that logo, else
    the app icon; `importCustom(game, boxMode)` says whether the tile uses
    your art. The old comment saying imports have no metadata is corrected.
  - New `Global/ImportArt.qml`, used by BoxArtGridItem, DynamicGridItem and
    the Showcase row tile in place of the app poster when you picked art:
    - box art setting (the box art grid, DynamicGridItem in Boxfront, the
      Showcase row when Hero box art is Box art): your logo centered on
      the app's color (AppArt's own sampling). Box art is not used for
      imports. Without a logo of yours it is the app poster, even if you
      picked fanart.
    - any other art setting: your fanart fills the tile, cropped, with
      your logo (else the app icon) centered on it; no fanart of yours:
      the app's color under your logo.
    - nothing picked: the app poster, unchanged.
    Your logo is decoded for the tile's width with its shape kept (not at
    the icon size), placed as a game's logo is, a tenth of the tile clear
    on every side.
  - Game page media carousel: for an import on Pegasus X the logo slot is
    your logo, else the app icon, labeled "Icon". Other games keep "Logo".
  - `docs/PEGASUS_X.md`: the field, the `file:` fallback and the tile rules.
  - Not changed: launching, isAppEntry, the app drawer, hide rules, Home's
    hero and slideshow, the Showcase background, other games' art.

## build 230

- **Achievements cleanup.** Five changes in four commits, each revertible
  on its own (1 and 2 share `9aa62d5`; 4 is `a4729cf`; 3 is `f542d96`; 5 is
  `f368861`); nothing under `assets/` changed.
  1. **RA Gaming header label**: with Hardcore picked the first tile reads
     "Hardcore points" (was "Total points"). "Casual points" and
     "RetroPoints" are unchanged; so are the menu, the figures and the
     saved choice. (`RAHeader.qml`)
  2. **Home shows RA Hardcore points alone.** The profile line on Home, and
     the same figure in the Guide's status line, showed Hardcore + Casual
     added together. Now Hardcore only; nothing else about them changed
     (they still appear when either total is above zero, so an account
     with only Casual points shows 0). (`ShowcaseViewMenu.qml`,
     `Global/StatusCluster.qml`)
  3. **Steam Level stays current.** Root cause: `SteamData.loadLevel` read
     the level once and returned early ever after (`steamLevel >= 0`), so a
     new level only showed after the theme was restarted; it also kept the
     old account's level when the Steam profile was changed. Now it is read
     again when the page's Refresh is pressed, or when the last good
     reading is older than the overview's 15 minutes; one request at a
     time; a failed request keeps the level you had; changing the Steam
     key or profile clears it. No polling. The milestone ladder is
     untouched. (`SteamData.qml`, one line in `AchievementsView.qml`)
  4. **Gaming navigation order**, as a game's Progress page does with its
     Mythic card: Down from the tab row goes straight to the game list
     (where you were in it); Up from the top of the list climbs the
     toolbar, the source buttons, the first tile, then the tab row. The
     tile's Start menu is as before. (`AchievementsView.qml`)
  5. **GitHub checks** run `node tools/harness/test_milestones.js` ("Milestone
     ladders"), after the Xbox picture test. No other check changed.
  - Test servers: `FAKE_STEAM_LEVEL_STEP`, `FAKE_STEAM_LEVEL_DELAY`.

## build 229

- **Small follow-ups to build 228.**
  - Steam's first tile shows only the next milestone as its big number
    ("100", was "79 / 100"), so it no longer repeats Total achievements.
    The bar, the countdown line and the badge are unchanged.
  - All's rotation timer also needs the theme's `appActive` (handed to
    RAHeader as `active` from AchievementsView): it stops while a game
    runs or Pegasus is in the background. Nothing else about the rotation
    changed.
  - RAGamingTab: removed the stale comment that said Casual "completed"
    counts as Mythic. No code changed there.

## build 228

- **The milestone badge is always the next one up, and All's fade is
  slower.** Only `RAHeader.qml` changed; nothing under `assets/`.
  - Root cause of the badge: RA's and Steam's milestones have no picture of
    their own number, so build 227 fell back to the service's `medal.png`,
    the same medal as the big one beside it. Now RA and Steam borrow Xbox's
    milestone pictures by size: RA the first Xbox milestone at or above its
    next one (1,250 and 2,500 -> the 3,000 picture; 5,000 -> 5,000; 7,500
    and 10,000 -> 10,000; 15,000 and 20,000 -> 20,000; 25,000 to 35,000 ->
    35,000; and so on); Steam the same with its count times ten (100 ->
    1,000; 250 -> 3,000; 500 -> 5,000; 1,000 -> 10,000; 2,500 -> 35,000;
    5,000 -> 50,000; 10,000 -> 100,000). `medal.png` only if that picture
    file is missing. Xbox is unchanged (its own next milestone's picture).
  - The fade on All: 420 ms out, a short beat, 480 ms in, eased (was 180 ms
    each way); the badge crosses over in 600 ms.

## build 227

- **Gaming follow-ups to build 226.** To roll back: revert this build's
  commit; nothing under `assets/` changed.
  - **Xbox game cards** are back to the nearly square art box
    (`height * 1.12`), filled edge to edge, cropped, no fade, as before
    build 224. RA and Steam cards keep the 16:9 box and `fitNarrow`. Each
    card's text starts right after its own box.
  - **Steam says Mythic.** A Steam game at 100% of its current list is
    labelled "MYTHIC" (was "COMPLETED") and the third header tile is
    "Mythic Achievements" (was "Completed games"). Same rule, same frame
    and star. This is the theme's own naming, not an official Steam
    feature.
  - **Steam's first tile is milestone progress**: "79 / 100" under
    "Milestone progress", with the bar and countdown, on the theme-defined
    ladder (100, 250, 500, 1,000, 2,500, 5,000, 10,000). It no longer
    repeats Total achievements. Steam Level is still in its Start menu.
  - **The first tile is laid out as the console's on Xbox, RA and Steam**:
    the upcoming milestone's badge sits above the right end of the bar (the
    bar runs full width under it; on Xbox it was at the bar's right end),
    and the line under it is a small letter (G, P, S) and "N until next
    milestone". The badge is the picture Xbox uses for that number
    (`emblems/xbox/gamerscore_<n>.png`, through XboxEmblems). A milestone
    with no picture of that number shows the service's own `medal.png`:
    RA has pictures only at 5,000, 10,000, 20,000, 35,000, 50,000, 75,000,
    100,000, 200,000, 500,000, 1,000,000, 3,000,000 and 5,000,000; Steam
    only at 1,000, 5,000 and 10,000. Every other RA and Steam milestone
    falls back. No image was created or edited.
  - **No lines under tiles 2 and 3** on any page ("of N in ... games" is
    gone); the countdown under tile 1 is the only one.
  - **All: the first tile rotates** RA Hardcore points, Steam milestone
    progress, Xbox Gamerscore, each as on its own page, about 5 seconds
    each; the words and the medal fade out and in (180 ms each way), the
    small badge crosses over only when it is a different picture. Services
    without credentials or data are skipped; it waits while the tile is
    focused or its menu is open. Start menu on All: Rotate (default), RA
    only, Steam only, Xbox only, kept between launches; picking one takes
    effect at once, with no fade. Nothing is added across services.

## build 226

- **Achievement milestones for RetroAchievements and Steam, RA Mythic from
  the Hardcore award, and a Start menu on the header's first tile.** To roll
  back: revert this build's commit; nothing under `assets/` changed.
  - **RA Mythic** is the award RA reports for each game
    (GetUserCompletionProgress, `HighestAwardKind: "mastered"`), not a
    percentage worked out here, so a mastered game stays Mythic when its set
    grows. Rows titled "[Subset ...]" never count. Casual "completed"
    (Casual is RA's name for Softcore now) is its own award, labelled
    "COMPLETED · CASUAL", never Mythic. The header's count comes from the
    game list (it was GetUserAwards' Mastery + Completion counts). The raw
    award names are written to the log: `[RA] award names (HighestAwardKind,
    raw): ...`. The theme knows mastered, completed, beaten-hardcore and
    beaten-softcore (RA's published list); not yet checked against a real
    reply.
  - **RA milestones**: Hardcore points only, on RA's set-request thresholds
    (1,250, 2,500, 5,000, 7,500, 10,000, then every 5,000 up to 100,000,
    then every 10,000), with "N until next milestone" and a bar, as Xbox's
    Gamerscore one. It was a flat every-5,000. RetroPoints are never used
    for milestones.
  - **Steam**: a 100% game (every achievement of its list as it is now) is
    "Completed" and keeps the Mythic frame and star, as this page's shared
    look; the header's third tile is named "Completed games". Steam
    milestones are **theme-defined, not an official Steam feature**: our
    own ladder of achievements unlocked (100, 250, 500, 1,000, 2,500, 5,000,
    10,000). Steam Level is read (IPlayerService/GetSteamLevel). Portal 2's
    (app 620) achievement replies are written whole to the log as
    `[steam] raw 620 ...`; nothing is built on them.
  - **All**: points, Gamerscore and counts are never added together. The
    first tile shows achievements unlocked or completions (Xbox Mythic + RA
    mastered + Steam completed, each by its own rule); the third tile is
    Mythic Achievements, shown also at zero.
  - **No footnotes**: no service breakdowns or extra lines under the points
    or Mythic figures; "Rank #" is gone; only the milestone countdown stays.
  - **Start on the first tile**: the tile is a place focus can rest (Up from
    Gaming's source buttons, Down from the tab row). Start or A opens "Show
    on this tile" (the theme's options menu): RA Hardcore points (default) /
    Casual points / RetroPoints; Steam achievements unlocked (default) /
    Steam Level; Xbox Gamerscore; All achievements unlocked (default) /
    completions. Kept per service between launches; changes at once, only
    from that menu.
  - New: `RetroAchievements/milestones.js` (the ladders) and
    `tools/harness/test_milestones.js` (node; not yet a CI step). The test
    servers gained `FAKE_RA_POINTS`, `FAKE_RA_REVISED` and Steam Level.

## build 225

- **Xbox game cards on Gaming fill the 16:9 art box again, with no side
  fade.** Build 224 set `fitNarrow: true` on every game card's art, so an
  Xbox game's square picture was drawn whole in the middle of the box on
  its edge colour. It is now `fitNarrow: !card.xboxGame`: Xbox art fills
  the box edge to edge, cropped. RetroAchievements and Steam cards keep
  build 224's behaviour. Only `RAGamingTab.qml` changed.

## build 224

- **Progress badges and Gaming's game art: no streaks, no blur.**
  - **Progress** (`RAProgressTab.qml`): an RA badge or Steam icon no longer
    has its edge pixels stretched across the 16:9 panel (RoundedArt
    `stretchEdges`). It is drawn whole and square, as tall as the card, in
    the middle of the panel, which is filled with the badge's own edge
    colour (ArtColors; the card's colour until that is known), with a short
    soft blend at the badge's sides. RA badges stay crisp, Steam icons
    smooth; the lock and the panel's rounded left corners are as before.
    Xbox One/Series art and the Xbox 360 tile are unchanged.
  - **Gaming** (`RAGamingTab.qml`): a game card's art box is 16:9 (was
    1.12:1), so fanart, screenshots and Xbox/Steam art show widescreen,
    cropped. The sources, their order and the logo are unchanged.
  - **RAMythicFrame**: new opt-in `fitNarrow` (off by default; only Gaming
    sets it). A picture that isn't wide (under 1.3:1: box art, RA's square
    icon) is drawn whole at full height, centered, on its own edge colour
    with the same side blend; wide pictures are cropped as always. The
    Mythic frame overlay follows the tile's shape.

## build 223

- **The selected tab is a line again until the tab row is focused, as
  before build 222.** Build 222 made it a filled pill all the time on
  Social (`RATabBar.pillAlways`). That is undone: a line under the selected
  tab; the filled pill with its glow only while the tab row has focus; an
  instant change between the two. `RATabBar.qml` is its build 221 version
  again and RAHeader no longer sets `pillAlways`. Nothing else changed.

## build 222

- **Social takes its colours from its pictures, as on the console.** The
  header band and each feed card are filled with a colour sampled from
  their own picture's edges, not the accent; the accent stays on controls
  (the selected tab, the rail's marker, focus outlines). Welcome and Gaming
  keep the accent band.
  - **Sampling** (new `RetroAchievements/ArtColors.qml`, one instance in
    AchievementsView): the picture is loaded through XImg, shrunk to 16x16
    with grabToImage and read by a Canvas, the way AppColors already does
    on Android. The colour is the average of the left and right edge
    columns; when those differ a lot, the whole picture's average. Once per
    picture address, kept for the session; while unknown or unreadable the
    band / card keeps its normal colour.
  - **Header:** the band is the sampled colour and eases to the next one in
    200 ms. The picture is centered, full band height, cropped: a badge
    square and crisp (`smooth: false`), a wide picture up to three times as
    wide as the band is tall, with a short blend at its sides. Light shades
    across the band behind the top row and the name, stronger when the
    colour is light.
  - **Feed cards:** the picture is the card. A wide picture fills it,
    cropped; a badge is square, full card height, centered on the card's
    sampled colour. Name, time and service mark at the top and the two
    lines at the bottom sit over light shades. With no picture the card is
    as before (normal colour, theme text colour).
  - **Selected tab on Social:** a pill filled with your accent instead of
    the line (`RATabBar.pillAlways`); with the tab row focused it gains the
    glow and lighter border it had. Other tab rows are unchanged.

## build 221

- **Social feed cards: no more smeared artwork.** Root cause: each card's
  picture strip drew its picture through RoundedArt with `stretchEdges`,
  which carries the picture's edge colours out to the sides. Now a wide
  picture (Steam art, an Xbox screenshot) fills the strip, cropped and never
  squeezed; a RetroAchievements badge stays square, as tall as the strip and
  centred, its left and right quarters faded into the card's own colour,
  read live. The shade behind the name and time is lighter (42% at the top,
  was 62%). Layout, text, actions and the picture fallback chain are
  unchanged. Only `RetroAchievements/RASocialTab.qml` changed.

## build 220

Social's header picture: the full height of the band, faded into your accent.

- **Root cause of the streaks:** the "behind" picture was drawn in `RASocialTab.qml` with `stretchEdges`, which repeats the picture's edge columns out across the screen, under a black gradient of 12 to 72 %; and it stopped 60 px short of the top so it wouldn't cover the tabs and clock (the header draws under the tab's content).
- **Now** the picture is drawn in the header itself (`RAHeader.qml`, "band" mode only), right after the band and before your avatar, the tabs and the clock, so those stay on top. It runs the band's full height from its top edge, centered and clipped: a badge square, a wide picture (an Xbox screenshot, Steam art) 16:9 and cropped, never squeezed and never with stretched edges. Loaded with the same `XImg` as before, so the fallback addresses are unchanged.
- **Edges:** the left and right quarters of the picture fade into the band's own color (`header.band`, read live from your accent). No hardcoded colors.
- **Shade:** the black gradient is gone. A light shade toward the picture's bottom (none above a fifth of the way down, 30 to 40 % below the middle) keeps the name and View readable; it sits inside the picture and fades out with its sides.
- `RASocialTab` gives the header `heroSource` and `heroWide` (from the same featured item as before; they don't depend on the header's height) through `AchievementsView`, only while Social is showing. The "above" style is unchanged except that a wide picture is cropped instead of having its edges stretched. `Global/RoundedArt.qml` is not touched.
- Harness, green and blue accents, a badge and a wide Xbox picture: the tabs and clock show over the picture, the edges blend with no line, nothing is squeezed. Welcome and Gaming compared pixel for pixel with the build before: no difference.

## build 219

Checks only (`.github/workflows/checks.yml`); no theme code changed.

- **Build number bumped** now also runs on pushes to main (against the commit main was at before the push) and fails the job, instead of only warning on pull requests, when a `.qml` or `.js` file changed but the build number in `buildinfo.js` did not go up.
- **New check:** `node tools/harness/test_xboximg.js` (the rules for Xbox picture addresses) runs on every push and pull request and fails the job if the test fails.

## build 218

- **Find friends who play keeps far less.** Build 216 saved every title of every friend asked (a friend's reply can be half a megabyte; that came to something like 6 KB a friend at 160 titles, more for bigger libraries). Now only the titles you have too are kept, three numbers each (Gamerscore, its total, the day last played): about 32 bytes a title. In the harness, 19 friends whose replies each list 413 titles (12 of them yours) save 7,449 bytes in all. The old saved data (`Xbox: friend titles`) is dropped the first time the new one is read; friends are asked again when you next choose Find friends who play. Logged: `[xbox] friends' titles kept: N friends, M titles you have too, B bytes`.
- Checked, no change needed: the friends list (32 KB on a device) and the activity feed (196 KB) are held in memory only while the theme runs; nothing of either is written to api.memory. Steam's friends list saves the list of IDs only, and friends' libraries only the games you have too (as since build 209).
- Harness: `FAKE_FRIENDS=<n>` on the fake OpenXBL server gives n friends, each with a 413-title history.

## build 217

- **The points medal on Home.** Home's top-left profile card (Settings › My profile › Top-left profile: RetroAchievements) shows the medal of the profile it's showing, after the name and score, the avatar's height and on its line: the Xbox profile, the Gamerscore milestone medal for your score (the first one, dimmed, below 1,000); the RetroAchievements profile, its P medal. From the emblem files, turned to your accent by the same shader as on Achievements (and only then: with the stock green the picture is drawn as it is). The small G / P glyph by the number is unchanged.
  - A long name is cut short first, so nothing reaches the nav buttons, at any text size.
  - **Settings › Personalization › My profile › Show medal on Home** (on by default). It's also not shown when the file is missing or nobody's signed in.
  - Home can show the RetroAchievements or the Xbox profile only (Profile shown on Home), so Steam's S medal has nowhere to appear there. The Guide's status row is a line of small icons with no room for a medal: left as it is.
- **Welcome's connected-accounts row: Xbox's logo is the sphere alone**, without the wordmark (the file is the sphere and "XBOX"; only its mark shows, as on the card badges and Settings' tile). The five logos sit at one height, evenly spaced. The wide logo stays on Gaming's Xbox button.

## build 216

- **Stats is back under Progress's rail** (Achievements / Stats), as before build 206; the Stats tab is gone. Its two columns of tiles and what each source fills them with (RA's splits, Steam's named stats, Xbox's time played) are kept.
- **Social's people rows are bigger and their pictures round:** taller rows, a larger picture, larger name and line, the in-a-game dot on the picture's edge. Friends, Playing now, Following, Followers, Live on Twitch, and a game's Social.
- **"Leaderboard" and "Top 10 worldwide" are gone from Social's rail.**
- **More options on Social (Start):** Show: All / RetroAchievements / Steam / Xbox (the ones set up) and Refresh. The Show row has left the rail; the pill shows "More options". Start is still Pegasus's on every other tab (a keyboard's F1 opens the sheet too).
- **Logos only:** Welcome's connected-accounts row and Settings › Account's Steam, Xbox, Twitch and Discord tiles show the service's logo file alone, all at one size, dim on Welcome when not connected. A service with no file keeps its name chip (Welcome) or plain icon (Settings). The line "on N services" under Welcome's counts is gone; the counts stay.
- **Social's header picture** is centered and large, never stretched: it fills the band's height under the tabs, whole, its edge colors carried out to the sides, darkened so the name and line over it read. A 64-pixel RA badge is scaled up sharp. (`heroStyle` in RASocialTab.qml: "behind", the default, or "above": a crisp tile over smaller words.)
- **The keyboard's text field no longer runs past its panel** with a long hidden value (a webhook URL as dots): it clips, and the text slides so the caret stays in view. Every field uses the same one (OpenXBL key, Twitch Client ID, Steam key).
- **Xbox, a game's Social:** friends whose presence last had them in the game are listed (the friends list carries it: no request). The friends list doesn't say what each friend has played (a device's log: titleHistory 0 of 19), so **Find friends who play** is a row you choose: it says how many requests it will use and how many are left, A again goes ahead, B cancels. One title-history request a friend, a second apart, at most 20 a go (those not asked in the last week first), kept a week. `[xbox] a friend's title history -> <status>, N titles` is logged for the first.
- **From a device's log:**
  - `RAGameWelcome … "recent"` binding loop (62 in a session): the recent unlocks are worked out a moment after the list changes, not inside a binding that reads its rows.
  - `SettingsScreen … "body"` binding loop (per row looked at): the description asked every row's model for a `note`, which only a search result has; that alone looped. It asks only on search results now. (Not the scrolling panel.)
  - `GameView … "steamAppId"`: Steam's title index was written as a property inside the lookup that reads it; kept out of a property.
  - `ItemHighlight … Video "ready"`: play() was called from inside the handler of the property it changes; it's called a moment later.
  - A Steam game with no header picture ("Not Found"): the Gaming card falls back to the game's icon, once.
- Discord's logo (`assets/images/sources/discord.png`, supplied by the author) is in; THIRD_PARTY_NOTICES covers it and the Twitch one.

## build 215

Step 4 of docs/HUB_PLAN.md, second part: the Discord webhook. Tested against the harness's fake webhook only.

- **Settings › Account › Discord:** Webhook URL (kept hidden, as the API keys are), Post achievements, Post what you play (both off until you turn them on), and Send a test message. The page says how to make a webhook, and that Rich Presence isn't possible from Pegasus.
- **Post achievements:** an achievement of yours is posted when the theme next sees it: on RetroAchievements from Social's feed, and on any source when you open the game's page. The theme isn't running while you play, so it's not the moment you unlock it. Only unlocks from after you turned this on.
- **Post what you play:** one line when you launch a game from the theme ("**Name** started playing **Game** (System)"); the same game again within ten minutes isn't posted.
- **Never spam:** a burst of unlocks is one message (the first five named, the rest counted); one post every three seconds at most; nothing is posted twice (the last 400 are remembered, and marked before sending, so a failed post isn't retried later); Discord's "slow down" (429 with `retry_after`) is waited out and that post sent again. Mentions are switched off, so a title with an @ pings nobody.
- **The URL is never logged.** The log has `[discord] post -> <status>` and how many were queued, nothing else.
- Welcome's Discord chip is bright once a webhook URL is set.
- Harness: `tools/harness/fake_discord.py` (answers 204, 429 once on request, 404 for another webhook; writes each post's body to its own log).

## build 214

Fixes to Xbox social (build 212) from a device's screenshot and log.

- **"[object Object]" as the author of every Xbox item.** Root cause: a real activity item has no name at its top level, only `authorInfo` (an object) and `userXuid`; the name reader took the object and turned it into text. The name and picture now come from inside `authorInfo` (modernGamertag / gamertag / name; imageUrl), else from your friends list by `userXuid`, and the reader takes only text or numbers, never an object. `[xbox] authorInfo keys: …` is logged once.
- **No pictures.** Two causes, both in the log:
  - "SSL handshake failed": `http://images-eds.xboxlive.com/…` was turned into `https://` on the same host, which has no valid certificate. Its https twin is used instead (`images-eds-ssl.xboxlive.com`; `image-ssl.xboxlive.com` for `image.xboxlive.com`), and only hosts known to serve https are changed.
  - "Bad Request" for gamerpics: `…&mode=Padding&format=png` needs a size. `&w=208&h=208` is added.
  - Every Xbox picture now tries, in turn: that address, the same without the padding options, the address as it came; then a plain person tile for a picture of someone (XImg.qml). The rules are in `RetroAchievements/xboxImg.js`, tested by `node tools/harness/test_xboximg.js` with the device's address forms.
  - Cards take `contentImageUri` / `itemImage` / `screenshotThumbnail`; A on a screenshot opens `screenshotUri` full screen (B or A closes).
- **Feed cards:** the caption its author gave it (`ugcCaption` / `itemText`) and its likes, where there are any.
- **Welcome's Friends, Following and Followers count every connected service**: RA's, Steam's friends list, and Xbox's people (you follow each other / you follow them / they follow you), with "on N services" under them. Steam's and Xbox's lists are read when Welcome is shown.
- **Whose page Social is:** with Show on one service, the header's name, picture and score are that service's you (Xbox: gamertag, gamerpic, G); on All it follows Settings' "Profile shown on Home", as Gaming's does. Welcome's big name, picture and score follow that setting too (they were always RetroAchievements').
- **Who's in a game, per title:** from each friend's `presenceDetails` and `presenceTitleIds`, so a game's Social finds a friend in it even when it isn't their main title. `[xbox] people filled: titleHistory n/N; titleSummaries n/N; …` is logged once, to see whether friends come with what they've played.
- **Binding loops in the log** (`RAGamingTab.qml` "visible" and "local"): the Gaming list was rebuilt from inside the binding that reads it (its source is first worked out there), and the library index was written as a property from inside the lookups that read it. The rebuild is deferred and the index kept out of a property.
- Harness: the fake OpenXBL server's people and activity items are in the device's shapes (authorInfo, `/image?url=…&mode=Padding…` addresses), and its picture route refuses Padding without a size, as the real one.

## build 213

Step 4 of docs/HUB_PLAN.md, first part: Twitch. Tested against the harness's fake Twitch only.

- **Settings › Account › Twitch.** Your own app's Client ID (the page says how: dev.twitch.tv, Client Type Public), Sign in and Sign out. Sign in is Twitch's Device Code Grant: it shows a code to enter at twitch.tv/activate on your phone or computer and waits; no browser on the device, no secret. The theme asks only for `user:read:follows`. The token is kept in api.memory and renewed by itself; Sign out forgets it. Tokens and codes are never logged (`[twitch] <call> -> <status>`).
- **Social: "Live on Twitch (N)"** in the rail: the channels you follow that are live, with the game, viewers and title. A opens the stream in the Twitch app or the browser. Read when Social is shown and every two minutes while it's open.
- **A game's Watch: who's streaming it now**, as thumbnails marked LIVE with the channel and viewers, the channels you follow first; A opens the stream. A "Streams" entry joins the filter. The game is matched by its exact name on Twitch, so a title Twitch spells differently has none. Asked when a game opens (two requests the first time, kept five minutes), so Watch can be there for streams alone.
- **Welcome: a connected-accounts row** where the console shows its linked-account icons: a chip each for RA, Steam, Xbox, Twitch and Discord, bright when set up, dim when not. Shown, not focusable. Twitch and Discord have no icon of the theme's own (their logos aren't ours to draw): the chip is the name, with your file before it when there is one (`assets/images/sources/twitch.png|svg`, `discord.png|svg`). The Twitch picture that was shown there before, set up or not, is now that file.
- Harness: `tools/harness/fake_twitch.py` (the device-code sign-in and four Helix calls).

## build 212

Xbox social, through OpenXBL. Build 210's test on a device showed `friends`, `activity/feed` and `achievements/stats/<titleId>` all answer on the free plan; this builds on those three. Only the start of each reply was seen, so field names are read tolerantly and logged once to be corrected: `[xbox] people[0] keys: …`, `[xbox] activity[0..2] type=… keys: …`, `[xbox] stats for <titleId>: name=value, …`.

- **Social: Xbox friends in the merged list**, with the Xbox logo. Who's in a game comes with the friends list itself (presenceState, presenceText, presenceDetails), so "Playing now" costs no request per friend.
- **Social's feed: your Xbox activity feed.** Friends' achievements, screenshots, game clips and posts, each card's header the item's picture. "Played" and other items with nothing to show are left out.
- **Show: All / RetroAchievements / Steam / Xbox** (whichever are set up). Social is there with Xbox alone too.
- **An Xbox game's Social tab:** Playing now (friends whose presence is this title) and Friends who play (friends with an unlock, screenshot or clip from the title in your activity feed). Each friend's own title history would say more, at a request a friend: not asked, no button for it yet.
- **An Xbox game's Feed:** the activity feed's items from that title first, then the Xbox Wire stories and Store pictures as before. X reads the feed again there now, so Refresh is back in the pill for it.
- **An Xbox game's Stats:** "Time played" from Xbox's own stats for the title (MinutesPlayed), as the console shows it, and any other stat it returns with a number.
- **Requests:** friends and the activity feed at most every five minutes each, and only while Social or an Xbox game's page asks (X asks again, at most every 30 seconds); a title's stats once a day. Settings › Account › Xbox › Test connection's line shows how many of the hour's requests are left.
- OpenXBL sign-in only. The test and its Copy results stay as they are.
- Harness: the fake OpenXBL server answers these routes in the device's shapes (peoplehub people, activityItems, the "Hero" stats group), with made-up people.

## build 211

- **Gaming headers show only the emblem files** (All, RetroAchievements, Steam, Xbox); the theme's own drawn emblems are the fallback for a missing file, nothing else.
  - Mythic: `emblems/xbox/mythic.png` on all four, whatever the count. Build 204's rule (our bare star at 0) is gone: that was the drawn star seen on Xbox and Steam.
  - Trophy: `emblems/xbox/trophy.png` on all four (it already was).
  - Points medal: Xbox the `gamerscore_<n>` files (G), RA `emblems/ra/medal` (P), Steam `emblems/steam/medal` (S). **All** now uses RA's P medal: its first figure is your RetroAchievements points ("Total points", the next 5,000 and your RA rank), not a combined number. With RA not signed in, All is Steam's or Xbox's header and takes that medal.
  - The small points glyphs elsewhere (Home's profile badge, list cards, Social rows) are their own icons and are unchanged.
- **Fix: opening Settings logged "Unable to assign … to QString" once per row** (SettingsScreen.qml, the row's `pagesItem`). A page whose rows have no `item` field found some other `item` up the scope, an object, and tried to store it as text. Only the "show on these pages" rows use that value, and theirs is a string, so no row's text was wrong; the warning is gone. The "Connections … deprecated" lines beside it are the old-style handlers the theme uses on purpose (stock Pegasus's Qt), not errors.
- **Test social features is harder to lose:**
  - The last result is kept (api.memory) and is still on the row after a restart, with when it ran.
  - **Copy results** (the row under it) puts the full lines on the clipboard, as the keyboard's COPY does.
  - The panel on the right scrolls with LB / RB when what it shows is longer than it (any description, not just this one).
- Harness: `FAKE_MYTHIC=0|1` on the fake servers sets every source's Mythic count to none or some.

## build 210

Step 3 of docs/HUB_PLAN.md: finding out what OpenXBL's social routes answer, before anything is built on them.

- **Settings › Account › Xbox › Test social features.** Asks eight candidate OpenXBL routes once each, one after another (eight requests of the hour's 150; it stops if the limit is reached): `friends`, `presence`, `<xuid>/presence`, `activity/feed`, `dvr/gameclips`, `dvr/screenshots`, `player/summary` and `achievements/stats/<titleId>` (your most recent title; not asked until Achievements › Xbox has been opened once). The paths are guesses from OpenXBL's route list: a 404 is an answer too.
- For each it shows the route, the status and the first 160 characters of the reply. The log has the same with the reply's size and top-level keys: `[xbox] probe <route> → HTTP <status> (<bytes>) keys: … → <first 160 characters>`, then `[xbox] probe done: N of M routes answered 200`. The key never appears. Nothing from these replies is kept or shown anywhere else. The first 160 characters of a friends reply will have a friend's gamertag in it.
- OpenXBL sign-in only (the Microsoft sign-in has no such routes here).
- Harness: the fake OpenXBL server answers the probe's routes with made-up shapes (some 200, one empty, some 404).

## build 209

Step 2 of docs/HUB_PLAN.md, second part: a game's Feed and Social, and step 1's two leftovers. The Steam parts were tested against the harness's fake server only.

- **A game's Feed tab** (RAGameFeed.qml): cards, newest first, the picture filling the card. The tab is only there when there's something in it. A game's tabs are now Welcome · Feed · Progress · Stats · Social · Watch, each but Welcome, Progress and Stats only when it has something to show.
  - Steam: the game's news (`ISteamNews/GetNewsForApp`: title, excerpt, date), kept an hour. A opens the story in the browser.
  - RetroAchievements: the game's comment wall (`API_GetComments`), its latest masters (`API_GetGameRankAndScore`, t=1), and this week's unlocks in it by you and the people you follow (from Social's feed when it has been read).
  - Xbox: the console's feed is the game's club, which we can't read. Shown instead, labelled as what they are: Xbox Wire stories that name the game (Home's news, already fetched) and the Store's screenshots of it (the catalog lookup the page already makes). No new request.
- **A game's Social tab** (RAGameSocial.qml), in place of the general Social page it showed before:
  - RetroAchievements: Top players (the game's high scores, one request, kept a day), you highlighted; above them anyone you follow who unlocked something in the game in the last half hour. A opens a player's card.
  - Steam: Playing now (friends in the game) and Friends who play (friends who own it, with hours played and when last). Their libraries are read once a day, one `GetOwnedGames` per friend a second apart, at most 150 friends, public profiles only; only the games you have too are kept.
  - Xbox: not offered (no friends route has been tested: step 3).
- **An Xbox game's Watch** falls back to the Store's screenshots when your copy has no pictures.
- **The header folds on Stats** to the game's icon, title and tabs from the third row of tiles down, as Progress does from its third achievement. Feed, Social and Watch have that short header all the time.
- **Refresh in the pill:** every tab was gone through. X does nothing on a game's Watch and on an Xbox game's Feed; Refresh is left out there and stays everywhere else (where X reads the page again).
- **RetroAchievements and Steam medals:** the theme now ships the author's own P and S medals (`assets/images/emblems/ra/medal.png`, `steam/medal.png`, 163×163), drawn at the Xbox medal's size and turned to your accent like it. Delete a file for the theme's own drawn medal.
- Harness: the fake servers answer Steam news, RA comments and high scores, and Store screenshots; the news fixture has a story naming a fake Xbox game.

## build 208

Step 2 of docs/HUB_PLAN.md, first part: Steam beside RetroAchievements on Social. Tested against the harness's fake Steam server only (no real key here).

- **Steam friends on Social.** Your Steam friends list (`GetFriendList`, kept an hour) with names, pictures and what each is doing now (`GetPlayerSummaries`, 100 people a call; read when Social is shown, on Refresh, and every two minutes while the page is open).
- **One list.** Friends is RetroAchievements' (people you follow who follow you back) and Steam's together, with the source's logo on each person when both are set up: in a game first, then online, then by name. A dot on the picture says in a game (bright) or online (gray).
- **Playing now (N)** in the rail: Steam friends in a game, and anyone you follow on RA who unlocked something in the last half hour (RA has no "in a game" without a request per person; the feed already has this).
- **Recent unlocks.** Steam has no friends' activity feed, so the feed adds what a friend unlocked in the last 7 days in the game they're in right now (one `GetPlayerAchievements` each, at most eight friends, kept ten minutes). The card's picture is the game's (the Web API gives a friend's unlock no icon).
- **Show: All / RetroAchievements / Steam** at the bottom of the rail (A steps through them) filters the feed, Playing now and Friends.
- **Steam without RetroAchievements:** Social is there with Activity feed, Playing now and Friends.
- A private Steam friends list (Steam answers 401) says so under the rail, with where to change it.
- A on a Steam friend does nothing yet: the player card is RetroAchievements'.
- **Fix:** with Steam or Xbox only (no RA sign-in), a game's Watch tab was covered by the "this page is RetroAchievements'" message.
- Harness: the fake Steam server has a friends list (seven people, two in a game, one private), their summaries, libraries and unlocks.

## build 207

Step 1 of docs/HUB_PLAN.md, second part (nothing here needs a sign-in).

- **A game's Watch tab** (RAGameWatch.qml), after the console's: the media of your copy of the game in Pegasus (its video, screenshots, title screen and fanart). A RetroAchievements game with no picture of yours shows RA's in-game, title and box pictures instead. The tab is only there when there's something to show.
  - A drop-down filters them: Everything / Videos / Screenshots. A filter with nothing in it shows the console's outlined box.
  - The focused video plays in place. It follows the existing settings: no video with Video previews off or while the device is hot; sound as "Game details video preview audio" says.
  - A opens the focused one full screen; Left / Right or LB / RB move through them, B or A closes.
  - The pill has no Refresh there (X does nothing on Watch); full screen it shows Previous and Next.
  - The header on Watch is the short one: the game's small icon and title, and the tabs.
- **Your own medals for RetroAchievements and Steam.** New file slots, read like the Xbox ones and turned to your accent by the same shader: `assets/images/emblems/ra/medal_<n>.png` and `assets/images/emblems/steam/medal_<n>.png` (the same 14 milestones as `xbox/gamerscore_<n>`), or one `medal.png` in either folder for every tier. RA's tier is your points; Steam's is achievements unlocked × 10. No files ship: without them both keep the theme's own P and S medals. Files should be the stock green (hue 120; `raFileHue` / `steamFileHue` in XboxEmblems.qml for anything else). Names and sizes: `assets/images/emblems/README.txt`. A file found is logged (`[emblems] using your medal: …`).
- Harness: the fake RA server gives a game a title picture.

## build 206

Step 1 of docs/HUB_PLAN.md, first part (nothing here needs a sign-in).

- **A game's tabs are Welcome · Progress · Stats · Social.** Stats is its own tab (it was a row in Progress's rail): the console's two columns of tiles across the page, under the same header. Social is offered for RetroAchievements games only for now; a Steam or Xbox game has nothing of its own to show there until step 2.
- **Stats shows what each source really has.** RetroAchievements: points with the hardcore and softcore split, RetroPoints, hardcore unlocks, rarest, first and latest unlock. Xbox: Gamerscore, achievements, last played, rarest, first and latest unlock. Steam: time played, and now the game's own named stats (`GetUserStatsForGame`, up to eight that the game gives a display name; logged as `[steam] stats for …`).
- **The small game icon and title sit at the top left on every tab of a game** (Social too), in place of your avatar.
- **Settings › "A game's page header": Game art / Plain** (default Game art). Plain is the console's dark band.
- **B on any tab of a game goes back to where the game was opened from** (from a game's Social it left the whole screen).
- Harness: the fake Steam server answers `GetUserStatsForGame` and lists stats in its schema.

## build 205

- **docs/CONSOLE_AUDIT.md:** every difference found between Esteban's ten console photos (now in `docs/reference/console/`, named by screen) and the theme's matching screens, each marked done, fix next, plan, can't or ours. It includes what the console's Mythic card shows: the base game's achievements only (0/52 of 133), and what each source gives us to tell those apart.
- **docs/HUB_PLAN.md:** research and options for a merged Social page, "Friends who play", Feed, Watch and Stats tabs, Twitch (the Device Code Grant) and Discord (a webhook and the server widget; no sign-in is possible), with what was verified against each service's documentation and what wasn't. Mockups in `docs/mockups/`.
- **From the audit:**
  - Xbox achievement rows: a small lock under the percent in place of the word "Locked".
  - The focused rail row is the bright accent, as the focused tab.
- **Log:** opening an Xbox title logs its achievements' field names and how the list splits by `productId` (`[xbox] achievement fields …`), to find out whether add-on achievements can be told from the base game's.

## build 204

- **The trophy and Mythic emblem pictures are the standard for every source.** Total achievements' trophy and the Mythic emblem (header, a game's Mythic card locked and unlocked, the achievement pop-up) come from the files in `assets/images/emblems/xbox/` on RA, Steam, Xbox and All, turned to your accent. The points medal stays the theme's own for RA (P) and Steam (S): the file medals have a G in them, and the artwork isn't altered.
- **Mythic at 0 is a bare star** (the theme's own), as the console shows it; the ringed emblem once you have one.
- **Social's activity cards:** the achievement's picture is the card's whole header, edge to edge, as on the console's feed cards (the badge whole in the middle, its edge colors carried out to the sides), with who and when over it and the achievement under it.
- **Closer to the console (from Esteban's photos; the full list is docs/CONSOLE_AUDIT.md):**
  - Header labels in sentence case: "Total gamerscore", "Total achievements", "Total points", "Steam completion".
  - Xbox: a small G before "N until next milestone", and the next milestone's small medal at the right end of the bar.
  - The focused tab is a pill filled with the bright accent (it was a pale one); the selected, unfocused tab keeps its underline.
  - Xbox list cards: the trophy count and the G score in their own columns.
  - Xbox achievement rows: "23.04% of gamers unlocked this" (two decimals, "gamers"), no "Rare" label, and the diamond before the G for anything under 10%.
- **A game's Welcome tab** was checked on every way into a game (the Gaming list, Home's RetroAchievements tile, a details page's RA and Steam buttons): all of them open the game, so Welcome is the game's overview on each. From a details page, while RA is still looking the game up, it now shows that game's title instead of "Loading…".

## build 203

Xbox header: the Total Achievements trophy from Esteban's picture.

- **File:** `assets/images/emblems/xbox/trophy.png`, cut from the picture he supplied (cropped, the dark background keyed out, nothing redrawn). It replaces the theme's own trophy on the Xbox header only; RA, Steam and All keep the theme's.
- **Color:** the picture came from a console set to a blue accent, so it is always turned from its blue to your accent (the same shader as the medals), pale under a gray accent.
- **Sharpness:** the source is soft at its full 800 px but is drawn at about 150 px, where it reads clean. Remove the file and the theme's own trophy comes back.

## build 202

- **The Xbox emblem pictures follow your accent color,** as the console's do and as the theme's own emblems already did (those are drawn from the accent). With a blue accent the Gamerscore medal and the Mythic emblem stayed green beside a blue trophy.
  - **How:** the files aren't changed. Where one is shown, it's drawn through one small shader pass (RetroAchievements/XboxEmblemTint.qml, an Image's `layer.effect`) that turns every pixel's hue by one angle, so the picture's main hue lands on your accent's and its own range of hues moves round with it.
  - **Kept:** each pixel's brightness. White and gray pixels (highlights, the G) stay as they are; the change fades in with a pixel's saturation.
  - **Saturation** follows your accent's: a gray or very pale accent gives a gray or pale emblem.
  - **Stock Xbox green:** nothing changes, and the shader pass isn't used at all.
  - **Where:** the Xbox header's medal and Mythic emblem, a title's Mythic card and the achievement pop-up. The locked Mythic emblem is gray and stays as it is.
  - The pictures' own hues, measured from the files: 120° for the 1K–10K medals, about 150° for 20K–500K and the Mythic emblem, about 109° for 1M–5M. Each is turned from its own, so a teal medal doesn't come out indigo under a blue accent.

## build 201

- **One prompt pill on every screen.** The console's pill (dark rounded plate, bottom right) was on Home, My games & apps and Settings; the rest still had the old bar. Now it's everywhere:
  - **Achievement pages** (Welcome, Social, Gaming, Awards, a game's Welcome and Progress) drew their own prompt rows. They hand their prompts to the theme's pill instead, so they look and sit the same as everywhere else.
  - **Game details** and the other screens on the shared bar get the pill too.
  - **Library search results:** their Open / Back prompts are in the pill style, bottom right.
- **"Guide Menu" is "Guide"** in the prompts.
- **Discover:** its pill shows all four of its prompts, A Launch · X Hide · Y Game Details · B Back, and no Guide prompt (the button still opens the Guide).
- **Nothing is reserved for the prompts any more.** Content runs to the bottom of the screen and the pill floats over it.
  - Lists (Gaming and its leaderboards, a game's achievements and stats, Social, Awards, the Welcome awards panel, Settings) keep the room as padding inside the scroll area, so the last row comes up clear of the pill instead of being cut off by a shorter viewport.
  - Pop-ups (a player's card, a leaderboard) center on the whole screen.
- **Home keeps its "prompts showing: rows 45 px higher" rule.** The console's Home has no pill, so there's nothing to copy; with ours showing, the lower position puts the pill over the fourth promo tile's label. Hide button help still gives the console's exact position.
- Not renamed: the Guide menu's entry in Settings › Status bar ("Guide menu"), which is the name of that page, not a prompt.

## build 200

- **Xbox header emblems from picture files.** The theme doesn't draw Microsoft's emblems; it shows the files in `assets/images/emblems/xbox/`, cut from pictures Esteban supplied (cropped, the background keyed out, nothing redrawn: tools/emblems_cut.py). A missing file falls back to the theme's own emblem, and any file can be replaced. assets/images/emblems/README.txt has the names and sizes.
  - **Gamerscore medal:** `gamerscore_<n>.png` for the 14 milestones (1K, 3K, 5K, 10K, 20K, 35K, 50K, 75K, 100K, 200K, 500K, 1M, 3M, 5M). The header shows the highest one at or below your Gamerscore; below 1,000 it's the 1K medal, dimmed.
  - **Under the number:** "N until <next milestone>" with the thin bar running from the last milestone to the next, as RA's "until 25,000".
  - **Mythic:** `mythic.png` (unlocked) on the header's Mythic Achievements and on a title's Mythic card once it's 100%; `mythic_locked.png` on the card until then. Same in the achievement pop-up.
- **Steam's first emblem** is the theme's own medal with an **S** (it was the achievements gem, the same as its second). RA keeps its P. The theme's G medal remains as the stand-in when the Xbox medal files are missing.
- The header's and the Mythic card's emblems are decoded at the size they're drawn (they were decoded for a smaller size and scaled up on 1080p screens).
- **Not included:** the trophy hexagon. The picture supplied for it is a blurry, blue-tinted photo crop, so Total Achievements keeps the theme's own trophy emblem until there's a clean file.

## build 199

- **Fixed: another game's art on an Xbox (or Steam) page** (Halo: The Master Chief Collection showing 007 Nightfire's hero and icon).
  - **Cause:** the Progress page takes its hero, box art and Launch button from your Pegasus copy of the game. It tried the game you last looked at in Pegasus first, and counted it as "this game" when its RetroAchievements id equaled the page's. A Steam or Xbox page has no RA id (0), and an unpaired library game has none either (0), so 0 = 0 matched: whatever game's details you had opened last lent its art, and its Launch button, to every Steam and Xbox page. It came and went with what you'd looked at before.
  - **Now:** for a Steam or Xbox game only the whole normalized title can match your library, the last-looked-at game included. Never an id of 0, never a partial title.
- **Every late reply is checked against the game on screen.** The page records whose game it shows (`ra:<id>`, `steam:<appid>`, `xbox:<titleId>`). A reply for a game opened before, from any source, is dropped and logged ("dropped a late reply…"). Until now each source only checked its own last game, so a slow Steam reply could land on an Xbox page opened after it, and an Xbox title's late failure text could land on the next title.
- **Xbox header: banner art first,** so less is cut away.
  - From the title history's pictures and Microsoft's catalog, by purpose: SuperHeroArt › TitledHeroArt › BrandedKeyArt › Hero › FeaturePromotionalSquareArt (cropped) › Screenshot, then the blurred box art. The catalog's picture is used when it's a better kind than the history's.
  - The banner keeps its shape across the strip and is cut from near its top (a fifth of the overflow above, the rest below), not from its middle.
  - Logged as `[xbox] hero <title>: <purpose> WxH`.
- **Xbox 360 achievement rows:** the 64 px tile at twice its size, straight on the row: no lighter plate behind it, the icon and text areas are one color. The pop-up does the same at three times. Smoothing stays on: without it the tiles' anti-aliased edges turn to stairs.
- **Harness:** `SLOW_TITLE=<titleId>:<seconds>` makes fake_xbox.py answer one title late (open it, go back, open another).

## build 198

- **Gaming pills:** the four source buttons are now equal in width and together span what the console's three quick buttons do (about 62 % of the list's width, measured from Esteban's console photo).
- **RetroAchievements pill:** just the RA lettermark, no label beside it (when a logo file is supplied; the placeholder keeps its label).

## build 197

Source logos from Esteban's files on the Gaming pills and badges.

- **Files added** in `assets/images/sources/`: `ra.png` (the RA lettermark he supplied, trimmed), `steam.png` (the emblem cropped out of the Steam logo he supplied, without the wordmark) and `xbox.png` (the theme's existing sphere + "XBOX" logo).
- **Wide logos:** a logo wider than 2.2:1 is a mark with its wordmark. On the Gaming pills it is drawn whole and the pill drops its own label (the Xbox pill is now just the logo). On card badges and a game's Welcome line only its left square shows (the sphere).
- **Other logos** are drawn at the full height and their own width, so a lettermark like RA's isn't shrunk into a square.

## build 196

- **A game's Welcome tab is the game's overview,** as on the console's game hub. While a game is open (Welcome · Social · Progress), Welcome showed your own welcome page; now it shows the game, for RetroAchievements, Steam and Xbox games alike. RetroAchievements/RAGameWelcome.qml.
  - **Top, on your accent color:** the game's box art, its title, where it's from (system and source) and how far you are.
  - **Buttons:**
    - **Add to Home / Remove from Home** and **Launch game**, when the game is in your Pegasus library.
    - **See on xbox.com / See in Steam Store / See on RetroAchievements** opens the game's page in the browser. For Xbox it's the game's Store page when Microsoft's catalog has it, else a search for its name.
    - **Refresh** reads the game again (X does too).
  - **Below, on a darker area:**
    - **Recent activity:** your last unlocks in this game, up to four, with their art, name and how long ago.
    - **About this game:** the description, then developer, publisher, release year and genre. Your library's metadata comes first; what it lacks comes from the source: Microsoft's product catalog (Xbox), the Steam Store's appdetails (no key needed), or RA's game info (no description there).
  - Missing pieces are left out: no library copy means no Add to Home or Launch; no description says so.
  - **Keys:** Left / Right along the buttons, Up to the tabs, B back to the list (or the details page the game was opened from), as from Progress.
- **Xbox:** the catalog lookup added in 193 for hero art now runs once for every opened title and also keeps the description, developer, publisher, release date, category and Store product ID.
- **Harness:** fake_xbox.py has an Xbox title that's also in the test library and answers the catalog lookup by title ID; fake_steam.py serves the Store's appdetails (none for one game); fake_ra.py's game info has developer, publisher, genre and release.

## build 195

- **Achievements header, per source.** Every source now has the same three emblems.
  - **Xbox:** Gamerscore on the points medal with a **G** (our own medal art; only the letter changes), Total Achievements (new for Xbox), and Mythic Achievements in place of "Completed Games".
    - Total Achievements shows what you've unlocked across your titles. "Of how many" is shown for all titles when Xbox's history has every total; otherwise for the games whose totals are known (the history leaves many at 0 until a game's page has been opened).
    - **Mythic, for an Xbox title:** every point of its Gamerscore earned. The title history has both numbers for every title, so the count covers games you've never opened. It's the same rule that makes a game's card Mythic in the list.
  - **Steam:** Steam Completion (its achievements gem; Steam has no points), Total Achievements, and Mythic Achievements in place of "Perfect Games" (every achievement unlocked).
  - **RA** and **All** are unchanged (All already said Mythic).
- **Gaming's row is just All · RetroAchievements · Steam · Xbox,** with more room each. The quick buttons are gone:
  - **Closest to mastery** is a sort: the highest percent first among games that aren't finished, finished ones after them.
  - **Recently unlocked** is the "Last played" sort it always was (a game's last unlock where the source gives it).
  - **Mythic** is under Filter › Status, as before.
- **Source logos you can replace.** The buttons, and each card's badge under All, use `assets/images/sources/all|ra|steam|xbox` `.svg` or `.png` when you put one there, else the theme's placeholder. Your file is drawn in its own colors. They're looked for once, when the theme starts. README › Customizing with your own images › Source logos has sizes and colors.

## build 194

- **Fixed: the Xbox games list showing lower numbers than Xbox's title history** (360 games at "0/50 · 0/1,000 G", 0%).
  - **Cause:** opening a game's Progress page wrote that page's counts over the title's entry in the games list and saved them. Until 191 that path was never reached for 360 games (they were served the saved empty lists); from 192 it is. A list read with fewer unlocked than the history knows then lowered the list's numbers: the whole-list route's unlocked flags are placeholders, and the earned route can come back short.
  - **Now:** each title keeps the title history's own numbers apart, and nothing overwrites them. What a Progress page read is saved beside them (`Xbox: seen`), and the games list shows the higher of the two, never less than the history. Totals the history leaves at 0 come from the page's list.
  - Titles saved by earlier builds are read again from the history at once.
- **Progress page header:** it never shows less than the title history either. When the list read for the page has fewer unlocked or less Gamerscore, the header shows the history's figures and percent, and a note beside the count says so ("Xbox history: 21 unlocked, 545 G (this list: 1, 10 G)").
- **Log:** every page load logs both, e.g. `[xbox] Fable II: history 21/66 545G, merged 1/50 25G`.
- **Harness:** fake_xbox.py adds a 360 title whose history says 21/66, 545/1,350 G while its routes give 1 of 15, and changes another so its history says 0 while its list has 1. On 193, opening the first lowered its list entry to 1/15 · 10/200 G; on 194 it stays 21/66 · 545/1,350 G · 40%.

## build 193

- **Xbox pictures are sharp.** On the device every Xbox picture looked low-res. The cause was the theme decoding them small, not the links:
  - **Achievement art:** Xbox One/Series art (wide, full size) was decoded at 64×64 like an RA badge, then stretched across the 16:9 panel. It's now decoded at the panel's size and cropped. The achievement pop-up does the same.
  - **Hero:** decoded at 640 px wide for a strip as wide as the screen. It now follows the strip's width.
  - **List art:** decoded at no more than 300×214, now big enough to cover its frame at the screen's size (never less than before).
- **Links:** Microsoft image links load over https (the title history sends http). `store-images.s-microsoft.com` is asked for the width it's drawn at (`?q=90&w=`: 600 for box art, 1920 for heroes); without that it sends the original, up to 3840×2160.
- **Hero art for titles that have none in their history:**
  - It comes from Microsoft's product catalog: `displaycatalog…/v7.0/products/lookup` by `XboxTitleId`, then (360 titles) by `LegacyXboxProductId` = the history's `bingId`. No sign-in is needed and it doesn't count against OpenXBL.
  - It picks SuperHeroArt › TitledHeroArt › BrandedKeyArt › FullScreenPromotionalImageArt › wide Screenshot › wide Hero.
  - Results are saved per title (misses for a week).
  - Until art is found, or when there isn't any, the box art is shown blurred and dark behind the sharp box art at the top left, never stretched sharp.
- **Xbox 360 achievement tiles** are 64×64 at the source; no larger version is known. They're drawn near that size (72 on the theme's 1080p scale) centered on a plate, as the 360 showed them, not blown up to the panel. The pop-up does the same at 96.
- A game that's also in your Pegasus library already uses your box art and fanart (list and Progress page).
- **Harness:** fake_xbox.py's pictures have real sizes (hero 1920×1080, achievement art 1280×720, 360 tiles 64×64, box art 1080×1080) and fine lines and a size label, so decoding too small shows. It also serves the catalog lookup (OpenXbox's recorded legacy lookup, MIT) for the 360 title that was also played on One/Series.

## build 192

- **Fixed: Xbox 360 games (Fallout 3, Fable II…) showing "No achievements for this game" with no diagnostics.**
  - **Cause (from Esteban's log):** build 190 read 360 titles from the modern route, got 200 with an empty list, and saved it. Build 191 then served that saved empty list ("not played since"), so the x360 routes were never asked and nothing showed as failed.
  - **Saved data dropped and keys bumped** (`Xbox: ach2`, `Xbox: fail2`, `Xbox: route2`). An empty list is never saved or used.
  - **An empty 200 is a failure** when the title list says the game has achievements; the next route is tried.
  - **One loader for every OpenXBL title, at most 3 requests per open or Retry:**
    - 360: x360 → player-title → x360 with `?maxItems=1000` (if x360 was 200-empty) → modern.
    - Modern: modern → x360 → player-title, so a 360 title taken for modern still reaches the 360 routes.
    - The route that worked is remembered per address and kind.
  - **360 detection** also takes Xbox360 among the devices with `pfn` null: a 360 game later played on One/Series, like the device's Fable Anniversary. The kind and the field that decided it are kept per title, and up to 12 such titles are logged with their raw `achievement` object.
  - **Tolerant reader:**
    - a bare array, `achievements` / `Achievements` / `items` / `Items`, or `titles[0].achievements`;
    - under `content`, nested or as a JSON string inside the JSON, else the raw text;
    - keys lower-cased on the first letter, so contract-1 and contract-2 fields read alike.
  - **Diagnostics whenever a list is empty, whatever the reason:**
    - the build, the title, its kind and why, and the title list's numbers;
    - one line per request: route, status, bytes, achievements read, first 160 characters of the body;
    - or why nothing was asked: rate limited, failed less than an hour ago, no XUID.

    The same lines go to lastrun.log as `[xbox]`.
  - **Retry** (X, or the button on the empty page) clears the title's saved list and failure and asks again. **Copy diagnostics** (A, or the button) copies the block.
- **Harness:** fake_xbox.py adds two titles.
  - A 360 title also played on One/Series (pfn null, no mediaItemType). The modern route is empty, x360 is a JSON string inside `content` with capitalized keys, and player-title is `content.titles[0].achievements`.
  - A 360 title whose x360 route is empty without `maxItems`, with the list under `items`.

  Each title request is logged with a per-title count: Arcade Ghost uses 3 requests on open, 3 on Retry and none on reopening within the hour.

## build 191

- **Xbox 360 games now show their achievements (OpenXBL).** Modern titles worked on the device; 360 titles came back empty, because OpenXBL keeps them off the modern route.
  - **Detected** from the title list: `mediaItemType` Xbox360Game / XboxArcadeGame, achievement `sourceVersion` 1, or devices only Xbox360. One raw 360 entry and one modern entry are logged as `[xbox] title entry (…)`, to check the real shape on the device.
  - **Routes, as other OpenXBL clients found on live accounts:**
    - `/v2/achievements/x360/<xuid>/title/<id>`: what you earned, with real dates.
    - `/v2/achievements/player/<xuid>/title/<id>`: the whole list, with placeholder unlocked flags.
    - Both are merged by achievement id. The modern route is the last resort.
  - **Request limits:** at most 3 requests per title. The route that worked is remembered per OpenXBL address, and a title that gave nothing isn't asked again for an hour.
  - **The 360 shape:** name, description / lockedDescription, Gamerscore, unlocked, timeUnlocked (placeholder dates before late 2005 count as "date unknown"), imageId and isSecret. Lists are followed through `pagingInfo.continuationToken`, up to 4 pages; modern titles get this too, so a game with more than 32 achievements is complete. Icons come from the classic `image-ssl.xboxlive.com` tile URL, falling back to the game's image.
  - **Earned list only:** the page shows those, notes "Locked achievements aren't available for Xbox 360 games", and counts progress by Gamerscore (never "every achievement unlocked").
  - **Nothing at all:** the Progress page lists each reply ("Xbox replied: <route> → <status> <first 120 characters>"), and the same lines go to lastrun.log as `[xbox]`.
- **Fixed:** with Xbox as the only source, the Xbox list could stay empty on first load: a Connections on xboxData missed the list's update. It's a binding now.
- **Harness:** fake_xbox.py serves the x360 and whole-list routes (from OpenXbox's recorded 360 responses; the whole list in pages of 10), with three 360 titles:
  - both routes answer;
  - only the earned route answers;
  - nothing answers.

  `image-ssl.xboxlive.com` points at the fake server too.

## build 190

- **Xbox: your profile and achievements, beside RetroAchievements and Steam.** Stock Pegasus: XMLHttpRequest, api.memory, no Canvas. RetroAchievements/XboxData.qml.
  - **Settings › Account › Xbox.** Xbox sign-in: OpenXBL (default) or Microsoft (advanced).
    - **OpenXBL API key:** PASTE it; trimmed, masked except the last 4.
    - **Test connection** goes step by step: key, account (trying both OpenXBL addresses), title history. It shows the gamertag, Gamerscore, gamerpic and how many OpenXBL requests are left this hour, or the failing step with its HTTP status and reply.
    - **Sign out / clear** forgets the key and everything saved.
    - The description covers getting a key at xbl.io and the free plan's 150 requests an hour.
  - **OpenXBL** (`X-Authorization`): `/v2/account`, `/v2/achievements/player/<xuid>` and `/v2/achievements/player/<xuid>/<titleId>`; its `{"content":…}` envelope is unwrapped.
    - **Well under the limit:** the profile is read at most every 10 minutes and the titles every 15. A title's achievements are read only when it's opened and played since; the last 20 opened titles are cached.
    - **A 429** shows "OpenXBL limit reached, try again in N min", sends nothing until then, and keeps showing what was saved.
  - **Microsoft (advanced, needs your own Azure app):** the device-code sign-in, built before Esteban's account turned out unable to register an app. It's kept behind the setting.
    - The code is shown big with "Go to microsoft.com/link…", a QR of the link drawn on the device (Global/qrcode.js, a port of Nayuki's MIT encoder; the screenshot's QR decodes), a countdown, and B to cancel.
    - Polling handles pending, slow_down, declined, expired and bad codes.
    - user.auth (`d=`), then XSTS (`http://xboxlive.com`), with the XErr codes in words.
    - A silent refresh on launch or expiry, and a 401 retried once.
    - Client ID validated as a GUID; AADSTS errors in words.
  - **Profile shown on Home** (Personalization › My profile): RetroAchievements / Xbox. Xbox puts your gamertag, gamerpic and Gamerscore, with a G badge, in Home's top-left profile, the RA page header and the Guide. PointsGlyph takes a letter, and there's a fluent/gamerscore.svg.
  - **Achievements:**
    - The source switch is **All · RetroAchievements · Steam · Xbox** (the pills are a little tighter so the quick buttons still fit).
    - Xbox titles open on the Progress page with Gamerscore per achievement (G), rarity when Xbox sends it, and secret achievements hidden until unlocked.
    - Header: Gamerscore, achievements, completed games; All adds Xbox in. The Stats view has Gamerscore.
    - Not set up: the Xbox pill shows how to get a key and an Xbox settings button.
  - **Logging:** `[xbox] <method> <call> -> <status> (<bytes>)`, plus the start of the reply on failures, with tokens redacted. The key and tokens are never logged.
- **Fixed:** invisible zero-width characters had been written literally into SteamData's key cleaner; they're escapes now.
- **Harness:** tools/harness/fake_xbox.py (port 8767), with fixtures from OpenXbox's recorded responses (MIT, credited in fixtures/xbox/README.md).
  - **OpenXBL:** a good key, a bad key, and the 429 limit.
  - **Microsoft:** pending then success, declined, expired, XErr 2148916233, an unknown client ID, and the token refresh.
  - fluent/xbox.svg icon.
- **docs/XBOX_PROFILE.md:** what was built, and what only a real account can confirm.

## build 189

- **RA Welcome tab: the console's order.** Your name on top in the small line, then the RA username big, then your points. With no name, or Show your name off, it's the big username line alone.
- **Steam failures you can diagnose on the device.**
  - **Test connection goes step by step:**
    1. **Key** alone (ISteamWebAPIUtil/GetSupportedAPIList), so a bad key is told apart from a profile problem.
    2. **Resolve name**.
    3. **Player summary**.
    4. **Owned games**.
    5. **Achievements** for your most-played game with stats.

    The first that fails stops it. The row says which step and why; the description on the right lists every step with Steam's HTTP status and the first ~120 characters of its reply, key redacted.
  - **Logged in lastrun.log:** every Steam call as `[steam] GET … -> <status> (<bytes>)`, plus the reply's start when it isn't a JSON 200, and the test's steps as `[steam] test …`.
  - **An empty game list** (`{"response":{}}` while Game details is public) is now explained as Steam hiding your games when "Always keep my total playtime private" is ticked, with how to untick it.
  - **The key:** spaces, line breaks and invisible characters a paste brings along are removed, and it must be 32 hex characters (checked before anything is sent).
  - **The profile:**
    - a link's `?…` / `#…` and trailing slash are dropped;
    - a link without `https://` works;
    - spaces are removed from a typed name;
    - custom URL names are matched in lower case.
  - **Error replies:** HTML or a 429 is named for what it is (key refused, rate limited, a web page instead of data). Every call is https.
- **docs/STEAM_SIGNIN.md:** research on signing in by QR code instead of a key.
  - **Possible in principle** over JSON (verify).
  - **The catch:** the token is a full account login, refresh needs posing as Steam's mobile app, and access-token use with the achievement calls is unproven.
  - **Recommendation:** not now; keep the key, which reads your own games even with private game details.
- **Harness:** fake_steam.py's good key is now a real-shaped `0123456789ABCDEF0123456789ABCDEF`, and it serves GetSupportedAPIList.

## build 188

- **No more empty boxes for ✓ and ✗ on Android.** The theme's fonts have neither glyph, so Android drew tofu. They're icons now: Global/StatusMark.qml, fluent checkmark / dismiss, green #5fd36b and red #e06c6c.
  - Steam's Test connection result.
  - The RetroAchievements sign-in line ("Signed in as …" / "Invalid username or API key").
  - The App drawer's chosen-option check (fluent checkmark in your color).
  - The "In <group>" chip on library tiles, which already has its dot, so it drops the glyph.
- A sweep of the Steam and RA files from 185–187 found no other symbol glyphs. "›", "•", "●", "×" and "·" are in the theme's fonts and stay as text.

## build 187

- **Steam achievements beside RetroAchievements, the console way.** Stock Pegasus, no Pegasus X needed.
  - **Source switch:** the achievements page's Gaming tab starts with three pills: **All · RetroAchievements · Steam**. The quick buttons follow after a gap.
    - **All** merges both lists by your latest unlock. Each card gets a small source badge (fluent/retroachievements.svg, fluent/steam.svg).
    - Sort, search and the quick buttons work across both. The Hardcore/Softcore and Subsets filters are RA's, so they leave Steam games out.
  - **Steam games** are listed with the same cards: header art, name, earned/total, percent and bar. A 100 % game wears the Mythic frame, marked COMPLETED.
  - **A Steam game opens on the RA Progress page:**
    - the hero with the game's art, and time played where RA shows points;
    - rows with Steam's icons and rarity (the global percentage, in the console's tiers), unlocked dates with no hardcore/softcore;
    - Stats: time played, last played, achievements, rarest, first/latest unlock, and whether it's in your library;
    - the achievement pop-up without points.
    - **Secret achievements** you haven't unlocked show as the console shows them: "Secret achievement · Keep playing to unlock this secret achievement", greyed, "Locked · secret".
  - **Header totals:**
    - **RA:** points as before.
    - **Steam** (no points): Steam achievements with the percent complete, and perfect games.
    - **All:** RA and Steam added up, each with an "RetroAchievements … · Steam …" line.
    - The top-left profile shows your Steam persona and avatar when Steam is the only source.
  - **Not set up:** the Steam (or RA) pill shows a short how-to and a settings button that opens Settings › Account › Steam. With Steam only and no RA sign-in, the page opens on Gaming · Steam, and Welcome and Social say they're RA's.
  - **Linked to your library:** if one of your Pegasus games has a Steam game's title, Game details gets a Steam button for its progress, and B goes back to Game details. Steam's Progress page offers Launch game for that copy.
  - **Lazy loading:** the overview is read when you open the page, at most every 15 minutes. A game's counts are read again only when you've played it since, and a game in full when you open it. One request at a time.
- **docs/XBOX_PROFILE.md:** the plan for an Xbox source.
  - **OpenXBL:** still running; the free plan is 150 requests an hour, with a key from the xbl.io dashboard after phone verification.
  - **Direct Microsoft sign-in:** the device code flow, then user.auth and XSTS with no request signing. The client-id question is covered.
  - **Recommendation:** our own Azure app registration with device code, with OpenXBL as the fallback.
- **Harness:** fake_steam.py's library includes "Hyper Final 41" (also a fake-library title) for the Game details button.

## build 186

- **Steam, step 1: Settings › Account › Steam.** It works on stock Pegasus: XMLHttpRequest and api.memory only.
  - **Web API key** (from steamcommunity.com/dev/apikey; Steam only gives keys to accounts that have spent $5). Masked except its last 4 characters.
  - **Steam profile:** a SteamID64, a profile link (`/profiles/<id>` or `/id/<name>`) or a custom URL name. Names are resolved with ISteamUser/ResolveVanityURL.
  - **Test connection:** shows your persona name, avatar and game count, or the exact reason it failed. The reasons: a bad key (Steam's 403 page), a private profile, private game details (GetOwnedGames answers an empty response), no such custom URL, the network, Steam busy or down. The row's line is cut short, so the full result opens the description on the right.
  - The page says how to get a key and that Privacy › Game details must be Public.
- **RetroAchievements/SteamData.qml, the data layer:**
  - Player summary and owned games (with app info and played free games).
  - Per game: the schema, your achievements and global percentages (rarity, read as a number or a string). It fills the model the RA Progress page reads, with `Source: "steam"`.
  - Cached in api.memory with timestamps. The overview is read at most every 15 minutes, and a game's counts are read again only when you've played it since. Requests go one at a time, 120 ms apart.
  - Logged as `[steam] GET <call> -> <status>`; the key is never logged. The achievement screens come next.
- **Icons:** fluent/steam.svg and fluent/retroachievements.svg, in the theme's line style.
- **Harness:** tools/harness/fake_steam.py (port 8766) serves a public profile, a private profile, private game details, a bad key, an unknown custom URL, and games including one with hidden achievements and one at 100 %.

## build 185

- **Your name (Settings › Account › Your name),** as the console's real name. Works on stock Pegasus: the values are kept in api.memory.
  - **Your name:** a text row. It opens the theme's on-screen keyboard, the one the RA key uses. PASTE takes a name copied elsewhere. The keyboard has no focused text field, so Android's own keyboard doesn't come up.
  - **Show your name:** on by default, greyed until a name is set.
  - **Where it shows:** the RA Welcome tab's big line under "username · points", which used to repeat the username. A long name steps down to fit (as far as 60 %) and then elides, clear of the avatar. With no name, or the toggle off, the line is hidden, so the username shows once.
  - **Left as they were, as on the console (gamertag only):** Home's top-left profile, the RA page header, the RA promo tile, the Settings header and My games & apps' rail. The Guide has no profile area (only the RA points status).
  - theme.qml: `yourName`, and `shownName` ("" when hidden).

## build 184

- **An app icon on white gets a white tile.** Chrome's multicolour circle on a white squircle was getting a green tile (183 took the rim's commonest colour).
  - **In general:** if the very edge of an icon's opaque area is mostly white or light grey, the tile is white. The same goes when the rim has no one colour and what lies outside the circle is white. This only applies to icons that fill their square; a white glyph on nothing keeps its fallback.
  - **Overrides (Global/AppColors.qml `overrides`):** a package → colour map, matched against the icon's path, that wins whatever the icon measures. It is seeded with Chrome, Play Store, YouTube and Gmail, all white. Add a line to extend it.
  - A white tile's name text turns dark (AppArt reads the tile colour's lightness, not the old plate's).
  - The cache key is now "App colors 3", so every icon is measured again once.
  - Logged as `[appcolors] <icon> rim #rrggbb [-> override #rrggbb]`.
- **Harness:** the Chrome-like stand-in is now a multicolour circle on a white squircle, as on the device. Without the override it measures white (`rim #ffffff`).

## build 183

- **App tiles: one solid color behind the icon, no more streaks.** Build 181's tiles smeared rays and wedges on device (Files, Chrome, a band across Better xCloud's wide tile).
  - **Cause:** AppSquare carried each icon's edge pixel outward along its own direction, so any detail touching the rim (rays, color segments, a glyph) was stretched into a streak to the tile's edge.
  - **Fix:** AppColors now also averages each icon's rim (the opaque pixels just inside its edge), measured once with the color it already measures and cached under "App colors 2". The tile is filled with that one color and the whole icon sits centered on it at its pre-181 size. If the rim is mostly transparent, the measured color is used. The same applies if it averages near-white on a round icon. If no color holds half the rim (a multicolor circle), the rim's commonest color is used instead of the muddy average.
  - **Where:** Jump back in (unfocused, and focused with the icon above the name bar), group and collection rows, and My games & apps, square, wide and tall. An app with a banner keeps its banner. Same `appIconPx` request and cached decode as before, so nothing pops in.
  - Global/AppSquare.qml is removed.
- **Browse your games: one game's art again.** The tile is back to build 177's look: one game's background art filling it, the controller glyph centered, the label where it was. The four-game collage stays as an option: Settings › Home › "Browse your games: background" = Game art (default) / Collage.
- **Pool genre icon redrawn** as a cue stick crossing an 8-ball (it read as a magnifying glass).
- **Harness:** the stand-in icons now include a Files-like squircle with rays, a Chrome-like multicolor circle and a green squircle.

## build 182

- **Android's Home button (needs Pegasus X with `api.device.homePressed`).** When Pegasus X is the default launcher and already on screen, pressing Home now reaches the theme. On stock Pegasus and older Pegasus X builds nothing changes: the theme connects only when `pgxHome` is true, and stock Pegasus shows no warning.
  - **On Home with nothing open over it:** the Guide opens, or closes if it's already open, as the console's Guide button does.
  - **Anywhere else** (My games & apps, Game details, Settings, RetroAchievements, Discover), or with More options, the news reader, search or the Guide open: it all closes and you land on Home from the top, on Jump back in's first tile, with the library's "where you were" forgotten.
  - Logged as `[home] pressed -> guide|home from <screen>`. Recorded in docs/PEGASUS_X.md.
  - **Harness:** with PGX=1, FakeDevice has the signal and xkeys' `home` token fires it (F12).

## build 181

- **Promo labels one step smaller.** Large is what Medium was (30.0 px, or 28.1 for a two-line headline), Medium is what Small was (25.9 / 24.3), and Small is 5 % under that (24.6 / 23.1). Only `textCurves.promoLabel` changed.
- **Imported Android apps as square tiles.** Launcher icons come masked as a squircle or circle, or on a transparent background. Drawn alone they left the plate showing in the tile's corners (Files, Play Store, Kodi…).
  - A new Global/AppSquare.qml draws them in one shader pass with no offscreen layer. Around the icon, every pixel takes the icon's own colour just inside its rim in that direction, so a blue squircle makes a blue square. Where the icon is transparent there, AppColors' measured colour shows instead. The icon goes on top at full size.
  - A zoomed copy of the icon was tried first; its logo peeked into the corners.
  - **Where:** Jump back in; group and collection rows (AppArt square); and My games & apps (AppArt wide, the icon at 78 % of the height with its colour carried out to the sides; an app with a banner keeps it).
  - **Focused Jump back in tile:** the icon sits whole above the name bar, its surround filling the tile.
  - The texture is the same `appIconPx` request as before, one cached decode per app, so no new decode or pop-in.
- **News tile: no two texts on top of each other.**
  - **Cause, from the device photo:** the story's picture had words of its own ("Rake in…") right where the headline sits, and the light band let them show through.
  - **Fix:** a two-line headline now has a taller, darker band. When the story changes, the old headline fades out before the new one fades in (`fadeLabel`), in step with the picture's 1.8 s cross-fade.
  - Mid-fade frames show the two headlines are never legible together.
- **Sports genres get their own icons:** pool, billiards, snooker, bowling → a cue and ball; golf → a flag; tennis (and table tennis, badminton, squash) → a ball; basketball; baseball (and softball, cricket); hockey; skate, snowboard, BMX, surf → a skateboard. Boxing and wrestling stay fighting. "Pool games" was getting the football.
- **Harness:** `APPPLAYS=1` puts imported apps at the front of Jump back in. `PROMOFAST=<ms>` speeds up the news tile, to catch its fades. The fake Moonlight icon is now a white glyph on transparent.

## build 180

- **Per-element text curves on Home.** The text-size steps stay Small 1.08 / Medium 1.25 / Large 1.5. Some of Home's text now follows its own curve, set in one table, `textCurves` in theme.qml, so each can be retuned or frozen in one place (for example if the Text size option goes).
  - **New helpers next to `fpx`:** `fpxScaleAt(n, scale)`, `fpxLocked(n)` (always the Small size), `fpxAt(n, small, medium, large)` (multipliers on Small), and `fpxCurve(n, name)`. fpx's taper still applies.
  - **Jump back in's tile name:** Small now reads as Large did. Medium and Large grow by the plain step's ratios, capped at 12 % of the focused tile so two lines still fit its name bar. A long title wraps to two lines and ends in "…".
  - **Promo labels and collection rows:** the plain step, unchanged.
  - **Promo pills (GAME PASS) and Back to top:** locked at Small.
  - **RA name and points in Home's header, and Home's status bar text:** Large is what Medium was; Medium is halfway between Small and that. The avatar and the status icons don't change.
  - **Guide menu status line and big clock:** +4 % at Medium and +8 % at Large over Small.
- **News tile: the headline is back**, picture and headline. Only the XBOX WIRE pill is off by default: Settings › Home › "News tile: show Xbox Wire label" turns it on. Build 178's "show headline" setting is no longer read, so a saved value can't hide the headline.

Sizes in px at 1080p, build 179 → 180:

| Element (px at 1080p) | Small before → after | Medium before → after | Large before → after |
|---|---|---|---|
| Top row tile name | 19.3 → 24.8 | 20.6 → 28.7 | 24.8 → 31.0 |
| Promo label (1 line) | 25.9 → 25.9 | 30.0 → 30.0 | 36.0 → 36.0 |
| Promo label (2 lines, news) | 24.3 → 24.3 | 28.1 → 28.1 | 33.8 → 33.8 |
| Promo pill (GAME PASS) | 18.6 → 18.6 | 21.6 → 18.6 | 25.9 → 18.6 |
| Back to top | 25.9 → 25.9 | 30.0 → 25.9 | 36.0 → 25.9 |
| RA header name | 27.5 → 27.5 | 31.7 → 29.6 | 37.8 → 31.7 |
| RA header points | 24.3 → 24.3 | 28.1 → 26.2 | 33.8 → 28.1 |
| Home status text (clock) | 22.7 → 22.7 | 26.2 → 24.5 | 31.5 → 26.2 |
| Guide status line | 22.7 → 22.7 | 26.2 → 23.6 | 31.5 → 24.5 |
| Guide big clock | 51.3 → 51.3 | 55.0 → 53.3 | 60.6 → 55.4 |
| Collection/group row titles | 29.0 → 29.0 | 33.3 → 33.3 | 39.6 → 39.6 |

## build 179

Promo tiles no longer vanish while Pegasus' own menu is open.

- **Root cause:** Pegasus disables the whole theme while its menu (Settings / Help / Quit) is open: its theme Loader has `enabled: focus`. The promo row and Home's group rows used `visible: enabled` and `height: enabled ? … : 0`, and `enabled` is inherited from parents, so both collapsed to nothing until the menu closed, and the row underneath slid up into their place.
- **Fix:** both rows now take their visibility and height from their own content (`hasTiles` / `hasKey`), never from `enabled`. Checked in the harness with Pegasus' real menu (F1): the row stays put behind the menu, before and after.

## build 178

Home matched to a 1920×1080 console capture, measured by overlaying the two images.

- **Rows at the console's height.** The top row and the promo tiles were the console's size already: unfocused top-row tiles 154×153, promo tiles 404×228 against the console's 399×224, with the same gaps. They sat 45 px too high (top row 590–743 against the console's 635–788; promo row 776–1002 against 821–1045), because build 157 lifted them clear of the prompt pill, which the console's Home doesn't have. With prompts hidden (Settings › Hide button help) Home now sits exactly where the console's does, promo tiles 821–1045. With prompts showing it stays 45 px higher, so the pill doesn't cover the promo labels.
- **Nav icons 88 px apart** (were 81), centred at 782 / 871 / 959 / 1047 / 1135 against the console's 783 / 872 / 959 / 1044 / 1135. They have no plate at rest, as on the console; only the focused one gets its disc and ring. Other pages' headers keep the plate.
- **Promo labels at the console's size and place:** 26 px text (was 24), 29 px in from the left (was 19), baseline 25 px above the tile's bottom (was 21). "Browse your games" now covers x 130–350, y 1003–1026, against the console's 132–351, 1003–1025.
- **GAME PASS pill, lighter.** A new Global/PromoPill.qml: 30 px tall, the sphere at 20 px, regular-weight 18 px text, 16 px in from the corner, a smaller radius. The old pill was 36 px tall with bold text. Retro Game Pass and the news source pill use it too.
- **News tile: picture only**, like the console's own promo tiles: no XBOX WIRE pill and no headline. A still opens the reader with everything. Settings › Home › "News tile: show headline" (off by default) brings both back. A story with no picture still shows its headline.
- **Browse your games: a collage**, as on the console: four of your games side by side as portrait slices (box art, else hero art), with the controller on top. They are the four you played last; short of four, your Go-to games, then random games.
- **Genre icons match by keyword.** Stock car, Formula 1, truck, bike, street → racing; helicopter, pilot, jet → flight; light gun, sniper → shooter; volleyball, billiards, pool… → sports; word, brain, hidden object → puzzle; point and click, visual novel, open world → adventure. "Stock Car games" was getting the grey fallback.

## build 177

- **No bubble over the promo row after a genre change.**
  - **Cause:** the "name bubble" was Home's toast. Pick another genre showed the new genre's name in it, and Refresh showed "Refreshed". The toast rises at the bottom centre of the screen, which on Home is over the promo row.
  - **Fix:** both toasts are gone. The tile's own cross-fade shows the change, as on the console. Focusing a promo tile never showed a bubble.
- **Genre names read properly.**
  - A display-name map for acronyms and the many ways scrapers spell a genre ("rpg", "Role-playing game (RPG)" → RPG; MMORPG → MMO; FPS; RTS; Beat 'em up; Shoot 'em up / Shmup; "Cards", "Card game" → Card; Board; "Card & board"; Platform → Platformer…).
  - A name already ending in "game"/"games" isn't doubled ("Strategy game" → "Strategy games"). Anything else keeps its own spelling: nothing is title-cased blindly.
  - The tile, More options and the genre page share `genreTileLabel()`.
- **Console info on Pegasus X.** A Pegasus X build that doesn't send `frontendInfo` showed "Frontend: stock Pegasus, Features: none". Platform.qml now reads theme.qml's `pgx` / `pgxBt`, so it shows "Pegasus X (build 2210 or later)" and adds "system status" and "Bluetooth" to the features.
- **Connections:** the cloud-play note (build 172) and the news reader's reload (build 168) now use old-style `onXxx: {}` handlers, per the Pegasus X notes. The cloud note is also logged as `[cloud] note: …`.

## build 176

- **Pegasus X system status** (Pegasus X build 2210+; docs/PEGASUS_X.md items 3–4). Everything new sits behind `pgx` / `pgxBt` in theme.qml. On stock Pegasus, Home, the Guide's status bar and Settings look as in build 175: harness shots of 175 and 176 differ only in the time, the build number and Home's random art.
  - **Clock:** Android's own `clockText`, which changes right on the minute and follows Android's 12/24-hour setting. The theme's minute timer is off on Pegasus X. The Clock row's description says so; on stock Pegasus the row's 12hr/24hr still decides.
  - **Wi-Fi:** 0–4 bars, a "no internet" mark, and airplane mode. Stock Pegasus keeps its own symbol, dimmed when offline.
  - **Bluetooth:** the symbol while Bluetooth is on, with dots while something is connected.
  - **Audio output:** Pegasus X sends a plain string ("speaker", "headphones", "bluetooth", "usb", "hdmi"). Platform.qml now reads that string, and the object form it probed before still works.
    - The headset symbol shows for headphones, Bluetooth and USB, with its battery from Bluetooth's "audio" device.
    - It is crossed out while muted. Muted on the speaker shows a muted speaker.
  - **Controllers:** a controller symbol with battery for each external pad (built-in controls are skipped). Controllers come from `gamepads` and headsets from `bluetoothDevices`, so nothing shows twice.
  - **Heat:** an orange warning at `thermalStatus >= 3`. At that level the promo tiles stop changing, the App drawer blur is off and video previews are off. Logged as `[thermal]`.
  - **Settings › Status bar:** "Bluetooth / Controllers / Heat warning: show on" rows, on Pegasus X only.
  - **Settings › System › Console info:** the device model, free and total space per storage entry with a used bar, and the connected Bluetooth devices with battery. Pegasus X only.
  - New Fluent-style symbols: wifi_0–4, wifi_nointernet, airplane, bluetooth(_connected), headset_muted, speaker_muted, hot.
  - **Harness:** `PGX=1 PGXSTATE='{"wifi":3,"bt":"connected",…}' androidrun.sh …` replaces api.device with tools/harness/FakeDevice.qml in the harness copy.

## build 175

- **First promo tile: "Browse your games"**, the console's name (`browseTileName`).
- **Promo tiles take turns.**
  - **Before:** every tile ran its own timer, so two or three could cross-fade together.
  - **Now:** one scheduler on Home hands out turns. Each tile has its next due time, and a fade starts only when the previous one is at least 4 s ago, the most overdue first. The first turns are offset, so the tiles don't start in step. A genre change (Refresh or More options) counts as a turn too.
  - **Timings:** Game Pass holds each game for 60 s and Xbox news each story for 20 s; Retro Game Pass keeps its "Change every" setting. The feeds' own timers stay off while Home rotates them.
  - **Log:** each fade is logged as `[promo] fade <tile> t=…`.
- **Random genre tile, rebuilt in the console's style.**
  - **Genre choice:** one genre, main or sub-genre. Pegasus' genre field is split on `,` `/` `;` `|` and " - " ("Action, Platformer" counts as Action and as Platformer), and a genre still needs at least 4 games.
  - **Tile:** one still plate in the genre's own color, with its icon large and centred, a few faint copies scattered like the console's store bags, a soft diagonal light, and "<Genre> games" bottom-left. No pill and no slideshow; only a quick cross-fade when the genre changes.
  - **Icons:** 20 new outline icons in assets/images/genres, in the Fluent style, each with a color pair: action, adventure, platformer, shooter, racing/driving, flight, sports, fighting/beat 'em up, puzzle, RPG, strategy, simulation, music/rhythm, horror, arcade, party/casual, card/board, educational, compilation, and a fallback tag.
  - **A** opens the genre's own page in My games & apps › Groups: "<Genre> games", its top 25 games by rating (then play time, then title), sorted by rating. B goes straight back to Home.
  - **More options:** Pick another genre; Refresh.
- **Pegasus X notes recorded, not implemented.** docs/PEGASUS_X.md keeps the handoff notes from the Pegasus X chat (Pegasus X build 2210+), and ROADMAP gains a "Pegasus X support (future)" section with one line per area: RA matches from `game.extra`, live art bindings, system status, Bluetooth, the Home focus bug and audio spectrum.
  - The Home focus bug (after B out of My games & apps, Home stops responding to the stick and A) is noted as worth checking on stock Pegasus too. It is not fixed in this build.

## build 174

- **Second promo tile: Random genre.** Settings › Home › "Second tile shows" picks RetroAchievements (the default) or **Random genre**.
  - **How the genre is chosen:** from Pegasus' genre field, which is comma-separated; only genres with at least 4 games count. A genre is picked when Home first shows, again on Refresh (X) and from More options, and again when the day changes.
  - **What the tile shows:** a GENRE pill, and a slow cross-fade through that genre's 8 best games' fanart, ranked by rating, then play time. The label reads "<Genre> games", like the console's "Racing and flying games".
  - **A** opens Full library on All games, filtered to that genre.
  - **More options:** Pick another genre; Refresh, which keeps the genre and re-reads its games.

## build 173

- **"Boxes" are now promo tiles.** Settings › Home › **Promo tiles** has rows named First, Second, Third and Fourth tile. The code follows: PromoTile.qml, promoRow, promoTilesOn. Saved keys keep their old "Home box: …" names, so nothing needed migrating.
- **First promo tile: "Browse your library".** It now shows the console's controller outline centred on the tile, like the console, instead of the small library icon before the label. A opens My games & apps on its Games page. The name is set in one place (`browseTileName`); the console calls it "Browse your games".
- **The nav bar's Full library button opens Full library.** It used to call the same function as the drawer's Library and the first promo tile, so it opened My games & apps on the Games page. It now opens the Full library page on All games.
- **One controller icon in menus.** Play in the cloud, Game card, Go-to games and Add to Go-to games used the small rounded Fluent gamepad; they now use the console's controller outline, the same as the first promo tile.
- **Game Pass tile.** The pill reads "GAME PASS" and the caption reads "Play <game>", as on the console.
- **News reader.** LB Previous now sits to the left of RB Next. The help bar lays prompts out right to left, and the two had been listed in the wrong order.
- **Home header: the RetroAchievements profile at the console's size.** Build 163 had shrunk the avatar to vpx 28 (42 px at 1080p) and the name to 13, sized against the status cluster's small icons rather than the console's Home. The avatar is now 56 px across at 1080p (vpx 37), the name 26 px (fpx 17) and the points line 23 px (fpx 15), centred on the nav icons' line. The text-size change in build 171 didn't cause it: the avatar is sized in vpx and doesn't follow text size.

## build 172

- **The third tile: Retro Game Pass or Game Pass.** In Settings › Home, the fanart slideshow is now called **Retro Game Pass**, and "Third tile shows" picks Retro Game Pass (the default) or **Game Pass**, the live "Recently added" cloud list. Retro Game Pass has two new options: **Games from** (All games, Favorites, Never played, Recently played, which is your 30 most recent) and **Change every** (10, 20 or 30 s). The fourth tile's list is now Xbox news or Play something new, so news and Game Pass can show side by side. A saved fourth tile of "New on Game Pass" moves to the third tile, and the fourth goes back to Xbox news.
- **Game Pass, built to work on a device.** The product lookup now sends the `MS-CV` value that community clients send, and if Microsoft's main catalog host fails it tries the second host (`displaycatalog.md.mp.microsoft.com`). When both fail, the tile says why ("(HTTP 403) · A to retry"), as the news tile does. Each step is logged as `[feed] …`.
- **Play cloud games with** (Settings › Home): how A on the Game Pass tile plays a game.
  - **Android:** Better xCloud, the Xbox app, or the browser. Each app appears only if Pegasus lists it. The default is Better xCloud, then the Xbox app, then the browser. Neither app accepts a game to open, so it opens on its home screen and a note says which game to look for.
  - **Windows:** the Xbox app (`msxbox://game/?productId=…`, falling back to the browser) or the browser.
  - **Linux:** the browser only. The description suggests Better xCloud's userscript.
  - **More options on the Game Pass tile:** Play in the cloud, Open the Xbox app, Open Better xCloud (each only when found) and Refresh.

## build 171

- **Text sizes rebalanced.** The four Home boxes' labels were 19 (17 for a two-line headline), much bigger than the tiles' name bars and the row titles around them. They are now 15 (14 for two lines), on a slimmer band with a smaller icon. Small text is now 1.08× the console's size (was 1.0) so the rest of the theme reads a touch bigger on a handheld; Medium (1.25) and Large (1.5) are unchanged. The setting saves the step's name ("Small"), so a saved Small picks up the new size with no migration. Checked at Small and Medium on Home, the boxes, More options, the reader and Settings: nothing overflows.

## build 170

- **Start opens Pegasus' menu wherever the theme has no use for it.** Start opens More options only on something that has one: a game, app or group tile, a pinned system, a group row's game, the news tile, a tile in My games & apps, or an app in the drawer. Everywhere else the theme leaves Start for Pegasus, which opens its own menu (themes, settings, quit): the nav bar, Back to top, the Home boxes without a menu, My games & apps' rail, toolbar, "Add games" cell and empty tabs, the drawer's nav and actions, the news reader, game details, Settings, RetroAchievements and Discover. Before, Home and My games & apps took Start everywhere, and the reader swallowed every key. Home's More options prompt now shows only when Start would open something. A Start the theme doesn't use is logged as `[start] not used by the theme here`.
- **Fix:** Start on My games & apps' "Add games" cell, or on an empty tab, opened More options for the last game focused elsewhere.

## build 169

- **Every news story has a picture.** Some Xbox Wire posts showed none (Free Play Days). The cause: the feed writes the "&" in a store picture's address as `&#038;`, which the tile didn't decode, so the address was broken. Free Play Days also has no picture of its own in the feed, only small box-art badges. The tile and the reader now read every form a post uses: `src`, `srcset` (the widest copy at most 1600 px), lazy-loading `data-src` / `data-lazy-src` / `data-srcset`, and `<picture><source>`. Relative addresses are resolved; trackers, 1×1 pixels, SVG icons and the "Play Anywhere" mark are skipped. A post with no picture of its own gets the one from its web page (`og:image`), fetched once and kept. Until that arrives, or if it can't be fetched, the tile uses the post's YouTube trailer thumbnail, then its first box-art badge. Old saved stories with a broken address are repaired on load.
- **Reader: the picture keeps its head.** The hero was cropped from the middle, so the top of the picture (often a face) was cut off. It now shows full width at its own shape, at most 60% of the screen tall; when it is taller than that, only the bottom is cut. Pictures in the article are never cropped: they are as wide as the column (or their own width, if smaller), and a tall one narrows to stay within 60% of the screen. Store badges show as box-art cards. A YouTube trailer shows its thumbnail with a play mark above the link.

## build 168

- **Read Xbox news inside the theme.** A on the news tile (or More options › Read) opens the story full screen: its picture with the headline over it, the source and date, then the article in a centred column (paragraphs, headings, lists, quotes, pictures; a YouTube embed shows as a "Video: …" line). Up / Down scroll a third of the screen (hold to keep going), LB / RB go to the previous / next story, X or the button at the end opens it in the browser, B comes back to the tile. Works on stock Pegasus FE: no web view, the text comes from the feed itself. A story with only a summary (Pure Xbox, or one kept from the last start before the feed reloads) shows the summary and "Read the full story". More options keeps "Open in browser".
- **News tile: 10 seconds per story, a slower fade.** Each story stays 10 s (was 20) and the change between them fades over 1.8 s (was 0.9). The background slideshow is unchanged.

## build 167

- **Jump back in is back to build 164's row.** "Top row tiles" (4–9) returns; build 165's Tile size setting and the scrolling Larger mode are gone. The screen size detection stays: Console info shows it, and a fresh install on a screen under 11 inches starts on Medium text.
- **Fourth tile, more ways to get news.** On the device the news tile stayed empty. The tile now tries three sources in turn: Xbox Wire's own feed; the same feed through rss2json (a public feed-to-JSON service, for when xbox.com turns a non-browser client away); then Pure Xbox's feed. The source's name shows on the tile.
- **The tile says why it failed**, e.g. "(HTTP 403) · A to retry" or "(no connection)", and every request is logged as `[feed] GET … -> …` in lastrun.log. A on a failed tile retries, with a "Refreshing…" toast so it's clear something happened.
- Game Pass mode reports its failure reason the same way.

## build 166

- **Home's fourth tile shows live Xbox content.** Settings › General › Personalization › Home › Fourth tile shows:
  - **Xbox news** (default): the latest Xbox Wire headlines (news.xbox.com RSS) with each post's image, changing every 20 seconds with a cross-fade. A opens the article.
  - **New on Game Pass** (experimental): the cloud catalog's "Recently added" games, from Microsoft's unofficial catalog endpoints. A opens the game in Xbox Cloud Gaming (`xbox.com/en-US/play/launch/<game>/<id>`); More options adds "Open the Xbox app" when it's in your apps.
  - **Play something new**: the tile as before.
  What was fetched is cached, so the tile fills at once on start and offline. With nothing cached and no connection it says so instead of going blank. More options › Refresh fetches again.
- The hide switch for the tile is now called "Fourth tile".
- Harness: `NETFIX`/`NETROTATE` serve saved responses to the feed tile (tools/harness/fixtures, README). ROADMAP notes a rename for Home's "boxes".

## build 165

- **Jump back in: Tile size instead of a tile count.** The row always holds the console's nine. Settings › General › Personalization › Home › Tile size:
  - **Console** is the console's own grid: nine across, the focused tile grown 5:3, the row spanning the width with or without focus.
  - **Larger** uses the seven-across tile size. The row scrolls by whole tiles to keep the focused one on screen, with the next one peeking past the edge, and returns to the start when focus leaves.
  "Top row tiles" is gone.
- **Defaults from the screen size.** The theme reads the panel's physical size (logged as `[screen] 7.9 in 1920x1080`; shown in System › Console info). Under 11 inches (handhelds, tablets), Tile size starts on Larger and Text size on Medium; on a TV or monitor, Console and Small. Only for a setting you've never saved.
- **Tile names** on the top row are one readable size that follows Text size, and wrap to two lines on the grown tile, instead of shrinking with the tile.

## build 164

- **Back to top** looks like the console's: a plain dark box (274×91 at 1080p) with "BACK TO TOP" centred in capitals, no arrow.
- **Points badge is a P** (for RetroAchievements points) and shows your total points, hardcore plus softcore, on Home and in the Guide menu.

## build 163

- **Status bar, the console's.** The top-right cluster is now Wi-Fi · headset · battery · clock at the console's small size and spacing (clock 21 px at 1080p), on every page, following the 12/24 h setting and Settings › Status bar's "show on" lists. The Wi-Fi arcs and the charging bolt are SVGs now (no Canvas).
- **Guide menu status.** While the App drawer is open, the top-right shows the console's Guide form: RA points ("G 489,181") · headset · battery, with the big clock under them. The page's own cluster fades out and this one fades in. A new "Guide menu" entry in each item's "show on" list controls it.
- **Headset icon.** The slot is wired but stays empty: stock Pegasus exposes nothing about audio devices (api.device has only the battery) and no public Pegasus X build does either. The theme reads `api.device.audioOutput { kind, name }` the moment a frontend provides it (Global/Platform.qml); a Settings row "Headset: show on" is ready for it.
- **Home top-left**, like the console's profile: gamerpic, name, and "G points" under it. Rank and "Member since" stay on the RA page.

## build 162

- **Jump back in refills.** "Remove from this list" takes the game off the row and the next most recently played one steps in, so the row stays at its set count. Root cause: the row's cap was an IndexFilter, which isn't re-run for the rows that move up when one above them goes, so the row shrank by one each time. The cap is gone from the model; the row reads its first N itself.
- **Pins sit in slots 2–5.** Slot 1 is always the game you played last (not pinned, not removed). Pins fill the slots after it, in pin order, up to four; the rest of the last played follow. With nothing played yet, the pins lead. A pinned game isn't repeated further along the row. The four-pin cap is unchanged.
- glowcheck passes on Home's top row (grown tile), the boxes and Back to top.

## build 161

Settings, brought in line with the October 2026 console.

- **Focus frames are never cut off again.** Root cause, the third time round: views that clip (the settings list, the dropdown list, the Audio grid) left less room than the frame needs. The frame and its glow reach vpx(12) past a control (`FocusFrame.reach`); every clipping view in Settings now pads by `glowPad` (vpx 13), and the Audio grid scrolls its last card fully into view. New harness check `tools/harness/glowcheck.py` reads the frame's on-screen rect (sync.sh logs it) and fails a screenshot whose ring is missing on any side; it ran on the rail, panels, list first/last rows, dropdown first/last entries, the Audio columns, More options first/last rows, the Groups row, the Full library grid and Home's top row, boxes and Back to top.
- **The dot on list rows is gone.** The frame around a dropdown row was anchored to an item QML can't anchor to (not a sibling or parent), so it sat 0×0 in the row's corner and drew a dot instead of a frame. It fills the row now.
- **Glyphs and check boxes.** The chevron, pencil, tick and › were font characters the Android fonts don't have, so they drew as boxes. They're Fluent SVGs now, and a checked box is the console's: filled white with a dark tick (`Global/CheckBoxMark.qml`, used by every check box in Settings).
- **Top level like the console.** Gear, your round RA avatar and name in the header when signed in; the rail's selected row is a solid block in your color with no frame (a little darker while the page has focus); Settings shows only Y Search, in the console's spot up and in from the corner.
- **Personalization is the console's hub:** plain panels, three across — Home, Games & apps, Home rows, My profile, My color & theme, My background — each its own page. Profile moved here from Account; Home and Home rows from the General grid.
- **One place per setting.** Hide button prompts: Devices & connections › Controller & mouse only. The welcome toast: the Audio page only (it left Startup). Text size stays in both TV & display options and Accessibility, as on the console. Audio is one page reached from General and Accessibility.
- Harness: `m` stands in for Start in xkeys; sync.sh patches the FocusFrame rect log.

## build 160

- **Prompt pill** at the console's transparency: black at 45% (was 55%).

## build 159

- **Audio settings laid out like the console's Audio page.** General › Volume & audio output (and Accessibility › Audio, the same page) is now four columns of controls, each under a description card: the menu's sounds ("Mute navigation sounds", the volume, the toasts), video previews, where previews play, and which play with sound. Checkbox rows tick with A.
- **Volume moves by 1.** Navigation volume is a 0–100 % value: A starts editing, Left/Right move it by one, and holding runs after 600 ms (a step every 40 ms). The theme reads the same key as before.
- **Dropdown rows look like the console's:** the name over the value in grey, the chevron on the right, in one card.
- **Sub page titles** read "Category  Page" ("Accessibility  Audio"), as on the console.
- **Prompt pill:** black at 55 % (measured from the console's dashboard, 45–55 %), 40 px tall, and Settings' Guide Menu · Search now sit on it too.

## build 158

- **Settings is the console's.** A rail of categories on the left (General, Account, System, Devices & connections, Preferences, Accessibility; the selected one a solid block in your color), each a page of two-column panels with an icon block, each panel a sub page: the controls on the left, the focused control's name and description on the right. Dropdowns open their list under the control with the current pick ticked; Yes/No settings are checkboxes; text fields open the keyboard. B steps back out. Every setting kept its key, so saved values carry over. Where things went:
  - General › Personalization: My color, custom color, System theme (Dark/Light), background dimming, bottom fade, frame glow, favorite tile accent, game count. TV & display options: Text size, high quality mode, frame rate counter. Volume & audio output: the previews-and-sound grid. Home: Jump back in, the four boxes, rows, hide apps/emulators, background. Home rows: the six rows.
  - Account › Sign-in & security: RetroAchievements username, API key, game art, with the sign-in state on the right. Profile: the top-left logo and its tint.
  - System › Console info: build, frontend, library, write diagnostics. Startup: intro, welcome toast, launch screen delay. Status bar: clock, Wi-Fi, battery and their "show on" pages.
  - Devices & connections › Apps & App drawer: added app launch, Android system tiles, drawer source (PC), drawer blur. Controller & mouse: mouse hover, hide button prompts.
  - Preferences › Library, Game details, Tips & tricks (each tip's text shows on the right).
  - Accessibility › Text size (the same setting as TV & display), Audio (menu sounds, volume, preview sound).
  - Cloud gaming is left off the rail: nothing in the theme belongs there.
- **Y searches Settings.** Type a word; the matches open as a page you can change right there, each showing where it lives.
- **Text size is Small / Medium / Large** (1.0 / 1.25 / 1.5), default Small. Build 156's five steps and older numbers map once to the nearest: 1.1 → Small, 1.25 → Medium, 1.4 → Large.
- Fluent icons for the panels (personalization, tv_display, volume, home, person, console_info, startup, status_bar, controller, lightbulb, text_size, accessibility, audio).

## build 157

- **Jump back in spans the row in both states.** Without focus, the tiles now spread so the first sits on the left margin and the last on the right, in line with the boxes below, as on the console. With focus, the gap is the console's and the grown tile takes the rest. Before, the unfocused row left a hole on the right the size of the growth.
- **The next row starts off screen.** The top row sits at 744 of 1080, the boxes end just above the prompt pill, and the first row below them (its title included) is out of view until you scroll, as on the console.

## build 156

Home, tightened up after the first device test of build 155.

- **Jump back in tiles: one size, and the grown tile shrinks back.**
  - The tiles are the same size whatever "Top row tiles" is set to: the seven-across size (one grown, six small, filling the width). Four to seven tiles leave the rest of the row empty; eight and nine shrink only as much as they need to fit, and nine is the console's own 155 px. Before, the size came from the count, so four tiles made a 560 px hero.
  - The tile you're on grows in place (5:3, the console's hero) only while the row has focus, and shrinks back when focus moves to the nav bar, the boxes or a lower row. Before, `big` followed the row's cursor alone, so the last tile you were on stayed grown wherever focus went.
  - Its name bar no longer runs under the system badge: badges on Home are off by default (new setting, Home › "System badges on Home tiles"), as the console's tiles carry none. On, they move to the top corner on focus as before.
  - "Top row tiles" steps up with Right now; its list ran 9…4, so Right stepped the count down. A saved pick keeps its value (its row index is recomputed once).
- **Text size** replaces the free "UI Scale" multiplier: Default, Medium, Large, Larger, Largest (the console's text-size pattern), under the same key. An older 1.0 / 1.1 / 1.25 / 1.4 / 1.5 becomes the step with that value, so nothing changes for small text. The multiplier applies in full to text of 16 and under (labels, prompts, descriptions) and tapers for larger text: a heading of 36 gets only a third of the extra. Titles, tile names and box labels stop ballooning at the big steps, and bars, pills and tiles keep their room. Layout stays on vpx() as before.
- **More options:** a long game name wraps onto a second line and the rows move down, on Home and in My games & apps.
- **RetroAchievements box:** shows art — your last RA game's screenshot (else fanart, box art) from the library, matched a moment after the list arrives so the match never lands on Home's first frames; its RA icon until then; your last played game, dimmed, when there is no RA game or you're offline. Your name, points and the game sit on a shade at the top. A opens that game's Progress page (its RA pages when there's no game yet; the sign-in settings when signed out). The rank, last on the points line, is what gets cut when it doesn't fit.
- **The four boxes** are the console's shape (398 × 225 at 1080p, 0.565, not 0.5) and sit 32 px under the row; the top row's bottom moved up to 732 of 1080 so the boxes clear the prompt pill.
- **Back to top** is the console's box, not a centred pill: a dark rounded rectangle at the rows' left margin, as wide as one of the boxes above, an up arrow and the words; the green frame when you're on it.
- **Status bar settings** are back under System: each of Wi-Fi, Battery and Clock has a "Show on" row that opens a list of the pages with a tick each (A toggles, B closes). The separate "Status bar" page is gone. Same keys as before, so saved choices hold.
- Harness: `RES=1920x1080` now really runs at 1080p (the Pegasus window is sized to the screen after the theme loads; without a window manager, "fullscreen" couldn't grow it). Layout checks before this were at a 1280×720 window inside the 1080p screen.

## build 155


The Home page, laid out like the console's (measured from a Series X|S Home at 1080p: 99 px side margins, the top line 108 px down, the top row's bottom at 780, 28 px between its tiles).

- **Top bar.** The nav icons, your RetroAchievements name (or the Xbox logo) and the clock / Wi-Fi / battery all sit on the console's line. Settings › **Status bar** (new page) has a switch per item per page: Home, My games & apps, Game details, Settings and RetroAchievements each choose whether to show the clock, Wi-Fi and battery. Their style stays under System.
- **Jump back in: the top row is your last played games,** newest first, up to **Top row tiles** of them (Settings › Home, 4–9, default 9). The tile you're on is the big one (5:3 of the rest) and grows in place; at nine the row fills the page's width and nothing scrolls. Square tiles with the system badge and, on the big one, the name along the bottom. A launches; apps show unless **Apps in Jump back in** is off. Found in C++ (play count, last played) with the JavaScript check only over the played games, so building the row costs nothing noticeable.
- **Pins.** More options › **Add to Home** pins a game (anywhere: Home, My games & apps, Full library) or, from a system's tab in Full library, that system. Up to four, first on the row, each with the console's pin tab in its corner. "Remove from Home" unpins. The Groups page's **Pins** group is these games (four at most now; the old Pins list's first four carry over).
- **Four boxes under the row,** the console's size and spacing: **Browse your games** (opens My games & apps), **RetroAchievements** (your name, points and the game you last played on RA; signed out, a way to Settings), a **fanart slideshow** (a random game's fanart with its logo and the GAME PASS mark, changing every 20 s with a cross-fade; A opens it) and **Play something new** (a game you've never played; A opens it). Each has a switch in Settings › Home › Boxes; the rest close up from the left.
- **Groups on Home.** The Groups page's Add to Home button now adds the group as a row under the boxes (its name, up to ten square tiles); it lights up while the group is on Home, and pressing it again takes the row off. Up to six groups. More options on a row's tile has "Remove ‹group› from Home".
- **Remove from this list** (More options on a Jump back in tile) takes a game off the row.
- **Back to top** after the last row: a pill that brings you back to the top row.
- **More options on Home** (Start), the console's: Game card, Add to a group ›, Add to Home / Remove from Home, Remove from this list, a rule, Customise Home (opens Settings › Home). Add to a group lists Favorites, Go-to games, the three shelf groups and your own.
- **Prompts on Home:** Guide Menu · More options · Refresh, on the pill.
- Harness: `tools/harness/playtime.py` seeds Pegasus' play history (stats.db) so Home has games to show.

## build 154

- **App icons no longer pop in late.** On Android, every app icon is served by Pegasus' icon provider (`image://androidicons/<pkg>`): each request is a JNI call that renders the launcher icon and PNG-encodes it, the requests run one after another in a single thread, and the provider ignores the size asked for. Qt caches images by url **plus** the requested size and fill mode, and the theme asked for each icon three ways (the tiles at 256/384 Fit, the drawer at its own size with Crop, AppColors at full size), so every app cost three of those round trips and three full-size textures. A big launcher icon (AetherSX2's is a large bitmap, not an adaptive icon) is the slowest of all: a long PNG encode and decode per trip. Now:
  - Every Image that shows an app icon asks for it the same way (`appIconPx`, PreserveAspectFit): the tiles, the drawer rows and warmer, and AppColors share one cache entry and one round trip per app.
  - AppColors no longer loads icons itself. It shows the shared icon in a probe Image, grabs it at 24×24 and reads that, so measuring colors costs no second decode. (And it reads its saved colors at startup as before, so plates are colored at once on later runs.)
  - After Home is up the theme warms every app icon once, one every 150 ms at a quiet moment, so the Apps page, Full library and Home rows find them already cached.
  - Harness: on the Apps page, with four stand-in icons enlarged to 512–2048 px, the last icon was ready 101 ms after the page opened and the colors 425 ms after; now 27 ms and no decodes at all on the page (all cached), colors 488 ms on a cold first run and instant after. On a real Android device the saving is larger, since each avoided request was a JNI round trip.
  - The true fix is in Pegasus itself (honour the requested size and cache the PNG bytes per package); noted for the Pegasus fork.

## build 153

- **Games is Go-to games: a list of up to 20 games you pick.** It replaces the system tiles; systems are still on Full library's tabs and Home's system tiles.
  - It has its own Sort, Filter and Search, and its own layout (More options › Customize games & apps on the page).
  - To add a game: More options › "Add to Go-to games" ("Remove from Go-to games" when it's in), or the "+" tile after the list, which opens the library as a picker (A adds or removes, B goes back to the "+").
  - At 20, adding says "Go-to games is full (20)" and leaves the list as it is.
  - The list is kept in memory under "GoTo" (game ids, in the order added). The shelf's data is untouched.
- **Groups shows three default groups:** Favorites, Go-to games (the same list as the Games page) and Pins.
  - Pins is a new list of your own (memory key "Pins", 20 at most), for Home's pins later; for now it's a group.
  - Each has "+" and the Add to Home button, as before. Other groups stay hidden.
  - More options › Add to a group lists Go-to games and Pins first.
- **Layouts:** Games, Apps, Play history and Full library each keep their own (Customize games & apps on that page). Groups has none, so More options there no longer offers Customize.
- **The toolbar sits in the same place on every page:** at the title's left edge, under it. It used to be inset to each page's tile size, so it moved from page to page.
- **Navigation.**
  - The Library button on Home and the App drawer's Library open My games & apps on **Games**. A system tile on Home still opens Full library on that system.
  - Game details › B still lands on the same tile in the same tab; going back to Home resets that.
  - **Back from a game always lands on Home**, wherever it was launched from: on a cold return (Pegasus restarted) the saved screen and back stack are no longer used, and on an instant return the splash goes Home. A launch that fails, or a splash you cancel, still goes back where you were.
- **Rail counts:** Games, Apps and Groups always show theirs; Play history and Full library show none.
- **Help prompts.**
  - No A, B or Y prompts anywhere (Y still searches).
  - Select's prompt is "Guide Menu" (was "Apps"), and it's back in My games & apps as the prompt pill's first entry.
  - Start reads "More options", X "Game card", and More options always sits to the left of X.
- **Smoother at 60 Hz and 120 Hz.**
  - Landing on Full library from the rail: ~90–120 ms → ~20–45 ms on the harness. Two causes. Leaving Play history put your sort back after the next page's games had arrived, so Full library's ~4,400 games were re-sorted once per sorter property touched (five passes). It's now put back while history's few games are still there. And Full library's A–Z order is now kept by one model for as long as the screen lives (libSorted), so the grid's own sorter stays off there instead of re-sorting every visit.
  - Background work (the game-id index, the search index) runs in 3 ms slices instead of a fixed number of games per tick. The fixed count assumed a 60 Hz frame and a known device, and could take more than a whole 8.3 ms frame at 120 Hz.
  - The frame counter's colors follow the screen's refresh rate (they assumed 60 Hz), and its log line says the rate.
  - Groups' rows stay built while other pages show.

## build 152


- **App tiles have the Xbox app look.** Apps Pegasus imports ("android:" entries) carry only an icon, sometimes a banner. They used to show a blurred copy of the icon behind a rounded icon in every layout. Each tile shape now gets its own treatment (Global/AppArt.qml):
  - **Square:** the app's brand color with its icon centred, as on Xbox. When the icon sits on one flat color (most Android icons: a circle or squircle on their brand color), the plate is that color and only the icon's middle is drawn, so there's no edge. Otherwise the whole icon sits on a darker plate of its main color.
  - **Tall / Box Art:** a store-style box shot: the plate, the icon large in the upper part, the name below it, and a soft top-to-bottom light. The tile's own name bar is off here, since the name is printed.
  - **Wide:** the app's banner (Android TV style) when it has one; otherwise the plate with the icon centred, like Xbox's wide app tiles.
  - The same art is used on Home rows, Full library and Apps: anywhere a dynamic or box-art tile shows an app. The Groups row draws its own tiles and is unchanged.
- **Brand colors, measured once** (Global/AppColors.qml). A 24×24 Canvas reads each icon's pixels: the commonest color in a ring just inside the icon's edge (its background), else its commonest color, darkened for white text.
  - About 1 ms per icon, one icon per frame, only when a tile first asks.
  - Results are kept in memory and saved to api.memory ("App colors"), so later starts have them at once.
  - No blur, layer or mask per app tile any more, so app tiles cost less than before.
- Harness: androidrun's fixture gets stand-in icons in every shape (circle, squircle, full-bleed, transparent legacy) plus one banner (tools/harness/appicons.py).

## build 151

- **Games:** the system tiles show 6 per row instead of 5. They're sized to fill the page's width, so they're a little smaller than Home's system tiles.

## build 150


- **Its own theme.** The seriesSX branch moved, with its full history, into this private repository as `main`, and the theme is renamed:
  - Pegasus shows it as **XBSX|Experience** (theme.cfg). Its folder name is `XBSX-Experience`, because `|` isn't allowed in folder names on Windows or SD cards.
  - The credits in theme.cfg and the GPL LICENSE are unchanged.
  - The build stamp reads "XBSX|Experience build 150 (main, …)", and log lines say `[XBSX-Experience]`.
- **Settings don't carry over by themselves.** Pegasus keeps a theme's settings per folder name. Copy `theme_settings/<old folder>.json` to `theme_settings/XBSX-Experience.json` to keep RA sign-in, groups, favorites and the drawer's choices (see README › Installation).
- Harness: the theme folder is `XBSX-Experience`. setup.sh still fetches the test Pegasus build from XboxOSv2's public `harness-pegasus` branch (`PEGASUS_SRC` to change).

## build 149

- **A system tile on Home opens that system again.** Since build 147, My games & apps reopened wherever you last were. Two causes:
  - When Home asked for a system, the screen applied it but stayed on the page it was showing, such as Games with another system open.
  - The saved spot was kept and could come back later.

  Now a system tile or the Library button opens Full library on what you chose, and clears the saved spot. Coming back from Game details or a game still lands exactly where you were.

## build 148

- **Groups:** game tiles are square again, as on Xbox, and the fanart is cropped to fill the square. The fanart now loads at its own shape, so the crop no longer depends on a fixed 16:9 size.

## build 147

- **Groups shows Favorites only, for now.** The page has one row: Favorites' first ten games, then "See all" when there are more, then "+".
  - "+" opens the library as a picker, where A toggles a game's favorite.
  - The shelf groups (Progressing / Backlogged / Completed), your own groups and the automatic ones are only off the page. Their data is untouched, and More options › Add to a group still lists them.
  - Favorites now comes from a C++ role filter rather than a pass over the library, so opening Groups costs ~40 ms.
- **Group tiles** show fanart with the game's logo over it, falling back to box art and then a screenshot. Their corners are rounded at 6 px to fit the focus frame, like Full library's tiles, drawn by RoundedArt in one pass.
- **Groups navigation.** Add to Home sits on the group's header line:
  - Up from the row goes to it; Down goes back into the row, on the same tile.
  - Down from a row goes to the next group's row; Up from a header goes to the previous group's row.
  - Right at the end of a row no longer jumps to the button.
  - Add to Home for groups is still planned for the Home pass, and only shows "coming soon".
- **Games page systems** use the same tiles as Home's system row: Home's size and 6 px corners, the system's background and logo, and the system's name on a bar only while focused. The game count is gone.
  - New toolbar with **Sort**: Home order, A–Z, Most games, Recently played, Manufacturer.
  - New **Filter**: All systems or Systems you've played.
  - Both are saved in memory ("Games systems").
  - Recently played and the filter read only the played games (a C++ filter), not the library.
  - Inside an opened system, the usual Sort, Discover, Filter and Search toolbar is there.
- **Back from Game details, or from a game, you land where you were.**
  - Root cause: My games & apps is unloaded while Game details shows (its Loader drops it at opacity 0) and rebuilt on return. Only the Library's system and tile index were kept, so the rebuilt screen always opened on Full library.
  - Fix: it now saves its page, opened system or group, Apps / Play history tab, Groups row and column, and tile when it closes. It reopens there, and the same state goes into the Resume record for a cold return from a game.
  - Coming in from Home (Library button or a system tile) still starts fresh.

## build 146

- **The Manage page is laid out like Xbox.**
  - Big panels sit two to a row, each with its icon on a darker square, the name, and its count on the right.
  - Under **Manage**: Hidden games, Missing art, RetroAchievements matched by hand, and Your groups.
  - Under **Settings**: Customize games & apps (opens the layout panel), Systems with their own tile layout, and Reset groups (Progressing / Backlogged / Completed, or your own groups).
  - A opens a panel's own page, which shows its title and list. B returns to the panels.
  - **Disc sets** is removed, including its counter and icon. Launching multi-disc games still asks which disc to use.
- **RetroAchievements on stock Pegasus.**
  - The theme's RA code takes the same path on Pegasus FE and Pegasus X; a harness check with the same seeded list matched the same game in both.
  - The difference is how games get matched. Pegasus X matches each game by its ROM and saves the result on the game. Stock Pegasus matches by title against each system's RA list, which has to download from retroachievements.org first. So on FE nothing matches when that download can't happen, or when the collection's short name isn't one the theme knows.
  - The theme now also recognizes systems by their collection name, case and punctuation aside ("SNES", "Super Nintendo", "sega-genesis", "PlayStation Portable"…).
  - Title matching ignores `[!]` / `[b1]` / `[T+Eng]` filename tags as well as `(USA)`.
  - Settings › Retro Achievements now explains how matching works on your frontend, and why the last RA request failed, for example no connection or a Pegasus build that can't make HTTPS requests.

## build 145

- **Focus frames no longer cut off.** In More options, Add to a group, Customize, Manage's list and the Filter flyout, the first and last rows lost the edge of their green frame. Root cause: the frame and its glow reach about 12 px past a row (FocusFrame.reach), but these lists clip at their own edge, and the rows sat only 4–10 px inside it. Every clipped list now keeps its rows a full reach inside the clip.
- **The Games page shows systems.** It has one tile per system, in Home's order, with the system's background art, logo and game count. App collections are left out. A opens that system's games in the normal grid, with sort, filter and search, and the title becomes the system's name. B returns to the system tiles. Full library keeps its own system tab while you're on other pages.
- **The shelf is now three groups.**
  - Progressing, Backlogged and Completed sit on the Groups page, still kept in the same "Shelf" memory, so nothing is lost.
  - More options' shelf rows are gone. "Add to a group" now lists the three shelf groups with your own groups.
  - Launching a Backlogged game still moves it to Progressing.
  - The status chips on tiles are gone too, as on Xbox.
- **The Groups page is laid out like Xbox.**
  - Each group is a row: its name, then its first 10 games.
  - A group with more than 10 games ends its row with **See all**, which opens the whole group.
  - Your groups and the three shelf groups end with **+**. It opens the full library as a picker: A adds or removes a game (a chip marks the ones already in), Y searches, and B finishes and returns you to the "+".
  - **New group** is the last row.
  - Up/Down moves between groups and Left/Right along a row. A launches, X opens the Game card, and Start opens More options.
  - Each group has an **Add to Home** button at the top right, reached with Right at the end of the row. It shows "coming soon" for now. Pinning groups to Home (Xbox allows up to 10) is planned for the Home pass.
- **Discover** is an icon-only button.
- **No A or B prompts anywhere.** The help bar leaves them out centrally (it's now a Row, which skips hidden prompts without leaving gaps). The same applies to the RA pages' own prompt bars, the Customize and Filter footers, the Settings pop-up and the launch screen.

## build 144

- **More options (Start on a tile), as on Xbox.** The pop-up now opens with the game's name in large text; the "More Details" heading is gone. Every row has an icon:
  - Game card: opens Game details for now.
  - Add to a group ›: your groups, then New group.
  - Add to Home: says "coming soon".
  - Progressing / Add to Backlog / Completed (and Remove from shelf).
  - Category ›: apps only.
  - Remove, or Restore if the game is already hidden.
  - Customize games & apps, under a rule.

  The panel is dark with no plates under the rows, and the row you're on gets a lighter plate with a green frame. Pages ("Add to a group", "Category") open inside the same pop-up; B or Left steps back out.
- **Remove = hide, with Xbox's confirmation.** A full-width band reads "You're about to remove <title>", and CANCEL starts focused.
  - A game: REMOVE hides it from the library; Filter › Hidden brings it back.
  - An app: Remove from library / from App drawer / from both.

  The old Hide rows are gone from the pop-up.
- **Customize games & apps** opens the layout panel, which used to be the toolbar's View button (now removed). Games, Apps and Play history each keep their own layout (`<page> page - <row>`), starting from Full library's. Full library keeps the Settings-linked rows.
- **Rail.**
  - Signed in to RetroAchievements, the top shows your RA name and avatar (an initial until the avatar loads) in place of "My games & apps".
  - Rows sit on Xbox's 48 px pitch with 40 px plates, and start lower under the name.
  - The Played block moves up, clear of the bottom, where Xbox shows All storage.
- **Books icon.** Full library (rail) and My games & apps (Home nav, App drawer) use a shorter, wider three-spine glyph like Xbox's. The outline and filled versions were redrawn.
- **Prompt pill.** Full library's prompts sit on one dark rounded pill (`ButtonHelpBar.pill`). On a tile they read Launch · Game card · More options · Search · Back.
- **Home.** A on a row tile opens details again (`openGame()`, which follows Added App Launch), and X is Refresh again, as before build 143. The hero's A still resumes its game, and B still goes to Pegasus' menu. In Game details' own rows, X is favorite as before.

## build 143

- **A launches, X opens details.** On Home (the rows and the hero) and in Full library, A starts any game or app straight away. X opens its Game details page; game cards will replace it later. In Game details' own rows, X still toggles favorite. Search results still follow "Added App Launch".
- **Full library:** X on a tile opens details. Filter is on the toolbar, and X still opens it from the toolbar row. The help bar on a tile reads Launch · Details · More Details (Start) · Search · Back. The Apps prompt is gone from this page, and the Played block sits in its corner.
- **Home: B goes to Pegasus.** B is no longer Discover: Pegasus opens its own menu. Discover is on the nav bar. The help bar drops the Discover prompt, and X reads Details. X still refreshes the lists when the nav bar is focused.

## build 142

- **The rail switches at once.** Moving onto Games, Apps, Groups, Play history or Full library shows that page straight away, with no pause. Manage and Settings open only on A.
- **Page switches are fast.** Each page used to run a JavaScript check on every game in the library, about 4,400 of them, at roughly 0.2 ms each. That cost up to 2 s per switch on the harness, because Pegasus' SortFilterProxyModel runs every enabled ExpressionFilter on every row, even rows another filter has already rejected. Pages now filter in two steps:
  - C++ role filters pick a few candidates: titles on the tab, playCount, favorite, players or releaseYear.
  - The exact check then runs on those candidates only.

  The Groups grid and Manage show an empty list, so passing through them doesn't re-sort the library. Play history sorts only its own games and gives your sort back when you leave. A game-id index is built once, in slices after Home loads. Measured on the harness: Play history 14–40 ms, Games ≈10 ms, Apps 30–100 ms. Before: 200–2,300 ms.
- **Apps follow the drawer's hide rule.**
  - "Hide from library" removes an app from Full library and Home only. It stays on the Apps page and in the drawer.
  - "Hide from App drawer" removes it from the drawer only.
  - "Hide from both" removes it everywhere.
  - Drawer-hidden apps keep their app badge and app sheet in Full library.
  - The Apps page and its counts update as soon as you hide or unhide.
- **Apps sheet categories match the drawer's tabs.** On Android the sheet offers Game, Emulator, System and Other; on PC it offers Game, Emulator, Launcher, App and Tool. It also has **Reset to automatic**. An app can no longer be moved to a category with no drawer tab. On PC, System and Other show only when they have apps.
- **PC:** apps and drawer games keep their own system logo and badge, not the Android one. PC games added to the drawer keep the game sheet (Shelf, Groups). Library hides now apply on their system tab too. Power entries stay off the Apps page.
- **Home:** the Favorites row leaves out hidden apps and duplicate imports, like the other rows. "Hide apps" also covers your androidapps collection.
- **Your own Android entry beats the import** even when it uses an `android:` file of its own. Your collection's category rule applies to it.
- Harness: `androidrun.sh` runs the theme as Android, either Pegasus FE or Pegasus X, with a fake import and your own app and game collections.

## build 141

- **Discover** button on the toolbar, beside Sort: opens Discover for the system on the tab (everything, on All games). It hides while the search field is out.
- **The rail follows the cursor:** resting on Games, Apps, Groups, Play history, Full library or Manage shows that page, as on the console; A steps in. **Settings** sits under Manage.
- **Manage:** the rows show the accent frame only (as in Settings) and the list has room for its glow.
- **More Details showed the previous page's game.** Switching page or tab left the tile index at 0, so nothing re-assigned the highlighted game. It is re-read whenever the list changes under the cursor.

## build 140

- **Manage.** The last rail row is live: Hidden games (A unhides), Missing art and Disc sets (A opens the game), Systems with their own tile layout (A sends one back to the Systems settings), RetroAchievements matched by hand (A opens the game), Your groups (A renames, X deletes), and Reset shelf and groups. Rows on the left with counts, the matching list on the right.
- Apps has a **System** tab again alongside Other.
- The tab glow is the accent itself and sits closer to the pill.

## build 139

- Switching tabs with Left / Right on Games, Apps and Play history keeps the cursor on the tab row (it used to drop to the tiles). LB / RB from the tiles still stay on the tiles.
- Tabs take the RA tab bar's pill shape, in the full accent with its two soft rings, while focused; the current tab is in the title face with a pale underline otherwise.
- Apps has an **Other** tab (system apps and anything the drawer can't place).

## build 138

- **App badges follow the App Drawer.** An app's tile (in Apps, Full library, anywhere) wears its drawer category's badge: the Android robot for apps, the RetroArch mark for emulators, the controller for games. The category is the drawer's (its rules plus your reclassifications), so the two never disagree. Three new plates, `cat_app`, `cat_emulator`, `cat_game`.
- **More Details on an app** has a CATEGORY group (Emulator / Game / App / Tool / Launcher) that writes the drawer's own saved category, so a change here shows in the drawer and a change there shows here.
- **Hide, from More Details, for every game:** Hide from library; apps also get Hide from App drawer and Hide from both; Unhide when hidden. Stored where the drawer already keeps it (`appdrawer.libraryhidden` / `appdrawer.hidden`, keyed by package, or file path for a ROM).
- **Filter › Hidden** shows what you've hidden from the library, so it can be unhidden.
- More Details scrolls when it's taller than the screen.

## build 137

- **Apps.** The rail's Apps row is live: your Android apps as tiles, under All apps plus a tab per category the App Drawer knows (Emulators, Launchers, Apps, Tools, Games, System), using the drawer's own rules and your reclassifications, so the two never disagree. Apps hidden in the drawer stay hidden here. Sort, Filter, View and Search as elsewhere; A launches.

## build 136

- The system tabs sit close together (no gap between the plates), and the underline sits where the plate does.
- Start on a group tile no longer opens More Details (that sheet is for a game).

## build 135

- **Groups.** The rail's Groups row is live. Automatic groups from your metadata (Favorites, Multiplayer, Never played, and a group per decade by release year) and your own groups, each tile a 2×2 of its games with the count. A opens a group as a grid with the usual Sort, Filter, View and Search; B comes back. **More Details** on any tile lists your groups under a GROUPS heading: A ticks the game in or out, "New group…" names a new one on the keyboard (the game goes in). The New group tile on the page does the same. Your groups are saved by the theme ("Groups" in Pegasus' memory); the automatic ones cost one pass over the library when the page opens.
- **Shelf names:** Progressing, Backlogged ("Add to Backlog" in More Details) and Completed.
- The system tabs are back to the solid accent plate with the frame glow (build 127's look).

## build 134

- **Play history.** The rail's Play history row is live: games you've launched, newest first, under Today / This week / This month / Earlier tabs with counts. The toolbar shows the highlighted game's play time and when you last played it. Sort, Filter, View and Search work as in Full library.
- The Start prompt reads "More Details" and the sheet is titled that way, with the shelf lists under a SHELF heading (room for more later).
- Filter chips walk in every direction: Left / Right move along the row as well as Up / Down, and Right past the last chip returns to the list.

## build 133

- **The Games shelf.** The rail's Games row is live: your own three lists, Playing, Up next and Finished, as tabs with counts, with the same sort, filter, view and search as Full library.
  - **Start (Menu) on any tile** opens the shelf sheet: Playing / Up next / Finished, or Remove from shelf. The help bar shows the Start prompt beside Apps.
  - In Full library a game on the shelf wears a small chip top-right (a green dot for Playing, white for Up next, gold for Finished).
  - An empty tab shows a card with "Browse Full library" and, when nothing is on the shelf yet, "Add my 5 most played", which fills Playing from Pegasus' play counts.
  - Launching an Up next game moves it to Playing.
  - The shelf is saved by the theme (one "Shelf" entry in Pegasus' memory, keyed by system, ROM path and title, the same identity Resume uses); metadata files aren't touched. The rail can now be walked with Up / Down between Games and Full library.

## build 132

- The header band ends right under the toolbar and the grid starts a little lower, so the top row's focus glow isn't cut off any more.

## build 131

- **Tabs look like the RA tab bar:** a pale accent pill with dark text and two soft rings while focused, a pale underline otherwise.
- **Picks can be removed one at a time.** Inside a category, Left moves the cursor onto the chips; A removes the one under it, Right or B comes back to the list.

## build 130

- **Filters, refined after the console.** Inside a category the rows are pills with the tick on the right and the pick count in a bubble by the title, and a second panel slides out to the left listing everything ticked ("734 games · 2 filters", CLEAR ALL FILTERS, the chips). Two new categories: **Systems** (on the All games tab: mix genres across the systems you tick) and **Rating** (9 and up … 5 and up, or Not rated; a filter, separate from the Rating sort). **SURPRISE ME!** at the bottom opens a random game from whatever the filters leave.
- **Toolbar lined up with the tiles.** Resting tiles sit at 95% inside their cell (box art inside its margin), so the Sort box and the Search button now start and end on those edges instead of the cell's.
- **Search glyph.** Every search button uses the console's "search in a list" mark (a card with lines and a magnifier).

## build 129

- The rail's Games row uses the drawer's controller icon. The Android games badge is its own logo again (build 126 had put the controller there by mistake); the emulator collections keep the RetroArch badge.
- **Favorite frame without the sparkles.** The focus frame overlapped them on the highlighted tile; the lit border, glint and glow stay.

## build 128

- **System badges, third pass.** Marks are scaled once from the full-size logo and lightly sharpened, so thin strokes survive at tile size. Re-cropped for detail: SNES / SFC are the four-button emblem with a side label, Game Gear its discs, Genesis the band alone, Lynx, X68000, Intellivision, SuperGrafx and WonderSwan trimmed to what reads at 30 px. Light plates are dimmed (#d8d8d8) with a fine edge so they read as plates, not holes.

## build 127

- **Tabs, done properly.** The current tab sits on an accent plate with the frame glow while the tab row has focus (as the RA rails do) and is underlined otherwise. On a system's tab the title becomes that system's logo. No more clipped frames.
- **Filters, Xbox style.** Two levels, like the console: "CLEAR ALL FILTERS" up top, then Genre › and Players › (each shows its current pick), and the Favorites / Never played / On RetroAchievements ticks. A enters a category; inside, A ticks, LT / RT jump by first letter through the genres, B goes back; B again saves and closes. Nothing is clipped at the edges any more.

## build 126

- **Filter, Xbox style.** X (or the Filter button) slides a flyout in from the right over the dimmed tiles: tick rows in three groups, Genre (every genre in your metadata), Players (Single player / 2 or more) and Mine (Favorites, Never played, On RetroAchievements). It applies live as you tick; A toggles, X clears all, B closes and keeps. The old centred panel with Name, System and the sort rows is gone: Search, the tabs and the Sort drop-down cover those now.
- **Returning from Game details lands on the tile.** The page used to open at the top and jump to the stored tile on the first move. It now scrolls to it as soon as the rows exist.
- **Android badges.** The emulator/app collections use the drawer's RetroArch icon and Android games the drawer's controller icon, instead of the robot.

## build 125

- **System badge moves on focus.** On the focused tile the badge fades out of the bottom-left corner and in at the top-left, leaving the corner to the name bar (a cross-fade of two copies of the same cached plate; nothing animates its layout).

## build 124

- **Full library fixes from the device.** The header is a solid band now, so rows scrolling up pass under the title, tabs and toolbar instead of over them. The system badge stays put on the focused tile (the name bar starts after it) rather than fading out, and Box Art / 3D Box tiles don't get one, since the box carries its own branding. The tab row is a little taller and wider so the focus frame around the current tab draws whole; it used to be clipped to two stray vertical lines.

## build 123

- **System badges, polished.** Every mark now sits whole inside its plate with even padding (the NES badge is the complete Nintendo oval, no "NES" text; nothing is cropped through any more, and the generator checks that). Text labels are gone wherever the emblem alone says which system it is (GameCube, Saturn, Switch, TurboGrafx, Apple II…); only shared emblems keep a small label (the Atari numbers, SFC, Neo Geo). Emblems fill 70% of a compact plate and wordmarks 60% of a pill, centred on the mark itself. Plates flip light or dark for contrast, and a few forced plates get a one-pixel outline.

## build 122

- **System badges.** The system mark on Full library's All games tiles is now a curated badge, Xbox GAME PASS / EA Play style: a solid rounded plate in the system's own color with its emblem (the 3D N, the Dreamcast swirl, the GameCube cube…) or, for wordmark-only systems, a wide pill. One per logo in `assets/images/logospng` (136), in `assets/images/sysbadge/`, built from those logos by the new `tools/make_sysbadges.py` (Pillow; re-run it after changing the MAP table). A system with no badge falls back to its plain logo over a dark corner. Badges size to a quarter of the tile's height.

## build 121

- **Full library.** All Games is now Xbox's My games & apps › Full library:
  - A rail on the left: Games, Apps, Groups, Play history, Full library, Manage. Only Full library works yet; the others are dimmed and skipped until they're built. At the bottom, where Xbox shows storage, a ring shows how much of your library you've played.
  - Tabs: All games, then one per system in Home's order. LB / RB switch tabs from anywhere on the page (they wrap); Left / Right on the tab row switch too. Opening a system from Home lands on its tab.
  - Toolbar: a Sort drop-down (A–Z, Z–A, Last played, Most played, Rating, Release date), the game count, Filter, View (the tile settings that Y used to open) and Search.
  - Search sits at the right end and slides out leftward, as on the RA pages; Filter and View slide along with it. The keyboard rises from the bottom and the tiles narrow as you type. Y opens it from anywhere. Typed text is matched as text: a "(" or "+" in a name no longer breaks the filter.
  - Every tile on the All games tab carries its system's logo, small and in full color in the bottom-left corner (the name bar takes that corner on the focused tile). New Global/SystemBadge.qml, built only where it's shown.
  - Up from the top row goes to the toolbar; Left from a row's first tile goes to the rail. Panels opened from the toolbar hand focus back to their button.
  - The list view, its preview panel and the old header with the nav icons are gone (about 900 lines). Settings › Library loses View, Blurred background, Scanlines, "List: hide" and "LB/RB on a system"; the tile rows are never greyed for being in list view any more.
- Home's nav label reads "Full library", like the page.

## build 120

- **Spelling.** One RoundedArt shader comment said "colour"; now "color", like the rest of the theme.

## build 119

- **Progress badges: smoother widescreen sides.** The stretched sides of each badge are now a soft 9-tap vertical average of the edge column, darkening up to 35% toward the outer edge, so busy badges no longer streak into hard stripes and the badge itself reads as the subject. Same single pass in RoundedArt.
- **Progress header blur without the hitch.** The header art used to animate its blur radius as it folded, re-blurring every frame (a 49 ms frame in the harness). It is now blurred once, on the first fold, into a cached copy that cross-fades in and out with the fold. Folding holds 60 fps (worst frame 11 ms in the harness).
- **Cleanup.** Removed AchievementsView's unused `lastPlayedText()` and RASortMenu's unused `current` property (and the two places that set it).

## build 118

- **Progress art: the badge itself, widescreen.** Each achievement card's picture is the RA badge, "widescreen patch" style: whole and crisp at the card's full height in the middle of a 16:9 panel, with the columns just inside its edges stretched outward to fill the sides (sampled 2.5 px in, so a thin rim isn't what fills them). Nothing is warped or blurred. Flush left and rounded with the card; locked ones are RA's grey badge with a lock. Replaces build 117's game pictures with the badge inset. Drawn by RoundedArt's new `stretchEdges` mode in the same single pass, no extra cost.

## build 117

- **Gaming: Fanart + logo is the default now**, and the logo sits in the bottom-left corner (top-left on a Mythic tile, whose bottom is the star and laurels), over a soft dark wash. One fixed spot for every game: choosing the calmest corner of each picture would mean reading its pixels per card. Box art is still in Settings › Retro Achievements.
- **Progress header folds like Gaming's:** while searching and once you scroll past the first couple of achievements; it unfolds at the top. The header's art blurs as it folds (no blur pass while it's open).
- **Progress art, wide as on the console:** RA has no wide art for achievements (badges are small squares), so each card shows the game's own pictures, 16:9, the card's full height, flush left and rounded with the card: your fanart and screenshots (and title screen, banner) when the game's in your library, then RA's in-game and title shots, a different one card by card. The achievement's badge is set into the bottom-left corner. Locked ones: the picture dimmed, RA's grey badge and a lock. No blurred background.

## build 116

- **Gaming page art: Box art or Fanart + logo** (Settings › Retro Achievements › Game art on the Gaming page). Fanart + logo shows your fanart (else screenshot), centred, with the game's logo top centre over a soft dark wash so it reads on bright art; a game with no fanart falls back to box art, one not in your library to RA's icon. Box art stays the default. Mythic tiles keep their frame either way.
- Test harness: the fake RA server's newest games are now nine library games (one mastered), so library art shows on several cards; test logos are generated for them.

## build 115

- **RetroAchievements uses the match Pegasus X saves (Pegasus X build 2202+).** Pegasus X now matches far more games (PS2 especially: by name when RA doesn't list a disc's hash, II/2, &/and, alternative titles) and keeps picks made by hand; the result is on each game (game.extra "ra-id", "ra-match", ...).
  - **Read first:** a game's RA page reads its "ra-id" before anything else. An ID opens that RA game straight away, with no search and no picker; "0" shows "Not on RetroAchievements" (and that you marked it so, when you did) with no picker, and says to change it in Pegasus X's Library. Only a game Pegasus X hasn't checked yet falls back to the theme's own name search (the not-found screen then says "Not checked by Pegasus X yet"). Before, the theme's own saved pairs came first and Pegasus X's ID second.
  - **Picks are saved in Pegasus X:** a game picked with the theme's picker (Press A on the not-found screen, or Find in your library) is saved through Pegasus X (`Internal.settings.raSetMatch`, with the title, achievements and points), so it sticks, and every later Pegasus X scan keeps it. Guarded, so stock Pegasus still works and keeps the theme's own pairs as before.
  - **Pegasus X's list in the picker:** on Pegasus X the picker shows Pegasus X's own list and ranking (`raLoadList` / `raListReady` / `raCandidates`), the same as its Library's picker; the theme's list if that fails.
  - **Live:** the RA page and Game details' RA button follow game.extra, so a match picked in Pegasus X's Library shows as soon as you're back in the theme, no reload.

## build 114

- **Gaming tiles back to full size, a little wider:** the card's full height and 1.12x as wide (build 113's 3:4 shape was too small). Box art is cropped from the top, where its title is; RA's icons stay centred. RoundedArt can now crop from any height (`cropY`, 0.5 = centre as before), with no change for the tiles that don't ask.

## build 113

- **Gaming shows your box art:** when a game is in your library, its card shows your box art (front, else poster) in a box-art shape (3:4, the card's full height); otherwise RA's icon in the same shape.
- **Mythic tiles are rounded all round:** a Mythic game's art is now a tile of its own, rounded at every corner (it looked cut off on the right), with the picture inset inside the border and rounded too. Other games keep the art flush with the card, rounded on the left.
- **More detail in the Mythic frame:** fine light and dark lines either side of the border, brackets with diamond studs inside the top corners, diamond caps on the side bars and a shared foot under them, specks of light in the accent band, a berry at each laurel tip, and the star's short rays and sparkles. The frame now fits any shape (box art or square icons).

## build 112

- **The Mythic frame, as detailed as Xbox's** (Gaming, on every 100% game: mastered or completed). One overlay over the art, in your accent: the art deepens into the accent at the bottom; a bright border with a fine light line inside it (rounded on the left, square on the right, so it's one with the card); stepped light bars up both lower sides; laurel branches running out either side of the bottom centre; the header's faceted Mythic star, with its back star and a glow, over them; and a glowing sparkle in each bottom corner. Drawn as one SVG (raEmblems.js `mythicFrameArt`), rendered once at the card's size and shared by every Mythic card. Original shapes, not Xbox's artwork.

## build 111

- **Bigger game and achievement pictures, one with the card (Gaming and Progress).** The picture is now the card's full height (cards grew from 124 to 150), flush with the card's left edge, its left corners rounded with the card's and its right corners square where it meets the panel, as on the console. No blurred background (build 110's wide panel is gone). Rounded in the picture's own draw (RoundedArt), no extra layer.
- **Mythic frame fits the new art:** the rim is drawn inside the picture now, so nothing hangs off the card, and it's square on the right like the picture; the star and sparkles sit inside it as before. The outer glow is gone (the mastered card's accent warmth carries it).

## build 110

- **RA search bar stops at the sort-direction button.** On Gaming it was a fixed 440 px wide, so on narrower screens it slid over the ascending / descending button; it now grows only as far as the space after that button (and the game count it covers is hidden while you search).
- **Search glows like a focused tile:** the open search field has your accent ring with a soft accent glow around it, on with Settings › Frame glow (RASearchBar.qml, shared by Gaming and Progress).
- **Search on Progress:** a Search button after Filter (Right from Filter reaches it). The bar slides out, the header folds up to the title strip, and the keyboard comes up with the first matching achievement names as suggestions; the list narrows to names and descriptions that match. A or B puts the keyboard away and keeps the search (the count line shows it, and the Search button keeps a dot); opening another game starts without one.
- **Achievement art, as on the console:** each card's picture is now a wide panel the card's full height, flush left with its left corners rounded: the badge blown up and dimmed across the panel, and the badge itself, crisp, full height in the middle.
- **Mythic frame star:** the seal with laurel sprigs on the bottom edge is replaced by the detailed Mythic star from the header (faceted lit / shaded arms, bevelled inset star, back star, cut diamond, sparkles), smaller and inside the frame at the bottom.

## build 109

- **Fix: after closing All Games, the stick and A could do nothing on Home** (touch, Y, X, B, Start and Select still worked). Root cause: Home re-picks its rows when it gets focus back (Recommended, the hero), and a rebuilt row destroys the tile that held focus. Focus then stopped at Home's own root, which handles Y, X, B and LB/RB itself, but not the stick or A, which belong to the rows and tiles. Two guards now: once the screen transition has finished (not during it), Home checks that the nav bar or the current row really has focus and puts it back on the grid if not; and if a stick / A press ever reaches Home's root unhandled with nothing focused, that press puts focus back on the current row, so the next one works. Each recovery logs `[home] focus re-seated on row N` in lastrun.log.

## build 108

- **Favorite frame, simplified, and it no longer hides video previews.** Root cause: a tile's video preview plays *behind* the tile while its art fades out, and build 107's frame drew its rim and glow as filled shapes back there, covering the video. The frame is now outlines only, nothing inside the art: a lit accent border with a brighter glint along the top, a thin dark inner line, a soft glow ring (Frame glow), and two sparkles on the border, upper left and lower right. The crest and the side rails are gone.
- **Settings rows change like Xbox's:** A on a row starts changing it (the arrows light up in your accent, the card deepens), Left / Right change the value, A or B finish. Outside that, Left / Right no longer change anything by accident; Left goes back to the page list. The prompts say Change, then Done / Back. The grid pages already worked this way.
- **Settings follows Background dimming and Bottom fade:** the area below the header is dimmed (with the soft shadow under the header) and the bottom of the page fades into the background under the prompts, like the Library and RA pages. Both settings' descriptions say so.

## build 107

- **Favorites wear a new frame ("Sovereign")**, on Home rows and the library grid: a lit accent rim (brightest at the top) with a thin dark line inside, light rails up both sides, and a crest on the top edge (a metal-edged shield with a cut gem, swept wings either side), with a soft glow when Settings › Frame glow is on. It replaces the 2px accent border and the accent glow. All in your accent color; on Light the rails are a deeper accent so they don't vanish. Settings › Favorite tile accent still turns it off. Built only for favorite tiles (flat shapes and one SVG, no blur).
- **Light means light menus, as on Xbox.** With Background color › Light, the App Drawer, the All Games / system Y panel, the filters panel, the on-screen keyboard (with dark glyphs), library search, the disc picker, the Settings page's cards and info panel, and the color picker are near-white with dark text. One shared palette (theme.qml `menuPal`) so they all match; Dark is unchanged.
- **Black text no longer looks smudged on Light.** Root cause: effects meant for white text stayed on when the text turned black. The nav labels (Home, Discover, RetroAchievements…) drew a 70% black outline round the letters, and row titles ("More games by…") a heavy black drop shadow; on black text both turned into a blur. Both now apply only to light text. Library tiles' fallback titles keep a dark outline in Light too (it was the light background color, which washed the white text out).

## build 106

- **Custom color is picked, not typed.** Settings › Appearance › Custom color opens a picker:
  - **Color:** Left / Right slides round the colors (hold to sweep).
  - **Shade:** seven, light to deep. **Richness:** five, vivid to grey.
  - **Match my RA avatar** and **Match a game's art** (Left / Right picks one of your last 10 games) read the picture and offer its five strongest colors as chips.
  - **Enter a hex code** still opens the keyboard, for anyone who has a code; it goes back into the picker to preview first.
  - A **live preview** shows the pick on a header, a focused tile and a button, with the mid and dark shades made from it. A (or Apply) saves it and picks Custom; B leaves without changing anything.
- **"Color" everywhere:** the theme's text, comments and docs spell it the American way ("Not a color", and so on).

## build 105

- **Social, redone after the console's.** The band shows the newest activity big: who, "unlocked **Achievement** in Game", a **View** button (that player's card) and the achievement's badge faint on the right. The rail is now **Activity feed, Friends, Following, Followers, Leaderboard, Top 10 worldwide**.
  - **Activity feed:** the last 7 days of unlocks by you and up to 40 people you follow, newest first, as cards two to a row: avatar and name, how long ago, the badge, points and title, and the game (softcore unlocks say so). A opens that player's card. It's read the first time you open Social (one request per person), and again after a refresh.
  - **Friends** (people you follow who follow you back), **Following** and **Followers** are listed by name.
  - **Leaderboard** holds what used to sit on the band: your rank among the people you follow, who's next up, your site rank, then everyone by points.
  - Keys: Up from the top of the feed or a list reaches View, Up again the tab row.
- **Subsets diagnostic:** opening a game's Progress now logs `[RA] subsets for "<title>" (key …, console …, N games listed): K found`, to find why a known subset shows greyed (RA's console lists do include subsets, so it isn't that).
- Test harness: the fake RA server answers GetUserRecentAchievements.

## build 104

- **The tab row is a place you can be**, as on the console: Up from the very top of any tab (Welcome's awards or first button, the top of Social's or Awards' lists and rails, Gaming's quick buttons or rail, Progress's Mythic card or rail) moves focus onto the tabs, and the selected tab becomes the lit pill with a soft glow. Left / Right switch tabs as you go, Down or A goes back into the tab where you were, B leaves as anywhere else. Back in a tab, the selected tab shows the accent line again.

## build 103

- **Progress hero:** Points, Achievements and Overall progress sit lower, centred on the Mythic card; the card is a near-solid grey with no glow of its own; long game titles wrap onto a second line.
- **The Mythic card is selectable** (Up from the toolbar, or from the top row of Stats): it wears the focus frame (with glow, per Settings › Tiles › Frame glow) only then, and A opens your **Mythic collection**: you, the Mythic star, how many, and the art of every game you've taken to 100%, newest first, laid out by count: up to 25 as big tiles five to a row; up to about 80 the five newest big and the rest small beneath; more, all small, as many as fit. Art is your box art when the game is in your library, else RA's icon. A or B closes it.
- **Welcome:** the left column is spread out like the console's. **Friends** (people you follow who follow you back: RA has no friends as such, and this is its nearest thing) replaces Rank, which stays in the header. The award strip shows **RA's badges first**, its site awards (Achievement Unlocks / Points Yield, Patreon Supporter, Certified Legend) and event awards, then your newest game awards; a site award without an image shows a ribbon, and the awards panel describes the Yield awards in words ("Earned 20,000 points").
- Test harness: the fake RA server gives two site awards (one without an image).

## build 102

- **On-screen keyboards: X and Y use the help prompts' button images** (delete and space), so they match the prompts and follow your controller layout, on every keyboard in the theme.
- **Home search: the keyboard shows suggestions too**: the first four titles in your library matching what you've typed (those starting with it first), worked out a moment after you stop typing. Picking one searches for it straight away.
- **One set of prompts across the RA page**: X is Refresh on every tab (it was Y on Welcome, Social and Gaming, X on Progress), and A always reads "Select" (no more Reverse, Filters, Details, View, Profile, Apply, Match or Buttons). The achievement pop-up no longer shows LB / RB prompts (they still step through the achievements).
- **Fixed: Select didn't open the App Drawer over the achievement pop-up** (nor over Filters, the top 100, a player card or the match picker). Root cause: those pop-ups mark every key as handled, so Select never reached the theme, which opens the drawer only for keys nobody took. They now let Select through.
- The achievement pop-up's **Launch game** uses the controller icon (the App Drawer's Games icon), and its achievement list marks the diamond by the rarity tiers like the cards (Very and Ultra Rare).
- **Gaming: Mythic games wear a Mythic frame**, after the console's: a brighter rim, a four-point star on the bottom edge with laurel sprigs running out to the corners, and a sparkle in each bottom corner, all in your accent (original shapes, raEmblems.js mythicSeal / sparkle). Removed the old star image it replaces (assets/images/ra/ra_star.svg).

## build 101

- **Gaming search: the keyboard sits near the bottom**, as on the console, with the search bar and the first results above it (the header folds up while you search).
- **Suggestions above the keys**, as on the console: as you type, the matching titles from your list (as many as fit, in the list's order) appear in the strip above the keyboard. Up from the top row of keys moves into the strip, Left / Right choose, A fills the search with that title, Down goes back to the keys; a tap picks too. The console moves this with the right stick, but Pegasus doesn't pass the right stick to themes, so it's the d-pad here. Any screen using the shared keyboard can offer suggestions the same way (VirtualKeyboard.suggestions).

## build 100

- **Sort menus sit higher**: centred on the sort box, as on the console (on Gaming it reaches up over the quick buttons).
- **Fixed: no glow on the sort menu's focus frame.** Root cause: the frame's glow reaches past its row, and the rows drawn after it painted over it. The focused row is now drawn above its neighbours, so the glow shows, and it follows Settings › Tiles › Frame glow like every other frame.

## build 99

- **Gaming's sort menu matches the console's**: Last played, Name, Completion percentage, **Total points** (in Gamerscore's place), Achievements unlocked, in that order. The menu opens over the sort box, opens on the sort in use, and has no accent line beside it (also on the Progress page's sort menu).
- Total points sorts by the hardcore points you have in each game (softcore breaks ties). RA's game list has no points, so the first time you pick it they're read from your recently played list, 50 games a request (CheevosData.loadGamePoints), then kept for the visit.

## build 98

- **B on Progress goes back to Gaming**: the game closes and Gaming takes its place again, where you left it in the list (a second B leaves RA). The exception: opened from a game's details page (its trophy button), B goes straight back to the details page. B on Welcome, Social and Gaming still leaves RA; on Awards it goes back to Welcome. The mouse's back button does the same.

## build 97

- **Welcome:** a Twitch icon under your stats, where the console shows its linked accounts (for looks for now; it isn't focusable). Your image, cut out to white on transparent (assets/images/twitch.png).
- **Fixed: "Hide button help" didn't hide the RA page's prompts**, nor the Progress page's, the library search results' or the Library side panel's. Root cause: those draw their own prompt rows instead of using the shared bar, and none checked the setting. They do now. (The manual's zoom control, a settings card's action and the settings panel's Back are part of their controls and stay.)

## build 96

- **Rarity tiers are back**: Ultra Rare (under 5%), Very Rare (under 15%), Rare (under 30%), Uncommon (under 55%) and Common, each in its color, on every achievement card and in the achievement pop-up, with the diamond on Very and Ultra Rare. Root cause: build 78's redesign followed the console's Progress page, which only marks "rare" (under 10%), and replaced the old five-tier label with that. The Filters pop-up's Rare now means any rare tier (under 30%), Common the rest.
- **Gaming Filters: a Sets column with "Has subsets".** It finds the games you've played that RA has a subset for (and the subsets you've played themselves) by reading the RA game list of each console you've played, the first time you pick it (one request per console; lists are kept a day).
- The log now notes how many subsets each console's RA list has ("[RA] list 5: 812 games, 3 subsets"), to check whether RA still lists subsets as games of their own.

## build 95

- **Welcome:** your latest awards are two rows of five (the ten newest); the "Latest awards" label and the "Member since" figure are gone.
- **Gaming: the header folds up**, sliding from the full band with your stats to the slim tab strip, while you search, while a search narrows the list, and once you scroll past the first game (or leaderboard); back at the top it slides down again. This is what the console does as you move down its list.
- **Social: A on a player opens their card**: avatar (with a dot when they're online), what they're doing, their motto, points, softcore points, RetroPoints, site rank and when they joined, and their three most recent games with progress. One request per card. Tapping the selected row opens it too; A or B closes. The A prompt on Social's lists says "Profile".
- Fixed: the page's prompts could show the tab you just left (Gaming showed Social's "Profile"). Root cause: the prompts are rebuilt the moment the tab changes, before each tab's "shown" state has caught up, so they read the old tab. They now go by the tab's name.
- Test harness: the fake RA server gives other players summaries of their own (points, rank, motto, recent games).

## build 94

- **RetroAchievements is one page.** A game's achievements are now its **Progress** tab, which takes Gaming's place while a game is open (Welcome / Social / Progress), as on the console. Opened from Gaming, Welcome's awards or the Awards page, or straight from a game's details page (its trophy button), with the other tabs there as usual. LB / RB move between the tabs; **B leaves RA from any tab** (back to Home, or to the game's details page). Welcome's Recently played and Search games close the game and bring Gaming back.
- Opened from a game's details page, Progress first finds the game on RA ("Checking RetroAchievements…"); when nothing matches it says so, and A lets you pick its RA game from that console's list (the same picker as Change match).
- Faster between a game and the rest of RA: the page stays loaded, only the Progress tab loads and unloads, instead of swapping whole screens.
- Your game list (RA's biggest request) now loads only when Gaming or Awards is shown, so going straight to a game from its details page asks RA for less.
- Removed: the separate game page and RA lookup screens (GameAchievementsView.qml became RAProgressTab.qml; RAGameEntryView.qml is gone), their two screen loaders and the navigation functions and flags that tied the three screens together, the RA-search return path (nothing opens the RA search any more), and the RA logo only the lookup screen used.
- Gaming search: the keyboard no longer has a "Search games" title (the search bar already says it).
- Test harness: one test game carries a banner and an x-ra-id (harness library only).

## build 93

- **Progress page: the top image is the game's banner**, then its fanart, then a screenshot (RA's in-game shot when the game isn't in your library). Banners are wide, made for a strip like this one.

## build 92

- **Game details media carousel: a banner's label now says "Banner"**, not "Screenshot". Root cause: the label is worked out from the file's path, and no rule matched a banner, so it fell through to the last one ("Screenshot"). The game's own banner asset is now recognised first (any file name), then "banner" in the path.
- **Awards is under Welcome**, not Social: Welcome's Awards button opens it with Welcome underlined, and B goes back to Welcome. Social is back to Following / Followers / Top 10 worldwide.
- Progress page: Y no longer cycles the sort (the sort drop-down does that); its "Sort" prompt is gone.

## build 91

- **Fixed: the Gaming tab could come up empty.** Root cause: build 90 added four requests (profile, following, followers, top 10) to the burst the RA page fires when it opens, about eight at once. RetroAchievements' web API turns bursts away ("429 Too Many Requests"), more so when another app on the same account is also calling it (Pegasus X's RA scan). When the library request was refused, Gaming stayed empty until the next visit. RA requests now go through a queue, three at a time with the library first, and a refused one waits and retries (1, 2, 4, 8 s) instead of failing. Tested with a fake server that turns every request away once.
- **Fixed: no focus frame on a game's achievement list after a trip to the rail.** Root cause: passing over Stats on the rail pointed focus at the Stats tiles; coming back to Achievements and pressing Right left it there, on tiles that aren't shown in the list view, so nothing on screen had the frame (and Down moved an invisible cursor). Going back into the list now always focuses the list.
- Fixed: the A "Details" prompt was missing on a game's page until you moved; it now appears as soon as the achievements arrive.
- **Tabs, as on the console:** plain labels with an accent line under the selected one (RATabBar), on every RA page. The RA page's tabs are **Welcome / Social / Gaming**; Search and Awards are no longer tabs, and X no longer opens the library search there.
- **Awards** is a page under Social: the last entry on Social's rail shows a card for it (A opens it), Welcome's Awards button opens it too, and B goes back to Social.
- **A game's page is now "Progress"**, with **Welcome / Progress / Social** across the top centre (LB / RB or a tap go to those tabs). The box art beside the title is smaller.
- **Gaming toolbar:** the sort is a drop-down (Last played, Completion, Title, Achievements unlocked) with no "Sort:" label, and a direction button to its right (each sort starts in its natural direction). On the right: "Filter applied" (only when a filter is on), **Filter** (a pop-up: Status and Mode columns) and **Search**, which slides a search bar out with the on-screen keyboard under it; the list narrows as you type, and the Search button keeps a dot while a search is on. Welcome's "Search games" goes straight there.
- **Progress page toolbar** matches: the sort drop-down, a direction button, "Filter applied" and Filter. The Filters pop-up has column headings (Set / Status / Type). LB / RB now switch tabs instead of stepping the status filter.
- **Welcome: your awards open a side panel** (after the console's Badge showcase) over the page: every award, newest first, with the game, its console, the kind (Mastered, Completed, Beaten, softcore) and the date. A on one opens that game's progress; tapping a badge in the strip opens the panel on it.
- Shared pieces: RATabBar (the tabs), RASortMenu (the sort drop-down); RAFilterDialog takes any page's columns.
- Test harness: the fake RA server can turn every request away once (FAKE_RA_REFUSE=1).

## build 90

- **Welcome tab** (it replaces Recent), after the console's profile Welcome. Over your accent, bright to dark: your name and points, your username big, what you're playing now and your motto, your rank / following / followers / member since, and a strip of your latest awards; your avatar in a circle in the middle; and a column of buttons on the right (Recently played, Awards with your count, Search games, Refresh, RA settings). The RA page opens on Welcome from Home and the App Drawer; a game's own page still opens straight to its progress, and backing out of a game returns to the tab you came from. The header shrinks to a slim strip on this tab.
- **Social tab, as a points leaderboard of people.** On the header band: your rank among the people you follow, who's next up and how far ahead, and your site rank. Below, a rail (Following, Followers, Top 10 worldwide) and the ranked list with avatars and hardcore points; your own row is in the accent and is always in Following and Followers.
- **Leaderboards moved to the Gaming tab** (rail: Achievements, Leaderboards), and off every game's page (back to Achievements / Stats). Your games, most recent first; A on one lists its leaderboards with the #1 and your score and rank; A on a leaderboard opens its top 100 (LB / RB: top / you); B steps back out. The prompts follow along (View, then Top / You / Close).
- **Achievement pop-up:** the badge is now the card's height and sits flush against its left edge, so the two read as one piece (the card's left corners are square where they meet). On 16:9 it's cropped evenly at the sides to fit. Badges are scaled without smoothing, so RA's 64 px pixel art stays crisp.
- The top-100 box sits clear of the button prompts.
- Test harness: the fake RA server serves profiles (motto, what you're playing), who you follow and who follows you, and the top 10.

## build 89

- **Achievement pop-up** (A on an achievement), after the console's: over a blurred, dimmed copy of the game's art, the badge big on the left; in the middle the game, the achievement and its points (a diamond when rare), its description, locked or when you unlocked it (hardcore / softcore), how many players have it and its type (progression, win condition, missable, subset, unofficial), then **Launch game** (or **Find in your library** when it isn't matched) and **Change match**; on the right the game's tracker: points and achievements as rings, the Mythic card and the achievement list. Moving in the list (or LB / RB) changes the middle card. Icons are Fluent icons (controller, link, search, lock, check, flag, diamond).
- **Launch game and Change match moved into that pop-up**, off the top of the page, as on the console.
- Fixed (process): the balance check was being run without file names, which checks nothing; every QML and JS file has now been checked (all balanced) and it's run with the files from here on.

## build 88

- **Leaderboards on a game's page** (rail: Achievements, Leaderboards, Stats). Every leaderboard of the game as a card: its name and description, the #1 entry, and **your** score and rank (or "No entry yet"). A opens the top 100 over the page, opening on your row (in the accent; when you're further down it's added at the end), with LB / RB to jump to the top or to you. Two requests when Leaderboards opens, one when a leaderboard does.
- **Stats tiles at the console's size:** two columns of big tiles (title, a large value, a line under it) that you move through with the cursor and that scroll, instead of three columns of small ones.
- RA game page: a **Mythic** game's fanart is at **60%** (others stay at 50%).
- Fixed: the game page could read the old view for a moment when you changed it on the rail (so Leaderboards wouldn't load); it now goes by the rail position itself.
- Fluent icons are decoded at twice their drawn size, so the bigger ones stay sharp.
- Test harness: the fake RA server serves leaderboards (GetGameLeaderboards, GetUserGameLeaderboards, GetLeaderboardEntries).

## build 87

- **Fixed (for real this time): the system tiles flashing when you go up to the strip.** Build 86's change didn't touch the cause. Measured on your recording: the strip glides down, jumps back to where it started for one frame, then carries on. Measured in the harness: switching the page into "glide" mode moved it ~40 px the wrong way before the glide began. Root cause: Home's page list snaps to whole rows (for the wheel and touch), and changing how it follows focus makes it re-snap; on a fast screen that snap landed a frame into the glide. Row snapping is now off while the glide runs and back on when it lands. Build 86's one-step Up is kept.

## build 86

- **Fixed: the system tiles flashing when you go up from a row to the strip.** Root cause: as the page glides down to the strip, one frame was drawn back at the starting position (measured in a screen recording: the strip moved down smoothly, then jumped back once, then carried on), which reads as every tile flashing. Up only switched the page to "glide" mode before changing rows when you were on the row right below the strip; from any other row, or across a hidden row, it stepped one row at a time in "follow the focused row" mode, and the list started its own scroll before the glide took over. Up now works out the destination first, switches to glide mode, and goes straight there.
- RA game page: the fanart behind the top is at **50%** (was 30%).

## build 85

- **Fixed: the Home background running one step behind and flashing between rows and the system tiles.** Root cause: the background only fades once its picture has finished decoding, and a big one (a system background, especially with High Quality Mode's 1.1 s fade) could finish *after* you'd already moved on. It was faded in anyway (the previous item's art behind the new one), then a second full fade went to the right picture. A picture that arrives after you've moved on is now dropped, and the current one fades in straight away.
- **Fixed: App Drawer icons popping in on the first open of each session.** Root cause: since the drawer started being built on first open (to speed up startup), its icon pre-loader ran in the same moment as the rows, so icons decoded while the drawer slid in. The drawer is now built in the background from 7 s after start, at the first moment you've been idle for 1.5 s, so the icons are decoded before you open it (opening it sooner still builds it at once). Startup is unchanged, and the one-off build frame doesn't land mid-scroll.

## build 84

- **Works with Pegasus X's RetroAchievements matching.** Pegasus X hashes your ROMs the way RA does and writes the result into your metadata as `x-ra-id`, which the theme uses as the match everywhere (Game details' RA button, Launch game, box art and fanart on the achievements page, the Awards photos). When Pegasus X found a ROM isn't on RA (`x-ra-id: 0`), the theme no longer guesses by title, so the game gets no RA button and isn't paired with a look-alike. Without Pegasus X, title matching works as before.
- A match you pick in the theme (Change match / Find in your library) now beats the metadata ID, so the picker always wins over an older or title-based match.

## build 83

- **Tell the theme which RA game a game is, two ways.** Both beat title matching, in both directions (Game details' RA button, and Launch game / box art / fanart on the achievements page and the Awards photos):
  - **In your metadata:** add `x-retroachievements: <RA game ID>` to a game in its `metadata.pegasus.txt` (the number in the game's retroachievements.org address). `x-ra-id` works too.
  - **In the theme:** on a game's achievements page, **Find in your library** (when it isn't matched) or the **Change match** button (link icon, right of Launch game) opens a picker: a list with the best guesses on top, and a search box with the on-screen keyboard (Y). Opened from your game (its details or RA Search), it picks the RA game; opened from the RA page, it picks which of your games this is. The pair is remembered in the theme's settings.
- **Filters pop-up, Set column** (RA's version of the console's Original / Add-on): **All** (base set plus subsets), **Base set**, **Subsets** and **Unofficial**. Subsets ("[Subset - Bonus]" and the like) are found in the console's RA game list and loaded after the base set, with your progress, each card tagged with its subset; the page's numbers and the Mythic card stay the base set's, as RA's mastery does. Unofficial achievements load only when you pick that filter (one request) and always show locked, since they can't be earned. Achievement types moved to a third column.
- Fixed: after closing the Filters pop-up, keys kept going to the hidden pop-up (B didn't leave the page).
- Test harness: the fake RA server serves console game lists with subsets and unofficial achievements (GetGameList, GetGameExtended).

## build 82

- **Games whose title is spelled a little differently on RA now match your library.** The theme pairs your games with RA by title, and a space or an accent was enough to miss: RA's "~Hack~ Pokémon **FireRed**: Rocket Edition" never matched "Pokémon **Fire Red**: Rocket Edition", so that game had no RA button on Game details and its achievements page said "Not in your library". Titles now match ignoring spaces, accents ("Pokemon" = "Pokémon") and "&" vs "and". This fixes the details-page RA button, the Launch game button, box art and fanart on the achievements page, the Awards photos and the progress bars in Search.
- **Game achievements top, rearranged:** box art and title top left, with the **Mythic Achievement** card under them, as on the console. Until a game is 100% the card shows a **locked wreath** (a padlock in a laurel wreath, in greys) with your achievement count, percent and a bar; at 100% it shows the Mythic star with how and when.
- **Filters pop-up** (A on Filter), after the Xbox one: two columns of radio buttons and Apply. Left is RA's achievement types (All, Progression, Win condition, Missable); right is All, Locked, Unlocked, **Rare** (under 10% of players) and **Common**. Nothing changes until Apply; B closes it. The Filter box shows what's on (e.g. "Filter: Locked · Missable"); LB/RB still step through the right column.
- Test harness: with `FAKE_RA_LIB`, the mastered fake game is titled the RA way ("~Hack~ SkyRally 87" for "Sky Rally 87") to exercise the matching.

## build 81

- **Awards tiles are photos.** Each tile is filled by your fanart for the game when it's in your library (else its screenshot or box art), or RA's game icon cropped to fill it when it isn't (those are small, so they look softer). The name and award sit on a dark fade at the bottom, white in both themes. Mythic tiles get an accent rim and the Mythic star in the corner; beaten ones keep the flag.

## build 80

- **Game achievements page, revised.** Top left is now the game's **box art** (yours when the game is in your library, else RA's), as big as the top allows in its own shape. The fanart behind it is at **30%** over near-black, and only a **100% (Mythic) game** gets the accent background and fade; that card now reads **Mythic Achievement**. A **Launch game** button sits under the stats (Up from Sort / Filter, or Right from the rail on Stats); it says "Not in your library" and is greyed out when there's no copy to launch. A on an achievement no longer launches the game, and the A prompt only shows where A does something (Launch, Change, Select).
- **Achievement art** is the badge itself, clear, at the card's full height; the blurred blow-up behind it is gone.
- RA header: **Mythic Achievements** instead of Mythic Games.
- Looking up your copy of an RA game uses a title index built once (instead of one pass over the library per lookup); box art, fanart, Launch and the Pegasus stats all share that lookup.
- Test harness: the fake RA server serves box art, and `FAKE_RA_LIB=<testenv/lib>` gives two of its games titles from the fake library (one mastered) so in-library paths can be checked.

## build 79

- **Stats for each game** (left from the achievement list, then down to Stats on the rail): tiles with **time played, times launched and last played** (from Pegasus, when the game is in your library), points (hardcore and softcore), RetroPoints, unlocked in hardcore, your rarest unlock, first and latest unlock, your award and when, how many people play it, and **your rank** among them (one RA request, only when Stats opens). The rail works like the Settings page list: an accent plate while you're on it, Up/Down switch views straight away, Right goes back to the list.

## build 78

- **A game's achievements page, redesigned after the Xbox Series game Progress page.** The top shows your fanart for the game (when you came from its details page; otherwise RA's in-game screenshot), dimmed and fading into your accent, with the game's art and title, a **Path to Mythic** card (achievements to go and a bar, or the full Mythic star with how and when once it's 100%), and Points, Achievements and Overall progress. Below: a rail, Sort (Default, Points, Rarity, Date unlocked) and Filter (All, Unlocked, Locked, **Missable**), then every achievement as a card with **wide art** (the badge on a soft blow-up of its own colors), name, description, how many players have it, when you unlocked it and in which mode, and its points with a diamond when it's rare (under 10%). Locked ones use RA's grey badge with a lock. Focus is the accent frame. Same buttons as before: A launches the game if it's in your library, X refreshes, Y sorts, LB/RB filter, B goes back.
- Test harness: the fake RA server also serves each game's achievements and stand-in badges and screenshots, so RA pages show pictures in cloud sessions.

## build 77

- **Mythic star:** the four smaller points behind the main star are longer and thicker.
- **Awards rail** focuses like the Settings page list instead of with the accent frame: an accent plate while you're on the rail, a grey plate with an accent edge while you're in the tiles.

## build 76

- **Detailed RA header emblems**, drawn from your accent color so every preset and custom color gets its own metal and gem shades: **Total Points** is a scalloped medallion with an engraved ring, studs, a cut-gem coin and a raised P; **Total Achievements** a gem-cut hexagon with rivets, shaded facets and a glossy trophy in laurels; **Mythic Games** a thick bevelled four-point star with a cut diamond, a slimmer star behind it, rays and sparkles. Original designs (RetroAchievements/raEmblems.js), drawn as SVG once per accent; opening the RA page costs the same as before.
- **The selected tab glows** softly in your accent, as on the console.

## build 75

- **RA pages focus like the rest of the theme:** the Xbox frame in your accent (rounded, with a soft glow that follows Settings › Frame glow) instead of a white box, on the game cards, award tiles, quick buttons, Sort, Filter and the Awards rail. Cards and tiles have rounded corners.
- **Mythic now means 100%, as on the Xbox.** A game you've completed in softcore (RA "Completed") gets the Mythic frame and accent fade too, not only hardcore "Mastered" games. The label still says which. The header stat is now **Mythic Games** (with how many are in hardcore), and the quick button, Filter and Awards rail say Mythic.
- **Awards: the left column's focus frame was cut off.** Root cause: the grid is clipped (so tiles don't slide over the header) but had no inner padding on the left, so the frame's ring and glow, which draw outside the tile, were clipped. Every side now has padding the size of the frame.
- **Gaming list:** the focused card stays in the top slot while scrolling (no sliver of the card above), and both lists stop above the button prompts instead of running under them.

## build 74

- **RetroAchievements redesign, step 5 of 5: icons.** Sort gets a proper dropdown chevron, Filter its funnel icon, and beaten games a flag (on the Gaming cards and the Awards tiles). They're Microsoft's Fluent UI System Icons, the family Xbox's own menus are drawn in (MIT licence, credited in THIRD_PARTY_NOTICES.md); white on Dark, dark on Light. The header's mastery star, achievements hexagon and points mark are original shapes drawn for the theme, not Xbox's artwork.

## build 73

- **RetroAchievements redesign, step 4 of 5: the Awards tab** (tabs are now Recent · Gaming · Awards · Search). Your trophy case, newest first: each award as a tile with the game's icon, name, the kind of award and its date; mastered games keep the Mythic-style frame. The rail filters by kind with counts: All awards, Mastered, Beaten, Completed, Events & site. Left from the first column reaches the rail, Up/Down there change the filter, Right goes back; A opens the game's achievements.
- **Gaming and Awards lists no longer slide over the header or the Sort row when scrolled** (they're clipped, with room left for the focus outline and the frame's glow).

## build 72

- **RetroAchievements redesign, step 3 of 5: the Gaming tab** (the RA page now opens on it; tabs are Recent · Gaming · Search). Every game you've played as a card: RA icon, name, system, achievements unlocked, a big percentage and a progress bar, with MASTERED / COMPLETED / BEATEN labels. **Mastered games wear a Mythic-style frame** in your accent (light rim, soft glow, star seal) and their card warms toward the accent, as on the Xbox. Above the list: quick buttons (**Closest to mastery**, **Recently unlocked**, **Mastered**), **Sort** (Recent, Completion, Title, Unlocked) and **Filter** (All, In progress, Mastered, Beaten, Completed); A changes them, Up/Down move between rows. Cards show achievements rather than points: RA's completion list has no per-game points without one request per game. Left rail: Achievements; Followed users comes in its own step.
- **RA pages on Light:** the dimming layer is kept to 40% there too (as the Library got in build 69), so the page stays light.

## build 71

- **RetroAchievements redesign, step 2 of 5: the header**, after the Xbox Series Gaming tab. A band in your accent's dark shades (the ones Xbox pairs with each color) with your avatar, name and points top left, the tabs in the middle and three stats: **Total Points** with a bar to the next 5,000-point milestone and your rank, **Total Achievements** out of everything in the games you've played, and **Mastered Games** (RA's 100% in hardcore, Xbox's "Mythic") with your beaten and completed counts. LB/RB change tabs; for now they're Recent and Search (Search opens the RA search, like X). Gaming and Awards arrive in the next steps. Y (Refresh) reloads the new totals too.

## build 70

- **RetroAchievements redesign, step 1 of 5: the data** (nothing new on screen yet). The first time you open the RA page, the theme now also loads every game you've played with your progress and award level (RA's completion list, 500 games per request), and your award counts: mastered, completed, beaten, events. These feed the Gaming and Awards tabs in the next steps. Loaded once per session, not at startup.
- **Test harness: a fake RetroAchievements server** (`tools/harness/fake_ra.py`, 620 games, every award kind), so the RA pages can be tested in cloud sessions. The theme's API address is one property now (`apiBase`) for this.

## build 69

- **Bottom fades fade into your background, not black.** Root cause: `theme.main` is stored as text, so the fades in the Library, Game details and the three RetroAchievements pages built their color from channels that don't exist and drew black on every background. Barely visible on Dark; a black smear on Light. They use a real color now (`mainA()` in theme.qml), the same fix as the accent tints in build 62.
- **Light polish:**
  - **Library list:** unselected names are readable (60% instead of 28%), and the dimming and the list column's darker strip are kept to 40% strength, so the page stays light instead of turning mid-grey.
  - **Game details:** the round buttons beside Play game sit on a dark see-through disc, and the row titles ("Media" and the rest) turn dark.
  - Still dark on Light, to restyle later: the Filters pop-up and the App Drawer.

## build 68

- **Merged refresh build 64** (the NavPill nav buttons, below). refresh takes no more changes; everything continues here.

## build 67

- **Background is Dark or Light, like the Xbox** (Settings › Appearance). Dark is the dashboard's own surface, #1F1F1F; Light is #F2F2F2. The other 31 backgrounds are gone: on first start White becomes Light and every other one becomes Dark. The default is Dark (was Black).

## build 66

- **Custom accent color** (Settings › Appearance › Custom color): type any hex code on the on-screen keyboard (107C10, #EB4910, or 3 digits like #1C1). Saving it switches the accent to Custom, as on the Xbox. A code that isn't a color is refused with a short message and nothing changes. Its darker shades are worked out the way Xbox's presets are: same hue, lightness ×0.68 and ×0.39.

## build 65

- **Accent colors are now Xbox's own 21 presets**, in Xbox's order, with the exact values the console uses (Xbox Green, Ocean Blue, Azure, Cobalt, Purple, Orchid, Magenta, Crimson, Red, Orange, Brown, Steel, Lime, Teal, Sea Teal, Flame, Pink, Graphite, Khaki, Sage, Gray; Xbox shows them unnamed, so the names are ours). Each comes with the darker shades Xbox pairs it with, for headers and toasts in later pages. The default is Xbox Green (was Lime).
- **Your old accent carries over** to the closest preset on first start (e.g. Indigo → Purple, Sky Blue → Ocean Blue). Names in both lists keep their name.
- **Video glyph on Game details media tiles** is filled with the accent directly. Root cause it had to change: it was one solid PNG per color name (66 files in assets/images/colorspng), which can't follow new or custom colors. Those files are gone.

## build 64

- **"Startup chime" is now "Achievement/Welcome Toast"** (Settings › Previews & sound), the sound's real name. Only the label changed: your on/off choice is kept. The card spans two columns so the longer name fits.

## refresh branch (build 64), merged into seriesSX build 68

- **Nav icons go from outline to filled, as on the Xbox:** in every nav bar (Home, Library, Game details) the library, RetroAchievements, settings and home icons are outlines at rest and fill in white when focused. The App Drawer's RetroAchievements and settings tiles do the same. Discover and Search stay outlines, as on the Xbox.
- **New home icon:** an outline house (filled when focused), also in the App Drawer's Home row.
- **Focus ring:** a thin accent ring with a hair of dark gap before the black disc. Its glow now follows Settings › Frame glow (off = a plain ring).
- One shared component draws every nav button now (Global/NavPill.qml), so the three bars can't drift apart. Measured against build 63 with the test harness: no performance change.

## refresh branch (build 63)

- **Test harness in the repo** (`tools/harness/`, no theme change): the setup, scripts, standard performance scenario, an A/B compare script and the build 63 baseline, so later work can be checked against the performance gains of the refresh. Pegasus for it lives on the `harness-pegasus` branch.

- **Home nav buttons restyled to match the Xbox:** each icon sits in a faint, see-through dark pill and stays white. The focused one grows a little and becomes a near-black disc with a glowing ring in your accent color, its name underneath.

## build 62

- **Home nav buttons in round pills:** each sits in its own round pill; the focused one filled with the accent color (restyled in build 63).
- **App Drawer icons no longer pop in on Windows / Linux.** Root cause: build 58 made PC icons *fit* instead of crop, but the pre-loader that decodes every icon once at startup still asked for *crop*. Qt keys its image cache on the fill mode, so the rows never found the pre-decoded icons and decoded each one when it appeared. The pre-loader now asks for the same thing the rows do. No extra cost; Android was never affected.
- **Accent tints fixed:** theme.accent is stored as text, so every "accent at X% opacity" drew with undefined channels — the Settings rail glow, the drawer's letter tiles and three All Games panel tints. They now use a real color (`accentA()` in theme.qml). The Settings rail's dark text on light accents (e.g. Lime) works for the same reason.

## build 61

- **App drawer source (Windows / Linux):** Settings › System › "App drawer source" picks which collection fills the App Drawer. **Auto** (default) is the "PC Apps" collection, as before; or pick any of your collections by name if yours is called something else. The chosen one is kept off the system row by "Hide PC Apps system tile". If the chosen collection disappears, the drawer goes back to Auto. This finishes the PC App Drawer plan.

## build 60

- **Power entries stay out of the library (PC):** Sleep, Restart, Shut down and the rest (genre Power) only live behind the drawer's Power tile now. They no longer show in the Home hero (after you used Sleep it took the hero), Home rows, All Games or the PC Apps page.
- **"Hide Android Games System Tile" is gone on Windows / Linux**, where it did nothing; "PC games in the App Drawer" takes its place.
- **App drawer blur is its own setting** (Settings › General, off by default, on Android and PC): it used to come only with High Quality Mode. With High Quality Mode on, the blur is drawn sharper; without it, at half size.
- **Settings follows UI Scale:** the text grows with it and the rows a little less, straight away (no reload).
- **Settings follows your background color** instead of a locked charcoal, straight away. The cards stay dark; on White and Silver the title, the page list, the clock and the button prompts turn dark.

## build 59

### App Drawer on Windows / Linux (part 3)
- **PC games in the App Drawer (optional, off by default):** Settings › System › "PC games in the App Drawer" adds your Steam, GOG and Lutris imports, Playnite's PC collections, and collections of your own with a PC shortname (steam, gog, epic, heroic, lutris, pc, windows, linux) to the drawer's **Games** tab. The row only exists on Windows / Linux.
- **No Discover tile in the drawer on a PC.** The Hidden tile stays.
- **Icon set for the starter files:** every starter entry now has its own icon (generic glyphs on category colors: blue tools, grey power, purple launchers, green emulators, orange apps; no brand logos). The icons ship in each folder's `icons/`, so copy the whole folder.
- **PC Apps system tile** has its own logo and background art.
- Android is unchanged.

## build 58

### App Drawer: mouse (part 2 of the PC drawer)
- **Hover** picks an app, a nav row (Home, My games & apps) or a tile in the bottom bar; the **wheel** steps through the app list; **click** launches.
- **Right-click an app** opens its quick menu (as Start does); right-click again, or the mouse Back button, closes the innermost thing first — the Hide panel, then the quick menu, then the drawer.
- **Wide art on a PC** (Steam headers and the like) sits whole on the icon plate instead of being cropped to its middle. Android icons are unchanged.

## build 57

### App Drawer on Windows / Linux (part 1)
- **On a PC the drawer reads a collection called "PC Apps"** (shortname `pcapps`) instead of Android's apps, and keeps it off the system row the same way (Settings › System › "Hide PC Apps system tile").
- **PC tabs:** All · Favorites · Games · Emulators · Launchers · Apps · Tools, with new Launchers, Apps and Tools icons. Each entry's **genre** picks its tab (Game, Emulator, Launcher, App, Tool); the quick menu's "Move to…" offers the PC tabs.
- **Power tile:** entries with the genre **Power** sit behind a new tile at the foot of the drawer, which pops out like the guide's power menu (Sleep, Restart, Shut down, then the rest).
- **Starter files** in `extras/pc-apps/` for Windows and for Linux: File Explorer / Files, Task Manager, Settings and the four power entries switched on; common launchers, emulators and apps ready to switch on by deleting a `#`. Apps open without Pegasus waiting for them to close. See extras/pc-apps/README.md.
- Android is unchanged.

## build 56

- **Media viewer sound:** a video opened full screen from Game details' media row now has its own Sound setting (Settings › Previews & sound › Media viewer). Like Discover it always plays; Preview sound Off at the top mutes it too. It used to always play with sound.

## build 55

### Previews & sound, simplified
- **One short table:** Preview and Sound for Home rows, Library, Game details and More like this, plus Discover's sound. About half as many settings as before.
- **The switches at the top now show what they do.** With **Video previews** off, the table is replaced by one line saying previews are off everywhere (your choices are kept). With **Preview sound** off, the Sound column goes. A screen whose preview is off shows "—" for its sound instead of a greyed "On". (Before, the rows kept showing their own saved values, greyed, which read as if the switches did nothing.)
- **Library is one choice** for All Games and every system. Preview and Sound are gone from each system's Y panel and from All Games' (a system that had its own now follows Library).
- **"While it plays" settings moved to where they apply:** Library › While a preview plays (Grid: hide logo, List: hide), Home rows › Hide logo, Game details › More like this › Hide logo.

## build 54

- **Frame glow is honoured everywhere:** the focus ring on Settings rows and grid cards, the Y panels and the App Drawer's menus, and the page list's accent plate, now glow only when Settings › Appearance › Frame glow is on (they always glowed before).

## build 53

### PC fixes from Windows testing
- **Settings › Library and Previews & sound: mouse hover and wheel work.** Two causes. The wheel went to the page's hidden list (its wheel helper sat over the same area and still took the wheel on the grid pages). Hover picked a card without moving focus off the page list, so nothing showed, and Qt delivers "entered" before the theme's pointer tracker updates, so the first check saw a stale time and ignored the hover. Hover and the wheel now move focus into the grid, and the hover check also runs as the pointer moves inside a card.
- The same hover fix for Settings list rows (which now get picked by hover too), the Y panel, the drawer's quick menu, Game details' media row and the Achievements lists.
- **All Games list view: the Start "More Details" prompt is clickable.**

## build 52

### Xbox proportions
- **Settings** measured against the Xbox's own: the page list is a quarter of the screen, its rows 64 px tall at 1080p with the text 108 px in (the cog and "Settings" line up with it); the page title sits just past the divider and the settings column is the Xbox's two-card width (Previews & sound gets more room for its five columns). Rows and grid cards are a touch shorter, with the Xbox's wider gaps.
- **Y panels** (All Games, each system) narrowed to the Xbox pop-up width, 64 px rows.

### App drawer menus behave like the guide's
- The quick menu now **pops out beside the drawer**, level with the app it acts on, sliding out from behind it — instead of a box in the middle of the screen. Its **Hide** options cascade out to the right of the Hide row. Both use the green focus ring, a lighter dim, and the guide's row height. Mouse hover picks a row.
- Keyboard: the **Menu** key opens the quick menu (Start on a controller).

## build 51

### Mouse wheel
- A quick spin plays the navigation sound once instead of on every notch (every list, grid and Settings), and Home snaps between rows while the wheel spins instead of queueing one slide per notch.

### Testing notes
- **TESTING-windows.txt** brought up to date for the refresh branch: install, codecs, PC defaults, Ctrl+F, keyboard and mouse controls, and what to send back.

## build 50

### Windows / Linux: big screens and speed
- **1440p and 4K:** single images (logos, icons, Retro Achievements badges, Game details art) decode sharper in step with the screen; background blurs (Game details, the launch screen, All Games, the App Drawer backdrop) render at 1080p size and scale up — the same look for a quarter of the GPU memory at 4K. System tiles and the Home background decode for a 1080p screen in normal mode and for the real screen in High Quality Mode. Per-tile art is deliberately not grown. Android is untouched (the scale is exactly 1 there).
- **Snappier with a mouse or keyboard:** selection animations (tile grow and fades, row and grid slides, the system strip) run at half length on PC.
- **Fast tapping counts as racing on PC:** presses closer than a quarter second get the same light drawing as holding the D-pad on Home rows (no tile animations, art fills in when you stop).
- **Ctrl+F** toggles the frame rate counter (the same switch as Settings › System).
- **Retro Achievements:** a game's filter tabs (All / Earned / Locked) and sort chips are clickable.

## build 49

### Windows / Linux: videos
- **Every video player stops before it's destroyed** (changing screen, a row rebuilding, or Pegasus unloading the theme to start a game). Destroying a playing video is what the Windows media backend crashes on.
- **When videos can't play** (no codecs — Pegasus's Windows notes recommend the K-Lite Codec Pack, Basic): every failure is written to lastrun.log, and once two different files have failed the theme stops trying — previews, the Game details video and the carousel video fall back to art. **Discover** shows the game's art instead of black, with a one-line hint about the codec pack. Never applies on Android.
- **Game details** only fades its picture once the video is really showing frames (it used to fade after a fixed second, leaving black when the video never started).
- Videos are recognised in any common format and capitals: .MP4, .mkv, .avi, .mov, .m4v, .wmv and more.

### The hero follows launches on every platform
- On Windows/Linux, Pegasus only records "last played" once a game closes (and not during a library scan), so the hero box could show an older game. The theme now notes each launch itself and the hero uses it when it's newer — unless Home is hiding that game.

## build 48

### Y panels, Xbox 2023 style
- All Games' and each system's Y panel are redrawn to match Settings: a charcoal card with a hairline edge (no colored outline, as on the Xbox), the same setting cards with the green focus ring, values in bold between ‹ ›, On/Off for Yes/No, and accent group names (Previews, Preview panel).
- A system's panel shows a tag beside its name — **OWN SETTINGS** or **FOLLOWS SYSTEMS** — and its first row explains the choice. **X Back to Systems** appears when the system has its own settings.
- The panel fits its rows (scrolling inside when there are more than fit), and its prompts — Back to Systems, All settings, Back — are clickable. Mouse: hover picks a row, clicking it changes it.

## build 47

### A system's Y panel matches All Games'
- In **list view** the panel shows the list rows — View, Preview, Sound, *While it plays, hide*, Blurred background, Scanlines — and in **grid view** the grid rows, with *Hide logo while it plays*. It used to show the grid rows in both views and grey them out in a list.
- *While it plays, hide* and *Hide logo while it plays* can now be set per system (they follow Systems until the system has its own settings).

## build 46

### Diagnostics, one panel
- Settings › System › Diagnostics is a single read-only panel — theme build, frontend, features, display, library — instead of five rows whose More info repeated the same line. Frame rate counter and Write diagnostics to log sit under it; the cursor steps over the panel.

## build 45

### Previews & sound: straight columns
- The "—" and "Always" placeholders can be focused now, so Up/Down/Left/Right move through every column in straight lines instead of skipping to whatever card was nearest. They have nothing to change; the help bar shows just Back on them.

### Mouse and keyboard on the grid pages
- Keyboard: Enter starts and finishes changing a value, the arrow keys change it, Esc finishes (or leaves the page when not changing).
- Mouse: clicking the ‹ arrow of the focused setting steps back, anywhere else on it steps forward; the mouse Back / right button finishes changing before it leaves the page.

## build 44

### Settings rail, Xbox style
- The page list runs from the screen's edge to a divider line. **While you're on the list**, the selected page is a solid accent plate with a soft glow (dark text on light accents like Lime). **While you're inside a page**, it's a grey plate with an accent edge against the divider. Icons removed, as on the Xbox.

### Changing values on the grid pages (Library, Previews & sound)
- **A on a setting starts changing it:** the ‹ › arrows light up and Left/Right change the value. **A or B** finishes; Up/Down finish and move on. Outside that, the D-pad only moves between settings. RB / LB still change the focused value directly. The help bar shows *Change* on a setting and *Done* while changing.

## build 43

### Settings grid pages: steady navigation
- **A or RB no longer throws the focus back to the first card.** The Library page rebuilds its cards when a saved value changes (it lists the systems with their own settings), and every rebuild reset the focus to All Games › View. The focus now stays on the same setting.
- **Left/Right and Up/Down move like a table.** The grid used to pick the nearest card by on-screen distance, which around the wide cards (Volume, Startup chime, All preview sound) chose odd targets and could refuse Right. Now Left/Right go to the next card in the row, and Up/Down go to the next row, staying in the column you're in — passing a wide card and coming back returns you to the same column. Where a row has nothing in your column ("—"), Up/Down land on the nearest card in that row.

## build 42

### Clickable button prompts (Windows / Linux, and touch)
- **Every prompt in the help bar does what its button does when clicked or tapped** — on Home, All Games and each system, Game details (with the media viewer and the manual), Discover, Settings (list and grid pages), Retro Achievements, and the search results. **Apps** opens the App Drawer.
- The prompts the panels draw themselves are clickable too: Sorting & Filters (and its genre and system lists), the Y panel, the search results and the Retro Achievements pages.
- How it works: a click travels the same way the key does — from whatever has focus up through the screen — so the tile under the cursor takes A, an open panel takes its own buttons, and the page takes the rest. A click on B that nothing else claims goes through the same path as the mouse Back button.

### Esc on Home opens the Pegasus menu (Windows / Linux)
- On Home, **Esc** now reaches Pegasus's own menu (themes, settings, quit) instead of opening Discover — a keyboard had no other way there but F1. A controller's B (and Backspace) still opens Discover. Android is unchanged.

### Previews & sound: master switches
- New **Everywhere** row at the top of Settings › Previews & sound: **All video previews** and **All preview sound**. Off stops (or mutes) every screen at once without touching each screen's own choice, so On brings them all back. Discover always plays its video; *All preview sound* mutes it too.

## build 41

### Settings, in the Xbox look
- **New layout:** a rail of pages with icons on the left; the page's title and a one-line summary on the right; every setting is a card — name on the left, value on the right between ‹ ›, On/Off in place of Yes/No — framed with the same focus ring as the tiles. Section names are small accent capitals.
- **Library** and **Previews & sound** are laid out as grids, as in the mockups: All Games beside Systems on Library; one row per screen with Preview, Sound, Grid: hide logo and List: hide columns on Previews & sound ("—" where a screen has no such setting). Move with the D-pad in any direction; A or RB changes a value, LB steps back, X shows More info, B or Left at the edge returns to the rail.
- Library lists the systems that have their own settings; X on one sends it back to following Systems.
- Right on the rail now enters the page, as A does.

### Banner
- **Background art** on Game details (and the launch screen) can be **Banner**; a game with no banner shows its fanart.
- **Media carousel › Banner** — banners used to be added to the carousel always; now it's a switch (on by default).

### Fixes found on the way
- A settings grid cell's value read through a function named `valueOf`, which every JavaScript object already has — QML called that instead and every value came back blank. Renamed.
- Scrolling a settings grid lagged one move behind (it read the focused cell before it was updated), so the bottom row could sit off-screen.

## build 40

### All Games and every system, set separately
- **All Games has its own View, tiles and titles; Systems is the default for every system** (Settings › Library). Changing All Games to list or grid no longer changes every system.
- **A system follows Systems or has its own settings.** Y on a system opens that system's panel: the top row says *Follow Systems* or *Its own*; while following, it shows what Systems uses, and changing any row gives the system its own settings, starting from what it showed. X in that panel sends it back to following Systems. The **Per-system overrides** switch and **Same as All view** are gone — Y on a system can no longer change every system.
- Y on All Games changes All Games only.

### Previews & sound, one page
- New **Settings › Previews & sound**: Preview, Sound and what hides while a preview plays, for each screen — Home rows, Library · All Games, Library · Systems (each system can have its own Preview and Sound), Game details background, Game details "More like this" rows, and Discover — plus menu sounds, volume and the startup chime. Replaces the rows spread over Tiles, Library, Game details and Audio.
- **Grids:** a tile's art always fades away under its preview; the choice is whether the logo goes too (**Hide logo while it plays**). The Library grid used to follow Home's row; it has its own now, for All Games and for Systems.
- **List view:** the screenshot always gives way to the preview; **hide while it plays** is None, Box art, Logo or Both (was two separate rows).
- Game details' "More like this" rows have their own Preview, Sound and Hide logo (they used to follow Home's, silently).

### Titles
- Home: **System row titles** (the system row, hero tile included) and **Collection row titles**, on Settings › Home.
- Library: **Tile titles** for All Games and for Systems, and per system.

### Settings pages
- New order: General, Appearance, Home, Home rows, Library, Game details (with the Media carousel items), Previews & sound, Retro Achievements, System (with Diagnostics), Tips & Tricks. Same look for now; the Xbox-style restyle is next.

### Sound
- Menu sounds and the startup chime re-mastered: +3 dB below ~150 Hz, −3 dB above ~5 kHz, same peak level.

### Updating
- Settings move over once (schema 2): every new setting starts from what the screen showed before — Systems takes the old View and System-view tiles (or the All view's, if "Same as All view" was on), the Library's titles take Home's, Systems and "More like this" previews take what they followed, and the two list hide rows become one choice. Per-system settings that were switched off by the old master switch stay off.

## Build 39

### Windows / Linux, part 1 (ported from the windows-wip branch, re-done on the refresh)
- **Mouse hover only follows the mouse.** Hover selects tiles, but a list scrolled by keys, wheel or a held D-pad moves tiles under a pointer that's sitting still, and Qt reports that as the pointer "entering" them — the selection jumped to whatever passed under the cursor, mid-scroll. Hover now counts only when the pointer itself moved in the last 300 ms (one watcher on the whole theme that doesn't take hover from anything). Applies to game tiles, Home system tiles, the Game details media strip and the RA lists.
- **Hover works in the Library grid.** The tiles played their nav sound on hover but the grid never moved the selection.
- **The wheel and hover stop at the screen you're on.** Every full-screen page now swallows the wheel as well as clicks, and overlays (app drawer and its menu, the Library's Y panel and filter panel, Settings' keyboard and info box, search) block hover and wheel for what's behind them. Hidden screens take no mouse input at all (`enabled: shown` on every screen), so tiles behind Settings stopped lighting up and playing sounds.
- **The wheel steps the Library's Y-panel rows.**
- **Desktop defaults** (only for settings you've never changed): video previews off on Windows and Linux (many PCs lack the codecs; a failed preview is a black box), mouse hover on, startup chime off; menu sounds off on Windows. Android keeps every default it had. The defaults live in one place now, so Settings and the theme can't disagree about them.
- Fixed: on a keyboard-only setup (no controller bound), help-bar prompts lost their icon and threw an error; they now show the default controller glyph. The help bar no longer swallows clicks over its whole strip, and its text no longer sits on a circular height binding.
- Fixed (Linux): system logos and backgrounds weren't found when a collection's shortname had capitals (Linux file names are case-sensitive).
- Already in place, so not ported: previews pause while Pegasus's own menu is open (the playback owner already follows the theme's focus).

## Build 38

### Less work before the theme appears
- Home's random rows (publisher, developer, two genres) were picked by four separate passes, each first copying the whole library into a JS array — four copies of ~4,400 games before the first frame. Now one pass, reading each game in place (`Utils.homePools`). Returning from a game restores the saved picks without any pass at all. The four old helpers are gone.
- The library search and its on-screen keyboard (about 1,500 lines of QML) are built 5 s after start, when their index warm-up began anyway, or the moment search is first opened — no longer before the first frame.
- The RA username / API-key keyboard in Settings is built only while it is open, not on every visit to Settings.
- Home rows: the genre rows normalised the wanted genre for every one of ~4,400 games on each re-filter; now once. Jump Back In and Most Played skip their per-game genre check when neither Hide option is on (the default).

### Home rows recycle their tiles
- The Home rows now recycle tiles that scroll off (as the Library grid's rows do) instead of destroying and rebuilding them, and while Left/Right is held tiles skip their animations and take their art once they've kept their game for 100 ms, like the Library grid.

## Build 37

### Images decoded at the size they're shown
- Game details media strip: each thumbnail was decoded at the file's full size (a 1080p–4K screenshot or fanart is 8–33 MB of texture) for a ~300 px tile. Now 1.5x the tile. The film-glyph images only load on video tiles.
- Home system strip: logos decoded at the grown tile's size instead of 512 px; the hero art and hero logo likewise. A custom `background.png` is decoded at screen size (a 4K one was a 33 MB texture).
- Home system strip: the hero tile's block (art, rounding shader, logo, title bar) is only built for the hero. Every system tile used to carry it invisibly.

### Effects drawn once, not every frame
- 16 blurs and drop shadows (Home nav buttons, row titles, Game details buttons and logo, the background blurs on Game details and the Library list, the launch screen, app-icon shadows) now cache their result. Without it they re-ran their blur passes on every frame the screen redrew — continuous on Home while the dynamic background, a marquee or a video is moving.
- Library list: the screenshot is rounded in one shader pass (as the tiles are) instead of an offscreen layer plus mask on every art change. The scanlines overlay no longer keeps an offscreen layer while scanlines are off.

On the test machine: Game details at rest 42 → 60 fps; leaving it 55 → 60 fps; memory at the end of the standard run 646 → 533 MB.

## Build 36

### One focus frame
- The Xbox-style frame is now the only tile frame, and its ring is 0.5 px thicker (3 px; 2.7 px on the box-art tiles, which grow 1.1x on focus, so they read the same). **Settings > Tiles > Tile frame** is gone, and with it the Classic accent border, the Classic halo image on selected tiles and system tiles, and `Global/ItemBorder.qml`.
- **Tile Halo** is now labelled **Frame glow** (same setting, same saved value): the soft glow outside the frame.
- **Highlight animation** is gone. It only ever pulsed the Classic frame.
- Favourite tiles keep their accent edge and soft glow.

### Featured box removed
- The large featured tile on Home (Favorites / Discover videos / fanart slideshow) and its three settings are gone, along with `Global/FavoritesHeader.qml`. Home rows are plain rows again: Left/Right wrap end to end, and moving between rows lands on the nearest column with no carousel slot in the way.
- Also removes what it cost at rest: a full-resolution fanart decode every 8 seconds for the slideshow, a video drawn through an offscreen mask for Discover mode, and the "row preview yields to the box" bookkeeping. Discover always starts on a random video now (it used to resume the box's).

### Cleanup
- Saved values for the removed rows, and two keys no row ever used (`Featured collection`, `AllGames Match Platform`), are cleared from the settings file once at startup.
- Game details and the launch screen read a "random background" option that never existed; they always showed the first screenshot/fanart, and still do, without the dead branch.
- Removed orphans: `Global/HeaderBar.qml` (unused since the Platform page went), `Global/GridSpacer.qml` and the details page's unused sizing box, and two images only HeaderBar used.
- Fixed: the mouse Back button on Discover threw an error instead of going back.
- Help texts no longer mention the Platform page or the Featured box.

## Build 35

### Fanart while fast-scrolling the grid
- Tiles no longer stay blank for the whole hold. A tile that keeps the same game for 100 ms while its row is on screen takes its art mid-race; the grid's rows only change game at the screen edges, so art fills in about a row behind the cursor. Tiles that flash past at the edge, and look-ahead rows off screen, never ask, so there is no request-then-cancel. Logos still wait for the release. (Test machine, 10 steps a second: 60 fps throughout, ~40 art loads a second.)

### Work nobody sees, removed
- **Game details no longer follows the Library cursor while hidden.** It stays loaded after the first visit, and was bound to the current game, so every step through the Library re-ran the hidden page: two 4,400-game walks, the media list, a full-screen fanart decode. It now follows only while it is the screen and catches up when shown. On the test machine the Library race after visiting details went from ~41 to ~55–58 fps. This is also most of why the list felt heavier after the refresh.
- The full-screen media viewer decodes nothing until it is opened (it was decoding 1–3 full-screen images per game change, unseen).
- A Home row set to None held the whole library: `max: 0` became `IndexFilter { maximumIndex: -1 }`, which means "up to the last row". The hidden row built tiles and decoded art over all 4,400 games. It now has no source at all.
- One Wi-Fi check for the whole theme, only while the theme is in front and the indicator is shown. Each status bar ran its own 30-second request, on hidden screens too and with the indicator off.
- The library and Home hide lists skip their 4,400-game walk when there is nothing to hide (always on desktop).

### Library list
- Held keys are frame-paced like the grid's, so the list stops when you let go instead of draining queued repeats.
- While racing, the preview art and the header system logo follow the cursor four times a second instead of freezing for the whole hold. The video still waits for the race to end.

## Build 34

### No video preview is warmed while scrolling (the Odin stall)
- Build 33's log from the Odin 2 showed the grid at 4–9 fps with 160–250 ms frames during a hold, and twice the UI thread froze for 2–3 s — with no tiles being built any more. The cause is the preview video. In HQ the highlight starts **warming** the preview after 300 ms on a tile (play at 1.5 s, decoder warm-up 1.2 s ahead). One slow step past 300 ms creates the Video for a tile the cursor is already leaving; the next step tears it down. On Android a MediaPlayer built and released on the UI thread — reading from the SD card — is a 100–300 ms stall, which trips the warm-up again on the next tile, and so on until the key is released. It also explains why turning video previews off made scrolling smooth.
- The highlight now has a `racing` flag from its host: no preview is warmed or created while a key is held (Library grid, Library list and the Home rows), and the normal rest-then-play resumes when the race ends. The list view's preview art (backdrop, screenshot, box, logo) likewise waits for the race to end instead of swapping on every slow step.

## Build 33

### Library grid rebuilt on recycled rows (the fast-scroll fix, properly)
- The grid was a Qt GridView, and in Pegasus's Qt (5.15) a GridView **never recycles its tiles** — `reuseItems` is accepted and ignored (its `removeItem()` releases every tile as NotReusable). So a held D-pad built a full row of tiles on every step and destroyed the row that left: each tile is several images, texts, loaders and a shader, and the destroyed ones piled up until the JavaScript engine paused to collect them. That is why scrolling got slower the longer the key was held (58 → 23 → 6 fps on the Odin 2 in the build 32 video) — and why build 32's art hold-off made it look worse: with nothing left to show, the per-step rebuild was all that remained.
- The grid is now a ListView of **rows** (`Global/RowGrid.qml`), which does recycle: a row that scrolls out comes back in at the other edge with a new index, and its tiles only rebind. During a 12-second race on the test machine, 69 tiles are built in total and none destroyed (build 32: ~125 built and destroyed per second), 60 fps throughout with a worst frame of 22–34 ms, and no art decoded until the scroll stops. The flat game index, Back, letter jumps, the wheel, the restore, the highlight video, per-system tiles and the box-art style are unchanged on the outside.
- A tile's art now follows a game it is **given** (`artGame`) rather than a binding on its model data, so a recycled tile can never request a decode that is cancelled a moment later.
- While the grid races, a passing tile is a dark card with its name bar instead of a blank, and the bar stays up until that tile's art has decoded. No extra text layout: the bar's title was always set.
- The imported-app treatment (blurred icon backdrop, two offscreen layers, three images) is only built for imported apps; every ROM tile used to carry it invisibly.

### Diagnostics
- With the frame-rate counter on, the counter also writes its once-a-second reading (`[perf] hh:mm:ss fps N worst M`) to `lastrun.log`, so a stutter in a report can be read against what the log says was happening.

## Build 32

### Fast scrolling with logos on
- Tiles created while the grid races are meant to hold off loading their art and logo until the scroll stops. That only ever worked for recycled tiles: a brand-new tile requested its images before the hold-off kicked in, then cancelled them. With logos on, a 6-second race requested about 700 logos it never showed. New tiles now hold off from their first instant. On the test machine the race went from about 42 fps / 90 ms stalls to about 56 fps / 55 ms, close to logos-off.
- The game title that a tile shows in place of a missing logo was being laid out for every passing tile even when invisible (outlined, wrapped text is the most expensive thing a tile draws). It now only exists when it's about to be shown, and never during a fast scroll.

## Build 31

### Smaller download
- Removed about 2.2 MB of files nothing used: four unused fonts, an unused 1.2 MB Xbox logo, three old scanline images, the keyboard key images (80 files), an unused CRT shader and two stray icons. Nothing on screen changes.

### Checks on every push
- The repo now runs its own checks on GitHub for every push and pull request (`.github/workflows/checks.yml`): bracket balance, duplicate properties, the scope check and an asset check that every image or font the code names exists. The scripts live in `tools/` so they can be run locally too.

## Build 30

### New: Settings → Diagnostics
- Shows the theme build, which Pegasus you're on (stock or Pegasus X, with its features), your display and UI scale, HQ mode, tile frame and library size. **A** on any row opens the full list.
- **Write diagnostics to log** writes those lines to `lastrun.log`, so a tester can send one file with a report.
- The **Frame rate counter** switch moved here from Tiles.

### Under the hood
- One `Platform` object answers "which OS, which Pegasus, which features" for the whole theme, in place of checks scattered through the code.

## Build 29

### Old Platform page removed
- The separate Platform page (and its **Library screen: Separate** option) is gone; the Library is the one screen for All Games and every system. About 1,600 lines of QML removed. Your Platform page settings live on as **Tiles – System view**, and per-system overrides are untouched.
- Settings help text and tips now talk about the Library instead of the Platform page.

## Build 28

### Fixed
- Back from Game details now returns to the system you were browsing, not to All. The Library screen is unloaded while hidden to save memory, and the rebuilt one forgot its system.
- Stepping between systems with different **Tiles per row** no longer leaves old-sized tiles overlapping the new grid. The grid now rebuilds its tiles on a system change, after the new system's games are sorted.
- Coming back from a game now restores the system too, even when the game was launched from Game details.

## Build 27

### Settings → Library
- The **Platform page** and **All Games menu** sections are now one **Library** section, grouped by what you see: **Layout** (Library screen, View, LB/RB on a system), **Video**, **Tiles – All view** and **Tiles – System view**. Same settings underneath, so nothing you've set changes.
- **Same as All view** (System view) makes systems use the All view's tile settings. It replaces the old **Match Platform page**, which pointed the other way.
- **View** can now be set per system: with **Per-system overrides** on, Y while viewing a system has a **View** row (List/Grid) alongside its tile rows. A system can be a list while All is a grid.
- Tips updated for the merged Library.

### Fixed
- Changing a system's View from its Y panel no longer drops focus out of the panel (Back then left the Library).
- LB/RB between a list-view system and a grid-view system no longer loses focus.

## Build 26

### One Library screen (All Games + Platform page)
- Opening a system from Home now lands on All Games scoped to that system: same screen, same filters, list and grid views and quick settings. **Settings → Platform page → Library screen** switches between **Merged** (new, default) and **Separate** (the old Platform page).
- Scoped to a system, the tiles follow the **Platform page** settings, with that system's own **per-system tile settings** on top when that option is on, exactly as before. The All view keeps the All Games settings.
- **Y** on a scoped view opens that system's own tile settings (or the Platform page's when per-system settings are off). Changes apply as you make them.
- **LB/RB** on a scoped view step to the previous/next system in Home's order (when LB/RB Function is Cycle Platforms). The **Library** button and nav icon always show All.
- **Discover** from a scoped view is scoped to that system, as on the Platform page.
- Coming back from a game returns to the same system and row.

### Fixed
- In grid view the button bar now reads **A Select** from the start; it used to show the list view's **A Launch** until something refreshed it.

## Build 25

### RetroAchievements: Back from a game's achievements
- Opened from **Game details** (the RA button): one Back now returns straight to the details page. Before, it went to the RA overview first.
- Opened from the RA overview (after entering RA from Home, the Platform page or the app drawer): Back returns to the overview, and a second Back leaves RA, as before. Picks from RA Search still return to the search results.

### Fixed
- Two errors the WiFi indicator could log when a screen closed while its connection check was still running.

## Build 24

### App drawer built on first open
- The drawer's screen (about 1,700 lines of QML) is now created the first time you open it, instead of at startup, and kept from then on. Memory after startup is about 90 MB lower on the test machine (about 490 MB → 400 MB).
- The drawer's data (the app list, categories, favourites, hidden apps) still loads at startup, in a new `Global/AppLibrary.qml`, because Home and the library use it to know what to hide. Everything you've favourited, hidden or re-categorised is unchanged.

## Build 23

### Under the hood: one place for screen changes
- Every screen change and the Back history now go through one component (`Global/Navigator.qml`). Before, a dozen functions in `theme.qml` each pushed, popped or rewrote two bare lists in slightly different ways, which is where most Back oddities came from. Nothing should look different; Back and returning from a game use the same code paths as before, just in one place. Saved return info from builds 2–22 still restores.

## Build 22

### Fixed
- **Tile Halo** works again. In Xbox mode it switches the frame's glow on or off (the ring stays). In Classic it switches the halo image. It now applies straight away instead of after a reload.

## Build 21

### Fixed
- **3D Box tiles:** the glow on the selected box no longer draws a blocky accent patch beside it. 3D renders often include nearly see-through pixels (a soft drop shadow, leftover transparency). The glow traced those too, and the tighter Xbox glow made them solid. The glow now follows only the box itself, and the box's own shadow is kept. This also fixes a faint version of the same patch in **Classic**.

## Build 20

### Xbox tile frame
- The ring is 0.5 px thicker everywhere.
- **Box Art tiles:** small corners and the same gap, ring and glow, sized for the box's 1.1x focus zoom so the ring matches the other tiles.
- **3D Box tiles:** the glow that traces the box's outline is thinner and tighter.
- The favorite outline follows the smaller corners.

## Build 19

### Xbox tile frame everywhere
- **Settings → Tiles → Tile frame** now applies to the whole theme: the Platform page, All Games, the Home rows, the "more like this" rows in Game details, and the system and hero tiles on the Home strip. It still switches live, and **Classic** is unchanged.
- In Xbox mode, the system and hero tiles use the same small corners, gap, ring and glow, in place of the thick accent border, the glow image and the animated highlight.
- The All Games video preview now stops at the bottom of the tile when titles are set to **Always**, like the Platform page.
- Box Art and 3D Box tiles keep their own look for now.
- Fixed an error the video preview could log when a row changed.

## Build 18

### Pegasus X: 3D boxes and manuals
- On Pegasus X (build 2124+), the theme uses Pegasus X's own list of a game's 3D box renders. Any folder spelling now counts ("3D Boxes", "3d_box", "box-3d" and so on), for the 3D Box tiles, the All Games box panel, the media carousel and its "3D Box" label. The flat cover is the first box art that isn't 3D. On stock Pegasus the file-name check works as before.
- Manuals: Pegasus X tells the theme which PDF belongs to each game (x-manual, media/manual(s) in any case, media/<game>/manual.pdf, ES-DE's manuals folder). The theme's own search is still the fallback.

## Build 17

### New: Xbox-style tile frame (Platform page, trial)
- **Settings → Tiles → Tile frame (Platform page)**: **Classic** (unchanged) or **Xbox**. It applies straight away, so you can switch back and forth to compare.
- **Xbox:** small rounded corners on the art, a thin see-through gap, a thin accent ring and a short soft glow, like the Xbox dashboard's focus frame. The video preview fills the art area and gets the same rounded corners.
- **Built to stay fast:** the frame is drawn in one step, and only on the selected tile. The art uses the same one-step rounding as before, and the video adds one extra layer only while a preview plays. It replaces the old glow image on that page.
- The video preview now fades in as the art fades out, so its edge no longer shows a moment before the transition. It also stops at the bottom of the tile when titles are set to **Always**.
- For now only the Platform page uses it. Home, All Games and the system tiles follow once the look is settled.

## Build 14

### Faster hand-off from Pegasus
- Pegasus's loading screen now disappears about 2 seconds sooner (about 5.2 s → 3.2 s on the test machine). Pegasus keeps its screen up until the theme has finished building, and the theme was building all of Home first, including its game rows, which sort and filter the whole library.
- With the startup intro on, Home now builds behind the intro, and the intro stays up until Home is ready (at least 1.5 seconds, never more than 15), then fades into it.
- With the intro off, or when coming back from a game, nothing changes: Home is ready before the theme appears.

## Build 13

### New: Startup intro
- When Pegasus starts with XboxOSv2, an Xbox intro covers the moment Pegasus hands over to the theme, then fades into Home. It never plays when you come back from a game.
- To use your own intro video, put it at `assets/video/intro.mp4` in the theme folder. Without one, the intro shows a still image (`assets/images/intro.jpg`) for a few seconds. The startup chime plays once, as the intro fades into Home.
- Turn it off in **Settings → Advanced → Startup intro**.

### Startup chime
- The chime now plays as the theme appears (or, with the intro on, as the intro fades into Home). Before, it started when the theme finished loading, while Pegasus's own loading screen was still showing.

### Home
- The hero tile (your last-played game) now gets its rounded corners without a mask, like the system tiles in build 7. It looks the same.

## Build 7

### Home system strip
- System tile backgrounds now get their rounded corners in a single drawing step, instead of a mask that kept two hidden copies of the image on every tile. They look the same. If a device's graphics can't run that step, the tile shows the background without rounded corners instead of nothing.

## Build 6

### Home system strip
- The name bar on the selected system tile now gets its rounded bottom corners from simple shapes, instead of a mask that built two hidden off-screen images every time you moved to a new tile. It looks the same.

## Build 5

### Home system strip
- Each step along the system strip decoded that system's background image twice at full resolution: once only to check the file exists, then again to show it. The check now uses a tiny thumbnail, so each step does one full decode instead of two. Backgrounds look the same.

## Build 4

### Home rows
- What Home hides (hidden apps, hidden emulators, hidden titles, duplicate imports) is now worked out once for the whole library, instead of separately by each of the seven Home rows for every game. Rows rebuild faster at startup and when you change a Hide option.

## Build 3

### Settings
- Settings are now saved once you stop changing them, instead of on every press. Holding left or right to scroll through a row's options used to rewrite the whole settings file about 100 times; now it's about 5. Changes still apply immediately.
- Saving is guaranteed before anything that could end the session: launching a game, leaving Settings, or Pegasus going to the background.
- All screens now share one list of default values. Two places disagreed with the Settings page:
  - On a fresh install, the featured box behaved as **Favorites** while Settings said **Fanart Slideshow**. It now follows Settings.
  - Some locked rows on the Settings page assumed the wrong default tile shape.
- Settings shows the actual default for every row on a fresh install, not just the first option in the list.
- Fixed an error the Settings page wrote to the log for every row.

## Build 2

### Coming back from a game
- The theme now remembers where you were by the game itself (system, ROM file and title), not by its position in the library. A rescan, a late SD card or an import can no longer bring you back to the wrong game. If the game is gone, you land on Home instead of an empty details page.
- Launching now saves one setting instead of ten. Pegasus rewrites the whole settings file on every save, so this was ten full rewrites right before the game started.
- With instant return (Pegasus X), the any-button return or a cancelled launch, the return info is now cleared. Before, it stayed saved, and the next cold start (even days later) jumped back to that old screen.
- A failed launch (no launch command, app not installed) now leaves the splash right away instead of waiting for a button press.
- Games you'd stepped through before launching (Back history) now come back correctly. They used to be saved in a form that couldn't be restored.

### Smaller settings file
- RetroAchievements system lists are saved in a compact form, keeping only games that have achievements. A full list could be several MB, and it made every setting change slower. Lists saved by older builds are shrunk the first time they're used.
- The Home screen's random rows save one setting instead of four.

## Build 1

### Game details
- The **RetroAchievements** button only shows when the game has achievements, the same way the **Manual** button only shows when a manual exists. It also hides when RA isn't set up in Settings.
- Manuals are looked up only when Game details opens, and once per game. Before, the lookup ran in the background on every move on the Home screen.

### Fixes
- All Games now returns to the row you were on, as intended. An error had been stopping that code from running.
- The Filters panel dims the rows you're not on and bolds the one you are on, as designed.
- The Home featured video retries if it fails to start. The retry had never worked.
- Fixed about 60 errors per Home scroll that were written to `lastrun.log`.

### Performance
- System logos are resized to fit how big they're shown (5.9 MB → 3.2 MB), and the platform page logo loads without blocking.
- Tile art is smoothed when scaled down, which looks cleaner and costs no extra time.
- The Home screen stops animating behind other screens.
- The `lastrun.log` collection dump is off by default.

### Logging
- The first theme line in `lastrun.log` now shows the theme build number and which Pegasus features were found (Pegasus X or stock, PDF, manual lookup), plus the OS, resolution and HQ mode.

## October 13, 2026 — Search & App Drawer update

### New: Library Search
- Search your whole library from the new **Search** button on the Home page (between RetroAchievements and Settings) or the **Search** tile in the app drawer.
- Picking a result opens that game's details page, and **B** takes you back to your results.
- The search screen is titled **Search Library**; the RetroAchievements version is titled **RA Search**.

### RetroAchievements
- RA Search is faster and more responsive, and **B** after opening a game now returns you to your results.
- Your RA stats line now swaps smoothly between your **points** and your **rank** every 15 seconds, like the Xbox profile card. It appears on every RA page (overview, game achievements, and the "no achievements" page) and on the Home page when RA is set as the logo.

### App Drawer Rework
The app drawer has been rebuilt to work more like the Xbox guide.

**What shows up in it**
- Apps from Pegasus's **Android app import**.
- Your own entries in a collection named **Android** or with the shortname `android` — these merge with the Pegasus import into one list.
- Your Android games, in a collection with the shortname `androidgames`.
- If the same app is both imported by Pegasus and in your own collection, it only appears once, and your entry takes priority.

**Layout**
- Always shows exactly **4 apps** at a time, with larger icons.
- Apps are sorted into tabs (Games, Emulators, System, Other). Move any app to another tab from its quick menu (**Start**), or reset it to automatic.
- New **Search** tile next to Settings.

**Hiding apps**
- One **Hide** option in the quick menu opens a small panel with three choices:
  - **App drawer only** — hidden in the drawer, still shown in your library
  - **Library only** — hidden from your library, still shown in the drawer
  - **Both** — hidden everywhere

**Launching**
- Anything opened from the drawer **launches instantly**.
- In your library, Android games follow the **Added App Launch** setting.

**Tile Halo**
- With **Tile Halo** on, every highlight in the drawer gets the accent glow.

### Hide Apps & Emulators
- **Hide emulators** now works for Pegasus-imported emulators too — anything in the drawer's **Emulators** tab counts, as well as entries with the genre `Emulator`.
- **Hide apps** and **Hide emulators** are separate, and Android games are never hidden along with apps.
- Changes apply **right away** — no theme reload needed, including the hero tile on the Home page.

### Android System Tiles
- Android tiles are pinned to the front of the system row: **Android → Android Apps → Android Games**.
- New setting: **Hide Android Games System Tile** (off by default).

### Duplicate Cleanup
- If an app or game is in both the Pegasus import and your own collection, the duplicate no longer shows on the Home page, in All Games, or on the Android platform page.

### Fixes & Polish
- Media carousel videos start quickly again, and the highlight no longer distorts the thumbnail.
- The game details header bar now fades in when you reach the first "More games" row instead of the media carousel.
- Fixed a blue flash on the previously highlighted item when moving through the app drawer with Tile Halo on.
- Fixed crashes on Windows.
- "More info" help text reworded throughout Settings.

### ⚠️ Heads up
- The custom background file is now **lowercase**: `assets/images/backgrounds/background.png`. If you use your own background named `Background.png`, rename it to lowercase. When updating, delete the old `Background.png` first.

---

## October 2, 2026 — Readability polish

- New **Bottom fade** setting: how strongly the last row fades out above the button prompts on the Platform page, All Games, Game details and the RetroAchievements pages.
- New **Grid background dimming** setting (Sept 27): slightly darkens the area below the header on those same pages so tiles and text stand out.

---

## September 19, 2026 — All Games grid & per-system tiles

### All Games
- New **Grid view** for the All Games menu, alongside the original List view.
- The grid has its own tile shape, ratio, art, logo and tiles-per-row, or turn on **Match Platform** to mirror the Platform page.

### Platform page
- **Per-system tile settings:** press **Y** on a Platform page to give that system its own tile shape, ratio, art, logo, tiles per row and titles.

### Home page
- New **System** row type: "Play something new" from a randomly picked system. Two System rows always pick different systems.
- New **System tile titles** setting: show system names on focus, always, or never.

### Settings
- Settings pages are now grouped under section headers (Layout, Background, Titles, Appearance and more).

### Mouse
- The mouse wheel now moves the selection through lists and grids instead of drifting the view.

---

## September 12, 2026 — High Quality Mode

- New **High Quality Mode** for capable devices: sharper full-screen video, faster video previews, crisper art and icons, smoother transitions, and a blurred backdrop behind the app drawer. Off by default, so low-end devices keep running smoothly.
- New **Dynamic Background**: a slow, gentle zoom and drift on the Home page background.
- New **Screenshot Fallback**: games without fanart can show a screenshot as the Home background instead.
- New **Added App Launch** setting: apps and Android games you added yourself can launch instantly or open their details page first.
- New **LB/RB Function** setting for the Platform page: cycle systems, or step along the nav bar.

---

## September 1, 2026 — App Drawer

*(built August 18 – September 1)*

- New **App drawer**, opened with **Select** from anywhere and modeled on the Xbox guide.
- Shows your Pegasus-imported Android apps and your own app entries, sorted into tabs.
- Quick menu to favorite, hide, or move apps between tabs.
- New **Hide Android System Tile** setting (Aug 26), since the drawer now holds those apps.
- Every setting now has a **More info** page (Aug 25): press **X** on a setting to see what it does.

---

## August 17, 2026 — On-screen keyboard & UI scale

- New controller-friendly **on-screen keyboard**, used for searching and for entering your RetroAchievements login.
- New **UI Scale** setting (Aug 12) to enlarge text for handheld screens.
- Long text such as genres or titles now scrolls once to reveal itself instead of being cut off.

---

## August 14, 2026 — Featured box

*(built August 6 – August 14)*

- New **Featured box** on the Home page, pinned to the collection row of your choice.
- Shows your **Favorites**, a **Fanart slideshow**, or **Discover videos** that carry straight into the Discover page.
- New **Favorited Tile Accent**: a colored edge on favorited games so they stand out.
- "Favorite Games" renamed to **My Favorites**.

---

## June 18, 2026 — Tile size options

- Every Home collection row now has its own **tile size** (Small / Medium / Large) and exact **tile ratio**.
- Platform page tiles get an exact **tile ratio** too, replacing the old fixed Wide/Tall ratios.
- More **Launch screen delay** choices.

---

## June 13, 2026 — Status bar, mouse & touch

- Clock, battery and Wi-Fi now appear consistently on every page and follow the same settings everywhere.
- Mouse and touchscreen fixes throughout the theme.
- New **Randomize System Tile Fanart** (Jun 10): the background behind a system tile is picked at random from that system's games.

---

## June 7, 2026 — Home page redesign

*(built May 19 – June 7)*

### Home page
- Redesigned Home page modeled on the Xbox dashboard.
- New **system row** with a large **hero tile** for your last-played game, and **system background art** behind the page as you move along the row (May 27).
- New **Hero box art** setting: fanart, box front or screenshot.
- New **System sort** setting (Jun 2): alphabetical, release year, manufacturer, and more.
- New **Profile corner** (May 29): two Xbox logo styles, or your **RetroAchievements profile**, optionally tinted to your accent color with **Logo Color Match**.
- Home background controls: **Showcase Background Art**, **Background Opacity**, and **Custom Background** using your own image (May 20).
- **Tile Halo** (Jun 7): a soft accent glow around the highlighted tile.
- New **Gradient** color options.

### Sounds
- New **menu sounds** with a volume setting, and a **startup chime** (May 29–30).
- Separate video audio settings for Home tiles, Discover, Game details and All Games.

### Platform page
- New **Grid art** (fanart, screenshot or box front) and **Grid Game Logo** settings (Jun 1).

### Other
- New **Launch screen delay** setting (Jun 5).
- Collection rows renamed: **Most Popular**, **Games We Picked For You**.

---

## May 22, 2026 — Full Library (All Games menu)

- New **All Games** menu (originally "Full Library"): your whole library in one scrolling list with a preview panel.
- Filters, sorting, and video previews with optional blur and scanlines (May 31).

---

## May 17, 2026 — Discover

- The random video mode (added May 3) became the **Discover** page: full-screen game videos that auto-advance, with launch, details and hide-info controls. Opened with **B** on the Home page.
- **Clock, battery and Wi-Fi** settings (May 16).
- RetroAchievements screens get their own status bar (May 15).

---

## May 9, 2026 — Settings & look refresh

- Settings options standardized to **Yes / No**.
- New **color layout** options (May 7).
- Load-time optimizations for older Android devices (May 6).
- Updated the theme to Qt 5.15 throughout.

---

## May 4, 2026 — RetroAchievements

*(built May 1 – May 4)*

- **RetroAchievements integration**: sign in with your username and API key in Settings.
- **Overview** of your recently played games with achievement progress.
- **Per-game achievements** page, opened from the trophy button on any game's details page.
- Smarter title matching (handles "The" suffixes and prefers official entries over hacks), plus more supported consoles, including PS2 and PSP.
- New **random video mode** on the Home page (May 3), which later became Discover.
- **Wi-Fi and battery** indicators on the Home page (May 4).

---

## April 29, 2026 — More lists & genres

*(built April 22 – April 29)*

- New **More by Publisher / Developer** row on Game details, falling back to recommended games when there's nothing else.
- New **More by Genre Display** setting (Apr 28): match on the full genre, the main genre, or the subgenre.
- Genres split correctly on `/` or `,`, with or without spaces.
- Apps and emulators show an **Open** button instead of **Play game**.
- Performance passes for faster loading and smoother transitions on lower-end hardware (Apr 25–26).
- New **Omit genre: Application / Emulator from Showcase** settings (Apr 24).

---

## April 20, 2026 — XboxOS-V2

- The theme is renamed **XboxOS-V2** (version 2.0).
- **Search by genre** on the Platform page, including subgenres.
- **Publisher, developer and release date** on Game details.
- New **3D Box** tile shape on the Platform page.
- **Refresh** (X) reshuffles the Home rows, and your random rows are remembered between sessions.
- New **Showcase Art** setting: fanart or screenshot on Home tiles.

---

## April 15, 2026 — Media carousel controls (v1.2)

- Turn each **media carousel** type on or off: video, screenshots, title screen, fanart, 2D box, 3D box, back of box, cartridge, miximage and logo.
- New **Box Art** style setting: 2D, 3D or Miximage.
- New **Game Counter** toggle.
- Preview videos now play when highlighted in the media carousel (Apr 13).

---

## April 9, 2026 — First fork update (v1.0)

- Added **3D box, miximage, title screen, back of box and cartridge** media to Game details.
- New Home row types: **Top by Developer** and **Top by Genre 2**.
- Added a **6th** Home collection row.
- Fanart priority fixes on the Home page.

---

## Origins

- **2018 – 2020:** [gameOS](https://github.com/PlayingKarrde/gameOS) by **Seth Powell**.
- **November 2020 – January 2021:** **XboxOS V1** by **Alfred Olvera**.
- **April 2026:** XboxOSv2 development begins, by Esteban (MisterE88).
