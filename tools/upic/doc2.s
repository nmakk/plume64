; ======================================================================================
; Undo / redo (26d undo_ / redo_, overlay 4) and the clipboard in the REU (26d copy_ / cut_ / paste_ /
; select_all_, overlay 5). Window moves go through the document overlay (ocall).
; ======================================================================================
UBUF    = NEWBUF                ; 192-byte transfer buffer
UBN     = 192
        .segment "V24"
ug:     .res 3                  ; record : position
ugp:    .res 3                  ; current global position
ura:    .res 3                  ; REU source
cl_lo:  .res 3
cl_hi:  .res 3
cl_g:   .res 3
        .segment "OV_DOC2"
.scope d2r                              ; (a copy of the document reader : the copy goes without overlay calls)
        .include "dread.inc"
.endscope
; ---------------- undo ----------------
; header of the record at jr_base + a24 -> ug, udel, uf, uins
u_hdr:  ad24 jr_base
        ldw r0, uh
        ldw r2, 7
        lda #$91
        jsr reu_move
        lda uh
        sta ug
        lda uh+1
        sta ug+1
        lda uh+2
        sta ug+2
        lda uh+3
        sta udel
        lda uh+4
        and #$3F
        sta udel+1
        lda uh+4
        and #$C0
        sta uf
        lda uh+5
        sta uins
        lda uh+6
        sta uins+1
        rts

; the last record goes : the one before becomes the last (26d u_pop)
u_pop:  ld24 rl
        lda udel
        ldy udel+1
        jsr sub24w
        st24 rl
        ld24 jr_last
        st24 jr_len
        lda jr_n
        ora jr_n+1
        bne *+5
        jmp @c
        decw jr_n
        lda jr_n
        ora jr_n+1
        beq @c
        lda jr_n                        ; jr_last = L[jr_n - 1]
        sec
        sbc #1
        sta dc_t
        lda jr_n+1
        sbc #0
        sta dc_t+1
        jsr l_addr
        ldw r0, jr_last
        ldw r2, 3
        lda #$91
        jsr reu_move
        ld24 jr_last
        jsr u_hdr
        ld24 ug
        st24 jr_lp
        lda #$FF                        ; jr_ld = jr_len <= jb ? $FFFF : udel
        sta jr_ld
        sta jr_ld+1
        ld24 jr_len
        cp24 jb
        beq @l
        bcc @l
        mvw jr_ld, udel
@l:     mvw jr_li, uins
        lda uf
        sta jr_lf
@c:     ld24 jr_len
        cp24 jb
        bcs @x
        lda #0
        sta jr_ok
@x:     rts
; a24 = l_base + 3 * dc_t
l_addr: lda dc_t
        sta dc_n
        lda dc_t+1
        sta dc_n+1
        asl dc_n
        rol dc_n+1
        php
        lda dc_n
        clc
        adc dc_t
        sta dc_n
        lda dc_n+1
        adc dc_t+1
        sta dc_n+1
        ld24 l_base
        lda dc_n
        ldy dc_n+1
        jsr add24w
        bcc @n
        inc a24+2
@n:     plp
        bcc @x
        inc a24+2
@x:     rts

; the window must hold [a24, a24 + uw_n) (26d u_win) : C = 1 if it does ; ugp = a24, ua = window offset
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
        ora a24+1
        bne @s
        lda a24
        cmp #<400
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
        lda #0
        sta uw_n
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
        jsr draw_view
        jsr cursor_moved
        uidirty UI_STAT|UI_THUMB
        rts

; a whole record back (26d u_full) : C = 0 if the window cannot reach it
u_full: lda #0
        sta uw_n
        sta uw_n+1
        ld24 ug
        jsr u_win
        bcc @x
        mvw ud_n, uins                  ; delete what it inserted
        ld24 ug
        st24 ugp
        jsr u_del
        ld24 r_base                     ; put back what it deleted : R at rl - udel
        ad24 rl
        lda udel
        ldy udel+1
        jsr sub24w
        st24 ura
        mvw ud_n, udel
        jsr u_put
        jsr u_pop
        sec
