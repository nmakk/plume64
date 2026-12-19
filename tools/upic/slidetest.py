#!/usr/bin/env python3
"""Window slide test : move through the whole document ; the window must always hold the document bytes
at win_base, the layout must equal a full layout, the picture a full redraw."""
import emu, sys
from emu import K
e = emu.Emu(); e.run_frames(60)
L = emu.lbl; ram = e.mem.ram; m = e.mpu
doc = open('doc0.bin', 'rb').read()
def w(n): return ram[L[n]] | ram[L[n] + 1] << 8
def w3(n): return ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr; n = 0
    while m.pc != 0xFFF0:
        e.step(); n += 1; assert n < 30_000_000
    m.pc = sv; m.sp = sp
def settle():
    for _ in range(300):
        e.run_frames(1)
        if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']] and ram[L['ui_dirty']] == 0: break
    e.run_frames(2)
def state(tag):
    settle()
    wb, dl, sl = w3('win_base'), w('doclen'), w3('suf_len')
    win = bytes(ram[0xD000:0xD000 + dl])
    ok_win = win == doc[wb:wb + dl] and wb + dl + sl == len(doc)
    call(L['ptr_hide']); call(L['cur_hide'])
    a = e.indices().copy()
    n0 = ram[L['nlines']]; t0 = [list(ram[(emu.const("LSL"), emu.const("LSH"), emu.const("LSTY"))[k]:(emu.const("LSL"), emu.const("LSH"), emu.const("LSTY"))[k] + n0 + 1]) for k in range(3)]
    m.a = 0; call(L['ovl_use']); call(L['layout_all'])     # (OV_ED)
    same = n0 == ram[L['nlines']] and all(t0[k] == list(ram[(emu.const("LSL"), emu.const("LSH"), emu.const("LSTY"))[k]:(emu.const("LSL"), emu.const("LSH"), emu.const("LSTY"))[k] + n0 + 1]) for k in range(3))
    call(L['draw_view'])
    d = int((a != e.indices()).sum())
    good = ok_win and same and d == 0
    print('%-14s wb %6d doclen %4d suf %6d lines %3d lb %4d cur %4d vp %4d | window %s layout %s pixels %d %s' % (
        tag, wb, dl, sl, n0, w3('lines_before'), w('cursor'), w('vp'), 'ok' if ok_win else 'BAD', 'same' if same else 'DIFF', d, 'OK' if good else 'FAIL'))
    return good
bad = 0
bad += not state('start')
for step in range(12):
    for _ in range(25): e.press([K['DOWN']], hold=1, idle=1)
    bad += not state('down %d' % ((step + 1) * 25))
for step in range(6):
    for _ in range(40): e.press([K['DOWN'], K['LSHIFT']], hold=1, idle=1)
    bad += not state('up %d' % ((step + 1) * 40))
print('failures:', bad)
e.snapshot('/tmp/slide.png')
