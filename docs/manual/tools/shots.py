#!/usr/bin/env python3
"""shots.py : the manual's screenshots, made in the Upic emulator (tools/upic/emu.py) from the current build.

Run it again for each release, after tools/upic/build.sh :
    cd tools/upic && ../../build/pypyenv/bin/python ../../docs/manual/tools/shots.py
The pictures go to docs/manual/images/shot-*.png (768 x 512, the C64 screen doubled)."""
import os, sys
sys.path.insert(0, os.getcwd())
import emu
from emu import K
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'images')
os.makedirs(OUT, exist_ok=True)
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram

def frames(n): e.run_frames(n)
def press(*k, wait=3): e.press([K[x] for x in k]); frames(wait)
def away():                                     # the pointer off the menus and the text (no hover, no I-beam in the way)
    ram[L['m_x']] = 60; ram[L['m_x'] + 1] = 1; ram[L['m_y']] = 250
SH = {'!': '1', '"': '2', '?': '/', '(': '8', ')': '9', '\'': '7'}     # (the C64 keyboard's shifted signs)
def typ(t):
    for ch in t:
        if ch == '\r': press('RET')
        elif ch == '\t': frames(30); press('CTRL', wait=60)     # (CTRL alone : Tab ; a formula is worked out on leaving its cell)
        elif ch.isupper(): press('LSHIFT', ch.lower())
        elif ch in SH: press('LSHIFT', SH[ch])
        else: press(ch)
def shot(name): away(); frames(30); e.snapshot(os.path.join(OUT, 'shot-%s.png' % name)); print('shot', name)
def menu(m, down=0):                            # RUN/STOP, m menus to the right, the highlight down
    press('STOP', wait=4)
    for _ in range(m): press('RIGHT', wait=2)
    for _ in range(down): press('DOWN', wait=2)
    frames(10)
def close(): press('STOP', wait=10)
def idle(): frames(200)

import struct
def C(col=0, st=0): return bytes([0xC0 | col << 3 | st])      # a style code : colour (0 black .. 7 yellow), style (1 bold, 2 italic, 4 underline)
LETTER = (b'Dear Agnes,\r\rI wrote this letter with PlumE on my ' + C(0, 1) + b'Commodore 64' + C() + b'. It can write ' +
          C(0, 2) + b'italic' + C() + b', ' + C(0, 4) + b'underlined' + C() + b', ' + C(2) + b'red' + C() + b' and ' + C(6) + b'blue' + C() +
          b' words, and the lines wrap by themselves when they reach the edge of the page.\r\r'
          b'\x0bSee you on Sunday!\r\x0cPeter\r')
DOC = [LETTER]
def classic(e):                                 # the simulated classic : File > Open gives DOC[0] (as tools/upic/pgcount.py)
    r = e.reu; win = DOC[0]
    r[0x31000:0x31000 + len(win)] = win
    r[0x30002] = 3
    r[0x30004:0x3000C] = struct.pack('<II', 0, 0); r[0x30020:0x30024] = struct.pack('<HH', len(win), 0)
    r[0x3000C:0x30020] = bytes(20); r[0x30024:0x3002C] = bytes(8); r[0x3002C] = 0
    r[0x30032:0x30032 + 28] = b'letter.plm'.ljust(28, b'\0')
def step(orig=e.step):
    m = e.mpu
    if m.pc == 0x0100:
        classic(e); m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1; m.sp = (m.sp + 2) & 255; ram[1] = 0x35
        return
    orig()
e.step = step

frames(60)
ram[L['has_cls']] = 1
press('CTRL', 'o', wait=60)
idle()
shot('letter')

# ---- the menus, one by one
for i, n in enumerate(['file', 'edit', 'style', 'color', 'align', 'print', 'table', 'prefs']):
    menu(i)
    shot('menu-' + n)
    close()

# ---- a selection
for _ in range(2): press('DOWN')                # (the cursor is at the start after opening)
for _ in range(14): press('CBM', 'RIGHT', wait=2)
shot('selection')
press('RIGHT')

# ---- find and replace
press('CTRL', 'f', wait=20)
typ('blue')
shot('find')
close()

# ---- the screen position window (Prefs, the 5th item)
menu(7, 4); press('RET', wait=30)
shot('position')
close()

# ---- a table with formulas
press('UP'); frames(20); press('UP'); frames(20)    # (the start, then the end of the document)
menu(6); press('RET', wait=20)
press('DOWN', wait=4); press('DOWN', wait=4)    # four rows
shot('table-dialog')
press('RET', wait=40)
ram[L['hun_on']] = 0                            # (the C64 layout while typing : = and * where they are printed)
typ('Fruit\tKilos\tPrice\t')
typ('Apples\t4\t=b2*350\t')
typ('Pears\t2,5\t=b3*420\t')
typ('Total\t=sum(above)\t=sum(above)')
ram[L['hun_on']] = 1
menu(6, 8); press('RET', wait=60)              # Table > Recalculate
for _ in range(4): press('LSHIFT', 'DOWN', wait=10)     # (the cursor up, out of the result cells)
idle()
shot('table')

# ---- the four themes, as one picture
th = []
for k in range(4):
    away(); frames(30)
    e.snapshot(os.path.join(OUT, 'tmp-theme%d.png' % k), scale=1)
    menu(7, 6); press('RET', wait=40)               # Prefs > Themes : the next one
ims = [Image.open(os.path.join(OUT, 'tmp-theme%d.png' % k)) for k in range(4)]
W, H = ims[0].size
m = Image.new('RGB', (W * 2 + 8, H * 2 + 8), (255, 255, 255))
for k, im in enumerate(ims): m.paste(im, ((k % 2) * (W + 8), (k // 2) * (H + 8)))
m.save(os.path.join(OUT, 'shot-themes.png'))
for k in range(4): os.remove(os.path.join(OUT, 'tmp-theme%d.png' % k))
print('shot themes')

# ---- the screen tour : the letter with numbered marks (chapter 3)
from PIL import ImageDraw, ImageFont
im = Image.open(os.path.join(OUT, 'shot-letter.png')).convert('RGB')
im = im.resize((im.width * 2, im.height * 2), Image.NEAREST)        # (4x the C64 screen : sharp marks)
d = ImageDraw.Draw(im)
F = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'fonts', 'EBGaramond.ttf')
font = ImageFont.truetype(F, 34)
MARKS = [(1, 1180, 20), (2, 56, 66), (3, 480, 66), (4, 1110, 104), (5, 1310, 104), (6, 600, 520), (7, 1440, 560),
         (8, 200, 960), (9, 640, 960), (10, 980, 960), (11, 1205, 960), (12, 1300, 960)]
for n, x, y in MARKS:
    d.ellipse((x - 22, y - 22, x + 22, y + 22), fill=(184, 49, 47), outline=(255, 255, 255), width=3)
    d.text((x, y + 1), str(n), font=font, fill=(255, 255, 255), anchor='mm')
im.save(os.path.join(OUT, 'shot-tour.png'))
print('shot tour')

# ---- from the README's pictures : a picture with text beside it (the hero, without its old menu bar), a printed page
DI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'images')
Image.open(os.path.join(DI, 'upic-26f-hero.png')).crop((56, 44, 696, 248)).save(os.path.join(OUT, 'shot-picture.png'))
Image.open(os.path.join(DI, 'upic-26f-print.png')).save(os.path.join(OUT, 'print-page.png'))
print('shot picture, print-page')
