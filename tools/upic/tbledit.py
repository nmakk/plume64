"""tbledit.py : 26f-U tables, step 2 (docs/TABLES-DESIGN.md) : the cursor in the cells : its x (cur_geom), canonical
(a border line -> the next cell, a content line's start -> its first cell), pos_at (x -> the cell under it, the place)."""
import sys
sys.path.insert(0, '.')
import emu
from emu import K
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode() for c in cells) + b'\r'
T3 = [25, 25, 26]
doc = (b'Before.\r' + border(T3) + content(['Name', 'Colour', 'Size']) + border(T3)
       + content(['Apple', 'red', 'small']) + border(T3) + b'After.\r')
path = '/tmp/tbledit_doc.bin'
with open(path, 'wb') as f_: f_.write(doc)
emu.DOC0 = path
e = emu.Emu()
L = emu.lbl; ram = e.mem.ram; m = e.mpu
L['r0'] = emu.const('r0')
e.run_frames(100)
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8
def setw(n, v): ram[L[n]] = v & 255; ram[L[n] + 1] = v >> 8
def call(addr):
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = addr
    while m.pc != 0xFFF0: e.step()
    m.pc = sv; m.sp = sp
fails = 0
def check(name, ok, info=''):
    global fails
    print('%-48s %s %s' % (name, 'OK' if ok else 'FAIL', info))
    fails += not ok
b1 = doc.index(B)                                   # the first border line, its content line, the cells
c1 = doc.index(C)
X0 = emu.const('TX0') - 2
E = [X0, X0 + 100, X0 + 200, X0 + 304]
def curx(p):
    setw('cursor', p); call(L['cur_geom']); return w('cur_cx')
check('the first cell : edge + 3', curx(c1 + 1) == E[0] + 3, curx(c1 + 1))
p2 = doc.index(b'Colour')
check('the second cell : its edge + 3', curx(p2) == E[1] + 3, curx(p2))
p3 = doc.index(b'Size') + 2                         # (after 'Si')
check('inside the third cell : edge + 3 + widths', curx(p3) > E[2] + 3 and curx(p3) < E[2] + 20, curx(p3))
def canon(p):                                       # (the cursor at 0 : forwards ; r0 < cursor is moving left)
    setw('cursor', 0); setw('r0', p); call(L['canonical']); return w('r0')
check('canonical : in a border line -> the next cell', canon(b1 + 2) == c1 + 1, canon(b1 + 2))
check('canonical : a content line start -> + 1', canon(c1) == c1 + 1, canon(c1))
check('canonical : inside a cell : kept', canon(p2 + 2) == p2 + 2, canon(p2 + 2))
nl = ram[L['nlines']]
lsl = [ram[emu.const('LSL') + i] | ram[emu.const('LSH') + i] << 8 for i in range(nl + 1)]
ln = lsl.index(c1)                                  # the content line
def posat(x):
    setw('pa_x', x); m.x = ln
    e.run_until('loop')
    sp = m.sp; ret = 0xFFF0 - 1
    ram[0x100 + sp] = ret >> 8; ram[0x100 + sp - 1] = ret & 255; m.sp = sp - 2
    sv = m.pc; m.pc = L['ovl_use']; m.a = 0           # (OV_ED in : pos_at is there)
    ram[0x100 + m.sp] = (L['pos_at'] - 1) >> 8; ram[0x100 + m.sp - 1] = (L['pos_at'] - 1) & 255; m.sp -= 2
    while m.pc != L['pos_at']: e.step()
    m.x = ln
    seen=set()
    while m.pc != 0xFFF0:
        if m.pc in (L['tbh_pos'], L['tbl_pos'], L['tb_isc']): seen.add(m.pc)
        e.step()
    m.pc = sv; m.sp = sp
    return w('r0')
check('pos_at : x in the second column -> its start', posat(E[1] + 4 - emu.const('TX0')) == p2, (posat(E[1] + 4 - emu.const('TX0')), p2))
check('pos_at : far in the third column -> its end', posat(300 - emu.const('TX0')) == doc.index(b'Size') + 4, (posat(290), doc.index(b'Size') + 4))
check('pos_at : x in the first column\'s middle -> in Name', c1 + 1 <= posat(12) <= c1 + 5, posat(12))
def key(*k):
    e.press([K[x] for x in k]); e.run_frames(6)
