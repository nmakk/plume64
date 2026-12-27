# The word lists of the spell checker (Hungarian, English)

Free sources only, so the cartridge can go into any package (the iOS app too). Run in `build/spell` with its venv (pyhunspell).

Hungarian, `plume-hu.dic` (1,114,112 bytes = 17 x 64 KB), in this order:

- `count_hu.py`: the word forms of the free texts that Hunspell hu_HU accepts -> `seen-hu.pk`
- `gen_hu.py`: likely forms the texts do not have, by the dictionary's own rules (`expand_hu.py`) -> `gen-hu.pk`
- `para_hu.py`: the stems and the classes of endings they take -> `para-hu.pk` (about 90 s)
- `mkdic.py OUT`: these, the names and places, the first parts of compounds -> the file (about 15 s)

The file: a Bloom filter (14 banks: whole words, the endings of each class) and a table of 67,000 stems (3 banks: a stem -> its class). A
word is right if it is in the filter, or if it is a stem and an ending of the stem's class, or a compound of a known first part and such a
word. `splib.py` is the format and the rules, the reference of `tools/upic/spell.s` (`tools/upic/spelltest.py` compares them); `mkinc.py`
makes `tools/upic/spell.inc`. **The file and the program belong together**: a list made before fix85 does not work with it.

English, `plume-en.dic` (458,752 bytes = 7 x 64 KB): `mkdic_en.py OUT`: SCOWL up to size 70, American and British; whole words only, split
at apostrophes and hyphens as the checker splits (*don't* -> *don*, *t*).

`measure.py FILE` (Hungarian) and `measure_en.py FILE`: false alarms and errors found. Hungarian, right words marked: 0.27 % of everyday
sentences, 0.37 % of encyclopedia text; found: 96 % of one-letter typos, 95 % of wrong accents (fix84: 0.45, 1.59, 96, 93 %).
English: 1.7 % of the manual's and SCOWL's README's words marked (mostly names), 95 % of typos found.

The sources are not in the repository (they go into `build/spell`):

- `dict/hu_HU.*`: Hunspell hu_HU (Magyar Ispell, Németh László and Godó Ferenc), MPL 2.0, from github.com/LibreOffice/dictionaries
- `src-cv/`: the Hungarian sentences of Mozilla Common Voice (`wiki.hu.txt`, `sentence-collector.txt`), CC0
- `src-europarl/hu.txt`: the Hungarian side of Europarl v7 (statmt.org/europarl)
- `src-scowl/`: SCOWL 2020.12.07 (wordlist.aspell.net), its notice: `SCOWL-Copyright.txt`
- `text/`: Tatoeba and Wikipedia sentences, for `measure.py` only: nothing of them is in a list

`everyday_hu.txt`: everyday words written for PlumE (MIT); their forms are made first.
