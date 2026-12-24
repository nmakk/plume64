"""tblload.py : 26f-U tables : a row as the RTF reader writes it (one content line, a long cell) is rewrapped while the
editor is idle (fix47 : was when the cursor came into it), the document not marked changed ; a row already right is not
touched."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode() for c in cells) + b'\r'
T2 = [38, 38]
long = 'this is a long cell text that does not fit in its column at all'
doc = b'Above.\r' + border(T2) + content(['short', 'ok']) + border(T2) + content([long, 'x']) + border(T2) + b'Below.\r'
with open('/tmp/tblload_doc.bin', 'wb') as f: f.write(doc)
emu.DOC0 = '/tmp/tblload_doc.bin'
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(100)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
TX = emu.const('TEXT'); txt = lambda: bytes(ram[TX:TX + w('doclen')])
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-52s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
def key(*k): e.press([K[x] for x in k]); e.run_frames(6)
e.run_frames(60)                                    # idle : the cursor not in the table
t2 = txt()
check('a row already right : untouched', t2.startswith(doc[:doc.index(b'ok') + 3]), t2[:60])
check('not marked changed', e.mem.ram[emu.lbl['dirty']] == 0)
rows = [l for l in t2.split(b'\r') if l.startswith(C)]
check('the long row rewrapped into several lines', len(rows) >= 3 and all(l.count(C) == 2 for l in rows), rows)
check('no letter lost', b''.join(rows).replace(C, b'').replace(b' ', b'').count(b'e') == (long + 'shortokx').replace(' ', '').count('e'), b''.join(rows))
e.snapshot('/tmp/tblload.png', 1)
def call(addr):                                     # (fix51 : the picture after the idle rewrap = a fresh draw)
    e.run_until('loop'); sp = m.sp; sv = m.pc; ram[0x100 + sp] = 0xFF; ram[0xFF + sp] = 0xEF; m.sp = sp - 2; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
call(L['ptr_hide']); call(L['cur_hide']); a = e.indices()[24:244, :340].copy()
call(L['draw_view']); call(L['cur_hide']); b = e.indices()[24:244, :340]
check('the picture as drawn afresh (the lines below moved)', not (a != b).any(), int((a != b).sum()))
print('failures:', fails)
sys.exit(fails != 0)
