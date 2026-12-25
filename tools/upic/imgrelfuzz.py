"""imgrelfuzz.py SEED N : 26f-U, random edits in a document with images and a table : after each one the line table and the
picture must be the same as after a whole layout (relayout joins the old lines again although there are images)."""
import random, sys
sys.path.insert(0, '.')
import emu
from emu import K
import numpy as np
seed, N = int(sys.argv[1]), int(sys.argv[2])
rnd = random.Random(seed)
B, C = b'\xbe', b'\xbf'
bd = B + bytes([0x23, 0x20 + 25, 0x20 + 25, 0x20 + 26]) + b'\r'
ct = lambda *c: b''.join(C + x for x in c) + b'\r'
img = lambda n, k, w: bytes([0x0A, 0x20 + n, 0x20 + k, 0x20 + w])
W = b'The little prince lived on a tiny planet hardly bigger than a house. '
parts = [b'Start of the page. ' + W + b'\r',
         img(0, 5, 40) + W + W + W + b'\r', b'\x0b' + img(1, 3, 30) + b'Under it. ' + W + b'\r',
         b'\x0c' + img(2, 4, 30) + b'Short.\r', bd + ct(b'Name', b'Colour', b'Size') + bd + ct(b'Apple', b'red', b'small') + bd,
         W + W + b'\r', b'Last.\r']
mid = parts[1:-1]; rnd.shuffle(mid)
doc = parts[0] + b''.join(mid) + parts[-1]
path = '/tmp/imgrelfuzz_%d.bin' % seed
with open(path, 'wb') as f: f.write(doc)
emu.DOC0 = path
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(100)
L['r0'] = emu.const('r0')
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def setw(n, v): ram[L[n]] = v & 255; ram[L[n] + 1] = v >> 8
def call(a):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFEF
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = a
    if a == L['ovl_use']: m.a = 0                    # (OV_ED)
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
LSL, LSH, LSTY, T = (emu.const(x) for x in ('LSL', 'LSH', 'LSTY', 'TEXT'))
def table():
    n = ram[L['nlines']]
    return [(ram[LSL + i] | ram[LSH + i] << 8, ram[LSTY + i] if i < n else 0) for i in range(n + 1)]
txt = lambda: bytes(ram[T:T + w('doclen')])
def key(*k): e.press([K[x] for x in k]); e.run_frames(5)
assert txt() == doc, 'the document did not load'
fails = 0; joined = 0
for i in range(N):
    t0 = txt(); p = rnd.randrange(len(t0) + 1)
    k = t0.rfind(b'\n', max(0, p - 3), p)           # (never inside an image code : the editor does not go there)
    if k >= 0: p = k + 4
    call(L['cur_hide']); call(L['ovl_use'])
    if ram[0xF6]: e.run_frames(45)                  # (fix76 : typing's cursor ends first : 40 frames idle)
    setw('cursor', 0); setw('r0', p); call(L['canonical']); p = w('r0')
    setw('cursor', p); call(L['cursor_moved']); e.run_frames(8)
    op = rnd.choice(['type', 'type', 'type', 'words', 'ret', 'del', 'del', 'sel'])
    if op == 'type': key(rnd.choice('abcw'))
    elif op == 'words':
        for c in rnd.choice(('wwww aaa', ' bb ', 'wwwwwwww')): key(c)
    elif op == 'ret': key('RET')
    elif op == 'del':
        for _ in range(rnd.randrange(1, 4)): key('DEL')
    else:
        for _ in range(rnd.randrange(1, 12)): key(rnd.choice(('RIGHT', 'DOWN')), 'CBM')
        key('DEL')
    e.run_frames(25)                                # (the view stands)
    e.run_until('loop')
    call(L['cur_hide']); ta = table(); a = e.indices()
    call(L['ovl_use']); call(L['layout_all']); call(L['draw_view']); call(L['cur_hide']); tb = table(); b = e.indices()
    d = a != b
    d[:emu.TOPB] = False; d[emu.BOT0:] = False
    ys, xs = np.nonzero(d)
    pic = len(ys) and (xs.max() - xs.min() > 8 or ys.max() - ys.min() > 10)     # (the cursor : drawn over)
    if ta != tb or pic:
        fails += 1
        print('FAIL', i, op, 'at', p, 'table' if ta != tb else 'picture', [(k, x, y) for k, (x, y) in enumerate(zip(ta, tb)) if x != y][:3], len(ta), len(tb), len(ys), (ys.min(), ys.max(), xs.min(), xs.max()) if len(ys) else '')
        if fails == 1: e.snapshot('/tmp/imgrelfuzz_%d.png' % seed, 1)
        if fails > 3: break
    call(L['cursor_moved']); e.run_frames(2)
print('seed', seed, ':', N, 'edits')
print('failures:', fails)
sys.exit(bool(fails))
