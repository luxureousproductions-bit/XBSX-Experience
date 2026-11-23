#!/usr/bin/env python3
# Superseded by tools/make_textbadges.py (build 271): running this would bring back the old logo badges.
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

A mapping may instead name an SVG under assets/images/ (shape 'svg', crop
'<file>.svg'): the theme's own single-colour app-drawer glyphs.  The SVG is
rasterised at high resolution (cairosvg or rsvg-convert when present, else the
small built-in path rasteriser below, which covers the M/L/C/Z-only glyphs the
theme ships) and then treated exactly like a logo on a COMPACT plate.

Pillow only.  Deterministic.  Run from anywhere:  python3 tools/make_sysbadges.py
"""
import os, sys, re, io, shutil, subprocess, colorsys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'assets', 'images', 'logospng')
SVGDIR = os.path.join(ROOT, 'assets', 'images')
OUT = os.path.join(ROOT, 'assets', 'images', 'sysbadge')
SVG_PX = 512               # rasterisation size of an SVG source (square viewBox)

SCALE = 2
H = 40 * SCALE
SIZES = {'compact': (50 * SCALE, H), 'wide': (96 * SCALE, H)}
RADIUS = 6 * SCALE
PAD = 4 * SCALE            # inner padding around the mark (10% of plate height, every side)
FILL = {'compact': 0.72, 'wide': 0.64}   # target mark height as a fraction of plate height
LABEL_PX = 8 * SCALE
SIDE_LABEL_PX = 13 * SCALE # wide plates with an emblem + text label side by side
DARK = (0x2a, 0x2a, 0x2a)
LIGHT = (0xd8, 0xd8, 0xd8)  # dimmed so it does not flare next to dark tiles
LIGHT_EDGE = (0xb8, 0xb8, 0xb8)  # 1px edge that makes the light plate read as a plate
PLATE_SS = 2               # plate is drawn at this supersample and box-filtered down
# Marks are resampled exactly once, from the full-resolution source straight to
# their final size (LANCZOS), then gently sharpened so thin strokes survive the
# theme's own downscale to ~30px.
SHARPEN = dict(radius=1, percent=60, threshold=0)

FONT_CANDIDATES = [
    os.path.join(ROOT, 'tools', 'SegoeProDisplay-Bold.ttf'),
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
]

# shortname: (shape, crop, color, label)
#   shape : 'compact' | 'wide' | 'svg' (compact plate, mark from an SVG)
#   crop  : 'full' or (x0, y0, x1, y1) as fractions of the alpha-trimmed logo;
#           for shape 'svg' the SVG file name under assets/images/
#   color : 'auto' | 'dark' | 'light' | '#rrggbb'
#   label : optional plain-text caption drawn under the mark (compact) or,
#           on a wide plate, beside it in a larger face (emblem left, text
#           right); None for no label
#   source: optional 5th item, another logospng/<name>.png to take the mark from
MAP = {
    '3do':               ('wide',    'full',                 'dark',  None),
    '3ds':               ('wide',    (0.565, 0.0, 1.0, 1.0), 'dark',  None),
    'adam':              ('wide',    'full',                 'auto',  None),
    'amiga':             ('wide',    'full',                 'dark',  None),
    'amstradcpc':        ('wide',    'full',                 'light', None),
    # Android collections use the app drawer's own glyphs, not the robot logo:
    # emulator (RetroArch mark) on the dark neutral, games (controller) on the
    # theme's Xbox green #107c10 darkened to HLS lightness 0.22.
    'android':           ('svg',     'icon_emulator.svg',    'dark',    None),
    'androidapps':       ('svg',     'icon_emulator.svg',    'dark',    None),
    'androidgames':      ('wide',    'full',                 'dark',    None),
    'apple2':            ('compact', (0.0, 0.0, 0.15, 1.0),  'dark',  None),
    'arcade':            ('wide',    'full',                 'auto',  None),
    'atari2600':         ('compact', (0.0, 0.0, 0.19, 1.0),  'auto',  '2600'),
    'atari5200':         ('compact', (0.0, 0.0, 0.19, 1.0),  'auto',  '5200'),
    'atari7800':         ('compact', (0.0, 0.0, 0.22, 1.0),  'auto',  '7800'),
    'atari800':          ('wide',    'full',                 'light', None),
    'atarijaguar':       ('wide',    'full',                 'auto',  None),
    'atarijaguarcd':     ('wide',    'full',                 'auto',  None),
    'atarilynx':         ('wide',    (0.065, 0.0, 1.0, 1.0), 'dark',  None),   # LYNX only, drop the vertical ATARI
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
    'gamegear':          ('wide',    (0.0, 0.0, 0.22, 1.0),  'dark',  'GAME GEAR'),  # three discs + label beside
    'gb':                ('wide',    'full',                 'auto',  None),
    'gba':               ('wide',    'full',                 'auto',  None),
    'gbc':               ('wide',    'full',                 'auto',  None),
    'gc':                ('compact', (0.0, 0.0, 0.20, 1.0),  'auto',  None),
    'gc-alt':            ('compact', (0.0, 0.0, 0.21, 1.0),  'auto',  None),
    'genesis':           ('wide',    (0.0, 0.29, 1.0, 0.79), 'auto',  None),   # GENESIS band only
    'gmaster':           ('wide',    'full',                 'auto',  None),
    'gog':               ('compact', 'full',                 'dark',  None),
    'intellivision':     ('wide',    (0.0, 0.12, 0.97, 0.74), 'dark', None),   # wordmark without the taglines
    'kodi':              ('wide',    'full',                 'auto',  None),
    'love':              ('wide',    'full',                 'auto',  None),
    'macintosh':         ('wide',    'full',                 'light', None),
    'mame':              ('wide',    'full',                 'auto',  None),
    'mastersystem':      ('wide',    (0.0, 0.0, 1.0, 0.92), 'auto',  None),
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
    'pcengine':          ('wide',    'full',                 'light', None),   # thin red strokes need the light plate (dark would add an outline)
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
    'sfc':               ('wide',    (0.0, 0.0, 0.20, 1.0),  'dark',  'SFC', 'snes'),  # same 4-button emblem, taken from snes.png (sfc.png has a baked black box)
    'sg-1000':           ('wide',    'full',                 'auto',  None),
    'sg1000':            ('wide',    'full',                 'auto',  None),
    'sgb':               ('wide',    'full',                 'auto',  None),
    'snes':              ('wide',    (0.0, 0.0, 0.20, 1.0),  'dark',  'SNES'),  # 4-button emblem + label beside
    'snesna':            ('wide',    'full',                 'auto',  None),
    'steam':             ('wide',    'full',                 'light', None),
    'supergrafx':        ('wide',    (0.14, 0.0, 1.0, 1.0),  'auto',  None),   # text only, the tiny glyph is mush at 30px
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
    'wonderswan':        ('wide',    (0.0, 0.0, 0.19, 1.0),  'light', 'WonderSwan'),  # swirl + label beside
    'wonderswancolor':   ('wide',    'full',                 'light', None),
    'x68000':            ('wide',    (0.0, 0.36, 1.0, 1.0),  'auto',  None),   # X68000 band, drop SHARP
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


# ---- SVG sources -----------------------------------------------------------

def _svg_paths(svg_text):
    """Yield (d, fill_rule) for each <path> of a single-colour glyph SVG."""
    vb = re.search(r'viewBox="([^"]+)"', svg_text)
    x0, y0, vw, vh = [float(v) for v in vb.group(1).replace(',', ' ').split()] if vb else (0, 0, 48, 48)
    paths = []
    for tag in re.findall(r'<path\b[^>]*>', svg_text):
        d = re.search(r'\sd="([^"]+)"', tag)
        if not d:
            continue
        rule = re.search(r'fill-rule="([^"]+)"', tag)
        paths.append((d.group(1), rule.group(1) if rule else 'nonzero'))
    return (x0, y0, vw, vh), paths


def _flatten(d, tf, steps=24):
    """Flatten an absolute M/L/C/Z path into a list of closed polygons."""
    toks = re.findall(r'[MLCZmlcz]|-?\d*\.?\d+(?:[eE][-+]?\d+)?', d)
    polys, cur, pen, i = [], [], (0.0, 0.0), 0
    cmd = None
    while i < len(toks):
        t = toks[i]
        if t in 'MLCZmlcz':
            cmd, i = t, i + 1
            if cmd in 'Zz':
                if len(cur) > 2:
                    polys.append(cur)
                cur = []
                continue
        if cmd in 'Mm':
            if len(cur) > 2:
                polys.append(cur)
            pen = (float(toks[i]), float(toks[i + 1])); i += 2
            cur = [tf(pen)]
            cmd = 'L'                       # subsequent pairs are implicit lineto
        elif cmd in 'Ll':
            pen = (float(toks[i]), float(toks[i + 1])); i += 2
            cur.append(tf(pen))
        elif cmd in 'Cc':
            c1 = (float(toks[i]), float(toks[i + 1]))
            c2 = (float(toks[i + 2]), float(toks[i + 3]))
            p1 = (float(toks[i + 4]), float(toks[i + 5])); i += 6
            p0 = pen
            for k in range(1, steps + 1):
                u = k / steps; v = 1 - u
                x = v * v * v * p0[0] + 3 * v * v * u * c1[0] + 3 * v * u * u * c2[0] + u * u * u * p1[0]
                y = v * v * v * p0[1] + 3 * v * v * u * c1[1] + 3 * v * u * u * c2[1] + u * u * u * p1[1]
                cur.append(tf((x, y)))
            pen = p1
        else:
            raise ValueError('unsupported path command %r' % cmd)
    if len(cur) > 2:
        polys.append(cur)
    return polys


def _raster_builtin(svg_path, px):
    """Pillow-only rasteriser for the theme's flat glyphs: absolute M/L/C/Z
    paths, filled white, even-odd (XOR of sub-paths) or nonzero (union)."""
    SS = 4                                 # supersample
    (vx, vy, vw, vh), paths = _svg_paths(open(svg_path, encoding='utf-8').read())
    sc = px * SS / max(vw, vh)
    big = (round(vw * sc), round(vh * sc))
    tf = lambda p: ((p[0] - vx) * sc, (p[1] - vy) * sc)
    mask = Image.new('L', big, 0)
    for d, rule in paths:
        acc = Image.new('L', big, 0)
        for poly in _flatten(d, tf):
            m = Image.new('L', big, 0)
            ImageDraw.Draw(m).polygon(poly, fill=255)
            acc = ImageChops.logical_xor(acc.convert('1'), m.convert('1')).convert('L') \
                if rule == 'evenodd' else ImageChops.lighter(acc, m)
        mask = ImageChops.lighter(mask, acc)
    mask = mask.resize((big[0] // SS, big[1] // SS), Image.BOX)
    out = Image.new('RGBA', mask.size, (255, 255, 255, 0))
    out.putalpha(mask)
    return out


def raster_svg(name, px=SVG_PX):
    """Rasterise assets/images/<name> to an RGBA image `px` tall/wide."""
    path = os.path.join(SVGDIR, name)
    try:
        import cairosvg
        return Image.open(io.BytesIO(cairosvg.svg2png(url=path, output_width=px, output_height=px))).convert('RGBA')
    except ImportError:
        pass
    if shutil.which('rsvg-convert'):
        png = subprocess.run(['rsvg-convert', '-w', str(px), '-h', str(px), path],
                             check=True, capture_output=True).stdout
        return Image.open(io.BytesIO(png)).convert('RGBA')
    return _raster_builtin(path, px)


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
    """Scale the mark ONCE from its full-resolution source to its final size
    (LANCZOS) and apply a gentle unsharp mask so hairline strokes keep their
    contrast after the theme's own downscale."""
    sc = min(box_w / im.width, box_h / im.height)
    w = max(1, round(im.width * sc))
    h = max(1, round(im.height * sc))
    out = im.resize((w, h), Image.LANCZOS)
    if sc < 1.0:  # only sharpen what was shrunk; upscaled sources just get blurrier edges
        r, g, b, a = out.split()
        # bleed the colour under the transparent fringe so the sharpen does not darken edges
        rgb = Image.merge('RGB', (r, g, b))
        rgb = rgb.filter(ImageFilter.UnsharpMask(**SHARPEN))
        a = a.filter(ImageFilter.UnsharpMask(**SHARPEN))
        out = Image.merge('RGBA', rgb.split() + (a,))
    return out


