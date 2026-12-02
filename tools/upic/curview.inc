; the cursor stays in the view (after scrolling the view : arrows, wheel, knob) : 26d keeps it on the screen
cur_view:
        lda vt                          ; first fully visible line : (vt + 9) / 10
        clc
        adc #LH-1
        sta r0
        lda vt+1
        adc #0
        sta r0+1
        jsr div10
        sta cv_top
        lda vt                          ; last : (vt + RR) / 10 - 1
        clc
        adc #<RR
        sta r0
        lda vt+1
        adc #>RR
        sta r0+1
        jsr div10
        sec
        sbc #1
        cmp nlines
        bcc @b
        ldx nlines
        dex
        txa
@b:     sta cv_bot
        jsr cur_geom                    ; X = cursor line, cur_cx
        cpx cv_top
        bcc @up
        cpx cv_bot
        beq @x
        bcc @x
        ldx cv_bot
        jmp @mv
@up:    ldx cv_top
@mv:    lda cur_cx
        sec
        sbc #<TX0
        sta pa_x
        lda cur_cx+1
        sbc #>TX0
        sta pa_x+1
        jsr pos_at
        mvw cursor, r0
        uidirty UI_STAT|UI_TOOLS
@x:     rts
cv_top: .byte 0
cv_bot: .byte 0
