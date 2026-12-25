; ======================================================================================
; Document view : markers, line breaking, layout, line drawing into the ring, cursor, scrolling.
; Ported from PlumE 26d (main.c / gfx.s) : same text format, same rules, no colour cells.
; Window offsets are 16-bit, line indices 8-bit (MAXL lines in the RAM window).
; ======================================================================================
NOSEL   = $FFFF
AL_J    = $09
AL_C    = $0B
AL_R    = $0C

; ---------------- markers (state : bits 0-2 style, 3-5 colour, 6 colour on, 7 RVS) ----------------
; A = byte -> C = 1 and A = state if a marker, C = 0 otherwise. Keeps Y.
mk_dec: cmp #$C0
        bcc @lo
        and #$3F
        ora #$40
        sec
        rts
@lo:    cmp #$20
        bcs @no
        sta mk_t
        and #$F8
        cmp #$10
        bne @r
        lda mk_t
        and #7
        sec
        rts
@r:     lda mk_t
        ldx #17
@s:     cmp rvs_tab,x
        beq @f
        dex
        bpl @s
@no:    clc
        rts
@f:     txa
        and #1
        sta mk_u
        txa
        lsr
        beq @d
        sec
        sbc #1
        asl
        asl
        asl
        ora #$40
        ora mk_u
        ora #$80
        sec
        rts
@d:     lda mk_u
        ora #$80
        sec
        rts
rvs_tab: .byte $18, $19, $1A, $1B, $1C, $1D, $1E, $1F, $01, $02, $03, $04, $05, $06, $07, $08, $0E, $0F

; A = alignment code ? -> C = 1, A = 1 centre, 2 right, 3 justify
is_al:  cmp #AL_C
        beq @c
        cmp #AL_R
        beq @r
        cmp #AL_J
        beq @j
        clc
        rts
@c:     lda #1
        sec
        rts
@r:     lda #2
        sec
        rts
@j:     lda #3
        sec
        rts

; A = text[r0] (window offset r0), p0 = address
tget:   lda r0
        clc
        adc #<TEXT
        sta p0
        lda r0+1
        adc #>TEXT
        sta p0+1
        ldy #0
        lda (p0),y
        rts

; width of code A in style X (bold bit) with the document font ; control codes : 0
cwidth: cmp #32
        bcc @z
        sbc #32
        tay
        txa
        and #1
        clc
        adc FWID,y
        rts
@z:     lda #0
        rts

        .segment "CODED"
; ---------------- line breaking (next_line_asm without the colour pad) ----------------
; nl_pos = start, nl_st = style -> A/X = start of the next line, nl_st = style there
next_line:
        lda nl_pad                      ; 26f-U : an empty line under an image (img.s)
        beq @np
        dec nl_pad
        lda nl_pos
        ldx nl_pos+1
        rts
@np:    lda nl_pos
        sta nl_beg
        clc
        adc #<TEXT
        sta p0
        lda nl_pos+1
        sta nl_beg+1
        adc #>TEXT
        sta p0+1
        lda doclen
        clc
        adc #<TEXT
        sta nl_end
        lda doclen+1
        adc #>TEXT
        sta nl_end+1
        lda #0
        sta nl_x
        sta nl_x+1
        sta nl_al
        lda #$FF
        sta nl_sp+1
        lda #<TEXTW                     ; 26f-U : the width (narrower beside an image)
        sta nl_W
        lda #>TEXTW
        sta nl_W+1
        ldy #0                          ; (26f-U : a table line, $BE / $BF : whole, no wrapping)
        lda (p0),y
        cmp #TB_BORD
        bcc :+
        cmp #$C0
        bcs :+
        lda #$7F
        sta nl_W+1
:       lda nl_band
        beq @loop
        dec nl_band
        jsr nl_narrow
@loop:  lda p0
        cmp nl_end
        lda p0+1
        sbc nl_end+1
        bcc @more
        lda nl_band                     ; (26f-U : the text ends beside an image : empty lines to its bottom)
        beq :+
        sta nl_pad
        lda #0
        sta nl_band
:       lda doclen                      ; end of the text
        ldx doclen+1
        rts
@more:  ldy #0
        lda (p0),y
        sta mk_c
        jsr mk_dec
        bcc @nm
        sta nl_st
        jmp @next
