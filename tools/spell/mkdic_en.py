"""mkdic_en.py OUT [least uses] : build/spell/ok-en.pk (valid_en.py) + the base words of Hunspell en_US and en_GB -> the English
word list file (7 x 64 KB, splib.BANKS_EN). The parts of words with an apostrophe go in alone (the checker splits there : don't ->
don, t ; you've -> you, ve). Names : only capitalised forms (NAME)."""
import sys, os, pickle
HERE = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(HERE, '../../build/spell'); sys.path[:0] = [HERE]
import splib
from splib import WORD, NAME
OK = set('abcdefghijklmnopqrstuvwxyz')
if __name__ == '__main__':
    out = sys.argv[1]; least = int(sys.argv[2]) if len(sys.argv) > 2 else 2
    words, names = set(), set()
    def put(w, name):
        for p in w.replace('-', "'").split("'"):
            if len(p) >= 2 and set(p.lower()) <= OK: (names if name else words).add(p.lower())
    for w, n, r in pickle.load(open(os.path.join(S, 'ok-en.pk'), 'rb')):
        if n >= least: put(w, r == 2)
    for d in ('en_US', 'en_GB'):
        for l in open(os.path.join(S, 'dict', d + '.dic'), encoding='utf8', errors='replace'):
            w = l.split('/')[0].strip()
            if w and set(w.lower()) <= OK | {"'"}: put(w, not w.islower() and w[1:].islower())
            if w.isupper() and len(w) > 1: continue
    names -= words
    D = splib.Dic(banks=splib.BANKS_EN)
    for s, k in ((words, WORD), (names, NAME)):
        for w in s: D.add(w, k)
    open(out, 'wb').write(D.b)
    n = len(words) + len(names)
    print(out, 'words', len(words), 'names', len(names), '| %.1f bits each, filled %.2f' % (len(D.b) * 8 / n, sum(bin(x).count('1') for x in D.b) / len(D.b) / 8))
