"""imgscroll.py : 26f-U a document of 12 images (left / right / centred, as tools/imgtest img_many.rtf) moved through with the cursor,
down then up : after every step the line table must equal a fresh full layout (window slides inside an image's band)."""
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
with open('/tmp/scroll_doc.bin', 'wb') as f_: f_.write(doc)        # (closed now : PyPy flushes late)
emu.DOC0 = '/tmp/scroll_doc.bin'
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
fails = 0
for s in range(300):
    e.press([K['DOWN']] if s < 150 else [K['DOWN'], K['LSHIFT']]); settle()
    a = tab()
    call(L['layout_all'])
    b = tab()
    if a != b:
        i = next(i for i in range(min(len(a), len(b))) if a[i] != b[i])
        print('step', s, 'win_base', w3('win_base'), 'first different line', i, a[max(0, i - 2):i + 3], b[max(0, i - 2):i + 3])
        fails += 1
        break
print('steps done, cursor', wd('cursor'), 'win_base', w3('win_base'))
print('failures:', fails)
sys.exit(1 if fails else 0)
