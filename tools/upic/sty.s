; ======================================================================================
; Styles (26d apply_style : bold / italic / underline / plain, colours, RVS), alignment (set_align)
; ======================================================================================
        .segment "OV_STY"
; A = 1 2 4 style toggle, 0 plain, $40|c colour c, $80 RVS on, $20 RVS off
apply_style_a:
        sta as_bit
        lda #0
        sta as_off
        sta as_one
        lda as_bit
        cmp #$20
        bne @r
        inc as_off
        lda #$80
        sta as_bit
@r:     and #$40
        sta as_col
        lda as_bit
        and #7
        asl
        asl
        asl
        ora #$40
        sta as_cv
        jsr has_selection
        bcc *+5
        jmp @sel
        lda as_bit                      ; no selection : the character under the cursor (or before it)
        bne *+5
        jmp @typ
        mvw r0, cursor
@s1:    lda r0
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @bef
        jsr tget
        jsr mk_dec
        bcc @s2
        incw r0
        jmp @s1
@s2:    jsr tget
        cmp #13
        beq @bef
        lda #1
        sta as_one
        mvw as_b, r0
        incw as_b
        mvw as_a, cursor
        jmp @go
@bef:   mvw r0, cursor
@b1:    lda r0
        ora r0+1
        beq @typ
        decw r0
        jsr tget
        jsr mk_dec
        bcs @b1
        jsr tget
        cmp #13
        beq @typ
        lda #2
        sta as_one
        mvw as_a, r0
        incw r0
        mvw as_b, r0
        jmp @go
@typ:   lda as_col                      ; the typing style only
        beq @t1
        lda style
        and #$78
        cmp as_cv
        bne @t0
        lda style
        and #$87
        sta style
        jmp @tx
@t0:    lda style
        and #$87
        ora as_cv
        sta style
        jmp @tx
@t1:    lda as_bit
        cmp #$80
        bne @t2
        lda style
        ldx as_off
        beq @on
        and #$7F
        jmp @t9
@on:    ora #$80
        jmp @t9
@t2:    lda as_bit
        beq @t3
        eor style
        jmp @t9
@t3:    lda #0
@t9:    sta style
@tx:    lda style
        bpl @tz
        and #$F9
        sta style
@tz:    uidirty UI_TOOLS
        rts
@sel:   jsr sel_range
        mvw as_a, dl_lo
        mvw as_b, dl_hi
@go:    mvw r0, as_a                    ; start style ; "every" : all of it already has the property
        jsr style_before
        sta as_start
        sta as_old
        lda #1
        sta as_every
        mvw r1, as_a
@e1:    lda r1
        cmp as_b
        lda r1+1
        sbc as_b+1
        bcs @e9
        mvw r0, r1
        jsr tget
        jsr mk_dec
        bcc @e2
        sta as_old
        jmp @e3
@e2:    lda as_col
        beq @e4
        lda as_old
        and #$78
        cmp as_cv
        bne @no
        beq @e3
@e4:    lda as_old
        and as_bit
        bne @e3
@no:    lda #0
        sta as_every
        jmp @e9
@e3:    incw r1
        jmp @e1
@e9:    lda as_bit
        cmp #$80
        bne @cnt
        lda as_off
        sta as_every
@cnt:   lda #0                          ; the markers to add : room check
        sta as_need
        sta as_need+1
        lda as_start
        sta as_emit
        sta as_old
        mvw r1, as_a
@c1:    lda r1
        cmp as_b
        lda r1+1
        sbc as_b+1
        bcs @c9
        mvw r0, r1
        jsr tget
        jsr mk_dec
        bcc @c2
        sta as_old
        jmp @c3
@c2:    jsr newst
        cmp as_emit
        beq @c3
        sta as_emit
        incw as_need
@c3:    incw r1
        jmp @c1
@c9:    lda doclen                      ; doclen + need + 1 > MAXDOC : full
        sec
        adc as_need
        tax
        lda doclen+1
        adc as_need+1
        cpx #<(MAXDOC+1)
        sbc #>(MAXDOC+1)
        bcc @room
        rts
