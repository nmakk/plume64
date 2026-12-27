---
name: upic-dev
description: Work on PlumE 26e-U (the Upic port in tools/upic, branch upic) - build, test in the emulator, load on the C64 Ultimate, commit. Use for any change, bug report or feature request about the Upic version.
---

# PlumE 26e-U (Upic) development loop

The native 6502 editor lives in `tools/upic` (ca65). The classic PlumE (CMDMODE build from `src/`) does files and printing.
Branch `upic`: commit locally, never push. The C64 Ultimate at 192.168.0.158 may be reset and loaded freely.
Talk to the user in Hungarian; commits and docs in English.

## The loop (every change)

1. **Plan**: write the open items as a short numbered list (in the reply) before coding; work them in that order.
   Report after each item in 1-3 sentences. Do not start side quests: note them at the end of the list instead.
2. **Reproduce first** in the emulator: a small script built on `menutest.py` / `aligntest.py` (they load a
   document through the simulated classic). Put scratch scripts in the scratchpad `dbg/` folder, not in the repo.
3. **Fix**, then `./build.sh` (prints the segment map; check that nothing overflows).
4. **Regression**: `tools/upic/regress.sh` (all tests in parallel, about 1 min with PyPy; `quick` skips the long REU ones).
   Every line must say `ok`. A new feature gets a test script in the repo and a line in `regress.sh`.
   **Files end to end** (after `mkcart.sh`, which must come after `regress.sh` : it rebuilds the Upic for the cart, and an
   uncommitted build's id has a `+` that overflows the classic's BSS - commit first): in `../plume-ios`,
   `tools/filetest/run.sh ../plume64` - the real classic on the iOS C core, whose UCI answers as the C64 Ultimate does
   (PLM RTF TXT MD, accents, empty, styles, overwrite, F1 + .bck, tables, pictures, a 150 KB text ; "/" and an /ftp
   mount ; about 1 min). It must end `failures: 0`.
5. **Hardware**: `tools/upic/hwload.sh` builds the CRT, runs `filetest.py`, resets the machine and starts it.
   Screenshots: `grab.py` (VIC stream) ; keys: write `$02E0 = matrix index + 1, $02E1 = modifiers` over REST
   (see `hwkeys.py`). Look at the pictures before saying it works.
6. **Commit** with a message listing what changed; update the memory file `upic-port-plan.md` (Progress n).

## Tools

- Python with py65: PyPy venv `.../scratchpad/pypyenv/bin/python` (brew pypy3.11; the scripts pick it), CPython venv
  `.../scratchpad/emu/bin/python` as fallback (system python3 has no py65).
- The emulator starts with junk RAM (as the machine after a reset; `UEMU_CLEAN=1` for zeroes, `UEMU_SEED=n`) and
  fast-forwards `wait_frame` to the raster IRQ.
- `emu.py`: the emulator (`e.press`, `e.run_frames`, `e.indices()`, `e.snapshot`), labels in `emu.lbl`.
- Tests: `edtest.py`, `slidetest.py`, `menutest.py N [sel]`, `bdeltest.py SIZE`, `aligntest.py SIZE`,
  `ixtest.py SIZE`, `filetest.py` (after `mkcart.sh`).
- The emulator keyboard is HU: the 0 key gives `ö`; cursor up = `LSHIFT`+`DOWN`; selection = `CBM`+cursor.

## Facts that bite

- Resident segments (CODE, CODED, CODEF, CODEB) are nearly full: new code goes into an overlay. Overlays run at
  $C000, are written back to the REU on switch; an overlay switch costs about a third of a frame's free time.
- The main program gets only ~250k cycles a frame (the raster IRQ takes the rest): anything per frame must fit,
  or the scroll glides in steps. Never refresh the chrome while the view glides (except the knob, rarely).
- 24-bit macros (`ld24`, `st24`, ...) only work on variables in the V24 segment ($0700-$07FF).
- A macro with a normal label (IXCUT) ends the cheap `@` label scope: call it from its own small routine.
- Follow 26d behaviour (src/main.c) exactly; read the C before porting a function.
