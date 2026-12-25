; ======================================================================================
; 26f-U tables (docs/TABLES-DESIGN.md), step 1 : the drawing. A table is lines : a border line `$BE n w1..wn CR`
; (n = $20 + columns, wi = $20 + the width of column i in 4-pixel units) and content lines `$BF cell $BF cell .. CR`.
; next_line keeps a table line whole (no wrapping) ; draw_line0 calls tbl_ch at a table code (the cell's x), draw_line's
; hook tbl_hook draws the grid over the line. Resident (CODEF) : no overlay switch while the view glides.
; ======================================================================================
TB_BORD = $BE
TB_CELL = $BF
TB_X0   = TX0-2                         ; the table's left edge (x)
        .segment "CODEF"

; draw_line0 at a table code (A) : a border line draws none of its bytes ; a cell starts at its column (+ 3)
tbl_ch: cmp #TB_CELL
        beq @cell
        lda dl_e                        ; dl_p = the end - 1 (the loop's next step ends the line)
        sec
        sbc #1
        sta dl_p
        lda dl_e+1
        sbc #0
        sta dl_p+1
        lda dl_p
        clc
        adc #<TEXT
        sta dl_tp
        lda dl_p+1
        adc #>TEXT
        sta dl_tp+1
        rts
@cell:  ldx dl_L                        ; the line's first cell : the columns
        lda dl_p
        cmp LSL,x
        bne @nx
        lda dl_p+1
        cmp LSH,x
        bne @nx
        jsr tbl_geom
        lda #0
        sta tc_i
        beq @x0
@nx:    inc tc_i
@x0:    ldx tc_i
        cpx tc_n
        bcc :+
        ldx tc_n                        ; (more cells than columns : the last edge)
:       lda tc_el,x
        clc
        adc #3
        sta dl_x
        lda tc_eh,x
        adc #0
        sta dl_x+1
        rts

; X = a table line -> tc_n columns, tc_el / tc_eh : the n + 1 edges (x). The widths : the nearest border line at or above
; it in the window ; none : equal columns, as many as the line has cells.
tbl_geom:
        stx tc_l
@up:    jsr tb_first
        cmp #TB_BORD
        beq @bord
        cmp #TB_CELL
        bne @eq
        dex
        cpx #$FF
        bne @up
@eq:    ldx tc_l                        ; count the cells of line tc_l
        jsr tb_ptr
        ldx #0
        ldy #0
@cn:    lda (p0),y
        cmp #13
        beq @ce
        cmp #TB_CELL
        bne :+
        inx
:       iny
        bne @cn
@ce:    txa
        bne :+
        lda #1
:       cmp #11
        bcc :+
        lda #10
:       sta tc_n
        tax                             ; w = 76 / n (units)
        lda #0
        sta tc_w
        lda #76
@dv:    cmp tc_n
        bcc @dd
        sbc tc_n
        inc tc_w
        bne @dv
@dd:    ldx tc_n
@fw:    lda tc_w
        sta tc_wd-1,x
        dex
        bne @fw
        jmp @edges
@bord:  ldy #1                          ; n, the widths
        lda (p0),y
        sec
        sbc #$20
        beq @eq
        cmp #11
        bcs @eq
        sta tc_n
        ldx #0
@bw:    iny
        lda (p0),y
        sec
        sbc #$20
        sta tc_wd,x
        inx
        cpx tc_n
        bne @bw
@edges: lda #<TB_X0                     ; e0 = X0, e(i+1) = e(i) + 4 w(i)
        sta tc_el
        lda #>TB_X0
        sta tc_eh
        ldx #0
@e:     lda #0                          ; (4 w : up to 304, 16 bit)
        sta tc_w
        lda tc_wd,x
        asl a
        rol tc_w
        asl a
        rol tc_w
        clc
        adc tc_el,x
        sta tc_el+1,x
        lda tc_eh,x
        adc tc_w
        sta tc_eh+1,x
        inx
        cpx tc_n
        bne @e
        ldx tc_l
        rts
; X = a line -> p0 = its text, A = its first byte (X kept)
tb_ptr: lda LSL,x
        clc
        adc #<TEXT
        sta p0
        lda LSH,x
        adc #>TEXT
        sta p0+1
        rts
tb_first:
        jsr tb_ptr
        lda LSL,x                       ; (an empty line - under an image - starts where the next one does : no table line)
        cmp LSL+1,x
        bne :+
        lda LSH,x
        cmp LSH+1,x
        bne :+
        lda #0
        rts
:       ldy #0
        lda (p0),y
        rts

; after draw_line0 (dl_L, rows dl_y0 .. dl_y1 of the buffer, g_b its row 0) : the grid of a table line
tbl_hook:
        ldx dl_L
        cpx nlines
        bcs @x
        jsr tb_first
        cmp #TB_BORD
        beq @t
        cmp #TB_CELL
        beq @t
@x:     rts
@t:     sta tc_k
        jsr tbl_geom
        lda dl_y0                       ; the vertical lines : the visible rows of the line
        sta tc_y0
        lda dl_y1
        sta tc_y1
        lda tc_k
        cmp #TB_BORD
        bne @v
        lda g_b                         ; a border line : the rule on row 4 ; above it the lines only if the table goes on
        clc                             ; above, below it only if it goes on below
        adc #4
        sta tc_r
        cmp tc_y0
        bcc @nr
        cmp tc_y1
        bcs @nr
        sta g_y0
        adc #1
        sta g_y1
        lda tc_el
        sta g_x0
        lda tc_eh
        sta g_x0+1
        ldx tc_n
        lda tc_el,x
        clc
        adc #1
        sta g_x1
        lda tc_eh,x
        adc #0
        sta g_x1+1
        lda ink
        jsr fillb
@nr:    ldx dl_L                        ; a table line above ? (none : from the rule down)
        dex
        cpx #$FF
        beq @na
        jsr tb_first
        cmp #TB_BORD
        beq @ab
        cmp #TB_CELL
        beq @ab
@na:    lda tc_r
        cmp tc_y0
        bcc @ab
        sta tc_y0
@ab:    ldx dl_L                        ; a table line below ? (none : down to the rule)
        inx
        cpx nlines
        bcs @nb
        jsr tb_first
        cmp #TB_BORD
        beq @v
        cmp #TB_CELL
        beq @v
@nb:    ldx tc_r
        inx
        cpx tc_y1
        bcs @v
        stx tc_y1
@v:     lda tc_y0
        cmp tc_y1
        bcs @x2
        ldx #0
@vl:    stx tc_v
        lda tc_y0
        sta g_y0
        lda tc_y1
        sta g_y1
        lda tc_el,x
        sta g_x0
        clc
        adc #1
        sta g_x1
        lda tc_eh,x
        sta g_x0+1
        adc #0
        sta g_x1+1
        lda ink
        jsr fillb
        ldx tc_v
        inx
        cpx tc_n
        beq @vl
        bcc @vl
@x2:    rts


cur_show:
        lda cur_on
        ora TM_ON                       ; (fix76 : typing : the line draws it)
        bne @x
        lda cur_vis
        beq @x
        jsr cur_geom
        stx cur_cl
        jsr cur_xor
        lda #1
        sta cur_on
@x:     rts

; X = a line -> Z = 1 : a table content line ($BF) / border line ($BE) ; X kept (Y, p0 not)
tb_isc: lda #TB_CELL
        bne tb_is
tb_isb: lda #TB_BORD
tb_is:  sta tc_k
        cpx nlines
        bcs :+
        jsr tb_first
        cmp tc_k
tp_x:   rts
:       lda #1
        rts
; Z = 1 : the cursor on a table content line
tb_curt:
        mvw r0, cursor
        jsr line_of
        jmp tb_isc
; after a key : a table row edited -> its cells rewrapped (OV_TBL)
tbh_post:
        lda tb_dirty
        bne :+
        lsr tb_fast                     ; (fix58 : a step inside a cell by move_right / left's quick way : nothing to do)
        bcs tp_x
        bit gl_on                       ; (fix58 : in a glide step no overlay can come : tbl_rowin catches up at a key
        bmi tp_x                        ;  after it, not the key held back till the glide ends)
        jmp tb_post2
:       lsr tb_dirty                    ; (1 -> 0)
        ldx #OV_FIX
        stx oc_n
        ldx #<tbl_fix
        ldy #>tbl_fix
        jmp ovl_call
tb_fast = $02DF                         ; (fix76 : page 2, zeroed at the start : the room in CODEF)
tb_mv   = $02DD                         ; (fix61 : move_vertical's pos_at : tbl_psc does tb_post2's work too)
tb_dirty = $02DE
tc_key: .res 4                          ; the cursor x kept : (cursor, doclen) -> x, width
tc_vx:  .res 3                          ; (x, width)
tb_ins: .byte 0                         ; the bytes just put into a cell (typed : 1, pasted : n) : a full cell takes them back
pa_x    = $02DB                         ; (pos_at's x : from vars.inc, the room there for the 8th menu ; fix76 : page 2)
tb_nc:  .byte 3                         ; the Insert table dialog : columns, rows
tb_nr:  .byte 2
; the hooks : the table code in OV_TBL
tbh_cur:                                ; cur_geom on a content line : cur_cx, cur_cw, X = the line (the last one kept :
        ldx #3                          ; the same cursor and length, no overlay switch)
@k:     lda doclen,x                    ; (doclen, cursor : next to each other)
        cmp tc_key,x
        bne @m
        dex
        bpl @k
        ldx #2                          ; (cur_cx, cur_cw : next to each other)
:       lda tc_vx,x
        sta cur_cx,x
        dex
        bpl :-
@e:     ldx cg_l
        rts
@m:     ocall OV_TBL, tbl_cur
        ldx #3
:       lda doclen,x
        sta tc_key,x
        dex
        bpl :-
        ldx #2
:       lda cur_cx,x
        sta tc_vx,x
        dex
        bpl :-
        bmi @e
        .segment "OV_ED"                ; (26f-U : its only caller is there : room in CODEF)
; a key in a cell : a character goes straight on (the row rewrapped after it), the others to OV_TBL ; C = 1 : done
tbh_key:
        lda key                         ; (fix58 : the arrows : nothing for OV_TBL - tbl_key leaves them)
        cmp #$1D
        beq @a
        cmp #$9D
        beq @a
        and #$7F
        cmp #$11
        bne @c
@a:     clc
        rts
@c:     lda key
        cmp #$20
        bcc @s
        cmp #$80
        bcc @f
        cmp #$A0
        bcc @s
        cmp #$F9
        bcs @s
@f:     jsr has_selection
        bcs @s
        lda #1
        sta tb_ins
        sta tb_dirty
        clc
        rts
@s:     lda key
        ocall OV_TBL, tbl_key
        rts
        .segment "CODEF"
tbh_pos:                                ; pos_at on content line X : r0 (pa_l is the overlay's own : X goes as A)
        txa
        ldx #OV_TBL
        stx oc_n
        ldx #<tbl_psc
        ldy #>tbl_psc
        jmp ovl_call
tbh_can:                                ; canonical : r0 in a table line -> C = 1 and r0 fixed by tbl_can
        jsr line_of
        cpx nlines
        bcs @n
        jsr tb_first
        cmp #TB_BORD
        bcc @n
        cmp #$C0
        bcs @n
        ocall OV_TBL, tbl_can
        sec
        rts
@n:     clc
        rts


tc_n    = $02A8                         ; columns (fix76 : these in page 2 : $02A8-$02AF after COLHI, $02D0-$02DA)
tc_l    = $02A9
tc_i    = $02AA                         ; the cell being drawn
tc_k    = $02AB
tc_r    = $02AC
tc_v    = $02AD
tc_w    = $02AE
tc_y0   = $02AF
tc_y1   = $02DA
tc_wd   = $02D0                         ; widths (units) : 10
tc_el:  .res 11                         ; edges (x)
tc_eh:  .res 11

; ======================================================================================
; OV_TBL : the cursor in the cells (step 2)
; ======================================================================================
        .segment "OV_IMG"
; r0 in a table line : a border line -> the start of the line under it (+ 1 on a content line) ; the start of a
; content line (before its first $BF) -> + 1
tbl_can:
        lda r0                          ; r0 < cursor : backwards (moving left) : to the previous line's end
        cmp cursor
        lda r0+1
        sbc cursor+1
        bcs tc_fwd
@bk:    jsr line_of
        jsr tb_first
        cmp #TB_BORD
        beq @b0
        cmp #TB_CELL
        bne @bx
        lda r0
        cmp LSL,x
        bne @bx
        lda r0+1
        cmp LSH,x
        bne @bx
        beq @b0
@b0:    txa                             ; (a table on the first line : forwards)
        beq tc_fwd
@pv:    lda LSL,x                       ; a border line, a content line's start : the CR before it
        sta r0
        lda LSH,x
        sta r0+1
        decw r0
        jmp @bk
@bx:    rts
tc_fwd: jsr line_of
        jsr tb_first
        cmp #TB_CELL
        beq @c
        inx                             ; a border line : the next line's start
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        cpx nlines
        bcc :+
        mvw r0, doclen
        rts
:       jsr tb_first
        cmp #TB_CELL
        bne @x
        incw r0
@x:     rts
@c:     lda r0
        cmp LSL,x
        bne @x
        lda r0+1
        cmp LSH,x
        bne @x
        incw r0
        rts

; the cursor (cursor) on content line cg_l -> cur_cx (screen x), cur_cw (its block width)
tbl_cur:
        ldx cg_l
        jsr tbl_geom
        lda LSTY,x
        sta tu_st
        lda LSL,x                       ; after the first $BF
        sta r0
        lda LSH,x
        sta r0+1
        incw r0
        lda #0
        sta tc_i
        jsr tu_x0
@l:     lda r0
        cmp cursor
        lda r0+1
        sbc cursor+1
        bcs @w
        jsr tget
        jsr tu_adv
        incw r0
        jmp @l
@w:     ldx tc_i                        ; (fix47 : at most the cell's right edge : a one-line row's text clipped there,
        inx                             ; its spelling waves too)
        cpx tc_n
        bcc :+
        ldx tc_n
:       lda tc_el,x
        cmp tu_x
        lda tc_eh,x
        sbc tu_x+1
        bcs :+
        lda tc_el,x
        sta tu_x
        lda tc_eh,x
        sta tu_x+1
:       lda tu_x
        sta cur_cx
        lda tu_x+1
        sta cur_cx+1
        lda #5                          ; the block : the character under the cursor, else 5
        sta cur_cw
        jsr tget
        cmp #32
        bcc @x
        cmp #TB_BORD
        bcs @x
        ldx tu_st
        jsr cwidth
        sta cur_cw
@x:     rts

; tu_x = the edge of cell tc_i + 3
tu_x0:  ldx tc_i
        cpx tc_n
        bcc :+
        ldx tc_n
:       lda tc_el,x
        clc
        adc #3
        sta tu_x
        lda tc_eh,x
        adc #0
        sta tu_x+1
        rts
; A = a byte of the line : tu_x on (a $BF : the next cell), tu_st (a marker)
tu_adv: sta tu_c
        cmp #TB_CELL
        bne @nc
        inc tc_i
        jmp tu_x0
@nc:    jsr mk_dec
        bcc @nm
        sta tu_st
        rts
@nm:    lda tu_c
        cmp #32
        bcc @x
        ldx tu_st
        jsr cwidth
        clc
        adc tu_x
        sta tu_x
        bcc @x
        inc tu_x+1
@x:     rts

; pos_at on content line A, x pa_x (from TX0) -> r0 : the column under x, then the place in its piece
tbl_pos:
        sta tu_l
        tax
        jsr tbl_geom
        lda pa_x                        ; ax = x + TX0
        clc
        adc #<TX0
        sta tu_a
        lda pa_x+1
        adc #>TX0
        sta tu_a+1
        ldy #0                          ; the column : the last edge <= ax (not the right border)
        ldx #1
@cl:    cpx tc_n
        bcs @cf
        lda tu_a
        cmp tc_el,x
        lda tu_a+1
        sbc tc_eh,x
        bcc @cf
        txa
        tay
        inx
        bne @cl
@cf:    sty tu_k
        ldx tu_l
        lda LSTY,x
        sta tu_st
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda LSL+1,x
        sta r2
        lda LSH+1,x
        sta r2+1
        lda #$FF                        ; to the cell : after its $BF
        sta tc_i
@sk:    jsr tu_end
        bcs @in
        jsr tget
        cmp #13
        beq @in
        cmp #TB_CELL
        bne @sm
        inc tc_i
        incw r0
        lda tc_i
        cmp tu_k
        bne @sk
        beq @in
@sm:    jsr mk_dec
        bcc :+
        sta tu_st
:       incw r0
        jmp @sk
@in:    lda tc_i
        bpl :+
        lda #0
        sta tc_i
:       jsr tu_x0
@px:    jsr tu_end                      ; in the piece : up to x (half a character)
        bcs @x
        jsr tget
        sta tu_c
        cmp #13
        beq @x
        cmp #TB_CELL
        beq @x
        jsr mk_dec
        bcc @nm
        sta tu_st
        incw r0
        jmp @px
@nm:    lda tu_c
        cmp #32
        bcc @nx
        ldx tu_st
        jsr cwidth
        sta tu_w
        lsr a
        clc
        adc tu_x
        sta v_t
        lda tu_x+1
        adc #0
        sta v_t+1
        lda v_t
        cmp tu_a
        lda v_t+1
        sbc tu_a+1
        bcs @x
        lda tu_x
        clc
        adc tu_w
        sta tu_x
        bcc @nx
        inc tu_x+1
@nx:    incw r0
        jmp @px
@x:     rts
; C = 1 : r0 at the line's end (r2) or the document's
tu_end: lda r0
        cmp r2
        lda r0+1
        sbc r2+1
        bcs @x
        lda r0
        cmp doclen
        lda r0+1
        sbc doclen+1
@x:     rts

; ---------------- the keys in a cell (handle_pet, before its own) : A = key ; C = 1 : done here ----------------
tbl_key:
        sta tk_k
        cmp #13                         ; Return : the table worked out, then down to the cell's next line (no hard
        bne @t                          ; breaks in a cell)
        jsr ret_isf                     ; (a formula cell, or one whose text changed)
        bne @rc
        ldx tr_x
        jsr cl_sum
        lda cs_v
        cmp cl_dl
        bne @rc
        lda cs_v+1
        cmp cl_dl+1
        beq :+
@rc:    mvw r0, cursor
        jsr line_of
        txa
        ocall OV_FILE, calc_at
:       lda #$11
        sta key
        clc
        rts
@t:     cmp #$F9                        ; Insert image : not in a table
        bne @t2
        lda #MSG_TIMG
        ocall OV_DLG, dlg_show
        sec
        rts
@t2:    cmp #$09                        ; Tab : the next cell (Shift : the previous one)
        bne @d
        lda key_m
        and #1
        beq :+
        jmp tk_prev
:       jmp tk_next
@d:     cmp #$14                        ; Backspace : not over a cell's start
        bne @f
        jsr tk_sel
        bcs @no
        lda tk_ds                       ; (a cell selection : just deleted)
        bne @no
        mvw r0, cursor
        decw r0
        jsr tget
        cmp #TB_CELL
        beq @no
        bne @dirty
@f:     cmp #$94                        ; Delete : not over a cell's end
        bne @p
        jsr tk_sel
        bcs @no
        lda tk_ds
        bne @no
        mvw r0, cursor
        jsr tget
        cmp #TB_CELL
        beq @no
        cmp #13
        beq @no
        bne @dirty
@p:     lda tk_k                        ; a character : typed by the editor, then the row rewrapped
        cmp #$20
        bcc @x
        cmp #$80
        bcc @pr
        cmp #$A0
        bcc @x
        cmp #$F9
        bcs @x
@pr:    jsr tk_sel
        bcs @no
        lda #1
        sta tb_ins
        bne @dt
@dirty: lda #0
        sta tb_ins
@dt:    lda #1
        sta tb_dirty
@x:     clc
        rts
@no:    sec
        rts
; C = 1 : a selection with a table code (or a CR) in it : no typing over it ; a cell selection : deleted (tk_ds = 1)
tk_sel: lda #0
        sta tk_ds
        jsr has_selection
        bcc @x
        jsr tbl_selc
        bmi @lin
        jsr tbl_seldel
        inc tk_ds
        clc
        rts
@lin:
        jsr sel_range                   ; dl_lo .. dl_hi
        mvw r0, dl_lo
@l:     lda r0
        cmp dl_hi
        lda r0+1
        sbc dl_hi+1
        bcs @ok
        jsr tget
        cmp #13
        beq @x
        cmp #TB_BORD
        bcc @n
        cmp #$C0
        bcc @x
@n:     incw r0
        jmp @l
@ok:    clc
@x:     rts
; Tab : after the next $BF (on the line ; at its end : the first cell of the next content line)
tk_next:
        mvw r0, cursor
@l:     jsr tget
        cmp #TB_CELL
        beq @c
        cmp #13
        beq @nl
        incw r0
        jmp @l
@nl:    incw r0                         ; the next line : over a border, then its first cell
        jsr line_of
        jsr tb_first
        cmp #TB_BORD
        bne :+
        lda LSL+1,x
        sta r0
        lda LSH+1,x
        sta r0+1
        inx
:       jsr tb_isc
        bne tk_stay                     ; (the table's end : stay)
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
@c:     incw r0
tk_go:  mvw cursor, r0
        jsr clear_selection
        jsr cursor_moved
tk_stay:
        sec
        rts
; Shift + Tab : the previous cell's start (the first cell : the last one of the content line above)
tk_prev:
        mvw r0, cursor
        jsr tk_bf                       ; this cell's $BF
        lda r0
        ldx r0+1
        sta tk_a
        stx tk_a+1
        jsr line_of
        lda tk_a
        cmp LSL,x
        bne @pc
        lda tk_a+1
        cmp LSH,x
        bne @pc
        dex                             ; the first cell : the line above (over a border)
        cpx #$FF
        beq tk_stay
        jsr tb_isc
        beq :+
        dex
        cpx #$FF
        beq tk_stay
        jsr tb_isc
        bne tk_stay
:       lda LSL+1,x                     ; its CR : the last cell
        sta r0
        lda LSH+1,x
        sta r0+1
        decw r0
        jsr tk_bf
        incw r0
        jmp tk_go
@pc:    jsr tk_bf                       ; (r0 at this cell's $BF : the one before it)
        incw r0
        jmp tk_go
; r0 -> the $BF at or before r0 - 1 (decw first)
tk_bf:  decw r0
        jsr tget
        cmp #TB_CELL
        bne tk_bf
        rts

tk_k:   .byte 0
tk_ds:  .byte 0
tk_a:   .word 0

tu_x:   .word 0
tu_a:   .word 0
tu_st:  .byte 0
tu_c:   .byte 0
tu_k:   .byte 0
tu_w:   .byte 0
tu_l:   .byte 0
        .segment "CODE"

; ======================================================================================
; OV_TB2 : the Table menu (step 3) : A = the item
; ======================================================================================
        .segment "OV_TB2"
tbl_cmd:
        ldx d_cl                        ; (26f-U : tables only in PLM, RTF, a new document)
        beq :+
        rts
:       sta tb_it
        cmp #0
        bne :+
        jmp ti_ins
:       jsr tb_curt                     ; the rest : only inside a table
        beq :+
        rts
:       jsr tb_rowof                    ; the cursor's row : its border lines tb_ba, tb_bb ; the table tb_t0 .. tb_t1
        bcc :+
        lda #MSG_FAR                    ; (the row's border out of the window)
        ocall OV_DLG, dlg_show
        rts
:       ldx tb_ba
        jsr tbl_geom                    ; (tc_n, the widths)
        lda tb_it
        cmp #3
        bcs :+
        jmp ti_row                      ; 1, 2 : a row above / below
:       bne :+
        jmp td_row                      ; 3 : delete the row
:       cmp #7
        bne :+
        jmp td_tab                      ; 7 : delete the table
:       cmp #8
        bne :+
        ocall OV_FILE, calc_cmd         ; 8 : Recalculate
        rts
:       jmp tc_col                      ; 4, 5, 6 : columns

; Insert table : the dialog, then border + (content + border) x rows at the cursor (a new paragraph : a CR first
; when the cursor is inside one) ; the cursor in the first cell
ti_ins: jsr tb_curt                     ; (not inside a table)
        bne :+
        rts
:       ocall OV_DLG, tbl_dlg
        lda dm_res
        bne :+
        rts
:       lda #0
        sta tb_n
        sta tb_n+1
        lda cursor                      ; inside a paragraph, or the document's start : a CR first (an empty
        ora cursor+1                    ; paragraph before the table : the cursor can go there)
        beq @cr
        mvw r0, cursor
        decw r0
        jsr tget
        cmp #13
        bne @cr
@bk:    lda r0                          ; 26f-U : the line before a table's last border : an empty paragraph between
        ora r0+1                        ; (two tables one after the other would be read as one)
        beq @ls
        decw r0
        jsr tget
        cmp #13
        bne @bk
        incw r0
@ls:    jsr tget
        cmp #TB_BORD
        bne @nc
@cr:    lda #13
        jsr tb_out
@nc:    lda tb_n                        ; the first cell : after the border line and the first $BF
        clc
        adc tb_nc
        adc #4
        sta tb_cur
        lda #0                          ; w = 76 / n
        sta tb_w
        lda #76
@dv:    cmp tb_nc
        bcc :+
        sbc tb_nc
        inc tb_w
        bne @dv
:       jsr tb_bord
        lda tb_nr
        sta tb_k
@r:     ldx tb_nc
@c:     lda #TB_CELL
        jsr tb_out
        dex
        bne @c
        lda #13
        jsr tb_out
        jsr tb_bord
        dec tb_k
        bne @r
        mvw rp_a, cursor                ; insert
        ldw rp_src, TB
        mvw tb_m, tb_n
        jsr tb_put
        lda tb_p0
        clc
        adc tb_cur
        sta cursor
        lda tb_p0+1
        adc #0
        sta cursor+1
        jsr set_r0                      ; (26f-U : the window may have been rebuilt : lbase 0 - the scroll start from it)
        jsr draw_view                   ; (26f-U : rows drawn while the table was half in : all of them again)
        jmp cursor_moved
; a border line : $BE, n, n widths, CR
tb_bord:
        lda #TB_BORD
        jsr tb_out
        lda tb_nc
        ora #$20
        jsr tb_out
        lda #76                         ; (the last column : the rest of the 76 units - always full width)
        ldx tb_nc
@m:     dex
        beq :+
        sec
        sbc tb_w
        jmp @m
:       sta tb_wl
        ldx tb_nc
@w:     lda tb_w
        cpx #1
        bne :+
        lda tb_wl
:       clc
        adc #$20
        jsr tb_out
        dex
        bne @w
        lda #13
        jmp tb_out
tb_wl:  .byte 0
; A -> TB + tb_n (keeps X)
tb_out: stx tb_xs
        ldx tb_n+1                      ; (the buffer's end : no more)
        cpx #>TBN
        bcc :+
        ldx tb_n
        cpx #<TBN
        bcc :+
        ldx tb_xs
        rts
:       pha
        lda #<TB
        clc
        adc tb_n
        sta p1
        lda #>TB
        adc tb_n+1
        sta p1+1
        pla
        ldy #0
        sta (p1),y
        incw tb_n
        ldx tb_xs
        rts
; insert tb_m bytes from rp_src at window offset rp_a, 255 at a time (one journal block each) ; with too little room
; in the window, the window starts again just before the place (as u_put) ; after : tb_p0 = the start's window offset
tb_put: ld24 win_base                   ; ugp : the global place
        lda rp_a
        ldy rp_a+1
        jsr add24w
        st24 ugp
        mvw tb_l0, tb_m
@ch:    lda tb_m
        ora tb_m+1
        bne @n
        ld24 ugp                        ; the start : ugp - len ; before the window : the window there again
        lda tb_l0
        ldy tb_l0+1
        jsr sub24w
        st24 ugp
        cp24 win_base
        bcs @st
        jsr tb_rel
@st:    ld24 ugp
        sb24 win_base
        mvw tb_p0, a24
        rts
@n:     lda tb_m+1                      ; n = min(m, 255)
        beq :+
        lda #255
        bne :++
:       lda tb_m
:       sta rp_n
        lda #<MAXDOC                    ; the room : MAXDOC - doclen < ROOM + 255 -> the window again
        sec
        sbc doclen
        tax
        lda #>MAXDOC
        sbc doclen+1
        cpx #<(ROOM+255)
        sbc #>(ROOM+255)
        bcs @in
        jsr tb_rel
@in:    ld24 ugp
        sb24 win_base
        mvw rp_a, a24
        mvw rp_b, a24
        lda #2
        sta jr_blk
        jsr replace
        lda #0
        sta jr_blk
        ld24 ugp                        ; on
        lda rp_n
        ldy #0
        jsr add24w
        st24 ugp
        sec
        lda tb_m
        sbc rp_n
        sta tb_m
        bcs :+
        dec tb_m+1
:       clc
        lda rp_src
        adc rp_n
        sta rp_src
        bcc :+
        inc rp_src+1
:       jmp @ch

; the window again, starting a paragraph before ugp - 400 (not before 0)
tb_rel: lda #<400
        ldy #>400
tb_reld:                                ; (A / Y bytes before ugp)
        sta tb_dl
        sty tb_dl+1
        ld24 ugp
        lda a24+2
        bne :+
        lda a24
        cmp tb_dl
        lda a24+1
        sbc tb_dl+1
        bcs :+
        z24 a24
        jmp :++
:       lda tb_dl
        ldy tb_dl+1
        jsr sub24w
:       ocall OV_SPL, para_near
        ocall OV_DOC, relocate
        rts

; the cursor's row and table : tb_ba / tb_bb the border lines above / below the row, tb_t0 / tb_t1 the table's lines
tb_rowof:
        mvw r0, cursor
        jsr line_of
@u:     txa                             ; up to the border above (C = 1 : not in the window)
        beq @no
        dex
        jsr tb_isb
        bne @u
        stx tb_ba
@d:     inx                             ; down to the border below
        cpx nlines
        bcs @no
        jsr tb_isb
        bne @d
        stx tb_bb
        ldx tb_ba                       ; the table : up while table lines
@tu:    stx tb_t0
        dex
        cpx #$FF
        beq @td
        jsr tb_istab
        beq @tu
@td:    ldx tb_bb
@tl:    stx tb_t1
        inx
        cpx nlines
        bcs @x
        jsr tb_istab
        beq @tl
@x:     clc
        rts
@no:    sec
        rts
; X = a line -> Z = 1 : a table line (border or content)
tb_istab:
        jsr tb_first
        cmp #TB_BORD
        beq @y
        cmp #TB_CELL
@y:     rts
; X = a line -> tb_p (its start : LSL, or doclen past the last line)
tb_lp:  lda LSL,x
        sta tb_p
        lda LSH,x
        sta tb_p+1
        cpx nlines
        bcc :+
        mvw tb_p, doclen
:       rts

; Insert row above / below : a border line and an empty content line, at the border above / below the row
ti_row: ldx tb_ba
        lda tb_it
        cmp #1
        beq :+
        ldx tb_bb
:       jsr tb_lp
        lda #0
        sta tb_n
        sta tb_n+1
        lda tc_n
        sta tb_nc
        jsr tb_cw                       ; (the widths : as they are)
        jsr tb_bord
        ldx tc_n
@c:     lda #TB_CELL
        jsr tb_out
        dex
        bne @c
        lda #13
        jsr tb_out
        mvw rp_a, tb_p
        ldw rp_src, TB
        mvw tb_m, tb_n
        jsr tb_put
        mvw tb_p, tb_p0
        lda tb_p                        ; the cursor : the new row's first cell
        clc
        adc tc_n
        adc #4
        sta cursor
        lda tb_p+1
        adc #0
        sta cursor+1
        jmp cursor_moved
; tb_w : the widths as a table's (equal : tc_wd[0])
tb_cw:  lda tc_wd
        sta tb_w
        rts

; Delete row : the border above and the content lines (the only row : the table)
td_row: lda tb_bb                       ; one row : bb is the table's last line and ba its first
        cmp tb_t1
        bne @r
        lda tb_ba
        cmp tb_t0
        bne @r
        jmp td_tab
@r:     ldx tb_ba
        jsr tb_lp
        mvw rp_a, tb_p
        ldx tb_bb
        jsr tb_lp
        mvw rp_b, tb_p
        jmp td_go
; Delete table : its lines
td_tab: ldx tb_t0
        jsr tb_lp
        mvw rp_a, tb_p
        ldx tb_t1
        inx
        jsr tb_lp
        mvw rp_b, tb_p
td_go:  lda #0
        sta rp_n
        lda #2
        sta jr_blk
        jsr replace
        lda #0
        sta jr_blk
        mvw cursor, rp_a                ; the cursor : there, set right (a border : the next cell)
        mvw r0, rp_a
        jsr canonical
        mvw cursor, r0
        jsr clear_selection
        jmp cursor_moved

; Insert column left / right, delete column : the whole table rewritten (equal widths), every row rewrapped
tc_col: lda #0
        sta tb_try
tc_c0:  lda tb_t0                       ; the whole table in the window
        bne :+
        lda win_base
        ora win_base+1
        ora win_base+2
        bne @mv
:       ldx tb_t1
        inx
        cpx nlines
        bcc :+
        lda suf_len
        ora suf_len+1
        ora suf_len+2
        bne @mv
:       jmp tc_c1
@mv:    lda tb_try                      ; at the window's edge : the window once more round the cursor, then again
        bne tc_far
        inc tb_try
        ld24 win_base
        lda cursor
        ldy cursor+1
        jsr add24w
        st24 ugp
        lda #<1600                      ; (1600 before the cursor : the table's start in the window)
        ldy #>1600
        jsr tb_reld
        ld24 ugp
        sb24 win_base
        mvw cursor, a24
        jsr tb_rowof
        bcs tc_far
        ldx tb_ba
        jsr tbl_geom
        jmp tc_c0
tc_far: lda #MSG_FAR
        ocall OV_DLG, dlg_show
        rts
tc_c1:  mvw r0, cursor                  ; the cursor's cell (its index), its row (borders above it in the table)
        jsr line_of
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF
        sta tb_cc
@cc:    lda r0
        cmp cursor
        lda r0+1
        sbc cursor+1
        bcs @cd
        jsr tget
        cmp #TB_CELL
        bne :+
        inc tb_cc
:       incw r0
        jmp @cc
@cd:    lda #0                          ; the row : the border lines above its own in the table
        sta tb_rw
        ldx tb_t0
@rc:    cpx tb_ba
        beq @rd
        jsr tb_isb
        bne :+
        inc tb_rw
:       inx
        bne @rc
@rd:
        ldx tc_n                        ; the new count and the column : insert at c (left) / c + 1 (right), delete c
        lda tb_it
        cmp #6
        beq @dl
        cpx #10
        bcc :+
        rts
:       inx
        lda tb_cc
        ldy tb_it
        cpy #5
        bne :+
        clc
        adc #1
:       sta tb_col
        jmp @nn
@dl:    cpx #2
        bcs :+
        jmp td_tab
:       dex
        lda tb_cc
        sta tb_col
@nn:    stx tb_nc
        lda #0                          ; w = 76 / n
        sta tb_w
        lda #76
@dv:    cmp tb_nc
        bcc :+
        sbc tb_nc
        inc tb_w
        bne @dv
:       lda #0                          ; the new table into TB
        sta tb_n
        sta tb_n+1
        lda tb_t0
        sta tb_l
@ln:    ldx tb_l
        jsr tb_first
        cmp #TB_BORD
        bne @ct
        jsr tb_bord
        jmp @nx
@ct:    lda LSL,x                       ; a content line : its pieces, one more (empty) / one less
        sta r0
        lda LSH,x
        sta r0+1
        lda #0
        sta tb_k
@pc:    jsr tget
        cmp #13
        beq @pe
        cmp #TB_CELL
        bne @ch
        lda tb_it                       ; a cell starts : tb_k
        cmp #6
        beq @dc
        lda tb_k                        ; insert : before cell col an empty one
        cmp tb_col
        bne :+
        lda #TB_CELL
        jsr tb_out
:       lda #TB_CELL
        jsr tb_out
        inc tb_k
        jmp @nb
@dc:    lda tb_k                        ; delete : cell col's $BF and text dropped
        inc tb_k
        cmp tb_col
        bne :+
        lda #1
        sta tb_dr
        jmp @nb
:       lda #0
        sta tb_dr
        lda #TB_CELL
        jsr tb_out
        jmp @nb
@ch:    lda tb_it
        cmp #6
        bne @cw
        lda tb_dr
        bne @nb
@cw:    jsr tget
        jsr tb_out
@nb:    incw r0
        jmp @pc
@pe:    lda tb_it                       ; the line's end : insert at the end (right of the last)
        cmp #6
        beq :+
        lda tb_k
        cmp tb_col
        bne :+
        lda #TB_CELL
        jsr tb_out
:       lda #13
        jsr tb_out
@nx:    inc tb_l
        lda tb_l
        cmp tb_t1
        beq :+
        bcs @rp
:       jmp @ln
@rp:    lda tb_n+1                      ; (the new table not whole in TB : nothing changed)
        cmp #>TBN
        bcc :+
        lda tb_n
        cmp #<TBN
        bcc :+
        jmp tc_far
:       ldx tb_t0                       ; replace the table : the old one goes, the new one in
        jsr tb_lp
        mvw rp_a, tb_p
        ldx tb_t1
        inx
        jsr tb_lp
        mvw rp_b, tb_p
        mvw tb_a0, rp_a
        lda #0
        sta rp_n
        lda #2
        sta jr_blk
        jsr replace
        mvw rp_a, tb_a0
        ldw rp_src, TB
        mvw tb_m, tb_n
        jsr tb_put
        mvw tb_a0, tb_p0
        mvw r0, tb_a0                   ; every row rewrapped : the cursor into each content line in turn
        jsr line_of
        stx tb_l
@rw:    ldx tb_l
        cpx nlines
        bcs @fin
        jsr tb_istab
        bne @fin
        jsr tb_isc
        bne @rn
        lda LSL,x
        clc
        adc #1
        sta cursor
        lda LSH,x
        adc #0
        sta cursor+1
        lda #0
        sta tb_ins
        ocall OV_FIX, tbl_fix
        mvw r0, cursor                  ; to the row's border below
        jsr line_of
@rb:    inx
        jsr tb_isb
        bne @rb
        stx tb_l
        jmp @rw
@rn:    inc tb_l
        jmp @rw
@fin:   mvw r0, tb_a0                   ; the cursor : the row it was in, the column's cell
        jsr line_of
        lda tb_rw
        sta tb_k
@fr:    jsr tb_isb                      ; (the row's border : the tb_rw-th, counted from 0)
        bne @fn
        lda tb_k
        beq @fo
        dec tb_k
@fn:    inx
        cpx nlines
        bcc @fr
        rts
@fo:    inx                             ; the row's first content line
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda tb_col
        cmp tb_nc
        bcc :+
        lda tb_nc
        sec
        sbc #1
:       sta tb_k
@fc:    jsr tget                        ; after the (k+1)th $BF
        incw r0
        cmp #TB_CELL
        bne @fc
        lda tb_k
        beq :+
        dec tb_k
        jmp @fc
:       mvw cursor, r0
        jsr clear_selection
        jmp cursor_moved

; Backspace / Delete (key) outside a table : C = 1 when the CR it would take belongs to a table line (the line before
; the cursor's) or comes just before one (Delete at the end of the paragraph above a table)
tbl_guard:
        mvw r0, cursor
        lda key
        cmp #$94
        beq @f
        lda r0                          ; Backspace : the CR before the cursor, its line
        ora r0+1
        beq @no
        decw r0
        jsr tget
        cmp #TB_BORD                    ; (a table code : never)
        bcs @cd
        cmp #13
        bne @no
        jsr line_of
        jmp @t
@f:     jsr tget                        ; Delete : the CR at the cursor, the line after it
        cmp #TB_BORD
        bcs @cd
        cmp #13
        bne @no
        jsr line_of
        inx
@t:     jsr tb_first
        cmp #TB_BORD
        bcc @no
        cmp #$C0
        bcs @no
        sec
        rts
@no:    clc
        rts
@cd:    cmp #$C0
        bcs @no
        sec
        rts

; Paste in a cell : the clipboard's text (at most 255 bytes ; CR, pictures, table codes -> a space ; alignment codes
; dropped), put in, the row rewrapped ; a cell it overfills : taken back, "Cell full"
tbl_paste:
        lda cliplen
        ora cliplen+1
        ora cliplen+2
        bne :+
        rts
:       jsr clear_selection
        lda cliplen+1
        ora cliplen+2
        beq :+
        lda #255
        bne :++
:       lda cliplen
:       sta tb_m
        lda #0
        sta tb_m+1
        ldw r0, TB+256                  ; the bytes
        mvw r2, tb_m
        ld24 c_base
        lda #$91
        jsr reu_move
        lda #0
        sta tb_n
        sta tb_n+1
        ldy #0
@l:     cpy tb_m
        beq @put
        lda TB+256,y
        iny
        cmp #IMG_C
        bne :+
        iny                             ; (a picture : its 3 bytes)
        iny
        iny
        lda #' '
:       cmp #13
        beq @sp
        cmp #TB_BORD
        bcc @a
        cmp #$C0
        bcc @sp
        bcs @o
@a:     cmp #$09
        beq @l
        cmp #$0B
        beq @l
        cmp #$0C
        beq @l
        bne @o
@sp:    lda #' '
@o:     sty tb_ys
        jsr tb_out
        ldy tb_ys
        jmp @l
@put:   lda tb_n
        beq @x
        sta tb_ins
        mvw rp_a, cursor
        mvw rp_b, cursor
        lda tb_n
        sta rp_n
        ldw rp_src, TB
        lda #2
        sta jr_blk
        jsr replace
        lda #0
        sta jr_blk
        lda cursor
        clc
        adc tb_n
        sta cursor
        bcc :+
        inc cursor+1
:       ocall OV_FIX, tbl_fix
        jsr cursor_moved
@x:     rts

tb_it:  .byte 0
tb_try: .byte 0
tb_dl:  .word 0
tb_ys:  .byte 0
tb_ba:  .byte 0
tb_bb:  .byte 0
tb_t0:  .byte 0
tb_t1:  .byte 0
tb_p:   .word 0
tb_a0:  .word 0
tb_cc:  .byte 0
tb_col: .byte 0
tb_rw:  .byte 0
tb_l:   .byte 0
tb_dr:  .byte 0
tb_n:   .word 0
tb_m:   .word 0
tb_l0:  .word 0
tb_p0:  .word 0
tb_w:   .byte 0
tb_k:   .byte 0
tb_xs:  .byte 0
tb_cur: .byte 0
TBN     = 1790
TB:     .res TBN
        .segment "CODE"

        .segment "CODE"
; ---------------- 26f-U : a selection inside a table cell ----------------
; in_sel's end (resident, the drawing) : C = 1 unless a cell selection is known (tb_sk = anchor, doclen) and the byte
; drawn is in another cell (tc_i) than its column
tb_insel:
        lda anchor
        cmp tb_sk
        bne @y
        lda anchor+1
        cmp tb_sk+1
        bne @y
        lda doclen
        cmp tb_sk+2
        bne @y
        lda doclen+1
        cmp tb_sk+3
        bne @y
        lda tb_scol
        bmi @y
        cmp tc_i
        bne @n
@y:     sec
        rts
@n:     clc
        rts
; the drawing (draw_line0) : C = 1 when the letter (dl_x, dl_w) on a table content line goes past its cell's right edge - 2
tb_clip:
        ldx dl_L
        jsr tb_isc
        bne @y
        jsr tb_fhid                     ; (26f-U : a formula cell's lines under its result : not drawn, but in the cell
                                        ; opened with a click)
        bcc @fs
        lda #0
        sta dl_w
        sta dl_xe
        sec
        rts
@fs:    ldx tc_i
        inx
        cpx tc_n
        bcc :+
        ldx tc_n
:       lda dl_x
        clc
        adc dl_w
        tay
        lda dl_x+1
        adc #0
        cmp tc_eh,x
        bcc @y
        bne @n
        tya
        adc #1                          ; (C = 1 : + 2)
        cmp tc_el,x
        bcc @y
@n:     sec
        rts
@y:     clc
        rts
; (tbh_post, nothing typed) the cursor into another row : that row rewrapped - a loaded row's long cells ; a row
; already right : nothing written
; Z = 1 : row X (its first line) and the cell tc_i are the cell opened with its '#'
fh_op:  cpx tb_fr0                      ; (the cell opened with a click)
        bne :+
        lda tc_i
        cmp tb_fcol
        beq @x
:       cpx tb_cr0                      ; (the cursor's cell : a formula being typed)
        bne @x
        lda tc_i
        cmp tb_ccol
@x:     rts
tb_post2:
        jsr tb_curt
        beq @in
        lda cl_on                       ; (out of the tables : only when it left a cell being watched)
        beq @x
@in:    ocall OV_TBL, tbl_rwc            ; (fix61 : and the cursor's place for tbh_cur : one overlay call a step)
@x:     rts
        .segment "CODEG"
; the glyph in cell tc_i of line dl_L : C = 1 when that line is not its row's first and the cell's first line starts
; with '=' (a formula cell : "=result" first, the formula under it)
tb_fhid:
        ldx dl_L
        dex
        jsr tb_isc                      ; (the line above not a content line : the row's first)
        bne fh_no
fh_u:   dex                             ; up to the row's first line (X = $FF : not a content line)
        jsr tb_isc
        beq fh_u
        inx
        jsr fh_op
        beq fh_no
        lda LSL,x
        sta fh_a+1
        lda LSH,x
        ora #>TEXT                      ; (TEXT = $D000)
        sta fh_a+2
        ldy #$FF
fh_s:   jsr fh_a                        ; to the cell's $BF
        jsr fh_i
        cmp #13
        beq fh_no
        cmp #TB_CELL
        bne fh_s
        iny
        cpy tc_i
        bne fh_s
fh_m:   jsr fh_a                        ; its first character (past the style markers) : '=' ?
        cmp #'='
        beq fh_y
        cmp #$20
        bcc fh_k
        cmp #$C0
        bcc fh_no
fh_k:   jsr fh_i
        jmp fh_m
fh_no:  clc
        rts
fh_y:   sec
        rts
fh_a:   lda $FFFF
        rts
fh_i:   inc fh_a+1
        bne :+
        inc fh_a+2
:       rts
        .segment "CODEH"
; the busy pointer (a little calculator : the outline black, its display red) : rows of 8 pixels, 13 rows
busy_k: .byte %11111110, %10000010, %11111110, %10101010, %11111110, %10101010, %11111110, %10101010, %11111110, 0, 0, 0, 0
busy_r: .byte %00000000, %01111100, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, %00000000, 0, 0, 0, 0
tb_cr0: .byte $FF                       ; the cursor's cell : its row's first line ($FF : none), its column
tb_ccol: .byte 0
cl_on:  .byte 0                         ; the cursor's cell is watched (tbl_rowin : its table worked out when it leaves it)
tb_fr0: .byte $FF                       ; the cell opened : its row's first line ($FF : none), last line, column
tb_fr1: .byte 0
        .segment "CODEV"
tb_fcol: .byte 0
        .segment "CODE"
tb_scol: .byte $FF
tb_sk:  .res 4

; ======================================================================================
; OV_MS : a selection inside a table cell (26f-U) : the anchor's cell is the only one ; its pieces in the row's lines
; ======================================================================================
        .segment "OV_IMG"               ; (OV_TBL)
; -> A = tb_scol : the column of the anchor's cell, or $FF (N = 1) ; tb_sk set (the drawing uses it) ; r0 kept
tbl_selc:
        mvw tb_sk, anchor
        mvw tb_sk+2, doclen
        lda #$FF
        sta tb_scol
        lda anchor
        and anchor+1
        cmp #$FF
        beq @x
        mvw ts_p, r0
        mvw r0, anchor
        jsr line_of
        jsr tb_isc
        bne @r
        lda LSL,x
        sta ts_s
        lda LSH,x
        sta ts_s+1
        ldx #$FF
@l:     lda ts_s
        cmp anchor
        bne :+
        lda ts_s+1
        cmp anchor+1
        beq @e
:       mvw r0, ts_s
        jsr tget
        cmp #TB_CELL
        bne :+
        inx
:       incw ts_s
        jmp @l
@e:     stx tb_scol
@r:     mvw r0, ts_p
@x:     lda tb_scol
        rts
; the row of line X (content lines) -> ts_r0 .. ts_r1
ts_row: stx ts_r0
@u:     ldx ts_r0
        beq :+
        dex
        jsr tb_isc
        bne :+
        stx ts_r0
        jmp @u
:       ldx ts_r0
@d:     stx ts_r1
        inx
        cpx nlines
        bcs :+
        jsr tb_isc
        beq @d
:       rts
; the piece of column tb_scol on line X -> ts_s (its start, after its $BF), ts_e (its end : the next $BF / CR)
ts_pc:  lda LSL,x
        sta ts_s
        lda LSH,x
        sta ts_s+1
        ldx #$FF
@l:     mvw r0, ts_s
        jsr tget
        incw ts_s
        cmp #TB_CELL
        bne @l
        inx
        cpx tb_scol
        bne @l
        mvw ts_e, ts_s
@e:     mvw r0, ts_e
        jsr tget
        cmp #TB_CELL
        beq @x
        cmp #13
        beq @x
        incw ts_e
        jmp @e
@x:     rts
; after selmove (OV_ED) : the cursor kept in the cell (RIGHT / DOWN forwards, LEFT / UP back)
tbl_sclk:
        jsr tbl_selc
        bmi @x
        mvw r0, cursor
        ldx #1
        lda key
        cmp #$1D
        beq :+
        cmp #$11
        beq :+
        inx
:       txa
        jsr tbl_scl
        mvw cursor, r0
@x:     rts
; the drag : r0 kept in the cell, the nearest
tbl_sclamp:
        jsr tbl_selc
        bmi @x
        lda #0
        jmp tbl_scl
@x:     rts
; r0 into the cell (A : 0 nearest, 1 forwards, 2 back)
tbl_scl:
        sta ts_m
        mvw ts_p, r0
        mvw r0, anchor
        jsr line_of
        jsr ts_row
        mvw r0, ts_p
        jsr line_of
        cpx ts_r0                       ; above the row : its first piece's start
        bcs :+
        ldx ts_r0
        jsr ts_pc
        mvw r0, ts_s
        rts
:       cpx ts_r1                       ; under it : the last piece's end
        beq :+
        bcc :+
        ldx ts_r1
        jsr ts_pc
        mvw r0, ts_e
        rts
:       stx ts_l
        jsr ts_pc
        lda ts_p                        ; inside the piece : kept
        cmp ts_s
        lda ts_p+1
        sbc ts_s+1
        bcc @lo
        lda ts_e
        cmp ts_p
        lda ts_e+1
        sbc ts_p+1
        bcc @hi
        mvw r0, ts_p
        rts
@lo:    lda ts_m                        ; before the piece : back -> the piece above's end
        cmp #2
        bne @s
        ldx ts_l
        cpx ts_r0
        beq @s
        dex
        jsr ts_pc
        mvw r0, ts_e
        rts
@s:     mvw r0, ts_s
        rts
@hi:    lda ts_m                        ; after it : forwards -> the piece under's start
        cmp #1
        bne @en
        ldx ts_l
        cpx ts_r1
        beq @en
        inx
        jsr ts_pc
        mvw r0, ts_s
        rts
@en:    mvw r0, ts_e
        rts

; delete the cell selection : its column's bytes in [lo, hi), the lines from the last up ; the cursor at lo ; rewrap
tbl_seldel:
        jsr sel_range
        mvw ts_lo, dl_lo
        mvw ts_hi, dl_hi
        mvw r0, anchor
        jsr line_of
        jsr ts_row
        lda #2                          ; (one undo step)
        sta jr_blk
        ldx ts_r1
@ln:    stx ts_l
        jsr ts_pc                       ; [max(s, lo), min(e, hi))
        lda ts_s
        cmp ts_lo
        lda ts_s+1
        sbc ts_lo+1
        bcs :+
        mvw ts_s, ts_lo
:       lda ts_hi
        cmp ts_e
        lda ts_hi+1
        sbc ts_e+1
        bcs :+
        mvw ts_e, ts_hi
:       lda ts_s
        cmp ts_e
        lda ts_s+1
        sbc ts_e+1
        bcs @nx
        mvw rp_a, ts_s
        mvw rp_b, ts_e
        lda #0
        sta rp_n
        jsr replace
@nx:    ldx ts_l
        cpx ts_r0
        beq @dn
        dex
        jmp @ln
@dn:    lda #0
        sta jr_blk
        mvw cursor, ts_lo
        jsr clear_selection
        lda #0
        sta tb_ins
        ocall OV_FIX, tbl_fix
        rts

; Copy (3) / Cut (2) of a cell selection : its column's bytes in [lo, hi) to the clipboard (cut : then deleted)
; -> tb_done = 1 : done here (no cell selection : 0)
tbl_copy:
        sta ts_m
        lda #0
        sta tb_done
        jsr tbl_selc
        bpl :+
        rts
:       inc tb_done
        jsr sel_range
        mvw ts_lo, dl_lo
        mvw ts_hi, dl_hi
        mvw r0, anchor
        jsr line_of
        jsr ts_row
        lda #0
        sta ts_n
        sta ts_n+1
        sta ts_k
        ldx ts_r0
@ln:    stx ts_l
        jsr ts_pc
@b:     lda ts_s                        ; s < e : a byte, if lo <= s < hi
        cmp ts_e
        lda ts_s+1
        sbc ts_e+1
        bcs @nx
        lda ts_s
        cmp ts_lo
        lda ts_s+1
        sbc ts_lo+1
        bcc @sk
        lda ts_s
        cmp ts_hi
        lda ts_s+1
        sbc ts_hi+1
        bcs @sk
        mvw r0, ts_s
        jsr tget
        ldx ts_k
        sta UBUF,x
        inc ts_k
        incw ts_n
        lda ts_k
        cmp #UBN
        bne @sk
        jsr ts_fl
@sk:    incw ts_s
        jmp @b
@nx:    ldx ts_l
        inx
        cpx ts_r1
        beq @ln
        bcc @ln
        jsr ts_fl
        lda ts_n                        ; the clipboard : its length, the styles at both ends
        ora ts_n+1
        beq @x
        mvw r0, ts_lo
        jsr style_before
        sta clip_st
        mvw r0, ts_hi
        jsr style_before
        sta clip_end
        lda #0
        sta clip_m0
        mvw cliplen, ts_n
        lda #0
        sta cliplen+2
        lda ts_m                        ; cut : then the bytes go
        cmp #2
        bne @x
        jmp tbl_seldel
@x:     rts
; the ts_k bytes of UBUF to the clipboard at c_base + ts_n - ts_k
ts_fl:  lda ts_k
        beq @x
        sta r2
        lda #0
        sta r2+1
        lda ts_n
        sec
        sbc ts_k
        sta ts_o
        lda ts_n+1
        sbc #0
        sta ts_o+1
        ld24 c_base                     ; (ld24 takes X)
        lda ts_o
        ldy ts_o+1
        jsr add24w
        ldw r0, UBUF
        lda #$90
        jsr reu_move
        lda #0
        sta ts_k
@x:     rts
; HOME / END (26d home_end ; 26f-U : in a table's cell : its start, then its end)
home_end:
        mvw r0, cursor
        jsr line_of
        jsr tb_isc
        bne he_n
        jmp tbl_home
he_n:
        lda LSL,x
        cmp cursor
        bne @st
        lda LSH,x
        cmp cursor+1
        bne @st
        lda LSL+1,x                     ; e = lstart[i+1], one back unless the last line
        sta r0
        lda LSH+1,x
        sta r0+1
        inx
        cpx nlines
        bcs @c
        dex
        lda r0
        cmp LSL,x
        bne @dec
        lda r0+1
        cmp LSH,x
        beq @c
@dec:   decw r0
@c:     jsr canonical
        mvw cursor, r0
        rts
@st:    lda LSL,x
        sta cursor
        lda LSH,x
        sta cursor+1
        rts


; HOME in a cell : its start (after the $BF before the cursor) ; already there : its end (before the next $BF / CR)
tbl_home:
        mvw r0, cursor
@b:     decw r0
        jsr tget
        cmp #TB_CELL
        bne @b
        incw r0
        lda r0
        cmp cursor
        bne @s
        lda r0+1
        cmp cursor+1
        bne @s
@e:     jsr tget                        ; at the start : to the end
        cmp #TB_CELL
        beq @s
        cmp #13
        beq @s
        lda r0
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @s
        incw r0
        jmp @e
@s:     mvw cursor, r0
        rts


; the style of a cell selection (OV_STY) : piece A from the row's last line up, clipped to [r0, r1) -> r0, r1 ; C = 1 : no more
tbl_pcn:
        sta ts_k
        mvw ts_lo, r0
        mvw ts_hi, r1
        jsr tbl_selc
        bpl :+
        jmp @no
:       mvw r0, anchor
        jsr line_of
        jsr ts_row
        lda ts_r1
        sec
        sbc ts_k
        bcc @n2
        cmp ts_r0
        bcc @n2
        tax
        jsr ts_pc
        lda ts_s                        ; s = max(s, lo), e = min(e, hi) (empty : s = e)
        cmp ts_lo
        lda ts_s+1
        sbc ts_lo+1
        bcs :+
        mvw ts_s, ts_lo
:       lda ts_hi
        cmp ts_e
        lda ts_hi+1
        sbc ts_e+1
        bcs :+
        mvw ts_e, ts_hi
:       lda ts_e
        cmp ts_s
        lda ts_e+1
        sbc ts_s+1
        bcs :+
        mvw ts_e, ts_s
:       mvw r0, ts_s
        mvw r1, ts_e
        clc
        rts
@no:
@n2:    sec
        rts
; the style (OV_STY apply_style_a, its settings made) on a cell selection : piece by piece, the row's last line first ;
; then the whole selection again
tbl_sty:
        mvw ts_lo2, dl_lo
        mvw ts_hi2, dl_hi
        mvw ts_dl, doclen
        lda #2                          ; (one undo step : the pieces a block)
        sta jr_blk
        lda #0
        sta ts_kk
@pl:    mvw r0, ts_lo2
        mvw r1, ts_hi2
        lda ts_kk
        jsr tbl_pcn
        bcs @pd
        inc ts_kk
        lda r0                          ; (an empty piece : nothing)
        cmp r1
        bne :+
        lda r0+1
        cmp r1+1
        beq @pl
:       ocall OV_STY, as_gp             ; (r0, r1 : as_a, as_b)
        jmp @pl
@pd:    lda #0
        sta jr_blk
        mvw anchor, ts_lo2
        lda ts_hi2
        clc
        adc doclen
        tax
        lda ts_hi2+1
        adc doclen+1
        tay
        txa
        sec
        sbc ts_dl
        sta cursor
        tya
        sbc ts_dl+1
        sta cursor+1
        jmp cursor_moved
ts_lo2: .word 0
ts_hi2: .word 0
ts_dl:  .word 0
ts_kk:  .byte 0
; (26f-U : here for the room ; ocall) C = 1 if the selection's global anchor is in the window (26d sel_in_window)
sel_in: lda anchor
        and anchor+1
        cmp #$FF
        beq @y
        ld24 agl
        cp24 win_base
        bcc @n
        sb24 win_base
        lda a24+2
        bne @n
        lda doclen
        cmp a24
        lda doclen+1
        sbc a24+1
        bcc @n
@y:     sec
        rts
@n:     clc
        rts
; before a selection is deleted (delete_selection) : C = 1 and dl_lo, dl_hi when it may go - no table code in it, or
; both its ends outside the tables (whole tables) ; else the message, C = 0. (A selection in one cell : its own code.)
tbl_selok:
        jsr sel_range
        mvw r0, dl_lo                   ; any table code in it ?
@f:     lda r0
        cmp dl_hi
        lda r0+1
        sbc dl_hi+1
        bcs @ok
        jsr tget
        cmp #TB_BORD
        beq @t
        cmp #TB_CELL
        beq @t
        incw r0
        jmp @f
@t:     mvw r0, dl_lo                   ; both ends : not inside a table
        jsr ts_in
        bcs @no
        mvw r0, dl_hi
        jsr ts_in
        bcs @no
@ok:    sec
        rts
@no:    lda #MSG_TSEL
        ocall OV_DLG, dlg_show
        clc
        rts
; C = 1 if r0 is inside a table : on a table line past its start, or at the start of a table line under another one
ts_in:  lda r0                          ; (the document's end : outside)
        cmp doclen
        bne :+
        lda r0+1
        cmp doclen+1
        bne :+
        clc
        rts
:       jsr line_of
        stx ts_l
        lda r0
        cmp LSL,x
        bne @p
        lda r0+1
        cmp LSH,x
        bne @p
        dex                             ; at a line start : inside when both this line and the one above are table lines
        cpx #$FF
        beq @n
        jsr ts_tbl
        bne @n
        ldx ts_l
        cpx nlines
        bcs @n
        jsr ts_tbl
        bne @n
        sec
        rts
@p:     jsr ts_tbl                      ; past the start of a table line
        bne @n
        sec
        rts
@n:     clc
        rts
ts_tbl: jsr tb_isc                      ; Z = 1 : line X is a table line
        beq :+
        jsr tb_isb
:       rts
; the cursor's row : its first content line's global place ; another one than before : rewrapped (tbl_fix)
; tbl_rowin, then the cursor's place worked out for tbh_cur's cache (cur_cx, cur_cw, cg_l as they were : the cursor
; on the screen is the old one still) : the cursor drawn after a step needs no overlay call of its own
; pos_at on a content line (tbl_pos) ; from move_vertical also tb_post2's work for that place (r0 : the cursor it
; gets) : one overlay call a step up or down ; tbh_post then skips it (tb_fast)
tbl_psc:
        jsr tbl_pos
        lsr tb_mv
        bcc @x
        lda r0
        pha
        lda r0+1
        pha
        lda cursor
        pha
        lda cursor+1
        pha
        mvw cursor, r0
        jsr tbl_rwc
        pla
        sta cursor+1
        pla
        sta cursor
        pla
        sta r0+1
        pla
        sta r0
        lda #1
        sta tb_fast
@x:     rts
tbl_rwc:
        jsr tbl_rowin
        jsr tb_curt                     ; (X = the cursor's line)
        bne @x
        lda cg_l
        pha
        stx cg_l
        ldx #2
:       lda cur_cx,x
        pha
        dex
        bpl :-
        jsr tbl_cur
        ldx #0
:       lda cur_cx,x
        sta tc_vx,x
        pla
        sta cur_cx,x
        inx
        cpx #3
        bne :-
        pla
        sta cg_l
        ldx #3
:       lda doclen,x
        sta tc_key,x
        dex
        bpl :-
@x:     rts
tbl_rowin:
        jsr tb_curt                     ; the cursor's cell : its row's global start, its column (none : out of the tables)
        beq :+
        lda #$FF
        sta cr_c
        jmp @ck
:       mvw r0, cursor
        jsr line_of
        stx tr_y
@u:     dex                             ; up to the row's first content line
        cpx #$FF
        beq @f
        jsr tb_isc
        beq @u
@f:     inx
        stx tr_x
        stx tr_r0
@d:     inx                             ; the row's last content line
        cpx nlines
        bcs :+
        jsr tb_isc
        beq @d
:       dex
        stx tr_r1
        ld24 win_base                   ; (ld24 takes X)
        ldx tr_x
        lda LSL,x
        ldy LSH,x
        jsr add24w
        ldx #2
:       lda a24,x
        sta cr_g,x
        dex
        bpl :-
        ldx tr_y                        ; the column : the $BF before the cursor in its line
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF
        sta cr_c
@c:     lda r0
        cmp cursor
        lda r0+1
        sbc cursor+1
        bcs @ck
        jsr tget
        cmp #TB_CELL
        bne :+
        inc cr_c
:       incw r0
        jmp @c
@ck:    lda cl_on                       ; another cell than the watched one : that one's table worked out when it is a
        bne :+                          ; formula cell or its text changed
        jmp @nw
:
        lda cr_c
        cmp cl_c
        bne @df
        ldx #2
:       lda cr_g,x
        cmp cw_g,x
        bne @df
        dex
        bpl :-
        jmp @rw                         ; (the same cell)
@df:    lda #0
        sta cl_on
        ldx #2                          ; its row in the window : the line
:       lda cw_g,x
        sta a24,x
        dex
        bpl :-
        sb24 win_base
        lda a24+2
        beq :+
        jmp @nw
:
        lda a24
        cmp doclen
        lda a24+1
        sbc doclen+1
        bcc :+
        jmp @nw
:
        mvw r0, a24
        jsr line_of
        stx tr_y
        lda cl_fm                       ; a formula cell, or its row's text changed (the checksum)
        bne @calc
        jsr cl_sum
        lda cs_v
        cmp cl_dl
        bne @calc
        lda cs_v+1
        cmp cl_dl+1
        bne :+
        jmp @nw
:
@calc:  ldx #2                          ; its row in the window : the line
:       lda cw_g,x
        sta a24,x
        dex
        bpl :-
        sb24 win_base
        lda a24+2
        bne @nw
        lda a24
        cmp doclen
        lda a24+1
        sbc doclen+1
        bcs @nw
        lda tr_y
        ocall OV_FILE, calc_at
        jmp tbl_rowin                   ; (the places moved : the cursor's cell again)
@nw:    jsr cc_draw                     ; (the old cursor cell's row : its formula hidden again)
        lda cr_c                        ; the cursor's cell watched now (out of the tables : none)
        cmp #$FF
        bne :+
        lda #$FF
        sta tb_cr0
        rts
:       sta cl_c
        sta tb_ccol
        lda tr_x
        sta tb_cr0
        sta ow_r0
        lda tr_r1
        sta ow_r1
        jsr cl_isf                      ; a formula cell ? (fix56 : before its drawing : only such a row is drawn again)
        sta cl_fm
        jsr cc_draw0
        ldx #2
:       lda cr_g,x
        sta cw_g,x
        dex
        bpl :-
        lda #1
        sta cl_on
        ldx tr_x
        jsr cl_sum
        mvw cl_dl, cs_v
@rw:    ldx #2                          ; another row : rewrapped (a loaded row's long cells)
:       lda cr_g,x
        cmp tr_g,x
        bne @n
        dex
        bpl :-
        rts
@n:     ldx #2
:       lda cr_g,x
        sta tr_g,x
        dex
        bpl :-
        lda #0                          ; (fix58 : no rewrap here : the opening's and a font change's pass did all
        sta tb_ins                      ;  the rows ; an edited row : tbh_post)
        mvw r0, cursor                  ; (the row's text as it is now : a change from here)
        jsr line_of
@u2:    dex
        cpx #$FF
        beq :+
        jsr tb_isc
        beq @u2
:       inx
        jsr cl_sum
        mvw cl_dl, cs_v
        rts
; cs_v = a checksum of the row whose first content line is X (its content lines' bytes)
cl_sum: lda #0
        sta cs_v
        sta cs_v+1
@ln:    stx cs_x
        jsr tb_isc
        bne @x
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
@b:     jsr tget
        pha
        asl cs_v                        ; v = v * 2 (+ its top bit) + the byte
        rol cs_v+1
        bcc :+
        inc cs_v
:       pla
        clc
        adc cs_v
        sta cs_v
        bcc :+
        inc cs_v+1
:       lda (p0),y                      ; (tget : the byte at p0)
        incw r0
        cmp #13
        bne @b
        ldx cs_x
        inx
        cpx nlines
        bcc @ln
@x:     rts
cs_v:   .word 0
cs_x:   .byte 0
; the rows of the old cursor cell (ow_r0 .. ow_r1) drawn again ; cc_draw0 : the new one's (tr_r0 .. tr_r1)
cc_draw:
        ldx ow_r0
        cpx #$FF
        beq @x
        ldy ow_r1
        lda #$FF
        sta ow_r0
        sta tb_cr0
        lda cl_fm                       ; (fix56 : the old cell no formula : nothing shown differently, no drawing - it
        beq @x                          ; made every step through a table stall)
        cpx nlines
        bcs @x
        cpy nlines
        bcc :+
        ldy nlines
        dey
:       jmp draw_lines
@x:     rts
cc_draw0:
        lda cl_fm
        beq :+
        ldx tr_r0
        ldy tr_r1
        jmp draw_lines
:       rts
ow_r0:  .byte $FF
ow_r1:  .byte 0
; A = 1 (Z = 0) : the cursor's cell is a formula cell (Return)
ret_isf:
        mvw r0, cursor
        jsr line_of
        stx tr_y
        lda LSL,x                       ; its column
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF
        sta cl_c
@c:     lda r0
        cmp cursor
        lda r0+1
        sbc cursor+1
        bcs @r
        jsr tget
        cmp #TB_CELL
        bne :+
        inc cl_c
:       incw r0
        jmp @c
@r:     ldx tr_y                        ; its row's first line
@u:     dex
        cpx #$FF
        beq :+
        jsr tb_isc
        beq @u
:       inx
        stx tr_x
        jsr cl_isf
        pha
        lda #0                          ; (the watched cell : read again by tbl_rowin)
        sta cl_on
        pla
        rts
; A = 1 : the watched cell's piece on its row's first line starts with '=' (past style markers)
cl_isf: ldx tr_x
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF
        sta hc_k
@p:     jsr tget
        incw r0
        cmp #13
        beq @no
        cmp #TB_CELL
        bne @p
        inc hc_k
        lda hc_k
        cmp cl_c
        bne @p
@m:     jsr tget
        incw r0
        cmp #'='
        beq @y
        cmp #$21                        ; (markers and spaces before it)
        bcc @m
        cmp #$C0
        bcs @m
@no:    lda #0
        rts
@y:     lda #1
        rts
cr_g:   .res 3
cr_c:   .byte 0
cw_g:   .res 3
cl_c:   .byte 0
cl_fm:  .byte 0
cl_dl:  .word 0
tr_y:   .byte 0
; a click at r0 (ms_text) : on a formula cell's '#' : that cell opened (its formula drawn) ; elsewhere than the
; opened cell : it is closed
tbl_hclick:
        mvw hc_p, r0
        jsr line_of
        jsr tb_isc
        beq :+
        jmp @cl                         ; (not in a table : closed)
:
        stx hc_x
@u:     dex                             ; the row's first line
        jsr tb_isc
        beq @u
        inx
        stx hc_r0
        ldx hc_x                        ; the column : the $BF before r0 in its line
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF                        ; (tget takes Y)
        sta hc_c
@c:     lda r0
        cmp hc_p
        lda r0+1
        sbc hc_p+1
        bcs @cd
        jsr tget
        cmp #TB_CELL
        bne :+
        inc hc_c
        mvw hc_s, r0                    ; (its $BF)
:       incw r0
        jmp @c
@cd:    ldx hc_r0                       ; the opened cell itself : kept
        cpx tb_fr0
        bne @h
        lda hc_c
        cmp tb_fcol
        beq @x
@h:     ldx hc_r0                       ; a formula cell (its piece on the row's first line starts with '=') : opened
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF
        sta hc_k
@p:     jsr tget                        ; to its $BF
        incw r0
        cmp #13
        beq @cj
        cmp #TB_CELL
        bne @p
        inc hc_k
        lda hc_k
        cmp hc_c
        bne @p
@m:     jsr tget                        ; its first character (past style markers)
        cmp #'='
        beq @op
        incw r0
        cmp #$21                        ; (markers and spaces before it)
        bcc @m
        cmp #$C0
        bcs @m
@cj:    jmp @cl
@op:
        jsr tbl_rowout                  ; the old one closed, this one opened
        ldx hc_r0
        stx tb_fr0
@e:     inx                             ; its last line
        cpx nlines
        bcs :+
        jsr tb_isc
        beq @e
:       dex
        stx tb_fr1
        lda hc_c
        sta tb_fcol
        ldx tb_fr0
        ldy tb_fr1
        jsr draw_lines
@x:     mvw r0, hc_p
        rts
@cl:    jsr tbl_rowout
        mvw r0, hc_p
        rts
hc_p:   .word 0
hc_s:   .word 0
hc_x:   .byte 0
hc_r0:  .byte 0
hc_c:   .byte 0
hc_k:   .byte 0
; the old row (tb_fr0 .. tb_fr1) redrawn without its formulas ; tb_fr0 = $FF
tbl_rowout:
        ldx tb_fr0
        bmi @x
        ldy tb_fr1
        lda #$FF
        sta tb_fr0
        sta tr_g+2                      ; (back into the same row later : another row then - drawn again)
        cpx nlines
        bcs @x
        cpy nlines
        bcc :+
        ldy nlines
        dey
:       jsr draw_lines
@x:     rts
tr_g:   .res 3
tr_x:   .byte 0
tr_r0:  .byte 0
tr_r1:  .byte 0
; Edit menu (A : 2 cut, 3 copy, 4 paste) in a table -> C = 1 : done here ; else A kept, C = 0
tbl_ecmd:
        sta ts_a
        cmp #4
        bne @c
        jsr tb_curt
        bne @n
        ocall OV_TB2, tbl_paste
        sec
        rts
@c:     cmp #2
        beq :+
        cmp #3
        bne @n
:       jsr tbl_copy
        lda tb_done
        beq @n
        sec
        rts
@n:     lda ts_a
        clc
        rts
tb_done: .byte 0
ts_a:   .byte 0
ts_r0:  .byte 0
ts_r1:  .byte 0
ts_l:   .byte 0
ts_m:   .byte 0
ts_k:   .byte 0
ts_s:   .word 0
ts_e:   .word 0
ts_p:   .word 0
ts_lo:  .word 0
ts_hi:  .word 0
ts_n:   .word 0
ts_o:   .word 0
        .segment "CODE"

; ======================================================================================
; OV_FIX (26f-U) : the row rewrap, its own overlay (room for long rows)
; ======================================================================================
        .segment "OV_FIX"
; ---------------- the row of the cursor rewrapped (after a key that changed it) ----------------
TFB     = 680                           ; the cells' text : at most so many bytes (more : the row left as it is)
NBS     = 870                           ; (fix47) the new row : the text and its codes, K lines x (n + 1) ; more : left
TFL     = 24                            ; a cell : at most so many lines (the last : the rest, clipped)
tbl_fix:
        jsr tb_curt
        beq :+
        rts
:       stx tf_r0                       ; the row : its content lines tf_r0 .. tf_r1
@up:    ldx tf_r0
        dex
        cpx #$FF                        ; (fix47 : line 0 in the row : its top above the window, not whole : left)
        beq @part
        jsr tb_isc
        bne @dn
        stx tf_r0
        jmp @up
@dn:    ldx tf_r0
        stx tf_r1
@d1:    ldx tf_r1
        inx
        cpx nlines                      ; (fix47 : the window ends in the row : its other lines still in the REU, left ;
        bcs @part                       ; a big document. tbl_rowin tries again at the next key)
        jsr tb_isc
        bne @rg
        stx tf_r1
        jmp @d1
@part:  lda #$FF                        ; (A = $FF : not done)
        rts
@rg:    ldx tf_r0
        jsr tbl_geom
        lda #0                          ; the cells' texts : cell c of every line, one after the other
        sta tf_len
        sta tf_len+1
        lda #$FF
        sta tf_cc
        sta tf_c
@cel:   inc tf_c
        lda tf_c
        cmp tc_n
        bcc :+
        jmp @wrap
:       tax
        lda tf_len
        sta tf_csl,x
        lda tf_len+1
        sta tf_csh,x
        lda tf_r0
        sta tf_l
@ln:    ldx tf_l                        ; the piece of cell tf_c on line tf_l
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF
        sta tf_k
@bf:    jsr tget
        cmp #13
        bne :+
        jmp @pn
:
        cmp #TB_CELL
        bne :+
        inc tf_k
        lda tf_k
        cmp tf_c
        beq @pc
:       incw r0
        jmp @bf
@pc:    incw r0                         ; r0 : the piece's start
        lda cursor                      ; the cursor in it ?
        cmp r0
        lda cursor+1
        sbc r0+1
        bcc @cp
        lda tf_cc
        bpl @cp
        mvw tf_ps, r0
@cp:    jsr tget
        cmp #13
        beq @pe
        cmp #TB_CELL
        beq @pe
        ldx tf_len+1                    ; (full : leave the row as it is)
        cpx #>TFB
        bcc :+
        ldx tf_len
        cpx #<TFB
        bcc :+
        rts
:       ldy tf_len
        pha
        lda #<CTB
        clc
        adc tf_len+1
        sta p1+1
        pla
        jsr tf_put
        incw r0
        jmp @cp
@pe:    lda tf_cc                       ; the cursor at the piece's end or inside : cell, offset
        bpl @pn
        lda cursor
        cmp r0
        lda cursor+1
        sbc r0+1
        bcs @pn0
        lda cursor                      ; (before the piece's start : not this one)
        cmp tf_ps
        lda cursor+1
        sbc tf_ps+1
        bcc @pn
        jmp @in
@pn0:   lda cursor                      ; cursor <= r0 (the end) and >= the start
        cmp r0
        bne @pn
        lda cursor+1
        cmp r0+1
        bne @pn
        lda cursor
        cmp tf_ps
        lda cursor+1
        sbc tf_ps+1
        bcc @pn
@in:    lda tf_c                        ; offset = len - (r0 - cursor)
        sta tf_cc
        sec
        lda r0
        sbc cursor
        sta tf_ct
        lda r0+1
        sbc cursor+1
        sta tf_ct+1
        sec
        lda tf_len
        sbc tf_ct
        sta tf_ct
        lda tf_len+1
        sbc tf_ct+1
        sta tf_ct+1
@pn:    lda #$FF                        ; (the next line's piece : a fresh start)
        sta tf_ps+1
        inc tf_l
        lda tf_l
        cmp tf_r1
        beq :+
        bcs @ce
:       jmp @ln
@ce:    ldx tf_c
        lda tf_len
        sta tf_cel,x
        lda tf_len+1
        sta tf_ceh,x
        jmp @cel
@wrap:  lda #1                          ; each cell's lines : greedy, the spaces at the line's end
        sta tf_K
        lda #0
        sta tf_c
@wc:    jsr tf_wrapc
        ldx tf_c
        lda tf_kc,x
        cmp tf_K
        bcc :+
        sta tf_K
:       inc tf_c
        lda tf_c
        cmp tc_n
        bne @wc
        lda tf_r1                       ; more than 5 lines (and more than before) : the cell is full
        sec
        sbc tf_r0
        clc
        adc #1
        sta tf_K0
        lda tb_ins                      ; (not typed or pasted - a column added, a row loaded : any height)
        beq @emit
        lda tf_K
        cmp #TFL
        bcc @emit
        cmp tf_K0
        beq @emit
        bcc @emit
        jmp tf_full
@emit:  mvw tf_x, tf_len                 ; (fix47) the new row in NB : the text + K x (n + 1) codes ; too big : left
        ldx tc_n
@nb:    lda tf_x
        clc
        adc tf_K
        sta tf_x
        bcc :+
        inc tf_x+1
:       dex
        bpl @nb
        lda tf_x
        cmp #<(NBS+1)
        lda tf_x+1
        sbc #>(NBS+1)
        bcc :+
        jmp @part
:       jmp tf_emit

; A -> CTB + tf_len (p1 high set by the caller), tf_len + 1
tf_put: ldy #0
        pha
        lda #<CTB
        clc
        adc tf_len
        sta p1
        lda #>CTB
        adc tf_len+1
        sta p1+1
        pla
        sta (p1),y
        inc tf_len
        bne :+
        inc tf_len+1
:       rts

; the lines of cell tf_c : tf_kc (1..9), breaks tf_bk (offsets in CTB, lo / hi), index tf_c * 10 + j
tf_wrapc:
        ldx tf_c
        lda #0                          ; inner width = 4 w - 6 (16 bit)
        sta tf_in+1
        lda tc_wd,x
        asl a
        rol tf_in+1
        asl a
        rol tf_in+1
        sec
        sbc #6
        sta tf_in
        bcs :+
        dec tf_in+1
:
        lda tf_mul,x
        sta tf_bi                       ; c * (TFL + 1)
        lda tf_csl,x
        sta tf_s
        lda tf_csh,x
        sta tf_s+1
        lda tf_cel,x
        sta tf_e
        lda tf_ceh,x
        sta tf_e+1
        ldx tf_r0                       ; 26f-U : the style at the row's start (bold : wider letters, as drawn)
        lda LSTY,x
        sta tf_st
        lda #0
        sta tf_j
        ldy tf_bi                       ; the first break : the start
        lda tf_s
        sta tf_bkl,y
        lda tf_s+1
        sta tf_bkh,y
@line:  inc tf_j
        lda tf_j
        cmp #TFL                        ; (the last line : all the rest - the breaks have TFL + 1 places a cell)
        bcc :+
        lda tf_bi
        clc
        adc #TFL
        tay
        lda tf_e
        sta tf_bkl,y
        lda tf_e+1
        sta tf_bkh,y
        jmp @done
:
        lda #0
        sta tf_x
        sta tf_x+1
        lda #$FF
        sta tf_lb+1
        mvw tf_i, tf_s
        lda tf_j                        ; (the cell's first line : does it start with '=' ?)
        cmp #1
        bne @ch
        lda #0
        sta tf_eq
        jsr tf_lt
        bcs @ch
        mvw tf_q, tf_i                  ; (past the style markers at its start)
@q:     jsr tf_get
        cmp #$20
        bcc :+
        cmp #$C0
        bcc @q1
:       jsr mk_dec                      ; (a marker : its style counts)
        bcc :+
        sta tf_st
:       incw tf_i
        jmp @q
@q1:    tax                             ; (mvw takes A)
        mvw tf_i, tf_q
        cpx #'='
        bne @ch
        inc tf_eq
@ch:    jsr tf_lt                       ; i < e ?
        bcc :+
        jmp @end
:
        jsr tf_get
        sta tf_ch
        jsr mk_dec
        bcc :+
        sta tf_st                       ; (26f-U : a marker : the style from here)
        bcs @nx
:       ldx tf_st                       ; (26f-U : was 0 : bold measured narrow, its end clipped ; A kept by mk_dec ; a control code : 0 wide)
        jsr cwidth
        sta tf_w
        lda tf_ch
        cmp #' '
        bne @nsp
        jsr tf_addw                     ; a space : on this line, a break after it
        incw tf_i
        mvw tf_lb, tf_i
        lda tf_j                        ; (26f-U : a formula cell "=result =formula" : the result alone on its line)
        cmp #1
        bne :+
        lda tf_eq
        bne @end
:       jmp @ch
@nsp:   lda tf_i                        ; too wide (and not the line's first character) : break
        cmp tf_s
        bne :+
        lda tf_i+1
        cmp tf_s+1
        beq @fit
:       lda tf_x                        ; x + w > inner : break
        clc
        adc tf_w
        tax
        lda tf_x+1
        adc #0
        cmp tf_in+1
        bcc @fit
        bne @brk
        cpx tf_in
        beq @fit
        bcs @brk
@fit:   jsr tf_addw
@nx:    incw tf_i
        jmp @ch
@brk:   lda tf_lb+1                     ; after the last space, else here
        cmp #$FF
        beq @end
        mvw tf_i, tf_lb
@end:   ldy tf_bi
        tya
        clc
        adc tf_j
        tay
        lda tf_i
        sta tf_bkl,y
        lda tf_i+1
        sta tf_bkh,y
        mvw tf_s, tf_i
        jsr tf_lt                       ; more text : another line
        bcs @done
        jmp @line
@done:  ldx tf_c
        lda tf_j
        sta tf_kc,x
        rts
tf_lt:  lda tf_i                        ; C = 0 : tf_i < tf_e
        cmp tf_e
        lda tf_i+1
        sbc tf_e+1
        rts
tf_addw:
        lda tf_x
        clc
        adc tf_w
        sta tf_x
        bcc :+
        inc tf_x+1
:       rts

; the new row into NB : tf_K lines, each : n x ($BF + the piece) + CR ; the new cursor ; then the changed middle replaced
tf_emit:
        lda #0
        sta tf_n
        sta tf_n+1
        lda #$FF
        sta tf_nc+1
        lda #0
        sta tf_j
@ln:    lda #0
        sta tf_c
@cl:    lda #TB_CELL
        jsr tf_out
        ldx tf_c                        ; this cell's line j : [bk(j), bk(j+1)) if j < k
        lda tf_mul,x
        clc
        adc tf_j
        tay
        ldx tf_c
        lda tf_j
        cmp tf_kc,x
        bcc :+
        jmp @nc
:
        lda tf_bkl,y
        sta tf_i
        lda tf_bkh,y
        sta tf_i+1
        lda tf_bkl+1,y
        sta tf_e
        lda tf_bkh+1,y
        sta tf_e+1
        lda tf_c                        ; the cursor's cell : here if bk(j) <= t < bk(j+1), or t = bk(j+1) on its last line
        cmp tf_cc
        bne @cp
        lda tf_ct
        cmp tf_i
        lda tf_ct+1
        sbc tf_i+1
        bcc @cp
        lda tf_ct
        cmp tf_e
        lda tf_ct+1
        sbc tf_e+1
        bcc @hit
        lda tf_ct
        cmp tf_e
        bne @cp
        lda tf_ct+1
        cmp tf_e+1
        bne @cp
        ldx tf_c
        lda tf_j
        clc
        adc #1
        cmp tf_kc,x
        bne @cp
@hit:   lda tf_ct                       ; new cursor = n + (t - bk(j))
        sec
        sbc tf_i
        sta tf_nc
        lda tf_ct+1
        sbc tf_i+1
        sta tf_nc+1
        clc
        lda tf_nc
        adc tf_n
        sta tf_nc
        lda tf_nc+1
        adc tf_n+1
        sta tf_nc+1
@cp:    lda tf_i
        cmp tf_e
        lda tf_i+1
        sbc tf_e+1
        bcs @nc
        jsr tf_get
        jsr tf_out
        incw tf_i
        jmp @cp
@nc:    inc tf_c
        lda tf_c
        cmp tc_n
        beq :+
        jmp @cl
:
        lda #13
        jsr tf_out
        inc tf_j
        lda tf_j
        cmp tf_K
        beq :+
        jmp @ln
:
        ; the old row : [A, B)
        ldx tf_r0
        lda LSL,x
        sta tf_A
        lda LSH,x
        sta tf_A+1
        ldx tf_r1
        inx
        lda LSL,x
        sta tf_B
        lda LSH,x
        sta tf_B+1
        cpx nlines
        bcc :+
        mvw tf_B, doclen
:       lda tf_nc+1                     ; the new cursor (none found : the old one)
        cmp #$FF
        bne :+
        sec
        lda cursor
        sbc tf_A
        sta tf_nc
        lda cursor+1
        sbc tf_A+1
        sta tf_nc+1
:       clc
        lda tf_nc
        adc tf_A
        sta tf_nc
        lda tf_nc+1
        adc tf_A+1
        sta tf_nc+1
        ; the common start and end
        sec                             ; old length
        lda tf_B
        sbc tf_A
        sta tf_ol
        lda tf_B+1
        sbc tf_A+1
        sta tf_ol+1
        lda #0
        sta tf_p
        sta tf_p+1
@pre:   lda tf_p                        ; p < min(n, old) and new[p] == old[p]
        cmp tf_n
        lda tf_p+1
        sbc tf_n+1
        bcs @pd
        lda tf_p
        cmp tf_ol
        lda tf_p+1
        sbc tf_ol+1
        bcs @pd
        jsr tf_nb
        sta tf_ch
        clc
        lda tf_A
        adc tf_p
        sta r0
        lda tf_A+1
        adc tf_p+1
        sta r0+1
        jsr tget
        cmp tf_ch
        bne @pd
        incw tf_p
        jmp @pre
@pd:    lda tf_p                        ; the same text : only the cursor
        cmp tf_n
        bne @suf
        lda tf_p+1
        cmp tf_n+1
        bne @suf
        lda tf_p
        cmp tf_ol
        bne @suf
        lda tf_p+1
        cmp tf_ol+1
        bne @suf
        jmp tf_cur
@suf:   lda #0                          ; s : new[n-1-s] == old[ol-1-s], p + s < min(n, old)
        sta tf_s
        sta tf_s+1
@sl:    clc
        lda tf_p
        adc tf_s
        sta tf_i
        lda tf_p+1
        adc tf_s+1
        sta tf_i+1
        lda tf_i
        cmp tf_n
        lda tf_i+1
        sbc tf_n+1
        bcs @sd
        lda tf_i
        cmp tf_ol
        lda tf_i+1
        sbc tf_ol+1
        bcs @sd
        sec                             ; new[n - 1 - s]
        lda tf_n
        sbc tf_s
        sta tf_i
        lda tf_n+1
        sbc tf_s+1
        sta tf_i+1
        decw tf_i
        lda tf_i
        ldx tf_i+1
        sta tf_e
        stx tf_e+1
        jsr tf_nbi
        sta tf_ch
        sec                             ; old[ol - 1 - s]
        lda tf_B
        sbc tf_s
        sta r0
        lda tf_B+1
        sbc tf_s+1
        sta r0+1
        decw r0
        jsr tget
        cmp tf_ch
        bne @sd
        incw tf_s
        jmp @sl
@sd:    clc                             ; replace [A + p, B - s) by new[p, n - s), 255 bytes at a time
        lda tf_A
        adc tf_p
        sta rp_a
        lda tf_A+1
        adc tf_p+1
        sta rp_a+1
        sec
        lda tf_B
        sbc tf_s
        sta rp_b
        lda tf_B+1
        sbc tf_s+1
        sta rp_b+1
        sec                             ; m = n - s - p
        lda tf_n
        sbc tf_s
        sta tf_m
        lda tf_n+1
        sbc tf_s+1
        sta tf_m+1
        sec
        lda tf_m
        sbc tf_p
        sta tf_m
        lda tf_m+1
        sbc tf_p+1
        sta tf_m+1
        lda #<NB
        clc
        adc tf_p
        sta rp_src
        lda #>NB
        adc tf_p+1
        sta rp_src+1
        lda #2                          ; (all the pieces : one block in the journal, one undo)
        sta jr_blk
@ch:    lda tf_m+1                      ; this piece : min(m, 255)
        bne @255
        lda tf_m
        jmp :+
@255:   lda #255
:       sta rp_n
        jsr replace
        sec
        lda tf_m
        sbc rp_n
        sta tf_m
        lda tf_m+1
        sbc #0
        sta tf_m+1
        ora tf_m
        beq tf_cur
        clc                             ; the next piece : inserted after this one
        lda rp_a
        adc rp_n
        sta rp_a
        sta rp_b
        lda rp_a+1
        adc #0
        sta rp_a+1
        sta rp_b+1
        clc
        lda rp_src
        adc rp_n
        sta rp_src
        bcc @ch
        inc rp_src+1
        jmp @ch
tf_cur: lda #0
        sta jr_blk
        mvw cursor, tf_nc
        jmp cursor_moved
; NB[tf_p] -> A ; NB[tf_i] -> A ; CTB[tf_i] -> A
tf_nb:  lda tf_p
        ldx tf_p+1
        clc
        adc #<NB
        sta p1
        txa
        adc #>NB
        jmp tf_ixh
tf_get: lda #<CTB
        ldx #>CTB
        bne tf_ix
tf_nbi: lda #<NB
        ldx #>NB
tf_ix:  clc
        adc tf_i
        sta p1
        txa
        adc tf_i+1
tf_ixh: sta p1+1
        ldy #0
        lda (p1),y
        rts
; A -> NB + tf_n
tf_out: pha
        lda #<NB
        clc
        adc tf_n
        sta p1
        lda #>NB
        adc tf_n+1
        sta p1+1
        pla
        ldy #0
        sta (p1),y
        incw tf_n
        rts
; the cell would need a 6th line : the typed character goes, "Cell full"
tf_full:
        lda tb_ins                      ; (a deletion never fills a cell)
        beq @x
        mvw rp_b, cursor
        sec
        lda cursor
        sbc tb_ins
        sta rp_a
        sta cursor
        lda cursor+1
        sbc #0
        sta rp_a+1
        sta cursor+1
        lda #0
        sta rp_n
        sta tb_ins
        jsr replace
        jsr cursor_moved
        lda #MSG_CELL
        ocall OV_DLG, dlg_show
@x:     rts

tf_r0:  .byte 0
tf_r1:  .byte 0
tf_c:   .byte 0
tf_cc:  .byte 0                         ; the cursor's cell, its offset in the cell's text
tf_ct:  .word 0
tf_ps:  .word 0
tf_l:   .byte 0
tf_k:   .byte 0
tf_K:   .byte 0
tf_K0:  .byte 0
tf_len: .word 0
tf_in:  .word 0
tf_bi:  .byte 0
tf_eq:  .byte 0
tf_q:   .word 0
tf_j:   .byte 0
tf_x:   .word 0
tf_w:   .byte 0
tf_ch:  .byte 0
tf_st:  .byte 0                         ; 26f-U : the style in force (cwidth : bold 1 wider)
tf_s:   .word 0
tf_e:   .word 0
tf_i:   .word 0
tf_lb:  .word 0
tf_n:   .word 0
tf_nc:  .word 0
tf_A:   .word 0
tf_B:   .word 0
tf_ol:  .word 0
tf_p:   .word 0
tf_m:   .word 0
tf_csl: .res 10
tf_csh: .res 10
tf_cel: .res 10
tf_ceh: .res 10
tf_kc:  .res 10
tf_mul: .byte 0, 25, 50, 75, 100, 125, 150, 175, 200, 225
tf_bkl: .res 250
tf_bkh: .res 250
CTB:    .res TFB
NB:     .res NBS                        ; (fix47 : was TFB + 16 : a tall row's codes ran past it, onto the text)
        .segment "CODE"
