# Printing

Sooner or later a document wants to be on paper. PlumE prints on a Commodore dot-matrix printer, or on the C64 Ultimate's built-in **virtual printer**, which turns each page into a picture file you can print on any modern printer or send by e-mail.

![A page printed in colour by the Ultimate's virtual printer.](../images/print-page.png)

## The three ways of printing

The **Print** menu offers:

| Command | Key | What you get |
|---|---|---|
| **Graphics** | <kbd>CTRL</kbd>+<kbd>P</kbd> | the page as you see it: fonts, styles, colours, alignment, tables and pictures |
| **Text** | | fast printing with the printer's own letters, black and white |
| **Wide text** | | the same in double-width letters |
| **U: Eject page** | | pushes the last page out of the virtual printer, so that its file is written |

![The Print menu.](../images/shot-menu-print.png)

**Graphics** is the one you will use most. It prints with the font you chose in the *Prefs* menu: the small or the big one, proportional or fixed width. A document with colours or pictures is printed **in colour** on the virtual printer; a real Commodore printer (MPS-803, MPS-801) prints it in black and white.

**Text** and **Wide text** use the printer's own characters. They are much faster but plain: no styles, no pictures, no alignment.

## Choosing the pages

Before printing, PlumE counts the pages and asks which ones you want:

```
 Select pages to print
 FROM: 1   ->   TO: 12   (of 12)

 Time needed: 17 min          left/right: from/to
                              up/down: -/+
                    [ OK ]   [ Cancel ]
```

1. <kbd>CRSR ⇄</kbd> (or a click on the number) chooses **FROM** or **TO**.
2. <kbd>CRSR ⇅</kbd> makes the chosen number bigger; <kbd>SHIFT</kbd>+<kbd>CRSR ⇅</kbd> makes it smaller.
3. **Time needed** tells you, for the pages you chose, about how long the printer will work.
4. <kbd>RETURN</kbd> or **OK** prints. <kbd>RUN/STOP</kbd> or **Cancel** goes back to your text.

**Example.** You corrected a typing mistake on page 7 of a 12-page story. Press <kbd>CTRL</kbd>+<kbd>P</kbd>, set FROM to 7 and TO to 7, and press <kbd>RETURN</kbd>. Only the page you changed is printed again.

While printing, a bar shows how far it has got. <kbd>RUN/STOP</kbd> stops the print. At the end, PlumE pushes the last page out by itself.

## How long it takes

A dot-matrix printer prints graphics line by line, and every line takes about the same time, however full it is:

| Mode | About |
|---|---|
| Graphics, black and white | 1 second per line, about 1½ minutes per page |
| Graphics, in colour | a little more than 1 second per line |
| Text, Wide text | a tenth of a second per line |

A page with a big photo takes longer than a page of text, because the picture is printed dot by dot.

## How a page is laid out

- **Graphics**: 88 lines to a page. A line is never cut by the end of a page.
- A **picture** is never split between two pages: if it does not fit at the bottom, it starts on the next page.
- Text that stands beside a picture on the screen is printed below it.
- **Text** and **Wide text**: 60 lines to a page.

## Pages on the screen

You do not have to print to know how many pages your document has. Outside a table, the status line shows the **page** the cursor is on and the total: `Page 5/12`. It is the page and total that a *Graphics* print will have.

- The pages are counted while you rest, so counting never slows your typing. Until the count is ready, the field shows `Page ~`. After a change, it is counted again.
- PlumE does not print to find the pages: it works them out from the lines of your document. A full line on the screen is a little less than a printed line (the paper is wider than the screen), the last line of each paragraph, each row of a table and each strip of a picture count as whole printed lines, and a picture is moved whole to the next page, just as in the print.
- The page changes at exactly the same line whether you go down or up through the document.

Tested against real printouts, the count was exact with both fonts. In other documents it may now and then be one page off.

## The virtual printer of the C64 Ultimate

The Ultimate can pretend to be a printer and save each page as a **PNG picture** on its storage. PlumE sets it to colour by itself when a document has colours, and back afterwards. Each page becomes one file. Print those files from your PC, or keep them as a picture of your document.

> [!TIP]
> If the last page of an earlier print is still waiting in the virtual printer, **Print > U: Eject page** pushes it out and writes its file.

## A real printer

PlumE prints on a Commodore MPS-803 or MPS-801 (or a compatible) as **device 4**. The margins are set for A4 paper, and the paper stops after the last line so that you can tear it off.
