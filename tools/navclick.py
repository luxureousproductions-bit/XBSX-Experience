#!/usr/bin/env python3
"""No sound from a change handler, anywhere in the theme.

A click belongs to a press: it is played where a key, a tap or a hover moves
the selection. A handler that fires when something CHANGES (onCurrentIndexChanged,
onFocusChanged, onModelChanged, Component.onCompleted ...) fires for code too:
data arriving, a list filling in, focus handed back when a panel closes. Those
played a second click (builds 257 and 258).

    python3 tools/navclick.py            (exit 1 when one is found)
    python3 tools/navclick.py <dir>      (another checkout)

Allowed, with the reason:
  Global/DiscPicker.qml onCurrentIndexChanged: the list moves by its own
  Up / Down keys only (nothing else changes the row while it is open), so
  this is the one place those presses can click.

Counting the sounds a press really plays needs the theme running:
tools/harness/clickrun.sh.
"""
import os, re, subprocess, sys
ROOT = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALLOW = {("Global/DiscPicker.qml", "onCurrentIndexChanged")}
SOUND = re.compile(r"\bplay(Nav|Accept|Back|Toggle|TabLeft|TabRight)\(\)|\bsfx\w+\.play\(\)")
HEAD = re.compile(r"\b(on[A-Z]\w*Changed|Component\.onCompleted)\s*:")
files = [f for f in subprocess.check_output(["git", "-C", ROOT, "ls-files", "*.qml"]).decode().split() if not f.startswith(("tools/", "extras/"))]
bad = 0
for f in files:
    lines = open(os.path.join(ROOT, f), encoding="utf-8").read().split("\n")
    for i, raw in enumerate(lines):
        l = re.sub(r"//.*", "", raw)
        for m in HEAD.finditer(l):
            # the handler: the rest of this line, and its block when it opens one
            body = l[m.end():]
            if body.lstrip().startswith("{"):
                depth, j = body.count("{") - body.count("}"), i
                while depth > 0 and j + 1 < len(lines):
                    j += 1; nxt = re.sub(r"//.*", "", lines[j]); body += "\n" + nxt; depth += nxt.count("{") - nxt.count("}")
            else:
                body = re.split(r";\s*(?:Keys\.)?on[A-Z]\w*\s*:", body)[0]     # (another handler on the same line)
            if SOUND.search(body) and (f, m.group(1)) not in ALLOW:
                bad += 1; print("%s:%d: a sound from %s: %s" % (f, i + 1, m.group(1), raw.strip()[:100]))
print("navclick: %d found in %d files" % (bad, len(files)))
sys.exit(1 if bad else 0)
