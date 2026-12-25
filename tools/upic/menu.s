; ======================================================================================
; Menus (26d run_menu / do_menu) : drop-down panels, mouse and keyboard, key names, '*' marks.
; The columns under the panel are saved to the REU (bank 0, $4000) and put back on closing.
; ======================================================================================
M_FILE  = 0
M_EDIT  = 1
M_STYLE = 2
M_COLOR = 3
M_ALIGN = 4
M_PRINT = 5
M_TABLE = 6                             ; 26f-U
M_HELP  = 7
MN_ROW  = 10
MN_Y0   = 11
        .segment "OV_MENU"
.scope mnu
        .include "uidraw.inc"
.endscope

; A = menu, X = 1 : opened from the keyboard. Returns after the chosen command was done.
menu_run:
        sta mn_m
        lda menu_kbd
        sta mn_kb
@again: jsr mn_open
        jsr mn_loop
        jsr mn_close
        lda mn_next                     ; left / right : the next menu
        beq @go
        sec
        sbc #1
        sta mn_m
        lda #0
        sta mn_next
        lda #1
        sta mn_kb
        jmp @again
@go:    lda mn_ch
        bmi @x
        sta mn_i
        jsr mn_off                      ; (greyed : nothing)
        bcs @x
        lda mn_m                        ; the commands : OV_DLG (the room here) ; the menu and the recent files' count
        sta mn_j
        lda mn_rc
        sta mn_j+1
        lda mn_ch
        ocall OV_DLG, do_menu
@x:     rts

; 26f-U : C = 1 : item mn_i of menu mn_m is not for this document (d_cl 1 Markdown : bold, italic only ; 2 plain text : no
; formatting, no tables, no images ; Show plain text fixed on for a text file)
mn_off:
        lda d_cl
        beq @no
        ldx mn_m
        cpx #M_COLOR
        beq @yes
        cpx #M_ALIGN
        beq @yes
        cpx #M_TABLE
        beq @yes
        ldy mn_i
        cpx #M_EDIT
        bne @s
        cpy #11
        beq @yes
@no:    clc
        rts
@s:     cpx #M_STYLE
        bne @p
        cmp #2
        beq @yes
        cpy #3
        rts
@p:     cpx #M_HELP
        bne @no
        cpy #5
        bne @no
        lda d_fmt
        cmp #2
        bne @no
@yes:   sec
        rts

; ---------------- geometry, save, draw ----------------
mn_open:
        jsr ptr_hide
        lda mn_m                        ; File : New, Open, the recent files (26d), the rest - built by OV_FILE
        bne @nf
        ocall OV_FILE, fc_rows
        sta mn_rc
        ldw r0, MFBUF
        ldw r1, $0300
        ldw r2, 256
        lda #3
        sta t0
        lda #$91
        jsr dma
        lda #0
@nf:    lda mn_m                        ; the item list
        asl
        tax
        lda mn_lists,x
        sta mn_l
        lda mn_lists+1,x
        sta mn_l+1
        lda #0                          ; count and width : text + key + 30
        sta mn_n
        sta mn_w
        sta mn_w+1
        mvw p1, mn_l
@cnt:   ldy #0
        lda (p1),y
        cmp #$FF
        beq @cd
        mvw p0, p1
        jsr mnu::use_ufont
        lda #0
        sta g_st
        jsr mnu::utextw
        mvw mn_t, r1
        jsr mn_skip                     ; to the key string
        mvw p0, p1
        jsr kc_w
        lda r1
        clc
        adc mn_t
        sta r1
        lda r1+1
        adc mn_t+1
        sta r1+1
        lda r1
        clc
        adc #30
        sta r1
        bcc @c1
        inc r1+1
@c1:    lda r1
        cmp mn_w
        lda r1+1
        sbc mn_w+1
        bcc @c2
        mvw mn_w, r1
@c2:    jsr mn_skip                     ; to the next item
        inc mn_n
        jmp @cnt
