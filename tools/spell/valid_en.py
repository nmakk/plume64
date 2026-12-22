"""valid_en.py : the English word forms of a frequency list (freq/en_full.txt, FrequencyWords) that Hunspell en_US or en_GB
accepts -> ok-en.pk : (word, uses, 1 right in lower case / 2 only capitalised). Run in build/spell (its venv has hunspell)."""
import hunspell, multiprocessing as mp, time, pickle, os
H = None
def init():
    global H
    d = os.path.abspath('dict')
    H = [hunspell.Hunspell('en_US', hunspell_data_dir=d), hunspell.Hunspell('en_GB', hunspell_data_dir=d)]
def ok(w): return any(h.spell(w) for h in H)
def chk(ws): return [1 if ok(w) else 2 if ok(w[:1].upper() + w[1:]) else 0 for w in ws]
L = set("abcdefghijklmnopqrstuvwxyz-'")
if __name__ == '__main__':
    t = time.time(); F = []
    for l in open('freq/en_full.txt', encoding='utf8'):
        w, n = l.rsplit(' ', 1)
        if 1 <= len(w) <= 40 and set(w) <= L and w[0] not in "-'" and w[-1] != '-': F.append((w, int(n)))
    print('letters only', len(F)); ch = [[w for w, n in F[i:i + 5000]] for i in range(0, len(F), 5000)]
    with mp.Pool(max(2, mp.cpu_count() - 2), init) as p: R = [x for c in p.imap(chk, ch) for x in c]
    res = [(w, n, r) for (w, n), r in zip(F, R) if r]
    pickle.dump(res, open('ok-en.pk', 'wb'))
    print('right', len(res), 'names', sum(r == 2 for *_, r in res), 'seconds', round(time.time() - t))
    for m in (1, 2, 3, 5, 10): print('seen >=', m, sum(n >= m for _, n, _ in res))
