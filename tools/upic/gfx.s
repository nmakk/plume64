; ======================================================================================
; Graphics : pens, rectangles, bevels, glyphs (styled, 16-bit patterns, OR-drawn), pointer.
; Buffer layout : one page per byte column (COLHI), low nibble = left pixel.
; Screen rows of the scrolling columns go through ROWMAP (bands : identity, ring : rotated);
; the fixed columns (>= FIXC) always use the screen row.
; ======================================================================================
CA      = PENA                  ; colour bytes for a nibble (pixels 0,1)
CB      = PENA+16               ; (pixels 2,3)
KA      = PENA+32               ; keep masks
KB      = PENA+48
NIB0    = PENA+64               ; glyph nibbles per line row (10 rows each)
NIB1    = PENA+80
NIB2    = PENA+96
NIB3    = PENA+112

; ---------------- pens ----------------
; A = colour (0..15) of the set pixels
pen:    cmp g_pen
        beq @x
        sta g_pen
        asl
        asl
        asl
        asl
        sta g_penh
        ldx #15
@l:     lda #0
        sta g_t
        txa
        and #8
        beq @a1
        lda g_pen
        sta g_t
@a1:    txa
        and #4
        beq @a2
        lda g_t
        ora g_penh
        sta g_t
@a2:    lda g_t
        sta CA,x
        lda #0
        sta g_t
        txa
        and #2
        beq @b1
        lda g_pen
        sta g_t
@b1:    txa
        and #1
        beq @b2
        lda g_t
        ora g_penh
        sta g_t
@b2:    lda g_t
        sta CB,x
        dex
        bpl @l
@x:     rts

        .segment "INIT"
mk_masks:                               ; keep masks (constant)
        ldx #15
@l:     lda #0
        sta g_t
        txa
        and #8
        bne @a1
        lda #$0F
        sta g_t
@a1:    txa
        and #4
        bne @a2
        lda g_t
        ora #$F0
        sta g_t
@a2:    lda g_t
        sta KA,x
        lda #0
        sta g_t
        txa
        and #2
        bne @b1
        lda #$0F
        sta g_t
@b1:    txa
        and #1
        bne @b2
        lda g_t
        ora #$F0
        sta g_t
@b2:    lda g_t
        sta KB,x
        dex
        bpl @l
        lda #$FF
        sta g_pen
        rts
        .segment "CODE"

; ---------------- ROWMAP : screen row -> buffer row of the scrolling columns ----------------
; zr_s16 = RING0 + r0 (first visible ring row)
mk_rowmap:
        ldx #0
@b:     txa
        sta ROWMAP,x
        inx
        cpx #TOPB
        bne @b
        lda zr_s16
@r:     sta ROWMAP,x
        clc
        adc #1
        cmp #RING0+RR
        bne @n
        lda #RING0
@n:     inx
        cpx #BOT0
        bne @r
@c:     txa
        sta ROWMAP,x
        inx
        bne @c
        rts

        .segment "CODE"
; ---------------- fast glyph : plain letters, full bytes (fg on bg), five column pointers (ucore glyph_blk) ----------------
        .segment "FRAG1"
FA      = PENA+128              ; fg/bg colour bytes for a nibble (pixels 0,1)
FB      = PENA+144              ; (pixels 2,3)
        .segment "CODE"
; A = fg, X = bg : the tables (only when they change)
pen2:   cmp f2_fg
        bne @b
        cpx f2_bg
        bne @b
        rts
@b:     sta f2_fg
        stx f2_bg
        ldy #15
@l:     tya                             ; pixel 0 : bit 3, pixel 1 : bit 2 (FA) ; 2 : bit 1, 3 : bit 0 (FB)
        lsr
        lsr
        jsr @pair
        sta FA,y
        tya
        jsr @pair
        sta FB,y
        dey
        bpl @l
        rts
@pair:  ldx f2_bg                        ; A bit 1 = left pixel, bit 0 = right -> byte (left = low nibble)
        lsr
        bcc @a
        ldx f2_fg
