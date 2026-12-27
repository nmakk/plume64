# PlumE REU: changes since Plume 2.2 (fork point `1f142d9`)

This project is **PlumE** (*enhanced* Plume), and its edition for a C64 with a REU is **PlumE REU**, versioned by year and letter (`26a` = the first release of 2026, `26b` its first correction, `26c` the third release). It is based on Plume 2.2 by LABBEJ27 and is a separate project from the original Plume, whose goal is to stay small and run on an unexpanded C64. The REU edition is a Magic Desk cartridge (`build/plumereu-XX-26c.crt`, tested on a C64 Ultimate with a 16 MB REU) and also adds many fixes. The standard builds get the shared fixes and a smaller stack (0x180). Everything is documented in `README.md`.

The original Plume has since taken over two of the shared fixes (lost keystrokes, flicker-free line and status drawing). Nothing else of the original's later work (2.3 HU "Hide idle pointer", the `dist/*.prg` programs) is merged here.

## 0e. New in PlumE 26f-U (C64 Ultimate only)

### Soft scroll, Markdown (2026-12-21)
- `?` menu, **Soft scroll**: on as before; off, a page, the scroller and the wheel jump at once, and the cursor's line steps move the whole line at once. Remembered in the config (it replaces the *Menu on/off* item, which was always on).
- A fourth file format, **MD** (Markdown): `**bold**`, `*italic*`, `***both***`, `#` headings (bold), `\` escapes on opening; bold and italic written as Markdown on saving. *Save as* has an MD button.
- Fix: *Save as* hung (the format buttons' names were read from an overlay another one had replaced).
- `?` menu, **Show markdown**: the codes behind the formatting as plain text - an RTF document's RTF source, a Markdown document's Markdown - editable and saved as they are; off: the formatting back. Files open the same way while it is on. Remembered.
- The `?` menu is now **Prefs**, with Themes, Small font, Fixed width, Spelling and Overwrite moved into it; every Prefs setting is saved in the config (keyboard changes too). *Show markdown* is now *Show plain text*; *Add word* is *Learn word*.
- Menus greyed by the document's format (Markdown: bold and italic only; text: nothing; PLM, RTF, new: everything); the style keys follow. Saving under another ending keeps it, as text.
- Page up / down: exactly one page in every font (line by line, the window checked after each), also when the view was scrolled away from the cursor; the scroller's arrows page too.
- Fixed: the Soft scroll `*` was always shown.
- Fixed: in the blue theme the selection was the text's colour (now dark grey).
- *About PlumE*: (c) Norbert Makk - NST Software 2026.
- Fixed: the Prefs (small font, theme, overwrite, key click, HUN keys) came back wrong at start: the font was toggled instead of set, and two flags were swapped.
- Fixed: Prefs changed with a key (HUN keys `C=`+`SPACE`, Insert / Overwrite `SHIFT`+`DEL`, themes `CTRL`+`←`, key click) were only saved with the next file action; now a few seconds after the change, written by the editor itself (no screen switch).
- Fixed: opening the File menu overwrote the table calculator's working data (the File list's buffer overlapped the end of that code) : a likely cause of the freezes in tables ; the build now stops if an overlay grows into its buffer.
- Fixed: two tables inserted one right after the other merged into one ; an empty line now stays between them.
- Fixed: tables : bold text measured too narrow (its end cut off unseen) ; after a font change every table row on the screen is rewrapped ; a result too wide for its column wraps (no more "#") ; no spelling marks under formulas.
- New: an Amiga-style 3-colour mouse pointer (red, black below, light grey above ; 11 x 11).
- New: CTRL pressed and released alone is Tab (as CTRL+I) : the next table cell, four spaces in text. CTRL with another key works as before.
- Fix: after Insert table, the screen could show text from the wrong place (stale rows, or the view shifted when the document is long) until it was scrolled.
- New: printing counts the pages first, then asks which pages to print (From / To with the cursor keys) and shows the estimated time. Graphics pages hold 88 whole lines (no line cut by a page end) ; the last page is ejected after every print.
- Printing: black-and-white pictures are never split by a page end (they start on the next page) ; graphics print in the editor's font (small / big, fixed width) ; text printing moved to its own overlay.
- New: the status bar shows **Page n/m** outside tables (counted while idle, `~` until then), from a model of the print layout ; the page changes exactly where the printout's does.
- New: **Prefs > Autosave** (on by default): a Quick save after about 30 s without any key, mouse or scrolling, when the document has a name and unsaved changes.
- Fix: the keyboard LED stayed off for the whole session after one slow answer from the Ultimate ; it now tries again at the next change.
- Fix: the cursor blinks by the frames (16 on, 16 off), not by the main loop's passes (faster when a pass was short, slower when one took two frames) ; it is drawn before the background work (page count, spelling, LED, a word list copied in), so a pass running into the picture no longer hides it ; only drawing a red wave hides it.
- Fix: the case and keyboard LEDs did not follow a theme change (only the start-up set them) : the LED command was built a frame before it was sent, and another overlay overwrote it meanwhile.
- Fix: big documents with tables (an RTF with many long rows) : a row cut by the end of the 2 KB text window was rewrapped from what lay beyond it, and the tables broke into junk ; a row is now rewrapped only when it is whole in the window (one key later).
- Fix: the status bar's cell field showed `@1` with the cursor at a row's start, and a long one (`A10 from A1-B10`) drew over the I and HUN fields ; it now reads `B3 in A1-F3`.
- Tables are rewrapped while idle, so an RTF's one-line rows (or rows after a font change) are shown wrapped from the start, without marking the document changed ; a row too big for the rewrap buffer is left as it is (it overflowed into the text before).
- Fix: junk over the status bar's I and HUN fields when the cursor moved up through a long table : with the top of the 2 KB window inside a table, the cell field took a text byte for the column count and drew a character with no glyph.
- Fix: after a table row above the view was rewrapped while idle, the picture was shifted by its new lines (the ring's start was not moved with the view) : the top line showed a line from below the screen ; also stray right table edges after the window slid back into a table.
- Fix: aligning a big selection (over 4000 characters, e.g. Select all + Justify) put the alignment code before the table lines too, and the tables fell apart into one-letter columns ; table lines are skipped, as in a small selection.
- Tables are rewrapped once, while a document opens (window by window, the screen in the band colour meanwhile : about 2 s for a 60 KB RTF full of tables) : no rewrapping later while scrolling. A document changed this way has no quick save in that session (a full save instead).
- Fix: the picture flashed back between the windows while the tables were rewrapped at opening. Moving the cursor through a table no longer redraws the rows it leaves and enters (only needed when one of the cells is a formula) : the scrolling no longer stalls there.
- A font change rewraps all the tables of the document at once (as the opening does), the cursor and the view kept ; before, only the rows of the window were rewrapped, the others while scrolling.
- Faster cursor in tables : Left / Right inside a cell no longer loads the table code (the cursor's place worked out from the last one) ; a row is no longer rewrapped when the cursor enters it ; Up / Down held while the view glides no longer call the table code every frame.
- No more shimmer of the picture when the cursor crosses a table cell or the program swaps code in : the REU moves were timed at twice the C64U's real speed and ran into the screen's drawing time.
- Going up into a table : its row comes into the window whole, drawn once with its own columns (before, line by line : the row's visible part drawn again at each step, its right border too far in until the row's top arrived).
- Up / Down in tables about three times faster : one call of the table code a step (the new place, the row's watch and the cursor's place together) instead of three or four.
- Fix: in the file window the disk button did not move on to unit 9 (or 10, 11) when unit 8 was missing : a failed open of a missing unit stayed in the KERNAL's file table, and the next open of the same file number failed ; it is now closed.
- A 1571 just switched on (or reset) starts in 1541 mode on a C64 and sees one side of a double-sided disk : the file window sends it `U0>M1` (double-sided mode) when it reads the drive's start-up message (`73,CBM DOS V3.0 1571`) ; no other drive gets the command.
- Fix: a quick save (`.bck`) with a block cut bigger than 2 KB (a cut and paste of a long passage) could not be opened : the replay stopped at the cut with *Document full* and the rest of the changes were not applied. The cut is now replayed in pieces.
- Fix (data loss): after opening a document whose `.bck` was applied, the editor started an empty journal, so the next quick save wrote a `.bck` without the earlier changes, and the new changes landed in the wrong places at the next opening. The first save after such an opening is now a full save.
- Fast typing: a key pressed before the last one is released is entered at once (before, depending on the keys' places in the matrix, it waited for the other key's release, and a still-held older key could be entered again and repeat).
- Smoother typing: the lines a key changes are redrawn whole, as much as each frame's free time allows, the rest in the next frames; the cursor no longer disappears for frames while a line is drawn.
- Typing cursor: while typing the cursor is a purple block drawn with its line (the letter stays visible in it), so it no longer flashes at each key; about a second after the last key, or at any other key, click or wheel step, it is the usual blinking cursor again.
- RTF save reads back exactly: a style marker that changes nothing (left by editing), two markers in a row or one at the end were not written, so the reopened document was a byte or so shorter and the quick save (.bck) said "Quick save does not match file". Such a marker is now written as \plmk (other programs ignore it) and read back as it was.
- Quick save safety: after saving as Markdown or TXT, or an RTF with a table (these do not read back byte for byte: Markdown styles, table widths), F1 does a full save instead of a quick save; the quick save check ignores the bytes of an image that a reload renumbers; on the C64 Ultimate FTP mount the cached copy of the .bck is dropped before it is read (an older .bck was read after a newer one had been written).
- Opening from the FTP mount: no 5-second wait when the document has no .bck (the Ultimate answers 69, "not there").
- Opening a PLM: "File error 85" after the text was read: the look for pictures after the text read past the file's end, and the Ultimate's answer to that (85, no data) counted as an error.
- Opening an empty PLM: "File error 85" (the text's read asked for 0 bytes, which the Ultimate takes as 65536, past the file's end).
- Status bar: leaving a table while the pages were still being counted left the cell ("A2 in A1-B2") in the page field; it shows "Page ~" again.
- CTRL+1..8 (and B / I / U) at the end of the text: the next letters kept the colour only for one letter; the typing style was read from the byte past the end of the document.
- CTRL+1..8 (and B / I / U) at the end of a line with text after it: typing went on in the new style for one letter only; after typing, the style is now the one before the cursor (as in 26d).
- RETURN in a justified, centred or right-aligned paragraph: the new paragraph keeps the alignment.
- Held key / fast typing: the text after the cursor moves with each key again (a key waits until the lines the last one changed are drawn; before, while a key repeated they were drawn only when it was released).
- The About box shows the build id (`fix69 7513461`: the CRT's number and the git commit, `+` if built from uncommitted changes).
- Fix: red spelling waves under a long one-line table row's hidden text : drawn past the cell's edge or, past the screen's width, wrapped round into the wrong column.
- Fix: a picture whose file is too big to be written in hex into the raw area (a large photo) was left out of the RTF without a word ; it is now saved as shown (a PNG of its slot, at most 160 x 100).
- New: **English spelling**. *Prefs > Spelling* goes off -> the keyboard layout's language -> the other one -> off ; the menu shows HU or EN, and the language is saved in the config (bit 6 of the fourth byte). The English list (about 150,000 words, American and British spelling, 448 KB) is in cartridge banks 200-255 (the `.crt` is now 1.9 MB) ; one list is in the REU at a time, copied from the cartridge in the background (1 KB pieces in the free time of the idle frames : the editor goes on, no flicker) when the language changes. English own words: `/Flash/config/plume-words-en.txt`.
- *Save as* MD from another format: a warning (colours, tables, pictures are lost) with Cancel.

### Video mode, pointer (2026-12-20)
- Started in a 60 Hz video mode (PAL-60, NTSC) the program shows a message instead of a flickering picture, and starts by itself once the machine is set to a 50 Hz mode. The picture needs the 312 lines of 50 Hz.
- Fix: opening a menu with `RUN/STOP` while the mouse moved left pointers behind on the screen.

### Keys (2026-12-20)
- `HOME` deletes forward, `SHIFT`+`HOME` goes to the start of the line, then to its end (they were the other way round).
- Hungarian layout: the `0` key types `0` after a digit and in a formula, `ö` elsewhere; `←` is `í`; `↑` goes to the start of the document, then to its end; `C=`+`←` is always `ö`, `C=`+`£` is `°`.

### Crash fixes (2026-12-20)
- Fix: after a quick save, a cancelled file window or switching Spelling, the last lines on the screen could point past the text kept in memory. The cursor then blinked in the wrong place, and typing there overwrote the program (grey screen).
- Fix: undo of a change just below the text kept in memory also overwrote the program.
- Fix: after undoing typed letters the cursor could land 256 characters away.

### CTRL+W (2026-12-20)
- `CTRL`+`W` is *Edit > Add word*.

### Scroll bar (seventh build, 2026-12-19)
- Fix: with quick clicks under the scroll bar's knob, the knob jumped to the end of the document and back.

### Mouse pointer (sixth build, 2026-12-19)
- Fix: the mouse pointer moved up and down with the text for a moment while the wheel was turned. It now stays in its place.

### Fixed width, clicks, fixes (fifth build, 2026-12-19)
- New: *Style > Fixed width*, as in 26d: every letter is as wide as a *W* and centred in its cell, with the small and the large font. Display only; the text is unchanged.
- Double click (word) and triple click (sentence) are easier: the mouse may move up to 4 pixels, and a quick second click is no longer lost.
- A click redraws only the lines that change, without flicker; before, a selection redrew all the text from the start of the part in memory.
- Holding a cursor key moves faster: the status fields wait until the key is released.
- Scrolling is smoother again.
- Fix (fourth build only): the cursor blinked too fast while the lines were counted, and text beside a picture could break at the wrong place.

### Smoother scrolling (fourth build, 2026-12-19)
- Scrolling with the cursor keys no longer halts for a few frames every few lines: the view keeps moving while the program loads its parts. Documents with pictures or tables gain less.

### Spell checker and fixes (third build, 2026-12-19)
- New: *Edit > Spelling*, a Hungarian spell checker: a red wave under the words that are not in the list. The list is inside the cartridge file (now 1.5 MB, type Megabyter); it needs a 16 MB REU. The program remembers whether it is on.
- New: *Edit > Add word* puts the word at the cursor into your own list, `/Flash/config/plume-words.txt`.
- Fix: pasting a large text into a long paragraph could freeze the machine.
- Fix: scrolling up in a very long paragraph could leave wrong lines on the screen.

### Formulas and Word files (second build, 2026-12-19)
- Numbers up to 3 600 000 000 000 (21 million before), worked out with 4 decimals and shown with 2. Too large shows `?`.
- Whole results without `,00`: `1250000`, `42,50`. Numbers typed as `50 000`, `1.250.000` or `1,250,000.50` are understood (`50 000` counted as 50 before).
- New: `AVERAGE`, `MIN`, `MAX`, `COUNT`, lists (`=SUM(B2;B4;D2:D5)`), `ABOVE`, `LEFT`, `RIGHT`, `BELOW` as in Word (`=SUM(ABOVE)`), and `%` (`=D6*27%`).
- New: `ROUND(x;decimals)`, `INT`, `ABS`, `SIGN`, `MOD(x;y)`, `PRODUCT` and powers (`=2^10`, whole exponents from 0).
- A formula that uses a cell with an error shows `?` too (it counted as 0 before). A result too wide for its column shows `#` (it was cut off before).
- A formula may use results that stand after it: the table is worked out again until they agree.
- Fix: table formulas written or edited in Word were read together with their result (`=b2*c2100000`) and showed `?`. Now only the formula is read, without Word's format switches, and worked out when the document is opened.
- Fix: the instruction of other Word fields (`HYPERLINK "..."`, `PAGE`) came into the text. Now only their visible text does.
- Fix: `ő` and `ű` written by Word in a Central European font (`\fcharset238`) were read as `?` and `û`.

