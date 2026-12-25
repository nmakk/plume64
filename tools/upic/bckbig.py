"""bckbig.py : a quick save's .bck replayed at opening (bck_replay, OVERLAY3), the classic's code (mkcart.sh) in py65 : a cut block
bigger than the 2 KB window (cut + paste, 5000 bytes), small edits around it, 100 KB pasted, 40 KB cut. Before fix66 the cut stopped the replay with
"Document full" and the rest of the .bck was lost. Generated text. Needs build/plumecmd-hu.*"""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
src = open(os.path.join(HERE, 'codestest.py')).read().split('MK = {}')[0]
exec(src.replace('n < 80000000', 'n < 2000000000'))
rng = random.Random(7)
words = [b'alpha', b'beta', b'gamma', b'delta', b'epsilon', b'zeta', b'eta', b'theta']
base = bytearray()
while len(base) < 150000:
    base += b'\t' + b' '.join(rng.choice(words) for _ in range(rng.randint(20, 120))) + b'.\r'
base = bytes(base)
recs = []
def rec(gp, dl, ins=b'', blk=0): recs.append(bytes([gp & 255, gp >> 8 & 255, gp >> 16, dl & 255, dl >> 8 | blk]) + len(ins).to_bytes(2, 'little') + ins)
t = bytearray(base)
def do(gp, dl, ins=b'', blk=0):
    rec(gp, dl, ins, blk); t[gp:gp + dl] = ins
do(20000, 0, b'\r-=o=-\r')
cut = bytes(t[40000:45000]); do(40000, 5000, b'', 0x80); do(20007, 0, cut, 0x80)
do(52000, 3); do(52000, 0, b'XYZ new words here')
do(len(t) - 10, 0, b'\rthe end, typed today.\r')
big = bytes(rng.choice(b'abcdefgh \r') for _ in range(100000))         # 100 KB pasted : records of at most $F000 (as jr_log writes them)
g = 30000
for i in range(0, len(big), 0xF000): do(g + i, 0, big[i:i + 0xF000], 0x80)
for i in range(40000 // 0x3FFF + 1): do(140000, min(0x3FFF, 40000 - i * 0x3FFF), b'', 0x80)    # 40 KB cut : records of at most $3FFF
bck = b''.join(recs)
pos = [0]
def fr():
    n = m.a | m.x << 8; sp = mem[2] | mem[3] << 8; b = mem[sp] | mem[sp + 1] << 8
    mem[2:4] = [(sp + 2) & 255, (sp + 2) >> 8]
    d = bck[pos[0]:pos[0] + n]; pos[0] += len(d); mem[b:b + len(d)] = list(d); m.a = len(d) & 255; m.x = len(d) >> 8
stubs[lbl['_fr']] = fr
SE = 3 << 20
wr('_suf_end', SE, 4); mem[lbl['_reu_base']] = 0
wr('_win_base', 0, 4); wr('_doclen', 0, 2); wr('_suf_len', len(base), 4); reu[SE - len(base):SE] = base
wr('_jr_base', 0x200000, 4); mem[lbl['_quiet']] = 1
with open(B + '.prg.3', 'rb') as f: o = f.read()
mem[OV:OV + len(o)] = o; mem[lbl['_ovl_cur']] = 3
m.a = len(bck) & 255; m.x = len(bck) >> 8 & 255; mem[lbl['sreg']] = len(bck) >> 16; mem[lbl['sreg'] + 1] = 0
call(lbl['_bck_replay'])
wb, dl, sl = rd('_win_base', 4), rd('_doclen', 2), rd('_suf_len', 4)
got = bytes(reu[:wb]) + bytes(mem[lbl['_text']:lbl['_text'] + dl]) + bytes(reu[SE - sl:SE])
fails = 0
for name, ok in (('the whole .bck read', pos[0] == len(bck)), ('no message (Document full)', not msgs), ('the document as edited', got == bytes(t))):
    print('%-58s %s' % (name, 'OK' if ok else 'FAIL')); fails += not ok
print('failures:', fails); sys.exit(fails > 0)
