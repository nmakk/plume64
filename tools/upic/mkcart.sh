#!/bin/sh
# PlumE 26f-U cartridge (Magic Desk) : the Upic engine starts (banks 1-7), the classic PlumE HU (CMDMODE) is in banks 8..
# (INIT copies it into REU bank 2 ; its overlay window is $1100, 26d : $0F00), its overlays, fonts, SD module, LED and printer modules in the usual 26d banks.
# usage : mkcart.sh [extra ca65 options]  ->  ../../build/plume-upic-hu.crt
set -e
cd "$(dirname "$0")"
ROOT=../..
( cd $ROOT && make -s build/build.h build/sd.bin build/led.bin build/pr.bin build/font-small.bin build/font-normal.bin >/dev/null )
mkdir -p $ROOT/build/hu-cmd $ROOT/build/cls
rm -f $ROOT/build/plumecmd-hu.prg                 # (never a stale classic : its REU layout must match the Upic's)
( cd $ROOT && cl65 -t c64 -C plume-reu.cfg -Wl -D,__OVERLAYSIZE__=4352 -O -Or -Cl -DREU -DLANG_EN -DKBD_HU -DCMDMODE --asm-define CMDMODE \
    -g -Ln build/plumecmd-hu.lbl -o build/plumecmd-hu.prg -m build/plumecmd-hu.map --obj-path build/hu-cmd \
    src/main.c src/gfx.s src/font.s src/reu.s src/hunkey.s src/prspec.s src/prspec13.s src/pgline.s src/pgline13.s src/pgline20.s src/prpic.s src/mdfix.s >build/plumecmd-hu.log 2>&1 ) \
    || { grep -v "Warning" $ROOT/build/plumecmd-hu.log; echo "CLASSIC BUILD FAILED"; exit 1; }
( cd $ROOT && cc65 -t c64 -O -Or -Cl -DREU -DLANG_EN -DKBD_HU -DCMDMODE -o build/hu-cmd/chk.s src/main.c 2>/dev/null && python3 -I tools/upic/chkovl.py build/hu-cmd/chk.s ) \
    || { echo "CLASSIC BUILD FAILED (overlay data)"; exit 1; }
CLS=$ROOT/build/plumecmd-hu.prg
../imgtool/build.sh >/dev/null                   # 26f-U : the image tool (banks 21.., REU bank 3 $2000 ; at most 12 KB : $2000-$4FFF)
rm -f $ROOT/build/cls/cls*.bin $ROOT/build/cls/it*.bin $ROOT/build/cls/ov*.bin
python3 - <<PY
body = open("$CLS", "rb").read()[2:]
BANK = 0x2000
import os
tp = (os.path.getsize("../imgtool/it.bin") + 255) // 256
assert tp <= 48, "the image tool is over 12 KB"
open("cls.inc", "w").write("CLS_BANK0 = 8\nCLS_PAGES = %d\nTOOL_BANK0 = 21\nTOOL_PAGES = %d\nOVL_BANK0 = 23\n" % ((len(body) + 255) // 256, tp))
for k in range(0, len(body), BANK):
    open("$ROOT/build/cls/cls%d.bin" % (k // BANK), "wb").write(body[k:k + BANK])
it = open("../imgtool/it.bin", "rb").read()      # (the image tool : banks 21, 22 ; icopy goes on into the next bank)
open("$ROOT/build/cls/it0.bin", "wb").write(it[:BANK])
open("$ROOT/build/cls/it1.bin", "wb").write(it[BANK:] or b"\0")
print("classic image:", len(body), "bytes")
PY
UOPT="-D CRT $*" ./build.sh >/dev/null
PAGES=$(python3 -c "import os;print((os.path.getsize('upic.prg')-2+255)//256)")
python3 - <<PY
o = open("upic.ovl", "rb").read()                 # 26f-U : the overlays, 2 a bank, banks 23..31
assert len(o) == 17 * 4096, len(o)
for k in range(0, len(o), 0x2000):
    open("$ROOT/build/cls/ov%d.bin" % (k // 0x2000), "wb").write(o[k:k + 0x2000])
PY
[ $PAGES -le 224 ] || { echo "upic.prg too big for banks 1-7"; exit 1; }
ca65 -D PRG_PAGES=$PAGES -o $ROOT/build/crt-upic.o $ROOT/crt-md.s
ld65 -C $ROOT/crt-md.cfg -o $ROOT/build/crt-upic.bin $ROOT/build/crt-upic.o
EXTRA=""
i=0
for f in $ROOT/build/cls/cls*.bin; do EXTRA="$EXTRA $((8+i))=$f"; i=$((i+1)); done
for i in 0 1 2 3 4 5 6 7 8; do EXTRA="$EXTRA $((23+i))=$ROOT/build/cls/ov$i.bin"; done
for f in $CLS.[0-9]*; do n=${f##*.}; [ -s $f ] && EXTRA="$EXTRA $((n == 20 ? 39 : n > 10 ? n + 29 : 48 + n))=$f"; done
python3 - <<PY                                   # the four document fonts, 2 KB each (small, normal, the same with a fixed width)
with open("$ROOT/build/ufonts.bin", "wb") as f: f.write(b"".join(open(n + ".bin", "rb").read().ljust(2048, b"\0") for n in ("fsmall", "fnormal", "fsmallw", "fnormalw")))
PY
crt() { out=$1; shift; ty=$1; shift; python3 -I $ROOT/tools/mkcrt.py $ROOT/build/crt-upic.bin upic.prg $out "PLUME-E 26F-U HU" $ty \
    20=$ROOT/build/ufonts.bin 21=$ROOT/build/cls/it0.bin 22=$ROOT/build/cls/it1.bin 59=$ROOT/build/font-normal.bin 60=$ROOT/build/font-small.bin 61=$ROOT/build/sd.bin 62=$ROOT/build/led.bin 63=$ROOT/build/pr.bin $EXTRA "$@"; }
crt $ROOT/build/plume-upic-hu.crt md
DIC=$ROOT/build/spell/plume-hu.dic              # (tools/spell/mkdic.py) : the same program with the word list inside : a Megabyter, banks 64..199
if [ -f $DIC ]; then
    [ $(wc -c < $DIC) -eq 1114112 ] || { echo "plume-hu.dic : size"; exit 1; }
    DEN=$ROOT/build/spell/plume-en.dic          # (tools/spell/mkdic_en.py) : the English list, banks 200..255 ; the mark : "H", "E" (files.s sp_cart)
    if [ -f $DEN ]; then
        [ $(wc -c < $DEN) -eq 458752 ] || { echo "plume-en.dic : size"; exit 1; }
        printf PLUMEDICHE > $ROOT/build/cls/dicmark.bin
        EN="200=$DEN"
    else
        printf PLUMEDICH > $ROOT/build/cls/dicmark.bin
        EN=
    fi
    crt $ROOT/build/plume-upic-hu-dic.crt mb 32=$ROOT/build/cls/dicmark.bin 64=$DIC $EN
fi
ls -l $ROOT/build/plume-upic-hu*.crt