### Pictures
- *Edit > Insert image...*: PNG (not interlaced), baseline JPEG, Koala and Art Studio, in a new paragraph at the cursor. Scaled into 160 x 100, dithered to the 16 colours. Text flows beside left and right pictures; centred ones stand alone.
- Up to 95 pictures, in a 4 MB store on a 16 MB REU (none on smaller REUs). The largest document is about 5.5 MB there.
- RTF: pictures are read and saved (PNG and JPEG as the original file, C64 pictures as PNG). PLM keeps the pixels and the original file.

### Tables and formulas
- New *Table* menu: insert a table (1 to 10 columns), row above / below, column left / right, delete row / column / table, recalculate. Cells wrap and grow up to 24 lines; `CTRL`+`I` goes to the next cell.
- Formulas: `+ - * /`, brackets, cell names (A1), `SUM(A1:B3)`, two decimals. Worked out when a changed cell is left, on `RETURN`, when a document is opened and before printing. Errors and circular references show `?`.
- The status bar shows the cell and the table's size (`B3 from A1-F3`).
- RTF: real tables (read with equal columns), formulas as Word fields.

### Printing
- Graphics printing puts tables and pictures on paper, in black and white and in colour. Pictures keep their proportions; on the colour page each ink gets its own error diffusion.
- Text and Wide text are always black and white.
- Fix: *U: Eject page* could hang the machine.

