; 24-bit helper routines (included in CODED, and a copy for the start-up code)
l24:    lda V24+0,x                         ; a24 = [X]
        sta a24
        lda V24+1,x
        sta a24+1
        lda V24+2,x
        sta a24+2
        rts
s24:    lda a24                         ; [X] = a24
        sta V24+0,x
        lda a24+1
        sta V24+1,x
        lda a24+2
        sta V24+2,x
        rts
add24:  clc                             ; a24 += [X]
        lda a24
        adc V24+0,x
        sta a24
        lda a24+1
        adc V24+1,x
        sta a24+1
        lda a24+2
        adc V24+2,x
        sta a24+2
        rts
sub24:  sec                             ; a24 -= [X]
        lda a24
        sbc V24+0,x
        sta a24
        lda a24+1
        sbc V24+1,x
        sta a24+1
        lda a24+2
        sbc V24+2,x
        sta a24+2
        rts
cmp24:  lda a24+2                       ; C = a24 >= [X], Z = equal
        cmp V24+2,x
        bne @x
        lda a24+1
        cmp V24+1,x
        bne @x
        lda a24
        cmp V24+0,x
@x:     rts
; a24 += A (lo) / Y (hi)
add24w: clc
        adc a24
        sta a24
        tya
        adc a24+1
        sta a24+1
        bcc @x
        inc a24+2
@x:     rts
; a24 -= A (lo) / Y (hi)
sub24w: sta l24_t
        sty l24_t+1
        sec
        lda a24
        sbc l24_t
        sta a24
        lda a24+1
        sbc l24_t+1
        sta a24+1
        bcs @x
        dec a24+2
@x:     rts
l24_t:  .word 0
