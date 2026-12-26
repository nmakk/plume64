#!/usr/bin/env python3
"""coltype.py : (fix81) CTRL+1..8 / F3 at the document's end, no selection (26d : the character before the cursor
changes) : the typing style follows it and the next letters get it. The bytes past the document's end are junk
markers on purpose : the B I U update read the byte at the cursor at the end, so a junk marker made the typing
style junk (CTRL+3 typed one red letter, then black)."""
import emu, sys
from emu import K
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
e.run_frames(60)
dl = lambda: ram[L['doclen']] | ram[L['doclen'] + 1] << 8
def key(*k, n=8): e.press([K[x] for x in k]); e.run_frames(n)
def mk_state(b):
    return (b & 0x3F) | 0x40 if b >= 0xC0 else None
fails = 0
def check(name, ok, info=''):
    global fails
    fails += not ok
    print('%-40s %s %s' % (name, 'OK' if ok else 'FAIL', info), flush=True)
cases = [('CTRL+%d' % (i + 1), ('CTRL', str(i + 1)), 0x40 | i << 3) for i in range(8)]
for junk in (0xF6, 0xD8, 0x11):
    for name, keys, want in cases[1:3] + cases[6:7]:
        key('CTRL', 'a', n=30); key('DEL', n=60)
        key('a'); key('b')
        for i in range(dl(), dl() + 40): ram[0xD000 + i] = junk
        key(*keys, n=20)
        key('c'); key('d')
        d = bytes(ram[0xD000:0xD000 + dl()])
        st = 0; got = []
        for b in d:
            s = mk_state(b)
            if s is not None: st = s
            elif b in b'abcd': got.append((chr(b), st))
        ok = got == [('a', 0), ('b', want), ('c', want), ('d', want)]
        check('%s, junk %02X after the end' % (name, junk), ok, '' if ok else d.hex(' '))
# (fix82) at a line's end with text after it (the letter before the cursor restyled, its old style back after it) and
# in the middle of a line (the letter under the cursor) : the next letters typed get the new style
def styled():
    d = bytes(ram[0xD000:0xD000 + dl()]); st = 0; got = []
    for b in d:
        s = mk_state(b)
        if s is not None: st = s
        elif 0x10 <= b <= 0x17: st = b & 7
        elif 0x20 <= b < 0x80: got.append((chr(b), st))
    return got, d
for name, keys, want in cases[2:3] + [('F3 (bold)', ('F3',), 0x01)]:
    key('CTRL', 'a', n=30); key('DEL', n=60)
    key('a'); key('b'); key('RET'); key('x'); key('y')
    for i in range(3): key('LSHIFT', 'RIGHT')
    key(*keys, n=20); key('c'); key('d')
    got, d = styled()
    ok = got == [('a', 0), ('b', want), ('c', want), ('d', want), ('x', 0), ('y', 0)]
    check('%s at a line end' % name, ok, '' if ok else d.hex(' '))
    key('CTRL', 'a', n=30); key('DEL', n=60)
    key('a'); key('b'); key('e'); key('LSHIFT', 'RIGHT')
    key(*keys, n=20); key('c'); key('d')
    got, d = styled()
    ok = got == [('a', 0), ('b', 0), ('c', want), ('d', want), ('e', want)]
    check('%s in the middle of a line' % name, ok, '' if ok else d.hex(' '))
print('failures:', fails); sys.exit(fails > 0)
