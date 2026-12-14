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
        lda #$FF
        sta nl_sp+1
@loop:  lda p0
        cmp nl_end
        lda p0+1
        sbc nl_end+1
        bcc @more
        lda doclen                      ; end of the text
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
        jmp @ret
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
        lda #<TEXTW                     ; too wide if TEXTW < x + w
        cmp v_t
        lda #>TEXTW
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
@ctl:   cmp #IMG_C                      ; an image (IMG_C n k w) : its line ends after it, k - 1 empty lines follow
        bne @next
        ldy #2
        lda (p0),y
        sec
        sbc #$21
        sta nl_pad
        lda p0                          ; (+ 4)
        clc
        adc #4
        sta p0
        bcc :+
        inc p0+1
:       jmp @ret
mk_c:   .byte 0

        .segment "CODEX"
; X = a line -> X = where a layout may start : not inside an image block (an empty line under an image, or the text
; line under those : back to the pair line) ; nl_pad = 0
img_back:
        ldy #0
        sty nl_pad
@l:     cpx #0
        beq @d
        lda LSL,x
        cmp LSL-1,x
        bne @d
        lda LSH,x
        cmp LSH-1,x
        bne @d
        dex
        iny
        bne @l
@d:     tya
        beq @x
        cpx #0
        beq @x
        dex
@x:     rts
        .segment "CODED"

; after a line is drawn (draw_line) : its image rows, if it is an image's line (the pair, the first empty line under it,
; or a line with the start of the one before : the other empty lines, the text line under them)
img_hook:
        ldx dl_L
        cpx nlines
        bcs @x
        jsr pl_pair
        beq @go
        dex
        bmi @x
        jsr pl_pair
        beq @go
        lda LSL+1,x
        cmp LSL,x
        bne @x
        lda LSH+1,x
        cmp LSH,x
        bne @x
@go:    lda dl_L
        ocall OV_IMG, img_line
@x:     rts
; relayout : may the new layout join the old one at old line X ? Z = 1 : yes - not while empty lines are due, not on an
; empty line under an image (the start of the next line) nor on the text line under those (the start of the line before)
rl_okj: lda nl_pad
        bne @no
        lda LSL,x
        cmp LSL+1,x
        bne @a
        lda LSH,x
        cmp LSH+1,x
        beq @no
@a:     lda LSL,x
        cmp LSL-1,x
        bne @y
        lda LSH,x
        cmp LSH-1,x
        beq @no
@y:     lda #0
        rts
@no:    lda #1
        rts
; does line X start with an image pair (after an alignment code) ? Z = 1 : yes (X kept)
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

; ---------------- line table ----------------
; layout from line X, starting at r0 with style A (26d layout_from)
layout_from:
        stx nlines
        sta lf_st
        ldy #0
        sty nl_pad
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
@eod:   jsr cr_tail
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
        beq @x
        ldx nlines
        dex
        lda LSL,x                       ; s = start of the last line
        cmp doclen
        bne @t
        lda LSH,x
        cmp doclen+1
        beq @x
@t:     lda doclen
        sec
        sbc #1
        sta r0
        lda doclen+1
        sbc #0
        sta r0+1
        jsr tget
        cmp #13
        bne @x
        ldx nlines
        lda lf_st
        sta LSTY,x
        lda doclen
        sta LSL,x
        lda doclen+1
        sta LSH,x
        inc nlines
@x:     rts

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
@f0:    jsr img_back                    ; (26f-U : not inside an image block)
        stx rl_first
        stx rl_from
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
        bcc *+5
        jmp @full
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
        jsr rl_okj                      ; (26f-U : never on an image's empty lines)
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
        lda #0
        sta ln_off
        sta ln_off+1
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
@nx:    incw r0
        jmp @l
@e:     lda r2                          ; end >= doclen : last line of the paragraph
        cmp doclen
        lda r2+1
        sbc doclen+1
        bcc @nl
        lda #1
        sta gm_last
@nl:    lda gm_tw                       ; tw >= W : nothing
        cmp #<TEXTW
        lda gm_tw+1
        sbc #>TEXTW
        bcc @fit
        rts
@fit:   lda #<TEXTW                     ; extra = W - tw
        sec
        sbc gm_tw
        sta gm_x
        lda #>TEXTW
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
        sta ln_off
        lda gm_x+1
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

; ---------------- colours ----------------
; theme : paper, ink, selection ; inkc : CTRL+1..8 colours per theme (26d)
set_theme:
        ldx theme
        lda th_paper,x
        sta paper
        lda th_ink,x
        sta ink
        lda th_sel,x
        sta selc
        lda th_act,x
        sta act
        rts
th_paper: .byte C_WHITE, C_BLACK, C_BLUE, C_BLACK
th_ink:   .byte C_BLACK, C_LGRN, C_LBLU, C_YEL
th_sel:   .byte C_LGRY, C_DGRY, C_LBLU, C_DGRY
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
; the alignment of the paragraph the window starts inside (0 : none ; computed once per window start)
wa_res: lda win_al_ok
        bne @k
        lda #0
        ocall OV_DOC, wa_calc
@k:     lda win_al
        rts
        .segment "CODE"