### Editing and display
- The mouse wheel moves the cursor as in 26d: 1, 2, 4 or 8 lines by the speed.
- The scroll bar follows the document's real height, also with pictures and tables.
- Typing in a document with pictures redraws only the lines that change.

### Under the hood
- The engine's overlays run from the cartridge, with a third program (the picture decoder) swapped in when needed. The build stops when a classic overlay function has data at its entry.

## 0d. New in PlumE 26e-U (C64 Ultimate only, 64 MHz turbo)

A new native engine (Upic, `tools/upic`) draws every pixel with the CPU; files and printing go through the classic 26d engine, swapped in from the REU (same formats, same `.bck` quick saves).

- **Smooth scrolling:** one pixel per frame with the cursor keys; the scroller arrows and track glide the same way.
- 16 colours per pixel, no colour clash; buttons and status fields redrawn only when they change.
- Line numbers in the status bar (`~` while estimated, exact once the background index gets there).
- Undo journal of 2 MB on REUs of 8 MB or more, big pastes journaled; big blocks undone in one go.
- Delete and align selections of any size; recent files in the *File* menu; key click; case LEDs follow the theme and the unsaved state.
- Far jumps over 100 KB and long Find searches use the whole frame for the REU DMA (progress bar on far jumps).
- After a font change, a scroller drag or a paste the view is rebuilt from its first visible character.
- Fixes in the classic part: the file dialog no longer overwrites its SD module (crash on open, paging, wheel); its buffers are cleared at start.
- Known limit: a quick save with very big deletions shows "Document full" on open; confirm it and the file opens.

## 0c. New in PlumE REU 26d

