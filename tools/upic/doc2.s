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
.scope mko2
        .include "markof.inc"
.endscope
.scope d2r                              ; (a copy of the document reader : the copy goes without overlay calls)
        .include "dread.inc"
.endscope
        .include "uhelp.inc"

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
@no:    clc
        rts
@g:     ocall OV_TBL, sel_in            ; (26f-U : a selection cutting a table : not copied either)
        bcc @g2
        ocall OV_TBL, tbl_selok
        bcc @no
@g2:    jsr sel_g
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
        bcs @ns
        lda #0
        sta jr_blk
        rts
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
        jsr mko2::mark_of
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
        lda UBUF                        ; (26f-U : a table first, inside a paragraph : a CR before it)
        cmp #TB_BORD
        bne @nt
        lda cursor
        ora cursor+1
        beq @nt
        mvw r0, cursor
        decw r0
        jsr tget
        cmp #13
        beq @nt
        lda #13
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
@nt:    lda pa_pre
        beq @np
        lda clip_st                     ; the clipboard's start style first
        jsr mko2::mark_of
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
        jsr mko2::mark_of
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
        jsr u_end
        ocall OV_STY, repaint           ; (the view from its first character : no broken rows after many pastes)
        rts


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
@ok:    lda #0                          ; journal it if it fits (26d blk_room) : n + 700 <= u_cap
        sta pj_on
        sta pj_cl
        sta pj_cl+1
        lda pa_left
        clc
        adc #<700
        sta a24
        lda pa_left+1
        adc #>700
        sta a24+1
        lda pa_left+2
        adc #0
        sta a24+2
        cp24 u_cap
        beq @jy
        bcs @jn
@jy:    inc pj_on
        ad24 jr_len                     ; jr_len + n + 700 > u_cap (or many records) : the old history goes first
        cp24 u_cap
        beq @jk
        bcs @jc
@jk:    lda jr_n
        clc
        adc #64
        tax
        lda jr_n+1
        adc #0
        cmp l_max+1
        bcc @jo
        bne @jc
        cpx l_max
        bcc @jo
@jc:    ocall OV_UNDO, jr_clear
        lda #0
        sta jr_ok
@jo:    lda #0
        sta redo_n
        sta redo_n+1
        beq @j2
@jn:    lda #1                          ; too large : no journal (the history goes at the end)
        sta jr_off
@j2:    ocall OV_DOC, tl_inval
        ld24 ugp                        ; (the line index : from here on)
        jsr ixcut2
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
        lda pj_on                       ; (journal : a new record when the last one is full)
        beq @nr
        lda pj_cl
        ora pj_cl+1
        bne @nr
        jsr pj_rec
@nr:    ldw r2, MAXDOC
        lda pa_left+2
        bne @cm
        lda pa_left
        cmp #<MAXDOC
        lda pa_left+1
        sbc #>MAXDOC
        bcs @cm
        mvw r2, pa_left
@cm:    lda pj_on                       ; and not past the record's end
        beq @cr
        lda pj_cl
        cmp r2
        lda pj_cl+1
        sbc r2+1
        bcs @cr
        mvw r2, pj_cl
@cr:    ld24 ura
        ldw r0, TEXT
        lda #$91
        jsr reu_move
        ld24 win_base
        lda #$90
        jsr reu_move
        lda pj_on                       ; the same bytes into the record (for redo)
        beq @nj
        ldx #2
@pd2:   lda pj_d,x
        sta a24,x
        dex
        bpl @pd2
        lda #$90
        jsr reu_move
        lda pj_d
        clc
        adc r2
        sta pj_d
        lda pj_d+1
        adc r2+1
        sta pj_d+1
        bcc @pd3
        inc pj_d+2
@pd3:   lda pj_cl
        sec
        sbc r2
        sta pj_cl
        lda pj_cl+1
        sbc r2+1
        sta pj_cl+1
@nj:    ld24 win_base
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
        ocall OV_SPL, para_near
        ocall OV_DOC, relocate
        lda #0
        sta jr_off
        lda pj_on                       ; journaled : the history stays
        beq *+3
        rts
        ocall OV_UNDO, jr_clear
        rts
