"""tbldoc.py : 26f-U tables (fix55) : an opened document's table rows are all rewrapped while it opens (window by window,
the fast way, no journal) : a walk through it afterwards changes nothing, the view and the picture are right, it is not
marked changed ; a document without tables : untouched, quick save kept (jr_ok)."""
import sys, os, struct, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
from emu import K
B, C = 0xBE, 0xBF
rnd = random.Random(5)
W = 'alma korte szilva nagyon jo volt haz asztal kis nagy fekete feher Peter ult olvasott konyvet szep ido mert tegnap'.split()
def words(n): return ' '.join(rnd.choice(W) for _ in range(n)).encode()
def border(ws): return bytes([B, 0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
tdoc = b''
for t in range(8):
    tdoc += words(rnd.randint(60, 250)) + b'.\r'
    ws = rnd.choice([[38, 38], [25, 25, 26]])
    tdoc += border(ws)
    for r in range(rnd.randint(4, 9)):
        tdoc += b''.join(bytes([C]) + (b'%d.' % (r + 1) if c == 0 else words(rnd.randint(4, 30))) for c in range(len(ws))) + b'\r' + border(ws)
pdoc = b''.join(words(rnd.randint(20, 200)) + b'.\r' for _ in range(60))
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-62s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
def run(body, tag):
    e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
    w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
    w3 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
    WIN = 2000
    def classic(e):
        r = e.reu; se = w3('suf_end')
        if r[0x30001] == 97: r[0x30002] = 0; return
        win = body[:WIN]; suf = body[WIN:]
        r[0x31000:0x31000 + len(win)] = win
        r[0x40000 + se - len(suf):0x40000 + se] = suf
        r[0x30002] = 3
        r[0x30004:0x3000C] = struct.pack('<II', 0, len(suf)); r[0x30020:0x30024] = struct.pack('<HH', len(win), 0)
        r[0x3000C:0x30020] = bytes(20); r[0x30024:0x3002C] = bytes(8); r[0x3002C] = 0
        r[0x30032:0x30032 + 28] = b'big.rtf'.ljust(28, b'\0')
    def step(orig=e.step):
        if m.pc == 0x0100:
            classic(e); m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1; m.sp = (m.sp + 2) & 255; ram[1] = 0x35
            return
        orig()
    e.step = step
    def doc():
        wb, dl, sl, se = w3('win_base'), w('doclen'), w3('suf_len'), w3('suf_end')
        return bytes(e.reu[0x40000:0x40000 + wb]) + bytes(ram[0xD000:0xD000 + dl]) + bytes(e.reu[0x40000 + se - sl:0x40000 + se])
    seq = []
    def rest():
        for i in range(4000):
            e.run_frames(1); seq.append('1' if ram[L['dm_fast']] else '0')
            if ram[L['kq_h']] == ram[L['kq_t']] and ram[L['idle']] > 30 and w('vp') == w('vt'): return i
    def call(addr):
        e.run_until('loop'); sp = m.sp; sv = m.pc; ram[0x100 + sp] = 0xFF; ram[0xFF + sp] = 0xEF; m.sp = sp - 2; m.pc = addr
        while m.pc != 0xFFF0: e.step()
        m.pc = sv; m.sp = sp
    def view_ok():
        if ram[0xF3] != 24 + (w('vp') + ram[L['lbase']] * 10) % 220: return False
        call(L['ptr_hide']); call(L['cur_hide']); a = e.indices()[24:244, :340].copy()
        call(L['draw_view']); call(L['cur_hide']); b = e.indices()[24:244, :340]; call(L['ptr_show'])
        return not (a != b).any()
    e.run_frames(60); ram[L['has_cls']] = 1
    e.press([K['o'], K['CTRL']]); f = rest()
    d1 = doc()
    run.flash = ''.join(seq).strip('0').count('0')
    run.call = call
    return e, ram, L, d1, f, doc, rest, view_ok, w3
e, ram, L, d1, f, doc, rest, view_ok, w3 = run(tdoc, 'tables')
rows = [l for l in d1.split(b'\r') if l[:1] == bytes([C])]
check('tables : opened in %d frames, rows rewrapped (%d -> %d content lines)' % (f, tdoc.count(b'\r' + bytes([C])), len(rows)), len(d1) > len(tdoc) and len(rows) > tdoc.count(b'\r' + bytes([C])))
check('   no flash of the picture on the way (fix56)', run.flash == 0, run.flash)
check('   not marked changed, no quick save (jr_ok 0), at the start', ram[L['dirty']] == 0 and ram[L['jr_ok']] == 0 and w3('win_base') == 0)
check('   the view and the picture right', view_ok())
for _ in range(500): e.press([K['DOWN']], hold=2, idle=2)
rest()
check('   a walk down to the end : nothing left to rewrap', doc() == d1, len(doc()) - len(d1))
check('   the view and the picture right there', view_ok())
for _ in range(150): e.press([K['UP'], K['LSHIFT']], hold=2, idle=2)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
rest(); g0 = w3('win_base') + w('cursor'); dz = doc()
def callA(addr, a):
    e.run_until('loop'); m = e.mpu; sp = m.sp; sv = m.pc; ram[0x100 + sp] = 0xFF; ram[0xFF + sp] = 0xEF; m.sp = sp - 2; m.pc = addr; m.a = a
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
run.call(L['cur_hide']); callA(L['ovl_use'], 4); callA(L['style_cmd'], 7); callA(L['ovl_use'], 0); rest()
d3 = doc(); g1 = w3('win_base') + w('cursor')
check('font change (fix57) : all the tables rewrapped, cursor on its text', len(d3) != len(dz) and d3[g1 - 6:g1 + 6].replace(b'\r', b'') != b'' and (dz[g0 - 6:g0] == d3[g1 - 6:g1] or dz[g0] in (0xBF, 0xBE)), (g0, g1, dz[g0 - 6:g0 + 6], d3[g1 - 6:g1 + 6]))
check('   the view and the picture right', view_ok())
for _ in range(500): e.press([K['DOWN']], hold=2, idle=2)
rest()
check('   a walk down to the end : nothing left to rewrap', doc() == d3, len(doc()) - len(d3))
e, ram, L, d1, f, doc, rest, view_ok, w3 = run(pdoc, 'plain')
check('no tables : opened in %d frames, untouched, quick save kept' % f, d1 == pdoc and ram[L['jr_ok']] != 0 or (d1 == pdoc and print('   jr_ok', ram[L['jr_ok']])))
print('failures:', fails)
sys.exit(fails != 0)
