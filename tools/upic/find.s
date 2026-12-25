; ======================================================================================
; Find / Replace (26d fr_ui_ / fr_do_) : a window at the bottom of the text, two lines, four buttons.
; The search covers the whole document (REU), case and style markers ignored.
; ======================================================================================
FMAX    = 60                    ; characters in a field
FY0     = BOT0-84               ; the window (screen rows)
FX0     = 6
FW      = 2*FIXC-12
FFX     = 70                    ; the fields
FFW     = FW-FFX-8+FX0
FBY     = FY0+62                ; buttons
FBW     = 70
FBH     = 13
        .segment "OV_FIND"
.scope mkof
        .include "markof.inc"
.endscope
.scope fdu
        .include "uidraw.inc"
.endscope
.scope fdr
        .include "dread.inc"
.endscope
.scope fmb
FM_NOBAR = 1
        .include "fmbar.inc"
.endscope

; Edit -> Find... (CTRL+F) : the window until Cancel / RUN/STOP ; the buttons act and the window comes back
find_dialog:
        lda #0
        sta fr_f
@open:  jsr fr_draw
        jsr fr_loop
        sta fr_act
        jsr fr_close
        lda fr_act
        beq @x
        jsr fr_do
        jsr fr_settle
        jmp @open
@x:     rts
; F8 / Find next
find_next:
        lda findtext
        beq @x
        lda #1
        jmp fr_do
@x:     rts

; the view settles before the window comes back
fr_settle:
@l:     lda vp
        cmp vt
        bne @t
        lda vp+1
        cmp vt+1
        beq @x
@t:     jsr tick
        jmp @l
@x:     rts

fr_draw:
        jsr ptr_hide
        jsr cur_hide
        ldw r0, FX0                     ; frame, title
        ldw r1, FW
        lda #FY0
        sta t1
        lda #BOT0-FY0
        sta t2
        lda #C_LGRY                     ; a grey face : the bevel shows
        sta t3
        lda #0
        jsr fdu::bevel
        ldw r0, FX0+1
        ldw r1, FW-2
        lda #FY0+1
        sta t1
        lda #11
        sta t2
        lda #C_ACT
        sta t3
        lda #0
        jsr fdu::bevel
        jsr fdu::use_ufont
        lda #C_BLACK
        jsr pen
        lda #1
        sta g_st
        ldw g_x, FX0+8
        lda #FY0+3
        sta t1
        ldw p0, s_fttl
        jsr fdu::utext
        lda #0
        sta g_st
        ldw g_x, FX0+10                 ; labels
        lda #FY0+20
        sta t1
        ldw p0, s_ffind
        jsr fdu::utext
        ldw g_x, FX0+10
        lda #FY0+40
        sta t1
        ldw p0, s_frepl
        jsr fdu::utext
        lda #0                          ; buttons
        sta fr_b
@b:     jsr fr_button
        inc fr_b
        lda fr_b
        cmp #4
        bne @b
        jsr fr_fields
        jsr fdu::font_restore
        jmp ptr_show

; the two fields (the active one with its cursor)
fr_fields:
        lda #0
        jsr fr_field
        lda #1
fr_field:
        sta fr_i
        ldw r0, FFX
        ldw r1, FFW
        ldx fr_i
        lda fr_fy,x
        sta t1
        lda #12
        sta t2
        lda #C_WHITE
        sta t3
        lda #1
        jsr fdu::bevel
        jsr fdu::use_ufont
        lda #C_BLACK
        jsr pen
        lda #0
        sta g_st
        ldw g_x, FFX+4
        ldx fr_i
        lda fr_fy,x
        clc
        adc #2
        sta t1
        ldw p0, findtext
        lda fr_i
        beq @t
        ldw p0, reptext
@t:     jsr fdu::utext
        lda fr_i                        ; the cursor : a bar after the text
        cmp fr_f
        bne @x
        lda g_x
        sta r0
        lda g_x+1
        sta r0+1
        ldw r1, 2
        ldx fr_i
        lda fr_fy,x
        clc
        adc #2
        sta t1
        lda #8
        sta t2
        lda #C_BLACK
        jsr fdu::box
@x:     rts
fr_fy:  .byte FY0+18, FY0+38

