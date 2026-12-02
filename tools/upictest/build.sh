#!/bin/sh
# ucore.prg es ucore_nozp.prg epitese
set -e
cd "$(dirname "$0")"
ca65 -o font_u.o ../../src/font.s
ca65 -D V_ADDR=\$CB00 -o sd_u.o ../../src/sd.s
ld65 -C sd_u.cfg -o sd_u.bin sd_u.o
ca65 -g $UOPT -o ucore.o ucore.s
ld65 -C ucore.cfg -m ucore.map -Ln ucore.lbl -o ucore.prg ucore.o font_u.o
ca65 -g -D ZPG=0 -o ucore_nz.o ucore.s
ld65 -C ucore.cfg -o ucore_nozp.prg ucore_nz.o font_u.o
grep -E "^(CODE|INIT) " ucore.map
