; ======================================================================================
; Styles (26d apply_style : bold / italic / underline / plain, colours, RVS), alignment (set_align)
; ======================================================================================
ALBK    = MAXDOC-592            ; (align : the window starts this far before g ; 2000 with the 2592 window)
        .segment "OV_STY"
.scope mkos
        .include "markof.inc"
.endscope
; A = 1 2 4 style toggle, 0 plain, $40|c colour c, $80 RVS on, $20 RVS off
apply_style_a:
        ldx d_cl                        ; (26f-U : Markdown : plain, bold, italic only ; plain text : none)
        beq :+
        cpx #2
        beq as_r
        cmp #3
        bcc :+
as_r:   rts
:       sta as_bit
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
        jmp as_go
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
        jmp as_go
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
@sel:   ocall OV_TBL, sel_in        ; (26d : a selection beyond the window is not restyled)
        bcs @si
        lda #MSG_BIGSEL
        ocall OV_DLG, dlg_show
        rts
@si:    jsr sel_range
        mvw as_a, dl_lo
        mvw as_b, dl_hi
        ocall OV_TBL, tbl_selc          ; (26f-U : a selection in a table cell : its pieces, tbl_sty)
        bmi as_go
        ocall OV_TBL, tbl_sty
        rts
as_gp:  mvw as_a, r0                    ; (from tbl_sty : r0, r1 the piece)
        mvw as_b, r1
