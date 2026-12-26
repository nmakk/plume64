; ======================================================================================
; Window chrome (Amiga Workbench 2.0 style) : screen bar with the menus, the window frame,
; close / zoom / depth gadgets, the tool buttons, the scroller and the status fields.
; ======================================================================================
IC_UP   = 190
IC_DN   = 191
IC_AL   = 192                   ; 192..195 : left, centre, right, justify
IC_SIZE = 196
TB_X    = SW-7*15               ; tool buttons : 7 x 15 pixels (separator + 14) up to the right edge of the bar
SB_X    = 2*FIXC+3              ; scroller track x, w
SB_W    = 10
SB_Y0   = 24
SB_H    = 196
KN_X    = SB_X+1
KN_W    = SB_W-2
ST_Y    = BOT0+1                ; status fields

D_BOX   = 1
D_BEV   = 2
D_TXT   = 3
D_CHR   = 4
.macro dbox xx, ww, yy, hh, cc
        .byte D_BOX, <(xx), >(xx), <(ww), >(ww), yy, hh, cc
.endmacro
.macro dbev xx, ww, yy, hh, dn, face
        .byte D_BEV, <(xx), >(xx), <(ww), >(ww), yy, hh, dn, face
.endmacro
.macro dtxt xx, yy, cc, sty, ss
        .byte D_TXT, <(xx), >(xx), yy, cc, sty
        .word ss
.endmacro
.macro dchr xx, yy, cc, chr
        .byte D_CHR, <(xx), >(xx), yy, cc, chr
.endmacro

        .segment "OV_UI"
; draw list at p1
dlist:  ldy #0
        lda (p1),y
        bne @op
        rts
@op:    cmp #D_TXT
        beq @txt
        cmp #D_CHR
        beq @chr
        pha
        ldy #1
        lda (p1),y
        sta r0
        iny
        lda (p1),y
        sta r0+1
        iny
        lda (p1),y
        sta r1
        iny
        lda (p1),y
        sta r1+1
        iny
        lda (p1),y
        sta t1
        iny
        lda (p1),y
        sta t2
        iny
        lda (p1),y
        sta ch_t
        pla
        cmp #D_BOX
        bne @bev
        lda ch_t
        jsr box
        lda #8
        bne @adv
@bev:   iny
        lda (p1),y
        sta t3
        lda ch_t
        jsr bevel
        lda #9
        bne @adv
@txt:   jsr ch_xy
        iny
        lda (p1),y
        sta g_st
        iny
        lda (p1),y
        sta p0
        iny
        lda (p1),y
        sta p0+1
        jsr use_ufont
        jsr utext
        lda #8
        bne @adv
@chr:   jsr ch_xy
        iny
        lda (p1),y
        sta g_ch
        lda #0
        sta g_st
        jsr use_ufont
        lda #COLS
        sta g_clip
        jsr uchar
        lda #6
@adv:   clc
        adc p1
        sta p1
        bcs *+5
        jmp dlist
        inc p1+1
        jmp dlist
ch_xy:  ldy #1                          ; x, y, colour (pen)
        lda (p1),y
        sta g_x
        iny
        lda (p1),y
        sta g_x+1
        iny
        lda (p1),y
        sta t1
        iny
        lda (p1),y
        jsr pen
        ldy #4
        rts
ch_t:   .byte 0

; while the view glides : only the knob (no fonts, the rest waits)
ui_thumbs:
        lda ui_dirty
        and #UI_THUMB
        beq @s
        jsr draw_thumb
        lda ui_dirty
        and #$FF-UI_THUMB
        sta ui_dirty
@s:     ldx d_small                     ; and the line number (drawn only if it changed) : only when the
        dex
        bne @c                          ; status font is already in (no font loads in a glide : they cost frames)
        lda ui_dirty
        and #UI_STAT
        beq @c
        jsr draw_status
        lda ui_dirty
        and #$FF-UI_STAT
        sta ui_dirty
@c:     rts
; requested parts of the chrome (ui_dirty)
u_refresh:
        jsr ptr_hide
        jsr ui_refresh
        jmp ptr_show
