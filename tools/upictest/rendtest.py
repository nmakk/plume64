#!/usr/bin/env python3
"""A kirajzolo (REND) tenyleges futtatasa az emulatorban : minden $D020 irast rogzitunk soronkent, es osszevetjuk a pufferbol vart pixelekkel."""
import os, emu
class E(emu.Emu):
    def __init__(s):
        super().__init__()
        s.writes = []; s.collect = False; s.lines = {}
        s.m.subscribe_to_write([0xD020], s.w20)
        s.m.subscribe_to_write([0xD031], s.w31)
        s.cur = None
    def run_frame(s):
        # nem patchelunk REND-et
        n = 0
        while True:
            s.mpu.step(); n += 1
            if s.mpu.pc == emu.lbl['free']:
                s.frames += 1; return n
    def w31(s, a, v):
        if v == 0x80:
            if s.cur is not None: s.lines[s.cur] = s.writes
            s.writes = []; s.collect = True
            s.cur = (s.m[0x26])        # a kepernyosor (zp_sr)
    def w20(s, a, v):
        if s.collect: s.writes.append((s.mpu.processorCycles, v & 15))
os.environ['URASTER'] = 'cycle'
e = E()
for _ in range(3): e.run_frame()
# a kovetkezo keret : rogzitett irasok
e.lines = {}; e.cur = None
e.run_frame()
if e.cur is not None: e.lines[e.cur] = e.writes
vp = e.m[0x20] | e.m[0x21] << 8; r0 = vp % 224
def page(c): return 0xE0 + c if c < 8 else 0x10 + c
bad = 0; checked = 0
for sr, w in sorted(e.lines.items()):
    vals = [v for _, v in w]
    if sr < 16 or sr >= 240: brow = sr
    else: brow = 16 + (sr - 16 + r0) % 224
    exp = []
    for c in range(192):
        row = sr if c >= 188 else brow
        b = e.m[page(c) * 256 + row]
        exp += [b & 15, b >> 4]
    exp.append(15)
    checked += 1
    if vals != exp:
        bad += 1
        if bad <= 3:
            d = [i for i in range(min(len(vals), len(exp))) if vals[i] != exp[i]][:8]
            print('sor', sr, 'hossz', len(vals), 'vart', len(exp), 'elteres pixelek', d)
print('sorok:', checked, 'hibas:', bad)
