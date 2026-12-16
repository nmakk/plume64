; window offset at x (relative to TX0) on line X (26d pos_at) -> cursor candidate in r0
pos_at: stx pa_l
        jsr tb_isc                      ; (26f-U : a table's cells : OV_TBL)
        bne :+
        jmp tbh_pos
:
        stx gm_n
        jsr line_geom
        ldx pa_l
        lda LSTY,x
        sta pa_st
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda LSL+1,x
        sta r2
        lda LSH+1,x
        sta r2+1
        inx
        cpx nlines
        bcc @e
        mvw r2, doclen
@e:     mvw pa_px, ln_off
@l:     lda r0
        cmp r2
        lda r0+1
        sbc r2+1
        bcs @end
        jsr tget
        sta pa_c
        jsr mk_dec
        bcc @nm
        sta pa_st
        incw r0
        jmp @l
@nm:    lda pa_c
        cmp #13
        beq @end
        ldx pa_st
        jsr cwidth
        sta pa_w
        lsr                             ; px + w/2 >= x ?
        clc
        adc pa_px
        sta v_t
        lda pa_px+1
        adc #0
        sta v_t+1
        lda v_t
        cmp pa_x
        lda v_t+1
        sbc pa_x+1
        bcs @end
        lda pa_px
        clc
        adc pa_w
        sta pa_px
        bcc @a
        inc pa_px+1
@a:     lda pa_c
        cmp #' '
        bne @n
        jsr ln_add
        clc
        adc pa_px
        sta pa_px
        bcc @n
        inc pa_px+1
@n:     lda pa_c                        ; (26f-U : over an image code's bytes)
        jsr tk_r0
        incw r0
        jmp @l
@end:   lda r0                          ; at the end of a wrapped line : before its last space
        cmp r2
        bne @c
        lda r0+1
        cmp r2+1
        bne @c
        lda r2                          ; end < doclen
        cmp doclen
        lda r2+1
        sbc doclen+1
        bcs @c
        ldx pa_l
        lda r0
        cmp LSL,x
        bne @p
        lda r0+1
        cmp LSH,x
        beq @c
@p:     decw r0
        jsr tget
        cmp #' '
        beq @c
        incw r0
@c:     jmp canonical
pa_l:   .byte 0
pa_st:  .byte 0
pa_c:   .byte 0
pa_w:   .byte 0
pa_px:  .word 0

