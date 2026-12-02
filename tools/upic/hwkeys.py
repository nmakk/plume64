#!/usr/bin/env python3
"""hwkeys.py : the same keys on the C64 Ultimate (REST test hook $02E0) and in the emulator, then the frames compared."""
import sys, time, subprocess, numpy as np
import emu, hw
from grab import grab
ULT = hw.ULT
def inject(idx, mods=0):
    subprocess.run(['curl', '-s', '-X', 'PUT', f'http://{ULT}/v1/machine:writemem?address=02E0&data=%02X%02X' % (idx + 1, mods)], capture_output=True)
KEYS = [(7, 0)] * 60 + [(7, 1)] * 20 + [(2, 0)] * 15      # down 60, up 20, right 15
if __name__ == '__main__':
    if 'nofw' not in sys.argv: hw.upload()
    for k, mo in KEYS:
        inject(k, mo); time.sleep(0.12)
    time.sleep(2)
    cap = grab(secs=1.5).astype(int)
    e = emu.Emu(); e.run_frames(60)
    for k, mo in KEYS:
        e.mem.ram[0x2E0] = k + 1; e.mem.ram[0x2E1] = mo
        e.run_frames(6)
    e.run_frames(120)
    exp = e.indices().astype(int)
    sub = cap[12:12 + 256, :]
    d = (sub != exp)
    print('differing pixels:', int(d.sum()))
    hw.save(sub, 'hw.png'); e.snapshot('emu.png')
