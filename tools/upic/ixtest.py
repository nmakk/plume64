#!/usr/bin/env python3
"""ixtest.py : the exact line number (26d line index). A document of one-line paragraphs ('Line 000123') comes in
through the simulated classic, so the line of every place and the total are known. Checked : the total once the
index is built ; after a jump to the end the number becomes exact ; after typing the index is built again."""
import emu, struct, sys
from emu import K
N0 = int(sys.argv[1]) if len(sys.argv) > 1 else 60000
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
w3 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
PAR = 12
body = b''.join((b'Line %06d\r' % i) if i != 500 else b'Markerhere1\r' for i in range(N0 // PAR))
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
e.run_frames(60); ram[L['has_cls']] = 1
key('o', 'CTRL')
total = len(body) // PAR + 1
f = wait_index(30000)
check('index built (total)', tot() == total, 'total %d (exp %d), %d frames' % (tot(), total, f))
key('a', 'CTRL')                                 # the cursor to the end (a jump : an estimate first)
f = wait_index(3000)
ln, ex = lineno()
check('then exact from the index', ex == 1 and ln == total, 'line %d (exp %d) exact %d, %d frames' % (ln, total, ex, f))
key('RIGHT')
for _ in range(3): key('DOWN', 'LSHIFT')
ln, ex = lineno()
check('three lines up', ex == 1 and ln == total - 3, 'line %d (exp %d)' % (ln, total - 3))
key('RET')                                       # a new line : the total grows by one once the index is built again
f = wait_index(30000)
check('after typing : total + 1', tot() == total + 1, 'total %d (exp %d), %d frames' % (tot(), total + 1, f))
e.press([K['f'], K['CTRL']]); idle()            # a jump into the middle : Find 'Marker' (paragraph 500)
e.press([K['m'], K['LSHIFT']]); e.run_frames(2)
for ch in 'arker': e.press([K[ch]]); e.run_frames(2)
e.press([K['RET']]); idle()
e.press([K['STOP']]); idle()
f = wait_index(3000)
ln, ex = lineno()
check('find in the middle : exact', ex == 1 and ln == 501, 'line %d (exp 501) exact %d, %d frames' % (ln, ex, f))
print('failures:', fails)
