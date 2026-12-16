#!/usr/bin/env python3
"""menutest.py [menu] [sel] : every item of one menu (or all) through the keyboard (RUN/STOP, cursor keys, RETURN) ; after each
one the program must still run (frames go on) and the picture must equal a full redraw. Dialogs are closed with RUN/STOP /
RETURN. With `sel`, a few characters are selected (C= + right) before each item. The classic is simulated at the $0100 stub as a cancelled command (nothing changes)."""
import emu, sys
from emu import K
e = emu.Emu()
L = emu.lbl; ram = e.mem.ram; m = e.mpu
calls = []
def step(orig=e.step):
    if m.pc == 0x0100:
        r = e.reu; calls.append((r[0x30000], r[0x30001]))
        r[0x30002] = 0                               # cancelled
        m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1
        m.sp = (m.sp + 2) & 255; ram[1] = 0x35
        return
    orig()
e.step = step
e.run_frames(60)
if 'has_cls' in L: ram[L['has_cls']] = 1
def w(n): return ram[L[n]] | ram[L[n] + 1] << 8
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
NITEMS = [7, 13, 9, 8, 4, 4, 8, 5]       # File Edit Style Color Align Print Table ?
def settle(n=40):
    for _ in range(n):
        e.run_frames(1, limit=8_000_000)
        if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']]: break
menus = [int(sys.argv[1])] if len(sys.argv) > 1 else range(len(NITEMS))
SEL = 'sel' in sys.argv
for _ in range(3): e.press([K['DOWN']]); e.run_frames(2)
fails = 0
for mi in menus:
    for it in range(NITEMS[mi]):
        f0 = e.frames if hasattr(e, 'frames') else 0
        nc = len(calls); dl0 = w('doclen')
        try:
            if SEL:
                for _ in range(6): e.press([K['CBM'], K['RIGHT']]); e.run_frames(2)
                settle(20)
            e.press([K['STOP']]); e.run_frames(4)
            for _ in range(mi): e.press([K['RIGHT']]); e.run_frames(2)
            for _ in range(it): e.press([K['DOWN']]); e.run_frames(2)
            e.press([K['RET']]); settle(60)
            for _ in range(3):
                if ram[L['ovl_cur']] in (7, 8): e.press([K['STOP']]); settle(60)
            settle(60); e.run_frames(30)
        except Exception as x:
            print('menu %d item %d : HANG %s' % (mi, it, x), flush=True); fails += 1; break
        call(L['ptr_hide']); call(L['cur_hide'])
        a = e.indices().copy()
        call(L['draw_view'])
        d = int((a != e.indices()).sum())
        call(L['cur_show']) if 'cur_show' in L else None
        call(L['ptr_show'])
        ok = d == 0
        print('menu %d item %d : ovl %d, doclen %d->%d, classic %s, diff %d %s' % (mi, it, ram[L['ovl_cur']], dl0, w('doclen'),
              calls[nc:] or '-', d, 'OK' if ok else 'FAIL'), flush=True)
        if not ok:
            fails += 1; e.snapshot('/tmp/menufail_%d_%d.png' % (mi, it))
print('failures:', fails)