@a:     stx f2_t
        ldx f2_bg
        lsr
        bcc @c
        ldx f2_fg
@c:     lda f2_t
        asl
        asl
        asl
        asl
        stx f2_t
        ora f2_t
        rts
f2_fg:  .byte $FF
f2_bg:  .byte $FF
        .segment "CODEV"
f2_t:   .byte 0
        .segment "FRAG1"
; g_ch, g_x, g_b, rows g_ra..g_rb (glyph rows only : 1..8), document font ; g_x += width
glyph_fast:
        lda g_ch
        sec
        sbc #32
        tay
        lda FWID,y
        sta g_w
        lda #0                          ; q = FBITS + idx*8
        sta g_q+1
        tya
        asl
        rol g_q+1
        asl
        rol g_q+1
        asl
        rol g_q+1
        adc #<FBITS
        sta g_q
        lda g_q+1
        adc #>FBITS
        sta g_q+1
        lda g_ra                        ; rows : max(ra, 1) .. min(rb, 9)
        bne @r0
        lda #1
@r0:    sta g_y0b
        lda g_rb
        cmp #9
        bcc @r1
        lda #9
@r1:    cmp g_y0b
        bne *+5
        jmp @adv
        bcs *+5
        jmp @adv
        clc
        adc g_b
        sta g_y1b
        lda g_y0b
        clc
        adc g_b
        sta g_y0b
        lda g_b                         ; q -= g_b + 1 : (q),y with y = buffer row = g_b + r gives glyph row r - 1
        sec
        adc #0
        sta f2_t
        lda g_q
        sec
        sbc f2_t
        sta g_q
        bcs @q3
        dec g_q+1
@q3:    lda g_x+1                       ; the five column pointers (past the text : a scratch page)
        lsr
        lda g_x
        ror
        tax
        cmp #FIXC-4
        bcs @slw
        lda COLHI,x
        sta gf0+1
        lda COLHI+1,x
        sta gf1+1
        lda COLHI+2,x
        sta gf2+1
        lda COLHI+3,x
        sta gf3+1
        lda COLHI+4,x
        sta gf4+1
        jmp @pz
@slw:   ldy #0
@cp:    lda #>PSAVE
        cpx #FIXC
        bcs @cs
        lda COLHI,x
@cs:    sta gf0+1,y
        inx
        iny
        iny
        cpy #10
        bne @cp
@pz:    lda #0
        sta gf0
        sta gf1
        sta gf2
        sta gf3
        sta gf4
        ldy g_y0b
        lda g_x
        and #1
        bne @odd
@ev:    lda (g_q),y
        sta g_hi
        lsr
        lsr
        lsr
        lsr
        tax
        lda FA,x
        sta (gf0),y
        lda FB,x
        sta (gf1),y
        lda g_hi
        and #15
        tax
        lda FA,x
        sta (gf2),y
        lda FB,x
        sta (gf3),y
        iny
        cpy g_y1b
        bne @ev
        beq @adv
@odd:   lda (g_q),y                     ; odd x : one pixel right ; the first byte keeps its left pixel
        sta g_hi
        lda (gf0),y
        and #$0F
        sta g_lo
        lda f2_bg
        ldx g_hi
        bpl @o0
        lda f2_fg
@o0:    asl
        asl
        asl
        asl
        ora g_lo
        sta (gf0),y
        lda g_hi
        asl
        sta g_lo
        lsr
        lsr
        lsr
        lsr
        tax
        lda FA,x
        sta (gf1),y
        lda FB,x
        sta (gf2),y
        lda g_lo
        and #15
        tax
        lda FA,x
        sta (gf3),y
        lda FB,x
        sta (gf4),y
        iny
        cpy g_y1b
        bne @odd
@adv:   lda g_x
        clc
        adc g_w
        sta g_x
        bcc @x
        inc g_x+1
@x:     rts
        .segment "CODE"
