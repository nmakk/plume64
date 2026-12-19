"""mkinc.py : tools/upic/spell.inc (the hash table, the keys' first states, document code -> letter) from splib.py and mkdoc.py's codes."""
import os, sys, re
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import splib
src = open(os.path.join(HERE, '../upic/mkdoc.py'), encoding='utf8').read()
ns = {}; exec(src[src.index('lat1 = ['):src.index('RVS = ')], ns); exec(src[src.index('def code(ch)'):src.index('def mark(')], ns)
code = ns['code']
def rows(b, n=16): return ''.join('        .byte ' + ', '.join('$%02X' % x for x in b[i:i + n]) + '\n' for i in range(0, len(b), n))
let = [0] * 256                                  # the letter 1..35, + $80 a capital, $24 a hyphen, $40 a foreign letter
for c, n in splib.CODE.items(): let[code(c)] = n; let[code(c.upper())] = n | 0x80
let[code('-')] = 0x24
for o in range(0xC0, 0x100):
    k = code(chr(o))
    if k != 63 and not let[k] and o not in (0xD7, 0xF7): let[k] = 0x40
with open(os.path.join(HERE, '../upic/spell.inc'), 'w') as f:
    f.write('; made by tools/spell/mkinc.py\nSP_BANKS = %d\n        .assert SP_BANKS = 17, error, "spell.s multiplies by 17"\n' % splib.BANKS)
    f.write('sp_t:\n' + rows(splib.T))
    f.write('sp_seed:                                ; a word, a name, a stem, a suffix (5 each)\n' + rows([x for k in (splib.WORD, splib.NAME, splib.STEM, splib.SUFF) for x in splib.start(k)], 5))
    f.write('sp_let:\n' + rows(let))
