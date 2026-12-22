# Editing

Writing is rewriting. PlumE makes it easy to change your mind: you can delete and restore, move text from one place to another, and find any word in a moment.

## Deleting

| Key | What it deletes |
|---|---|
| <kbd>INST/DEL</kbd> | the letter to the left of the cursor, or the whole selection |
| <kbd>HOME</kbd> | the letter to the right of the cursor (*delete forward*) |

To delete a larger piece, select it and press <kbd>INST/DEL</kbd>. A very large delete, too big to be undone, asks *Delete anyway?* first.

## Undo and redo

Every change you make is remembered, from the moment you started PlumE. Made a mess? Go back.

| Key | Menu | What it does |
|---|---|---|
| <kbd>RESTORE</kbd> or <kbd>CTRL</kbd>+<kbd>Z</kbd> | **Edit > Undo** | takes back the last change |
| <kbd>SHIFT</kbd>+<kbd>RESTORE</kbd> or <kbd>CTRL</kbd>+<kbd>Y</kbd> | **Edit > Redo** | does it again |

Press undo several times to go further back, step by step. Letters typed one after the other count as one step; so does a paste, a cut or a large delete. Undo works across saves too: you can save, carry on, and still go back to before you saved.

> [!TIP]
> <kbd>RESTORE</kbd> is the big key at the right of the keyboard. It is easy to reach in a hurry, which is exactly what you want from an undo key.

## Cut, copy and paste

These three commands move and copy text through the **clipboard**, an invisible place in the memory that holds one piece of text.

| Key | Also | Menu | What it does |
|---|---|---|---|
| <kbd>F6</kbd> | <kbd>CTRL</kbd>+<kbd>X</kbd> | **Edit > Cut** | moves the selection to the clipboard |
| <kbd>F2</kbd> | <kbd>CTRL</kbd>+<kbd>C</kbd> | **Edit > Copy** | copies the selection to the clipboard |
| <kbd>F4</kbd> | <kbd>CTRL</kbd>+<kbd>V</kbd> | **Edit > Paste** | puts the clipboard's text at the cursor |

**Example: moving a paragraph.** Triple-click a sentence (or drag over a paragraph) and press <kbd>F6</kbd>; it disappears. Click where it should go and press <kbd>F4</kbd>; it reappears there, with its styles and colours. You can paste the same text as many times as you like.

## Find and replace

**Edit > Find...** (<kbd>CTRL</kbd>+<kbd>F</kbd>) opens the find window at the bottom of the screen, so that your text stays visible above it.

![The Find / Replace window.](../images/shot-find.png)

The window has two lines: **Find** and **Replace**. Click a line, or use the cursor keys, to choose where you type. Then use the buttons:

| Button | What it does |
|---|---|
| **Find next** | goes to the next place where the *Find* text appears |
| **Repl.+next** | replaces this one with the *Replace* text and goes to the next |
| **Repl. all** | replaces every one in the whole document and tells you how many |
| **Cancel** | closes the window |

<kbd>RETURN</kbd> is *Find next* on the Find line and *Repl.+next* on the Replace line. If the text is nowhere, PlumE says *Text not found.*

After closing the window, <kbd>F8</kbd> (**Edit > Find next**) finds the next place again, without the window.

**Example.** Your story calls the dog *Rex*, but you decide on *Max*. Press <kbd>CTRL</kbd>+<kbd>F</kbd>, type `Rex`, click the Replace line, type `Max`, and click **Repl. all**. Done, everywhere.

## Insert and overwrite

Normally, typing pushes the rest of the line to the right: this is **insert** mode, shown as **I** in the status line. Press <kbd>SHIFT</kbd>+<kbd>INST/DEL</kbd> to switch to **overwrite** mode (**O**): now each letter you type replaces the one under the cursor, as on a typewriter. Press it again to go back. **Prefs > Overwrite** does the same.

## The Tab key

The C64 has no Tab key, so PlumE gives you two: **press and release <kbd>CTRL</kbd> on its own**, or press <kbd>CTRL</kbd>+<kbd>I</kbd>. In ordinary text, Tab types four spaces. In a table it moves to the next cell (chapter 9).

> [!NOTE]
> <kbd>CTRL</kbd> with another key works as always. Only a <kbd>CTRL</kbd> pressed and released alone is a Tab.