; ---------------- glyphs ----------------
; g_ch = code (32..189), g_x (16) = x, g_st = style (1 bold, 2 italic, 4 underline), g_b = buffer row of line row 0,
; rows g_ra .. g_rb-1 (line rows : 0 blank, 1..8 glyph, 9 underline), g_fw / g_fb = font widths / bits,
; colour : pen ; columns >= g_clip are not drawn. g_x += width (+1 bold).
glyph:  lda g_ch
        sec
        sbc #32
        bcs @c
        rts                             ; control code : nothing, no width
@c:     tay
        lda (g_fw),y
        sta g_w
        lda g_st
        and #1
        clc
        adc g_w
        sta g_w                         ; width with bold
        lda #0                          ; bits pointer = fb + idx*8
        sta g_q+1
        tya
        asl
        rol g_q+1
        asl
        rol g_q+1
        asl
        rol g_q+1
        clc
        adc g_fb
        sta g_q
        lda g_q+1
        adc g_fb+1
        sta g_q+1
        ldx g_ra                        ; the rows : 16-bit patterns -> nibbles
@row:   lda #0
        sta g_lo
        cpx #0
        beq @put0
        cpx #9
        beq @ul
        txa                             ; glyph row x-1
        tay
        dey
        lda (g_q),y
        sta g_hi
        lda g_st
        and #1
        beq @nb
        lda g_hi                        ; bold : smear one pixel right
        lsr
        sta g_t
        lda g_fsm                       ; (bit 0)
        lsr
        bcc @bn
        lda g_hi                        ; small font : keep the 1-pixel gaps
        asl
        eor #$FF
        and g_t
        sta g_t
@bn:    lda g_hi
        and #1
        beq @b9
        lda #$80
        sta g_lo
@b9:    lda g_hi
        ora g_t
        sta g_hi
@nb:    lda g_st
        and #2
        beq @sh
        cpx #5                          ; italic : the top half one pixel right
        bcs @sh
        lsr g_hi
        ror g_lo
        jmp @sh
@ul:    lda g_st                        ; underline row
        and #4
        beq @put0
        ldy g_w                         ; g_w bits from the left
        lda #0
        sta g_hi
@um:    sec
        ror g_hi
        ror g_lo
        dey
        bne @um
        jmp @sh
@put0:  lda #0
        sta g_hi
@sh:    lda g_x                         ; odd x : one more pixel right
        and #1
        beq @sp
        lsr g_hi
        ror g_lo
@sp:    lda g_hi
        lsr
        lsr
        lsr
        lsr
        sta NIB0,x
        lda g_hi
        and #15
        sta NIB1,x
        lda g_lo
        lsr
        lsr
        lsr
        lsr
        sta NIB2,x
        lda g_lo
        and #15
        sta NIB3,x
        inx
        cpx g_rb
        beq @cols
        jmp @row
@cols:  lda g_x                         ; columns : ((x & 1) + w + italic + 1) / 2
        and #1
        clc
        adc g_w
        sta g_t
        lda g_st
        lsr
        and #1
        clc
        adc g_t
        adc #1
        lsr
        sta g_nc
        lda g_x+1
        lsr
        lda g_x
        ror
        sta g_c                         ; first column
        lda g_b                         ; buffer rows
        clc
        adc g_ra
        sta g_y0b
        lda g_b
        clc
        adc g_rb
        sta g_y1b
        lda #0
        sta g_j
@col:   lda g_c
        cmp g_clip
        bcs @done
        tax
        lda COLHI,x
        sta g_p+1
        lda #0
        sta g_p
        lda g_j                         ; nibble array j >> 1, table A (even j) / B (odd j)
        lsr
        tax
        lda nibtab,x
        sec
        sbc g_b
        sta @gn+1
        lda #>NIB0
        sbc #0
        sta @gn+2
        lda g_j
        and #1
        bne @tb
        lda #<KA
        sta @gk+1
        lda #<CA
        sta @gc+1
        jmp @go
@tb:    lda #<KB
        sta @gk+1
        lda #<CB
        sta @gc+1
@go:    ldy g_y0b
@gn:    ldx NIB0,y
        beq @s
        lda (g_p),y
@gk:    and KA,x
@gc:    ora CA,x
        sta (g_p),y
