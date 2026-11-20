#!/usr/bin/env python3
"""Social and Gaming (Achievements page): no navigation click from a list's
currentIndex. Code moves currentIndex too (data arriving, a restore), which
played a second click on the first visit (fixed in build 257). The click
belongs where a key or a tap moves the row.

    python3 tools/navclick.py        (exit 1 when the pattern is back)
"""
import os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILES = ["RetroAchievements/RASocialTab.qml", "RetroAchievements/RAGamingTab.qml"]
bad = 0
for f in FILES:
    lines = open(os.path.join(ROOT, f), encoding="utf-8").read().split("\n")
    for i, l in enumerate(lines):
        if not re.search(r"\bon(CurrentIndex|Model|Count)Changed\s*:", l): continue
        # the handler: this line, and its block when it opens one
        body, depth, j = l, l.count("{") - l.count("}"), i
        while depth > 0 and j + 1 < len(lines):
            j += 1; body += "\n" + lines[j]; depth += lines[j].count("{") - lines[j].count("}")
        if "playNav" in body:
            bad += 1; print("%s:%d: playNav() from a change handler: %s" % (f, i + 1, l.strip()[:90]))
print("navclick: %d found in %d files" % (bad, len(FILES)))
sys.exit(1 if bad else 0)
