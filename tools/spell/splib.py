"""splib.py : the word lists (Hungarian ; English : Dic(banks=BANKS_EN), only a-z, no compounds in it) of PlumE's spell checker : the hash, the file, the rules (the reference of tools/upic/spell.s).
The file : 17 x 64 KB (REU : the unused part of the image store, banks + $0E..$1E), a Bloom filter in pages (and a table of stems, below) : a word's 6 bits are all in one 256-byte page (one REU page a word).
A word = the codes of its letters (1..26 a-z, 27..35 the accented ones), hashed after a key : what it is good for."""
import random
AL = 'abcdefghijklmnopqrstuvwxyzáéíóöőúüű'
CODE = {c: i + 1 for i, c in enumerate(AL)}
WORD, NAME, STEM, SUFF = 0x40, 0x41, 0x42, 0x43         # a word ; only with a capital ; the first part of a compound ; after a hyphen
BANKS, K = 17, 6
_r = random.Random(6502); T = list(range(256)); _r.shuffle(T)
SEED = (0x00, 0x35, 0x6A, 0x9F, 0xD4)
def start(key): return [T[s ^ key] for s in SEED]
def step(h, c): return [T[x ^ c] for x in h]
def bits(h, banks=BANKS):                               # -> (byte address, mask) x K
    page = (h[1] * banks >> 8) << 16 | h[0] << 8
    x, y, m = h[2], h[3] | 1, h[4]                      # the byte : x + i y ; the bit : 3 bits of m, turned a bit a probe
    for i in range(K):
        yield page | x, 1 << (m & 7)
        x = (x + y) & 255; m = ((m >> 1) | (m << 7)) & 255
def key_of(w, key):
    h = start(key)
    for c in w: h = step(h, CODE[c])
    return h
BANKS_EN = 7                                            # (the English list : 7 x 64 KB, the cartridge's banks 200..255 : a filter only)
# The Hungarian file : the filter is its first 14 banks, the last 3 the stems' table (98304 cells of 2 bytes, low first) : a stem's
# three cells (one a bank) together (EOR) are its class 0..NCL-1 (1024 : below 4 pages) ; the filter has the endings of each class (key : INFL + the class).
# An empty cell is random : a word not in the table looks like a stem once in 64 times, and then its ending has to be there too.
FILT, NCL = 14, 1024
STEMK, INFL = 0x48, 0x44                                # keys : the table ; the endings (+ the class's high byte)
def cells(h): return ((h[0] | h[1] << 8) >> 1, 32768 + ((h[2] | h[3] << 8) >> 1), 65536 + ((h[4] | (h[0] ^ h[2]) << 8) >> 1))
def ending(c): return step(start(INFL + (c >> 8)), c & 255)
def ending_of(c, x):
    h = ending(c)
    for y in x: h = step(h, CODE[y])
    return h
class Dic:
    def __init__(self, data=None, banks=BANKS):
        self.b = bytearray(data or bytes(banks << 16)); self.hu = banks == BANKS; self.nb = FILT if self.hu else banks
        self.t = memoryview(self.b)[FILT << 16:].cast('H') if self.hu else None         # (a little-endian machine)
    def add(self, w, key):
        for a, m in bits(key_of(w, key), self.nb): self.b[a] |= m
    def hit(self, h): return all(self.b[a] & m for a, m in bits(h, self.nb))
    def has(self, w, key): return self.hit(key_of(w, key))
    def table(self, stems):                             # {stem : class} -> the table (peeling : a cell only one stem still uses, last first)
        K = list(stems); sl = [cells(key_of(k, STEMK)) for k in K]; cnt = [0] * 98304; xr = [0] * 98304
        for i, a in enumerate(sl):
            for x in a: cnt[x] += 1; xr[x] ^= i
        q = [x for x in range(98304) if cnt[x] == 1]; order = []
        while q:
            x = q.pop()
            if cnt[x] != 1: continue
            i = xr[x]; order.append((i, x))
            for y in sl[i]:
                cnt[y] -= 1; xr[y] ^= i
                if cnt[y] == 1: q.append(y)
        assert len(order) == len(K), 'the table is too full'
        r = random.Random(6502); t = self.t
        for x in range(98304): t[x] = r.randrange(65536)
        for i, x in reversed(order):
            a, b, c = sl[i]; t[x] = 0; t[x] = t[a] ^ t[b] ^ t[c] ^ stems[K[i]]
    def infl(self, w):                                  # a stem + an ending of its class (1 letter or more : the bare word is a WORD) ?
        if not self.hu: return False
        h = start(STEMK)
        for j in range(1, len(w)):
            h = step(h, CODE[w[j - 1]]); a, b, c = cells(h); v = self.t[a] ^ self.t[b] ^ self.t[c]
            if v < NCL:
                e = ending(v)
                for x in w[j:]: e = step(e, CODE[x])
                if self.hit(e): return True
        return False
    def word(self, w, cap, after):                      # one part (lower case) : right ?
        if len(w) < 2 or self.has(w, WORD) or self.infl(w): return True
        if self.has(w, NAME): return cap                # (a name in small letters : wrong, not a compound)
        if after and self.has(w, SUFF): return True
        h = start(STEM)
        for i, c in enumerate(w):                       # a compound : a stem of 2 letters (el, ki .. : mkdic.py) or more + a word of 4 or more
            if i >= 2 and len(w) - i >= 4 and self.hit(h) and (self.has(w[i:], WORD) or self.infl(w[i:])): return True
            h = step(h, CODE[c])
        return False
    def token(self, t, first):                          # a whole token (letters and hyphens) : right ?
        ps = [p for p in t.split('-')]
        for k, p in enumerate(ps):
            if len(p) > 1 and p.isupper(): continue
            if not self.word(p.lower(), p[:1].isupper(), k > 0): return t[0].isupper() and not first
        return True
