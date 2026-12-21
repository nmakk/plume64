"""tbltwo.py : 26f-U tables : Insert table right after a table : an empty paragraph between, the two stay two tables."""
import sys
sys.path.insert(0, '.')
import emu
from emu import K
path = '/tmp/tbltwo_doc.bin'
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
def menu(m, i):
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(m): e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(i): e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(30)
def insert():
    menu(6, 0); e.press([K['RET']]); e.run_frames(40)
e.press([K['DOWN']]); e.run_frames(4)                # (the end : after 'Hello.')
insert()
t1 = txt()
check('the first table', t1.count(b'\xbe') >= 2, t1)
e.run_until('loop'); ram[L['cursor']] = len(t1) & 255; ram[L['cursor'] + 1] = len(t1) >> 8
ram[L['anchor']] = len(t1) & 255; ram[L['anchor'] + 1] = len(t1) >> 8
insert()
t2 = txt()
ls = t2.split(b'\r')
gaps = [i for i in range(1, len(ls)) if ls[i].startswith(b'\xbe') and ls[i - 1].startswith(b'\xbe')]
check('the second table : not right after the first one\'s border', t2.count(b'\xbe') == 2 * t1.count(b'\xbe') and not gaps, (gaps, t2))
check('an empty paragraph between them', b'\r\r\xbe' in t2[len(t1) - 1:], t2[len(t1) - 8:len(t1) + 4])
print('failures:', fails); sys.exit(1 if fails else 0)
