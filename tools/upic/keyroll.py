#!/usr/bin/env python3
"""keyroll.py : fast typing (fix70). The next key goes down before the last one is up : it must be entered at once
(before : the first pressed key in the matrix's order was taken, the new one waited for the other's release). A key
let go while an older one is still held : the older one is not entered again and does not repeat ; a held key repeats.
(fix75 : a key waits while the last key's lines are drawn : those frames are not counted.)"""
import sys; sys.argv = sys.argv[:1] + ['30000']
exec(open('aligntest.py').read().split('def key(')[0])
e.run_frames(100); idle()
for i in range(10): e.press([K['DOWN']]); idle()
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-60s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
def run(seq):                                            # (key, press frame, release frame) : the frames to each letter
    dl0 = w('doclen'); lens = []; busy = []
    for f in range(max(r for _, _, r in seq) + 30):
        e.keys = set(K[k] for k, p, r in seq if p <= f < r); e.run_frames(1); lens.append(w('doclen'))
        busy.append(e.mem.ram[0x2FE] != 0xFF)                # (fix75 : the last key's lines still drawn : the next waits)
    got = []; prev = dl0
    for f, l in enumerate(lens):
        got += [f] * (l - prev); prev = l
    idle()
    return [sum(1 for f in range(p, g) if not busy[f]) for (k, p, r), g in zip(seq, got)], len(got)
word = 'thequickbrownfox'
lat, n = run([(c, 6 * i, 6 * i + 3) for i, c in enumerate(word)])
check('one key after the other : each at once', n == 16 and max(lat) <= 2, lat)    # (fix76 : typing's cursor : one frame more at most)
lat, n = run([(c, 4 * i, 4 * i + 8) for i, c in enumerate(word)])
check('overlapping keys (4 frames held together) : each at once', n == 16 and max(lat) <= 1, lat)
d0 = doc(); e.keys = {K['a']}; e.run_frames(40); e.keys = set(); idle()
check('a key held 40 frames : repeats', 14 <= len(doc()) - len(d0) <= 15, len(doc()) - len(d0))    # (fix76 : 14 : each key's lines and cursor drawn first)
d0 = doc()
e.keys = {K['a']}; e.run_frames(3); e.keys = {K['a'], K['s']}; e.run_frames(3); e.keys = {K['a']}; e.run_frames(30); e.keys = set(); idle()
check('a, s, s let go first, a held : a s only', len(doc()) - len(d0) == 2, len(doc()) - len(d0))
print('failures:', fails); sys.exit(fails > 0)
