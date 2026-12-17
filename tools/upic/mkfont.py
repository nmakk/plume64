#!/usr/bin/env python3
"""UI font = the small PlumE font (158 glyphs, codes 32..189) + icon glyphs (codes 190..).
Layout : widths[N] then bits[N*8] (N = 158 + icons). Also the doc fonts as raw 1422-byte files."""
import sys
src = open(sys.argv[1], 'rb').read()          # build/font-*.bin : widths[158] bits[1264]
wid, bits = list(src[:158]), list(src[158:158+1264])
def ic(w, rows):
    v = []
    for r in rows:
        b = 0
        for i, ch in enumerate(r.ljust(8, '.')[:8]):
            if ch == '#': b |= 0x80 >> i
        v.append(b)
    return w, v
ICONS = [
 ic(8, ["........", "........", "...#....", "..#.#...", ".#...#..", "#.....#.", "........", "........"]),   # 190 chevron up
 ic(8, ["........", "........", "#.....#.", ".#...#..", "..#.#...", "...#....", "........", "........"]),   # 191 chevron down
 ic(9, ["#########"[:8], "........", "#######.", "........", "########", "........", "#####...", "........"]),  # 192 align left
 ic(9, ["########", "........", ".######.", "........", "########", "........", "..####..", "........"]),  # 193 centre
 ic(9, ["########", "........", ".#######", "........", "########", "........", "...#####", "........"]),  # 194 right
 ic(9, ["########", "........", "########", "........", "########", "........", "#####...", "........"]),  # 195 justify
 ic(8, ["......#.", ".....##.", "....#.#.", "...#..#.", "..#...#.", ".#....#.", "#######.", "........"]),  # 196 sizing
 ic(7, [".####...", "#....#..", "######..", "#....#..", ".####...", "........", "........", "........"]),  # 197 a formula cell's mark (26f-U)
]
for w, v in ICONS:
    wid.append(w); bits += v
with open(sys.argv[2], 'wb') as f_: f_.write(bytes(wid) + bytes(bits))        # (closed now : PyPy flushes late)
print('ui font', len(wid), 'glyphs', len(wid) + len(bits), 'bytes')
