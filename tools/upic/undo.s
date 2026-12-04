; ======================================================================================
; Undo / redo (26d undo_ / redo_, overlay 4) : an overlay of its own, with its copy of the window helpers
; ======================================================================================
        .segment "OV_UNDO"
.scope un
UH_FAST = 1                             ; (undo / redo run without the journal : big blocks move in one go)
        .include "uhelp.inc"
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

uh:     .res 7
udel:   .word 0
uins:   .word 0
uf:     .byte 0
u_part: .byte 0
u_e:    .byte 0
u_k:    .byte 0
u_cont: .byte 0
.endscope
undo_e = un::undo
redo_e = un::redo