@x:     rts

undo:   lda jr_n                        ; empty records (erased typing) are skipped
        ora jr_n+1
        bne @h
        lda #MSG_UNDO                   ; nothing to undo
        ocall OV_DLG, dlg_show
        rts
@h:     ld24 jr_last
        jsr u_hdr
        lda udel
        ora udel+1
        ora uins
        ora uins+1
        bne @go
        jsr u_pop
        jmp undo
@go:    lda #1
        sta quiet
        sta jr_off
        lda #0
        sta u_part
        sta u_e
        lda udel                        ; typing : one letter per step (with its marker)
        ora udel+1
        beq *+5
        jmp @blk
        lda uf
        bpl *+5
        jmp @blk
        lda uins+1
        bne @ty
        lda uins
        cmp #2
        bcs *+5
        jmp @blk
@ty:    ld24 ug                         ; the last two bytes of the typing
        lda uins
        ldy uins+1
        jsr add24w
        lda #2
        ldy #0
        jsr sub24w
        lda #2
        sta uw_n
        lda #0
        sta uw_n+1
        jsr u_win
        bcs @tw
        jmp u_far
@tw:    mvw r0, ua                      ; k = marker at ua ? 2 : 1 ; part = k if k < uins
        jsr tget
        jsr mk_dec
        lda #1
        bcc @k1
        lda #2
@k1:    sta u_k
        lda uins+1
        bne @pk
        lda u_k
        cmp uins
        bcc *+5
        jmp @blk
@pk:    lda u_k
        sta u_part
        lda ua                          ; replace(ua + 2 - part, ua + 2, nothing)
        clc
        adc #2
        sta rp_b
        lda ua+1
        adc #0
        sta rp_b+1
        lda rp_b
        sec
        sbc u_part
        sta rp_a
        lda rp_b+1
        sbc #0
        sta rp_a+1
        lda #0
        sta rp_n
        jsr replace
        bcc @tf
        ld24 ug                         ; the record shrinks
        st24 jr_lp
        lda #0
        sta jr_ld
        sta jr_ld+1
        lda uins
        sec
        sbc u_part
        sta jr_li
        lda uins+1
        sbc #0
        sta jr_li+1
        ld24 jr_len
        lda u_part
        ldy #0
        jsr sub24w
        st24 jr_len
        jsr jr_hdr
        ld24 jr_len
        cp24 jb
        bcs @tf
        lda #0
        sta jr_ok
@tf:    lda ua
        clc
        adc #2
        sec
        sbc u_part
        sta ua
        bcs @tf2
        dec ua+1
@tf2:   lda ua
        bcc @tf3
@tf3:   lda u_part
        ora #$80
        sta u_e
        jmp @redo
@blk:   lda uf                          ; a block (paste, large delete) = several records
        and #$40
        sta u_cont
        jsr u_full
        bcs @b1
        jmp u_far
@b1:    inc u_e
        lda u_cont
        beq @redo
        lda jr_n
        ora jr_n+1
        beq @redo
        ld24 jr_last
        jsr u_hdr
        jmp @blk
@redo:  lda redo_n                      ; the redo stack : how many records (or the typed letters) came back
        cmp d_max
        lda redo_n+1
        sbc d_max+1
        bcc @rd
        lda #0
        sta redo_n
        sta redo_n+1
@rd:    ld24 d_base
        lda redo_n
        ldy redo_n+1
        jsr add24w
        ldw r0, u_e
        ldw r2, 1
        lda #$90
        jsr reu_move
        incw redo_n
        jmp u_end
u_far:  lda #0                          ; too far from the window
        sta quiet
        sta jr_off
        jsr layout_all
        jsr set_vmax
        jsr draw_view
        lda #MSG_FAR
        ocall OV_DLG, dlg_show
        rts

redo:   lda redo_n
        ora redo_n+1
        bne @g
        lda #MSG_REDO
        ocall OV_DLG, dlg_show
        rts
