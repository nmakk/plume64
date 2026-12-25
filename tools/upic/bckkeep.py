"""bckkeep.py : quick save safety (fix67, fix68), the classic's code (mkcart.sh) in py65 with the SD calls ($C700..) and the disk
commands stood in for : bck_keep_ (OVERLAY20) copies NAME.bck to NAME_.bck before a quick save (SD : through the REU ; disk :
S0: + R0: with 16-character names) ; bck_loaded_ (OVERLAY3) : after a .bck replayed at opening jr_ok is 0 (the next save a full
one : the editor starts an empty journal, a quick save would leave the replayed changes out). Generated text. Needs build/plumecmd-hu.*"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
exec(open(os.path.join(HERE, 'codestest.py')).read().split('MK = {}')[0])
fails = 0
def check(name, ok, info=''):
    global fails; print('%-58s %s %s' % (name, 'OK' if ok else 'FAIL', '' if ok else info)); fails += not ok
def loadov(n):
    with open(B + '.prg.%d' % n, 'rb') as f: o = f.read()
    mem[OV:OV + len(o)] = o; mem[lbl['_ovl_cur']] = n
def cstr(a):
    s = bytearray()
    while mem[a]: s.append(mem[a]); a += 1
    return bytes(s)
def setstr(a, s): mem[a:a + len(s) + 1] = list(s) + [0]
L4 = lambda a: mem[a] | mem[a + 1] << 8 | mem[a + 2] << 16 | mem[a + 3] << 24
files = {}; st = {}; cmds = []
SDN = 0xC680
def sd_open():
    n = cstr(SDN); st['n'] = n
    if m.a == 1: m.a = 0 if n in files else 1
    else: files[n] = b''; m.a = 0
    m.x = 0
def sd_size(): s = len(files[st['n']]); mem[0xCB84:0xCB88] = list(s.to_bytes(4, 'little')); m.a = m.x = 0
def sd_load(): r, k = L4(0xCB8A), L4(0xCB8E); reu[r:r + k] = files[st['n']][:k]; m.a = m.x = 0
def sd_save(): r, k = L4(0xCB8A), L4(0xCB8E); files[st['n']] = bytes(reu[r:r + k]); m.a = m.x = 0
def cbm_open():
    n = cstr(m.a | m.x << 8); sp = mem[2] | mem[3] << 8; sp += 3; mem[2:4] = [sp & 255, sp >> 8]
    cmds.append(n); m.a = m.x = 0
stubs.update({0xC703: sd_open, 0xC706: ret0, 0xC724: sd_size, 0xC727: sd_load, 0xC72A: sd_save,
              lbl['_cbm_open']: cbm_open, lbl['_cbm_close']: ret0, lbl['_disk_status']: ret0})
SE = 3 << 20
wr('_suf_end', SE, 4); mem[lbl['_reu_base']] = 0; wr('_win_base', 5000, 4); wr('_suf_len', 9000, 4)
# SD : NAME.bck -> NAME_.bck
old = bytes(range(256)) * 20
files[b'Novel draft.rtf'] = b'{\\rtf1 x}'; files[b'Novel draft.bck'] = old
mem[lbl['_sd_on']] = 1; setstr(SDN, b'Novel draft.rtf'); loadov(20); call(lbl['_bck_keep_'])
check('SD : the old .bck kept as NAME_.bck', files.get(b'Novel draft_.bck') == old, list(files))
check('SD : the .bck itself unchanged', files[b'Novel draft.bck'] == old)
check('SD : the document name back', cstr(SDN) == b'Novel draft.rtf', cstr(SDN))
n0 = len(files); setstr(SDN, b'Other.rtf'); call(lbl['_bck_keep_'])
check('SD : no .bck yet : nothing written', len(files) == n0, list(files))
# disk : S0: + R0:
mem[lbl['_sd_on']] = 0
for bn, want in ((b'DOC.\x42\x43\x4B', b'DOC\x5F.\x42\x43\x4B'), (b'ABCDEFGHIJKL.\x42\x43\x4B', b'ABCDEFGHIJK\x5F.\x42\x43\x4B')):
    cmds.clear(); setstr(lbl['_bckname'], bn); call(lbl['_bck_keep_'])
    check('disk : S0: and R0: (%d characters)' % len(bn), cmds == [b'S0:' + want, b'R0:' + want + b'=' + bn], cmds)
# fix67 : jr_ok 0 after a .bck replayed at opening
doc = b'\tAlpha beta gamma.\r' * 200
wr('_win_base', 0, 4); wr('_doclen', 0, 2); wr('_suf_len', len(doc), 4); reu[SE - len(doc):SE] = doc
recs = bytes([10, 0, 0, 0, 0, 3, 0]) + b'new'
bck = b'PBK2' + len(doc).to_bytes(4, 'little') + b'\0\0' + len(recs).to_bytes(3, 'little') + recs
pos = [0]
def fo_r(): m.a = m.x = 0
def fr():
    k = m.a | m.x << 8; sp = mem[2] | mem[3] << 8; b = mem[sp] | mem[sp + 1] << 8
    mem[2:4] = [(sp + 2) & 255, (sp + 2) >> 8]
    d = bck[pos[0]:pos[0] + k]; pos[0] += len(d); mem[b:b + len(d)] = list(d); m.a = len(d) & 255; m.x = len(d) >> 8
stubs.update({lbl['_fo_r']: fo_r, lbl['_fr']: fr, lbl['_fc']: ret0})
setstr(0x038D, b'NOVEL'); mem[lbl['_bck_skip']] = 0; wr('_jr_base', 0x200000, 4); wr('_r_base', 0x240000, 4); wr('_l_base', 0x280000, 4); wr('_u_cap', 0x40000, 4); wr('_l_max', 4000, 2)
loadov(3); call(lbl['_bck_loaded_'])
wb, dl, sl = rd('_win_base', 4), rd('_doclen', 2), rd('_suf_len', 4)
got = bytes(reu[:wb]) + bytes(mem[lbl['_text']:lbl['_text'] + dl]) + bytes(reu[SE - sl:SE])
check('opening : the .bck replayed', got == doc[:10] + b'new' + doc[10:], got[:40])
check('opening with a .bck : the next save a full one (jr_ok 0)', mem[lbl['_jr_ok']] == 0, mem[lbl['_jr_ok']])
print('failures:', fails); sys.exit(fails > 0)
