"""pagetest.py FONT TURBO : a click below / above the scroller's knob moves exactly one page : the old screen's last line
becomes the new first line (down) and the reverse (up). FONT = d_small (0 normal, 1 small, 2 fixed, 3 both), TURBO 1 = Soft scroll off ; a third argument : the view
scrolled away from the cursor first.
A document of long and short paragraphs (the window slides on the way)."""
import sys, os, random
os.environ.setdefault('UEMU_CLEAN', '1')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
L = emu.lbl; rnd = random.Random(3)
W = 'Jack iii WWW mmm hosszu muszak ele nez Futas, kozben. a kommunikatorara pillantva ill varta'.split()
d = b'\r'.join(b' '.join(rnd.choice(W).encode() for _ in range(rnd.choice((1, 3, 8, 20, 60, 140)))) for _ in range(260))
DOC = os.path.join(os.environ.get('TMPDIR', '/tmp'), 'pagetest-%d.bin' % os.getpid())
open(DOC, 'wb').write(d)
emu.DOC0 = DOC; e = emu.Emu(); ram = e.mem.ram; m = e.mpu; e.run_frames(60); e.run_until('loop')
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
l24 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
RR = emu.const('RR'); FONT, TURBO = int(sys.argv[1]), int(sys.argv[2])
ss = L['scroll_step']; op = next(a + 1 for a in range(ss, ss + 120) if ram[a] == 0xC9 and ram[a + 1] == RR)
ram[op] = 17 if TURBO else RR
def rcall(addr, a=0):
    e.run_until('loop'); sp = m.sp; ram[0x100 + sp] = 0xFF; ram[0x100 + sp - 1] = 0xEF; m.sp = sp - 2; sv = m.pc; m.pc = addr; m.a = a
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def rest():
    for _ in range(400):
        e.run_frames(1)
        if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']]: break
    e.run_until('loop')
def top(k=0):
    i = w('vp') // 10 + k
    return l24('win_base') + (ram[0xD820 + i] | ram[0xD886 + i] << 8)
def click(dn):
    x = 2 * (emu.const('COLS') - 8) + 4; ky, kh = ram[L['kn_y']], ram[L['kn_h']]
    y = 24 + 1 + ky + kh + 2 if dn else 24 + 1 + ky - 3
    ram[L['m_x']] = x & 255; ram[L['m_x'] + 1] = x >> 8; ram[L['m_y']] = y
    e.btn = 1; e.run_frames(3); e.btn = 0; rest(); e.run_frames(10); rest()
for bit in (1, 2):
    if (ram[L['d_small']] ^ FONT) & bit:
        rcall(L['cur_hide']); rcall(L['ovl_use'], 4); rcall(L['style_cmd'], 6 + bit); rcall(L['ovl_use']); rest()
assert ram[L['d_small']] == FONT and top(0) == 0, (ram[L['d_small']], top(0))
bad = 0; n = 0
if len(sys.argv) > 3:                           # 'scr' : the view scrolled away from the cursor first (the page goes from the view)
    ram[L['vt']] = 100; ram[L['vt'] + 1] = 0; rest()
for dn in (1, 0):
    for pg in range(14):
        a0, a21 = top(0), top(21)
        if dn and a21 >= len(d) - 2000: break
        if not dn and (a0 == 0 or ram[L['kn_y']] < 4): break      # (the knob at the top : no room above it)
        click(dn); b0, b21 = top(0), top(21); n += 1
        ok = b0 == a21 if dn else (b21 == a0 or b0 == 0)
        if not ok: bad += 1; print('  %s page %d : off by %d bytes' % ('down' if dn else 'up', pg, (b0 - a21) if dn else (b21 - a0)))
print('failures:', bad + (n < 10)); print('pagetest font %d %s : %d pages, %d wrong' % (FONT, 'turbo' if TURBO else 'soft', n, bad))
os.remove(DOC); sys.exit(bad > 0 or n < 10)
