import emu, sys
e = emu.Emu()
for _ in range(4): e.run_frame()
c = lambda: e.mpu.processorCycles
def drag_frames(label, n=12):
    # a fogot a vegere huzzuk : vt = 1120, kozben mérjuk a keret hosszat
    e.m[0x22] = 0x60; e.m[0x23] = 0x04
    out = []
    for _ in range(n):
        c0 = c(); e.run_frame(); out.append(round((c() - c0) / 1e6, 2))
    print(label, out)
drag_frames('normal ')
e.m[0x22] = 0; e.m[0x23] = 0
for _ in range(40): e.run_frame()
e.keys = {(2, 5)}
for _ in range(3): e.run_frame()
e.keys = set()
for _ in range(10): e.run_frame()
e.m[0x22] = 0; e.m[0x23] = 0
for _ in range(60): e.run_frame()
drag_frames('kis betu')
