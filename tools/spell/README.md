# The word lists of the spell checker (Hungarian, English)

- `valid.py`: the word forms of a frequency list that Hunspell hu_HU accepts (`ok.pk`)
- `mkdic.py OUT 3`: those used 3 times or more, names and places, stems, endings -> `plume-hu.dic` (1,114,112 bytes)
- `measure.py FILE`: false alarms and errors found, against Hunspell
- `splib.py`: the format and the rules, the reference of `tools/upic/spell.s` (`tools/upic/spelltest.py` compares them)
- `mkinc.py`: the tables of `spell.s` (`tools/upic/spell.inc`)
- `valid_en.py`, `mkdic_en.py OUT 1`: the English list (`plume-en.dic`, 458,752 bytes = 7 x 64 KB): every form of the frequency
  list that Hunspell en_US or en_GB accepts, and the base words of both dictionaries ; split at apostrophes and hyphens as the
  checker splits (*don't* -> *don*, *t*) ; no stems or endings. Run them in `build/spell` with its venv (pyhunspell).
  Measured: 0.15 % of the manual's words marked, 94 % of one-letter typos found.

The sources are not in the repository (they go into `build/spell`):
- Hunspell hu_HU (Magyar Ispell, Németh László and Godó Ferenc), MPL 2.0 or LGPL 3+
- Hunspell en_US (SCOWL, Kevin Atkinson, BSD-style) and en_GB (Marco A. G. Pinto, LGPL), from github.com/LibreOffice/dictionaries
- FrequencyWords `en/en_full.txt` for English
- FrequencyWords (hermitdave, from OpenSubtitles), content CC BY-SA 4.0: the word list made from it needs the attribution
  and the same licence when it is published.