### Paragraph alignment
- **New *Align* menu** (Left, Centre, Right, Justify; the key caps show nothing yet, menu only): it acts on the paragraph of the cursor or on every paragraph of the selection, also on *Select all* of a document of any size. The alignment is a zero-width control byte at the start of the paragraph (`$0B` centre, `$0C` right, `$09` justify; none = left), so it is saved in PLM and travels with copy, paste and undo. The cursor never stops in front of it.
- **Display**: centre / right shift the line, justify spreads the leftover pixels over the spaces of the line (the last line of a paragraph stays left). The cursor, mouse clicks, selection and printing follow the same geometry (`gp_adv`). Blank space at the end of a line is ignored. Colour changes between words can leave up to 7 pixels of raggedness on a justified line.
- **RTF**: `\ql \qc \qr \qj` are read and written (`\pard` after an aligned paragraph); plain text ignores alignment.
- **Large selections** are processed paragraph by paragraph from the end, moving the window as needed, with a progress bar in the footer. For a selection over about 4 KB nothing is journaled (much faster) and the undo history is cleared at the end. A paragraph longer than 64 KB is not aligned and a message says so.
- **Print**: graphics printing (black and white and colour) follows the alignment: centre, right and justify (the last line of a paragraph stays left); text-mode printing is not aligned.
- **Title bar**: four alignment icons (left, centre, right, justify) in front of B I U; they show the alignment of the cursor's paragraph and a click sets it. A long file name is cut so it never runs into the icons. The colour of a right-aligned line no longer spills into the scroll bar column.
- **Fix: text cursor jumping left**: with the cursor in the right quarter of the screen (x of 232 pixels or more), moving the mouse pointer into the left part of the screen made the text cursor jump 256 pixels to the left. The cc65 mouse driver cleared the whole VIC register `$D010` (the 9th X bit of every sprite) instead of the pointer's bit; PlumE patches that instruction at start-up (`and #$00` becomes `and #$FE`).
- **Fix: Save wrote to another file (data loss)**: in an FTP folder the file requester (Open / Save as, also when cancelled) left a stale scratch text in the document's SD file name, because the requester's `.bck` scan restored the name from a buffer that was only filled for non-FTP folders. The title still showed the right name, but *Save* (which never asks) wrote the document to the stale name, overwriting that file, and *Save as* offered it as the default. The name is now saved before the scan and restored after it.
- **Clock** (C64 Ultimate only): the time (HH:MM, 24 hours) is shown in the menu bar before the PlumE label, and is refreshed about every 5 seconds. It is read from the Ultimate's real-time clock (UCI `GET_TIME`), so it needs no setting; it is not shown on a machine without an Ultimate.
- **Recent files**: the names in the File menu are up to 25 characters (they were 13) and are taken from the stored path, so the existing list keeps working.
- **Decomposed accents in file names**: names with an accent stored as a base letter plus a combining mark (how a Mac often stores them, e.g. `e` + U+0301) are shown with the right accented letter in the file requester and the title bar (they appeared as `?`). Covers the Latin-1 letters and ő ű, also in the recent files list of the File menu (the menu now uses the same name conversion as the requester).
- **File requester**: the list (names, sizes, the Save as name field) is always drawn with the small font, whatever font the document uses; the buttons keep the document's font. The list shows 6 entries (it was 5) and names up to 40 characters (it was 24).
- **Longer file names (SD card, USB, FTP)**: a file name can now be up to 126 bytes (it was 63; an accented letter counts 2 bytes). The Save as name field holds up to 122 characters and shows the document's full name as the default. Names that do not fit are refused with *File name too long.* instead of being cut silently. The Ultimate cuts the names in its directory listing at 127 bytes, so a file whose name is longer cannot be opened from PlumE: it is shown grey in the file requester and clicking it explains why (*Over 126 bytes: rename it.*). To pay for the larger name buffers the editing window holds at most 370 lines (it was 520), and the directory listing shows the real names with the extension. The Save as name field no longer shares memory with the Replace text.

### Fixed width, menus, cursor
- ***Style → Fixed width***: every letter is as wide as a *W* and glyphs are centred in the cell (display only; the text is unchanged).
- **The menus always use the small font**, also in large-font mode, so the seven menus fit.
- **The cursor never sits in the scrollbar**: when the block would not fit at the right edge (line break, end of a paragraph, typical in right-aligned and justified text) it moves to the last cell of the text area and shows a small *return* arrow.

### Speed and robustness
- **REU DMA moves**: big memory blocks (scrolling, window slides, the tail move of every edit, style changes) go through the REU instead of `memmove` (about 4 to 5 times faster). The REU reads the C64 bus, so the KERNAL ROM is hidden while it reads the bitmap.
- **FTP mount cache**: the Ultimate keeps a downloaded copy of each file read from `/ftp/...` in `/Temp/cache/ftp/` and never refreshes it, even after the file was changed or saved. PlumE now deletes the file's cache entry before it opens it, so the current file is always read. As a safety net, PlumE puts markers before the end of the file image in the REU and, if the load did not overwrite them, stops with a message instead of loading garbage.
- **Save as follows the format with the extension**: if you pick the *RTF* button for a file named `x.txt` (or *TXT* for `x.rtf`, etc.), the name becomes `x.rtf` instead of an RTF text inside a `.txt` file; the usual overwrite question is asked for the new name.
- **Find / Replace window** (*Edit → Find...*, `CTRL`+`F`): sits at the bottom of the screen so the text stays visible above it; a *Find* and a *Replace* line (up to 86 characters each, `Tab`, the cursor keys or a click switch lines, `F4` pastes the clipboard into the line) and four buttons: *Find next*, *Repl.+next*, *Repl. all*, *Cancel*. `Return` is *Find next* on the Find line and *Repl.+next* on the Replace line. The replacement takes the style of the first replaced letter. *Repl. all* shows a progress bar and the number of replacements; after more than 50 the undo history is cleared. *Edit → Find next* and `F8` still repeat the search. The two texts live in low memory the LED/printer code leaves alone; the LED loader no longer overwrites `$07A0-$07FF`.
- **Recent files** (Ultimate only; nothing appears on a plain C64): the last five files opened or saved on the SD / USB / FTP are listed in the *File* menu under *Open*, indented, with long names shortened in the middle. Choosing one loads it from where it was saved. The list is the file `/Flash/config/plume.cfg` (2-byte header + five 128-byte records: shortened name and the full path), so it survives power-off; if the Flash folder is missing the list simply stays empty. It is written only when the order changes.
- **Accented names**: the Open window shows UTF-8 file and folder names (Latin-1 accents, Hungarian *ő ű*, quotes `« »`) with the real letters; other characters show as `?`.
- **Cut / copy / paste keys**: `CTRL`+`X` / `C` / `V` (next to `F6` / `F2` / `F4`), also in the Find / Replace fields (paste). `CTRL`+`C` shares its code with RUN/STOP, so the `CTRL` key is read from the keyboard matrix.
- **Save as**: a name field next to the title (a real line editor with a blinking cursor), no *New...* button; *Save* saves into the folder you are in instead of entering the highlighted folder; the *PLM* / *RTF* / *TXT* buttons change the known extension in the name and typing such an extension presses the button, they no longer re-read the folder. Open and Save as: a single click only selects, a folder or file needs a double click (about 0.6 s).
- **Fixes**: opening a file no longer renames its extension to the format button's; a short read at the end of a small file is not an error; a stale file error is cleared before a document is written; FTP open waits (up to about 20 s) for the Ultimate to download the file; the file error message shows the Ultimate's error code (*FILE ERROR n*; 255 is a timeout).
- **Accented file names**: in *Save as* on the SD / FTP the accented letters of the name (typed with `C=` + letter, or taken from the document name) are written as UTF-8, so the name reads correctly on a Mac or Windows; on a disk they stay ASCII.
- **Palettes**: `docs/palettes/plume-pepto.vpl` and `plume-windows.vpl` are C64 screen palettes in the VICE `.vpl` format for the Ultimate's *Palette Definition* (the colours written into RTF files are unchanged).
- The C stack shrank to 112 bytes (the deepest use measured is about 55) to make room for the new code in the Hungarian edition.
- Memory: the journal, the button drawing, the alignment code and parts of the file loader moved into new overlays (14, 15), the menu texts moved out of the resident texts; the diagnostic input ring was removed.

