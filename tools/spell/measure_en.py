"""measure_en.py FILE.. : the English word list : the words of the manual and of the README it marks, one-letter typos it finds."""
import glob, os, random, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); R = os.path.join(HERE, '../..'); sys.path[:0] = [HERE]
import splib
t = ' '.join(open(f, encoding='utf8').read() for f in glob.glob(R + '/docs/manual/chapters/*.md') + glob.glob(R + '/build/spell/src-scowl/scowl-*/README'))
t = re.sub(r'<[^>]*>|`[^`]*`|\([^)]*\.(png|md|pdf)\)|https?:\S+', ' ', t); T = [w for w in re.findall(r"[A-Za-z]+", t.replace('’', "'")) if len(w) > 1 and not w.isupper()]
AL = 'abcdefghijklmnopqrstuvwxyz'
for fn in sys.argv[1:]:
    D = splib.Dic(open(fn, 'rb').read(), splib.BANKS_EN); bad = [w for w in T if not D.word(w.lower(), w[0].isupper(), False)]
    r = random.Random(3); src = sorted({w for w in T if w.islower() and len(w) > 3}); ty = []
    for _ in range(20000):
        w = r.choice(src); i = r.randrange(len(w)); k = r.randrange(3); ty.append(w[:i] + ('' if k == 0 else r.choice(AL)) + w[i + (k != 2):])
    ty = [w for w in ty if w not in src]
    print(fn, 'words', len(T), 'marked %.2f%%' % (100 * len(bad) / len(T)), sorted(set(bad))[:25], '| typos found %.1f%%' % (100 * sum(not D.word(w, False, False) for w in ty) / len(ty)))
