#!/bin/sh
# PlumE 26e-U : build the cartridge, run the file test, reset the C64 Ultimate and start the CRT on it.
# usage : hwload.sh [nobuild]
set -e
cd "$(dirname "$0")"
ULT=${ULT:-192.168.0.158}
S=/private/tmp/claude-501/-Users-norbert-Projects-plume64/eb747d47-711e-4c47-882b-442ef5f400df/scratchpad
[ -x $S/pypyenv/bin/python ] && DEFPY=$S/pypyenv/bin/python || DEFPY=$S/emu/bin/python     # PyPy when there (2-3x faster)
PY=${PY:-$DEFPY}
CRT=../../build/plume-upic-hu.crt
if [ "${1:-}" != nobuild ]; then
    ./mkcart.sh >/tmp/upic-mkcart.log 2>&1 || { tail -5 /tmp/upic-mkcart.log; echo "MKCART FAILED"; exit 1; }
    tail -1 /tmp/upic-mkcart.log
    timeout 900 "$PY" filetest.py >/tmp/upic-filetest.log 2>&1 || { tail -5 /tmp/upic-filetest.log; echo "FILETEST FAILED"; exit 1; }
    tail -1 /tmp/upic-filetest.log
    timeout 900 "$PY" imgins.py >/tmp/upic-imgins.log 2>&1 || { tail -5 /tmp/upic-imgins.log; echo "IMGINS FAILED"; exit 1; }
    tail -1 /tmp/upic-imgins.log
    timeout 900 "$PY" imgsave.py >/tmp/upic-imgsave.log 2>&1 || { tail -5 /tmp/upic-imgsave.log; echo "IMGSAVE FAILED"; exit 1; }
    tail -1 /tmp/upic-imgsave.log
fi
curl -s -m 5 -X PUT "http://$ULT/v1/machine:reset" >/dev/null
sleep 3
curl -s -m 20 -X POST -H 'Content-Type: application/octet-stream' --data-binary @"$CRT" "http://$ULT/v1/runners:run_crt" | tr -d '\n '
echo
./build.sh >/dev/null                   # (the emulator tests use the demo build again)
