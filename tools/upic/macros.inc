; 16-bit helpers (zero page or absolute operands)
.macro ldw dst, val                     ; dst = #val
        lda #<(val)
        sta dst
        lda #>(val)
        sta dst+1
.endmacro
.macro mvw dst, src                     ; dst = src (memory)
        lda src
        sta dst
        lda src+1
        sta dst+1
.endmacro
.macro incw a1
        .local @n
        inc a1
        bne @n
        inc a1+1
@n:
.endmacro
.macro decw a1
        .local @n
        lda a1
        bne @n
        dec a1+1
@n:     dec a1
.endmacro
.macro addw dst, src                    ; dst += src (memory)
        clc
        lda dst
        adc src
        sta dst
        lda dst+1
        adc src+1
        sta dst+1
.endmacro
.macro addwi dst, val                   ; dst += #val
        clc
        lda dst
        adc #<(val)
        sta dst
        lda dst+1
        adc #>(val)
        sta dst+1
.endmacro
.macro subw dst, src                    ; dst -= src
        sec
        lda dst
        sbc src
        sta dst
        lda dst+1
        sbc src+1
        sta dst+1
.endmacro
.macro subwi dst, val
        sec
        lda dst
        sbc #<(val)
        sta dst
        lda dst+1
        sbc #>(val)
        sta dst+1
.endmacro
.macro cmpw a1, b1                      ; C = a1 >= b1, Z = equal (unsigned)
        .local @d
        lda a1+1
        cmp b1+1
        bne @d
        lda a1
        cmp b1
@d:
.endmacro
.macro cmpwi a1, val
        .local @d
        lda a1+1
        cmp #>(val)
        bne @d
        lda a1
        cmp #<(val)
@d:
.endmacro
.macro io_on                            ; I/O visible ($35)
        lda #$35
        sta $01
.endmacro
.macro io_off                           ; all RAM ($34)
        lda #$34
        sta $01
.endmacro
; 24-bit (V24 table)
.macro ld24 v
        ldx #(v)-V24
        jsr l24
.endmacro
.macro st24 v
        ldx #(v)-V24
        jsr s24
.endmacro
.macro ad24 v
        ldx #(v)-V24
        jsr add24
.endmacro
.macro sb24 v
        ldx #(v)-V24
        jsr sub24
.endmacro
.macro cp24 v
        ldx #(v)-V24
        jsr cmp24
.endmacro
.macro z24 v                            ; v = 0
        lda #0
        sta v
        sta v+1
        sta v+2
.endmacro
