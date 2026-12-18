; ======================================================================================
; 26f-U tables : Table > Recalculate (OV_CALC). A cell "=formula=result" : the formula is worked out again and its
; result written after the second '=' (2 decimals, a comma). Numbers : 2 decimals fixed point (x 100, 32 bits).
; Formula : + - * / ( ) unary -, numbers, cell names A1 (column A..J, row 1..), SUM(A1:B3). An error : "?".
; The cells row by row, left to right (a formula sees the new results above and left of it).
; ======================================================================================
        .segment "OV_CALC"
CBN     = 120
calc_cmd:
        jsr cc_bounds
        bcc cc_run
        rts
; the table cc_t0 .. cc_t1 : every formula cell worked out again (the pointer a little calculator meanwhile)
cc_run: lda g_pon                       ; (shown before : again after)
        sta cc_pw
        jsr ptr_hide
        lda #<busy_k
        ldx #>busy_k
        ldy #<busy_r
        jsr cc_ptr
        jsr ptr_show2                   ; (the calculator : even when a key hid the pointer)
        jsr cc_run1
        jsr ptr_hide
        lda #<ptr_k
        ldx #>ptr_k
        ldy #<ptr_r
        jsr cc_ptr
        lda cc_pw
        beq :+
        jmp ptr_show2
:       rts
cc_ptr: sei                             ; the pointer's tables : A / X the outline, Y (+ X) the fill (four bytes at once)
        sta pk_op+1
        stx pk_op+2
        sty pr_op+1
        stx pr_op+2
        cli
        rts
