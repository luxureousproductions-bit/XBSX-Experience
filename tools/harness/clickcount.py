#!/usr/bin/env python3
"""Sounds per input, from a clickrun.sh run (build 258).

    python3 -I clickcount.py <results dir> [v] [hover]

Reads run.out ("[snd] <which> <ms> <stack> || <root frame>", logged by the
harness copy of theme.qml) and actions.log (xkeys.py: one line per key or
click, wall clock). Every sound is given to the input it followed.

Fails (exit 1) when an input played more than one sound, or a sound was not
started by an input at all (its root frame is not a key, tap, click or hover
handler: data arriving, a focus restore, a model reset).

  v      one line per input, with the stacks of the ones that failed
  hover  pointer moves count as inputs too (runs with mouse hover on)

Left out on purpose:
  - the Guide's second note (theme.qml drawerOpenChime / drawerCloseChime)
  - the back sound when a launch fails (the harness has nothing to launch)
"""
import sys, re, os
R = sys.argv[1].rstrip("/") + "/"
opts = sys.argv[2:]
t = re.sub(r"\x1b\[[0-9;]*m", "", open(R + "run.out", errors="replace").read())
ev = [(int(m.group(2)), m.group(1), m.group(3)) for m in re.finditer(r"\[snd\] ([\w.]+) (\d+) (.*)", t)]
ev = [e for e in ev if "onEventLaunchError" not in e[2] and not (e[1] in ("playTabLeft", "playTabRight") and "onTriggered@theme.qml" in e[2])]
acts = []
for m in re.finditer(r"^\d\d:\d\d:\d\d (\d+\.\d+) (tap|click|hold|move|mark) ?(.*)$", open(R + "actions.log", errors="replace").read(), re.M):
    acts.append((int(float(m.group(1)) * 1000), m.group(2), m.group(3)))
USER = re.compile(r"^(navAfterHover|on\w*Pressed|onReleased|onTapped|onClicked|onActivated|onWheel|onEntered|onPositionChanged)@")
ins = [a for a in acts if a[1] in ("tap", "click", "hold") or (a[1] == "move" and "hover" in opts)]
bad, counts = 0, ""
for i, k in enumerate(ins):
    # xkeys logs a key after it is released (~40 ms after the press)
    lo = k[0] - 150
    hi = ins[i + 1][0] - 150 if i + 1 < len(ins) else 10 ** 15
    s = [e for e in ev if lo <= e[0] < hi]
    marks = [a[2] for a in acts if a[1] == "mark" and a[0] <= k[0]]
    code = [e for e in s if not USER.match(e[2].split(" || ")[-1])]
    flag = ("MORE THAN ONE " if len(s) > 1 else "") + ("NOT FROM AN INPUT" if code else "")
    if flag: bad += 1
    counts += str(min(len(s), 9))
    if "v" in opts:
        print("%-18s %-11s %d %s" % (marks[-1] if marks else "", (k[1] + " " + k[2])[:11], len(s), flag))
        if flag:
            for e in s: print("        +%5d ms %-12s %s" % (e[0] - k[0], e[1], e[2][:190]))
early = [e for e in ev if ins and e[0] < ins[0][0] - 150]
print("%s: %d inputs, sounds per input %s, failed %d, before the first input %d" % (os.path.basename(R.rstrip("/")), len(ins), counts, bad, len(early)))
sys.exit(1 if bad or early else 0)
