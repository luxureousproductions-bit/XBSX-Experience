#!/usr/bin/env python3
"""
make_sysbadges.py - build small "system badges" for the Full library tiles.

Every badge is built FROM assets/images/logospng/<shortname>.png: the logo is
alpha-trimmed, optionally cropped to its emblem (crop boxes below are fractions
of the trimmed logo's bounding box, decided by eye), scaled and composited on a
solid rounded plate. The only things drawn by this script are the plate, a
faint top highlight and, for a few systems, a plain-text label.

Output: assets/images/sysbadge/<shortname>.png, rendered at 2x:
    COMPACT  100 x 80   (aspect 1.25)   emblem-style marks
    WIDE     192 x 80   (aspect 2.4)    wordmarks
Corner radius 12 px at that scale, transparent outside the plate.
Marks are never clipped: they are scaled to fit inside a 10% padding box and
optically centred on their alpha bounding box; an audit at the end prints any
badge whose mark touches the padding.

Plate colour: 'auto' samples the dominant saturated hue of the (cropped) mark
and darkens it so the mark stays legible; marks that are mostly white/grey get
a dark neutral plate, marks that are themselves dark get a light plate.
'dark' / 'light' force the neutral plates, a '#rrggbb' string forces a colour.

Pillow only.  Deterministic.  Run from anywhere:  python3 tools/make_sysbadges.py
"""
import os, sys, colorsys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'assets', 'images', 'logospng')
OUT = os.path.join(ROOT, 'assets', 'images', 'sysbadge')

SCALE = 2
H = 40 * SCALE
SIZES = {'compact': (50 * SCALE, H), 'wide': (96 * SCALE, H)}
RADIUS = 6 * SCALE
PAD = 4 * SCALE            # inner padding around the mark (10% of plate height, every side)
FILL = {'compact': 0.70, 'wide': 0.60}   # target mark height as a fraction of plate height
LABEL_PX = 8 * SCALE
DARK = (0x2a, 0x2a, 0x2a)
LIGHT = (0xe8, 0xe8, 0xe8)

FONT_CANDIDATES = [
    os.path.join(ROOT, 'tools', 'SegoeProDisplay-Bold.ttf'),
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
]

