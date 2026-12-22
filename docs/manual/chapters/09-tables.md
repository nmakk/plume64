# Tables

A table puts information in rows and columns: a price list, a timetable, a household budget. In PlumE a table is part of your text, its cells grow with their contents, and it can even calculate (the next chapter shows how).

## Inserting a table

1. Put the cursor on an empty line where the table should go.
2. Choose **Table > Insert table...**. A small window asks for the size.
3. Press <kbd>CRSR ⇄</kbd> (and <kbd>SHIFT</kbd>+<kbd>CRSR ⇄</kbd>) to set the number of **columns**, from 1 to 10.
4. Press <kbd>CRSR ⇅</kbd> (and <kbd>SHIFT</kbd>+<kbd>CRSR ⇅</kbd>) to set the number of **rows**.
5. Press <kbd>RETURN</kbd>. The empty table appears, with the cursor in its first cell.

![Choosing the size of a new table.](../images/shot-table-dialog.png)

## Moving from cell to cell

| Key | Where it goes |
|---|---|
| <kbd>CTRL</kbd> alone, or <kbd>CTRL</kbd>+<kbd>I</kbd> | the next cell (at the end of a row, the first cell of the next row) |
| <kbd>SHIFT</kbd>+<kbd>CTRL</kbd>+<kbd>I</kbd> | the previous cell |
| the cursor keys | through the text, and from cell to cell |
| <kbd>RETURN</kbd> | the cell below (a formula is worked out first) |
| <kbd>SHIFT</kbd>+<kbd>HOME</kbd> | the start of the cell, then its end |
| a mouse click | straight into any cell |

While the cursor is in a table, the status line shows which cell it is in: `B3 from A1-C4` means *column B, row 3, in a table that goes from A1 to C4*. Columns are lettered A to J from the left, rows numbered from 1 at the top, as in a spreadsheet.

## Example: a shopping list

Insert a table of **3 columns and 4 rows**, then type (the ⇥ sign means "press <kbd>CTRL</kbd> alone"):

```
Fruit ⇥ Kilos ⇥ Price ⇥
Apples ⇥ 4 ⇥ =b2*350 ⇥
Pears ⇥ 2,5 ⇥ =b3*420 ⇥
Total ⇥ =sum(above) ⇥ =sum(above)
```

![The shopping list. The cursor is in cell C2, which shows its result with the formula below it.](../images/shot-table.png)

The cells starting with `=` are **formulas**: PlumE calculates them and shows the result. Chapter 10 is all about them.

## Text in cells

The text in a cell wraps at the cell's edge, and the row grows taller to hold it, up to 24 lines (then PlumE says *Cell full (24 lines).*). The text in a cell can have styles and colours, just like ordinary text.

## Changing a table

The **Table** menu works on the table the cursor is in:

| Command | What it does |
|---|---|
| **Row above** / **Row below** | inserts an empty row above or below the cursor's row |
| **Delete row** | deletes the cursor's row |
| **Column left** / **Column right** | inserts an empty column at that side |
| **Delete column** | deletes the cursor's column |
| **Delete table** | deletes the whole table |
| **Recalculate** | works out all formulas again |

![The Table menu.](../images/shot-menu-table.png)

## Selecting in tables

A selection that starts inside a cell stays inside that cell: cut, copy, paste and colours act on that cell only. This keeps the table whole. To copy or delete whole tables, select them together with text before and after them; a selection that is neither gives the message *Select whole tables, or text inside one cell.*

## Tables in files

Tables are kept in **PLM** and **RTF** files. In RTF a PlumE table is a real table that Word and LibreOffice understand, and formulas become Word fields. A table made in another program is read with columns of equal width.
