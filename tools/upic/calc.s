; ======================================================================================
; 26f-U tables : the formulas (OV_CALC). A cell "=result =formula" : the formula is worked out again and its result
; written before it. Values : 56 bits, signed, 4 decimals (x 10000) : up to 3.6 million millions ; shown with 2 decimals
; (none when whole). An error, a circle, too large : "?" ; too wide for its column : "#".
; Formula : + - * / ( ) unary -, %, numbers, cell names A1 (column A..J, row 1..),
; ABS INT SIGN ( x ), ROUND MOD ( x ; y ), ^ (a whole number),
; SUM AVERAGE MIN MAX COUNT PRODUCT ( items ; items ) : an item = A1:B3, ABOVE, LEFT, RIGHT, BELOW or an expression.
; The cells row by row, left to right ; again while a formula looked at one after it (cc_fwd) and results change.
; What starts it (the view moved, a cell left, a document opened) : calcdrv.s (OV_FILE).
; ======================================================================================
        .segment "OV_CALC"
CBN     = 120
CFO     = 30                            ; CFB in NB2
CCB     = NEWBUF                        ; (the relayout's buffer, free while a formula is worked out ; 192 bytes)
RB      = CCB+CBN+1                     ; 26
NUMB    = RB+26                         ; 18
VW      = 7                             ; bytes of a value
; the table at line A
calc_tab:
        tax
        jsr cc_bx
        bcc cc_run1
        rts
cc_run1:
        lda #8                          ; (passes at most)
        sta cc_pass
@pass:  lda #0
        sta cc_fwd
        sta cc_chg
        lda #1
        sta cc_r
@row:   lda cc_r
        cmp cc_nr
        beq :+
        bcc :+
        jmp @end
:       lda #0
        sta cc_c
@col:   lda cc_c
        cmp cc_nc
        bcs @nr
        lda cc_r
        ldx cc_c
        jsr cc_cell
        lda cb_n
        beq @nc
        lda CCB
        cmp #'='
        bne @nc
        jsr cc_form                     ; CFB : the formula ; the value
        jsr cc_eval
        jsr cc_fmt                      ; RB : the result
        lda cc_r                        ; (the cell's text again : its references took the buffer)
        ldx cc_c
        jsr cc_cell
        jsr cc_fit
        jsr cc_new                      ; NB2 : "=formula=result" ; changed : written, the row rewrapped
        bcc @nc
        inc cc_chg
        jsr cc_put
        jsr cc_bounds                   ; (the table's lines moved)
        bcc @nc
        bcs @end2
@nc:    inc cc_c
        jmp @col
@nr:    inc cc_r
        jmp @row
@end:   lda cc_fwd                      ; (a result used before it was worked out : once more)
        beq @end2
        lda cc_chg
        beq @end2
        dec cc_pass
        beq @end2
        jmp @pass
@end2:  rts

; the cursor's table : cc_t0 .. cc_t1 (lines), cc_nc columns, cc_nr rows ; C = 1 : not in a table
cc_bounds:
        mvw r0, cursor
        jsr line_of
cc_bx:  jsr cc_tl
        bne @no
@u:     dex
        cpx #$FF
        beq @u1
        jsr cc_tl
        beq @u
@u1:    inx
        stx cc_t0
@d:     inx
        cpx nlines
        bcs @d1
        jsr cc_tl
        beq @d
@d1:    dex
        stx cc_t1
        ldx cc_t0                       ; the columns : the first border's n
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        incw r0
        jsr tget
        sec
        sbc #$20
        sta cc_nc
        lda #0                          ; the rows : borders - 1
        sta cc_nr
        ldx cc_t0
@b:     jsr tb_isb
        bne :+
        inc cc_nr
:       inx
        cpx cc_t1
        beq @b
        bcc @b
        dec cc_nr
        clc
        rts
@no:    sec
        rts
; Z = 1 : line X is a table line (X kept)
cc_tl:  jsr tb_isc
        beq :+
        jsr tb_isb
:       rts

; the text of cell (row A, column X) -> CCB, cb_n ; cc_l0 its first content line
cc_cell:
        sta cc_wr
        stx cc_wc
        lda #0
        sta cb_n
        sta cb_pre
        sta cc_rr
        lda #$FF
        sta cc_l0
        ldx cc_t0
@l:     stx cc_x
        jsr tb_isb
        bne @c
        inc cc_rr
        jmp @nx
@c:     lda cc_rr
        cmp cc_wr
        bne @nx
        lda cc_l0
        cmp #$FF
        bne :+
        stx cc_l0
:       jsr cc_piece                    ; the piece's start, end in this line -> cc_ps, cc_pe
        mvw r0, cc_ps
@k:     lda r0
        cmp cc_pe
        lda r0+1
        sbc cc_pe+1
        bcs @nx
        jsr tget
        cmp #$20                        ; (style markers : not the text ; those at the cell's start kept when written)
        bcc @m
        cmp #$C0
        bcs @m
        cmp #' '                        ; (spaces at its start : not taken - gone when it is written)
        bne :+
        ldx cb_n
        bne :+
        incw r0
        jmp @k
:       ldx cb_n
        cpx #CBN
        bcs :+
        sta CCB,x
        inc cb_n
:       incw r0
        jmp @k
@m:     lda cb_n
        bne :-
        ldx cc_x
        cpx cc_l0
        bne :-
        inc cb_pre
        bne :-
@nx:    ldx cc_x
        inx
        cpx cc_t1
        beq :+
        bcs @rt
:       jmp @l
@rt:    rts
; the piece of column cc_wc in line cc_x : cc_ps (after its $BF), cc_pe (the next $BF / CR)
cc_piece:
        ldx cc_x
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        ldx #$FF
@f:     jsr tget
        incw r0
        cmp #13
        beq @e
        cmp #TB_CELL
        bne @f
        inx
        cpx cc_wc
        bne @f
        mvw cc_ps, r0
@g:     jsr tget
        cmp #13
        beq @h
        cmp #TB_CELL
        beq @h
        incw r0
        jmp @g
@h:     mvw cc_pe, r0
        rts
@e:     decw r0                         ; (no such cell : empty)
        mvw cc_ps, r0
        mvw cc_pe, r0
        rts

; CFB, fb_n : the formula of CCB : "=result =formula" -> after " =" ; a new one "=formula" -> after its '='
cc_form:
        ldx #1
@s:     cpx cb_n                        ; " =" ?
        bcs @new
        lda CCB-1,x
        cmp #' '
        bne :+
        lda CCB,x
        cmp #'='
        bne :+
        inx
        bne @cp
:       inx
        bne @s
@new:   lda cb_n
        sta cf_end
@nn:    ldx #1
        bne @cp1
@cp:    lda cb_n
        sta cf_end
@cp1:   ldy #0
@l:     cpx cf_end
        bcs @e
        lda CCB,x
        cmp #'='                        ; (an older "=formula=result" : up to its '=')
        beq @e
        sta CFB,y
        iny
        inx
        bne @l
@e:     lda #0
        sta CFB,y
        sty fb_n
        rts

; ---------------- the formula : value on VS ----------------
cc_eval:
        lda #0
        sta fb_p
        sta vs_p
        sta cc_err
        tsx
        stx cc_sp
        jsr ce_expr
        jsr ce_sk
        lda CFB,y                        ; (all read)
        beq :+
        inc cc_err
:       rts
ce_fail:                                ; an error deep inside : back to cc_eval's caller with cc_err
        ldx cc_sp
        txs
        inc cc_err
        rts
; Y = fb_p past the spaces, A = the character there
ce_sk:  ldy fb_p
@l:     lda CFB,y
        cmp #' '
        bne @x
        iny
        sty fb_p
        bne @l
@x:     rts
ce_expr:
        jsr ce_term
@l:     jsr ce_sk
        cmp #'+'
        beq @p
        cmp #'-'
        beq @p
        rts
@p:     sta ce_op
        inc fb_p
        lda ce_op
        pha
        jsr ce_term
        pla
        cmp #'+'
        bne @m
        jsr vs_add
        jmp @l
@m:     jsr vs_neg
        jsr vs_add
        jmp @l
ce_term:
        jsr ce_fact
@l:     jsr ce_sk
        cmp #'*'
        beq @p
        cmp #'/'
        beq @p
        rts
@p:     inc fb_p
        pha
        jsr ce_fact
        pla
        cmp #'*'
        bne @d
        jsr vs_mul
        jmp @l
@d:     jsr vs_div
        jmp @l
ce_fact:
        jsr ce_prim
@l:     jsr ce_sk
        cmp #'^'
        bne :+
        inc fb_p
        jsr ce_prim
        jsr vs_pow
        jmp @l
:       cmp #'%'
        bne @x
        inc fb_p
        jsr vs_pop
        jsr v_top
        lda #100
        jsr m_d8
        jsr m_res
        jmp @l
@x:     rts
ce_prim:
        jsr ce_sk
        cmp #'-'
        bne @nn
        inc fb_p
        jsr ce_fact
        jmp vs_neg
@nn:    cmp #'('
        bne @np
        inc fb_p
        jsr ce_expr
        jmp ce_close
@np:    jsr isdig
        bcc @nd
        jsr ce_num                      ; a number from CFB at fb_p
        jmp vs_pushv
@nd:    jsr cf_src                      ; a letter : a function or a cell name
        jsr wd_find
        bcs ce_fun
        jsr ce_name
        jsr ce_cellv
        jmp vs_pushv
ce_close:
        jsr ce_sk
        cmp #')'
        bne ce_f1
        inc fb_p
        rts
ce_f1:  jmp ce_fail
; ---------------- a function : word A, Y after it ----------------
ce_fun: cmp #5                          ; (a direction alone)
        bcc :+
        cmp #9
        bcc ce_f1
:       sta ag_op
        sty fb_p
        jsr ce_sk
        cmp #'('
        bne ce_f1
        inc fb_p
        lda ag_op
        cmp #10
        bcc @j4
        jmp ce_fn
@j4:
        jsr v_zero                      ; the sum (or the least, the most) on VS, how many
        sta ag_n
        sta ag_n+1
        jsr vs_pushv
@it:    ldx cc_c                        ; an item : cells, or an expression
        lda cc_r
        jsr rd_org
        jsr ce_sk
        jsr cf_src
        jsr rd_ref
        bcc @ex
        jsr sk_g                        ; (A1 + .. : an expression ; a cell alone : an empty one does not count)
        cmp #';'
        beq @rg
        cmp #','
        beq @rg
        cmp #')'
        bne @ex
@rg:    sty fb_p
        ldx #3
:       lda qr_c0,x
        sta cs_c0,x
        dex
        bpl :-
        jsr ag_rng
        jmp @nx
@ex:    lda ag_op
        pha
        lda ag_n
        pha
        lda ag_n+1
        pha
        jsr ce_expr
        pla
        sta ag_n+1
        pla
        sta ag_n
        pla
        sta ag_op
        jsr vs_pop
        jsr ag_add
        jmp @nx
@nx:    jsr ce_sk
        cmp #';'
        beq @sp
        cmp #','
        bne @en
@sp:    inc fb_p
        jmp @it
@en:    jsr ce_close
        lda ag_op                       ; 0 SUM, 2 MIN, 3 MAX : done ; 1 AVERAGE : / how many ; 4 COUNT : how many
        cmp #4
        beq @cn
        cmp #1
        bne @r
        jsr ag_cnt
        jsr vs_pushv
        jmp vs_div
@cn:    jsr vs_pop
        jsr ag_cnt
        jmp vs_pushv
@r:     rts
; ABS INT SIGN ( x ), ROUND ( x ; decimals ), MOD ( x ; y ) : word A
ce_fn:  pha
        jsr ce_expr
        pla
        pha
        cmp #13
        bcc @o
        jsr ce_sk
        cmp #';'
        beq :+
        cmp #','
        beq @j3
        jmp v_big2
@j3:
:       inc fb_p
        jsr ce_expr
@o:     jsr ce_close
        pla
        cmp #11
        beq @int
        bcs @n1
        jsr vs_pop                      ; ABS
        jsr v_abs
        jmp vs_pushv
@n1:    cmp #13
        beq @rou
        bcs @mod
        jsr vs_pop                      ; SIGN : P = 1 when not 0
        jsr v_abs
        ldx #0
        jsr v_tst
        beq :+
        lda #1
:       jsr v_byte
        jmp @sg
@int:   lda #1                          ; INT : x - the rest of x / 1
        jsr v_byte
        jsr v_md
        jsr vs_pop
        jmp @cut
@mod:   jsr vs_pop                      ; MOD : the rest, x's sign
        jsr v_abs
        ldx #0
        jsr v_tst
        bne @j2
        jmp v_big2
@j2:
        jsr v_md
        jsr vs_pop
        jsr v_top
        jsr m_dv
        ldx #VW-1
:       lda R,x
        sta VAL,x
        dex
        bpl :-
        bmi @sg
@rou:   jsr vs_neg                      ; ROUND : the unit 10 ^ (4 - decimals)
        lda #4
        jsr v_byte
        jsr vs_pushv
        jsr vs_add
        jsr vs_int
        bcc :+
        ldx #0                          ; (more than 4 decimals : as it is)
:       stx ag_n
        jsr v_zero
        inc VAL
:       lda ag_n
        beq :+
        lda #0
        jsr v_mad
        dec ag_n
        jmp :-
:       jsr v_md
        ldx #VW-1                       ; |x| + a half of it, then cut
        clc
:       lda VAL,x
        ror
        sta VT,x
        dex
        bpl :-
        jsr vs_pop
        jsr v_abs
        jsr v_addt
        lda m_sg
        pha
        jsr v_top
        pla
        sta m_sg
        jmp @c1
@cut:   jsr v_top
@c1:    jsr m_dv
        ldx #0
        ldy #VW
        sec
:       lda VAL,x
        sbc R,x
        sta VAL,x
        inx
        dey
        bne :-
@sg:    lda m_sg
        beq :+
        jsr v_neg
:       jmp vs_pushv
v_big2: jmp ce_fail
v_md:   ldx #VW-1                       ; MD = VAL
:       lda VAL,x
        sta MD,x
        dex
        bpl :-
        rts
v_byte: pha                             ; VAL = A
        jsr v_zero
        pla
        sta VAL
        jmp v_4
; the top popped, a whole number at most 255 -> X (C = 1 : negative)
vs_int: jsr vs_pop
        jsr v_top
        jsr m_d100
        bne v_big2
        jsr m_d100
        bne v_big2
        ldx #P+1-VAL
        jsr v_tst
        bne v_big2
        ldx P
        lda m_sg
        cmp #1
        rts
; second ^ top (a whole number, not negative)
vs_pow: jsr vs_int
        bcs v_big2
        stx ag_e
        lda #1
        jsr v_byte
        ldx #VW-1                       ; (the base in VP, 1 in its place)
        stx cm_y
        ldx vs_p
:       dex
        ldy cm_y
        lda VS,x
        sta VP,y
        lda VAL,y
        sta VS,x
        dec cm_y
        bpl :-
@l:     lda ag_e
        beq @x
        ldx #VW-1
:       lda VP,x
        sta VAL,x
        dex
        bpl :-
        jsr vs_pushv
        jsr vs_mul
        dec ag_e
        jmp @l
@x:     rts
ag_cnt: jsr v_zero                      ; VAL = how many
        lda ag_n
        sta VAL
        lda ag_n+1
        sta VAL+1
v_4:    jsr @2
@2:     jsr @1
@1:     lda #0
        jmp v_mad
; the cells cs_c0..cs_c1 x cs_r0..cs_r1 with a number
ag_rng: lda cs_r0
        sta cs_r
@r:     lda cs_r1
        cmp cs_r
        bcc @x
        lda cs_c0
        sta cs_c
@c:     lda cs_c1
        cmp cs_c
        bcc @nr
        lda cs_r
        ldx cs_c
        jsr ce_cellv
        lda cn_has
        beq :+
        jsr ag_add
:       inc cs_c
        bne @c
@nr:    inc cs_r
        bne @r
@x:     rts
; VAL into the function's value (the top of VS)
ag_add: inc ag_n
        bne :+
        inc ag_n+1
:       lda ag_op
        cmp #2
        bcs :+
        jsr vs_pushv
        jmp vs_add
:       cmp #4
        beq @x
        tay
        ldx ag_n                        ; (the first one : taken)
        dex
        bne @cp
        lda ag_n+1
        beq @tk
@cp:    cpy #9
        bne @mm
        jsr vs_pushv                    ; PRODUCT
        jmp vs_mul
@mm:    ldx vs_p                        ; VAL < the value ?
        ldy #0
        sec
        php
@s:     plp
        lda VAL,y
        sbc VS-VW,x
        php
        inx
        iny
        cpy #VW
        bne @s
        plp
        bvc :+
        eor #$80
:       asl                             ; C = 1 : less
        lda ag_op
        adc #0
        cmp #3                          ; (MIN 2 + less = 3, MAX 3 + not less = 3)
        bne @x
@tk:    jsr vs_drop
        jmp vs_pushv
@x:     rts
; the word at Y of the text cn_g reads : C = 1 : A = 0..4, 9..14 a function, 5..8 a direction, Y after it
wd_find:
        sty wd_s
        ldx #0
@l:     jsr cn_g
        ora #$20
        cmp #'a'
        bcc @e
        cmp #'z'+1
        bcs @e
        cpx #3
        bcs :+
        sta wd_c,x
:       inx
        iny
        bne @l
@e:     stx wd_c+3
        ldx #14*4
@t:     lda wd_c
        cmp wd_t,x
        bne @n
        lda wd_c+1
        cmp wd_t+1,x
        bne @n
        lda wd_c+2
        cmp wd_t+2,x
        bne @n
        lda wd_c+3
        cmp wd_t+3,x
        bne @n
        txa
        lsr
        lsr
        sec
        rts
@n:     dex
        dex
        dex
        dex
        bpl @t
        ldy wd_s
        clc
        rts
wd_t:   .byte "sum", 3, "ave", 7, "min", 3, "max", 3, "cou", 5, "abo", 5, "lef", 4, "rig", 5, "bel", 5
        .byte "pro", 7, "abs", 3, "int", 3, "sig", 4, "rou", 5, "mod", 3
isdig:  cmp #'0'                        ; C = 1 : A is a digit
        bcc :+
        cmp #'9'+1
        bcs @n
        sec
        rts
@n:     clc
:       rts
cf_src: ldx #<CFB                       ; cn_g reads the formula
        stx cn_g+1
        ldx #>CFB
        stx cn_g+2
        rts
; a cell name at fb_p -> X column, A row (1..) ; not one : the error
ce_name:
        jsr ce_sk
        jsr cf_src
        jsr nm_rd
        bcc :+
        sty fb_p
        ldx qr_c
        lda qr_r
        rts
:       jmp ce_fail
; a name at Y of cn_g's text (a letter A-J, digits) -> qr_c, qr_r, Y past it, C = 1 ; else C = 0 (Y anywhere)
nm_rd:  jsr cn_g
        iny
        ora #$20
        sec
        sbc #'a'
        cmp #10
        bcs @no
        sta qr_c
        lda #0
        sta qr_r
        jsr cn_g
        jsr isdig
        bcc @r
@d:     and #15
        sta qr_t
        lda qr_r                        ; r = r * 10 + d
        asl
        asl
        clc
        adc qr_r
        asl
        clc
        adc qr_t
        sta qr_r
        iny
        jsr cn_g
        jsr isdig
        bcs @d
        lda qr_r                        ; (row 0 : none)
        cmp #1
@r:     rts
@no:    clc
        rts
; the value of cell (row A, column X) -> VAL (its text : a number, or a formula's result)
ce_cellv:
        sta cv_r
        lda #0
        sta cn_has
        lda cv_r
        cmp cc_r                        ; (the formula's own cell : 0 - SUM(A1:F3) in F3 : the others ; no growing)
        bne :+
        cpx cc_c
        bne :+
        jmp v_zero
:       lda cv_r
        cmp cc_nr                       ; (outside the table : 0)
        beq :+
        bcs @z
:       cpx cc_nc
        bcs @z
        lda fb_p
        pha
        lda cv_r
        jsr cc_cell
        pla
        sta fb_p
        ldx cb_n                        ; (the readers stop there)
        lda #0
        sta CCB,x
        lda CCB                         ; a formula cell after this one : another pass
        cmp #'='
        bne :+
        lda cc_wc
        cmp cc_c
        lda cv_r
        sbc cc_r
        bcc :+
        inc cc_fwd
:       jsr ce_circ                     ; (a formula cell referring back to the one being worked out : the error)
        jmp cc_cval
@z:     jmp v_zero
; CCB : a formula cell ; its formula's names and ranges holding the cell being worked out (cc_r, cc_c) : the error
ce_circ:
        lda CCB
        cmp #'='
        bne @x
        ldx cc_wc
        lda cc_wr
        jsr rd_org
        jsr cb_src
        ldy #1                          ; its formula : after " =" (or after its '=')
@s:     lda CCB,y
        beq @n1
        iny
        cmp #'='
        bne @s
        beq @l
@n1:    ldy #1
@l:     cpy cb_n
        bcs @x
        sty qr_y
        jsr rd_ref
        bcs @h
        ldy qr_y
        iny
        bne @l
@h:     lda cc_c                        ; c0 <= c <= c1 and r0 <= r <= r1
        cmp qr_c0
        bcc @l
        lda qr_c1
        cmp cc_c
        bcc @l
        lda cc_r
        cmp qr_r0
        bcc @l
        lda qr_r1
        cmp cc_r
        bcc @l
        jmp ce_fail
@x:     rts
rd_org: stx dr_c                        ; the cell whose directions rd_ref works out
        sta dr_r
        rts
sk_g:   jsr cn_g
        iny
        cmp #' '
        beq sk_g
        dey
        rts
; A1, A1:B3 or a direction at Y of cn_g's text -> qr_c0.. qr_r1, Y after it, C = 1 ; else C = 0
rd_ref: jsr wd_find
        bcs @w
        jsr nm_rd
        bcs @j1
        jmp @no
@j1:
        lda qr_c
        sta qr_c0
        sta qr_c1
        lda qr_r
        sta qr_r0
        sta qr_r1
        jsr sk_g
        cmp #':'
        bne @ok
        iny
        jsr sk_g
        jsr nm_rd
        bcc @no
        lda qr_c
        sta qr_c1
        lda qr_r
        sta qr_r1
@ok:    sec
        rts
@w:     cmp #5
        bcc @no
        cmp #9
        bcs @no
        tax
        lda dr_c
        sta qr_c0
        sta qr_c1
        lda dr_r
        sta qr_r0
        sta qr_r1
        cpx #6
        bcc @ab
        beq @lf
        cpx #7
        beq @rt
        inc qr_r0                       ; 8 BELOW
        lda cc_nr
        sta qr_r1
        bne @ok
@ab:    ldx #1                          ; 5 ABOVE
        stx qr_r0
        dec qr_r1
        jmp @ok
@lf:    ldx #0                          ; 6 LEFT (of column A : nothing, 1..0)
        dec qr_c1
        bpl :+
        stx qr_c1
        inx
:       stx qr_c0
        jmp @ok
@rt:    inc qr_c0                       ; 7 RIGHT
        ldx cc_nc
        dex
        stx qr_c1
        bpl @ok
@no:    clc
        rts
cb_src: lda #<CCB                       ; cn_g reads the cell
        sta cn_g+1
        lda #>CCB
        sta cn_g+2
        rts
qr_c:   .byte 0
qr_r:   .byte 0
qr_c0:  .byte 0
qr_r0:  .byte 0
qr_c1:  .byte 0
qr_r1:  .byte 0
qr_y:   .byte 0
dr_c:   .byte 0
dr_r:   .byte 0
qr_t:   .byte 0
; the value of CCB (a formula cell "=result =formula" : its result ; an error in it : the error) -> VAL, cn_has
cc_cval:
        jsr cb_src
        ldy #0
        lda CCB
        cmp #'='
        bne :+
        iny
        lda CCB+1
        cmp #'?'
        beq @e
        cmp #'#'
        beq @e
:       lda #1
        bne cn_read
@e:     jmp ce_fail
; a number in CFB at fb_p -> VAL, fb_p past it
ce_num: jsr cf_src
        ldy fb_p
        lda #0
        jsr cn_read
        sty fb_p
        rts
; the number at Y of cn_g's text -> VAL, Y past it, cn_has digits (none : 0) ; spaces, -, digits, the thousands apart
; with spaces (A = 1, a cell : with points or commas too), , or . and 4 decimals
cn_read:
        sta cn_cl
        jsr v_zero
        sta cn_neg
        sta cn_dd
        sta cn_has
        sta cn_th
@sp:    jsr cn_g
        iny
        cmp #' '
        beq @sp
        cmp #'-'
        bne :+
        inc cn_neg
        iny
:       dey
@dg:    jsr cn_g                        ; the whole part
        jsr isdig
        bcc @nd
        and #15
        jsr v_mad
        inc cn_has
        iny
        bne @dg
@nd:    tax                             ; a separator : of thousands when exactly 3 digits follow
        lda cn_has
        beq @fr
        cmp #4
        bcc :+
        lda cn_th
        beq @fr
:       cpx #' '
        beq @t3
        lda cn_cl
        beq @fr
        cpx #'.'
        beq @pt
        cpx #','
        bne @fr
        jsr cn_3                        ; "1,250,000" : a comma, or a point, after them too
        bcs @fr
        cmp #','
        beq @th
        cmp #'.'
        beq @th
        lda cn_th
        cmp #','
        beq @th
        bne @fr
@pt:    lda cn_has
        cmp #1
        bne @t3
        lda VAL                         ; ("0.125" : decimals)
        beq @fr
@t3:    jsr cn_3
        bcs @fr
@th:    stx cn_th
        iny
        bne @dg
@fr:    cpx #','
        beq @f1
        cpx #'.'
        bne @sc
@f1:    iny
        jsr cn_g                        ; up to 4 decimals
        jsr isdig
        bcc @sc
        ldx cn_dd
        cpx #4
        bcs @f1
        and #15
        jsr v_mad
        inc cn_dd
        inc cn_has
        bne @f1
@sc:    lda cn_dd                       ; x 10000 in all
        cmp #4
        bcs @sg
        lda #0
        jsr v_mad
        inc cn_dd
        bne @sc
@sg:    lda cn_neg
        beq :+
        sty vm_y
        jsr v_neg
        ldy vm_y
:       rts
cn_g:   lda $FFFF,y
        rts
; exactly 3 digits after Y : C = 0, A = what follows (X, Y kept)
cn_3:   stx cn_t
        sty cn_i
        ldx #3
@l:     iny
        jsr cn_g
        jsr isdig
        bcc @no
        dex
        bne @l
        iny
        jsr cn_g
        jsr isdig                       ; (a fourth : C = 1)
        bcs @r
        bcc @r
@no:    sec
@r:     ldx cn_t
        ldy cn_i
        rts

; ---------------- values : VAL, the stack VS (12) ----------------
v_zero: lda #0
        ldx #VW-1
:       sta VAL,x
        dex
        bpl :-
        rts
; Z = 1 : the value at VAL + X is 0
v_tst:  ldy #VW
        lda #0
:       ora VAL,x
        inx
        dey
        bne :-
        tax
        rts
v_x2:   asl VAL
        ldx #1
        ldy #VW-1
:       rol VAL,x
        inx
        dey
        bne :-
        rts
; VAL = VAL * 10 + A
v_mad:  pha
        sty vm_y                        ; (Y : the reader's index)
        lda VAL+VW-1                    ; (more digits than a value holds : the error)
        cmp #$0C
        bcs v_big
        ldx #VW-1
:       lda VAL,x
        sta VT,x
        dex
        bpl :-
        jsr v_x2
        jsr v_x2
        jsr v_addt                      ; x 5
        jsr v_x2
        pla
        ldy vm_y
        ldx #0
        clc
        adc VAL
        sta VAL
:       bcc :+
        inx
        lda VAL,x
        adc #0
        sta VAL,x
        jmp :-
:       rts
v_big:  jmp ce_fail
v_addt: clc                             ; VAL = VAL + VT
        ldx #0
        ldy #VW
:       lda VAL,x
        adc VT,x
        sta VAL,x
        inx
        dey
        bne :-
        rts
v_neg:  sec
        ldx #0
        ldy #VW
:       lda #0
        sbc VAL,x
        sta VAL,x
        inx
        dey
        bne :-
        rts
vs_pushv:
        ldx vs_p
        cpx #12*VW
        bcs v_big
        ldy #0
:       lda VAL,y
        sta VS,x
        inx
        iny
        cpy #VW
        bne :-
        stx vs_p
        rts
; VAL = the top, popped
vs_pop: ldx vs_p
        ldy #VW-1
:       dex
        lda VS,x
        sta VAL,y
        dey
        bpl :-
        stx vs_p
        rts
vs_drop:
        lda vs_p
        sec
        sbc #VW
        sta vs_p
        rts
vs_neg: jsr vs_pop
        jsr v_neg
        jmp vs_pushv
; second = second + top ; popped
vs_add: jsr vs_pop
        jsr vs_drop
        tax
        ldy #VW
        lda #0
        sta vm_y
        clc
:       lda VS,x                        ; (the carry chain : no compare inside)
        sty cm_y
        ldy vm_y
        adc VAL,y
        sta VAL,y
        inc vm_y
        ldy cm_y
        inx
        dey
        bne :-
        bvc @j1
        jmp v_big
@j1:
        jmp vs_pushv
; second = second * top / 10000
vs_mul: jsr vs_pop                      ; b
        jsr v_abs
        ldx #VW-1
:       lda VAL,x
        sta MB,x
        dex
        bpl :-
        jsr vs_pop                      ; a
        jsr m_absa
        jsr m_mul                       ; P = a * b
        jsr m_d100
        jsr m_d100
        jmp m_res
m_d100: lda #100
; P = P / A (at most 127), the remainder in R and A
m_d8:   sta md_v
        lda #0
        ldx #2*VW-1
@b:     ldy #8
@i:     asl P,x
        rol
        cmp md_v
        bcc :+
        sbc md_v
        inc P,x
:       dey
        bne @i
        dex
        bpl @b
        sta R
        tax                             ; (Z = 1 : none)
        rts
; second = second * 10000 / top
vs_div: jsr vs_pop
        jsr v_abs
        ldx #VAL-VAL
        jsr v_tst
        beq v_big1
        ldx #VW-1
:       lda VAL,x                       ; (the divisor)
        sta MD,x
        lda #0
        sta MB,x
        dex
        bpl :-
        lda #<10000
        sta MB
        lda #>10000
        sta MB+1
        jsr vs_pop
        jsr m_absa
        jsr m_mul                       ; P = a * 10000
        jsr m_dv                        ; P / d
        jmp m_res
v_big1: jmp ce_fail
; |VAL| -> MA (the sign into m_sg)
m_absa: jsr m_abs
        ldx #VW-1
:       lda VAL,x
        sta MA,x
        dex
        bpl :-
        rts
m_abs:  lda VAL+VW-1
        bpl :+
        jsr v_neg
        lda m_sg
        eor #1
        sta m_sg
:       rts
v_abs:  lda #0
        sta m_sg
        jmp m_abs
; |VAL| -> P, the sign in m_sg
v_top:  jsr v_abs
v_top1: ldx #VW-1
:       lda VAL,x
        sta P,x
        lda #0
        sta P+VW,x
        dex
        bpl :-
        rts
; P (2 VW bytes) = MA * MB
m_mul:  ldx #2*VW-1
        lda #0
:       sta P,x
        sta MX,x
        dex
        bpl :-
        ldx #VW-1
:       lda MA,x
        sta MX,x
        dex
        bpl :-
@l:     ldx #MB-VAL                     ; (until MB is 0)
        jsr v_tst
        beq @x
        ldx #VW-1
        clc
:       ror MB,x
        dex
        bpl :-
        bcc @s
        clc
        ldx #0
        ldy #2*VW
:       lda P,x
        adc MX,x
        sta P,x
        inx
        dey
        bne :-
@s:     asl MX
        ldx #1
        ldy #2*VW-1
:       rol MX,x
        inx
        dey
        bne :-
        beq @l
@x:     rts
; P = P / MD, the remainder in R (VW + 1 bytes)
m_dv:   lda #0
        ldx #VW
:       sta R,x
        dex
        bpl :-
        lda #16*VW
        sta cm_y
@l:     asl P                           ; P << 1, into R (R follows P)
        ldx #1
        ldy #3*VW
:       rol P,x
        inx
        dey
        bne :-
        sec                             ; R >= MD : R -= MD, the bit
        ldx #0
        ldy #VW
:       lda R,x
        sbc MD,x
        sta RT,x
        inx
        dey
        bne :-
        lda R+VW
        sbc #0
        bcc @n
        sta R+VW
        ldx #VW-1
:       lda RT,x
        sta R,x
        dex
        bpl :-
        inc P
@n:     dec cm_y
        bne @l
        rts
; the result : the low bytes of P, the sign ; on VS
m_res:  ldx #P+VW-VAL                   ; (too large : the error)
        jsr v_tst
        beq @j3
        jmp v_big1
@j3:
        lda P+VW-1
        bpl @j2
        jmp v_big1
@j2:
        ldx #VW-1
:       lda P,x
        sta VAL,x
        dex
        bpl :-
        lda m_sg
        beq :+
        jsr v_neg
:       jmp vs_pushv

; ---------------- the result as text : RB ("-1234,50" ; an error : "?") ----------------
cc_fmt: lda cc_err
        bne @q
        lda vs_p
        cmp #VW
        beq @ok
@q:     lda #'?'
        beq @j1
        jmp fm_one
@j1:
@ok:    jsr vs_pop
        jsr v_abs
        lda #0
        sta rb_n
        jsr v_top1                      ; |VAL| + 0,005 (to 2 decimals)
        lda P
        clc
        adc #50
        sta P
        ldx #0
:       bcc :+
        inx
        lda P,x
        adc #0
        sta P,x
        jmp :-
:       jsr m_d100
        jsr m_d100                      ; P = the whole part, R = the hundredths
        sta fm_h
        lda #0                          ; the whole part's digits, backwards
        sta fm_n
@d:     lda #10
        jsr m_d8
        ora #'0'
        ldy fm_n
        sta NUMB,y
        inc fm_n
        ldx #P-VAL
        jsr v_tst
        bne @d
        ldy fm_n
        lda m_sg
        beq @w
        cpy #1                          ; ("-0" : 0)
        bne :+
        lda NUMB
        eor #'0'
        ora fm_h
        beq @w
:       lda #'-'
        jsr fm_c
@w:     dey
        lda NUMB,y
        jsr fm_c
        tya
        beq @fr
        jmp @w
@fr:    lda fm_h                        ; the hundredths : two digits (none : whole)
        beq @x
        pha
        lda #','
        jsr fm_c
        pla
        ldy #'0'-1
:       iny
        sec
        sbc #10
        bcs :-
        adc #10+'0'
        pha
        tya
        jsr fm_c
        pla
        jsr fm_c
@x:     rts
fm_c:   ldx rb_n
        sta RB,x
        inc rb_n
        rts
fm_one: sta RB
        lda #1
        sta rb_n
        sta cc_err                      ; (not a number : cc_fit leaves it)
        rts
; the result too wide for its column : "#"
cc_fit: lda cc_err
        bne @x
        jsr @ms
        bcc @x
        lda #'#'
        jmp fm_one
@x:     rts
@ms:    ldx cc_t0                       ; C = 1 : "=" RB wider than the column (4 w - 6)
        lda cc_c
        clc
        adc #2
        adc LSL,x
        sta r0
        lda LSH,x
        adc #0
        sta r0+1
        jsr tget
        sec
        sbc #$20
        cmp #64
        bcc :+
        clc
        rts
:       asl
        asl
        sbc #4                          ; (C = 0 : - 5, less than the sum + 1)
        sta fi_w
        ldx cb_pre                      ; (a marker before it : bold, perhaps)
        beq :+
        ldx #1
:       lda #'='
        jsr cwidth
        sta fi_s
        ldy #0
@c:     sty fi_i
        lda RB,y
        jsr cwidth
        clc
        adc fi_s
        sta fi_s
        bcs @ov
        ldy fi_i
        iny
        cpy rb_n
        bne @c
        lda fi_s
        cmp fi_w
@ov:    rts

; "=" RB " =" put before CFB (NB2 + nb2_s : the cell's new text) ; C = 1 if it is not CCB
cc_new: lda #CFO-3
        sec
        sbc rb_n
        sta nb2_s
        tax
        lda #'='
        sta NB2,x
        sta CFB-1
        lda #' '
        sta CFB-2
        ldy #0
:       inx
        lda RB,y
        sta NB2,x
        iny
        cpy rb_n
        bne :-
        lda fb_n
        clc
        adc #CFO
        sec
        sbc nb2_s
        sta nb2_n
        cmp cb_n                        ; the same as before : nothing
        bne @y
        ldx nb2_s
        ldy #0
:       lda NB2,x
        cmp CCB,y
        bne @y
        inx
        iny
        cpy nb2_n
        bne :-
        clc
        rts
@y:     sec
        rts

; the cell (cc_r, cc_c) gets NB2 : its pieces in the row's lines emptied (the last first), the first piece = NB2 ;
; then the row rewrapped (the cursor in it)
cc_put: lda #2                          ; (one undo block)
        sta jr_blk
        lda cc_r
        ldx cc_c
        jsr cc_cell                     ; (cc_l0 : the row's first content line)
        ldx cc_l0                       ; the row's last content line
@e:     inx
        cpx nlines
        bcs :+
        jsr tb_isc
        beq @e
:       dex
        stx cc_ll
@l:     stx cc_x
        jsr cc_piece
        mvw rp_a, cc_ps
        mvw rp_b, cc_pe
        lda #0
        sta rp_n
        ldx cc_x
        cpx cc_l0
        bne @r
        lda rp_a                        ; the first line : the new text (after the cell's leading style markers)
        clc
        adc cb_pre
        sta rp_a
        bcc :+
        inc rp_a+1
:       lda nb2_n
        sta rp_n
        lda #<NB2
        clc
        adc nb2_s
        sta rp_src
        lda #>NB2
        adc #0
        sta rp_src+1
@r:     jsr replace
        ldx cc_x
        cpx cc_l0
        beq @f
        dex
        jmp @l
@f:     lda #0
        sta jr_blk
        mvw cursor, cc_ps
        lda #0
        sta tb_ins
        ocall OV_FIX, tbl_fix
        rts

cc_pass: .byte 0
cc_fwd: .byte 0
cc_chg: .byte 0
cc_t0:  .byte 0
cc_t1:  .byte 0
cc_nc:  .byte 0
cc_nr:  .byte 0
cc_r:   .byte 0
cc_c:   .byte 0
cc_wr:  .byte 0
cc_wc:  .byte 0
cc_rr:  .byte 0
cc_x:   .byte 0
cc_l0:  .byte 0
cc_ll:  .byte 0
cc_ps:  .word 0
cc_pe:  .word 0
cc_err: .byte 0
cc_sp:  .byte 0
ce_op:  .byte 0
cn_c:   .byte 0
vm_y:   .byte 0
cv_r:   .byte 0
cn_r:   .byte 0
cn_t:   .byte 0
cn_neg: .byte 0
cn_dd:  .byte 0
cn_i:   .byte 0
cs_c0:  .byte 0
cs_r0:  .byte 0
cs_c1:  .byte 0
cs_r1:  .byte 0
cs_c:   .byte 0
cs_r:   .byte 0
fb_p:   .byte 0
fb_n:   .byte 0
cb_n:   .byte 0
cb_pre: .byte 0
cf_end: .byte 0
rb_n:   .byte 0
nb2_n:  .byte 0
nb2_s:  .byte 0
vs_p:   .byte 0
m_sg:   .byte 0
fm_h:   .byte 0
fm_n:   .byte 0
cm_y:    .byte 0
ag_op:  .byte 0
ag_n:   .word 0
cn_has: .byte 0
cn_th:  .byte 0
cn_cl:  .byte 0
md_v:   .byte 0
ag_e:   .byte 0
wd_s:   .byte 0
wd_c:   .res 4
fi_w:   .byte 0
fi_s:   .byte 0
fi_i:   .byte 0
VAL:    .res VW
VT:     .res VW
MA:     .res VW
MB:     .res VW
MD:     .res VW
MX:     .res 2*VW
P:      .res 2*VW
R:      .res VW+1                       ; (after P : m_dv shifts both)
RT:     .res VW
VP:     .res VW
VS:     .res 12*VW
NB2:    .res CFO
CFB:     .res CBN+1                     ; (after NB2)
        .segment "CODE"
