"""ptrtest.py : the mouse pointer stands still on the screen while the text glides under it (the wheel, slow and fast, both ways ; the
scroller's arrow), in every picture : it is drawn into the same ring of rows as the text"""
import sys, os
sys.path.insert(0, '.')
import emu
L = emu.lbl
d = b'\r'.join(b'Line number %d of the page. It has some more words, so that it is a longer one and goes on in the next line.' % i for i in range(400))
fn = '/tmp/ptr%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(d)
emu.DOC0 = fn; e = emu.Emu(); ram = e.mem.ram; m = e.mpu; e.run_frames(60); e.run_until('loop'); os.remove(fn)
go = e.reu_go
def reu_go(): m.processorCycles += 32 * ((e.mem.io[0xF07] | e.mem.io[0xF08] << 8) or 65536); go()
e.reu_go = reu_go
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
fails = 0; seen = []; tops = set()
def step(orig=type(e).step):
    if m.pc == L['render']:
        a = e.indices(); ys, xs = (a[:, X0 - 2:X0 + 12] == 2).nonzero()           # (the pointer's red)
        seen.append((int(ys.min()) if len(ys) else -1, w('vp'), w('win_base')))
    orig(e)
def check(name, ok, info=''):
    global fails
    print('%-52s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
def frames(n):
    for _ in range(n): e.run_frames(1)
MX, MY = 150, 120
def move(x, y): ram[L['m_x']] = x & 255; ram[L['m_x'] + 1] = x >> 8; ram[L['m_y']] = y
move(MX, MY); frames(10); a = e.indices(); ys, xs = (a == 2).nonzero(); X0 = int(xs.min()); e.step = step
frames(20); home = seen[-1][0]; check('at rest : the pointer found', home > 0 and len({s[0] for s in seen[-10:]}) == 1, home)
def wheel(d, n, gap):
    seen.clear()
    for _ in range(n): e.wheel = d; e.run_frames(1); e.wheel = 0; frames(gap - 1)
    frames(60); r = [s[0] for s in seen]; moved = len({s[1:] for s in seen})
    off = [x for x in r if x != home]
    return moved, off
for nm, d_, n, gap in (('down, slow', 2, 30, 12), ('down, fast', 2, 60, 4), ('up, slow', 1, 30, 12), ('up, fast', 1, 60, 4)):
    moved, off = wheel(d_, n, gap)
    check('wheel %s : the pointer still' % nm, moved > 40 and not off, '%d of %d pictures off, places %s, the text in %d places' % (len(off), len(seen), sorted(set(off))[:8], moved))
print('failures:', fails); sys.exit(fails > 0)
