"""mkdic.py OUT [words] : the Hungarian word list file, from free sources only : the stems and endings of hu_HU.dic (para-hu.pk :
para_hu.py), and as whole words what these do not give : the forms of the free texts that Hunspell hu_HU accepts (seen-hu.pk :
count_hu.py), the likeliest forms made by its rules (gen-hu.pk : gen_hu.py ; [words] of them), its names and places with their usual
endings, abbreviations."""
import sys, os, pickle, multiprocessing as mp
HERE = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(HERE, '../../build/spell'); sys.path[:0] = [HERE, S]
import splib
from splib import WORD, NAME, STEM, SUFF, AL
import hunspell
H = None
def init():
    global H; H = hunspell.Hunspell('hu_HU', hunspell_data_dir=os.path.join(S, 'dict'))
def chk(ws): return [w for w in ws if H.spell(w)]
OK = set(AL); WORDS, FIRST = 20000, 1        # FIRST : a compound's first part, seen so many times (3 times that if short)
PRE2 = 'el ki be le át rá'.split()       # (the short verb prefixes : the first part of a compound too)
END = '''n en on ön ban ben ba be ból ből ról ről ra re t et ot at öt nak nek val vel tól től hoz hez höz nál nél ig i é ék ért a e ja je
k ok ek ök'''.split()
FEW = 'n en on ön ban ben ba be ra re t et ot nak nek val vel i'.split()
SUF = '''e ban ben ba be ra re on en ön n nak nek val vel ból ből ról ről tól től hoz hez höz ig ért ként nál nél a i os es ös as s t ot et öt at k ok ek ök ak
ja je jét ját jai jei m om em öm am é ék né féle szerű szor szer ször kor vá vé ával ével ának ének ában ében ából éből ára ére án én át ét ig beli béli'''.split()
ABB = '''kb stb pl ill dr id ifj özv db kg dkg dl ml cl km cm mm ft eft mft max min sz szt u tel mob fax ker em fsz jan feb febr márc ápr máj jún júl aug szept okt nov dec
kft bt zrt nyrt rt kht bp ua ún vö ld lásd pld st prof br gr hrsz ny alk bek ea ev gk kisker nagyker kv mb gb kw kwh ha hl tv www http https com hu ok oké kábé wifi covid
mail mailt mailek maileket mailben mailje mailem mailed mailre mailnek mailen mailhez mailből mailezik sci fi lépten nyomon'''.split()
def miss(ws): return [w for w in ws if not D.word(w, False, False)]
if __name__ == '__main__':
    out = sys.argv[1]; made = int(sys.argv[2]) if len(sys.argv) > 2 else WORDS; ctx = mp.get_context('fork'); N = max(2, mp.cpu_count() - 4)
    def load(n):
        with open(os.path.join(S, n), 'rb') as f: return pickle.load(f)
    seen, gen, (b, bare, first) = load('seen-hu.pk'), load('gen-hu.pk'), load('para-hu.pk'); D = splib.Dic(b)
    words, names, stems, dn = set(ABB), set(), set(), set()
    with open(os.path.join(S, 'dict/hu_HU.dic'), encoding='utf8', errors='replace') as f:
        for l in f:
            w = l.split('\t')[0].split('/')[0].strip()
            if w.isalpha() and set(w.lower()) <= OK:
                if w.islower():
                    words.add(w)
                    if len(w) > 2 and first[w] >= (FIRST if len(w) > 3 else 3 * FIRST): stems.add(w)
                elif w[1:].islower() and len(w) > 2: dn.add(w)
    for w, (a, b, r) in seen.items():
        if '-' not in w and set(w) <= OK: (words if r == 1 else names).add(w)
    cand = []
    for w in dn:
        l = {'a': 'á', 'e': 'é', 'o': 'ó', 'ö': 'ő'}.get(w[-1]); d = w[-1]
        E = END if w.lower() in seen else FEW          # (a name the texts never use : its commonest endings)
        cand += [w] + [w + e for e in E] + ([w[:-1] + l + e for e in E] if l else []) + [w + d + e for e in ('al', 'el')]
    with ctx.Pool(N, init) as p: names |= {w.lower() for c in p.imap(chk, [cand[i:i + 4000] for i in range(0, len(cand), 4000)]) for w in c}
    stems |= set(PRE2) | {'leg', 'fel', 'meg'}
    for s, k in ((bare, WORD), (stems, STEM), (SUF, SUFF)):
        for w in s: D.add(w, k)
    def add(ws):                                                # those the file does not give yet
        with ctx.Pool(N) as p: m = [w for r in p.imap_unordered(miss, [ws[i::200] for i in range(200)]) for w in r]
        for w in m: D.add(w, WORD)
        return len(m)
    words = sorted(words); print('words', len(words), ', not from a stem', add(words))
    G = [w for w, x in gen if w == w.lower() and set(w) <= OK]; n = k = 0
    while n < made and k < len(G): n += add(G[k:k + 200000]); k += 200000           # (the likeliest first)
    names -= set(words); names = {w for w in names if not D.has(w, WORD)}
    for w in names: D.add(w, NAME)
    again = 1
    while again: again = add(words); print('put in after all', again)               # (a word that looks like a name in the filter)
    with open(out, 'wb') as f: f.write(D.b)
    print(out, 'made forms', n, 'names', len(names), 'first parts', len(stems), '| filled %.2f' % (sum(bin(x).count('1') for x in D.b[:splib.FILT << 16]) / 8 / (splib.FILT << 16)))
