#!/usr/bin/env python3
"""altype.py : (fix82) RETURN in an aligned paragraph : the new paragraph keeps the alignment (justify, centre, right ;
at the end, in the middle, empty paragraphs) ; left stays without a code ; undo all and redo all give the same texts."""
import emu, sys
from emu import K
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
e.run_frames(60)
dl = lambda: ram[L['doclen']] | ram[L['doclen'] + 1] << 8
doc = lambda: bytes(ram[0xD000:0xD000 + dl()])
def key(*k, n=8): e.press([K[x] for x in k]); e.run_frames(n)
fails = 0
def check(name, ok, info=''):
    global fails
    fails += not ok
    print('%-40s %s %s' % (name, 'OK' if ok else 'FAIL', info), flush=True)
for al, code in (('F7', 0x09), ('F3', 0x0B), ('F5', 0x0C), ('F1', None)):
    key('CTRL', 'a', n=30); key('DEL', n=60)
    key('a'); key('b')
    key('CBM', al, n=20)
    start = doc()
    key('RET', n=20); key('c'); key('RET', n=20); key('RET', n=20); key('d')
    key('LSHIFT', 'RIGHT'); key('RET', n=20)
    c = bytes([code]) if code else b''
    want = c + b'ab\r' + c + b'c\r' + c + b'\r' + c + b'\r' + c + b'd'
    check('C=+%s : new paragraphs' % al, doc() == want, doc().hex(' '))
    end = doc()
    seen = []
    for i in range(14):
        key('CTRL', 'z', n=30); seen.append(doc())
        if doc() == start: break
    check('C=+%s : undo back to the start' % al, doc() == start, ' / '.join(x.hex(' ') for x in seen[-3:]))
    for i in range(len(seen)): key('CTRL', 'y', n=30)
    check('C=+%s : redo all' % al, doc() == end, doc().hex(' '))
print('failures:', fails); sys.exit(fails > 0)
