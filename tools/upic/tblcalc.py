"""tblcalc.py : 26f-U tables : Table > Recalculate. "=formula=result" cells, 2 decimals, A1 names, SUM, + - * / ( )."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode('latin1') for c in cells) + b'\r'
T = [25, 25, 26]
rows = [['Item', 'Price', 'Qty'], ['Apple', '12,50', '2'], ['Pear', '30', '1'],
        ['Sum', '=SUM(B2:B3)', '=B2*C2+B3*C3'], ['x', '=(B2+B3)/C2', '=-B2-1,5'], ['y', '=B9', '=Q1+'],
        ['old', '=SUM(B2:B3)=42,50', '\xca=B2+1'], ['rtf', '=B2*2  9,99', ' =B2 + 1']]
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
check('an older "=f=r" cell : its formula kept', res(7, 1) == b'42,50' and cells.get((7, 1), b'').endswith(b' =SUM(B2:B3)'), cells.get((7, 1)))
check('a cell read from a Word field "=f r" : its formula', res(8, 1) == b'25,00' and cells.get((8, 1), b'').endswith(b' =B2*2'), cells.get((8, 1)))
check('a typed formula after a space, with spaces : whole', res(8, 2) == b'13,50', cells.get((8, 2)))
check('a coloured formula cell : its colour kept', res(7, 2) is None and cells.get((7, 2), b'')[:1] == b'\xca' and cells.get((7, 2), b'')[1:].split(b' =')[0] == b'=13,50', cells.get((7, 2)))
firsts = []; prev = None
for l in t.split(b'\r'):
    if l.startswith(C) and prev is not None and prev.startswith(B): firsts.append(l)
    prev = l
check('a formula cell : the result alone on its first line', all(b' =' not in l for l in firsts), [l for l in firsts if b' =' in l][:2])
check('the table whole', all(l.count(C) == 3 for l in t.split(b'\r') if l.startswith(C)))
e.snapshot('/tmp/tblcalc.png', 1)
a0 = e.indices().copy()
ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250    # Recalculate again : nothing changes
e.press([K['STOP']]); e.run_frames(4)
for _ in range(6): e.press([K['RIGHT']]); e.run_frames(2)
for _ in range(8): e.press([K['DOWN']]); e.run_frames(2)
e.press([K['RET']]); e.run_frames(120)
check('Recalculate again : the same text', txt() == t)
nl = ram[L['nlines']]; LSL = emu.const('LSL'); LSH = emu.const('LSH')
def row_line(tag):
    nl = ram[L['nlines']]; t = txt(); st = [ram[LSL + i] | ram[LSH + i] << 8 for i in range(nl)]
    return next(i for i in range(nl) if t[st[i]:st[i] + 1 + len(tag)] == C + tag)
def click(x, ly):
    ram[L['m_x']] = x & 255; ram[L['m_x'] + 1] = x >> 8; ram[L['m_y']] = 24 + ly * 10 - w('vp') + 4
    e.btn = 1; e.run_frames(8); e.btn = 0; e.run_frames(30)
X0 = emu.const('TX0') - 2
ly = row_line(b'Sum')
click(X0 + 20, 0)                                   # (out of the table first : no cell's formula shown)
yf = 24 + (ly + 1) * 10 - w('vp')                   # the formula line under the result
h = e.indices().copy()
check('the formulas hidden (the cursor row too)', ram[L['tb_fr0']] == 255)
click(X0 + 100 + 30, ly)                            # on the number of B (Sum)
a1 = e.indices().copy()
check('a click on its number : that cell opened', ram[L['tb_fr0']] == ly and ram[L['tb_fcol']] == 1, (ram[L['tb_fr0']], ly, ram[L['tb_fcol']]))
check('... its formula drawn, the cell beside not', (h[yf:yf + 10, X0 + 100:X0 + 200] != a1[yf:yf + 10, X0 + 100:X0 + 200]).sum() > 30
      and (h[yf:yf + 10, X0 + 210:X0 + 300] != a1[yf:yf + 10, X0 + 210:X0 + 300]).sum() == 0)
e.snapshot('/tmp/tblcalc2.png', 1)
click(X0 + 100 + 40, ly)                            # inside the opened cell : kept
check('a click inside the opened cell : still open', ram[L['tb_fr0']] == ly, (ram[L['tb_fr0']], ram[L['hc_r0']], ram[L['hc_c']], ram[L['hc_x']], w('hc_p'), w('cursor'), ram[L['tb_fcol']]))
click(X0 + 20, row_line(b'Apple'))                  # elsewhere : closed
check('a click in a cell without a formula : nothing opened', ram[L['tb_fr0']] == 255)
check('a click elsewhere : closed, hidden again', ram[L['tb_fr0']] == 255 and (h[yf:yf + 10, X0 + 100:X0 + 200] != e.indices()[yf:yf + 10, X0 + 100:X0 + 200]).sum() == 0)
print('failures:', fails)
sys.exit(fails != 0)
