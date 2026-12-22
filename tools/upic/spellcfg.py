"""spellcfg.py : Spelling on / off kept in plumeu.cfg (bit 7 of its second byte ; the language : bit 6 of the fourth), with the picture
position : saved when it changes, on again at the next start. Prefs > Spelling : off -> Hungarian (the HUN layout) -> English -> off. The classic is simulated at the $0100 stub (98 : the start, 97 : the settings saved)."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
os.environ.pop('UEMU_CART', None)
import emu
from emu import K
from uciemu import U
L = emu.lbl; fails = 0; SIZE = 17 << 16
def check(n, ok, info=''):
    global fails; fails += not ok; print('%-66s %s %s' % (n, 'OK' if ok else 'FAIL', '' if ok else info), flush=True)
CFG = '/Flash/config/plumeu.cfg'
class UP(U):                                            # (26f-U : the Upic writes plumeu.cfg itself : the file and its writes)
    cfg = property(lambda s: s.f.get(CFG))
    saves = property(lambda s: sum(1 for c in s.log if len(c) > 3 and c[1] == 2 and c[2] & 2 and bytes(c[3:]) == CFG.encode()))
def start(cfg, files=None):
    u = UP(files if files is not None else {'plume-hu.dic': bytes(SIZE), 'plume-en.dic': bytes(7 << 16)}); e = u.e; m = e.mpu; ram = e.mem.ram; u.items = []
    if cfg: u.f[CFG] = cfg
    it = open(os.path.join(HERE, '../imgtool/it.bin'), 'rb').read(); e.reu[0x32000:0x32000 + len(it)] = it
    def step(orig=e.step):
        if m.pc != 0x100: return orig()
        r = e.reu; i = r[0x30001]; u.items.append(i)
        if i == 98: r[0x302E0:0x302E4] = (u.f.get(CFG) or b'') + b'\xff' * (4 - len(u.f.get(CFG) or b''))
        if i == 97: u.f[CFG] = bytes(r[0x302E0:0x302E4]); u.log.append(bytes([1, 2, 0x0A]) + CFG.encode())
        r[0x30002] = 0
        m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1; m.sp = (m.sp + 2) & 255; ram[1] = 0x35
    e.step = step; ram[L['has_cls']] = 1
    call(u, 'file_cmd', 14); e.run_frames(60); return u
def call(u, n, a):                                      # a command of OV_FILE called from the main loop, as at the start
    e = u.e; m = e.mpu; ram = e.mem.ram; r = L['loop'] - 1
    for pc, v in ((L['cur_hide'], 0), (L['ovl_use'], OVF), (L[n], a)):     # (the loop hides the cursor first)
        e.run_until('loop'); ram[0x100 + m.sp] = r >> 8; ram[0xFF + m.sp] = r & 255; m.sp -= 2; m.pc = pc; m.a = v
OVF = 9                                                # (ovl.s OV_FILE)
u = start(None); v = u.v; pos = bytes([v('p_first'), v('p_ph')])
check('no file : off, the default position, nothing saved', v('sp_on') == 0 and u.saves == 0 and u.items == [98], (v('sp_on'), u.items))
u.menu(2); u.e.run_frames(60); check('switched on : saved', v('sp_on') > 0 and u.cfg[:2] == bytes([pos[0], pos[1] | 0x80]), (v('sp_on'), u.cfg))
on = u.cfg; w = start(on); check('the next start : on, the same position, not saved again', w.v('sp_on') > 0 and w.saves == 0 and bytes([w.v('p_first'), w.v('p_ph')]) == pos, (w.v('sp_on'), w.saves))
w.e.press([K['CTRL'], K['F1']]); w.e.run_frames(200); check('the position moved : saved, Spelling still on in it', w.saves == 1 and w.cfg[0] != pos[0] and w.cfg[1] == pos[1] | 0x80, w.cfg)
w.menu(2); w.e.run_frames(60); check('again : English, saved (bit 6)', w.v('sp_on') > 0 and w.v('sp_en') == 1 and w.cfg[1] == pos[1] | 0x80 and w.cfg[3] & 0x40, w.cfg)
en = w.cfg; x = start(en); check('the next start : on in English', x.v('sp_on') > 0 and x.v('sp_en') == 1 and x.saves == 0, (x.v('sp_on'), x.v('sp_en'), x.saves))
w.menu(2); w.e.run_frames(60); check('again : off, saved', w.v('sp_on') == 0 and w.cfg[1] == pos[1] and w.v('sp_en') == 1, w.cfg)
u = start(w.cfg); check('the next start : off, the moved position', u.v('sp_on') == 0 and u.v('p_first') == w.cfg[0] and u.saves == 0)
u = start(bytes([26, 6])); check('a file from the first builds', u.v('sp_on') == 0 and (u.v('p_first'), u.v('p_ph')) == (26, 6))
u = start(on, {}); check('on, but no word list : a message', u.v('ovl_cur') == 7 and u.v('sp_on') == 0)
u.e.press([K['RET']]); u.e.run_frames(60); check('then saved as off : the message comes once', u.cfg[:2] == pos and u.saves == 1, (u.cfg, u.saves))
print('failures:', fails); sys.exit(fails > 0)
