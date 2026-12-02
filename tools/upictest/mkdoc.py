#!/usr/bin/env python3
"""A prototipus kezdo dokumentuma : doc0.bin (+ lezaro 0 bajt), doc0len.inc (DOC0LEN). PlumE belso kodok : 32-126 ASCII, 128-189 ekezetes betuk, 13 = bekezdesvege,
$C0 | szin = szinjelzo."""
ACCENTS = "àâäçéèêëîïôöùûüÀÂÇÉÈÊËÎÏÔÙÛÜœŒ«»°€æøåÆØÅáÁíÍóÓúÚőŐűŰÖ←„”“‘’–—•"
def enc(s):
    out = bytearray(); i = 0
    while i < len(s):
        c = s[i]
        if c == '{':
            j = s.index('}', i); col, txt = s[i + 1:j].split(':', 1)
            out.append(0xC0 | int(col)); out += enc(txt); out.append(0xC0); i = j + 1; continue
        if c == '\n': out.append(13)
        elif ord(c) < 128: out.append(ord(c))
        else: out.append(128 + ACCENTS.index(c))
        i += 1
    return out
text = ("Az ember tragédiája első színe: Ádám és Éva a paradicsomban {2:piros} és {6:kék} és {5:zöld} szavakkal, "
        "ugyanabban a sorban, színütközés nélkül.\n"
        "A szöveg most már szerkeszthető: gépelhetsz, törölhetsz, Entert nyomhatsz, a kurzorral mozoghatsz. "
        "Az újratördelés a gépen fut, és csak a megváltozott sorokat rajzolja újra a gyűrűs pufferbe.\n\n"
        "Árvíztűrő tükörfúrógép, őszi szél, ünnepi műsor. A második bekezdés végén üres sor van.\n"
        "Írj ide valamit!\n\n"
        "Harmadik bekezdés: a gyűrűs puffer miatt a görgetés nem mozgat adatot, csak számlálót léptet. Ez a szöveg arra való, hogy a dokumentum hosszabb legyen az ablaknál, és legyen mit görgetni.\n\n"
        "Negyedik bekezdés: sima görgetés, kurzor, egér, görgetősáv és két betűméret, mindez egyetlen képen, színütközés nélkül, a C64 Ultimate-en.\n")
b = enc(text)
assert len(b) < 1300, len(b)
open('doc0.bin', 'wb').write(bytes(b) + b'\0')
open('doc0len.inc', 'w').write('DOC0LEN = %d\n' % len(b))
print(len(b), 'bajt')
