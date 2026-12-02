#!/usr/bin/env python3
"""A C64 Ultimate VIC-folyamat (UDP) vevoje : rx.py [masodperc] [kimenet.png] ; a legutolso teljes kepkockat menti."""
import socket, struct, sys, time
from PIL import Image
PAL = [(0,0,0),(255,255,255),(136,57,50),(103,182,189),(139,63,150),(85,160,73),(64,49,141),(191,206,114),
       (139,84,41),(87,66,0),(184,105,98),(80,80,80),(120,120,120),(148,224,137),(120,105,196),(159,159,159)]
dur = float(sys.argv[1]) if len(sys.argv) > 1 else 3
out = sys.argv[2] if len(sys.argv) > 2 else 'cap.png'
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 1 << 22)
s.bind(('0.0.0.0', 11000)); s.settimeout(1.0)
frames = {}; t0 = time.time(); n = 0; last = None
while time.time() - t0 < dur:
    try: d, _ = s.recvfrom(2000)
    except socket.timeout: continue
    if len(d) < 12: continue
    n += 1
    seq, fr, line, ppl, lpp, bpp, enc = struct.unpack('<HHHHBBH', d[:12])
    ln = line & 0x7FFF
    f = frames.setdefault(fr, {'w': ppl, 'lpp': lpp, 'lines': {}, 'done': False})
    body = d[12:]
    per = ppl // 2
    for k in range(lpp):
        f['lines'][ln + k] = body[k * per:(k + 1) * per]
    if line & 0x8000: f['done'] = True; last = fr
print('csomag:', n, 'kepkocka:', len(frames), file=sys.stderr)
cand = [k for k, v in frames.items() if v['done'] and len(v['lines']) >= 200]
if not cand: print('nincs teljes kep', file=sys.stderr); sys.exit(1)
f = frames[cand[-1]]
H = max(f['lines']) + 1; W = f['w']
im = Image.new('RGB', (W, H))
px = im.load()
for y, row in f['lines'].items():
    for i, b in enumerate(row):
        px[2 * i, y] = PAL[b & 15]; px[2 * i + 1, y] = PAL[b >> 4]
im.save(out); print(out, W, H, file=sys.stderr)
