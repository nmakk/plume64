"""expand_hu.py : every inflected form Hunspell's hu_HU (Magyar Ispell, MPL 2.0) can make of its own words, with its grammar tags.
No other word list is used. expand(stem line) -> (form, tags, prefixable flags) ; the affix file's suffixes, two levels deep and more."""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); DICT = os.path.join(HERE, '../../build/spell/dict')
def load(d=DICT):
    """the flags are bytes : read as latin-1, the words' letters turned back to UTF-8"""
    u = lambda s: s.encode('latin-1').decode('utf8', 'replace')
    AF, AM, S, P, special, am = [()], [''], {}, {}, {}, 0
    for l in open(os.path.join(d, 'hu_HU.aff'), encoding='latin-1', newline='\n'):
        f = l.rstrip('\n').split(' ')
        if f[0] == 'AF' and len(f) > 2: AF.append(tuple(f[1]))
        elif f[0] == 'AM' and not (len(AM) == 1 and f[1].isdigit() and len(f) == 2 and not am): AM.append(u(' '.join(f[1:])))
        elif f[0] == 'AM': am = 1                       # (the first : how many there are)
        elif f[0] in ('NEEDAFFIX', 'ONLYINCOMPOUND', 'COMPOUNDFORBIDFLAG', 'FORBIDDENWORD', 'NOSUGGEST'): special[f[0]] = f[1]
        elif f[0] in ('SFX', 'PFX') and len(f) >= 5:
            add, _, fl = f[3].partition('/')
            strip = '' if f[2] == '0' else u(f[2]); add = '' if add == '0' else u(add); c = u(f[4]).replace('-', '\\-')   # (Hunspell knows no ranges)
            m = AM[int(f[5])] if len(f) > 5 and f[5].isdigit() and int(f[5]) < len(AM) else ''
            t = tuple(x for x in m.split() if x[:3] in ('is:', 'ds:', 'ip:', 'dp:', 'sp:', 'ts:', 'po:'))
            cond = None if c == '.' else re.compile(('^' + c) if f[0] == 'PFX' else c + '$')
            (S if f[0] == 'SFX' else P).setdefault(f[1], []).append((strip, add, AF[int(fl)] if fl.isdigit() else tuple(fl), cond, t))
    W = []
    for l in open(os.path.join(d, 'hu_HU.dic'), encoding='latin-1', newline='\n'):
        f = l.rstrip('\n').split('\t'); w, _, fl = f[0].partition('/')
        m = AM[int(f[1])] if len(f) > 1 and f[1].isdigit() and int(f[1]) < len(AM) else ''
        if w and not w.isdigit(): W.append((u(w), AF[int(fl)] if fl.isdigit() else tuple(fl), m))
    return W, S, P, special
def expand(w, flags, S, special, depth=4):
    """(form, tags, flags) : the word itself (tags ()), then its suffixed forms ; those only good with a further suffix are left out"""
    bad = {special.get('NEEDAFFIX'), special.get('ONLYINCOMPOUND')}; stop = {special.get('FORBIDDENWORD')}
    if stop & set(flags): return
    todo = [(w, (), flags, depth)]
    while todo:
        x, t, fl, d = todo.pop()
        if not bad & set(fl): yield x, t, fl
        if d:
            for g in fl:
                for strip, add, cf, cond, m in S.get(g, ()):
                    if (not strip or x.endswith(strip)) and (cond is None or cond.search(x)):
                        todo.append(((x[:-len(strip)] if strip else x) + add, t + m, cf, d - 1))
