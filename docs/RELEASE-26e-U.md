# PlumE 26e-U

PlumE 26e-U is a new edition for the **C64 Ultimate only**. A native editor engine (Upic) draws the whole screen with the CPU at 64 MHz: sixteen colours per pixel, smooth pixel scrolling and no colour clash. Files and printing still go through the classic PlumE 26d engine, which the cartridge swaps in when needed, so the file formats (PLM, RTF, TXT, `.bck` quick saves) stay the same.

**Requirements:** a C64 Ultimate (U64 / C64U) with the REU enabled (16 MB recommended). Hungarian keyboard layout and menus in English. Cartridge: [`dist/plume-26eU.crt`](../dist/plume-26eU.crt).

**Turbo Control must be "C64U Turbo Registers"** (U64 Specific Settings; the factory default is Off). With any other value the picture wobbles and the letters break, even at 64 MHz. Put [`plume-26eU.cfg`](https://github.com/nmakk/plume64/releases/download/v26eU/plume-26eU.cfg) next to the `.crt` (newer firmware loads a `.cfg` of the same name with the cartridge), or load it in the Ultimate's file browser: it sets Turbo Control, CPU Speed 64 and Badline Timing Disabled.

## Highlights over 26d

**Display and scrolling**
- The screen is drawn by the CPU: 16 colours per pixel, styles and colours side by side with no attribute clash.
- Smooth scrolling one pixel per frame with the cursor keys; the scroller arrows and track glide the same way.
- Line numbers in the status bar (an estimate with `~` until the line index reaches the place, then exact).
- The tool buttons and status fields are redrawn only when they change.

**Editing and undo**
- 26d's undo journal, now 2 MB on REUs of 8 MB or more; big pastes are journaled too.
- Undo / redo of big blocks in one go (141 KB in 2.8 s instead of 7.8 s).
- Selections that reach far beyond the screen can be deleted, styled and aligned.
- Key click, recent files in the File menu, case LEDs that follow the theme and the unsaved state.

**Large documents**
- Up to about 9.5 MB of text on a 16 MB REU; 2 MB clipboard on REUs of 4 MB or more.
- Far jumps (over 100 KB) and long Find searches use the full frame for the REU DMA: 1.1 MB in about 1.5 s; a 400 KB search in 0.8 s.
- After a font change, a scroller drag or a paste the view is rebuilt from its first visible character.

**Printing**
- *Print > U: Eject page* writes the Ultimate's virtual printer page to its file (the menu's Printer > Flush/Eject, done through the Ultimate's REST API).

**Screen position** - if the picture is cut off or shifted on your display: CTRL+F1 / F3 move it up / down, CTRL+F5 / F7 left / right (see *? > Screen position...*). If the letters look broken at some position, press once more. The setting is saved automatically (`/Flash/config/plumeu.cfg`) and loaded at start.

## Fixes (since the 26e-U previews)
- The classic file dialog no longer crashes when opening a file, paging or using the wheel (an unterminated name overwrote the SD module).
- Opening a file after another program (26d) used the REU no longer crashes.
- The font toggle redraws the whole view (no stale or empty rows).

## Known limits
- C64 Ultimate only (it needs the 64 MHz turbo and the Ultimate's command interface).
- Hungarian keyboard edition only.
- Opening a file whose quick save (`.bck`) holds very big deletions may show "Document full"; confirm it and the file opens.
