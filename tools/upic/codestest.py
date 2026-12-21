"""codestest.py : 26f-U Show markdown on an RTF / Markdown document, the classic's code (mkcart.sh) in py65 : codes_view writes the
document's codes into the REU and reads them back as text (on) ; off : the text is read back as RTF / Markdown. The REU, the overlay loads,
the progress bar and the messages are stand-ins. Needs build/plumecmd-hu.*"""
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from py65.devices.mpu6502 import MPU
B = os.path.join(HERE, '../../build/plumecmd-hu')
with open(B + '.lbl') as f: lbl = {m[2]: int(m[1], 16) for m in re.finditer(r'al ([0-9A-F]+) \.(\S+)', f.read())}
with open(B + '.map') as f: mp = f.read()
seg = lambda n: int(re.search(r'^%s +([0-9A-F]{6})' % n, mp, re.M)[1], 16)
OV = seg('OVERLAY1')
mem = [0] * 65536
with open(B + '.prg', 'rb') as f: p = f.read()[2:]
mem[0x801:0x801 + len(p)] = p
for a in range(seg('BSS'), OV): mem[a] = 0
m = MPU(memory=mem); mem[2], mem[3] = 0x00, 0xD0
reu = bytearray(4 << 20); msgs = []
rd = lambda n, k: sum(mem[lbl[n] + i] << 8 * i for i in range(k))
def wr(n, v, k):
    for i in range(k): mem[lbl[n] + i] = v >> 8 * i & 255
def xfer(st):
    c, r, n = rd('_reu_c64', 2), rd('_reu_addr', 3) + (mem[lbl['_reu_base']] << 16), rd('_reu_len', 2) or 65536
    if st: reu[r:r + n] = bytes(mem[c:c + n])
    else: mem[c:c + n] = list(reu[r:r + n])
def ovl():
    with open(B + '.prg.%d' % m.a, 'rb') as f: o = f.read()
    mem[OV:OV + len(o)] = o; mem[lbl['_ovl_cur']] = m.a
def ret0(): m.a = m.x = 0
stubs = {lbl['_reu_fetch']: lambda: xfer(0), lbl['_reu_stash']: lambda: xfer(1), lbl['_ovl_load']: ovl,
         lbl['_message']: lambda: (msgs.append(1), ret0())}
for n in ('_pg_begin', '_pg_add', '_pg_end', '_disk_busy', '_draw_status', '_show_disk_error', '_draw_title', '_redraw_all'):
    if n in lbl: stubs[lbl[n]] = ret0
def call(pc):
    m.sp = 0xFD; mem[0x1FE] = 0xEF; mem[0x1FF] = 0xFF; m.pc = pc; n = 0
    while m.pc != 0xFFF0:
        n += 1; assert n < 80000000, 'no return pc=%04X' % m.pc
        f = stubs.get(m.pc)
        if f: f(); m.pc = (mem[0x101 + m.sp] | mem[0x102 + m.sp] << 8) + 1; m.sp += 2
        else: m.step()
MK = {}
for s in range(4):
    m.a = s; m.sp = 0xFD; mem[0x1FE] = 0xEF; mem[0x1FF] = 0xFF; m.pc = lbl['_mark_of']
    while m.pc != 0xFFF0: m.step()
    MK[s] = m.a
def doc():                                      # the whole document : before the window (REU), the window (text), the end part (REU)
    wb, dl, sl, se = rd('_win_base', 4), rd('_doclen', 2), rd('_suf_len', 4), rd('_suf_end', 4)
    return bytes(reu[:wb]) + bytes(mem[lbl['_text']:lbl['_text'] + dl]) + bytes(reu[se - sl:se])
def setdoc(d, fmt):
    wr('_win_base', 0, 4); wr('_suf_len', 0, 4); wr('_doclen', len(d), 2); mem[lbl['_text']:lbl['_text'] + len(d)] = list(d)
    mem[lbl['_doc_fmt']] = fmt
def codes(on):
    reu[0x0302F0] = 0x40 if on else 0
    call(lbl['_codes_view'])
wr('_suf_end', 3 << 20, 4); mem[lbl['_reu_base']] = 0
fails = 0
def check(name, ok, info=''):
    global fails; print('%-58s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info)); fails += not ok
b, i, pl = MK[1], MK[2], MK[0]
D = b'Plain ' + bytes([b]) + b'bold' + bytes([pl]) + b' and ' + bytes([i]) + b'it' + bytes([pl]) + b'.\rSecond line.\r'
setdoc(D, 1); codes(1); t = doc()
check('RTF, on : its codes as text', t.startswith(b'{\\rtf1') and b'\\b bold' in t.replace(b'\\b ', b'\\b ') and b'Second line.' in t and mem[lbl['_doc_fmt']] == 1 and not msgs, (t[:200], mem[lbl['_doc_fmt']], msgs))
codes(0); t2 = doc()
check('RTF, off : the formatted text back', t2 == D and mem[lbl['_doc_fmt']] == 1, (t2, D))
setdoc(D, 3); codes(1); t = doc()
check('Markdown, on : its codes', t == b'Plain **bold** and *it*.\rSecond line.\r' and mem[lbl['_doc_fmt']] == 3, t)
codes(0); t2 = doc()
check('Markdown, off : the styles back', t2.replace(bytes([pl]) + b'\r', b'\r' + bytes([pl])).replace(b'\r' + bytes([pl]), b'\r') == D.replace(b'\r' + bytes([pl]), b'\r') and mem[lbl['_doc_fmt']] == 3, (t2, D))
setdoc(b'just text\r', 2); codes(1); check('TXT : nothing changes', doc() == b'just text\r')
print('failures:', fails); sys.exit(fails > 0)
