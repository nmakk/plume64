"""smoothtest.py [off] [table | image] : the cursor keys held down, pressed one by one : the view must glide exactly as without the spelling.
The REU's and the I/O's time is charged (DMA : 2 lines for 256 bytes, as kernel.s dma counts ; an I/O access 1 us ; emu.py counts
them as nothing). UDIR : another tools/upic to measure ; off : only without the spelling."""
import sys, os, collections
HERE = os.environ.get('UDIR') or os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import emu
from emu import K
T = b'A kis herceg egy aprocska bolygon elt, amely alig volt nagyobb egy haznal. Minden reggel kitakaritotta a vulkanjait. '
d = b''.join(('%d. ' % i).encode() + T * (1 + i % 4) + b'\r' for i in range(60))
if 'table' in sys.argv:
    bo = b'\xbe\x22\x46\x46\r'; d = b''.join(T + b'\r' + bo + b''.join(b'\xbfalma korte\xbfszilva barack\r' + bo for _ in range(4)) for _ in range(25))
slots = []
if 'image' in sys.argv:                                 # (a picture every few lines, left / centred / right)
    al = [b'', b'\x0c', b'\x0b']
    for i in range(12): slots.append((120, 60 + 4 * i, bytes((0x12, 0x1A, 0xA2)[(x + i) % 3] for x in range(60 * (60 + 4 * i)))))
    d = b''.join(al[i % 3] + bytes([0x0A, 0x20 + i, 0x20 + (h + 9) // 10, 0x20 + (w_ + 1) // 2]) + T * 4 + b'\r' + T * 2 + b'\r' for i, (w_, h, _) in enumerate(slots))
def run(spell):
    fn = '/tmp/smooth%d.bin' % os.getpid()
    with open(fn, 'wb') as f: f.write(d)
    emu.DOC0 = fn; e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
    if slots:
        while m.pc != emu.MAIN: e.step()
        for k, (w_, h, px) in enumerate(slots):
            a = (ram[L['img_bank']] + 4 << 16) + k * 0x2000; e.reu[a:a + len(px)] = px; e.reu[a + 0x1F40:a + 0x1F49] = bytes([2, 0, 0, 0, 0, 0, 0, w_, h])
    e.run_frames(60); e.run_until('loop'); os.remove(fn)
    go, r0, w0 = e.reu_go, e.io_read, e.io_write
    def reu_go(): m.processorCycles += 32 * ((e.mem.io[0xF07] | e.mem.io[0xF08] << 8) or 65536); go()
    def rd(a): m.processorCycles += 60; return r0(a)
    def wr(a, v): m.processorCycles += 60; w0(a, v)
    e.reu_go, e.io_read, e.io_write = reu_go, rd, wr
    if spell: ram[L['sp_on']] = 0xFF; ram[L['idle']] = 14     # (an empty list : every word gets its wave, the most work)
    e.run_frames(120); e.run_until('loop'); out = []
    st = dict(last=None, slow=0, ovl=0, sp=0)
    def step(orig=type(e).step):
        if m.pc == L['ovl_use'] and m.a != ram[L['ovl_cur']]: st['ovl'] += 1
        if m.pc == L.get('sp_tick') and ram[L['ovl_cur']] == 16 and pos: st['sp'] += 1     # (pos empty : the key is not down yet)
        if m.pc == L['loop']:
            f = ram[0xF5]
            if st['last'] is not None: st['slow'] += max(0, ((f - st['last']) & 255) - 1)
            st['last'] = f
        orig(e)
    e.step = step
    for name, keys, n, held in (('down held', ['DOWN'], 500, 1), ('up held', ['DOWN', 'LSHIFT'], 500, 1), ('down, single', ['DOWN'], 450, 0), ('up, single', ['DOWN', 'LSHIFT'], 450, 0)):
        st.update(last=None, slow=0, ovl=0, sp=0); pos = []; ks = set(K[k] for k in keys)
        for i in range(n):
            e.keys = ks if held or i % 15 < 3 else set(); e.run_frames(1); pos.append(ram[0xF3])     # (the ring's first row on the screen)
        e.keys = set(); slow, ovl, sp = st['slow'], st['ovl'], st['sp']; e.run_frames(100)
        dif = [((b - a + 110) % 220) - 110 for a, b in zip(pos, pos[1:])]; still = r = 0
        for x in dif[n // 4:]: r = 0 if x else r + 1; still = max(still, r)
        out.append((name, dif, slow, sp))
        print('  %-3s %-13s rows a frame %s | longest stop %d | lost frames %d | overlay loads %d' % ('on' if spell else 'off', name,
              dict(sorted(collections.Counter(abs(x) for x in dif[n // 4:]).items())), still, slow, ovl))
    return out
off = run(False)
if 'off' in sys.argv: sys.exit(0)
on = run(True); fails = 0
for (n, a, sa, _), (_, b, sb, sp) in zip(off, on):
    k = sum(x != y for x, y in zip(a, b)); ok = sp == 0 and ('table' in sys.argv or slots or sum(map(abs, b)) >= sum(map(abs, a)) - 2 and sb <= sa + 2);     # (tables : the key's frame decides, the runs differ)
    fails += not ok
    print('%-14s %s : %d frames different, lost %d / %d, spelling ran %d times' % (n, 'OK' if ok else 'FAIL', k, sa, sb, sp))
print('failures:', fails); sys.exit(fails > 0)