fr_button:
        ldx fr_b
        lda fr_bx,x
        sta r0
        lda #0
        sta r0+1
        ldw r1, FBW
        lda #FBY
        sta t1
        lda #FBH
        sta t2
        lda #C_ACT
        sta t3
        lda #0
        jsr fdu::bevel
        jsr fdu::use_ufont
        lda #C_BLACK
        jsr pen
        lda #1
        sta g_st
        ldx fr_b
        lda fr_bl,x
        sta p0
        lda fr_blh,x
        sta p0+1
        jsr fdu::utextw
        ldx fr_b
        lda fr_bx,x
        clc
        adc #FBW/2
        sta g_x
        lda #0
        adc #0
        sta g_x+1
        lsr r1+1
        ror r1
        lda g_x
        sec
        sbc r1
        sta g_x
        bcs @c
        dec g_x+1
@c:     lda #FBY+3
        sta t1
        jsr fdu::utext
        lda #0
        sta g_st
        rts
fr_bx:  .byte FX0+8, FX0+8+FBW+6, FX0+8+2*(FBW+6), FX0+8+3*(FBW+6)
fr_bl:  .byte <s_fnext, <s_frnext, <s_frall, <s_fcan
fr_blh: .byte >s_fnext, >s_frnext, >s_frall, >s_fcan

; the window goes : the text under it drawn again
fr_close:
        jsr ptr_hide
        lda vp                          ; to the bottom of the view (below the text end too : blank)
        clc
        adc #<(RR-1)
        sta r0
        lda vp+1
        adc #>(RR-1)
        sta r0+1
        jsr div10
        pha
        lda #FY0-TOPB                   ; lines from (vp + FY0 - TOPB) / 10 to the bottom
        clc
        adc vp
        sta r0
        lda vp+1
        adc #0
        sta r0+1
        jsr div10
        tax
        pla
        tay
        jsr draw_lines
        jmp ptr_show

; the keys and clicks of the window -> A = 0 cancelled, 1 find next, 2 replace + next, 3 replace all
fr_loop:
        lda m_btn
        sta fr_btn
@l:     jsr ptr_refresh
        jsr wait_frame
        ldx kq_h
        cpx kq_t
        bne @key
        jmp @ms
@key:   lda KEYQ,x
        sta key_i
        lda KEYQ+KQN,x
        sta key_m
        inx
        txa
        and #KQN-1
        sta kq_h
        lda key_i
        cmp #63                         ; RUN/STOP : cancel
        bne @k1
        lda #0
        rts
@k1:    cmp #1                          ; RETURN : find next on the find line, replace + next on the other
        bne @k2
        lda findtext
        beq @l
        lda fr_f
        clc
        adc #1
        rts
@k2:    cmp #7                          ; cursor up / down, TAB (CTRL+I) : the other line
        beq @sw
        cmp #33
        bne @k3
        lda key_m
        and #4
        beq @k3
@sw:    lda fr_f
        eor #1
        sta fr_f
        jsr fr_redraw
        jmp @l
@k3:    lda key_i
        cmp #0                          ; INST/DEL : back one
        bne @k4
        jsr fr_buf
        cpy #0
        beq @l
        dey
        lda #0
        sta (p0),y
        jsr fr_redraw
        jmp @l
@k4:    lda #OV_ED                      ; a character : the editor's decoding (keyboard layout, accents)
        sta oc_n
        ldx #<dec_tr
        ldy #>dec_tr
        jsr ovl_call
        ldx key                         ; the 0 key : 0 after a digit, else o umlaut
        cpx #$FD
        bne @n0
        jsr fr_buf
        lda #139
        cpy #0
        beq @n0
        dey
        lda (p0),y
        cmp #'0'
        bcc @oe
        cmp #'9'+1
        bcs @oe
        lda #'0'
        bne @n0
@oe:    lda #139
@n0:    cmp #32
        bcs *+5
        jmp @l
        cmp #FLIM
        bcc *+5
        jmp @l
        sta fr_c
        jsr fr_buf
        cpy #FMAX
        bcc *+5
        jmp @l
        lda fr_c
        sta (p0),y
        iny
        lda #0
        sta (p0),y
        jsr fr_redraw
        jmp @l
@ms:    lda m_btn
        cmp fr_btn
        bne @mb
        jmp @l
@mb:    sta fr_btn
        cmp #0
        bne @mc
        jmp @l
@mc:    lda m_y                         ; the fields : the line
        cmp #FY0+18
        bcc @mbt
        cmp #FY0+50
        bcs @mbt
        lda m_x+1
        bne @fl
        lda m_x
        cmp #FFX
        bcc @mbt
@fl:    lda m_y
        cmp #FY0+36
        lda #0
        rol
        cmp fr_f
        bne @fs
        jmp @l
@fs:    sta fr_f
        jsr fr_redraw
        jmp @l
