"""mkdic_en.py OUT [greatest SCOWL size] : the English word list file (7 x 64 KB, splib.BANKS_EN) from SCOWL (build/spell/src-scowl ;
Kevin Atkinson and others, a permissive licence : its Copyright file) : American and British spellings with their common variants.
The parts of words with an apostrophe go in alone (the checker splits there : don't -> don, t ; you've -> you, ve).
Names : only capitalised forms (NAME)."""
import sys, os, glob
HERE = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(HERE, '../../build/spell'); sys.path[:0] = [HERE]
import splib
from splib import WORD, NAME
OK = set('abcdefghijklmnopqrstuvwxyz')
LISTS = 'english american british british_z variant_1 british_variant_1'.split()
KINDS = 'words contractions abbreviations upper proper-names'.split()
def load(size):
    words, names = set(), set()
    for l in LISTS:
        for k in KINDS:
            for f in glob.glob(os.path.join(S, 'src-scowl/scowl-*/final/%s-%s.*' % (l, k))):
                if int(f.rsplit('.', 1)[1]) > size: continue
                for w in open(f, encoding='latin-1'):
                    w = w.strip(); name = not w.islower() and w[1:].islower()
                    for p in w.replace('-', "'").split("'"):
                        if len(p) >= 2 and set(p.lower()) <= OK: (names if name else words).add(p.lower())
    return words, names - words
if __name__ == '__main__':
    out = sys.argv[1]; words, names = load(int(sys.argv[2]) if len(sys.argv) > 2 else 70)
    D = splib.Dic(banks=splib.BANKS_EN)
    for s, k in ((words, WORD), (names, NAME)):
        for w in s: D.add(w, k)
    open(out, 'wb').write(D.b)
    n = len(words) + len(names)
    print(out, 'words', len(words), 'names', len(names), '| %.1f bits each, filled %.2f' % (len(D.b) * 8 / n, sum(bin(x).count('1') for x in D.b) / len(D.b) / 8))
