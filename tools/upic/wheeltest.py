"""wheeltest.py : the mouse wheel as in 26d : the cursor up / down, 1 / 2 / 4 / 8 lines by the speed, to the first / last line"""
import sys
sys.path.insert(0, '.')
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
bd = B + bytes([0x22, 0x20 + 38, 0x20 + 38]) + b'\r'
tab = bd + C + b'one' + C + b'two\r' + bd + C + b'three' + C + b'four\r' + bd
long_ = b''.join(b'Line number %d of the page.\r' % i for i in range(60))
docs = {'long': long_ + b'The end.', 'short': b'One.\rTwo.\rThree.\rFour.\rFive.\rSix.',
        'tables': tab + long_ + tab, 'huge': b''.join(b'Line number %d of the page.\r' % i for i in range(3000)) + b'The end.'}
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-60s %s %s' % (name, 'OK' if ok else 'FAIL', info)); fails += not ok
for name, doc in docs.items():
    path = '/tmp/wheeltest_%s.bin' % name
    with open(path, 'wb') as f: f.write(doc)
    emu.DOC0 = path
    e = emu.Emu(); L = emu.lbl; ram = e.mem.ram
    e.run_frames(150)
    w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
    g = lambda: w('win_base') + (ram[L['win_base'] + 2] << 16) + w('cursor')
    def wheel(d, n, gap=5):                                    # through the port, as the mouse does it
        for _ in range(n):
            e.wheel = d; e.run_frames(1); e.wheel = 0; e.run_frames(gap - 1)
        e.run_frames(40)
    n = 60 if name != 'huge' else 1700
    c0 = g()
    for _ in range(2): e.press([K['RIGHT']]); e.run_frames(4)
    if name == 'long':
        ln = lambda: bytes(ram[emu.const('TEXT'):emu.const('TEXT') + w('cursor')]).count(b'\r')
        for gap, want in ((25, 1), (11, 1), (8, 2), (4, 4), (2, 8)):
            wheel(2, 1); l0 = ln(); wheel(2, 1); l1 = ln()      # (the first one after a pause : 1 line)
            check('long : a step after a pause : 1 line', l1 - l0 == 1, l1 - l0)
            e.wheel = 2; e.run_frames(1); e.wheel = 0; e.run_frames(gap - 1)
            e.wheel = 2; e.run_frames(1); e.wheel = 0; e.run_frames(60)
            check('long : %d frames between two steps : 1 + %d lines' % (gap, want), ln() - l1 == 1 + want, ln() - l1)
            wheel(1, 12); wheel(1, 12)
    wheel(2, n)
    last = doc.rfind(b'\r', 0, len(doc) - 0) + 1
    if name == 'tables': last = doc.rfind(b'\xbfthree')
    check(name + ' : down to the last line', g() >= last, (g(), last, len(doc)))
    if name in ('long', 'huge'): check(name + ' : the view at its end', w('vt') == w('vmax'), (w('vt'), w('vmax')))
    wheel(1, n + 100)
    first = doc.index(b'\xbftwo') if name == 'tables' else doc.index(b'\r')
    check(name + ' : up to the first line', g() <= first, (g(), first))
    check(name + ' : the view at the top', w('vt') == 0 and g() - w('cursor') == 0, w('vt'))
print('failures:', fails)
sys.exit(bool(fails))
