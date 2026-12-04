#!/usr/bin/env python3
"""pastetest.py [size] : a big paste (straight into the REU) is journaled when it fits the journal (26d blk_room) :
select all, copy, to the end, paste -> the document twice ; undo -> once ; redo -> twice again."""
import sys
N = sys.argv[1] if len(sys.argv) > 1 else '30000'
sys.argv = ['undotest.py', N]
exec(open('undotest.py').read().split("states = [doc()]")[0])
body = doc()
print('u_cap', w3('u_cap'), 'c_cap', w3('c_cap'))
key('a', 'CTRL'); key('c', 'CTRL'); key('RIGHT'); key('v', 'CTRL')
for _ in range(200):
    e.run_frames(10)
    if ram[L['quiet']] == 0 and ram[L['ovl_cur']] != 6: break
settle(80); check('paste (twice)', body + body)
key('z', 'CTRL')
for _ in range(400):
    e.run_frames(10)
    if ram[L['quiet']] == 0 and ram[L['ovl_cur']] != 10: break
settle(80); check('undo (once)', body)
key('y', 'CTRL')
for _ in range(400):
    e.run_frames(10)
    if ram[L['quiet']] == 0 and ram[L['ovl_cur']] != 10: break
settle(80); check('redo (twice)', body + body)
key('z', 'CTRL')                                 # back once more, then once too many : Nothing to undo
for _ in range(400):
    e.run_frames(10)
    if ram[L['quiet']] == 0 and ram[L['ovl_cur']] != 10: break
settle(80); check('undo again (once)', body)
key('z', 'CTRL')
if ram[L['ovl_cur']] == 7: e.press([K['RET']]); settle(60); e.run_frames(40)
check('after nothing to undo', body)
print('failures:', fails)
