#!/usr/bin/env python3
"""What a tap did to Full library, from a clickrun.sh run (build 259).

    python3 -I statecheck.py <results dir> <tour file>

The harness copy of AllGamesMenu.qml logs "[lib] <ms> <what>=<value>" when
its sort menu opens or closes (sortOpen), the sort order changes (sort), the
rail page changes (railPage) or the filter panel opens (filterOpen). A tour
says what the inputs under a mark must have done:

    # after tapSortBox: want sortOpen=true; not sort=, sortOpen=false

"want": each of these was logged under that mark. "not": nothing logged
under that mark starts with any of these. Exit 1 when one is wrong.
"""
import sys, re, os
R = sys.argv[1].rstrip("/") + "/"
t = re.sub(r"\x1b\[[0-9;]*m", "", open(R + "run.out", errors="replace").read())
lib = [(int(m.group(1)), m.group(2).strip()) for m in re.finditer(r"\[lib\] (\d+) (\S+)", t)]
marks = [(int(float(m.group(1)) * 1000), m.group(2).strip()) for m in re.finditer(r"^\d\d:\d\d:\d\d (\d+\.\d+) mark (.*)$", open(R + "actions.log", errors="replace").read(), re.M)]
bad = 0
for line in open(sys.argv[2]):
    m = re.match(r"# after (\w+):(.*)", line)
    if not m: continue
    name, rule = m.group(1), m.group(2)
    at = [i for i, k in enumerate(marks) if k[1] == name]
    if not at: print("  %-22s FAILED: no such mark in the run" % name); bad += 1; continue
    lo = marks[at[0]][0]; hi = marks[at[0] + 1][0] if at[0] + 1 < len(marks) else 10 ** 15
    got = [v for ts, v in lib if lo <= ts < hi]
    want = re.search(r"want ([^;]*)", rule); nots = re.search(r"not ([^;]*)", rule)
    want = [w.strip() for w in want.group(1).split(",") if w.strip()] if want else []
    nots = [w.strip() for w in nots.group(1).split(",") if w.strip()] if nots else []
    miss = [w for w in want if w not in got]
    extra = [g for g in got if any(g.startswith(n) for n in nots)]
    ok = not miss and not extra
    if not ok: bad += 1
    print("  %-22s %s  did: %s%s%s" % (name, "ok    " if ok else "FAILED", ", ".join(got) or "nothing",
          ("   missing: " + ", ".join(miss)) if miss else "", ("   must not: " + ", ".join(extra)) if extra else ""))
print("%s: state checks failed %d" % (os.path.basename(R.rstrip("/")), bad))
sys.exit(1 if bad else 0)
