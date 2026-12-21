"""imgins.py : 26f-U Edit > Insert image... (the CRT build, mkcart.sh first) : the classic simulated at the $0100 stub (it puts a
Koala picture raw into slot $20, as ii_ in src/main.c does), the real image tool decodes it, the Upic inserts the image code.
Case 1 : the cursor at a paragraph start -> IMG_C n k w there ; case 2 : inside a centred paragraph -> CR, the alignment code, the code."""
import sys
sys.path.insert(0, '.')
sys.path.insert(0, '../imgtool')
import emu
from emu import K
import ittest
doc = b'First paragraph of text.\r\x0bCentred one here.\r'
path = '/tmp/imgins_doc.bin'
with open(path, 'wb') as f_: f_.write(doc)        # (closed now : PyPy flushes late)
emu.DOC0 = path
e = emu.Emu()
L = emu.lbl; ram = e.mem.ram; m = e.mpu
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
koala = ittest.c64pic(1)
it = open('../imgtool/it.bin', 'rb').read()
e.reu[0x32000:0x32000 + len(it)] = it
calls = []
def classic():
    r = e.reu
    calls.append(r[0x30001])
    if r[0x30001] == 96:
        pb = ram[L['img_bank']] + 4
        k = len(calls) - 1                        # slot $20 + k, the raw data one after the other
        raw = (pb << 16) + 0x200000 + k * 0x3000
        r[raw:raw + len(koala)] = koala
        h = (pb << 16) + k * 0x2000 + 0x1F40
        r[h:h + 9] = bytes([1]) + (k * 0x3000).to_bytes(3, 'little') + len(koala).to_bytes(3, 'little') + bytes(2)
        r[0x302F2] = 0x20 + k
    r[0x30002] = 0
def step(orig=e.step):
    if m.pc == 0x0100:
        classic()
        m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1
        m.sp = (m.sp + 2) & 255
        ram[1] = 0x35
        return
    orig()
e.step = step
e.run_frames(60)
ram[L['has_cls']] = 1
print('img_bank', hex(ram[L['img_bank']]))
def typ(t):
    for ch in t:
        e.press([K['RET']] if ch == '\r' else [K[ch]]); e.run_frames(3)
typ('first\rcentred\r')                         # (the CRT build starts empty)
e.press([K['DOWN'], K['LSHIFT']]); e.run_frames(3)
e.press([K['CBM'], K['F3']]); e.run_frames(30)   # Align centre (C= + F3) on the second paragraph
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def goto(c):
    ram[L['cursor']] = c & 255; ram[L['cursor'] + 1] = c >> 8
    call(L['cursor_moved']); e.run_frames(5)
goto(0)
def insert():                                     # Edit > Insert image... (the 13th item)
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250      # (the pointer away from the menus : no hover)
    e.run_frames(2)
    e.press([K['STOP']]); e.run_frames(4)
    e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(11):                                 # (26f-U : Insert image, Edit item 11)
        e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(120)
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-44s %s %s' % (name, 'OK' if ok else 'FAIL', info))
    fails += not ok
T = emu.const('TEXT')
txt = lambda: bytes(ram[T:T + w('doclen')])
insert()
code = bytes([0x0A, 0x20, 0x20 + 10, 0x20 + 80])
check('at the start : the code first', txt().startswith(code + b'first'), txt()[:12])
check('the cursor after the code', w('cursor') == 4, w('cursor'))
e.snapshot('/tmp/imgins1.png')
p = txt().index(b'centred') + 3                    # into the centred paragraph
goto(p)
before = txt()
insert()
after = txt()
e.press([K['z'], K['CTRL']]); e.run_frames(60)
check('undo : the insertion goes whole', txt() == before, txt())
e.press([K['y'], K['CTRL']]); e.run_frames(60)
check('redo : the insertion back whole', txt() == after, txt())
code2 = bytes([0x0A, 0x21, 0x20 + 10, 0x20 + 80])
check('inside : split, the alignment kept', b'\x0bcen\r\x0b' + code2 + b'tred' in txt(), txt())
check('the cursor after the code', w('cursor') == p + 6, (w('cursor'), p + 6))
check('the classic was called with 96', calls == [96, 96], calls)
e.snapshot('/tmp/imgins2.png')
e.press([K['DEL']]); e.run_frames(20)
check('backspace : the code goes', code2 not in txt(), txt())
print('failures:', fails)
sys.exit(1 if fails else 0)