## 0b. New in PlumE REU 26c

### Menus, colour printing
- **New *Color* menu** between Style and Print: the eight colours with their `CTRL`+`1` … `8` key caps and a `*` at the colour in force.
- **Edit menu**: Undo and Redo are at the top; in the Hungarian edition *Overwrite* moved from the Help menu to the end of Edit (with its `*`). The Style menu no longer shows a stray `*` at RVS on / off and Themes. The key cap font has a `0`.
- **Colour printing** on the C64 Ultimate's virtual printer: a document with colours or RVS is printed through the *PNG COLOR* mode. PlumE sets the printer through the Ultimate's REST API (the LED module, a second copy of it in cartridge bank 63) to *PNG COLOR* (graphics: also *Epson FX-80*, where one 8-pin pass is exactly one text line, so colours never overlap; text: *Commodore MPS*) and back to *PNG B&W* / *Commodore MPS* before the next plain print. Ink changes per pixel column (`ESC r n`): red orange, cyan cyan, purple magenta, green green, blue violet, yellow yellow, black black, white prints nothing; RVS is a bar with the letters cut out (graphics) and just the colour in text mode. Only on an Ultimate, a real printer never gets these codes. The code is in a new overlay 13.
- **Print progress**: a progress bar in the footer during every print (plain and colour, graphics and text).
- Menu texts moved into the menu overlay, freeing resident room.

### Text colours and reverse video (RVS)
The goal was the best result a C64 can give: the screen is a hires bitmap whose colours are stored per 8x8-pixel cell (one ink colour and one paper colour per cell), while the text is proportional, so letters of different colours can fall into the same cell. The rules below make whole words and sentences always come out right, and say honestly where the hardware wins.

- **Colours** are the eight printed on the number keys: `CTRL`+`1` black, `2` white, `3` red, `4` cyan, `5` purple, `6` green, `7` blue, `8` yellow (the same on the C64 and the HUN layout). With a selection they colour it; pressing the same colour again on a selection that already has it takes it back to the default colour. Without a selection the character under the cursor changes (like bold, italic and underline); typing continues in the colour in force. *Style → Plain* removes style, colour and RVS together. The yellow is the real C64 yellow (a greenish olive).
- **Visible on every theme**: each theme has its own table, so a colour that would vanish on the paper is replaced by a visible one: white on the white paper is light grey, black on the black papers is dark grey, red is light red and blue is light blue on the dark papers, and so on (`inkc` in `src/main.c`). The default colour is the theme's text colour.
- **Reverse video (RVS)**: `CTRL`+`9` is RVS on and `CTRL`+`0` RVS off, as printed on the keys (also *Style → RVS on / RVS off*). The background takes the text colour (or the theme's text colour if there is none) and the letters take the paper colour, like the real C64 RVS. The spaces between RVS words are filled too, so a phrase is one continuous bar. The bar ends where the last letter ends (the pixels up to the cell edge are set to the paper colour).
- **Selection of RVS text**: a reversed selection of RVS text would look unselected, so the RVS part of a selection blinks at the cursor's speed while the non-RVS part stays steadily selected (a selection without RVS text does not blink).
- **Colour per word** (the compromise, in detail): a cell has one ink colour. (1) When a word of another colour follows a space and its first letter would fall into the same cell as the last letter of the previous word, the space grows up to the next cell edge (0 to 7 pixels, 1 to 2 on average, only where the colours differ). It is still one space character in the text; line breaks, the cursor, mouse clicks and the selection follow the same rule, and printing does not stretch. (2) The punctuation `. , ; : ! ? ' " ) -` right after a letter takes the colour of the word in both of its cells (a comma that straddles two cells is not half and half), and the stretching comes after it. (3) **Inside a word** nothing is done: if the colour changes in the middle of a word or letters are coloured one by one, neighbouring letters share cells and the letter covering most of the cell's pixels wins it (the later one if equal), so the colours bleed into each other but a coloured letter never disappears. This cannot be fixed without moving the letters onto cell edges, which would spoil the proportional text.
- **RVS keeps only bold**: one byte of the text stores the whole state (style, colour, RVS); 18 codes are left for the RVS states, so inside RVS text italic and underline are not kept (applying them does nothing there).
- **Cursor**: the block cursor over a stretched space covers the stretch too, since that is where typed text goes. Over an RVS letter the cursor's colours are swapped (the block takes the paper colour, the letter the bar's colour), otherwise a block in the bar's colour would vanish into the bar.
- **Files**: PLM2 and PLM3 keep the colours and RVS (the markers are in the text, the old marker bytes stay valid, so existing files open unchanged; a file that uses colours or RVS cannot be shown correctly by an older version). RTF writes `\colortbl` with the eight colours, `\cfN`, and RVS as `\highlightN` with a white `\cf2`. It reads `\colortbl`, `\cfN` and `\highlightN` / `\cbN` (any RGB colour is mapped to the nearest of the eight; `\cf0` is the default colour; a highlight becomes RVS). Plain text has no colours.
- **Keys moved**: the typographic punctuation (`„` `”` `“` `‘` `’` `–` `—` `•`) is now on `C=`+`1` … `8` (C64 layout) and `Shift`+`C=`+`1` … `8` (HUN layout); the key click on/off is only in the menu (*? → Key click*), `CTRL`+`9` is RVS now.
- **Open greys out what does not fit**: the file requester no longer uses a fixed 15 MB limit for SD files; it compares the exact file size with the room the REU really has (REU size minus the reserved area: 960 KB for a REU of 2 MB or more, 128 KB for a smaller one). A `.plm` file must fit as it is, an `.rtf` needs its size plus 8 KB, any other text file twice its size plus 8 KB (the SD file is copied into the REU next to the converted text). With a 2 MB REU, for example, a 1.2 MB `.plm` is greyed out.
- **Faster Open**: the `*` marking files that have a quick save no longer costs a request per file. The file requester takes it from the directory listing it reads anyway (names of the `.bck` files seen before and on the page; only files whose extension sorts before `.bck`, or that have none, are still checked one by one on the SD / USB). On a drive the whole directory is read once, so no `$0:NAME.BCK` request per file any more. On the mounted FTP servers (`/ftp/...`) every file request takes 0.4 to 0.8 s, so the sizes there are not asked before the list is shown: the list appears at once with `?` sizes, and the sizes (and the grey-out of files that do not fit) fill in row by row in the background. The background work only starts after 0.75 s without input (mouse, key, wheel), waits 0.25 s between rows and does not start while a key is waiting, so clicking, scrolling and typing stay responsive; a click or wheel pulse that falls inside a row (0.5 to 1 s) is caught by an IRQ routine and replayed afterwards (a double click inside one row counts as two clicks).
- **Menu → Themes**: the old *Style → Colors* menu item is now called *Themes* (it switches the colour themes).
- **Fixes and internals**: closing a menu keeps the colours of the lines it did not hide; the window-sliding and style code moved into two new overlays (11 and 12, in free cartridge banks), which also freed room in the resident part.