@mbt:   lda m_y                         ; the buttons
        cmp #FBY
        bcc @lj
        cmp #FBY+FBH
        bcs @lj
        ldx #3                          ; (16 bits : Cancel reaches past x 255)
@bt:    lda m_x
        sec
        sbc fr_bx,x
        tay
        lda m_x+1
        sbc #0
        bne @bn
        cpy #FBW
        bcc @hit
@bn:    dex
        bpl @bt
@lj:    jmp @l
@hit:   cpx #3
        bne @act
        lda #0
        rts
@act:   lda findtext
        beq @lj
        inx
        txa
        rts
FLIM    = 190
; p0 = the active buffer, Y = its length
fr_buf: ldw p0, findtext
        lda fr_f
        beq @l
        ldw p0, reptext
@l:     ldy #0
@c:     lda (p0),y
        beq @x
        iny
        bne @c
@x:     rts
fr_redraw:
        jsr ptr_hide
        jsr fr_fields
        jsr fdu::font_restore
        jmp ptr_show

; ---------------- the actions ----------------
; A = 1 find next, 2 replace + next (if the selection is a match), 3 replace all
fr_do:  cmp #3
        bne @n3
        jmp repl_all
@n3:    cmp #2
        bne @f
        jsr sel_is_match
        bcc @f
        jsr sel_range
        mvw fr_a, dl_lo
        mvw fr_b2, dl_hi
        jsr repl_range
@f:     jsr find_one
        bcs @x
        lda #MSG_NFOUND
        ocall OV_DLG, dlg_show
@x:     rts

; the next match after the cursor / selection, then from the start ; selected (26d find_one) : C = 1 found
find_one:
        lda findtext
        bne @g
        clc
        rts
@g:     jsr has_selection               ; start = win_base + (selection end or cursor)
        bcc @c
        jsr sel_range
        mvw r0, dl_hi
        jmp @s
@c:     mvw r0, cursor
@s:     ld24 win_base
        lda r0
        ldy r0+1
        jsr add24w
        st24 fr_st
        st24 fr_from
        lda #$FF                        ; to : the end
        sta fr_to
        sta fr_to+1
        sta fr_to+2
        jsr find_range
        bcs @hit
        z24 fr_from                     ; from the start to start + 1
        ld24 fr_st
        lda #1
        ldy #0
        jsr add24w
        st24 fr_to
        jsr find_range
        bcs @hit
        clc
        rts
@hit:   jsr clear_selection             ; the old selection drawn plain first
        ld24 fms                        ; the match into the window
        cp24 win_base
        bcc @rel
        ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
        ldx #fme-V24
        jsr cmp24
        bcs @in
@rel:   ld24 fms
        jsr fr_back400
        ocall OV_SPL, para_near
        ocall OV_DOC, relocate
        jsr set_vmax
        lda #0
        sta vp
        sta vp+1
        sta vt
        sta vt+1
        jsr set_r0
        jsr draw_view
@in:    ld24 fms                        ; the selection : the match, the cursor at its end
        sb24 win_base
        mvw anchor, a24
        ld24 fms
        st24 agl
        ld24 fme
        sb24 win_base
        mvw cursor, a24
        mvw r0, anchor                  ; its lines drawn ; the view : the match 3 lines from the top
        jsr line_of
        stx fr_la
        mvw r0, cursor
        jsr line_of
        txa
        tay
        ldx fr_la
        jsr draw_lines
        lda fr_la
        sec
        sbc #3
        bcs @t
        lda #0
@t:     jsr mul10
        mvw vt, v_t
        jsr clamp_vt
        jsr cursor_moved
        uidirty UI_STAT|UI_THUMB
        sec
        rts
fr_back400:
        lda a24+2
        bne @s
        lda a24
        cmp #<400
        lda a24+1
        sbc #>400
        bcs @s
        z24 a24
        rts
@s:     lda #<400
        ldy #>400
        jmp sub24w

