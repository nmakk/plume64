# PlumE 26f-U User's Manual

**[Download the manual as a PDF](PlumE-26fU-Manual.pdf)**, typeset like the ring-bound computer manuals of the 1980s, or read the chapters here on GitHub:

1. [Welcome to PlumE](chapters/01-welcome.md)
2. [Getting Started](chapters/02-getting-started.md)
3. [A Tour of the Screen](chapters/03-the-screen.md)
4. [Your First Letter](chapters/04-first-letter.md)
5. [Moving Around and Selecting](chapters/05-moving-and-selecting.md)
6. [Editing](chapters/06-editing.md)
7. [Formatting](chapters/07-formatting.md)
8. [Pictures](chapters/08-pictures.md)
9. [Tables](chapters/09-tables.md)
10. [Formulas](chapters/10-formulas.md)
11. [Spelling](chapters/11-spelling.md)
12. [Files](chapters/12-files.md)
13. [Printing](chapters/13-printing.md)
14. [Preferences](chapters/14-preferences.md)
15. [The Keyboard](chapters/15-keyboard.md)
16. [When Something Goes Wrong](chapters/16-trouble.md)
17. [PlumE on iPhone and iPad](chapters/17-ios.md)

Appendix A: [Key Reference](chapters/a1-keys.md) · Appendix B: [Limits and Facts](chapters/a2-limits.md)

## Updating the manual for a new release

Everything is plain Markdown, one file per chapter. Keys are written as `<kbd>F1</kbd>`, boxes as GitHub alerts (`> [!TIP]`), and a picture on its own line becomes a numbered figure.

1. Edit the chapters. A new chapter goes into the `chapters` list in [`manual.json`](manual.json), which also holds the edition, the date and the PDF's name.
2. New screenshots: build the editor and run the emulator script, which makes every `images/shot-*.png` again:
   `cd tools/upic && ./build.sh && ../../build/pypyenv/bin/python ../../docs/manual/tools/shots.py`
3. Build the PDF (needs pandoc, Google Chrome and pypdf):
   `python3 -m venv build/docenv && build/docenv/bin/pip install pypdf pillow` (once), then
   `build/docenv/bin/python docs/manual/build.py`

The look is in [`style/manual.css`](style/manual.css). The fonts in [`fonts`](fonts) are EB Garamond, Pinyon Script and IBM Plex Mono, under the SIL Open Font Licence (the licence files are next to them).
