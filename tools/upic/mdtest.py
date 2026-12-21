"""mdtest.py : 26f-U Markdown, the classic's code (mkcart.sh) in py65 : md_fix (mdfix.s, OVERLAY8) turns the read text into styles in
place ; rtf_body with rtf_txt 2 (OVERLAY6) writes the styles as Markdown ; a round trip. Needs build/plumecmd-hu.*"""
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from py65.devices.mpu6502 import MPU
B = os.path.join(HERE, '../../build/plumecmd-hu')
with open(B + '.lbl') as f: lbl = {m[2]: int(m[1], 16) for m in re.finditer(r'al ([0-9A-F]+) \.(\S+)', f.read())}
with open(B + '.map') as f: mp = f.read()
seg = lambda n: int(re.search(r'^%s +([0-9A-F]{6})' % n, mp, re.M)[1], 16)
def machine(ovl):
    mem = [0] * 65536
    with open(B + '.prg', 'rb') as f: p = f.read()[2:]
    mem[0x801:0x801 + len(p)] = p
    for a in range(seg('BSS'), seg('OVERLAY1')): mem[a] = 0
    with open(B + '.prg.%d' % ovl, 'rb') as f: o = f.read()
    mem[seg('OVERLAY1'):seg('OVERLAY1') + len(o)] = o
    m = MPU(memory=mem); mem[2], mem[3] = 0x00, 0xD0
    return m, mem
def call(m, mem, pc, a=0, stubs={}):
    m.sp = 0xFD; mem[0x1FE] = 0xEF; mem[0x1FF] = 0xFF; m.pc = pc; m.a = a; m.x = 0; n = 0
    while m.pc != 0xFFF0:
        n += 1; assert n < 60000000, 'no return'
        f = stubs.get(m.pc)
        if f: f(); m.pc = (mem[0x101 + m.sp] | mem[0x102 + m.sp] << 8) + 1; m.sp += 2
        else: m.step()
m, mem = machine(8)
MK = {}
for s in range(4): call(m, mem, lbl['_mark_of'], s); MK[m.a] = '<%s>' % ('', 'b', 'i', 'bi')[s]
def show(t): return ''.join(MK.get(c, chr(c) if c != 13 else '|') for c in t)
def fix(md):
    m, mem = machine(8); reu = bytearray(md) + bytes(64)
    a = lambda n, k: sum(mem[lbl[n] + i] << 8 * i for i in range(k))
    def xfer(st):
        c, r, n = a('_reu_c64', 2), a('_reu_addr', 3), a('_reu_len', 2)
        assert r + n <= len(reu) and n <= 256, (r, n)
        if st: reu[r:r + n] = bytes(mem[c:c + n])
        else: mem[c:c + n] = list(reu[r:r + n])
    n = len(md)
    for i in range(4): mem[lbl['_md_len'] + i] = n >> 8 * i & 255
    w = []                                      # (in place : never past what was read)
    def st():
        xfer(1); w.append(a('_reu_addr', 3) + a('_reu_len', 2))
    call(m, mem, lbl['_md_fix'], 0, {lbl['_reu_fetch']: lambda: xfer(0), lbl['_reu_stash']: st})
    L = a('_md_len', 3)
    return bytes(reu[:L]), mem[lbl['_md_fm']]
fails = 0
def check(name, ok, info=''):
    global fails; print('%-58s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info)); fails += not ok
for name, md, want in (
    ('bold, italic, both', b'a **b** c *d* e ***f*** g\r', 'a <b>b<> c <i>d<> e <bi>f<> g|'),
    ('a heading : bold to the line end', b'# Title\rtext\r', '<b>Title|<>text|'),
    ('## and #tag', b'## Sub\r#tag x\r', '<b>Sub|<>#tag x|'),
    ('a lone * between spaces, a bullet', b'5 * 3\r* item\r', '5 * 3|* item|'),
    ('escaped \\* and \\\\', b'a \\*b\\* \\\\ c\r', 'a *b* \\ c|'),
    ('bold then italic inside', b'**a *b* c**\r', '<b>a <bi>b<b> c<>|'),
    ('no Markdown : unchanged', b'plain text, 2*3=6.\r', 'plain text, 2<i>3=6.|')):
    t, fm = fix(md); check(name, show(t) == want, (show(t), want))
long = b''.join(b'Line %d **bold %d** and *it*.\r' % (i, i) for i in range(4000))
t, fm = fix(long)
check('a long text (128 KB, across a 64 KB bank)', t.count(13) == 4000 and fm and show(t).startswith('Line 0 <b>bold 0<> and <i>it<>.|') and show(t).endswith('Line 3999 <b>bold 3999<> and <i>it<>.|'), show(t[-60:]))
def write(doc):                                 # rtf_body, rtf_txt 2 (OVERLAY6)
    m, mem = machine(6); out = bytearray(); sreg = 4
    mem[lbl['_rtf_txt']] = 2
    def total(): m.a, m.x = len(doc) & 255, len(doc) >> 8; mem[sreg] = mem[sreg + 1] = 0
    def rd():
        csp = mem[2] | mem[3] << 8; ax = m.a | m.x << 8
        g = int.from_bytes(bytes(mem[csp:csp + 4]), 'little'); b = mem[csp + 4] | mem[csp + 5] << 8
        mem[b:b + ax] = list(doc[g:g + ax].ljust(ax, b'\0')); csp += 6; mem[2], mem[3] = csp & 255, csp >> 8
    def put(): out.extend(mem[0x540:0x540 + (m.a | m.x << 8)])
    call(m, mem, lbl['_rtf_body'], 0, {lbl['_doc_total']: total, lbl['_doc_read']: rd, lbl['_rtf_put']: put})
    return bytes(out)
INV = {v: k for k, v in MK.items()}
def doc(s):                                     # '<b>' etc. -> markers, '|' -> CR
    o = bytearray(); i = 0
    while i < len(s):
        if s[i] == '<': j = s.index('>', i); o.append(INV[s[i:j + 1]]); i = j + 1
        else: o.append(13 if s[i] == '|' else ord(s[i])); i += 1
    return bytes(o)
for name, d, want in (
    ('saved : bold, italic, both', 'a <b>b<> c <i>d<> e <bi>f<> g|', b'a **b** c *d* e ***f*** g\n'),
    ('saved : closed at the line end, opened again', '<b>one|two<>|', b'**one**\n**two**\n'),
    ('saved : * and \\ escaped', '2*3 \\|', b'2\\*3 \\\\\n')):
    t = write(doc(d)); check(name, t == want, (t, want))
src = b'# Head\ra **b** *i* ***bi*** \\* x\r'
t1, _ = fix(src); md2 = write(t1).replace(b'\n', b'\r'); t2, _ = fix(md2)
nz = lambda t: show(t).replace('<>|', '|<>')               # (a style's end before or after the line's end : the same)
check('round trip : read, write, read again (a heading as bold)', nz(t1) == nz(t2), (show(t1), md2, show(t2)))
print('failures:', fails); sys.exit(fails > 0)
