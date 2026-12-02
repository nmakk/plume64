#!/usr/bin/env python3
"""Fuggetlen ellenorzes : a gorgetett kepet egy 'tiszta' rajzolashoz hasonlitja (a gyuru papirra torlese Pythonbol, majd draw_row minden sorra)."""
import emu, random
from PIL import Image, ImageChops
e = emu.Emu(); e.run_frame()
TRAP = 0x02F0
def call(addr):
    sp = e.mpu.sp; ret = TRAP - 1
    e.m[0x100 + sp] = (ret >> 8) & 255; e.m[0x100 + sp - 1] = ret & 255; e.mpu.sp = sp - 2
    saved = e.mpu.pc; e.mpu.pc = addr; n = 0
    while e.mpu.pc != TRAP:
        e.mpu.step(); n += 1; assert n < 2_000_000
    e.mpu.pc = saved; e.mpu.sp = sp
def vpnow(): return e.m[0x20] | e.m[0x21] << 8
def page(c): return 0xE0 + c if c < 8 else 0x10 + c
random.seed(11); bad = 0
targets = [523, 40, VMX, 5, 700, 700, 0] + [random.randint(0, 1) for _ in range(8)]
for vt in targets:
    e.m[0x22] = vt & 255; e.m[0x23] = vt >> 8
    for i in range(500):
        e.run_frame()
        if vpnow() == vt: break
    e.run_frame(); e.snapshot('a.png')
    call(emu.lbl['ptr_erase']); call(emu.lbl['cur_erase'])
    for c in range(emu.FIXC):                      # a gyuru tiszta papir
        for row in range(16, 240): e.m[page(c) * 256 + row] = 0xFF
    vp = vpnow()
    e.m[0x55] = vp & 255; e.m[0x56] = vp >> 8; e.m[0x58] = (vp + 224) & 255; e.m[0x59] = (vp + 224) >> 8; call(emu.lbl['draw_range'])
    call(emu.lbl['cur_draw'])
    e.snapshot('b.png')
    d = ImageChops.difference(Image.open('a.png'), Image.open('b.png')).getbbox()
    ok = d is None or (d[0] >= 185 and d[2] <= 205 and d[1] >= 100 and d[3] <= 140)   # csak a mutato doboza
    print('vp', vp, d, 'OK' if ok else 'HIBA'); bad += (not ok)
print('hibas:', bad)
