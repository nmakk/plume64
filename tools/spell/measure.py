"""measure.py FILE.. : the word list against Hunspell on build/spell/text (everyday sentences, encyclopedia) : false alarms, errors found."""
import sys, os, re, random, collections, multiprocessing as mp
HERE = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(HERE, '../../build/spell'); sys.path[:0] = [HERE, S]
import splib
from splib import AL
from mkdic import init
import mkdic
def spell(ws): return [bool(mkdic.H.spell(w)) for w in ws]
LET = AL + AL.upper(); TOK = re.compile('[%s]+(?:-[%s]+)*' % (LET, LET))
def tokens(lines):
    for l in lines:
        first = True; e = 0
        for m in TOK.finditer(l):
            a, b = m.span()
            if any(c in '.!?:' for c in l[e:a]): first = True
            e = b
            if not (l[a - 1:a].isalnum() or l[b:b + 1].isalnum() or l[a - 1:a] == '-'): yield m[0], first
            first = False
if __name__ == '__main__':
    with open(S + '/text/tatoeba.tsv', encoding='utf8') as f: tat = [l.split('\t')[2].strip() for l in f]
    random.seed(int(os.environ.get('SEED', 1))); tat = random.sample(tat, 60000)
    with open(S + '/text/wiki.txt', encoding='utf8') as f: T = {'everyday': list(tokens(tat)), 'encyclopedia': list(tokens(f))}
    with mp.Pool(10, init) as pool:
        def hs(ws):
            ws = list(ws); return dict(zip(ws, (x for c in pool.imap(spell, [ws[i:i + 2000] for i in range(0, len(ws), 2000)]) for x in c)))
        G = hs({w for t in T.values() for w, s in t} | {w.lower() for t in T.values() for w, s in t}); rnd = random.Random(7)
        src = sorted(w for w in {w for w, s in T['everyday']} if G[w] and w.islower() and len(w) > 3 and '-' not in w); t1, t2 = set(), set()
        AC = dict(zip('aáeéiíoóöőuúüű', 'áaéeíióoőöúuűü'))
        for w in rnd.sample(src, 9000):
            i = rnd.randrange(len(w)); k = rnd.randrange(3); t1.add(w[:i] + w[i + 1:] if k == 0 else w[:i] + rnd.choice(AL) + w[i + k - 1:])
            v = [i for i, c in enumerate(w) if c in AC]
            if v: i = rnd.choice(v); t2.add(w[:i] + AC[w[i]] + w[i + 1:])
        g = hs(t1 | t2); TY = [[w for w in x if not g[w]] for x in (t1, t2)]
    for fn in sys.argv[1:]:
        with open(fn, 'rb') as f: D = splib.Dic(f.read())
        print(fn); c = {}
        def ok(w, s):
            if (w, s) not in c: c[w, s] = D.token(w, s)
            return c[w, s]
        for nm, t in T.items():
            bad = [(w, s) for w, s in t if not ok(w, s)]; gb = collections.Counter(w for w, s in bad if G[w] or G[w.lower()])
            print('  %-13s red %.2f%%, of it right by Hunspell %.2f%% :' % (nm, 100 * len(bad) / len(t), 100 * sum(gb.values()) / len(t)), ', '.join(w for w, n in gb.most_common(16)))
            hb = collections.Counter(w for w, s in bad if not (G[w] or G[w.lower()])); print('      red for both :', ', '.join(w for w, n in hb.most_common(16)))
        print('  errors found : typing %.1f%%, accents %.1f%%' % tuple(100 * sum(not D.token(w, False) for w in x) / len(x) for x in TY), flush=True)
