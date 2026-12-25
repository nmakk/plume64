#!/bin/sh
# PlumE 26e-U build : upic.prg (+ labels, map)
set -e
cd "$(dirname "$0")"
python3 mkfont.py ../../build/font-small.bin fsmall.bin fsmallw.bin >/dev/null
python3 mkfont.py ../../build/font-normal.bin fnormal.bin fnormalw.bin >/dev/null
case "$UOPT" in *CRT*) python3 mkdoc.py empty ;; *) python3 mkdoc.py ;; esac >/dev/null
# the build id in the About box : fixno (the CRT's fixNN, bumped by hand for each delivered build), the git commit, + if
# the tree differs from it
ID="fix$(cat fixno) $(git rev-parse --short HEAD 2>/dev/null || echo ?)"
git diff --quiet HEAD 2>/dev/null || ID="$ID+"
echo ".define BUILD_ID \"$ID\"" > buildid.inc
ca65 -g $UOPT -o upic.o upic.s
CFG=upic-crt.cfg                        # 26f-U : the overlays into upic.ovl (4 KB each), not the STASH : the CRT copies
                                        # them from the cartridge, the emulator puts them into the REU
python3 - <<'PY'
import re
s = open('upic.cfg').read()
s = re.sub(r'(OV_\w+:\s*load = )STASH(, run = OVR(\d+))', lambda m: m.group(1) + 'OVF' + m.group(3) + m.group(2), s)
mem = ''.join('    OVF%d:   start = $C000, size = $1000, file = "upic.ovl", fill = yes;\n' % i for i in range(17))
s = s.replace('MEMORY {\n', 'MEMORY {\n' + mem, 1)
open('upic-crt.cfg', 'w').write(s)
PY
ld65 -C $CFG -m upic.map -Ln upic.lbl -o upic.prg upic.o
grep -E "^(CODE|CODEB|CODED|CODEF|FRAG1|TIMING|OV_[A-Z]+|INIT|BSS|ZEROPAGE|ZP2) " upic.map
