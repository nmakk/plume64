"""rtfread.py [file.rtf] : the classic's RTF reader (r_byte, the compiled code of mkcart.sh) in py65, every byte of an RTF fed
to it : table formulas of Word and of PlumE come in as "=formula" alone (their result and switches left out : they are
worked out at opening), another field as its result only. With a file : its text is printed and its tables are put through
the Upic's calc_all. Needs build/plumecmd-hu.* (mkcart.sh)."""
import sys, os, re
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from py65.devices.mpu6502 import MPU
B = os.path.join(HERE, '../../build/plumecmd-hu')
with open(B + '.lbl') as f: lbl = {m[2]: int(m[1], 16) for m in re.finditer(r'al ([0-9A-F]+) \.(\S+)', f.read())}
with open(B + '.map') as f: mp = f.read()
seg = lambda n: int(re.search(r'^%s +([0-9A-F]{6})' % n, mp, re.M)[1], 16)
pics = []
def read(rtf):
    mem = [0] * 65536
    with open(B + '.prg', 'rb') as f: p = f.read()[2:]
    mem[0x801:0x801 + len(p)] = p
    for a in range(seg('BSS'), seg('OVERLAY1')): mem[a] = 0
    with open(B + '.prg.1', 'rb') as f: o = f.read()
    mem[seg('OVERLAY1'):seg('OVERLAY1') + len(o)] = o
    m = MPU(memory=mem); out = bytearray()
    mem[2], mem[3] = 0x00, 0xD0                 # the C stack
    mem[lbl['_img_bank']] = 1; pics.clear(); stub = {lbl['_r_picbeg']: 'beg', lbl['_r_pich']: None, lbl['_r_picend']: 'end'}
    mem[lbl['_rnewp']] = mem[lbl['_ruc']] = 1
    for c in rtf:
        m.sp = 0xFD; mem[0x1FE] = 0xEF; mem[0x1FF] = 0xFF; m.pc = lbl['_r_byte']; m.a = c; m.x = 0; n = 0
        while m.pc != 0xFFF0:
            if m.pc == lbl['_r_emit']:          # (the text : collected here)
                out.append(m.a); m.pc = (mem[0x101 + m.sp] | mem[0x102 + m.sp] << 8) + 1; m.sp += 2
            elif m.pc == lbl['_ovl_load']:      # (fix77 : r_ctab runs in overlay 20, then 1 again)
                with open(B + '.prg.%d' % m.a, 'rb') as f: o = f.read()
                mem[seg('OVERLAY1'):seg('OVERLAY1') + len(o)] = o; m.pc = (mem[0x101 + m.sp] | mem[0x102 + m.sp] << 8) + 1; m.sp += 2
            elif m.pc in stub:                  # (reu.s : the picture's data)
                pics.append(stub[m.pc] or chr(m.a)); m.pc = (mem[0x101 + m.sp] | mem[0x102 + m.sp] << 8) + 1; m.sp += 2
            else: m.step()
            n += 1
            assert n < 200000, 'r_byte does not return'
    return bytes(x for x in out if not 0xC0 <= x and not 0x80 <= x < 0)
