"""glidetest.py : a 60 KB document (no images), the cursor held down 600 frames, then up 600 frames. The window slides back
many times on the way up (26f-U : the 2080-byte window ; a too long piece of slide_back once gave a negative length and a
fetch over all RAM). Checks : no crash, the way up gets back near the start, few main-loop passes over a frame, no
back-and-forth slides."""
import sys, os
sys.path.insert(0, '.')
import emu
from emu import K
T = b'A kis herceg egy aprocska bolygon elt, amely alig volt nagyobb egy haznal. Minden reggel kitakaritotta a vulkanjait. '
d = b''
i = 0
while len(d) < 60000:
    d += ('%d. ' % i).encode() + T * (1 + i % 4) + b'\r'
    i += 1
path = '/tmp/glide_doc.bin'
with open(path, 'wb') as f_: f_.write(d)
emu.DOC0 = path
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(120)
g3 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
st = {'last': None, 'slow': 0, 'wb': None, 'moves': [], 'ovl': 0}
def step(orig=e.step):
    if m.pc == L['ovl_use'] and m.a != ram[L['ovl_cur']]: st['ovl'] += 1      # (an overlay load : 4 KB over DMA, a third of a frame's free time)
    if m.pc == L['loop']:
        f = ram[0xF5]
        st['last'] = f
        wb = g3('win_base')
        if st['wb'] is not None and wb != st['wb']: st['moves'].append(st['wb'] - wb)
        st['wb'] = wb
    orig()
e.step = step
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-44s %s %s' % (name, 'OK' if ok else 'FAIL', info))
    fails += not ok
def hold(keys, n):
    st['slow'] = 0; st['moves'] = []; st['last'] = None; st['ovl'] = 0
    e.keys = set(K[k] for k in keys)
    for i in range(n):                                                             # (a frame without a step of the ring's first row : a hitch)
        r = ram[0xF3]; e.run_frames(1); st['slow'] += i > 60 and ram[0xF3] == r
    e.keys = set()
hold(['DOWN'], 600)
down = g3('win_base') + w('cursor')
check('down : the window moved on', g3('win_base') > 0, (g3('win_base'), w('cursor')))
check('down : at most 3 still frames', st['slow'] <= 3, st['slow'])
e.run_frames(30)
hold(['DOWN', 'LSHIFT'], 600)
up = g3('win_base') + w('cursor')
check('up : the text intact', w('doclen') > 1000 and bytes(ram[emu.const('TEXT'):emu.const('TEXT') + 20]) in d, w('doclen'))
check('up : back near the start', up < down // 4, (up, down))
check('up : at most 15 still frames (of 600)', st['slow'] <= 15, st['slow'])
check('up : at most 400 overlay loads (no maybe_slide per key)', st['ovl'] <= 400, st['ovl'])
check('up : no forward slide on the way up', all(x > 0 for x in st['moves']), st['moves'][:12])
print('failures:', fails)
sys.exit(1 if fails else 0)