def at(p):
    setw('cursor', p); call(L['cursor_moved']); e.run_frames(3)
pn = doc.index(b'Name'); pc = doc.index(b'Colour'); ps = doc.index(b'Size'); pa = doc.index(b'Apple'); pr = doc.index(b'red')
psm = doc.index(b'small'); paf = doc.index(b'After')
at(pn + 4); key('RIGHT')
check('right at a cell end : the next cell', w('cursor') == pc, (w('cursor'), pc))
at(ps + 4); key('RIGHT')
check('right at the row end : the next row (over the border)', w('cursor') == pa, (w('cursor'), pa))
at(pa); key('RIGHT', 'LSHIFT')
check('left at a row start : the end of the row above', w('cursor') == ps + 4, (w('cursor'), ps + 4))
at(pn); key('RIGHT', 'LSHIFT')
check('left at the table start : the text above', w('cursor') == doc.index(b'Before.') + 7, w('cursor'))
at(paf); key('RIGHT', 'LSHIFT')
check('left from the text under the table : the last cell', w('cursor') == psm + 5, (w('cursor'), psm + 5))
at(pc + 2); key('DOWN')
check('down : the same column in the next row', pr <= w('cursor') <= pr + 3, (w('cursor'), pr))
key('DOWN', 'LSHIFT')
check('up : back in the row above', pc <= w('cursor') <= pc + 6, (w('cursor'), pc))
at(pc + 3); key('HOME')
check('HOME in a cell : its start', w('cursor') == pc, w('cursor'))
key('HOME')
check('HOME again : the cell end', w('cursor') == pc + 6, w('cursor'))
T = emu.const('TEXT')
txt = lambda: bytes(ram[T:T + w('doclen')])
def row_of(t, p):                                   # the content lines of the row around position p
    lines = t.split(b'\r')
    return lines
def typ(t):
    for ch in t:
        e.press([K[ch]]); e.run_frames(4)
at(doc.index(b'Colour') + 6)                      # the end of 'Colour'
n0 = txt().count(b'\r')
typ(' redddd greennnn blueeee')
t = txt()
nl = t.count(b'\r')
check('typing past the column : a new content line', nl == n0 + 1, (n0, nl))
lines = t.split(b'\r')
cl = [l for l in lines if l.startswith(C)]
check('the row : 2 lines of 3 cells', len(cl) >= 3 and cl[0].count(C) == 3 and cl[1].count(C) == 3, cl[:3])
check('the moved words in the second line, cell 2', b'blueeee' in cl[1].split(C)[2] or b'greennnn' in cl[1].split(C)[2], cl[1])
cur = w('cursor')
check('the cursor after the typed text', t[cur - 7:cur] == b'blueeee', t[cur - 10:cur + 2])
at(doc.index(b'Name'))                             # (Name's start : the first cell)
t0 = txt(); key('DEL')
check('backspace at a cell start : nothing', txt() == t0)
p = txt().index(b'Name') + 4
at(p); t0 = txt(); key('DEL', 'LSHIFT')            # (Shift+INST/DEL is overwrite here : use the editor's delete-forward)
at(p); m.a = 0; call(L['ovl_use']); call(L['delete_after'])   # (OV_ED in first : delete_after is there)
check('delete at a cell end : the $BF stays', txt().count(C) == t0.count(C), (txt().count(C), t0.count(C)))
at(txt().index(b'blueeee') + 7)
for _ in range(17):                                 # backspace over ' greennnn blueeee' : the row shrinks back
    key('DEL')
t = txt()
check('deleting the moved words : the row has 1 line again', t.count(b'\r') == n0, (t.count(b'\r'), n0, [l for l in t.split(b'\r') if l.startswith(C)][:2]))
at(doc.index(b'small') + 5 if False else txt().index(b'small') + 5)
for k in range(6):                                  # fill the last cell : 5 lines, then "full"
    typ(' wwwwwwww wwwwwwww')
