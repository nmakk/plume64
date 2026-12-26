#!/usr/bin/env python3
"""tblstat.py : (fix80) the status bar's page field after a table cell : while the pages are still being counted ("Page ~"),
leaving a table showed the cell's "A2 in A1-B2" on (pg_upd writes "Page ~" once only)."""
import emu, struct, sys
from emu import K
N0 = int(sys.argv[1]) if len(sys.argv) > 1 else 300000
LONG = len(sys.argv) > 2
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
w3 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
PAR = 12
BO = bytes([0xBE, 0x22, 0x20 + 38, 0x20 + 38]) + b'\r'
body = BO + b'\xbfa1\xbfb1\r' + BO + b'\xbfa2\xbfb2\r' + BO + b''.join((b'Line %06d\r' % i) for i in range(N0 // PAR))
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
key('DOWN'); key('RIGHT')
incell = pgs()
check('in a cell : the cell', ' in A1-' in incell, repr(incell))
for i in range(6): key('DOWN')
check('pages still being counted', ram[L['ix_go']] != 0 and tot() == 0, (ram[L['ix_go']], tot()))
e.run_frames(20)
check('out of the table : "Page ~"', pgs() == 'Page ~', repr(pgs()))
wait_index(60000); idle(); e.run_frames(30)
check('counted : the page', pgs().startswith('1/') or pgs().startswith('Page 1/'), repr(pgs()))
print('failures:', fails); sys.exit(fails > 0)
