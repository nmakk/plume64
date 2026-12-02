#!/bin/sh
# PlumE 26e-U build : upic.prg (+ labels, map)
set -e
cd "$(dirname "$0")"
python3 mkfont.py ../../build/font-small.bin fsmall.bin >/dev/null
python3 mkfont.py ../../build/font-normal.bin fnormal.bin >/dev/null
case "$UOPT" in *CRT*) python3 mkdoc.py empty ;; *) python3 mkdoc.py ;; esac >/dev/null
ca65 -g $UOPT -o upic.o upic.s
ld65 -C upic.cfg -m upic.map -Ln upic.lbl -o upic.prg upic.o
grep -E "^(CODE|CODEB|CODED|CODEF|FRAG1|TIMING|OV_[A-Z]+|INIT|BSS|ZEROPAGE|ZP2) " upic.map
