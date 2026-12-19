PlumE 26f-U adds **pictures, tables with formulas and colour printing of both** to the word processor for the **C64 Ultimate**.

![A picture with text beside it and a table with formulas](https://raw.githubusercontent.com/nmakk/plume64/v26fU/docs/images/upic-26f-hero.png)

## Install

1. Download `plume-26fU.crt` and `plume-26fU.cfg` below and copy both to the same folder on the SD card or USB drive.
2. Enable the REU and set it to **16 MB** (pictures need it).
3. Run the `.crt` from the Ultimate's file browser. With older firmware load the `.cfg` first.

The `.cfg` sets 64 MHz, Badline Timing off and **Turbo Control = C64U Turbo Registers**. Without that setting the picture wobbles. The menus are in English, the keyboard layout is Hungarian (`C=`+`Space`: C64 layout).

> **Updated on 19 December 2026**, the version is still 26f-U. If you downloaded the first build (18 December), please take the `.crt` again: it misread table formulas from Word files. The `.cfg` is unchanged.

## New in the second build

- **More formulas:** `AVERAGE`, `MIN`, `MAX`, `COUNT`, `PRODUCT`, `ROUND`, `INT`, `ABS`, `SIGN`, `MOD`, percentages (`=D6*27%`), powers, lists (`=SUM(B2;B4;D2:D5)`) and Word's directions (`=SUM(ABOVE)`).
- **Big numbers:** up to 3600 billion (21 million before). `50 000` in a cell is read as one number, and whole results have no `,00`.
- **Word files:** formulas written in Word no longer turn into `?`; `ő` and `ű` are read correctly; the hidden text of links no longer appears.
- **No silent errors:** a formula that uses a cell with an error shows `?`, and a result too wide for its column shows `#`.

## New in 26f-U

- **Pictures:** *Edit > Insert image...* reads PNG, JPEG, Koala and Art Studio files. They are fitted into 160 x 100 pixels in the 16 C64 colours, and the text flows beside them.
- **Tables:** the new *Table* menu inserts a table of up to 10 columns, and inserts or deletes rows and columns. Cells wrap their text and grow.
- **Formulas:** `=B2*C2`, `=SUM(D2:D9)`, `+ - * /` and brackets, and the functions above. The result is shown in the cell; click it to edit the formula.
- **RTF:** pictures, tables and formulas are saved for Word and read back. PLM keeps everything too.
- **Printing:** tables and pictures are printed, in colour on the Ultimate's virtual printer.
- **Mouse wheel:** moves the cursor by 1, 2, 4 or 8 lines, depending on how fast you turn it.
- **Scroll bar:** its size and place now follow the real height of the document.

## Fixed

- *Print > U: Eject page* could hang the machine.

## Good to know

- This is a beta: keep a copy of important documents.
- The picture store takes 4 MB of a 16 MB REU, so the largest document is about 5.5 MB (9.5 MB in 26e-U).
- Quick save (`F1`) does not hold the data of newly inserted pictures: use *Save* after inserting one.
- A page with a photo takes over a minute to print. Text beside a picture is printed below it.
- Progressive JPEG and interlaced PNG files are not read.

How everything works, with all keys and limits: [README](https://github.com/nmakk/plume64/blob/v26fU/README.md). A sample document: [`showcase-26fU.plm`](https://github.com/nmakk/plume64/blob/v26fU/docs/showcase-26fU.plm).
