# The Hungarian word list of the spell checker

- `valid.py`: the word forms of a frequency list that Hunspell hu_HU accepts (`ok.pk`)
- `mkdic.py OUT 3`: those used 3 times or more, names and places, stems, endings -> `plume-hu.dic` (1,114,112 bytes)
- `measure.py FILE`: false alarms and errors found, against Hunspell
- `splib.py`: the format and the rules, the reference of `tools/upic/spell.s` (`tools/upic/spelltest.py` compares them)
- `mkinc.py`: the tables of `spell.s` (`tools/upic/spell.inc`)

The sources are not in the repository (they go into `build/spell`):
- Hunspell hu_HU (Magyar Ispell, Németh László and Godó Ferenc), MPL 2.0 or LGPL 3+
- FrequencyWords (hermitdave, from OpenSubtitles), content CC BY-SA 4.0: the word list made from it needs the attribution
  and the same licence when it is published.
