# When Something Goes Wrong

Every computer has its moods. This chapter lists the messages PlumE may show, and what to do about the problems you are most likely to meet.

## The picture

| What you see | What to do |
|---|---|
| The picture wobbles, or the letters look torn | Set *Turbo Control* to *C64U Turbo Registers* in the Ultimate's menu (chapter 2). |
| The menu bar or the status line is cut off | Move the picture with <kbd>CTRL</kbd>+<kbd>F1</kbd> / <kbd>F3</kbd> / <kbd>F5</kbd> / <kbd>F7</kbd>. |
| A message about the video mode, and PlumE waits | Set *System Mode* to PAL (50 Hz) in the Ultimate's menu. |

## Messages

| Message | What it means |
|---|---|
| *Discard unsaved changes?* | You are leaving or starting anew, and the document has changes that are not saved. *No* takes you back, so that you can save first. |
| *Document full.* | The document has reached the size the memory can hold. |
| *Too long to copy.* | The selection is too large for the clipboard. Copy it in parts. |
| *Selection too big (~2500).* | A style or colour can be given to about 2500 characters at a time. Do it in parts. |
| *Too large to undo. Delete anyway?* | This delete is too big to be undone later. Choose *No* if you are not sure. |
| *Nothing to undo.* / *Nothing to redo.* | You are at the beginning or the end of the history. |
| *Text not found.* | The text you searched for is not in the document. |
| *Paragraph over 64 KB: not aligned* | A paragraph this long keeps its alignment as it was. Split it with <kbd>RETURN</kbd>. |
| *Cell full (24 lines).* | A table cell holds up to 24 lines. |
| *Select whole tables, or text inside one cell.* | A selection may not cut through a table. |
| *No pictures in a table.* | Put the picture before or after the table. |
| *Images need a 16 MB REU.* | Set the REU to 16 MB in the Ultimate's menu. |
| *The picture cannot be read.* | The file is not a PNG, JPEG, Koala or Art Studio picture, or it is a progressive JPEG or interlaced PNG. Save it again on the PC. |
| *The word list cannot be read. Copy plume-hu/en.dic to USB or SD.* | The spelling list was not found. The released `.crt` file has both lists inside; with another build, copy `plume-hu.dic` (Hungarian) or `plume-en.dic` (English) to the USB stick or SD card. |
| *Needs a 16 MB REU.* | The spelling checker needs the REU set to 16 MB. |
| *No word at the cursor.* | *Learn word* needs the cursor on a word. |
| *The word is in the list already.* | Nothing to learn. |
| *The word could not be saved. It is known until the next start.* | Your word file could not be written; check that the Flash memory is not full. |

## Files

| Problem | What to do |
|---|---|
| A file is shown grey in the file window | It is too large for the memory, or its name is too long (over 126 bytes). Rename it on the PC. |
| A document opens without the latest changes | Its `.bck` file was not copied with it. Copy both, or save fully with <kbd>CTRL</kbd>+<kbd>S</kbd> before copying. |
| A picture is missing after opening | It was inserted and only quick-saved. Insert it again and save with <kbd>CTRL</kbd>+<kbd>S</kbd>. |
| A file from an FTP folder shows old contents | Open it again. |

## Before you ask for help

PlumE is made by enthusiasts, and every report helps to make it better. If something goes wrong:

1. Write down what you did just before it happened, and what you saw.
2. If you can, note the message word for word.
3. Report it on the project's GitHub page, under *Issues*.

> [!IMPORTANT]
> PlumE 26f-U is still young. Keep a copy of your important documents, for example on your PC.
