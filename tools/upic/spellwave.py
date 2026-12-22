"""spellwave.py [long] [en] [seed] [word list, picture, text] : the red waves : which tokens get one (against a Python tokenizer and splib), the picture
after typing, scrolling, selecting the same as a fresh one, the word at the cursor left alone until the cursor leaves it, off : gone."""
import sys, os, random, re
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, '../spell')]
import emu, splib, types
from emu import K
src = open(os.path.join(HERE, 'mkdoc.py'), encoding='utf8').read(); mkdoc = types.SimpleNamespace(); ns = {}     # (its codes only : importing it writes doc0.bin)
exec(src[src.index('lat1 = ['):src.index('B, I, U = ')], ns); mkdoc.code, mkdoc.mark = ns['code'], ns['mark']
args = [a for a in sys.argv[1:] if a not in ('long', 'en')]; LONG = 'long' in sys.argv; EN = 'en' in sys.argv; seed = int(args[0]) if args else 1; rnd = random.Random(seed); fails = 0
def check(n, ok, info=''):
    global fails; fails += not ok
    if n or not ok: print('%-62s %s %s' % (n[:62], 'OK' if ok else 'FAIL', '' if ok else info))
good = 'alma körte szilva a az és nagyon jó volt ház asztal kis nagy fekete fehér Péter ült olvasott könyvet szép idő mert tegnap'.split()
bad = 'almma körtte szillva naygon hzá asztall fekette fehréb olvasótt könyvvet szpé tegnpa Xaver Zorka'.split()
if len(args) > 1: D = splib.Dic(open(args[1], 'rb').read(), banks=splib.BANKS_EN if EN else splib.BANKS)
else:
    D = splib.Dic()
    for w in good: D.add(w.lower(), splib.NAME if w[0].isupper() else splib.WORD)
# ---- the document : (text, style markers mixed in)
enc = {c: mkdoc.code(c) for c in splib.AL + splib.AL.upper()}; dec = {v: k for k, v in enc.items()}
M = lambda st: bytes([mkdoc.mark(st)])
def words(n):
    o = b''; first = True
    for i in range(n):
        w = rnd.choice(good if rnd.random() < .75 else bad); k = rnd.random()
        if first: w = w[0].upper() + w[1:]
        if k < .05: w = w + '-' + rnd.choice(good)
        elif k < .08: w = w + '5'
        elif k < .10: w = 'www.' + w + '.hu'
        elif k < .12: w = w + '-'
        elif k < .14: w = '(' + w + ')'
        elif k < .16: w = w.upper()
        b = bytes(mkdoc.code(c) for c in w)
        if rnd.random() < .15: j = rnd.randrange(len(b) + 1); b = b[:j] + M(rnd.choice([1, 2, 4, 5, 0x50, 0x80])) + b[j:] + M(0)
        p = rnd.choice([' '] * 8 + [', ', '. ', '! ', ': ']); first = p[0] in '.!:'
        o += b + p.encode()
    return o[:-1]
def table():
    T = [30, 30]; bo = b'\xbe' + bytes([0x22] + [0x20 + w for w in T]) + b'\r'; o = bo
    for c in (['Almma', 'alma'], ['=12,50 =summa(above)', 'szép idő']): o += b''.join(b'\xbf' + bytes(mkdoc.code(x) for x in t) for t in c) + b'\r' + bo
    return o
doc = words(40) + b'\r\x09' + words(60) + b'\r\x0b' + words(8) + b'\r' + table() + words(30) + b'\r\x0c' + words(9) + b'\r' + b'\r'.join(words(rnd.randint(1, 50)) for _ in range(14)) + b'\r'
if LONG: doc = (b'\r' if seed % 2 else b' ').join(words(rnd.randint(60, 300)) for _ in range(12))      # (the window slides ; paragraphs longer than it)
if len(args) > 1:
    t = open(args[3], encoding='utf8').read() if len(args) > 3 else 'A hejesírás-ellenőrző pirossal aláhuzza azt, ami nem jó. Tegnap Kovács Béla elment Kecskemétre, és vett egy kiló almátt.\nArvíztűrő tükörfurógép. Egyenlőre ennyi.\n'
    doc = bytes(mkdoc.code(c) if c != '\n' else 13 for c in t)
