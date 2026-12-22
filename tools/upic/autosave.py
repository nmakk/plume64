#!/usr/bin/env python3
"""autosave.py : Prefs > Autosave (26f-U). After typing, 30 s without any input : one Quick save (F1 : the classic
called with File item 4) ; none with Autosave off ; none while keys keep coming."""
import emu, struct, sys
from emu import K
N0 = 3000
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
calls = []
def step(orig=e.step):
    m = e.mpu
    if m.pc == 0x0100:
        nb = emu.const('NEWBUF'); calls.append((ram[nb], ram[nb + 1]))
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
key('o', 'CTRL'); idle(); e.run_frames(100)
def typed_wait(frames, mid_key=False):
    del calls[:]
    key('x')
    if mid_key:
        for i in range(frames // 600):
            for k in range(6): e.run_frames(100)
            key('RIGHT')
    else:
        for i in range(frames // 100):
            e.run_frames(100); ram[0xF5] = (ram[0xF5] + 3) & 255     # (zr_frm : the loop takes more frames now and then, as on the machine)
    return [c for c in calls if c == (0, 4)]
qs = typed_wait(1700)
check('30 s idle : a quick save', len(qs) == 1, '%s' % calls)
qs = typed_wait(1000)
check('20 s idle : none yet', len(qs) == 0, '%s' % calls)
qs = typed_wait(2400, True)
check('keys every 12 s : none', len(qs) == 0, '%s' % calls)
ram[L['au_off']] = 1
qs = typed_wait(1700)
check('Autosave off : none', len(qs) == 0, '%s' % calls)
print('failures:', fails)
sys.exit(1 if fails else 0)
