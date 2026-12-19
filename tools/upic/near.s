; near.s : where the window starts for a place far inside a long paragraph (in the spelling's overlay : it has the room).
; The window used to start at the paragraph's start always : a place more than a window's text (FILL) after it stayed outside, and
; a big paste moved all the memory (in 26f-U as released), Select all took the window only.
pn_p    = bk_s0                         ; (slide_back's : it never runs during a jump)
        .segment "OV_SPL"
PTIGHT  = 128
PNEAR   = 900                           ; (the place wanted is up to 400 after a24, pictures end long before)
; a24 -> the start of its paragraph ; a24 over PNEAR after it : the start of its line (a true one : the window goes there
; from the paragraph's start in steps, each from a line start of the layout before ; 37 for 64 KB)
; para_tight : already over PTIGHT after it, unless the paragraph starts with a picture (the whole view from a24 on has to
; fit in the window, with the cursor : repaint)
para_tight:
        lda #1
        .byte $2C                       ; (bit abs : the next lda skipped)
para_near:
        lda #0
        sta pn_t
        st24 pn_p
        ocall OV_DOC, para_l
        st24 rel_b
        ld24 pn_p
        sb24 rel_b
        lda a24+2
        bne @far
        lda a24
        cmp #<PNEAR
        lda a24+1
        sbc #>PNEAR
        bcs @far
        lda pn_t
        beq @b
        lda a24+1
        bne @t
        lda a24
        cmp #PTIGHT
        bcc @b
@t:     ld24 rel_b                      ; its first character : a picture ? (after an alignment code)
        ocall OV_DOC, relocate
        ldw r0, 0
        jsr tget
        jsr is_al
        bcc :+
        ldw r0, 1
:       jsr tget
        cmp #IMG_C
        bne @in
        ld24 win_base
        rts
@b:     ld24 rel_b
        rts
@far:   ld24 rel_b
@l:     ocall OV_DOC, relocate
@in:    ld24 pn_p                       ; p in the window ?
        sb24 win_base
        lda a24+2
        bne @nx
        lda a24
        cmp doclen
        lda a24+1
        sbc doclen+1
        bcs @nx
        mvw r0, a24
        jsr line_of
        clc
        bcc @s
@nx:    ldx nlines                      ; no : on from its last line
        dex
        sec
@s:     php
        lda LSL,x
        ldy LSH,x
        sta pn_o
        sty pn_o+1
        ld24 win_base
        lda pn_o
        ldy pn_o+1
        jsr add24w
        plp
        bcc @x
        lda pn_o                        ; (one line only : no way on)
        ora pn_o+1
        bne @l
@x:     rts
; relocate's estimate of the lines before the window (its part that needs no window)
rl_lb:  ld24 rel_b
        lda bpl_est
        jsr dv248
        st24 lines_before
        rts
rl_est:
        lda bpl_est                     ; (zero at start : 40, as 26d)
        bne @b0
        lda #40
        sta bpl_est
@b0:    lda nlines                      ; bytes a line : a smoothed mean of the windows seen (26d bpl_est)
        beq @nb
        ld24 win_base
        z24 a24
        mvw a24, doclen
        lda nlines
        jsr dv248
        lda bpl_est                     ; (7 bpl + doclen / nlines) / 8
        sta dv_t
        lda #0
        sta dv_t+1
        ldx #3
@x8:    asl dv_t
        rol dv_t+1
        dex
        bne @x8
        lda dv_t
        sec
        sbc bpl_est
        sta dv_t
        lda dv_t+1
        sbc #0
        sta dv_t+1
        lda dv_t
        clc
        adc a24
        sta dv_t
        lda dv_t+1
        adc a24+1
        sta dv_t+1
        ldx #3
@d8:    lsr dv_t+1
        ror dv_t
        dex
        bne @d8
        lda dv_t+1
        beq @b1
        lda #255
        sta dv_t
@b1:    lda dv_t
        bne @b2
        lda #1
@b2:    sta bpl_est
@nb:    rts
; a24 = a24 / A (A > 0)
dv248:  sta dv_d
        lda #0
        sta dv_r
        ldx #24
@l:     asl a24
        rol a24+1
        rol a24+2
        rol dv_r
        lda dv_r
        bcs @s
        cmp dv_d
        bcc @n
@s:     sbc dv_d
        sta dv_r
        inc a24
@n:     dex
        bne @l
        rts
dv_d:   .byte 0
dv_r:   .byte 0
dv_t:   .word 0
pn_o:   .word 0
pn_t:   .byte 0
        .segment "CODE"
