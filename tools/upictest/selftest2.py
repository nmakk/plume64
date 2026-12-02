#!/usr/bin/env python3
"""Lapozas (ugras mod), huzas, betukeszlet-csere : a vegeredmeny egyezzen a tiszta ujrarajzolassal."""
import emu
from PIL import Image, ImageChops
e = emu.Emu(); e.run_frame(); e.run_frame(); e.run_frame()
TRAP = 0x02F0
def call(addr):
    sp = e.mpu.sp; ret = TRAP - 1
    e.m[0x100 + sp] = (ret >> 8) & 255; e.m[0x100 + sp - 1] = ret & 255; e.mpu.sp = sp - 2
    saved = e.mpu.pc; e.mpu.pc = addr; n = 0
    while e.mpu.pc != TRAP:
        e.mpu.step(); n += 1; assert n < 3_000_000
    e.mpu.pc = saved; e.mpu.sp = sp
def vp(): return e.m[0x20] | e.m[0x21] << 8
def vt(): return e.m[0x22] | e.m[0x23] << 8
def page(c): return 0xE0 + c if c < 8 else 0x10 + c
def settle(maxf=400):
    for i in range(maxf):
        e.run_frame()
        if vp() == vt() and e.m[0x7F] == 0: break
    for _ in range(3): e.run_frame()
def check(name):
    e.snapshot('a.png')
    call(emu.lbl['ptr_erase']); call(emu.lbl['cur_erase'])
    for c in range(emu.FIXC):
        for row in range(16, 240): e.m[page(c) * 256 + row] = 0xFF
    v = vp()
    e.m[0x55] = v & 255; e.m[0x56] = v >> 8; e.m[0x58] = (v + 224) & 255; e.m[0x59] = (v + 224) >> 8; call(emu.lbl['draw_range'])
    call(emu.lbl['cur_draw'])
    e.snapshot('b.png')
    d = ImageChops.difference(Image.open('a.png'), Image.open('b.png')).getbbox()
    mx = e.m[0x31] | e.m[0x32] << 8; my = e.m[0x33]
    ok = d is None or (d[0] >= mx + emu.OFF - 2 and d[2] <= mx + emu.OFF + 12 and d[1] >= my - 2 and d[3] <= my + 14)
    print(name, 'vp', v, 'jb', e.m[0x7F], d, 'OK' if ok else 'HIBA'); return ok
bad = 0
# 1) lapozas lefele : kattintas a fogo ALATT (x=(2 * emu.COLS - 4), y=200)
e.m[0x31] = (2 * emu.COLS - 4) & 255; e.m[0x32] = (2 * emu.COLS - 4) >> 8; e.m[0x33] = 200
e.btn = 1
e.run_frame(); e.run_frame()
e.btn = 0
settle(); bad += not check('page down')
# 2) lapozas felfele : y=20
e.m[0x33] = 20; e.btn = 1; e.run_frame(); e.run_frame(); e.btn = 0
settle(); bad += not check('page up')
# 3) huzas : megfogjuk a fogot (y = 16 + tp + 5), majd lefele huzzuk
tp = e.m[0x37]
e.m[0x33] = 16 + tp + 5; e.btn = 1; e.run_frame(); e.run_frame()
for y in range(16 + tp + 5, 200, 12):
    e.m[0x33] = y; e.run_frame()
e.btn = 0
settle(); bad += not check('huzas')
# 4) betukeszlet-csere (F gomb : PA2, PB5)
e.keys = {(2, 5)}
for _ in range(3): e.run_frame()
e.keys = set()
settle(); bad += not check('kis betu')
# egy gombnyomas = egy csere (elvezerelt)
print('fnt', e.m[0x70])
e.keys = {(2, 5)}
for _ in range(60): e.run_frame()
e.keys = set()
print('fnt hosszu nyomas utan', e.m[0x70], '(1 = egyszer valtott)')
print('hibas', bad)
