#!/usr/bin/env python3
"""undotest.py [size] : undo / redo after everyday edits (typing, Return, backspace, a deleted selection, a paste) on the demo
document. After every step the whole document is compared with the state it must have, and the picture with a full
redraw ; the program must keep running."""
import emu, sys
from emu import K
BIG = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 0
if BIG:                                          # a big document through the simulated classic (aligntest's set-up)
    sys.argv = ['x', str(BIG)]
    exec(open('aligntest.py').read().split('# 1. Select all')[0])
    m = e.mpu
    def call(addr):
        e.run_until('loop')
        sp = m.sp; ret = 0xFFF0 - 1
        ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
        sv = m.pc; m.pc = addr
        while m.pc != 0xFFF0: e.step()
        m.pc = sv; m.sp = sp
    def settle(n=40):
        for _ in range(n):
            e.run_frames(1, limit=8_000_000)
            if w('vp') == w('vt') and ram[L['kq_h']] == ram[L['kq_t']]: break
else:
    exec(open('menutest.py').read().split("menus = ")[0])
FAR = 120 if BIG else 25
w3 = lambda n: ram[L[n]] | ram[L[n] + 1] << 8 | ram[L[n] + 2] << 16
def doc():
    wb, dl, sl, se = w3('win_base'), w('doclen'), w3('suf_len'), w3('suf_end')
    return bytes(e.reu[0x40000:0x40000 + wb]) + bytes(ram[0xD000:0xD000 + dl]) + bytes(e.reu[0x40000 + se - sl:0x40000 + se])
def key(*k, n=1):
    for _ in range(n): e.press([K[x] for x in k])
    settle(80); e.run_frames(20)
fails = 0
def check(name, exp):
    global fails
    call(L['ptr_hide']); call(L['cur_hide'])
    a = e.indices().copy(); call(L['draw_view']); d = int((a != e.indices()).sum())
    call(L['ptr_show'])
    got = doc(); ok = got == exp and d == 0
    if got != exp:
        x = next((k for k in range(min(len(got), len(exp))) if got[k] != exp[k]), min(len(got), len(exp)))
        print('   first diff at', x, got[x:x + 24], exp[x:x + 24])
    fails += not ok
    print('%-28s len %5d (exp %5d) picture diff %5d %s' % (name, len(got), len(exp), d, 'OK' if ok else 'FAIL'), flush=True)
    if not ok: e.snapshot('/tmp/undo_%s.png' % name.split()[0])
states = [doc()]
for _ in range(3): e.press([K['DOWN']]); e.run_frames(2)
settle(40)
for ch in 'hello world':                         # typing
    e.press([K[ch] if ch != ' ' else K[' ']]); e.run_frames(2)
settle(60); e.run_frames(30); states.append(doc()); check('typed', states[-1])
key('RET'); states.append(doc()); check('return', states[-1])
for _ in range(2): e.press([K['DOWN']]); e.run_frames(2)
for _ in range(3):                               # backspace elsewhere : three separate deletions (26d)
    key('DEL'); states.append(doc())
check('backspace x3 (elsewhere)', states[-1])
for _ in range(FAR): e.press([K['DOWN']]); e.run_frames(2)   # far down and back : the window slides
settle(80)
for _ in range(FAR): e.press([K['DOWN'], K['LSHIFT']]); e.run_frames(2)
settle(80); check('after scrolling away', states[-1])
for _ in range(8): e.press([K['CBM'], K['RIGHT']]); e.run_frames(2)
settle(40); key('c', 'CTRL')                     # copy a selection, delete it, paste it twice
key('DEL'); states.append(doc()); check('selection deleted', states[-1])
key('v', 'CTRL'); states.append(doc()); check('paste', states[-1])
key('v', 'CTRL'); states.append(doc()); check('paste again', states[-1])
for _ in range(6): e.press([K['CBM'], K['RIGHT']]); e.run_frames(2)
settle(40)
key('F3'); states.append(doc()); check('bold', states[-1])
key('3', 'CTRL'); states.append(doc()); check('colour', states[-1])
key('F3', 'CBM'); states.append(doc()); check('centre', states[-1])
key('x', 'CTRL'); states.append(doc()); check('cut', states[-1])
key('DEL', 'LSHIFT')                             # overwrite on, two letters over the text, off again
for ch in 'xy': key(ch)
key('DEL', 'LSHIFT'); states.append(doc()); check('overwrite xy', states[-1])
# undo back to the start, one Ctrl+Z at a time ; typing may take one step per letter (26d)
for k in range(len(states) - 2, -1, -1):
    for t in range(14):
        key('z', 'CTRL')
        if ram[L['ovl_cur']] == 7: key('RET'); break        # nothing to undo
        if doc() == states[k]: break
    check('undo to state %d (%d steps)' % (k, t + 1), states[k])
for k in range(1, len(states)):                   # and redo
    for t in range(14):
        key('y', 'CTRL')
        if ram[L['ovl_cur']] == 7: key('RET'); break
        if doc() == states[k]: break
    check('redo to state %d (%d steps)' % (k, t + 1), states[k])
if BIG:                                          # the window slid by scrolling : xxx near its end, undone (redraw)
    e.keys = {K['DOWN']}
    for _ in range(40): e.run_frames(25)
    e.keys = set(); settle(200); key('RIGHT', n=6)
    d0 = doc()
    for ch in 'xxx': e.press([K['x']]); e.run_frames(3)
    settle(60); check('xxx after a long scroll', doc())
    for k in range(3): key('z', 'CTRL'); check('ctrl+z %d after the scroll' % k, doc())
    check('xxx undone', d0)
print('failures:', fails)
