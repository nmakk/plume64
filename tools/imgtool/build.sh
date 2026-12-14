#!/bin/sh
# PlumE 26f-U image tool : it.bin (runs at $2000, the Upic copies it into REU bank 3 $2000.. and swaps it in) + it.lbl
set -e
cd "$(dirname "$0")"
ca65 -g -o it.o it.s
ld65 -C it.cfg -o it.bin -Ln it.lbl it.o
ls -l it.bin | awk '{print "it.bin", $5, "bytes"}'
