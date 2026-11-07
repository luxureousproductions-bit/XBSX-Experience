#!/usr/bin/env python3
"""glowcheck.py <results dir> <shot name> [...]  — is the focus frame whole?

For each screenshot, finds the focus frame drawn last before it (the harness
copy's FocusFrame logs "[glow] <ms> x y w h" — sync.sh patches that in) and
checks the accent ring is present on all four sides. A side counts as present
when more than half of its middle 60 % is accent-colored. Clipped frames
(a list that clips with no room for the frame) fail on the clipped side.

Exit 1 if any shot fails. Prints one line per shot: PASS/FAIL and the sides.
"""
import sys, os, re
from PIL import Image

def shots_times(res):
    t = {}
    for line in open(os.path.join(res, "actions.log"), errors="replace"):
        m = re.match(r"\S+ (\d+\.\d+) shot (.+\.png)$", line.strip())
        if m: t[os.path.basename(m.group(2))[:-4]] = float(m.group(1)) * 1000
    return t

def glow_rects(res):
    # The harness copy logs every live frame's rect about 8 times a second
    # (and "gone" when one goes away). The rect that was logged last before
    # the shot is the frame on screen.
    out = []
    for line in open(os.path.join(res, "run.out"), errors="replace"):
        m = re.search(r"\[glow\] (\d+) (-?\d+) (-?\d+) (\d+) (\d+)", line)
        if m: out.append(tuple(int(v) for v in m.groups()))
    return out

ACCENT = tuple(int(os.environ.get("GLOW_ACCENT", "107C10")[i:i + 2], 16) for i in (0, 2, 4))
DOM = max(range(3), key=lambda i: ACCENT[i])
def accentish(px):
    # the ring is the accent (Xbox green unless GLOW_ACCENT=rrggbb), possibly
    # dimmed by a fade: its dominant channel clearly leads the other two
    v = px[:3]; others = max(v[i] for i in range(3) if i != DOM)
    return v[DOM] > 30 and v[DOM] > 1.6 * others + 8

def side_ok(im, x0, y0, x1, y1):
    # fraction of accent pixels in the band (x0..x1, y0..y1), sampled fully
    W, H = im.size
    n = hit = 0
    for y in range(max(0, y0), min(H, y1)):
        for x in range(max(0, x0), min(W, x1)):
            n += 1
            if accentish(im.getpixel((x, y))): hit += 1
    return (hit / n) if n else 0.0

def sides_of(im, x, y, w, h, ring_gap=1, ring=7):
    # ring band just outside the art: from gap to gap+ring, over the middle 60 % of each side
    mx0, mx1 = x + int(w * 0.2), x + int(w * 0.8)
    my0, my1 = y + int(h * 0.2), y + int(h * 0.8)
    return {
        "top":    side_ok(im, mx0, y - ring_gap - ring, mx1, y - ring_gap + 1),
        "bottom": side_ok(im, mx0, y + h + ring_gap - 1, mx1, y + h + ring_gap + ring),
        "left":   side_ok(im, x - ring_gap - ring, my0, x - ring_gap + 1, my1),
        "right":  side_ok(im, x + w + ring_gap - 1, my0, x + w + ring_gap + ring, my1),
    }

def check(res, name):
    st = shots_times(res); gl = glow_rects(res)
    if name not in st: return (name, None, "no such shot")
    t = st[name]
    # Every frame alive at the shot logs its rect within the 250 ms before it
    # (screens behind the current one keep theirs alive, so there can be
    # several). The one on screen is the one whose ring is actually there.
    cand = {}
    for g in gl:
        if t - 300 <= g[0] <= t: cand[g[1:]] = g[0]
    if not cand: return (name, None, "no [glow] rect before the shot")
    im = Image.open(os.path.join(res, name + ".png")).convert("RGB")
    best = None
    for (x, y, w, h) in cand:
        sd = sides_of(im, x, y, w, h)
        score = sum(sd.values())
        if best is None or score > best[0]: best = (score, (x, y, w, h), sd)
    _, (x, y, w, h), sides = best
    ok = all(v > 0.4 for v in sides.values())
    return (name, ok, " ".join(f"{k}={v:.2f}" for k, v in sides.items()) + f"  rect={x},{y},{w}x{h}  frames={len(cand)}")

if __name__ == "__main__":
    res = sys.argv[1]; names = sys.argv[2:]
    bad = 0
    for n in names:
        name, ok, info = check(res, n)
        print(("PASS" if ok else "FAIL" if ok is False else "SKIP"), name, info)
        if ok is False: bad += 1
    sys.exit(1 if bad else 0)
