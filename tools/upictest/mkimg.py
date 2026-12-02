#!/usr/bin/env python3
"""Upic teszt : 384x256 kep (4 bites index), oszlopfolytonos (192 oszlop x 256 sor), a PlumE unscii betuivel.
A 256 soros gyuru periodikus (32 szovegsor), igy a gorgetes vegtelen.
Kimenet : cols07.bin (oszlop 0-7, 2048 bajt), cols8.bin (oszlop 8-191, 47104 bajt), preview.png"""
import sys
from PIL import Image
W, H = 384, 256
glyphs = {}
for line in open('../../fonts/unscii-8.hex'):
    code, data = line.strip().split(':')
    if len(data) == 16:
        glyphs[int(code, 16)] = bytes.fromhex(data)
PAPER, INK = 15, 0          # vilagosszurke papir, fekete tinta
RED, BLUE, GREEN, ORANGE, PURPLE = 2, 6, 5, 8, 4
text = ("A sima gorgetes kiprobalasa Ultimate-en: a kep 384x256 pixeles, minden pixel szine "
        "kulon megadhato, nincs szinutkozes. Ez egy piros szo, ez egy kek szo, ez egy zold szo, "
        "es ezek kozott fekete szoveg is van, ugyanabban a sorban, ugyanabban a cellaban. "
        "A gorgetes a gyuruspufferben egyetlen szamlalo leptetese, nem kell semmit mozgatni. ").split()
cols = {'piros': RED, 'kek': BLUE, 'zold': GREEN, 'narancs': ORANGE, 'lila': PURPLE}
pix = [[PAPER] * W for _ in range(H)]
def put(ch, x, y, c):
    g = glyphs.get(ord(ch))
    if not g: return
    for r in range(8):
        b = g[r]
        for k in range(8):
            if b & (0x80 >> k) and 0 <= x + k < W:
                pix[y + r][x + k] = c
# szoveg 32 sor, 44 karakter/sor, x = 16-tol
words = []
i = 0
while len(words) < 400:
    words.append(text[i % len(text)]); i += 1
line, lines = '', []
for w in words:
    if len(line) + len(w) + 1 > 44:
        lines.append(line); line = w
    else:
        line = (line + ' ' + w) if line else w
    if len(lines) == 32: break
cur = INK
for n, l in enumerate(lines[:32]):
    x = 16
    for w in l.split(' '):
        c = INK
        if w.strip('.,:') in cols: c = cols[w.strip('.,:')]
        if w in ('piros', 'kek', 'zold') : pass
        for ch in w:
            put(ch, x, n * 8, c); x += 8
        x += 8
# szelek : fuggoleges sav a 0-1. es a 382-383. pixelen (a szelek pontos latszasahoz)
for y in range(H):
    for x in (0, 1, 382, 383):
        pix[y][x] = 2 if x < 2 else 6
im = Image.new('P', (W, H))
pal = [0,0,0, 255,255,255, 136,57,50, 103,182,189, 139,63,150, 85,160,73, 64,49,141, 191,206,114, 139,84,41, 87,66,0, 184,105,98, 80,80,80, 120,120,120, 148,224,137, 120,105,196, 159,159,159]
im.putpalette(pal + [0] * (768 - len(pal)))
im.putdata([pix[y][x] for y in range(H) for x in range(W)])
im.convert('RGB').save('preview.png')
data = bytearray()
for c in range(192):
    for y in range(H):
        data.append(pix[y][2 * c] | (pix[y][2 * c + 1] << 4))
open('cols07.bin', 'wb').write(data[:2048])
open('cols8.bin', 'wb').write(data[2048:])
print(len(data), 'bajt')
