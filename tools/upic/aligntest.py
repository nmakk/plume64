#!/usr/bin/env python3
"""aligntest.py [size] : alignment of a selection that reaches beyond the text window (26d set_align_). A document of
`size` bytes (one paragraph per line) comes in through the simulated classic ; Select all + Justify must put the code at
every paragraph start, Left must take them all off again ; a small selection inside the window is aligned and undone."""
import emu, struct, sys
from emu import K
N0 = int(sys.argv[1]) if len(sys.argv) > 1 else 30000
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
w3 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
body = b''.join((b'\xbe\x22FF\r\xbfa\xbfb\r\xbe\x22FF\r' if i % 40 == 20 else b'') + b'Line %06d of the big document, with some words to fill it up.\r' % i for i in range(N0 // 64 + 1))[:N0]
body = body[:body.rindex(b'\r') + 1]               # (fix53 : short table rows in it : no code before $BE / $BF)
AL_J, AL_C = 0x09, 0x0B
WIN = 2000
def classic(e):
    r = e.reu; se = w3('suf_end')
    if r[0x30001] == 97: r[0x30002] = 0; return         # (the settings saved : the document stays, as with the real classic)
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
def idle(n=6000):
    for i in range(n):
        e.run_frames(5)
        if ram[L['quiet']] == 0 and ram[L['ovl_cur']] not in (4, 6, 10) and ram[L['kq_h']] == ram[L['kq_t']]: break
    e.run_frames(10)
def key(*k): e.press([K[x] for x in k]); idle()
def menu(mi, it):
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(mi): e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(it): e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); idle()
fails = 0
def check(name, exp):
    global fails
    d = doc(); ok = d == exp
    if not ok:
        fails += 1
        x = next((k for k in range(min(len(d), len(exp))) if d[k] != exp[k]), min(len(d), len(exp)))
        print('   first diff at', x, d[x:x + 30], exp[x:x + 30])
    print('%-30s len %6d (exp %6d) wb %6d cur %4d anchor %5d %s' % (name, len(d), len(exp), w3('win_base'), w('cursor'), w('anchor'), 'OK' if ok else 'FAIL'), flush=True)
def with_code(text, code, lo=0, hi=None):
    """the code at the start of the paragraphs that meet [lo, hi]"""
    paras = text.split(b'\r'); out = []; p = 0
    hi = len(text) if hi is None else hi
    for k, s in enumerate(paras):
        last = k == len(paras) - 1
        meets = p <= hi and p + len(s) >= lo and not (last and s == b'') and s[:1] not in (b'\xbe', b'\xbf')
        out.append((bytes([code]) if meets else b'') + s)
        p += len(s) + 1
    return b'\r'.join(out)
e.run_frames(60); ram[L['has_cls']] = 1
key('o', 'CTRL'); check('open', body)
# 1. Select all, Justify (the whole document, no journal : big), then Left
key('a', 'CTRL'); menu(4, 3)
if ram[L['ovl_cur']] == 7: key('RET')
check('select all + justify', with_code(body, AL_J))
print('   selection kept :', w('anchor') != 0xFFFF, 'agl', w3('agl'))
key('a', 'CTRL'); menu(4, 0); check('select all + left', body)
# 2. Three paragraphs in the window (C= + down), Centre, Undo
for _ in range(12): e.press([K['LSHIFT'], K['DOWN']]); e.run_frames(2)
for _ in range(5): e.press([K['CBM'], K['DOWN']]); e.run_frames(2)
idle()
lo = w3('win_base') + min(w('cursor'), w('anchor')); hi = w3('win_base') + max(w('cursor'), w('anchor')) - 1
menu(4, 1); check('centre 3 paragraphs', with_code(body, AL_C, lo, hi))
n = 0                                   # (26d : one undo step per paragraph code)
while doc() != body and n < 6: key('z', 'CTRL'); n += 1
check('undo x%d' % n, body)
print('failures:', fails)
