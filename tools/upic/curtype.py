#!/usr/bin/env python3
"""fix76 : while typing the cursor is drawn by its line (a purple one-letter selection : no XOR cursor to hide, nothing
flashes) ; about 40 frames after the last key it is the blinking ink cursor again and no purple is left."""
import emu, numpy as np
from emu import K
e = emu.Emu(); e.run_frames(40)
L = emu.lbl; ram = e.mem.ram
PURP = emu.const("C_PURP")
def purple():
    a = e.indices(); return int((a[emu.TOPB:emu.BOT0] == PURP).sum())
bad = 0
def check(name, ok, info=''):
    global bad
    print('%-44s %s %s' % (name, 'OK' if ok else 'FAIL', info)); bad += not ok
p0 = purple()
seen = []
for ch in 'hello world':
    e.press([K[ch]])
    for _ in range(3):
        e.run_frames(1); e.run_until('loop'); seen.append((ram[0xF6], ram[L['cur_on']], purple() - p0))
check('typing : no XOR cursor, its letter purple', all(t == 1 and c == 0 and p > 0 for t, c, p in seen[3:]), sorted(set(seen))[:6])
on = []
for _ in range(150):
    e.run_frames(1); e.run_until('loop'); on.append((ram[0xF6], ram[L['cur_on']]))
later = on[80:]
check('idle : the blinking cursor again', all(t == 0 for t, c in later) and len(set(c for t, c in later)) == 2, sorted(set(later)))
check('idle : no purple left', purple() - p0 <= 0, purple() - p0)
e.press([K['a']]); e.run_frames(4); e.run_until('loop')
check('a key again : typing again', ram[0xF6] == 1 and ram[L['cur_on']] == 0 and purple() - p0 > 0)
print('failures:', bad)
raise SystemExit(bad)
