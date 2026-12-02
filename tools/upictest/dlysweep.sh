#!/bin/sh
# a DLY0 ertekek vegigprobalasa : fordit, feltolt, pixelre osszeveti a valos kepet a vartal
cd "$(dirname "$0")"
S=/private/tmp/claude-501/-Users-norbert-Projects-plume64/eb747d47-711e-4c47-882b-442ef5f400df/scratchpad
for d in "$@"; do
  ca65 -g -D DLY0=$d -o dl.o ucore.s 2>/dev/null && ld65 -C ucore.cfg -o dl.prg dl.o font_u.o 2>/dev/null
  echo "DLY0=$d : $($S/emu/bin/python compare.py dl.prg 2>&1 | head -1)"
done