@room:  mvw rp_a, as_a                  ; the old bytes to R (undo)
        mvw rp_b, as_b
        jsr jr_rem
        lda doclen                      ; selection and the rest to the top of the buffer
        sec
        sbc as_a
        sta mm_n
        lda doclen+1
        sbc as_a+1
        sta mm_n+1
        lda #<(TEXT+MAXDOC)
        sec
        sbc mm_n
        sta mm_d
        sta as_rd
        lda #>(TEXT+MAXDOC)
        sbc mm_n+1
        sta mm_d+1
        sta as_rd+1
        lda as_a
        clc
        adc #<TEXT
        sta mm_s
        sta as_q
        lda as_a+1
        adc #>TEXT
        sta mm_s+1
        sta as_q+1
        jsr memmove
        lda as_b                        ; end = rd + (b - a)
        sec
        sbc as_a
        sta as_end
        lda as_b+1
        sbc as_a+1
        sta as_end+1
        lda as_end
        clc
        adc as_rd
        sta as_end
        lda as_end+1
        adc as_rd+1
        sta as_end+1
        lda as_start
        sta as_emit
        sta as_old
@w1:    lda as_rd                       ; rewrite in one pass with the new markers
        cmp as_end
        lda as_rd+1
        sbc as_end+1
        bcs @w9
        ldy #0
        lda (as_rd),y
        sta as_c
        jsr mk_dec
        bcc @w2
        sta as_old
        jmp @w3
@w2:    jsr newst
        cmp as_emit
        beq @w4
        sta as_emit
        jsr mark_of
        jsr put_q
@w4:    lda as_c
        jsr put_q
@w3:    incw as_rd
        jmp @w1
@w9:    lda as_q                        ; sel_end
        sec
        sbc #<TEXT
        sta as_se
        lda as_q+1
        sbc #>TEXT
        sta as_se+1
        lda as_emit                     ; back to the old style after it
        cmp as_old
        beq @wd
        lda as_end
        cmp #<(TEXT+MAXDOC)
        lda as_end+1
        sbc #>(TEXT+MAXDOC)
        bcs @wd
        ldy #0
        lda (as_end),y
        jsr mk_dec
        bcs @wd
        lda as_old
        jsr mark_of
        jsr put_q
@wd:    mvw mm_d, as_q                  ; the rest back down
        mvw mm_s, as_end
        lda #<(TEXT+MAXDOC)
        sec
        sbc as_end
        sta mm_n
        lda #>(TEXT+MAXDOC)
        sbc as_end+1
        sta mm_n+1
        jsr memmove
        lda as_q                        ; doclen = w + rest
        sec
        sbc #<TEXT
        sta as_w
        lda as_q+1
        sbc #>TEXT
        sta as_w+1
        lda as_w
        clc
        adc mm_n
        sta doclen
        lda as_w+1
        adc mm_n+1
        sta doclen+1
        lda dirty
        bne @dt
        inc dirty
        uidirty UI_TITLE
@dt:    mvw jl_a, as_a                  ; the journal
        lda as_b
        sec
        sbc as_a
        sta jl_d
        lda as_b+1
        sbc as_a+1
        sta jl_d+1
        lda as_w
        sec
        sbc as_a
        sta jl_n
        lda as_w+1
        sbc as_a+1
        sta jl_n+1
        jsr jr_log
        mvw anchor, as_a                ; the selection : the restyled text
        ld24 win_base
        lda as_a
        ldy as_a+1
        jsr add24w
        st24 agl
        mvw cursor, as_se
        lda as_one
        beq @ns
        lda #$FF
        sta anchor
        sta anchor+1
        lda as_one
        cmp #1
        bne @ns
        mvw cursor, as_a
@ns:    mvw rl_p, as_a
        mvw rl_oe, as_b
        mvw rl_ne, as_w
        jsr relayout
        lda rl_all
        beq @part
        ldx rl_first
        ldy nlines
        jmp @dr
