; the window helpers of undo / redo and the clipboard (26d u_win, u_del, u_put, u_end) : a copy in each overlay
u_win:  st24 ugp
        cp24 win_base
        bcc @rel
        ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
        sb24 ugp
        lda a24+2                       ; wend - g >= n ? (below 0 : g after the window's end)
        bmi @rel
        bne @in
        lda a24
        cmp uw_n
        lda a24+1
        sbc uw_n+1
        bcs @in
@rel:   ld24 ugp
        jsr back400
        ocall OV_SPL, para_near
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
        bmi @no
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
u_del:
.ifdef UH_FAST
        jsr uf_del                      ; longer than the window holds after g : in one go
        bcc u_del0
        rts
u_del0:
.endif
        ld24 ugp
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
u_put:
.ifdef UH_FAST
        jsr uf_put                      ; 2 KB and more : straight from the REU to the prefix end
        bcc u_put0
        rts
u_put0:
.endif
        lda ud_n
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
        ocall OV_SPL, para_near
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

.ifdef UH_FAST
; ---- undo / redo only (no journal) : a big delete / insert as a move of the window, not window by window ----
; delete ud_n bytes at ugp : C = 0 when the window holds them after g (the normal way)
uf_del: lda ud_n
        ora ud_n+1
        bne @g
        clc
        rts
@g:     lda #0
        sta uw_n
        sta uw_n+1
        ld24 ugp
        st24 cl_g
        jsr u_win
        lda doclen                      ; k = doclen - ua ; n <= k : the normal way
        sec
        sbc ua
        sta rp_n2
        lda doclen+1
        sbc ua+1
        sta rp_n2+1
        bcs @cmp
        lda #0                          ; (ua past doclen : nothing of it in the window)
        sta rp_n2
        sta rp_n2+1
        beq @k
@cmp:   lda rp_n2                       ; n <= k : the normal way
        cmp ud_n
        lda rp_n2+1
        sbc ud_n+1
        bcc @k
        clc
        rts
@k:     jsr uf_inval
        mvw doclen, ua                  ; the window part goes (cut at g)
        lda ud_n                        ; the rest off the start of the suffix
        sec
        sbc rp_n2
        sta rp_n2
        lda ud_n+1
        sbc rp_n2+1
        sta rp_n2+1
        ld24 suf_len
        lda rp_n2
        ldy rp_n2+1
        jsr sub24w
        st24 suf_len
        lda #0
        sta ud_n
        sta ud_n+1
        jsr uf_win
        sec
        rts
; insert ud_n bytes from the REU (ura) at ugp : C = 0 under 2 KB (the normal way)
uf_put: lda ud_n+1
        cmp #8
        bcs @g
        clc
        rts
@g:     jsr uf_inval
        ld24 ugp                        ; the window from ugp, its text to the suffix (as the big paste)
        ocall OV_DOC, relocate
        lda doclen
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
@e0:
@l:     lda ud_n                        ; the pieces : REU -> TEXT -> the prefix end
        ora ud_n+1
        bne *+5
        jmp @dn
        ldw r2, MAXDOC
        lda ud_n
        cmp #<MAXDOC
        lda ud_n+1
        sbc #>MAXDOC
        bcs @m
        mvw r2, ud_n
@m:     ld24 ura
        ldw r0, TEXT
        lda #$91
        jsr reu_move
        ld24 win_base
        lda #$90
        jsr reu_move
        ld24 win_base
        lda r2
        ldy r2+1
        jsr add24w
        st24 win_base
        ld24 ura
        lda r2
        ldy r2+1
        jsr add24w
        st24 ura
        ld24 ugp
        lda r2
        ldy r2+1
        jsr add24w
        st24 ugp
        lda ud_n
        sec
        sbc r2
        sta ud_n
        lda ud_n+1
        sbc r2+1
        sta ud_n+1
        jmp @l
@dn:    ld24 ugp
        st24 cl_g
        jsr uf_win
        sec
        rts
; a window round cl_g again ; ua
uf_win: ld24 cl_g
        jsr back400
        ocall OV_SPL, para_near
        ocall OV_DOC, relocate
        lda #0
        sta uw_n
        sta uw_n+1
        ld24 cl_g
        jmp u_win
; the edit went past replace : the line index from ugp on, the long-paragraph cache
uf_inval:
        ocall OV_DOC, tl_inval
        ld24 ugp
uf_ix:  IXCUT
        rts
.endif
