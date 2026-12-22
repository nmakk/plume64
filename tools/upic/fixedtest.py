"""fixedtest.py [PICTURES] : Style > Fixed width as in 26d : every letter as wide as the W, on the screen only ; with both font sizes, the menus
in the plain small font, the cursor's place, the line breaks, back again pixel by pixel"""
import sys, os, random
sys.path.insert(0, '.')
import emu
from emu import K
L = emu.lbl; rnd = random.Random(4)
W_ = 'Jack iii WWW mmm hosszu muszak ele nez Futas, kozben. a kommunikatorara pillantva ill varta'.split()
d = b'\r'.join(b' '.join(rnd.choice(W_).encode() for _ in range(rnd.randint(3, 60))) for _ in range(70))
fn = '/tmp/fix%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(d)
emu.DOC0 = fn; e = emu.Emu(); ram = e.mem.ram; m = e.mpu; e.run_frames(60); e.run_until('loop'); os.remove(fn)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
F, FNG = emu.const('FONT'), emu.const('FNG'); LSL, LSH = emu.const('LSL'), emu.const('LSH')
def frames(n):
    for _ in range(n): e.run_frames(1)
def rcall(addr, a=0):
    e.run_until('loop'); sp = m.sp; ram[0x100 + sp] = 0xFF; ram[0x100 + sp - 1] = 0xEF; m.sp = sp - 2; sv = m.pc; m.pc = addr; m.a = a
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def rest():
    for _ in range(400):
        frames(1)
        if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']] and not ram[L['ui_dirty']] and ram[L['cur_on']]: break
    e.run_until('loop')
def press(k, *mods, n=3):
    e.keys = {K[x] for x in (k,) + mods}; frames(n); e.keys = set(); frames(5)
def style(item):                                        # the menu command : Small font 7, Fixed width 8
    rcall(L['cur_hide']); rcall(L['ovl_use'], 4); rcall(L['style_cmd'], item); rcall(L['ovl_use']); rest()
def menu(item):                                         # the same with the keys : RUN/STOP, the Style menu, down to the item, RETURN
    press('STOP'); press('RIGHT', 'LSHIFT')                 # (26f-U : the Prefs menu, the last : 12 items)
    for _ in range(12 - item): press('DOWN', 'LSHIFT')
    frames(10); global MX0, MX1; MX0 = w('mn_x') + 24; MX1 = MX0 + w('mn_w'); s = e.indices().copy(); snap('fix-menu%d' % ram[L['d_small']]); press('RET'); rest(); return s
font = lambda: bytes(ram[F:F + FNG * 9])
out = sys.argv[1] if len(sys.argv) > 1 else None
def snap(n):
    if out: e.snapshot(os.path.join(out, n + '.png'), 2)
MX0, MX1 = 84, 176
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-58s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
def pic(hide=True):
    rcall(L['ptr_hide']); rcall(L['cur_hide']); return e.indices().copy()
raw = {n: open(n + '.bin', 'rb').read() for n in ('fsmall', 'fnormal')}
def fixed(b):                                           # 26d font_fix
    wd, bt = list(b[:FNG]), list(b[FNG:]); W = wd[ord('W') - 32]
    for i in range(158):
        sh = (W - wd[i]) >> 1 if wd[i] < W else 0
        for r in range(8): bt[i * 8 + r] >>= sh
        wd[i] = W
    return bytes(wd) + bytes(bt)
want = {1: raw['fsmall'], 0: raw['fnormal'], 3: fixed(raw['fsmall']), 2: fixed(raw['fnormal'])}
def places(tag):                                        # the cursor at rest against the widths, and the line breaks' width
    bad = []
    f = font(); tx = emu.const('TX0')
    for k in ['DOWN'] * 4 + ['RIGHT'] * 5 + ['DOWN'] * 3 + ['RIGHT'] * 3:
        press(k); rest(); c = w('cursor'); n = ram[L['nlines']]; ls = [ram[LSL + i] | ram[LSH + i] << 8 for i in range(n)]
        ln = max(i for i in range(n) if ls[i] <= c); t = bytes(ram[0xD000 + ls[ln]:0xD000 + c])
        if w('cur_cx') != tx + sum(f[x - 32] for x in t): bad.append((c, w('cur_cx'), tx + sum(f[x - 32] for x in t)))
    tw = [sum(f[x - 32] for x in bytes(ram[0xD000 + a:0xD000 + b]).rstrip(b' \r') if x >= 32) for a, b in zip(ls, ls[1:])]
    check(tag + ' : the cursor on the letters, the lines fit', not bad and max(tw) <= emu.const('TEXTW'), (bad[:3], max(tw), emu.const('TEXTW'), n))
text = lambda: bytes(ram[0xD000:0xD000 + w('doclen')])
rest(); p0 = pic(); fr = font(); check('start : the plain small font', fr == want[1])
s1 = menu(8); check('menu : Fixed width on', ram[L['d_small']] == 3, ram[L['d_small']]); check('small, fixed : the font', font() == want[3])
snap('fix-small'); places('small, fixed')
s2 = menu(8); check('menu : off again', ram[L['d_small']] == 1)
dy, dx = (s1 != s2)[13:121, MX0:MX1].nonzero()     # (inside the open Prefs menu : the same picture but for the '*')
check("   the menu the same but for the '*'", 0 < len(dx) < 40 and max(dx) - min(dx) < 8 and max(dy) - min(dy) < 8, (len(dx), min(dx, default=0), max(dx, default=0), min(dy, default=0), max(dy, default=0)))
for _ in range(60): press('DOWN', 'LSHIFT', n=2)
rest(); press('HOME', 'LSHIFT'); rest(); check('   the font and the picture as at the start', font() == want[1])
style(7); check('large : the font', font() == want[0] and ram[L['d_small']] == 0); snap('fix-large0')
style(8); check('large, fixed : the font', font() == want[2] and ram[L['d_small']] == 2); snap('fix-large'); places('large, fixed')
menu(7); check('Small font from there : small, fixed', font() == want[3] and ram[L['d_small']] == 3)
# the changed text typed and scrolled in the fixed font : as a fresh layout and drawing
for k in 'abiw n' * 3: press(k)
e.keys = {K['DOWN']}; frames(200); e.keys = set(); rest(); places('after typing and scrolling')
a = pic(); rcall(L['ovl_use']); rcall(L['layout_all']); rcall(L['draw_view']); b = e.indices().copy(); check('   the picture as drawn afresh', not (a != b).any(), int((a != b).sum()))
style(8); check('off : the plain small font', font() == want[1])
tot = (ram[L['win_base']] | ram[L['win_base'] + 1] << 8) + w('doclen') + (ram[L['suf_len']] | ram[L['suf_len'] + 1] << 8)
check('the text : only the typed letters are new', tot == len(d) + 18, (tot, len(d)))
check('the fonts in the REU untouched', all(bytes(e.reu[x:x + FNG * 9]) == want[k] for x, k in ((0x1000, 1), (0x1800, 0), (0x2000, 3), (0x2800, 2))))
print('failures:', fails); sys.exit(fails > 0)
