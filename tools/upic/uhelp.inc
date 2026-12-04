; the window helpers of undo / redo and the clipboard (26d u_win, u_del, u_put, u_end) : a copy in each overlay
u_win:  st24 ugp
        cp24 win_base
        bcc @rel
        ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
        sb24 ugp
        lda a24+2                       ; wend - g >= n ?
        bne @in
        lda a24
        cmp uw_n
        lda a24+1
        sbc uw_n+1
        bcs @in
@rel:   ld24 ugp
        jsr back400
        ocall OV_DOC, para_start
        ocall OV_DOC, relocate
@in:    ld24 ugp                        ; ua = g - win_base
        sb24 win_base
        mvw ua, a24
        ld24 ugp                        ; g >= win_base and g + n <= wend
        cp24 win_base
        bcc @no
        ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
        sb24 ugp
        lda a24+2
        bne @y
        lda a24
        cmp uw_n
        lda a24+1
        sbc uw_n+1
        bcc @no
@y:     sec
        rts
@no:    clc
        rts
; a24 = a24 > 400 ? a24 - 400 : 0
back400:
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

; delete n (ud_n) bytes from global ugp on, window by window (26d u_del)
u_del:  ld24 ugp
        st24 cl_g
@l:     lda ud_n
        ora ud_n+1
        bne *+5
        jmp @e
        lda #1                          ; at least one byte of it in the window (a long delete : the next window)
        sta uw_n
        lda #0
        sta uw_n+1
        ld24 cl_g
        jsr u_win                       ; (relocates if needed)
        lda ua                          ; ua < doclen ?
        cmp doclen
        lda ua+1
        sbc doclen+1
        bcs @e
        lda doclen                      ; d = min(doclen - ua, n)
        sec
        sbc ua
        sta rp_n2
        lda doclen+1
        sbc ua+1
        sta rp_n2+1
        lda rp_n2
        cmp ud_n
        lda rp_n2+1
        sbc ud_n+1
        bcc @d
        mvw rp_n2, ud_n
@d:     mvw rp_a, ua
        lda ua
        clc
        adc rp_n2
        sta rp_b
        lda ua+1
        adc rp_n2+1
        sta rp_b+1
        lda #0
        sta rp_n
        jsr replace
        bcc @e
        lda ud_n
        sec
        sbc rp_n2
        sta ud_n
        lda ud_n+1
        sbc rp_n2+1
        sta ud_n+1
        jmp @l
@e:     lda #0
        sta uw_n
        sta uw_n+1
        ld24 cl_g
        jmp u_win

; insert n (ud_n) bytes from the REU (ura) at ugp, in pieces (26d u_put)
u_put:  lda ud_n
        ora ud_n+1
        bne @p
        rts
@p:     lda ud_n                        ; m = min(n, UBN)
        sta rp_n
        lda ud_n+1
        bne @big
        lda ud_n
        cmp #UBN
        bcc @m
@big:   lda #UBN
        sta rp_n
@m:     lda #<MAXDOC                    ; room : the window starts again just before ugp
        sec
        sbc doclen
        tax
        lda #>MAXDOC
        sbc doclen+1
        cpx #<(ROOM+UBN)
        sbc #>(ROOM+UBN)
        bcs @in
        ld24 ugp
        jsr back400
        ocall OV_DOC, para_start
        ocall OV_DOC, relocate
        ld24 ugp
        sb24 win_base
        mvw ua, a24
        jmp @rd
@in:    lda #0
        sta uw_n
        sta uw_n+1
        ld24 ugp
        jsr u_win
@rd:    ldw r0, UBUF                    ; the piece
        lda rp_n
        sta r2
        lda #0
        sta r2+1
        ld24 ura
        lda #$91
        jsr reu_move
        mvw rp_a, ua
        mvw rp_b, ua
        ldw rp_src, UBUF
        jsr replace
        bcc @x
        lda ua
        clc
        adc rp_n
        sta ua
        bcc @a
        inc ua+1
@a:     ld24 ugp
        lda rp_n
        ldy #0
        jsr add24w
        st24 ugp
        ld24 ura
        lda rp_n
        ldy #0
        jsr add24w
        st24 ura
        lda ud_n
        sec
        sbc rp_n
        sta ud_n
        bcc *+5
        jmp u_put
        dec ud_n+1
        jmp u_put
@x:     rts

; after undo / redo : the cursor at ua, everything laid out and drawn (26d u_end)
u_end:  lda #0
        sta quiet
        sta jr_off
        mvw cursor, ua
        lda #$FF
        sta anchor
        sta anchor+1
        lda dirty
        bne @d
        inc dirty
        uidirty UI_TITLE
@d:     jsr layout_all
        jsr set_vmax
        mvw r0, cursor                  ; the cursor's line in view (4 lines below the top)
        jsr line_of
        txa
        sec
        sbc #4
        bcs @t
        lda #0
@t:     jsr mul10
        mvw vt, v_t
        jsr clamp_vt
        mvw vp, vt
        jsr set_r0
        ocall OV_DOC, maybe_slide       ; the window round the new view first : then all of it drawn once
        mvw vp, vt
        jsr set_r0
        jsr draw_view
        jsr cursor_moved
        uidirty UI_STAT|UI_THUMB
        rts

ua:     .word 0
uw_n:   .word 0
ud_n:   .word 0
rp_n2:  .word 0
