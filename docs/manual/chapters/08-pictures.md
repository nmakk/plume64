# Pictures

A picture says more than a thousand words, and in PlumE it can sit right beside them. You can put photos and drawings into your documents, from your PC, your camera or the C64's own paint programs.

![A picture with the text flowing beside it.](../images/shot-picture.png)

## The picture files PlumE reads

| Type | Where it comes from |
|---|---|
| **PNG** | PCs, Macs, screenshots, the web |
| **JPEG** | cameras and phones, the web |
| **Koala** | the C64 paint program *Koala Painter* and many others |
| **Art Studio** | the C64 paint program *OCP Art Studio* |

PlumE recognises the type from the contents of the file, so the name does not matter. *Progressive* JPEG files and *interlaced* PNG files cannot be read; if a picture is refused, save it again on the PC in the ordinary way.

> [!IMPORTANT]
> Pictures need the REU set to **16 MB**. With less, PlumE says *Images need a 16 MB REU.*

## Inserting a picture

1. Put the cursor where the picture should go.
2. Choose **Edit > Insert image...**. The file window opens.
3. Find the picture and double-click it.

PlumE now converts the picture to the 16 colours of the C64 and makes it smaller to fit into **160 × 100 dots** (a smaller picture keeps its size). A big JPEG takes a little while, about 15 seconds for a photo of 800 × 600 dots; then the picture appears in its own paragraph at the cursor.

## Where the text goes

The **alignment of the picture's paragraph** decides where the picture sits and where the text flows:

| Alignment | The picture | The text |
|---|---|---|
| Left | at the left | to its right |
| Right | at the right | to its left |
| Centre | in the middle | below it |

So to put the text on the left of a picture, click in the picture's paragraph and press <kbd>C=</kbd>+<kbd>F5</kbd> (right).

## A picture is like one big letter

For the cursor, a picture is a single character. The cursor steps over it with one press of a cursor key, and one <kbd>INST/DEL</kbd> just after it removes the whole picture. Undo brings it back. You can cut, copy and paste it like text.

## Good to know

- A document can hold up to **95 pictures**.
- A picture cannot go into a table cell (PlumE says *No pictures in a table.*).
- Pictures are saved in **PLM** and **RTF** files. Word and LibreOffice show the pictures in an RTF document; the other way round, the pictures inside an RTF file are read by PlumE too. A very large photo, whose file does not fit into the REU in the form an RTF file needs, is saved as you see it on the screen (a small PNG of at most 160 × 100 pixels).
- **Quick save** (<kbd>F1</kbd>) does not store the data of a newly inserted picture. After inserting a picture, save once with **File > Save** (<kbd>CTRL</kbd>+<kbd>S</kbd>).
- When printed, a picture is never cut in two by the end of a page: if it does not fit, it starts on the next page. Text beside a picture is printed below it.
