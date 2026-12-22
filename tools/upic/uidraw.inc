; user-interface drawing (included in the chrome overlay, and a copy in the menu overlay)
; ---------------- rectangles ----------------
; rect : x0 = g_x0 (16), x1 = g_x1 (16, exclusive), rows g_y0 .. g_y1-1 (screen), A = colour
rect:   cmp #C_ACT                      ; the theme's window colour
        bne @c
        lda act
@c:     and #15
        sta g_t
        asl
        asl
        asl
        asl
        ora g_t
        sta g_cc
        lda g_x0+1                      ; first / last column
        lsr
        lda g_x0
        ror
        sta g_c0
        lda g_x1
        sec
        sbc #1
        sta g_t
        lda g_x1+1
        sbc #0
        lsr
        lda g_t
        ror
        sta g_c1
        lda g_c0
        sta g_c
@col:   lda g_c
        cmp #COLS
        bcc @in
        rts
@in:    lda #0                          ; mask for this column
        sta g_km
        lda g_c
        cmp g_c0
        bne @nl
        lda g_x0
        and #1
        beq @nl
        lda #$0F                        ; left pixel outside
        sta g_km
@nl:    lda g_c
        cmp g_c1
        bne @nr
        lda g_x1
        and #1
        beq @nr
        lda g_km                        ; right pixel outside
        ora #$F0
        sta g_km
@nr:    lda g_km
        eor #$FF
        and g_cc
        sta g_cv
        ldx g_c
        lda COLHI,x
        sta g_p+1
        lda #0
        sta g_p
        ldx g_y0
        lda g_c
        cmp #FIXC
        bcs @fix
        lda g_km
        bne @mr
@fr:    ldy ROWMAP,x                    ; full bytes, scrolling column
        lda g_cv
        sta (g_p),y
        inx
        cpx g_y1
        bne @fr
        beq @nc
@mr:    ldy ROWMAP,x
        lda (g_p),y
        and g_km
        ora g_cv
        sta (g_p),y
        inx
        cpx g_y1
        bne @mr
        beq @nc
@fix:   txa
        tay
@fx:    lda (g_p),y
        and g_km
        ora g_cv
        sta (g_p),y
        iny
        cpy g_y1
        bne @fx
@nc:    lda g_c
        cmp g_c1
        beq @x
        inc g_c
        jmp @col
@x:     rts

; rectangle by position and size : r0 = x, r1 = w (16), t1 = y, t2 = h, A = colour
box:    pha
        lda r0
        sta g_x0
        clc
        adc r1
        sta g_x1
        lda r0+1
        sta g_x0+1
        adc r1+1
        sta g_x1+1
        lda t1
        sta g_y0
        clc
        adc t2
        sta g_y1
        pla
        jmp rect

; Amiga bevel : r0 = x, r1 = w, t1 = y, t2 = h ; A = 0 raised (white top/left, black bottom/right), 1 recessed
; t3 = face colour ($FF : no face)
bevel:  sta g_bv
        lda t3
        bmi @nf
        jsr box
@nf:    lda r0                          ; save the geometry
        sta g_bx
        lda r0+1
        sta g_bx+1
        lda r1
        sta g_bw
        lda r1+1
        sta g_bw+1
        lda t1
        sta g_by
        lda t2
        sta g_bh
        lda #1                          ; top edge
        sta t2
        lda g_bv
        jsr bv_hi
        jsr box
        lda g_bh                        ; left edge
        sta t2
        lda #0
        sta r1+1
        lda #1
        sta r1
        lda g_bv
        jsr bv_hi
        jsr box
        lda g_bx                        ; right edge
        clc
        adc g_bw
        sta r0
        lda g_bx+1
        adc g_bw+1
        sta r0+1
        lda r0
        bne @r1
        dec r0+1
@r1:    dec r0
        lda g_bv
        jsr bv_lo
        jsr box
        lda g_bx                        ; bottom edge
        sta r0
        lda g_bx+1
        sta r0+1
        lda g_bw
        sta r1
        lda g_bw+1
        sta r1+1
        lda g_by
        clc
        adc g_bh
        sec
        sbc #1
        sta t1
        lda #1
        sta t2
        lda g_bv
        jsr bv_lo
        jsr box
        lda g_by                        ; geometry back
        sta t1
        lda g_bh
        sta t2
        rts
bv_hi:  beq @w                          ; A = 0 : white, else black
        lda #C_BLACK
        rts
@w:     lda #C_WHITE
        rts
bv_lo:  beq @b
        lda #C_WHITE
        rts
@b:     lda #C_BLACK
        rts

; ---------------- user-interface text ----------------
; the user interface uses the small font : with the normal document font, it is swapped in for the drawing
use_ufont:
        ldx d_small                     ; (the plain small one is in already)
        dex
        beq @d
        lda f_tmp
        bne @d
        lda #1
        sta f_tmp
        jsr font_small_in
@d:     jmp use_dfont
; (26f-U : a copy in each overlay with this file : room in CODE) fonts from the REU (bank 0) : A = d_small : 1 small, 0 normal, +2 fixed width (r0..r2, t0 kept)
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
; after user-interface drawing : the document font back
font_restore:
        lda f_tmp
        beq @x
        lda #0
        sta f_tmp
        lda d_small
        jmp font_load
@x:     rts

; text in screen coordinates : p0 = string (0-terminated), g_x = x, t1 = screen y (top of the 8 glyph rows), pen set,
; g_st style, current font. Rows that wrap in the ring are drawn in two parts.
utext:  lda #COLS
        sta g_clip
        ldy #0
@l:     lda (p0),y
        beq @x
        sty g_ui
        sta g_ch
        jsr uchar
        ldy g_ui
        iny
        bne @l
@x:     rts

; one character at screen row t1 (8 rows), x = g_x
uchar:  lda #COLS                       ; (UI drawing : not clipped at the text area as a document line leaves it)
        sta g_clip
        lda #1
        sta g_ra
        lda #9
        sta g_rb
        ldx t1
        lda g_x+1                       ; fixed columns : screen rows
        cmp #>(2*FIXC)
        bcc @lo
        bne @fx
        lda g_x
        cmp #<(2*FIXC)
        bcc @lo
@fx:    txa
        sec
        sbc #1
        sta g_b
        jmp glyph
@lo:    lda ROWMAP,x
        sec
        sbc #1
        sta g_b                         ; row r -> buffer g_b + r
        cpx #TOPB
        bcc @one
        cpx #BOT0
        bcs @one
        lda ROWMAP,x                    ; ring : rows left before the ring end
        sta g_t
        lda #RING0+RR
        sec
        sbc g_t
        cmp #8
        bcs @one
        clc                             ; split : rows 1 .. 1+k-1 here, the rest at the ring start
        adc #1
        sta g_rb
        lda g_x
        pha
        lda g_x+1
        pha
        jsr glyph
        pla
        sta g_x+1
        pla
        sta g_x
        lda g_rb
        sta g_ra
        lda #9
        sta g_rb
        lda g_b
        sec
        sbc #RR
        sta g_b
@one:   jmp glyph

; width of the string p0 in the current font, style g_st -> r1
utextw: lda #0
        sta r1
        sta r1+1
        ldy #0
@l:     lda (p0),y
        beq @x
        sta g_ch
        sty g_ui
        jsr gwidth
        clc
        adc r1
        sta r1
        bcc @n
        inc r1+1
@n:     ldy g_ui
        iny
        bne @l
@x:     rts

