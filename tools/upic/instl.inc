; The classic PlumE image from the cartridge banks CLS_BANK0.. into REU bank 2 ($0801 on, the same addresses), a page at a
; time through $0400. Runs at $0500 (INIT time) : the cartridge ROM is seen with $01 = $37. C = 1 : found and copied.
inst:   lda #$37
        sta $01
        lda #CLS_BANK0
        sta $DE00
        ldx #4
@sg:    lda $8004,x             ; the classic starts with the BASIC line "SYS 2061"
        cmp is_sig,x
        bne @no
        dex
        bpl @sg
        lda #CLS_PAGES
        sta is_n
        lda #CLS_BANK0
        sta is_b
        lda #$80
        sta @cp+2
        lda #$08
        sta is_d
@pg:    lda is_b
        sta $DE00
        ldy #0
@cp:    lda $8000,y
        sta $0400,y
        iny
        bne @cp
        lda #0
        sta $DF02
        sta $DF07
        sta $DF0A
        lda #4
        sta $DF03
        lda #1
        sta $DF04
        sta $DF08
        lda is_d
        sta $DF05
        lda #2
        sta $DF06
        lda #$90
        sta $DF01
        inc is_d
        inc @cp+2
        lda @cp+2
        cmp #$A0
        bne @nb
        lda #$80
        sta @cp+2
        inc is_b
@nb:    dec is_n
        bne @pg
        sec
        bcs @x
@no:    clc
@x:     lda #$80                ; the cartridge off
        sta $DE00
        lda #$35
        sta $01
        rts
is_sig: .byte $9E, "2061"
is_n:   .byte 0
is_b:   .byte 0
is_d:   .byte 0
