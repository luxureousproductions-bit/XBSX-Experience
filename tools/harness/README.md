# XBSX-Experience test harness

Runs the theme in stock Pegasus on a virtual screen (Xvfb, 1280x720, software
rendering), drives it like a controller, takes screenshots and logs frame
rates. It's how every refresh build was checked before it was pushed. Use it
so the redesign doesn't lose the performance work in builds 1–63.

It is **not** a handheld. Numbers here are slower than any real device (two
CPU cores, no GPU) and only mean something compared with each other, on
the same machine, in the same session.

## Setup (once per session, ~1 minute)

```bash
bash tools/harness/setup.sh          # builds ~/xbx-harness (HARNESS=... to change)
```

- Installs Xvfb, ImageMagick, XTest, GStreamer and ffmpeg if missing.
- Pegasus: **alpha16-107-g5d58223e**, x11 static. It comes from XboxOSv2's public
  `harness-pegasus` branch (setup.sh fetches it; `PEGASUS_SRC` to change). Claude cloud sessions can't download GitHub release
  files, and every baseline below was measured on this exact build.
- Fake library from `gen.py`: 4,392 games across 24 systems. Each game has
  box art and a screenshot, and every third one has a video (an 8 s test
  clip with sound).
- PC drawer fixtures: the Linux PC Apps starter file, plus a fake "Steam"
  collection with 3 games.

## Every build

```bash
bash tools/harness/sync.sh           # copy the working tree in (+ instrumentation)
bash tools/harness/run.sh mytest wait:2000 shot:home down enter wait:3000 shot:page
```

`sync.sh` copies every git-tracked file except `tools/` and `extras/`, then
patches the copy. The frame counter is always on, logs
`[perf] hh:mm:ss fps N worst MS` each second, and grid tiles are counted.
Never commit the patched copy. If sync stops with "harness patch no longer
applies", FrameCounter.qml, DynamicGridItem.qml or theme.qml's frame-counter
line changed; update the patch in `sync.sh`.

| Script | Does |
|---|---|
| `run.sh <label> <tokens>` | Boots at Home with clean settings, runs the tokens, lists QML errors |
| `settingsrun.sh <label> <tokens>` | Same, opening Settings (F) first |
| `drawerrun.sh <label> '<json>' <tokens>` | Adds the PC Apps starter + fake Steam; `<json>` = theme settings (e.g. `{"PC games in App Drawer":"Yes"}`) |
| `androidrun.sh <label> <fe\|x> '<json>' <tokens>` | Runs as Android (Platform reports android; `x` also reports Pegasus X), with a fake "Android" import plus your own androidapps / androidgames collections. Patches only the harness copy |
| `glowcheck.py <results dir> <shot> …` | Is the focus frame whole? Reads the harness copy's `[glow]` rect log (sync.sh patches FocusFrame) and checks the accent ring on all four sides of the focused item in each screenshot. Run it on every list, grid and popup a build touches — a view that clips with less than vpx(13) of room cuts the frame |
| `playtime.py <pgrun dir> [n]` | Seeds Pegasus' play history (config/stats.db): n games played over the last month, so Jump back in, Play history and the hero have games. Run once after setup.sh |
| `scenario.sh <label>` | The standard performance run (below) |
| `compare.sh <commit> [rounds]` | A/B: that commit vs the working tree, interleaved |

Results land in `$HARNESS/pgrun/results/<label>/`: screenshots, `run.out`
(Pegasus log), `actions.log`, and for scenarios `segments.txt` and
`summary.txt`.

**Key tokens** (`xkeys.py`): `up down left right enter esc tab bksp f i q e
pgup pgdn f1`; `hold:<key>:<ms>`; `wait:<ms>`; `shot:<name>`; `mark:<label>`;
`move:x,y`; `click`; `click:right`; `wheel:down:<n>`. Keyboard map: Enter = A,
Esc/Backspace = B, I = X, F = Y, Q/E = LB/RB, Tab = App Drawer. Pegasus
settings files write keys as `<name>` plus `<name>Index`. The json in
`drawerrun.sh` writes only the value, so a Settings row can show its default
there while the theme uses your value.

## RetroAchievements (fake API)

Cloud sessions can't reach retroachievements.org, so `sync.sh` points the
theme's `apiBase` (RetroAchievements/CheevosData.qml) at a local fake:

```bash
python3 tools/harness/fake_ra.py &          # port 8765
bash tools/harness/drawerrun.sh ra '{"RA Username":"Tester","RA API Key":"x"}' \
     wait:4000 up right right enter wait:4000 shot:ra
```

It serves 620 played games (two pages of GetUserCompletionProgress), awards
of every kind, profile, rank and recent games, plus stand-in badges, screenshots
and box art. Start it with `FAKE_RA_LIB=$HARNESS/testenv/lib` to give two games
titles from the fake library (one mastered), for the in-library paths. It also
serves console game lists with subsets, and unofficial achievements. Box art and avatars don't
load (they come from media.retroachievements.org). Real data still needs a
check on a device.

