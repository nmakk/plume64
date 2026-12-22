# Preferences

The **Prefs** menu holds every setting of PlumE in one place. A tick shows what is switched on. Whatever you choose is saved by itself and comes back the next time you start, even when you changed it with a key instead of the menu.

![The Prefs menu.](../images/shot-menu-prefs.png)

## The items, one by one

| Item | Key | What it does |
|---|---|---|
| **About PlumE** | | shows the edition and who made it |
| **HUN / C64 keys** | <kbd>C=</kbd>+<kbd>SPACE</kbd> | switches between the Hungarian and the C64 keyboard layout (chapter 15) |
| **Key click** | | a soft click for every key you press |
| **Soft scroll** | | the page glides smoothly; switched off, it jumps at once |
| **Screen position...** | <kbd>CTRL</kbd>+<kbd>F1</kbd>...<kbd>F7</kbd> | moves the picture on your monitor (chapter 2) |
| **Show plain text** | | shows the codes of RTF and Markdown documents as plain text (chapter 12) |
| **Themes** | <kbd>CTRL</kbd>+<kbd>←</kbd> | the next of the four colour themes (chapter 7) |
| **Small font** | | the small font; not ticked, the big one (chapter 7) |
| **Fixed width** | | every letter as wide as the others (chapter 7) |
| **Spelling** | | the spelling checker: off, Hungarian (HU) or English (EN); see chapter 11 |
| **Overwrite** | <kbd>SHIFT</kbd>+<kbd>INST/DEL</kbd> | typing replaces the letters instead of pushing them aside (chapter 6) |
| **Autosave** | | a quick save by itself, 30 seconds after you stop (chapter 12) |

## Soft scroll

With **Soft scroll** ticked, the page moves a pixel at a time, as smoothly as on a modern computer. This is one of PlumE's proudest features; nothing else is allowed to disturb it while it glides. If you prefer the page, the scroll bar and the wheel to jump at once, untick it.

## Where the settings are kept

The settings are kept in `/Flash/config/plumeu.cfg` on the Ultimate, together with the screen position. You never need to touch this file.

> [!NOTE]
> Your own spelling words are kept separately, in `/Flash/config/plume-words.txt` and `plume-words-en.txt` (chapter 11).
