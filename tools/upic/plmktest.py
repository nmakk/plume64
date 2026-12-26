"""plmktest.py : (fix77) an RTF save reads back byte for byte, its style markers too : a marker that changes nothing, two
markers in a row, a marker before an alignment code or at the end were left out by the writer (rtf_body : only the style
changes) and the reader (r_put : a marker at the next character), so the document read back was shorter than the one saved
and a quick save's .bck (its places counted in the saved one) did not match the file. Now such a marker is written as
\\plmk and read back as it was. Random documents through the classic's writer and reader (codes_view, as codestest.py).
Needs build/plumecmd-hu.* (mkcart.sh)."""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
src = open(os.path.join(HERE, 'codestest.py')).read().split('b, i, pl = MK[1]')[0]
exec(src.replace("HERE = os.path.dirname(os.path.abspath(__file__))", "HERE = %r" % HERE))
def mk(s):
    m.a = s; m.sp = 0xFD; mem[0x1FE] = 0xEF; mem[0x1FF] = 0xFF; m.pc = lbl['_mark_of']
    while m.pc != 0xFFF0: m.step()
    return m.a
states = list(range(8)) + [0x40 | c << 3 | st for c in range(8) for st in (0, 1, 2, 4)] + [0xC0 | c << 3 | b for c in range(8) for b in (0, 1)]
MKS = [mk(s) for s in states]
AL = [0x09, 0x0B, 0x0C]
def roundtrip(d):
    msgs.clear(); setdoc(d, 1); codes(1); r = doc(); codes(0); return r, doc()
def check(name, ok, info=''):
    global fails; print('%-62s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info)); fails += not ok
P = MKS[0]; BO = MKS[1]; IT = MKS[2]
for name, d in [('a marker that changes nothing', b'plain ' + bytes([P]) + b'text\r'),
                ('two markers in a row', b'a ' + bytes([BO, IT]) + b'b' + bytes([P]) + b'\r'),
                ('a marker at the end', b'end ' + bytes([BO])),
                ('a marker before an alignment code', b'x\r' + bytes([BO, 0x0B]) + b'centred\r' + bytes([P])),
                ('an alignment code, then a marker', b'x\r' + bytes([0x0B, BO]) + b'centred\r' + bytes([P])),
                ('the novel case : CR, justify, plain after plain', b'one\r' + bytes([0x09, P]) + b'two\r')]:
    r, t = roundtrip(d)
    check(name, t == d, (d, t, r[-120:]))
r, t = roundtrip(b'plain ' + bytes([P]) + b'text\r')
check('  \\plmk in the RTF', b'\\plmk' in r, r[-80:])
r, t = roundtrip(b'Plain ' + bytes([BO]) + b'bold' + bytes([P]) + b' text.\r')
check('no \\plmk when nothing needs it', b'\\plmk' not in r and t == b'Plain ' + bytes([BO]) + b'bold' + bytes([P]) + b' text.\r', r[-80:])
rng = random.Random(int(sys.argv[1]) if len(sys.argv) > 1 else 77)
words = [b'alpha', b'beta', b'gamma', b'delta', b'x', b'\xa0', b'\x80\x81', b'.', b',']
bad = 0
for n in range(int(sys.argv[2]) if len(sys.argv) > 2 else 60):
    d = bytearray(); newp = True
    while len(d) < rng.randint(50, 900):
        k = rng.random()
        if newp and rng.random() < 0.3: d.append(rng.choice(AL))
        newp = False
        if k < 0.25: d.append(rng.choice(MKS))
        elif k < 0.3: d += bytes([rng.choice(MKS), rng.choice(MKS)])
        elif k < 0.4: d.append(13); newp = True
        else: d += rng.choice(words) + b' '
    if rng.random() < 0.3: d.append(rng.choice(MKS))
    d = bytes(d)
    r, t = roundtrip(d)
    if t != d:
        bad += 1
        if bad <= 3:
            i = next((i for i in range(min(len(d), len(t))) if d[i] != t[i]), min(len(d), len(t)))
            print('  doc %d : at %d %s | %s' % (n, i, d[max(0, i - 8):i + 8].hex(' '), t[max(0, i - 8):i + 8].hex(' ')))
check('random documents : read back byte for byte', bad == 0, '%d differ' % bad)
# the .bck's signature (doc_sig, OVERLAY3) : PBK4 leaves an image's n k w out (a save reads back another slot number and $21 $21)
def ovl_n(n):
    with open(B + '.prg.%d' % n, 'rb') as f: o = f.read()
    mem[OV:OV + len(o)] = o; mem[lbl['_ovl_cur']] = n
def sig(d, v4):
    setdoc(d, 1); ovl_n(3); m.a = v4; m.x = 0; call(lbl['_doc_sig']); return m.a | m.x << 8
def old_sig(d):
    t = len(d); s_ = t & 0xFFFF
    for j in range(3):
        g = 0 if j == 0 else t // 2 if j == 1 else (t - 128 if t > 128 else 0)
        for b in d[g:g + min(128, t - g)]: s_ = ((s_ << 1) | (s_ >> 15)) & 0xFFFF ^ b
    return s_
for name, d in [('an image at the start', b'\x0a\x25\x30\x40' + b'x' * 300 + b'\r'),
                ('an image just before the middle sample', b'y' * 147 + b'\x0a\x25\x30\x40' + b'x' * 150 + b'\r'),
                ('an image at the end', b'x' * 300 + b'\r\x0a\x25\x30\x40')]:
    i = d.index(b'\x0a'); e = d[:i + 1] + b'\x20\x21\x21' + d[i + 4:]; c = d[:2] + b'Q' + d[3:]
    if i < 2: c = d[:10] + b'Q' + d[11:]
    check('sig PBK4 : ' + name + ' : n k w do not count', sig(d, 1) == sig(e, 1) and sig(d, 1) != sig(c, 1), (sig(d, 1), sig(e, 1), sig(c, 1)))
    check('sig PBK3 : as before', sig(d, 0) == old_sig(d), (sig(d, 0), old_sig(d)))
# after a save : a file that does not read back byte for byte -> no quick save (F1 saves whole)
stubs[lbl['_bck_del']] = ret0
mem[0x038D] = ord('a'); mem[0x038E] = 0                 # (filename : $038D)
for name, fmt, txt, tb, want in [('RTF : quick save stays', 1, 0, 0, 1), ('RTF with a table : F1 saves whole', 1, 0, 1, 0),
                                 ('Markdown : F1 saves whole', 3, 0, 0, 0), ('TXT : F1 saves whole', 2, 1, 0, 0), ('PLM : quick save stays', 0, 0, 0, 1)]:
    setdoc(b'some text\r', fmt); mem[lbl['_rtf_txt']] = txt; mem[lbl['_rfull']] = tb
    ovl_n(3); call(lbl['_bck_saved_'])
    check('after a save, ' + name, mem[lbl['_jr_ok']] == want, mem[lbl['_jr_ok']])
mem[lbl['_rtf_txt']] = 0
print('failures:', fails); sys.exit(fails > 0)
