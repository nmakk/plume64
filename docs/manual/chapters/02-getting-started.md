# Getting Started

Before you write your first word, PlumE needs a few minutes of preparation. You only do this once.

## What you need

- A **Commodore 64 Ultimate** (the C64U or the Ultimate 64 board). PlumE 26f-U does not run on other C64s; for those, use the older PlumE REU 26d.
- The Ultimate's **REU switched on and set to 16 MB**. PlumE works with 8 MB, but pictures and the spelling checker need all 16.
- A **mouse** is recommended: a Commodore 1351, or a USB mouse plugged into the Ultimate. A joystick in port 2 also moves the pointer, and everything can be done from the keyboard too.
- A **50 Hz picture** (*System Mode: PAL*). In PAL-60 or NTSC, PlumE shows a message and waits until you change it.
- An SD card or USB stick for your documents.

## The two files

PlumE comes as two files. You will find both on the project's GitHub page, under *Releases*:

| File | What it is |
|---|---|
| `plume-26fU.crt` | The program itself, packed as a cartridge file (about 2 MB). The Hungarian and English word lists are inside it. |
| `plume-26fU.cfg` | A small settings file for the Ultimate: it switches on the turbo and the timing PlumE needs. |

## Installing

1. Copy both files into the same folder on your SD card or USB stick. A folder called `plume` is a good choice.
2. Put the card or stick into the Ultimate and switch it on.
3. Open the Ultimate's file browser and go to that folder.
4. Choose `plume-26fU.crt` and run it. Newer firmware loads the `.cfg` file by itself. With older firmware, load `plume-26fU.cfg` first, then run the `.crt`.

After a moment the PlumE screen appears with an empty document called *untitled*. That is all: there is nothing else to install.

> [!TIP]
> PlumE was tried with Ultimate firmware 1.2.1. The cartridge file is a large one (type *Megabyter*); if your Ultimate refuses it, update the firmware.

## The three Ultimate settings

The `.cfg` file makes three settings in the Ultimate's menu under *U64 Specific Settings*. If you prefer, you can make them by hand:

| Setting | Value |
|---|---|
| Turbo Control | C64U Turbo Registers |
| CPU Speed | 64 |
| Badline Timing | Disabled |

> [!IMPORTANT]
> The factory value of *Turbo Control* is *Off*. If the picture wobbles, or letters look broken or torn, this setting is the usual cause. Set it to *C64U Turbo Registers*.

## If the picture is cut off

Some monitors and TVs show the picture a little too far up, down or to one side, so that the menu bar or the status line is cut off. PlumE can move its picture:

| Keys | Move the picture |
|---|---|
| <kbd>CTRL</kbd>+<kbd>F1</kbd> | up |
| <kbd>CTRL</kbd>+<kbd>F3</kbd> | down |
| <kbd>CTRL</kbd>+<kbd>F5</kbd> | left |
| <kbd>CTRL</kbd>+<kbd>F7</kbd> | right |

The position is saved by itself a few seconds after your last key, and it comes back at every start. **Prefs > Screen position...** shows the same keys as a reminder.

![The Screen position window reminds you of the keys.](../images/shot-position.png)

## Your settings are remembered

Everything you choose in the *Prefs* menu, such as the font, the colour theme or the spelling checker, is saved in a small file on the Ultimate's Flash memory (`/Flash/config/plumeu.cfg`). The next time you start PlumE, it looks exactly as you left it. You never have to save the settings yourself.

## Leaving PlumE

To leave PlumE, click the small square at the far left of the title bar (the *close box*). If your document has unsaved changes, PlumE asks *Discard unsaved changes?* first, so that nothing is lost by accident. You can also simply switch the computer off, but only after saving your work.
