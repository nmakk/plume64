"""spellload.py [picture] : Edit > Spelling through the menu, with the Ultimate's command interface simulated : no file, a cut-off
file, the whole file (nothing else in the REU changes), off, on again (not read twice), no Ultimate, no 16 MB REU."""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import emu
from emu import K
os.environ.pop('UEMU_CART', None)                       # (first a cartridge without the list : the file)
fails = 0
def check(n, ok, info=''):
    global fails; fails += not ok; print('%-60s %s %s' % (n, 'OK' if ok else 'FAIL', '' if ok else info))
SIZE = 17 << 16; DATA = random.Random(1).getrandbits(8 * SIZE).to_bytes(SIZE, 'little')
class U:
    def __init__(s, files, there=True):
        s.f = files; s.there = there; s.cmd = bytearray(); s.d = b''; s.s = b''; s.st = 0; s.busy = 0; s.log = []; s.open = None
        e = s.e = emu.Emu(); r0, w0 = e.io_read, e.io_write
        def rd(a):
            if a == 0xDF1D: return 0xC9 if s.there else 0xFF
            if a == 0xDF1C:
                if s.busy: s.busy -= 1; return 0x10
                return s.st | (0x80 if s.d else 0) | (0x40 if s.s else 0)
            if a == 0xDF1E: c = s.d[0]; s.d = s.d[1:]; return c
            if a == 0xDF1F: c = s.s[0]; s.s = s.s[1:]; return c
            return r0(a)
        def wr(a, v):
            if a == 0xDF1D: s.cmd.append(v); return
            if a == 0xDF1C:
                if v & 1: s.run(bytes(s.cmd)); s.cmd = bytearray()
                if v & 2: s.st = 0
                if v & 4: s.st = 0; s.d = s.s = b''
                return
            w0(a, v)
        e.io_read, e.io_write = rd, wr
        e.run_frames(60); e.run_until('loop')
    def run(s, c):
        s.busy = 40; s.st = 0x20; s.d = b''; s.s = b'00,OK'
        if c[0] != 1: return                                            # (the case LEDs : another target)
        s.log.append(c)
        if c[1] == 2:
            s.open = s.f.get(c[3:].decode('latin1'))
            if s.open is None: s.s = b'82,FILE NOT FOUND'
        elif c[1] == 0x21:
            a = int.from_bytes(c[2:6], 'little'); n = min(int.from_bytes(c[6:10], 'little'), len(s.open))
            s.e.reu[a:a + n] = s.open[:n]; s.d = b'$%6x BYTES LOADED TO REU $%6x' % (n, a)
        elif c[1] == 3: s.open = None
    def menu(s):
        e = s.e; e.press([K['STOP']]); e.run_frames(4); e.press([K['RIGHT']]); e.run_frames(2); e.press([K['UP']] if 0 else [K['LSHIFT'], K['DOWN']]); e.run_frames(2)
        s.pic = e.indices(); e.press([K['RET']]); e.run_frames(40)
    def v(s, n): return s.e.mem.ram[emu.lbl[n]]
    def dlg(s): return s.v('ovl_cur') == emu.lbl.get('OV_DLG', 7)
def opens(u): return [c[3:].decode() for c in u.log if c[1] == 2]
u = U({}); u.menu()
check('no file : every place tried, a message, off', u.dlg() and not u.v('sp_on') and len(opens(u)) == 6, (u.v('ovl_cur'), opens(u)))
print('   ', opens(u))
if len(sys.argv) > 1: u.e.snapshot(sys.argv[1])
u.e.press([K['RET']]); u.e.run_frames(20); check('the message closed', not u.dlg())
u = U({'/Usb0/plume-hu.dic': DATA[:700000], '/SD/plume-hu.dic': DATA}); r0 = bytes(u.e.reu); u.menu()
b = (u.v('img_bank') + 4 + 14) << 16
check('a cut-off file passed over, the whole one read', u.v('sp_on') > 0 and u.e.reu[b:b + SIZE] == DATA)
lo, hi = (u.v('img_bank') + 4) << 16, (u.v('img_bank') + 4 + 0x40) << 16
check('the rest of the image store as before', u.e.reu[lo:b] == r0[lo:b] and u.e.reu[b + SIZE:hi] == r0[b + SIZE:hi])
check('each file closed', [c[1] for c in u.log].count(3) == 2 and u.open is None); n = len(u.log)
u.menu(); check('off', u.v('sp_on') == 0); u.menu(); check('on again, not read twice', u.v('sp_on') > 0 and len(u.log) == n)
u.e.press([K['STOP']]); u.e.run_frames(4); u.e.press([K['RIGHT']]); u.e.run_frames(6)
if len(sys.argv) > 1: u.e.snapshot(sys.argv[1].replace('.png', '2.png'))
u = U({'plume-hu.dic': DATA}, there=False); u.menu(); check('no Ultimate : a message, no command', u.dlg() and not u.log and not u.v('sp_on'))
u = U({'plume-hu.dic': DATA}); u.e.mem.ram[emu.lbl['img_bank']] = 0; u.menu(); check('REU under 16 MB : a message, nothing written', u.dlg() and not u.log)
if 'ov_cp' in emu.lbl and os.path.exists(os.path.join(HERE, '../../build/spell/plume-hu.dic')):      # the CRT with the list inside
    os.environ['UEMU_CART'] = 'mb'; D = open(os.path.join(HERE, '../../build/spell/plume-hu.dic'), 'rb').read(); u = U({}, there=False); b = (u.v('img_bank') + 4 + 14) << 16
    check('the list inside the cartridge : in the REU after the start', u.e.reu[b:b + SIZE] == D and not u.e.cart_on); u.menu(); check('on at once, no file asked for', u.v('sp_on') > 0 and not u.log and not u.dlg())
print('failures:', fails); sys.exit(fails > 0)
