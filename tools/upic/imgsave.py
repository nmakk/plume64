"""imgsave.py : 26f-U images in a saved RTF (the CRT build, mkcart.sh first). Two pictures are inserted (the classic simulated
at the $0100 stub puts them raw into slots $20, $21 : two PNGs ; JPEG : tools/imgtool/svtest.py) into a left and a centred
paragraph ; then Save : the Upic must run the image tool before the classic (mode 1), so at the classic's call every slot
header +9 / +12 points at the image's RTF shape text in the raw area. The classic's writer is done here as in src/main.c
(rtf_body + reu.s r_imgget : the side digits put in) ; the RTF must hold both pictures byte for byte, its braces balanced."""
import sys, io, re
sys.path.insert(0, '.')
sys.path.insert(0, '../imgtool')
import emu
from emu import K
import ittest
e = emu.Emu()
L = emu.lbl; ram = e.mem.ram; m = e.mpu
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
png = ittest.samples()[1][1]
pal = ittest.samples()[0][1]
pics = [png, pal]
it = open('../imgtool/it.bin', 'rb').read()
e.reu[0x32000:0x32000 + len(it)] = it
calls = []; rtf = [None]
def write_rtf(r, pb):                             # src/main.c rtf_body (images, alignment, CR, plain text)
    dl = r[0x30020] | r[0x30021] << 8
    t = bytes(r[0x31000:0x31000 + dl])
    out = []; al = 0; i = 0
    while i < len(t):
        c = t[i]
        if c == 0x0A:
            n = t[i + 1]; i += 4
            h = (pb << 16) + (n - 0x20) * 0x2000 + 0x1F49
            a = int.from_bytes(r[h:h + 3], 'little'); ln = int.from_bytes(r[h + 3:h + 6], 'little')
            ra = ((pb + 0x20) << 16) + a
            sd = 3 if al == 0x0B else 6 if al == 0x0C else 0
            out.append(''.join(chr(x) if x >= 4 or x == 0 else '221102213'[sd + x - 1] for x in r[ra:ra + ln]))
            continue
        if c in (0x09, 0x0B, 0x0C): al = c; out.append('\\q%s ' % 'rj?c'[c & 3])
        elif c == 13: al = 0; out.append('\\par\\pard\n')
        elif 32 <= c < 128: out.append(chr(c))
        i += 1
    return '{\\rtf1\\ansi{\\fonttbl{\\f0 Times New Roman;}}\\f0\\fs24 ' + ''.join(out) + '}'
def classic():
    r = e.reu
    calls.append(r[0x30001])
    pb = ram[L['img_bank']] + 4
    if r[0x30001] == 96:
        k = len([c for c in calls if c == 96]) - 1
        raw = (pb << 16) + 0x200000 + k * 0x3000
        r[raw:raw + len(pics[k])] = pics[k]
        h = (pb << 16) + k * 0x2000 + 0x1F40
        r[h:h + 9] = bytes([1]) + (k * 0x3000).to_bytes(3, 'little') + len(pics[k]).to_bytes(3, 'little') + bytes(2)
        r[0x302F2] = 0x20 + k
    if r[0x30001] == 5:
        rtf[0] = write_rtf(r, pb)
        r[0x30002] = 2; r[0x3002C] = 0
    else:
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
def typ(t):
    for ch in t:
        e.press([K['RET']] if ch == '\r' else [K[ch]]); e.run_frames(3)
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
def insert():                                     # Edit > Insert image... (the 13th item)
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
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
typ('first\rcentred\r')
e.press([K['DOWN'], K['LSHIFT']]); e.run_frames(3)
e.press([K['CBM'], K['F3']]); e.run_frames(30)   # the second paragraph centred
goto(0); insert()
goto(txt().index(b'centred')); insert()
print('text', txt())
e.press([K['s'], K['CTRL']]); e.run_frames(60)
check('the classic was called with 96, 96, 5', calls == [96, 96, 5], calls)
r = rtf[0] or ''
with open('/tmp/imgsave.rtf', 'w') as f_: f_.write(r)
sh = re.findall(r'\{\\shp\{.*?\\shpwr(\d)\\shpwrk(\d).*?posh\}\{\\sv (\d)\}\}.*?\\(png|jpeg)blip\\picwgoal(\d+)\\pichgoal(\d+)\n([0-9a-f\n]+)\}', r, re.S)
check('two shapes', len(sh) == 2, [s[:6] for s in sh])
if len(sh) == 2:
    check('the PNG : left, text at the right', sh[0][:4] == ('2', '2', '1', 'png'), sh[0][:4])
    check('the PNG : its size as shown (133 x 100)', sh[0][4:6] == ('3192', '2400'), sh[0][4:6])
    check('the PNG : the file byte for byte', bytes.fromhex(sh[0][6].replace('\n', '')) == png)
    check('the second : centred, above / below', sh[1][:4] == ('1', '0', '2', 'png'), sh[1][:4])
    check('the second : 64 x 48', sh[1][4:6] == ('1536', '1152'), sh[1][4:6])
    check('the second : the file byte for byte', bytes.fromhex(sh[1][6].replace('\n', '')) == pal)
check('braces balanced', r.count('{') == r.count('}') and r.count('{') > 4)
pb = ram[L['img_bank']] + 4                           # a big photo : its file does not fit in hex into the raw area : the
h = pb << 16 | 0x1F40; e.reu[h + 4:h + 7] = (0x1F0000).to_bytes(3, 'little')         # picture as shown, a PNG of the slot
rtf[0] = None; e.press([K['s'], K['CTRL']]); e.run_frames(60); q = rtf[0] or ''
sh2 = re.findall(r'\\pngblip\\picwgoal(\d+)\\pichgoal(\d+)\n([0-9a-f\n]+)\}', q, re.S)
p0 = bytes.fromhex(sh2[0][2].replace('\n', '')) if sh2 else b''
from PIL import Image
try: im = Image.open(io.BytesIO(p0)); im.load(); sz = im.size
except Exception as x: sz = str(x)
check('a big photo : still in the RTF, as a PNG of the slot', len(sh2) == 2 and p0 != png and len(p0) < 20000 and sz == (133, 100), (len(sh2), len(p0), sz))
print('failures:', fails)
sys.exit(1 if fails else 0)
