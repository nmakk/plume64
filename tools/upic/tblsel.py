"""tblsel.py : 26f-U tables : a selection inside a cell stays in its column (keys, cut, copy)."""
import sys
sys.path.insert(0, '.')
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode() for c in cells) + b'\r'
T2 = [10, 66]                                       # (a narrow first column : one word a line, as the rewrap keeps it)
doc = (b'Before.\r' + border(T2) + content(['aaaa ', '1111 2222 3333']) + content(['bbbb ', '']) + content(['cccc ', ''])
       + content(['dddd ', '']) + content(['eeee', '']) + border(T2) + b'After.\r')
path = '/tmp/tblsel_doc.bin'
with open(path, 'wb') as f_: f_.write(doc)
emu.DOC0 = path
e = emu.Emu()
L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(100)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def setw(n, v): ram[L[n]] = v & 255; ram[L[n] + 1] = v >> 8
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-52s %s %s' % (name, 'OK' if ok else 'FAIL', info))
    fails += not ok
T = emu.const('TEXT')
txt = lambda: bytes(ram[T:T + w('doclen')])
def key(*k):
    e.press([K[x] for x in k]); e.run_frames(6)
def at(p):
    setw('anchor', 0xFFFF); setw('cursor', p); call(L['cursor_moved']); e.run_frames(3)
def col(p):                                         # the cell of position p in its line
    t = txt(); s = t.rindex(b'\r', 0, p) + 1
    return t[s:p].count(C) - 1
def menu(mn, i):
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(mn):
        e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(i):
        e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(30)
t = txt()
pa = t.index(b'aaaa')
at(pa); key('DOWN', 'CBM'); key('DOWN', 'CBM')
check('C= + down twice : the cursor stays in cell 1', col(w('cursor')) == 0 and t.index(b'cccc') <= w('cursor') <= t.index(b'cccc') + 5, (w('cursor'), col(w('cursor'))))
e.snapshot('/tmp/tblsel1.png', 1)
at(t.index(b'bbbb') + 4)
for _ in range(3): key('RIGHT', 'CBM')
check('C= + right past the piece : the next line of the cell', col(w('cursor')) == 0 and t.index(b'cccc') <= w('cursor') <= t.index(b'cccc') + 2, (w('cursor'), col(w('cursor')), t.index(b'cccc')))
at(t.index(b'eeee'))
for _ in range(3): key('RIGHT', 'LSHIFT', 'CBM')   # (cursor left : Shift + right)
check('C= + left past the piece : the line above, cell 1', col(w('cursor')) == 0 and w('cursor') <= t.index(b'dddd') + 5, (w('cursor'), col(w('cursor'))))
at(t.index(b'cccc')); key('RIGHT', 'CBM')
cx = w('cursor')                                    # (the drag : the mouse to cell 2 of the line below)
check('a selection : anchor in cell 1', w('anchor') == t.index(b'cccc'), w('anchor'))
at(pa); key('DOWN', 'CBM'); key('RIGHT', 'CBM'); key('RIGHT', 'CBM')
menu(2, 2)                                          # Style > Italic : only cell 1's pieces
t4 = txt(); ls4 = [l for l in t4.split(b'\r') if l.startswith(C)]
c2 = b''.join(l.split(C)[2] for l in ls4 if l.count(C) >= 2)
c1 = b''.join(l.split(C)[1] for l in ls4)
check('Italic on a cell selection : only cell 1 has markers', any(x < 0x20 for x in c1) and not any(x < 0x20 for x in c2), ls4)
check('Italic : the selection is the cell\'s again', w('anchor') != 0xFFFF and col(w('anchor')) == 0 and col(w('cursor')) == 0, (w('anchor'), w('cursor')))
e.snapshot('/tmp/tblsel2.png', 1)
menu(1, 0)                                          # Edit > Undo : one step
check('Undo : the italic gone in one step', txt() == t, txt()[8:60])
at(pa); key('DOWN', 'CBM')                          # 'aaaa bbbb ' + 'cccc ' ... (to the same x in the line below)
menu(1, 3)                                          # Edit > Copy
at(txt().index(b'After.') + 6); menu(1, 4)          # Edit > Paste after 'After.'
t2 = txt(); tail = t2[t2.index(b'After.') + 6:]
check('Copy : only cell 1\'s text', tail.startswith(b'aaaa') and b'cccc' not in tail and b'1111' not in tail and b'2222' not in tail and C not in tail, tail[:30])
t = txt()
at(t.index(b'aaaa')); key('DOWN', 'CBM'); key('DOWN', 'CBM'); key('RIGHT', 'CBM')
menu(1, 2)                                          # Edit > Cut
t3 = txt(); t3 = t3[:t3.index(b'After.')]
check('Cut : cell 2 untouched', all(x in t3.replace(C, b'') for x in (b'1111', b'2222', b'3333')), t3[:80])
check('Cut : cell 1\'s words gone, the table whole', b'aaaa' not in t3 and b'bbbb' not in t3 and t3.count(B) == t.count(B), t3[8:80])
print('failures:', fails)
sys.exit(fails != 0)
