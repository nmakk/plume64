#!/usr/bin/env python3
"""Requester-teszt : megnyitas, kijeloles, bezaras ; bezaras utan a kep egyezzen a megnyitas elottivel."""
import emu, numpy as np
from PIL import Image
e = emu.Emu()
for _ in range(4): e.run_frame()
TRAP = 0x02F0
def call(addr, a=0):
    sp = e.mpu.sp; ret = TRAP - 1
    e.m[0x100 + sp] = (ret >> 8) & 255; e.m[0x100 + sp - 1] = ret & 255; e.mpu.sp = sp - 2
    saved = e.mpu.pc; e.mpu.pc = addr; e.mpu.a = a; n = 0
    while e.mpu.pc != TRAP:
        e.mpu.step(); n += 1; assert n < 4_000_000
    e.mpu.pc = saved; e.mpu.sp = sp
def press(key, hold=2, idle=3):
    e.keys = set(key) if isinstance(key, list) else {key}
    for _ in range(hold): e.run_frame()
    e.keys = set()
    for _ in range(idle): e.run_frame()
def settle(): 
    for _ in range(6): e.run_frame()
settle()
call(emu.lbl['ptr_erase']); call(emu.lbl['cur_erase'])
a = e.indices().copy()
press([(7, 2), (4, 6)], hold=3, idle=6)   # CTRL+O
print('modal', e.m[0xBC], 'sel', e.m[0xE0])
e.snapshot('dlg_open.png')
for _ in range(3): press((0, 7))
print('sel utan', e.m[0xE0])
e.snapshot('dlg_sel.png')
press((7, 7))                      # RUN/STOP
settle()
print('modal', e.m[0xBC], 'eredmeny', e.m[0xE3])
call(emu.lbl['ptr_erase']); call(emu.lbl['cur_erase'])
b = e.indices()
mx = e.m[0x31] | e.m[0x32] << 8; my = e.m[0x33]
mask = np.ones(a.shape, bool); mask[max(0, my - 3):my + 14, max(0, mx - 3 + emu.OFF):mx + 14 + emu.OFF] = False
d = int(((a != b) & mask).sum())
print('bezaras utan eltero pixelek:', d, 'OK' if d == 0 else 'HIBA')