@part:  mvw r0, as_se                   ; the selection's last line too
        jsr line_of
        cpx rl_last
        bcc @p1
        stx rl_last
@p1:    ldx rl_from
        ldy rl_last
@dr:    jsr draw_lines
        jsr set_vmax
        mvw r0, cursor                  ; the B I U buttons : the style under the cursor
        jsr tget
        jsr mk_dec
        bcc @sb
        incw r0
@sb:    jsr style_before
        sta style
        uidirty UI_TOOLS|UI_STAT
        jmp follow
; new state for old state as_old (26d NEWST, RVS keeps only bold) -> A
newst:  lda as_col
        beq @n1
        lda as_old
        and #$87
        ldx as_every
        bne @rv
        ora as_cv
        jmp @rv
@n1:    lda as_bit
        bne @n2
        lda #0
        rts
@n2:    lda as_every
        beq @or
        lda as_bit
        eor #$FF
        and as_old
        jmp @rv
@or:    lda as_old
        ora as_bit
@rv:    tax
        bpl @x
        and #$F9
        rts
@x:     txa
        rts
put_q:  ldy #0
        sta (as_q),y
        incw as_q
        rts

; ---------------- alignment (26d set_align, the paragraphs in the window) ----------------
; A = 0 left, 1 centre, 2 right, 3 justify
set_align_a:
        tax
        lda al_code,x
        sta al_c
        jsr sel_range                   ; the paragraphs from sel_lo to sel_hi (or the cursor)
        mvw al_lo, dl_lo
        mvw al_p, dl_hi
        lda al_p                        ; a selection : its last character
        cmp al_lo
        bne @d
        lda al_p+1
        cmp al_lo+1
        beq @l
@d:     decw al_p
@l:     mvw r0, al_p                    ; q = start of the paragraph of p
@bk:    lda r0
        ora r0+1
        beq @q
        decw r0
        jsr tget
        cmp #13
        bne @bk
        incw r0
@q:     mvw al_q, r0
        lda #0                          ; cur = alignment code at q
        sta al_cur
        lda al_q
        cmp doclen
        lda al_q+1
        sbc doclen+1
        bcs @cmp
        mvw r0, al_q
        jsr tget
        sta al_t
        jsr is_al
        bcc @cmp
        lda al_t
        sta al_cur
@cmp:   lda al_cur
        cmp al_c
        beq @nx
        mvw rp_a, al_q
        mvw rp_b, al_q
        ldw rp_src, al_c
        lda al_c
        beq @del
        lda #1
        sta rp_n
        lda al_cur
        beq @ins
        incw rp_b                       ; replace the code
        jsr replace
        jmp @nx
@ins:   jsr replace                     ; insert : the positions after q move on
        lda #1
        jsr al_shift
        jmp @nx
@del:   lda #0
        sta rp_n
        incw rp_b
        jsr replace
        lda #$FF
        jsr al_shift
@nx:    lda al_q                        ; the first paragraph done ?
        cmp al_lo
        lda al_q+1
        sbc al_lo+1
        bcc @dn
        beq @dn
        lda al_q
        ora al_q+1
        beq @dn
        mvw al_p, al_q                  ; the previous paragraph
        decw al_p
        jmp @l
@dn:    jsr cursor_moved
        uidirty UI_TOOLS
        rts
; cursor / anchor after q move by A (+1 / -1)
al_shift:
        sta al_t
        lda cursor
        cmp al_q
        lda cursor+1
        sbc al_q+1
        bcc @a
        lda al_t
        bmi @cd
        incw cursor
        jmp @a
@cd:    lda cursor
        cmp al_q
        bne @c2
        lda cursor+1
        cmp al_q+1
        beq @a
@c2:    decw cursor
@a:     lda anchor
        and anchor+1
        cmp #$FF
        beq @x
        lda anchor
        cmp al_q
        lda anchor+1
        sbc al_q+1
        bcc @x
        lda al_t
        bmi @ad
        incw anchor
        rts
