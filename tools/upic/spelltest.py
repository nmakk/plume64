"""spelltest.py [word list file] : spell.s against tools/spell/splib.py : tokens found / not found, the cost of one ; without a file
a small list is made here."""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, '../spell')]
import emu, splib
from splib import AL, CODE
rnd = random.Random(5); fails = 0
def rw(a, b): return ''.join(rnd.choice(AL) for _ in range(rnd.randint(a, b)))
ws = [rw(2, 12) for _ in range(3000)]
if len(sys.argv) > 1:
    D = splib.Dic(open(sys.argv[1], 'rb').read())
    txt = '''alma almát szabadság szabadsak kutyaház kutyahás hűtőszekrényajtó Budapest budapest Budapesten Kecskeméten Egerben Sami NATO NATO-ban
    Magyarország magyarország e-mail ABC-s Petőfi tükörfúrógép árvíztűrő arvízturő egyenlőre egyenlöre helyesírás helyesirás hejesírás asztalon asztalonn kérdőív automatikát centiről ordítoztak ordíttoztak kiegyenlítette elfelejtetted fagyit bejaratnál'''.split()
    ws = txt + ['legeslegmegszentségteleníthetetlenebbjeitekként']
else:                                                   # banks sparse enough for real misses : every key kind
    D = splib.Dic()
    st = {rw(2, 8): rnd.randrange(1000) for _ in range(6000)}; en = [(c, rw(1, 5)) for c in range(1000) for _ in range(4)]; D.table(st)
    for i, w in enumerate(ws): D.add(w, splib.WORD + i % 4)
    for c, x in en:
        for a, b in splib.bits(splib.ending_of(c, x), D.nb): D.b[a] |= b
    E = {}
    for c, x in en: E.setdefault(c, []).append(x)
    ws += [s + rnd.choice(E[c]) for s, c in st.items()]             # (a stem + an ending of its class)
L = emu.lbl; e = emu.Emu(); e.run_frames(60); e.run_until('loop'); m = e.mpu; ram = e.mem.ram; sp = m.sp
base = (ram[L['img_bank']] + 4 + 0x0E) << 16
e.reu[base:base + len(D.b)] = D.b
def call(addr, a=0):
    ram[0x100 + sp] = 0xFF; ram[0xFF + sp] = 0xEF; m.sp = sp - 2; m.pc = addr; m.a = a
    while m.pc != 0xFFF0: e.step()
    m.sp = sp
call(L['ovl_use'], 16)
dma = [0]; go = e.reu_go
def count(): dma[0] += 1; go()
e.reu_go = count
def tok(t, first):
    global fails
    b = [0x24 if c == '-' else CODE[c.lower()] | (0x80 if c.isupper() else 0) for c in t]
    ram[L['sp_w']:L['sp_w'] + len(b)] = bytes(b); ram[L['sp_n']] = len(b); ram[L['sp_1st']] = first
    c = m.processorCycles; dma[0] = 0; m.p |= m.INTERRUPT; call(L['sp_tok']); c = m.processorCycles - c
    ok = not m.p & m.CARRY; want = D.token(t, bool(first))
    if ok != want: fails += 1; print('FAIL', t, first, ok, want)
    return ok, c, dma[0]
res = []
if len(sys.argv) > 1:
    for w in ws: r = tok(w, 0); res.append(r); print('  %-48s %-5s %6d cycles, %d DMA' % (w, 'ok' if r[0] else 'RED', r[1], r[2]))
else:
    for _ in range(2500):
        t = rnd.choice(ws); k = rnd.randrange(8)
        if k == 1: t += rnd.choice(ws)
        if k == 2: t = t[:-1] + rnd.choice(AL)
        if k == 3: t += '-' + rnd.choice(ws)
        if k == 4: t = t.upper()
        if k == 5: t = rw(1, 30)
        if k == 6: t = rnd.choice(ws).upper() + '-' + rnd.choice(ws)
        if rnd.random() < .4: t = t[0].upper() + t[1:]
        res.append(tok(t[:60], rnd.randrange(2)))
print('%d tokens, %d right, %d red ; a token : %d cycles and %.1f DMA on average, %d / %d at most' % (len(res), sum(r[0] for r in res),
    sum(not r[0] for r in res), sum(r[1] for r in res) / len(res), sum(r[2] for r in res) / len(res), max(r[1] for r in res), max(r[2] for r in res)))
fails += not (0 < sum(r[0] for r in res) < len(res))
print('failures:', fails); sys.exit(fails > 0)
