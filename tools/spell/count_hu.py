"""count_hu.py : the word forms of the free Hungarian texts that Hunspell hu_HU accepts -> build/spell/seen-hu.pk :
{form : (uses in Common Voice (CC0), uses in Europarl, 1 right in lower case / 2 only capitalised)}. Run with build/spell's venv."""
import collections, multiprocessing as mp, os, pickle, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(HERE, '../../build/spell'); sys.path[:0] = [HERE]
from splib import AL
from mkdic import init
import mkdic
TOK = re.compile('[%s-]+' % (AL + AL.upper()))
def count(a):
    fn, k, n = a; c = collections.Counter(); size = os.path.getsize(fn)
    with open(fn, 'rb') as f:
        f.seek(size * k // n)
        if k: f.readline()
        while f.tell() < size * (k + 1) // n + (k + 1 == n):
            l = f.readline()
            if not l: break
            for w in TOK.findall(l.decode('utf8', 'replace').replace('õ', 'ő').replace('û', 'ű').replace('Õ', 'Ő').replace('Û', 'Ű')):
                w = w.strip('-')
                if 1 < len(w) < 41: c[w.lower()] += 1
    return c
def chk(ws):
    h = mkdic.H; return [(w, 1 if h.spell(w) else 2 if h.spell(w[0].upper() + w[1:]) else 0) for w in ws]
if __name__ == '__main__':
    T = [(S + '/src-cv/wiki.hu.txt', 0), (S + '/src-cv/sentence-collector.txt', 0), (S + '/src-europarl/hu.txt', 1)]
    C = [collections.Counter(), collections.Counter()]
    with mp.get_context('fork').Pool(10, init) as p:
        for fn, i in T:
            for c in p.imap_unordered(count, [(fn, k, 10) for k in range(10)]): C[i].update(c)
        ws = sorted(set(C[0]) | set(C[1])); R = {}
        for r in p.imap_unordered(chk, [ws[i::200] for i in range(200)]):
            for w, k in r:
                if k: R[w] = (C[0][w], C[1][w], k)
    pickle.dump(R, open(S + '/seen-hu.pk', 'wb'))
    print('forms', len(ws), 'right', len(R), 'uses', sum(C[0].values()), sum(C[1].values()))
