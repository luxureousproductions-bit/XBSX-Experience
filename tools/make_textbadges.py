#!/usr/bin/env python3
"""make_textbadges.py - XBSX system badges, all text, Game Pass style.
White Montserrat SemiBold (wght 600, layout measured at 800) caps on a black 55% rounded plate.
Plate 160 px tall, radius 22, faint 3 px white edge at alpha 36, width hugs
the text from 200 to 384 px. '/' in a name = line break. Pillow only.
Font (not committed, SIL OFL): https://github.com/google/fonts/raw/main/ofl/montserrat/Montserrat%5Bwght%5D.ttf
sha256 0f7b311b2f3279e4eef9b2f968bcdbab6e28f4daeb1f049f4f278a902bcd82f7
Run from the repo root:  python3 tools/make_textbadges.py /tmp/M.ttf
"""
import os, sys, hashlib
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'images', 'sysbadge')
FONT = sys.argv[1]
H, RADIUS, EDGE, EDGE_A, PLATE_A = 160, 22, 3, 36, 140
MINW, MAXW, PADX, SS = 200, 384, 24, 4
CAP1, CAP2, GAP, TRACK = 0.40, 0.29, 0.10, 0.03
WGHT, LAYOUT_WGHT = 600, 800

TABLE = """
3do=3DO
3ds=3DS
adam=COLECO/ADAM
amiga=AMIGA
amstradcpc=AMSTRAD/CPC
android=ANDROID
androidapps=APPS
androidgames=ANDROID
apple2=APPLE II
arcade=ARCADE
atari2600=ATARI/2600
atari5200=ATARI/5200
atari7800=ATARI/7800
atari800=ATARI/800
atarijaguar=JAGUAR
atarijaguarcd=JAGUAR/CD
atarilynx=LYNX
atarist=ATARI/ST
atarixe=ATARI/XE
atomiswave=ATOMIS/WAVE
c64=C64
cat_app=APPS
cat_emulator=EMULATORS
cat_game=GAMES
cave=CAVE
cave-alt=CAVE
coco=TRS-80/COCO
colecovision=COLECO
cps=CAPCOM/CPS
cps1=CAPCOM/CPS1
cps1-alt=CAPCOM/CPS1
cps2=CAPCOM/CPS2
cps2-alt=CAPCOM/CPS2
cps3=CAPCOM/CPS3
cps3-alt=CAPCOM/CPS3
daphne=DAPHNE
dragon32=DRAGON/32
dreamcast=DREAM/CAST
dreamcast2=DREAM/CAST
epic=EPIC/GAMES
fba=FB/ALPHA
fbneo=FB NEO
fds=DISK/SYSTEM
futurepinball=PINBALL
gamate=GAMATE
gameandwatch=GAME&/WATCH
gamecom=GAME/.COM
gamegear=GAME/GEAR
gb=GAME/BOY
gba=GB/ADVANCE
gbc=GB/COLOR
gc=GAME/CUBE
gc-alt=GAME/CUBE
genesis=GENESIS
gmaster=GAME/MASTER
gog=GOG
intellivision=INTV
kodi=KODI
love=LÖVE
macintosh=MAC
mame=MAME
mastersystem=MASTER/SYSTEM
megadrive=MEGA/DRIVE
megadrivejp=MEGA/DRIVE
model2=MODEL 2
model3=MODEL 3
msx=MSX
msx1=MSX
msx2=MSX2
n64=N64
n64dd=64DD
nds=DS
nec turbografx-cd=TG-16/CD
neogeo=NEO/GEO
neogeocd=NEO GEO/CD
nes=NES
ngp=NEO GEO/POCKET
ngpc=NEO GEO/POCKET C
odyssey2=ODYSSEY/2
pc=PC
pc-fx=PC-FX
pc98=PC-98
pc98-alt=PC-98
pcapps=PC/APPS
pcengine=PC/ENGINE
pcenginecd=PCE/CD
pegasus=PEGASUS
pico8=PICO-8
ports=PORTS
ps2=PS2
ps3=PS3
ps4=PS4
psp=PSP
psvita=PS VITA
psx=PS1
residualvm=RESIDUAL/VM
retropie=RETRO/PIE
saturn=SATURN
saturn2=SATURN
saturnjp=SATURN
scummvm=SCUMM/VM
scummvm-alt=SCUMM/VM
sega32x=SEGA/32X
sega32xalt=SEGA/32X
segacd=SEGA/CD
sfc=SUPER/FAMICOM
sg-1000=SG-1000
sg1000=SG-1000
sgb=SUPER/GB
snes=SUPER/NES
snesna=SUPER/NES
steam=STEAM
supergrafx=SUPER/GRAFX
switch=SWITCH
switch-alt=SWITCH
switch-alt2=SWITCH
switch2=SWITCH/2
tg16=TG-16
turbografx16=TG-16
turbografx16_1=TG-16
turbografxcd=TG-16/CD
vectrex=VECTREX
videopac=VIDEO/PAC
virtualboy=VIRTUAL/BOY
vita=PS VITA
wii=WII
wiiu=WII U
wiiware=WIIWARE
windows=WINDOWS
windows3x=WINDOWS/3.X
windows9x=WINDOWS/9X
wonderswan=WONDER/SWAN
wonderswancolor=WS/COLOR
x68000=X68000
xbox=XBOX
xbox2=XBOX
xbox360=XBOX/360
xboxone=XBOX/ONE
zmachine=Z-MACHINE
zxspectrum=ZX/SPECTRUM
"""
NAMES = dict(l.split('=', 1) for l in TABLE.strip().splitlines())

