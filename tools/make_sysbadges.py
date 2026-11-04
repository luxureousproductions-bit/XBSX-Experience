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


def main():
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
