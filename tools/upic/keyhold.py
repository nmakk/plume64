#!/usr/bin/env python3
"""fix75 : a held key's repeat : the lines each key changes are drawn before the next key (none waits long)."""
import emu
from emu import K
e=emu.Emu(); e.run_frames(40); L=emu.lbl; ram=e.mem.ram
for _ in range(3): e.press([K['DOWN']])
e.keys={K['x']}; mx=0; wait=0; hist=[]
for f in range(150):
    e.run_frames(1)
    if ram[0x2FE]!=0xFF: wait+=1
    else: wait=0
    mx=max(mx,wait)
    if f%10==0: hist.append((ram[0x2FE],ram[0x2FF],ram[L["cursor"]]))
e.keys=set(); e.run_frames(5)
print('held 150 frames: longest run of frames with lines pending', mx, 'doclen', ram[L['doclen']]|ram[L['doclen']+1]<<8)
ok = mx <= 16                                       # (fix76 : 15 with typing's cursor ; the starved case was 135)
print('OK' if ok else 'FAIL'); print('failures:', int(not ok)); raise SystemExit(not ok)
