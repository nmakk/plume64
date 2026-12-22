# Spelling

PlumE can check your Hungarian spelling as you write. Words it does not know get a **red wavy line** underneath, so you can see a typing mistake at a glance.

## Switching it on

Choose **Prefs > Spelling**. A tick appears next to it, and the checker starts its work. PlumE remembers the choice, so it is still on the next time you start.

The Hungarian word list is inside the cartridge file; there is nothing to install. The checker needs the REU set to **16 MB** (otherwise it says *Needs a 16 MB REU.*).

## How it works

The checker reads your text while you are not typing or scrolling, so it never slows you down. A few moments after you stop, the red lines appear under the unknown words.

- The word you are typing is left alone until the cursor leaves it.
- **Names** (a capital letter in the middle of a sentence), abbreviations in capitals, words with digits in them, web addresses and formulas are never marked.

## Teaching it a word

A rare word, a technical term, a word from your own dialect: some correct words are simply not in the list. Put the cursor on such a word and choose **Edit > Learn word** (<kbd>CTRL</kbd>+<kbd>W</kbd>). The red line disappears, and the word is known from now on.

Only that exact form is learned. After teaching it *kukutyin*, the word *kukutyinban* is still marked; teach it too if you need it.

Your words are kept in a plain text file, `/Flash/config/plume-words.txt`, one word to a line. You can open it with PlumE itself to correct or remove a word; a removed word is forgotten at the next start.

## What it cannot do

The checker compares each word with its list; it does not understand grammar. A rare but correct word may be marked, and a mistyped word that happens to be another real word (*kör* instead of *kor*) is not noticed. It is a helpful eye, not a teacher.
