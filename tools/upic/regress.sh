#!/bin/sh
# PlumE 26e-U : the whole emulator test suite in parallel, one summary line per test.
# usage : regress.sh [quick]      (quick : without the long REU tests)
# needs a venv with py65 : PY=... or the default below
set -u
cd "$(dirname "$0")"
DEFPY=../../build/pypyenv/bin/python      # pypy3.11 -m venv build/pypyenv ; pip install py65 numpy pillow
PY=${PY:-$DEFPY}
OUT=${TMPDIR:-/tmp}/upic-regress
rm -rf "$OUT"; mkdir -p "$OUT"
./build.sh >/dev/null 2>"$OUT/build.err" || { cat "$OUT/build.err"; echo "BUILD FAILED"; exit 1; }
run() { n=$1; shift; ( timeout 4000 "$PY" "$@" >"$OUT/$n.txt" 2>&1; echo "exit $?" >>"$OUT/$n.txt" ) & }
run edtest edtest.py
run slidetest slidetest.py
for i in 0 1 2 3 4 5 6 7; do run menu$i menutest.py $i; done
for i in 1 2 3 4; do run menusel$i menutest.py $i sel; done
run align3k aligntest.py 3000
run index ixtest.py 12000
run pages pgcount.py 60000
run pageslong pgcount.py 60000 long
run autosave autosave.py
run undo undotest.py
run imgscroll imgscroll.py
run imgrel1 imgrelfuzz.py 1 60
run imgrel2 imgrelfuzz.py 2 60
run imgrel3 imgrelfuzz.py 3 60
run imgrel4 imgrelfuzz.py 4 60
run tblview tblview.py /tmp/tblview.png
run tblstat tblstat.py
run coltype coltype.py
run altype altype.py
run tbledit tbledit.py
run tbltwo tbltwo.py
run ctrltab ctrltab.py
run tblins1 tblins.py 1 30
run tblins3 tblins.py 3 20
run tblins4 tblins.py 3 120
run tblbold tblbold.py
run tblfont tblfont.py
run tblsel  tblsel.py
run tblload tblload.py
run tblwin tblwin.py
run tblring tblring.py
run tbldoc tbldoc.py
run tblcalc tblcalc.py
run tblfunc tblfunc.py
run tblfunc2 tblfunc.py 2
run rtfread rtfread.py
run spell spelltest.py
run spellload spellload.py
run spellown spellown.py
run spellcfg spellcfg.py
run prefscfg prefscfg.py
run spellwave spellwave.py
[ -f ../../build/spell/plume-en.dic ] && run spellen spellwave.py en 1 ../../build/spell/plume-en.dic $OUT/spellen.png spellen.txt   # (the English list, a text)
run spellwave2 spellwave.py 2
run scroll1 spellwave.py long 1
run scroll2 spellwave.py long 2
run scroll3 spellwave.py long 3
run tblauto tblauto.py
run tblleave tblleave.py
run tblfuzz1 tblfuzz.py 1 60
run tblfuzz2 tblfuzz.py 2 60
run tblbig tblbig.py
run sbpage sbpage.py
run sbknob sbknob.py
run imgedit imgview.py /tmp/imgview.png --edit
run imgdown imgview.py /tmp/imgdown.png --down
run svtest ../imgtool/svtest.py
run ittest ../imgtool/ittest.py
run glide glidetest.py
run click clicktest.py
run fixed fixedtest.py
run ptr ptrtest.py
run sbclick sbclick.py 400 30
run undofar undofar.py
run keys keystest.py
run ptrmenu ptrmenu.py 1 12
run vmode vmodetest.py
run switch switchtest.py
run keyroll keyroll.py
run curtype curtype.py
run keyhold keyhold.py
run page0t pagetest.py 0 1
run page1s pagetest.py 1 0
run page2t pagetest.py 2 1
run page3s pagetest.py 3 0
run pagescr pagetest.py 0 0 scr
run smooth smoothtest.py
run smoothtbl smoothtest.py table
run smoothimg smoothtest.py image
run longpara1 longpara.py 1
run longpara2 longpara.py 2
run longpara3 longpara.py 3
run longpara4 longpara.py 4
run longbig1 longpara.py 1 big
run longbig2 longpara.py 2 big
run longbig3 longpara.py 3 big
run wheel wheeltest.py
run paste30k pastetest.py 30000
if [ "${1:-}" != quick ]; then
    run bdel30k bdeltest.py 30000
    run bdel300k bdeltest.py 300000
    run align30k aligntest.py 30000
    run undo60k undotest.py 60000
    run paste300k pastetest.py 300000
fi
wait
bad=0
for f in "$OUT"/*.txt; do
    n=$(basename "$f" .txt)
    if grep -q "failures: 0" "$f" && grep -q "exit 0" "$f"; then r=ok; else r=FAIL; bad=$((bad + 1)); fi
    printf '%-10s %s %s\n' "$n" "$r" "$(grep -E 'FAIL|Error|Traceback' "$f" | head -1)"
done
echo "failed: $bad   (logs in $OUT)"
[ $bad -eq 0 ]