@g:     lda redo_n                      ; e = D[redo_n - 1]
        sec
        sbc #1
        sta dc_t
        lda redo_n+1
        sbc #0
        sta dc_t+1
        ld24 d_base
        lda dc_t
        ldy dc_t+1
        jsr add24w
        ldw r0, u_e
        ldw r2, 1
        lda #$91
        jsr reu_move
        lda #1
        sta quiet
        sta jr_off
        lda u_e
        bmi *+5
        jmp @recs
        and #$7F                        ; one more letter into the typing record
        sta u_e
        ld24 jr_last
        jsr u_hdr
        ld24 ug
        lda uins
        ldy uins+1
        jsr add24w
        lda #0
        sta uw_n
        sta uw_n+1
        jsr u_win
        bcs @t1
        jmp u_far
@t1:    ld24 jr_base
        ad24 jr_len
        st24 ura
        lda u_e
        sta ud_n
        lda #0
        sta ud_n+1
        jsr u_put
        ld24 ug
        st24 jr_lp
        lda #0
        sta jr_ld
        sta jr_ld+1
        lda uins
        clc
        adc u_e
        sta jr_li
        lda uins+1
        adc #0
        sta jr_li+1
        ld24 jr_len
        lda u_e
        ldy #0
        jsr add24w
        st24 jr_len
        jsr jr_hdr
        jmp @done
@recs:  lda u_e                         ; the undone records come back, in order
        bne *+5
        jmp @done
        ld24 jr_len
        jsr u_hdr
        ld24 ug
        st24 cl_g
        lda #0
        sta uw_n
        sta uw_n+1
        jsr u_win
        bcs @r1
        jmp u_far
@r1:    mvw ud_n, udel
        ld24 cl_g
        st24 ugp
        jsr u_del
        ld24 jr_base                    ; its inserted bytes after the header
        ad24 jr_len
        lda #7
        ldy #0
        jsr add24w
        st24 ura
        mvw ud_n, uins
        jsr u_put
        ld24 jr_len
        st24 jr_last
        incw jr_n
        ld24 cl_g
        st24 jr_lp
        mvw jr_ld, udel
        mvw jr_li, uins
        lda uf
        sta jr_lf
        ld24 jr_len
        lda uins
        clc
        adc #7
        tax
        lda uins+1
        adc #0
        tay
        txa
        jsr add24w
        st24 jr_len
        ld24 rl
        lda udel
        ldy udel+1
        jsr add24w
        st24 rl
        dec u_e
        jmp @recs
@done:  decw redo_n
        jmp u_end

; ---------------- the clipboard (REU c_base) ----------------
; global selection -> cl_lo, cl_hi (26d sel_lo_g / sel_hi_g)
sel_g:  ld24 win_base
        lda cursor
        ldy cursor+1
        jsr add24w
        st24 cl_lo
        st24 cl_hi
        lda anchor
        and anchor+1
        cmp #$FF
        beq @x
        ld24 agl
        cp24 cl_lo
        bcs @h
        st24 cl_lo
        rts
@h:     st24 cl_hi
@x:     rts
; style at global a24 (26d style_g)
style_g:
        cp24 win_base
        bcc @far
        st24 cl_g
        ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
        ldx #cl_g-V24
        jsr cmp24
        bcc @far2
        ld24 cl_g
        sb24 win_base
        mvw r0, a24
        jmp style_before
@far2:  ld24 cl_g
@far:   ocall OV_DOC, style_at
        rts

copy_:  jsr has_selection
        bcs @g
        clc
        rts
@g:     jsr sel_g
        ld24 cl_hi                      ; hi - lo <= c_cap
        sb24 cl_lo
        cp24 c_cap
        beq @ok
        bcc @ok
        lda #MSG_CLIP                   ; too long to copy
        ocall OV_DLG, dlg_show
        clc
        rts
@ok:    st24 cliplen
        ld24 cl_lo
        jsr style_g
        sta clip_st
        ld24 cl_hi
        jsr style_g
        sta clip_end
        ld24 cl_lo
        st24 cl_g
        lda #0
        sta dc_l                        ; first piece