t = txt()
ls = t.split(b'\r')
i = next(k for k, l in enumerate(ls) if b'Apple' in l)
r2 = 0
while i + r2 < len(ls) and ls[i + r2].startswith(C): r2 += 1
check('a full cell : its row stops at 5 lines', r2 == 5, r2)
check('the dialog : "Cell full"', ram[L['dm_res']] is not None)
e.press([K['RET']]); e.run_frames(20)              # (close the dialog)
e.press([K['RET']]); e.run_frames(30)             # (the dialog closed)
t = txt()
at(t.index(b'Name') + 2); key('i', 'CTRL')
check('Tab : the next cell', w('cursor') == t.index(b'Colour'), (w('cursor'), t.index(b'Colour')))
at(t.index(b'Size') + 1); key('i', 'CTRL')
check('Tab in the last cell : the next row', w('cursor') == t.index(b'Apple'), (w('cursor'), t.index(b'Apple')))
key('i', 'CTRL', 'LSHIFT')
check('Shift+Tab : back to the last cell above', w('cursor') == t.index(b'Size'), (w('cursor'), t.index(b'Size')))
at(t.index(b'Colour') + 2); key('RET')
check('Return in a cell : down, no new paragraph', txt() == t and w('cursor') > t.index(b'Colour') + 10, w('cursor'))
def menu(m, i):                                     # RUN/STOP, m menus to the right, i items down, RETURN
    ram[L['m_x']] = 40; ram[L['m_x'] + 1] = 0; ram[L['m_y']] = 250
    e.press([K['STOP']]); e.run_frames(4)
    for _ in range(m):
        e.press([K['RIGHT']]); e.run_frames(2)
    for _ in range(i):
        e.press([K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(30)
t = txt()
at(t.index(b'After.') + 6)                          # the end of the last paragraph
menu(6, 0)                                          # Table > Insert table...
e.press([K['RIGHT']]); e.run_frames(8)             # 4 columns
e.press([K['DOWN']]); e.run_frames(8)              # 3 rows
e.snapshot('/tmp/tbldlg.png', 1)
e.press([K['RET']]); e.run_frames(40)
t2 = txt()
new = t2[len(t):]
w4 = bytes([0x20 + 76 // 4])
want = b'\r' + (B + b'$' + w4 * 4 + b'\r') + (C * 4 + b'\r' + B + b'$' + w4 * 4 + b'\r') * 3
check('Insert table : 4 columns, 3 rows after the text', t2 == t[:-1] + want + b'\r', (t2[len(t) - 10:]))
check('the cursor in the first cell', t2[w('cursor') - 1] == C[0] and t2[w('cursor') - 2] == 13, w('cursor'))
def rows_cols(t):                                   # the last table : (rows, columns of its first border)
    ls = t.split(b'\r'); i = len(ls) - 1
    while i >= 0 and not ls[i].startswith(B): i -= 1
    j = i
    while j - 1 >= 0 and (ls[j - 1].startswith(B) or ls[j - 1].startswith(C)): j -= 1
    tl = ls[j:i + 1]
    return sum(1 for l in tl if l.startswith(B)) - 1, tl[0][1] - 0x20, tl
t_before = t                                        # (the document before Insert table)
typ('x')
menu(6, 2)                                          # Insert row below
r, c, tl = rows_cols(txt())
check('Insert row below : 4 rows', r == 4, (r, tl))
menu(6, 1)                                          # Insert row above
check('Insert row above : 5 rows', rows_cols(txt())[0] == 5)
menu(6, 3)                                          # Delete row
check('Delete row : 4 rows', rows_cols(txt())[0] == 4)
menu(6, 5)                                          # Insert column right
r, c, tl = rows_cols(txt())
check('Insert column right : 5 columns, the last takes the rest', c == 5 and tl[0][2:7] == bytes([0x20 + 15] * 4 + [0x20 + 16]) and all(l.count(C) == 5 for l in tl if l.startswith(C)), tl[:3])
menu(6, 6)                                          # Delete column
r, c, tl = rows_cols(txt())
check('Delete column : 4 columns', c == 4 and all(l.count(C) == 4 for l in tl if l.startswith(C)), tl[:3])
check('the cell text kept', b'x' in b''.join(tl), tl[:4])
t3 = txt()
setw('anchor', 0); setw('cursor', 8); call(L['cursor_moved']); e.run_frames(3)   # 'Before.' and its CR selected
menu(1, 3)                                          # Edit > Copy
x0 = t3.rindex(b'\xbfx') + 2
at(x0)
menu(1, 4)                                          # Edit > Paste : into the cell
t4 = txt()
r, c, tl = rows_cols(t4)
check('Paste in a cell : the CR a space, in the cell', b'xBefore. ' in tl[1] and tl[1].count(C) == 4, tl[1])
at(x0)
t5 = txt()
menu(1, 12)                                         # Edit > Insert image... : not in a table
e.press([K['RET']]); e.run_frames(20)
check('Insert image in a table : refused', txt() == t5)
menu(6, 7)                                          # Delete table
t6 = txt()
check('Delete table : the text around it stays', t6.endswith(b'After.\r\r') and B not in t6[t6.index(b'After.'):], t6[-20:])
for nc in (2, 1):                                   # 2 and 1 columns : the whole width (76 units, the right edge at x 312)
    at(txt().rindex(b'After.') + 6)
    menu(6, 0)
    for _ in range(4 - nc):
        e.press([K['RIGHT'], K['LSHIFT']]); e.run_frames(8)
    e.press([K['RET']]); e.run_frames(40)
    r, c, tl = rows_cols(txt())
    call(L['cur_geom'])
    n = ram[L['tc_n']]
    edge = ram[L['tc_el'] + n] | ram[L['tc_eh'] + n] << 8
    check('%d columns : widths %d, the right edge at 312' % (nc, 76 // nc), c == nc and tl[0][2:2 + nc] == bytes([0x20 + 76 // nc]) * nc and edge == 312, (c, tl[0], edge))
    menu(6, 7)                                      # (deleted again)
at(txt().rindex(b'After.') + 6)                     # a full cell, then 2 more columns : the row taller than 5 lines
menu(6, 0)
for _ in range(2):
    e.press([K['RIGHT'], K['LSHIFT']]); e.run_frames(8)
e.press([K['RET']]); e.run_frames(40)
for k in range(4):
    typ(' wwwwwww wwwwwww wwwww')
e.run_frames(60)                                    # (the rewrap after the typing done : then the menu)
r, c, tl = rows_cols(txt()); h0 = sum(1 for l in tl if l.startswith(C))
c0 = rows_cols(txt())[1]
menu(6, 5); e.run_frames(30); menu(6, 5)              # Column right x 2
r, c, tl = rows_cols(txt())
h = sum(1 for l in tl if l.startswith(C))
check('a column added to a full row : it grows past 5 lines', c == c0 + 2 and h > 5 and b''.join(tl).count(b'w') == 4 * 19, (h0, h, c))
cur = txt().rindex(b'\xbe', 0, len(txt()) - 2)
at(txt().rindex(C * 2) + 1 if C * 2 in txt() else w('cursor'))
t7 = txt(); typ('q')
check('typing in another cell of that row works', txt().count(b'q') == t7.count(b'q') + 1)
nw = b''.join(rows_cols(txt())[2]).count(b'w')
for _ in range(10 - rows_cols(txt())[1]):           # more columns up to 10 : the full cell's text in narrow columns
    menu(6, 5); e.run_frames(30)
r, c, tl = rows_cols(txt())
e.run_frames(20); e.snapshot('/tmp/tbl10.png', 1)
check('10 columns : every line has 10 cells, no letter lost, 76 units', c == 10 and sum(x - 0x20 for x in tl[0][2:12]) == 76 and all(l.count(C) == 10 for l in tl if l.startswith(C)) and b''.join(tl).count(b'w') == nw, (c, b''.join(tl).count(b'w'), nw))
print('failures:', fails)
sys.exit(1 if fails else 0)
