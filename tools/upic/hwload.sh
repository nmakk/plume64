#!/bin/sh
# PlumE 26e-U : build the cartridge, run the file test, reset the C64 Ultimate and start the CRT on it.
# usage : hwload.sh [nobuild]
set -e
cd "$(dirname "$0")"
ULT=${ULT:-192.168.0.158}
PY=${PY:-/private/tmp/claude-501/-Users-norbert-Projects-plume64/eb747d47-711e-4c47-882b-442ef5f400df/scratchpad/emu/bin/python}
CRT=../../build/plume-upic-hu.crt
if [ "${1:-}" != nobuild ]; then
    ./mkcart.sh | tail -1
    timeout 900 "$PY" filetest.py | tail -1
fi
curl -s -m 5 -X PUT "http://$ULT/v1/machine:reset" >/dev/null
sleep 3
curl -s -m 20 -X POST -H 'Content-Type: application/octet-stream' --data-binary @"$CRT" "http://$ULT/v1/runners:run_crt" | tr -d '\n '
echo
./build.sh >/dev/null                   # (the emulator tests use the demo build again)