# shortname: (shape, crop, color, label)
#   shape : 'compact' | 'wide'
#   crop  : 'full' or (x0, y0, x1, y1) as fractions of the alpha-trimmed logo
#   color : 'auto' | 'dark' | 'light' | '#rrggbb'
#   label : optional plain-text caption drawn under the mark (compact) or
#           beside/below it (wide); None for no label
MAP = {
    '3do':               ('wide',    'full',                 'dark',  None),
    '3ds':               ('wide',    (0.565, 0.0, 1.0, 1.0), 'dark',  None),
    'adam':              ('wide',    'full',                 'auto',  None),
    'amiga':             ('wide',    'full',                 'dark',  None),
    'amstradcpc':        ('wide',    'full',                 'light', None),
    'android':           ('compact', (0.80, 0.0, 1.0, 1.0),  'auto',  None),
    'androidapps':       ('compact', (0.80, 0.0, 1.0, 1.0),  'auto',  'APPS'),
    'androidgames':      ('wide',    'full',                 'dark',  None),
    'apple2':            ('compact', (0.0, 0.0, 0.15, 1.0),  'dark',  None),
    'arcade':            ('wide',    'full',                 'auto',  None),
    'atari2600':         ('compact', (0.0, 0.0, 0.19, 1.0),  'auto',  '2600'),
    'atari5200':         ('compact', (0.0, 0.0, 0.19, 1.0),  'auto',  '5200'),
    'atari7800':         ('compact', (0.0, 0.0, 0.22, 1.0),  'auto',  '7800'),
    'atari800':          ('wide',    'full',                 'light', None),
    'atarijaguar':       ('wide',    'full',                 'auto',  None),
    'atarijaguarcd':     ('wide',    'full',                 'auto',  None),
    'atarilynx':         ('wide',    'full',                 'dark',  None),
    'atarist':           ('wide',    'full',                 'auto',  None),
    'atarixe':           ('wide',    'full',                 'auto',  None),
    'atomiswave':        ('compact', (0.0, 0.0, 0.16, 1.0),  'auto',  'ATOMISWAVE'),
    'c64':               ('wide',    (0.66, 0.0, 1.0, 1.0),  'dark',  None),
    'cave':              ('compact', (0.0, 0.0, 0.17, 1.0),  'dark',  None),
    'cave-alt':          ('compact', 'full',                 'dark',  None),
    'coco':              ('wide',    'full',                 'dark',  None),
    'colecovision':      ('wide',    'full',                 'dark',  None),
    'cps':               ('wide',    'full',                 'auto',  None),
    'cps1':              ('wide',    'full',                 'auto',  None),
    'cps1-alt':          ('wide',    'full',                 'dark',  None),
    'cps2':              ('wide',    'full',                 'auto',  None),
    'cps2-alt':          ('wide',    'full',                 'dark',  None),
    'cps3':              ('wide',    'full',                 'auto',  None),
    'cps3-alt':          ('wide',    'full',                 'dark',  None),
    'daphne':            ('wide',    'full',                 'auto',  None),
    'dragon32':          ('wide',    'full',                 'dark',  None),
    'dreamcast':         ('compact', (0.0, 0.0, 0.17, 1.0),  'auto',  None),
    'dreamcast2':        ('compact', (0.0, 0.0, 0.17, 1.0),  'auto',  None),
    'epic':              ('compact', 'full',                 'dark',  None),
    'fba':               ('compact', (0.0, 0.0, 0.53, 1.0),  'auto',  'FBA'),
    'fbneo':             ('compact', (0.0, 0.0, 0.53, 1.0),  'auto',  'NEO'),
    'fds':               ('wide',    'full',                 'dark',  None),
    'futurepinball':     ('wide',    'full',                 'dark',  None),
    'gamate':            ('wide',    'full',                 'auto',  None),
    'gameandwatch':      ('compact', 'full',                 'auto',  None),
    'gamecom':           ('wide',    'full',                 'light', None),
    'gamegear':          ('compact', (0.0, 0.0, 0.22, 1.0),  'dark',  'GAME GEAR'),
    'gb':                ('wide',    'full',                 'auto',  None),
    'gba':               ('wide',    'full',                 'auto',  None),
    'gbc':               ('wide',    'full',                 'auto',  None),
    'gc':                ('compact', (0.0, 0.0, 0.20, 1.0),  'auto',  None),
    'gc-alt':            ('compact', (0.0, 0.0, 0.21, 1.0),  'auto',  None),
    'genesis':           ('wide',    'full',                 'auto',  None),
    'gmaster':           ('wide',    'full',                 'auto',  None),
    'gog':               ('compact', 'full',                 'dark',  None),
    'intellivision':     ('wide',    'full',                 'dark',  None),
    'kodi':              ('wide',    'full',                 'auto',  None),
    'love':              ('wide',    'full',                 'auto',  None),
    'macintosh':         ('wide',    'full',                 'light', None),
    'mame':              ('wide',    'full',                 'auto',  None),
    'mastersystem':      ('wide',    'full',                 'auto',  None),
    'megadrive':         ('wide',    'full',                 'dark',  None),
    'megadrivejp':       ('compact', (0.0, 0.0, 1.0, 0.76),  'dark',  None),
    'model2':            ('wide',    'full',                 'dark',  None),
    'model3':            ('wide',    'full',                 'auto',  None),
    'msx':               ('wide',    (0.0, 0.0, 1.0, 0.62),  'dark',  None),
    'msx1':              ('wide',    'full',                 'dark',  None),
    'msx2':              ('wide',    'full',                 'dark',  None),
    'n64':               ('compact', (0.0, 0.0, 0.23, 1.0),  'dark',  None),
    'n64dd':             ('wide',    'full',                 'dark',  None),
    'nds':               ('wide',    (0.58, 0.0, 1.0, 1.0),  'dark',  None),
    'nec turbografx-cd': ('wide',    'full',                 'light', None),
    'neogeo':            ('compact', (0.0, 0.0, 0.29, 1.0),  'auto',  None),
    'neogeocd':          ('wide',    'full',                 'light', None),
    'nes':               ('wide',    (0.0, 0.0, 1.0, 0.60),  'auto',  None),
    'ngp':               ('wide',    'full',                 'dark',  None),
    'ngpc':              ('wide',    'full',                 'dark',  None),
    'odyssey2':          ('wide',    'full',                 'auto',  None),
    'pc':                ('wide',    'full',                 'auto',  None),
    'pc-fx':             ('wide',    'full',                 'dark',  None),
    'pc98':              ('wide',    'full',                 'dark',  None),
    'pc98-alt':          ('wide',    'full',                 'light', None),
    'pcapps':            ('wide',    'full',                 'dark',  None),
    'pcengine':          ('wide',    'full',                 'auto',  None),
    'pcenginecd':        ('wide',    (0.30, 0.0, 1.0, 1.0),  'light', None),
    'pegasus':           ('compact', 'full',                 'dark',  None),
    'pico8':             ('wide',    'full',                 'dark',  None),
    'ports':             ('wide',    'full',                 'auto',  None),
    'ps2':               ('wide',    (0.0, 0.0, 1.0, 0.60),  'light', None),
    'ps3':               ('wide',    (0.0, 0.0, 1.0, 0.62),  'light', None),
    'ps4':               ('wide',    'full',                 'light', None),
    'psp':               ('wide',    (0.0, 0.0, 1.0, 0.58),  'dark',  None),
    'psvita':            ('wide',    'full',                 'dark',  None),
    'psx':               ('compact', (0.0, 0.0, 0.22, 1.0),  'dark',  None),
    'residualvm':        ('wide',    'full',                 'auto',  None),
    'retropie':          ('compact', (0.0, 0.0, 0.20, 1.0),  'dark',  None),
    'saturn':            ('compact', (0.0, 0.0, 0.17, 1.0),  'auto',  None),
    'saturn2':           ('compact', (0.0, 0.0, 0.18, 1.0),  'auto',  None),
    'saturnjp':          ('compact', (0.0, 0.0, 0.22, 1.0),  'auto',  None),
    'scummvm':           ('wide',    'full',                 'auto',  None),
    'scummvm-alt':       ('wide',    'full',                 'dark',  None),
    'sega32x':           ('wide',    'full',                 'auto',  None),
    'sega32xalt':        ('wide',    'full',                 'auto',  None),
    'segacd':            ('wide',    'full',                 'dark',  None),
    'sfc':               ('compact', (0.0, 0.0, 0.17, 1.0),  'dark',  'SFC'),
    'sg-1000':           ('wide',    'full',                 'auto',  None),
    'sg1000':            ('wide',    'full',                 'auto',  None),
    'sgb':               ('wide',    'full',                 'auto',  None),
    'snes':              ('compact', (0.0, 0.0, 0.20, 1.0),  'dark',  'SNES'),
    'snesna':            ('wide',    'full',                 'auto',  None),
    'steam':             ('wide',    'full',                 'light', None),
    'supergrafx':        ('wide',    'full',                 'auto',  None),
    'switch':            ('compact', (0.0, 0.0, 0.18, 1.0),  'auto',  None),
    'switch-alt':        ('compact', (0.0, 0.0, 1.0, 0.72),  'dark',  None),
    'switch-alt2':       ('compact', (0.0, 0.0, 1.0, 0.72),  'dark',  None),
    'tg16':              ('compact', (0.84, 0.0, 1.0, 1.0),  'auto',  None),
    'turbografx16':      ('compact', (0.84, 0.0, 1.0, 1.0),  'auto',  None),
    'turbografx16_1':    ('compact', (0.84, 0.0, 1.0, 1.0),  'light', None),
    'turbografxcd':      ('compact', (0.86, 0.0, 1.0, 1.0),  'dark',  None),
    'vectrex':           ('wide',    'full',                 'auto',  None),
    'videopac':          ('wide',    'full',                 'dark',  None),
    'virtualboy':        ('wide',    'full',                 'auto',  None),
    'vita':              ('wide',    'full',                 'dark',  None),
    'wii':               ('wide',    (0.0, 0.0, 0.92, 1.0),  'dark',  None),
    'wiiu':              ('wide',    'full',                 'dark',  None),
    'wiiware':           ('wide',    'full',                 'dark',  None),
    'windows':           ('compact', (0.0, 0.0, 0.22, 1.0),  'dark',  None),
    'windows3x':         ('wide',    'full',                 'light', None),
    'windows9x':         ('wide',    'full',                 'light', None),
    'wonderswan':        ('wide',    'full',                 'light', None),
    'wonderswancolor':   ('wide',    'full',                 'light', None),
    'x68000':            ('wide',    'full',                 'auto',  None),
    'xbox':              ('wide',    'full',                 'auto',  None),
    'xbox2':             ('compact', (0.0, 0.0, 0.30, 1.0),  'auto',  None),
    'xbox360':           ('wide',    'full',                 'auto',  None),
    'xboxone':           ('compact', (0.0, 0.0, 0.31, 1.0),  'dark',  None),
    'zmachine':          ('wide',    'full',                 'light', None),
    'zxspectrum':        ('wide',    'full',                 'light', None),
}
DEFAULT = ('wide', 'full', 'auto', None)


