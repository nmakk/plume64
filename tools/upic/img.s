; ======================================================================================
; 26f-U images (docs/IMAGES-DESIGN.md), the Upic side : the pair IMG_C, n in the text (n = $20 + slot) is an image block.
; Its line holds only the pair ; next_line then gives k - 1 empty lines (k = the lines of its height, LH each) ; the
; text goes on under it (step 1 ; wrapping later). The image tool (tools/imgtool) has put the slot into the REU :
; slot s at img_bank + 4 (physical) + s * $2000, 4 bits a pixel, the left pixel in the low nibble, a row (w + 1) / 2
; bytes ; its header at + $1F40 : state (2 decoded, 3 not read), raw offset, length, w, h.
; ======================================================================================
IMG_C   = $0A
IMG_HDR = $1F40
        .segment "OV_IMG"

; A = the slot byte n -> A = the lines the image takes (1..10 ; 1 when not decoded)
img_k:  sec
        sbc #$20
        jsr ik_hdr
        bcs @one
        lda ikh
        cmp #2
        bne @one
        lda ikh+8                       ; ceil(h / LH)
        ldx #0
@d:     inx
        sec
        sbc #LH
        beq @x
        bcs @d
@x:     txa
        rts
@one:   lda #1
        rts

; A = slot index -> ikh = its header (9 bytes), ik_t0 / ik_r1 = its REU place ; C = 1 : no image store
ik_hdr: sta ik_s
        lda img_bank
        bne :+
        sec
        rts
:       ldx #6                          ; (r0, r1, r2, t0 are the caller's)
@sv:    lda r0,x
        sta ik_sv,x
        dex
        bpl @sv
        lda t0
        sta ik_sv+7
        lda ik_s
        lsr a
        lsr a
        lsr a
        clc
        adc img_bank
        adc #4
        sta ik_t0
        lda ik_s
        and #7
        asl a
        asl a
        asl a
        asl a
        asl a
        sta ik_r1+1
        lda #0
        sta ik_r1
        lda ik_r1+1
        ora #>IMG_HDR
        sta r1+1
        lda #<IMG_HDR
        sta r1
        lda ik_t0
        sta t0
        ldw r0, ikh
        ldw r2, 9
        lda #1
        jsr dma
        jsr ik_rest
        clc
        rts
ik_rest:
        ldx #6
@r:     lda ik_sv,x
        sta r0,x
        dex
        bpl @r
        lda ik_sv+7
        sta t0
        rts

; the image rows of line A (a pair line, an empty line under it, or the text line under those) into its ring rows
img_line:
        sta il_l
        tax                             ; y : this line if it holds the pair, else back over the lines with the same
        jsr pl_pair                     ; start (the empty lines) and the one before them
        beq @y
@b:     cpx #0
        beq @bd
        lda LSL,x
        cmp LSL-1,x
        bne @bd
        lda LSH,x
        cmp LSH-1,x
        bne @bd
        dex
        jmp @b
@bd:    txa
        bne :+
        rts
:       dex
@y:     stx il_y
        lda il_l
        sec
        sbc il_y
        sta il_b                        ; the band : rows b * LH ..
        lda LSL,x                       ; the pair (after an alignment code)
        clc
        adc #<TEXT
        sta p0
        lda LSH,x
        adc #>TEXT
        sta p0+1
        lda #0
        sta il_al
        ldy #0
        lda (p0),y
        jsr is_al
        bcc @c
        sta il_al
        iny
        lda (p0),y
@c:     cmp #IMG_C
        beq :+
        rts
:       iny
        lda (p0),y
        sec
        sbc #$20
        bcc @x
        cmp #95
        bcs @x
        jsr ik_hdr
        bcs @x
        lda il_l                        ; the line's first buffer row
        jsr slot_row
        sta il_row
        lda ikh
        cmp #2
        beq @dec
        cmp #3
        bne @x
        lda il_b                        ; not read : a grey box on the first line
        bne @x
        lda #<TX0
        sta g_x0
        lda #>TX0
        sta g_x0+1
        lda #<(TX0+40)
        sta g_x1
        lda #>(TX0+40)
        sta g_x1+1
        lda il_row
        clc
        adc #1
        sta g_y0
        adc #LH-2
        sta g_y1
        lda #C_MGRY
        jmp fillb
@x:     rts
@dec:   lda il_b                        ; b * LH >= h : the text line under the image
        jsr mul10
        lda v_t
        cmp ikh+8
        bcs @x
        sta il_iy
        lda ikh+7                       ; stride, x : left / centre / right of the text width (even)
        clc
        adc #1
        lsr a
        sta il_st
        lda #<TEXTW                     ; the room : TEXTW - w (16 bit) -> il_c0 (scratch)
        sec
        sbc ikh+7
        sta il_c0
        lda #>TEXTW
        sbc #0
        ldx il_al
        cpx #1
        beq @ctr
        cpx #2
        beq @rgt
        lda #TX0/2
        bne @x0
@ctr:   lsr a                           ; centre : TX0 + room / 2
        ror il_c0
@rgt:   lsr a                           ; right : TX0 + room (in columns : / 2)
        ror il_c0
        lda il_c0
        clc
        adc #TX0/2
@x0:    sta il_c0                       ; (columns : 2 pixels each)
        lda il_iy                       ; REU : the slot + iy * stride
        sta v_t
        lda #0
        sta v_t+1
        sta il_off
        sta il_off+1
        ldx il_st
@m:     clc
        lda il_off
        adc v_t
        sta il_off
        lda il_off+1
        adc #0
        sta il_off+1
        dex
        bne @m
        lda #0
        sta il_r
@row:   lda il_iy                       ; the rows of this line while inside the image
        cmp ikh+8
        bcc :+
        rts
:       ldx #6
@sv:    lda r0,x
        sta ik_sv,x
        dex
        bpl @sv
        lda t0
        sta ik_sv+7
        lda il_off
        sta r1
        lda il_off+1
        clc
        adc ik_r1+1
        sta r1+1
        lda ik_t0
        sta t0
        ldw r0, IROW
        lda il_st
        sta r2
        lda #0
        sta r2+1
        lda #1
        jsr dma
        jsr ik_rest
        lda il_row
        clc
        adc il_r
        tay
        lda #0
        sta p1
        ldx #0
@px:    stx il_i
        txa
        clc
        adc il_c0
        tax
        lda COLHI,x
        sta p1+1
        ldx il_i
        lda IROW,x
        inx
        cpx il_st
        bne @put
        sta il_v                        ; the last byte of an odd width : the paper on its right
        lda ikh+7
        lsr a
        lda il_v
        bcc @put
        lda paper
        asl a
        asl a
        asl a
        asl a
        ora il_v
@put:   sta (p1),y
        cpx il_st
        bne @px
        clc
        lda il_off
        adc il_st
        sta il_off
        bcc :+
        inc il_off+1
:       inc il_iy
        inc il_r
        lda il_r
        cmp #LH
        beq :+
        jmp @row
:       rts

ik_s:   .byte 0
ik_t0:  .byte 0
ik_r1:  .word 0
ik_sv:  .res 8
ikh:    .res 9
il_l:   .byte 0
il_y:   .byte 0
il_b:   .byte 0
il_al:  .byte 0
il_row: .byte 0
il_iy:  .byte 0
il_st:  .byte 0
il_c0:  .byte 0
il_off: .word 0
il_r:   .byte 0
il_i:   .byte 0
il_v:   .byte 0
IROW:   .res 80
        .segment "CODE"
