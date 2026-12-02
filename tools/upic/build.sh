#!/bin/sh
# PlumE 26e-U build : upic.prg (+ labels, map)
set -e
cd "$(dirname "$0")"
python3 mkfont.py ../../build/font-small.bin ufont.bin >/dev/null
python3 mkdoc.py >/dev/null
ca65 -g $UOPT -o upic.o upic.s
ld65 -C upic.cfg -m upic.map -Ln upic.lbl -o upic.prg upic.o
grep -E "^(CODE|CODEB|TIMING|OV_ED|OV_UI|INIT|BSS|ZEROPAGE|ZP2) " upic.map