def load_font(px):
    for p in FONT_CANDIDATES:
        if os.path.exists(p):
            return ImageFont.truetype(p, px)
    return ImageFont.load_default()


def trim(im):
    bb = im.split()[3].getbbox()
    return im.crop(bb) if bb else im


def crop_frac(im, box):
    if box == 'full':
        return im
    x0, y0, x1, y1 = box
    w, h = im.size
    c = im.crop((int(x0 * w), int(y0 * h), int(x1 * w), int(y1 * h)))
    return trim(c)


def opaque_pixels(im):
    small = im.copy()
    small.thumbnail((160, 160))
    return [p[:3] for p in small.getdata() if p[3] > 200]


def luma(rgb):
    return (0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]) / 255


def mark_stats(im):
    """Return (mean HLS lightness, mean luma, dominant saturated colour or None)."""
    opaque = opaque_pixels(im)
    if not opaque:
        return 0.5, 0.5, None
    hues = {}
    lsum = 0.0
    ysum = 0.0
    sat_n = 0
    for r, g, b in opaque:
        h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        lsum += l
        ysum += luma((r, g, b))
        if s > 0.35 and 0.12 < l < 0.92:
            sat_n += 1
            k = int(h * 24) % 24
            acc = hues.setdefault(k, [0, 0, 0, 0])
            acc[0] += r; acc[1] += g; acc[2] += b; acc[3] += 1
    n = len(opaque)
    mean_l, mean_y = lsum / n, ysum / n
    if sat_n < 0.08 * n:
        return mean_l, mean_y, None
    k = max(hues, key=lambda k: hues[k][3])
    acc = hues[k]
    dom = (acc[0] / acc[3], acc[1] / acc[3], acc[2] / acc[3])
    return mean_l, mean_y, dom


