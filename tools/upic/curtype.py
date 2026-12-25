#!/usr/bin/env python3
"""fix74 : while typing the cursor is steady and purple ; about a second after the last key it blinks again in the ink."""
import emu
from emu import K
e = emu.Emu(); e.run_frames(40)
L = emu.lbl; ram = e.mem.ram
PURP = emu.const("C_PURP")
def state():
    e.run_until('loop')
    return ram[L['cur_on']], ram[0xF6]
bad = 0
seen = []
for ch in 'hello world':
    e.press([K[ch]])
    for _ in range(3):
        e.run_frames(1); seen.append(state())
pp = PURP ^ ram[L['paper']]
ok = all(s == (1, pp) for s in seen)
print('typing : always shown, purple         ', 'OK' if ok else 'FAIL', sorted(set(seen)))
bad += not ok
on = []
for _ in range(150):
    e.run_frames(1); on.append(state())
iv = ram[L['ink']] ^ ram[L['paper']]
later = on[60:]
ok = any(s[0] == 0 for s in later) and all(s[1] == iv for s in later if s[0])
print('idle : blinks in the ink again        ', 'OK' if ok else 'FAIL', sorted(set(later)))
bad += not ok
print('failures:', bad)
raise SystemExit(bad)
