; PlumE 26e-U : constants, memory map, zero page.
; Main code runs with $01 = $34 (all RAM, the RAM under I/O is plain memory); the raster IRQ
; switches to $35 for itself and restores $01. I/O is reached through kernel helpers (io_on/io_off).

; ---- screen geometry
COLS    = 168                   ; byte columns (2 pixels each) : 336 pixels (text width = 26d's 304)
FIXC    = COLS-8                ; first fixed column (right border with the scroller), x 320..335
SW      = 2*COLS                ; screen width in pixels
TOPB    = 24                    ; top band rows : menu bar (0..10) + window title bar (11..23)
RR      = 220                   ; ring rows (scrolling text area), 22 lines of LH
BOTB    = 256-TOPB-RR           ; bottom band rows (12) : status fields
RING0   = TOPB                  ; first ring row in a column page
BOT0    = TOPB+RR               ; first bottom band row (244)
LH      = 10                    ; text line height (row 0 blank, 1..8 glyph, 9 underline)
NSLOT   = RR/LH                 ; line slots in the ring (22)
PX0     = 4                     ; paper starts at x 4 (left window border 0..3)
PX1     = 2*FIXC                ; paper ends before x 320
TX0     = 10                    ; text start x
TEXTW   = 304                   ; wrap width (as 26d)
FIRST   = 28                    ; first raster line of the picture
IRQL    = FIRST-3               ; raster IRQ line

; ---- palette (C64 colour numbers)
C_BLACK = 0
C_WHITE = 1
C_RED   = 2
C_CYAN  = 3
C_PURP  = 4
C_GREEN = 5
C_BLUE  = 6
C_YEL   = 7
C_ORNG  = 8
C_BRWN  = 9
C_LRED  = 10
C_DGRY  = 11
C_MGRY  = 12
C_LGRN  = 13
C_LBLU  = 14
C_LGRY  = 15
C_ACT   = $10                   ; the window colour of the theme (rect maps it to `act`)
C_BAND  = C_DGRY                ; border colour around the picture

; ---- memory map
COLHI   = $0200                 ; column -> page (176 bytes)
DOCNAME = $02E2                 ; the document name for the title bar (28 bytes, from the classic)
KEYQ    = $02B0                 ; key queue : 16 indices, 16 modifiers
PD_LO   = $02FE                 ; (fix73) the lines still to draw after an edit (main.s dr_add), $FF : none
PD_HI   = $02FF
PD_LB   = $04FF                 ;   lbase when they were noted
KQN     = 8                     ; (fix70 : was 16) the queue length
KMNEW   = KEYQ + 2 * KQN        ; (fix70) the keys pressed since the last frame (8), then the matrix (8)
kmat    = KMNEW + 8
ROWMAP  = $0300                 ; screen row -> buffer row (scrolling columns)
PSAVE   = $0400                 ; pointer save-under : (page, row, value) x 85
NEWBUF  = $0500                 ; relayout : new lines (64 x lo, hi, style)
REND    = $E800                 ; generated renderer
PENA    = $F100                 ; pen / mask / nibble tables (128 bytes)
NYB     = $F200                 ; x >> 4 table for the renderer
FONT    = $F300                 ; font : widths[165] then bits[165*8] (1485 bytes) : 158 glyphs + 7 icons
FNG     = 166
FLEN    = FNG*9
FWID    = FONT
FBITS   = FONT+FNG
COPYR   = $F900                 ; generated zero-page copy routine
TEXT    = $D000                 ; document window (RAM under I/O, main code runs with $01 = $34)
MAXDOC  = $820                  ; 2080 (the window must hold a screen of text and a paragraph ; 26f-U : was 2592)
LSL     = $D820                 ; line starts (low, high), style at the line start : 102 entries each
LSH     = $D886
LSTY    = $D8EC
MAXL    = 100                   ; (26f-U : 158 -> 100, the room goes to CODED)
OVL     = $C000                 ; overlay window (4 KB)
CODEB   = $B800                 ; second resident code area (freed pages $B8-$BF)
REU_OVL = $80                   ; REU bank 0 : overlay n at $8000 + n * $1000
TRIG    = $FF00                 ; REU : writing here starts a deferred transfer (the byte is written back)
REU_FONT = $1000                ; REU bank 0 : small font $1000, normal font $1800 ; with a fixed width : $2000, $2800
CODED   = $D952                 ; main-only code under I/O ($01 = $34)
CODEF   = $FA00                 ; resident code at the top

; ---- zero page
; $90..$B9 : renderer zero-page column copies (NZP = 42), never touch
nl_pad  = $ED                   ; 26f-U : next_line : empty lines still to come under an image (cleared at start)
nl_band = $EE                   ;   lines still to come beside an image (narrower)
nl_bw   = $EF                   ;   the image's width / 2 + the gap (4), in columns
zr_ln   = $F0                   ; renderer : raster line
zr_sr   = $F1                   ; renderer : screen row
zr_dly  = $F2
zr_s16  = $F3                   ; renderer : first ring row (TOPB + r0)
zr_01   = $F4                   ; IRQ : saved $01
zr_frm  = $F5                   ; frame counter
TM_ON   = $F6                   ; (fix76) typing : 1 - the cursor drawn by its line (sel_rtm : a purple one-letter selection)
zr_t    = $F7                   ; IRQ scratch
zr_u    = $F8
zr_k    = $F9                   ; IRQ : key scan scratch
zr_px   = $FA                   ; mouse POT previous X
zr_py   = $FB                   ; mouse POT previous Y
zr_nact = $FC                   ; port 1 mask (wheel lines)
zr_wp   = $FD                   ; previous wheel bits
zr_s    = $FE                   ; IRQ pointer (2)

; main program zero page : $02..$8F, $BB..$EF
r0      = $02                   ; 16-bit work registers
r1      = $04
r2      = $06
r3      = $08
r4      = $0A
r5      = $0C
r6      = $0E
r7      = $10
p0      = $12                   ; pointers
p1      = $14
p2      = $16
p3      = $18
t0      = $1A                   ; byte temporaries
t1      = $1B
t2      = $1C
t3      = $1D
t4      = $1E
t5      = $1F
g_p     = $20                   ; gfx pointers (zero page)
g_q     = $22
g_fw    = $24                   ; font widths / bits
g_fb    = $26
