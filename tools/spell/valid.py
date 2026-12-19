import hunspell, multiprocessing as mp, re, time, pickle, os
H = None
def init():
    global H; H = hunspell.Hunspell('hu_HU', hunspell_data_dir=os.path.abspath('dict'))
def chk(ws): # 1 : right in lower case, 2 : only capitalised, 0 : wrong
    return [1 if H.spell(w) else 2 if H.spell(w[:1].upper() + w[1:]) else 0 for w in ws]
def chk_exact(ws): return [bool(H.spell(w)) for w in ws]
L = set('abcdefghijklmnopqrstuvwxyzáéíóöőúüű-')
if __name__ == '__main__':
    t = time.time(); F = []
    for l in open('freq/hu_full.txt', encoding='utf8'):
        w, n = l.rsplit(' ', 1)
        if 1 <= len(w) <= 40 and set(w) <= L and w[0] != '-' and w[-1] != '-': F.append((w, int(n)))
    print('letters only', len(F)); ch = [[w for w, n in F[i:i + 5000]] for i in range(0, len(F), 5000)]
    with mp.Pool(max(2, mp.cpu_count() - 2), init) as p: R = [x for c in p.imap(chk, ch) for x in c]
    ok = [(w, n, r) for (w, n), r in zip(F, R) if r]
    pickle.dump(ok, open('ok.pk', 'wb'))
    print('right', len(ok), 'names', sum(r == 2 for *_, r in ok), 'seconds', round(time.time() - t))
    for m in (1, 2, 3, 5, 10): print('seen >=', m, sum(n >= m for _, n, _ in ok))