@s:     iny
        cpy g_y1b
        bne @gn
        inc g_c
        inc g_j
        lda g_j
        cmp g_nc
        bne @col
@done:  lda g_x                         ; advance
        clc
        adc g_w
        sta g_x
        bcc @r
        inc g_x+1
@r:     rts
nibtab: .byte <NIB0, <NIB1, <NIB2, <NIB3

; width of g_ch with style g_st in the font g_fw -> A
gwidth: lda g_ch
        sec
        sbc #32
        bcc @z
        tay
        lda g_st
        and #1
        clc
        adc (g_fw),y
        rts
@z:     lda #0
        rts

; ---------------- fonts (resident) ----------------
use_dfont:
        ldw g_fw, FWID
        ldw g_fb, FBITS
        lda d_small
        ora f_tmp
        sta g_fsm
        rts
; fonts from the REU (bank 0) : A = d_small : 1 small, 0 normal, +2 fixed width (r0..r2, t0 kept)
font_small_in:
        lda #1
font_load:
        tay
        ldx #5
@s:     lda r0,x
        pha
        dex
        bpl @s
        lda t0
        pha
        lda dm_cmd
        pha
        .assert <FONT = 0 .and <REU_FONT = 0, error
        lda #0
        sta t0
        sta r0
        sta r1
        lda #>FONT
        sta r0+1
        tya                             ; 0 normal $18, 1 small $10, 2, 3 with a fixed width $28, $20
        eor #1
        asl
        asl
        asl
        adc #>REU_FONT
        sta r1+1
        ldw r2, FLEN
        lda #$91
        jsr dma
        jmp gl_rs
        .segment "OV_UI"
        .include "uidraw.inc"
        .segment "CODE"
; ---------------- software pointer (Amiga 2.0 style : red, black below, light grey above ; 26f-U : 11 x 11, 3 colours) ----------------
PTRH    = 11
PTRW    = 11
PTR_LD  = 28                            ; the same with a text line drawn under it
PTR_LN  = 6                             ; raster lines for taking it away, the view's move and drawing it again
; the view moved : the ring's first row, and at once the pointer (drawn in the same rows) back to its place on the screen
r0_ptr: jsr ptr_hide
        jsr set_r0
; the pointer at the mouse position again (no frame without it)
ptr_refresh:
        jsr ptr_hide
ptr_show:
        lda g_pkh                       ; hidden by a key : until the mouse moves
        beq *+5
        jmp ps_chk
ptr_show2:
        lda #$FF
        sta g_plo
        lda #0
        sta g_phi
        sta g_pn
        sta g_pr
        lda m_x
        sta g_px
        lda m_x+1
        sta g_px+1
        lda m_y
        sta g_py
@row:   lda g_py
        clc
        adc g_pr
        bcc *+5
        jmp @x
        tax
        lda ROWMAP,x
        sta g_pbr                       ; buffer row (scrolling columns)
        cmp g_plo
        bcs @lo
        sta g_plo
@lo:    cmp g_phi
        bcc @hi
        sta g_phi
@hi:
        stx g_psr                       ; screen row (fixed columns)
        ldx g_pr
        jsr ptr_ld
        lda #0
        sta g_pc
@col:   asl g_pq2                       ; (16 bits a row : q fill, k outline ; q and k : the light edge)
        rol g_pq
        bcs @red
        asl g_pk2
        rol g_pk
        bcs *+5
        jmp @next
        lda #C_BLACK
        bpl @put
@red:   asl g_pk2
        rol g_pk
        lda #C_RED
        bcc @put
        lda #C_LGRY
@put:   sta g_pv
        lda g_px                        ; pixel x
        clc
        adc g_pc
        sta g_t
        lda g_px+1
        adc #0
        sta g_th
        cmp #>SW
        bcc @in
        bne @next
        lda g_t
        cmp #<SW
        bcs @next
@in:    lda g_th
        lsr
        lda g_t
        ror
        tax
        lda COLHI,x
        sta g_p+1
        lda #0
        sta g_p
        cpx #FIXC
        lda g_pbr
        bcc @sr
        lda g_psr
