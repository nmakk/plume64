PlumE 26f-U adds **pictures, tables with formulas and colour printing of both** to the word processor for the **C64 Ultimate**.

![A picture with text beside it and a table with formulas](https://raw.githubusercontent.com/nmakk/plume64/v26fU/docs/images/upic-26f-hero.png)

## Install

1. Download `plume-26fU.crt` and `plume-26fU.cfg` below and copy both to the same folder on the SD card or USB drive.
2. Enable the REU and set it to **16 MB** (pictures and the spell checker need it).
3. Run the `.crt` from the Ultimate's file browser. With older firmware load the `.cfg` first.

The `.cfg` sets 64 MHz, Badline Timing off and **Turbo Control = C64U Turbo Registers**. Without that setting the picture wobbles. The menus are in English, the keyboard layout is Hungarian (`C=`+`Space`: C64 layout).

> **Updated again on 19 December 2026** (sixth build); the version is still 26f-U. Please take the `.crt` again: the fourth build had an error that could break the text beside pictures wrongly, and in the first two builds, pasting a large text into a long paragraph could freeze the machine. The `.cfg` is unchanged.

The `.crt` is now 1.5 MB, because the Hungarian word list is inside it. It is a large cartridge type (Megabyter) and was tried with C64 Ultimate firmware 1.2.1; **if it does not start, update the firmware**.

## New in the sixth build

- **Fixed:** the mouse pointer no longer moves with the text while the wheel is turned.

## New in the fifth build

- **Fixed width:** *Style > Fixed width* gives every letter the same width on the screen, with both font sizes. The text itself is unchanged.
- **Easier selecting:** double click (word) and triple click (sentence) work with quick clicks and a slightly moving mouse, and clicks no longer make the screen flicker.
- **Faster cursor:** holding a cursor key moves faster, and scrolling is smoother again.
- **Fixed:** in the fourth build the cursor blinked too fast while the lines were counted, and text beside a picture could break at the wrong place.

## New in the fourth build

- **Smoother scrolling:** holding a cursor key now moves the text evenly, without the short halts every few lines. Documents with pictures or tables gain less.

## New in the third build

- **Hungarian spell checker:** *Edit > Spelling* puts a red wave under the words it does not know. Nothing else has to be installed, and the program remembers whether it is on.
- **Your own words:** *Edit > Add word* adds the word at the cursor. They are kept in `/Flash/config/plume-words.txt`, a text file you can edit.
- **Fixed:** the freeze when pasting a large text into a long paragraph, and wrong lines after scrolling up in a very long paragraph.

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

The word list is made from [FrequencyWords](https://github.com/hermitdave/FrequencyWords) (CC BY-SA 4.0) with the Hunspell dictionary hu_HU (MPL 2.0), and is under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/); see [NOTICE](https://github.com/nmakk/plume64/blob/v26fU/NOTICE).

How everything works, with all keys and limits: [README](https://github.com/nmakk/plume64/blob/v26fU/README.md). A sample document: [`showcase-26fU.plm`](https://github.com/nmakk/plume64/blob/v26fU/docs/showcase-26fU.plm).
