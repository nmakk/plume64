"""tblring.py : 26f-U tables (fix52) : a row rewrapped while idle above the view moves the view down by its new lines ;
the ring's first row (zr_s16) must follow vp (= RING0 + (vp + lbase * 10) mod RR), else the picture is shifted by those
lines and the top line is never drawn (on the machine : a line from below the screen at the top). A big document of
one-line rows (as the RTF reader writes them), random walks up and down with pauses, the ring checked at rest."""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = 0xBE, 0xBF
rnd = random.Random(11)
W = 'alma korte szilva nagyon jo volt haz asztal kis nagy fekete feher Peter ult olvasott konyvet szep ido mert tegnap'.split()
def words(n): return ' '.join(rnd.choice(W) for _ in range(n)).encode()
def border(ws): return bytes([B, 0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
doc = b''
for t in range(10):
    doc += words(rnd.randint(20, 120)) + b'.\r'
    ws = rnd.choice([[38, 38], [38, 38], [25, 25, 26]])
    doc += border(ws)
    for r in range(rnd.randint(6, 12)):
        doc += b''.join(bytes([C]) + (b'%d.' % (r + 1) if c == 0 else words(rnd.randint(4, 25))) for c in range(len(ws))) + b'\r' + border(ws)
fn = '/tmp/tblring%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(doc)
emu.DOC0 = fn
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
e.run_frames(100); os.remove(fn)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
RR, RING0, S16 = emu.const('RR'), 24, 0xF3
def rest():
    for i in range(900):
        e.run_frames(1)
        if ram[L['kq_h']] == ram[L['kq_t']] and w('vp') == w('vt') and ram[L['idle']] > 18: return
fails = 0; pos = 0; shifts = 0
wk = random.Random(3)
for r in range(40):
    up = pos > 200 and wk.random() < 0.4
    n = wk.randint(5, 60); idle = wk.choice((0, 1, 3, 7, 9, 14))
    for _ in range(n): e.press([K['LSHIFT'], K['DOWN']] if up else [K['DOWN']], hold=2, idle=idle)
    pos += -n if up else n
    rest()
    if ram[S16] != RING0 + (w('vp') + ram[L['lbase']] * 10) % RR:
        print('round %d : ring row %d, vp %d, lbase %d' % (r, ram[S16], w('vp'), ram[L['lbase']])); fails += 1; break
print('%-62s %s' % ('random walks over %d bytes of one-line rows : the ring follows vp' % len(doc), 'OK' if not fails else 'FAIL'))
print('failures:', fails)
sys.exit(fails != 0)
