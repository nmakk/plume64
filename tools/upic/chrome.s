; ======================================================================================
; Window chrome (Amiga Workbench 2.0 style) : screen bar with the menus, the window frame,
; close / zoom / depth gadgets, the tool buttons, the scroller and the status fields.
; ======================================================================================
UFN     = 165                   ; glyphs in the UI font (158 + icons)
IC_UP   = 190
IC_DN   = 191
IC_AL   = 192                   ; 192..195 : left, centre, right, justify
IC_SIZE = 196
GX_D    = SW-18                 ; depth gadget
GX_Z    = GX_D-17               ; zoom gadget
TB_X    = GX_Z-6-7*15           ; tool buttons : 7 x 15 pixels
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

; requested parts of the chrome (ui_dirty)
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
        and #UI_STAT
        beq @s
        jsr draw_status
@s:     lda #0
        sta ui_dirty
        rts

; ---------------- the static frame ----------------
draw_chrome:
        ldw p1, frame_list
        jsr dlist
        jsr draw_menubar
        jsr draw_title
        jsr draw_tools
        jsr draw_status
        jmp draw_thumb

frame_list:
        dbox 0, SW, 0, 10, C_WHITE              ; screen bar
        dbox 0, SW, 10, 1, C_BLACK
        dbox 0, SW, 11, 245, C_ACT              ; window
        dbox 0, SW, 11, 1, C_WHITE
        dbox 0, 1, 11, 245, C_WHITE
        dbox SW-1, 1, 11, 245, C_BLACK
        dbox 0, SW, 255, 1, C_BLACK
        dbev 1, 15, 12, 11, 0, C_ACT            ; close gadget
        dbox 6, 3, 15, 5, C_BLACK
        dbox 7, 1, 16, 3, C_WHITE
        dbox 16, 1, 12, 11, C_BLACK
        dbox GX_D-1, 1, 12, 11, C_BLACK         ; depth gadget
        dbev GX_D, 17, 12, 11, 0, C_ACT
        dbox GX_D+3, 8, 14, 5, C_BLACK
        dbox GX_D+4, 6, 15, 3, C_ACT
        dbox GX_D+7, 8, 16, 5, C_BLACK
        dbox GX_D+8, 6, 17, 3, C_WHITE
        dbox GX_Z-1, 1, 12, 11, C_BLACK         ; zoom gadget
        dbev GX_Z, 17, 12, 11, 0, C_ACT
        dbox GX_Z+3, 11, 14, 7, C_BLACK
        dbox GX_Z+4, 9, 15, 5, C_ACT
        dbox GX_Z+4, 4, 15, 3, C_BLACK
        dbox GX_Z+5, 2, 16, 1, C_WHITE
        dbox 0, SW, 23, 1, C_BLACK              ; title bar bottom = inner top edge
        dbox 3, 2*FIXC-3, BOT0, 1, C_WHITE      ; inner recess : white bottom / right
        dbox 2*FIXC, 1, 23, 222, C_WHITE
        dbev SB_X, SB_W, SB_Y0, SB_H, 1, C_ACT  ; scroller track
        dbev 2*FIXC+1, 13, 221, 11, 0, C_ACT    ; arrows
        dchr 2*FIXC+4, 222, C_BLACK, IC_UP
        dbev 2*FIXC+1, 13, 232, 11, 0, C_ACT
        dchr 2*FIXC+4, 233, C_BLACK, IC_DN
        dbev SW-18, 17, ST_Y, 10, 0, C_ACT      ; sizing gadget
        dchr SW-14, ST_Y, C_BLACK, IC_SIZE
        .byte 0

; ---------------- menu bar ----------------
MENUS   = 7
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
menu_names: .word s_m1, s_m2, s_m3, s_m4, s_m5, s_m6, s_m7
menu_x: .res MENUS+1
menu_xh: .res MENUS+1