## 0a. New in PlumE REU 26b

### New features and changes
- **Drive button**: the IEC drive button of the file requester reads `D 8` ... `D 11` (was `U08` ... `U11`), which is easier to understand and fits in the large font too.
- **Empty drive**: a drive without a disk shows `No disk in drive N` in the list header instead of `65535 blocks free` (French build: `Pas de disque, unite N`).
- **Keyboard menus**: RUN/STOP opens the menu bar (File menu first, first item highlighted); Left / Right switch between the menus, Up / Down move through the items, Space or Return choose the item, RUN/STOP closes the menu again. The selection is kept, so Cut, Copy and Paste work from the keyboard menu. *Reload file* and *Restore from .bck* are only reachable from the menu; the `RUN/STOP`+`RESTORE` and `Shift`+`RUN/STOP`+`RESTORE` key combinations are gone (RUN/STOP now opens the menu bar, and RESTORE alone is Undo, `Shift`+`RESTORE` Redo).
- **Selection from the keyboard**: C= plus a cursor key extends the selection in the direction of the key (C= + Shift + cursor goes up or left), it repeats while held, and moving back along the same path shrinks it again until it disappears. The character where you started always stays selected, also when you reverse direction across the start, and the cursor keeps blinking during the selection (the bar sits between two characters; the blinking position is not part of the selection). It works in both keyboard modes (`HUN` and `C64`): the cursor keys are read from the keyboard matrix, the other C= letter combinations are untouched.
- **B / I / U without a selection** changes the character under the cursor (the one before it at the end of a line or the document) instead of only the typing style.
- **Open button**: a click in the file requester only selects the row (grey background); the *Open* button (*Save* in Save as, *OK* in the delete picker), a second click on the selected row, Space or Return (not in Save as) opens it. Folders work the same way.
- **File requester from the keyboard**: Up / Down move a highlighted row through the list (paging at the ends), Space or Return open the highlighted file or folder (in Save as, Return still means *New...*), RUN/STOP cancels.
- **Key caps in the menus**: the shortcut column shows small rounded black key caps (`[F1]`, `[RESTORE]`, `[SHIFT]+[RESTORE]`, `[CTRL]+[<]` ...) drawn with a tiny 3x5 pixel capital font, the same in the small and the normal font; the menu is narrower. The Undo / Redo entries show `RESTORE` and `SHIFT+RESTORE` (`Ctrl+Z` and `Ctrl+Y` still work).
- **Three new Edit menu items** for keys that had no menu entry: *Delete forward* (`SHIFT+HOME`), *Line start / end* (`HOME`) and *Tab (4 spaces)* (`CTRL+I`).
- **File requester redraw**: entering a folder redraws only the list, and switching drive, place (*D* / *C64U*) or format (*PLM* / *RTF* / *TXT*) redraws only the button row and the list; the whole requester and the editor behind it are no longer repainted.
- **Tabs on import**: an RTF `\tab` and a tab character of a text file become four spaces, like the Tab key (CTRL+I, or the pound key in the Hungarian layout); before they were one space.
- **Quick save warning**: *New* and *Open* ask `Only quick saved (.bck). Save the whole file now?` when the document is not changed since the last F1 but its changes live only in the `.bck` (also right after opening a file that has one). The buttons read *Save* (saves the whole file first) and *No save* (or RUN/STOP; goes on without it, the `.bck` keeps the changes).
- **Typographic punctuation**: eight new characters in both fonts (codes 182-189): `„` `”` `“` `‘` `’` `–` `—` `•`. They are typed with `CTRL` + `1` ... `8` in both keyboard modes (since 26c: `C=` + `1` ... `8`, `Shift` + `C=` + `1` ... `8` in the HUN layout) (the straight `"` and `'` stay on Shift+2 and Shift+7). In the small font the hyphen, the en dash and the em dash are 3, 5 and 7 pixels wide, in the normal font 6, 7 and 8. RTF import reads `\endash` `\emdash` `\bullet` `\lquote` `\rquote` `\ldblquote` `\rdblquote`, the Windows-1252 bytes `\'84` and `\'91`-`\'97`, and `\uN`; RTF and text export write them back as `\uN?` and UTF-8, and on the printer they become `"` `'` `-` `*`. Double-clicking a word no longer includes them.
- **Style limit message**: a style change (B / I / U / Plain) on a selection that does not fit into the RAM window (about 2500 characters) says `Selection too big (~2500).`; copy, cut, paste and delete work on any size. Styling a huge selection (a whole novel) is left for a later release.
- **Pound key**: in the Hungarian layout the `£` key types `€` (as on the C64 keyboard layout) instead of a Tab; the Tab is `CTRL`+`I` (and the Edit menu entry).
- **RUN/STOP in the Help menu**: *Menu (on / off)* with a `RUN/STOP` key cap teaches how to open and close the menu bar from the keyboard; it carries the `*` mark (the menu is on while you see it), and choosing it only closes the menu.
- **Pressed controls are visible**: the scroll bar thumb turns black while it is held (dark blue in the blue colour theme, where it is black anyway), and the file picked in the file requester keeps a highlighted background while it loads or the folder opens.
- **`*` in the file requester**: a file that has a quick save (`.bck`) is marked with a `*` at the left edge of the list in Open and Save as, on the C64U (SD / USB, probed by opening `NAME.bck`) and on IEC disks (a filtered directory read `$0:NAME.BCK` per visible row).
- **Build id**: the About box shows `26b #<git hash>` (a `+` after the hash means the sources had uncommitted changes), so you can tell which build is running; `make` writes it to `build/build.h`.
- **Version**: the About box and the cartridge file names say 26b.

