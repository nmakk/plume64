"""tblfuzz.py SEED STEPS [DOC] : 26f-U tables, random editing round and in tables (keys, deletes, row / column ops,
selections, cut, paste, undo). After every step : each table whole (border lines n + 2 bytes, every content line n cells,
no table code in text), a table line always starts a paragraph, the line table matches the text ; an edit inside a cell
leaves the text outside the tables alone, an edit outside leaves the tables alone. On a failure : the step, before / after
in /tmp/tblfuzz_*.bin and a picture."""
import sys, random, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = 0xBE, 0xBF
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 1
steps = int(sys.argv[2]) if len(sys.argv) > 2 else 100
def border(ws): return bytes([B, 0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(bytes([C]) + c.encode() for c in cells) + b'\r'
if len(sys.argv) > 3:
    doc = open(sys.argv[3], 'rb').read()
    if doc[:4] == b'PLM2': doc = doc[6:]
else:
    T3 = [25, 25, 26]
    tab = (border(T3) + content(['Name', 'Colour', 'Size']) + border(T3) + content(['Apple', 'red', 'small'])
           + content(['', 'and green', '']) + border(T3))
    T10 = [7] * 9 + [13]
    doc = (b'A table under this paragraph, three columns and two rows.\r' + tab
           + b'Text again after the table, and a table of ten columns :\r' + border(T10)
           + content([str(i) for i in range(10)]) + border(T10) + b'The end.\r' + tab + b'Last line.\r')
path = '/tmp/tblfuzz_doc%d.bin' % seed
with open(path, 'wb') as f: f.write(doc)
emu.DOC0 = path
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(100)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def setw(n, v): ram[L[n]] = v & 255; ram[L[n] + 1] = v >> 8
def call(addr):
    e.run_until('loop'); sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
TX = emu.const('TEXT'); LSL = emu.const('LSL'); LSH = emu.const('LSH')
txt = lambda: bytes(ram[TX:TX + w('doclen')])
def g24(n): return ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
def full():                                          # the whole document : before the window, the window, after it
    wb = g24('win_base'); se = g24('suf_end'); sl = g24('suf_len')
    return bytes(e.reu[0x40000:0x40000 + wb]) + txt() + bytes(e.reu[0x40000 + se - sl:0x40000 + se])
dlgs = 0
def settle():                                        # back to the main loop : a dialog left open gets RETURN
    global dlgs
    for _ in range(5):
        try:
            e.run_until('loop', limit=4_000_000); return True
        except RuntimeError:
            if dlgs == 0: e.snapshot('/tmp/tblfuzz_dlg%d.png' % seed, 1)
            dlgs += 1; e.keys = {K['RET']}; e.run_frames(3); e.keys = set(); e.run_frames(6)
    return False
def key(*k):
    e.press([K[x] for x in k]); e.run_frames(4)
def at(p):
    if w('anchor') != 0xFFFF:                        # (the selection off as the editor does it : redrawn)
        e.run_until('loop'); sp = m.sp; ret = 0xFFF0 - 1
        for addr, a in ((L['ovl_use'], 0), (L['clear_selection'], None)):
            ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
            sv = m.pc; m.pc = addr
            if a is not None: m.a = a
            while m.pc != 0xFFF0: e.step()
            m.pc = sv; m.sp = sp
    setw('cursor', p); call(L['cursor_moved']); e.run_frames(2)
def menu(mn, i):
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(mn): e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(i): e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(25)
def check(t):
    bad = []; ls = t.split(b'\r'); n = None; prev = None
    for i, l in enumerate(ls[:-1] if t.endswith(b'\r') else ls):
        k = l[:1]
        if k == bytes([B]):
            nn = l[1] - 0x20 if len(l) > 1 else 0
            if not 1 <= nn <= 10 or len(l) != nn + 2: bad.append((i, 'border', l))
            if n is not None and nn != n and prev == 'C': bad.append((i, 'border n', l))
            n = nn; prev = 'B'
        elif k == bytes([C]):
            if n is None: bad.append((i, 'content outside a table', l))
            elif l.count(bytes([C])) != n: bad.append((i, 'cells %d/%d' % (l.count(bytes([C])), n), l))
            prev = 'C'
        else:
            if prev == 'C': bad.append((i, 'table not closed', l))
            if B in l or C in l: bad.append((i, 'table code in text', l))
            n = None; prev = None
    if prev == 'C': bad.append(('end', 'table not closed'))
    return bad
def check_lines(t):                                  # the line table : table lines start a paragraph, starts ascending
    bad = []; nl = ram[L['nlines']]
    st = [ram[LSL + i] | ram[LSH + i] << 8 for i in range(nl + 1)]
    for i in range(nl):
        s = st[i]
        if i and s <= st[i - 1]: bad.append((i, 'line starts not ascending', st[i - 1], s))
        if s < len(t) and t[s] in (B, C) and s and t[s - 1] != 13: bad.append((i, 'table line not at a paragraph start', s))
        if s < len(t) and s and t[s - 1] != 13 and i and st[i - 1] < s:
            if any(t[x] == 13 for x in range(st[i - 1], s - 1)): bad.append((i, 'a CR inside a line', st[i - 1], s))
    return bad
def rcall(addr, x=None, y=None, a=None):
    e.run_until('loop'); sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    if a is not None: m.a = a
    if x is not None: m.x = x
    if y is not None: m.y = y
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
def screen_check():                                  # the picture as a fresh draw_view ; the line table as a fresh layout
    bad = []
    last = None
    for _ in range(60):                              # (the view still gliding : wait)
        v = (w('vp'), ram[L['nlines']])
        if v == last: break
        last = v; e.run_frames(3)
    e.run_frames(2)
    rcall(L['cur_hide'])
    e.snapshot('/tmp/tblfuzz_shown%d.png' % seed, 1)
    a0 = e.indices()
    nl = ram[L['nlines']]
    st0 = [ram[LSL + i] | ram[LSH + i] << 8 for i in range(nl + 1)]
    rcall(L['ovl_use'], a=0); rcall(L['layout_all']); rcall(L['draw_view'])
    nl2 = ram[L['nlines']]
    st1 = [ram[LSL + i] | ram[LSH + i] << 8 for i in range(nl2 + 1)]
    if st0 != st1:
        k = next((i for i in range(min(len(st0), len(st1))) if st0[i] != st1[i]), min(len(st0), len(st1)))
        bad.append(('line table differs from a fresh layout at line', k, st0[max(0, k - 1):k + 2], st1[max(0, k - 1):k + 2]))
    if bad: return bad
    vp0 = w('vp'); wb0 = g24('win_base')
    i0 = vp0 // 10; g0 = wb0 + (ram[LSL + i0] | ram[LSH + i0] << 8)
    rcall(L['ovl_use'], a=4); rcall(L['repaint'])     # (the editor's own rebuild of the view : the truth)
    st_ = 0; last = None
    for _ in range(120):
        v = w('vp')
        st_ = st_ + 1 if v == last else 0
        if st_ >= 4: break
        last = v; e.run_frames(3)
    e.run_frames(2)
    rcall(L['cur_hide'])
    a1 = e.indices()
    best = None                                      # (the shift : the best match of the two pictures)
    for sh_ in range(-40, 41):
        y0_, y1_ = 28 + abs(sh_), 230 - abs(sh_)
        n_ = int((a0[y0_:y1_, 8:340] != a1[y0_ + sh_:y1_ + sh_, 8:340]).sum())
        if best is None or n_ < best[0]: best = (n_, sh_)
    sh = best[1]
    y0, y1 = 28 + abs(sh), 230 - abs(sh)
    d = (a0[y0:y1, 8:340] != a1[y0 + sh:y1 + sh, 8:340])
    # (the cursor : small boxes ignored) : connected parts, 2-pixel gaps joined
    ys, xs = d.nonzero()
    pts = set(zip(ys.tolist(), xs.tolist())); seen = set()
    for p0 in sorted(pts):
        if p0 in seen: continue
        st = [p0]; seen.add(p0); comp = []
        while st:
            y, x = st.pop(); comp.append((y, x))
            for dy in range(-2, 3):
                for dx in range(-2, 3):
                    q = (y + dy, x + dx)
                    if q in pts and q not in seen: seen.add(q); st.append(q)
        cy = [c[0] for c in comp]; cx = [c[1] for c in comp]
        if max(cy) - min(cy) > 12 or max(cx) - min(cx) > 10:
            bad.append(('the picture differs from a fresh repaint', 'rows', min(cy) + y0, max(cy) + y0, 'x', min(cx) + 8, max(cx) + 8))
            e.snapshot('/tmp/tblfuzz_fresh%d.png' % seed, 1)
            break
    rcall(L['draw_view']); e.run_frames(2)
    return bad
def tables(t):
    out = []; cur = []
    for l in t.split(b'\r'):
        if l[:1] in (bytes([B]), bytes([C])): cur.append(l)
        elif cur: out.append(cur); cur = []
    if cur: out.append(cur)
    return out
def plain(t): return [l for l in t.split(b'\r') if l[:1] not in (bytes([B]), bytes([C]))]
def in_cell(t, p):                                   # p in a content line, after its first $BF
    s = t.rfind(b'\r', 0, p) + 1
    return s < len(t) and t[s] == C and p > s
rnd = random.Random(seed)
WORDS = ['x', 'ab', 'hello', 'wwwwwww', 'table', 'q w e', '12345']
fails = 0
for step in range(steps):
    t = txt(); tf = full()
    nl = ram[L['nlines']]
    # a place : in a cell, in the text, at a line start / end, at the document's ends
    lines = []
    s = 0
    for l in t.split(b'\r'):
        lines.append((s, s + len(l))); s += len(l) + 1
    kind = rnd.random()
    if kind < 0.55 and C in t:
        cs = [i + 1 for i, x in enumerate(t) if x == C]
        p = rnd.choice(cs)
        e_ = p
        while e_ < len(t) and t[e_] not in (C, 13): e_ += 1
        p = rnd.choice([p, e_, rnd.randint(p, e_)])
    else:
        a, b = rnd.choice([x for x in lines if x[0] < len(t) and t[x[0]:x[0] + 1] not in (bytes([B]), bytes([C]))] or [(0, 0)])
        p = rnd.choice([a, b, rnd.randint(a, b), 0, len(t)])
    p = min(p, len(t))
    if p < len(t) and t[p:p + 1] in (bytes([B]),): continue
    at(p)
    p = w('cursor')
    t = txt()
    cell = in_cell(t, p)
    op = rnd.choice(['bs', 'bs', 'del', 'del', 'type', 'type', 'ret', 'bsn', 'deln', 'selbs', 'seldel', 'cut',
                     'paste', 'row', 'col', 'undo', 'ovr'])
    desc = op
    if op == 'bs': key('DEL')
    elif op == 'del': key('DEL', 'CBM')
    elif op == 'ovr': key('DEL', 'LSHIFT')           # (HU : Shift + DEL = insert / overwrite)
    elif op == 'bsn':
        k = rnd.randint(2, 12); desc += str(k)
        for _ in range(k): key('DEL')
    elif op == 'deln':
        k = rnd.randint(2, 12); desc += str(k)
        for _ in range(k): key('DEL', 'CBM')
    elif op == 'type':
        s_ = rnd.choice(WORDS); desc += ' ' + s_
        for ch in s_: key(ch)
    elif op == 'ret': key('RET')
    elif op in ('selbs', 'seldel', 'cut'):
        k = rnd.randint(1, 8); dn = rnd.random() < 0.4; desc += ' %d%s' % (k, ' down' if dn else '')
        for _ in range(k): key('RIGHT', 'CBM')
        if dn: key('DOWN', 'CBM')
        if op == 'selbs': key('DEL')
        elif op == 'seldel': key('DEL', 'CBM')
        else: menu(1, 2)
    elif op == 'paste': menu(1, 4)
    elif op == 'row':
        i = rnd.choice([1, 2, 3]); desc += ' %d' % i; menu(6, i)
    elif op == 'col':
        i = rnd.choice([4, 5, 6]); desc += ' %d' % i; menu(6, i)
    elif op == 'undo': menu(1, 0)
    e.run_frames(8)
    d0 = dlgs
    if not settle(): print('stuck', hex(m.pc)); e.snapshot('/tmp/tblfuzz%d.png' % seed, 1); fails += 1; break
    if dlgs != d0: desc += ' +dlg'
    t2 = full()
    bad = check(t2) + check_lines(txt())
    if not bad and step % int(os.environ.get('EVERY', '3')) == int(os.environ.get('EVERY', '3')) - 1:
        bad += screen_check()
    if op not in ('undo', 'paste', 'row', 'col', 'cut', 'selbs', 'seldel', 'ret', 'bs', 'bsn', 'del', 'deln', 'type') or True:
        if cell and op not in ('undo', 'paste') and plain(t2) != plain(tf):
            bad.append(('an edit in a cell changed the text outside', [x for x in plain(t2) if x not in plain(tf)][:2]))
        if not cell and op in ('bs', 'del', 'bsn', 'deln', 'type', 'ret') and tables(t2) != tables(tf):
            bad.append(('an edit outside changed a table',))
    print('%3d %-14s at %4d %s line %3d len %4d %s' % (step, desc, p, 'cell' if cell else 'text', t[:p].count(b'\r'), len(t2), 'BAD' if bad else ''))
    if os.environ.get('TRACE') and step >= int(os.environ['TRACE']):
        jb_ = g24('jr_base') + 0x40000; jl_ = g24('jr_last'); rb = g24('r_base') + 0x40000; rl_ = g24('rl')
        h = e.reu[jb_ + jl_:jb_ + jl_ + 7]
        pos = h[0] | h[1] << 8 | h[2] << 16; dl = (h[3] | h[4] << 8) & 0x3FFF; fl = h[4] & 0xC0; il = h[5] | h[6] << 8
        print('      rec pos', pos, 'del', dl, 'flags', hex(fl), 'ins', bytes(e.reu[jb_ + jl_ + 7:jb_ + jl_ + 7 + il]), 'deleted', bytes(e.reu[rb + rl_ - dl:rb + rl_]), 'jr_n', w('jr_n'))
    if bad:
        print('   ', bad[:4])
        with open('/tmp/tblfuzz_before%d.bin' % seed, 'wb') as f: f.write(tf)
        with open('/tmp/tblfuzz_after%d.bin' % seed, 'wb') as f: f.write(t2)
        with open('/tmp/tblfuzz_win%d.bin' % seed, 'wb') as f: f.write(txt())
        print('    win_base', g24('win_base'), 'doclen', w('doclen'), 'vp', w('vp'), 'nlines', ram[L['nlines']])
        e.snapshot('/tmp/tblfuzz%d.png' % seed, 1)
        fails += 1
        break
print('failures:', fails)
sys.exit(fails != 0)
