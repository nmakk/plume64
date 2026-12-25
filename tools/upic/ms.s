; ======================================================================================
; Mouse (26d handle_click) : the text (click, drag selection, double / triple click), the tool buttons,
; the scroller (knob drag, page steps), the arrows. Modal loops run whole frames through `tick`.
; ======================================================================================
        .segment "CODED"
md_on:  .byte 0                         ; Show markdown (? menu) : no styles, .md files open with their codes
tick:   jsr cur_show                    ; (the thumb marked first : then the glide step, a jump)
        jsr ptr_refresh
        jsr wait_frame
        jsr cur_hide
        uidirty UI_THUMB
        jmp ss_go
; one frame inside a modal loop : cursor and pointer shown during the picture, the view follows its target

        .segment "OV_MS"
.scope msp
        .include "posat.inc"
        .include "curview.inc"
.endscope
ms_click:
        lda TM_ON                       ; (fix76 : typing's cursor ends)
        beq :+
        ocall OV_ED, tm_end
:       lda m_y
        cmp #11
        bcs @nm
        ldx #0                          ; menu bar : which title
@mt:    lda m_x
        cmp menu_x+1,x
        lda m_x+1
        sbc menu_xh+1,x
        bcc @mf
        inx
        cpx #MENUS
        bne @mt
        rts
@mf:    lda #0
        sta menu_kbd
        txa
        ocall OV_MENU, menu_run
        rts
@nm:    cmp #TOPB
        bcs @nt
        jmp ms_title
@nt:    lda m_x+1                       ; scroller column
        beq @tx
        lda m_x
        cmp #<(2*FIXC)
        bcc @tx
        lda m_y
        cmp #BOT0
        bcs @x
        jmp ms_sbar
@tx:    lda m_y
        cmp #BOT0
        bcs @x
        jmp ms_text
@x:     rts

; ---------------- the title bar : tool buttons ----------------
ms_title:
        lda m_x+1                       ; close gadget : Quit
        bne @tb
        lda m_x
        cmp #16
        bcs @tb
        jsr ms_release
        jmp quit
@tb:    lda m_x                         ; k = (x - TB_X) / 15
        sec
        sbc #<TB_X
        tax
        lda m_x+1
        sbc #>TB_X
        bcc @x
        bne @x
        txa
        ldx #0
@d:     cmp #15
        bcc @k
        sbc #15
        inx
        bne @d
@k:     cpx #7
        bcs @x
        txa
        cmp #4
        bcs @st
        sta ms_t                        ; alignment 0..3
        jsr ms_release
        lda ms_t
        ocall OV_STY, set_align_a
        rts
@st:    tax                             ; B I U
        lda msbit-4,x
        sta ms_t
        jsr ms_release
        lda ms_t
        ocall OV_STY, apply_style_a
@x:     rts
; Quit : back to BASIC (with unsaved changes : nothing yet, the dialog comes with the menus)
quit:   lda dirty
        beq @q
        lda #MSG_QUIT                   ; unsaved changes : ask
        ocall OV_DLG, dlg_show
        lda dm_res
        bne @q
        rts
@q:     sei
        lda #$37
        sta $01
        lda #$1B
        sta $D011
        lda #0
        sta $D01A
        sta $D031
        jmp $FCE2
msbit:  .byte 1, 2, 4, 8, 16, 32, 64, 128
ms_release:
@w:     jsr tick
        lda m_btn
        bne @w
        sta m_last                      ; (seen up : the next press counts even if this pass takes long)
        rts
; C = 1 : the pointer at most 4 pixels from the last click
ms_near:
        lda m_y
        sec
        sbc click_y
        jsr @in
        bcc @x
        lda m_x
        sec
        sbc click_x
        tax
        lda m_x+1
        sbc click_x+1
        beq @lo
        cmp #$FF
        bne @no
        cpx #$80                        ; (to the left : -1..-128)
        bcc @x
        bcs @t
@lo:    cpx #$80
        bcs @no
@t:     txa
@in:    clc                             ; -4..4 -> 0..8
        adc #4
        cmp #9
        bcs @no
        sec
        rts
@no:    clc
@x:     rts
CLICK   = 30                            ; frames to the next click
click_x: .word 0
click_y: .byte 0
ms_t:   .byte 0

; ---------------- the text ----------------
; position under the pointer -> r0 (26d pos_at_mouse ; above / below the text : the line before / after the view)
pos_mouse:
        lda #0
        sta pm_d
        lda m_y
        cmp #TOPB
        bcs @a
        dec pm_d                        ; (26f-U : above : over an image's empty lines backwards)
        lda vp                          ; above : the line before the top
        sec
        sbc #LH
        sta r0
        lda vp+1
        sbc #0
        sta r0+1
        bcs @l
        lda #0
        sta r0
        sta r0+1
        beq @l
@a:     cmp #BOT0
        bcc @in
        inc pm_d                        ; (below : over them forwards)
        lda vp                          ; below : the line after the bottom
        clc
        adc #<RR
        sta r0
        lda vp+1
        adc #>RR
        sta r0+1
        jmp @l
@in:    sec                             ; y = vp + (my - TOPB)
        sbc #TOPB
        clc
        adc vp
        sta r0
        lda vp+1
        adc #0
        sta r0+1
@l:     jsr div10
        cmp nlines
        bcc @ok
        ldx nlines
        dex
        txa
@ok:    tax
        lda pm_d
        jsr pad_skip
@pk:    lda m_x                         ; x - TX0 (0 if left of it)
        sec
        sbc #TX0
        sta pa_x
        lda m_x+1
        sbc #0
        sta pa_x+1
        bcs @p
        lda #0
        sta pa_x
        sta pa_x+1
@p:     jmp msp::pos_at

; X = a line, A = the direction ($FF up, 1 down, 0 none) -> X : not an empty line under an image (26f-U : its start
; is the next line's, so the cursor there sits on the line after the image : a drag or a page would not move)
pad_skip:
        sta pm_d
@pd:    lda pm_d
        beq @pk
        lda LSL,x
        cmp LSL+1,x
        bne @pk
        lda LSH,x
        cmp LSH+1,x
        bne @pk
        lda pm_d
        bmi @pb
        inx
        cpx nlines
        bcc @pd
        dex
        rts
@pb:    dex
        bpl @pd
        inx
@pk:    rts

ms_text:
        jsr pos_mouse
        jsr line_of
        jsr tb_isc
        beq @tb
        lda tb_fr0                      ; (no table line, no open formula : its overlay not needed)
        bmi @nt
@tb:    ocall OV_TBL, tbl_hclick        ; (26f-U : a formula cell's '#' : its formula shown ; elsewhere : closed)
@nt:
        lda click_hold                  ; double / triple click : the same place, soon after
        beq @one
        jsr ms_near
        bcc @one
        lda click_n
        cmp #3
        bcs @one
        inc click_n
        mvw r0, click_p                 ; (the first click's place : the hand or the view may have moved a little)
        jmp @n
@one:   lda #1
        sta click_n
        mvw click_x, m_x
        lda m_y
        sta click_y
@n:     mvw click_p, r0
        lda click_n
        cmp #2
        bcc @single
        jsr select_unit
        jsr ms_release
        lda #CLICK
        sta click_hold
        rts
@single:
        mvw ms_p, r0
        lda anchor
        and anchor+1
        cmp #$FF
        beq @nos
        lda #$FF                        ; a selection : it goes
        sta sl_na
        sta sl_na+1
        mvw sl_nc, ms_p
        jsr set_selection
        jmp @cm
@nos:   mvw cursor, ms_p
@cm:    jsr cursor_moved
        mvw anchor, ms_p                ; the drag anchor
        jsr set_agl
@wt:    lda m_btn                       ; (a drag starts when the pointer has left the place : a click with a shaky hand is a click)
        beq @up
        jsr tick
        jsr ms_near
        bcs @wt
@drag:  lda m_btn
        beq @up
        jsr tick
        jsr pos_mouse
        mvw ms_q, r0
        mvw r0, anchor                  ; (only when it started in a table)
        jsr line_of
        jsr tb_isc
        php
        mvw r0, ms_q
        plp
        bne @ns
        ocall OV_TBL, tbl_sclamp        ; (26f-U : a selection in a cell : the place kept in it, the nearest)
@ns:
        lda r0
        cmp cursor
        bne @mv
        lda r0+1
        cmp cursor+1
        beq @drag
@mv:    mvw sl_na, anchor
        mvw sl_nc, r0
        jsr set_selection
        jsr need_slide
        bcc @drag
        jsr d_maybe_slide_c
        jmp @drag
@up:    sta m_last                      ; (0 : as in ms_release)
        lda anchor                      ; nothing selected : no anchor
        cmp cursor
        bne @h
        lda anchor+1
        cmp cursor+1
        bne @h
        lda #$FF
        sta anchor
        sta anchor+1
@h:     lda #CLICK
        sta click_hold
        rts
ms_p:   .word 0
ms_q:   .word 0
pm_d:   .byte 0                 ; pos_mouse : the mouse above the text ($FF), below it (1), inside (0)
; agl = win_base + anchor
set_agl:
        ld24 win_base
        lda anchor
        ldy anchor+1
        jsr add24w
        st24 agl
        rts
d_maybe_slide_c:
        ocall OV_DOC, maybe_slide
        rts

; 26d set_selection : sl_na = new anchor, sl_nc = new cursor ; the lines of the old and new extent are redrawn
set_selection:
        mvw ss_oc, cursor               ; (the old cursor : a drag redraws only between it and the new one)
        lda #0
        sta ss_same
        jsr sel_range                   ; old extent
        mvw ss_lo, dl_lo
        mvw ss_hi, dl_hi
        lda sl_na
        and sl_na+1
        cmp #$FF
        beq @a
        lda sl_na
        cmp anchor
        bne @g
        lda sl_na+1
        cmp anchor+1
        bne @g
        inc ss_same
        jmp @a
@g:     mvw anchor, sl_na
        jsr set_agl
@a:     mvw anchor, sl_na
        mvw cursor, sl_nc
        jsr sel_range                   ; new extent, union with the old
        lda dl_lo                       ; (none now : only the old one ; none before : only the new one)
        cmp dl_hi
        bne @ne
        lda dl_lo+1
        cmp dl_hi+1
        beq @h
@ne:    lda ss_lo
        cmp ss_hi
        bne @un
        lda ss_lo+1
        cmp ss_hi+1
        bne @un
        mvw ss_lo, dl_lo
        mvw ss_hi, dl_hi
        jmp @h
@un:
        lda dl_lo
        cmp ss_lo
        lda dl_lo+1
        sbc ss_lo+1
        bcs @l
        mvw ss_lo, dl_lo
@l:     lda ss_hi
        cmp dl_hi
        lda ss_hi+1
        sbc dl_hi+1
        bcs @h
        mvw ss_hi, dl_hi
@h:     lda ss_lo                       ; (empty old selection : the cursor)
        ora ss_lo+1
        bne @r
        lda ss_hi
        ora ss_hi+1
        bne @r
        mvw ss_lo, cursor
        mvw ss_hi, cursor
@r:     lda ss_same                     ; the same anchor : the lines between the old and the new cursor
        beq @u
        mvw ss_lo, ss_oc
        mvw ss_hi, cursor
        lda ss_lo
        cmp ss_hi
        lda ss_lo+1
        sbc ss_hi+1
        bcc @u
        mvw ss_lo, cursor
        mvw ss_hi, ss_oc
@u:     mvw r0, ss_lo
        jsr line_of
        stx ss_la
        mvw r0, ss_hi
        jsr line_of
        txa
        tay
        ldx ss_la
        jsr draw_lines
        jsr follow
        uidirty UI_STAT|UI_TOOLS
        rts
ss_lo:  .word 0
ss_hi:  .word 0
ss_la:  .byte 0
ss_oc:  .word 0
ss_same: .byte 0

; double click : the word, triple click : the sentence (26d select_unit)
select_unit:
        mvw su_a, r0
        mvw su_b, r0
        lda click_n
        cmp #2
        bne @sent
@wa:    lda su_a                        ; word : back and forward over word characters
        ora su_a+1
        beq @wb
        mvw r0, su_a
        decw r0
        jsr tget
        jsr wordch
        bcc @wb
        decw su_a
        jmp @wa
@wb:    lda su_b
        cmp doclen
        lda su_b+1
        sbc doclen+1
        bcc *+5
        jmp @set
        mvw r0, su_b
        jsr tget
        jsr wordch
        bcs *+5
        jmp @set
        incw su_b
        jmp @wb
@sent:  lda su_a                        ; sentence : back to CR or ". " ; forward to CR or after . ! ?
        ora su_a+1
        beq @sb
        mvw r0, su_a
        decw r0
        jsr tget
        cmp #13
        beq @sb
        cmp #' '
        bne @s1
        lda su_a+1
        bne @s2
        lda su_a
        cmp #2
        bcc @s1
@s2:    decw r0
        jsr tget
        jsr endch
        beq @sb
@s1:    decw su_a
        jmp @sent
@sb:    lda su_b
        cmp doclen
        lda su_b+1
        sbc doclen+1
        bcs @set
        mvw r0, su_b
        jsr tget
        cmp #13
        beq @set
        pha
        incw su_b
        pla
        jsr endch
        bne @sb
@set:   lda su_a
        cmp su_b
        bne @go
        lda su_a+1
        cmp su_b+1
        bne @go
        rts
@go:    mvw sl_na, su_a
        mvw sl_nc, su_b
        jsr set_selection
        jmp cursor_moved
su_a:   .word 0
su_b:   .word 0
; C = 1 : a word character (digits, letters, accented letters)
wordch: cmp #'0'
        bcc @n
        cmp #'9'+1
        bcc @y
        cmp #128
        bcs @hi
        ora #$20
        cmp #'a'
        bcc @n
        cmp #'z'+1
        bcc @y
@n:     clc
        rts
@hi:    cmp #182
        bcs @n
@y:     sec
        rts
; Z = 1 : sentence end
endch:  cmp #'.'
        beq @x
        cmp #'!'
        beq @x
        cmp #'?'
@x:     rts

; ---------------- the scroller ----------------
ms_sbar:
        lda m_y
        cmp #221
        bcs @arr
        sec                             ; on the knob ?
        sbc #SB_Y0+1
        bcs *+5
        jmp @x
        cmp kn_y
        bcc @pgup
        sec
        sbc kn_y
        cmp kn_h
        bcs @pgdn
        sta sb_off                      ; drag
        jmp sb_drag
@pgup:  lda #0
        beq @pg
@pgdn:  lda #1
@pg:    ldx vp                          ; a page still gliding : the click is ignored (one page at a time)
        cpx vt
        bne @busy
        ldx vp+1
        cpx vt+1
        bne @busy
        sta sb_dn
        lda #25
        sta sb_wt
        jmp @pl
@busy:  rts
@pl:    lda sb_dn
        jsr page_step
        lda sb_wt                       ; repeat while held : the next page only when this one has arrived
        sta sb_c                        ; (first after 25 frames, then 4 frames after the arrival)
@pw:    jsr need_slide                  ; the window keeps up with the glide
        bcc @pt
        jsr d_maybe_slide_c
@pt:    jsr tick
        lda m_btn
        beq @x
        lda vp
        cmp vt
        bne @pw
        lda vp+1
        cmp vt+1
        bne @pw
        lda sb_c                        ; arrived : the knob and the line number once (at the end of the slow-down)
        cmp sb_wt
        bne @pa
        jsr sb_uin
@pa:    dec sb_c
        bne @pw
        lda #4
        sta sb_wt
        jmp @pl
@arr:   cmp #232                        ; arrows : (26f-U) a page up / down, as a click beside the knob
        lda #0
        rol
        jmp @pg
@x:     rts
; every 16th frame : the knob and the line number (only what changed ; no font loads)
sb_ui:  lda zr_frm
        and #15
        bne sb_x
sb_uin: uidirty UI_STAT                 ; (now)
        ocall OV_UI, ui_thumbs
sb_x:   rts
sb_off: .byte 0
sb_dn:  .byte 0
sb_wt:  .byte 0
sb_c:   .byte 0

; knob drag (26d sbar_drag) : the knob follows the mouse at once, the text jumps when the mouse rests 6 frames
; or at the release
sb_drag:
        lda #0
        sta sb_far
        lda kn_y                        ; (the knob where it is : a click without a move does not jump - the
        sta sb_shown                    ; position from the knob is not exactly the view's, the view moved a little)
        lda #0
        sta sb_todo
@l:     lda m_y                         ; y = my - track top - off (0 .. track - h)
        sec
        sbc #SB_Y0+1
        bcs @a
        lda #0
@a:     sec
        sbc sb_off
        bcs @b
        lda #0
@b:     sta sb_y
        lda #SB_H-2
        sec
        sbc kn_h
        cmp sb_y
        bcs @c
        sta sb_y
@c:     lda sb_y
        cmp sb_shown
        beq @same
        sta sb_shown
        sta kn_y                        ; the knob there now
        ocall OV_UI, draw_knob
        lda #6
        sta sb_todo
        bne @t
@same:  lda sb_todo                     ; resting : the jump
        beq @t
        dec sb_todo
        bne @t
        jsr sb_goto
@t:     jsr tick
        lda m_btn
        bne @l
        lda sb_todo
        beq @x
        jsr sb_goto
@x:     lda sb_far                      ; (26f-U : only after a far jump : the view from its first character)
        beq :+
        ocall OV_STY, repaint
:       uidirty UI_THUMB
        rts
sb_y:   .byte 0
sb_shown: .byte 0
sb_todo: .byte 0

; the view to knob position sb_y (26f-U : the same model as the knob, kn_calc : pixels of lines)
sb_goto:
        ocall OV_UI, kn_calc
        bcc :+
        rts
:       lda #SB_H-2                     ; target = range * y / (194 - h)
        sec
        sbc kn_h
        bne :+
        rts
:       sta sb_d
        ld24 kn_v24                     ; (the range scaled below 65536)
        ldx #0
@sc:    lda a24+2
        beq @s0
        lsr a24+2
        ror a24+1
        ror a24
        inx
        bne @sc
@s0:    stx sb_sh
        mvw r0, a24
        lda sb_y
        sta r1
        lda #0
        sta r1+1
        jsr mul24                       ; a24 = r0 * r1
        lda sb_d
        jsr div24a
        ldx sb_sh
        beq @g
@up:    asl a24
        rol a24+1
        rol a24+2
        dex
        bne @up
@g:     st24 kn_p24                     ; the target top (pixels)
        lda win_base                    ; the window holds all : the view there
        ora win_base+1
        ora win_base+2
        ora suf_len
        ora suf_len+1
        ora suf_len+2
        bne @part
@in:    lda a24
        sta vt
        lda a24+1
        sta vt+1
        jsr clamp_vt
        jmp msp::cur_view
@part:  ld24 lines_before               ; in the window's range : target - before * 10
        ocall OV_UI, k_x10
        st24 kn_t24
        ld24 kn_p24
        cp24 kn_t24
        bcc @far
        sb24 kn_t24
        lda a24+2
        bne @far
        lda a24
        cmp vmax
        lda a24+1
        sbc vmax+1
        bcc @in
        lda a24
        cmp vmax
        bne @far
        lda a24+1
        cmp vmax+1
        beq @in
@far:   ld24 win_base                   ; far : the place by the same share of the bytes (y / (194 - h))
        lda doclen
        ldy doclen+1
        jsr add24w
        ad24 suf_len
        ldx #0
@bs:    lda a24+2
        beq @b0
        lsr a24+2
        ror a24+1
        ror a24
        inx
        bne @bs
@b0:    stx sb_sh
        mvw r0, a24
        lda sb_y
        sta r1
        lda #0
        sta r1+1
        jsr mul24
        lda sb_d
        jsr div24a
        ldx sb_sh
        beq @gp
@bu:    asl a24
        rol a24+1
        rol a24+2
        dex
        bne @bu
@gp:    jsr gotopos
        lda #1
        sta sb_far
        uidirty UI_STAT
        rts
sb_d:   .byte 0
sb_far: .byte 0
sb_sh:  .byte 0

; r0 = r0 * r1 (16 bits)
mul16:  lda #0
        sta v_t
        sta v_t+1
        ldx #16
@l:     asl v_t
        rol v_t+1
        asl r0
        rol r0+1
        bcc @n
        lda v_t
        clc
        adc r1
        sta v_t
        lda v_t+1
        adc r1+1
        sta v_t+1
@n:     dex
        bne @l
        mvw r0, v_t
        rts
; a24 = r0 * r1 (24 bits)
mul24:  lda #0
        sta a24
        sta a24+1
        sta a24+2
        ldx #16
@l:     asl a24
        rol a24+1
        rol a24+2
        asl r0
        rol r0+1
        bcc @n
        lda a24
        clc
        adc r1
        sta a24
        lda a24+1
        adc r1+1
        sta a24+1
        bcc @n
        inc a24+2
@n:     dex
        bne @l
        rts
; a24 = a24 / A
div24a: sta v_t
        lda #0
        sta v_u
        ldx #24
@l:     asl a24
        rol a24+1
        rol a24+2
        rol v_u
        bcs @s                          ; (9-bit remainder : surely >= the divisor)
        lda v_u
        cmp v_t
        bcc @n
@s:     lda v_u
        sec
        sbc v_t
        sta v_u
        inc a24
@n:     dex
        bne @l
        rts

; the window and the view to document position a24 : cursor at its line, that line at the top (26d sbar_goto)
gotopos:
        st24 gp_g
        lda #$FF
        sta anchor
        sta anchor+1
        ld24 gp_g                       ; goto_global(g, g)
        cp24 win_base
        bcc @rel
        ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
        ldx #gp_g-V24
        jsr cmp24
        bcs @in
@rel:   ld24 gp_g                       ; relocate(para_start(g > 400 ? g - 400 : 0))
        lda a24+2
        bne @m4
        lda a24
        cmp #<400
        lda a24+1
        sbc #>400
        bcc @z
@m4:    lda #<400
        ldy #>400
        jsr sub24w
        jmp @ps
@z:     z24 a24
@ps:    ocall OV_SPL, para_near
        ocall OV_DOC, relocate
        jsr set_vmax
@in:    ld24 gp_g                       ; L = line_of(g - win_base) ; cursor = lstart[L] ; top = L
        sb24 win_base
        mvw r0, a24
        jsr line_of
        lda LSL,x
        sta cursor
        lda LSH,x
        sta cursor+1
        txa
        jsr mul10
        mvw vt, v_t
        mvw vp, v_t
        jsr clamp_vt
        mvw vp, vt
        jsr set_r0
        jsr draw_view
        jsr cursor_moved
        jsr need_slide
        bcc @x
        jsr d_maybe_slide_c
@x:     rts

; a page (26d page_step) : A = 1 down, 0 up ; the cursor and the view move (VISIBLE-1) lines in three parts
page_step:
        sta ps_dn
        jsr clear_selection
        jsr cur_geom                    ; the cursor off the screen (the view scrolled away from it) : first to the view's
        stx ps_i                        ; top line, so the page goes from what is seen
        mvw r0, vt
        jsr div10
        sta ps_ni
        lda ps_i
        sec
        sbc ps_ni
        cmp #VISIBLE
        bcc @in
        lda #0
        sta pa_x
        sta pa_x+1
        ldx ps_ni
        jsr msp::pos_at
        mvw cursor, r0
@in:
        lda #VISIBLE-1                  ; one line at a time (VISIBLE-1 lines, one stays as the bridge) : the window is checked
        sta ps_part                     ; after each, so its end / start (any line length, font) never cuts the page short
@part:  lda #1
        sta ps_n
        jsr cur_geom                    ; X = line, cur_cx
        stx ps_i
        lda cur_cx
        sec
        sbc #<TX0
        sta pa_x
        lda cur_cx+1
        sbc #>TX0
        sta pa_x+1
        lda ps_dn
        beq @up
        lda ps_i                        ; down : ni = min(i + n, nlines - 1)
        clc
        adc ps_n
        cmp nlines
        bcc @d1
        lda nlines
        sbc #1
@d1:    sta ps_ni
        sec
        sbc ps_i
        jsr mul10
        lda vt
        clc
        adc v_t
        sta vt
        lda vt+1
        adc v_t+1
        sta vt+1
        jmp @mv
@up:    lda ps_i                        ; up : ni = max(i - n, 0)
        sec
        sbc ps_n
        bcs @u1
        lda #0
@u1:    sta ps_ni
        lda ps_i
        sec
        sbc ps_ni
        jsr mul10
        lda vt
        sec
        sbc v_t
        sta vt
        lda vt+1
        sbc v_t+1
        sta vt+1                        ; (below 0 : clamp_vt)
@mv:    mvw ps_w, vt                    ; the view wanted ; what clamp_vt cuts at the window's end / start is moved after the slide
        jsr clamp_vt
        lda ps_w
        sec
        sbc vt
        sta ps_w
        lda ps_w+1
        sbc vt+1
        sta ps_w+1
        ldx ps_dn                       ; (not onto an image's empty line : up to the image, down past it)
        lda ps_sk,x
        ldx ps_ni
        jsr pad_skip
        stx ps_ni
        jsr msp::pos_at
        mvw cursor, r0
        jsr need_slide
        bcc @nx
        jsr d_maybe_slide_c
        lda vt
        clc
        adc ps_w
        sta vt
        lda vt+1
        adc ps_w+1
        sta vt+1
        jsr clamp_vt
@nx:    dec ps_part
        beq *+5
        jmp @part
        jmp cursor_moved
ps_dn:  .byte 0
ps_sk:  .byte $FF, 1
ps_part: .byte 0
ps_n:   .byte 0
ps_i:   .byte 0
ps_ni:  .byte 0
ps_w:   .word 0
        .segment "V24"
gp_g:   .res 3
        .segment "CODE"

; ---------------- 26f-U : selmove's rest (main.s, OV_ED : the cursor moved, sm_oc before it) : the anchor, the lines ----------------
        .segment "OV_MS"
sm_rest:
        mvw sm_nc, cursor
        mvw sm_oa, anchor               ; (agl follows only a changed anchor : a far one stays, 26d)
        lda anchor                      ; no selection : anchor = old cursor (+1 going back over a char)
        and anchor+1
        cmp #$FF
        bne @a
        mvw anchor, sm_oc
        lda key
        cmp #$9D
        beq @ext
        cmp #$91
        bne @set
@ext:   lda sm_oc
        cmp doclen
        lda sm_oc+1
        sbc doclen+1
        bcs @set
        incw anchor
        jmp @set
@a:     lda sm_oc                       ; direction change : the start character stays selected
        cmp anchor
        lda sm_oc+1
        sbc anchor+1
        bcc @b
        lda sm_nc
        cmp anchor
        lda sm_nc+1
        sbc anchor+1
        bcs @set
        lda anchor
        cmp doclen
        lda anchor+1
        sbc doclen+1
        bcs @set
        incw anchor
        jmp @set
@b:     lda sm_nc
        cmp anchor
        lda sm_nc+1
        sbc anchor+1
        bcc @set
        decw anchor
@set:   lda anchor
        cmp sm_oa
        bne @ag
        lda anchor+1
        cmp sm_oa+1
        beq @sa
@ag:    ld24 win_base                   ; the anchor's global place (the clipboard and the slides use it)
        lda anchor
        ldy anchor+1
        jsr add24w
        st24 agl
@sa:    ocall OV_TBL, tbl_sclk           ; (26f-U : a selection in a table cell stays in it)
        mvw r0, sm_oc                   ; only the lines between the old and the new cursor change
        jsr line_of                     ; (the anchor moves only when the cursor crosses it)
        stx sl_a
        stx sl_b
        mvw r0, cursor
        jsr line_of
        cpx sl_a
        bcs @n1
        stx sl_a
@n1:    cpx sl_b
        bcc @n2
        stx sl_b
@n2:    jmp redraw_sel
sm_nc:  .word 0
sm_oa:  .word 0

; 26f-U : the settings record and plumeu.cfg (moved from ix.s : the line index needed the room)
        .segment "OV_MS"
        .scope fu
sp_cb:  .res 32
        .include "uci.inc"
        .endscope
; the settings record pf_rec (4 bytes) from the variables
pf_build:
        lda p_first                     
        ldx ss_rr
        cpx #RR
        beq :+
        ora #$80
:       ldx md_on
        beq :+
        ora #$40
:       sta pf_rec
        lda sp_on
        cmp #1
        lda p_ph
        bcc :+
        ora #$80
:       sta pf_rec+1
        lda theme                       ; 26f-U : the Prefs : the theme ; fonts (bits 0-1), HUN keys, key click off, overwrite
        sta pf_rec+2
        lda sp_en                       ; (26f-U : bit 6 : English spelling, bit 5 : Autosave off)
        asl
        ora au_off
        asl
        ora hun_on
        asl
        ora snd_off
        asl
        ora overwrite
        asl
        asl
        ora d_small
        eor #$08                        ; (bit 3 : the key click on : 0 in an old record)
        sta pf_rec+3
        rts
; 26f-U : the settings (pf_rec) -> /Flash/config/plumeu.cfg by the Upic itself : no classic, the screen stays
pf_save:
        jsr pf_build
        jsr fu::sp_ult
        bcs @x
        ldx #pf_on-pf_open-1
@c:     lda pf_open,x
        sta fu::sp_cb,x
        dex
        bpl @c
        lda #pf_on-pf_open
        sta fu::sp_cl
        jsr fu::sp_send
        bcs @x
        lda #5                          ; WRITE_DATA : the 4 bytes
        sta fu::sp_cb+1
        lda #0
        sta fu::sp_cb+2
        sta fu::sp_cb+3
        ldx #3
@d:     lda pf_rec,x
        sta fu::sp_cb+4,x
        dex
        bpl @d
        lda #8
        sta fu::sp_cl
        jsr fu::sp_send
        jmp fu::sp_close
@x:     rts
pf_open: .byte 1, 2, $0A, "/Flash/config/plumeu.cfg"      ; (OPEN_FILE : write, made anew)
pf_on:
pf_rec: .res 4
