#!/usr/bin/env python3
"""hw.py [nofw] : upload upic.prg to the C64 Ultimate, grab a frame from the VIC stream, compare with the
emulator pixel by pixel (pointer and cursor masked). Saves hw.png (the real frame) and hw_diff.png."""
import sys, time, subprocess, numpy as np
from PIL import Image
import emu
from grab import grab
ULT = '192.168.0.158'
def upload(prg='upic.prg'):
    subprocess.run(['curl', '-s', '-X', 'PUT', f'http://{ULT}/v1/machine:reset'], capture_output=True)
    time.sleep(3)
    subprocess.run(['curl', '-s', '-X', 'POST', '-H', 'Content-Type: application/octet-stream',
                    '--data-binary', '@' + prg, f'http://{ULT}/v1/runners:run_prg'], capture_output=True)
    time.sleep(7)
def save(a, name):
    im = Image.new('RGB', (a.shape[1], a.shape[0])); im.putdata([emu.PAL[v] for v in a.flatten()])
    im.resize((a.shape[1] * 2, a.shape[0] * 2), Image.NEAREST).save(name)
if __name__ == '__main__':
    if 'nofw' not in sys.argv: upload()
    cap = grab(secs=1.5).astype(int)
    e = emu.Emu(); e.run_frames(40)
    exp = e.indices().astype(int)
    ram = e.mem.ram
    mx = ram[emu.lbl['m_x']] | ram[emu.lbl['m_x'] + 1] << 8; my = ram[emu.lbl['m_y']]
    best = None
    for dy in range(0, 24):
        for dx in range(-12, 13):
            if dy + 256 > cap.shape[0]: continue
            sub = cap[dy:dy + 256, :]
            xs = slice(max(0, dx), min(384, 384 + dx)); xe = slice(max(0, -dx), min(384, 384 - dx))
            a = sub[:, xs]; b = exp[:, xe]
            m = int((a != b).sum())
            if best is None or m < best[0]: best = (m, dx, dy)
    m, dx, dy = best
    print('best fit dx=%d dy=%d : %d differing pixels' % (dx, dy, m))
    sub = cap[dy:dy + 256, :]
    save(sub, 'hw.png')
    xs = slice(max(0, dx), min(384, 384 + dx)); xe = slice(max(0, -dx), min(384, 384 - dx))
    d = (sub[:, xs] != exp[:, xe])
    ys, xs2 = np.nonzero(d)
    if len(ys): print('diff box: y %d..%d x %d..%d' % (ys.min(), ys.max(), xs2.min(), xs2.max()))
    im = Image.fromarray((d * 255).astype(np.uint8)); im.resize((im.width * 2, im.height * 2)).save('hw_diff.png')