; a journal record (26d format) for the next min(left, $F000) bytes at ugp : L[jr_n] = jr_len, the header,
; pj_d = where its bytes go, pj_cl = how many
pj_rec: lda pa_left+2
        bne @f
        lda pa_left+1
        cmp #$F0
        bcs @f
        mvw pj_cl, pa_left
        jmp @l
@f:     ldw pj_cl, $F000
@l:     lda jr_n                        ; a24 = l_base + 3 * jr_n
        sta a24
        lda jr_n+1
        sta a24+1
        lda #0
        sta a24+2
        asl a24
        rol a24+1
        rol a24+2
        lda a24
        clc
        adc jr_n
        sta a24
        lda a24+1
        adc jr_n+1
        sta a24+1
        bcc *+4
        inc a24+2
        ad24 l_base
        ldw r0, jr_len
        ldw r2, 3
        lda #$90
        jsr reu_move
        incw jr_n
        ld24 jr_len
        st24 jr_last
        ld24 ugp
        st24 jr_lp
        lda #0
        sta jr_ld
        sta jr_ld+1
        mvw jr_li, pj_cl
        lda #$80                        ; a block ; a continuation after the first record of it
        ldx jr_blk
        cpx #1
        bne @b
        ora #$40
@b:     sta jr_lf
        lda #1
        sta jr_blk
        ocall OV_UNDO, jr_hdr
        ld24 jr_base                    ; the bytes after the header
        ad24 jr_len
        lda #7
        ldy #0
        jsr add24w
        ldx #2
@d:     lda a24,x
        sta pj_d,x
        dex
        bpl @d
        ld24 jr_len                     ; jr_len += 7 + size
        lda #7
        ldy #0
        jsr add24w
        lda pj_cl
        ldy pj_cl+1
        jsr add24w
        st24 jr_len
        rts
pj_on:  .byte 0
pj_cl:  .word 0
pj_d:   .res 3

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
        ocall OV_SPL, para_near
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

; ---------------- the global selection deleted, window by window (26d bdel_) : C = 0 if abandoned ----------------
bdel:   jsr sel_g
        ld24 cl_lo
        jsr style_g
        sta bd_s0
        ld24 cl_hi
        jsr style_g
        sta bd_s1
        ld24 cl_hi                      ; n = hi - lo (cl_hi from here)
        sb24 cl_lo
        st24 cl_hi
        lda #0
        sta bd_nu
        lda #<700                       ; n + 700 > u_cap : too large to undo (asked first)
        ldy #>700
        jsr add24w
        cp24 u_cap
        bcc @f
        beq @f
        lda #MSG_BIGDEL
        ocall OV_DLG, dlg_show
        lda dm_res
        bne @nu
        clc
        rts
@nu:    inc bd_nu
        ocall OV_UNDO, jr_clear
        ocall OV_DOC, tl_inval
        lda #1
        sta jr_off
@f:     lda jr_blk
        sta bd_own                      ; 0 : a block of its own
        bne @o
        lda #2
        sta jr_blk
@o:     lda #1
        sta quiet
        jsr bd_win
@m:     lda ua                          ; the markers just before it go too
        ora ua+1
        beq @l
        mvw r0, ua
        decw r0
        jsr tget
        jsr mk_dec
        bcc @l
        decw ua
        ld24 cl_lo
        lda #1
        ldy #0
        jsr sub24w
        st24 cl_lo
        ld24 cl_hi
        lda #1
        ldy #0
        jsr add24w
        st24 cl_hi
        jmp @m
@l:     lda bd_nu
        beq @j
        ld24 cl_lo                      ; (the line index : from here on)
        jsr ixcut2
        lda doclen                      ; no journal : the window part (k = doclen - ua) is cut off,
        sec                             ; the rest straight off the start of the suffix
        sbc ua
        sta ud_n
        lda doclen+1
        sbc ua+1
        sta ud_n+1
        lda cl_hi+2                     ; (n <= k : within the window)
        bne @k
        lda ud_n
        cmp cl_hi
        lda ud_n+1
        sbc cl_hi+1
        bcs @j
