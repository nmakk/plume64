#!/usr/bin/env python3
"""pgcount.py : the page in the status bar (26f-U, ix.s pg_upd). One-line paragraphs : 88 a page (each a whole print
line) ; then long paragraphs : a full screen line 55/64 of a print line. Checked : "Page ~" until counted, the total,
the page at the start and at the end, after typing counted again."""
import emu, struct, sys
from emu import K
N0 = int(sys.argv[1]) if len(sys.argv) > 1 else 60000
LONG = len(sys.argv) > 2
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
w3 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
PAR = 12
body = b''.join((b'Line %06d\r' % i) for i in range(N0 // PAR))
if LONG: body = b''.join((b'word ' * 400)[:-1] + b'\r' for i in range(N0 // 2000))
WIN = 2000
def classic(e):
    r = e.reu; se = w3('suf_end')
    win = body[:WIN]; suf = body[WIN:]
    r[0x31000:0x31000 + len(win)] = win
    r[0x40000 + se - len(suf):0x40000 + se] = suf
    r[0x30002] = 3
    r[0x30004:0x3000C] = struct.pack('<II', 0, len(suf)); r[0x30020:0x30024] = struct.pack('<HH', len(win), 0)
    r[0x3000C:0x30020] = bytes(20); r[0x30024:0x3002C] = bytes(8); r[0x3002C] = 0
    r[0x30032:0x30032 + 28] = b'lines.txt'.ljust(28, b'\0')
def step(orig=e.step):
    m = e.mpu
    if m.pc == 0x0100:
        classic(e); m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1; m.sp = (m.sp + 2) & 255; ram[1] = 0x35
        return
    orig()
e.step = step
def idle(n=4000):
    for i in range(n):
        e.run_frames(5)
        if ram[L['quiet']] == 0 and ram[L['kq_h']] == ram[L['kq_t']] and w('vp') == w('vt'): break
    e.run_frames(10)
def key(*k): e.press([K[x] for x in k]); idle()
def lineno():
    # lines_before + line_of(cursor) + 1, as the status shows it
    cur = w('cursor'); n = ram[L['nlines']]
    lsl = [ram[emu.const("LSL") + i] | ram[emu.const("LSH") + i] << 8 for i in range(n + 1)]
    k = max(i for i in range(n) if lsl[i] <= cur) if n else 0
    return w3('lines_before') + k + 1, ram[L['lines_exact']]
def tot(): return ram[L['ix_tot']] | ram[L['ix_tot'] + 1] << 8 | ram[L['ix_tot'] + 2] << 16
def wait_index(frames):
    for i in range(frames // 25):
        e.run_frames(25)
        if ram[L['ix_go']] == 0: return i * 25
    return -1
fails = 0
def check(name, ok, info=''):
    global fails
    fails += not ok
    print('%-34s %s %s' % (name, 'OK' if ok else 'FAIL', info), flush=True)
def pgs():
    off = L['sc_new'] - 0xC000
    if ram[L['ovl_cur']] == 1: b = bytes(ram[L['sc_new']:L['sc_new'] + 12])
    else:
        ra = ram[L['ovl_reu'] + 1] << 8 | ram[L['ovl_bank'] + 1] << 16
        b = bytes(e.reu[ra + off:ra + off + 12])
    return b[:b.index(0)].decode('latin-1') if 0 in b else repr(b)
e.run_frames(60); ram[L['has_cls']] = 1
key('o', 'CTRL')

f = wait_index(30000)
e.run_frames(10)
lines = tot()
print('lines', lines, 'frames', f, repr(pgs()))
if LONG:
    check('long paragraphs : 30 x 31 lines -> 9 pages', pgs() == 'Page 1/9', repr(pgs()))
    key('a', 'CTRL'); key('RIGHT'); wait_index(30000); idle(); e.run_frames(30)
    check('long : the end', pgs() == 'Page 9/9', repr(pgs()))
if not LONG:
    exp = -(-(N0 // PAR) // 88)
    e.run_frames(30)
    check('start', pgs() == 'Page 1/%d' % exp, repr(pgs()))
    key('a', 'CTRL'); key('RIGHT'); wait_index(30000); idle(); e.run_frames(30)
    check('end', pgs() == 'Page %d/%d' % (exp, exp), repr(pgs()))
    key('x'); idle(); wait_index(30000); idle(); e.run_frames(30)
    check('counted again', pgs() == 'Page %d/%d' % (exp, exp), repr(pgs()))
print('failures:', fails)
sys.exit(1 if fails else 0)