ui_refresh:
        lda ui_dirty
        and #UI_TITLE
        beq @t
        jsr draw_title
@t:     lda ui_dirty
        and #UI_TOOLS
        beq @o
        jsr draw_tools
@o:     lda ui_dirty
        and #UI_THUMB
        beq @h
        jsr draw_thumb
@h:     lda ui_dirty
        and #UI_STAT
        beq @s
        jsr draw_status
@s:     lda ui_dirty                    ; (26f-U : the view moved : its tables' formulas once, calc.s)
        and #UI_THUMB
        pha
        lda #0
        sta ui_dirty
        jsr font_restore
        pla
        beq @nc
        jsr cur_hide
        jsr tb_curt                     ; (the cursor out of the tables : once, its list emptied ; then its overlay not needed)
        beq @in
        lda ui_ca
        beq @nc
        lda #0
        sta ui_ca
        beq @ca
@in:    lda #1
        sta ui_ca
@ca:    ocall OV_FILE, calc_auto
@nc:    rts
ui_ca:  .byte 1

; ---------------- the static frame ----------------
draw_chrome:
        ldw p1, frame_list
        jsr dlist
        jsr draw_menubar
        jsr draw_title
        lda #$FF                        ; (all of them, whatever was shown)
        sta tb_shown
        jsr draw_tools
        lda #1                          ; (all the fields, with their frames)
        sta st_force
        jsr draw_status
        jsr font_restore
        jmp draw_thumb

frame_list:
        dbox 0, SW, 0, 10, C_WHITE              ; screen bar
        dbox 0, SW, 10, 1, C_BLACK
        dbox 0, SW, 11, 13, C_ACT               ; window : the bars and the right border (not the text area)
        dbox 0, SW, BOT0, 12, C_ACT
        dbox 2*FIXC, 16, 24, RR, C_ACT
        dbox 0, SW-1, 11, 1, C_WHITE            ; outer highlight : top (the right edge stays black)
        dbox 0, 1, 11, 245, C_WHITE             ; left (to the bottom : the black does not cut it)
        dbox SW-1, 1, 11, 245, C_BLACK          ; outer shadow : right, bottom
        dbox 1, SW-1, 255, 1, C_BLACK
        dbox 1, 15, 12, 10, C_ACT               ; close gadget : part of the bar, a square mark
        dbox 1, 1, 12, 10, C_WHITE
        dbox 6, 6, 14, 6, C_BLACK
        dbox 7, 4, 15, 4, C_WHITE
        dbox 16, 1, 11, 12, C_BLACK             ; separator
        dbox 17, 1, 12, 10, C_WHITE             ; the title : white left edge
        dbox 0, SW, 22, 1, C_BLACK              ; bar bottom = inner top edge
        dbox 0, SW, 23, 1, C_BLACK
        dbox 3, 2*FIXC-3, BOT0, 1, C_WHITE      ; inner recess : white bottom / right
        dbox 2*FIXC, 1, 23, 222, C_WHITE
        dbev SB_X, SB_W, SB_Y0, SB_H, 1, C_ACT  ; scroller track
        dbox 2*FIXC+1, 14, 220, 24, C_ACT       ; arrows : flat, part of the border, only the two heads
        dchr 2*FIXC+4, 222, C_BLACK, IC_UP
        dchr 2*FIXC+4, 232, C_BLACK, IC_DN
        .byte 0

; ---------------- menu bar ----------------
MENUS   = 8
draw_menubar:
        jsr use_ufont
        lda #C_BLACK
        jsr pen
        lda #0
        sta g_st
        ldw g_x, 8
        lda #1
        sta t1
        lda #0
        sta ui_k
@m:     ldx ui_k
        lda g_x
        sta menu_x,x
        lda g_x+1
        sta menu_xh,x
        txa
        asl
        tax
        lda menu_names,x
        sta p0
        lda menu_names+1,x
        sta p0+1
        jsr utext
        lda g_x
        clc
        adc #12
        sta g_x
        bcc @n
        inc g_x+1
@n:     inc ui_k
        lda ui_k
        cmp #MENUS
        bne @m
        ldx ui_k                        ; end of the last title
        lda g_x
        sta menu_x,x
        lda g_x+1
        sta menu_xh,x
        lda #1                          ; PlumE (bold), the E in purple
        sta g_st
        ldw p0, s_plum
        jsr utextw
        lda #<(SW-8)
        sec
        sbc r1
        sta g_x
        lda #>(SW-8)
        sbc r1+1
        sta g_x+1
        lda g_x                         ; minus the E
        sec
        sbc #6
        sta g_x
        bcs @e
        dec g_x+1
@e:     jsr utext
        lda #C_PURP
        jsr pen
        ldw p0, s_e
        jsr utext
        lda #0
        sta g_st
        rts
menu_names: .word s_m1, s_m2, s_m3, s_m4, s_m5, s_m6, s_m8, s_m7

; ---------------- title bar : document name, '*' when changed ----------------
draw_title:
        ldw r0, 18                      ; clear the title area (x 18 .. tool buttons)
        ldw r1, TB_X-18
        lda #12
        sta t1
        lda #10
        sta t2
        lda #C_ACT
        jsr box
        jsr use_ufont
        lda #C_BLACK
        jsr pen
        lda #1
        sta g_st
        ldw g_x, 22
        lda #13
        sta t1
        ldw p0, DOCNAME
        jsr utext
        lda dirty
        beq @x
        lda g_x
        clc
        adc #3
        sta g_x
        bcc @s
        inc g_x+1
@s:     ldw p0, s_star
        jsr utext
@x:     lda #0
        sta g_st
        rts

; ---------------- tool buttons : 4 alignment icons, B I U (pressed = state at the cursor) ----------------
draw_tools:
        jsr tool_state                  ; tb_on : bit i = button i pressed
        lda tb_on                       ; only the buttons that changed (the cursor keys ask after every move)
        eor tb_shown
        bne @dr
        rts
@dr:    ldx tb_shown                    ; ($FF : all of them)
        cpx #$FF
        bne @ch
        lda #$FF
@ch:    sta tb_chg
        lda tb_on
        sta tb_shown
        lda #0
        sta ui_k
@b:     ldx ui_k
        lda tb_chg
        and bitv,x
        bne @bd
        jmp @n
@bd:    lda ui_k                        ; x = TB_X + 15 * k
        asl
        asl
        asl
        asl
        sec
        sbc ui_k
        clc
        adc #<TB_X
        sta r0
        lda #>TB_X
        adc #0
        sta r0+1
        lda r0
        sta tb_x
        lda r0+1
        sta tb_x+1
        lda #1                          ; the separator before it
        sta r1
        lda #0
        sta r1+1
        lda #11
        sta t1
        lda #11
        sta t2
        lda #C_BLACK
        jsr box
        lda tb_x
        clc
        adc #1
        sta r0
        lda tb_x+1
        adc #0
        sta r0+1
        ldw r1, 14
        lda #11
        sta t1
        lda #11
        sta t2
        lda #C_ACT
        sta t3
        ldx ui_k
        lda tb_on
        and bitv,x
        beq @up
        lda #1                          ; pressed : recessed
        bne @bv
@up:    lda #0
@bv:    jsr bevel
        jsr use_ufont
        lda #C_BLACK
        jsr pen
        lda tb_x
        clc
        adc #3
        sta g_x
        lda tb_x+1
        adc #0
        sta g_x+1
        lda #12
        sta t1
        lda #0
        sta g_st
        lda ui_k
        cmp #4
        bcs @l
        clc
        adc #IC_AL
        sta g_ch
        jsr uchar
        jmp @n
@l:     sec
        sbc #4
        tax
        lda biu_ch,x
        sta g_ch
        lda biu_st,x
        sta g_st
        lda g_x
        clc
        adc #2
        sta g_x
        jsr uchar
@n:     inc ui_k
        lda ui_k
        cmp #7
        beq *+5
        jmp @b
        lda #0
        sta g_st
        rts
biu_ch: .byte 'B', 'I', 'U'
biu_st: .byte 1, 2, 4
bitv:   .byte 1, 2, 4, 8, 16, 32, 64, 128
tb_x:   .word 0
tb_on:  .byte 0
tb_shown: .byte $FF
tb_chg: .byte 0
; alignment of the cursor paragraph and the typing style -> tb_on
tool_state:
        mvw r0, cursor
        jsr line_of
        jsr line_geom
        ldx ln_al
        lda bitv,x
        sta tb_on
        jsr has_selection
        lda style                       ; no selection : the typing style (26d)
        bcc @st
        jsr sel_range                   ; a selection : the style of its first character
        mvw r0, dl_lo
@sk:    lda r0
        cmp dl_hi
        lda r0+1
        sbc dl_hi+1
        bcs @sb
        jsr tget
        jsr mk_dec
        bcc @sb
        incw r0
        jmp @sk
@sb:    jsr style_before
@st:    cmp #0
        bmi @x                          ; RVS : the style bits are not shown
        and #7
        asl
        asl
        asl
        asl
        ora tb_on
        sta tb_on
@x:     rts

; ---------------- status fields (26d draw_status) ----------------
draw_status:
        mvw r0, cursor                  ; Line [~]n[/total] : only when it changed, only the number (no flicker)
        jsr line_of
        inx
        stx a24
        lda #0
        sta a24+1
        sta a24+2
        ad24 lines_before
        ldx #2
@c1:    lda a24,x
        sta sv_new,x
        lda ix_tot,x
        sta sv_new+4,x
        dex
        bpl @c1
        lda lines_exact
        sta sv_new+3
        lda st_force
        bne @f1
        ldx #6
@k1:    lda sv_new,x
        cmp sv_line,x
        bne @f1
        dex
        bpl @k1
        jmp @s2
@f1:    ldx #6
@p1:    lda sv_new,x
        sta sv_line,x
        dex
        bpl @p1
        lda st_force
        beq @n1
        ldw r0, 4                       ; the field and its label (only with the frame)
        ldw r1, 110
        jsr st_field
        ldw p0, s_line
        jsr utext
        mvw st_nx, g_x
        jmp @d1
@n1:    mvw r0, st_nx                   ; the number area only
        lda #<113
        sec
        sbc st_nx
        sta r1
        lda #>113
        sbc st_nx+1
        sta r1+1
        jsr st_clear
@d1:    lda sv_line+3
        bne @ex
        ldw p0, s_tilde
        jsr utext
@ex:    ldx #2
@l1:    lda sv_line,x
        sta a24,x
        dex
        bpl @l1
        jsr putnum24
        lda sv_line+4                   ; the total, once the line index has got to the end
        ora sv_line+5
        ora sv_line+6
        beq @s2
        ldw p0, s_slash
        jsr utext
        ldx #2
@l2:    lda sv_line+4,x
        sta a24,x
        dex
        bpl @l2
        jsr putnum24
@s2:    ld24 win_base                   ; total characters (markers included, as 26d) : the same way
        lda doclen
        ldy doclen+1
        jsr add24w
        ad24 suf_len
        lda st_force
        bne @f2
        ldx #2
@k2:    lda a24,x
        cmp sv_chr,x
        bne @f2
        dex
        bpl @k2
        jmp @s3
@f2:    ldx #2
@p2:    lda a24,x
        sta sv_chr,x
        dex
        bpl @p2
        lda st_force
        beq @n2
        ldw r0, 116
        ldw r1, 72
        jsr st_field
        mvw st_cx, g_x
        jmp @d2
@n2:    mvw r0, st_cx
        lda #<187
        sec
        sbc st_cx
        sta r1
        lda #>187
        sbc st_cx+1
        sta r1+1
        jsr st_clear
@d2:    ldx #2
@l3:    lda sv_chr,x
        sta a24,x
        dex
        bpl @l3
        jsr putnum24
        ldw p0, s_chars
        jsr utext
@s3:    jsr st_cell                     ; (26f-U : the table cell : "B3 from A1-F3")
        lda overwrite                   ; I / O and HUN / C64 (as 26d's Hungarian edition) : on a change
        asl
        ora hun_on
        cmp sv_mode
        bne @f3
        lda st_force
        beq @x
@f3:    sta sv_mode
        ldw r0, 2*FIXC-48
        ldw r1, 14
        jsr st_field
        ldw p0, s_ins
        lda overwrite
        beq @i
        ldw p0, s_ovr
@i:     lda #1
        sta g_st
        jsr utext
        ldw r0, 2*FIXC-30
        ldw r1, 26
        jsr st_field
        ldw p0, s_hun
        lda hun_on
        bne @h
        ldw p0, s_c64
@h:     lda #1
        sta g_st
        jsr utext
@x:     lda #0
        sta g_st
        sta st_force
        rts
; the inside of a status field from x r0, width r1 : white again ; the text position there, pen and font set
st_clear:
        mvw st_t, r0
        lda #ST_Y+1
        sta t1
        lda #9
        sta t2
        lda #C_WHITE
        jsr box
        mvw g_x, st_t
        jsr use_ufont
        lda #C_BLACK
        jsr pen
        lda #0
        sta g_st
        lda #ST_Y+1
        sta t1
        rts
st_force: .byte 1
st_nx:  .word 0
st_cx:  .word 0
st_t:   .word 0
sv_new: .res 7
sv_line: .res 7
sv_chr: .res 3
sv_mode: .byte $FF
; a recessed white field at x r0, width r1 ; leaves the text position, pen, font set
st_field:
        lda r0
        clc
        adc #4
        sta g_x
        lda r0+1
        adc #0
        sta g_x+1
        lda #ST_Y
        sta t1
        lda #10
        sta t2
        lda #C_WHITE
        sta t3
        lda #1
        jsr bevel
        jsr use_ufont
        lda #C_BLACK
        jsr pen
        lda #0
        sta g_st
        lda #ST_Y+1
        sta t1
        rts
; a24 in decimal at g_x
putnum24:
        ldx #0
@d:     lda #0                          ; a24 / 10, remainder in v_u
        sta v_u
        ldy #24
@l:     asl a24
        rol a24+1
        rol a24+2
        rol v_u
        lda v_u
        cmp #10
        bcc @n
        sbc #10
        sta v_u
        inc a24
@n:     dey
        bne @l
        lda v_u
        ora #'0'
        sta numbuf,x
        inx
        lda a24
        ora a24+1
        ora a24+2
        bne @d
        ldy #0
@r:     dex
        lda numbuf,x
        sta numstr,y
        iny
        cpx #0
        bne @r
        lda #0
        sta numstr,y
        ldw p0, numstr
        jmp utext
numbuf: .res 9
; the cursor's table cell and the table's size ("B3 from A1-F3") in its field ; empty out of the tables ; drawn only
; when it changed
st_cell:
        jsr tb_curt
        beq @tb
        ldy #11                         ; 26f-U : out of the tables : the page, written into sc_new by ix.s pg_upd
        lda sc_cel                      ; (fix80) a cell's text in it : "Page ~" (pg_upd writes "Page ~" once only : the cell's
        bne :+                          ; text stayed while the pages were being counted) ; the page itself at its next tick
        jmp @put
:       ldy #0
        sty sc_cel
@pc:    lda s_pgt,y
        sta sc_new,y
        beq @pz
        iny
        bne @pc
@pz:    jmp @put
@tb:    lda #1
        sta sc_cel
        mvw r0, cursor
        jsr line_of
        stx sc_x
        lda LSL,x                       ; the column : the $BF before the cursor
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF
        sta sc_c
@c:     lda r0
        cmp cursor
        lda r0+1
        sbc cursor+1
        bcs @t0
        jsr tget
        cmp #TB_CELL
        bne :+
        inc sc_c
:       incw r0
        jmp @c
@t0:    lda sc_c                        ; (fix47 : the cursor before the line's first $BF, a continued row's line start :
        bpl :+                          ; column A, was "@")
        inc sc_c
:       ldx sc_x                        ; the table's first line
@u:     dex
        cpx #$FF
        beq @u1
        jsr sc_tl
        beq @u
@u1:    inx
        stx sc_t0
        jsr tbl_geom                    ; its columns (fix49 : as drawn ; the window's head inside a table : its first line is
        ldx tc_n                        ; a content line, its byte 1 was taken as n : letter 'A'+158 = junk over the status)
        dex
        stx sc_n
        lda #0                          ; the cursor's row : the borders down to its line ; all the rows : to the end
        sta sc_r
        sta sc_rr
        ldx sc_t0                       ; (fix49 : no border on top : the rows counted from 1 there, not 0)
        jsr tb_isb
        beq :+
        inc sc_r
        inc sc_rr
:
@b:     jsr sc_tl
        bne @be
        jsr tb_isb
        bne :+
        inc sc_rr
        cpx sc_x
        bcs :+
        inc sc_r
:       inx
        cpx nlines
        bcc @b
@be:    dec sc_rr
        lda sc_rr                       ; (fix47 : a table past the window's end : at least the cursor's row)
        cmp sc_r
        bcs :+
        lda sc_r
        sta sc_rr
:
        ldy #0                          ; "B3 from A1-F3"
        lda sc_c
        jsr sc_let
        lda sc_r
        jsr sc_num
        ldx #0
:       lda s_from,x
        beq :+
        sta sc_new,y
        iny
        inx
        bne :-
:       lda sc_n
        jsr sc_let
        lda sc_rr
        jsr sc_num
@put:   lda #0
        sta sc_new,y
        lda st_force                    ; the same as shown : nothing
        bne @d
        ldx #0
:       lda sc_new,x
        cmp sc_old,x
        bne @d
        inx
        cmp #0
        bne :-
        rts
@d:     ldx #0
:       lda sc_new,x
        sta sc_old,x
        inx
        cmp #0
        bne :-
        ldw r0, 192
        ldw r1, 76
        jsr st_field
        ldw p0, sc_new                  ; (fix47 : " in A1-" : "J255 in A1-J255" fits ; " from A1-" drew over the next fields)
        jmp utext
; Z = 1 : line X is a table line
sc_tl:  jsr tb_isc
        beq :+
        jsr tb_isb
:       rts
; the column A as a letter -> sc_new, Y
sc_let: clc
        adc #'A'
        sta sc_new,y
        iny
        rts
; A (0..255) as a number -> sc_new, Y
sc_num: ldx #0
@h:     cmp #100
        bcc @t
        sbc #100
        inx
        bne @h
@t:     sta sc_v
        txa
        beq :+
        ora #'0'
        sta sc_new,y
        iny
:       ldx #0
        lda sc_v
@te:    cmp #10
        bcc @o
        sbc #10
        inx
        bne @te
@o:     sta sc_v
        txa
        bne :+
        lda sc_new-1,y                  ; (no tens : only when there were no hundreds)
        cmp #'0'
        bcc @one
        cmp #'9'+1
        bcs @one
        lda #0
:       ora #'0'
        sta sc_new,y
        iny
@one:   lda sc_v
        ora #'0'
        sta sc_new,y
        iny
        rts
s_from: .byte " in A1-", 0                       ; (fix47 : was " from A1-" : too wide for the field)
sc_x:   .byte 0
sc_c:   .byte 0
sc_t0:  .byte 0
sc_n:   .byte 0
sc_r:   .byte 0
sc_rr:  .byte 0
sc_v:   .byte 0
sc_new: .res 20
sc_cel: .byte 0                         ; (fix80) 1 : sc_new holds a cell's text
s_pgt:  .byte "Page ~", 0
sc_old: .res 20
numstr: .res 10

; ---------------- scroller knob ----------------
draw_thumb:
        jsr kn_calc                     ; (26f-U : one model : pixels of lines - the total kn_t24, the top kn_p24, the
        bcc @k                          ; range kn_v24 ; C = 1 : all of it visible)
        lda #SB_H-2
        sta kn_h
        lda #0
        sta kn_y
        jmp @draw
@k:     lda kn_t24+2                    ; h = 194 * 220 / total (at least 8)
        bne @h8
        ldw r0, (SB_H-2)*RR
        mvw r1, kn_t24
        jsr div16
        lda r0+1
        bne @h8
        lda r0
        cmp #8
        bcs @h
@h8:    lda #8
@h:     sta kn_h
        lda #SB_H-2                     ; y = (194 - h) * top / range (both scaled below 256)
        sec
        sbc kn_h
        sta kn_r
        ldx #2
:       lda kn_v24,x
        sta ky_r,x
        lda kn_p24,x
        sta ky_p,x
        dex
        bpl :-
@sc:    lda ky_r+2
        ora ky_r+1
        beq @sd
        lsr ky_r+2
        ror ky_r+1
        ror ky_r
        lsr ky_p+2
        ror ky_p+1
        ror ky_p
        jmp @sc
@sd:    lda ky_r
        bne :+
        lda #0
        beq @y1
:       sta r1
        lda #0
        sta r1+1
        sta r0+1
        lda ky_p
        sta r0
        lda kn_r
        jsr mul16x8
        jsr div16
        lda r0+1
        bne @ym
        lda r0
        cmp kn_r
        bcc @y1
@ym:    lda kn_r
@y1:    sta kn_y
@draw:
; the knob at kn_y (height kn_h), the track cleared
draw_knob:
        ldw r0, KN_X
        ldw r1, KN_W
        lda #SB_Y0+1
        sta t1
        lda #SB_H-2
        sta t2
        lda #C_ACT
        jsr box
        lda #SB_Y0+1
        clc
        adc kn_y
        sta t1
        lda kn_h
        sta t2
        ldw r0, KN_X
        ldw r1, KN_W
        lda #C_BLACK
        jsr box
        dec t2
        ldw r1, KN_W-1
        lda #C_WHITE
        jmp box
kn_r:   .byte 0
kn_tot: .word 0
kn_top: .byte 0
ky_r:   .res 3
ky_p:   .res 3
; the view in pixels of lines (LH a line) : kn_t24 the document's height, kn_p24 the view's top, kn_v24 the range
; (height - RR) ; C = 1 : all of it in the view. The window holding all : its lines ; else the line index's total (at
; least the lines known), or an estimate from the bytes after the window.
kn_calc:
        lda win_base
        ora win_base+1
        ora win_base+2
        ora suf_len
        ora suf_len+1
        ora suf_len+2
        bne @part
        lda nlines
        sta a24
        lda #0
        sta a24+1
        sta a24+2
        jsr k_x10
        st24 kn_t24
        lda vp
        sta a24
        lda vp+1
        sta a24+1
        lda #0
        sta a24+2
        st24 kn_p24
        jmp @rng