; search [fr_from, fr_to) in pieces of FBN bytes with an overlap of FBN/2 -> fms, fme (C = 1 found)
FPC     = 192                   ; a step ; the piece read is 2 * FPC capped at 256 (the find text fits the overlap)
FRBUF   = $CF00                 ; (above the overlay's code, not part of its image)
find_range:
        ld24 win_base                   ; to = min(to, total)
        lda doclen
        ldy doclen+1
        jsr add24w
        ad24 suf_len
        st24 fr_tot
        ldx #fr_to-V24
        jsr cmp24
        bcs @g
        st24 fr_to
@g:     lda findtext                    ; the first letter : its lower and upper case byte (the scan only stops there)
        jsr lower
        sta fr_f0
        sta fr_f1
        cmp #'a'
        bcc @f
        cmp #'z'+1
        bcs @f
        and #$DF
        sta fr_f1
@f:     ld24 fr_from                    ; g = from
        st24 fr_g
        ld24 fr_to                      ; over 100 KB to search : the fast way with the bar
        sb24 fr_from
        jsr fmb::fm_ta
@l:     ld24 fr_g                       ; g < to ?
        cp24 fr_to
        bcc @rd
        jsr fr_fe
        clc
        rts
@rd:    ld24 fr_to
        sb24 fr_g
        jsr fmb::fm_sa
        ld24 fr_tot                     ; n = min(2 * FPC, tot - g)
        sb24 fr_g
        lda #255                        ; (an 8-bit index)
        sta r2
        lda #0
        sta r2+1
        jsr fdr::k_min
        mvw fr_n, r2
        ld24 fr_g
        ldw r0, FRBUF
        jsr fdr::dread
        lda #FPC                        ; the count : min(FPC, n, to - g), once a piece
        cmp fr_n
        bcc @c1
        lda fr_n
@c1:    sta fr_ct
        ld24 fr_to
        sb24 fr_g
        lda a24+2
        ora a24+1
        bne @c2
        lda a24
        cmp fr_ct
        bcs @c2
        sta fr_ct
@c2:    ldx #0
@sc:    cpx fr_ct                       ; the scan : only the first letter (fast)
        bcs @nx
        lda FRBUF,x
        cmp fr_f0
        beq @cd
        cmp fr_f1
        beq @cd
        inx
        bne @sc
@cd:    stx fr_i
        ldy #0                          ; k over the find text, q over the buffer (markers skipped)
        ldx fr_i
@k:     lda findtext,y
        beq @found
        cpx fr_n
        bcs @ni
        lda FRBUF,x
        stx fr_q
        jsr mk_dec
        ldx fr_q
        bcs @sk
        lda FRBUF,x
        jsr lower
        sta fr_c
        lda findtext,y
        jsr lower
        cmp fr_c
        bne @ni
        iny
@sk:    inx
        jmp @k
@found: stx fr_q                        ; fms = g + i, fme = g + q
        ld24 fr_g
        lda fr_i
        ldy #0
        jsr add24w
        st24 fms
        ld24 fr_g
        lda fr_q
        ldy #0
        jsr add24w
        st24 fme
        jsr fr_fe
        sec
        rts
@ni:    ldx fr_i
        inx
        jmp @sc
@nx:    ld24 fr_g
        lda #FPC
        ldy #0
        jsr add24w
        st24 fr_g
        jmp @l
fr_fe:  lda #0                          ; (the fast way off : the picture back)
        sta dm_fast
        rts
fr_f0:  .byte 0
fr_f1:  .byte 0
fr_ct:  .byte 0
lower:  cmp #'A'
        bcc @x
        cmp #'Z'+1
        bcs @x
        ora #$20
@x:     rts

; C = 1 : the selection is exactly the find text (26d sel_is_match)
sel_is_match:
        jsr has_selection
        bcc @n
        jsr sel_range
        mvw r1, dl_lo
        ldy #0
@l:     lda r1
        cmp dl_hi
        lda r1+1
        sbc dl_hi+1
        bcs @e
        mvw r0, r1
        sty fr_q
        jsr tget
        ldy fr_q
        jsr mk_dec
        bcs @sk
        jsr tget
        jsr lower
        sta fr_c
        ldy fr_q
        lda findtext,y
        beq @n
        jsr lower
        cmp fr_c
        bne @n
        iny
@sk:    incw r1
        jmp @l
@e:     lda findtext,y
        bne @n
        cpy #0
        beq @n
        sec
        rts
@n:     clc
        rts

; [fr_a, fr_b2) replaced by the replace text, with the style of the match's first letter (26d repl_range)
repl_range:
        mvw r0, fr_a                    ; p0 : the first non-marker
@p:     lda r0
        cmp fr_b2
        lda r0+1
        sbc fr_b2+1
        bcs @p1
        jsr tget
        jsr mk_dec
        bcc @p1
        incw r0
        jmp @p
@p1:    jsr style_before
        sta fr_st1
        mvw r0, fr_a
        jsr style_before
        sta fr_here
        mvw r0, fr_b2
        jsr style_before
        sta fr_aft
        ldx #0                          ; the bytes : [marker] text [marker]
        lda fr_st1
        cmp fr_here
        beq @t
        jsr mkof::mark_of
        sta fr_seq
        ldx #1
@t:     ldy #0
@tc:    lda reptext,y
        beq @te
        sta fr_seq,x
        inx
        iny
        bne @tc
@te:    stx fr_n
        lda fr_aft
        cmp fr_st1
        beq @r
        lda fr_b2
        cmp doclen
        lda fr_b2+1
        sbc doclen+1
        bcs @r
        mvw r0, fr_b2
        jsr tget
        jsr mk_dec
        bcs @r
        lda fr_aft
        jsr mkof::mark_of
        ldx fr_n
        sta fr_seq,x
        inc fr_n
@r:     lda #$FF
        sta anchor
        sta anchor+1
        mvw cursor, fr_a
        mvw rp_a, fr_a
        mvw rp_b, fr_b2
        lda fr_n
        sta rp_n
        ldw rp_src, fr_seq
        jsr replace
        bcc @x
        ldy #0                          ; cursor = a + (st != here) + m
@m:     lda reptext,y
        beq @me
        iny
        bne @m
@me:    tya
        clc
        adc fr_a
        sta cursor
        lda fr_a+1
        adc #0
        sta cursor+1
        lda fr_st1
        cmp fr_here
        beq @x
        incw cursor
@x:     rts

; every match replaced (26d repl_all ; no progress bar yet)
repl_all:
        lda #0
        sta fr_cnt
        sta fr_cnt+1
        lda #1
        sta quiet
        z24 fr_pos
@l:     ld24 fr_pos
        st24 fr_from
        lda #$FF
        sta fr_to
        sta fr_to+1
        sta fr_to+2
        jsr find_range
        bcs *+5
        jmp @e
        lda fr_cnt+1                    ; many : no journal (faster), the undo history goes at the end
        bne @nj
        lda fr_cnt
        cmp #50
        bne @nj
        lda #1
        sta jr_off
@nj:    ld24 fms                        ; the match into the window
        cp24 win_base
        bcc @rel
        ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
        ldx #fme-V24
        jsr cmp24
        bcs @in
@rel:   ld24 fms
        jsr fr_back400
        ocall OV_SPL, para_near
        ocall OV_DOC, relocate
@in:    ld24 fms
        sb24 win_base
        mvw fr_a, a24
        ld24 fme
        sb24 win_base
        mvw fr_b2, a24
        jsr repl_range
        bcc @e
        incw fr_cnt
        ld24 win_base                   ; on after the replacement
        lda cursor
        ldy cursor+1
        jsr add24w
        st24 fr_pos
        jmp @l
@e:     lda jr_off
        beq @j
        lda #0
        sta jr_off
        ocall OV_UNDO, jr_clear
@j:     lda #0
        sta quiet
        lda #$FF
        sta anchor
        sta anchor+1
        jsr layout_all
        jsr set_vmax
        jsr clamp_vt
        mvw vp, vt
        jsr set_r0
        jsr draw_view
        jsr cursor_moved
        uidirty UI_STAT|UI_THUMB|UI_TITLE
        lda fr_cnt                      ; n replaced
        ora fr_cnt+1
        bne @n
        lda #MSG_NFOUND
        ocall OV_DLG, dlg_show
        rts
@n:     mvw fr_n2, fr_cnt
        lda #MSG_REPL
        ocall OV_DLG, dlg_count
        rts

s_fttl:  .byte "Find / Replace", 0
s_ffind: .byte "Find:", 0
s_frepl: .byte "Replace:", 0
s_fnext: .byte "Find next", 0
s_frnext: .byte "Repl.+next", 0
s_frall: .byte "Repl. all", 0
s_fcan:  .byte "Cancel", 0
fr_f:   .byte 0
fr_act: .byte 0
fr_b:   .byte 0
fr_i:   .byte 0
fr_btn: .byte 0
fr_c:   .byte 0
fr_q:   .byte 0
fr_n:   .byte 0
fr_la:  .byte 0
fr_a:   .word 0
fr_b2:  .word 0
fr_st1: .byte 0
fr_here: .byte 0
fr_aft: .byte 0
fr_cnt: .word 0
fr_seq: .res FMAX+4
findtext: .res FMAX+1
reptext:  .res FMAX+1
        .segment "V24"
fms:    .res 3
fme:    .res 3
        .segment "CODE"
fr_st   = ug                    ; (24-bit temporaries shared with the undo overlay : never at the same time)
fr_from = cl_lo
fr_to   = cl_hi
fr_tot  = cl_g
fr_g    = ugp
fr_pos  = ura
