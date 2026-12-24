"""tblfont.py : 26f-U tables : a font change rewraps the table rows in the window (the cells laid out for the small font :
too wide for the large one, the ends were clipped unseen) ; the cursor stays on its character ; numbers kept whole."""
import sys
sys.path.insert(0, '.')
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c for c in cells) + b'\r'
T = [19, 19, 19, 19]
doc = (b'Before the table.\r' + border(T) + content([b'sorsz\xa8m', b'122', b'122', b'122']) + border(T)
       + content([b'mmmmmmmmm', b'232343899', b'346356', b'3454345']) + border(T)
       + content([b'x', b'=232344021 =sum(above)', b'y', b'z']) + border(T) + b'After the table.\r')
path = '/tmp/tblfont_doc.bin'
with open(path, 'wb') as f_: f_.write(doc)
emu.DOC0 = path
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
e.run_frames(100)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def setw(n, v): ram[L[n]] = v & 255; ram[L[n] + 1] = v >> 8
TX = emu.const('TEXT'); txt = lambda: bytes(ram[TX:TX + w('doclen')])
FW = emu.const('FONT')
fails = 0
def check(name, ok, info=''):
    global fails; fails += not ok; print('%-62s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info))
def small():                                        # Prefs > Small font
    e.press([K['STOP']]); e.run_frames(4); e.press([K['LSHIFT'], K['RIGHT']]); e.run_frames(2)
    for _ in range(5): e.press([K["LSHIFT"], K["DOWN"]]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(60)
if ram[L['d_small']] != 1: small()
e.run_until('loop'); p = txt().index(b'After') + 3; setw('cursor', p); setw('anchor', p); e.run_frames(5)
def cells(t): return [c for l in t.split(b'\r') if l.startswith(C) for c in l.split(C)[1:]]
def width(s): return sum(ram[FW + c - 32] for c in s if 32 <= c < 0xC0)
ST = lambda c: bytes(x for x in c if 32 <= x < 0xC0)
t0 = txt()
small()
check('the large font now', ram[L['d_small']] == 0, ram[L['d_small']])
t1 = txt()
wide = [(c, width(c)) for c in cells(t1) if width(c) > 70]
check('no cell line wider than its cell (large font)', not wide, wide)
def j(t):                                           # each cell's text, its lines joined, row by row
    out, row = [], None
    for l in t.split(b'\r'):
        if l.startswith(B):
            if row: out += [ST(x).replace(b' ', b'') for x in row]
            row = None
        elif l.startswith(C):
            ps = l.split(C)[1:]
            row = ps if row is None else [a + b for a, b in zip(row, ps)]
    return out
check('the cells\' text kept (letters, digits)', j(t1) == j(t0), (j(t0), j(t1)))
check('the cursor still on the same character', t1[w('cursor') - 3:w('cursor') + 2] == b'After'[:5] and t1.index(b'After') + 3 == w('cursor'), (w('cursor'), t1[w('cursor') - 5:w('cursor') + 5]))
check('a long number wrapped, not cut', any(c == b'232343899'[:len(c)] and len(c) < 9 for c in cells(t1)) or not any(width(c) > 70 for c in cells(t1)), cells(t1))
print('failures:', fails); sys.exit(1 if fails else 0)
