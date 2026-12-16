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
@e:     lda tc_wd,x
        asl a
        asl a
        clc
        adc tc_el,x
        sta tc_el+1,x
        lda tc_eh,x
        adc #0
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

cur_hide:                               ; (from view2.s : the room in CODEB)
        lda cur_on
        beq @x
        jsr cur_xor
        lda #0
        sta cur_on
@x:     rts

tick:   jsr cur_show                    ; (from ms.s / view2.s : the room in CODED / CODEB)
        jsr ptr_refresh
        jsr wait_frame
        jsr cur_hide
        jsr scroll_step
        uidirty UI_THUMB
        rts
cur_show:
        lda cur_on
        bne @x
        lda cur_vis
        beq @x
        jsr cur_geom
        stx cur_cl
        jsr cur_xor
        lda #1
        sta cur_on
@x:     rts

; X = a line -> Z = 1 : a table content line ($BF) ; X kept (Y, p0 not)
tb_isc: cpx nlines
        bcs @n
        jsr tb_first
        cmp #TB_CELL
        rts
@n:     lda #1
        rts
; X = a line -> Z = 1 : a table border line ($BE) ; X kept
tb_isb: cpx nlines
        bcs @n
        jsr tb_first
        cmp #TB_BORD
        rts
@n:     lda #1
        rts
; Z = 1 : the cursor on a table content line
tb_curt:
        mvw r0, cursor
        jsr line_of
        jmp tb_isc
; after a key : a table row edited -> its cells rewrapped (OV_TBL)
tbh_post:
        lda tb_dirty
        beq @x
        lda #0
        sta tb_dirty
        ocall OV_TBL, tbl_fix
@x:     rts
tb_dirty: .byte 0
; the hooks : the table code in OV_TBL
tbh_cur:                                ; cur_geom on a content line : cur_cx, cur_cw, X = the line
        ocall OV_TBL, tbl_cur
        ldx cg_l
        rts