@k:     ld24 cl_hi
        lda ud_n
        ldy ud_n+1
        jsr sub24w
        st24 cl_hi
        ld24 suf_len
        sb24 cl_hi
        st24 suf_len
        mvw doclen, ua
        ld24 cl_lo                      ; a full window round it again
        jsr back400
        ocall OV_SPL, para_near
        ocall OV_DOC, relocate
        jmp @e
@j:     lda cl_hi+2                     ; through the journal, in pieces of up to $F000
        bne @big
        lda cl_hi+1
        cmp #$F0
        bcs @big
        mvw ud_n, cl_hi
        jmp @d
@big:   ldw ud_n, $F000
@d:     lda ud_n
        ora ud_n+1
        beq @e
        ld24 cl_hi
        lda ud_n
        ldy ud_n+1
        jsr sub24w
        st24 cl_hi
        ld24 cl_lo
        st24 ugp
        jsr u_del
        lda ud_n
        ora ud_n+1
        beq @j
@e:     jsr bd_win
        lda bd_s0                       ; the style after it kept with a marker
        cmp bd_s1
        beq @nm
        lda ua
        cmp doclen
        lda ua+1
        sbc doclen+1
        bcs @nm
        mvw r0, ua
        jsr tget
        jsr mk_dec
        bcs @nm
        lda bd_s1
        jsr mko2::mark_of
        sta bd_s0
        mvw rp_a, ua
        mvw rp_b, ua
        lda #1
        sta rp_n
        ldw rp_src, bd_s0
        jsr replace
@nm:    lda #$FF
        sta anchor
        sta anchor+1
        mvw cursor, ua
        lda bd_own
        bne @x
        sta jr_blk
        jsr u_end
@x:     sec
        rts
ixcut2: IXCUT
        rts
bd_win: lda #0                          ; the window round cl_lo ; ua
        sta uw_n
        sta uw_n+1
        ld24 cl_lo
        jmp u_win
bd_s0:  .byte 0
bd_s1:  .byte 0
bd_nu:  .byte 0
bd_own: .byte 0

cp_m:   .word 0
pa_here: .byte 0
pa_skip: .byte 0
pa_left: .res 3
pa_pre: .byte 0
pa_t:   .byte 0
        .segment "CODE"

        .segment "OV_DOC2"
; (fix76 : from main.s OV_ED, the room there) RESTORE : undo ; Shift + RESTORE : redo
restore_key:
        ocall OV_ED, tm_end             ; (fix76)
        lda #0
        sta nmi_hit
        sta idle
        lda k_mods
        and #1
; Edit menu items 0..5 : undo, redo, cut, copy, paste, select all
edit_cmd:
        ocall OV_TBL, tbl_ecmd           ; (26f-U : in a table : paste, copy, cut of a cell ; C = 1 : done)
        bcc @np
        rts
@np:    asl
        tax
        lda #OV_DOC2
        cpx #4
        bcs @d
        lda #OV_UNDO                    ; (undo, redo : their own overlay)
@d:     sta oc_n
        lda ed_tab,x
        pha
        lda ed_tab+1,x
        tay
        pla
        tax
        jmp ovl_call
ed_tab: .word undo_e, redo_e, cut_, copy_, paste_, select_all_
; ---------------- (fix82) a new paragraph keeps the alignment : called from OV_ED's insert_char ----------------
; A = the typed character : a CR in an aligned paragraph -> A = its alignment code (put after the CR), else 0 (Z = 1)
para_al:
        cmp #13
        bne @z
        mvw r0, cursor
@b:     lda r0
        ora r0+1
        beq @s
        decw r0
        jsr tget
        cmp #13
        bne @b
        incw r0
        jmp @c
@s:     lda win_base                    ; (the window's start is a paragraph's start only at the document's)
        ora win_base+1
        ora win_base+2
        bne @z
@c:     lda r0                          ; (an empty last paragraph : nothing there)
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @z
        jsr tget
        pha
        jsr is_al
        pla
        bcs @x
@z:     lda #0
@x:     rts
; A = the typed character : after a CR the cursor goes to the canonical place (after the new paragraph's alignment code)
cr_can: cmp #13
        bne @x
        mvw r0, cursor
        jsr canonical
        mvw cursor, r0
@x:     rts
