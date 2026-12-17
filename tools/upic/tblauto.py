"""tblauto.py : 26f-U formulas worked out once when their table comes into the view (calc_auto from ui_refresh)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode('latin1') for c in cells) + b'\r'
T = [38, 38]
tab = border(T) + content(['a', '12,50']) + border(T) + content(['b', '=1,00 =B1+1']) + border(T)
doc = b'Top.\r' + tab + b''.join(b'line %d\r' % i for i in range(60)) + tab + b'End.\r'
with open('/tmp/tblauto_doc.bin', 'wb') as f: f.write(doc)
emu.DOC0 = '/tmp/tblauto_doc.bin'
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
e.run_frames(150)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
TX = emu.const('TEXT'); txt = lambda: bytes(ram[TX:TX + w('doclen')])
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-50s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
t = txt()
check('the table in the view : worked out at once', t.count(b'=13,50') == 1 and t.count(b'=1,00') == 1, t.count(b'=13,50'))
check('the cursor where it was', w('cursor') == 0, w('cursor'))
m = e.mpu
def call(addr):
    e.run_until('loop'); sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
dl = w('doclen'); ram[L['cursor']] = (dl - 1) & 255; ram[L['cursor'] + 1] = (dl - 1) >> 8
call(L['cursor_moved'])                             # (the view glides to the end)
for _ in range(8): e.run_frames(50)
t = txt()
check('the second table : when it comes into the view', b'=1,00' not in t and t.count(b'=13,50') == 2, t.count(b'=13,50'))
print('failures:', fails)
sys.exit(fails != 0)