### Fixes
- **Graphics printing**: the line buffer was not cleared between lines (REU build), so the lines piled up into a black page. Printing now also uses the current font: a document in the small font is printed small (more characters per line).
- **Window sliding**: the window slides forward when the bottom of the screen is within 4 lines of its end and back when the top is within 3 lines of its start (it was 8 and 6), keeps 3 lines above the screen, leaves 400 bytes free (was 800), and if no line can be dropped it fills the window up to its free-space limit instead of stalling. With a small window or long dense lines the cursor could stop for good in a long document (and the click under the scroll bar did nothing); checked on a 180 KB document with 300 steps down, 100 up and both page clicks.
- **Stale paging arrow**: after reading a drive without a disk the file requester kept showing the *more files* arrow of the previous list.
- **Style indicator**: with the cursor on the first letter of a bold, italic or underlined run the B/I/U indicator showed plain text until the cursor moved to the second letter. It now shows the style of the character under the cursor (the cursor sits before the style marker; the indicator looks past it).
- **C= + cursor selection**: the KERNAL's own cursor code (`$9D` / `$91` ...) leaked through while C= was held and cleared the selection, so it restarted at the cursor (mostly going right and down, more often at 1 MHz); those codes are now dropped while C= is down. The selection also no longer restarts when the window slides forward during the selection.
- **1351 mouse and C=**: the keyboard matrix is scanned once per jiffy, because writing `$DC00` also flips the SID POT port select, which made a 1351 mouse in port 1 jump while C= was held.
- **RESTORE during bitmap drawing**: `_nmi_off` also sets the RAM NMI vector (`$FFFA/B`), so RESTORE cannot jump into garbage while the KERNAL ROM is banked out.
- **C= released first**: after C= + cursor selection, letting go of C= while the cursor key is still down no longer clears the selection (the KERNAL's plain cursor codes are dropped until the key is up).
- **Pointer first row**: on a C64 Ultimate II+ (firmware 3.14) one 256-byte REU read wrote a stray byte to `$C000`, the first byte of the pointer sprite, which drew an extra horizontal line in the first row of the pointer or the hourglass. The main loop now restores that byte on every pass, and the hourglass has an empty top row so that both pointers start with the same byte. The stray write also happens in 26a, so it is not caused by the long names; it was not seen on a C64 Ultimate (firmware 1.2.1).
- **Memory**: the C stack is 256 bytes (was 384; the deepest use measured is under 64 bytes), which gives the program 128 bytes more; there is a tenth overlay (cartridge bank 58) for the next features.
- **Window size**: the RAM editing window is 3250 bytes as in 26a. The room for the new code came from moving rarely used functions (`home_end`, `pos_at_mouse`, `new_doc`, `sprites_init`, `sb_ink`, `hun_toggle`) to overlay 8, the 256-byte stack and the menu moving to overlay 10.

## 0. New in PlumE REU 26a
- **Name and version**: PlumE REU 26a. The About box shows the name, version, authors (Plume: LABBEJ27, PlumE: Norbert Makk, HU keys: mkckOner) and the font credit; the *E* of the **PlumE** label at the top right has its own colour in each colour theme.
- **C64 Ultimate file system**: Open, Save, Save as and Quick save work on the SD card, USB, Flash and the `/ftp/` entry (mounted FTP servers) through the Ultimate's command interface (UCI, DOS target), with a small module (`src/sd.s`) that lives at `$C700` and is copied from cartridge bank 61 at startup. A 250 KB RTF opens in about 12 seconds instead of minutes over the IEC serial bus. Plume checks at startup that the Ultimate's DOS target answers; if not (old firmware, not a C64 Ultimate) the *C64U* button is not shown and everything works on the disk as before.
- **Three formats**: `.plm`, `.rtf` and `.txt` (UTF-8, LF). Open recognises the format from the content. Save and Quick save keep the document's own format and place. Saving as text warns when the document has formatting and then removes it from the screen and from memory, so the document is exactly the file.
- **One file requester** for Open and Save as, with *Disk* / *C64U* place buttons and *PLM* / *RTF* / *TXT* format buttons (the document's current choice pressed, RTF for a new document). Folders with `..`, the last folder is remembered, long names are shortened in the middle with `~`, the Plume `.bck` files are hidden, a name typed without an extension gets the format's extension (on disk at most 12 characters without one), and replacing an existing file asks first. The *File* menu is shorter: New, Open, Reload, Restore .bck, Quick save, Save, Save as.
- **New look**: flat panels with a thin outline and a shadow, bevelled buttons, a list box with scroll bar, redesigned file requester and About box, a colour accent per colour theme.
- **Small font** (*Style → Small font*, on by default): a hand-drawn proportional font with one-pixel strokes and composed accents (Hungarian, French, Danish), about 60 to 72 characters per line. `tools/mkfont_small.py` builds it, `tools/fontbin.py` makes the normal font's binary; both live in cartridge banks 60 and 59 and are copied over the program's font table (`font_load` in `src/reu.s`) without any change to the drawing code. Bold uses a gap-preserving smear for it, and printing always uses the normal font.
- **Exact line numbers**: a background index (cartridge overlay 9, checkpoints every 2 KB in the REU) lays the document out while idle and never blocks typing; after a jump or an edit the number is marked `~` until the index reaches the window. The status line shows `Line N/total` (just `L` with the normal font). `next_line_asm` got a second entry for any buffer.
- **File requester**: mouse wheel scrolling, only the list is redrawn when scrolling or paging, the directory read stops as soon as the page is complete, sizes in K/M/G, SD files over 15 MB are greyed out, the *Disk* button cycles through IEC units 8 to 11 (`U08` ... `U11`), an hourglass pointer shows while the C64U is being read.
- **Status line**: `char` for 0 and 1, `chars` otherwise; the B/I/U indicator now follows a style applied to a selection at once.
- **Build**: `make` builds only the PlumE REU editions; the original-edition cartridges are built explicitly (`make build/plume-XX.crt`) and no longer get new features. Overlay area 3840 bytes, new overlay 9.
- **Long paths and names on the C64U file system**: names up to 63 characters (was 35; the SD module's variables and its 84-byte command buffer were rearranged, the buffer now sits in the free gap after the line tables) and paths up to 255 characters (was 47): the long path lives in RAM under the I/O area and is walked one folder at a time with relative CHANGE_DIR commands; a path of up to 63 characters is still sent in one piece. Names longer than 63 characters are greyed out. (A cc65 optimiser bug turned `buf[i++] = c` on a constant-address array into `buf[i+1]`; the affected loops use `buf[i] = c; ++i`.)
- **RTF `\ansicpg1250`**: the Hungarian letters ő Ő ű Ű (`\'f5` `\'d5` `\'fb` `\'db` in Windows-1250, which differ from Windows-1252) are read correctly when the RTF header declares `\ansicpg1250`.
- **Quick save on the SD card** retries once if the UCI reports an error, and a stale SD error no longer counts (the `.bck` header uses the input buffer instead of its own 13 bytes).
- **Small font**: Ű and Ő have two straight accent rows with a gap above a four-row letter.
- **Binary files**: Open warns when a file looks binary (a NUL byte, or more control characters than a sixteenth of the first 256 bytes); if the user goes on, the file opens as text with no name, so Save asks for a new name and the original is never overwritten.
- **Fix**: DIR entries of the file requester could show a number (a stale pointer write after the size lookup).
- **Fix**: the quick save signature end sample was read from a wrong REU address (cc65 truncates nested `?:` on 32-bit values), so a valid `.bck` could be rejected on the next session. New `PBK3` format; `PBK2` files are still read (by length); a `.bck` that does not match asks whether to apply it anyway.
- **LED time-out**: if the Ultimate's HTTP target does not answer in time, Plume stops trying for the rest of the session instead of freezing for seconds at each colour change.
- **Layout**: the line tables are limited to 520 lines per window (was 950) to make room for the SD module; overlays 7 (file requester) and 8 (menus, styles) were added.

## 1. REU edition: big documents
- **Documents in the REU**: 24-bit positions, up to ~15 MB of text; a sliding window in RAM loads automatically while editing (the original limit was 20,000 bytes). PLM3 format for documents over 64 KB.
- **RTF import and export**; the RTF name, the title and F1 save back to the same RTF file.
- **Unified Open**: one Open recognizes the format from the content; saving keeps the file's own format (see section 0 for the three formats).
- **Scrollbar** over the whole document; clicking above/below the thumb pages (repeats while held), dragging jumps anywhere.
- **Find across the whole document** (F8 = next), including distant matches.
- **Clipboard in the REU (256 KB) and document-wide selection**: *Select all* selects everything; cut, copy, paste and delete work on huge selections. A delete beyond the undo capacity asks for confirmation.
- **Chunked printing** for large documents.
- **File requester** (Open, Save as): one column, block sizes, free blocks, paging every 13 files; **capacity check before saving**; **disk-full dialog** (delete a file or swap the disk, so a save cannot silently fail).
- **Progress bar** in the status line during load and save (Plume files, RTF, quick save).
- **Line numbers**: after a jump the number is an estimate and is marked `~` (smoothed bytes-per-line estimate); exact again at the start of the document.
- **Overlay system**: RTF, printing, quick save, undo, clipboard and file I/O live in separate cartridge banks and load into a shared RAM area; the LED code is in bank 62.
- `tools/c64u/Loadfromc64u.sh`, `Savetoc64u.sh` (d81 images to and from a C64 Ultimate), `tools/reutest` (test scripts), `tools/uci_http.s`.

## 2. Editing features
- **Undo / Redo**: CTRL+Z / CTRL+Y, RESTORE / Shift+RESTORE, Edit menu. Step by step (each typed letter is one step; a paste, a cut or a huge delete is one step), back to the start of the session and across saves; 256 KB journal, 256 KB of deleted text, 40,000 records, 4096 redo steps (smaller on REUs under 2 MB). Edits restored from a `.bck` can be undone too.
- **Quick save (F1)**: a `.bck` journal (position, delete and insert records, typing and backspace coalesced), base file verified by a signature (length plus a checksum of 3 samples), restored automatically on open, deleted by a full save, if it does not match the file the user is asked whether to apply it anyway (`PBK3` format; `PBK2` files are still read, by length only). Fixed: the signature's end sample was read from a wrong REU address (cc65 truncates nested `?:` on 32-bit values), so a valid `.bck` could be rejected on the next session.
- **RESTORE keys**: RUN/STOP+RESTORE reloads the file from disk without its `.bck`; Shift+RUN/STOP+RESTORE reloads it with the `.bck` (also in the File menu). RUN/STOP+RESTORE no longer drops to BASIC.
- **Double click** selects a word, **triple click** a sentence.
- **Insert/overwrite mode** (Shift+INST/DEL) with an I/O indicator in the status line.
- **Key click** (SID click on typing, Return and delete), CTRL+9 or the `?` menu.
- **Mouse wheel** with accelerating scroll and a startup wheel-sensitivity setting.
- **Menus** now contain every function that also has a key: Undo/Redo, Revert / Restore .bck, Themes, Key click, Overwrite. RUN/STOP closes every dialog.
- **Inverse block cursor** (blinking block over the character, two sprites) and **four color themes**, switched with CTRL+← (the zero key in the HUN layout) or Style → Themes.

## 3. C64 Ultimate extras
- **LEDs follow the theme** (keyboard and LED strip, via the UCI HTTP target; UCI presence check); F-key-friendly colors (green: Chartreuse + Bright, blue: Indigo + Bright).
- **Keyboard LED shows the save state**: lit while there are unsaved changes, off once saved (synced with an idle delay).
- Sprites off during disk I/O, so JiffyDOS stays fast.

## 4. Hungarian (HUN) keyboard layout
Alongside the original C64 layout: positional Hungarian layout built from KERNAL tables, QWERTY (Y and Z as printed), accents, `,` `.` with Shift giving `<` `>`, `?` on Shift+slash; toggle with C=+Space or the menu, with a status-line indicator; **Tab**; **Home/End** (CLR/HOME = line start, or line end if already at the start); **forward delete** (Shift+CLR/HOME) with key repeat in both layouts. The `C=` layer gives the original C64 key-top symbols (C=+1…9, C=+ü/ó/ű = `+ - =`, C=+ö/↑/£ = `0 ^ £`, C=+← = the C64 arrow, a new glyph), C=+Shift+é/á = `[ ]`, and the underscore is C=+Shift+-.

## 5. Bug fixes
- **Dropped keystrokes**: the 8-bit jiffy difference in `read_key` wrapped around and flushed the key buffer for about 6 frames every ~5 seconds (about 1 key in 50 lost); now a countdown (`joy_hold`).
- **Flicker** of the status line and the typed line: line and status drawing is buffered (LINEBUF).
- **Scrollbar thumb**: no flicker (redrawn only when needed), no smear when scrolling (row-by-row scroll excluding column 39), returns after a menu closes, no longer grows when a line is added at the bottom.
- **Scrolling stall**: the sliding window follows the top and bottom of the screen instead of a fixed 25–30 lines.
- **End of document reachable** after jumping to the scrollbar bottom or after a search; full redraw. **Distant find**: corrected offset and full redraw after the window moves.
- **RTF save length**: the 16-bit length is fixed, so the whole document is saved. **cp1252 0x80–0x9F characters** load correctly (a cc65 `?:` truncation bug).
- **Menus**: an empty cell row above and below the items; the "tail" of the bottom-right window shadow is gone. The **title** is always redrawn after saving.
- **Key buffer flush after scrolling**, so keys no longer keep repeating. **C=+Space toggle** waits for the key release. **Forward delete repeat**: KERNAL repeats code 0x7F every frame (one press deleted five characters); it now uses code 0x94, which repeats like backspace.
- **A loaded file starts clean**: no asterisk, no keyboard light.
- **Find box garbage**: the LED code used the cassette buffer as scratch space and overwrote the search text; it now lives at `$02D0`.
- **Memory**: print buffer moved to unused screen RAM (`$0540`), stack 0x200 → 0x180 (fixed BSS overflows); the PLM1 reader was dropped from the REU builds (standard builds still read it); `ROWBASE` is a shared function and the `WORDCH` macro became functions.
