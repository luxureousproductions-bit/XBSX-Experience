# XBSX|Experience (main): adopt the recent Pegasus X app changes (Pegasus X build 2210+)

> Notes from the Pegasus X chat (Pegasus X build 2210+). Not implemented yet; everything here must stay behind the pgx checks so stock Pegasus keeps working.

**Status:**

- 3 (system status) and 4 (Bluetooth): **done in build 176**, behind `pgx` / `pgxBt` in theme.qml.
  - The status bar shows the clock from `clockText`, Wi-Fi bars, no internet and airplane mode, Bluetooth, the headset (with a muted mark and its Bluetooth battery), external controllers with battery, and a heat warning.
  - At `thermalStatus >= 3` the heavy effects turn off.
  - Console info shows the device, storage with bars, and the Bluetooth devices.
  - One difference from 3b: on stock Pegasus the Wi-Fi symbol stays as it was (the theme's own reachability check, dimmed when offline), because the ground rule says stock must look as before.
- 1, 2, 5 and 6: not started.
- **Android's Home button (build 182)**: needs a Pegasus X build that adds `api.device.homePressed()`, fired when Android's Home is pressed while Pegasus X, as the default launcher, is already on screen. The Pegasus side is handled in a separate chat.
  - The theme connects only when `pgxHome` (`typeof api.device.homePressed === "function"`) is true, with an old-style `onHomePressed` handler on a null target otherwise, so stock Pegasus shows no warning.
  - On Home with nothing open over it, Home opens the Guide, or closes it if it's open.
  - Anywhere else, or with a More options sheet, the news reader, search or the Guide over another page, it closes them and lands on Home from the top: Jump back in's first tile, with the library's "where you were" forgotten.
  - It's logged as `[home] pressed -> guide|home from <screen>`.

```text
GROUND RULE: the theme must keep working on stock Pegasus FE. Every Pegasus X-only
feature below sits behind a check; on stock Pegasus that part is hidden or falls back
to the current behaviour. Use these flags once in theme.qml:

    readonly property bool pgx:      typeof api.device.wifiLevel !== "undefined"
    readonly property bool pgxBt:    typeof api.device.bluetoothEnabled !== "undefined"
    readonly property bool pgxRaSave: typeof Internal !== "undefined" && Internal.settings
                                      && typeof Internal.settings.raSetMatch === "function"

All values below update by themselves (bindings); no polling Timers.

-----------------------------------------------------------------------------------
1. RETROACHIEVEMENTS: use the match Pegasus X saves
-----------------------------------------------------------------------------------
Problem: on PS2 especially the theme can't find the game on RA and the pick made in
the theme's own list isn't saved, so it has to be picked every time.

Pegasus X now matches far more games and saves the result on each game (picks made by
hand in Pegasus X's Library are kept by every later scan):
  game.extra["ra-id"]           RA game id; "0" = not on RA; missing = not checked
  game.extra["ra-title"], ["ra-achievements"], ["ra-points"],
  game.extra["ra-earned"], ["ra-earned-hardcore"], ["ra-icon"] (a file URL)
  game.extra["ra-match"]        "hash", "title", "manual" (picked by hand),
                                "none-manual" (marked not on RA by hand)
Each value is a list of one string: read with String(v[0]) (or v if it's a string).

Please:
a) Read ra-id FIRST. If > 0, open that game's RA page directly (no search, no picker).
   If "0", show "Not on RetroAchievements" (no picker). Only when missing, fall back
   to the theme's own search, or say "Not checked yet".
b) Bind to game.extra (don't copy it once), so a pick made in Pegasus X's Library
   shows as soon as you're back on the theme.
c) If the theme keeps its own picker, let it SAVE on Pegasus X (pgxRaSave):
     Internal.settings.raSetMatch(game, collectionName,
         { "id": id, "title": title, "achievements": n, "points": p })
   { "id": 0 } marks the game as not on RA. It saves at once, updates game.extra live,
   no reload.
d) Optional: use the app's own ranked list for the picker:
     Internal.settings.raLoadList(game, collectionName)
     -> wait for Internal.settings.raListReady(error)  (empty error = ready)
     -> Internal.settings.raCandidates(game, collectionName, query)
        returns [{ id, title, achievements, points, icon }], closest first
   Use Connections { target: Internal.settings; onRaListReady: ... } (old onXxx style).

-----------------------------------------------------------------------------------
2. LIVE ART / METADATA: no reloads
-----------------------------------------------------------------------------------
Pegasus X now applies scraped art, metadata edits and RA results to the loaded games
in place, and no longer reloads the library when leaving its Library screen. A
replaced picture keeps its file but gets "?v=<time>" on its URL so it's read again.

Please make sure tiles, details and backgrounds BIND to game.assets.* / game.title /
game.extra (e.g. source: game.assets.boxFront), never copy them into a property once
at creation, and never strip "?v=..." off an asset URL. Then new art appears without
a reload.

-----------------------------------------------------------------------------------
3. SYSTEM STATUS (pgx)
-----------------------------------------------------------------------------------
api.device now also has:
  Wi-Fi / network: wifiEnabled, wifiConnected, wifiLevel (0-4 bars), wifiRssi (dBm,
                   -127 none), network ("wifi","mobile","ethernet","other","none"),
                   internet (reaches the internet), airplaneMode
  Clock:           now (changes right on each minute), clockText ("9:41 PM" or "21:41",
                   as Android's clock is set), use24Hour
  Sound:           volume (0-1), muted, audioOutput ("speaker","headphones",
                   "bluetooth","usb","hdmi")
  Battery extras:  batteryTemperature (deg C, NaN unknown), batterySource ("ac","usb",
                   "wireless","dock", "" on battery), batteryHealth ("good","overheat",...)
                   (batteryPercent / batteryCharging unchanged)
  Heat:            thermalStatus (0 normal, 1 light, 2 moderate, 3 severe ... 6 shutdown)
  System:          darkMode (Android's dark theme), deviceModel (e.g. "Retroid Pocket Classic")
  Controllers:     gamepads = [{ name, builtIn, battery (0-100, -1 unknown), charging }]
                   (battery on Android 12+)
  Storage:         storage = [{ name ("Internal storage"/"SD card"), path, free, total
                   (bytes), removable }], refreshed each minute

Please:
a) Clock: show pgx ? api.device.clockText : <current code>. When pgx, drop the theme's
   own minute Timer (it runs up to a minute late and stops while a game runs).
b) Wi-Fi icon: 0-4 bars from wifiLevel when wifiConnected; a "no internet" mark when
   !internet; airplane icon when airplaneMode. Hidden when !pgx.
c) Optional: headphones/Bluetooth-audio icon from audioOutput; controller icon with
   battery for external pads (gamepads.filter(g => !g.builtIn)); "hot" warning at
   thermalStatus >= 3, and consider turning off heavy effects (blur, video previews)
   at that level.
d) Optional: free space from storage and deviceModel on a Settings/About page.

-----------------------------------------------------------------------------------
4. BLUETOOTH (pgxBt)
-----------------------------------------------------------------------------------
  api.device.bluetoothEnabled     Bluetooth is on
  api.device.bluetoothConnected   anything connected
  api.device.bluetoothDevices     [{ name, kind, battery }]
     kind: "audio","controller","keyboard","mouse","phone","computer","wearable","other"
     battery: 0-100, or -1 when the device doesn't tell

Please:
a) Status bar: Bluetooth icon when bluetoothEnabled, filled/"connected" variant when
   bluetoothConnected. Nothing when !pgxBt.
b) Optional: headset icon + battery for an "audio" device. For controllers prefer
   api.device.gamepads (section 3) so nothing shows twice.

-----------------------------------------------------------------------------------
5. HOME FOCUS BUG (seen twice)
-----------------------------------------------------------------------------------
After backing out of All Games with B, the Home tiles stop answering the left stick
and A (touch, Y, X, B, Start, Select still work). The Pegasus X chat checked
lastrun.log: nothing app-side; input arrives. Cause: focus isn't handed back to the
Home grid when All Games closes, so stick/A go to a hidden or destroyed item.

Please:
a) Where All Games closes (its B/back handler, onVisibleChanged / onActiveFocusChanged),
   give focus back to the Home GRID itself with forceActiveFocus().
b) If All Games closes with a transition, give focus after it finishes (or when the
   Home view becomes visible/current), not during it, or it silently fails.
c) Make Home defensive: when it's the current screen and has no activeFocus, re-take it.

-----------------------------------------------------------------------------------
6. AVAILABLE IF WANTED: audio spectrum for visualizers
-----------------------------------------------------------------------------------
Pegasus X gives spectrum data (not a visualizer); the theme draws bars from it:

    import Pegasus.Audio 1.0
    AudioSpectrum {
        id: spectrum
        bands: 32; fps: 30; smoothing: 0.6
        // either the theme's own music file:
        source: music.source; position: music.position
        playing: music.playbackState === Audio.PlayingState
        // or what the device is playing right now: live: true
    }
    // spectrum.levels[i] = 0..1 per band (bass first); spectrum.peak = loudest
    // live mode on Android asks for the microphone permission once (Android's rule
    // for reading the output mix); spectrum.liveStatus says "capturing" or why not

Pegasus.Audio doesn't exist on stock Pegasus: load any visualizer through a Loader
(source set only when on Pegasus X) so the theme still loads without it.

-----------------------------------------------------------------------------------
ANDROID IMPORTS: ART YOU PICKED (theme build 231)
-----------------------------------------------------------------------------------
An import (first file "android:<package>") can carry art on Pegasus X: Play
Store art Pegasus X fetched, and art picked by hand in the Library.

  game.extra["pegasusx-user-art"]   the asset kinds picked by hand: box_front,
                                    background, logo ... (a list, or one
                                    string separated by commas or spaces)

theme.qml reads it in importOwnArt(game, "logo" | "background"):
  - field present: the asset counts only when its kind is in the list
  - field absent (older Pegasus X): the asset counts only when it is a
    "file:" address
  - never an http(s) address (Play Store) and never image://androidicons/
  - "" on stock Pegasus and for anything that isn't an import
importLogo(game) = that logo, else the app icon.

Import tiles (BoxArtGridItem, DynamicGridItem, the Showcase row), Pegasus X only:
  - box art setting: the picked logo centered on the app's color (the color
    AppArt samples from the icon). Box art is not used for imports.
  - any other art setting: the picked fanart fills the tile, cropped, with
    importLogo centered on it; no picked fanart: the app's color.
  - no picked logo and no picked fanart (or, in the box art setting, no picked
    logo): the app poster (AppArt), as on stock Pegasus.
The game page's media carousel shows importLogo in the logo slot, labeled "Icon".

-----------------------------------------------------------------------------------
CONVENTIONS
-----------------------------------------------------------------------------------
- Connections use old-style onXxx: {} handlers, never function onXxx().
- Respect the Base/HQ split.
- American spelling ("color").
- Balance-check (checks.py + dupprops.py), run the harness (sync.sh, run.sh,
  compare.sh <previous build> 2), and show diffs before delivery.
```