@sr:    tay
        ldx g_pn                        ; save the byte (restored in reverse order)
        cpx #255-2
        bcs @next
        lda g_p+1
        sta PSAVE,x
        tya
        sta PSAVE+1,x
        lda (g_p),y
        sta PSAVE+2,x
        inx
        inx
        inx
        stx g_pn
        lda g_t
        and #1
        bne @od
        lda (g_p),y
        and #$F0
        ora g_pv
        sta (g_p),y
        jmp @next
@od:    lda g_pv
        asl
        asl
        asl
        asl
        sta g_t
        lda (g_p),y
        and #$0F
        ora g_t
        sta (g_p),y
@next:  inc g_pc
        lda g_pc
        cmp #PTRW
        beq *+5
        jmp @col
        inc g_pr
        lda g_pr
        cmp #PTRH
        beq *+5
        jmp @row
@x:     lda #1
        sta g_pon
        rts

        .segment "CODEV"
; drawing into buffer rows g_y0 .. g_y1-1 : the pointer goes if it is there (ptr_unguard puts it back)
ptr_guard:
        lda #0
        sta g_pg
        lda g_pon
        beq @x
        lda g_y1
        sec
        sbc #1
        cmp g_plo
        bcc @x
        lda g_y0
        cmp g_phi
        beq @h
        bcs @x
@h:     inc g_pg
        jmp ptr_hd
@x:     rts
ptr_unguard:
        lda g_pg
        beq @x
        lda #0
        sta g_pg
        jmp ptr_show
@x:     rts
        .segment "CODE"
ptr_hd: ldy #PTR_LD
        bne ptr_h
ptr_hide:
        ldy #PTR_LN
ptr_h:  lda g_pon
        beq @x
        sty g_pq
        jsr lines_left                  ; (no picture between this and the pointer's return : the next frame when there is little time)
        cmp g_pq
        bcs @l
        jsr wait_frame
@l:     ldx g_pn
        beq @d
        dex
        dex
        dex
        stx g_pn
        lda PSAVE,x
        sta g_p+1
        lda #0
        sta g_p
        ldy PSAVE+1,x
        lda PSAVE+2,x
        sta (g_p),y
        jmp @l
@d:     lda #0
        sta g_pon
@x:     rts

; outline (k) and fill (r) bits, 16 pixels per row (26f-U : the left byte, the right one ; k and r : the light grey)
; a row of the pointer's shape (26f-U : its tables changed while the program works - calcdrv.s cc_ptr : the four loads)
ptr_ld:
pk_op:  lda ptr_k,x
        sta g_pk
        lda ptr_k2,x
        sta g_pk2
pr_op:  lda ptr_r,x
        sta g_pq
        lda ptr_r2,x
        sta g_pq2
        rts
        .assert pr_op - pk_op = 12 .and pr_op - ptr_ld = 12, error, "ptr_ld : cc_ptr's offsets"
        .segment "CODEF"
ptr_k:  .byte %01000000, %10110000, %01001100, %01000011, %00100000, %00100000, %00010001, %00010010, %00001001, %00001000, %00000000
ptr_k2: .byte %00000000, %00000000, %00000000, %00000000, %11000000, %00000000, %00000000, %10000000, %01000000, %10100000, %01000000
ptr_r:  .byte %11000000, %01110000, %00111100, %00111111, %00011111, %00011111, %00001111, %00001101, %00000100, %00000100, %00000000
ptr_r2: .byte %00000000, %00000000, %00000000, %00000000, %11000000, %11000000, %00000000, %10000000, %11000000, %01100000, %00100000
g_pk2:  .byte 0
g_pq2:  .byte 0
        .segment "CODE"

        .segment "CODED"
ps_chk: lda m_x
        cmp g_kx
        bne @un
        lda m_y
        cmp g_ky
        beq @x
@un:    lda #0
        sta g_pkh
        jmp ptr_show2
@x:     rts
        .segment "CODE"
