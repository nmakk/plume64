"""undofar.py : typing undone after the view has gone elsewhere : the place typed at may be just after the window's end (it was taken as
inside : 64 KB moved, the program gone) ; the cursor back at the place exactly (it was 256 off at a page's edge)"""
import sys, os
sys.path.insert(0, '.')
import emu
from emu import K
L = emu.lbl
d = b''.join(b'Paragraph %d has a few words in it, so that it goes on for more than one line of the page.\r' % i for i in range(300))
fn = '/tmp/uf%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(d)
emu.DOC0 = fn; e = emu.Emu(); ram = e.mem.ram; e.run_frames(60); e.run_until('loop'); os.remove(fn)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
g = lambda: w('win_base') + (ram[L['win_base'] + 2] << 16) + w('cursor')
fails = 0; far = edge = 0
def check(name, ok, info=''):
    global fails
    if not ok: print('%-40s FAIL %s' % (name, info)); fails += 1
def wheel(u, n):
    for _ in range(n): e.wheel = u; e.run_frames(1); e.wheel = 0; e.run_frames(3)
    e.run_frames(40); e.run_until('loop')
def state(name, at):
    e.run_until('loop'); n = ram[L['nlines']]; ls = [ram[0xD820 + i] | ram[0xD886 + i] << 8 for i in range(n + 1)]; b = g() - w('cursor'); dl = w('doclen')
    check(name, g() == at and ls == sorted(ls) and ls[-1] == dl and bytes(ram[0xD000:0xD000 + dl]) == d[b:b + dl], (g(), at, dl, ls[-3:]))
wheel(2, 25)
for k, up in enumerate((6, 8, 10, 12, 14, 16, 18, 20)):
    at = g(); [e.press([K[c]]) for c in 'xyz']; wheel(1, up)
    far += w('win_base') + w('doclen') < at
    for i in range(3): e.press([K['z'], K['CTRL']], 2, 30)
    state('typed, %d wheel steps up, undone' % up, at); wheel(2, 8)
for c in range(252, 262):                               # the typed letter's place round a page's edge of the window
    for _ in range(2): e.run_until('loop'); ram[L['cursor']:L['cursor'] + 2] = bytes([c & 255, c >> 8]); e.run_frames(2)
    at = g(); e.press([K['x']]); e.press([K['y']]); e.press([K['z'], K['CTRL']], 2, 20); edge += 1; check('one letter undone at %d' % c, g() == at + 1, (g(), at + 1))
    e.press([K['z'], K['CTRL']], 2, 20); state('both undone at %d' % c, at)
check('the place was after the window at least once', far > 0, far)
print('undo : %d far, %d at a page edge' % (far, edge)); print('failures:', fails); sys.exit(fails > 0)
