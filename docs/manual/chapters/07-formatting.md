# Formatting

Formatting is how your text looks: the style of the letters, their colour, the position of each paragraph, and the font on the screen. Good formatting makes a document easy to read: a bold title, a centred heading, one red warning word.

## Styles: bold, italic, underline

| Style | Key | Button | Menu |
|---|---|---|---|
| **Bold** | <kbd>F3</kbd> | **B** | **Style > Bold** |
| *Italic* | <kbd>F5</kbd> | *I* | **Style > Italic** |
| Underline | <kbd>F7</kbd> | U | **Style > Underline** |
| none of them | | | **Style > Plain** |

**With a selection**, the key switches the style on or off for the selected text. **Without a selection**, it changes the letter at the cursor, and what you type next continues in that style.

The styles can be combined: a word can be bold *and* italic *and* underlined. **Style > Plain** removes all styles, colours and reverse video from the selection at once.

![The Style menu.](../images/shot-menu-style.png)

> [!NOTE]
> A style or colour can be given to about 2500 characters at a time. For a longer selection PlumE says *Selection too big (~2500).* Simply do it in two or three parts.

## Colours

The eight text colours are on the number keys, held with <kbd>CTRL</kbd>, just as on the C64's own screen editor:

| Keys | Colour | Keys | Colour |
|---|---|---|---|
| <kbd>CTRL</kbd>+<kbd>1</kbd> | black (normal) | <kbd>CTRL</kbd>+<kbd>5</kbd> | purple |
| <kbd>CTRL</kbd>+<kbd>2</kbd> | white | <kbd>CTRL</kbd>+<kbd>6</kbd> | green |
| <kbd>CTRL</kbd>+<kbd>3</kbd> | red | <kbd>CTRL</kbd>+<kbd>7</kbd> | blue |
| <kbd>CTRL</kbd>+<kbd>4</kbd> | cyan | <kbd>CTRL</kbd>+<kbd>8</kbd> | yellow |

The **Color** menu lists them too. Pressing the colour that a selection already has takes it back to normal.

Each letter can have its own colour: there is no "colour clash" in PlumE, even inside a word.

## Reverse video

**Reverse video** (RVS) swaps the letter's colour and its background, like the C64's own reverse mode: <kbd>CTRL</kbd>+<kbd>9</kbd> switches it on, <kbd>CTRL</kbd>+<kbd>0</kbd> off (**Style > RVS on / RVS off**). Use it sparingly, for a word that must stand out.

## Alignment

Alignment decides where the lines of a paragraph sit between the margins. It always belongs to a whole paragraph: put the cursor anywhere in it (or select several paragraphs) and choose:

| Keys | Button | Alignment | Good for |
|---|---|---|---|
| <kbd>C=</kbd>+<kbd>F1</kbd> | first | **Left** | ordinary text |
| <kbd>C=</kbd>+<kbd>F3</kbd> | second | **Centre** | titles, greetings |
| <kbd>C=</kbd>+<kbd>F5</kbd> | third | **Right** | dates, signatures |
| <kbd>C=</kbd>+<kbd>F7</kbd> | fourth | **Justify** | columns of text with straight edges on both sides |

The **Align** menu offers the same four.

![The Align menu, with its keys.](../images/shot-menu-align.png)

## Fonts on the screen

PlumE has two fonts, chosen in the **Prefs** menu:

- **Small font**, ticked: small proportional letters, about 70 characters to a line. You see more text at once.
- **Small font**, not ticked: the big font, larger and easier to read.

**Prefs > Fixed width** gives every letter the same width, like a typewriter. This is handy for lining up columns of numbers with spaces.

The font changes only how the text looks. The words, styles and colours stay exactly the same, and printing in graphics mode uses the font you chose (chapter 13).

## Colour themes

**Prefs > Themes**, or <kbd>CTRL</kbd>+<kbd>←</kbd>, cycles through four colour themes for the whole screen. The keyboard lights of the C64 Ultimate change with them.

![The four themes: the classic white page, green on black, blue, and yellow on black.](../images/shot-themes.png)

Choose the one that is easiest on your eyes. Like every setting, it is remembered.
