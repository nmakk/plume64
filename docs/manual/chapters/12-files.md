# Files

A document lives in the memory only while PlumE runs. To keep it, you save it as a **file**, and to work on it again, you open the file. This chapter explains where files go, which kind to choose, and the clever ways PlumE has of saving your work without making you wait.

## Where files live

PlumE reads and writes files on all the storage of the C64 Ultimate:

- the **SD card** and **USB sticks**,
- the Ultimate's **Flash** memory,
- an **FTP** server on your network, mounted in the Ultimate,
- and disk drives **8 to 11** (real drives or disk images).

## The four kinds of file

| Format | Keeps | Use it for |
|---|---|---|
| **PLM** | everything: styles, colours, alignment, pictures, tables | your own documents (the best choice) |
| **RTF** | text, styles, colours, alignment, pictures, tables, formulas | documents for Word, LibreOffice and other programs |
| **TXT** | only the letters (UTF-8 plain text) | notes, lists, files for other computers |
| **MD** | the text, bold and italic | Markdown: notes, GitHub pages |

When you open a file, PlumE recognises its kind from what is inside, so even a file with a strange name opens correctly. A file with another ending (`.doc`, `.log`...) keeps its name and is saved as plain text.

## Opening a file

Choose **File > Open...** (<kbd>CTRL</kbd>+<kbd>O</kbd>). The file window lists the files and folders of the current place.

![The File menu. Its key caps show the shortcuts.](../images/shot-menu-file.png)

- The buttons at the top choose the place: a disk drive, or the Ultimate's storage.
- **Double-click a folder** to go into it, and `..` to go back up.
- **Double-click a file** to open it, or select it and press <kbd>RETURN</kbd>.
- Without a mouse, <kbd>CRSR ⇅</kbd> moves through the list.
- A file too large for the memory is shown grey. A star before a name means the file has a quick save (see below).

If the document on the screen has unsaved changes, PlumE asks before opening another one, so nothing is lost.

> [!TIP]
> The **File** menu remembers the files you opened last. Choose one of them to open it with a single click.

## Saving

| Command | Key | What it does |
|---|---|---|
| **File > Save** | <kbd>CTRL</kbd>+<kbd>S</kbd> | writes the whole document to its file, in its own format |
| **File > Quick save** | <kbd>F1</kbd> | writes only what changed since the last *Save* |
| **File > Save as...** | | asks for a new name, place and format |

The first time, *Save* behaves like *Save as*, because the document has no name yet.

### The Save as window

- The **name** field is at the top. It starts with the document's current name; type a new one.
- The **PLM / RTF / TXT / MD** buttons choose the format. They win over the name: `notes.txt` saved with RTF pressed becomes `notes.rtf`. Typing an ending such as `.rtf` presses the matching button for you.
- **Save** saves into the folder you are looking at. To save somewhere else, double-click your way to that folder first.
- If a file with that name exists, PlumE asks before replacing it.
- Saving as **TXT** warns that the formatting will be lost, and saving as **MD** that colours, tables and pictures will be lost. You can cancel.

## Quick save and the .bck file

Saving a long document means writing every letter of it again, which takes time. **Quick save** (<kbd>F1</kbd>) is much faster: it writes only your changes, into a small file next to the document with the ending `.bck` (for *backup*). It takes a moment, however long the document is.

When you open the document again, PlumE finds the `.bck` file and puts your changes back by itself. You do not have to think about it.

- A full **Save** (<kbd>CTRL</kbd>+<kbd>S</kbd>) writes the whole file and removes the `.bck`.
- **File > Reload file** opens the document *without* its quick-saved changes; **File > Restore from .bck** opens it *with* them.
- When you copy a document to another computer, copy its `.bck` too, or do a full *Save* first.

> [!IMPORTANT]
> A quick save does not hold the data of a **newly inserted picture**. After inserting a picture, save once with **File > Save**.

## Autosave

With **Prefs > Autosave** ticked (as it is when you first start PlumE), you hardly need to think about saving at all. About **30 seconds** after your last key, click or scroll, PlumE does a *Quick save* by itself, if the document has a name and unsaved changes. The screen of the file services shows for a moment, and the star in the title bar disappears.

An *untitled* document is never saved by itself: give it a name once with *Save as*, and Autosave takes care of the rest.

## Show plain text

Every RTF and Markdown document is really plain text with codes in it. **Prefs > Show plain text** shows those codes instead of the formatting: the RTF source of an RTF document, or the Markdown of an `.md` file. You can edit them directly and save them as they are. Switch it off and the formatting comes back. For a TXT file it is always on.

## Markdown

PlumE reads and writes the basic **Markdown** that every Markdown program understands:

| You write | PlumE shows |
|---|---|
| `**bold**`, `*italic*`, `***both***` | bold, italic, or both, written back the same way |
| `# Heading`, `## Heading` | a bold line (saved back as `**bold**`) |
| `\*` | a real `*` |
| lists, quotes, links, code | kept as plain text, unchanged |

In a Markdown document the menus allow only bold and italic; colours, underline, alignment, tables and pictures are greyed out, because Markdown cannot hold them.
