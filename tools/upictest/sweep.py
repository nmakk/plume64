import sys, time
import measure
from grab import grab
prg = sys.argv[1]
measure.run(prg)
for ph in range(16):
    measure.poke(0x8F, '%02X' % ph); measure.poke(0x7E, '%02X' % (ph & 1))
    time.sleep(0.6)
    bad = []
    for _ in range(2):
        a = grab(secs=1.0)
        r = measure.analyse(a, rows=(60, 120, 200))
        bad.append([(y, len(d), len(p)) for y, i0, i1, d, p in r])
    # ismetles/kihagyas a kep belsejeben (az elso 8 es utolso 8 px kivetelevel)
    tot = [sum(x[1] + x[2] for x in b) for b in bad]
    print('ph %2d : hibak (ismetles+kihagyas, 3 sor osszesen) :' % ph, tot, bad[0])