@ad:    decw anchor
@x:     rts
; ---------------- next colour theme (CTRL + <-) : the colours of the text area are remapped in place ----------------
TMAP    = PSAVE                 ; 256-byte byte map (the pointer is hidden meanwhile)
theme_next:
        jsr ptr_hide                    ; (the byte map uses the pointer's save area)
        ldx #15                         ; map : identity
@id:    txa
        sta th_map,x
        dex
        bpl @id
        lda theme                       ; old colours by role (low priority first : the later wins)
        asl
        asl
        asl
        sta th_o
        ldx #7
@oc:    txa
        ora th_o
        tay
        lda inkc,y
        sta th_old,x
        dex
        bpl @oc
        lda selc
        sta th_old+8
        lda ink
        sta th_old+9
        lda paper
        sta th_old+10
        lda theme
        clc
        adc #1
        and #3
        sta theme
        jsr set_theme
        asl
        lda theme
        asl
        asl
        asl
        sta th_o
        ldx #0                          ; map[old role colour] = new role colour
@nm:    txa
        cmp #8
        bcs @s
        ora th_o
        tay
        lda inkc,y
        jmp @st
@s:     cpx #8
        bne @s9
        lda selc
        jmp @st
@s9:    cpx #9
        bne @s10
        lda ink
        jmp @st
@s10:   lda paper
@st:    ldy th_old,x
        sta th_map,y
        inx
        cpx #11
        bne @nm
        ldx #0                          ; the byte map : both nibbles
@bm:    txa
        and #15
        tay
        lda th_map,y
        sta th_t
        txa
        lsr
        lsr
        lsr
        lsr
        tay
        lda th_map,y
        asl
        asl
        asl
        asl
        ora th_t
        sta TMAP,x
        inx
        bne @bm
        ldx #2                          ; the text area : ring rows of the columns 2 .. FIXC-1
@col:   lda COLHI,x
        sta g_p+1
        lda #0
        sta g_p
        ldy #RING0
@row:   lda (g_p),y
        sta @ix+1
@ix:    lda TMAP
        sta (g_p),y
        iny
        cpy #RING0+RR
        bne @row
        inx
        cpx #FIXC
        bne @col
        lda COLHI                       ; the left border : white | window colour, window colour | black
        sta g_p+1
        lda act
        asl
        asl
        asl
        asl
        ora #C_WHITE
        jsr @bd
        lda COLHI+1
        sta g_p+1
        lda act
        jsr @bd
        lda #$FF
        sta g_pen
        sta f2_fg
        ocall OV_UI, draw_chrome
        jmp ptr_show
@bd:    ldy #RING0
@b1:    sta (g_p),y
        iny
        cpy #RING0+RR
        bne @b1
        rts
th_map: .res 16
th_old: .res 11
th_o:   .byte 0
th_t:   .byte 0
; ---------------- Style -> Small font (26d set_small) ----------------
font_toggle:
        lda d_small
        eor #1
        sta d_small
        jsr font_load
        lda #$FF
        sta g_pen
        sta f2_fg
        jsr layout_all
        mvw r0, cursor                  ; the cursor's line near the top (3 lines above it)
        jsr line_of
        txa
        sec
        sbc #3
        bcs @t
        lda #0
@t:     jsr mul10
        mvw vt, v_t
        jsr set_vmax
        mvw vp, vt
        jsr set_r0
        jsr draw_view
        jsr cursor_moved
        lda #UI_STAT|UI_TOOLS|UI_THUMB
        ora ui_dirty
        sta ui_dirty
        rts
al_code: .byte 0, AL_C, AL_R, AL_J
al_c:   .byte 0
al_cur: .byte 0
al_t:   .byte 0
al_lo:  .word 0
al_p:   .word 0
al_q:   .word 0
as_bit: .byte 0
as_off: .byte 0
as_one: .byte 0
as_col: .byte 0
as_cv:  .byte 0
as_start: .byte 0
as_old: .byte 0
as_every: .byte 0
as_emit: .byte 0
as_c:   .byte 0
as_a:   .word 0
as_b:   .word 0
as_need: .word 0
as_se:  .word 0
as_w:   .word 0
        .segment "CODE"