def plate_colour(spec, mark):
    """Return (rgb, forced) - forced marks a plate the mapping chose explicitly."""
    if spec == 'dark':
        return DARK, True
    if spec == 'light':
        return LIGHT, True
    if isinstance(spec, str) and spec.startswith('#'):
        return tuple(int(spec[i:i + 2], 16) for i in (1, 3, 5)), True
    mean_l, mean_y, dom = mark_stats(mark)
    if mean_l < 0.40:
        return LIGHT, False               # dark mark -> light plate
    if dom is None:
        return DARK, False                # white/grey mark -> neutral
    h, l, s = colorsys.rgb_to_hls(dom[0] / 255, dom[1] / 255, dom[2] / 255)
    # mid-lightness (red/blue) marks need a near-black tint to stay crisp
    target_l = 0.14 if mean_l < 0.58 else 0.28
    s = min(s, 0.62)
    r, g, b = colorsys.hls_to_rgb(h, target_l, s)
    return (int(r * 255), int(g * 255), int(b * 255)), False


def outline(mark, colour):
    """1px outline of `colour` around the mark's alpha (the only new drawing)."""
    a = mark.split()[3].filter(ImageFilter.MaxFilter(3))
    ring = Image.new('RGBA', mark.size, colour + (0,))
    ring.putalpha(a)
    return Image.alpha_composite(ring, mark)


def fit(im, box_w, box_h):
    sc = min(box_w / im.width, box_h / im.height)
    w = max(1, round(im.width * sc))
    h = max(1, round(im.height * sc))
    return im.resize((w, h), Image.LANCZOS)


