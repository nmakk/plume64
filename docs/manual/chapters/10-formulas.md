# Formulas

A table cell that starts with `=` is a **formula**: instead of text, it holds a small calculation, and the cell shows its result. Change a number in the table, and every result that depends on it changes too. This is what makes a table "calculate".

If you have used a spreadsheet such as Excel, or the formula fields of Word, you will feel at home. If not, do not worry: this chapter starts from the beginning.

## Your first formula

Insert a table with 2 columns and 3 rows, and type `12` in A1 and `30` in A2. Now move to B1 and type:

```
=a1+a2
```

Move out of the cell (press <kbd>RETURN</kbd>, or <kbd>CTRL</kbd> alone). The cell now shows `=42`: the result, with an `=` before it so that you can tell results from typed numbers. Click the cell again and you see the formula itself, ready to be changed.

Now change `12` to `20` and leave the cell: B1 shows `=50`. That is the whole idea.

## Cell names

Every cell has a name made of its **column letter** and its **row number**: the columns are `A` to `J` from the left, the rows `1`, `2`, `3`... from the top. `B3` is the second column, third row. Capital and small letters are the same: `b3` is `B3`.

| You write | It means |
|---|---|
| `B2` | one cell |
| `B2:D5` | a range: every cell from B2 to D5 |
| `B2;B4;D2:D5` | a list, for the functions below |
| `ABOVE`, `BELOW`, `LEFT`, `RIGHT` | every cell in that direction from this one, as in Word |

## Numbers

Type numbers the way you write them: `1250,5` or `1250.5`. In a cell you may also write `1 250`, `1.250.000` or `50 000 Ft`: the spaces, the thousands points and the word after the number are ignored. Because a point before exactly three digits separates thousands, write decimals with a **comma**: `2,5`.

Results are shown rounded to two decimals (`42,50`), and whole numbers without decimals (`42`). Inside, four decimals are kept. The largest number is about 3600 billion.

## Arithmetic

| Sign | Meaning | Example | Result |
|---|---|---|---|
| `+` `-` | add, subtract | `=7-2,5` | 4,50 |
| `*` `/` | multiply, divide | `=10/4` | 2,50 |
| `%` | percent | `=200*27%` | 54 |
| `^` | power (a whole exponent, 0 to 255) | `=2^10` | 1024 |
| `-` | a negative number | `=-3+5` | 2 |
| `( )` | brackets: work this out first | `=(2+3)*4` | 20 |

As in school, `*` and `/` come before `+` and `-`: `=2+3*4` is 14, but `=(2+3)*4` is 20.

> [!TIP]
> On the HUN keyboard the signs `*`, `=` and `^` are not where they are printed. Press <kbd>C=</kbd>+<kbd>SPACE</kbd> to switch to the C64 layout while you type formulas, and again to switch back (see chapter 15).

## Functions

A function works on a group of numbers. Its items go in brackets, separated by `;` (a semicolon, because the comma belongs to the numbers). Empty cells and text are left out.

| Function | What it gives | Example | Result |
|---|---|---|---|
| `SUM` | the total | `=SUM(2;3;4)` | 9 |
| `AVERAGE` | the average | `=AVERAGE(2;3;4)` | 3 |
| `MIN` | the smallest | `=MIN(2;3;4)` | 2 |
| `MAX` | the largest | `=MAX(2;3;4)` | 4 |
| `COUNT` | how many numbers | `=COUNT(2;3;4)` | 3 |
| `PRODUCT` | all multiplied | `=PRODUCT(2;3;4)` | 24 |

And these work on a single number:

| Function | What it gives | Example | Result |
|---|---|---|---|
| `ROUND(x;n)` | `x` rounded to `n` decimals | `=ROUND(1234,567;0)` | 1235 |
| | with `n` below 0: to tens, hundreds... | `=ROUND(1249;-2)` | 1200 |
| `INT(x)` | the whole part | `=INT(7,99)` | 7 |
| `ABS(x)` | without its sign | `=ABS(-3)` | 3 |
| `SIGN(x)` | 1, 0 or -1, by the sign | `=SIGN(-3)` | -1 |
| `MOD(x;y)` | the remainder of x / y | `=MOD(17;5)` | 2 |

Functions can be combined with everything else: `=ROUND(SUM(ABOVE)*27%;0)` adds up the cells above, takes 27 percent of the total, and rounds it to a whole number.

## Example: a household budget

| | A | B |
|---|---|---|
| **1** | Rent | 120000 |
| **2** | Food | 85000 |
| **3** | Travel | 23500 |
| **4** | Total | `=SUM(ABOVE)` |
| **5** | Per day | `=ROUND(B4/30;0)` |

B4 shows `=228500`, and B5 the money for one day, `=7617`.

## When results are worked out

The table is calculated when you leave a changed cell, when you press <kbd>RETURN</kbd>, when a document is opened, before printing, and with **Table > Recalculate**. Meanwhile the pointer is a small calculator.

## When something is wrong

| You see | It means |
|---|---|
| `?` | a mistake in the formula, a division by 0, a number that is too large, or cells that refer to each other in a circle |
| a result that wraps | the result is wider than its column; make the column wider or the number shorter |

Word's `IF`, `AND`, `OR`, `NOT` and comparisons are not part of PlumE; a formula that uses them shows `?`.
