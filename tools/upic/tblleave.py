"""tblleave.py : 26f-U formulas worked out when the cursor leaves a changed cell or a formula cell."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode('latin1') for c in cells) + b'\r'
T = [38, 38]
rows = [['Apple', '12,50'], ['Pear', '30'], ['Sum', '=42,50  =SUM(B1:B2)'.replace('  ', ' ')]]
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
check('left the changed cell : the sum 313,50', b'=313,50' in txt(), txt()[40:90])
print('failures:', fails)
sys.exit(fails != 0)
