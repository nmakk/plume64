# Images in PlumE 26f-U (design)

Status: design, not implemented. Branch `upic`; 26e-U is frozen at tag `v26eU` (671ce82).

## What the user sees

- An image sits at the start of a paragraph. The text flows beside it (wraps) for as long as the image is tall, then uses the full width again.
- Paragraph alignment decides the side: left / justified -> image at the left, text at the right; right -> image at the right, text at the left; centred -> the image alone in the middle, the text continues below it.
- The largest image is **160 x 100 pixels** (half the text width, 10 text lines). A bigger image is scaled down on load, keeping the aspect ratio. A smaller image keeps its size.
- 16 C64 colours, dithered on load.
- In the text the image behaves like one character: the cursor steps over it, one Delete removes it, a selection copies / cuts / pastes it, and Undo restores it.
- In 26d (classic, all C64s) the image shows as an `[IMG]` placeholder and is kept on save.

## Document format

- The document stays a byte stream that both engines share. Almost every code below 32 and from $C0 up is taken (style / RVS markers, alignment, CR). Free: $00, $0A, $BE, $BF.
- An image = **2 bytes: $0A, n** (n = 1..255, the image slot). Both engines treat the pair as one unit (cursor, delete, selection, undo, find skips it).
- The pair is the first thing in its paragraph (after an alignment code, if any). Inserting it elsewhere starts a new paragraph.
- Copy / paste duplicates the pair: the same slot shows twice and its data is stored once.

## Image store (REU)

- Slots 1..255, each: width (1 byte), height (1 byte), then width x height pixels at 4 bits (160 x 100 = 8000 bytes).
- The store grows down from the top of the REU, in 8 KB slots. The document area (`suf_end`) ends below it, so each loaded image takes 8 KB from the maximum document size.
- New, Open: the store is emptied. Save writes only the slots the text still uses.

## Layout and drawing (Upic)

- LH = 10, so an image takes `ceil(height / 10)` lines (at most 10).
- The line breaker gets a per-line width and left offset. Starting at the image line, the next k lines are narrower by the image width + 4 px gap (text at the right of a left image, or at the left of a right image). The narrowing goes on across paragraph ends until the k lines are used up.
- The line table records, for the lines beside an image, the slot and the image row band (0..k-1). `doline` stays untouched (cycle-exact); the ring line build (glyphs into the column buffers) also copies the image rows of the band from the REU into the image columns.
- Line index / far jumps: the image lines count as lines like any other.

## RTF (classic engine: load and save)

- Save: the image paragraph becomes a floating shape so Word wraps the text the same way:
  `{\shp{\*\shpinst\shpleft..\shptop..\shpright..\shpbottom..\shpwr2\shpwrk1|2 ...{\sp{\sn pib}{\sv {\pict\pngblip\picw W\pich H\picwgoal..\pichgoal.. <hex>}}}}}`
  plus `{\shprslt ...}` with an inline `\pict` for readers without shapes.
  The PNG is 4-bit palette, deflate "stored" blocks (no compression): simple and valid.
- Load:
  - `\pict` inside `\shp` / `\shppict` / `\nonshppict`: take the first one we can decode, skip the alternative (`\nonshppict` when `\shppict` was read).
  - `\pngblip`: inflate, unfilter, palette / truecolour / grey -> RGB.
  - `\jpegblip`: baseline JPEG (Huffman, 8x8 IDCT, YCbCr 4:4:4 / 4:2:0). Progressive JPEG: `[IMG]` placeholder.
  - Then scale to fit 160 x 100, dither to the 16 colours, store in a slot, emit `$0A n`.
  - Other formats (`\emfblip`, `\wmetafile`, ...): skipped (the text keeps no placeholder).
  - Inline (non-floating) pictures from other programs are wrapped the same way.
- The hex data is decoded as a stream (the file is already in the REU on SD loads), so no image needs to fit in C64 RAM.
- Code: the decoders in their own overlays (assembly where speed matters), in their own cartridge banks.

## Steps

1. Classic: the image store, the `$0A n` pair in editing, `[IMG]` drawing, RTF load (PNG, JPEG) and save. Test files made on the Mac (Word / LibreOffice / TextEdit-converted RTFs).
2. Upic: per-line width / offset in the line breaker, image rows in the ring, cursor / selection / delete over the pair.
3. PLM (own format) keeps the images too: later, after RTF works.