def draw_plate(size, colour):
    """Rounded plate drawn at PLATE_SS x and box-filtered down for clean
    anti-aliased corners.  Light plates get a 1px darker edge."""
    S = PLATE_SS
    w, h = size[0] * S, size[1] * S
    plate = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(plate)
    if colour == LIGHT:
        d.rounded_rectangle((0, 0, w - 1, h - 1), radius=RADIUS * S, fill=LIGHT_EDGE + (255,))
        e = 1 * S  # 1px edge at output scale
        d.rounded_rectangle((e, e, w - 1 - e, h - 1 - e), radius=RADIUS * S - e, fill=colour + (255,))
    else:
        d.rounded_rectangle((0, 0, w - 1, h - 1), radius=RADIUS * S, fill=colour + (255,))
    # subtle top highlight, clipped to the rounded plate
    hl = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    for y in range(h // 2):
        a = int(26 * (1 - y / (h / 2)))
        hd.line((0, y, w, y), fill=(255, 255, 255, a))
    hl.putalpha(Image.composite(hl.split()[3], Image.new('L', (w, h), 0), plate.split()[3]))
    out = Image.alpha_composite(plate, hl)
    return out.resize(size, Image.BOX)


def paste_centred(badge, im, cx, cy):
    """Composite `im` so its alpha bbox centre lands on (cx, cy)."""
    bb = im.split()[3].getbbox() or (0, 0, im.width, im.height)
    bx = (bb[0] + bb[2]) / 2
    by = (bb[1] + bb[3]) / 2
    badge.alpha_composite(im, (round(cx - bx), round(cy - by)))


def build(short, spec):
    shape, crop, colour, label = spec[:4]
    source = spec[4] if len(spec) > 4 else short
    if shape == 'svg':
        shape = 'compact'
        mark = trim(raster_svg(crop))
    else:
        logo = Image.open(os.path.join(SRC, source + '.png')).convert('RGBA')
        mark = crop_frac(trim(logo), crop)
    W, Hh = SIZES[shape]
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
    if label and shape == 'wide':
        # emblem on the left at full mark height, plain label beside it
        m = fit(mark, inner_w // 2, min(inner_h, round(Hh * FILL['compact'])))
        gap = 3 * SCALE
        avail = inner_w - m.width - gap
        lines = [label]
        px = SIDE_LABEL_PX
        font = load_font(px)
        if font.getbbox(label)[2] > avail and ' ' in label:
            lines = label.split(' ', 1)      # stack a two-word label instead of shrinking it
        def measure(font):
            bbs = [font.getbbox(t) for t in lines]
            return bbs, max(b[2] - b[0] for b in bbs), sum(b[3] - b[1] for b in bbs) + (len(lines) - 1) * 1 * SCALE
        bbs, tw, th = measure(font)
        while (tw > avail or th > inner_h) and px > 6 * SCALE:
            px -= 1
            font = load_font(px)
            bbs, tw, th = measure(font)
        block = m.width + gap + tw
        left = PAD + (inner_w - block) // 2
        paste_centred(badge, m, left + m.width / 2, Hh / 2)
        d = ImageDraw.Draw(badge)
        ty = (Hh - th) // 2
        for t, tb in zip(lines, bbs):
            d.text((left + m.width + gap - tb[0], ty - tb[1]), t, font=font, fill=text_col)
            ty += tb[3] - tb[1] + 1 * SCALE
    elif label:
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
            if a < 250:              # transparent, or the anti-aliased corner
                continue
            # plate pixel = plate colour (or the light plate's edge) lightened by at most the highlight
            ok = any(abs(r - c[0]) <= 30 and abs(g - c[1]) <= 30 and abs(b - c[2]) <= 30
                     for c in ((plate_rgb, LIGHT_EDGE) if plate_rgb == LIGHT else (plate_rgb,)))
            if not ok:
                return True
    return False


# Badges that aren't a system: the App Drawer's categories, shown on app
# tiles whatever collection they sit in (apps, emulators, games).
EXTRA = {
    'cat_app':      ('wide',    'full',               'dark',    None, 'android'),
    'cat_emulator': ('svg',     'icon_emulator.svg',  'dark',    None),
    'cat_game':     ('svg',     'icon_games.svg',     '#0d630d', None),
}


# ══════════════════════════════════════════════════════════════════════════
# The GAME PASS style (build 266 on). One look for every badge: a black plate
# with a faint inner stroke and the system's mark in plain white, the plate of
# sysbadge/switch2.png (tools/make_switch2.py).
#
# Badges move over in batches. Only the names in BATCH are written; every
# other badge file is left exactly as it is, until its batch.
#
# Nothing is drawn by hand here. A mark is a MASK taken from the system's own
# logo (assets/images/logospng/<name>.png) by one of a few mechanical rules,
# cut to the part that says which system it is, made one colour, and scaled.
# The only things this script draws itself are the plate and plain text in
# the theme's bold face: a model number or suffix, or, where the logo cannot
# be made one colour and still read, the system's name (kind 'name').
#
#   plate     black #000000, radius 22, 3 px inner stroke white at 14%
#   sizes     compact 200 x 160, wide 384 x 160 (2x the old files: same
#             aspect, so SystemBadge.qml shows them at the size it always did)
#   mark      white, at most 102 px tall (64%), 24 px clear at the sides
#   strokes   thinner than 5 px are thickened (the mask is grown a pixel at a
#             time until an opening by 5 px keeps almost all of it)
#
# A recipe:  name: dict(shape=..., kind=..., ...)
#   shape   'compact' | 'wide'
#   kind    'mark'  the mask of the logo                     (layers=...)
#           'stack' the mask above, text below, compact      (layers, text)
#           'side'  the mask, then text to its right         (layers, text)
#           'under' the mask, then smaller text under it     (layers, text)
#           'name'  the system's name in the bold face       (text)
#           'same'  a copy of another badge of this batch    (of=...)
#   layers  [(box, rule), ...]: box is 'full' or (x0, y0, x1, y1) as
#           fractions of the alpha-trimmed logo; everything outside every
#           box is dropped (small print, taglines). rule says which pixels
#           of the box are the mark:
#             'alpha'       everything opaque (a silhouette)
#             'light'       opaque and light  (luma > t, default 0.55)
#             'dark'        opaque and dark   (luma < t, default 0.40)
#             'cutdark'     everything opaque, minus the dark pixels: a
#                           filled shape whose dark details become cut-outs
#             ('hue', a, b) opaque, saturated, hue between a and b degrees
#             'sat'         opaque and coloured (saturation > t, default 0.45)
#             'none'        nothing: clears the box (a registered-mark sign)
#           a rule may be (rule, t) to move its threshold
#   cap, track, gap   'under' only: the text's cap height, its letter
#           spacing and the space above it, px (31, 10, 12)
#   src     another logospng/<name>.png to take the mask from
#   grow    the most the mask may be thickened, px (default 3)
#   close   fill gaps in the mask up to this many source pixels wide (an
#           inline or a slit that would be thinner than 5 px on the badge)
NEW_SIZES = {'compact': (200, 160), 'wide': (384, 160)}
NEW_RADIUS, NEW_STROKE, NEW_STROKE_A = 22, 3, 36          # 36/255 = 14%
NEW_MARK_H, NEW_SIDE = 102, 24
NEW_MIN = 5                                               # thinnest line, px
NEW_SS = 4
NEW_FONT = os.path.join(ROOT, 'assets', 'fonts', 'SegoeProDisplay-Bold.ttf')

FUJI = (0.0, 0.0, 0.28, 1.0)                              # the Fuji, without ATARI and the sideways number
CAPCOM = [((0.0, 0.0, 1.0, 0.66), ('hue', 35, 62))]       # the yellow letters, no "Play System" pill
CAPCOM_N = [((0.0, 0.14, 1.0, 0.70), ('hue', 35, 62))]
JOYCON = [((0.0, 0.0, 0.215, 1.0), 'alpha')]              # the Joy-Con icon of the Switch logo, whole
SNESDOTS = [((0.0, 0.0, 0.2, 1.0), 'sat')]

BATCH = {
    # glows, gradients, chrome
    'atarixe':     dict(shape='wide', kind='name', text='ATARI XE SYSTEM'),
    'atarilynx':   dict(shape='wide', kind='mark', layers=[((0.09, 0.0, 1.0, 1.0), ('sat', 0.55))]),
    'love':        dict(shape='wide', kind='mark', layers=[('full', 'alpha'), ((0.945, 0.78, 1.0, 1.0), 'none')]),
    'mame':        dict(shape='wide', kind='mark', layers=[((0.0, 0.0, 1.0, 0.70), 'alpha')]),
    'vectrex':     dict(shape='wide', kind='name', text='VECTREX'),
    'arcade':      dict(shape='wide', kind='mark', layers=[('full', ('hue', 25, 60))]),
    'daphne':      dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'gamate':      dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'megadrive':   dict(shape='wide', kind='name', text='MEGA DRIVE'),
    'segacd':      dict(shape='wide', kind='mark', layers=[((0.02, 0.12, 0.945, 0.88), ('light', 0.45))]),      # without the hairline frame
    'model2':      dict(shape='wide', kind='name', text='MODEL 2'),
    'model3':      dict(shape='wide', kind='name', text='MODEL 3'),
    'xbox':        dict(shape='wide', kind='mark', layers=[((0.0, 0.0, 0.965, 1.0), 'alpha')]),
    'sega32xalt':  dict(shape='wide', kind='same', of='sega32x'),             # same system: no GENESIS bar
    'cps':         dict(shape='wide', kind='mark', layers=CAPCOM),
    'cps1':        dict(shape='wide', kind='side', layers=CAPCOM_N, text='I'),
    'cps2':        dict(shape='wide', kind='side', layers=CAPCOM_N, text='II'),
    'cps3':        dict(shape='wide', kind='side', layers=CAPCOM_N, text='III'),
    'cps1-alt':    dict(shape='wide', kind='same', of='cps1'),
    'cps2-alt':    dict(shape='wide', kind='same', of='cps2'),
    'cps3-alt':    dict(shape='wide', kind='same', of='cps3'),
    # small print
    'pico8':       dict(shape='wide', kind='mark', layers=[((0.0, 0.0, 1.0, 0.79), 'alpha')]),
    'zxspectrum':  dict(shape='wide', kind='under', layers=[((0.0, 0.0, 1.0, 0.62), 'alpha')], text='ZX SPECTRUM', cap=36, track=3),
    'fds':         dict(shape='wide', kind='mark', layers=[((0.0, 0.42, 1.0, 1.0), 'cutdark')]),
    'gamecom':     dict(shape='wide', kind='mark', layers=[((0.0, 0.37, 1.0, 1.0), 'dark')]),
    'gmaster':     dict(shape='wide', kind='mark', layers=[((0.0, 0.27, 1.0, 1.0), 'alpha')]),
    'windows3x':   dict(shape='wide', kind='mark', layers=[((0.19, 0.0, 0.37, 1.0), 'sat'), ((0.37, 0.50, 1.0, 1.0), 'alpha')], grow=1),
    'windows9x':   dict(shape='wide', kind='mark', layers=[((0.0, 0.26, 1.0, 1.0), 'alpha'), ((0.30, 0.0, 1.0, 0.26), 'alpha')]),
    'snesna':      dict(shape='wide', kind='mark', layers=[((0.0, 0.0, 1.0, 0.70), 'alpha')]),
    'ngpc':        dict(shape='wide', kind='under', layers=[((0.0, 0.225, 1.0, 0.80), 'alpha'), ((0.57, 0.0, 0.63, 0.275), 'none')], text='COLOR', cap=31, track=3, gap=9, grow=1),   # without the three rays over the P
    'pc98':        dict(shape='wide', kind='mark', layers=[((0.0, 0.38, 1.0, 1.0), 'alpha')]),
    'pc98-alt':    dict(shape='wide', kind='same', of='pc98'),
    'pc-fx':       dict(shape='wide', kind='mark', layers=[((0.0, 0.0, 0.27, 1.0), 'alpha'), ((0.27, 0.0, 1.0, 0.72), 'alpha')]),
    'sega32x':     dict(shape='wide', kind='mark', layers=[((0.0, 0.0, 0.905, 1.0), 'sat')]),
    'atari2600':   dict(shape='compact', kind='stack', layers=[(FUJI, 'alpha')], text='2600'),
    'atari5200':   dict(shape='compact', kind='stack', layers=[(FUJI, 'alpha')], text='5200'),
    'atari7800':   dict(shape='compact', kind='stack', layers=[(FUJI, 'alpha')], text='7800'),
    # low contrast
    'nec turbografx-cd': dict(shape='wide', kind='side', layers=[((0.0, 0.0, 0.825, 1.0), 'alpha')], text='CD', src='turbografxcd'),   # the family's wordmark, without the roundel
    'pcenginecd':  dict(shape='wide', kind='mark', layers=[((0.145, 0.0, 1.0, 1.0), 'light')]),
    'ps2':         dict(shape='wide', kind='mark', layers=[((0.0, 0.0, 1.0, 0.58), 'alpha')]),
    'atari800':    dict(shape='compact', kind='stack', layers=[(FUJI, 'alpha')], text='800', src='atari2600'),   # its own logo is 141 x 20: the family's Fuji
    'coco':        dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'videopac':    dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'intellivision': dict(shape='wide', kind='mark', layers=[((0.0, 0.05, 0.60, 0.67), 'alpha'), ((0.60, 0.14, 0.975, 0.67), 'alpha')]),
    'psp':         dict(shape='wide', kind='mark', layers=[((0.0, 0.0, 1.0, 0.57), 'alpha')]),
    # the Switch family: the whole Joy-Con icon, as on sysbadge/switch2.png
    'switch':      dict(shape='compact', kind='mark', layers=JOYCON, src='switch'),
    'switch-alt':  dict(shape='compact', kind='same', of='switch'),
    'switch-alt2': dict(shape='compact', kind='same', of='switch'),
    # batch 2 (build 268): every remaining badge
    '3do': dict(shape='wide', kind='mark', layers=[((0.012, 0.03, 0.99, 0.97), ('light', 0.9))]),
    '3ds': dict(shape='wide', kind='mark', layers=[((0.565, 0, 1, 1), 'alpha')]),
    'adam': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'amiga': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'amstradcpc': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'android': dict(shape='compact', kind='mark', layers=[((0.76, 0, 1, 1), 'alpha')]),
    'androidapps': dict(shape='compact', kind='same', of='android'),
    'androidgames': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'apple2': dict(shape='compact', kind='mark', layers=[((0, 0, 0.2, 1), 'alpha')]),
    'atarijaguar': dict(shape='wide', kind='mark', layers=[((0, 0, 1, 0.75), 'sat')]),
    'atarijaguarcd': dict(shape='wide', kind='mark', layers=[('full', 'sat')]),
    'atarist': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'atomiswave': dict(shape='compact', kind='mark', layers=[('full', ('sat', 0.3))]),
    'c64': dict(shape='wide', kind='side', layers=[((0, 0, 0.1, 1), 'light')], text='64'),
    'cat_app': dict(shape='wide', kind='mark', layers=[('full', 'alpha')], src='android'),
    'cat_emulator': dict(shape='compact', kind='mark', layers=[('full', 'alpha')], src='svg:icon_emulator.svg'),
    'cat_game': dict(shape='compact', kind='mark', layers=[('full', 'alpha')], src='svg:icon_games.svg'),
    'cave': dict(shape='compact', kind='name', text='CAVE'),
    'cave-alt': dict(shape='compact', kind='same', of='cave'),
    'colecovision': dict(shape='wide', kind='mark', layers=[('full', 'cutdark')]),
    'dragon32': dict(shape='wide', kind='mark', layers=[((0, 0, 0.25, 1), 'sat'), ((0.25, 0, 0.78, 0.82), ('sat', 0.3)), ((0.78, 0, 1, 0.82), 'light')]),
    'dreamcast': dict(shape='compact', kind='mark', layers=[((0, 0, 0.17, 1), 'alpha')]),
    'dreamcast2': dict(shape='compact', kind='same', of='dreamcast'),
    'epic': dict(shape='compact', kind='mark', layers=[((0, 0, 1, 0.40), 'cutdark'), ((0, 0.40, 1, 0.58), 'alpha'), ((0, 0.58, 1, 0.78), ('light', 0.7))]),
    'fba': dict(shape='compact', kind='stack', layers=[((0, 0, 0.30, 1), 'alpha')], text='FBA'),
    'fbneo': dict(shape='compact', kind='stack', layers=[((0, 0, 0.30, 1), 'alpha')], text='FBNEO'),
    'futurepinball': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'gameandwatch': dict(shape='compact', kind='mark', layers=[('full', 'dark')]),
    'gamegear': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'gb': dict(shape='wide', kind='mark', layers=[('full', 'alpha'), ((0.93, 0.8, 1, 1), 'none')]),
    'gba': dict(shape='wide', kind='mark', layers=[('full', 'light')], grow=2),
    'gbc': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'gc': dict(shape='compact', kind='mark', layers=[((0, 0, 0.2, 1), 'alpha')]),
    'gc-alt': dict(shape='compact', kind='same', of='gc'),
    'genesis': dict(shape='wide', kind='name', text='GENESIS'),
    'gog': dict(shape='compact', kind='mark', layers=[('full', 'alpha')]),
    'kodi': dict(shape='wide', kind='mark', layers=[('full', 'alpha'), ((0.97, 0.18, 1, 0.32), 'none')]),
    'macintosh': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'mastersystem': dict(shape='wide', kind='mark', layers=[((0, 0, 1, 0.5), ('hue', 190, 250)), ((0, 0.5, 1, 1), 'sat')]),
    'megadrivejp': dict(shape='compact', kind='mark', layers=[((0, 0, 1, 0.76), 'sat')]),
    'msx': dict(shape='wide', kind='mark', layers=[((0, 0, 1, 0.62), 'light')]),
    'msx1': dict(shape='wide', kind='mark', layers=[('full', 'light')]),
    'msx2': dict(shape='wide', kind='mark', layers=[((0, 0, 0.62, 1), 'light'), ((0.62, 0, 1, 1), 'alpha')]),
    'n64': dict(shape='compact', kind='mark', layers=[((0, 0, 0.23, 1), ('cutdark', 0.2))]),
    'n64dd': dict(shape='wide', kind='mark', layers=[((0, 0.22, 1, 1), 'light'), ((0.915, 0.86, 1, 1), 'none')]),
    'nds': dict(shape='wide', kind='mark', layers=[((0.66, 0, 1, 1), 'alpha')]),
    'neogeo': dict(shape='wide', kind='mark', layers=[((0.3, 0, 1, 0.62), 'dark')]),
    'neogeocd': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'nes': dict(shape='wide', kind='mark', layers=[((0, 0, 1, 0.6), 'sat'), ((0.86, 0.14, 0.91, 0.25), 'none')]),
    'ngp': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'odyssey2': dict(shape='wide', kind='mark', layers=[('full', 'sat')]),
    'pc': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'pcapps': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'pcengine': dict(shape='wide', kind='name', text='PC ENGINE'),
    'pegasus': dict(shape='compact', kind='mark', layers=[('full', 'alpha')]),
    'ports': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'ps3': dict(shape='wide', kind='mark', layers=[((0, 0, 1, 0.62), 'alpha')]),
    'ps4': dict(shape='wide', kind='mark', layers=[((0, 0, 0.93, 1), 'alpha')]),
    'psvita': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'vita': dict(shape='wide', kind='same', of='psvita'),
    'psx': dict(shape='compact', kind='mark', layers=[((0, 0, 0.22, 1), 'alpha')]),
    'residualvm': dict(shape='wide', kind='mark', layers=[('full', 'cutdark')]),
    'retropie': dict(shape='compact', kind='mark', layers=[((0, 0, 0.2, 1), 'alpha')]),
    'saturn': dict(shape='compact', kind='mark', layers=[((0, 0, 0.2, 1), ('cutdark', 0.25))], src='saturn2', close=1),
    'saturn2': dict(shape='compact', kind='same', of='saturn'),
    'saturnjp': dict(shape='compact', kind='same', of='saturn'),
    'scummvm': dict(shape='wide', kind='name', text='SCUMMVM'),
    'scummvm-alt': dict(shape='wide', kind='same', of='scummvm'),
    'sfc': dict(shape='wide', kind='side', layers=SNESDOTS, src='snes', text='SFC'),
    'snes': dict(shape='wide', kind='side', layers=SNESDOTS, text='SNES'),
    'sg-1000': dict(shape='wide', kind='mark', layers=[('full', 'alpha'), ((0.725, 0, 0.78, 0.12), 'none')]),
    'sg1000': dict(shape='wide', kind='same', of='sg-1000'),
    'sgb': dict(shape='wide', kind='mark', layers=[('full', 'alpha'), ((0.92, 0.9, 1, 1), 'none')]),
    'steam': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'supergrafx': dict(shape='wide', kind='mark', layers=[((0.2, 0, 1, 1), 'alpha')]),
    'tg16': dict(shape='compact', kind='mark', layers=[((0.84, 0, 1, 1), 'cutdark')]),
    'turbografx16': dict(shape='compact', kind='same', of='tg16'),
    'turbografx16_1': dict(shape='compact', kind='same', of='tg16'),
    'turbografxcd': dict(shape='compact', kind='mark', layers=[((0.86, 0, 1, 1), 'cutdark')]),
    'virtualboy': dict(shape='wide', kind='mark', layers=[('full', 'alpha'), ((0.95, 0.89, 1, 1), 'none')]),
    'wii': dict(shape='wide', kind='mark', layers=[((0, 0, 0.92, 1), 'alpha')]),
    'wiiu': dict(shape='wide', kind='mark', layers=[('full', 'alpha'), ((0.95, 0, 1, 0.1), 'none')]),
    'wiiware': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'windows': dict(shape='compact', kind='mark', layers=[((0, 0, 0.22, 1), 'alpha')]),
    'wonderswan': dict(shape='wide', kind='mark', layers=[((0.25, 0, 1, 1), 'alpha')]),
    'wonderswancolor': dict(shape='wide', kind='mark', layers=[('full', 'alpha')]),
    'x68000': dict(shape='wide', kind='mark', layers=[((0, 0.36, 1, 1), 'alpha')], close=4),
    'xbox2': dict(shape='compact', kind='mark', layers=[((0, 0, 0.3, 1), 'alpha')]),
    'xbox360': dict(shape='wide', kind='side', layers=[((0, 0, 0.31, 1), 'alpha')], src='xboxone', text='360'),
    'xboxone': dict(shape='compact', kind='mark', layers=[((0, 0, 0.31, 1), 'alpha')]),
    'zmachine': dict(shape='wide', kind='mark', layers=[((0, 0, 0.94, 1), 'alpha')]),
}


def new_plate(size):
    """The plate of tools/make_switch2.py: drawn 4x, LANCZOS down."""
    W, Hh = size
    S = NEW_SS
    box = (0, 0, W * S - 1, Hh * S - 1)
    p = Image.new('RGBA', (W * S, Hh * S), (0, 0, 0, 0))
    ImageDraw.Draw(p).rounded_rectangle(box, NEW_RADIUS * S, fill=(0, 0, 0, 255))
    e = Image.new('RGBA', p.size, (0, 0, 0, 0))
    ImageDraw.Draw(e).rounded_rectangle(box, NEW_RADIUS * S, outline=(255, 255, 255, NEW_STROKE_A), width=NEW_STROKE * S)
    p.alpha_composite(e)
    return p.resize((W, Hh), Image.LANCZOS)


def rule_mask(im, rule):
    """The pixels of `im` (RGBA) that are the mark, as an 'L' mask."""
    t = None
    if isinstance(rule, tuple) and rule[0] != 'hue':
        rule, t = rule
    r, g, b, a = im.split()
    op = a.point(lambda v: 255 if v > 96 else 0)
    if rule == 'none':
        return Image.new('L', im.size, 0)
    if rule == 'alpha':
        return op
    y = Image.merge('RGB', (r, g, b)).convert('L')
    if rule == 'light':
        k = int(255 * (0.55 if t is None else t))
        return ImageChops.multiply(op, y.point(lambda v: 255 if v > k else 0))
    if rule in ('dark', 'cutdark'):
        k = int(255 * (0.40 if t is None else t))
        dark = ImageChops.multiply(op, y.point(lambda v: 255 if v < k else 0))
        return dark if rule == 'dark' else ImageChops.subtract(op, dark)
    if rule == 'sat':
        k = int(255 * (0.45 if t is None else t))
        h, s, v = Image.merge('RGB', (r, g, b)).convert('HSV').split()
        return ImageChops.multiply(op, ImageChops.multiply(s.point(lambda x: 255 if x > k else 0), v.point(lambda x: 255 if x > 90 else 0)))
    if rule[0] == 'hue':
        lo, hi = rule[1] / 360.0 * 255, rule[2] / 360.0 * 255
        h, s, v = Image.merge('RGB', (r, g, b)).convert('HSV').split()
        m = ImageChops.multiply(h.point(lambda x: 255 if lo <= x <= hi else 0), s.point(lambda x: 255 if x > 110 else 0))
        m = ImageChops.multiply(m, v.point(lambda x: 255 if x > 110 else 0))
        return ImageChops.multiply(op, m)
    raise ValueError(rule)


def logo_mask(name, layers, close=0):
    """The mark of logospng/<name>.png as one 'L' mask, trimmed."""
    if name.startswith('svg:'):
        m = rule_mask(trim(_raster_builtin(os.path.join(SVGDIR, name[4:]), SVG_PX)), 'alpha')
        bb = m.getbbox()
        return m.crop(bb) if bb else m
    logo = trim(Image.open(os.path.join(SRC, name + '.png')).convert('RGBA'))
    w, h = logo.size
    out = Image.new('L', (w, h), 0)
    for box, rule in layers:
        x0, y0, x1, y1 = (0, 0, 1, 1) if box == 'full' else box
        bx = (int(x0 * w), int(y0 * h), int(x1 * w), int(y1 * h))
        out.paste(rule_mask(logo.crop(bx), rule), bx[:2])
    if close:
        k = close * 2 + 1
        pad = Image.new('L', (w + 2 * k, h + 2 * k), 0)
        pad.paste(out, (k, k))
        out = pad.filter(ImageFilter.MaxFilter(k)).filter(ImageFilter.MinFilter(k))
    bb = out.getbbox()
    return out.crop(bb) if bb else out


def thin_share(m):
    """How much of a mask an opening by NEW_MIN px takes away (0..1)."""
    k = NEW_MIN if NEW_MIN % 2 else NEW_MIN + 1
    hard = m.point(lambda v: 255 if v > 127 else 0)
    opened = hard.filter(ImageFilter.MinFilter(k)).filter(ImageFilter.MaxFilter(k))
    total = sum(hard.histogram()[255:])
    return 1.0 if total == 0 else 1.0 - sum(ImageChops.multiply(hard, opened).histogram()[255:]) / float(total)


def fit_mask(m, box_w, box_h, most=3):
    """Scale a mask ONCE to fit the box: 4x with LANCZOS, cut hard, box down
    (clean edges whether the source was larger or smaller), then thicken
    while lines thinner than NEW_MIN remain. Returns (mask, grown px)."""
    sc = min(box_w / m.width, box_h / m.height)
    w, h = max(1, round(m.width * sc)), max(1, round(m.height * sc))
    big = m.resize((w * NEW_SS, h * NEW_SS), Image.LANCZOS).point(lambda v: 255 if v > 127 else 0)
    grown = 0
    out = big.resize((w, h), Image.BOX)
    while thin_share(out) > 0.06 and grown < most:
        grown += 1
        big = big.filter(ImageFilter.MaxFilter(NEW_SS * 2 + 1))     # one output pixel all round
        out = big.resize((w, h), Image.BOX)
    return out, grown


def text_mask(text, cap_h, max_w=None, track=0):
    """Plain text in the bold face, its capitals `cap_h` px tall."""
    f = ImageFont.truetype(NEW_FONT, 400)
    def draw(px, tr):
        f2 = ImageFont.truetype(NEW_FONT, px)
        w = sum(f2.getlength(c) for c in text) + tr * (len(text) - 1)
        im = Image.new('L', (int(w) + px, px * 2), 0)
        d = ImageDraw.Draw(im)
        x = px // 4
        for c in text:
            d.text((x, px // 3), c, font=f2, fill=255)
            x += f2.getlength(c) + tr
        return im.crop(im.getbbox())
    cap = f.getbbox('H')
    px = max(8, round(cap_h * 400.0 / (cap[3] - cap[1])))
    im = draw(px, track)
    while max_w and im.width > max_w and px > 8:
        px -= 1
        im = draw(px, track)
    return im


def white(m):
    o = Image.new('RGBA', m.size, (255, 255, 255, 0))
    o.putalpha(m)
    return o


def build_new(name, r, done):
    """One badge in the new style. Returns (image, note)."""
    if r['kind'] == 'same':
        return done[r['of']][0].copy(), 'same as ' + r['of']
    W, Hh = NEW_SIZES[r['shape']]
    bw, bh = W - 2 * NEW_SIDE, NEW_MARK_H
    badge = new_plate((W, Hh))
    note = ''
    if r['kind'] == 'name':
        t = text_mask(r['text'], 46, bw, track=2)
        mark = white(t)
        note = 'NAME'
    else:
        src = logo_mask(r.get('src', name), r['layers'], r.get('close', 0))
        mg = r.get('grow', 3)
        if r['kind'] == 'mark':
            m, g = fit_mask(src, bw, bh, mg)
            mark = white(m)
        elif r['kind'] == 'stack':                      # mask above, number below (compact)
            th = 36
            t = text_mask(r['text'], th, bw)
            m, g = fit_mask(src, bw, bh - t.height - 10, mg)
            mark = Image.new('RGBA', (max(m.width, t.width), m.height + 10 + t.height), (255, 255, 255, 0))
            mark.alpha_composite(white(m), ((mark.width - m.width) // 2, 0))
            mark.alpha_composite(white(t), ((mark.width - t.width) // 2, m.height + 10))
        elif r['kind'] == 'side':                       # mask, then a suffix as tall as the mask
            m, g = fit_mask(src, bw, bh, mg)
            t = text_mask(r['text'], m.height)
            gap = max(10, round(m.height * 0.50))
            while m.width + gap + t.width > bw:
                m, g = fit_mask(src, bw, m.height - 1, mg)
                t = text_mask(r['text'], m.height)
                gap = max(10, round(m.height * 0.50))
            mark = Image.new('RGBA', (m.width + gap + t.width, m.height), (255, 255, 255, 0))
            mark.alpha_composite(white(m), (0, 0))
            mark.alpha_composite(white(t), (m.width + gap, 0))
        elif r['kind'] == 'under':                      # mask, then a suffix under it (30% of the mark)
            gp = r.get('gap', 12)
            t = text_mask(r['text'], r.get('cap', 31), bw, track=r.get('track', 10))
            m, g = fit_mask(src, bw, bh - t.height - gp, mg)
            mark = Image.new('RGBA', (max(m.width, t.width), m.height + gp + t.height), (255, 255, 255, 0))
            mark.alpha_composite(white(m), ((mark.width - m.width) // 2, 0))
            mark.alpha_composite(white(t), ((mark.width - t.width) // 2, m.height + gp))
        else:
            raise ValueError(r['kind'])
        note = ('grown %d px' % g) if g else ''
    badge.alpha_composite(mark, ((W - mark.width) // 2, (Hh - mark.height) // 2))
    return badge, note


def main():
    """Build 266 on: writes the badges of BATCH, in the new style. Nothing
    else in assets/images/sysbadge is opened or written."""
    done = {}
    for n in sorted(BATCH, key=lambda k: BATCH[k]['kind'] == 'same'):
        done[n] = build_new(n, BATCH[n], done)
    for n in sorted(done):
        im, note = done[n]
        assert os.path.exists(os.path.join(OUT, n + '.png')), 'no such badge: ' + n      # (never adds a file)
        im.save(os.path.join(OUT, n + '.png'), optimize=True)
        print('%-20s %dx%d  %s' % (n, im.width, im.height, note))
    print('wrote', len(done), 'badges in the new style; the other', len(os.listdir(OUT)) - len(done), 'are untouched')


def main_old():
    os.makedirs(OUT, exist_ok=True)
    names = sorted(f[:-4] for f in os.listdir(SRC) if f.lower().endswith('.png'))
    bad = []
    for n in names + sorted(EXTRA):
        spec = MAP.get(n, EXTRA.get(n, DEFAULT))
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
