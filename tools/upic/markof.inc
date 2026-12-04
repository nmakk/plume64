; (a copy in each overlay that needs it : doc2, find, editing, styles)
; state A -> marker byte A
mark_of:
        sta mk_t
        and #$80
        bne @rvs
        lda mk_t
        and #$40
        beq @n
        lda mk_t
        and #$3F
        ora #$C0
        rts
@n:     lda mk_t
        and #7
        ora #$10
        rts
@rvs:   lda mk_t
        and #$40
        beq @c0
        lda mk_t
        lsr
        lsr
        lsr
        and #7
        clc
        adc #1
@c0:    asl
        sta mk_u
        lda mk_t
        and #1
        ora mk_u
        tax
        lda rvs_tab,x
        rts

