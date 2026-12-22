; ======================================================================================
; 26f-U : a picture on the colour print (OVERLAY4, called from OVERLAY13 through the resident pr_pic) : void pic_(void)
; outbuf ($0540) : its alignment code ($0B centred, $0C right, else left), its slot. The document's chunk in text[] is the
; work area (the caller reads it back).
; The paper : 120 dpi across (ESC L, 2.33 dots a pixel), 72 dpi down (1.55 rows a pixel) : square pixels in the Ultimate's
; page (240 x 216 dpi). A strip of 8 rows is printed once with each ink (yellow, magenta, cyan, black), an empty pass is left out.
; A pixel's ink levels (lv : fitted to the C64 colours with the firmware's dot shape and ink mixing), averaged over 2 x 2 pixels
; (the picture is dithered already), then error diffusion (right 1/2, down left 1/4, down 1/4), an error line for each ink.
; ======================================================================================
        .import _text, _img_bank, _reu_addr, _reu_c64, _reu_len, _reu_fetch
        .importzp ptr1, ptr2, ptr3, tmp1, tmp2, tmp3, tmp4
        .export _pic_
        .import _pg_k
PLEFT   = 71
PWIDTH  = 354
NE      = 376                           ; an error line : 1 + 373 (160 pixels : 372 dots)
ERR     = _text                         ; 4 of them
COLS    = ERR + 4 * NE                  ; the strip's dots, a byte a column
RA      = COLS + NE                     ; two rows of the picture
RB      = RA + 80
PX      = RB + 80                       ; the levels : the two rows' average, then the neighbours'
CKOUT   = $FFC9
CLRCHN  = $FFCC
CHROUT  = $FFD2
        .segment "OVERLAY4"
_pic_:  lda $0541                       ; its header (+$1F40) : state 2, w (+7), h (+8)
        sta slot
        lda #<$1F40
        ldx #>$1F40
        jsr at
        lda #9
        ldx #<RA
        ldy #>RA
        jsr fetch
        lda RA
        cmp #2
        beq :+
        rts
:       lda RA+7
        sta pw
        lda RA+8
        sta ph
        lda pw
        clc
        adc #1
        ror
        sta bpr
        lda pw                           ; its dots : w * 149 / 64
        ldx #149
        jsr mul
        ldy #6
:       stx tmp1
        lsr tmp1
        ror
        ldx tmp1
        dey
        bne :-
        sta dw
        stx dw+1
        lda dw+1                        ; its place, in 60 dpi dots : left, centred, right
        lsr
        lda dw
        ror
        sta tmp1                        ; (its width : under 256)
        lda #<PWIDTH
        sec
        sbc tmp1
        sta x0
        lda #>PWIDTH
        sbc #0
        sta x0+1
        lda $0540
        cmp #$0C
        beq @pl
        cmp #$0B
        beq @ce
        lda #0
        sta x0
        sta x0+1
@ce:    lsr x0+1
        ror x0
@pl:    lda x0
        clc
        adc #PLEFT
        sta x0
        bcc :+
        inc x0+1
:       ldx #0                          ; x0 = 6 * sp + rest : spaces (6 dots each), then empty columns
@d6:    lda x0
        sec
        sbc #6
        tay
        lda x0+1
        sbc #0
        bcc @dd
        sta x0+1
        sty x0
        inx
        bne @d6
@dd:    stx spc
        lda #<ERR                       ; the error lines : 0
        ldx #>ERR
        sta ptr1
        stx ptr1+1
        ldx #6
        lda #0
        tay
:       sta (ptr1),y
        iny
        bne :-
        inc ptr1+1
        dex
        bne :-
        sta y0
strip:  lda y0                          ; the strip's first row : past the picture : done
        jsr srow
        cmp ph
        bcs done
        lda $90                         ; (the printer gone, RUN/STOP)
        bmi done2
        lda $91
        cmp #$7F
        beq done
        lda #3
        sta ink
pass:   jsr draw
        jsr send
        dec ink
        bpl pass
        lda #10
        jsr out1
        lda y0
        clc
        adc #8
        sta y0
        bcc strip
