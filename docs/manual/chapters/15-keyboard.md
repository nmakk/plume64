# The Keyboard

PlumE can be used entirely without a mouse. This chapter shows how to reach the menus from the keyboard, and how the Hungarian keyboard layout works.

## The menus from the keyboard

1. Press <kbd>RUN/STOP</kbd>. The **File** menu opens.
2. <kbd>CRSR ⇄</kbd> and <kbd>SHIFT</kbd>+<kbd>CRSR ⇄</kbd> go to the next and the previous menu.
3. <kbd>CRSR ⇅</kbd> and <kbd>SHIFT</kbd>+<kbd>CRSR ⇅</kbd> move the highlight down and up through the commands.
4. <kbd>RETURN</kbd> or <kbd>SPACE</kbd> carries out the highlighted command.
5. <kbd>RUN/STOP</kbd> closes the menu again without doing anything.

A selection stays selected while a menu is open, so *Cut*, *Copy* and the styles work from the keyboard menus too.

Every menu shows its keys as small key caps. With time, you will use the menus less and the keys more.

![The Edit menu, with its keys.](../images/shot-menu-edit.png)

## In the dialogs

- <kbd>RETURN</kbd> chooses the main button (*OK*, *Yes*, *Save*).
- <kbd>RUN/STOP</kbd> cancels.
- In the file window, <kbd>CRSR ⇅</kbd> moves through the list and <kbd>RETURN</kbd> opens.

## The Hungarian keyboard

This edition of PlumE starts with the **HUN** layout: the Hungarian letters are on the C64 keys, and the status line shows `HUN`. The letters A to Z stay where they are printed.

| Key | Types | With <kbd>SHIFT</kbd> |
|---|---|---|
| <kbd>0</kbd> | ö (or 0, see below) | Ö |
| <kbd>+</kbd> | ü | Ü |
| <kbd>-</kbd> | ó | Ó |
| <kbd>@</kbd> | ő | Ő |
| <kbd>*</kbd> | ú | Ú |
| <kbd>:</kbd> | é | É |
| <kbd>;</kbd> | á | Á |
| <kbd>=</kbd> | ű | Ű |
| <kbd>←</kbd> | í | |

### The clever 0 key

The <kbd>0</kbd> key knows what you mean. **After a digit** it types the number `0`, so `10`, `1,05` and `10:05` come out right without thinking. **In a formula** it is always `0`. **Everywhere else** it types `ö`.

For the rare cases where it guesses wrong: <kbd>C=</kbd>+<kbd>0</kbd> is always `0` (for `0,5`), and <kbd>C=</kbd>+<kbd>←</kbd> is always `ö`. <kbd>C=</kbd>+<kbd>£</kbd> types the degree sign `°`.

### Switching to the C64 layout

<kbd>C=</kbd>+<kbd>SPACE</kbd> (or **Prefs > HUN / C64 keys**) switches to the **C64** layout, where every key types what is printed on it. The status line shows `C64`. Press it again to go back to `HUN`.

> [!TIP]
> The C64 layout is handy for formulas, where you need `=`, `*` and the other signs printed on the keys.

## Special keys at a glance

| Key | In PlumE |
|---|---|
| <kbd>CTRL</kbd> alone | Tab: four spaces, or the next table cell |
| <kbd>HOME</kbd> | deletes the letter to the right |
| <kbd>SHIFT</kbd>+<kbd>HOME</kbd> | the start of the line, then its end |
| <kbd>↑</kbd> | the start of the document, then its end |
| <kbd>RESTORE</kbd> | undo (with <kbd>SHIFT</kbd>: redo) |
| <kbd>RUN/STOP</kbd> | the menus; cancels dialogs and printing |
| <kbd>F1</kbd> | quick save |

Two keys depend on the situation: a <kbd>CTRL</kbd> pressed alone is Tab, while <kbd>CTRL</kbd> with another key works as usual; and the <kbd>0</kbd> key is `0` or `ö` depending on what is before it.
