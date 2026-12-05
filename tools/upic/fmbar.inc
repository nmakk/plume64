; fmbar.inc : the long-move progress bar (the IRQ calls it through fm_vec while dm_fast) and its state from a24
; (included in every overlay that runs a long DMA job : doc.s, find.s)
.ifndef FM_NOBAR
fm_bar: lda #C_BAND                     ; a long move : the band colour and a progress bar (8 lines)
        sta $D020
@y:     lda $D011                       ; to line FIRST+100 (if not already past)
        bmi @go
        lda $D012
        cmp #FIRST+100
        bcc @y
@go:    ldy #8
@ln:    lda $D012
@c:     cmp $D012
        beq @c
        ldx #60
@m:     dex
        bne @m
        lda #C_WHITE
        sta $D020
        ldx fm_dn
        beq @g
@d:     nop
        nop
        nop
        nop
        dex
        bne @d
@g:     lda #C_LGRY
        sta $D020
        ldx fm_rm
        beq @e
@d2:    nop
        nop
        nop
        nop
        dex
        bne @d2
@e:     lda #C_BAND
        sta $D020
        dey
        bne @ln
        rts

.endif
fm_ta:                                  ; (a24 = the distance) over 100 KB : the fast way (dm_fast) with the bar scaled to 128..255
        lda a24+2
        cmp #1
        bcc @no
        bne @y
        lda a24+1
        cmp #$90
        bcc @no
@y:     ldx #0
@sh:    lda a24+1
        ora a24+2
        beq @k
        lsr a24+2
        ror a24+1
        ror a24
        inx
        bne @sh
@k:     stx fm_s
        lda a24
        sta fm_t8
        sta fm_rm
        lda #0
        sta fm_dn
.ifdef FM_NOBAR
        lda #<fm_r                      ; (no bar here : the screen stays in the band colour)
        sta fm_vec
        lda #>fm_r
        sta fm_vec+1
.else
        lda #<fm_bar
        sta fm_vec
        lda #>fm_bar
        sta fm_vec+1
.endif
        lda #1
        sta dm_fast
@no:    rts
fm_sa:  lda dm_fast                     ; (a24 = still to do)
        beq fm_r
        ldx fm_s
        beq @k
@sh:    lsr a24+2
        ror a24+1
        ror a24
        dex
        bne @sh
@k:     lda a24
        cmp fm_t8
        bcc @s
        lda fm_t8
@s:     sta fm_rm
        lda fm_t8
        sec
        sbc fm_rm
        sta fm_dn
fm_r:   rts

