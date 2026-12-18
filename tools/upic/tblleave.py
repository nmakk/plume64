"""tblleave.py : 26f-U formulas worked out when the cursor leaves a changed cell or a formula cell."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode('latin1') for c in cells) + b'\r'
T = [38, 38]
rows = [['Apple', '12,50'], ['Pear', '30'], ['Sum', '=42,50  =SUM(B1:B3)'.replace('  ', ' ')], ['=0,00 =B4+1', '=0,00 =A4+1']]
doc = b'Top.\r' + border(T) + b''.join(content(r) + border(T) for r in rows) + b'End.\r'
with open('/tmp/tblleave_doc.bin', 'wb') as f: f.write(doc)
emu.DOC0 = '/tmp/tblleave_doc.bin'
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(120)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
TX = emu.const('TEXT'); txt = lambda: bytes(ram[TX:TX + w('doclen')])
def call(addr):
    e.run_until('loop'); sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def key(*k): e.press([K[x] for x in k]); e.run_frames(8)
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-50s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
key('DOWN'); key('DOWN')                            # into the Pear row (the watched cell : Pear's A)
p = txt().index(b'30') + 2
ram[L['cursor']] = p & 255; ram[L['cursor'] + 1] = p >> 8; call(L['cursor_moved'])
key('DOWN', 'LSHIFT'); key('DOWN')                   # (a key there : the cell B2 watched)
p = txt().index(b'30') + 2
ram[L['cursor']] = p & 255; ram[L['cursor'] + 1] = p >> 8; call(L['cursor_moved'])
key('RIGHT', 'LSHIFT'); key('RIGHT')                # (still in it)
key('1')                                            # 30 -> 301
check('typed into B2', b'301' in txt(), txt()[20:60])
check('not worked out yet (the cursor still in the cell)', b'=42,50' in txt())
key('DOWN', 'LSHIFT')                               # out of the cell : the table worked out
e.run_frames(40)
check('two cells over each other : the error, both', txt().count(b'=? ') == 2, txt()[60:160])
check('left the changed cell : the sum 313,50', b'=313,50' in txt(), txt()[40:90])
c0 = w('cursor')
key('DOWN', 'LSHIFT')                               # up again into B2 (301 -> 302 : the same length), then out
p = txt().index(b'301') + 3
ram[L['cursor']] = p & 255; ram[L['cursor'] + 1] = p >> 8; call(L['cursor_moved'])
key('RIGHT', 'LSHIFT'); key('RIGHT')
key('DEL'); key('2')
key('DOWN', 'LSHIFT'); e.run_frames(40)
t = txt(); cur = w('cursor')
check('a result of the same length : worked out', b'=314,50' in t, t[40:90])
check('... and the cursor where it went (not in the sum)', cur < t.index(b'302'), (cur, t.index(b'302')))
p = txt().index(b'=314')                            # into the sum (a formula cell), then down : out of it
ram[L['cursor']] = (p + 2) & 255; ram[L['cursor'] + 1] = (p + 2) >> 8; call(L['cursor_moved'])
key('RIGHT'); key('RIGHT', 'LSHIFT')
for _ in range(6): key('DOWN')
e.run_frames(40)
t = txt(); cur = w('cursor')
check('down out of a formula cell : the cursor leaves it', cur > t.index(b'End') - 1, (cur, t.index(b'End')))
seen = set()
orig = e.step
def st():
    seen.add(ram[L['pk_op'] + 1] | ram[L['pk_op'] + 2] << 8); orig()
e.step = st
p = txt().index(b'302') + 3
ram[L['cursor']] = p & 255; ram[L['cursor'] + 1] = p >> 8; call(L['cursor_moved'])
key('RIGHT', 'LSHIFT'); key('RIGHT'); key('DEL'); key('3'); key('DOWN', 'LSHIFT'); e.run_frames(30)
e.step = orig
check('the busy pointer while it worked, the arrow after', L['busy_k'] in seen and (ram[L['pk_op'] + 1] | ram[L['pk_op'] + 2] << 8) == L['ptr_k'], [hex(x) for x in seen])
p = txt().index(b'303') + 3                         # a click out of a changed cell (the pointer shown) : no traces
ram[L['cursor']] = p & 255; ram[L['cursor'] + 1] = p >> 8; call(L['cursor_moved'])
key('RIGHT', 'LSHIFT'); key('RIGHT'); key('DEL'); key('4')
ram[L['m_x']] = 60; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 30; e.run_frames(5)     # (the mouse moved : shown)
e.btn = 1; e.run_frames(6); e.btn = 0; e.run_frames(40)
ram[L['m_x']] = 120; ram[L['m_y']] = 120; e.run_frames(10)                          # moved away
check('the click : worked out', b'=316,50' in txt(), txt()[40:90])
call(L['ptr_hide']); call(L['cur_hide'])
a0 = e.indices().copy(); call(L['draw_view']); a1 = e.indices()
d = (a0[24:232, 8:340] != a1[24:232, 8:340]).sum()
check('no pointer traces on the text', d == 0, d)
t = txt()                                           # a long formula typed into the empty cell under Pear's name : its 2nd line seen
p = t.index(b'\xbfSum') + 1
ram[L['cursor']] = p & 255; ram[L['cursor'] + 1] = p >> 8; call(L['cursor_moved'])
key('RIGHT'); key('RIGHT', 'LSHIFT')
for k_ in range(4): key('DEL', 'CBM')                # (Sum away : the cell empty)
for ch in '=b1+b1+b1+b1+b1+b1+b1+b1':
    if ch == '=': key('7', 'LSHIFT')               # (HU : = and + are shifted)
    elif ch == '+': key('3', 'LSHIFT')
    else: key(ch)
e.run_frames(30)
t = txt(); ls = [l for l in t.split(b'\r') if l.startswith(C)]
nl = ram[L['nlines']]; LSL = emu.const('LSL'); LSH = emu.const('LSH')
st = [ram[LSL + i] | ram[LSH + i] << 8 for i in range(nl)]
cur = w('cursor'); cl = max(i for i in range(nl) if st[i] <= cur)
y = 24 + cl * 10 - w('vp')
a = e.indices()
ink = (a[y:y + 9, 12:150] != a[y + 3, 13]).sum()
check('a long formula : it wraps, its 2nd line drawn while typed', cl > 0 and t[st[cl]:st[cl] + 1] == C and ink > 20, (cl, ink))
key('RET'); e.run_frames(40)
t = txt()
check('Return in the formula cell : the table worked out', b'\xbf=100,00 \xbf' in t and b'\xbf=b1+b1+b1' in t, t[40:140])
p = t.index(b'Pear') + 2                             # Return in a cell without a formula : nothing worked out
ram[L['cursor']] = p & 255; ram[L['cursor'] + 1] = p >> 8; call(L['cursor_moved'])
key('RIGHT'); key('RIGHT', 'LSHIFT')
hits = [0]; orig = e.step
def st():
    if m.pc == L['calc_at'] and ram[L['ovl_cur']] == 15: hits[0] += 1
    orig()
e.step = st
key('RET'); e.run_frames(20)
e.step = orig
check('Return in a cell without a formula : no recalculation', hits[0] == 0, hits[0])
t = txt(); p = t.index(b'304') + 3                   # a number changed, then Return : worked out
ram[L['cursor']] = p & 255; ram[L['cursor'] + 1] = p >> 8; call(L['cursor_moved'])
key('RIGHT', 'LSHIFT'); key('RIGHT'); key('DEL'); key('5'); key('RET'); e.run_frames(40)
check('a number changed, then Return : worked out', b'=317,50' in txt(), txt()[40:120])
t0 = txt()                                          # (the sum over its own cell : again and again the same)
for _ in range(3):
    p = t0.index(b'=317'); ram[L['cursor']] = (p + 2) & 255; ram[L['cursor'] + 1] = (p + 2) >> 8; call(L['cursor_moved'])
    key('RIGHT'); key('RET'); e.run_frames(30)
check('a SUM over its own cell : no growing', b'=317,50' in txt(), txt()[40:120])
print('failures:', fails)
sys.exit(fails != 0)
