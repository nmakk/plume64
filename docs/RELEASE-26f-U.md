PlumE 26f-U adds **pictures, tables with formulas and colour printing of both** to the word processor for the **C64 Ultimate**.

![A picture with text beside it and a table with formulas](https://raw.githubusercontent.com/nmakk/plume64/v26fU/docs/images/upic-26f-hero.png)

## Install

1. Download `plume-26fU.crt` and `plume-26fU.cfg` below and copy both to the same folder on the SD card or USB drive.
2. Enable the REU and set it to **16 MB** (pictures and the spell checker need it).
3. Run the `.crt` from the Ultimate's file browser. With older firmware load the `.cfg` first.

The `.cfg` sets 64 MHz, Badline Timing off and **Turbo Control = C64U Turbo Registers**. Without that setting the picture wobbles. The menus are in English, the keyboard layout is Hungarian (`C=`+`Space`: C64 layout).

The `.crt` is 1.5 MB, because the Hungarian word list is inside it. It is a large cartridge type (Megabyter) and was tried with C64 Ultimate firmware 1.2.1; **if it does not start, update the firmware**.

## What it can do

- **Writing:** proportional letters in two sizes or fixed width, bold, italic, underline, eight text colours, reverse video, four alignments, four colour themes, find and replace, undo and redo.
- **Pictures:** PNG, JPEG, Koala and Art Studio files, fitted into 160 x 100 pixels in the 16 C64 colours, with the text flowing beside them.
- **Tables:** up to 10 columns; rows and columns can be inserted and deleted, and the cells wrap their text and grow.
- **Formulas:** `=B2*C2`, `=SUM(ABOVE)`, `=ROUND(D6*27%;0)`, with `SUM`, `AVERAGE`, `MIN`, `MAX`, `COUNT`, `PRODUCT`, `ROUND`, `INT`, `ABS`, `SIGN`, `MOD`, percentages and powers, up to 3600 billion.
- **Hungarian spell checker:** a red wave under the words it does not know; you can add your own words. The word list is inside the cartridge file.
- **Files:** RTF, plain text and its own PLM format. Pictures, tables and formulas are saved for Word and read back.
- **Printing:** text, tables and pictures, in colour on the Ultimate's virtual printer.
- **Mouse and scrolling:** smooth scrolling, the wheel, selecting by double and triple click, and a scroll bar that follows the real height of the document.

## Good to know

- This is a beta: keep a copy of important documents.
- The picture store takes 4 MB of a 16 MB REU, so the largest document is about 5.5 MB (9.5 MB in 26e-U).
- Quick save (`F1`) does not hold the data of newly inserted pictures: use *Save* after inserting one.
- A page with a photo takes over a minute to print. Text beside a picture is printed below it.
- Progressive JPEG and interlaced PNG files are not read.

The word list is made from [FrequencyWords](https://github.com/hermitdave/FrequencyWords) (CC BY-SA 4.0) with the Hunspell dictionary hu_HU (MPL 2.0), and is under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/); see [NOTICE](https://github.com/nmakk/plume64/blob/v26fU/NOTICE).

How everything works, with all keys and limits: [README](https://github.com/nmakk/plume64/blob/v26fU/README.md). A sample document: [`showcase-26fU.plm`](https://github.com/nmakk/plume64/blob/v26fU/docs/showcase-26fU.plm).