tbh_pos:                                ; pos_at on content line X : r0 (pa_l is the overlay's own : X goes as A)
        txa
        ocall OV_TBL, tbl_pos
        rts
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

tc_n:   .byte 0                         ; columns
tc_l:   .byte 0
tc_i:   .byte 0                         ; the cell being drawn
tc_k:   .byte 0
tc_r:   .byte 0
tc_v:   .byte 0
tc_w:   .byte 0
tc_y0:  .byte 0
tc_y1:  .byte 0
tc_wd:  .res 10                         ; widths (units)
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
@w:     lda tu_x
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


; ---------------- the keys in a cell (handle_pet, before its own) : A = key ; C = 1 : done here ----------------
tbl_key:
        sta tk_k
        cmp #13                         ; Return : down to the cell's next line (no hard breaks in a cell)
        bne @t
        lda #$11
        sta key
        clc
        rts
@t:     cmp #$09                        ; Tab : the next cell (Shift : the previous one)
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
@dirty: lda #1
        sta tb_dirty
@x:     clc
        rts
@no:    sec
        rts
; C = 1 : a selection with a table code (or a CR) in it : no typing over it
tk_sel: jsr has_selection
        bcc @x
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

; ---------------- the row of the cursor rewrapped (after a key that changed it) ----------------
TFB     = 400                           ; the cells' text, the new row : at most so many bytes
tbl_fix:
        jsr tb_curt
        beq :+
        rts
:       stx tf_r0                       ; the row : its content lines tf_r0 .. tf_r1
@up:    ldx tf_r0
        dex
        cpx #$FF
        beq @dn
        jsr tb_isc
        bne @dn
        stx tf_r0
        jmp @up
@dn:    ldx tf_r0
        stx tf_r1
@d1:    ldx tf_r1
        inx
        jsr tb_isc
        bne @rg
        stx tf_r1
        jmp @d1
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
        lda tf_K
        cmp #6
        bcc @emit
        cmp tf_K0
        beq @emit
        bcc @emit
        jmp tf_full
@emit:  jmp tf_emit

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
        lda tc_wd,x                     ; inner width = 4 w - 6
        asl a
        asl a
        sec
        sbc #6
        sta tf_in
        lda tf_c
        asl a
        sta tf_bi
        asl a
        asl a
        clc
        adc tf_bi
        sta tf_bi                       ; c * 10
        lda tf_csl,x
        sta tf_s
        lda tf_csh,x
        sta tf_s+1
        lda tf_cel,x
        sta tf_e
        lda tf_ceh,x
        sta tf_e+1
        lda #0
        sta tf_j
        ldy tf_bi                       ; the first break : the start
        lda tf_s
        sta tf_bkl,y
        lda tf_s+1
        sta tf_bkh,y
@line:  inc tf_j
        lda tf_j
        cmp #10
        bcc :+
        jmp @done
:
        lda #0
        sta tf_x
        sta tf_x+1
        lda #$FF
        sta tf_lb+1
        mvw tf_i, tf_s
@ch:    lda tf_i                        ; i < e ?
        cmp tf_e
        lda tf_i+1
        sbc tf_e+1
        bcc :+
        jmp @end
:
        jsr tf_get
        sta tf_ch
        jsr mk_dec
        bcs @nx
        lda tf_ch
        cmp #32
        bcc @nx
        ldx #0
        jsr cwidth
        sta tf_w
        lda tf_ch
        cmp #' '
        bne @nsp
        jsr tf_addw                     ; a space : on this line, a break after it
        incw tf_i
        mvw tf_lb, tf_i
        jmp @ch
@nsp:   lda tf_i                        ; too wide (and not the line's first character) : break
        cmp tf_s
        bne :+
        lda tf_i+1
        cmp tf_s+1
        beq @fit
:       lda tf_x
        clc
        adc tf_w
        tax
        lda tf_x+1
        adc #0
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
        lda tf_s                        ; more text : another line
        cmp tf_e
        lda tf_s+1
        sbc tf_e+1
        bcs @done
        jmp @line
@done:  ldx tf_c
        lda tf_j
        sta tf_kc,x
        rts
tf_addw:
        lda tf_x
        clc
        adc tf_w
        sta tf_x
        bcc :+
        inc tf_x+1
:       rts
; CTB[tf_i] -> A
tf_get: lda #<CTB
        clc
        adc tf_i
        sta p1
        lda #>CTB
        adc tf_i+1
        sta p1+1
        ldy #0
        lda (p1),y
        rts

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
        lda tf_c                        ; this cell's line j : [bk(j), bk(j+1)) if j < k
        asl a
        sta tf_bi
        asl a
        asl a
        clc
        adc tf_bi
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
@ch:    lda tf_m+1                      ; this piece : min(m, 255)
        bne @255
        lda tf_m
        jmp :+
@255:   lda #255
:       sta rp_n
        lda #2                          ; (one block in the journal)
        sta jr_blk
        jsr replace
        lda #0
        sta jr_blk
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
tf_cur: mvw cursor, tf_nc
        jmp cursor_moved
; NB[tf_p] -> A ; NB[tf_i] -> A
tf_nb:  lda tf_p
        ldx tf_p+1
        jmp :+
tf_nbi: lda tf_i
        ldx tf_i+1
:       clc
        adc #<NB
        sta p1
        txa
        adc #>NB
        sta p1+1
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
        lda tk_k
        cmp #$20
        bcc @x
        cmp #$14
        beq @x
        mvw rp_b, cursor
        mvw rp_a, cursor
        decw rp_a
        lda #0
        sta rp_n
        jsr replace
        decw cursor
        jsr cursor_moved
        lda #MSG_CELL
        ocall OV_DLG, dlg_show
@x:     rts

tk_k:   .byte 0
tk_a:   .word 0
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
tf_in:  .byte 0
tf_bi:  .byte 0
tf_j:   .byte 0
tf_x:   .word 0
tf_w:   .byte 0
tf_ch:  .byte 0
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
tf_bkl: .res 100
tf_bkh: .res 100
CTB:    .res TFB
NB:     .res TFB+16

tu_x:   .word 0
tu_a:   .word 0
tu_st:  .byte 0
tu_c:   .byte 0
tu_k:   .byte 0
tu_w:   .byte 0
tu_l:   .byte 0
        .segment "CODE"