done:   lda y0                          ; 26f-U : its lines on paper for the page count : the strips + the gap
        lsr
        lsr
        lsr
        sec
        adc #0
        sta _pg_k
        lda #10                         ; (a gap before the text)
out1:   pha
        ldx #4
        jsr CKOUT
        pla
        jsr CHROUT
        jmp CLRCHN
done2:  rts

; ---------------- a strip's dots for an ink ----------------
draw:   lda #0
        sta any
        tay
:       sta COLS,y
        sta COLS + NE - 256,y
        iny
        bne :-
        lda #$80
        sta dbit
        lda y0
        sta cy
row:    lda cy
        jsr srow
        cmp ph
        bcc :+
        rts
:       sta tmp3
        ldx #<RA
        ldy #>RA
        jsr line
        lda tmp3                        ; the row under it (the last one : itself)
        clc
        adc #1
        cmp ph
        bcc :+
        lda tmp3
:       ldx #<RB
        ldy #>RB
        jsr line
        lda ink                         ; the levels of the two rows, averaged
        asl
        asl
        asl
        asl
        sta lvo
        ldy #0
@p:     tya
        lsr
        tax
        bcs @odd
        lda RA,x
        and #15
        sta tmp1
        lda RB,x
        and #15
        bcc @b
@odd:   lda RA,x
        lsr
        lsr
        lsr
        lsr
        sta tmp1
        lda RB,x
        lsr
        lsr
        lsr
        lsr
@b:     ora lvo
        tax
        lda lv,x
        sta tmp2
        lda tmp1
        ora lvo
        tax
        lda lv,x
        clc
        adc tmp2
        ror
        sta PX,y
        iny
        cpy pw
        bne @p
        sta PX,y                        ; (the last one again)
        ldx #0                          ; then with the pixel at the right
@q:     lda PX,x
        clc
        adc PX+1,x
        ror
        sta PX,x
        inx
        cpx pw
        bne @q
        ldx ink                         ; ptr1 : the ink's errors (one before the dot), ptr2 : the dots
        lda elo,x
        sta ptr1
        lda ehi,x
        sta ptr1+1
        lda #<COLS
        sta ptr2
        lda #>COLS
        sta ptr2+1
        lda dw                          ; (the dots left, negated)
        eor #$FF
        clc
        adc #1
        sta ptr3
        lda dw+1
        eor #$FF
        adc #0
        sta ptr3+1
        lda #0
        sta tmp4                        ; the error carried right
        sta fr
        ldx #0                          ; the pixel
@dot:   ldy #1
        lda (ptr1),y                    ; t = level + the error from above + the carried one (16 bits : A, tmp2)
        ldy #0
        cmp #$80
        bcc :+
        dey
:       sty tmp2
        clc
        adc PX,x
        bcc :+
        inc tmp2
:       ldy tmp4
        bpl :+
        dec tmp2
:       clc
        adc tmp4
        bcc :+
        inc tmp2
:       ldy tmp2
        bmi @no
        bne @yes
        cmp #128
        bcc @no
@yes:   sta tmp1                        ; a dot : the error is t - 255
        inc tmp1
        ldy #0
        lda dbit
        sta any
        ora (ptr2),y
        sta (ptr2),y
        lda tmp1
@no:    sta tmp1                        ; half of it right, a quarter down left, the rest down
        cmp #$80
        ror
        sta tmp4
        cmp #$80
        ror
        sta tmp2
        ldy #0
        clc
        adc (ptr1),y
        sta (ptr1),y
        lda tmp1
        sec
        sbc tmp4
        sec
        sbc tmp2
        iny
        sta (ptr1),y
        inc ptr1
        bne :+
        inc ptr1+1
:       inc ptr2
        bne :+
        inc ptr2+1
:       lda fr                          ; the pixel of the next dot : + 110 / 256
        clc
        adc #110
        sta fr
        bcc :+
        inx
:       inc ptr3
        bne @dot
        inc ptr3+1
        bne @dot
        inc cy
        lsr dbit
        beq :+
        jmp row
:       rts

; ---------------- the pass to the printer ----------------
send:   lda any
        bne :+
        rts