as_go:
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
        jsr mkos::mark_of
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
        jsr mkos::mark_of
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
        ocall OV_UNDO, jr_log          ; (26f-U : the journal in OV_UNDO)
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
        lda as_one                      ; (fix82 : the letter before the cursor restyled (at a line's end) : its new
        cmp #2                          ; style is typed on - not the old one that comes back after it (26d skipped
        beq @sb                         ; that marker : one red letter, then black)
        lda r0                          ; (fix81 : not past the end : at the document's end the byte there is not
        cmp doclen                      ; the document's - a junk marker made the typing style junk after CTRL+3)
        lda r0+1
        sbc doclen+1
        bcs @sb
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
        ldx d_cl
        beq :+
        rts
:       tax
        lda al_code,x
        sta al_c
        lda #0
        sta al_sel
        sta al_skip
        sta al_big
        sta al_fin
        ld24 win_base                   ; gcg = win_base + cursor
        lda cursor
        ldy cursor+1
        jsr add24w
        st24 AGC
        st24 AGLO
        st24 AG
        lda anchor
        and anchor+1
        cmp #$FF
        beq @c
        inc al_sel                      ; a selection : glo = min, g = max - 1 (its last character)
        ld24 agl
        cp24 AGC
        bcs @ah
        st24 AGLO
        jmp @g1
@ah:    st24 AG
@g1:    ld24 AG
        cp24 AGLO
        beq @c
        lda #1
        ldy #0
        jsr sub24w
        st24 AG
@c:     ld24 AG                         ; big = g - glo > 4000 : no journal (faster), the undo history goes
        sb24 AGLO
        lda a24+2
        bne @bg
        lda #<4000
        cmp a24
        lda #>4000
        sbc a24+1
        bcs @nb
@bg:    inc al_big
        lda #1
        sta jr_off
        sta quiet
        jsr al_stream                   ; big : in one pass through the REU
        jmp @end
@nb:    lda #1                          ; quiet (replace keeps the line table)
        sta quiet
        lda #0                          ; (no window move : only the lines of the paragraphs are drawn again)
        sta al_rel
        mvw al_dl, doclen
        ld24 AG
        sb24 win_base
        mvw al_ge, a24
; ---- while (!fin) : the window round g
@wh:    lda al_fin
        beq *+5
        jmp @end
        ld24 AG                         ; g < win_base || g > win_base + doclen ?
        cp24 win_base
        bcc @rl
        jsr al_wend
        bcs @in
@rl:    ld24 AG                         ; relocate(para_start(g > ALBK ? g - ALBK : 0)) (ALBK : 2000 with the 2592 window)
        lda a24+2
        bne @m2
        lda a24
        cmp #<ALBK
        lda a24+1
        sbc #>ALBK
        bcs @m2
        z24 a24
        jmp @ps
@m2:    lda #<ALBK
        ldy #>ALBK
        jsr sub24w
@ps:    ocall OV_DOC, para_start
        ocall OV_DOC, relocate
        inc al_rel
        jsr al_wend                     ; still beyond : a long paragraph, the window at its start
        bcs @in
        lda #0
        ld24 AG
        jsr al_pst
        bcc *+5
        jmp @wh                         ; (over 64 KB : skipped)
        ld24 AB2
        ocall OV_DOC, relocate
        inc al_rel
        lda #0
        sta al_q
        sta al_q+1
        jsr al_next                     ; g = b2 - 1 ; b2 <= glo : the last one
        jmp @ap
@in:    ld24 AG                         ; p = g - win_base
        sb24 win_base
        mvw al_p, a24
; ---- for (;;) : the paragraphs inside the window, from the back
@for:   mvw r0, al_p                    ; q = start of the paragraph of p
@bk:    lda r0
        ora r0+1
        beq @q
        decw r0
        jsr tget
        cmp #13
        bne @bk
        incw r0
@q:     mvw al_q, r0
        lda al_q                        ; q = 0 and win_base : it may start before the window
        ora al_q+1
        bne @lo
        lda win_base
        ora win_base+1
        ora win_base+2
        beq @lo
        ld24 win_base
        lda #0
        jsr al_pst
        bcc *+5
        jmp @wh
        ld24 AB2                        ; b2 < win_base : the window starts at the paragraph
        cp24 win_base
        bcs @lo
        ocall OV_DOC, relocate
        inc al_rel
        jsr al_next
        jmp @ap
@lo:    ld24 win_base                   ; win_base + q <= glo : the first paragraph
        lda al_q
        ldy al_q+1
        jsr add24w
        cp24 AGLO
        beq @f1
        bcs @f2
@f1:    inc al_fin
@f2:    lda al_q
        ora al_q+1
        bne @ap
        ld24 win_base                   ; q = 0 : g = win_base - 1
        lda #1
        ldy #0
        jsr sub24w
        st24 AG
; ---- apply : the code at q
@ap:    lda #0                          ; cur = alignment code at q
        sta al_cur
        lda al_q
        cmp doclen
        lda al_q+1
        sbc doclen+1
        bcs @cmp
        mvw r0, al_q
        jsr tget
        sta al_t
        cmp #TB_BORD                    ; (26f-U : a table line : always left, no code)
        bcc :+
        cmp #$C0
        bcs :+
        jmp @nx
:       lda al_t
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
        bcc @fail
        jmp @nx
@ins:   jsr replace                     ; insert : the places after q move on
        bcc @fail
        lda #1
        jsr al_gshift
        jmp @nx
@del:   lda #0
        sta rp_n
        incw rp_b
        jsr replace
        bcc @fail
        lda #$FF
        jsr al_gshift
@nx:    lda al_fin                      ; fin || !q : out to the while
        bne @wj
        lda al_q
        ora al_q+1
        beq @wj
        mvw al_p, al_q                  ; p = q - 1
        decw al_p
        jmp @for
@fail:  inc al_fin
@wj:    jmp @wh
; ---- the end
@end:   lda al_big
        beq @nj
        lda #0
        sta jr_off
        ocall OV_UNDO, jr_clear
        ocall OV_DOC, tl_inval
@nj:    lda #0
        sta quiet
        lda al_big                      ; (streamed : the window is empty, always a new one)
        bne @cr
        ld24 AGC                        ; the cursor's place into the window
        cp24 win_base
        bcc @cr
        sb24 win_base
        lda a24+2
        bne @cr
        lda doclen
        cmp a24
        lda doclen+1
        sbc a24+1
        bcs @ci
@cr:    ld24 AGC

        jsr back400s
        ocall OV_SPL, para_near
        ocall OV_DOC, relocate
@ci:    ld24 AGC
        sb24 win_base
        mvw cursor, a24
        lda al_sel
        beq @ns
        ocall OV_DOC, anchor_fix
@ns:    lda al_rel
        ora al_big
        bne @fv
        mvw r0, al_q                    ; lines from the first paragraph to the end of the last one
        jsr line_of
        stx al_t
        lda doclen                      ; end = g + (codes in - codes out), then on to its CR
        sec
        sbc al_dl
        sta r0
        lda doclen+1
        sbc al_dl+1
        sta r0+1
        lda r0
        clc
        adc al_ge
        sta r0
        lda r0+1
        adc al_ge+1
        sta r0+1
@cr2:   lda r0
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @le
        jsr tget
        cmp #13
        beq @le
        incw r0
        jmp @cr2
@le:    jsr line_of
        txa
        tay
        ldx al_t
        jsr draw_lines
        jmp @dc
@fv:    jsr layout_all
        jsr set_vmax
        jsr draw_view
@dc:    jsr cursor_moved
        uidirty UI_TOOLS|UI_STAT|UI_THUMB
        lda al_skip
        beq @x
        lda #MSG_ALSKIP
        ocall OV_DLG, dlg_show
@x:     rts
; C = 1 if a24 <= win_base + doclen (the end of the window)
al_wend:
        st24 AB2
        ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
        cp24 AB2
        rts
; b2 = pstart(a24) (A = 0) ; over 64 KB : skip++, b2 = pstart(.., 1), b2 <= glo ? fin : g = b2 - 1, C = 1
al_pst: st24 AB2
        ocall OV_DOC, pstart
        lda a24
        and a24+1
        and a24+2
        cmp #$FF
        beq @sk
        st24 AB2
        clc
        rts
@sk:    inc al_skip
        ld24 AB2
        lda #1
        ocall OV_DOC, pstart
        st24 AB2
        jsr al_next
        sec
        rts
; g = b2 - 1 ; b2 <= glo : fin
al_next:
        ld24 AB2
        cp24 AGLO
        beq @f
        bcs @g
@f:     inc al_fin
@g:     ld24 AB2
        lda #1
        ldy #0
        jsr sub24w
        st24 AG
        rts
; an insertion (A = 1) / deletion (A = $FF) at window place q : the cursor and the anchor move (26d gshift)
al_gshift:
        sta al_t
        ld24 win_base                   ; at = win_base + q
        lda al_q
        ldy al_q+1
        jsr add24w
        st24 AB2
        ld24 AGC
        jsr al_sh1
        st24 AGC
        lda al_sel
        beq @x
        ld24 agl
        jsr al_sh1
        st24 agl
@x:     rts
; a24 moves by al_t when (d > 0 ? a24 >= at : a24 > at)
al_sh1: cp24 AB2
        bcc @x
        bne @m
        lda al_t
        bmi @x
@m:     lda al_t
        bmi @d
        lda #1
        ldy #0
        jmp add24w
@d:     lda #1
        ldy #0
        jmp sub24w
@x:     rts
; a24 = a24 > 400 ? a24 - 400 : 0
back400s:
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
; ---- a big alignment in one pass (no journal) : the window goes to the suffix, the text from the first paragraph
; start streams through TEXT (800-byte pieces) to the end of the prefix with the codes changed at each paragraph start
; up to g ; the cursor and the anchor move by the codes put in / taken out before them (26d gshift, on the old places)
OBUF    = TEXT+800
al_stream:
        ld24 AGLO                       ; ip = P0 = the start of glo's paragraph
        lda #1
        ocall OV_DOC, pstart
        st24 AB2
        jsr ixcut_s                     ; (the line index : from here on)
        ld24 AB2
        ocall OV_DOC, relocate
        ld24 win_base                   ; room : total + (g - P0 + 1) <= suf_end
        lda doclen
        ldy doclen+1
        jsr add24w
        ad24 suf_len
        ad24 AG
        sb24 AB2
        lda #1
        ldy #0
        jsr add24w
        cp24 suf_end
        bcc @ok
        beq @ok
        lda #MSG_FULL
        ocall OV_DLG, dlg_show
        rts
@ok:    lda doclen                      ; the window to the suffix (all of the text from P0 is there now)
        ora doclen+1
        beq @e0
        ld24 suf_end
        sb24 suf_len
        lda doclen
        ldy doclen+1
        jsr sub24w
        ldw r0, TEXT
        mvw r2, doclen
        lda #$90
        jsr reu_move
        ld24 suf_len
        lda doclen
        ldy doclen+1
        jsr add24w
        st24 suf_len
        lda #0
        sta doclen
        sta doclen+1
@e0:    lda #0
        sta as_done
        sta as_dc
        sta as_dc+1
        sta as_da
        sta as_da+1
        lda #1
        sta as_pp
@ch:    lda suf_len                     ; a piece : n = min(800, suf_len)
        ora suf_len+1
        ora suf_len+2
        bne *+5
        jmp @end
        ldw r2, 800
        lda suf_len+2
        bne @rd
        lda suf_len
        cmp #<800
        lda suf_len+1
        sbc #>800
        bcs @rd
        mvw r2, suf_len
@rd:    ld24 suf_end
        sb24 suf_len
        ldw r0, TEXT
        lda #$91
        jsr reu_move
        ld24 suf_len
        lda r2
        ldy r2+1
        jsr sub24w
        st24 suf_len
        mvw as_n, r2
        ldw p0, TEXT
        ldw p1, OBUF
@by:    lda as_n
        ora as_n+1
        beq @wr
        ldy #0
        lda (p0),y
        sta as_ch
        lda as_done
        bne @cp
        lda as_pp
        beq @np
        lda #0
        sta as_pp
        jsr as_para                     ; C = 1 : the old code goes (not copied)
        bcs @adv
@np:    lda as_ch
        cmp #13
        bne @cp
        lda #1
        sta as_pp
@cp:    lda as_ch
        ldy #0
        sta (p1),y
        incw p1
@adv:   incw p0
        decw as_n
        inc AB2                         ; ip++
        bne @by
        inc AB2+1
        bne @by
        inc AB2+2
        jmp @by
@wr:    lda p1                          ; the output to the end of the prefix
        sec
        sbc #<OBUF
        sta r2
        lda p1+1
        sbc #>OBUF
        sta r2+1
        ora r2
        beq @w0
        ld24 win_base
        ldw r0, OBUF
        lda #$90
        jsr reu_move
        ld24 win_base
        lda r2
        ldy r2+1
        jsr add24w
        st24 win_base
@w0:    lda as_done                     ; past g : the rest stays in the suffix
        bne @end
        jmp @ch
@end:   ld24 AGC                        ; gcg += dc, agl += da
        lda as_dc
        ldy as_dc+1
        jsr as_adds
        st24 AGC
        lda al_sel
        beq @x
        ld24 agl
        lda as_da
        ldy as_da+1
        jsr as_adds
        st24 agl
@x:     rts
ixcut_s: IXCUT
        rts
; a24 += A/Y (signed)
as_adds:
        cpy #$80
        bcs @n
        jmp add24w
@n:     eor #$FF                        ; - (A/Y)
        clc
        adc #1
        pha
        tya
        eor #$FF
        adc #0
        tay
        pla
        jmp sub24w
; the first byte of a paragraph (as_ch at ip) : past g -> done ; else its code made al_c
as_para:
        ld24 AB2
        cp24 AG
        beq @in
        bcc @in
        inc as_done
        clc
        rts
@in:    lda as_ch                       ; (fix53 : a table line : always left, no code, as set_align_a : a big selection put
        cmp #TB_BORD                    ; its code before $BE / $BF, the tables fell apart)
        bcc :+
        cmp #$C0
        bcc @sm
:       lda #0
        sta al_cur
        lda as_ch
        jsr is_al
        bcc @c
        lda as_ch
        sta al_cur
@c:     lda al_cur
        cmp al_c
        bne @ch
@sm:    clc                             ; the same : as it is
        rts
@ch:    lda al_c
        bne @pr
        lda #$FF                        ; taken out
        jsr as_shift
        sec
        rts
@pr:    ldy #0                          ; the new code first
        sta (p1),y
        incw p1
        lda al_cur
        beq @in2
        sec                             ; it replaces the old one
        rts
@in2:   lda #1                          ; put in before the text
        jsr as_shift
        clc
        rts
; a code put in (A = 1) / taken out (A = $FF) at ip : the cursor and the anchor (old places) count it
as_shift:
        sta al_t
        ld24 AGC
        jsr as_cmp
        bcc @a
        ldx #0
        lda al_t
        jsr as_inc
        sta as_dc
        sty as_dc+1
@a:     lda al_sel
        beq @x
        ld24 agl
        jsr as_cmp
        bcc @x
        ldx #as_da-as_dc
        lda al_t
        jsr as_inc
        sta as_da
        sty as_da+1
@x:     rts
; C = 1 if (al_t > 0 ? a24 >= ip : a24 > ip)
as_cmp: cp24 AB2
        bcc @n
        bne @y
        lda al_t
        bmi @n
@y:     sec
        rts
@n:     clc
        rts
; as_dc (X = 0) or as_da (X = 2) + A (1 / $FF) -> A/Y
as_inc: cmp #1
        beq @p
        lda as_dc,x
        sec
        sbc #1
        pha
        lda as_dc+1,x
        sbc #0
        tay
        pla
        rts
@p:     lda as_dc,x
        clc
        adc #1
        pha
        lda as_dc+1,x
        adc #0
        tay
        pla
        rts
as_dc:  .word 0
as_da:  .word 0
as_n:   .word 0
as_ch:   .byte 0
as_pp:  .byte 0
as_done: .byte 0
AGLO    = cl_lo                         ; (24-bit temporaries of the clipboard overlay : never at the same time)
AG      = cl_hi
AB2     = cl_g
AGC     = ugp
al_sel: .byte 0
al_rel: .byte 0
al_dl:  .word 0
al_ge:  .word 0
al_skip: .byte 0
al_big: .byte 0
al_fin: .byte 0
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
        lda #1                          ; (the case LEDs follow the theme)
        sta led_go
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
set_theme:
        ldx theme
        lda th_paper,x
        sta paper
        lda th_ink,x
        sta ink
        lda th_sel,x
        sta selc
        lda th_act,x
        sta act
        rts
th_map: .res 16
th_old: .res 11
th_o:   .byte 0
th_t:   .byte 0
; ---------------- Style -> Small font (26d set_small) ----------------
font_toggle:
        lda #1
font_togg:                              ; A = 2 : Fixed width (26d font_fix : every letter as wide as the W ; the fonts are ready in the REU)
        eor d_small
        pha
        jsr ft_mark
        pla
        sta d_small
        ocall OV_DLG, ft_load            ; (26f-U : the font, the line index again)
        ocall OV_DOC, tl_inval          ; (the paragraph line table : the old font's breaks)
        lda #$FF
        sta g_pen
        sta f2_fg
        sta anchor                      ; (26d set_small : anchor = NOSEL)
        sta anchor+1
        ocall OV_DOC2, tb_font            ; (fix57 : all the tables rewrapped for the new font, as at a load)
        jmp ft_rest
; the view redrawn from its first visible character (the scroller drag, a paste) : no stale rows
repaint:
        jsr ft_mark
ft_rest:
        ld24 fms                        ; the window rebuilt from its paragraph (a far jump : relocate lays it out)
        ocall OV_SPL, para_tight
        ocall OV_DOC, relocate
        jsr set_vmax
        ld24 fms                        ; its line at the top of the view
        sb24 win_base
        mvw r0, a24
        jsr line_of
        stx ft_l
        ld24 fme                        ; the cursor back if in the window, else at that first character
        sb24 win_base
        bcc @cf
        lda a24+2
        bne @cf
        lda doclen
        cmp a24
        lda doclen+1
        sbc a24+1
        bcs @ck
@cf:    mvw a24, r0
@ck:    mvw cursor, a24
        lda #0                          ; drawn from the window's start, then a short glide to that line (as a far Find)
        sta vp
        sta vp+1
        sta vt
        sta vt+1
        jsr set_r0
        ldx #5                          ; the whole text area cleared, then drawn again
@r:     lda ft_rc,x
        sta g_x0,x
        dex
        bpl @r
        lda paper
        jsr fillb
        jsr draw_view
        lda ft_l
        jsr mul10
        mvw vt, v_t
        jsr cursor_moved
        lda #UI_STAT|UI_TOOLS|UI_THUMB
        ora ui_dirty
        sta ui_dirty
        rts
ft_l:   .byte 0
ft_mark:
        mvw r0, vp                      ; the first visible character (the top line's start) : it stays at the top
        jsr div10
        tax
        lda LSH,x
        tay
        lda LSL,x
        jsr ft_g
        st24 fms                        ; (V24 scratch : it, global)
        lda cursor
        ldy cursor+1
        jsr ft_g
        st24 fme                        ; (V24 scratch : the cursor, global)
        rts
ft_g:   pha                             ; a24 = win_base + YA
        ld24 win_base
        pla
        jmp add24w
ft_rc:  .word PX0, PX1
        .byte RING0, RING0+RR
al_code: .byte 0, AL_C, AL_R, AL_J
al_c:   .byte 0
al_cur: .byte 0
al_t:   .byte 0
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
        .segment "OV_STY"
style_cmd:                              ; (26f-U : from menu.s cm_style)
        cmp #4
        bcs @s4
        tax                             ; plain, bold, italic, underline
        lda sc_bits,x
        jmp @ap
@s4:    cmp #4
        bne @s5
        lda #$80
        bne @ap
@s5:    cmp #5
        bne @s6
        lda #$20
@ap:    jmp apply_style_a
@s6:    cmp #6
        bne @s7
        jmp theme_next
@s7:    cmp #7
        beq font_toggle_j
        lda #2
        jmp font_togg
font_toggle_j:
        jmp font_toggle
sc_bits: .byte 0, 1, 2, 4
        .segment "CODE"
