#!/bin/bash
# usage: androidrun.sh <label> <fe|x> '<settings json>' <xkeys tokens...>
#
# Runs the theme as if on an Android handheld, with the Android fixture
# (testenv/androidfake: a Pegasus-style "Android" import collection, plus
# your own "Android Apps" and "Android Games" collections that duplicate
# some of its titles). Only the harness's COPY of the theme is patched:
#   - Global/Platform.qml reports os "android"
#   - mode x: it also reports Pegasus X (frontendInfo), so Pegasus X paths run
# The repo itself is never touched. Leaves results/<label>/ like drawerrun.sh,
# plus apps.log: any "[apps]" lines the theme logged (add a console.log to the
# harness copy to dump how app entries resolved).
. "$(dirname "$0")/env.sh"
L=$1; MODE=$2; J=$3; shift 3
mkdir -p $P/results/$L; cd $P; ./stop.sh >/dev/null 2>&1
sed -i "s#general.theme: .*#general.theme: themes/$THEME/#" config/settings.txt
PF=config/themes/$THEME/Global/Platform.qml
cp $PF $HARNESS/Platform.qml.keep
sed -i 's#readonly property string os: Qt.platform.os#readonly property string os: "android"#' $PF
if [ "$MODE" = "x" ]; then
  sed -i 's#readonly property var  frontendInfo: .*#readonly property var  frontendInfo: ({ name: "Pegasus X", version: "harness", build: 9999, features: [] })#' $PF
fi
# The fixture, made on first use.
AF=$HARNESS/testenv/androidfake
if [ ! -f $AF/import/metadata.pegasus.txt ]; then
  mkdir -p $AF/import $AF/myapps $AF/mygames
  cat > $AF/import/metadata.pegasus.txt <<'META'
collection: Android
shortname: android

game: RetroArch
file: android:com.retroarch

game: DraStic
file: android:com.dsemu.drastic

game: PPSSPP
file: android:org.ppsspp.ppsspp

game: YouTube
file: android:com.google.android.youtube

game: Settings
file: android:com.android.settings

game: Files
file: android:com.google.android.documentsui

game: Steam Link
file: android:com.valvesoftware.steamlink

game: Daijisho
file: android:com.magneticchen.daijishou

game: Stardew Valley
file: android:com.chucklefish.stardewvalley

game: Minecraft
file: android:com.mojang.minecraftpe
META
  cat > $AF/myapps/metadata.pegasus.txt <<'META'
collection: Android Apps
shortname: androidapps

game: RetroArch
file: android:com.retroarch
genre: Emulator
tag: Emulator

game: Moonlight
file: android:com.limelight
genre: Application
tag: Application
META
  cat > $AF/mygames/metadata.pegasus.txt <<'META'
collection: Android Games
shortname: androidgames

game: Stardew Valley
file: android:com.chucklefish.stardewvalley
genre: RPG
tag: Game

