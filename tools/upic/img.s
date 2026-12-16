; ======================================================================================
; 26f-U images (docs/IMAGES-DESIGN.md), the Upic side : the pair IMG_C, n in the text (n = $20 + slot) is an image block.
; Its line holds only the pair ; next_line then gives k - 1 empty lines (k = the lines of its height, LH each) ; the
; text goes on under it (step 1 ; wrapping later). The image tool (tools/imgtool) has put the slot into the REU :
; slot s at img_bank + 4 (physical) + s * $2000, 4 bits a pixel, the left pixel in the low nibble, a row (w + 1) / 2
; bytes ; its header at + $1F40 : state (2 decoded, 3 not read), raw offset, length, w, h.
; ======================================================================================
IMG_C   = $0A
IMG_HDR = $1F40
IROW    = NEWBUF                ; (80 : a pixel row from the REU ; the relayout buffer is free while drawing)
        .segment "OV_ED"                ; (26f-U : with the editing code : no overlay switch for each image line drawn)

; A = slot index -> ikh = its header (9 bytes), ik_t0 / ik_r1 = its REU place ; C = 1 : no image store
ik_hdr: sta ik_s
        lda img_bank
        bne :+
        sec
        rts
:       jsr ik_save                     ; (r0, r1, r2, t0 are the caller's)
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
ik_save:
        ldx #6
@sv:    lda r0,x
        sta ik_sv,x
        dex
        bpl @sv
        lda t0
        sta ik_sv+7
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
        tax
        jsr band_y                      ; X = the image's line, the band, the slot, the alignment
        bcc @x
        lda by_b
        sta il_b
        lda by_al                       ; (is_al : C = 1, A = 1 / 2 / 3 ; else 0)
        jsr is_al
        bcs :+
        lda #0
:       sta il_al
        lda by_n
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
@dec:   lda ikh+7                       ; (a header the tool did not write : w <= 160, h <= 100, else nothing drawn,
        cmp #161                        ; never rows outside the picture)
        bcs @x
        lda ikh+8
        cmp #101
        bcs @x
        lda il_b                        ; b * LH >= h : the text line under the image
        jsr mul10
        lda v_t                         ; (+ the first row drawn : only the visible rows dl_ra .. dl_rb - 1, as the
        clc                             ; text : the top and the bottom line of a glide share a ring slot)
        adc dl_ra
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
        sta p1                          ; (the column page's low byte : 0 for every row)
        lda dl_ra
        sta il_r
@row:   lda il_iy                       ; the rows of this line while inside the image
        cmp ikh+8
        bcc :+
        rts
:       jsr ik_save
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
        cmp dl_rb
        beq @done
        jmp @row
@done:  rts

        .segment "CODEB"                ; (resident : the room in OV_ED)
ik_s:   .byte 0
ik_t0:  .byte 0
ik_r1:  .word 0
il_l:   .byte 0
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
        .segment "CODEF"                ; (26f-U : the room in CODED for the tables)
ik_sv:  .res 8
ikh:    .res 9
        .segment "OV_IMG"               ; (kept, one byte : the install copies every overlay ; a REU length 0 is 64 KB)
        .byte 0
        .segment "CODE"
