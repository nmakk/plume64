#!/usr/bin/env python3
"""Mentes-mint teszt : CTRL+S megnyitja (nincs neve), a nev-mezo szerkesztheto, RUN/STOP bezar, a kep visszaall."""
import emu, numpy as np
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
def press(key, hold=2, idle=3):
    e.keys = set(key) if isinstance(key, list) else {key}
    for _ in range(hold): e.run_frame()
    e.keys = set()
    for _ in range(idle): e.run_frame()
for _ in range(6): e.run_frame()
call(emu.lbl['ptr_erase']); call(emu.lbl['cur_erase'])
a = e.indices().copy()
press([(7, 2), (1, 5)], hold=3, idle=6)           # CTRL+S
print('modal', e.m[0xBC], 'mod', e.m[0xF0])
K = {'a': (1, 2), 'b': (3, 4), 'e': (1, 6), 's': (1, 5)}
for ch in 'abe': press(K[ch])
nm = bytes(e.m[0xC9C0 + i] for i in range(8)).split(b'\0')[0]
print('nev', nm, 'hossz', e.m[0xF1])
press((0, 0))                                      # DEL
nm = bytes(e.m[0xC9C0 + i] for i in range(8)).split(b'\0')[0]
print('DEL utan', nm)
e.snapshot('save_dlg.png')
press((7, 7))                                      # RUN/STOP
for _ in range(6): e.run_frame()
call(emu.lbl['ptr_erase']); call(emu.lbl['cur_erase'])
b = e.indices()
mx = e.m[0x31] | e.m[0x32] << 8; my = e.m[0x33]
mask = np.ones(a.shape, bool); mask[max(0, my - 3):my + 14, max(0, mx - 3 + emu.OFF):mx + 14 + emu.OFF] = False
d = int(((a != b) & mask).sum())
print('modal', e.m[0xBC], 'bezaras utan eltero pixelek:', d, 'OK' if d == 0 else 'HIBA')
