#!/bin/bash
# usage: clickrun.sh <label> <tour file | xkeys tokens...>
#
# Counts the sounds each key press, tap or click plays (build 258): no press
# should play two, and nothing should play without one. Runs the theme as on
# an Android handheld (androidrun.sh) with every sound call in the harness
# COPY logging "[snd] <which> <ms> <where from>", then prints clickcount.py's
# verdict. The repo itself is never touched.
#
#   bash tools/harness/clickrun.sh awards tools/harness/clicktours/awards.txt
#   for f in tools/harness/clicktours/*.txt; do bash tools/harness/clickrun.sh $(basename $f .txt) $f; done
#
# The Achievements tours need the fake services running first (fake_ra.py,
# fake_steam.py, fake_xbox.py, fake_twitch.py, fake_discord.py, each in the
# background). A tour file is xkeys tokens; a first line "# settings: {...}"
# adds theme settings; "# hover" counts pointer moves as inputs;
# "# after <mark>: want a=b, c=d; not e=" checks what the inputs under that
# mark did to Full library (statecheck.py).
# Never press B (esc) on Home in a tour: that is Pegasus' own menu, and the
# keys after it change Pegasus' settings.
. "$(dirname "$0")/env.sh"
L=$1; shift
EXTRA=""; HOVER=""
TOUR="$1"
if [ -f "$1" ]; then
  EXTRA=$(sed -n 's/^# settings: {\(.*\)}$/,\1/p' "$1" | head -1)
  grep -q '^# hover' "$1" && HOVER=hover
  TOKENS=$(grep -v '^#' "$1" | tr '\n' ' ')
else TOKENS="$*"; fi
J='{"Text size steps3":"1","OpenXBL API key":"GOODXBLKEY-0123456789abcdef","Steam Web API key":"0123456789ABCDEF0123456789ABCDEF","Steam profile":"76561198000000001","RA Username":"tester","RA API Key":"abc123"'"$EXTRA}"
# Pegasus' own settings, as setup.sh wrote them (a stray B on Home can rebind its keys).
printf "general.theme: themes/%s/\ngeneral.fullscreen: false\ngeneral.verify-files: false\n" "$THEME" > "$P/config/settings.txt"
bash "$T/sync.sh" >/dev/null 2>&1
python3 - "$H" <<'PY'
import sys, re
H = sys.argv[1]
p = H + "/theme.qml"; s = open(p).read()
for fn in ["playNav", "playAccept", "playBack", "playToggle", "playTabLeft", "playTabRight"]:
    i = s.index("    function %s()" % fn); j = s.index("{", i) + 1
    s = s[:j] + ' sndLog("%s");' % fn + s[j:]
s = s.replace("    function playNav()", '''    function sndLog(k) { var st = String(new Error().stack).split("\\n").slice(2).map(function(l) { return l.replace(/file:[^ ]*themes.XBSX-Experience./g, ""); }); console.log("[snd] " + k + " " + Date.now() + " " + st.slice(0, 3).join(" < ") + " || " + st[st.length - 1]); }
    function playNav()''', 1)
open(p, "w").write(s)
# a sound played straight from its SoundEffect (not through the functions above) is logged too
import subprocess
for f in subprocess.check_output(["grep", "-rlE", r"sfx\w+\.play\(\)", H, "--include=*.qml"]).decode().split():
    if f.endswith("/theme.qml"): continue
    t = open(f).read()
    t = re.sub(r"\b(sfx\w+)\.play\(\);", r'(sndLog("\1.play"), \1.play());', t)
    open(f, "w").write(t)
# Full library says what a tap did to it: "[lib] <ms> <what>=<value>" (statecheck.py)
p = H + "/ShowcaseView/AllGamesMenu.qml"; s = open(p).read()
a = "FocusScope {\nid: root\n"
assert s.count(a) == 1
s = s.replace(a, a + '''    onSortOpenChanged:  console.log("[lib] " + Date.now() + " sortOpen=" + sortOpen)
    onSortFieldChanged: console.log("[lib] " + Date.now() + " sort=" + sortField + "/" + sortDir)
    onSortDirChanged:   console.log("[lib] " + Date.now() + " sort=" + sortField + "/" + sortDir)
    onRailPageChanged:  console.log("[lib] " + Date.now() + " railPage=" + railPage)
    onFilterOpenChanged: console.log("[lib] " + Date.now() + " filterOpen=" + filterOpen)
''')
open(p, "w").write(s)
PY
NETFIX=1 RES=1920x1080 timeout ${TMO:-500} bash "$T/androidrun.sh" "$L" fe "$J" $TOKENS >/dev/null 2>&1
python3 -I "$T/clickcount.py" "$P/results/$L" v $HOVER; RC=$?
# "# after <mark>: ..." lines in the tour: what that tap must (and must not) have done
if [ -f "$TOUR" ] && grep -q '^# after ' "$TOUR"; then python3 -I "$T/statecheck.py" "$P/results/$L" "$TOUR" || RC=1; fi
exit $RC
