"""vmodetest.py : started in a 60 Hz video mode (263 lines) : the message, nothing else ; switched to 312 lines : the program starts"""
import sys
sys.path.insert(0, '.')
import emu
L = emu.lbl; fails = 0
def check(name, ok, info=''):
    global fails; print('%-58s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info)); fails += not ok
n60 = [263]
M = type(emu.Emu.__new__(emu.Emu)); src = [c for c in vars(emu).values() if isinstance(c, type) and 'line' in vars(c)][0]
src.line = lambda self: (self.mpu.processorCycles // emu.CPL) % n60[0]
e = emu.Emu(); m = e.mpu; ram = e.mem.ram
for _ in range(400000): e.step()
scr = lambda: ''.join(chr(c + 64 if c < 32 else c) for c in ram[0x400:0x7E8])
s = scr(); print('\n'.join(s[i:i + 40].rstrip() for i in range(0, 1000, 40) if s[i:i + 40].strip()))
check('60 Hz : the message', 'PLUME NEEDS A 50 HZ VIDEO MODE' in s and 'PAL-60 OR NTSC' in s and 'SET IT TO PAL.' in s)
check('60 Hz : waits there', L['vm_50'] <= m.pc < L['vm_msg'] or L['init0'] <= m.pc < L['vm_50'], hex(m.pc))
n60[0] = 312
e.run_until('loop', 60000000) if e.run_until.__code__.co_argcount > 2 else e.run_until('loop')
check('switched to 50 Hz : the program runs', m.pc == L['loop'], hex(m.pc))
e = emu.Emu(); m = e.mpu; seen = False
for _ in range(400000):
    if m.pc == L['vm_msg']: seen = True
    e.step()
check('started in 50 Hz : no message', not seen)
print('failures:', fails); sys.exit(fails > 0)