fn = '/tmp/spellwave%d.bin' % os.getpid(); emu.DOC0 = fn
with open(fn, 'wb') as f: f.write(doc)
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
base0 = None; waves = {}; worst = [0, 0]
def step(orig=e.step):
    if m.pc == L['sq_wave'] and ram[L['ovl_cur']] == 16:
        q = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
        waves[q('sq_ts')] = q('sq_e')
    if m.pc == L['sp_tick'] and ram[L['ovl_cur']] == 16: step.t = m.processorCycles; step.sp = m.sp; step.f = ram[0xF5]
    if step.t is not None and m.sp == ((step.sp + 2) & 255) and m.pc < 0x2000: worst[0] = max(worst[0], m.processorCycles - step.t); worst[1] = max(worst[1], (ram[0xF5] - step.f) & 255); step.t = None
    orig()
step.t = None; step.sp = 0
e.step = step
e.run_frames(60); e.run_until('loop'); os.remove(fn)
b = (ram[L['img_bank']] + 4 + 0x0E) << 16; e.reu[b:b + len(D.b)] = D.b
if EN:                                                  # (the English list : its size in OV_SPL's sp_nb, there or in its REU image)
    ram[L['sp_en']] = 1; a = L['sp_nb']
    if ram[L['ovl_cur']] == 16: ram[a] = 7
    else: e.reu[0x35000 + a - 0xC000] = 7
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
TX = emu.const('TEXT'); text = lambda: bytes(ram[TX:TX + w('doclen')])
def call(addr):
    sp = m.sp; sv = m.pc; ram[0x100 + sp] = 0xFF; ram[0xFF + sp] = 0xEF; m.sp = sp - 2; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def settle():
    for _ in range(400):
        e.run_frames(1)
        if (ram[L['sp_on']] < 2 or ram[L['sp_on']] == 2 and ram[L['idle']] > 16) and w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']] and ram[L['ui_dirty']] == 0: break
    else: check('it comes to rest', False)
    e.run_frames(3); e.run_until('loop')
def pic():                                              # the text area without the cursor and the pointer
    e.run_until('loop'); call(L['cur_hide']); call(L['ptr_hide']); p = e.indices(); call(L['ptr_show'])
    return p[24:244, :340].copy()
