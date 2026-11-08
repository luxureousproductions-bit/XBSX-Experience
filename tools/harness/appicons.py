#!/usr/bin/env python3
"""Fake Android app icons for the androidrun fixture (testenv/androidfake).

Real icons come from Pegasus' Android import (the launcher icon of each
package) or from your own metadata. These stand-ins cover the shapes those
icons come in: adaptive icons masked to a circle or a squircle, full-bleed
square icons, legacy icons on a transparent background, a busy/illustrated
background, and one banner (Android TV style) for the wide treatment. Plain
shapes, no brand marks. Idempotent: adds `assets.boxfront:` (and a banner)
to the fixture's metadata only once.
Usage: appicons.py <androidfake dir>"""
import sys, os, re, random
from PIL import Image, ImageDraw, ImageFilter

AF = sys.argv[1]
MEDIA = os.path.join(AF, "media")
os.makedirs(MEDIA, exist_ok=True)
S = 192

def mask(img, shape):
    if shape == "full": return img
    m = Image.new("L", (S, S), 0); d = ImageDraw.Draw(m)
    if shape == "circle": d.ellipse((0, 0, S - 1, S - 1), fill=255)
    elif shape == "squircle": d.rounded_rectangle((0, 0, S - 1, S - 1), radius=int(S * 0.3), fill=255)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0)); out.paste(img, (0, 0), m); return out

def bg(c):
    return Image.new("RGBA", (S, S), c)

def grad(c1, c2):
    im = Image.new("RGBA", (S, S)); d = ImageDraw.Draw(im)
    for y in range(S):
        t = y / (S - 1); d.line([(0, y), (S, y)], fill=tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)) + (255,))
    return im

# Some real icons are big bitmaps (a 1024 or 2048 px launcher PNG), and the
# Android import hands them over at full size: these stand-ins are scaled up
# so the decode cost shows in the harness.
BIG = {"org.ppsspp.ppsspp": 1024, "com.chucklefish.stardewvalley": 2048, "com.mojang.minecraftpe": 1024, "com.retroarch": 512}

def icon(pkg, shape, base, draw):
    im = base; d = ImageDraw.Draw(im); draw(d)
    out = mask(im, shape)
    if pkg in BIG: out = out.resize((BIG[pkg], BIG[pkg]), Image.BICUBIC)
    out.save(os.path.join(MEDIA, pkg + ".png"))

