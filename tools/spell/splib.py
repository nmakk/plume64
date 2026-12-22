"""splib.py : the word lists (Hungarian ; English : Dic(banks=BANKS_EN), only a-z, no compounds in it) of PlumE's spell checker : the hash, the file, the rules (the reference of tools/upic/spell.s).
The file : 17 x 64 KB (REU : the unused part of the image store, banks + $0E..$1E), a Bloom filter in pages : a word's 6 bits are all in one 256-byte page (one REU page a word).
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
BANKS_EN = 7                                            # (the English list : 7 x 64 KB, the cartridge's banks 200..255)
class Dic:
    def __init__(self, data=None, banks=BANKS): self.nb = banks; self.b = bytearray(data or bytes(banks << 16))
    def add(self, w, key):
        for a, m in bits(key_of(w, key), self.nb): self.b[a] |= m
    def hit(self, h): return all(self.b[a] & m for a, m in bits(h, self.nb))
    def has(self, w, key): return self.hit(key_of(w, key))
    def word(self, w, cap, after):                      # one part (lower case) : right ?
        if len(w) < 2 or self.has(w, WORD): return True
        if self.has(w, NAME): return cap                # (a name in small letters : wrong, not a compound)
        if after and self.has(w, SUFF): return True
        h = start(STEM)
        for i, c in enumerate(w):                       # a compound : a stem of 3 letters or more + a word of 4 or more
            if i >= 3 and len(w) - i >= 4 and self.hit(h) and self.has(w[i:], WORD): return True
            h = step(h, CODE[c])
        return False
    def token(self, t, first):                          # a whole token (letters and hyphens) : right ?
        ps = [p for p in t.split('-')]
        for k, p in enumerate(ps):
            if len(p) > 1 and p.isupper(): continue
            if not self.word(p.lower(), p[:1].isupper(), k > 0): return t[0].isupper() and not first
        return True