def expected():                                         # {start: end} of the wrong tokens, in the visible lines
    t = text(); out = {}; cu = w('cursor'); line0 = w('vp') // 10; n = ram[L['nlines']]; LS = [ram[0xD820 + i] | ram[0xD886 + i] << 8 for i in range(n + 1)]
    for l in range(line0, min(n, (w('vp') + 219) // 10 + 1)):
        a, z = LS[l], LS[l + 1]; seg = t[a:z]
        if seg[:1] == b'\xbe': continue
        ch = [(a + i, x) for i, x in enumerate(seg) if not (x >= 0xC0 or (x < 32 and mkdoc_mark(x)))]
        s = ''.join(dec.get(x, chr(x) if x < 127 else '\x01') for _, x in ch); pos = [p for p, _ in ch]
        for mm in re.finditer('[%s]+(?:-+[%s]+)*' % (LET, LET), s):
            i, j = mm.span(); pv = s[i - 1:i]; nx = s[j:j + 1]; tail = s[j:].lstrip('-')[:1]
            if pv and pv in '-@_./0123456789' or pv and pv in LET: continue
            after = tail if nx == '-' else nx
            if after and after in '@_0123456789': continue
            if after == '.':
                k = j + (len(s[j:]) - len(s[j:].lstrip('-'))); nn = s[k + 1:k + 2]
                if nn and nn in LET: continue
            if seg[:1] == b'\xbf' and s[:i].split(s[0])[-1].startswith('='): continue
            e1 = pos[j - 1] + 1
            if pos[i] < cu <= e1: continue
            first = True                                # back to the start of the sentence
            for x in reversed(t[:pos[i]]):
                if x in (13, 0xBF) or chr(x) in '.!?:': break
                if x in dec or chr(x) in '0123456789': first = False; break
            else: first = False
            if not D.token(mm[0], first): out[pos[i]] = e1
    return out
LET = splib.AL + splib.AL.upper(); marks = {mkdoc.mark(s) for s in list(range(8)) + [0x80 | c << 3 | 0x40 | b for c in range(8) for b in (0, 1)] + [0x80, 0x81]}
def mkdoc_mark(x): return x in marks
def fresh(name):                                        # everything looked at again : the same waves and the same picture
    settle(); p1 = pic(); ram[L['sp_on']] = 0; call(L['cur_hide']); call(L['draw_view']); off = pic(); waves.clear(); ram[L['sp_on']] = 0xFF; ram[L['idle']] = 14; settle(); p2 = pic(); ex = expected(); check(name + ' : a text', len(text()) > 50)
    check(name + ' : the waves', waves == ex, (sorted(set(waves.items()) ^ set(ex.items())), [text()[a:z] for a, z in set(waves.items()) ^ set(ex.items())]))
    r0 = w('cursor'); c = max(i for i in range(ram[L['nlines']]) if (ram[0xD820 + i] | ram[0xD886 + i] << 8) <= r0) * 10 - w('vp')
    dd = p1 != p2 if LONG else (p1 == 2) != (p2 == 2)                         # (a wave the cursor walked into stays : its line not compared ; the red
    # only : a shown formula left by the cursor differs from a fresh picture with spelling off too)
    if c > -10: dd[max(c, 0):max(c + 10, 0)] = False
    rows = sorted({int(y) for y in dd.any(axis=1).nonzero()[0]})
    check(name + ' : the picture', not dd.any(), (int(dd.sum()), 'rows', rows[:6], 'cursor line at', c, 'vp', w('vp'), 'cols', [int(x) for x in dd.any(axis=0).nonzero()[0]][::20]))
    d = p2 != off; check(name + ' : only red added', set(p2[d].tolist()) <= {2} and (d.any() or not ex), set(p2[d].tolist()))
    return len(ex)
ram[L['sp_on']] = 0xFF; ram[L['idle']] = 14
n = fresh('start'); print('   %d waves in the view' % n)
if len(args) > 2: e.snapshot(args[2]); print('failures:', fails); sys.exit(fails > 0)
def key(*k): e.press([K[x] for x in k], 2, 3)
if LONG:                                                # fast scrolling far down and back, a little typing
    for r in range(8):
        what = ['down', 'up', 'down', 'up', 'type', 'down', 'up', 'up'][r]; wb = w('win_base')
        for _ in range(rnd.randint(20, 60) if what != 'type' else 5): key(*{'down': ('DOWN',), 'up': ('LSHIFT', 'DOWN'), 'type': ('m',)}[what])
        fresh('long %d %s (window %d -> %d)' % (r, what, wb, w('win_base')))
    print('failures:', fails); sys.exit(fails > 0)
for r in range(14):
    what = rnd.choice(['type', 'type', 'down', 'up', 'left', 'del', 'ret', 'sel', 'space', 'home'])
    for _ in range(rnd.randint(1, 12) if what != 'ret' else 1):
        if what == 'type': key(rnd.choice('almszkort'))
        elif what == 'down': key('DOWN')
        elif what == 'up': key('LSHIFT', 'DOWN')
        elif what == 'left': key('LSHIFT', 'RIGHT')
        elif what == 'del': key('DEL')
        elif what == 'ret': key('RET')
        elif what == 'space': key(' ')
        elif what == 'home': key('LSHIFT', 'HOME')
        elif what == 'sel': key('CBM', 'RIGHT')
    fresh('%d %s' % (r, what))
settle(); ram[L['sp_on']] = 1                            # a wrong word typed : no wave at the cursor, one after a space
key('RET')
for c in 'xmrk': key(c)
settle(); cu = w('cursor'); waves.clear(); settle(); check('typed : left alone while the cursor is in it', cu not in waves.values())
waves.clear(); key(' '); settle(); check('after a space : marked', cu in waves.values(), waves)
print('sp_tick : at most %d cycles, %d frame borders' % tuple(worst)); print('failures:', fails); sys.exit(fails > 0)
