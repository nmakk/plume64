"""spellown.py [picture] : Edit > Add word : the own words' file made, added to, read at the next start, hand-edited files, errors."""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, '../spell')]
os.environ.pop('UEMU_CART', None)
import types, emu, splib
src = open(os.path.join(HERE, 'mkdoc.py'), encoding='utf8').read(); mkdoc = types.SimpleNamespace(); ns = {}     # (its codes only : importing it writes doc0.bin)
exec(src[src.index('lat1 = ['):src.index('B, I, U = ')], ns); mkdoc.code, mkdoc.mark = ns['code'], ns['mark']
from emu import K
from uciemu import U
OWN = '/Flash/config/plume-words.txt'; DIC = 'plume-hu.dic'; fails = 0
def check(n, ok, info=''):
    global fails; fails += not ok; print('%-70s %s %s' % (n, 'OK' if ok else 'FAIL', '' if ok else info))
D = splib.Dic()
for w in ('alma', 'fa', 'körte'): D.add(w, splib.WORD); D.add(w, splib.STEM)
D.add('budapest', splib.NAME); D.add('ban', splib.SUFF); BASE = bytes(D.b)
L = emu.lbl
def want(ws):                                           # the list with these words added
    d = splib.Dic(BASE)
    for w in ws: d.add(w, splib.WORD)
    return bytes(d.b)
def start(text, own=None, **k):
    f = {DIC: BASE}
    if own is not None: f[OWN] = own
    fn = '/tmp/spellown%d.bin' % os.getpid(); emu.DOC0 = fn
    with open(fn, 'wb') as h: h.write(b''.join(c if isinstance(c, bytes) else bytes(mkdoc.code(x) if x != '\n' else 13 for x in c) for c in (text if isinstance(text, list) else [text])))
    u = U(f, **k); os.remove(fn); return u
def cur(u, p): e = u.e; e.run_until('loop'); e.mem.ram[L['cursor']:L['cursor'] + 2] = bytes([p & 255, p >> 8]); e.run_frames(4)
def bank(u): b = (u.v('img_bank') + 4 + 14) << 16; return bytes(u.e.reu[b:b + len(BASE)])
def add(u): u.menu(1); u.e.run_frames(90); return u.f.get(OWN)
def ctrlw(u): u.e.press([K['CTRL'], K['w']]); u.e.run_frames(130); return u.f.get(OWN)
def waves(u):                                           # the red pixels of the text area
    u.e.run_frames(120); p = u.e.indices()[30:230, 8:300]; return int((p == 2).sum())
def ok(u): u.e.press([K['RET']]); u.e.run_frames(20)
def at(u, t, p=0):                                      # the cursor : p characters after the start of t
    TX = emu.const('TEXT'); m = u.e.mem.ram; n = m[L['doclen']] | m[L['doclen'] + 1] << 8
    cur(u, bytes(m[TX:TX + n]).index(bytes(mkdoc.code(c) for c in t)) + p)