@cd:    lda mn_w
        and #$FE
        sta mn_w
        ldx mn_m                        ; x0 = title x - 4, inside the screen
        lda menu_x,x
        sec
        sbc #4
        sta mn_x
        lda menu_xh,x
        sbc #0
        sta mn_x+1
        lda mn_x                        ; x0 + w + 2 <= 2*FIXC
        clc
        adc mn_w
        sta mn_t
        lda mn_x+1
        adc mn_w+1
        sta mn_t+1
        lda mn_t
        cmp #<(2*FIXC-2)
        lda mn_t+1
        sbc #>(2*FIXC-2)
        bcc @xo
        lda #<(2*FIXC-2)
        sec
        sbc mn_w
        sta mn_x
        lda #>(2*FIXC-2)
        sbc mn_w+1
        sta mn_x+1
@xo:    lda mn_n                        ; height = n * 10 + 4
        asl
        sta mn_h
        asl
        asl
        clc
        adc mn_h
        adc #4
        sta mn_h
        lda mn_x+1                      ; columns to save : x0 - 4 .. x0 + w + 2 (title and shadow)
        lsr
        lda mn_x
        ror
        sec
        sbc #4
        bcs @s0
        lda #0
@s0:    sta mn_c0
        lda mn_x
        clc
        adc mn_w
        sta mn_t
        lda mn_x+1
        adc mn_w+1
        lsr
        lda mn_t
        ror
        clc
        adc #2
        cmp #FIXC
        bcc @s1
        lda #FIXC-1
@s1:    sta mn_c1
        lda #$90
        jsr mn_cols
        jsr mn_title                    ; the title : white on black
        ldw r0, 0                       ; the panel : shadow, black frame, white face
        lda mn_x
        clc
        adc #2
        sta r0
        lda mn_x+1
        adc #0
        sta r0+1
        mvw r1, mn_w
        lda #MN_Y0+2
        sta t1
        lda mn_h
        sta t2
        lda #C_DGRY
        jsr mnu::box
        mvw r0, mn_x
        mvw r1, mn_w
        lda #MN_Y0
        sta t1
        lda mn_h
        sta t2
        lda #C_BLACK
        jsr mnu::box
        jsr mn_inner
        lda #C_WHITE
        jsr mnu::box
        lda #$FF                        ; the items (none lit yet)
        sta mn_hv
        lda #0
        sta mn_i
@it:    lda mn_i
        cmp mn_n
        beq @dn
        jsr mn_item
        inc mn_i
        bne @it
@dn:    lda #$FF
        sta mn_hv
        lda #0
        sta mn_dragged
        lda mn_kb
        beq @x
        lda #0                          ; keyboard : the first item lit
        jsr mn_hover
@x:     jsr mnu::font_restore
        jmp ptr_refresh                 ; (mn_hover showed it already : a second one on top would leave the first behind)

mn_inner:                               ; r0..t2 = the face inside the frame
        lda mn_x
        clc
        adc #1
        sta r0
        lda mn_x+1
        adc #0
        sta r0+1
        lda mn_w
        sec
        sbc #2
        sta r1
        lda mn_w+1
        sbc #0
        sta r1+1
        lda #MN_Y0+1
        sta t1
        lda mn_h
        sec
        sbc #2
        sta t2
        rts

; the title of menu mn_m, highlighted
mn_title:
        ldx mn_m
        lda menu_x,x
        sec
        sbc #4
        sta r0
        lda menu_xh,x
        sbc #0
        sta r0+1
        lda menu_x+1,x
        sec
        sbc #8
        sec
        sbc r0
        sta r1
        lda #0
        sta r1+1
        lda #0
        sta t1
        lda #10
        sta t2
        lda #C_BLACK
        jsr mnu::box
        jsr mnu::use_ufont
        lda #C_WHITE
        jsr pen
        ldx mn_m
        lda menu_x,x
        sta g_x
        lda menu_xh,x
        sta g_x+1
        lda #1
        sta t1
        lda #0
        sta g_st
        txa
        asl
        tax
        lda mn_names,x
        sta p0
        lda mn_names+1,x
        sta p0+1
        jmp mnu::utext
