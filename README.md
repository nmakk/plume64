# PlumE 26e-U

**A graphical word processor for the C64 Ultimate with a REU.** Documents of up to about 9.5 MB, RTF and plain-text files, the SD card, USB and FTP of a C64 Ultimate, paragraph alignment, colours, find and replace, recent files, undo/redo and a quick save. Mouse or joystick, pull-down menus, Hungarian keyboard layout, and printing on a Commodore MPS-803 (in colour on an Ultimate), all on a Magic Desk cartridge that boots straight into the editor.

**PlumE 26e-U** is a new edition for the **C64 Ultimate only**, featuring a native engine (Upic) that draws every pixel with the CPU at 64 MHz: sixteen colours per pixel, smooth scrolling, and no colour clash. Files and printing still go through the classic PlumE 26d engine, swapped in when needed — so formats (PLM, RTF, TXT, `.bck`) and printing behaviour stay identical.

![PlumE 26e-U](docs/images/upic-hero.png)

> **Beta.** 26e-U needs heavy testing, and some smaller features are not implemented yet (for example the fixed-width mode). Testers are welcome: please report problems in the [issues](https://github.com/nmakk/plume64/issues).

## Requirements

- **C64 Ultimate (U64 / C64U)** with the **REU enabled** (16 MB recommended).
- **64 MHz turbo mode** — the engine runs *only* at 64 MHz.
- **Turbo Control = C64U Turbo Registers** (U64 Specific Settings; the factory default is Off). With any other value the picture wobbles and the letters break. Keep [`dist/plume-26eU.cfg`](dist/plume-26eU.cfg) next to the `.crt` (newer firmware loads it with the cartridge) or load it from the file browser: it sets Turbo Control, CPU Speed 64 and Badline Timing Disabled in one go.
- Cartridge: [`dist/plume-26eU.crt`](dist/plume-26eU.crt).

## Key feature: smooth pixel scrolling

The screen is drawn entirely by the CPU at 64 MHz, enabling:
- **Smooth scrolling one pixel per frame** with cursor keys; scroller arrows and track glide identically.
- **16 colours per pixel**, with styles and colours side by side — no attribute clash.
- Line numbers in the status bar (exact once the background index reaches that position; `~` marks an estimate).
- Tool buttons and status fields redrawn only when they change.

## What is new in 26e-U

**Screen position** - if the picture is cut off or shifted on your display: CTRL+F1 / F3 move it up / down, CTRL+F5 / F7 left / right (see *? > Screen position...*). If the letters look broken at some position, press once more. The setting is saved automatically (`/Flash/config/plumeu.cfg`) and loaded at start.

- **Undo journal expanded to 2 MB** on REUs of 8 MB or more; large pastes are journaled.
- Undo/redo big blocks in one go (141 KB in 2.8 s instead of 7.8 s).
- Selections that reach far beyond the screen can be deleted and aligned.
- Far jumps (over 100 KB) and long searches use the whole frame for the REU DMA: 1.1 MB in about 1.5 s, a 400 KB search in 0.8 s; a progress bar shows far jumps.
- After a font change, a scroller drag or a paste the view is rebuilt from its first visible character.
- Key click, recent files in File menu, case LEDs follow theme and unsaved state.

## Features

### Editing
- Graphical screen with proportional font; text appears as it prints  
- Bold, italic, underline; eight text colours; reverse video (RVS)  
  - Delete and align work on selections of any size; styles and colours on selections up to about 2500 characters  
  - Inside RVS only bold is kept  
- Paragraph alignment: left, centre, right, justify (*Align* menu, title-bar icons, `C=`+`F1/F3/F5/F7`)  
- Small and normal proportional fonts  
- Four colour themes (`CTRL`+`←`)  
- Mouse selection; double click selects a word, triple click a sentence  
- Cut, copy, paste, select all; `CTRL`+`X` / `C` / `V` also work  
- Selection with `C=` + cursor keys  
- Undo / redo back to the start of the session (`CTRL`+`Z` / `Y`, `RESTORE` / `Shift`+`RESTORE`)  
- Find / replace window: find next, replace + next, replace all (`CTRL`+`F`)  
- `HOME` goes to the line start, then the line end; delete forward; Tab (4 spaces, `CTRL`+`I`)  
- Typographic punctuation `„ ” “ ‘ ’ – — •`  

### Documents and files
- Documents up to ~9.5 MB on a 16 MB REU  
  - Whole document lives in the REU; sliding window in RAM follows cursor  
  - Scrollbar and search cover full document  
  - Exact line numbers from background index (`~` marks estimate)  
- Formats `.plm`, `.rtf` (text, styles, colours, alignment) and `.txt` (UTF-8), detected from content  
  - Save keeps document format and place; saving as text warns formatting is lost  
- Save as: name field, PLM / RTF / TXT buttons override extension; overwrite question  
- Open / Save as: folders, double click, keyboard control, mouse wheel, sizes  
  - Files that do not fit in REU are greyed out (Ultimate file system)  
  - A `*` marks files with a quick save  
- Disk (IEC drive 8–11) and C64 Ultimate file systems (SD, USB, Flash, FTP)  
  - Disk: capacity check before saving; delete file or swap disk when full  
  - UTF-8 filenames shown and saved (including decomposed Mac names); up to 126 bytes, paths up to 255  
  - File list uses small font: 6 entries, names up to 40 characters  
  - Recent files in *File* menu (`/Flash/config/plume.cfg`)  
- Quick save (`F1`) writes only changes to `.bck` file  
  - Restored automatically on open; full save deletes it  
  - *Reload file* and *Restore from .bck* in *File* menu only  
  - New / Open warn when changes live only in `.bck`  
- Binary files open unnamed to prevent overwriting original  
- Progress bar for load, save and print  

### Printing
- Graphics, text and wide text on MPS-803 / MPS-801  
  - A4 margins and paper tear-off  
  - Large documents printed in chunks  
  - Graphics printing follows paragraph alignment (text modes do not)  
- Colour printing on Ultimate’s virtual printer (PNG COLOR); real printers receive no colour codes  

### Input
- 1351 mouse (USB mouse on Ultimate) or joystick; mouse wheel  
- Pull-down menus with key caps; fully usable from keyboard (`RUN/STOP` opens menu bar)  
- Quick keys `CTRL`+`N O S F A P C X V`  
- Key click (menu option)  
- Hungarian keyboard layout; `C=`+`Space` switches to C64 layout  

### C64 Ultimate extras
- Keyboard and LED strip follow colour theme; keyboard LED shows unsaved changes  
- FTP: cached copy deleted before opening, ensuring current file is read  
- *FILE ERROR n* shows Ultimate’s error code  
- Screen palette files (`.vpl`) in `docs/palettes/`  

## Install

1. Copy [`dist/plume-26eU.crt`](dist/plume-26eU.crt) to the SD card or USB drive of the C64 Ultimate (it is also attached to the [release](https://github.com/nmakk/plume64/releases/tag/v26eU)).
2. Enable the REU (16 MB recommended). Copy [`dist/plume-26eU.cfg`](dist/plume-26eU.cfg) next to the `.crt` (newer firmware loads it with the cartridge), or load it in the Ultimate's file browser (or set Turbo Control = C64U Turbo Registers, CPU Speed = 64, Badline Timing = Disabled by hand), then run the `.crt` from the file browser.

This is a test build: English menus, Hungarian keyboard layout. For other C64s and editions use PlumE REU 26d (branch `main`).

## Building

`cc65` and `python3` are needed (`brew install cc65` on macOS). Then `cd tools/upic && ./mkcart.sh` builds `build/plume-upic-hu.crt` (the Upic engine plus the classic PlumE in command mode). `tools/upic/regress.sh` runs the emulator test suite.

## Credits and licence

- **Plume**: LABBEJ27 — <https://github.com/labbej27/plume64> (the online editor at [labbej.eu/plume](https://labbej.eu/plume) writes `.d64` disks Plume opens).
- **PlumE REU**: Norbert Makk.
- **Hungarian edition and keyboard**: mkckOner.
- **unscii font**: viznut (public domain).

[MIT](LICENSE); the copyright of Plume (LABBEJ27) and of the PlumE additions (Norbert Makk) is kept. Third-party components: [NOTICE](NOTICE). The cc65 runtime library linked into the program is under the zlib licence.
