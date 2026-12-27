"""gen_hu.py : likely Hungarian word forms the free texts do not have : how often a word and an ending (its grammar tags) are used is
counted on seen-hu.pk (count_hu.py), then the endings are put on the words by Hunspell's own rules (expand_hu.py)
-> build/spell/gen-hu.pk : [(form, score)], the likeliest first. Run with build/spell's venv."""
import collections, math, multiprocessing as mp, os, pickle, sys
HERE = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(HERE, '../../build/spell'); sys.path[:0] = [HERE]
from splib import AL
from mkdic import init
import mkdic, expand_hu
OK = set(AL); KEEP = 1600000
PERSONAL = ('SG_1', 'SG_2', 'PL_1', 'PL_2', 'IMPER')           # (letters say I and you more than an encyclopedia or a parliament)
EVERY = {w for l in open(os.path.join(HERE, 'everyday_hu.txt'), encoding='utf8') if l[0] != '#' for w in l.split()}; EV = 400
def tags(f): return tuple(x for x in f if x[:3] in ('is:', 'ds:'))
def uses(a, b): return (6 * a + b) ** 0.7                       # (the everyday text counts more ; a very common form does not rule)
def analyse(ws):
    R = []
    for w, n, k in ws:
        A = set()
        for a in mkdic.H.analyze(w if k == 1 else w[0].upper() + w[1:]):
            f = a.split(); st = [x[3:] for x in f if x[:3] == 'st:']; po = [x[3:] for x in f if x[:3] == 'po:']
            if len(st) != 1 or not po or 'pa:' in a: continue   # (a compound : not here)
            pre = ''.join(x[3:] for x in f if x[:3] in ('sp:',)) or ('leg' if 'leg_SUPER' in a else '')
            A.add((st[0], po[0], pre, tags(f)))
        for x in A: R.append((x, n / len(A)))
    return R
def mt_closed(m): return any(x in m for x in ('po:noun_ref', 'po:noun_pron', 'po:det', 'po:verb'))   # (magam, ők .. : all they have)
def gen(k):                                                    # (each worker : every 400th word)
    W, SF, P, sp = G[0]; SF0 = SF; SF = {g: [(a, b, c, d, tags(e)) for a, b, c, d, e in r if tags(e) and '-' not in b] for g, r in SF.items()}; st, sig, pre, sp_n, pos_n, closure = G[1]; bad = {sp['NEEDAFFIX'], sp['ONLYINCOMPOUND']}
    out = collections.Counter()
    for w, fl, m in W[k::400]:
        if mt_closed(m): out.update({x: 50 for x, t, f in expand_hu.expand(w, fl, SF0, sp, 1) if set(x) <= OK and len(tags(t)) < 3})
        if set(w.lower()) - OK or len(w) < 2: continue
        mt = m.split(); s = next((x[3:] for x in mt if x[:3] == 'st:'), w); po = next((x[3:] for x in mt if x[:3] == 'po:'), '?')
        if sp['FORBIDDENWORD'] in fl: continue
        n = st.get((s, po), 0) + 0.4; ev = w in EVERY or s in EVERY; n = max(n, EV) if ev else n; me = 2 if ev else 1; todo = [(w, tags(mt), fl, 4)]; been = set()
        while todo:
            x, t, f, d = todo.pop()
            if (x, t, f) in been: continue
            been.add((x, t, f))
            q = sig.get((po, t), 0)
            if q and not bad & set(f):
                p = n * q / pos_n[po]
                if any('is:' + y in ' '.join(t) or y in ' '.join(t) for y in PERSONAL): p *= me
                if p > 0.01: out[x] += p
                for g in {*f, *fl}:                             # (the prefixes the word itself takes ; on 4 letters or more the checker does it)
                    for strip, add, cf, cond, pm in P.get(g, ()):
                        if len(x) - len(strip) < 4 and x.startswith(strip) and (cond is None or cond.search(x)):
                            a = sp_n.get((s, po, add), 0); r = (a + (n if ev else 0.3) * pre.get((po, add), 0)) / (n + 1)
                            if p * r > 0.01 and (add + x[len(strip):]) not in out: out[add + x[len(strip):]] += p * r
            if d:
                for g in f:
                    for strip, add, cf, cond, tm in SF.get(g, ()):
                        t2 = t + tm
                        if closure.get((po, t2), 0) * n * me > 0.01 * pos_n[po] and x.endswith(strip) and (cond is None or cond.search(x)):
                            todo.append(((x[:-len(strip)] if strip else x) + add, t2, cf, d - 1))
    return out
def right(ws): return [w for w in ws if mkdic.H.spell(w)]
if __name__ == '__main__':
    seen = pickle.load(open(S + '/seen-hu.pk', 'rb')); L = [(w, uses(a, b), k) for w, (a, b, k) in seen.items() if '-' not in w]
    ctx = mp.get_context('fork')
    st, sig, sp_n, pre, pos_n = (collections.Counter() for _ in range(5))
    with ctx.Pool(10, init) as p:
        for R in p.imap_unordered(analyse, [L[i::200] for i in range(200)]):
            for (s, po, pr, t), n in R:
                st[s, po] += n; sig[po, t] += n; pos_n[po] += n
                if pr: sp_n[s, po, pr] += n; pre[po, pr] += n
    for k in pre: pre[k] /= pos_n[k[0]]
    P6 = {'SG_1': .35, 'SG_2': .35, 'SG_3': .1, 'PL_1': .15, 'PL_2': .06, 'PL_3': .1}     # (the ending in the other persons)
    for (po, t), n in list(sig.items()):
        for i, x in enumerate(t):
            if x[-4:] in P6 and n >= 8:
                for y, q in P6.items():
                    k = po, t[:i] + (x[:-4] + y,) + t[i + 1:]; sig[k] = max(sig[k], n * q)
                break
        if n >= 8 and t and t[-1].endswith('_DEF_SG_1'): k = po, t[:-1] + (t[-1][:-8] + 'SG_1_OBJ_2',); sig[k] = max(sig[k], n * .3)   # (szeretlek)
    sig = {k: n for k, n in sig.items() if n >= (8 if k[0] in ('noun', 'vrb', 'adj') else 1)}
    closure = {}                                               # (the likeliest ending that starts so)
    for (po, t), n in sig.items():
        for i in range(len(t) + 1): closure[po, t[:i]] = max(closure.get((po, t[:i]), 0), n)
    print('words', len(st), 'endings', len(sig), 'prefixes', len(pre), flush=True)
    G = (expand_hu.load(), (st, sig, pre, sp_n, pos_n, closure)); O = collections.Counter()
    with ctx.Pool(10, init) as p:
        for c in p.imap_unordered(gen, range(400)):
            for w, x in c.items(): O[w] += x
        print('made', len(O), flush=True)
        T = O.most_common(KEEP); D = dict(T); ws = list(D); ok = {w for r in p.imap_unordered(right, [ws[i::200] for i in range(200)]) for w in r}
    T = [(w, x) for w, x in T if w in ok]; pickle.dump(T, open(S + '/gen-hu.pk', 'wb'))
    print('right', len(T), 'of', len(D), ' not seen in the texts', sum(w.lower() not in seen for w, _ in T))
    for i in (10, 1000, 100000, 300000, 600000, 900000):
        if i < len(T): print(i, T[i:i + 8])
