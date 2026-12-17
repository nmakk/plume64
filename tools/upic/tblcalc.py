"""tblcalc.py : 26f-U tables : Table > Recalculate. "=formula=result" cells, 2 decimals, A1 names, SUM, + - * / ( )."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode() for c in cells) + b'\r'
T = [25, 25, 26]
rows = [['Item', 'Price', 'Qty'], ['Apple', '12,50', '2'], ['Pear', '30', '1'],
        ['Sum', '=SUM(B2:B3)', '=B2*C2+B3*C3'], ['x', '=(B2+B3)/C2', '=-B2-1,5'], ['y', '=B9', '=Q1+']]
doc = b'Above.\r' + border(T) + b''.join(content(r) + border(T) for r in rows) + b'Below.\r'
with open('/tmp/tblcalc_doc.bin', 'wb') as f: f.write(doc)
emu.DOC0 = '/tmp/tblcalc_doc.bin'
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
e.run_frames(100)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
TX = emu.const('TEXT'); txt = lambda: bytes(ram[TX:TX + w('doclen')])
def key(*k): e.press([K[x] for x in k]); e.run_frames(6)
key('DOWN')                                         # into the table
ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
e.press([K['STOP']]); e.run_frames(4)
for _ in range(6): e.press([K['RIGHT']]); e.run_frames(2)
for _ in range(8): e.press([K['DOWN']]); e.run_frames(2)
e.press([K['RET']]); e.run_frames(120)
t = txt()
cells = {}
r = 0
for l in t.split(b'\r'):
    if l.startswith(B): r += 1; continue
    if l.startswith(C):
        for c, p in enumerate(l.split(C)[1:]): cells[(r, c)] = cells.get((r, c), b'') + p
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-40s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
def res(r, c): v = cells.get((r, c), b''); return v[1:].split(b' =')[0] if v.startswith(b'=') else None
check('SUM(B2:B3) = 42,50', res(4, 1) == b'42,50', cells.get((4, 1)))
check('B2*C2+B3*C3 = 55,00', res(4, 2) == b'55,00', cells.get((4, 2)))
check('(B2+B3)/C2 = 21,25', res(5, 1) == b'21,25', cells.get((5, 1)))
check('-B2-1,5 = -14,00', res(5, 2) == b'-14,00', cells.get((5, 2)))
check('B9 (outside) = 0,00', res(6, 1) == b'0,00', cells.get((6, 1)))
check('Q1+ : an error ?', res(6, 2) == b'?', cells.get((6, 2)))
check('the table whole', all(l.count(C) == 3 for l in t.split(b'\r') if l.startswith(C)))
e.snapshot('/tmp/tblcalc.png', 1)
a0 = e.indices().copy()
ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250    # Recalculate again : nothing changes
e.press([K['STOP']]); e.run_frames(4)
for _ in range(6): e.press([K['RIGHT']]); e.run_frames(2)
for _ in range(8): e.press([K['DOWN']]); e.run_frames(2)
e.press([K['RET']]); e.run_frames(120)
check('Recalculate again : the same text', txt() == t)
key('DOWN', 'LSHIFT'); key('DOWN', 'LSHIFT'); e.run_frames(10)  # up into another row : its formulas shown, the old row's hidden
a1 = e.indices()
d = (a0 != a1).nonzero()[0]
check('another row : the picture changes in both rows', len(d) and d.min() < d.max() - 15, (d.min() if len(d) else None, d.max() if len(d) else None))
e.snapshot('/tmp/tblcalc2.png', 1)
print('failures:', fails)
sys.exit(fails != 0)