## Steam (fake Web API)

`sync.sh` points RetroAchievements/SteamData.qml at a local fake of the
Steam Web API, and Steam's image hosts at its `/media/`:

```bash
python3 tools/harness/fake_steam.py &        # port 8766
bash tools/harness/androidrun.sh st fe '{"Steam Web API key":"0123456789ABCDEF0123456789ABCDEF","Steam profile":"esteban"}' ...
```

The key 0123456789ABCDEF0123456789ABCDEF works (any case); another 32-hex key gets Steam's 403 page. Profiles:
`esteban` (public: six games with achievements, one 100 %, one with hidden
ones, plus a game with no achievements and two never played), `privateguy`
(private profile), `76561198000000003` (game details private), anything
else (no such custom URL). `FAKE_STEAM_GAMES=300` adds a big library.

## Xbox (fake OpenXBL and Microsoft sign-in)

`sync.sh` points RetroAchievements/XboxData.qml's OpenXBL and Microsoft and
Xbox Live hosts at `tools/harness/fake_xbox.py` (port 8767). It uses
recorded Xbox Live bodies from OpenXbox's test data (fixtures/xbox, MIT).

```bash
python3 tools/harness/fake_xbox.py &
bash tools/harness/androidrun.sh x fe '{"OpenXBL API key":"GOODXBLKEY-0123456789abcdef"}' ...
```

**OpenXBL keys:**
- `GOODXBLKEY-0123456789abcdef` works.
- `LIMITXBLKEY-…` gets 429 after `/account`.
- Any other key gets 401.

**Microsoft (advanced)**, with `"Xbox sign-in":"Microsoft","Xbox sign-inIndex":1` and one of these client IDs:
- `00000000-0000-0000-0000-00000000000a`: approved after two pendings.
- `…0b`: declined.
- `…0c`: code expires.
- `…0d`: XSTS XErr 2148916233.
- Any other GUID: AADSTS700016.

To exercise the silent refresh on launch, store an `"Xbox: auth"` with `"refresh":"r-good"` and an expired `xstsExp`.

## Xbox news / Game Pass tile (no network)

Home's live promo tiles fetch the Game Pass catalog (third tile) and Xbox Wire's RSS feed (fourth)
(Global/XboxFeed.qml). The harness can't reach either, so `androidrun.sh`
reads saved responses from `tools/harness/fixtures/` instead:

```bash
NETFIX=1 NETROTATE=4000 bash tools/harness/androidrun.sh nf_news '{}' wait:6000 shot:n1
NETFIX=1 bash tools/harness/androidrun.sh nf_gp '{"Home tile 3":"Game Pass","Home tile 3Index":1}' wait:6000 shot:g1
CLOUDAPPS=1 NETDROP="gamepass_products.json" ...   # Xbox app + Better xCloud "installed"; the main catalog host fails
NETFIX=off bash tools/harness/androidrun.sh nf_off '{}' wait:6000 shot:o1   # every request fails
```

`NETFIX=1` copies the fixtures to `$HARNESS/netfixtures` (filling in `@DIR@`
in the image paths), points the harness copy of XboxFeed's `fixtureDir` at
it and sets `QML_XHR_ALLOW_FILE_READ=1`; `NETFIX=off` points it at an empty
folder. `NETROTATE` (ms) shortens the 20 s rotation. The theme's own file is
never changed. `[feed]` log lines (fetch counts, failures, the URL A opens)
go to `results/<label>/feed.log`. Real endpoints still need a device check.

## The standard scenario

`scenario.sh` boots, rests on Home, opens a system and holds Down for 5 s.
It opens a game's details and goes back. It opens All Games and holds Down
for 5 s. Back on Home, it holds Right for 4 s. Each step is a segment in
`segments.txt`: seconds, min/avg fps, worst frame in ms. `summary.txt` adds
startup time and memory.

## Baseline: build 63 (3589cdf), Oct 28 2026

Fresh harness from `setup.sh`, 2 CPUs. Averages of interleaved runs. Build 57
was measured alongside it and comes out the same within noise.

| Segment | Build 63 avg fps (runs) | Build 57 avg fps (runs) | Worst frame |
|---|---|---|---|
| home_race (hold Right on Home) | 23.9 (21.9, 22.0, 24.0, 25.7, 24.9) | 24.8 (24.1, 25.3, 24.4, 25.3) | 80–180 ms |
| platform_race (hold Down in a system) | 46.7 (46.7, 47.1, 46.4) | 46.8 (46.2, 47.4) | 70–90 ms |
| allgames_race (hold Down in All Games) | 31.4 (30.2, 28.6, 33.7, 33.3, 31.3) | 32.7 (32.1, 32.0, 33.8, 32.7) | 80–145 ms |
| details_idle | 51–60 | | |
| startup (warm) | 4.7 s | | |
| memory after start / at end | ~314 MB / ~459 MB | | |

