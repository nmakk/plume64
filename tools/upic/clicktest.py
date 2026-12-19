"""clicktest.py : double and triple clicks at human speeds, with a shaky hand, in both fonts ; a drag still selects"""
import sys, os
sys.path.insert(0, '.')
import emu
L = emu.lbl
d = b'First sentence here. The quick brown fox jumps over it. Last sentence of it.\r' + b'\r'.join(b'Line number %d of the page. It has more words.' % i for i in range(60))
fn = '/tmp/click%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(d)
emu.DOC0 = fn; e = emu.Emu(); ram = e.mem.ram; m = e.mpu; e.run_frames(60); e.run_until('loop'); os.remove(fn)
go = e.reu_go
def reu_go(): m.processorCycles += 32 * ((e.mem.io[0xF07] | e.mem.io[0xF08] << 8) or 65536); go()      # (the DMA's time : the passes as long as on the machine)
e.reu_go = reu_go
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def frames(n):
    for _ in range(n): e.run_frames(1)
def rcall(addr, a=0):
    e.run_until('loop'); sp = m.sp; ram[0x100 + sp] = 0xFF; ram[0x100 + sp - 1] = 0xEF; m.sp = sp - 2; sv = m.pc; m.pc = addr; m.a = a
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def move(x, y): ram[L['m_x']] = x & 255; ram[L['m_x'] + 1] = x >> 8; ram[L['m_y']] = y
def sel():
    a, c = w('anchor'), w('cursor')
    return b'' if a == 0xFFFF else bytes(ram[0xD000 + min(a, c):0xD000 + max(a, c)])
def clicks(n, down, gap, jit, x=200, y=None):
    y = y or emu.TOPB + 5
    for i in range(n):
        dx, dy = [(0, 0), (jit, 1), (-jit, -1)][i] if jit else (0, 0)
        move(x + dx, y + dy); e.btn = 1; frames(down)
        if jit: move(x + dx + 1, y + dy)
        e.btn = 0; frames(gap)
    frames(12); return sel()
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-52s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
for font in ('small', 'large'):
    if font == 'large': rcall(L['cur_hide']); rcall(L['ovl_use'], 4); rcall(L['font_toggle']); rcall(L['ovl_use']); frames(60)
    for n, what in ((2, 'double'), (3, 'triple')):
        bad = []; N = 0
        for down in (2, 3, 4, 6, 9):
            for gap in (2, 3, 4, 6, 10, 16, 24):
                if down + gap < 7: continue                                                # (over 8 clicks a second : no)
                for jit in (0, 2):
                    frames(45); clicks(1, 3, 45, 0, 40, emu.TOPB + 65)                     # (elsewhere first)
                    s = clicks(n, down, gap, jit); N += 1
                    ok = (b' ' not in s and len(s) > 1) if n == 2 else s.strip() in [x.strip() for x in d.split(b'\r')[0].replace(b'. ', b'.|').split(b'|')]
                    if not ok: bad.append((down, gap, jit, s[:20]))
        check('%s font : %s click' % (font, what), not bad, '%d of %d missed %s' % (len(bad), N, [b[:3] for b in bad]))
    frames(45); move(60, emu.TOPB + 5); e.btn = 1; frames(4)
    for x in range(60, 160, 6): move(x, emu.TOPB + 5); frames(1)
    e.btn = 0; frames(20); check('%s font : a drag selects' % font, len(sel()) > 8, sel())
# what a click draws : the lines of the selection only, the first picture with it soon ; the cursor never long out of the picture
cnt = [0, 0]
def step(orig=type(e).step):
    if m.pc == L['draw_vis']: cnt[0] += 1
    if m.pc == L['ovl_use'] and m.a != ram[L['ovl_cur']]: cnt[1] += 1
    orig(e)
e.step = step; frames(60); Y9 = emu.TOPB + 125
def one(x, y):
    cnt[:] = [0, 0]; move(x, y); e.btn = 1; frames(3); e.btn = 0; frames(8); return list(cnt)
r = [one(120, Y9), one(120, Y9), one(120, Y9)]; frames(45); r.append(one(60, Y9 + 40))
check('clicks far down : lines drawn, overlays', all(a <= 3 and b <= 4 for a, b in r) and r[1][0] > 0, r)
print('failures:', fails); sys.exit(fails > 0)
