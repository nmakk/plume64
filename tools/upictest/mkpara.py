#!/usr/bin/env python3
"""A prototipus szovege : 512 bajtos bekezdes (a dokumentum ennek vegtelen ismetlese), PlumE belso kodokkal.
32-126 : ASCII ; 128-189 : ekezetes betuk (a tools/mkfont.py ACCENTS sorrendje) ; $C0 | szin : szinjelzo (0 fekete, 2 piros, 5 zold, 6 kek, 4 lila)."""
ACCENTS = "àâäçéèêëîïôöùûüÀÂÇÉÈÊËÎÏÔÙÛÜœŒ«»°€æøåÆØÅáÁíÍóÓúÚőŐűŰÖ←„”“‘’–—•"
def enc(s):
    out = bytearray()
    i = 0
    while i < len(s):
        c = s[i]
        if c == '{':                         # {2:szoveg} = szines szoveg
            j = s.index('}', i)
            col, txt = s[i + 1:j].split(':', 1)
            out.append(0xC0 | int(col)); out += enc(txt); out.append(0xC0)
            i = j + 1; continue
        if ord(c) < 128: out.append(ord(c))
        else: out.append(128 + ACCENTS.index(c))
        i += 1
    return out
text = ("Az ember tragédiája első színe: Ádám és Éva a paradicsomban {2:piros} és {6:kék} és {5:zöld} szavakkal, "
        "ugyanabban a sorban, színütközés nélkül. A sima görgetés a gyűrűs pufferben egyetlen számláló léptetése, "
        "a beúszó sort a gép a PlumE saját betűkészletéből rajzolja meg, soronként, a szabad időben. "
        "Árvíztűrő tükörfúrógép, őszi szél, ünnepi műsor. ")
b = enc(text)
assert len(b) < 512, len(b)
b += b' ' * (512 - len(b))
open('para.bin', 'wb').write(b)
print(len(b))
