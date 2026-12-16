"""imgview.py : 26f-U images in the Upic (emulator) - a document with image pairs, the slots filled as the image tool
would (ref.py), a snapshot. usage : imgview.py [out.png]"""
import io, os, sys
sys.path.insert(0, '.')
sys.path.insert(0, '../imgtool')
import emu
import ittest as it
import ref

pics = [it.samples()[i][1] for i in (1, 0, 3)]           # rgb 240x180, pal 64x48, grey 50x40
slots = []
for d in pics:
    rgb, W, H = ref.png_rgb(d)
    slots.append(ref.slot(rgb, W, H))
def code(k):                                            # IMG_C n k w, as the image tool leaves it
    w, h = slots[k][0], slots[k][1]
    return bytes([0x0A, 0x20 + k, 0x20 + (h + 9) // 10, 0x20 + (w + 1) // 2])
T = b'The little prince lived on a tiny planet, hardly bigger than a house. Every morning he swept his volcanoes. '
doc = (b'Images in PlumE 26f-U : a test page.\r'
       + code(0) + b'Beside the first image (left), the text goes on. ' + T + T + b'\r'
       + b'\x0b' + code(1) + b'Under the second one (centred).\r'
       + b'\x0c' + code(2) + b'Beside the third one (right). Short.\r'
       + b'The end of the page.\r')
if '--down' in sys.argv:                                # a centred image after a line : down onto it, down again
    doc = b'Before.\r\x0b' + code(1) + b'Centred. ' + T + b'\r' + T
path = '/tmp/imgview_doc%s.bin' % ('_down' if '--down' in sys.argv else '_edit' if '--edit' in sys.argv else '')
with open(path, 'wb') as f_: f_.write(doc)        # (closed now : PyPy flushes late)
emu.DOC0 = path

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
if '--edit' not in sys.argv and '--down' not in sys.argv:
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
if '--down' in sys.argv:                                # (the image's x is not the text's : not past the first line)
    key('DOWN'); key('DOWN')
    check('down from the image : the text under it', w('cursor') == 13, w('cursor'))
    dl = w('doclen'); key('DEL')
    check('backspace there : the image code goes', w('doclen') == dl - 4, '%d %d' % (w('doclen'), dl))
    print('failures:', fails); sys.exit(1 if fails else 0)
key('DOWN')
check('down from line 0 : the image line', w('cursor') == 37, w('cursor'))
key('DOWN')
check('down again : the text beside the image', 81 <= w('cursor') < 119, w('cursor'))
key('DOWN', 'LSHIFT')
check('up from there : the image line', w('cursor') == 37, w('cursor'))
key('RIGHT')
check('right : over the image code', w('cursor') == 41, w('cursor'))
key('RIGHT', 'LSHIFT')
check('left : back before it', w('cursor') == 37, w('cursor'))
key('RIGHT')
key('x')
st = starts()
check('a letter beside the image : still wrapped', st[2] - st[1] < 50 and w('cursor') == 42, (st[:4], w('cursor')))
key('DEL')
dl = w('doclen')
key('DEL')
check('backspace after the image : the code goes', w('doclen') == dl - 4 and w('cursor') == 37, '%d %d' % (w('doclen'), w('cursor')))
st = starts()
check('no narrow lines left', st[2] - st[1] > 50, st[:6])
print('failures:', fails)
e.snapshot('/tmp/imgedit.png')
sys.exit(1 if fails else 0)
