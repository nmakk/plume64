#!/usr/bin/env python3
"""bdeltest.py [size] : deleting a selection that reaches beyond the text window (26d bdel). A document of `size` bytes
comes in through the simulated classic (Open) ; then Select all + typing, partial deletes, Cut / Paste, Undo, and Bold on
a far selection (a message, nothing changes). The REU document is compared with the expected text after each step."""
import emu, struct, sys
from emu import K
N0 = int(sys.argv[1]) if len(sys.argv) > 1 else 30000
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
w3 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
body = b''.join(b'Line %06d of the big document, with some words to fill it up.\r' % i for i in range(N0 // 64 + 1))[:N0]
WIN = 2000
def classic(e):
    r = e.reu; se = w3('suf_end')
    win = body[:WIN]; suf = body[WIN:]
    r[0x31000:0x31000 + len(win)] = win
    r[0x40000 + se - len(suf):0x40000 + se] = suf
    r[0x30002] = 3
    r[0x30004:0x3000C] = struct.pack('<II', 0, len(suf)); r[0x30020:0x30024] = struct.pack('<HH', len(win), 0)
    r[0x3000C:0x30020] = bytes(20); r[0x30024:0x3002C] = bytes(8); r[0x3002C] = 0
    r[0x30032:0x30032 + 28] = b'big.txt'.ljust(28, b'\0')
def step(orig=e.step):
    m = e.mpu
    if m.pc == 0x0100:
        classic(e); m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1; m.sp = (m.sp + 2) & 255; ram[1] = 0x35
        return
    orig()
e.step = step
def doc():
    wb, dl, sl, se = w3('win_base'), w('doclen'), w3('suf_len'), w3('suf_end')
    return bytes(e.reu[0x40000:0x40000 + wb]) + bytes(ram[0xD000:0xD000 + dl]) + bytes(e.reu[0x40000 + se - sl:0x40000 + se])
def idle(n=4000):
    for i in range(n):
        e.run_frames(5)
        if ram[L['quiet']] == 0 and ram[L['ovl_cur']] not in (6, 10) and ram[L['kq_h']] == ram[L['kq_t']]: break
    e.run_frames(10)
def key(*k): e.press([K[x] for x in k]); idle()
fails = 0
def check(name, exp):
    global fails
    d = doc(); ok = d == exp
    if not ok:
        fails += 1
        x = next((k for k in range(min(len(d), len(exp))) if d[k] != exp[k]), min(len(d), len(exp)))
        print('   first diff at', x, d[x:x + 30], exp[x:x + 30])
    print('%-34s len %6d (exp %6d) wb %6d cur %4d %s' % (name, len(d), len(exp), w3('win_base'), w('cursor'), 'OK' if ok else 'FAIL'), flush=True)
    if not ok: e.snapshot('/tmp/bdel_%s.png' % name.split()[0])
e.run_frames(60); ram[L['has_cls']] = 1
print('u_cap', w3('u_cap'))
key('o', 'CTRL'); check('open', body)
# 1. Select all, Bold : the message, nothing changes
key('a', 'CTRL'); key('F3'); dlg = ram[L['ovl_cur']]; key('RET'); check('bold far (msg ovl %d)' % dlg, body)
# 2. Select all, Delete : everything goes ; Undo brings it back
key('a', 'CTRL'); key('DEL')
if ram[L['ovl_cur']] == 7: key('RET')            # too large to undo : yes
check('selall delete', b'')
# undo through the Edit menu (item 0)
def menu(mi, it):
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(mi): e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(it): e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); idle()
menu(1, 0)
if ram[L['ovl_cur']] == 7: key('RET')
big = len(body) + 700 > w3('u_cap')
check('undo' + (' (no undo : too large)' if big else ''), b'' if big else body)
if big: print('failures:', fails); sys.exit()
# 3. Select all, shift+up 10 lines (the anchor far above) : typing replaces it
key('a', 'CTRL')
for _ in range(10): e.press([K['CBM'], K['LSHIFT'], K['DOWN']], hold=1, idle=1)
idle()
c = w3('win_base') + w('cursor')
key('x'); check('partial typed over', b'x' + body[c:])
menu(1, 0); check('undo typing', body[c:])
key('z', 'CTRL'); check('undo delete', body)
# 4. Cut a far selection, then Paste it back
key('a', 'CTRL'); key('x', 'CTRL'); check('cut all', b'')
key('v', 'CTRL'); check('paste back', body)
print('failures:', fails)
