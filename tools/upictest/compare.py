#!/usr/bin/env python3
"""compare.py <prg> : feltolt, kepkocka a folyambol, osszevetes az emulator varhato kepevel (pixelre)."""
import sys, time, numpy as np
import measure, emu
from grab import grab
prg = sys.argv[1]
if len(sys.argv) < 3 or sys.argv[2] != 'nofw': measure.run(prg)
cap = grab(secs=1.5).astype(int)
e = emu.Emu()
for _ in range(4): e.run_frame()
exp = e.indices().astype(int)
mx = e.m[0x31] | e.m[0x32] << 8; my = e.m[0x33]
best = None
for dy in range(0, 22):
    for dx in range(-10, 11):
        if dy + 256 > cap.shape[0]: continue
        sub = cap[dy:dy + 256, :]
        xs = slice(max(0, dx), min(384, 384 + dx))
        xe = slice(max(0, -dx), min(384, 384 - dx))
        a = sub[:, xs]; b = exp[:, xe]
        mask = np.ones(a.shape, bool)
        # a mutato dobozat kihagyjuk
        mask[max(0, my - 3):my + 14, max(0, mx - 3 + emu.OFF - max(0, -dx)):mx + 14 + emu.OFF] = False
        mism = int(((a != b) & mask).sum())
        if best is None or mism < best[0]: best = (mism, dx, dy)
print('legjobb illesztes: eltolas dx=%d dy=%d, eltero pixelek: %d / %d' % (best[1], best[2], best[0], 256 * 384))
mism, dx, dy = best
sub = cap[dy:dy + 256, :]
xs = slice(max(0, dx), min(384, 384 + dx)); xe = slice(max(0, -dx), min(384, 384 - dx))
diff = (sub[:, xs] != exp[:, xe])
cols = diff.sum(axis=0)
bad = [int(i) for i in np.nonzero(cols > 10)[0]]
print('oszlopok, ahol sok az eltérés (x a kepben):', bad[:40], '... osszesen', len(bad))