@l:     ld24 cl_hi                      ; m = min(UBN, hi - g)
        sb24 cl_g
        lda a24
        ora a24+1
        ora a24+2
        bne *+5
        jmp @e
        lda #UBN
        sta r2
        lda #0
        sta r2+1
        jsr d2r::k_min
        mvw cp_m, r2
        ld24 cl_g
        ldw r0, UBUF
        jsr d2r::dread
        lda dc_l
        bne @nf
        inc dc_l
        lda UBUF
        jsr mk_dec
        lda #0
        rol
        sta clip_m0
@nf:    ld24 cl_g                       ; to the clipboard at c_base + (g - lo)
        sb24 cl_lo
        ad24 c_base
        ldw r0, UBUF
        mvw r2, cp_m
        lda #$90
        jsr reu_move
        ld24 cl_g
        lda cp_m
        ldy cp_m+1
        jsr add24w
        st24 cl_g
        jmp @l
@e:     sec
        rts

cut_:   jsr copy_
        bcc @x
        ocall OV_ED, delete_selection
        jsr cursor_moved
@x:     rts

paste_: lda cliplen
        ora cliplen+1
        ora cliplen+2
        bne @g
        rts
@g:     lda #2
        sta jr_blk
        jsr has_selection
        bcc @ns
        ocall OV_ED, delete_selection
@ns:    lda #1
        sta quiet
        mvw r0, cursor
        jsr style_before
        sta pa_here
        ldw r0, UBUF                    ; the first clipboard byte
        ldw r2, 1
        ld24 c_base
        lda #$91
        jsr reu_move
        lda #0
        sta pa_skip
        sta pa_pre
        lda UBUF
        jsr mk_dec
        bcc @nm
        lda UBUF                        ; a marker equal to the style here : skipped
        sta pa_t
        lda pa_here
        jsr mark_of
        cmp pa_t
        bne @gp
        inc pa_skip
        jmp @gp
@nm:    lda clip_st
        cmp pa_here
        beq @gp
        inc pa_pre
@gp:    ld24 win_base                   ; pg = win_base + cursor
        lda cursor
        ldy cursor+1
        jsr add24w
        st24 ugp
        lda pa_pre
        beq @np
        lda clip_st                     ; the clipboard's start style first
        jsr mark_of
        sta pa_t
        mvw rp_a, cursor
        mvw rp_b, cursor
        lda #1
        sta rp_n
        ldw rp_src, pa_t
        jsr replace
        ld24 ugp
        lda #1
        ldy #0
        jsr add24w
        st24 ugp
@np:    ld24 c_base                     ; the rest in pieces
        lda pa_skip
        ldy #0
        jsr add24w
        st24 ura
        lda cliplen                     ; left = cliplen - skip (24 bits) ; u_put in pieces of up to $F000
        sec
        sbc pa_skip
        sta pa_left
        lda cliplen+1
        sbc #0
        sta pa_left+1
        lda cliplen+2
        sbc #0
        sta pa_left+2
        lda pa_left+2                   ; 2 KB and more : straight into the REU (pa_block)
        bne @blk
        lda pa_left+1
        cmp #8
        bcc @pl
@blk:   jsr pa_block
        jmp @pd
@pl:    lda pa_left+2
        bne @pb
        lda pa_left+1
        cmp #$F0
        bcs @pb
        mvw ud_n, pa_left
        lda #0
        sta pa_left
        sta pa_left+1
        beq @pp
@pb:    ldw ud_n, $F000
        lda pa_left+1
        sec
        sbc #$F0
        sta pa_left+1
        bcs @pp
        dec pa_left+2
@pp:    lda ud_n
        ora ud_n+1
        beq @pd
        jsr u_put
        lda pa_left
        ora pa_left+1
        ora pa_left+2
        bne @pl
