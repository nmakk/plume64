#!/usr/bin/env python3
"""measure.py <prg> [ph] : feltolt, vár, kep -> megismetlodes / kihagyas a 1..15 szinciklusu meresi kepen."""
import sys, time, subprocess, numpy as np
from grab import grab
ULT = '192.168.0.158'
def run(prg):
    subprocess.run(['curl', '-s', '-m', '5', '-X', 'PUT', f'http://{ULT}/v1/machine:reset'], capture_output=True)
    time.sleep(4)
    subprocess.run(['curl', '-s', '-m', '20', '-X', 'POST', '--data-binary', f'@{prg}', f'http://{ULT}/v1/runners:run_prg'], capture_output=True)
    time.sleep(10)
def poke(addr, data):
    subprocess.run(['curl', '-s', '-m', '5', '-X', 'PUT', f'http://{ULT}/v1/machine:writemem?address={addr:04X}&data={data}'], capture_output=True)
def analyse(a, rows=(40, 100, 200, 230)):
    res = []
    for y in rows:
        r = a[y].astype(int)
        # a kep belseje : a ket szelen a keret (15) vagy 0 ; a ramp 1..15 ciklus, az elso nem-keret pixeltol
        d = (r[1:] - r[:-1]) % 15
        # a rampban d == 1 ; megismetlodes d == 0 ; kihagyas d == 2
        # a kep hatarai : a legnagyobb folytonos szakasz, ahol d in {0,1,2}
        ok = np.isin(d, (0, 1, 2))
        best = (0, 0, 0); i = 0
        while i < len(ok):
            if ok[i]:
                j = i
                while j < len(ok) and ok[j]: j += 1
                if j - i > best[0]: best = (j - i, i, j)
                i = j
            else: i += 1
        n, i0, i1 = best
        seg = d[i0:i1]
        dup = [i0 + k for k, v in enumerate(seg) if v == 0]
        drp = [i0 + k for k, v in enumerate(seg) if v == 2]
        res.append((y, i0, i1, dup, drp))
    return res
if __name__ == '__main__':
    prg = sys.argv[1]
    if len(sys.argv) < 3 or sys.argv[2] != 'nofw': run(prg)
    a = grab()
    for y, i0, i1, dup, drp in analyse(a):
        print('sor', y, 'kep x=%d..%d (%d px)' % (i0, i1, i1 - i0 + 1), 'ismetlodes:', len(dup), dup[:12], 'kihagyas:', len(drp), drp[:12])
