"""tblview.py : 26f-U tables, step 1 (docs/TABLES-DESIGN.md) : a document with tables (border lines $BE n w.., content
lines $BF cell ..) in the emulator : the line table (one line per table line), a snapshot. usage : tblview.py [out.png]"""
import sys
sys.path.insert(0, '.')
import emu
B, C = b'\xbe', b'\xbf'
def border(ws):
    return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells):
    return b''.join(C + c.encode() for c in cells) + b'\r'
T3 = [25, 25, 26]
doc = (b'A table under this paragraph, three columns and two rows.\r'
       + border(T3) + content(['Name', 'Colour', 'Size']) + border(T3)
       + content(['Apple', 'red', 'small']) + content(['', 'and green', '']) + border(T3)
       + b'Text again after the table, and a table of ten columns :\r'
       + border([7] * 10) + content([str(i) for i in range(10)]) + border([7] * 10)
       + b'The end.\r')
path = '/tmp/tblview_doc.bin'
with open(path, 'wb') as f_: f_.write(doc)
emu.DOC0 = path
e = emu.Emu()
L = emu.lbl; ram = e.mem.ram
e.run_frames(120)
n = ram[L['nlines']]
lsl = [ram[emu.const('LSL') + i] | ram[emu.const('LSH') + i] << 8 for i in range(n + 1)]
want = []                                       # every paragraph one line (the first is short enough)
p = 0
for para in doc.split(b'\r')[:-1]:
    want.append(p); p += len(para) + 1
fails = 0
ok = lsl[:len(want)] == want
print('line starts', 'OK' if ok else 'FAIL', lsl[:len(want)], want)
fails += not ok
e.snapshot(sys.argv[1] if len(sys.argv) > 1 else '/tmp/tblview.png')
print('failures:', fails)
sys.exit(1 if fails else 0)
