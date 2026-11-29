# PlumE REU – User Guide

This guide shows how to write, save and print a document with PlumE REU. It is meant to be read once from top to bottom, and then used as a reference (the key tables are at the end).

[Back to the README](../README.md) · [Technical details](DETAILS.md) · [Changes](../CHANGES.md)

## Contents

1. [Before you start](#1-before-you-start)
2. [The screen](#2-the-screen)
3. [Your first document](#3-your-first-document)
4. [Moving around and selecting](#4-moving-around-and-selecting)
5. [Editing](#5-editing)
6. [Formatting](#6-formatting)
7. [Files](#7-files)
8. [Find and replace](#8-find-and-replace)
9. [Printing](#9-printing)
10. [Using the keyboard instead of the mouse](#10-using-the-keyboard-instead-of-the-mouse)
11. [The Hungarian, Danish and French editions](#11-the-hungarian-danish-and-french-editions)
12. [If something goes wrong](#12-if-something-goes-wrong)
13. [Key reference](#13-key-reference)

---

## 1. Before you start

**What you need**

- A Commodore 64 with a REU (at least 256 KB; on a C64 Ultimate enable the 16 MB REU) and a Magic Desk cartridge slot. On a C64 Ultimate the cartridge file (`plumereu-en-26d.crt`, or `fr`, `dk`, `hu`) is run from the file browser.
- A mouse (1351, or a USB mouse on a C64 Ultimate) or a joystick. The keyboard works for everything else.
- Files live on a disk in drive 8, or, on a C64 Ultimate, on the SD card, USB, Flash or a mounted FTP server.

**Starting**

PlumE starts with an empty document called *untitled*. There is nothing to install and no disk to boot from.

Without a REU the program starts, but you cannot type. On anything other than a C64 Ultimate the *C64U* button is not shown and files are kept on a disk.

## 2. The screen

![The editor](images/plumereu-hero.png)

From top to bottom:

- **Menu bar**: *File, Edit, Style, Color, Align, Print, ?* and the **PlumE** label. On a C64 Ultimate the **time** (HH:MM, 24 hours) is shown just before the label; it comes from the Ultimate's real-time clock, is refreshed about every 5 seconds, and is not shown on a plain C64.
- **Title bar**: the file name, a `*` when the document has unsaved changes, then seven small buttons: four alignment icons (left, centre, right, justify) and **B I U**. The buttons show the style and alignment at the cursor; click one to change it.
- **Text area**: your text. The blinking block is the cursor.
- **Scroll bar** at the right edge; it covers the whole document.
- **Status line**: the line number out of the total (`~` before a number means an estimate), the number of characters, and on the Hungarian edition the keyboard (`HUN` or `C64`) and `I` / `O` for insert or overwrite.

The pointer is an arrow. Move it with the mouse or, without a mouse, with a joystick in port 2 (or port 1); the fire button is the click.

## 3. Your first document

1. Type. Words wrap by themselves; press `Return` to start a new paragraph.
2. Press `F1` or choose *File → Save*. As the document has no name yet, a **Save as** window opens.
3. Type a name in the name field next to the title, choose the format with the **PLM / RTF / TXT** buttons, and press **Save**. On a C64 Ultimate use the **C64U** button to switch from the disk to the SD card or USB, and double-click a folder to enter it.
4. From now on `F1` (quick save) and *File → Save* write to the same file.

Which format?

| Format | Use it for |
|---|---|
| **RTF** | Documents you will open in Word or LibreOffice: styles, colours and alignment are kept. |
| **PLM** | PlumE's own format; fast, keeps everything. |
| **TXT** | Plain text (UTF-8) without any formatting. |

## 4. Moving around and selecting

**Moving**

- Click with the mouse, or use the cursor keys.
- `HOME` goes to the start of the line; pressed again, to the end of the line.
- The scroll bar: click above or below the thumb to page, drag the thumb to jump anywhere in the document. The mouse wheel scrolls too.

**Selecting**

- Drag with the mouse.
- Double-click selects a word, triple-click a sentence.
- `C=` + a cursor key extends the selection from the keyboard; moving back shrinks it.
- *Edit → Select all* (`CTRL`+`A`) selects the whole document, however large.
- Moving the cursor with a cursor key clears the selection.

## 5. Editing

| To do this | Press | Menu |
|---|---|---|
| Undo | `CTRL`+`Z` or `RESTORE` | *Edit → Undo* |
| Redo | `CTRL`+`Y` or `Shift`+`RESTORE` | *Edit → Redo* |
| Cut | `F6` or `CTRL`+`X` | *Edit → Cut* |
| Copy | `F2` or `CTRL`+`C` | *Edit → Copy* |
| Paste | `F4` or `CTRL`+`V` | *Edit → Paste* |
| Delete forward | `Shift`+`HOME` | *Edit → Delete forward* |
| Tab (four spaces) | `CTRL`+`I` | *Edit → Tab* |

- **Undo** goes back step by step to the start of the session, also across saves. Each typed letter is one step; a paste, a cut or a large delete is one step.
- Cut, copy, paste and delete work on a selection of any size (the clipboard lives in the REU).
- A delete too large for the undo journal asks *Delete anyway?* first.

## 6. Formatting

### Styles and colours

- **Bold, italic, underline**: `F3`, `F5`, `F7`, the **B I U** buttons, or the *Style* menu. With a selection the style is applied to it; without one it changes the character under the cursor, and what you type next continues in that style.
- **Colours**: `CTRL`+`1` … `8` give black (the default colour), white, red, cyan, purple, green, blue and yellow, as printed on the number keys. Pressing the colour of a selection that already has it takes it back. The *Color* menu lists them, with a `*` at the colour in force.
- **Reverse video (RVS)**: `CTRL`+`9` on, `CTRL`+`0` off. Inside RVS only bold is kept.
- *Style → Plain* removes style, colour and RVS together.

A style, colour or RVS can be applied to a selection of up to about 2500 characters. For a larger selection PlumE says *Selection too big* and you can style it in parts. Alignment has no such limit.

Colours on the C64 screen follow the hardware's rules (one ink colour per 8×8 cell); see [Colours in detail](DETAILS.md#colours-in-detail).

### Alignment

Put the cursor in a paragraph (or select several) and click one of the four icons in the title bar, choose *Align*, or press `C=` + `F1` (left), `F3` (centre), `F5` (right), `F7` (justify). The alignment belongs to the paragraph and is saved in PLM and RTF files.

![The Align menu](images/plumereu-menu-align.png)

### Fonts and themes

- *Style → Small font* switches between the small proportional font (about 70 characters per line, the default) and the normal font.
- *Style → Fixed width* gives every letter the same width on the screen. The text itself is unchanged.
- *Style → Themes* or `CTRL`+`←` cycles four colour themes: black on white, green on black, blue, and yellow on black. On a C64 Ultimate the LEDs follow the theme.

![The four colour themes](images/plumereu-themes.png)

### Special characters

Accented letters are typed with `C=` + a letter (see [section 11](#11-the-hungarian-danish-and-french-editions)). The typographic punctuation `„ ” “ ‘ ’ – — •` is on `C=` + `1` … `8`.

## 7. Files

### Opening

*File → Open* (`CTRL`+`O`) opens the file requester. It recognises the format from the content, so a file does not need the right extension.

- **Select** a row with a click or the cursor keys. **Open** with a double-click, the *Open* button, `Space` or `Return`. Double-click a folder (or `..` for the parent) to enter it.
- The buttons at the top choose the place: **Disk** (press again to cycle drives 8 to 11) or **C64U** (SD card, USB, Flash, FTP).
- The list always uses the small font, whatever font the document uses (the buttons keep the document's font). It shows 6 entries and names up to 40 characters; longer names are shortened in the middle with a `~`, so the extension stays visible. Accents that a Mac stores decomposed (a letter plus a combining mark) are shown as the right accented letter.
- On the C64U, files that would not fit in the REU are greyed out. A `*` at the left of a name means the file has a quick save.
- **File name length**: up to 126 bytes (an accented letter is 2 bytes). The Ultimate cuts longer names in its directory listing, so PlumE cannot read their full name: such a file is shown grey, and clicking it says *File name too long. Over 126 bytes: rename it.* Rename it on the computer.
- Under *File → Open* the five most recent files of the C64U are listed (names up to 25 characters); choose one to open it. (Nothing is listed on a plain C64.)
- If the document has unsaved changes, PlumE asks before it opens another file.

![Open with accented names](images/plumereu-open-accents.png)

### Saving

| Command | What it does |
|---|---|
| *Save* (`CTRL`+`S`) | Writes the whole document to its file, in its own format. |
| *Quick save* (`F1`) | Writes only what changed since the last full save (see below). |
| *Save as…* | Asks for a name, a place and a format. |

In **Save as**:

![Save as](images/plumereu-saveas.png)

- The name field sits next to the title; it is a small line editor with a cursor. It starts with the full name of the document (up to 122 characters can be typed). Accents can be typed with `C=` and are stored as UTF-8 on the SD card and FTP. A name that does not fit in 126 bytes is refused (*File name too long.*), never cut silently.
- **Save** saves into the folder you are in. To save somewhere else, double-click a folder first (`Tab` enters the highlighted folder from the keyboard).
- The **PLM / RTF / TXT** buttons win over the extension: `abc.txt` with RTF pressed becomes `abc.rtf`. Typing `.rtf`, `.txt` or `.plm` in the name presses the matching button. Other extensions are kept as typed.
- If a file of that name exists, PlumE asks before replacing it.
- Saving as TXT warns that the formatting will be lost.
- On a disk, names are at most 12 characters; on the C64U up to 63.
- On a disk, PlumE checks the free space first and, if the disk is full, lets you delete a file or swap the disk.

### Quick save (`F1`)

A full save of a large document takes time. **Quick save** writes only the changes into a small `NAME.bck` file next to the document, so it takes a moment however large the document is.

- Next time you open the document, the `.bck` is applied automatically (*Quick save restored.*).
- A full *Save* writes the whole file and removes the `.bck`.
- When you start a new document or open another file and the changes exist only in the `.bck`, PlumE asks whether to save the whole file now.
- *File → Reload file* opens the file without its `.bck`; *File → Restore from .bck* opens it with the `.bck`. These two are only in the menu.
- If the document has no file yet, `F1` does a normal *Save*.

More in [Quick save in detail](DETAILS.md#quick-save-in-detail). When you copy a document elsewhere, copy its `.bck` too, or do a full *Save* first.

### Large documents

The whole document is kept in the REU, so documents of many megabytes (about 15 MB with a 16 MB REU) can be opened, searched and edited. Loading and saving show a progress bar. Over the C64's serial bus a large file loads slowly; use the SD card, USB or FTP of a C64 Ultimate.

An unknown or binary file is opened as text without a name, so *Save* asks for a new name and the original is never overwritten.

## 8. Find and replace

Press `CTRL`+`F` or choose *Edit → Find…*. The window sits at the bottom so the text stays visible above it.

![Find and replace](images/plumereu-find.png)

- Two lines: **Find** and **Replace**. Switch with `Tab`, the cursor keys or a click. `F4` or `CTRL`+`V` pastes the clipboard into the active line.
- **Find next**, **Repl.+next** (replace and go on), **Repl. all** (with a progress bar and the number of replacements), **Cancel**.
- `Return` is *Find next* on the Find line and *Repl.+next* on the Replace line.
- The search covers the whole document. `F8` (or *Edit → Find next*) repeats it without the window.
- The replacement takes the style of the first replaced letter. After a large *Repl. all* the undo history is cleared.

## 9. Printing

*Print* menu (`CTRL`+`P` starts *Graphics*):

| Mode | Result |
|---|---|
| **Graphics** | What is on the screen: font, styles, accents and alignment. |
| **Text** | The printer's own characters; faster, no alignment, accents become plain letters. |
| **Wide text** | The same in double width. |

- The printer must be device 4 (MPS-803 / MPS-801). Margins are A4 with 3 cm on both sides, and the paper stops after the last line so you can tear it off.
- A progress bar is shown; `RUN/STOP` stops printing.
- **Colour (C64 Ultimate only)**: a document with colours or RVS is printed in colour on the Ultimate's virtual printer; PlumE sets the printer to *PNG COLOR* itself and back afterwards. After printing, flush the page in the Ultimate's printer menu. A real printer never receives these codes.

## 10. Using the keyboard instead of the mouse

- `RUN/STOP` opens the menu bar (the *File* menu first).
- `←` `→` switch menus, `↑` `↓` move through the items, `Space` or `Return` chooses, `RUN/STOP` closes the menu again.
- A selection stays while a menu is open, so *Cut*, *Copy* and *Paste* work from the keyboard menu.
- Every menu entry shows its key as a small key cap.
- `RUN/STOP` also cancels any dialog.
- In the file requester `↑` `↓` move the highlight, `Space` / `Return` open, `Tab` (Save as) enters the highlighted folder.

![File menu with key caps and recent files](images/plumereu-menu-file-recent.png)

## 11. The Hungarian, Danish and French editions

- **English and French** use the C64 keyboard as it is. Accented letters are typed with `C=` + a letter; the French keys are listed in the original Plume's README.
- **Danish** types æ ø å on `:` `;` `@` (with `Shift` Æ Ø Å).
- **Hungarian** starts with the HUN layout. `C=` + `Space` (or *? → HUN / C64 keys*) switches between the Hungarian and the C64 keyboard; the status line shows which one is active. Only this edition has the overwrite mode (*Edit → Overwrite*).

The full key tables are in [Editions](DETAILS.md#editions).

## 12. If something goes wrong

| Message or symptom | What it means |
|---|---|
| *No REU found.* | PlumE needs a REU (at least 256 KB). Enable it and start again. |
| *No C64 Ultimate found.* | The SD / USB / FTP access is not available; use a disk in drive 8. |
| *FILE ERROR n* | The Ultimate returned error *n*. `255` is a time-out (a large file written to an FTP folder can be slow; the file is usually written anyway). |
| *Selection too big (~2500).* | A style or colour can be applied to about 2500 characters at a time. Apply it in parts. |
| *Document full.* | The document has reached the capacity of the REU (or of the editing window). |
| *Binary file: bad display.* | The file does not look like text; it opens without a name and is never overwritten. |
| *Quick save does not match file.* | The `.bck` belongs to another version of the file; you are asked whether to apply it anyway. |
| An FTP file shows old content | PlumE deletes the Ultimate's cached copy before opening; if it says *Incomplete read*, open the file again. |
| Colours bleed inside a word | A hardware limit of the C64's colour cells; see [Colours in detail](DETAILS.md#colours-in-detail). |

## 13. Key reference

| Key | Action |
|---|---|
| `F1` | Quick save (or Save, if the document has no file) |
| `F3` `F5` `F7` | Bold, italic, underline |
| `F2` `F4` `F6` | Copy, paste, cut |
| `F8` | Find next |
| `CTRL`+`N` `O` `S` | New, Open, Save |
| `CTRL`+`C` `X` `V` | Copy, cut, paste |
| `CTRL`+`A` | Select all |
| `CTRL`+`F` | Find and replace |
| `CTRL`+`P` | Print (graphics) |
| `CTRL`+`Z` / `CTRL`+`Y` | Undo / redo (also `RESTORE` / `Shift`+`RESTORE`) |
| `CTRL`+`1` … `8` | Text colours |
| `CTRL`+`9` / `CTRL`+`0` | Reverse video on / off |
| `CTRL`+`←` | Next colour theme |
| `CTRL`+`I` | Tab (four spaces) |
| `C=`+`F1` `F3` `F5` `F7` | Align left, centre, right, justify |
| `C=`+`1` … `8` | Typographic punctuation `„ ” “ ‘ ’ – — •` |
| `C=`+cursor key | Extend the selection |
| `HOME` | Line start, then line end |
| `Shift`+`HOME` | Delete forward |
| `RUN/STOP` | Open or close the menu bar; cancel a dialog or a print |
| `Return` | New paragraph; in dialogs, the default button |
