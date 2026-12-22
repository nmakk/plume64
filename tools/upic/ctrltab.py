"""ctrltab.py : 26f-U : CTRL pressed and released alone : Tab (as CTRL+I) ; in text four spaces, in a table the next cell ;
CTRL with another key : that key only (no Tab when CTRL is released)."""
import sys
sys.path.insert(0, '.')
import emu
from emu import K
path = '/tmp/ctrltab_doc.bin'
with open(path, 'wb') as f_: f_.write(b'Hello.\r')
emu.DOC0 = path
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
e.run_frames(100)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
T = emu.const('TEXT')
txt = lambda: bytes(ram[T:T + w('doclen')])
fails = 0
def check(name, ok, info=''):
    global fails; fails += not ok; print('%-60s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info))
def keys(*seq):
    for ks, n in seq: e.keys = set(K[k] for k in ks); e.run_frames(n)
    e.keys = set(); e.run_frames(20)
keys((['CTRL'], 3))
check('CTRL alone in text : four spaces', txt().startswith(b'    Hello.'), txt())
c0 = w('cursor')
keys((['CTRL'], 3), (['CTRL', 'RIGHT'], 3), (['CTRL'], 3))
check('CTRL + a key : no Tab after it', txt().count(b' ') == 4, txt())
keys((['CTRL'], 40))
check('CTRL held long, alone : still a Tab', txt().count(b' ') == 8, txt())
keys((['CTRL', 'LSHIFT'], 3))
check('CTRL + Shift alone : nothing', txt().count(b' ') == 8, txt())
# a table : CTRL alone goes to the next cell
e.press([K['DOWN']]); e.run_frames(4)
ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
e.press([K['STOP']]); e.run_frames(4)
for _ in range(6): e.press([K['RIGHT']]); e.run_frames(2)
e.press([K['RET']]); e.run_frames(30); e.press([K['RET']]); e.run_frames(40)
t1 = txt(); c1 = w('cursor')
check('a table inserted', t1.count(b'\xbe') >= 2, t1)
keys((['CTRL'], 3))
t2 = txt(); c2 = w('cursor')
check('CTRL alone in a table : the next cell, nothing typed', t2 == t1 and c2 > c1 and t1[c1:c2].count(b'\xbf') == 1, (c1, c2, t1[c1:c2 + 2]))
print('failures:', fails); sys.exit(1 if fails else 0)