def closed(u): return u.open is None and [c[1] for c in u.log].count(2) - len(u.fail) == [c[1] for c in u.log].count(3)
T = 'Alma bütykölő űrÁSZÓ kütyü-ban budapest NATO fa x\nkukutyin'
u = start(T); u.menu(2); u.e.run_frames(60); w0 = waves(u)
check('switched on : the list, no own file, the waves there', u.v('sp_on') > 0 and bank(u) == BASE and w0 > 20, w0)
at(u, 'bütykölő', 3); f = add(u)
check('the cursor inside a word : the file made, UTF-8', f == 'bütykölő\n'.encode(), f)
check('the list : its bits and nothing else', bank(u) == want(['bütykölő'])); w1 = waves(u); check('its wave gone, the others there', 0 < w1 < w0, (w0, w1))
at(u, 'űrÁSZÓ', 6); f = ctrlw(u); check('CTRL+W, at its end, with capitals', f == 'bütykölő\nűrÁSZÓ\n'.encode(), f)
at(u, 'kütyü'); f = add(u); check('at its start, with a suffix : only the part that is new goes into the list', f == 'bütykölő\nűrÁSZÓ\nkütyü-ban\n'.encode() and bank(u) == want(['bütykölő', 'űrászó', 'kütyü']), f)
at(u, 'budapest', 1); f = add(u); check('a name, small letters', f.endswith(b'budapest\n') and bank(u) == want(['bütykölő', 'űrászó', 'kütyü', 'budapest']), f)
at(u, 'kukutyin', 8); f = add(u); check('at the end of the text', f.endswith(b'\nkukutyin\n'), f); n = f
check('no message, every file closed, no wave left', not u.dlg() and closed(u) and waves(u) == 0, (u.dlg(), closed(u), waves(u)))
at(u, 'Alma', 2); f = add(u); check('a right word : a message, the file as before', u.dlg() and f == n); ok(u)
at(u, 'NATO', 2); f = add(u); check('an abbreviation : the same', u.dlg() and f == n); ok(u)
if len(sys.argv) > 1:
    e = u.e; e.press([K['STOP']]); e.run_frames(4); e.press([K['RIGHT']]); e.run_frames(8); e.snapshot(sys.argv[1]); e.press([K['STOP']]); e.run_frames(10)
v = start(T, n); v.menu(2); v.e.run_frames(60); check('the next start : all of them known, no wave', bank(v) == bank(u) and waves(v) == 0 and v.f[OWN] == n, waves(v))
HAND = 'elso\r\nm\u00e1sodik\rK\u00e4the \u201eh\u00e1rmas\u201d 12 n\u00e9gyes, - -\u0151z\u0151s-\n' + 'a' * 80 + '\n\u00d6t\u00f6s'
u = start('valami', HAND.encode()); u.menu(2); u.e.run_frames(60)
check('a file edited by hand : any line ends, foreign letters left out', bank(u) == want(['elso', 'második', 'négyes', 'őzős', 'ötös']), 'bits')
at(u, 'valami'); f = add(u); check('added to it : a line end first, the rest as it was', f == (HAND + '\nvalami\n').encode(), f[-30:])
u = start('valami', b''); at(u, 'valami'); f = add(u); check('an empty file, Spelling off : switched on, added', f == b'valami\n' and u.v('sp_on') > 0, f)
u = start('  valami ...  x'); at(u, '..', 1); f = add(u); check('no word at the cursor : a message, no file', u.dlg() and f is None, f)
u = start('valami'); u.deny = (OWN,); at(u, 'valami'); f = add(u); check('cannot be saved : a message, the word known', u.dlg() and f is None and bank(u) == want(['valami']))
if len(sys.argv) > 1: u.e.snapshot(sys.argv[1].replace('.png', '2.png'))
big = b'fa\n' * 18950; u = start('valami', big); at(u, 'valami'); f = add(u); u.e.run_frames(200); check('a file near the size read : added whole or refused', f in (big, big + b'valami\n'), len(f))
u = start([b'va', bytes([mkdoc.mark(1)]), 'lami', bytes([mkdoc.mark(0)]), ' fa']); cur(u, 4); f = add(u); check('a word with a style change inside', f == b'valami\n', f)
W = 'árvíztűrőtükörfúrógép' * 3; u = start(W[:62] + ' fa'); cur(u, 5); f = add(u); check('62 letters on one or two lines : whole, or a message', f == (W[:62] + '\n').encode() or u.dlg() and f is None, f)
rnd = random.Random(3); ws = [''.join(rnd.choice(splib.AL) for _ in range(rnd.randint(2, 14))) for _ in range(400)]
u = start('fa', '\n'.join(ws).encode()); u.menu(2); [u.e.run_frames(20) for _ in range(20)]; d = splib.Dic(bank(u)); new = splib.Dic(BASE)
for w in ws:
    if not new.word(w, False, False): new.add(w, splib.WORD)
check('400 words', bank(u) == bytes(new.b) and all(d.word(w, False, False) for w in ws))
print('failures:', fails); sys.exit(fails > 0)
