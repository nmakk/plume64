# PlumE on iPhone and iPad

The PlumE app for iPhone and iPad runs **the same PlumE 26f-U cartridge** as the C64 Ultimate, inside a small C64 Ultimate built into the app. Documents, menus, keys and files behave as the rest of this manual describes. This chapter covers only what is different: the touch screen, the keyboards and where the files go.

![PlumE on an iPhone, with the on-screen keyboard.](../images/ios-iphone.png)

## The screen and the pointer

- **Tap** the screen to move the pointer there and click. **Drag** to move it with the button held, for example to select text or drag the scroll bar knob.
- On an iPad, a **trackpad or mouse** works as on the Ultimate. Scrolling with two fingers on the trackpad, or the mouse wheel, works as PlumE's wheel.

Three small icons sit on the menu bar, left of the PlumE name:

| Icon | What it does |
|---|---|
| **?** | opens this manual (the PDF on GitHub) in your web browser |
| **▶▶** | the turbo. Filled: PlumE runs many times faster than a C64 Ultimate. Outlined: the speed of the real machine. |
| **folder** | the folders menu: *Add Folder…*, *Remove…*, *About PlumE* |

## Keyboards

### A hardware keyboard

With a keyboard attached (Magic Keyboard, Bluetooth, or the Mac's), letters, accents and punctuation come out as you type them. The Hungarian letters work on a Hungarian keyboard layout. The special keys:

| Key | In PlumE |
|---|---|
| <kbd>Esc</kbd> | <kbd>RUN/STOP</kbd> |
| <kbd>Control</kbd> | <kbd>CTRL</kbd> |
| <kbd>Option</kbd> | <kbd>C=</kbd> (the **P=** key of the on-screen keyboard) |
| <kbd>F1</kbd> to <kbd>F8</kbd> | the C64's F keys |
| <kbd>Home</kbd> | the start of the line, then its end (<kbd>SHIFT</kbd>+<kbd>HOME</kbd>) |
| <kbd>fn</kbd>+<kbd>Delete</kbd> | delete forward (<kbd>HOME</kbd>) |

The usual Apple shortcuts work as well:

| Shortcut | Command |
|---|---|
| <kbd>⌘</kbd>+<kbd>Z</kbd> / <kbd>⌘</kbd>+<kbd>Shift</kbd>+<kbd>Z</kbd> | undo / redo |
| <kbd>⌘</kbd>+<kbd>X</kbd> / <kbd>C</kbd> / <kbd>V</kbd> / <kbd>A</kbd> | cut / copy / paste / select all |
| <kbd>⌘</kbd>+<kbd>N</kbd> / <kbd>O</kbd> / <kbd>P</kbd> | new / open / print |
| <kbd>⌘</kbd>+<kbd>S</kbd> | quick save (<kbd>F1</kbd>) |
| <kbd>⌘</kbd>+<kbd>Shift</kbd>+<kbd>S</kbd> | save (<kbd>CTRL</kbd>+<kbd>S</kbd>) |
| <kbd>⌘</kbd>+<kbd>B</kbd> / <kbd>I</kbd> / <kbd>U</kbd> | bold / italic / underline |
| <kbd>⌘</kbd>+<kbd>F</kbd> / <kbd>⌘</kbd>+<kbd>G</kbd> | find / find next |
| <kbd>⌘</kbd>+<kbd>W</kbd> | learn the word at the cursor (spelling) |

### The on-screen keyboard

Without a hardware keyboard, PlumE shows its own keyboard. Its shape follows the screen:

- **A phone screen:** ten keys a row, like the iPhone's keyboard, with a row of Hungarian letters above the digits. The **123** key turns the page: the F keys, punctuation and **SHIFT LOCK**. **ABC** turns it back.
- **A bigger screen standing up**, such as an iPad: twelve keys a row, with all the accented letters and a row of F keys.
- **A wide screen lying down:** the whole C64 keyboard, F keys on the right.

The top row has the keys a C64 has but a phone does not: <kbd>RUN/STOP</kbd>, <kbd>CTRL</kbd>, <kbd>P=</kbd> (the C= key), the four cursor keys, <kbd>CLR/HOME</kbd> and <kbd>RESTORE</kbd>.

> [!TIP]
> **The space bar does more than spaces.** Hold it for a moment and a sign shows the choices. Then:
>
> - **slide left or right** to move the text cursor. Keep your finger away from where you started and the cursor goes on moving. Up and down move it by lines.
> - **slide up** to move the mouse pointer; with the pointer moving, tap with a second finger to click.
>
> A short tap is a space, as always.

On an iPhone that folds, the keyboard changes with the fold: the phone keyboard on the cover screen, the bigger one when the phone is open.

### Apple Pencil

With an Apple Pencil, you can **write by hand** on the PlumE screen. What you write is typed in at the cursor.

## Files

PlumE's file window shows the app's own folder as its root. The **Files** app shows the same folder as *On My iPhone* (or *On My iPad*) › *PlumE*, so you can copy files in and out there, or share them by AirDrop. PlumE's settings and its spelling word lists are kept apart and do not show in this folder.

**Other folders** come in through the folder icon: choose *Add Folder…* and pick a folder in **iCloud Drive**, on a USB drive or on a server you connected in the Files app. PlumE sees each one under **ftp**, by its name, as the C64 Ultimate sees its FTP mounts. A file in iCloud that is not yet on the device is fetched when you open it; the file window waits a moment while it comes.

Quick save (<kbd>F1</kbd>) and the `.bck` files work the same here as on the Ultimate (see the *Files* chapter).

## The clipboard

What you copy or cut in PlumE goes to the iPhone's or iPad's clipboard as plain text, so you can paste it into other apps. Text copied in another app comes into PlumE with <kbd>⌘</kbd>+<kbd>V</kbd> on a hardware keyboard.

## Printing

There is no printer cable here. **Print** makes a **PDF** of the pages instead, and offers it at once: print it with **AirPrint**, save it to Files, or send it. The PDFs are also kept in the *Prints* folder in the Files app.

## The turbo

PlumE on a phone or tablet does not need to wait for a 64 MHz machine. With the turbo on (the filled ▶▶ icon, the usual setting) the editor, the spelling checker and the page counting run many times faster. Tap the icon to turn it off and see PlumE at the speed of the real C64 Ultimate.
