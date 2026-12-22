# Spelling

PlumE can check your spelling as you write, in **Hungarian** or in **English**. Words it does not know get a **red wavy line** underneath, so you can see a typing mistake at a glance.

## Switching it on, choosing the language

Choose **Prefs > Spelling**. A tick appears next to it, the language shows on the right of the item (**HU** or **EN**), and the checker starts its work. Choosing the item again moves on:

| Each time you choose it | With the HUN keyboard layout | With the C64 layout |
|---|---|---|
| first | Hungarian | English |
| second | English | Hungarian |
| third | off | off |

So the first choice always gives the language of your keyboard layout, and the second the other language. PlumE remembers both the switch and the language, so they are the same the next time you start.

Changing the layout later (<kbd>C=</kbd>+<kbd>SPACE</kbd>) does not change the language: you can type formulas with the C64 layout in a Hungarian letter, and the Hungarian checking goes on.

Both word lists are inside the cartridge file; there is nothing to install. When you switch to the other language, its list is copied into the REU in the background, a little in every moment you are not typing or scrolling: you can go on working, and the red lines appear once the list is in (a few seconds of rest are enough for English, a little more for Hungarian). The checker needs the REU set to **16 MB** (otherwise it says *Needs a 16 MB REU.*).

### The English list

The English list knows about 150,000 words, in **both American and British spelling**: *color* and *colour*, *organize* and *organise* are all right. A word with an apostrophe is checked in its parts, so *don't*, *it's* and *Peter's* are fine.

## How it works

The checker reads your text while you are not typing or scrolling, so it never slows you down. A few moments after you stop, the red lines appear under the unknown words.

- The word you are typing is left alone until the cursor leaves it.
- **Names** (a capital letter in the middle of a sentence), abbreviations in capitals, words with digits in them, web addresses and formulas are never marked.

## Teaching it a word

A rare word, a technical term, a word from your own dialect: some correct words are simply not in the list. Put the cursor on such a word and choose **Edit > Learn word** (<kbd>CTRL</kbd>+<kbd>W</kbd>). The red line disappears, and the word is known from now on.

Only that exact form is learned. After teaching it *kukutyin*, the word *kukutyinban* is still marked; teach it too if you need it.

Your words are kept in a plain text file, one word to a line: Hungarian words in `/Flash/config/plume-words.txt`, English words in `/Flash/config/plume-words-en.txt`. A word is learned for the language that is on. You can open the files with PlumE itself to correct or remove a word; a removed word is forgotten at the next start.

## What it cannot do

The checker compares each word with its list; it does not understand grammar. A rare but correct word may be marked, and a mistyped word that happens to be another real word (*kör* instead of *kor*, *form* instead of *from*) is not noticed. It is a helpful eye, not a teacher.
