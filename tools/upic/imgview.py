"""imgview.py : 26f-U images in the Upic (emulator) - a document with image pairs, the slots filled as the image tool
would (ref.py), a snapshot. usage : imgview.py [out.png]"""
import io, os, sys
sys.path.insert(0, '.')
sys.path.insert(0, '../imgtool')
import emu
import ittest as it
import ref

doc = (b'Images in PlumE 26f-U : a test page.\r'
       b'\x0a\x20Under the first image (left), the text goes on.\r'
       b'\x0b\x0a\x21Under the second one (centred).\r'
       b'\x0c\x0a\x22Under the third one (right).\r'
       b'The end of the page.\r')
path = '/tmp/imgview_doc.bin'
open(path, 'wb').write(doc)
emu.DOC0 = path
pics = [it.samples()[i][1] for i in (1, 0, 3)]           # rgb 240x180, pal 64x48, grey 50x40
slots = []
for d in pics:
    rgb, W, H = ref.png_rgb(d)
    slots.append(ref.slot(rgb, W, H))

e = emu.Emu()
L = emu.lbl
ram = e.mem.ram
done = [False]
def step(orig=e.step):
    if not done[0] and e.mpu.pc == emu.MAIN:
        done[0] = True
        pb = ram[L['img_bank']] + 4
        print('img_bank', hex(ram[L['img_bank']]))
        for k, (w, h, px) in enumerate(slots):
            base = (pb << 16) + k * 0x2000
            e.reu[base:base + len(px)] = px
            e.reu[base + 0x1F40:base + 0x1F49] = bytes([2, 0, 0, 0, 0, 0, 0, w, h])
    orig()
e.step = step
e.run_frames(120)
n = ram[L['nlines']]
lsl = [ram[emu.const('LSL') + i] | ram[emu.const('LSH') + i] << 8 for i in range(n + 1)]
print('nlines', n, 'starts', lsl)
e.snapshot(sys.argv[1] if len(sys.argv) > 1 else '/tmp/imgview.png')
if '--edit' not in sys.argv:
    sys.exit(0)
K = emu.K
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def starts():
    n = ram[L['nlines']]
    return [ram[emu.const('LSL') + i] | ram[emu.const('LSH') + i] << 8 for i in range(n + 1)]
def key(*k):
    e.press([K[x] for x in k]); e.run_frames(12)
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-40s %s %s' % (name, 'OK' if ok else 'FAIL', info))
    fails += not ok
key('DOWN')
check('down from line 0 : the pair line', w('cursor') == 37, w('cursor'))
key('DOWN')
check('down again : the text under the image', w('cursor') >= 39 and w('cursor') < 87, w('cursor'))
key('HOME')
key('DOWN', 'LSHIFT')
check('up from there : the pair line', w('cursor') == 37, w('cursor'))
key('DOWN')
check('down : the start of the text line', w('cursor') == 39, w('cursor'))
dl = w('doclen')
key('DEL')
check('backspace after the image : the pair goes', w('doclen') == dl - 2 and w('cursor') == 37, '%d %d' % (w('doclen'), w('cursor')))
st = starts()
check('no empty lines left', st[2] != st[1] and st.count(st[2]) == 1, st[:6])
key('RIGHT')
check('right', w('cursor') == 38, w('cursor'))
print('failures:', fails)
e.snapshot('/tmp/imgedit.png')
