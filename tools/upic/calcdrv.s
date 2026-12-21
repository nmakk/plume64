; ======================================================================================
; 26f-U tables : when the formulas are worked out (OV_FILE) : the table the cursor is in came into the view, a formula
; cell or a changed one was left, a document was opened or is printed. The work itself : calc.s (OV_CALC, calc_tab).
; ======================================================================================
        .segment "OV_FILE"
; Table > Recalculate : the cursor's table
calc_cmd:
        mvw r0, cursor
        jsr line_of
        jsr ca_bx
        beq :+
        rts
:       jsr ca_run
        jmp cursor_moved
; the table ca_t0 .. ca_t1 worked out (the pointer a little calculator meanwhile)
ca_run: jsr cc_on
        lda ca_t0
        ocall OV_CALC, calc_tab
cc_off: jsr ptr_hide
        lda #0                          ; (the arrow)
        jsr cc_ptr
        lda cc_pw
        beq :+
        jmp ptr_show2
:       rts
cc_on:  lda g_pon                       ; (shown before : again after)
        sta cc_pw
        jsr ptr_hide
        lda #12                         ; (the little calculator : 8 wide, its right halves 0)
        jsr cc_ptr
        jmp ptr_show2                   ; (the calculator : even when a key hid the pointer)
cc_ptr: sei                             ; the pointer's four loads in ptr_ld (26f-U) : A = 0 the arrow, 12 the calculator
        sta cpm_k
        ldx #11
@c:     txa
        clc
        adc cpm_k
        tay
        lda cp_t,y
        ldy cp_o,x
        sta ptr_ld,y
        dex
        bpl @c
        cli
        rts
cpm_k:   .byte 0
cp_o:   .byte 0, 1, 2, 6, 7, 8, 12, 13, 14, 18, 19, 20                 ; (ptr_ld : lda abs,x / sta abs, four times)
cp_t:   .byte $BD, <ptr_k, >ptr_k, $BD, <ptr_k2, >ptr_k2, $BD, <ptr_r, >ptr_r, $BD, <ptr_r2, >ptr_r2
        .byte $BD, <busy_k, >busy_k, $A9, 0, $EA, $BD, <busy_r, >busy_r, $A9, 0, $EA      ; (lda #0 / nop : no right half)
cc_pw:  .byte 0
; Z = 1 : line X is a table line (X kept)
ca_tl:  jsr tb_isc
        beq :+
        jsr tb_isb
:       rts
; the table around line X : ca_t0 .. ca_t1 ; Z = 0 : not in a table
ca_bx:  jsr ca_tl
        bne @x
@u:     dex
        cpx #$FF
        beq :+
        jsr ca_tl
        beq @u
:       inx
        stx ca_t0
@d:     inx
        cpx nlines
        bcs :+
        jsr ca_tl
        beq @d
:       dex
        stx ca_t1
        lda #0
@x:     rts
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
:       jsr ca_tl
        beq @tb
        inc ca_x
        jmp @l
@tb:    jsr ca_bx                       ; the table : its lines, its global start
        lda ca_t0                       ; (26f-U : only the cursor's table)
        cmp ca_cl
        beq :+
        bcs @skip
:       lda ca_t1
        cmp ca_cl
        bcs :+
@skip:  ldx ca_t1
        inx
        stx ca_x
        jmp @l
:
        ldx ca_t0
        ld24 win_base
        ldx ca_t0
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
        jsr ca_run
        jsr ca_fixc
        ldx ca_t0                       ; (its lines again : the results moved them)
        jsr ca_bx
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
:       ldx ca_t1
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
                                         ; the cursor back where it was (cc_put moves it into the cells it writes : a
                                        ; result of the same length too)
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
        jsr ca_tl
        beq @t
        inc ca_ax
        jmp @l
@t:     jsr ca_bx
        jsr ca_hasf
        bcc @nx
        lda ca_ax
        jsr calc_at
        ldx ca_ax                       ; (its lines again : the results moved them)
        jsr ca_bx
@nx:    ldx ca_t1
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
        pla
        tax
        jsr ca_bx
        bne @o
        ld24 win_base                   ; its start (ca_fixc)
        ldx ca_t0
        lda LSL,x
        ldy LSH,x
        jsr add24w
        ldx #2
:       lda a24,x
        sta ca_g,x
        dex
        bpl :-
        mvw ca_dl, doclen
        jsr ca_run
        jsr ca_fixc
@o:     jmp ca_rest
; C = 1 : the table ca_t0 .. ca_t1 has a cell starting with '=' (past style markers)
ca_hasf:
        ldx ca_t0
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
        cpx ca_t1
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
ca_t0:  .byte 0
ca_t1:  .byte 0
        .segment "CODE"
