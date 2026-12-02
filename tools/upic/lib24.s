; ======================================================================================
; 24-bit helpers : accumulator a24 (zero page), operand = 3 bytes at V24 + X. (dpos of 26d)
; ======================================================================================
        .segment "CODED"
        .include "l24core.inc"
; REU transfer : r0 = C64 address, a24 = document REU address (the Upic banks 0-3 are skipped), r2 = length,
; A = $90 stash / $91 fetch. a24 kept.
reu_move:
        pha
        lda r2
        ora r2+1
        bne @go
        pla
        rts
@go:    lda r0                          ; r0 and r2 are kept (dma uses them up)
        sta rm_s
        lda r0+1
        sta rm_s+1
        lda r2
        sta rm_s+2
        lda r2+1
        sta rm_s+3
        lda a24
        sta r1
        lda a24+1
        sta r1+1
        lda a24+2
        clc
        adc #4                          ; REU_RB : 4 banks
        sta t0
        pla
        jsr dma
        lda rm_s
        sta r0
        lda rm_s+1
        sta r0+1
        lda rm_s+2
        sta r2
        lda rm_s+3
        sta r2+1
        rts
rm_s:   .res 4
; macros : the 24-bit variables live at V24 (offsets)
        .segment "CODE"
