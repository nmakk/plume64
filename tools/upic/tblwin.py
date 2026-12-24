"""tblwin.py : 26f-U tables (fix47), a big document as the RTF reader leaves it : each row one long content line (its
cells rewrapped when the cursor comes into it). The window (2 KB) ends inside such a row : the rewrap must wait until
the row is whole in the window (its other lines still in the REU : was rewrapped from junk, the tables broken).
The cursor goes down through it all ; after every few steps each table whole, no junk in the text."""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = 0xBE, 0xBF
rnd = random.Random(7)
W = 'alma korte szilva nagyon jo volt haz asztal kis nagy fekete feher Peter ult olvasott konyvet szep ido mert tegnap'.split()
def words(n): return ' '.join(rnd.choice(W) for _ in range(n)).encode()
def border(ws): return bytes([B, 0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
doc = b''
for t in range(6):
    doc += words(rnd.randint(60, 200)) + b'.\r'
    ws = rnd.choice([[25, 25], [7, 25, 26], [10, 15, 15, 18]])
    doc += border(ws)
    for r in range(rnd.randint(4, 9)):
        doc += b''.join(bytes([C]) + (b'%d.' % (r + 1) if c == 0 else words(rnd.randint(5, 50))) for c in range(len(ws))) + b'\r' + border(ws)
fn = '/tmp/tblwin%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(doc)
emu.DOC0 = fn
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(100); os.remove(fn)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def g24(n): return ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
TX = emu.const('TEXT')
def full():
    wb = g24('win_base'); se = g24('suf_end'); sl = g24('suf_len')
    return bytes(e.reu[0x40000:0x40000 + wb]) + bytes(ram[TX:TX + w('doclen')]) + bytes(e.reu[0x40000 + se - sl:0x40000 + se])
def check(t):
    bad = []; n = None; prev = None
    for i, l in enumerate(t.split(b'\r')[:-1]):
        k = l[:1]
        if k == bytes([B]):
            nn = l[1] - 0x20 if len(l) > 1 else 0
            if not 1 <= nn <= 10 or len(l) != nn + 2: bad.append((i, 'border', l[:20]))
            n = nn; prev = 'B'
        elif k == bytes([C]):
            if n is None: bad.append((i, 'content outside a table'))
            elif l.count(bytes([C])) != n: bad.append((i, 'cells %d/%d' % (l.count(bytes([C])), n), l[:40]))
            prev = 'C'
        else:
            if prev == 'C': bad.append((i, 'table not closed'))
            if B in l or C in l: bad.append((i, 'table code in text', l[:40]))
            n = None; prev = None
    if any(x < 32 and x not in (13,) or 0x7F <= x < 0x80 for x in t): bad.append(('junk',))
    return bad
fails = 0; rows = 0; cells = set()
for step in range(1, 401):
    e.press([K['DOWN']] if step <= 200 else [K['LSHIFT'], K['DOWN']], hold=2, idle=2)      # (down, then up again)
    if step % 10 == 0:
        e.run_until('loop', limit=4_000_000)
        t = full(); bad = check(t)
        a = L['sc_old'] - 0xC000; so = bytes(ram[0xC000 + a:0xC000 + a + 20]) if ram[L['ovl_cur']] == 1 else bytes(e.reu[(ram[L['ovl_bank'] + 1] << 16 | ram[L['ovl_reu'] + 1] << 8) + a:][:20])
        so = so[:so.index(0)] if 0 in so else so; cells.add(so)
        vp = ram[L['vp']] | ram[L['vp'] + 1] << 8
        if ram[0xF3] != 24 + (vp + ram[L['lbase']] * 10) % 220: bad.append(('ring row off the view (fix52)', vp, ram[L['lbase']], ram[0xF3]))
        if not all(chr(x) in 'ABCDEFGHIJ0123456789 in-Page/~' for x in so): bad.append(('status cell field', so))   # (fix49)
        if bad:
            print('step %d : %s' % (step, bad[:2])); fails += 1; e.snapshot('/tmp/tblwin.png'); break
print('status cell fields seen:', len(cells))
rows = full().count(b'\r' + bytes([C]))
print('%-62s %s' % ('down and up through %d bytes, rows rewrapped (%d content lines)' % (len(doc), rows), 'OK' if not fails else 'FAIL'))
print('failures:', fails)
sys.exit(fails != 0)