game: Dead Cells
file: android:com.playdigious.deadcells.mobile
genre: Action
tag: Game
META
fi
# CLOUDAPPS=1: the Xbox app and Better xCloud are "installed" (imported) for
# this run, for the Game Pass tile's cloud-play choices. Better xCloud's real
# package name isn't published; the theme finds it by title.
sed -i '/^# cloudapps>/,/^# <cloudapps/d' $AF/import/metadata.pegasus.txt
# CLOUDAPPS=<list> (build 256, "Play with streaming"): only those of
# xbox, bxc (Better xCloud under its real package, com.redphx.betterxc), gfn
# (GeForce NOW), slink (Steam Link), steam (Steam; build 486), pass (Xbox
# Game Pass; build 487), e.g.
# CLOUDAPPS=xbox,gfn. CLOUDAPPS=1 is as before.
if [ -n "$CLOUDAPPS" ]; then
  if [ "$CLOUDAPPS" = "1" ]; then
    printf '# cloudapps>\n\ngame: Xbox\nfile: android:com.microsoft.xboxone.smartglass\n\ngame: Better xCloud\nfile: android:better.xcloud.harness\n# <cloudapps\n' >> $AF/import/metadata.pegasus.txt
  else
    { printf '# cloudapps>\n'
      case ",$CLOUDAPPS," in *,xbox,*) printf '\ngame: Xbox\nfile: android:com.microsoft.xboxone.smartglass\n';; esac
      case ",$CLOUDAPPS," in *,bxc,*) printf '\ngame: Better xCloud\nfile: android:com.redphx.betterxc\n';; esac
      case ",$CLOUDAPPS," in *,gfn,*) printf '\ngame: GeForce NOW\nfile: android:com.nvidia.geforcenow\n';; esac
      case ",$CLOUDAPPS," in *,pass,*) printf '\ngame: Xbox Game Pass\nfile: android:com.gamepass\n';; esac
      case ",$CLOUDAPPS," in *,slink,*) printf '\ngame: Steam Link\nfile: android:com.valvesoftware.steamlink\n';; esac
      case ",$CLOUDAPPS," in *,steam,*) printf '\ngame: Steam\nfile: android:com.valvesoftware.android.steam.community\n';; esac
      printf '# <cloudapps\n'; } >> $AF/import/metadata.pegasus.txt
  fi
