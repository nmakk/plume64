"""tblbold.py : 26f-U tables : a bold cell's long word (a formula) wraps by the bold widths (1 wider a letter, as drawn) :
no line of it wider than the cell (before : measured plain, its end clipped unseen)."""
import sys
sys.path.insert(0, '.')
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c for c in cells) + b'\r'
T = [19, 19, 19, 19]
word = b'=sum(' + b'm' * 30 + b')'                  # (wide letters : plain and bold break apart)
doc = b'Hi.\r' + border(T) + content([word, b'x', b'y', b'z']) + border(T) + b'After.\r'
path = '/tmp/tblbold_doc.bin'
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
    global fails; fails += not ok; print('%-60s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info))
e.run_until('loop'); p = doc.index(word); setw('anchor', p); setw('cursor', p + len(word))
e.run_frames(3); e.press([K['F3']]); e.run_frames(20)          # the word selected, Bold : the row rewrapped
t = txt(); ls = t.split(b'\r')
row = []
for l in ls[ls.index(next(l for l in ls if l.startswith(B))) + 1:]:
    if not l.startswith(C): break
    row.append(l)
first = [l.split(C)[1] for l in row]                                  # the first cell, line by line
ST = lambda f: bytes(c for c in f if c >= 32 and c < 0xC0)            # (its letters, no markers)
inner = 304 * 19 // 76 - 6                                     # (a 19-unit cell : 76 px, its text 70 : edge + 3 each side)
def width(s, bold=1): return sum(ram[FW + c - 32] + bold for c in s if c >= 32 and c < 0xC0)
got = b''.join(ST(f) for f in first)
check('the word kept whole in the cell', word in got or got.startswith(word), (first, got))
check('wrapped : more than one line', len([f for f in first if ST(f)]) > 1, first)
wide = [(f, width(ST(f))) for f in first if width(ST(f)) > inner]
check('no line wider than the cell (bold widths)', not wide, (wide, inner))
print('failures:', fails); sys.exit(1 if fails else 0)