fails = 0
def check(name, rtf, want):
    global fails
    t = read(rtf.encode('latin1')); ok = all((x in t) if y else (x not in t) for x, y in want)
    print('%-58s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else t)); fails += not ok
row = lambda c: r'{\rtf1\ansi\trowd\cellx3000\cellx6000\pard\plain \intbl {\f0 a\cell }' + c + r'{\f0 \cell }\row \pard\plain {\f0 after\par }}'
fld = lambda i, r: r'{\field\flddirty{\*\fldinst {\rtlch\af0 \hich\loch\f0 %s}}{\fldrslt {\rtlch\lang1024\noproof\f0 %s}}}\sectd ' % (i, r)
END = (b'\xbf\r', 0)
check('Word : =b2*c2 and its result', row(fld('=b2*c2', '100000')), [(b'\xbfa\xbf=b2*c2\r', 1), (b'100000', 0), (b'after', 1)])
check('Word : spaces and switches', row(fld(r' =SUM(D2:D5) \\# "# ##0,00 Ft" \\* MERGEFORMAT ', '118 000,00 Ft')), [(b'=SUM(D2:D5) \r', 1), (b'Ft', 0), (b'MERGE', 0), (b'after', 1)])
check('PlumE : its own field', row(r'{\field{\*\fldinst =B2*C2}{\fldrslt   9,00}}'), [(b'\xbf=B2*C2\r', 1), (b'9,00', 0), (b'after', 1)])
check('a link in a cell : its text only', row(fld('HYPERLINK "http://a.b/"', 'the link')), [(b'\xbfthe link\r', 1), (b'HYPER', 0), (b'http', 0)])
check('a link and a page number in the text', r'{\rtf1 See ' + fld('HYPERLINK "http://a.b/"', 'the link') + ' on ' + fld(' PAGE ', '7') + r'.\par}', [(b'See the link on 7.\r', 1)])
check('a formula outside a table : its result', r'{\rtf1 x ' + fld('=2+3', '5') + r' y\par}', [(b'x 5 y', 1)])
check('a field without a result', r'{\rtf1 x {\field{\*\fldinst PAGE}} y\par}', [(b'x  y', 1)])
check('styles, quotes, alignment as before', r'{\rtf1{\colortbl;\red255\green0\blue0;}\pard\qc {\b B}{\i I}{\ul U}\ldblquote q\rdblquote\emdash\endash\bullet\lquote\rquote\cf1 r\par}', [(b'B', 1), (b'I', 1), (b'U', 1), (b'\xb8q\xb7\xbc\xbb\xbd\xb9\xba', 1)])
FT = r'{\rtf1\ansi\ansicpg1252{\fonttbl{\f0\fbidi \froman\fcharset0 Times;}{\f43\fbidi \froman\fcharset238\fprq2 Times CE;}{\f31528\fcharset238 X CE;}}'
check('Word : o" u" in a Central European font', FT + r"{\f0 cip}{\f43 \'f5 \'fb \'d5 \'db}{\f0 \'fb}{\f31528 \'f5}\par}", [(b'cip\xb0 \xb2 \xb1 \xb3\x8d\xb0\r', 1)])
check('thousands with any no-break space', row(r"{50\~000 1\'a0250 2\u160\'a0500 3\u8239?750\cell }"), [(b'\xbf50 000 1 250 2 500 3 750\r', 1)])
check('headers, footers, info, fallback shapes left out', r'{\rtf1{\info{\author me}}{\headerr HH}{\footer FF}{\*\generator GG;}{\stylesheet{\s0 Normal;}}x{\shprslt SS}y\par}', [(b'xy\r', 1), (b'H', 0), (b'F', 0), (b'G', 0), (b'S', 0), (b'me', 0)])
check('a picture : its pair in the text', r'{\rtf1 a{\*\shppict{\pict\pngblip 00ff}}{\nonshppict{\pict 11}}b\par}', [(b'a', 1), (b'b', 1)])
ok = pics == ['beg', '0', '0', 'f', 'f', 'end']; print('%-58s %s %s' % ('  its data once, the fallback picture left out', 'OK' if ok else 'FAIL', pics)); fails += not ok
def write(doc):                                 # tbl_rtf (OVERLAY16) : the table at the start of doc -> RTF
    mem = [0] * 65536
    with open(B + '.prg', 'rb') as f: p = f.read()[2:]
    mem[0x801:0x801 + len(p)] = p
    for a in range(seg('BSS'), seg('OVERLAY1')): mem[a] = 0
    with open(B + '.prg.16', 'rb') as f: o = f.read()
    mem[seg('OVERLAY16'):seg('OVERLAY16') + len(o)] = o
    m = MPU(memory=mem); out = bytearray(); mem[2], mem[3] = 0x00, 0xD0; sreg = 4
    m.sp = 0xFD; mem[0x1FE] = 0xEF; mem[0x1FF] = 0xFF; m.pc = lbl['_tbl_rtf']; m.a = m.x = mem[sreg] = mem[sreg + 1] = 0; n = 0
    while m.pc != 0xFFF0:
        ax = m.a | m.x << 8; csp = mem[2] | mem[3] << 8; st = m.pc; n += 1
        assert n < 5000000, 'tbl_rtf does not return'
        if st == lbl['_doc_total']: m.a, m.x, mem[sreg], mem[sreg + 1] = len(doc) & 255, len(doc) >> 8, 0, 0
        elif st == lbl['_doc_read']:            # (buffer, place, count)
            g = int.from_bytes(bytes(mem[csp:csp + 4]), 'little'); b = mem[csp + 4] | mem[csp + 5] << 8
            mem[b:b + ax] = list(doc[g:g + ax].ljust(ax, b'\0')); csp += 6; mem[2], mem[3] = csp & 255, csp >> 8
        elif st == lbl['_rtf_put']: out += bytes(mem[0x540:0x540 + ax])     # (outbuf)
        else: m.step(); continue
        m.pc = (mem[0x101 + m.sp] | mem[0x102 + m.sp] << 8) + 1; m.sp += 2
    return bytes(out).decode('latin1')
bo = b'\xbe\x22FF\r'
t = write(bo + b'\xbf=1 250 000,50 \xbf=? \r\xbf=SUM(ABOVE)\xbf=B2+1\r' + bo + b'\xbf50 000\xbf=-1 250 =A1*2\r' + bo + b'after\r')
for w in (r'{\field{\*\fldinst =SUM(ABOVE)}{\fldrslt   1 250 000,50}}\cell', r'{\field{\*\fldinst =B2+1}{\fldrslt   ?}}\cell', r'\intbl 50 000\cell', r'{\field{\*\fldinst =A1*2}{\fldrslt   -1 250}}\cell'):
    ok = w in t; print('%-58s %s %s' % ('saved : ' + w[:48], 'OK' if ok else 'FAIL', '' if ok else t)); fails += not ok
check('saved and read back : the formulas', r'{\rtf1 ' + t + '}', [(b'\xbf=SUM(ABOVE)\xbf=B2+1\r', 1), (b'\xbf50 000\xbf=A1*2\r', 1)])
if len(sys.argv) > 1:
    with open(sys.argv[1], 'rb') as f: t = read(f.read())
    print(t.decode('latin1').replace('\r', '\n'))
    with open('/tmp/rtfread_doc.bin', 'wb') as f: f.write(t)
    import emu
    emu.DOC0 = '/tmp/rtfread_doc.bin'; e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
    e.run_frames(150); e.run_until('loop'); sp = m.sp
    for addr, a in ((L['ovl_use'], 9), (L['calc_all'], None)):
        ram[0x100 + sp] = 0xFF; ram[0xFF + sp] = 0xEF; m.sp = sp - 2; sv = m.pc; m.pc = addr
        if a is not None: m.a = a
        while m.pc != 0xFFF0: e.step()
        m.pc = sv; m.sp = sp
    e.run_frames(30); TX = emu.const('TEXT'); n = ram[L['doclen']] | ram[L['doclen'] + 1] << 8
    print('---- worked out\n' + bytes(ram[TX:TX + n]).decode('latin1').replace('\r', '\n')); e.snapshot('/tmp/rtfread.png')
print('failures:', fails)
sys.exit(fails != 0)