; ---------------- title bar : document name, '*' when changed ----------------
draw_title:
        ldw r0, 20                      ; clear the title area (x 20 .. tool buttons)
        ldw r1, TB_X-4-20
        lda #13
        sta t1
        lda #9
        sta t2
        lda #C_ACT
        jsr box
        jsr use_ufont
        lda #C_BLACK
        jsr pen
        lda #1
        sta g_st
        ldw g_x, 22
        lda #14
        sta t1
        ldw p0, doc_name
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
        lda #0
        sta ui_k
@b:     lda ui_k                        ; x = TB_X + 15 * k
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
        ldw r1, 15
        lda #12
        sta t1
        lda #11
        sta t2
        ldx ui_k
        lda tb_on
        and bitv,x
        beq @up
        lda #C_WHITE
        sta t3
        lda #1
        bne @bv
@up:    lda #C_ACT
        sta t3
        lda #0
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
        lda #13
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
; alignment of the cursor paragraph and the typing style -> tb_on
tool_state:
        mvw r0, cursor
        jsr line_of
        jsr line_geom
        ldx ln_al
        lda bitv,x
        sta tb_on
        lda style
        bmi @x                          ; RVS : the style bits are not shown
        and #7
        asl
        asl
        asl
        asl
        ora tb_on
        sta tb_on
@x:     rts

; ---------------- status fields ----------------
draw_status:
        ldw r0, 4                       ; Line n/m
        ldw r1, 86
        jsr st_field
        ldw p0, s_line
        jsr utext
        mvw r0, cursor
        jsr line_of
        inx
        stx r0
        lda #0
        sta r0+1
        jsr putnum
        ldw p0, s_slash
        jsr utext
        lda nlines
        sta r0
        lda #0
        sta r0+1
        jsr putnum
        ldw r0, 92                      ; chars
        ldw r1, 72
        jsr st_field
        mvw r0, doclen
        jsr putnum
        ldw p0, s_chars
        jmp utext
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
; r0 (16-bit) in decimal at g_x
putnum: ldx #0
@d:     lda #0                          ; r0 / 10, remainder in v_u
        sta v_u
        ldy #16
@l:     asl r0
        rol r0+1
        rol v_u
        lda v_u
        cmp #10
        bcc @n
        sbc #10
        sta v_u
        inc r0
@n:     dey
        bne @l
        lda v_u
        ora #'0'
        sta numbuf,x
        inx
        lda r0
        ora r0+1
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
numbuf: .res 6
numstr: .res 7

        .segment "CODE"
; ---------------- scroller knob ----------------
draw_thumb:
        ldw r0, KN_X                    ; clear the track inside
        ldw r1, KN_W
        lda #SB_Y0+1
        sta t1
        lda #SB_H-2
        sta t2
        lda #C_ACT
        jsr box
        lda nlines                      ; knob height = (SB_H-2) * RR / (nlines*10), at least 8
        jsr mul10
        lda v_t+1
        bne @calc
        lda v_t
        cmp #<RR+1
        bcs @calc
        lda #SB_H-2                     ; everything visible : full track
        sta kn_h
        lda #0
        sta kn_y
        jmp @draw
@calc:  mvw kn_tot, v_t                 ; h = 194 * 220 / tot
        ldw r0, (SB_H-2)*RR
        mvw r1, kn_tot
        jsr div16
        lda r0
        cmp #8
        bcs @h
        lda #8
@h:     sta kn_h
        lda #SB_H-2                     ; y = vt * (194 - h) / vmax
        sec
        sbc kn_h
        sta kn_r
        lda vt
        sta r0
        lda vt+1
        sta r0+1
        lda kn_r
        jsr mul16x8                     ; r0 = r0 * A (16 bits are enough : vt < 2560, A < 194)
        mvw r1, vmax
        jsr div16
        lda r0
        sta kn_y
@draw:  lda #SB_Y0+1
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
kn_h:   .byte 0
kn_y:   .byte 0
kn_r:   .byte 0
kn_tot: .word 0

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