def draw_plate(size, colour):
    w, h = size
    plate = Image.new('RGBA', size, (0, 0, 0, 0))
    d = ImageDraw.Draw(plate)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=RADIUS, fill=colour + (255,))
    # subtle top highlight, clipped to the rounded plate
    hl = Image.new('RGBA', size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    for y in range(h // 2):
        a = int(26 * (1 - y / (h / 2)))
        hd.line((0, y, w, y), fill=(255, 255, 255, a))
    hl.putalpha(Image.composite(hl.split()[3], Image.new('L', size, 0), plate.split()[3]))
    return Image.alpha_composite(plate, hl)


def paste_centred(badge, im, cx, cy):
    """Composite `im` so its alpha bbox centre lands on (cx, cy)."""
    bb = im.split()[3].getbbox() or (0, 0, im.width, im.height)
    bx = (bb[0] + bb[2]) / 2
    by = (bb[1] + bb[3]) / 2
    badge.alpha_composite(im, (round(cx - bx), round(cy - by)))


def build(short, spec):
    shape, crop, colour, label = spec
    W, Hh = SIZES[shape]
    logo = Image.open(os.path.join(SRC, short + '.png')).convert('RGBA')
    mark = crop_frac(trim(logo), crop)
    colour, forced = plate_colour(colour, mark)

    # contrast check: mark luma vs plate luma
    _, mark_y, _ = mark_stats(mark)
    diff = abs(mark_y - luma(colour))
    if diff < 0.22:
        if not forced:
            colour = LIGHT if luma(colour) < 0.5 else DARK
            diff = abs(mark_y - luma(colour))
        if diff < 0.22:
            mark = outline(mark, (255, 255, 255) if luma(colour) < 0.5 else (0, 0, 0))

    badge = draw_plate((W, Hh), colour)
    light_plate = luma(colour) > 0.5
    text_col = (0x1e, 0x1e, 0x1e, 255) if light_plate else (255, 255, 255, 255)

    inner_w, inner_h = W - 2 * PAD, Hh - 2 * PAD
    target_h = round(Hh * FILL[shape])
    if label:
        px = LABEL_PX
        font = load_font(px)
        tb = font.getbbox(label)
        while tb[2] - tb[0] > inner_w and px > 5 * SCALE:   # auto-fit long labels
            px -= 1
            font = load_font(px)
            tb = font.getbbox(label)
        tw, th = tb[2] - tb[0], tb[3] - tb[1]
        gap = 2 * SCALE
        m = fit(mark, inner_w, inner_h - th - gap)
        block = m.height + gap + th
        top = PAD + (inner_h - block) // 2
        paste_centred(badge, m, W / 2, top + m.height / 2)
        d = ImageDraw.Draw(badge)
        d.text(((W - tw) // 2 - tb[0], top + m.height + gap - tb[1]), label, font=font, fill=text_col)
    else:
        m = fit(mark, inner_w, min(inner_h, target_h))
        paste_centred(badge, m, W / 2, Hh / 2)
    return badge, colour


def audit(badge, plate_rgb):
    """Return True if any non-plate pixel sits inside the padding band."""
    W, Hh = badge.size
    # everything that is not the flat plate colour (or its highlight) is "mark"
    px = badge.load()
    for y in range(Hh):
        for x in range(W):
            inside = PAD <= x < W - PAD and PAD <= y < Hh - PAD
            if inside:
                continue
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            # plate pixel = plate colour lightened by at most the highlight
            if abs(r - plate_rgb[0]) > 30 or abs(g - plate_rgb[1]) > 30 or abs(b - plate_rgb[2]) > 30:
                return True
    return False


def main():
    os.makedirs(OUT, exist_ok=True)
    names = sorted(f[:-4] for f in os.listdir(SRC) if f.lower().endswith('.png'))
    bad = []
    for n in names:
        spec = MAP.get(n, DEFAULT)
        try:
            badge, plate = build(n, spec)
            badge.save(os.path.join(OUT, n + '.png'), optimize=True)
            if audit(badge, plate):
                bad.append(n)
        except Exception as e:  # keep going, report
            print('FAILED', n, e, file=sys.stderr)
    missing = [n for n in names if n not in MAP]
    if missing:
        print('no mapping (used default):', ', '.join(missing))
    if bad:
        print('PADDING VIOLATION:', ', '.join(bad))
    print('wrote', len(names), 'badges to', OUT)


if __name__ == '__main__':
    main()
