"""ledtest.py : the case LEDs (ix.s led_tick) : the HTTP target's commands at start-up and after a theme change (fix46 : the
command was built a frame before it was sent, in a buffer other overlays overwrite : after a theme change the Ultimate got
junk). Build with UOPT="-D CRT".  usage : ledtest.py [--dump : the URLs only]"""
import sys
sys.path.insert(0, '.')
import uciemu, emu
from emu import K
L = emu.lbl
http = []

run0 = uciemu.U.run
def run(self, c):
    if c[0] == 6:
        http.append(c)
        self.busy = 4; self.st = 0x20; self.d = b'\x01' if c[1] == 0x11 else b''; self.s = b'00,OK'; return
    run0(self, c)
uciemu.U.run = run

init0 = emu.Emu.__init__
def init(self):                                             # the classic : not run (as filetest.py's stub)
    init0(self); step0 = self.step
    def step():
        m = self.mpu
        if m.pc == 0x0100:
            self.reu[0x30002] = 0
            m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1
            m.sp = (m.sp + 2) & 255; self.mem.ram[1] = 0x35; return
        step0()
    self.step = step
emu.Emu.__init__ = init

u = uciemu.U({'/Flash/config/plumeu.cfg': b''})
e = u.e
for _ in range(20): e.run_frames(20)
n0 = len(http)
th0 = e.mem.ram[L['theme']]
e.press([K['CTRL'], K['LEFT']], hold=4)
for _ in range(30): e.run_frames(20)
urls = [c[3:].decode('latin1') for c in http if c[1] == 0x11]
if '--dump' in sys.argv:
    print('\n'.join(urls)); sys.exit()
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-62s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
kinds = [c[1] for c in http]
check('start-up : the LEDs set (6 settings)', len([c for c in http[:n0] if c[1] == 0x11]) == 6, n0)
check('theme changed', e.mem.ram[L['theme']] != th0, (th0, e.mem.ram[L['theme']]))
check('theme change : its settings sent', len([c for c in http[n0:] if c[1] == 0x11]) >= 3, len(http) - n0)
check('LEDs done (led_go 0)', e.mem.ram[L['led_go']] == 0)
check('theme 1 : strip off, keyboard Chartreuse, bright', urls[n0 // 3:] == ['127.0.0.1/v1/configs/' + x for x in (
      'LED%20Strip%20Settings/LedStrip%20Mode?value=Off', 'Keyboard%20Lighting/Fixed%20Color?value=Chartreuse',
      'Keyboard%20Lighting/Color%20tint?value=Bright')], urls[n0 // 3:])
check('each setting : FREE_ALL, HEADER_CREATE, DO_EXCHANGE', kinds == [0x10, 0x11, 0x32] * len(urls), kinds[:12])
print('failures:', fails)
