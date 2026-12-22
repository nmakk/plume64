"""spellload.py [picture] : Edit > Spelling through the menu, with the Ultimate's command interface simulated : no file, a cut-off
file, the whole file (nothing else in the REU changes), English (its own file), off, English again with the C64 layout (not read twice),
no Ultimate, no 16 MB REU ; the CRT with both lists inside : no file asked for."""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import emu
from emu import K
os.environ.pop('UEMU_CART', None)                       # (first a cartridge without the list : the file)
fails = 0
def check(n, ok, info=''):
    global fails; fails += not ok; print('%-60s %s %s' % (n, 'OK' if ok else 'FAIL', '' if ok else info))
SIZE = 17 << 16; DATA = random.Random(1).getrandbits(8 * SIZE).to_bytes(SIZE, 'little')
SEN = 7 << 16; DEN = random.Random(2).getrandbits(8 * SEN).to_bytes(SEN, 'little')
from uciemu import U
OWN = '/Flash/config/plume-words.txt'
def opens(u): return [c[3:].decode() for c in u.log if c[1] == 2 and c[3:].decode() not in (OWN, OWN.replace('.txt', '-en.txt'))]
u = U({}); u.menu()
check('no file : every place tried, a message, off', u.dlg() and not u.v('sp_on') and len(opens(u)) == 6, (u.v('ovl_cur'), opens(u)))
print('   ', opens(u))
if len(sys.argv) > 1: u.e.snapshot(sys.argv[1])
u.e.press([K['RET']]); u.e.run_frames(20); check('the message closed', not u.dlg())
u = U({'/Usb0/plume-hu.dic': DATA[:700000], '/SD/plume-hu.dic': DATA, '/Usb1/plume-en.dic': DEN}); r0 = bytes(u.e.reu); u.menu()
b = (u.v('img_bank') + 4 + 14) << 16
check('a cut-off file passed over, the whole one read', u.v('sp_on') > 0 and u.e.reu[b:b + SIZE] == DATA)
lo, hi = (u.v('img_bank') + 4) << 16, (u.v('img_bank') + 4 + 0x40) << 16
check('the rest of the image store as before', u.e.reu[lo:b] == r0[lo:b] and u.e.reu[b + SIZE:hi] == r0[b + SIZE:hi])
CFGO = lambda: sum(1 for c in u.log if c[1] == 2 and b'plumeu.cfg' in bytes(c))                 # (26f-U : the settings file, written too)
check('each file closed', [c[1] for c in u.log].count(3) == 2 + CFGO() and u.open is None); n = len(u.log)
dic = lambda: [c for c in u.log if c[1] == 2 and b'plumeu.cfg' not in bytes(c)]; nd = len(dic())
u.menu(); check('English : its list read', u.v('sp_on') > 0 and u.v('sp_en') == 1 and u.e.reu[b:b + SEN] == DEN and len(dic()) > nd, len(dic()))
check('its own words : plume-words-en.txt', any(c[1] == 2 and c[3:].decode() == OWN.replace('.txt', '-en.txt') for c in u.log)); nd = len(dic())
u.menu(); check('off', u.v('sp_on') == 0); u.e.mem.ram[emu.lbl['hun_on']] = 0
u.menu(); check('the C64 layout : on in English, not read twice', u.v('sp_on') > 0 and u.v('sp_en') == 1 and len(dic()) == nd)
u.e.press([K['STOP']]); u.e.run_frames(4); u.e.press([K['RIGHT']]); u.e.run_frames(6)
if len(sys.argv) > 1: u.e.snapshot(sys.argv[1].replace('.png', '2.png'))
u = U({'plume-hu.dic': DATA}, there=False); u.menu(); check('no Ultimate : a message, no command', u.dlg() and not u.log and not u.v('sp_on'))
u = U({'plume-hu.dic': DATA}); u.e.mem.ram[emu.lbl['img_bank']] = 0; u.menu(); check('REU under 16 MB : a message, nothing written', u.dlg() and not u.log)
if 'ov_cp' in emu.lbl and os.path.exists(os.path.join(HERE, '../../build/spell/plume-hu.dic')):      # the CRT with the list inside
    os.environ['UEMU_CART'] = 'mb'; D = open(os.path.join(HERE, '../../build/spell/plume-hu.dic'), 'rb').read(); u = U({}, there=False); b = (u.v('img_bank') + 4 + 14) << 16
    check('the list inside the cartridge : in the REU after the start', u.e.reu[b:b + SIZE] == D and not u.e.cart_on); u.menu(); check('on at once, no file asked for', u.v('sp_on') > 0 and not opens(u) and not u.dlg())
    def ok():                                           # (files.s sp_ok : in OV_UNDO, else its REU image : bank 3 $A000)
        a = L['sp_ok']; return u.e.mem.ram[a] if u.v('ovl_cur') == 10 else u.e.reu[0x3A000 + a - 0xC000]
    def bg(n):                                          # the copy in the background : the main loop goes on (a key typed meanwhile), done
        f = 0; t = None
        while ok() < 0x80 and f < 3000:
            u.e.run_frames(10); f += 10
        check(n + ' : copied in the background, sp_tick back in the loop', ok() & 0x7F == u.v('sp_en') + 1 and u.e.mem.ram[L['ml_ns'] - 7] == 16 and u.e.mem.ram[L['ml_ns'] - 2] | u.e.mem.ram[L['ml_ns'] - 1] << 8 == L['sp_tick'], (hex(ok()), f))
    L = emu.lbl; u.menu(); E = open(os.path.join(HERE, '../../build/spell/plume-en.dic'), 'rb').read(); bg('English')
    check('English from the cartridge, no file asked for', u.v('sp_en') == 1 and u.e.reu[b:b + len(E)] == E and not opens(u) and not u.e.cart_on)
    u.menu(); u.menu(); bg('Hungarian'); check('off, Hungarian again from the cartridge', u.v('sp_en') == 0 and u.v('sp_on') > 0 and u.e.reu[b:b + SIZE] == D and not opens(u))
print('failures:', fails); sys.exit(fails > 0)