_fc = {}
def font(px, w=LAYOUT_WGHT):
    k = (px, w)
    if k not in _fc:
        f = ImageFont.truetype(FONT, px)
        f.set_variation_by_axes([w])
        _fc[k] = f
    return _fc[k]

_b = font(1000).getbbox('H')
CAP = (_b[3] - _b[1]) / 1000.0

def lw(t, f, px):
    w = 0
    for i, c in enumerate(t):
        w += f.getlength(c)
        if i < len(t) - 1:
            w += TRACK * px
    return w

def make(text):
    lines = text.split('/')
    cap = (CAP1 if len(lines) == 1 else CAP2) * H * SS
    px = max(1, round(cap / CAP))
    avail = (MAXW - 2 * PADX) * SS
    while max(lw(l, font(px), px) for l in lines) > avail:
        px -= 1
    f = font(px)
    capp = CAP * px
    tw = max(lw(l, f, px) for l in lines)
    W = int(min(MAXW, max(MINW, round(tw / SS + 2 * PADX))))
    Ws, Hs = W * SS, H * SS
    plate = Image.new('RGBA', (Ws, Hs), (0, 0, 0, 0))
    ImageDraw.Draw(plate).rounded_rectangle((0, 0, Ws - 1, Hs - 1), RADIUS * SS, fill=(0, 0, 0, PLATE_A))
    edge = Image.new('RGBA', (Ws, Hs), (0, 0, 0, 0))
    ImageDraw.Draw(edge).rounded_rectangle((0, 0, Ws - 1, Hs - 1), RADIUS * SS, outline=(255, 255, 255, EDGE_A), width=EDGE * SS)
    im = Image.alpha_composite(plate, edge)
    txt = Image.new('RGBA', (Ws, Hs), (0, 0, 0, 0))
    d = ImageDraw.Draw(txt)
    g = GAP * H * SS
    y = (Hs - (len(lines) * capp + (len(lines) - 1) * g)) / 2 + capp
    fd = font(px, WGHT)
    for l in lines:
        x = (Ws - lw(l, fd, px)) / 2
        for c in l:
            d.text((x, y), c, font=fd, fill=(255, 255, 255, 255), anchor='ls')
            x += fd.getlength(c) + TRACK * px
        y += capp + g
    return Image.alpha_composite(im, txt).resize((W, H), Image.LANCZOS)

if __name__ == '__main__':
    h = hashlib.sha256()
    for n in sorted(NAMES):
        im = make(NAMES[n])
        im.save(os.path.join(OUT, n + '.png'), optimize=True)
        h.update(n.encode() + b':' + str(im.size).encode() + im.tobytes())
    print(len(NAMES), 'badges, pixel digest', h.hexdigest())