@nm:    lda mk_c
        cmp #13
        bne @w
        jsr @inc                        ; CR : the next line starts after it
        lda nl_band                     ; (26f-U : the image goes on : empty lines beside it)
        beq :+
        sta nl_pad
        lda #0
        sta nl_band
:       jmp @ret
@w:     cmp #32
        bcs @wd
        jmp @ctl                        ; control code (alignment) : no width
@wd:
        ldx nl_st
        jsr cwidth
        clc
        adc nl_x
        sta v_t
        lda nl_x+1
        adc #0
        sta v_t+1
        lda nl_W                        ; too wide if W < x + w
        cmp v_t
        lda nl_W+1
        sbc v_t+1
        bcs @fits
        lda nl_sp+1                     ; break after the last space
        cmp #$FF
        beq @nosp
        lda nl_sp
        sta p0
        lda nl_sp+1
        sta p0+1
        lda nl_spst
        sta nl_st
        jsr @inc
        jmp @ret
@nosp:  lda p0                          ; a word longer than the line : cut here (at least one char)
        sec
        sbc #<TEXT
        cmp nl_beg
        bne @ret
        lda p0+1
        sbc #>TEXT
        cmp nl_beg+1
        bne @ret
        jsr @inc
        jmp @ret
@fits:  lda mk_c
        cmp #' '
        bne @adv
        lda p0
        sta nl_sp
        lda p0+1
        sta nl_sp+1
        lda nl_st
        sta nl_spst
@adv:   lda v_t
        sta nl_x
        lda v_t+1
        sta nl_x+1
@next:  jsr @inc
        jmp @loop
@ret:   lda p0
        sec
        sbc #<TEXT
        tay
        lda p0+1
        sbc #>TEXT
        tax
        tya
        rts
@inc:   inc p0
        bne :+
        inc p0+1
:       rts
@ctl:   cmp #IMG_C                      ; an image (IMG_C n k w) ; else an alignment code : kept
        beq @img
        sta nl_al
        jmp @next
@img:   ldy #2
        lda (p0),y
        sec
        sbc #$21                        ; k - 1 lines more
        ldx nl_al
        cpx #AL_C
        bne @wr
        sta nl_pad                      ; centred : a block, its line ends after it, empty lines follow
        jsr @p4
        jmp @ret
@wr:    sta nl_band                     ; left / right : the text beside it, k lines narrower (this one too)
        iny
        lda (p0),y
        sec
        sbc #$20-4
        sta nl_bw
        jsr nl_narrow
        jsr @p4
        jmp @loop
@p4:    lda p0                          ; (+ 4)
        clc
        adc #4
        sta p0
        bcc :+
        inc p0+1
:       rts
mk_c:   .byte 0
lf_pd:  .byte 0                         ; 26f-U : the text ended beside an image (its empty lines at doclen)
nl_al:  .byte 0
nl_W:   .word 0
nl_t:   .byte 0
; the line width beside an image : TEXTW - 2 * nl_bw
nl_narrow:
        lda nl_bw
        asl a
        sta nl_t
        lda #<TEXTW
        sec
        sbc nl_t
        sta nl_W
        lda #>TEXTW
        sbc #0
        sta nl_W+1
        rts