:       ldx #4
        jsr CKOUT
        ldx ink
        lda inks,x
        sta h1+2
        lda x0
        sta h2+2
        lda dw
        sta h3+2
        lda dw+1
        sta h3+3
        ldx #0
:       lda h1,x                        ; ESC r ink
        jsr CHROUT
        inx
        cpx #3
        bne :-
        ldx spc
:       lda #' '
        jsr CHROUT
        dex
        bne :-
        ldx x0                          ; ESC K 0-5 : empty columns
        beq @l
        ldy #0
:       lda h2,y
        jsr CHROUT
        iny
        cpy #4
        bne :-
:       lda #0
        jsr CHROUT
        dex
        bne :-
@l:     ldx #0                          ; ESC L : the dots
:       lda h3,x
        jsr CHROUT
        inx
        cpx #4
        bne :-
        lda #<COLS
        sta ptr2
        lda #>COLS
        sta ptr2+1
        ldy #0
@c:     lda (ptr2),y
        jsr CHROUT
        inc ptr2
        bne :+
        inc ptr2+1
:       lda h3+2
        bne :+
        dec h3+3
:       dec h3+2
        lda h3+2
        ora h3+3
        bne @c
        lda #13
        jsr CHROUT
        jmp CLRCHN

; ---------------- helpers ----------------
; the picture's row of the paper's row A : A * 165 / 256
srow:   ldx #165
        jsr mul
        txa
        rts
; the picture's row A -> X / Y
line:   stx tmp1
        sty tmp2
        ldx bpr
        jsr mul
        jsr at
        lda bpr
        ldx tmp1
        ldy tmp2
; A bytes from _reu_addr -> X / Y
fetch:  sta _reu_len
        stx _reu_c64
        sty _reu_c64+1
        lda #0
        sta _reu_len+1
        jmp _reu_fetch
; _reu_addr = the slot + A / X
at:     sta _reu_addr
        stx _reu_addr+1
        lda slot
        and #7
        asl
        asl
        asl
        asl
        asl
        ora _reu_addr+1                 ; (a slot : 8 KB)
        sta _reu_addr+1
        lda slot
        lsr
        lsr
        lsr
        clc
        adc _img_bank
        sta _reu_addr+2
        rts
; A / X = A * X
mul:    sta ma
        stx mb
        lda #0
        sta mh
        ldx #8
@l:     lsr mb
        bcc :+
        clc
        adc ma
:       ror
        ror mh
        dex
        bne @l
        tax
        lda mh
        rts
h1:     .byte 27, $72, 0              ; ESC r ink (codes as numbers : the C64 target turns letters into PETSCII)
h2:     .byte 27, $4B, 0, 0           ; ESC K
h3:     .byte 27, $4C, 0, 0           ; ESC L
elo:    .byte <ERR, <(ERR + NE), <(ERR + 2 * NE), <(ERR + 3 * NE)
ehi:    .byte >ERR, >(ERR + NE), >(ERR + 2 * NE), >(ERR + 3 * NE)
inks:   .byte 0, 2, 1, 4                ; black (the last pass), cyan, magenta, yellow
lv:
        .byte 255, 0, 68, 0, 12, 31, 0, 5, 46, 105, 49, 120, 96, 0, 0, 73     ; black
        .byte 0, 0, 35, 94, 74, 101, 185, 42, 57, 41, 5, 0, 0, 70, 86, 0     ; cyan
        .byte 0, 0, 117, 21, 141, 7, 246, 13, 103, 65, 82, 0, 0, 0, 89, 0     ; magenta
        .byte 0, 0, 116, 44, 3, 160, 11, 99, 196, 255, 68, 0, 0, 92, 0, 0     ; yellow
slot:   .byte 0
pw:      .byte 0
ph:      .byte 0
bpr:    .byte 0
dw:     .word 0
x0:     .word 0
spc:    .byte 0
y0:     .byte 0
cy:      .byte 0
ink:    .byte 0
any:    .byte 0
dbit:   .byte 0
lvo:    .byte 0
fr:     .byte 0
ma:     .byte 0
mb:     .byte 0
mh:     .byte 0