mn_names: .word mt1, mt2, mt3, mt4, mt5, mt6, mt8, mt7
mt1:    .byte "File", 0
mt2:    .byte "Edit", 0
mt3:    .byte "Style", 0
mt4:    .byte "Color", 0
mt5:    .byte "Align", 0
mt6:    .byte "Print", 0
mt7:    .byte "Prefs", 0
mt8:    .byte "Table", 0

; item mn_i : background (white, or the theme colour when lit), mark, text, key name
mn_item:
        jsr mn_iy                       ; t1 = row top
        lda #MN_ROW
        sta t2
        lda mn_x
        clc
        adc #2
        sta r0
        lda mn_x+1
        adc #0
        sta r0+1
        lda mn_w
        sec
        sbc #4
        sta r1
        lda mn_w+1
        sbc #0
        sta r1+1
        lda #C_WHITE
        ldx mn_i
        cpx mn_hv
        bne @bg0
        lda #C_ACT
        bne @bg
@bg0:
@bg:    sta kc_bg
        jsr mnu::box
        jsr mnu::use_ufont
        lda #C_BLACK                    ; the Color menu : each name as that colour shows in the text (theme)
        ldx mn_m
        cpx #3
        bne @pn
        lda theme
        asl
        asl
        asl
        ora mn_i
        tax
        lda inkc,x
@pn:    pha
        jsr mn_off                      ; 26f-U : not for this document's format : grey
        pla
        bcc @pe
        lda #C_MGRY
@pe:    jsr pen
        lda #0
        sta g_st
        jsr mn_iy
        inc t1
        lda mn_i                        ; the item's strings
        jsr mn_find
        jsr mn_mark                     ; '*' : the state
        bcc @nm
        lda mn_x
        clc
        adc #5
        sta g_x
        lda mn_x+1
        adc #0
        sta g_x+1
        ldw p0, s_mstar
        jsr mnu::utext
@nm:    lda mn_x
        clc
        adc #12
        sta g_x
        lda mn_x+1
        adc #0
        sta g_x+1
        mvw p0, p1
        jsr mnu::utext
        jsr mn_skip
        mvw p0, p1                      ; the key : 26d key caps, right aligned
        jsr kc_w
        lda mn_x
        clc
        adc mn_w
        sta g_x
        lda mn_x+1
        adc mn_w+1
        sta g_x+1
        lda g_x
        sec
        sbc #6
        sta g_x
        bcs @k1
        dec g_x+1
@k1:    lda g_x
        sec
        sbc r1
        sta g_x
        lda g_x+1
        sbc r1+1
        sta g_x+1
        jmp kc_draw

; ---------------- key caps (26d kwid / kdraw) : rounded caps, a 3x5 font inside, '+' between them ----------------
; the width of the key string p0 -> r1
kc_w:   ldy #0
        sty r1
        sty r1+1
        sty kc_in
@l:     lda (p0),y
        beq @x
        iny
        cmp #'+'
        bne @c
        lda #6
        jsr kc_add
        lda #0
        sta kc_in
        beq @l
@c:     ldx kc_in
        bne @c2
        inc kc_in
        pha
        lda #3
        jsr kc_add
        pla
@c2:    cmp #181                        ; (the left arrow : 5 pixels)
        bne @c3
        lda #6
        .byte $2C
@c3:    lda #4
        jsr kc_add
        jmp @l
@x:     rts
kc_add: clc
        adc r1
        sta r1
        bcc @x
        inc r1+1
@x:     rts