fi
# Stand-in app icons (and one banner), added once.
python3 -I $T/appicons.py $AF >/dev/null
# NETFIX=<dir|off>: Home's live tile (Global/XboxFeed.qml) reads saved
# responses (tools/harness/fixtures, with @DIR@ filled in) instead of the
# network, which the harness can't reach; "off" points it at an empty folder
# (offline). NETROTATE=<ms> speeds up its rotation. Harness copy only.
XF=config/themes/$THEME/Global/XboxFeed.qml
cp $XF $HARNESS/XboxFeed.qml.keep
if [ -n "$NETFIX" ]; then
  FX=$HARNESS/netfixtures; rm -rf $FX; mkdir -p $FX
  if [ "$NETFIX" != "off" ]; then
    cp $(dirname "$0")/fixtures/* $FX/ 2>/dev/null || cp $REPO/tools/harness/fixtures/* $FX/
    sed -i "s#@DIR@#$FX#g" $FX/*.xml $FX/*.json $FX/*.html
    # NETDROP="a.json b.json": those responses fail (to test fallbacks).
    for f in $NETDROP; do rm -f $FX/$f; done
  fi
  sed -i "s#property string fixtureDir: \"\"#property string fixtureDir: \"$FX\"#" $XF
  [ -n "$NETROTATE" ] && sed -i "s#property int rotateMs: 10000#property int rotateMs: $NETROTATE#" $XF
  export QML_XHR_ALLOW_FILE_READ=1
fi
# PGX=1: Pegasus X's system status (build 2210+), faked: every "api.device"
# in the harness copy of the theme reads tools/harness/FakeDevice.qml
# instead, with PGXSTATE (JSON) setting its values. The copy is put back
# after the run.
if [ -n "$PGX" ]; then
  rm -rf $HARNESS/theme.pgxkeep; cp -a $H $HARNESS/theme.pgxkeep
  grep -rl "api\.device" $H --include=*.qml | xargs sed -i 's/api\.device/pgxFake/g'
  cp $T/FakeDevice.qml $H/Global/FakeDevice.qml
  PS=${PGXSTATE:-"{}"}
  sed -i "s#    property var cfg: ({})#    property var cfg: ($PS)#" $H/Global/FakeDevice.qml
  python3 - "$H/theme.qml" <<'PY'
import sys; p=sys.argv[1]; s=open(p).read()
s=s.replace("\nid: root\n", "\nid: root\n    FakeDevice { id: pgxFake }  // TEST HARNESS (PGX=1)\n    Shortcut { sequence: \"F12\"; context: Qt.ApplicationShortcut; onActivated: { console.log(\"[harness] home key\"); pgxFake.homePressed(); } }  // TEST HARNESS: xkeys home\n", 1)
open(p,"w").write(s)
PY
fi
# PROMOFAST=<ms>: Home's news tile changes story every <ms> (20 s on a
# device), to catch its cross-fade in shots. Harness copy only.
SV=config/themes/$THEME/ShowcaseView/ShowcaseViewMenu.qml
cp $SV $HARNESS/ShowcaseViewMenu.qml.keep
[ -n "$PROMOFAST" ] && sed -i "s#rotateMs: 20000; hostRotates: true#rotateMs: $PROMOFAST; hostRotates: true#" $SV
# APPPLAYS=1: a few imported Android apps played most recently, so they
# fill Jump back in (the stats are put back after the run).
cp config/stats.db $HARNESS/stats.keep 2>/dev/null
if [ -n "$APPPLAYS" ]; then
  python3 - config/stats.db "$AF" <<'PY'
import sqlite3, sys, time
db, af = sys.argv[1], sys.argv[2]
pk = ["com.google.android.documentsui", "com.limelight", "com.dsemu.drastic", "com.google.android.youtube",
      "com.retroarch", "org.ppsspp.ppsspp", "com.valvesoftware.steamlink", "com.chucklefish.stardewvalley"]
c = sqlite3.connect(db); now = int(time.time())
for i, p in enumerate(pk):
    for path in ("android:" + p, af + "/import/android:" + p):
        c.execute("INSERT OR IGNORE INTO paths(path) VALUES (?)", (path,))
        pid = c.execute("SELECT id FROM paths WHERE path=?", (path,)).fetchone()[0]
        c.execute("INSERT INTO plays(path_id, start_time, duration) VALUES (?,?,?)", (pid, now - 60 - i * 60, 600))
c.commit()
PY
fi
cp config/game_dirs.txt $HARNESS/game_dirs.keep
printf "%s\n%s\n%s\n" $HARNESS/testenv/androidfake/import $HARNESS/testenv/androidfake/myapps $HARNESS/testenv/androidfake/mygames >> config/game_dirs.txt
rm -f config/theme_settings/*.json; echo "$J" > config/theme_settings/$THEME.json
RES=${RES:-1280x720} ./start.sh >/dev/null
for i in $(seq 1 120); do grep -aq "\[perf\]" run.out 2>/dev/null && break; sleep 0.25; done
# Size Pegasus' window to the screen once the theme is up (Pegasus opens
# 1280x720 windowed and sets that size again as it loads; with no window
# manager on Xvfb, "fullscreen" can't grow it). The theme re-lays out.
SETTLE=""
if [ "${RES:-1280x720}" != "1280x720" ]; then
  DISPLAY=:99 WINSIZE=$RES python3 -I $T/xkeys.py >/dev/null 2>&1
  SETTLE="wait:1500 down wait:600 up wait:600"   # Home's list re-seats after the resize
fi
DISPLAY=:99 SHOTS=$P/results/$L python3 -I $T/xkeys.py wait:3500 $SETTLE "$@" > results/$L/actions.log
cp run.out results/$L/run.out; ./stop.sh >/dev/null
if [ -n "$PGX" ]; then rm -rf $H; mv $HARNESS/theme.pgxkeep $H; fi
cp $HARNESS/game_dirs.keep config/game_dirs.txt; cp $HARNESS/Platform.qml.keep $PF; cp $HARNESS/XboxFeed.qml.keep $XF
[ -f $HARNESS/stats.keep ] && cp $HARNESS/stats.keep config/stats.db
cp $HARNESS/ShowcaseViewMenu.qml.keep $SV
grep -a "\[feed\]" results/$L/run.out | sed 's/.*\[feed\] //' > results/$L/feed.log
grep -a "\[apps\]" results/$L/run.out | sed 's/.*\[apps\] //' > results/$L/apps.log
grep -aiE 'qml|error|warn|TypeError|ReferenceError' results/$L/run.out | grep -v "perf\|\[apps\]\|onFoo\|ALSA\|XDG\|Pulse\|pw.conf\|GStreamer" | sort | uniq -c | sort -rn | head -15
