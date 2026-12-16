"""tblbig.py : 26f-U tables : Insert table of 9 x 30 into a document bigger than the window : inserted in pieces, the window
moved on as needed (and back to its start) : the whole table there, nothing else inside it, the cursor in its first cell."""
import sys
sys.path.insert(0, '.')
import emu
from emu import K
para = b'Plain text paragraph that fills the window a little bit more each time. ' * 3 + b'\r'
doc = para * 25                                     # (about 5.5 KB : the window is full)
with open('/tmp/tbig.bin', 'wb') as f: f.write(doc)
emu.DOC0 = '/tmp/tbig.bin'
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(100)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def menu(mm, i):
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(mm): e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(i): e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(30)
for _ in range(8): e.press([K['DOWN']]); e.run_frames(2)
menu(6, 0)
for _ in range(6): e.press([K['RIGHT']]); e.run_frames(4)        # 9 columns
for _ in range(28): e.press([K['DOWN']]); e.run_frames(4)        # 30 rows
e.press([K['RET']]); e.run_frames(120)
# the whole document : prefix (REU) + window + suffix, via the emulator's model
import struct
wb = ram[L['win_base']] | ram[L['win_base'] + 1] << 8 | ram[L['win_base'] + 2] << 16
T = emu.const('TEXT'); dl = w('doclen')
print('win_base', wb, 'doclen', dl, 'cursor', w('cursor'))
txt = bytes(ram[T:T + dl])
print('window has', txt.count(b'\xbe'), 'border lines', txt.count(b'\xbf'), 'cells')
call_ok = True
se = ram[L['suf_end']] | ram[L['suf_end'] + 1] << 8 | ram[L['suf_end'] + 2] << 16
sl = ram[L['suf_len']] | ram[L['suf_len'] + 1] << 8 | ram[L['suf_len'] + 2] << 16
full = bytes(e.reu[0x40000:0x40000 + wb]) + txt + bytes(e.reu[0x40000 + se - sl:0x40000 + se])
B, C = b'\xbe', b'\xbf'
i = full.index(B); j = full.rindex(B); tab = full[i:full.index(b'\r', j) + 1]
lines = tab.split(b'\r')[:-1]
ok = all(l.startswith(B) or l.startswith(C) for l in lines) and sum(1 for l in lines if l.startswith(B)) == 31 and all(l.count(C) == 9 for l in lines if l.startswith(C))
c = txt[w('cursor') - 1] == 0xBF and w('cursor') < dl
print('the whole table : 31 borders, 30 rows of 9 cells, nothing else inside :', ok, len(lines))
print('the cursor in the first cell :', c, w('cursor'))
print('failures:', (not ok) + (not c))
sys.exit(0 if ok and c else 1)
