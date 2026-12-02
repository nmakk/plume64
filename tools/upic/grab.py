#!/usr/bin/env python3
"""A C64 Ultimate VIC-folyamabol egy teljes kepkocka (4 bites indexek) : grab(ip_ultimate='192.168.0.158', host='192.168.0.176') -> numpy tomb (sorok x 384)"""
import socket, struct, time, subprocess
import numpy as np
def grab(ult='192.168.0.158', host='192.168.0.176', port=11000, secs=2.0, restart=True):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 1 << 22)
    s.bind(('0.0.0.0', port)); s.settimeout(0.5)
    if restart:
        subprocess.run(['curl', '-s', '-m', '5', '-X', 'PUT', f'http://{ult}/v1/streams/video:start?ip={host}:{port}'], capture_output=True)
    frames = {}; t0 = time.time(); last = None
    while time.time() - t0 < secs:
        try: d, _ = s.recvfrom(4000)
        except socket.timeout: continue
        if len(d) < 12: continue
        seq, fr, line, ppl, lpp, bpp, enc = struct.unpack('<HHHHBBH', d[:12])
        f = frames.setdefault(fr, {})
        ln = line & 0x7FFF; per = ppl // 2; body = d[12:]
        for k in range(lpp):
            f[ln + k] = body[k * per:(k + 1) * per]
        if line & 0x8000: last = fr
    s.close()
    best = None
    for fr, f in frames.items():
        if len(f) >= 260 and (best is None or fr > best[0]): best = (fr, f)
    if best is None: raise RuntimeError('nincs teljes kepkocka (%d kocka)' % len(frames))
    f = best[1]; H = max(f) + 1
    a = np.zeros((H, 384), dtype=np.uint8)
    for y, row in f.items():
        r = np.frombuffer(row, dtype=np.uint8)
        a[y, 0::2] = r & 15; a[y, 1::2] = r >> 4
    return a
if __name__ == '__main__':
    a = grab(); print(a.shape)
