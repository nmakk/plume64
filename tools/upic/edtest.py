#!/usr/bin/env python3
"""Editing test : after keys the incrementally drawn picture must equal a full layout + redraw."""
import emu, numpy as np
from emu import K
e = emu.Emu(); e.run_frames(40)
L = emu.lbl; ram = e.mem.ram; m = e.mpu
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr; n = 0
    while m.pc != 0xFFF0:
        e.step(); n += 1; assert n < 20_000_000
    m.pc = sv; m.sp = sp
def w(n): return ram[L[n]] | ram[L[n] + 1] << 8
def settle():
    for _ in range(200):
        e.run_frames(1)
        if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']] and ram[L['ui_dirty']] == 0 and ram[0x2FE] == 0xFF: break
    e.run_frames(2)
def check(name):
    settle()
    call(L['ptr_hide']); call(L['cur_hide'])
    a = e.indices().copy()
    TB = (emu.const("LSL"), emu.const("LSH"), emu.const("LSTY")); lines = [list(ram[b:b + emu.const("MAXL") + 2]) for b in TB]; n0 = ram[L['nlines']]
    m.a = 0; call(L['ovl_use']); call(L['layout_all'])     # (OV_ED)
    same = (n0 == ram[L['nlines']]) and all(lines[k][:n0 + 1] == list(ram[TB[k]:TB[k] + n0 + 1]) for k in range(3))
    call(L['draw_view'])
    b = e.indices()
    d = int((a != b).sum())
    print('%-28s lines %3d len %4d cur %4d vp %4d  layout %s  pixels %d %s' % (name, ram[L['nlines']], w('doclen'), w('cursor'), w('vp'),
          'same' if same else 'DIFF', d, 'OK' if d == 0 and same else 'FAIL'))
    return d == 0 and same
bad = 0
bad += not check('start')
for ch in 'hello ': e.press([K[ch]])
bad += not check('typing "hello "')
e.press([K['RET']]); bad += not check('Return')
for ch in 'abc': e.press([K[ch]])
for _ in range(5): e.press([K['DEL']])
bad += not check('DEL x5')
for _ in range(9): e.press([K['DOWN']])
for _ in range(12): e.press([K['RIGHT']])
bad += not check('down 9 right 12')
for ch in 'zzz zzz zzz zzz zzz zzz zzz': e.press([K[ch]])
bad += not check('long typing (wrap)')
for _ in range(30): e.press([K['DOWN']], hold=1, idle=1)
bad += not check('down 30 (scroll)')
for _ in range(25): e.press([K['DOWN'], K['LSHIFT']], hold=1, idle=1)
bad += not check('up 25')
e.press([K['DOWN'], K['CBM']]); e.press([K['RIGHT'], K['CBM']]); e.press([K['RIGHT'], K['CBM']])
bad += not check('C= selection')
e.press([K['a']]); bad += not check('type over selection')
e.press([K['LEFT'], K['CTRL']]); bad += not check('theme')
print('failures:', bad)
e.snapshot('/tmp/ed.png')
