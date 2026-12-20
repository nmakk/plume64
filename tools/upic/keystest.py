"""keystest.py : the keys of 26f-U : the 0 key (0 after a digit, else o umlaut), i acute on the left arrow, the up arrow (the document's
start / end, far and near, held : once), HOME (delete forward) and Shift + HOME (the line's start / end) ; the C64 layout ; the find window"""
import sys, os
sys.path.insert(0, '.')
import emu
from emu import K
L = emu.lbl; T = emu.const('TEXT'); OE, OEU, I, IU, DEG = 139, 180, 170, 171, 160
fails = 0
def check(name, ok, info=''):
    global fails; print('%-58s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info)); fails += not ok
def start(d):
    global e, ram
    fn = '/tmp/keys%d.bin' % os.getpid()
    with open(fn, 'wb') as f: f.write(d)
    emu.DOC0 = fn; e = emu.Emu(); ram = e.mem.ram; e.run_frames(60); e.run_until('loop'); os.remove(fn)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
l24 = lambda n: w(n) | ram[L[n] + 2] << 16
g = lambda: l24('win_base') + w('cursor')
total = lambda: l24('win_base') + w('doclen') + l24('suf_len')
text = lambda: bytes(ram[T:T + w('doclen')])
def key(*k, n=2, after=8): e.press([K[x] for x in k], n, after); e.run_until('loop')
def put(p): e.run_until('loop'); ram[L['cursor']:L['cursor'] + 2] = bytes([p & 255, p >> 8]); e.run_frames(3); e.run_until('loop')
def typed(*ks):                                         # the keys on the empty first line -> its text, then emptied again
    put(0)
    for k in ks: key(*(k if isinstance(k, tuple) else (k,)))
    r = text().split(b'\r')[0]
    for _ in r: key('DEL')
    return r
start(b'\rSecond line here.\r')
Z = '0'; SH = lambda k: (k, 'LSHIFT'); CB = lambda k: (k, 'CBM')
for name, ks, want in (
    ('alone, after a letter : o umlaut', ('k', Z, 'r', Z), b'k%cr%c' % (OE, OE)),
    ('after a digit : 0', ('1', Z, Z, '5', Z), b'10050'),
    ('a decimal comma, a point, hours', ('1', ',', Z, '5'), b'1,05'),
    ('10:05', ('1', Z, CB(':'), Z, '5'), b'10:05'),
    ('a comma after a word : o umlaut', ('a', ',', Z), b'a,%c' % OE),
    ('after a space : o umlaut', ('5', ' ', Z, 't'), b'5 %ct' % OE),
    ('5- and 10- : o umlaut', ('1', Z, SH('POUND'), Z, 's'), b'10-%cs' % OE),
    ('Shift : the capital', ('1', SH(Z)), b'1%c' % OEU),
    ('C= + 0 : always 0', (CB(Z), ',', '5'), b'0,5'),
    ('C= + left arrow : always o umlaut', ('5', CB('LEFT'), 's'), b'5%cs' % OE),
    ('the left arrow : i acute, its capital', ('LEFT', SH('LEFT')), bytes([I, IU])),
    ('[ ] ^', (('-', 'CBM', 'LSHIFT'), (':', 'CBM', 'LSHIFT'), (';', 'CBM', 'LSHIFT'), CB('UP')), b'_[]^'),
    ('C= + pound : the degree sign', ('2', Z, CB('POUND')), b'20%c' % DEG)):
    r = typed(*ks); check(name, r == want, (r, want))
put(1); key('HOME'); check('HOME : deletes forward', text().startswith(b'\recond'), text()[:10])
put(5); key('HOME', 'LSHIFT'); a = w('cursor'); key('HOME', 'LSHIFT'); b = w('cursor'); check('Shift + HOME : the line\'s start, then its end', (a, b) == (1, 17), (a, b))
key('UP'); a = g(); key('UP'); b = g(); key('UP', n=60); c = g(); check('up arrow, a short text : start, end, held : once', (a, b, c) == (0, total(), 0), (a, b, c, total()))
key(' ', 'CBM'); r = typed('1', Z, 'a', Z, 'UP'); check('the C64 layout : 0 and the arrow as printed', r == b'10a0^', r)
put(3); key('HOME', 'LSHIFT'); check('   Shift + HOME there too', w('cursor') == 1, w('cursor')); key(' ', 'CBM')
e.press([K['f'], K['CTRL']], 2, 40)
for k in ('1', Z, 'k', Z): e.press([K[k]], 2, 8)
check('the find window : 0 after a digit, o umlaut after a letter', bytes(ram[emu.const('findtext') if 'findtext' not in L else L['findtext']:][:5]) == b'10k%c\0' % OE, bytes(ram[L.get('findtext', 0):][:6]))
# a long document, an alignment code first
start(b'\x0b' + b'\r'.join(b'Paragraph %d goes on for more than one line of the page, as most of the paragraphs do.' % i for i in range(900)))
tot = total(); body0 = text()[:200]
for _ in range(3):
    key('UP', after=60); a = g(); ok = text().endswith(b'paragraphs do.') and not l24('suf_len')
    n = ram[L['nlines']]; ls = [ram[0xD820 + i] | ram[0xD886 + i] << 8 for i in range(n + 1)]
    key('UP', after=60); b = g()
    check('a long text : its end, then its start (after the code)', a == tot and ok and ls == sorted(ls) and ls[-1] == ls[n] and (b, l24('win_base')) == (1, 0) and text()[:200] == body0 and total() == tot, (a, tot, ok, b))
    key('RIGHT'); key('UP'); check('   from inside : the start', g() == 1, g())
# a table : a cell's formula
Bo, C = b'\xbe', b'\xbf'; bo = Bo + bytes([0x22, 0x20 + 38, 0x20 + 38]) + b'\r'
start(b'Before.\r' + bo + C + b'=A1*' + C + b'a' + b'\r' + bo + b'After.\r')
p = text().index(b'=A1*') + 4; put(p); key(Z); check('in a cell\'s formula : 0', text()[p:p + 1] == b'0', text()[p - 4:p + 3])
p = text().index(b'\xbfa\r') + 2; put(p); key(Z); check('in a cell\'s text : o umlaut', text()[p:p + 1] == bytes([OE]), text()[p - 2:p + 3])
key('UP', after=30); a = g(); key('UP', after=30); check('up arrow from a cell : the start, the end', (a, g()) == (0, total()), (a, g(), total()))
print('failures:', fails); sys.exit(fails > 0)
