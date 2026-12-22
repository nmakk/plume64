# PlumE 26f-U

**A graphical word processor for the C64 Ultimate: pictures, tables that calculate, and colour printing, at 64 MHz.**

> 📖 **[Read the User's Manual (PDF)](https://github.com/nmakk/plume64/blob/upic/docs/manual/PlumE-26fU-Manual.pdf)**: 78 pages, from setting up to pictures, tables, formulas and printing, step by step with examples. Also as [chapters on GitHub](docs/manual/README.md).

PlumE 26f-U is the edition for the **C64 Ultimate only**. Its own engine (Upic) draws every pixel with the CPU at 64 MHz: sixteen colours per pixel, smooth scrolling and no colour clash. It opens and saves RTF, plain text and its own PLM format from SD card, USB, Flash, FTP and disk, and it boots straight from a cartridge file.

![PlumE 26f-U: a picture with text beside it and a table with formulas](docs/images/upic-26f-hero.png)

> **Beta.** Testers are welcome: please report problems in the [issues](https://github.com/nmakk/plume64/issues). Keep a copy of important documents.

## What it can do

- **Writing:** proportional letters in two sizes or fixed width, bold, italic, underline, eight text colours, reverse video, four alignments, four colour themes, find and replace, undo and redo.
- **Pictures:** PNG, JPEG, Koala and Art Studio files, fitted into 160 x 100 pixels in the 16 C64 colours, with the text flowing beside them.
- **Tables:** up to 10 columns; rows and columns can be inserted and deleted, and the cells wrap their text and grow.
- **Formulas:** `=B2*C2`, `=SUM(ABOVE)`, `=ROUND(D6*27%;0)`, with `SUM`, `AVERAGE`, `MIN`, `MAX`, `COUNT`, `PRODUCT`, `ROUND`, `INT`, `ABS`, `SIGN`, `MOD`, percentages and powers, up to 3600 billion.
- **Hungarian and English spell checker:** a red wave under the words it does not know; you can add your own words. Both word lists are inside the cartridge file.
- **Files:** RTF, plain text, Markdown (the basic set) and its own PLM format. Pictures, tables and formulas are saved for Word and read back. *Show plain text* shows the codes behind the formatting (the RTF source, the Markdown) to edit them directly.
- **Printing:** text, tables and pictures, in colour on the Ultimate's virtual printer; choose the pages, see the time needed, and the page number in the status bar.
- **Mouse and scrolling:** smooth scrolling (or, with *Soft scroll* off, instant jumps), exact page up / down, the wheel, selecting by double and triple click, and a scroll bar that follows the real height of the document.
- **Prefs menu:** every setting in one place, remembered between starts. The menus grey out what the document's format cannot hold.

The history of the changes is in [CHANGES.md](CHANGES.md).

## Quick start

You need a **C64 Ultimate (U64 / C64U)** with **64 MHz turbo** and the **REU enabled**. Set the REU to **16 MB**: pictures and the spell checker need it. The cartridge file is a large one (1.5 MB, type Megabyter) and needs a firmware that supports it; it was tried with firmware 1.2.1.

1. Copy [`plume-26fU.crt`](dist/plume-26fU.crt) and [`plume-26fU.cfg`](dist/plume-26fU.cfg) to the same folder on the SD card or USB drive. Both are also attached to the [release](https://github.com/nmakk/plume64/releases/tag/v26fU).
2. Run the `.crt` from the Ultimate's file browser. Newer firmware loads the `.cfg` with it; with older firmware load the `.cfg` first.
3. To see what it can do, open [`docs/showcase-26fU.plm`](docs/showcase-26fU.plm), the document in the picture above.

The `.cfg` makes three settings under *U64 Specific Settings*. You can also make them by hand:

| Setting | Value |
|---|---|
| Turbo Control | C64U Turbo Registers (the factory default is Off) |
| CPU Speed | 64 |
| Badline Timing | Disabled |

**The video mode has to be a 50 Hz one** (*System Mode*: PAL). In PAL-60 or NTSC the program shows a message and waits until you change it.

**If the picture wobbles or the letters break**, Turbo Control has another value. **If the picture is cut off or shifted**, move it with `CTRL`+`F1` / `F3` (up / down) and `CTRL`+`F5` / `F7` (left / right); the position is saved automatically.

The menus are in English and the keyboard layout is Hungarian; `C=`+`Space` switches to the C64 layout. For other C64s and languages use PlumE REU 26d (branch [`main`](https://github.com/nmakk/plume64/tree/main)).

## How it works

### Pictures

**Edit > Insert image...** opens the file window. Choose a **PNG, JPEG, Koala or Art Studio** file; the type is recognised from the contents. The picture goes into a new paragraph at the cursor.

- It is converted to the 16 C64 colours and scaled down to fit 160 x 100 pixels. A smaller picture keeps its size.
- The **paragraph's alignment** places it: left puts the text at its right, right puts the text at its left, and centre puts the text below.
- It behaves like one character: the cursor steps over it, and one Backspace removes it.
- A document can hold up to 95 pictures. A picture cannot go into a table cell.
- A large JPEG takes a while (about 15 seconds for 800 x 600). Progressive JPEG and interlaced PNG files are not read.

### Tables

**Table > Insert table...** asks for the size: cursor left / right sets the columns (1 to 10), up / down the rows, and `RETURN` inserts it.

| Key | In a table |
|---|---|
| `CTRL` alone, or `CTRL`+`I` | next cell (with `SHIFT`+`CTRL`+`I`: the previous one) |
| cursor keys | through the text and from cell to cell |
| `RETURN` | recalculates if needed, then moves down |
| `SHIFT`+`HOME` | start of the cell, then its end |

- Text wraps inside its cell and the row grows with it, up to 24 lines.
- The *Table* menu inserts and deletes rows and columns, and deletes the table.
- A selection that starts in a cell stays in that cell: cut, copy, paste and colours act on that cell only.
- The status bar shows where you are: `B3 from A1-F3` is cell B3 of a table that goes from A1 to F3.

### Formulas

Start a cell with `=`. Columns are A to J and rows are counted from 1, as in a spreadsheet. Capital and small letters are the same. Formulas can be combined: `=ROUND(SUM(ABOVE)*27%;0)`.

**Operators**, the strongest first:

| Operator | Meaning | Example | Result |
|---|---|---|---|
| `( )` | brackets | `=(2+3)*4` | 20 |
| `^` | power; the exponent is a whole number from 0 to 255 | `=2^10` | 1024 |
| `%` | percent | `=200*27%` | 54 |
| `-` | negative number | `=-3+5` | 2 |
| `*` `/` | multiply, divide | `=10/4` | 2,50 |
| `+` `-` | add, subtract | `=7-2,5` | 4,50 |

**Functions for many cells.** They take one or more items, separated by `;`. Empty cells and text are left out.

| Function | Meaning | Example | Result |
|---|---|---|---|
| `SUM` | sum | `=SUM(2;3;4)` | 9 |
| `AVERAGE` | average | `=AVERAGE(2;3;4)` | 3 |
| `MIN` | the smallest | `=MIN(2;3;4)` | 2 |
| `MAX` | the largest | `=MAX(2;3;4)` | 4 |
| `COUNT` | how many numbers | `=COUNT(2;3;4)` | 3 |
| `PRODUCT` | all multiplied together | `=PRODUCT(2;3;4)` | 24 |

**Functions for one number:**

| Function | Meaning | Example | Result |
|---|---|---|---|
| `ROUND(x;n)` | rounded to `n` decimals | `=ROUND(1234,567;0)` | 1235 |
| | `n` below 0: to tens, hundreds, thousands | `=ROUND(1249;-2)` | 1200 |
| `INT(x)` | the whole part | `=INT(7,99)` | 7 |
| `ABS(x)` | without its sign | `=ABS(-3)` | 3 |
| `SIGN(x)` | 1, 0 or -1 by the sign | `=SIGN(-3)` | -1 |
| `MOD(x;y)` | the remainder of x / y | `=MOD(17;5)` | 2 |

**Cells:**

| Type | Meaning |
|---|---|
| `B2` | one cell |
| `B2:D5` | a range |
| `B2;B4;D2:D5` | a list, in the functions for many cells |
| `ABOVE` `BELOW` `LEFT` `RIGHT` | every cell in that direction, as in Word: `=SUM(ABOVE)`, `=PRODUCT(LEFT)` |

**Numbers** can be typed as `1250,5` or `1250.5`, and in a cell also as `1 250`, `1.250.000` or `50 000 Ft`. In a cell a point before exactly three digits separates thousands, so write decimals with a comma. Between numbers in a list use `;`, because `2,5` is one number.

- The cell shows the **result**, rounded to two decimals (`42,50`; whole numbers without decimals), up to 3600 billion. Inside, four decimals are kept, so a long chain of powers (compound interest) is not exact to the cent. Click the cell to see and edit its formula.
- The table is worked out when you leave a changed cell, on `RETURN`, when a document is opened, before printing, and with **Table > Recalculate**. The pointer is a small calculator meanwhile.
- `?` means an error: a mistake in the formula, a division by 0, a number that is too large, or cells that refer to each other. `#` means that the result is too wide for its column.
- Word's `IF`, `AND`, `OR`, `NOT`, `TRUE`, `FALSE`, `DEFINED` and comparisons are not supported: they show `?`.

### Spelling (Hungarian and English)

**Prefs > Spelling** switches the checker on and chooses its language; the menu shows it on the right (**HU** or **EN**), and the program remembers both. Words that are not in the list get a **red wave**. The check runs while you are not typing or scrolling.

- Choosing the item again moves on: off -> the language of your keyboard layout (HUN: Hungarian, C64: English) -> the other language -> off. Changing the layout later does not change the language.
- The English list has about 150,000 words in American and British spelling (*color* and *colour* are both right). Words with an apostrophe are checked in parts (*don't*, *Peter's*).
- Switching the language copies its list from the cartridge into the REU in the background, while you are not typing or scrolling; the red waves appear when it is in.

- The word at the cursor is left alone until the cursor leaves it.
- Names (a capital letter inside a sentence), abbreviations in capitals, words with digits, web addresses and formulas are not marked.
- **Edit > Learn word** (`CTRL`+`W`) adds the word at the cursor to your own words. Only that form is added: after `kukutyin`, `kukutyinban` is still marked.
- Your words are in `/Flash/config/plume-words.txt` (English: `plume-words-en.txt`), a text file with one word a line. You can edit it with PlumE; a word you delete is forgotten at the next start.
- It is a word list, not a grammar checker: rare but correct words can be marked, and a wrong word that happens to be another word is not.

### Files: which format to use

| Format | Keeps | Use it for |
|---|---|---|
| **PLM** | everything, including pictures and tables | your own documents |
| **RTF** | text, styles, colours, alignment, pictures, tables, formulas | Word, LibreOffice and other programs |
| **TXT** | the text only (UTF-8) | plain text |
| **MD** | the text, bold and italic (see [Markdown](#markdown)) | Markdown editors, notes, GitHub |

- The format is recognised from the contents when a file is opened. *Save* keeps the format and place; *Save as* has PLM / RTF / TXT / MD buttons.
- A file with another ending (`.doc`, `.log`, ...) keeps its name and is saved as plain text.
- *Save as* TXT warns that the formatting is lost; *Save as* MD from another format warns that colours, tables and pictures are lost. Both can be cancelled.
- In RTF a table is a real table and a formula is a Word field. A table made in another program is read with columns of equal width.
- **Quick save** (`F1`) writes only the changes to a `.bck` file next to the document, and they are restored when you open it. It does not hold the data of newly inserted pictures: use *Save* after inserting one. *Prefs > Autosave* does a quick save by itself when you pause.
- Files come from the Ultimate's file system (SD, USB, Flash, FTP) or from disk drives 8 to 11. Recent files are in the *File* menu.

### Markdown

PlumE reads and writes the **basic Markdown syntax** (John Gruber's original set, which every Markdown program understands):

| Element | In PlumE |
|---|---|
| `**bold**`, `*italic*`, `***both***` | shown as bold / italic; written back the same way |
| `# Heading`, `## H2`, `### H3` | shown as a bold line (saved back as `**bold**`) |
| `\*` (escape) | a literal `*`; `*` and `\` in the text are escaped when saving |
| `> quote`, `- item`, `* item`, `1. item`, `` `code` ``, `---`, `[link](url)`, `![alt](img.png)` | kept as they are, as plain text: opened and saved unchanged |

The **extended syntax** (tables, fenced code blocks, footnotes, strikethrough, task lists, highlight, sub- and superscript) is not interpreted: such lines stay plain text. In a Markdown document the menus allow only bold and italic; colours, underline, reverse, alignment, tables and pictures are greyed out.

### Menus and preferences

- **Prefs** menu: About, HUN / C64 keys, Key click, **Soft scroll**, Screen position, **Show plain text**, Themes, Small font, Fixed width, Spelling, Overwrite, **Autosave**. Every setting is saved in `/Flash/config/plumeu.cfg` and comes back at the next start, also when it was changed with a key.
- **Soft scroll** (on at first start): smooth gliding. Off: page up / down, the scroller and the wheel jump at once, and the cursor's line steps are instant.
- **Show plain text**: the codes behind the formatting as plain text - the RTF source of an RTF document, the Markdown of an `.md` - which you can edit and save as they are; off, the formatting comes back. For a TXT file it is always on.
- The menus follow the document's format: PLM, RTF and a new document can use everything; Markdown only bold and italic; plain text no formatting. What is not possible is greyed out, and its keys do nothing.
- **Autosave** (on at first start): about 30 seconds after the last key, click or scroll, a document with a name and unsaved changes gets a *Quick save* (the classic screen shows for a moment). An *untitled* document is never saved by itself.
- *Edit > Learn word* (`CTRL`+`W`) adds the word at the cursor to your own word list.

### Printing

![A page printed in colour, from a simulation of the Ultimate's virtual printer](docs/images/upic-26f-print.png)

*The document above as a colour page (simulated print output).*

| Print menu | What it does |
|---|---|
| **Graphics** (`CTRL`+`P`) | the page with its fonts, styles, alignment, tables and pictures |
| **Text**, **Wide text** | fast text with the printer's own letters, always black and white |
| **U: Eject page** | finishes the page on the Ultimate's virtual printer, so its file is written (each print now does this by itself at the end) |

**Choosing the pages.** A print first counts the pages, then asks which ones to print:

```
Select pages to print
FROM: 1   ->   TO: 12   (of 12)
Time needed: 17 min              left/right: from/to
                                 up/down: -/+
```

- `←` / `→` (or a click) chooses FROM or TO; `↓` increases the chosen number, `↑` decreases it. `RETURN` or *OK* prints, `RUN/STOP` or *Cancel* stops.
- The time is an estimate for the chosen pages: about 1 second a line for graphics in black and white, a little more in colour, and a tenth of a second for *Text*.

**How a page is laid out.**
- *Graphics*: 88 lines a page. No line is cut by a page end, and a picture is never split: if it does not fit, it starts on the next page.
- *Text* and *Wide text*: 60 lines a page.
- Graphics print in the editor's font: *Small font* or the big one, and *Fixed width*, as set in *Prefs*.
- Documents with colours or pictures print **in colour** on the Ultimate's virtual printer (PNG, one file a page). Real printers (Commodore MPS-803 / 801) print in black and white.
- A picture takes time: a page with a photo took 82 seconds in a test. `RUN/STOP` stops the print.
- Text beside a picture is printed below it.

**Pages in the editor.** Outside a table, the status bar shows **Page 5/12**: the page of the cursor and the total, as *Graphics* prints them (inside a table the same field shows the cell, as before).
- The count is made while you are not typing, so it costs no speed; until it is ready the field shows `Page ~`. After a change it is counted again.
- The editor does not print to find it: it works the pages out from the lines on the screen. A full screen line is a little less than a printed one (the page is wider than the screen), a paragraph's last line, a table row and each strip of a picture count as whole printed lines, and a picture is moved whole to the next page, as in the print.
- The page changes at the same line going down and going up. Measured against real printouts the count was exact (35 pages with the small font, 50 with the big one); in other documents it may differ by a page.

### Scrolling and the mouse

- The cursor keys scroll the page smoothly, pixel by pixel (instantly with *Soft scroll* off).
- A click above / below the scroller's knob, or on its arrows, moves exactly one page; one line of the old page stays visible as the bridge.
- The **wheel** moves the cursor by 1, 2, 4 or 8 lines, depending on how fast you turn it. *Mouse Wheel Sensitivity* in the Ultimate's menu sets how many steps one click sends.
- A double click selects a word, a triple click a sentence. A 1351 mouse, a USB mouse or a joystick all work.

## Keys

Two keys depend on the situation: `CTRL` pressed alone is Tab (`CTRL` with another key works as usual), and on the Hungarian keyboard `0` is `0` or `ö` depending on what is before it ([details](#the-hungarian-keyboard)).

| Keys | Function |
|---|---|
| `RUN/STOP` | menu bar (every menu works from the keyboard) |
| `CTRL`+`N` `O` `S` `P` | new, open, save, print |
| `F1` | quick save |
| `CTRL`+`X` `C` `V` `A` | cut, copy, paste, select all |
| `C=`+cursor | select |
| `CTRL`+`Z` / `Y`, `RESTORE` / `SHIFT`+`RESTORE` | undo / redo |
| `CTRL`+`F`, `F8` | find and replace, find next |
| `CTRL`+`W` | add the word at the cursor to your own words |
| `F3` `F5` `F7` | bold, italic, underline |
| `C=`+`F1` `F3` `F5` `F7` | left, centre, right, justify |
| `CTRL`+`1`..`8` | text colour |
| `CTRL`+`9` / `0` | reverse video on / off |
| `CTRL`+`←` | next colour theme |
| `HOME` | delete forward |
| `SHIFT`+`HOME` | start of the line, then its end |
| `↑` | start of the document, then its end |
| `SHIFT`+`INST/DEL` | insert / overwrite |
| `CTRL` alone (pressed and released) | Tab, as `CTRL`+`I`: four spaces in text, the next cell in a table |

### The Hungarian keyboard

- The `0` key is situation-aware: it types `0` after a digit (also in `1,05` and `10:05`) and in a formula, and `ö` everywhere else. `C=`+`0` is always `0` (for `0,5`), `C=`+`←` is always `ö`.
- `←` is `í`. `C=`+`£` is `°`.
- `C=`+`Space` switches to the C64 layout, where `0`, `←` and `↑` type what is printed on them.

## Limits

| | 16 MB REU | 8 MB REU |
|---|---|---|
| Document size | about 5.5 MB | about 1.5 MB |
| Pictures | up to 95 | none |
| Spell checker | yes | none |
| Undo journal | 2 MB | 2 MB |

The picture store takes 4 MB, so the largest document is smaller than in 26e-U (9.5 MB).

Known problems:

- Word continues the next paragraph beside a short picture paragraph, where PlumE starts it below the picture.
- Opening a file whose quick save holds very big deletions may show *Document full*; confirm it and the file opens.

## Building

You need `cc65`, `python3` and Pillow. `cd tools/upic && ./mkcart.sh` builds `build/plume-upic-hu.crt` (without the word list) and, if `build/spell/plume-hu.dic` exists, `build/plume-upic-hu-dic.crt` (with it and, if `build/spell/plume-en.dic` exists, the English list too: the released one; [how the list is made](tools/spell/README.md)): the Upic editor, the picture decoder and the classic PlumE, which does files and printing. `tools/upic/regress.sh` runs the emulator tests (they need `py65` and `numpy`). Design notes: [Upic](docs/UPIC-DESIGN.md), [pictures](docs/IMAGES-DESIGN.md), [tables](docs/TABLES-DESIGN.md).

## Credits and licence

- **Plume**: LABBEJ27, <https://github.com/labbej27/plume64> (the online editor at [labbej.eu/plume](https://labbej.eu/plume) writes `.d64` disks Plume opens).
- **PlumE REU and the Upic edition**: Norbert Makk.
- **Hungarian edition and keyboard**: mkckOner.
- **unscii font**: viznut (public domain).
- **Hungarian word list**: made from [FrequencyWords](https://github.com/hermitdave/FrequencyWords) by Hermit Dave (OpenSubtitles data, CC BY-SA 4.0), filtered with the Hunspell dictionary hu_HU (Magyar Ispell) by László Németh and Ferenc Godó (MPL 2.0).
- **English word list**: made from FrequencyWords by Hermit Dave (CC BY-SA 4.0), filtered with the Hunspell dictionaries en_US (SCOWL, Kevin Atkinson, BSD-style) and en_GB (Marco A. G. Pinto, LGPL).

[MIT](LICENSE); the copyright of Plume (LABBEJ27) and of the PlumE additions (Norbert Makk) is kept. The word lists inside the cartridge file are under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Third-party components: [NOTICE](NOTICE). The cc65 runtime library linked into the program is under the zlib licence.
