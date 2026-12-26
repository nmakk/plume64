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
print('failures:', fails); sys.exit(fails > 0)
