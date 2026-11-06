#!/bin/bash
# usage: drawerrun.sh <label> '<settings json>' <xkeys tokens...> — adds the PC starter + fake Steam collection
. "$(dirname "$0")/env.sh"
L=$1; J=$2; shift 2
mkdir -p $P/results/$L; cd $P; ./stop.sh >/dev/null 2>&1
sed -i "s#general.theme: .*#general.theme: themes/$THEME/#" config/settings.txt
cp config/game_dirs.txt $HARNESS/game_dirs.keep; printf "%s\n%s\n" $HARNESS/testenv/pcstarter $HARNESS/testenv/steamfake >> config/game_dirs.txt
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
cp run.out results/$L/run.out; ./stop.sh >/dev/null; cp $HARNESS/game_dirs.keep config/game_dirs.txt
grep -aiE 'qml|error|warn|TypeError|ReferenceError' results/$L/run.out | grep -v perf | sort | uniq -c | sort -rn | head -15
