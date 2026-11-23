import sys
import numpy as np
from PIL import Image as I, ImageDraw as D, ImageFont as F
SRC, FONT, OL, OB = sys.argv[1:5]
S = 4
L = I.LANCZOS
def digit(h):
    f = F.truetype(FONT, 400 * S)
    f.set_variation_by_axes([700])
    im = I.new('L', (1600, 2400), 0)
    D.Draw(im).text((80, 80), '2', font=f, fill=255)
    im = im.crop(im.getbbox())
    m = im.resize((max(1, round(im.width * h / im.height)), h), L)
    o = I.new('RGBA', m.size, (255, 255, 255, 0))
    o.putalpha(m)
    return o
def bb(im):
    return im.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox()
logo = I.open(SRC).convert('RGBA')
W, H = logo.size
cols = (np.asarray(logo)[..., 3] > 40).any(0)
gaps, s = [], None
for i, c in enumerate(cols):
    if not c and s is None:
        s = i
    if c and s is not None:
        gaps.append((s, i)); s = None
g0 = max([g for g in gaps if g[0] < W // 3], key=lambda g: g[1] - g[0])
mark = logo.crop(bb(logo))
mh = mark.height
two = digit(mh)
G = g0[1] - g0[0]
c = I.new('RGBA', (mark.width + G + two.width, mh), (0, 0, 0, 0))
c.alpha_composite(mark, (0, 0))
c.alpha_composite(two, (mark.width + G, 0))
k = min(W / c.width, H / c.height, 1.0)
cw, ch = round(c.width * k), round(c.height * k)
c = c.resize((cw, ch), L)
o = I.new('RGBA', (W, H), (0, 0, 0, 0))
o.alpha_composite(c, ((W - cw) // 2, (H - ch) // 2))
o.save(OL, optimize=True)
BW, BH = 200, 160
box = (0, 0, BW * S - 1, BH * S - 1)
p = I.new('RGBA', (BW * S, BH * S), (0, 0, 0, 0))
D.Draw(p).rounded_rectangle(box, 22 * S, fill=(0, 0, 0, 255))
e = I.new('RGBA', p.size, (0, 0, 0, 0))
D.Draw(e).rounded_rectangle(box, 22 * S, outline=(255, 255, 255, 36), width=3 * S)
p.alpha_composite(e)
p = p.resize((BW, BH), L)
icon = logo.crop((0, 0, g0[0], H))
icon = icon.crop(bb(icon))
ia = icon.getchannel('A')
def bm(h):
    iw = round(icon.width * h / icon.height)
    ic = I.new('RGBA', (iw, h), (255, 255, 255, 0))
    ic.putalpha(ia.resize((iw, h), L))
    t = digit(h)
    g = max(2, round(0.2 * h))
    m = I.new('RGBA', (iw + g + t.width, h), (0, 0, 0, 0))
    m.alpha_composite(ic, (0, 0)); m.alpha_composite(t, (iw + g, 0))
    return m
h = round(BH * 0.64)
m = bm(h)
while m.width > BW - 48:
    h -= 1
    m = bm(h)
p.alpha_composite(m, ((BW - m.width) // 2, (BH - m.height) // 2))
p.save(OB, optimize=True)
