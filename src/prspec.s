; ======================================================================================
; 26f-U : tables and pictures on paper (the graphics print, OVERLAY2) : unsigned __fastcall__ pr_spec(unsigned p)
; The line at text[p] : 0 an ordinary line ; else 1 + its end, the strip ($0540, 8 bytes a card) drawn :
;  a border line ($BE n w..) : its widths kept, a rule, the column edges ;
;  a content line ($BF piece $BF piece ..) : the edges, each piece at its column, cut at its edge ; a formula cell
;  ("=result =formula" : its result on the row's first line) : the result only, its formula lines not printed ;
;  a picture ([align] $0A slot lines w) : a strip a call (8 dot rows from its screen rows, ordered dither), then its
;  text. (Written in assembly : the C was twice the overlay's room.)
; ======================================================================================
        .import _text, _doclen, _font_width, _draw_glyph, _gch, _gx, _gstyle, _is_mark, _mark_state
        .import _img_bank, _reu_addr, _reu_c64, _reu_len, _reu_fetch
.ifdef OV13
        .export _pr_spec13, _pr_ink
        .import _c_pc
_rows   = _text + 3200 - 14 * 60         ; (rows in src/main.c : text + PMAX ; MAXDOC checked there)
        .importzp ptr1
.else
        .export _pr_spec
.endif
STRIP   = $0540
PLEFT   = 71
PWIDTH  = 354
.ifdef OV13                             ; (the same code in the colour print's overlay : src/prspec13.s)
        .segment "OVERLAY13"
_pr_spec13:
.else
        .segment "OVERLAY2"
_pr_spec:
.endif
        sta sp_p
        stx sp_p+1
        lda pi_on
        beq :+
        jmp img
:       lda sp_p
        sta sp_q
        lda sp_p+1
        sta sp_q+1
        jsr ldq
        sta sp_c
        ldx #0                          ; an alignment code first ?
        cmp #$0B
        beq @al
        cmp #$0C
        beq @al
        cmp #$09
        bne @na
@al:    inx
@na:    stx sp_i
        txa
        jsr addq                        ; q = p + i
        jsr ldq
        cmp #$0A
        bne @ni
        lda _img_bank
        beq @ni
        jmp img0
@ni:    lda sp_c
        cmp #$BE
        bne :+
        jmp border
:       cmp #$BF
        bne ret0
        lda pt_n
        beq ret0
        jmp content
ret0:   lda #0
        sta pt_in                       ; (out of a table)
        tax
        rts

; ---------------- the picture ----------------
img0:   lda #1                          ; its slot, its lines
        jsr addq
        jsr ldq
        sec
        sbc #$20
        sta pi_slot
        lda #1
        jsr addq
        jsr ldq
        sec
        sbc #$20
        sta pi_left
        beq ret0
        lda #0                          ; its header (+$1F40) : state 2, w (+7), h (+8)
        sta sp_y
        sta sp_y+1
        jsr slot_at
        lda _reu_addr
        clc
        adc #<$1F40
        sta _reu_addr
        lda _reu_addr+1
        adc #>$1F40
        sta _reu_addr+1
        lda #9
        jsr fetch
        lda sp_b
        cmp #2
        bne ret0
        lda sp_b+7
        sta pi_w
        lda sp_b+8
        sta pi_h
        lda pi_w                        ; a row : (w + 1) / 2 bytes
        clc
        adc #1
        ror
        sta pi_bpr
        lda pi_w                        ; its width on paper : w * 149 / 128
        ldx #149
        jsr mul8
        jsr shr7
        sta pi_wd
        stx pi_wd+1
        lda #<PLEFT                     ; its place : left, centred, right
        sta pi_x0
        lda #>PLEFT
        sta pi_x0+1
        lda sp_i
        beq @pl
        lda #<PWIDTH
        sec
        sbc pi_wd
        sta sp_t
        lda #>PWIDTH
        sbc pi_wd+1
        sta sp_t+1
        lda sp_c
        cmp #$0C
        beq @r
        cmp #$0B
        bne @pl
        lsr sp_t+1
        ror sp_t
@r:     lda pi_x0
        clc
        adc sp_t
        sta pi_x0
        lda pi_x0+1
        adc sp_t+1
        sta pi_x0+1
@pl:    lda sp_i
        clc
        adc #4
        sta pi_skip
        lda #0
        sta pi_row
        lda #1
        sta pi_on
img:    lda pi_left                     ; done : its text (after the code)
        bne @go
        sta pi_on
        lda pi_skip
        clc
        adc #1
        jmp retp
@go:    lda #0
        sta sp_r
.ifdef OV13
        ldx pi_pass                     ; the pass : its ink, its levels
        lda inks,x
        sta _pr_ink
        txa
        asl
        asl
        asl
        asl
        sta sp_lt
.endif
@row:   lda pi_row                      ; y = row * 10 + r * 5 / 4
        ldx #10
        jsr mul8
        sta sp_y
        stx sp_y+1
        lda sp_r
        asl
        asl
        clc
        adc sp_r
        lsr
        lsr
        clc
        adc sp_y
        sta sp_y
        bcc :+
        inc sp_y+1
:       lda sp_y+1
        beq :+
        jmp @nr
:
        lda sp_y
        cmp pi_h
        bcc :+
        jmp @nr
:
        lda sp_y                        ; its row : slot + y * bpr
        ldx pi_bpr
        jsr mul8
        sta sp_y
        stx sp_y+1
        jsr slot_at
        lda pi_bpr
        jsr fetch
        lda #0
        sta sp_d
        sta sp_d+1
@dot:   lda sp_d                        ; d < wd
        cmp pi_wd
        lda sp_d+1
        sbc pi_wd+1
        bcc :+
        jmp @nr
:
        lda sp_d                        ; the picture's x : d * 110 / 128
        ldx #110
        jsr mul8
        stx sp_t+1
        sta sp_t
        lda sp_d+1                      ; (+ the high byte's part)
        beq :+
        lda sp_t+1
        clc
        adc #110
        sta sp_t+1
:       jsr shr7t
        cmp pi_w
        bcs @nr
        tay
        lsr
        tax
        lda sp_b,x
        cpy #0                          ; (odd : the high nibble)
        pha
        tya
        and #1
        tay
        pla
        cpy #0
        beq :+
        lsr
        lsr
        lsr
        lsr
:       and #15
.ifdef OV13
        ora sp_lt
.endif
        tax
        lda lum,x
        sta sp_t
        lda sp_r                        ; the threshold : bay[(r & 3) * 4 + (d & 3)]
        and #3
        asl
        asl
        sta sp_t+1
        lda sp_d
        and #3
        ora sp_t+1
        tax
        lda sp_t
        cmp bay,x
        bcs :+
        lda pi_x0
        clc
        adc sp_d
        sta sp_x
        lda pi_x0+1
        adc sp_d+1
        sta sp_x+1
        jsr dot
:       inc sp_d
        beq :+
        jmp @dot
:
        inc sp_d+1
        jmp @dot
@nr:    inc sp_r
        lda sp_r
        cmp #8
        beq :+
        jmp @row
:
.ifdef OV13
        ldx pi_pass                     ; the same strip again with the next ink ; after the last one : the next strip
        inx
        txa
        and #3
        sta pi_pass
        bne @sm
.endif
        inc pi_row
        dec pi_left
@sm:
        lda #1
retp:   clc                             ; 1 + p + A
        adc sp_p
        tay
        lda sp_p+1
        adc #0
        tax
        tya
        rts

; ---------------- a border line ----------------
border: lda #1
        jsr addq
        jsr ldq
        sec
        sbc #$20
        beq @bad
        cmp #11
        bcc :+
@bad:   lda #0
        sta pt_n
        jmp ret0
:       sta pt_n
        ldy #0
@w:     sty sp_i
        lda #1
        jsr addq
        jsr ldq
        sec
        sbc #$20
        ldy sp_i
        sta pt_w,y
        lda #0
        sta pt_f,y
        iny
        cpy pt_n
        bne @w
        lda #0                          ; the edges : 71 + cum * 4 * 149 / 128 = cum * 596 / 128
        sta sp_t
        ldy #0
@e:     sty sp_i
        lda sp_t
        ldx #149
        jsr mul8
        stx sp_y+1
        asl
        rol sp_y+1
        asl
        rol sp_y+1
        ldx sp_y+1
        jsr shr7
        clc
        adc #<PLEFT
        ldy sp_i
        sta pe_l,y
        txa
        adc #>PLEFT
        sta pe_h,y
        cpy pt_n
        beq @r
        lda sp_t
        clc
        adc pt_w,y
        sta sp_t
        iny
        bne @e
@r:     lda #3                          ; the rule (dot row 3)
        sta sp_r
        lda pe_l
        sta sp_x
        lda pe_h
        sta sp_x+1
@h:     jsr dot
        inc sp_x
        bne :+
        inc sp_x+1
:       ldy pt_n
        lda sp_x
        cmp pe_l,y
        lda sp_x+1
        sbc pe_h,y
        bcc @h
        lda #3                          ; the edges : up to the rule after a content line, down from it before one
        sta sp_r0
        sta sp_r1
        lda pt_in
        beq :+
        lda #0
        sta sp_r0
:       jsr lnend                       ; (the next line : a content line ?)
        sta sp_q
        stx sp_q+1
        lda sp_q                        ; (1 + its place)
        bne :+
        dec sp_q+1
:       dec sp_q
        lda sp_q
        cmp _doclen
        lda sp_q+1
        sbc _doclen+1
        bcs :+
        jsr ldq
        cmp #$BF
        bne :+
        lda #7
        sta sp_r1
:       jsr edges
        lda #1
        sta pt_first
        lda #0
        sta pt_in
        jmp lnend

; ---------------- a content line ----------------
content:
        lda #1
        sta pt_in
        lda #0
        sta sp_r0
        lda #7
        sta sp_r1
        jsr edges
        lda #$FF
        sta sp_i
        lda #0
        sta sp_st
        sta sp_fm
@l:     jsr ldq                         ; (q : from p)
        cmp #13
        bne :+
        jmp @end
:       sta sp_c
        cmp #$BF
        bne @ch
        inc sp_i
        ldy sp_i
        cpy pt_n
        bcc :+
        jmp @end
:       lda pe_l,y                      ; x = edge + 3, its end = next edge - 2
        clc
        adc #3
        sta sp_x
        lda pe_h,y
        adc #0
        sta sp_x+1
        lda pe_l+1,y
        sec
        sbc #2
        sta sp_e
        lda pe_h+1,y
        sbc #0
        sta sp_e+1
        lda pt_first                    ; (its first character on the row's first line : '=' ?)
        sta sp_fm
        jmp @nx
@ch:    jsr _is_mark
        tax                             ; (its flags are not the result's)
        beq :+
        lda sp_c
        jsr _mark_state
        sta sp_st
        jmp @nx
:       lda sp_c
        cmp #$20
        bcs :+
        jmp @nx
:
        ldy sp_i
        cpy #$FF
        bne :+
        jmp @nx
:
        lda sp_fm
        cmp #1
        bne @f0
        lda #0
        sta sp_fm
        lda sp_c
        cmp #'='
        bne @pr
        lda #1
        sta pt_f,y
        lda #2
        sta sp_fm
        jmp @nx
@f0:    cmp #0
        bne @f2
        lda pt_first                    ; a formula's lines : not on paper
        bne @pr
        lda pt_f,y
        beq :+
        jmp @nx
:
        beq @pr
@f2:    cmp #3
        bne :+
        jmp @nx
:
        lda sp_c                        ; (2 : its result, up to the space)
        cmp #' '
        bne @pr
        lda #3
        sta sp_fm
        jmp @nx
@pr:    lda sp_c                        ; its width ; cut at the cell's edge
        sec
        sbc #32
        tay
        lda _font_width,y
        sta sp_t
        lda sp_st
        and #1
        clc
        adc sp_t
        sta sp_t
        lda sp_x
        clc
        adc sp_t
        tax
        lda sp_x+1
        adc #0
        cmp sp_e+1
        bcc @dr
        bne @nx
        cpx sp_e
        beq @dr
        bcs @nx
@dr:
.ifdef OV13
        lda sp_st                       ; its ink on its columns ; white : not printed
        jsr _c_pc
        cmp #255
        beq @wh
        pha
        jsr ccp
        ldy sp_t
        pla
@ci:    dey
        sta (ptr1),y
        cpy #0
        bne @ci
.endif
        lda sp_c
        sta _gch
        lda sp_st
        and #7
        sta _gstyle
        lda sp_x
        sta _gx
        lda sp_x+1
        sta _gx+1
        jsr _draw_glyph
.ifdef OV13
        bit sp_st                       ; RVS : the character's columns turned over
        bpl @wh
        jsr rvs
@wh:
.endif
        lda sp_x
        clc
        adc sp_t
        sta sp_x
        bcc @nx
        inc sp_x+1
@nx:    lda #1
        jsr addq
        lda sp_q
        cmp _doclen
        lda sp_q+1
        sbc _doclen+1
        bcs @end
        jmp @l
@end:   lda #0
        sta pt_first
lnend:  lda sp_p                        ; 1 + the place after the line's CR (the chunk's end : 1 + doclen)
        sta sp_q
        lda sp_p+1
        sta sp_q+1
@s:     lda sp_q
        cmp _doclen
        lda sp_q+1
        sbc _doclen+1
        bcs @d
        jsr ldq
        cmp #13
        beq @cr
        lda #1
        jsr addq
        jmp @s
@cr:    lda #2
        jsr addq
        lda sp_q
        ldx sp_q+1
        rts
@d:     lda _doclen
        clc
        adc #1
        tay
        lda _doclen+1
        adc #0
        tax
        tya
        rts

; ---------------- helpers ----------------
; the column edges : full height
edges:  ldy #0
@l:     sty sp_i
        lda pe_l,y
        sta sp_x
        lda pe_h,y
        sta sp_x+1
.ifdef OV13
        jsr ccp                         ; (a line is black : not the ink of the text before it)
        tya
        sta (ptr1),y
.endif
        lda sp_r0
        sta sp_r
@r:     jsr dot
        inc sp_r
        lda sp_r1
        cmp sp_r
        bcs @r
        ldy sp_i
        iny
        cpy pt_n
        beq @l
        bcc @l
        rts
; a dot at (sp_x, sp_r) in the strip
dot:    lda sp_x
        and #7
        tax
        lda bits,x
        sta sp_m
        lda sp_x
        and #$F8
        clc
        adc #<STRIP
        sta dot_a+1
        sta dot_b+1
        lda sp_x+1
        adc #>STRIP
        sta dot_a+2
        sta dot_b+2
        ldx sp_r
dot_a:  lda $FFFF,x
dot_o:  ora sp_m
dot_b:  sta $FFFF,x
        rts
.ifdef OV13
; ptr1 = the ink of the column sp_x ; Y = 0
ccp:    lda sp_x
        clc
        adc #<_rows
        sta ptr1
        lda sp_x+1
        adc #>_rows
        sta ptr1+1
        ldy #0
        rts
; sp_t columns from sp_x turned over (sp_x kept)
rvs:    lda #$4D                        ; (eor)
        sta dot_o
        lda sp_x
        pha
        lda sp_x+1
        pha
        lda sp_t
        sta sp_d
@c:     lda #7
        sta sp_r
@r:     jsr dot
        dec sp_r
        bpl @r
        inc sp_x
        bne :+
        inc sp_x+1
:       dec sp_d
        bne @c
        lda #$0D                        ; (ora)
        sta dot_o
        pla
        sta sp_x+1
        pla
        sta sp_x
        rts
.endif
; A = text[sp_q]
ldq:    lda sp_q
        clc
        adc #<_text
        sta @a+1
        lda sp_q+1
        adc #>_text
        sta @a+2
@a:     lda $FFFF
        rts
; sp_q += A
addq:   clc
        adc sp_q
        sta sp_q
        bcc :+
        inc sp_q+1
:       rts
; A / X = A * X (16 bits)
mul8:   sta sp_ma
        stx sp_mb
        lda #0
        sta sp_mh
        ldx #8
@l:     lsr sp_mb
        bcc :+
        clc
        adc sp_ma
:       ror
        ror sp_mh
        dex
        bne @l
        tax
        lda sp_mh
        rts
; A / X (16 bits) >> 7 -> A / X
shr7:   stx sp_mh
        asl
        rol sp_mh
        lda sp_mh
        ldx #0
        bcc :+
        inx
:       rts
; sp_t (16 bits) >> 7 -> A
shr7t:  lda sp_t
        asl
        lda sp_t+1
        rol
        rts
; _reu_addr = the slot pi_slot + sp_y (its rows)
slot_at:
        lda pi_slot
        and #7
        asl
        asl
        asl
        asl
        asl
        clc
        adc sp_y+1
        sta _reu_addr+1
        lda sp_y
        sta _reu_addr
        lda pi_slot
        lsr
        lsr
        lsr
        clc
        adc _img_bank
        sta _reu_addr+2
        rts
; A bytes from _reu_addr -> sp_b
fetch:  sta _reu_len
        lda #0
        sta _reu_len+1
        lda #<sp_b
        sta _reu_c64
        lda #>sp_b
        sta _reu_c64+1
        jmp _reu_fetch
bits:   .byte $80, $40, $20, $10, $08, $04, $02, $01
.ifdef OV13
_pr_ink: .byte 0
pi_pass: .byte 0
sp_lt:  .byte 0
inks:   .byte 4, 1, 2, 0                ; yellow, magenta, cyan, black
lum:                                    ; a C64 colour's level for each ink (255 : none) ; most of its grey taken out, black only deepens ; one dither for all
        .byte 255, 255, 50, 239, 226, 73, 223, 114, 41, 0, 98, 255, 255, 137, 242, 255   ; yellow
        .byte 255, 255, 64, 228, 63, 229, 49, 245, 121, 150, 109, 255, 255, 249, 105, 255   ; magenta
        .byte 255, 255, 220, 103, 205, 95, 77, 223, 223, 198, 238, 255, 255, 151, 128, 255   ; cyan
        .byte 0, 255, 207, 229, 213, 217, 209, 235, 209, 188, 227, 80, 120, 243, 231, 159   ; black
.else
lum:    .byte 0, 255, 104, 175, 112, 144, 72, 208, 122, 88, 152, 80, 120, 200, 136, 168
.endif
bay:    .byte 8, 136, 40, 168, 200, 72, 232, 104, 56, 184, 24, 152, 248, 120, 216, 88
pt_n:   .byte 0
pt_first: .byte 0
pt_in:  .byte 0
sp_r0:  .byte 0
sp_r1:  .byte 0
pt_w:   .res 10
pt_f:   .res 10
pe_l:   .res 11
pe_h:   .res 11
pi_on:  .byte 0
pi_left: .byte 0
pi_row: .byte 0
pi_slot: .byte 0
pi_bpr: .byte 0
pi_w:   .byte 0
pi_h:   .byte 0
pi_skip: .byte 0
pi_wd:  .word 0
pi_x0:  .word 0
sp_p:   .word 0
sp_q:   .word 0
sp_x:   .word 0
sp_e:   .word 0
sp_y:   .word 0
sp_d:   .word 0
sp_t:   .word 0
sp_c:   .byte 0
sp_i:   .byte 0
sp_st:  .byte 0
sp_fm:  .byte 0
sp_r:   .byte 0
sp_m:   .byte 0
sp_ma:  .byte 0
sp_mb:  .byte 0
sp_mh:  .byte 0
.ifdef OV13
sp_b    = _rows + 740                   ; (the work area's end : the inks take 0-479, the bytes sent 480-735 of its 840)
.else
sp_b:   .res 80
.endif
