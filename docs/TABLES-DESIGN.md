# Tables in PlumE 26f-U (design)

Status: implemented in 26f-U; some details changed on the way (the README describes the result). Branch `upic`. The user's decisions (2026-12-16) are in the first section.

## What the user sees

```
+-----------+-----------+-----------+
| cell      | cell text | cell      |
|           | that goes |           |
|           | on        |           |
+-----------+-----------+-----------+
| ...       |           |           |
```

- A table is drawn with thin lines (a grid), not characters: a **border line** between rows, **content lines** with a
  vertical line at every column edge.
- Columns have a **fixed width** in pixels, the same in every row of the table. 1 to **10 columns**; the default is the
  text width divided equally. With many columns a column is narrow and the text goes downwards.
- A row is a border line and **1 to 5 content lines** (1 when made). A cell's text wraps to the next content line of
  its row; when the row has no more, a content line is added (the row grows), up to 5. A cell whose 5 lines are full
  takes no more text ("Cell full" in the status line). No scrolling inside a cell.
- Edit > Insert table...: a dialog with the number of columns and rows.
- Table operations: insert a row above / below, delete a row, insert a column left / right, delete a column, column
  width wider / narrower. Tab: the next cell (in the last cell of the table: a new row), Shift+Tab: the previous one.
- Calculations (later step): a cell whose text starts with `=` shows a result (sum of a range, + - * /).
- RTF: a real table (`\trowd \cellx \cell \row`), so Word / LibreOffice open it as a table and PlumE reads it back.

## Document format

The table stays inside the byte stream, line based: every display line of a table is one paragraph of the text, so the
existing engine (one display line = one contiguous piece of text, the line table LSL/LSH, cursor, selection, scrolling,
the window slides) keeps working. Two free codes: `$BE` and `$BF`.

- Border line: `$BE n w1 .. wn CR` : n = $20 + columns, wi = $20 + width of column i in 4-pixel units (TEXTW 304 = 76
  units ; a column at least 6 units). Every border line of a table carries the same widths (a width change rewrites
  them all), so any line can find the widths by looking back to the nearest border line.
- Content line: `$BF cell1 $BF cell2 .. $BF celln CR` : each `$BF` starts a cell, the cell's piece of text for this line
  follows it. A content line has exactly n cells.
- A row: a border line, then its content lines up to the next border line. The table ends with a border line.
- A cell's text is the pieces of its column in the row's content lines, joined with a space (RTF save, calculations).

## Upic: layout and drawing

- next_line: a `$BE` or `$BF` paragraph is one display line whatever its length (no wrapping by width: the cell pieces
  are kept short enough by the editing below).
- draw_line: a border line draws a horizontal rule with the column junctions; a content line draws every cell piece at
  its column's x (clipped to the column) and the vertical lines. Alignment codes, justification: not in tables.
- The widths: from the nearest border line above (a backward scan in the window; the window start inside a table : the
  slide keeps the table's first border line, like img_back keeps an image block).
- Code: a new overlay OV_TBL for editing and the dialog; the drawing part where it costs no overlay switch per line
  (the lesson of the images: OV_ED, or resident).

## Upic: editing

- The cursor moves through a cell piece; Right at its end goes to the next cell, Left at its start to the previous one;
  Up / Down go to the same column in the content line above / below (border lines are stepped over).
- Typing in a cell: when the piece gets wider than its column, the words that do not fit move to the start of the same
  cell in the next content line of the row (a new content line when there is none) ; this goes on down the column.
  Deleting pulls words back up when they fit.
- Return in a cell: a new content line under it in the row (the row grows, at most 5 lines). Delete / Backspace never remove a `$BE`,
  `$BF` or CR of a table line (only the table operations do).
- Selection, copy, paste: whole rows at first; cell text as plain text.
- Undo: every table operation goes into the journal as one block (as the image insert does).
- A table bigger than the window (2080 bytes): row operations work anywhere; column operations need the whole table in
  the window (else a message) in the first version.

## RTF (classic engine)

- Save: for each row, `\trowd` + `\cellx` (the column edges in twips, 1 px = 15 twips) + for every cell `\intbl` + its
  text (the pieces joined with spaces) + `\cell`, then `\row`. The classic writer gets a small asm helper (the C
  overlays are full).
- Load: `\trowd` starts a row, `\cellx` gives the widths, `\cell` ends a cell, `\row` ends the row. The classic writes a
  border line, one content line with the whole cell texts, and the closing border line ; the Upic splits an over-wide
  piece into content lines the first time the row is laid out (the same code as typing), so the classic needs no font
  measuring.
- Nothing is cut: a loaded row gets as many content lines as its longest cell needs (the 5-line limit only stops
  typing; a cell over it can still be edited and shortened). Columns past the 10th: their text goes into the 10th cell,
  joined with spaces.

## Steps

1. Format, layout and drawing (test documents made by a script; nothing editable yet). Tests in the emulator.
2. Cursor and editing in cells: moving, typing with the wrap down the column, Return, Tab, the protected codes.
3. Insert table dialog; insert / delete row and column; column width.
4. RTF save.
5. RTF load.
6. Calculations (`=` cells: SUM of a range, + - * /; the number format to be decided then).

Each step: emulator tests in regress.sh, then the machine, then a commit.

## Open questions

- Calculations: integers only, or decimals (how many digits)? Cell names A1, B2 as in spreadsheets?
- Copy / paste of a part of a table (some cells): later.
- 26d (the classic editor without the Upic) shows the codes as unknown characters; a plain-text fallback later.
