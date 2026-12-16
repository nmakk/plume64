"""sbpage.py : 26f-U the 12-image document (as imgscroll.py), the cursor at the end, then page up with clicks on the scroller
above the knob : the view must reach the top (a page that ended on an image's empty line used to stick there)."""
import sys, os
sys.path.insert(0, '.'); sys.path.insert(0, '../imgtool')
import emu, ref
from emu import K
sys.path.insert(0, '../imgtest')
from PIL import Image, ImageDraw
TEXT = ("A kis herceg egy aprocska bolygon elt, amely alig volt nagyobb egy haznal. "
        "Minden reggel kitakaritotta a vulkanjait, es kigyomlalta a majomkenyerfak hajtasait, "
        "mert ha az ember elkesik veluk, soha tobbe nem szabadulhat meg toluk. "
        "Egy nap egy rozsa nyilt ki a bolygon, es a kis herceg nagyon buszke volt ra. ")
slots = []
for i in range(12):
    w, h = 48 + i * 8, 32 + i * 5
    im = Image.new('RGB', (w, h), (200, 100 + i * 10, 50))
    d = ImageDraw.Draw(im); d.rectangle((0, 0, w - 1, h - 1), outline=(0, 0, 0), width=2)
    rgb = [[im.getpixel((x, y)) for x in range(w)] for y in range(h)]
    slots.append(ref.slot(rgb, w, h))
doc = b''
for i, (w, h, px) in enumerate(slots):
    al = b'\x0c' if i % 3 == 1 else b'\x0b' if i % 3 == 2 else b''
    doc += al + bytes([0x0A, 0x20 + i, 0x20 + (h + 9) // 10, 0x20 + (w + 1) // 2]) + ('%d. kep. ' % (i + 1)).encode() + TEXT.encode() + b'\r'
with open('/tmp/sbpage_doc.bin', 'wb') as f_: f_.write(doc)        # (closed now : PyPy flushes late)
emu.DOC0 = '/tmp/sbpage_doc.bin'
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
done = [False]
def step(orig=e.step):
    if not done[0] and m.pc == emu.MAIN:
        done[0] = True
        pb = ram[L['img_bank']] + 4
        for k, (w, h, px) in enumerate(slots):
            base = (pb << 16) + k * 0x2000
            e.reu[base:base + len(px)] = px
            e.reu[base + 0x1F40:base + 0x1F49] = bytes([2, 0, 0, 0, 0, 0, 0, w, h])
    orig()
e.step = step
e.run_frames(120)
wd = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def settle(n=60):
    for _ in range(n):
        e.run_frames(1, limit=8_000_000)
        if wd('vp') == wd('vt') and ram[L['kq_h']] == ram[L['kq_t']]: break
LSL, LSH = emu.const('LSL'), emu.const('LSH')
def tab():
    n = ram[L['nlines']]
    return [ram[LSL + i] | ram[LSH + i] << 8 for i in range(n + 1)]
w3 = lambda n: ram[L[n]] | ram[L[n]+1] << 8 | ram[L[n]+2] << 16
for _ in range(160):
    e.press([K['DOWN']], hold=1, idle=1)
settle(200)
top = lambda: w3('lines_before') + wd('vp') // 10
def click(y):
    x = 2 * emu.FIXC + 4
    ram[L['m_x']] = x & 255; ram[L['m_x'] + 1] = x >> 8; ram[L['m_y']] = y
    e.btn = 1; e.run_frames(3); e.btn = 0; e.run_frames(40)
t0 = top(); seen = [t0]
for i in range(20):
    click(emu.const('SB_Y0') + 2 if 'SB_Y0' in emu.D else 26)
    seen.append(top())
    if seen[-1] == 0: break
print('top lines', seen)
if t0 < 40 or seen[-1] != 0:
    print('FAIL : the page up did not reach the top'); sys.exit(1)
print('failures: 0')