; X = a line -> C = 1 if it is in an image's band (the image's line, the k - 1 under it) : X = the image's line, by_b = the
; band index, by_n = the slot byte, by_k = its lines, by_w = its width / 2, by_al = the alignment code before it (0 : none)
; C = 0 : X kept
band_y: stx by_x
@l:     lda LSL,x                       ; (an empty line - the start of the next one - is no image's line)
        cmp LSL+1,x
        bne @p
        lda LSH,x
        cmp LSH+1,x
        beq @up
@p:     jsr pl_pair
        beq @f
@up:    txa
        beq @no
        dex
        lda by_x
        stx by_t
        sec
        sbc by_t
        cmp #10
        bcc @l
@no:    ldx by_x
        clc
        rts
@f:     lda #0
        sta by_al
        cpy #0
        beq @a
        ldy #0
        lda (p0),y
        sta by_al
        iny
@a:     iny
        lda (p0),y
        sta by_n
        iny
        lda (p0),y
        sec
        sbc #$20
        sta by_k
        iny
        lda (p0),y
        sec
        sbc #$20
        sta by_w
        lda by_x
        stx by_t
        sec
        sbc by_t
        sta by_b
        cmp by_k
        bcs @no
        sec
        rts
by_x:   .byte 0
by_t:   .byte 0
by_b:   .byte 0
by_n:   .byte 0
by_k:   .byte 0
by_w:   .byte 0
by_al:  .byte 0

; line_geom : ln_off and the width gm_W of line gm_n (beside an image : narrower, after a left image) ; A = 0, X = gm_n
band_of:
        lda #<TEXTW
        sta gm_W
        lda #>TEXTW
        sta gm_W+1
        lda #0
        sta ln_off
        sta ln_off+1
        jsr band_y
        bcc @x
        lda by_al
        cmp #AL_C
        beq @x
        lda by_w
        clc
        adc #4
        asl a
        sta by_t
        lda gm_W
        sec
        sbc by_t
        sta gm_W
        bcs :+
        dec gm_W+1
:       lda by_al
        cmp #AL_R
        beq @x
        lda by_t
        sta ln_off
@x:     ldx gm_n
        lda #0
        rts
gm_W:   .word 0

; the 3 bytes after IMG_C are no characters : the scanners step over them (A = the byte just read)
tk_r0:  cmp #IMG_C
        bne @x
        lda #3
        clc
        adc r0
        sta r0
        bcc @x
        inc r0+1
@x:     rts
tk_dl:  cmp #IMG_C
        bne @x
        lda #3
        clc
        adc dl_p
        sta dl_p
        bcc :+
        inc dl_p+1
:       lda #3
        clc
        adc dl_tp
        sta dl_tp
        bcc @x
        inc dl_tp+1
@x:     rts

; relayout's first line X : not inside an image's band ; an image deleted : no joining (its old band would match), rl_full
; from there, as with an image in the new lines (both : in relayout's loop). The other images do not matter : their lines only move.
rl_img: jsr img_back
        stx rl_first
        stx rl_from
        rts

; replace's deleted bytes [rp_a, rp_b) : to the journal ; img_del = 1.. : an image code among them
del_img:
        jsr jr_rem
        lda #0
        sta img_del
        mvw r0, rp_a
@l:     lda r0
        cmp rp_b
        lda r0+1
        sbc rp_b+1
        bcs @x
        jsr tget
        cmp #IMG_C
        bne :+
        sta img_del
:       incw r0
        jmp @l
@x:     rts
img_del: .byte 0

; justification extra after a space -> A
ln_add: lda ln_done
        cmp ln_sp
        bcs @z
        lda ln_ex
        ldx ln_done
        cpx ln_rem
        inc ln_done
        bcs @x
        clc
        adc #1
@x:     rts
@z:     lda #0
        rts
; A = line -> v_t = A * 10
mul10:  sta v_t
        lda #0
        sta v_t+1
        asl v_t
        rol v_t+1                       ; *2
        lda v_t
        ldx v_t+1
        asl v_t
        rol v_t+1
        asl v_t
        rol v_t+1                       ; *8
        clc
        adc v_t
        sta v_t
        txa
        adc v_t+1
        sta v_t+1
        rts
        .segment "CODEX"
; X = a line -> X = where a layout may start : not inside an image block (an empty line under an image, or the text
; line under those : back to the pair line) ; nl_pad = 0
img_back:
        ldy #0
        sty nl_pad
        sty nl_band
        jmp band_y
pl_pair:
        lda LSL,x
        clc
        adc #<TEXT
        sta p0
        lda LSH,x
        adc #>TEXT
        sta p0+1
        ldy #0
        lda (p0),y
        jsr is_al
        bcc @c
        iny
        lda (p0),y
@c:     cmp #IMG_C
        rts
        .segment "CODED"

; after a line is drawn (draw_line) : its image rows, if it is in an image's band
img_hook:
        jsr tbl_hook                    ; (26f-U : a table line's grid)
        ldx dl_L
        cpx nlines
        bcs @x
        jsr band_y
        bcc @x
        lda dl_L
        ocall OV_ED, img_line              ; (26f-U : in OV_ED - the current one while editing : no switch)
@x:     rts
; does line X start with an image pair (after an alignment code) ? Z = 1 : yes (X kept)
        .include "markof.inc"           ; (26f-U : resident here, the editing overlay's copy gone)
; ---------------- line table ----------------
; layout from line X, starting at r0 with style A (26d layout_from)
layout_from:
        cpx #0                          ; (26f-U : from inside an image's band : from the image's line, the band state known)
        beq @go
        sta lf_st
        jsr band_y
        bcc @g2
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda LSTY,x
        sta lf_st
@g2:    lda lf_st
@go:    stx nlines
        sta lf_st
        ldy #0
        sty nl_pad
        sty nl_band
        sty lf_pd
        lda r0
        sta lf_s
        lda r0+1
        sta lf_s+1
@l:     ldx nlines
        lda lf_st
        sta LSTY,x
        lda lf_s
        sta LSL,x
        lda lf_s+1
        sta LSH,x
        inc nlines
        lda nlines
        cmp #MAXL
        bcs @end
        lda lf_s
        sta nl_pos
        lda lf_s+1
        sta nl_pos+1
        lda lf_st
        sta nl_st
        jsr next_line
        sta lf_s
        stx lf_s+1
        lda nl_st
        sta lf_st
        cpx doclen+1                    ; n >= doclen ?
        bcc @l
        bne @eod
        lda lf_s
        cmp doclen
        bcc @l
@eod:   lda nl_pad                      ; (26f-U : an image at the end : its empty lines, at doclen)
        beq @ct
        sta lf_pd
        jmp @l
@ct:    lda lf_pd
        beq @c1
        jsr cr_t                        ; (then the empty line after a last CR all the same)
        jmp @end
@c1:    jsr cr_tail
@end:   ldx nlines
        lda doclen
        sta LSL,x
        lda doclen+1
        sta LSH,x
        rts
; the text ends with CR (and the last line is not already at doclen) : an empty last line
cr_tail:
        lda doclen
        ora doclen+1
        beq cr_x
        ldx nlines
        dex
        lda LSL,x                       ; s = start of the last line
        cmp doclen
        bne cr_t
        lda LSH,x
        cmp doclen+1
        beq cr_x
cr_t:   lda doclen
        sec
        sbc #1
        sta r0
        lda doclen+1
        sbc #0
        sta r0+1
        jsr tget
        cmp #13
        bne cr_x
        ldx nlines
        lda lf_st
        sta LSTY,x
        lda doclen
        sta LSL,x
        lda doclen+1
        sta LSH,x
        inc nlines
cr_x:   rts

layout_all:
        lda #0
        sta r0
        sta r0+1
        tax
        lda win_style
        jmp layout_from

        .segment "CODE"
; line containing r0 -> X (binary search)
line_of:
        lda #0
        sta lo_lo
        ldx nlines
        dex
        stx lo_hi
@l:     lda lo_lo
        cmp lo_hi
        bcs @d
        lda lo_lo                       ; mid = (lo + hi + 1) / 2 (9-bit sum)
        sec
        adc lo_hi
        ror
        tax
        lda LSH,x                       ; lstart[mid] <= r0 ?
        cmp r0+1
        bcc @le
        bne @gt
        lda LSL,x
        cmp r0
        beq @le
        bcs @gt
@le:    stx lo_lo
        jmp @l
@gt:    dex
        stx lo_hi
        jmp @l
@d:     ldx lo_lo
        rts

        .segment "CODED"
; style in force for a character typed at r0 (markers before r0 count) -> A
style_before:
        lda r0
        pha
        lda r0+1
        pha
        jsr line_of
        lda LSTY,x
        sta sb_st
        lda LSL,x
        sta r1
        lda LSH,x
        sta r1+1
        pla
        sta r0+1
        pla
        sta r0
@l:     lda r1                          ; q < p ?
        cmp r0
        lda r1+1
        sbc r0+1
        bcs @x
        lda r1
        clc
        adc #<TEXT
        sta p1
        lda r1+1
        adc #>TEXT
        sta p1+1
        ldy #0
        lda (p1),y
        jsr mk_dec
        bcc @n
        sta sb_st
@n:     incw r1
        jmp @l
@x:     lda sb_st
        rts
sb_st:  .byte 0

        .segment "CODEF"
; ---------------- relayout after [p, old_end) was replaced by text ending at new_end ----------------
; rl_p, rl_oe, rl_ne set ; doclen already updated. New lines go to NEWBUF until the old layout is met
; again, then the old tail is moved and shifted (26d relayout, without a full copy of the old table).
NEWL    = NEWBUF
NEWH    = NEWBUF+64
NEWS    = NEWBUF+128
relayout:
        lda rl_ne                       ; delta = new_end - old_end
        sec
        sbc rl_oe
        sta rl_d
        lda rl_ne+1
        sbc rl_oe+1
        sta rl_d+1
        lda rl_p
        sta r0
        lda rl_p+1
        sta r0+1
        jsr line_of
        txa
        beq @f0
        dex
@f0:    jsr rl_img                      ; (26f-U : rl_first, rl_from ; with images a full layout from there)
        lda #0
        sta rl_all
        sta rl_k
        inx
        stx rl_j
        ldx rl_first
        lda LSL,x
        sta lf_s
        lda LSH,x
        sta lf_s+1
        lda LSTY,x
        sta lf_st
@loop:  lda rl_first                    ; table full ? (first + 1 + k >= MAXL)
        clc
        adc rl_k
        adc #1
        cmp #MAXL-1
        bcc :+
@fl:    jmp @full
:       lda lf_s
        sta nl_pos
        lda lf_s+1
        sta nl_pos+1
        lda lf_st
        sta nl_st
        jsr next_line
        sta lf_s
        stx lf_s+1
        lda nl_pad                      ; (26f-U : an image in the new lines : a full layout)
        ora nl_band
        ora img_del
        bne @fl
        lda nl_st
        sta lf_st
        cpx doclen+1
        bcc @mid
        bne @eod
        lda lf_s
        cmp doclen
        bcc @mid
@eod:   jmp rl_end                      ; the text ends : the new lines are the whole tail
@mid:   ; skip old lines starting before n
@sk:    lda rl_j
        cmp nlines
        bcs @nomatch
        ldx rl_j
        jsr rl_adj                      ; rl_t = adjusted old start j
        lda rl_t+1
        cmp lf_s+1
        bcc @inc
        bne @cmp
        lda rl_t
        cmp lf_s
        bcs @cmp
@inc:   inc rl_j
        jmp @sk
@cmp:   lda rl_t                        ; equal, after the new text, same style : resync
        cmp lf_s
        bne @nomatch
        lda rl_t+1
        cmp lf_s+1
        bne @nomatch
        lda lf_s                        ; n > new_end ?
        cmp rl_ne
        lda lf_s+1
        sbc rl_ne+1
        bcc @nomatch
        lda lf_s
        cmp rl_ne
        bne @gt
        lda lf_s+1
        cmp rl_ne+1
        beq @nomatch
@gt:    ldx rl_j
        lda LSTY,x
        cmp lf_st
        bne @nomatch
        jmp rl_splice
@nomatch:
        lda rl_k                        ; the first new line equals the old next one : drawing may start one later
        bne @put
        ldx rl_first
        inx
        cpx nlines
        bcs @put
        jsr rl_adj
        lda rl_t
        cmp lf_s
        bne @put
        lda rl_t+1
        cmp lf_s+1
        bne @put
        inc rl_from
@put:   ldx rl_k
        lda lf_s
        sta NEWL,x
        lda lf_s+1
        sta NEWH,x
        lda lf_st
        sta NEWS,x
        inc rl_k
        lda rl_k
        cmp #64
        bcs *+5
        jmp @loop
@full:
rl_full:
        ldx rl_first                    ; too many new lines : full layout from first
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda LSTY,x
        jsr layout_from
        lda #1
        sta rl_all
        ldx nlines
        dex
        stx rl_last
        lda rl_first
        rts
; old start of line X adjusted by the edit -> rl_t
rl_adj: lda LSL,x
        sta rl_t
        lda LSH,x
        sta rl_t+1
        lda rl_p                        ; > p ?
        cmp rl_t
        lda rl_p+1
        sbc rl_t+1
        bcs @x
        lda rl_oe                       ; <= old_end : p
        cmp rl_t
        lda rl_oe+1
        sbc rl_t+1
        bcc @add
        lda rl_p
        sta rl_t
        lda rl_p+1
        sta rl_t+1
        rts
@add:   lda rl_t
        clc
        adc rl_d
        sta rl_t
        lda rl_t+1
        adc rl_d+1
        sta rl_t+1
@x:     rts
; the text ended : table = [0..first] + new lines (+ the CR line)
rl_end: jsr rl_copynew
        lda rl_first
        clc
        adc rl_k
        adc #1
        sta t5                          ; new nlines
        lda nlines
        sta t4
        lda t5
        sta nlines
        jsr cr_tail
        ldx nlines
        lda doclen
        sta LSL,x
        lda doclen+1
        sta LSH,x
        dex
        stx rl_last
        lda nlines
        cmp t4
        beq @s
        lda #1
        sta rl_all
@s:     lda rl_first
        rts
; NEWBUF[0..k) -> table[first+1 ..]
rl_copynew:
        ldy #0
        ldx rl_first
@c:     cpy rl_k
        beq @x
        inx
        lda NEWL,y
        sta LSL,x
        lda NEWH,y
        sta LSH,x
        lda NEWS,y
        sta LSTY,x
        iny
        bne @c
@x:     rts
; resync at old line j : move old[j .. nlines] to first+1+k (adding delta), then the new lines
rl_splice:
        lda nlines
        sta t4                          ; old count
        lda rl_first
        clc
        adc rl_k
        adc #1
        sta t5                          ; destination of old j
        lda t4                          ; would the table overflow ? then a full layout (it stops at MAXL)
        sec
        sbc rl_j
        clc
        adc t5
        bcs @ov
        cmp #MAXL
        bcc @ok
@ov:    jmp rl_full
@ok:    lda t5
        cmp rl_j
        beq @same
        bcs @up
        ldx rl_j                        ; down : forward copy
        ldy t5
@dn:    jsr rl_mv
        inx
        iny
        cpx t4
        bcc @dn
        beq @dn
        jmp @done
@up:    lda t4                          ; up : backward copy from the end
        tax
        sec
        sbc rl_j
        clc
        adc t5
        tay
@ul:    jsr rl_mv
        cpx rl_j
        beq @done
        dex
        dey
        jmp @ul
@same:  ldx rl_j                        ; same place : only the shift
@sl:    lda LSL,x
        clc
        adc rl_d
        sta LSL,x
        lda LSH,x
        adc rl_d+1
        sta LSH,x
        inx
        cpx t4
        bcc @sl
        beq @sl
@done:  lda t4                          ; nlines = first + 1 + k + (old - j)
        sec
        sbc rl_j
        clc
        adc t5
        sta nlines
        jsr rl_copynew
        lda rl_first
        clc
        adc rl_k
        sta rl_last
        ldx nlines
        lda doclen
        sta LSL,x
        lda doclen+1
        sta LSH,x
        lda nlines
        cmp t4
        beq @x
        lda #1
        sta rl_all
@x:     lda rl_first
        rts
        .segment "CODED"                ; (the room in CODEF)
rl_mv:  lda LSL,x                       ; table[Y] = table[X] + delta
        clc
        adc rl_d
        sta LSL,y
        lda LSH,x
        adc rl_d+1
        sta LSH,y
        lda LSTY,x
        sta LSTY,y
        rts

        .segment "CODE"
; ---------------- line geometry : alignment and justification ----------------
; X = line -> ln_off, ln_ex, ln_rem, ln_sp (26d line_geom / geom, width TEXTW)
line_geom:
        stx gm_n
        jsr band_of                     ; (26f-U : beside an image ; A = 0)
        sta ln_ex
        sta ln_rem
        sta ln_sp
        sta ln_done
@bk:    lda LSL,x                       ; paragraph start : the line table, back to a line after a CR
        sta r0
        lda LSH,x
        sta r0+1
        ora r0
        beq @ps
        txa
        beq @ps                         ; (window line 0 inside a paragraph : win_align, later)
        lda r0
        sec
        sbc #1
        sta p0
        lda r0+1
        sbc #0
        clc
        adc #>TEXT
        sta p0+1
        ldy #0
        lda (p0),y
        cmp #13
        beq @ps
        dex
        jmp @bk
@ps:    lda r0                          ; alignment code at the paragraph start ?
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @none
        jsr tget
        jsr is_al
        bcs @al
@none:  lda r0                          ; window line 0 inside a paragraph begun before the window : its alignment
        ora r0+1                        ; (26d win_align, kept in win_al)
        bne @n0
        jsr wa_res
        bne @al                         ; (A = 0 : the same as no alignment)
@n0:    lda #0
@al:    sta ln_al
        bne @go
        rts
@go:    ldx gm_n
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda LSL+1,x
        sta r2
        lda LSH+1,x
        sta r2+1
        lda LSTY,x
        sta gm_st
        lda #0
        sta gm_x
        sta gm_x+1
        sta gm_tw
        sta gm_tw+1
        sta gm_ns
        sta gm_sp
        sta gm_last
@l:     lda r0
        cmp r2
        lda r0+1
        sbc r2+1
        bcs @e
        jsr tget
        sta gm_c
        jsr mk_dec
        bcc @nm
        sta gm_st
        jmp @nx
@nm:    lda gm_c
        cmp #13
        bne @ch
        lda #1
        sta gm_last
        bne @e
@ch:    ldx gm_st
        jsr cwidth
        clc
        adc gm_x
        sta gm_x
        bcc @n1
        inc gm_x+1
@n1:    lda gm_c
        cmp #' '
        bne @ns
        inc gm_sp
        jmp @nx
@ns:    bcc @nx
        lda gm_x
        sta gm_tw
        lda gm_x+1
        sta gm_tw+1
        lda gm_sp
        sta gm_ns
@nx:    lda gm_c
        jsr tk_r0
        incw r0
        jmp @l
@e:     lda r2                          ; end >= doclen : last line of the paragraph
        cmp doclen
        lda r2+1
        sbc doclen+1
        bcc @nl
        lda #1
        sta gm_last
@nl:    lda gm_tw                       ; tw >= W : nothing
        cmp gm_W
        lda gm_tw+1
        sbc gm_W+1
        bcc @fit
        rts
@fit:   lda gm_W                        ; extra = W - tw
        sec
        sbc gm_tw
        sta gm_x
        lda gm_W+1
        sbc gm_tw+1
        sta gm_x+1
        lda ln_al
        cmp #1
        bne @r
        lsr gm_x+1                      ; centre
        ror gm_x
@r:     cmp #3
        beq @j
        lda gm_x
        clc
        adc ln_off
        sta ln_off
        lda gm_x+1
        adc ln_off+1
        sta ln_off+1
        rts
@j:     lda gm_last                     ; justify : not the last line, at least one space
        bne @x
        lda gm_ns
        beq @x
        sta ln_sp
        lda #0                          ; ex = extra / nsp, rem = extra % nsp
        sta ln_ex
@dv:    lda gm_x
        sec
        sbc gm_ns
        tay
        lda gm_x+1
        sbc #0
        bcc @dd
        sta gm_x+1
        sty gm_x
        inc ln_ex
        jmp @dv
@dd:    lda gm_x
        sta ln_rem
@x:     rts
gm_st:  .byte 0
gm_c:   .byte 0
gm_sp:  .byte 0


; ---------------- colours ----------------
; theme : paper, ink, selection ; inkc : CTRL+1..8 colours per theme (26d)
th_paper: .byte C_WHITE, C_BLACK, C_BLUE, C_BLACK
th_ink:   .byte C_BLACK, C_LGRN, C_LBLU, C_YEL
th_sel:   .byte C_LGRY, C_DGRY, C_DGRY, C_DGRY
th_act:   .byte C_LBLU, C_GREEN, C_LBLU, C_BRWN
inkc:   .byte 0, 15,  2, 3, 4,  5,  6, 7
        .byte 11, 1, 10, 3, 4,  5, 14, 7
        .byte 0,  1, 10, 3, 4, 13, 14, 7
        .byte 11, 1, 10, 3, 4,  5, 14, 7
; state A -> text colour A
st_ink: sta v_t
        and #$40
        beq @d
        lda theme
        asl
        asl
        asl
        sta v_t+1
        lda v_t
        lsr
        lsr
        lsr
        and #7
        ora v_t+1
        tax
        lda inkc,x
        rts
@d:     lda ink
        rts

        .segment "CODEF"
; (fix76) draw_line0's selection : typing (TM_ON) -> the cursor's letter (selc purple meanwhile : main.s dr_edit, tm_end)
sel_rtm:
        lda TM_ON
        bne :+
        jmp sel_range
:       lda cursor
        sta dl_lo
        lda cursor+1
        sta dl_lo+1
        lda tm_hv                       ; (to its letter, the markers before it skipped : main.s dr_pend)
        sta dl_hi
        lda tm_hv+1
        sta dl_hi+1
        rts
; draw_line0's CR (fix76 : and the last line's end) : selected -> 4 pixels
dl_cr:  jsr in_sel
        bcc :+
        lda #4
        sta dl_w
        lda selc
        jsr dl_bgfill
:       jmp dl_fillend
        .segment "CODEF"
; the alignment of the paragraph the window starts inside (0 : none ; computed once per window start)
wa_res: lda win_al_ok
        bne @k
        lda #0
        ocall OV_DOC, wa_calc
@k:     lda win_al
        rts
        .segment "CODE"
