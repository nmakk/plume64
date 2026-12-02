#!/usr/bin/env python3
"""Upic teszt 2 : 384x256, rogzitett menu- (0-15) es allapotsav (240-255), 224 soros szovegablak (28 sor, gyuru), gorgetosav a 376-383. pixeleken.
Kimenet : cols8.bin (oszlop 8-191 : 47104 bajt), digits.bin (10 szamjegy x 4 oszlop x 8 sor = 320 bajt), preview2.png"""
from PIL import Image
W, H = 384, 256
glyphs = {}
for line in open('../../fonts/unscii-8.hex'):
    code, data = line.strip().split(':')
    if len(data) == 16:
        glyphs[int(code, 16)] = bytes.fromhex(data)
PAPER, INK, BAR, WHITE, GREY = 15, 0, 11, 1, 12
RED, BLUE, GREEN, ORANGE, PURPLE = 2, 6, 5, 8, 4
pix = [[PAPER] * W for _ in range(H)]
def glyph(ch, x, y, c, bg=None):
    g = glyphs.get(ord(ch))
    if not g: return
    for r in range(8):
        b = g[r]
        for k in range(8):
            if b & (0x80 >> k):
                if 0 <= x + k < W: pix[y + r][x + k] = c
            elif bg is not None:
                if 0 <= x + k < W: pix[y + r][x + k] = bg
def text(x, y, s, c, bg=None):
    for ch in s:
        glyph(ch, x, y, c, bg); x += 8
for y in list(range(0, 16)) + list(range(240, 256)):
    for x in range(W): pix[y][x] = BAR
text(8, 4, "PlumE   File  Edit  View  Tools  Help", WHITE)
text(272, 4, "SMOOTH SCROLL", 7)
text(16, 244, "LINE", WHITE); text(88, 244, "/ 168   COL 10   UPIC TEST", WHITE)
for y in range(16, 240):
    for x in range(376, 384): pix[y][x] = GREY
    pix[y][376] = INK
words = ("A sima gorgetes kiprobalasa Ultimate-en: a kep 384x256 pixeles, minden pixel szine "
         "kulon megadhato, nincs szinutkozes. Ez egy piros szo, ez egy kek szo, ez egy zold szo, "
         "es ezek kozott fekete szoveg is van, ugyanabban a sorban, ugyanabban a cellaban. "
         "A gorgetes a gyuruspufferben egyetlen szamlalo leptetese, nem kell semmit mozgatni. ").split()
cols = {'piros': RED, 'kek': BLUE, 'zold': GREEN, 'narancs': ORANGE, 'lila': PURPLE}
lines, line, i = [], '', 0
while len(lines) < 28:
    w = words[i % len(words)]; i += 1
    if len(line) + len(w) + 1 > 44:
        lines.append(line); line = w
    else:
        line = (line + ' ' + w) if line else w
for n, l in enumerate(lines):
    x = 16
    for w in l.split(' '):
        c = cols.get(w.strip('.,:'), INK)
        text(x, 16 + n * 8, w, c); x += 8 * (len(w) + 1)
pal = [0,0,0, 255,255,255, 136,57,50, 103,182,189, 139,63,150, 85,160,73, 64,49,141, 191,206,114, 139,84,41, 87,66,0, 184,105,98, 80,80,80, 120,120,120, 148,224,137, 120,105,196, 159,159,159]
im = Image.new('P', (W, H)); im.putpalette(pal + [0] * (768 - len(pal)))
im.putdata([pix[y][x] for y in range(H) for x in range(W)]); im.convert('RGB').save('preview2.png')
data = bytearray()
for c in range(192):
    for y in range(H):
        data.append(pix[y][2 * c] | (pix[y][2 * c + 1] << 4))
open('cols8.bin', 'wb').write(data[2048:])
# szamjegyek : fg WHITE, bg BAR ; 4 oszlop x 8 sor
dg = bytearray()
for d in range(10):
    g = glyphs[ord(str(d))]
    px = [[(WHITE if g[r] & (0x80 >> k) else BAR) for k in range(8)] for r in range(8)]
    for c in range(4):
        for r in range(8):
            dg.append(px[r][2 * c] | (px[r][2 * c + 1] << 4))
open('digits.bin', 'wb').write(dg)
print(len(data), len(dg))
