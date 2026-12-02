#!/bin/sh
# Egyesitett Magic Desk kazetta : az Upic-motor (ucore.prg) indul, a klasszikus PlumE (CMDMODE) a kazetta bankjaiban van
# (az INIT az REU 2. bankjaba masolja), az overlay-ek / betukeszletek / SD-modul a megszokott bankokban.
# hasznalat: mkcart.sh [ucore -D opciok]  ->  build/upic-en.crt
set -e
cd "$(dirname "$0")"
ROOT=../..
./mkcmd.sh >/dev/null
CLS=$ROOT/build/plumecmd-en.prg
mkdir -p $ROOT/build/cls
python3 - <<PY
body = open("$CLS","rb").read()[2:]
BANK = 0x2000
pages = (len(body) + 255) // 256
open("cmdimg.inc","w").write("CLS_BANK0 = 8\nCLS_PAGES = %d\n" % pages)
for k in range(0, len(body), BANK):
    open("$ROOT/build/cls/cls%d.bin" % (k // BANK), "wb").write(body[k:k + BANK])
print("klasszikus kep:", len(body), "bajt,", pages, "lap,", (len(body) + BANK - 1) // BANK, "bank")
PY
UOPT="$*" ./build.sh >/dev/null
UP=ucore.prg
PAGES=$(python3 -c "import os;print((os.path.getsize('$UP')-2+255)//256)")
ca65 -D PRG_PAGES=$PAGES -o $ROOT/build/crt-upic.o $ROOT/crt-md.s
ld65 -C $ROOT/crt-md.cfg -o $ROOT/build/crt-upic.bin $ROOT/build/crt-upic.o
EXTRA=""
i=0
for f in $ROOT/build/cls/cls*.bin; do EXTRA="$EXTRA $((8+i))=$f"; i=$((i+1)); done
for f in $CLS.[0-9]*; do n=${f##*.}; [ -s $f ] && EXTRA="$EXTRA $((n > 10 ? n + 29 : 48 + n))=$f"; done
python3 -I $ROOT/tools/mkcrt.py $ROOT/build/crt-upic.bin $UP $ROOT/build/upic-en.crt "PLUME-E UPIC" md 59=$ROOT/build/font-normal.bin 60=$ROOT/build/font-small.bin 61=$ROOT/build/sd.bin 62=$ROOT/build/led.bin 63=$ROOT/build/pr.bin $EXTRA
