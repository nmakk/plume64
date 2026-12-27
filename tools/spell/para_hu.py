"""para_hu.py : build/spell/para-hu.pk : the stems of hu_HU.dic and the endings they take by its rules, as the word list file keeps
them (splib.py : the table of stems, the classes of endings in the filter) ; how many compounds of the free texts each word starts.
Only the kinds of endings the texts use (gen_hu.py's counts, MIN). After count_hu.py ; about 90 s."""
import sys, os, pickle, collections, time, multiprocessing as mp
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
import splib, mkdic, expand_hu, gen_hu as g
OK = set(splib.AL); MIN = 60
def sigs():
    seen=pickle.load(open(mkdic.S+'/seen-hu.pk','rb')); L=[(w,g.uses(a,b),k) for w,(a,b,k) in seen.items() if '-' not in w]
    sig=collections.Counter()
    with mp.get_context('fork').Pool(10,g.init) as p:
        for R in p.imap_unordered(g.analyse,[L[i::200] for i in range(200)]):
            for (s,po,pr,t),n in R: sig[po,t]+=n
    P6={'SG_1':.35,'SG_2':.35,'SG_3':.1,'PL_1':.15,'PL_2':.06,'PL_3':.1}
    for (po,t),n in list(sig.items()):
        for i,x in enumerate(t):
            if x[-4:] in P6 and n>=8:
                for y,q in P6.items():
                    k=po,t[:i]+(x[:-4]+y,)+t[i+1:]; sig[k]=max(sig[k],n*q)
                break
        if n>=8 and t and t[-1].endswith('_DEF_SG_1'): k=po,t[:-1]+(t[-1][:-8]+'SG_1_OBJ_2',); sig[k]=max(sig[k],n*.3)
    return {k:n for k,n in sig.items() if n>=(MIN if k[0] in('noun','vrb','adj') else 1)}
def forms(k):
    out={}
    for w,fl,m in W[k::400]:
        if set(w)-OK or len(w)<2 or sp['FORBIDDENWORD'] in fl: continue
        po=next((x[3:] for x in m.split() if x[:3]=='po:'),'?'); F=set(); todo=[(w,g.tags(m.split()),fl,4)]; been=set()
        while todo:
            x,t,f,d=todo.pop()
            if (x,t,f) in been: continue
            been.add((x,t,f))
            if (x==w or (po,t) in sig) and not bad&set(f): F.add(x)
            if d:
                for a in f:
                    for strip,add,cf,cond,tm in SF.get(a,()):
                        if (po,t+tm) in clo and x.endswith(strip) and (cond is None or cond.search(x)): todo.append(((x[:-len(strip)] if strip else x)+add,t+tm,cf,d-1))
        if F: out.setdefault(w,set()).update(F)
    return out
def miss_first(ws):                                     # the compounds of the texts : (first part) of each stem + form
    C = []
    for w in ws:
        if len(w) < 6 or D.infl(w) or not mkdic.H.spell(w): continue
        C += [w[:i] for i in range(2, len(w) - 3) if w[:i] in B and (w[i:] in bare or D.infl(w[i:]))]
    return C
def ends(k):
    out = []
    for x in sets[k]:
        if x: out += splib.bits(splib.ending_of(k, x), splib.FILT)
    return out
if __name__ == '__main__':
    t0 = time.time(); ctx = mp.get_context('fork'); N = max(2, mp.cpu_count() - 4); say = lambda *a: print('%5.1f' % (time.time() - t0), *a, flush=True)
    W, SF, P, sp = expand_hu.load(); bad = {sp['NEEDAFFIX'], sp['ONLYINCOMPOUND']}
    SF = {a: [(b, c, d, e, g.tags(h)) for b, c, d, e, h in r if g.tags(h) and '-' not in c] for a, r in SF.items()}
    sig = sigs(); clo = {(po, t[:i]) for po, t in sig for i in range(len(t) + 1)}; say('kinds of endings', len(sig))
    A = collections.defaultdict(set)
    with ctx.Pool(N) as p:
        for o in p.imap_unordered(forms, range(400)):
            for w, F in o.items(): A[w] |= F
    say('words', len(A), 'forms', sum(map(len, A.values())))
    ids, sets, parts = {}, [], collections.defaultdict(set)
    def put(s, tails):                                  # stem : the part all the forms share ; 2 letters or more
        p = os.path.commonprefix([min(tails), max(tails)]); s += p; t = frozenset(x[len(p):] for x in tails) if p else frozenset(tails)
        if len(s) < 2:
            d = collections.defaultdict(set)
            for x in t:
                if x: d[x[0]].add(x[1:])
            for c, y in d.items(): put(s + c, y)
            return
        if t not in ids: ids[t] = len(sets); sets.append(t)
        parts[s].add(ids[t])
    for w in sorted(A): put('', A[w])
    one = {}
    for s, l in parts.items():                          # (two words with one stem : both's endings)
        t = sets[min(l)] if len(l) == 1 else frozenset().union(*(sets[i] for i in l))
        if t not in ids: ids[t] = len(sets); sets.append(t)
        one[s] = ids[t]
    C = collections.Counter(one.values()); top = sorted(C, key=lambda i: (-C[i], i))[:splib.NCL - 1]; cl = {k: n for n, k in enumerate(top)}
    inv = sorted(top, key=lambda i: (-len(sets[i]), i))
    for i in C:                                         # a rare class : the largest one inside it
        if i not in cl: cl[i] = next((cl[k] for k in inv if sets[k] <= sets[i] and k in top), None)
    stem = {s: cl[i] for s, i in one.items() if cl[i] is not None}; sets = [sets[k] for k in top]
    say('stems', len(stem), 'classes', len(C), '->', len(sets), 'endings', sum(map(len, sets)))
    D = splib.Dic(); D.table(stem)
    with ctx.Pool(N) as p:
        for e in p.imap_unordered(ends, range(len(sets)), 8):
            for a, m in e: D.b[a] |= m
    bare = {w for w, k in stem.items() if '' in sets[k]}
    with open(mkdic.S + '/dict/hu_HU.dic', encoding='utf8', errors='replace') as f: B = {l.split('\t')[0].split('/')[0].strip() for l in f}
    B = {w for w in B if w.islower() and len(w) > 1}
    with open(mkdic.S + '/seen-hu.pk', 'rb') as f: X = sorted(w for w, (a, b, r) in pickle.load(f).items() if r == 1 and set(w) <= OK)
    with ctx.Pool(N, mkdic.init) as p: first = collections.Counter(s for r in p.imap_unordered(miss_first, [X[i::300] for i in range(300)]) for s in r)
    with open(mkdic.S + '/para-hu.pk', 'wb') as f: pickle.dump((bytes(D.b), bare, first), f)
    say('first parts of compounds', len(first), first.most_common(12))
