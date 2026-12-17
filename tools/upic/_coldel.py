import sys, random
sys.path.insert(0, '.')
import emu
from emu import K
B, C = 0xBE, 0xBF
d = open(sys.argv[1], 'rb').read()[6:]
path = '/tmp/coldel_doc.bin'; open(path, 'wb').write(d)
emu.DOC0 = path
e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
e.run_frames(100)
print('dl', ram[L['doclen']] | ram[L['doclen']+1] << 8, e.doc_in, emu.__file__, emu.DOC0)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def setw(n, v): ram[L[n]] = v & 255; ram[L[n] + 1] = v >> 8
def call(addr):
    e.run_until('loop'); sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
T = emu.const('TEXT')
txt = lambda: bytes(ram[T:T + w('doclen')])
def at(p):
    setw('anchor', 0xFFFF); setw('cursor', p); call(L['cursor_moved']); e.run_frames(3)
def menu(mn, i):
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(mn): e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(i): e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(30)
def check(t):
    ls = t.split(b'\r'); bad = []
    n = None
    for i, l in enumerate(ls):
        if l[:1] == bytes([B]):
            n = l[1] - 0x20
            if len(l) != n + 2: bad.append((i, 'border len', l))
        elif l[:1] == bytes([C]):
            if n is None: bad.append((i, 'content outside', l))
            elif l.count(bytes([C])) != n: bad.append((i, 'cells', l))
        else:
            n = None
            if bytes([B]) in l or bytes([C]) in l: bad.append((i, 'code in text', l))
    return bad
def plain(t):   # the text outside tables
    return [l for l in t.split(b'\r') if l[:1] not in (bytes([B]), bytes([C]))]
random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
p0 = plain(txt()); print('len', len(txt()), txt().count(bytes([C])))
for step in range(int(sys.argv[3]) if len(sys.argv) > 3 else 30):
    t = txt()
    cells = [i + 1 for i, x in enumerate(t) if x == C]
    p = random.choice(cells)
    op = random.choice([4, 5, 6, 6, 1, 2, 3])
    print(step, op, p, len(t)); at(p); menu(6, op)
    e.run_frames(10)
    t2 = txt(); b = check(t2)
    if b or plain(t2) != p0:
        print('step', step, 'op', op, 'at', p, 'line', t[:p].count(b'\r'), 'BAD', b[:3], [x for x in plain(t2) if x not in p0][:3])
        open('/tmp/coldel_before.bin', 'wb').write(t); open('/tmp/coldel_after.bin', 'wb').write(t2)
        sys.exit(1)
print('ok', len(txt()))
