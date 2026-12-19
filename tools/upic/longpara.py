"""longpara.py [seed] [big] : one paragraph far longer than the window : select all, copy, paste, delete, undo, redo, typing at both ends ; after
every step the whole text is compared with a model, the picture with a fresh one (26f-U as released : a paste moved all the memory)."""
import sys, os, random
HERE = os.environ.get('UDIR') or os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import emu
from emu import K
BIG = 'big' in sys.argv                                   # (9 .. 40 KB in one paragraph, and scrolled far)
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 1; rnd = random.Random(seed); fails = 0
W = b'alma szilva korte vagy es ez egy dio almma tegnap asztal olvasott'.split()
model = b' '.join(rnd.choice(W) for _ in range(rnd.choice([1700, 2200, 3600] if BIG else [250, 340, 380, 420]))) + b' '
if seed % 3 == 0: model = b'Elso bekezdes.\r' + model + b'\rUtolso.'
fn = '/tmp/longpara%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(model)
emu.DOC0 = fn; e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu; e.run_frames(60); e.run_until('loop'); os.remove(fn)
if seed % 2 and 'sp_on' in L: ram[L['sp_on']] = 255      # (an empty word list)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
g3 = lambda n: w(n) | ram[L[n] + 2] << 16
def step(orig=type(e).step):
    if m.pc == L['replace'] and w('rp_b') > w('doclen'): print('replace past the end of the window : FAIL', w('rp_b'), w('doclen')); sys.exit(1)
    orig(e)
e.step = step
def doc():
    wb, dl, sl, se = g3('win_base'), w('doclen'), g3('suf_len'), g3('suf_end')
    return bytes(e.reu[0x40000:0x40000 + wb]) + bytes(ram[0xD000:0xD000 + dl]) + bytes(e.reu[0x40000 + se - sl:0x40000 + se])
def rest():
    for i in range(900):
        e.run_frames(1)
        if ram[L['kq_h']] == ram[L['kq_t']] and w('vp') == w('vt') and ram[L['idle']] > 18 and ('sp_on' not in L or ram[L['sp_on']] <= 2): return
    print('not at rest : FAIL'); sys.exit(1)
def call(addr):
    e.run_until('loop'); sp = m.sp; sv = m.pc; ram[0x100 + sp] = 0xFF; ram[0xFF + sp] = 0xEF; m.sp = sp - 2; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def key(*k): e.press([K[x] for x in k], 2, 3); rest()
def check(name, cur=None):
    global fails
    g = doc(); gc = g3('win_base') + w('cursor'); call(L['ptr_hide']); call(L['cur_hide']); a = e.indices()[24:244, :340].copy()
    call(L['draw_view']); call(L['cur_hide']); b = e.indices()[24:244, :340]
    rows = sorted({int(y) // 10 for y in ((a != b) & (a != 2) & (b != 2)).any(axis=1).nonzero()[0]}); call(L['ptr_show'])
    ok = g == model and not rows and (cur is None or gc == cur); fails += not ok
    print('%-34s %6d bytes, window %5d, cursor %5d %s' % (name, len(g), g3('win_base'), gc, 'OK' if ok else 'FAIL expected %d bytes, cursor %s ; rows drawn wrong %s' % (len(model), cur, rows)), flush=True)
    if g != model: sys.exit(1)
check('start'); key('CTRL', 'a'); check('select all', len(model)); key('LSHIFT', 'F1'); clip = model; key('RIGHT'); check('to the end', len(model)); hist = []
for i in range(1 if BIG else min(3, 7900 // len(model) - 2)):
    hist.append(model); model += clip; key('LSHIFT', 'F3'); check('paste at the end', len(model))
if BIG:
    for r in range(6):
        u = r in (0, 1, 2, 5)
        for _ in range(rnd.randint(40, 90)): e.press([K['LSHIFT'], K['DOWN']] if u else [K['DOWN']], 2, 1)
        rest(); check('far up' if u else 'down')
for i in range(rnd.randint(3, 40)): e.press([K['LSHIFT'], K['DOWN']], 2, 3)
rest(); check('up'); p = g3('win_base') + w('cursor'); hist.append(model)
model = model[:p] + clip + model[p:]; key('LSHIFT', 'F3'); check('paste in the middle', p + len(clip)); p += len(clip)
for c in 'xyz': hist.append(model); model = model[:p] + c.encode() + model[p:]; p += 1; key(c)
check('typed', p)
while hist: model = hist.pop(); key('CTRL', 'z'); check('undo')
key('CTRL', 'a'); check('select all', len(model)); key('DEL'); model = b''; check('all deleted', 0); key('LSHIFT', 'F3'); model = clip; check('pasted back', len(clip))
print('failures:', fails); sys.exit(fails > 0)