@part:  ld24 lines_before               ; the lines known : before + the window's
        lda nlines
        ldy #0
        jsr add24w
        st24 kn_v24
        lda ix_tot
        ora ix_tot+1
        ora ix_tot+2
        beq @est
        ldx #2
:       lda ix_tot,x
        sta a24,x
        dex
        bpl :-
        cp24 kn_v24
        bcs @t
        ld24 kn_v24
        jmp @t
@est:   mvw r0, doclen                  ; + the bytes after the window / the window's bytes a line
        lda nlines
        sta r1
        lda #0
        sta r1+1
        jsr div16
        lda r0
        bne :+
        lda #1
:       sta kn_b
        ld24 suf_len
        lda kn_b
        jsr k_div8
        ad24 kn_v24
@t:     jsr k_x10
        st24 kn_t24
        ld24 lines_before
        jsr k_x10
        lda vp
        ldy vp+1
        jsr add24w
        lda vp+1                        ; (vp is signed : below 0 while a glide goes on after the window's slide)
        bpl :+
        dec a24+2
:       st24 kn_p24
@rng:   ld24 kn_t24                     ; the range : height - the view
        lda #<RR
        ldy #>RR
        jsr sub24w
        lda a24+2
        bmi @all
        ora a24+1
        ora a24
        beq @all
        st24 kn_v24
        ld24 kn_p24                     ; the top at most the range
        cp24 kn_v24
        bcc :+
        ld24 kn_v24
        st24 kn_p24
:       clc
        rts
@all:   sec
        rts
; a24 = a24 * 10
k_x10:  asl a24
        rol a24+1
        rol a24+2
        ldx #2
:       lda a24,x
        sta k_t,x
        dex
        bpl :-
        asl a24
        rol a24+1
        rol a24+2
        asl a24
        rol a24+1
        rol a24+2
        clc
        lda a24
        adc k_t
        sta a24
        lda a24+1
        adc k_t+1
        sta a24+1
        lda a24+2
        adc k_t+2
        sta a24+2
        rts
; a24 = a24 / A
k_div8: sta kn_b
        lda #0
        ldx #24
@l:     asl a24
        rol a24+1
        rol a24+2
        rol
        cmp kn_b
        bcc :+
        sbc kn_b
        inc a24
:       dex
        bne @l
        rts
k_t:    .res 3
kn_b:   .byte 0
        .segment "V24"
kn_t24: .res 3
kn_p24: .res 3
kn_v24: .res 3
        .segment "OV_UI"

; r0 = r0 / r1 (16-bit unsigned), remainder r2
div16:  lda #0
        sta r2
        sta r2+1
        ldx #16
@l:     asl r0
        rol r0+1
        rol r2
        rol r2+1
        lda r2
        sec
        sbc r1
        tay
        lda r2+1
        sbc r1+1
        bcc @n
        sta r2+1
        sty r2
        inc r0
@n:     dex
        bne @l
        rts
; r0 = r0 * A (low 16 bits)
mul16x8:
        sta v_u
        lda #0
        sta v_t
        sta v_t+1
        ldx #8
@l:     lsr v_u
        bcc @n
        lda v_t
        clc
        adc r0
        sta v_t
        lda v_t+1
        adc r0+1
        sta v_t+1
@n:     asl r0
        rol r0+1
        dex
        bne @l
        mvw r0, v_t
        rts

        .segment "CODE"
        .segment "OV_UI"
help_cmd:                               ; (26f-U : from menu.s cm_help)
        cmp #4                          ; Screen position : the keys
        bne @h0
        lda #MSG_POS
        ocall OV_DLG, dlg_show
        rts
@h0:    cmp #0
        bne @h1
        lda #MSG_ABOUT
        ocall OV_DLG, dlg_show
        rts
@h1:    cmp #1
        bne @h2k
        lda hun_on
        eor #1
        sta hun_on
        uidirty UI_STAT
        rts
@h2k:   cmp #2                          ; Key click : on / off (a click when it comes on)
        bne @h2
        lda snd_off
        eor #1
        sta snd_off
        ocall OV_ED, key_click
@x:     rts
@h2:    cmp #3                          ; Soft scroll, Show plain text : on / off, kept in plumeu.cfg (as all the Prefs)
        bne @h5
        ss_toggle
        jmp @sv
@h5:    cmp #5
        bne @h6
        lda md_on
        eor #1
        sta md_on
        asl                             ; (the menus : plain text ; the classic tells the format after)
        sta d_cl
        lda #$75                        ; (the classic : the setting saved, an RTF / .md document's codes shown or its text back)
        bne @s2
@h6:    cmp #9                          ; 26f-U : Spelling (saves itself)
        bne @h7
        lda #13
        ocall OV_FILE, spl_cmd
        rts
@h7:    bcs @ow
        ocall OV_STY, style_cmd         ; Themes, Small font, Fixed width (6-8 there too)
        jmp @sv
@ow:    ocall OV_DLG, pr_more           ; Overwrite (as SHIFT+DEL), Autosave
@sv:    ocall OV_MS, pf_save          ; (26f-U : the Upic writes plumeu.cfg itself : the screen stays)
        rts
@s2:    ldx has_cls
        beq @x
        ocall OV_FILE, file_cmd
        rts

        .segment "CODE"
