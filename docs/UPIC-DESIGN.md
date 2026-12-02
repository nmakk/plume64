# PlumE 26e-U: Upic display core, design notes (milestone 1)

Branch `upic`. Status: design and feasibility, nothing of this is in a release. The stable line stays **26d** (classic core, all machines).

## 1. Goal

An Ultimate-only build ("26e-U") whose display is **Upic** (Aleksi Eeben's technique: VIC display off, the CPU writes the colour of every pixel to `$D020` cycle-exactly at 64 MHz):

* 16 colours with **no attribute clash**, per pixel; larger work area than 320x200;
* smooth (pixel) scrolling, fixed menu/status bands, a scroll bar and a software mouse pointer;
* everything else (REU document, RTF/TXT/PLM, SD/UCI, search, undo, print, languages) as in 26d.

Non-goals: anti-aliasing (tried on the real machine with the test program: the 5-level grey ramp looks blurry at these sizes; 1-bit text stays), running on a stock C64 (that is what 26d is for; the two cores do not fit into one binary).

## 2. What the test program already proved (tools/upictest, C64 Ultimate "156", firmware 1.2.1)

| Item | Result |
|---|---|
| 384x256, 16 colours, column-major buffer, one `ldx abs,y / stx $D020 / lda nyb,x / sta $D020` per byte column (16 cycles = 2 pixels at 64 MHz) | stable picture, no tearing |
| per-line resync (`$D031` = `$80` then `$8F`) after polling `$D012`, then a pixel-exact delay loop (8 cycles/pixel) | works; horizontal position tuned with a delay constant (58) |
| ring buffer: scrolling = changing the start row, no data moves | smooth; 1 row/frame is the best speed, 2 rows/frame fine, below 1 row/frame looks stepped |
| fixed bands (menu/status): the line loop reads fixed rows for the first/last 16 lines | works |
| fixed columns (scroll bar) next to a scrolling ring: those columns use `ldx abs` with the operand patched per line | works |
| software pointer with save-under in the buffer, drawn at the end of the frame | no trails, no interference with scrolling or the cursor |
| keyboard: matrix scan in the free time; **mouse wheel pulses pull PB2/PB3 low, the same lines the matrix uses**: sample port 1 with `$DC00=$FF` first and mask those bits | fixed (was the cause of ghost keys) |
| 1351 mouse through the SID POT registers, one read per frame | works, direction correct |
| the CPU runs at 1 MHz for ~3 s after a program start | wait ~6 s on the normal screen before switching |
| free CPU time per frame | 256 lines: 205k cycles, 240: 268k, 224: 331k (measured by the library authors, our loop agrees) |

## 3. The real constraint: RAM

Facts from the current REU build (`plume-en-reu.map`, built with `-g` for sizes):

* resident: CODE 32.7 KB (326 functions), RODATA 3.6 KB, BSS 5.2 KB, DATA 0.2 KB;
* 19 overlays of 2-3.8 KB each (about 66 KB in the cartridge banks), one 3.8 KB overlay window;
* the whole document already lives in the REU; `text[]` is only a **3.2 KB window** (`MAXDOC`), not 16 KB.

The Upic buffer needs one 256-byte page per byte column (page-aligned, otherwise indexed reads cost an extra cycle and break the timing). Usable RAM pages: `$02-$CF` and `$E0-$FF` (238 pages; `$D000-$DFFF` is I/O and must stay visible).

| Layout | Columns (pages) | Free pages | Free after renderer (12 B/column of code) | Free CPU cycles/frame |
|---|---|---|---|---|
| A: 384x240 | 192 | 46 = 11.5 KB | about 9.2 KB | 268k |
| B: 352x224 (recommended start) | 176 | 62 = 15.5 KB | about 13.4 KB | 331k |
| C: 320x200 | 160 | 78 = 19.5 KB | about 17.6 KB | 430k |

(The unused rows of every column, 16-56 bytes each, are scattered holes; useful for small tables only.)

For comparison the classic core needs ~42 KB resident plus the 8 KB bitmap. **The resident core of 26e-U has to fit in roughly 6-8 KB** (layout A) or 9-11 KB (layout B), everything else becomes overlays. That is the central piece of work.

## 4. Architecture

### 4.1 Boot and storage
* The cartridge is only a **loader**: at start it copies the overlays, fonts and tables from its ROM banks into the REU (16 MB is guaranteed on the Ultimate) and then switches itself off (`$DE00` bit 7). This frees `$8000-$9FFF` for the framebuffer (ROML otherwise masks RAM there) and makes overlay loading a REU DMA (3.8 KB in about 1 ms).
* The existing `.crt` (Magic Desk) stays the delivery format; same four language builds.

### 4.2 Memory map (layout B, to be finalised in the prototype)
* `$0200-$0FFF`: variables, stack extension, small buffers (hunk/SD scratch).
* `$1000-$CFFF` minus 176 pages: the byte columns (placement is free, page by page; keep the code/data pages contiguous at the low end).
* `$E000-$FFFF`: the generated renderer (about 2.1 KB), the nibble table, the remaining pages are code/data.
* No KERNAL, no BASIC, no IRQ chain: `$01 = $35`, `sei`, own vectors, CIA interrupts off, NMI to an RTI. Time base: the frame counter.

### 4.3 Document and editing core
* Keep the REU document model and the window mechanism (`win_base`, `suf_len`, `fmove`, journal, line index); shrink `MAXDOC` from 3200 towards 1-2 KB (the slide constants `ROOM`, `STEP`, `FILL` scale with it).
* The line tables (`lstart`, MAXLINES 370 at `$C080`) move to the free pages; with a smaller screen fewer lines are needed.
* Overlay rule stays: an overlay never calls another overlay directly, only through a resident stub; the resident core is therefore the "kernel": input, REU DMA, overlay loader, window slide, glyph blit, line drawing, message box primitives.

### 4.4 Display
* Four-bit column-major buffer (`col_base(x>>1) + row`), low nibble = even pixel.
* Line loop: top band (fixed rows), scroll region (ring), bottom band (fixed rows); fixed columns for the scroll bar via patched operands.
* Text drawing: expand the existing 1-bit proportional fonts (normal and small, bold/italic/underline as now) to nibbles on the fly while blitting; colour is the nibble value, the palette gives the real colours. No `cov[]`, no colour-cell logic.
* Cursor: invert a cell (XOR); selection: XOR spans; the pointer: save-under, drawn last in the free time.
* Smooth scroll: `vp` (position in rows) and `vt` (target); the view follows the target at 1 row/frame, faster for large jumps; the scroll bar thumb shows the **target** immediately.
* Busy screens: blocking UCI operations (file load/save, directory) cannot run inside a displayed frame; the display is switched to a tiny standard VIC text screen ("Loading...") for their duration, then back.

### 4.5 Input
* Keyboard by direct matrix scan once per frame (key repeat from the frame counter), C= + modifiers as in 26d (the Hungarian/Danish layouts need their own tables).
* Mouse: 1351 POT registers (X/Y deltas, 7-bit wrap), buttons and wheel from port 1 sampled with the matrix deselected; the wheel needs no IRQ (one sample per frame is enough, edge-counted).

## 5. What carries over from 26d

| Reused almost unchanged | Needs a rewrite |
|---|---|
| `sd.s` (SD/UCI module, long names, NFD, clock), moved into an overlay | `gfx.s` drawing (`bm_fill`, `bm_or`, `bm_xormask`, `bm_move`, `draw_glyph`, hline/vline) |
| RTF/TXT/PLM import and export, style markers, `rpal` | all bitmap-address code (`ROWBASE`, about 120 sites in `main.c`) |
| fonts and widths (`font.s`, `gp_adv`), line breaking and justification (`next_line_asm`) | mouse/keyboard (KERNAL, cc65 mouse driver, IRQ latches) |
| document window, journal/undo, line index, search/replace logic | menus, requesters, dialogs (drawing parts) |
| strings, language builds, file-name handling | cursor and pointer sprites (become software) |

## 6. Milestones

1. **Design and prototype core** (this document + `tools/upictest`): memory map, resident core size, overlay-from-REU loader, document window in 1-2 KB. Acceptance: a program on the branch that boots from the crt, copies overlays into the REU, switches the cartridge off, shows the document (from a loaded RTF) in the Upic display with the 26d fonts, scrolls smoothly, and reports the free RAM.
2. **Display library**: complete (colours, bands, scroll bar, pointer, busy screen).
3. **Minimal editor**: typing, cursor keys, selection, mouse, menu, smooth scrolling. **Decision gate**: is the core usable, how much is left?
4. File handling (SD module, RTF/TXT/PLM, requesters).
5. The rest (search/replace, undo, print, themes, languages); palette themes via UCI (`04 51-54`).

## 7. Risks

* The resident core may not shrink enough: measure after the first prototype, fall back to layout C (320x200) if needed; the renderer and the line loop are parameterised by the column count and the band heights.
* Timing: every code path that runs inside the picture must stay out of it; the cycle budget per frame is fixed by the layout (table in section 3).
* No VICE: every iteration needs the real machine (the VIC stream capture over REST failed with "No Operational Network Interface"; it can be started from the Ultimate menu).
* Two cores to maintain; 26d keeps receiving fixes, 26e-U takes what is common (SD, RTF, fonts) from shared sources where practical.
* Licence: the public Upic renderer libraries are GPL-3; our renderer is written from the technique description, not from their code.