; the key string p0 at g_x, t1 (the cap's top)
kc_draw:
        lda #0
        sta kc_i
@seg:   ldy kc_i
        lda (p0),y
        bne @s1
        rts
@s1:    cmp #'+'
        bne @cap
        lda #C_MGRY                     ; + : 3 x 3
        sta kc_c
        ldx #1
        ldy #3
        jsr kc_px
        ldx #2
        jsr kc_px
        ldx #3
        jsr kc_px
        ldx #2
        ldy #2
        jsr kc_px
        ldy #4
        jsr kc_px
        inc kc_i
        lda #6
        jmp @adv
@cap:   ldy kc_i                        ; the cap's width : 3 + 4 per char (6 for the arrow)
        lda #3
        sta kc_wd
@cw:    lda (p0),y
        beq @cwe
        cmp #'+'
        beq @cwe
        ldx #4
        cmp #181
        bne @cw1
        ldx #6
@cw1:   txa
        clc
        adc kc_wd
        sta kc_wd
        iny
        bne @cw
@cwe:   lda g_x                         ; the cap : rows 1-5 full, rows 0 and 6 without the corners
        sta r0
        lda g_x+1
        sta r0+1
        lda kc_wd
        sta r1
        lda #0
        sta r1+1
        lda #C_DGRY                     ; (black on a dark row)
        ldx kc_bg
        cpx #C_DGRY
        bne @cc
        lda #C_BLACK
@cc:    sta kc_cc
        inc t1
        lda #5
        sta t2
        lda kc_cc
        jsr mnu::box
        dec t1
        incw r0
        dec r1
        dec r1
        lda #1
        sta t2
        lda kc_cc
        jsr mnu::box
        lda t1
        clc
        adc #6
        sta t1
        lda kc_cc
        jsr mnu::box
        lda t1
        sec
        sbc #6
        sta t1
        lda #2                          ; the glyphs (white) from x + 2
        sta kc_gx
        lda #C_WHITE
        sta kc_c
@gl:    ldy kc_i
        lda (p0),y
        bne *+5
        jmp @ge
        cmp #'+'
        bne *+5
        jmp @ge
        inc kc_i
        cmp #181
        bne @g3
        lda #0                          ; the arrow : 5 x 5
        sta kc_r
@ar:    ldx kc_r
        lda kc_arr,x
        sta kc_b
        lda #0
        sta kc_cx
@ab:    asl kc_b
        bcc @an
        lda kc_gx
        clc
        adc kc_cx
        tax
        ldy kc_r
        iny
        jsr kc_px
@an:    inc kc_cx
        lda kc_cx
        cmp #5
        bne @ab
        inc kc_r
        lda kc_r
        cmp #5
        bne @ar
        lda #6
        bne @gn
@g3:    ldx #0                          ; a 3 x 5 glyph : 15 bits, row 0 first
@gf:    cmp kg_ch,x
        beq @gg
        inx
        cpx #kg_n
        bne @gf
        lda #4                          ; (not in the font : a gap)
        bne @gn
@gg:    txa
        asl
        tax
        lda kg_bits,x
        sta kc_b
        lda kg_bits+1,x
        sta kc_b+1
        asl kc_b                        ; the top bit (15) is not used
        rol kc_b+1
        lda #1
        sta kc_r
@gr:    lda #0
        sta kc_cx
@gc:    asl kc_b
        rol kc_b+1
        bcc @gz
        lda kc_gx
        clc
        adc kc_cx
        tax
        ldy kc_r
        jsr kc_px
@gz:    inc kc_cx
        lda kc_cx
        cmp #3
        bne @gc
        inc kc_r
        lda kc_r
        cmp #6
        bne @gr
        lda #4
@gn:    clc
        adc kc_gx
        sta kc_gx
        jmp @gl
@ge:    lda kc_wd
@adv:   clc
        adc g_x
        sta g_x
        bcc @a2
        inc g_x+1
@a2:    jmp @seg
; a pixel : g_x + X, t1 + Y, colour kc_c
kc_px:  stx kc_t
        sty kc_t+1
        txa
        clc
        adc g_x
        sta r0
        lda g_x+1
        adc #0
        sta r0+1
        lda kc_t+1
        clc
        adc t1
        pha
        lda t1
        sta kc_t1
        pla
        sta t1
        lda #1
        sta r1
        sta t2
        lda #0
        sta r1+1
        lda kc_c
        jsr mnu::box
        lda kc_t1
        sta t1
        ldx kc_t
        ldy kc_t+1
        rts
kg_ch:  .byte "ACDEFHILMOPRSTU123456789=N/0W"
kg_n = * - kg_ch
kg_bits: .word $2BED, $3923, $6B6E, $79A7, $79A4, $5BED, $7497, $4927, $5FED, $2B6A, $6BA4, $6BAD, $388E, $7492, $5B6F
        .word $2C97, $62A7, $628E, $5BC9, $798E, $39AA, $7292, $2AAA, $2ACE, $0E38, $6B6D, $12A4, $7B6F, $5BFD
kc_arr: .byte $20, $40, $F8, $40, $20   ; (rows 0-4 of the arrow, 5 bits from the left)
kc_in:  .byte 0
kc_bg:  .byte 0
kc_cc:  .byte 0
kc_i:   .byte 0
kc_c:   .byte 0
kc_wd:  .byte 0
kc_gx:  .byte 0
kc_cx:  .byte 0
kc_r:   .byte 0
kc_b:   .word 0
kc_t:   .word 0
kc_t1:  .byte 0
mn_iy:  lda mn_i                        ; t1 = MN_Y0 + 2 + i*10
        asl
        sta t1
        asl
        asl
        clc
        adc t1
        adc #MN_Y0+2
        sta t1
        rts
; p1 = strings of item A
mn_find:
        sta mn_t
        mvw p1, mn_l
@l:     lda mn_t
        beq @x
        jsr mn_skip
        jsr mn_skip
        dec mn_t
        jmp @l
@x:     rts
; p1 past the current 0-terminated string
mn_skip:
        ldy #0
@l:     lda (p1),y
        iny
        cmp #0
        bne @l
        tya
        clc
        adc p1
        sta p1
        bcc @x
        inc p1+1
@x:     rts
; C = 1 : item mn_i of mn_m has a '*' (26d run_menu marks)
mn_mark:
        lda mn_m
        cmp #M_STYLE
        bne @c
        lda mn_i
        cmp #4
        bcs @nn
        jsr has_selection
        bcc *+5
        jmp @n
        lda mn_i
        bne @s1
        lda style                       ; Plain : no style
        and #7
        bne @nn
@yy:    sec
        rts
@nn:    clc
        rts
@s1:    tax
        lda style
        and mn_bit-1,x
        bne @yy
        beq @nn
@c:     cmp #M_COLOR
        bne @a
        jsr has_selection
        bcc :+
        jmp @n
:
        lda style
        and #$40
        beq @c0
        lda style
        lsr
        lsr
        lsr
        and #7
        bpl @cc
@c0:    lda #0
@cc:    cmp mn_i
        beq @y
        bne @n
@a:     cmp #M_ALIGN
        bne @e
        mvw r0, cursor
        jsr line_of
        jsr line_geom
        lda ln_al
        cmp mn_i
        beq @y
        bne @n
@e:     ldx mn_i
        cmp #M_HELP                     ; (26f-U : Prefs)
        bne @n
        lda d_small                     ; Small font, Fixed width : bits 0, 1
        cpx #7
        beq @f1
        cpx #8
        bne @h0
        lsr
@f1:    and #1
        bpl @nz
@h0:    lda sp_on
        cpx #9
        beq @nz
        lda overwrite
        cpx #10
        beq @nz
        lda snd_off                     ; Key click : on when 0
        cpx #2
        beq @z
        lda ss_rr                       ; Soft scroll : on when RR
        eor #RR
        cpx #3
        beq @z
        lda hun_on
        cpx #1
        beq @nz
        lda au_off                      ; Autosave : on when 0
        cpx #11
        beq @z
        cpx #5                          ; Show plain text : on, or a text file
        bne @n
        lda d_cl                        ; (0, 1, 2 -> 0, 0, 1)
        lsr
@nz:    cmp #1                          ; (C = 1 : not 0)
        rts
@z:     cmp #1                          ; (0 : on - the cpx above changed Z)
        bcc @y
@n:     clc
        rts
@y:     sec
        rts
mn_bit: .byte 1, 2, 4

; hover A (or $FF) : the old and the new row redrawn
mn_hover:
        cmp mn_hv
        beq @x
        pha
        jsr ptr_hide
        lda mn_hv
        sta mn_i
        pla
        sta mn_hv
        lda mn_i
        bmi @n
        jsr mn_item
@n:     lda mn_hv
        bmi @d
        sta mn_i
        jsr mn_item
@d:     jsr mnu::font_restore
        jsr ptr_show
@x:     rts

; save ($90) / restore ($91) the columns mn_c0 .. mn_c1 (REU bank 0, $4000 + i * 256)
mn_cols:
        sta mn_cmd
        lda mn_c0
        sta mn_c
@l:     ldx mn_c
        lda #0
        sta r0
        lda COLHI,x
        sta r0+1
        lda #0                          ; REU bank 1 from $0000 (bank 0 from $4000 ran into the overlays at $8000)
        sta r1
        lda #1
        sta t0
        txa
        sec
        sbc mn_c0
        sta r1+1
        ldw r2, 256
        lda mn_cmd
        jsr dma
        lda mn_c
        cmp mn_c1
        beq @x
        inc mn_c
        bne @l
@x:     rts

mn_close:
        jsr ptr_hide
        lda #$91
        jsr mn_cols
        jmp ptr_show

; ---------------- the modal loop ----------------
mn_loop:
        lda #$FF
        sta mn_ch
        lda m_btn                       ; opened by a click : wait for the release first
        sta mn_btn
@l:     jsr ptr_refresh
        jsr wait_frame
        ldx kq_h                        ; keys (matrix index, modifiers)
        cpx kq_t
        bne *+5
        jmp @mouse
        lda KEYQ,x
        sta mn_k
        lda KEYQ+KQN,x
        sta mn_km
        inx
        txa
        and #KQN-1
        sta kq_h
        lda mn_k
        cmp #63                         ; RUN/STOP : closed
        bne @k1
        rts
@k1:    cmp #7                          ; CRSR down (Shift : up)
        bne @k2
        lda #1
        sta mn_kb
        lda mn_km
        and #1
        bne @up
        lda mn_hv
        clc
        adc #1
        cmp mn_n
        bcc @hv
        lda #0
        jmp @hv
@up:    lda mn_hv
        beq @last
        bmi @last
        sec
        sbc #1
        jmp @hv
@last:  lda mn_n
        sec
        sbc #1
@hv:    jsr mn_hover
        jmp @l
@k2:    cmp #2                          ; CRSR right (Shift : left) : the next menu
        bne @k3
        lda mn_km
        and #1
        bne @lt
        lda mn_m
        clc
        adc #1
        cmp #MENUS
        bcc @nx
        lda #0
        beq @nx
@lt:    lda mn_m
        bne @lt1
        lda #MENUS
@lt1:   sec
        sbc #1
@nx:    clc
        adc #1
        sta mn_next
        rts
@k3:    cmp #1                          ; RETURN / SPACE : the lit item
        beq @ch
        cmp #60
        beq *+5
        jmp @l
@ch:    lda mn_hv
        bpl *+5
        jmp @l
        sta mn_ch
        rts
@mouse: lda m_y                         ; over the panel : that row
        sec
        sbc #MN_Y0+2
        bcc @out
        ldx #0
@dv:    cmp #MN_ROW
        bcc @dd
        sbc #MN_ROW
        inx
        bne @dv
@dd:    cpx mn_n
        bcs @out
        lda m_x
        sec
        sbc mn_x
        tay
        lda m_x+1
        sbc mn_x+1
        bne @out
        cpy mn_w
        bcs @out
        txa
        jmp @in
@out:   lda mn_kb                       ; (keyboard mode keeps its row)
        bne @btn
        lda #$FF
@in:    ldx mn_kb
        bne @btn
        jsr mn_hover
@btn:   lda m_btn                       ; a click : the item, or outside : closed
        cmp mn_btn
        beq @lj
        sta mn_btn
        cmp #0
        beq @rel
        lda mn_hv                       ; a new press : the lit item ($FF : closed)
        sta mn_ch
        rts
@rel:   lda mn_dragged                  ; released over an item after dragging from the title
        beq @lj
        lda mn_hv
        bmi @lj
        sta mn_ch
        rts
@lj:    lda m_btn
        beq @lj2
        lda mn_hv
        bmi @lj2
        lda #1
        sta mn_dragged
@lj2:   jmp @l

; ---------------- the commands (26d do_menu) ----------------

; ---------------- texts : item, key name (0-terminated), $FF at the end ----------------
mn_lists: .word MFBUF, ml_edit, ml_style, ml_color, ml_align, ml_print, ml_table, ml_help
MFBUF   = $CF00                         ; the File list with the recent files (OV_FILE builds it ; above this overlay)
ml_edit:  .byte "Undo", 0, "RESTORE", 0, "Redo", 0, "SHIFT+RESTORE", 0, "Cut", 0, "F6", 0, "Copy", 0, "F2", 0
          .byte "Paste", 0, "F4", 0, "Select all", 0, "CTRL+A", 0, "Find...", 0, "CTRL+F", 0, "Find next", 0, "F8", 0
          .byte "Delete forward", 0, "HOME", 0, "Line start / end", 0, "SHIFT+HOME", 0, "Tab (4 spaces)", 0, "CTRL+I", 0
          .byte "Insert image...", 0, 0, "Learn word", 0, "CTRL+W", 0, $FF
ml_style: .byte "Plain", 0, 0, "Bold", 0, "F3", 0, "Italic", 0, "F5", 0, "Underline", 0, "F7", 0, "RVS on", 0, "CTRL+9", 0
          .byte "RVS off", 0, "CTRL+0", 0, $FF
ml_color: .byte "Black", 0, "CTRL+1", 0, "White", 0, "CTRL+2", 0, "Red", 0, "CTRL+3", 0, "Cyan", 0, "CTRL+4", 0
          .byte "Purple", 0, "CTRL+5", 0, "Green", 0, "CTRL+6", 0, "Blue", 0, "CTRL+7", 0, "Yellow", 0, "CTRL+8", 0, $FF
ml_align: .byte "Left", 0, "C=+F1", 0, "Centre", 0, "C=+F3", 0, "Right", 0, "C=+F5", 0, "Justify", 0, "C=+F7", 0, $FF
ml_print: .byte "Graphics", 0, "CTRL+P", 0, "Text", 0, 0, "Wide text", 0, 0, "U: Eject page", 0, 0, $FF
ml_table: .byte "Insert table...", 0, 0, "Row above", 0, 0, "Row below", 0, 0, "Delete row", 0, 0, "Column left", 0, 0
          .byte "Column right", 0, 0, "Delete column", 0, 0, "Delete table", 0, 0, "Recalculate", 0, 0, $FF
ml_help:  .byte "About PlumE", 0, 0, "HUN / C64 keys", 0, "C=+SPACE", 0, "Key click", 0, 0, "Soft scroll", 0, 0, "Screen position...", 0, 0, "Show plain text", 0, 0
          .byte "Themes", 0, "CTRL+", 181, 0, "Small font", 0, 0, "Fixed width", 0, 0, "Spelling", 0
ml_spl:   .byte "  ", 0                  ; (files.s spl_lbl : the language)
          .byte "Overwrite", 0, "SHIFT+DEL", 0, "Autosave", 0, 0, $FF
s_mstar:  .byte "*", 0
mn_m:   .byte 0
mn_kb:  .byte 0
mn_next: .byte 0
mn_ch:  .byte 0
mn_n:   .byte 0
mn_rc:  .byte 0
mn_i:   .byte 0
mn_hv:  .byte 0
mn_w:   .word 0
mn_h:   .byte 0
mn_x:   .word 0
mn_t:   .word 0
mn_l:   .word 0
mn_c0:  .byte 0
mn_c1:  .byte 0
mn_c:   .byte 0
mn_cmd: .byte 0
mn_k:   .byte 0
mn_km:  .byte 0
mn_btn: .byte 0
mn_dragged: .byte 0
        .segment "CODE"

        .segment "OV_DLG"
; ---------------- the commands (26d do_menu ; 26f-U : here, the room in OV_MENU) ----------------
do_menu:                                ; (26f-U, OV_DLG : A = the item, mn_j = the menu, mn_j+1 = the recent files' count)
        pha
        lda mn_j+1
        sta dm_rc
        lda mn_j
        asl
        tax
        lda mn_cmds,x
        sta mn_j
        lda mn_cmds+1,x
        sta mn_j+1
        pla
        jmp (mn_j)
mn_cmds: .word cm_file, cm_edit, cm_style, cm_color, cm_align, cm_print, cm_table, cm_help
cm_print:
        ora #$50                        ; (straight to the command : the File menu's renumbering is not for it)
        bne cf_f
cm_file:
        cmp #2                          ; New, Open ; the recent files : 8 + k ; the rest moved up by their count
        bcc cf_f
        sec
        sbc #2
        cmp dm_rc
        bcs @r
        adc #8
        bne cf_f
@r:     sec
        sbc dm_rc
        clc
        adc #2
cf_f:   ldx #CM_FILE
; command A in the overlay of row X
cm_go:  pha
        lda cm_tab,x
        sta oc_n
        ldy cm_tab+2,x
        lda cm_tab+1,x
        tax
        pla
        jmp ovl_call
cm_table:                               ; 26f-U : the table commands (OV_TB2)
        ldx #CM_TBL
        bne cm_go
cm_color:
        ora #$40
        ldx #CM_COL
        bne cm_go
cm_align:
        ldx #CM_ALI
        bne cm_go
cm_style:                               ; (26f-U : the commands in OV_STY, the room here for the Table menu)
        ldx #CM_STY
        bne cm_go
cm_help:                                ; (26f-U : in OV_UI)
        ldx #CM_HLP
        bne cm_go
cm_edit:
        ldx #CM_ED
        cmp #6
        bcc cm_go
        ldx #CM_FD
        cmp #6
        beq cm_go
        ldx #CM_FN
        cmp #7
        beq cm_go
        cmp #12                         ; Learn word (spl_cmd 14)
        bne @k
        lda #14
        ldx #CM_SPL
        bne cm_go
@k:     tax                             ; delete forward, line start / end, tab, insert image : as keys
        lda ek_tab-8,x
        sta key
        lda #0
        sta key_m
        ldx #CM_KEY
        bne cm_go
ek_tab: .byte $94, $13, $09, $F9
dm_rc:  .byte 0
.macro cmrow name, n, target
name = * - cm_tab
        .byte n
        .word target
.endmacro
cm_tab:
        cmrow CM_FILE, OV_FILE, file_cmd
        cmrow CM_TBL, OV_TB2, tbl_cmd
        cmrow CM_COL, OV_STY, apply_style_a
        cmrow CM_ALI, OV_STY, set_align_a
        cmrow CM_STY, OV_STY, style_cmd
        cmrow CM_HLP, OV_UI, help_cmd
        cmrow CM_ED, OV_DOC2, edit_cmd
        cmrow CM_FD, OV_FIND, find_dialog
        cmrow CM_FN, OV_FIND, find_next
        cmrow CM_SPL, OV_FILE, spl_cmd
        cmrow CM_KEY, OV_ED, handle_pet
        .segment "CODEG"
d_cl:   .byte 0                         ; 26f-U : 0 every format, 1 Markdown (bold, italic), 2 plain text (Show plain text, a text file)
d_fmt:  .byte 0                         ; the document's format : 0 PLM (new), 1 RTF, 2 text, 3 Markdown
        .segment "CODEF"
pf_snap: .byte $FF                      ; 26f-U : the Prefs snapshot (ix_tick) ; $FF : take it anew
