#!/bin/sh
# a klasszikus PlumE parancs-mod (CMDMODE) epitese : build/plumecmd-en.prg (+ .1-.19 overlayek)
set -e
cd "$(dirname "$0")/../.."
mkdir -p build/en-cmd
cl65 -t c64 -C plume-reu.cfg -O -Or -Cl -DREU -DLANG_EN -DCMDMODE --asm-define CMDMODE -o build/plumecmd-en.prg -m build/plumecmd-en.map --obj-path build/en-cmd src/main.c src/gfx.s src/font.s src/reu.s 2>&1 | grep -v "Warning: '\|Warning: Par\|Warning: Result" || true
ls -l build/plumecmd-en.prg
