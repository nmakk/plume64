"""tblins.py SEED DOWNS : 26f-U : Insert table inside a long document : the picture afterwards as a full redraw (no rows
drawn while the table was half in), the layout as a full layout ; then down through the text."""
import sys, random, os
sys.path.insert(0, '.')
import emu
from emu import K
random.seed(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
W = 'dog paint dance green of white blue paint a cyan every the screen red lazy quick purple over fox and yellow across word waits brush'.split()
doc = b''.join(('Paragraph %d: ' % i + ' '.join(random.choice(W) for _ in range(random.randint(30, 70))) + '.\r').encode() for i in range(1, 60))
path = '/tmp/tblins_doc.bin'
with open(path, 'wb') as f_: f_.write(doc)
emu.DOC0 = path
e = emu.Emu(); e.run_frames(100)
L = emu.lbl; ram = e.mem.ram; m = e.mpu
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr; n = 0
    while m.pc != 0xFFF0:
        e.step(); n += 1; assert n < 30_000_000
    m.pc = sv; m.sp = sp
def settle():
    for _ in range(300):
        e.run_frames(1)
        if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']] and ram[L['ui_dirty']] == 0: break
    e.run_frames(2)
TB = [emu.const(x) for x in ('LSL', 'LSH', 'LSTY')]
def state(tag):
    settle()
    call(L['ptr_hide']); call(L['cur_hide'])
    a = e.indices().copy()
    n0 = ram[L['nlines']]; t0 = [list(ram[t:t + n0 + 1]) for t in TB]
    m.a = 0; call(L['ovl_use']); call(L['layout_all'])
    same = n0 == ram[L['nlines']] and all(t0[k] == list(ram[t:t + n0 + 1]) for k, t in enumerate(TB))
    call(L['draw_view'])
    b_ = e.indices(); d = int((a != b_).sum())
    import numpy as np
    if d: rows = np.nonzero((np.frombuffer(bytes(a),dtype=np.uint8) != np.frombuffer(bytes(b_),dtype=np.uint8)).reshape(256,384).any(1))[0]; print('rows', rows.min(), rows.max())
    lb = ram[L['lbase']]; s_ok = ram[0xF3] == (w('vp') + lb * 10) % 220 + 24
    if not s_ok: print('scroll start', ram[0xF3], 'lbase', lb, 'vp', w('vp'))
    print('%-10s lines %3d cur %5d vp %4d layout %s pixels %d' % (tag, n0, w('cursor'), w('vp'), 'same' if same else 'DIFF', d))
    return same and d == 0 and s_ok
for _ in range(int(sys.argv[2]) if len(sys.argv) > 2 else 30): e.press([K['DOWN']], hold=1, idle=1)
for _ in range(15): e.press([K['RIGHT']], hold=1, idle=1)
settle()
if not os.environ.get('MODE'):
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(6): e.press([K['RIGHT']]); e.run_frames(2)
import os
if os.environ.get('MODE') == 'cr':
    for _ in range(4): e.press([K['RET']], hold=1, idle=2)
elif os.environ.get('MODE') == 'none': pass
else:
    e.press([K['RET']]); e.run_frames(30); e.press([K['RET']]); e.run_frames(40)
T = emu.const('TEXT')
bad = not state('ins')
for s in range(8):
    for _ in range(5): e.press([K['DOWN']], hold=1, idle=1)
    bad += not state('down%d' % s)
print('failures:', bad); sys.exit(1 if bad else 0)
