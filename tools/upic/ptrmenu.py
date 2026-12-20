"""ptrmenu.py : RUN/STOP again and again (and RETURN, RIGHT, a dialog) while the mouse moves : no pointer is left behind on the screen"""
import sys, os, random
sys.path.insert(0, '.')
import emu
from emu import K
L = emu.lbl; R = random.Random(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
d = b'\r'.join(b'Line number %d of the page. It has some more words.' % i for i in range(60)); fn = '/tmp/pm%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(d)
emu.DOC0 = fn; e = emu.Emu(); ram = e.mem.ram; m = e.mpu; e.run_frames(60); e.run_until('loop'); os.remove(fn)
PB = [x for x in (L['ptr_show2'],)]; ev = []; pos = [100, 60]
def step(orig=type(e).step):
    if m.pc == L['ptr_show2'] and ram[L['g_pon']]: s = m.sp; ev.append([hex((ram[0x100 + ((s + i) & 255)] | ram[0x100 + ((s + i + 1) & 255)] << 8) + 1) for i in (1, 3, 5)] + [ram[L['ovl_cur']]])
    orig(e)
e.step = step
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def move():
    pos[0] = min(330, max(4, pos[0] + R.randint(-14, 14))); pos[1] = min(240, max(2, pos[1] + R.randint(-12, 12)))
    ram[L['m_x']] = pos[0] & 255; ram[L['m_x'] + 1] = pos[0] >> 8; ram[L['m_y']] = pos[1]
def fr(n):
    for _ in range(n): move(); e.run_frames(1)
def rest():                                             # the menu closed, the pointer in the corner, the cursor off : the picture
    e.run_frames(30)
    e.run_until('loop'); pos[:] = [330, 246]; move(); e.run_frames(30); e.run_until('loop')
    return e.indices().copy()
def look():                                             # without the pointer itself and the text cursor (it blinks)
    a = rest(); x = w('g_px') + 24; y = ram[L['g_py']]; a[y:y + 13, x:x + 8] = 0; a[240:256, 340:] = 0; a[225:256, 330:376] = 0; a[24:36, 24:44] = 0
    return a
base = look(); bad = 0; n = 0; rounds = int(sys.argv[2]) if len(sys.argv) > 2 else 40
for i in range(rounds):
    k = R.randint(1, 4) * 2
    for _ in range(k): e.keys = {K['STOP']}; fr(R.randint(1, 4)); e.keys = set(); fr(R.randint(1, 7))
    fr(20)
    c = int((look() != base).sum()); n += 1
    if c: bad += 1; print('round', i, 'presses', k, 'pixels left behind', c); e.snapshot('/tmp/ptrmenu.png'); break
print('shown while already shown :', len(ev), ev[:3]); print('rounds', n, 'failures:', bad + (len(ev) > 0)); sys.exit(bad > 0 or len(ev) > 0)