A first run after `setup.sh` is cold. Pegasus builds its caches and startup
takes ~10 s; ignore that run. home_idle often shows one 3–4 s "worst frame"
in any run: that's the theme loading, not a stutter, so ignore home_idle's
worst_ms. One round of `compare.sh` isn't enough either: builds 62 and 63
(which differ only in the nav pills) were 6 fps apart on platform_race in
a single round.

**The machine's speed changes between sessions, and even within a day.** On
the evening of Oct 28 the same build 63 hit the 60 fps cap on every segment
except home_race (~46 fps). So the table above shows the shape, not numbers
to match: always measure with `compare.sh` in the same session.

**What counts as a regression:** run `compare.sh <previous build> 2`.
- A race segment's interleaved average down more than ~10% (single runs swing
  ±3 fps).
- Worst frames routinely past ~150 ms.
- Warm startup past ~6 s.
- Memory at the end well past ~460 MB.

Two separate runs on their own prove nothing. In this session, build 63 once
looked 4 fps slower than 57 until the runs were interleaved.

## Things the speed work depends on (don't undo without measuring)

- **Android draws exactly as before:** `hiResScale` is exactly 1 on
  Android. `decodePxFor()`, `hrpx()` and the blur sizes only grow on big
  desktop screens; `animMs()` halves animations on desktop only.
- **Image caches only work when the keys match:** a pre-decoder must use the
  same `source`, `sourceSize` **and `fillMode`** as the items that show the
  image. The App Drawer's icon warmer missed on PC for this reason until
  build 62.
- **App Drawer delegates stay alive while it's closed** (emptying the model
  made every open re-decode and pop). Its icons load async; the warm cache
  makes them land the same frame.
- **Home's hide lists are built once per change:** `libraryHideRows`,
  `homeHideRows` and `rebuildHomeHide()` in theme.qml. They're published only
  when their contents change (a signature check), and wait while the drawer
  is open. Don't make Home rows filter per game per row again: that was ~10 s
  frozen per "Move to…".
- **The hero re-reads with `Qt.callLater`** (refreshResume), not a function
  binding.
- **Drawer blur is a snapshot, not live:** one blur pass per open, off by
  default, half size outside High Quality.
- **Every `DropShadow` that doesn't change is `cached: true`.**
- **Videos stop on destruction.** Two failed videos turn previews off
  (desktop), and preview masters gate everything through
  `gatePreview()`/`gateSound()`.
- **Settings and per-screen values that change at runtime are read through
  `settingsEpoch`**. The plain `settings` object only refreshes on reload.
- **`theme.accent` is a string**, so use `accentA(alpha)` or a `color`
  property for its r/g/b.

## Also check visually

Take a screenshot (`shot:`) of what you changed, at 1280x720 and with the
`RES=1920x1080` start variable for desktop. Before pushing, also run
`balance.py` and `dupprops.py` on changed QML, `scopecheck.py .` and
`assetcheck.py`. CI runs the same checks.

## Pegasus X system status (fake api.device)

`PGX=1` swaps `api.device` for `tools/harness/FakeDevice.qml` in the harness
copy (put back after the run); `PGXSTATE` sets its values:

```bash
PGX=1 PGXSTATE='{"wifi":3,"bt":"connected","audio":"bluetooth","pad":40}' bash tools/harness/androidrun.sh p1 fe '{}' wait:5000 shot:home tab wait:1500 shot:guide
PGX=1 PGXSTATE='{"wifi":"nonet","bt":"on","audio":"speaker","muted":true,"pad":-1,"thermal":3}' ...
PGX=1 PGXSTATE='{"wifi":"air","bt":"off","audio":"headphones","muted":true,"h24":true}' ...
```

wifi 0-4 / "nonet" / "air" / "off"; bt "off" / "on" / "connected" (a headset at
60 % and a pad at 40 %); pad = the external pad's battery (-1 = none); thermal
0-6; two storage entries. Without `PGX` the run is stock Pegasus.

## One sound per press (build 258)

```bash
bash tools/harness/clickrun.sh awards tools/harness/clicktours/awards.txt
```

`clickrun.sh` logs every sound call in the harness copy and prints, for each
key, tap and click of a tour, how many sounds it played (`clickcount.py`). It
fails when an input played more than one, or a sound played with no input
behind it. The tours in `clicktours/` cover Awards, Home's top bar, library
search, the details page, the library, Settings, a friend's unlock and mouse
hover. The Achievements tours need the fake services running. Never press B
on Home in a tour: that opens Pegasus' own menu and the next keys change its
settings. `python3 tools/navclick.py` is the quick check without Pegasus: no
sound from a change handler anywhere in the theme.

A tour can also say what its taps must have done to Full library (build 259):
`# after <mark>: want railPage=apps; not sortOpen=` lines are checked by
`statecheck.py` against what the harness copy logs (`[lib] ...`). See
`clicktours/librarytaps.txt`.
