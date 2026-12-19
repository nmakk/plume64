"""mkdic.py OUT [least uses] : build/spell/ok.pk (valid.py : the word forms Hunspell hu_HU accepts, with their uses) + the names and
places of hu_HU.dic with their usual endings + abbreviations -> the word list file."""
import sys, os, pickle, multiprocessing as mp
HERE = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(HERE, '../../build/spell'); sys.path[:0] = [HERE, S]
import splib
from splib import WORD, NAME, STEM, SUFF, AL
import hunspell
H = None
def init():
    global H; H = hunspell.Hunspell('hu_HU', hunspell_data_dir=os.path.join(S, 'dict'))
def chk(ws): return [w for w in ws if H.spell(w)]
OK = set(AL)
END = '''n en on ön ban ben ba be ból ből ról ről ra re t et ot at öt nak nek val vel tól től hoz hez höz nál nél ig i é ék ért a e ja je
k ok ek ök'''.split()
SUF = '''e ban ben ba be ra re on en ön n nak nek val vel ból ből ról ről tól től hoz hez höz ig ért ként nál nél a i os es ös as s t ot et öt at k ok ek ök ak
ja je jét ját jai jei m om em öm am é ék né féle szerű szor szer ször kor vá vé ával ével ának ének ában ében ából éből ára ére án én át ét ig beli béli'''.split()
ABB = '''kb stb pl ill dr id ifj özv db kg dkg dl ml cl km cm mm ft eft mft max min sz szt u tel mob fax ker em fsz jan feb febr márc ápr máj jún júl aug szept okt nov dec
kft bt zrt nyrt rt kht bp ua ún vö ld lásd pld st prof br gr hrsz ny alk bek ea ev gk kisker nagyker kv mb gb kw kwh ha hl tv www http https com hu ok oké kábé wifi covid
mail mailt mailek maileket mailben mailje mailem mailed mailre mailnek mailen mailhez mailből mailezik sci fi lépten nyomon'''.split()
if __name__ == '__main__':
    out = sys.argv[1]; least = int(sys.argv[2]) if len(sys.argv) > 2 else 2
    with open(os.path.join(S, 'ok.pk'), 'rb') as f: ok = pickle.load(f)
    words, names, stems = set(), set(), set(); dn = set()
    with open(os.path.join(S, 'dict/hu_HU.dic'), encoding='utf8', errors='replace') as f:
        for l in f:
            w = l.split('\t')[0].split('/')[0].strip()
            if w.isalpha() and set(w.lower()) <= OK:
                if w.islower():
                    words.add(w)
                    if len(w) >= 3: stems.add(w)
                elif w[1:].islower() and len(w) > 2: dn.add(w)
    for w, n, r in ok:
        if n >= least and '-' not in w and set(w) <= OK: (words if r == 1 else names).add(w)
    cand = []
    for w in dn:
        l = {'a': 'á', 'e': 'é', 'o': 'ó', 'ö': 'ő'}.get(w[-1]); d = w[-1]
        cand += [w] + [w + e for e in END] + ([w[:-1] + l + e for e in END] if l else []) + [w + d + e for e in ('al', 'el')]
    with mp.Pool(max(2, mp.cpu_count() - 4), init) as p:
        good = [w for c in p.imap(chk, [cand[i:i + 4000] for i in range(0, len(cand), 4000)]) for w in c]
    for w in good:
        w = w.lower()
        if w not in words: names.add(w)
    names -= words; words |= set(ABB)
    D = splib.Dic()
    for s, k in ((words, WORD), (names, NAME), (stems, STEM), (SUF, SUFF)):
        for w in s: D.add(w, k)
    with open(out, 'wb') as f: f.write(D.b)
    n = len(words) + len(names) + len(stems)
    print(out, 'words', len(words), 'names', len(names), 'stems', len(stems), '| %.1f bits each, filled %.2f' % (len(D.b) * 8 / n, sum(bin(x).count('1') for x in D.b) / len(D.b) / 8))
