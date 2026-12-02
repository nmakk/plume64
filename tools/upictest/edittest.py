#!/usr/bin/env python3
"""Szerkesztes-teszt : gepeles / Enter / DEL / nyilak utan az inkrementalisan rajzolt kep egyezzen a teljes ujrarajzolassal."""
import emu, random
import numpy as np
e = emu.Emu()
for _ in range(4): e.run_frame()
TRAP = 0x02F0
def call(addr):
    sp = e.mpu.sp; ret = TRAP - 1
    e.m[0x100 + sp] = (ret >> 8) & 255; e.m[0x100 + sp - 1] = ret & 255; e.mpu.sp = sp - 2
    saved = e.mpu.pc; e.mpu.pc = addr; n = 0
    while e.mpu.pc != TRAP:
        e.mpu.step(); n += 1; assert n < 4_000_000
    e.mpu.pc = saved; e.mpu.sp = sp
def page(c): return 0xE0 + c if c < 8 else 0x10 + c
def press(key, shift=False, hold=2, idle=3):
    ks = {key}
    if shift: ks.add((1, 7))
    e.keys = ks
    for _ in range(hold): e.run_frame()
    e.keys = set()
    for _ in range(idle): e.run_frame()
def settle():
    for _ in range(80):
        e.run_frame()
        if (e.m[0x20] | e.m[0x21] << 8) == (e.m[0x22] | e.m[0x23] << 8) and e.m[0x7F] == 0: break
    for _ in range(3): e.run_frame()
def check(name):
    settle()
    a = e.indices().copy()
    call(emu.lbl['ptr_erase']); call(emu.lbl['cur_erase'])
    vp = e.m[0x20] | e.m[0x21] << 8
    for c in range(emu.FIXC):
        for row in range(16, 240): e.m[page(c) * 256 + row] = 0xFF
    e.m[0x55] = vp & 255; e.m[0x56] = vp >> 8; e.m[0x58] = (vp + 224) & 255; e.m[0x59] = (vp + 224) >> 8
    call(emu.lbl['draw_range']); call(emu.lbl['cur_draw'])
    b = e.indices()
    mx = e.m[0x31] | e.m[0x32] << 8; my = e.m[0x33]
    mask = np.ones(a.shape, bool); mask[max(0, my - 3):my + 14, max(0, mx - 3 + emu.OFF):mx + 14 + emu.OFF] = False
    d = int(((a != b) & mask).sum())
    print(name, 'vp', vp, 'len', e.m[0x86] | e.m[0x87] << 8, 'nl', e.m[0x88], 'eltero pixelek:', d, 'OK' if d == 0 else 'HIBA')
    return d == 0
# billentyuk (oszlop, sor)
K = {'a': (1, 2), 'e': (1, 6), 'h': (3, 5), 'j': (4, 2), 'o': (4, 6), 's': (1, 5), 't': (2, 6), ' ': (7, 4), 'k': (4, 5), 'm': (4, 4), 'n': (4, 7), 'l': (5, 2), 'r': (2, 1), 'u': (3, 6), 'i': (4, 1)}
RET = (0, 1); DEL = (0, 0); RIGHT = (0, 2); DOWN = (0, 7)
bad = 0
bad += not check('indulas')
for ch in 'hello ': press(K[ch])
bad += not check('gepeles "hello "')
press(RET); bad += not check('Enter')
for ch in 'sor': press(K[ch])
bad += not check('gepeles "sor"')
for _ in range(5): press(DEL)
bad += not check('DEL x5')
for _ in range(4): press(DOWN)
for _ in range(7): press(RIGHT)
bad += not check('kurzor le/jobbra')
for ch in 'ok ok ok ok': press(K[ch] if ch != ' ' else K[' '])
bad += not check('hosszu gepeles (tordeles)')
for _ in range(12): press(DEL)
bad += not check('DEL x12')
print('hibas:', bad)