@pd:
        ld24 ugp                        ; back to the style here after it
        sb24 win_base
        mvw ua, a24
        lda clip_end
        cmp pa_here
        beq @ne
        lda ua
        cmp doclen
        lda ua+1
        sbc doclen+1
        bcs @ne
        mvw r0, ua
        jsr tget
        jsr mk_dec
        bcs @ne
        lda pa_here
        jsr mark_of
        sta pa_t
        mvw rp_a, ua
        mvw rp_b, ua
        lda #1
        sta rp_n
        ldw rp_src, pa_t
        jsr replace
@ne:    lda #0
        sta jr_blk
        sta jr_off
        jmp u_end


; a big paste : the window splits at ugp (prefix up to it, the rest to the suffix), the clipboard pieces go
; straight to the end of the prefix (REU to REU through the window buffer), then a window round the end.
; No journal for it (the undo history goes, as with a big Replace all).
pa_block:
        ld24 win_base                   ; room : total + left <= suf_end
        lda doclen
        ldy doclen+1
        jsr add24w
        ad24 suf_len
        lda a24
        clc
        adc pa_left
        sta a24
        lda a24+1
        adc pa_left+1
        sta a24+1
        lda a24+2
        adc pa_left+2
        sta a24+2
        cp24 suf_end
        bcc @ok
        beq @ok
        lda #MSG_FULL
        ocall OV_DLG, dlg_show
        rts
@ok:    lda #1
        sta jr_off
        ld24 ugp                        ; the window from ugp, then empty (its text to the suffix)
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
@cl:    lda pa_left                     ; the pieces : clipboard -> TEXT -> the prefix end
        ora pa_left+1
        ora pa_left+2
        bne *+5
        jmp @dn
        ldw r2, MAXDOC
        lda pa_left+2
        bne @cm
        lda pa_left
        cmp #<MAXDOC
        lda pa_left+1
        sbc #>MAXDOC
        bcs @cm
        mvw r2, pa_left
@cm:    ld24 ura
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
        lda pa_left
        sec
        sbc r2
        sta pa_left
        lda pa_left+1
        sbc r2+1
        sta pa_left+1
        lda pa_left+2
        sbc #0
        sta pa_left+2
        jmp @cl
@dn:    ld24 ugp                        ; a window round the end of the paste
        jsr back400
        ocall OV_DOC, para_start
        ocall OV_DOC, relocate
        lda #0
        sta jr_off
        jmp jr_clear

; the whole document selected (26d select_all_)
select_all_:
        ld24 win_base                   ; total
        lda doclen
        ldy doclen+1
        jsr add24w
        ad24 suf_len
        lda a24
        ora a24+1
        ora a24+2
        bne @g
        rts
@g:     st24 cl_hi
        jsr back400                     ; the end of the document into the window
        ocall OV_DOC, para_start
        ocall OV_DOC, relocate
        ld24 win_base                   ; (a paragraph longer than the window : up to its end)
        lda doclen
        ldy doclen+1
        jsr add24w
        cp24 cl_hi
        bcs @in
        st24 cl_hi
@in:    z24 agl
        lda #0
        sta anchor
        sta anchor+1
        ld24 cl_hi
        sb24 win_base
        mvw cursor, a24
        jsr anchor_fix_r
        jsr set_vmax
        mvw r0, cursor
        jsr line_of
        txa
        sec
        sbc #VISIBLE-1
        bcs @t
        lda #0
@t:     jsr mul10
        mvw vt, v_t
        jsr clamp_vt
        mvw vp, vt
        jsr set_r0
        jsr draw_view
        uidirty UI_STAT|UI_THUMB|UI_TOOLS
        rts
anchor_fix_r:
        ocall OV_DOC, anchor_fix
        rts

uh:     .res 7
udel:   .word 0
uins:   .word 0
uf:     .byte 0
ua:     .word 0
uw_n:   .word 0
ud_n:   .word 0
rp_n2:  .word 0
u_part: .byte 0
u_e:    .byte 0
u_k:    .byte 0
u_cont: .byte 0
cp_m:   .word 0
pa_here: .byte 0
pa_skip: .byte 0
pa_left: .res 3
pa_pre: .byte 0
pa_t:   .byte 0
        .segment "CODE"