cc_pw:  .byte 0
cc_run1:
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
        jsr cc_new                      ; NB2 : "=formula=result" ; changed : written, the row rewrapped
        bcc @nc
        jsr cc_put
        jsr cc_bounds                   ; (the table's lines moved)
        bcc @nc
        jmp @end
@nc:    inc cc_c
        jmp @col
@nr:    inc cc_r
        jmp @row
@end:   lda cc_auto                     ; (automatic : the caller puts the cursor back)
        bne :+
        jmp cursor_moved
:       rts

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
@new:   lda cb_n                        ; "=formula result" (a Word field read back) : the formula up to its last
        sta cf_end                      ; space when only a number follows it
        ldx cb_n
@b:     dex
        beq @nn
        lda CCB,x
        cmp #' '
        beq @sp
        cmp #'?'
        beq @b
        cmp #','
        beq @b
        cmp #'.'
        beq @b
        cmp #'-'
        beq @b
        cmp #'0'
        bcc @nn
        cmp #'9'+1
        bcc @b
        bcs @nn
@sp:    lda CCB-1,x                     ; (two spaces before it : the writer's mark)
        cmp #' '
        bne @nn
        inx                             ; (a number after them ?)
        cpx cb_n
        bcs @nn
        dex
        dex
        stx cf_end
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
        jsr ce_sk
        cmp #')'
        beq :+
        jmp ce_fail
:       inc fb_p
        rts
@np:    cmp #'0'
        bcc @nd
        cmp #'9'+1
        bcs @nd
        jsr ce_num                      ; a number from CFB at fb_p
        jmp vs_pushv
@nd:    ora #$20                        ; a letter : SUM( or a cell name
        cmp #'s'
        bne @ref
        lda CFB+1,y
        ora #$20
        cmp #'u'
        bne @ref
        lda CFB+2,y
        ora #$20
        cmp #'m'
        bne @ref
        lda CFB+3,y
        cmp #'('
        bne @ref
        tya
        clc
        adc #4
        sta fb_p
        jsr ce_name                     ; from
        stx cs_c0
        sta cs_r0
        jsr ce_sk
        cmp #':'
        beq :+
        jmp ce_fail
:       inc fb_p
        jsr ce_name                     ; to
        stx cs_c1
        sta cs_r1
        jsr ce_sk
        cmp #')'
        beq :+
        jmp ce_fail
:       inc fb_p
        jmp ce_sum
@ref:   jsr ce_name
        jsr ce_cellv
        jmp vs_pushv
; a cell name at fb_p -> X column, A row (1..) ; not one : the error
ce_name:
        jsr ce_sk
        ora #$20
        sec
        sbc #'a'
        cmp #10
        bcc :+
        jmp ce_fail
:       sta cn_c
        iny
        lda #0
        sta cn_r
@d:     lda CFB,y
        cmp #'0'
        bcc @e
        cmp #'9'+1
        bcs @e
        and #15
        sta cn_t
        lda cn_r                        ; r = r * 10 + d
        asl
        asl
        clc
        adc cn_r
        asl
        clc
        adc cn_t
        sta cn_r
        iny
        bne @d
@e:     sty fb_p
        lda cn_r
        bne :+
        jmp ce_fail
:       ldx cn_c
        rts
; the value of cell (row A, column X) -> VAL (its text : a number, or a formula's result)
ce_cellv:
        sta cv_r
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
        jsr ce_circ                     ; (a formula cell referring back to the one being worked out : the error)
        jmp cc_cval
@z:     jmp v_zero
; CCB : a formula cell ; its formula's names and ranges holding the cell being worked out (cc_r, cc_c) : the error
ce_circ:
        lda cb_n
        beq @x
        lda CCB
        cmp #'='
        bne @x
        ldx #1                          ; its formula : after " =" (or after its '=')
@s:     cpx cb_n
        bcs @n1
        lda CCB-1,x
        cmp #' '
        bne :+
        lda CCB,x
        cmp #'='
        beq @f
:       inx
        bne @s
@n1:    ldx #0
@f:     inx
@l:     cpx cb_n                        ; the names : a letter, digits ; "name:name" a range
        bcs @x
        jsr cr_name
        bcc @l
        lda CCB,x
        cmp #':'
        bne @one
        lda qr_c
        sta qr_c0
        lda qr_r
        sta qr_r0
        inx
        jsr cr_name
        bcc @l
        lda cc_c                        ; c0 <= c <= c1 and r0 <= r <= r1
        cmp qr_c0
        bcc @l
        lda qr_c
        cmp cc_c
        bcc @l
        lda cc_r
        cmp qr_r0
        bcc @l
        lda qr_r
        cmp cc_r
        bcc @l
        jmp ce_fail
@one:   lda qr_c
        cmp cc_c
        bne @l
        lda qr_r
        cmp cc_r
        bne @l
        jmp ce_fail
@x:     rts
; a name at CCB, X (a letter, digits) -> qr_c, qr_r, X past it, C = 1 ; else X + 1, C = 0
cr_name:
        lda CCB,x
        inx
        ora #$20
        sec
        sbc #'a'
        cmp #10
        bcs @no
        sta qr_c
        lda #0
        sta qr_r
        cpx cb_n
        bcs @no
        lda CCB,x
        cmp #'0'
        bcc @no
        cmp #'9'+1
        bcs @no
@d:     cpx cb_n
        bcs @y
        lda CCB,x
        cmp #'0'
        bcc @y
        cmp #'9'+1
        bcs @y
        and #15
        sta qr_t
        lda qr_r
        asl
        asl
        clc
        adc qr_r
        asl
        clc
        adc qr_t
        sta qr_r
        inx
        bne @d
@y:     sec
        rts
@no:    clc
        rts
qr_c:   .byte 0
qr_r:   .byte 0
qr_c0:  .byte 0
qr_r0:  .byte 0
qr_t:   .byte 0
; SUM : the cells cs_c0..cs_c1 x cs_r0..cs_r1 on VS
ce_sum: jsr v_zero
        jsr vs_pushv
        lda cs_r0
        sta cs_r
@r:     lda cs_c0
        sta cs_c
@c:     lda cs_r
        ldx cs_c
        jsr ce_cellv
        jsr vs_pushv
        jsr vs_add
        lda cs_c
        cmp cs_c1
        bcs :+
        inc cs_c
        bne @c
:       lda cs_r
        cmp cs_r1
        bcs :+
        inc cs_r
        bne @r
:       rts

; the value of CCB (a formula cell "=result =formula" : its result) -> VAL
cc_cval:
        ldx #0
        lda cb_n
        beq @p
        lda CCB
        cmp #'='
        bne @p
        inx
@p:     txa                             ; the number in CCB from X : through CFB's reader
        tay
        ldx #0
@cp:    cpy cb_n
        bcs @c9
        lda CCB,y
        sta NUMB,x
        iny
        inx
        cpx #20
        bcc @cp
@c9:    lda #0
        sta NUMB,x
        lda #<NUMB
        sta cn_src
        lda #>NUMB
        sta cn_src+1
        lda #0
        sta cn_i
        jmp cn_read
; a number in CFB at fb_p -> VAL, fb_p past it
ce_num: lda #<CFB
        sta cn_src
        lda #>CFB
        sta cn_src+1
        lda fb_p
        sta cn_i
        jsr cn_read
        lda cn_i
        sta fb_p
        rts
; the number at cn_src + cn_i (spaces, -, digits, , or . and 2 decimals) -> VAL ; not a number : 0
cn_read:
        jsr v_zero
        lda #0
        sta cn_neg
        sta cn_dd
        lda cn_src
        sta cn_g+1
        lda cn_src+1
        sta cn_g+2
        ldy cn_i
@sp:    jsr cn_g
        cmp #' '
        bne :+
        iny
        bne @sp
:       cmp #'-'
        bne @dg
        inc cn_neg
        iny
@dg:    jsr cn_g                        ; the whole part
        cmp #'0'
        bcc @fr
        cmp #'9'+1
        bcs @fr
        and #15
        jsr v_mad                       ; VAL = VAL * 10 + A
        iny
        bne @dg
@fr:    cmp #','
        beq @f1
        cmp #'.'
        bne @sc
@f1:    iny                             ; up to 2 decimals
@f2:    jsr cn_g
        cmp #'0'
        bcc @sc
        cmp #'9'+1
        bcs @sc
        ldx cn_dd
        cpx #2
        bcs @f3
        and #15
        jsr v_mad
        inc cn_dd
@f3:    iny
        bne @f2
@sc:    sty cn_i
@s1:    lda cn_dd                       ; x 100 in all
        cmp #2
        bcs @sg
        lda #0
        jsr v_mad
        inc cn_dd
        bne @s1
@sg:    lda cn_neg
        beq :+
        jmp v_neg
:       rts
cn_g:   lda $FFFF,y
        rts

; ---------------- 32-bit values : VAL, the stack VS (16 x 4) ----------------
v_zero: lda #0
        sta VAL
        sta VAL+1
        sta VAL+2
        sta VAL+3
        rts
; VAL = VAL * 10 + A
v_mad:  pha
        sty vm_y                        ; (Y : the reader's index)
        ldx #3
:       lda VAL,x
        sta VT,x
        dex
        bpl :-
        asl VAL                         ; x 2
        rol VAL+1
        rol VAL+2
        rol VAL+3
        asl VAL                         ; x 4
        rol VAL+1
        rol VAL+2
        rol VAL+3
        clc                             ; x 5
        ldx #0
        ldy #4
:       lda VAL,x
        adc VT,x
        sta VAL,x
        inx
        dey
        bne :-
        asl VAL                         ; x 10
        rol VAL+1
        rol VAL+2
        rol VAL+3
        pla
        ldy vm_y
        clc
        adc VAL
        sta VAL
        bcc :+
        inc VAL+1
        bne :+
        inc VAL+2
        bne :+
        inc VAL+3
:       rts
v_neg:  sec
        ldx #0
        ldy #4
:       lda #0
        sbc VAL,x
        sta VAL,x
        inx
        dey
        bne :-
        rts
vs_pushv:
        ldx vs_p
        cpx #64
        bcc :+
        jmp ce_fail
:       ldy #0
:       lda VAL,y
        sta VS,x
        inx
        iny
        cpy #4
        bne :-
        stx vs_p
        rts
; VAL = the top, popped
vs_pop: ldx vs_p
        ldy #3
:       dex
        lda VS,x
        sta VAL,y
        dey
        bpl :-
        stx vs_p
        rts
vs_neg: jsr vs_pop
        jsr v_neg
        jmp vs_pushv
; second = second + top ; popped
vs_add: jsr vs_pop                      ; (the carry chain : no compare inside)
        ldx vs_p
        clc
        lda VS-4,x
        adc VAL
        sta VS-4,x
        lda VS-3,x
        adc VAL+1
        sta VS-3,x
        lda VS-2,x
        adc VAL+2
        sta VS-2,x
        lda VS-1,x
        adc VAL+3
        sta VS-1,x
        rts
; second = second * top / 100
vs_mul: jsr vs_pop                      ; b
        jsr m_absb
        jsr vs_pop                      ; a
        jsr m_absa
        jsr m_mul                       ; P = a * b
        lda #100
        jsr m_d8                        ; P / 100
        jmp m_res
; second = second * 100 / top
vs_div: jsr vs_pop
        lda VAL
        ora VAL+1
        ora VAL+2
        ora VAL+3
        bne :+
        jmp ce_fail
:       jsr m_absb
        ldx #3
:       lda MB,x                        ; (the divisor)
        sta MD,x
        dex
        bpl :-
        lda #100
        sta MB
        lda #0
        sta MB+1
        sta MB+2
        sta MB+3
        jsr vs_pop
        jsr m_absa
        jsr m_mul                       ; P = a * 100
        jsr m_d32                       ; P / d
        jmp m_res
; |VAL| -> MB (the sign kept in m_sg) ; |VAL| -> MA
m_absb: lda #0
        sta m_sg
        jsr m_abs
        ldx #3
:       lda VAL,x
        sta MB,x
        dex
        bpl :-
        rts
m_absa: jsr m_abs
        ldx #3
:       lda VAL,x
        sta MA,x
        dex
        bpl :-
        rts
m_abs:  lda VAL+3
        bpl :+
        jsr v_neg
        lda m_sg
        eor #1
        sta m_sg
:       rts
; P (64) = MA * MB
m_mul:  ldx #7
        lda #0
:       sta P,x
        sta MX,x
        dex
        bpl :-
        ldx #3
:       lda MA,x
        sta MX,x
        dex
        bpl :-
        ldy #32
@l:     lsr MB+3
        ror MB+2
        ror MB+1
        ror MB
        bcc @s
        sty cm_y
        clc
        ldx #0
        ldy #8
:       lda P,x
        adc MX,x
        sta P,x
        inx
        dey
        bne :-
        ldy cm_y
@s:     sty cm_y
        asl MX
        ldx #1
        ldy #7
:       rol MX,x
        inx
        dey
        bne :-
        ldy cm_y
        dey
        bne @l
        rts
; P = P / A (8 bits), the remainder in m_r
m_d8:   sta MD
        lda #0
        sta MD+1
        sta MD+2
        sta MD+3
; P = P / MD (32 bits), the remainder in R (5 bytes)
m_d32:  lda #0
        ldx #4
:       sta R,x
        dex
        bpl :-
        ldy #64
@l:     sty cm_y
        asl P                           ; P << 1, into R (the carry chain : no compare inside)
        ldx #1
        ldy #7
:       rol P,x
        inx
        dey
        bne :-
        ldx #0
        ldy #5
:       rol R,x
        inx
        dey
        bne :-
        sec                             ; R >= MD : R -= MD, the bit
        ldx #0
        ldy #4
:       lda R,x
        sbc MD,x
        sta RT,x
        inx
        dey
        bne :-
        ldy cm_y
        lda R+4
        sbc #0
        bcc @n
        sta R+4
        ldx #3
:       lda RT,x
        sta R,x
        dex
        bpl :-
        inc P
@n:     dey
        bne @l
        rts
; the result : the low 32 bits of P, the sign ; on VS
m_res:  lda P+4                         ; (too large : the error)
        ora P+5
        ora P+6
        ora P+7
        bne @e
        lda P+3
        bmi @e
        ldx #3
:       lda P,x
        sta VAL,x
        dex
        bpl :-
        lda m_sg
        beq :+
        jsr v_neg
:       jmp vs_pushv
@e:     jmp ce_fail

; ---------------- the result as text : RB ("-1234,50" ; an error : "?") ----------------
cc_fmt: ldy #0
        lda cc_err
        bne @q
        lda vs_p
        cmp #4
        beq :+
@q:     lda #'?'
        sta RB
        lda #1
        sta rb_n
        rts
:       jsr vs_pop
        lda #0
        sta m_sg
        jsr m_abs
        ldx #3
:       lda VAL,x
        sta P,x
        lda #0
        sta P+4,x
        dex
        bpl :-
        lda #100
        jsr m_d8                        ; P = the whole part, R = the hundredths
        lda R
        sta fm_h
        lda #0                          ; the whole part's digits, backwards (m_d8 takes Y)
        sta fm_n
@d:     lda #10
        jsr m_d8
        lda R
        ora #'0'
        ldy fm_n
        sta NUMB,y
        inc fm_n
        lda P
        ora P+1
        ora P+2
        ora P+3
        bne @d
        ldy fm_n
        ldx #0
        lda m_sg
        beq @w
        lda #'-'
        sta RB
        inx
@w:     dey
        lda NUMB,y
        sta RB,x
        inx
        cpy #0
        bne @w
        lda #','
        sta RB,x
        inx
        lda fm_h                        ; the hundredths : two digits
        ldy #'0'-1
:       iny
        sec
        sbc #10
        bcs :-
        adc #10+'0'
        pha
        tya
        sta RB,x
        inx
        pla
        sta RB,x
        inx
        stx rb_n
        rts

; NB2 : "=" RB " =" CFB (the result on the first line, the formula under it) ; C = 1 if it is not CCB
cc_new: ldx #0
        lda #'='
        sta NB2
        inx
        ldy #0
:       cpy rb_n
        bcs :+
        lda RB,y
        sta NB2,x
        inx
        iny
        bne :-
:       lda #' '
        sta NB2,x
        inx
        lda #'='
        sta NB2,x
        inx
        ldy #0
:       cpy fb_n
        bcs :+
        lda CFB,y
        sta NB2,x
        inx
        iny
        bne :-
:       stx nb2_n
        cpx cb_n                        ; the same as before : nothing
        bne @y
        dex
:       lda NB2,x
        cmp CCB,x
        bne @y
        dex
        bpl :-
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
        ldw rp_src, NB2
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

; (ui_refresh, the view moved and stopped) the tables in the view not seen there before : worked out once (only those
; with a formula ; the cursor kept) ; the ones out of the view forgotten
calc_auto:
        jsr has_selection
        bcc :+
        rts
:       ld24 win_base                   ; the cursor's global place (a24 ; the V24 page is full : copied by hand)
        lda cursor
        ldy cursor+1
        jsr add24w
        ldx #2
:       lda a24,x
        sta ca_gc,x
        dex
        bpl :-
        lda #0
        sta ca_nn
        sta ca_ch
        lda #1
        sta cc_auto
        jsr tb_curt                     ; the cursor's line (not in a table : nothing to do)
        beq :+
        jmp @done
:       mvw r0, cursor
        jsr line_of
        stx ca_cl
        mvw r0, vp                      ; the view's lines
        jsr div10
        sta ca_x
        mvw r0, vp
        lda r0
        clc
        adc #<(RR-1)
        sta r0
        lda r0+1
        adc #>(RR-1)
        sta r0+1
        jsr div10
        sta ca_v1
@l:     ldx ca_x
        cpx ca_v1
        beq :+
        bcs @dj
:       cpx nlines
        bcc :+
@dj:    jmp @done
:       jsr cc_tl
        beq @tb
        inc ca_x
        jmp @l
@tb:    jsr cc_bx                       ; the table : its lines, its global start
        lda cc_t0                       ; (26f-U : only the cursor's table)
        cmp ca_cl
        beq :+
        bcs @skip
:       lda cc_t1
        cmp ca_cl
        bcs :+
@skip:  ldx cc_t1
        inx
        stx ca_x
        jmp @l
:
        ldx cc_t0
        ld24 win_base
        ldx cc_t0
        lda LSL,x
        ldy LSH,x
        jsr add24w
        ldx #2
:       lda a24,x
        sta ca_g,x
        dex
        bpl :-
        ldx #0                          ; seen before ?
@s:     cpx ca_n
        bcs @new
        lda ca_l,x
        cmp ca_g
        bne :+
        lda ca_l+1,x
        cmp ca_g+1
        bne :+
        lda ca_l+2,x
        cmp ca_g+2
        beq @keep
:       inx
        inx
        inx
        bne @s
@new:   jsr ca_hasf                     ; a formula in it : worked out
        bcc @keep
        mvw ca_dl, doclen
        lda cc_t1                       ; (its end : the cursor after it moves with it)
        tax
        inx
        cpx nlines
        bcc :+
        dex
:       stx ca_x
        jsr cc_run
        jsr ca_fixc
@keep:  ldx ca_nn                       ; into the new list (4 at most)
        cpx #12
        bcs :+
        lda ca_g
        sta ca_m,x
        lda ca_g+1
        sta ca_m+1,x
        lda ca_g+2
        sta ca_m+2,x
        inx
        inx
        inx
        stx ca_nn
:       ldx cc_t1
        inx
        stx ca_x
        jmp @l
@done:  ldx #11                         ; the new list
:       lda ca_m,x
        sta ca_l,x
        dex
        bpl :-
        lda ca_nn
        sta ca_n
ca_rest:
        lda #0                          ; the cursor back where it was (cc_put moves it into the cells it writes : a
        sta cc_auto                     ; result of the same length too)
        ldx #2
:       lda ca_gc,x
        sta a24,x
        dex
        bpl :-
        sb24 win_base
        lda a24+2
        bne @x
        lda a24
        cmp doclen
        lda a24+1
        sbc doclen+1
        bcc :+
        mvw a24, doclen
:       mvw cursor, a24
        uidirty UI_STAT
@x:     rts
; (an opened document, a print) every table in the window with a formula worked out, the cursor kept
calc_all:
        lda #0
        sta ca_ax
@l:     ldx ca_ax
        cpx nlines
        bcs @x
        jsr cc_tl
        beq @t
        inc ca_ax
        jmp @l
@t:     jsr cc_bx
        jsr ca_hasf
        bcc @nx
        lda ca_ax
        jsr calc_at
        ldx ca_ax                       ; (its lines again : the results moved them)
        jsr cc_bx
@nx:    ldx cc_t1
        inx
        stx ca_ax
        jmp @l
@x:     rts
ca_ax:  .byte 0
; (tbl_rowin : the cursor left a formula cell, or a changed one) the table at line A worked out, the cursor kept
calc_at:
        pha
        ld24 win_base                   ; the cursor's global place
        lda cursor
        ldy cursor+1
        jsr add24w
        ldx #2
:       lda a24,x
        sta ca_gc,x
        dex
        bpl :-
        lda #0
        sta ca_ch
        lda #1
        sta cc_auto
        pla
        tax
        jsr cc_bx
        bcs @o
        ld24 win_base                   ; its start (ca_fixc)
        ldx cc_t0
        lda LSL,x
        ldy LSH,x
        jsr add24w
        ldx #2
:       lda a24,x
        sta ca_g,x
        dex
        bpl :-
        mvw ca_dl, doclen
        jsr cc_run
        jsr ca_fixc
@o:     jmp ca_rest
; C = 1 : the table cc_t0 .. cc_t1 has a cell starting with '=' (past style markers)
ca_hasf:
        ldx cc_t0
@ln:    stx ca_y
        jsr tb_isc
        bne @nx
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
@b:     jsr tget
        incw r0
        cmp #13
        beq @nx
        cmp #TB_CELL
        bne @b
@m:     jsr tget                        ; the cell's first character
        cmp #'='
        beq @y
        cmp #$21                        ; (markers and spaces before it)
        bcc :+
        cmp #$C0
        bcc @b
:       cmp #13
        beq @nx
        cmp #TB_CELL
        beq @b
        incw r0
        jmp @m
@nx:    ldx ca_y
        inx
        cpx cc_t1
        beq @ln
        bcc @ln
        clc
        rts
@y:     sec
        rts
; after a table worked out : the cursor's global place moves with the text when after the table
ca_fixc:
        lda doclen
        cmp ca_dl
        bne :+
        lda doclen+1
        cmp ca_dl+1
        beq @x
:       inc ca_ch
        lda ca_gc                       ; after the table's start : + doclen - before
        cmp ca_g
        lda ca_gc+1
        sbc ca_g+1
        lda ca_gc+2
        sbc ca_g+2
        bcc @x
        ldx #2
:       lda ca_gc,x
        sta a24,x
        dex
        bpl :-
        lda doclen
        ldy doclen+1
        jsr add24w
        lda ca_dl
        ldy ca_dl+1
        jsr sub24w
        ldx #2
:       lda a24,x
        sta ca_gc,x
        dex
        bpl :-
@x:     rts
ca_gc:  .res 3
ca_g:   .res 3
ca_n:   .byte 0
ca_cl:  .byte 0
ca_nn:  .byte 0
ca_x:   .byte 0
ca_y:   .byte 0
ca_v1:  .byte 0
ca_ch:  .byte 0
ca_dl:  .word 0
ca_l:   .res 12
ca_m:   .res 12
cc_auto: .byte 0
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
cn_src: .word 0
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
vs_p:   .byte 0
m_sg:   .byte 0
fm_h:   .byte 0
fm_n:   .byte 0
cm_y:    .byte 0
VAL:    .res 4
VT:     .res 4
MA:     .res 4
MB:     .res 4
MD:     .res 4
MX:     .res 8
P:      .res 8
R:      .res 5
RT:     .res 4
RB:     .res 16
NUMB:   .res 24
VS:     .res 64
CCB:     .res CBN+1
CFB:     .res CBN+1
NB2:    .res 2*CBN+20
        .segment "CODE"
