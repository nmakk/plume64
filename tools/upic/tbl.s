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
        ldy #0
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
        .segment "CODE"
