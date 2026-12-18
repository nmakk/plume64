# Images in PlumE 26f-U (design)

Status: implemented in 26f-U; some details changed on the way (the README describes the result). Branch `upic`; 26e-U is frozen at tag `v26eU` (671ce82).

## What the user sees

- An image sits at the start of a paragraph. The text flows beside it (wraps) for as long as the image is tall, then uses the full width again.
- Paragraph alignment decides the side: left / justified -> image at the left, text at the right; right -> image at the right, text at the left; centred -> the image alone in the middle, the text continues below it.
- The largest image is **160 x 100 pixels** (half the text width, 10 text lines). A bigger image is scaled down on load, keeping the aspect ratio. A smaller image keeps its size.
- 16 C64 colours, dithered on load.
- In the text the image behaves like one character: the cursor steps over it, one Delete removes it, a selection copies / cuts / pastes it, and Undo restores it.
- In 26d (classic, all C64s) the image shows as an `[IMG]` placeholder and is kept on save.

## Inserting an image (decided 2026-12-14)

- **Edit > Insert image...** opens the usual file chooser (D8 / C64U buttons).
- Files: **PNG, JPEG, and C64 pictures** (Koala multicolour, Art Studio hires). The type is told by the file's contents (PNG / JPEG signature, the C64 formats by length and load address).
- The image goes **into a new paragraph at the cursor**: at a paragraph start it goes before the text, otherwise the paragraph is split there. The text after it wraps beside it. Its side follows the paragraph's alignment, as for loaded images.
- Size: always fitted into 160 x 100; a smaller one keeps its size.
- How: the classic chooses and loads the file raw into the raw area and marks a free slot (state 1). The image tool decodes it. The Upic then reads the slot header and inserts `CR`, `IMG_C n k w` at the cursor through its own insert, so undo and the journal see it.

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

## The image tool (a third swapped-in program)

The classic overlays are nearly full (15 of 19 at 3.3-3.8 KB of 3.8 KB). The decoders therefore live in a separate assembly program, the **image tool**. It is swapped in from the REU the way the classic is, gets the whole C64 RAM, runs at 64 MHz and sits in its own cartridge banks.

- Load: the classic RTF reader turns the `\pict` hex into bytes and copies them to the **raw area** of the REU. It writes a directory entry (slot, type png / jpeg, offset, length, goal size) and emits `$0A n`. Back in the Upic, the image tool decodes every pending entry into its slot (decode, scale to 160 x 100, dither to 16 colours). An undecodable entry keeps the slot, marked "placeholder".
- Save: the Upic first runs the image tool, which encodes every used slot as a PNG into the raw area. Then the classic writes the RTF and hex-dumps those PNGs.
- The classic only gets: `\pict` capture, the hex dump on save, the `$0A n` pair in editing, and the `[IMG]` placeholder.

## REU map

Both engines reserve the same area at the top (today: 2 MB journal = $640000 on >= 8 MB REUs). The images add, below that reserve:

- the image store: 255 slots x 8 KB ($1F8000, about 2 MB),
- the raw area: 2 MB (pictures as they are in the file, or the PNGs to save; a bigger picture becomes a placeholder).

That is 4 MB on a >= 8 MB REU. Smaller REUs: no images (`[IMG]` placeholders only).

## Steps

1. The REU reserve in both engines. Classic: `\pict` capture into the raw area + directory, `$0A n` in the text, `[IMG]` drawing, the pair in editing. Upic: the pair drawn as `[IMG]`, the cursor / delete over it. Test files: `tools/imgtest/mkrtf.py`.
2. The image tool: the swap-in, PNG decode (inflate), scale + dither into the slots.
3. Upic: per-line width / offset in the line breaker, image rows in the ring.
4. JPEG decode (baseline).
5. Save: PNG encode in the image tool, `\shp` + hex dump in the classic.
6. PLM (own format) keeps the images too: later, after RTF works.
