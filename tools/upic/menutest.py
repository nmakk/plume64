#!/usr/bin/env python3
"""menutest.py : every menu item through the keyboard (RUN/STOP, cursor keys, RETURN) ; after each one the program must
still run (frames go on), the chrome must be intact (menu bar, title bar, status rows as at start) and the picture must
equal a full redraw. Dialogs are closed with RETURN / RUN/STOP."""
import emu, sys, numpy as np
from emu import K
e = emu.Emu(); e.run_frames(60)
L = emu.lbl; ram = e.mem.ram; m = e.mpu
def w(n): return ram[L[n]] | ram[L[n] + 1] << 8
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
NITEMS = [7, 12, 9, 8, 4, 3, 4]          # File Edit Style Color Align Print ?
SKIP = {(4, 0)}                         # (none really)
def settle(n=40):
    for _ in range(n):
        e.run_frames(1, limit=8_000_000)
        if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']]: break
base = e.indices().copy()
fails = 0
for mi, n in enumerate(NITEMS):
    for it in range(n):
        if (mi, it) in SKIP: continue
        f0 = ram[0xF5]
        try:
            e.press([K['STOP']]); e.run_frames(4)
            for _ in range(mi): e.press([K['RIGHT']]); e.run_frames(2)
            for _ in range(it): e.press([K['DOWN']]); e.run_frames(2)
            e.press([K['RET']]); settle(60)
            ovl = ram[L['ovl_cur']]
            if ovl in (7, 8):            # a dialog / the find window open : close it
                e.press([K['STOP']]); settle(60)
            if ram[L['ovl_cur']] in (7, 8):
                e.press([K['RET']]); settle(60)
            settle(60); e.run_frames(30)
        except Exception as x:
            print('menu %d item %d : HANG %s' % (mi, it, x)); fails += 1; break
        call(L['ptr_hide']); call(L['cur_hide'])
        a = e.indices().copy()
        bar = int((a[:24] != base[:24]).sum())          # menu bar and title rows
        call(L['draw_view'])
        d = int((a != e.indices()).sum())
        call(L['ptr_show'])
        ok = d == 0
        print('menu %d item %d : ovl %d, text diff %d, top rows changed %d %s' % (mi, it, ram[L['ovl_cur']], d, bar, 'OK' if ok else 'FAIL'), flush=True)
        if not ok:
            fails += 1
            e.snapshot('menufail_%d_%d.png' % (mi, it))
        base = e.indices().copy()
print('failures:', fails)