c = S // 2
icons = {
 "com.retroarch": ("circle", bg((27, 31, 59, 255)), lambda d: (d.rounded_rectangle((44, 70, 148, 122), 26, fill="white"), d.ellipse((60, 84, 78, 102), fill=(27, 31, 59)), d.ellipse((116, 84, 134, 102), fill=(27, 31, 59)))),
 # A green squircle with a white glyph (Better xCloud-like).
 "com.dsemu.drastic": ("squircle", bg((40, 160, 40, 255)), lambda d: (d.rectangle((70, 50, 92, 142), fill="white"), d.rectangle((104, 50, 126, 142), fill="white"), d.polygon([(92, 90), (104, 80), (104, 100), (92, 110)], fill=(220, 240, 220)))),
 "org.ppsspp.ppsspp": ("legacy", Image.new("RGBA", (S, S), (0, 0, 0, 0)), lambda d: (d.rounded_rectangle((26, 60, 166, 132), 30, fill=(240, 140, 30, 255)), d.ellipse((50, 82, 74, 106), fill="white"), d.ellipse((118, 82, 142, 106), fill="white"))),
 # Chrome-like: a multicolour circle (three coloured segments round a ring and a blue centre) on a white squircle.
 "com.google.android.youtube": ("squircle", bg((255, 255, 255, 255)), lambda d: (d.pieslice((22, 22, S - 23, S - 23), -90, 30, fill=(219, 50, 54)), d.pieslice((22, 22, S - 23, S - 23), 30, 150, fill=(252, 201, 52)), d.pieslice((22, 22, S - 23, S - 23), 150, 270, fill=(30, 165, 80)), d.ellipse((54, 54, 138, 138), fill="white"), d.ellipse((66, 66, 126, 126), fill=(26, 115, 232)))),
 "com.android.settings": ("circle", bg((60, 66, 82, 255)), lambda d: (d.ellipse((56, 56, 136, 136), outline="white", width=16), d.ellipse((84, 84, 108, 108), fill="white"))),
 # Files-like: a blue squircle with light rays from a corner and a white glyph.
 "com.google.android.documentsui": ("squircle", bg((25, 118, 230, 255)), lambda d: ([d.polygon([(S, 0), (S - 10 - k * 30, S), (S + 10 - k * 30, S)], fill=(120, 180, 250)) for k in range(0, 7, 2)], d.rounded_rectangle((52, 62, 140, 132), 12, fill=(250, 210, 60)), d.ellipse((70, 76, 122, 128), fill="white"))),
 "com.valvesoftware.steamlink": ("squircle", grad((23, 26, 33), (27, 64, 110)), lambda d: (d.ellipse((60, 60, 132, 132), outline="white", width=12), d.ellipse((86, 86, 106, 106), fill="white"))),
 "com.magneticchen.daijishou": ("circle", grad((120, 60, 200), (240, 90, 140)), lambda d: d.regular_polygon((c, c, 46), 6, fill="white")),
 "com.chucklefish.stardewvalley": ("full", grad((90, 170, 230), (70, 150, 60)), lambda d: [(lambda x, y: d.ellipse((x, y, x + 30, y + 20), fill=(random.randint(40, 120), random.randint(120, 200), 40)))(random.randint(0, S), random.randint(90, S)) for _ in range(40)] + [d.rounded_rectangle((60, 40, 132, 100), 12, fill=(250, 220, 120))]),
 "com.mojang.minecraftpe": ("legacy", Image.new("RGBA", (S, S), (0, 0, 0, 0)), lambda d: (d.rectangle((40, 40, 152, 152), fill=(134, 96, 67, 255)), d.rectangle((40, 40, 152, 76), fill=(95, 159, 53, 255)))),
 # Transparent, a white glyph only (some launchers' monochrome icons).
 "com.limelight": ("legacy", Image.new("RGBA", (S, S), (0, 0, 0, 0)), lambda d: (d.ellipse((56, 48, 144, 136), fill="white"), d.ellipse((80, 40, 156, 116), fill=(0, 0, 0, 0)))),
 "com.playdigious.deadcells.mobile": ("squircle", grad((30, 20, 40), (90, 30, 20)), lambda d: d.polygon([(c, 40), (150, 150), (42, 150)], fill=(255, 140, 40))),
}
random.seed(7)
for pkg, (shape, base, draw) in icons.items():
    icon(pkg, shape if shape != "legacy" else "full", base, draw)
# One Android TV style banner (16:9) for the wide treatment.
b = Image.new("RGB", (320, 180), (27, 40, 56)); d = ImageDraw.Draw(b)
d.ellipse((30, 50, 110, 130), outline="white", width=10); d.rectangle((130, 75, 290, 105), fill="white")
b.save(os.path.join(MEDIA, "com.valvesoftware.steamlink_banner.png"))

for sub in ("import", "myapps", "mygames"):
    p = os.path.join(AF, sub, "metadata.pegasus.txt")
    if not os.path.exists(p): continue
    s = open(p).read()
    if "assets.boxfront" in s: continue
    def add(m):
        pkg = m.group(1); out = m.group(0)
        if pkg in icons:
            out += "\nassets.boxfront: ../media/%s.png" % pkg
            if pkg == "com.valvesoftware.steamlink":
                out += "\nassets.banner: ../media/%s_banner.png" % pkg
        return out
    s = re.sub(r"file: android:([\w.]+)", add, s)
    open(p, "w").write(s)
print("icons in", MEDIA)
