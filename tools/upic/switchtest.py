"""switchtest.py : the ? menu's Soft scroll (on at start ; off : a page, the knob, the wheel jump at once) and Show markdown (off at
start ; on : the style keys and menus do nothing), both from the keys ; the menu's marks"""
import sys, os
sys.path.insert(0, '.')
import emu
from emu import K
L = emu.lbl
d = b'\r'.join(b'Line %d of the page, a few words more.' % i for i in range(200)); fn = '/tmp/sw%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(d)
emu.DOC0 = fn; e = emu.Emu(); ram = e.mem.ram; m = e.mpu; e.run_frames(60); e.run_until('loop'); os.remove(fn)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
RR = emu.const('RR')
ss = L['scroll_step']; op = next(a + 1 for a in range(ss, ss + 120) if ram[a] == 0xC9 and ram[a + 1] == RR)   # cmp #RR : Soft scroll's byte
fails = 0
def check(name, ok, info=''):
    global fails; print('%-58s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info)); fails += not ok
def frames(n):
    for _ in range(n): e.run_frames(1)
def press(k, *mods, n=3):
    e.keys = {K[x] for x in (k,) + mods}; frames(n); e.keys = set(); frames(6)
def rest():
    for _ in range(300):
        frames(1)
        if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']]: break
    e.run_until('loop')
marks = []
def help_item(i):                                       # RUN/STOP, left to the ? menu, down to the item ; its mark ; RETURN
    press('STOP'); press('RIGHT', 'LSHIFT')
    for _ in range(i): press('DOWN')
    frames(4); a = e.indices(); marks.append(a.copy()); press('RET'); rest()
def page_frames():                                      # Page down from the top : frames until the view is there
    e.run_until('loop'); ram[L['cursor']] = ram[L['cursor'] + 1] = 0; ram[L['vt']] = ram[L['vt'] + 1] = 0; rest()
    e.keys = {K['DOWN'], K['CBM'], K['LSHIFT']} if 0 else set()
    rc = lambda a, x=0: (setattr(m, 'a', x), None)
    e.run_until('loop'); sp = m.sp; ram[0x100 + sp] = 0xFF; ram[0x100 + sp - 1] = 0xEF; m.sp = sp - 2; sv = m.pc
    m.pc = L['ovl_use']; m.a = 3                                   # (OV_MS)
    while m.pc != 0xFFF0: e.step()
    ram[0x100 + sp] = 0xFF; ram[0x100 + sp - 1] = 0xEF; m.sp = sp - 2; m.pc = L['page_step']; m.a = 1
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp; t = w('vt'); n = 0
    while w('vp') != t and n < 100: frames(1); n += 1
    return n, t
check('at start : Soft scroll on, Show markdown off', ram[op] == RR and ram[L['md_on']] == 0, (ram[op], ram[L['md_on']]))
n0, t0 = page_frames(); check('Soft scroll : a page glides', n0 > 4 and t0 > 100, (n0, t0))
mn = next(a for a in range(op, op + 60) if ram[a] == 0xA9 and ram[a + 1] == 1)       # lda #SS_MIN : the near step
help_item(3); check('? > Soft scroll : off', ram[op] == 17 and ram[mn] == 0xA5 and ram[mn + 1] == L['ss_d'], (ram[op], ram[mn], ram[mn + 1]))
n1, t1 = page_frames(); check('   a page at once (2 frames : started, drawn)', n1 <= 2 and n1 < n0 and t1 == t0, (n1, n0, t1, t0))
help_item(3); check('? > Soft scroll again : on', ram[op] == RR and ram[mn] == 0xA9 and ram[mn + 1] == 1, ram[op])
help_item(5); check('? > Show markdown : on', ram[L['md_on']] == 1)
T = emu.const('TEXT'); before = bytes(ram[T:T + w('doclen')])
e.run_until('loop'); ram[L['cursor']] = 5; ram[L['cursor'] + 1] = 0; frames(3)
press('RIGHT', 'CBM'); press('RIGHT', 'CBM'); press('F3'); press('F5'); press('F1', 'CBM'); press('3', 'CTRL'); rest()
check('   F3, F5, C=+F1, CTRL+3 : nothing (pure text)', bytes(ram[T:T + w('doclen')]) == before)
help_item(5); check('? > Show markdown again : off', ram[L['md_on']] == 0)
press('F3'); rest(); check('   F3 : bold again', bytes(ram[T:T + w('doclen')]) != before)
a, b = marks[0], marks[1]; diff = (a != b).sum()
check('the menu : Soft scroll\'s mark goes when it is off', diff > 0, diff)
print('failures:', fails); sys.exit(fails > 0)
