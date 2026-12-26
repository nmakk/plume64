; ======================================================================================
; Main : start-up, the event loop, keys (KERNAL-like decoding) and the editing core (26d).
; ======================================================================================

        .segment "CODE"
main:   ocall OV_UI, main_ov            ; (the start-up in the chrome overlay : resident room)
loop:   jsr gl_rdy                      ; the work of the last pass ran into this frame : its step still now, if there is time
        bcs @nf
        jsr wait_frame
@nf:    jsr cur_hide
        lda vp
        sta lp_vp
        jsr ss_go                       ; (first : whatever comes after it, the view moves every frame)
        lda click_hold
        beq @ch
        dec click_hold
@ch:    lda PD_LO                       ; (fix73 : lines the keys changed still to draw : OV_ED, as the free time allows ;
        cmp #$FF                        ;  fix75 : before the next keys - a held key's repeat starved them)
        beq @np
        lda #OV_ED
        jsr ovl_gl
        jsr dr_pend
        bcc @nk                         ; (fix75 : C = 0 : lines still to draw - the next key waits : the text moves with each)
@np:    lda kq_h                        ; keys : the chrome waits until typing pauses
        cmp kq_t
        beq @nk
        lda #0
        sta idle
        jsr do_keys
@nk:    lda nmi_hit                     ; RESTORE : undo ; Shift + RESTORE : redo
        beq @nr
        jsr e_restore
@nr:    lda m_btn                       ; mouse button pressed
        beq @nb
        cmp m_last
        beq @nb
        sta m_last
        jsr m_click
        jsr tb_post2                    ; (26f-U : clicked into another table row : its formulas shown)
        lda #0
        sta idle
        beq @mb
@nb:    sta m_last
@mb:    lda m_whl
        beq @nw
        lda #0
        sta idle
        jsr e_wheel
@nw:    lda vp
        cmp lp_vp
        beq @nt
        uidirty UI_THUMB
        lda #0                          ; (the view moves : no background work, the glide is sacred)
        sta idle
@nt:    inc idle
        lda ui_dirty
        beq @nu
        lda vp                          ; while the view glides : only the knob, every 16th frame
        cmp vt
        bne @gl
        lda vp+1
        cmp vt+1
        beq @rs
@gl:    lda zr_frm                      ; (only with the way of most of a line before it : it takes frames)
        and #12
        bne @nu
        lda vt
        sec
        sbc vp
        bpl :+
        eor #$FF
:       cmp #7
        bcc @nu
        lda #OV_UI
        jsr ovl_gl
        jsr ui_thumbs
        jmp @ed
@rs:    lda k_held                      ; (a key held : the fields when it is released, the cursor goes faster)
        bpl @nu
        jsr cur_show                    ; (in the picture while the fields are drawn)
        lda #OV_UI
        jsr ovl_use
        jsr u_refresh
@ed:    jsr gl_ed                       ; (the next key does not wait for it)
@nu:    jsr cur_blink                   ; (the cursor drawn before the background work : a pass running into the picture keeps it)
        jsr cur_show
        jsr ptr_refresh
        lda idle                        ; idle : the line index on (one piece a frame), the case LEDs
        cmp #40                         ; (26f-U : once each time it is idle for 40 frames : the page ; not between the clicks of a triple click)
        beq @ix
        cmp #17                         ; (the spelling before it ; not between two repeats of a key)
        bcc @ni
        lda ix_go
        ora led_go
        ora p_dirty
        beq @ni
@ix:    lda #OV_IX
        jsr ovl_use
        jsr ix_tick
@ni:    lda sp_on                       ; spelling : keys and view at rest for 16 frames (after an edit : 2) ; sp_tick
        cmp #2                          ; holds idle there until it is done
        bcc ml_ns
        lda idle
        cmp #16
        bne ml_ns
ml_ov   = * + 1                         ; (files.s spc_go : OV_UNDO, spc_step while a word list is copied in)
        lda #OV_SPL
        jsr ovl_use
ml_tk   = * + 1
        jsr sp_tick
ml_ns:  jsr cur_show                    ; (sp_tick hides it for its waves)
        jmp loop
GL_LN   = 14

; ---------------- keys ----------------
do_keys:
        ldx kq_h
        cpx kq_t
        bne @k
        rts
@k:     lda KEYQ,x
        sta key_i
        lda KEYQ+KQN,x
        sta key_m
        inx
        txa
        and #KQN-1
        sta kq_h
        jsr e_handle_key
        jsr tbh_post                    ; (26f-U : a table row edited : its cells rewrapped)
        jsr cur_wake
        jsr need_slide
        bcc dk_x
        lda #OV_DOC
        jsr ovl_gl
        jsr gl_step
        jsr maybe_slide
        jsr wa_res                      ; (the alignment at the new window start, while its overlay is here)
gl_ed:  lda #OV_ED
        jmp ovl_gl
dk_x:   rts                             ; one key per frame : the view and the pointer keep up
; the conditions of 26d maybe_slide, resident (the document overlay only when needed) : C = 1 if a slide
        .segment "CODED"
need_slide:
        lda #<MAXDOC                    ; MAXDOC - doclen < ROOM
        sec
        sbc doclen
        tax
        lda #>MAXDOC
        sbc doclen+1
        cpx #<ROOM
        sbc #>ROOM
        bcc @y
        mvw r0, vt
        jsr div10
        sta ns_t
        lda suf_len                     ; suffix and the bottom of the screen near the window end
        ora suf_len+1
        ora suf_len+2
        beq @n2
        lda ns_t
        clc
        adc #VISIBLE+2                  ; (the same margin as maybe_slide in doc.s)
        bcs @y
        cmp nlines
        beq @n2
        bcs @y
@n2:    lda win_base                    ; prefix and the top near the window start
        ora win_base+1
        ora win_base+2
        beq @n
        lda ns_t
        cmp #3
        bcc @y
@n:     clc
        rts
@y:     sec
        rts
ns_t:   .byte 0
        .segment "CODE"

        .segment "OV_ED"
; (fix73) lines X..Y to draw : drawn while the frame's free time allows a whole line, the rest in the main loop's next passes
; (typing goes on meanwhile ; a line is never seen half drawn). PD_LO..PD_HI, PD_LO = $FF : none ; PD_LB : lbase then (a
; slide since : the line numbers moved, the whole view)
DR_LN   = 40
; (fix76) an edit while typing : the cursor drawn by its line from now (sel_rtm, a purple selection of its letter ; not in a
; table : its cells draw their own selection) ; until another key, a click, the wheel, Restore or 40 frames idle : tm_end
dr_edit:
        txa
        pha
        tya
        pha
        jsr tb_curt                     ; (Z = 1 : the cursor in a table)
        beq @t
        lda TM_ON
        bne @t
        lda #C_PURP
        sta selc
        inc TM_ON
@t:     pla
        tay
        pla
        tax
        jmp dr_mrg                      ; (drawn in the next pass : the cursor moves after replace)
dr_add: jsr dr_mrg
dr_pend:
        lda TM_ON                       ; (fix76 : typing : the cursor's letter, the markers before it skipped : sel_rtm)
        beq :+
        jsr cur_geom
        lda r0
        sec
        adc #0
        sta tm_hv
        lda r0+1
        adc #0
        sta tm_hv+1
:       lda PD_LO
        cmp #$FF
        beq @x
        lda lbase
        cmp PD_LB
        beq @l
        sta PD_LB
        lda #0
        sta PD_LO
        lda nlines
        sta PD_HI
@l:     lda PD_HI
        cmp PD_LO
        bcc @n
        jsr lines_left
        cmp #DR_LN
        bcc @x
        lda PD_LO
        jsr draw_vis
        inc PD_LO
        bne @l
@n:     lda #$FF                        ; C = 1 : all drawn ; C = 0 : lines left (main loop)
        sta PD_LO
        sec
        rts
@x:     lda #0                          ; (lines left : no background work yet - the spelling, the index - nor its overlay)
        sta idle
        rts
dr_mrg: lda PD_LO                       ; lines X..Y into the ones to draw
        cmp #$FF
        bne @m
        sty PD_HI
        lda lbase
        sta PD_LB
@m:     cpx PD_LO
        bcs :+
        stx PD_LO
:       cpy PD_HI
        bcc :+
        sty PD_HI
:       rts
; (fix76) typing ends : the selection colour back, the cursor's line drawn without it (then the plain cursor)
tm_end: lda TM_ON
        beq @x
        ldx theme
        lda th_sel,x
        sta selc
        lsr TM_ON
        mvw r0, cursor
        jsr line_of
        txa
        tay
        jmp dr_mrg
@x:     rts
; (fix76) a key, then its lines as the time allows (the cursor moved now : typing's cursor at its place)
hk_wrap:
        jsr handle_key
        jmp dr_pend
; ---------------- wheel : as in 26d : the cursor up / down, 1, 2, 4 or 8 lines by the time since the last step ----------
; (26d : less than 3, 6, 12 jiffies of 1/60 s ; here frames of 1/50 s)
wheel_view:
        jsr tm_end                      ; (fix76)
        ldy m_whl                       ; (its sign ; more than one step in one pass : fast)
        ldx #0
        stx m_whl
        stx key_m
        lda #$11
        cpy #$80
        bcc :+
        lda #$91
:       sta wh_k
        lda zr_frm
        tax
        sec
        sbc wh_t
        stx wh_t
        ldx #8
        cpy #1
        beq :+
        cpy #$FF
        bne @go
:       cmp #3
        bcc @go
        ldx #4
        cmp #5
        bcc @go
        ldx #2
        cmp #10
        bcc @go
        dex
@go:    stx wh_c
@l:     mvw wh_p, cursor
        lda wh_k
        sta key
        jsr handle_pet
        lda cursor                      ; the cursor at the first / last line : the view on to its end (a table's edge)
        cmp wh_p
        bne @mv
        lda cursor+1
        cmp wh_p+1
        bne @mv
        ldx #0
        lda #LH
        bit wh_k
        bpl :+
        dex
        lda #256-LH
:       clc
        adc vt
        sta vt
        txa
        adc vt+1
        sta vt+1
        jsr clamp_vt
@mv:    jsr tbh_post                    ; (as after a key : the window slides line by line ; ocall : back in this overlay,
        jsr need_slide                  ;  the plain call would leave another one)
        bcc :+
        ocall OV_DOC, maybe_slide
:
        dec wh_c
        beq *+5
        jmp @l
        jmp cur_wake
wh_k:   .byte 0                         ; the key, the frame of the last step, lines to go
wh_t:   .byte 0
wh_c:   .byte 0
wh_p:   .word 0

; the 26d handle_key (the part that exists so far) : key_i / key_m -> PETSCII first
dec_tr: jsr decode                      ; (the find window : a key's character)
        sta key
        jmp translate
handle_key:
        .ifdef SNAP
        lda key_m                       ; (debug : modifiers $80 over the REST hook : $D000-$D9FF -> pages $18-$2B rows 24-151,
        bpl @ns                         ; 128 bytes a page, for readmem)
        lda #0
        sta r0
        lda #$D0
        sta r0+1
        lda #24
        sta r1
        lda #$18
        sta r1+1
@sp:    ldy #127
@sc:    lda (r0),y
        sta (r1),y
        dey
        bpl @sc
        lda r0
        eor #$80
        sta r0
        bne :+
        inc r0+1
:       inc r1+1
        lda r1+1
        cmp #$18+20
        bne @sp
        rts
@ns:
        .endif
        jsr tm_end                      ; (fix76 : typing's cursor : the next key decides again)
        lda key_m                       ; CTRL + F1 F3 F5 F7 : the picture up, down, left, right
        and #4
        beq @np
        lda key_i
        ldx #3
@pk:    cmp fmat,x
        beq @pos
        dex
        bpl @pk
        bmi @np
@pos:   txa                             ; (A : ocall keeps it, not X)
        ocall OV_UI, pos_key
        rts
@np:    lda key_i                       ; cursor up / down while the view still glides more than a step :
        cmp #7                          ; back to the queue (the view keeps up evenly, the cursor waits)
        bne @nw
        lda vt
        sec
        sbc vp
        tax
        lda vt+1
        sbc vp+1
        beq @pz
        cmp #$FF
        bne @wt
        cpx #256-SS_MIN
        bcs @nw
        bcc @wt
@pz:    cpx #SS_MIN+1
        bcc @nw
@wt:    lda kq_h
        sec
        sbc #1
        and #KQN-1
        sta kq_h
        inc tb_fast                     ; (fix58 : no key done : tbh_post's OV_TBL call not each frame it waits)
        rts
@nw:    lda g_pkh                       ; a key hides the pointer (it comes back when the mouse moves)
        bne @hk
        jsr ptr_hide
        inc g_pkh
        lda m_x
        sta g_kx
        lda m_y
        sta g_ky
@hk:    jsr decode
        cmp #$FC                        ; the up arrow (the document's start / end), the 0 key
        bcc :+
        ocall OV_FILE, key_sp
:
        sta key
        bne handle_pet
        rts
hp_t:   .byte 0                         ; (26f-U : Tab's spaces)
handle_pet:
        lda key_m                       ; C= + cursor : selection
        and #2
        beq @nsel
        lda key_i
        cmp #2
        beq @sel
        cmp #7
        bne @nsel
@sel:   lda key_i                       ; the direction : the key (right / down), Shift reverses
        cmp #2
        bne @sd
        lda #$1D
        bne @sh
@sd:    lda #$11
@sh:    tax
        lda key_m
        and #1
        beq @sk
        txa
        ora #$80
        tax
@sk:    stx key
        jsr selmove
        jmp cursor_moved
@nsel:  jsr tb_curt                      ; (26f-U : the cursor in a table : the key checked first ; C = 1 : done)
        bne @nt
        jsr tbh_key
        bcc @nt
        rts
@nt:    lda key                         ; (26f-U : Backspace / Delete : no CR of a table joined to the text round it)
        cmp #$14
        beq @dg
        cmp #$94
        bne @k0
@dg:    ocall OV_TB2, tbl_guard
        bcc @k0
        rts
@k0:    lda key
        cmp #9                          ; (26f-U : Tab, CTRL alone or CTRL+I, outside a table : four spaces)
        bne @k0b
        lda #4
        sta hp_t
@t4:    lda #32
        jsr insert_char
        dec hp_t
        bne @t4
        rts
@k0b:   cmp #13
        bne @k1
        lda #13
        jmp insert_char
@k1:    cmp #$14
        bne @k2
        jmp delete_before
@k2:    cmp #$94
        bne @k3
        jmp delete_after
@k3:    cmp #$1D
        bne @k4
        jsr clear_selection
        jsr move_right
        jmp cursor_moved
@k4:    cmp #$9D
        bne @k5
        jsr clear_selection
        jsr move_left
        jmp cursor_moved
@k5:    cmp #$11
        bne @k6
        jsr clear_selection
        lda #1
        bne @mv
@k6:    cmp #$91
        bne @k7
        jsr clear_selection
        lda #$FF
@mv:    jsr move_vertical
        jmp cursor_moved
@k7:    tax                             ; CTRL + N O S P : new, open, save, print
        lda key_m
        and #4
        beq @k7n
        lda key_i
        ldy #3
@fm:    cmp fmat2,y
        bne *+5
        jmp @fil
        dey
        bpl @fm
@k7n:   txa
        cmp #$13
        bne @k8
        jsr clear_selection
        ocall OV_TBL, home_end           ; (26f-U : in OV_TBL, the table's cells)
        jmp cursor_moved
@k8:    cmp #3                          ; RUN/STOP (not CTRL+C) : the menu bar, File first
        bne @k8a
        lda key_m
        and #4
        bne @k8a
        lda #1
        sta menu_kbd
        lda #0
        ocall OV_MENU, menu_run
        rts
@k8a:   cmp #$FA                        ; C= + Space : HUN / C64 keys
        bne @kw
        lda hun_on
        eor #1
        sta hun_on
        uidirty UI_STAT
        rts
@kw:    cmp #$F9                        ; 26f-U Edit > Insert image... (the menu's own code)
        bne @kw2
        lda #$0F
        ocall OV_FILE, file_cmd
        rts
@kw2:   cmp #$FB                        ; Shift + INST/DEL : insert / overwrite
        bne @k8b
        lda overwrite
        eor #1
        sta overwrite
        uidirty UI_STAT
        rts
@k8b:   cmp #$06                        ; CTRL + <- : next theme ; CTRL + F (the same code) : find
        bne @k8c
        lda key_i
        cmp #21
        bne @th
        lda #0
        ocall OV_FIND, find_dialog
        rts
@th:    jmp cycle_theme
@k8c:   cmp #$8C                        ; F8 : find next
        bne @kf
        lda key_m
        and #2
        bne @kf
        lda #0
        ocall OV_FIND, find_next
        rts
@kf:    cmp #$17                        ; CTRL + W : Edit > Add word
        bne @kw3
        lda #14
        ocall OV_FILE, spl_cmd
        rts
@kw3:   cmp #$85                        ; F1 : quick save
        bne @kf0
        ldx key_m
        bne @kf0
        ldy #4
@fil:   lda fcode,y
        ocall OV_FILE, file_cmd
        rts
@kf0:   ldx #2                          ; F3 F5 F7 : bold, italic, underline ; C= + F1..F7 : alignment
@kf1:   cmp fkeys,x
        beq @fk
        dex
        bpl @kf1
        lda key_i                       ; C= + F1 F3 F5 F7 (matrix 4 5 6 3)
        ldx #3
@ka:    cmp fmat,x
        beq @al
        dex
        bpl @ka
@fx:    lda key                         ; clipboard, undo, select all (26d quick_key / handle_key)
        ldx #ed_n-1
@ek:    cmp ed_keys,x
        beq @ed
        dex
        bpl @ek
        lda key
        ldx #7                          ; CTRL + 1..8 : colours
@kc:    cmp col_keys,x
        beq @col
        dex
        bpl @kc
        cmp #$12                        ; CTRL + 9 / 0 : RVS on / off
        bne @k92
        lda #$80
        bne @sty
@k92:   cmp #$92
        bne @k9
        lda #$20
        bne @sty
@fk:    lda key_m
        and #2
        bne @fa
        lda fbits,x
@sty:   sta ks_t
        lda ks_t
        ocall OV_STY, apply_style_a
        rts
@fa:    txa                             ; (C= + F3 F5 F7 decode as F-keys too)
        clc
        adc #1
        jmp @al2
@al:    lda key_m
        and #2
        beq @fx
        txa
@al2:   ocall OV_STY, set_align_a
        rts
@col:   txa
        ora #$40
        bne @sty
@ed:    cpx #ed_c                       ; CTRL+C : the code of RUN/STOP, CTRL from the matrix
        bne @ed1
        lda key_m
        and #4
        beq @k9
@ed1:   lda ed_cmd,x
        ocall OV_DOC2, edit_cmd         ; (fix76 : in OV_DOC2, the room in OV_ED)
        rts
@k9:    jsr translate
        beq @x
        jmp insert_char
@x:     rts

; PETSCII -> internal code (26d translate, English edition) ; 0 : nothing
translate:
        cmp #$E0                        ; HUN letters (26d hu_font)
        bcc @t0
        cmp #$F4
        bcs @t0
        sec
        sbc #$DF
        tax
        lda hu_font-1,x
        rts
@t0:    cmp #$5F                        ; the C64 left arrow glyph (26d HUN edition)
        bne @t1
        lda #181
        rts
@t1:    ldx #7                          ; C= + 1..8 : typographic punctuation
@p:     cmp ctrl_pun,x
        beq @pun
        dex
        bpl @p
        cmp #$41
        bcc @a
        cmp #$5B
        bcs @a
        adc #$20                        ; letters
        rts
@a:     cmp #$C1
        bcc @b
        cmp #$DB
        bcs @b
        sbc #$7F                        ; shifted letters (carry set : -$80)
        rts
@b:     cmp #$20
        bcc @z
        cmp #$41
        bcc @r
        cmp #$5B
        beq @r
        cmp #$5D
        beq @r
        cmp #$5C
        bne @c
        lda #161                        ; pound -> euro sign glyph
        rts
@c:     cmp #$DC
        bne @d
        lda #'_'
        rts
@d:     cmp #$5E
        beq @r
        cmp #$A0
        bne @e
        lda #' '
        rts
@e:     ldx #12                         ; C= + letter : accents (fr layout)
@f:     cmp cbm_keys,x
        beq @acc
        dex
        bpl @f
@z:     lda #0
        rts
@r:     tax                             ; (Z from A : [ ] ^ came as nothing)
        rts
@pun:   txa
        clc
        adc #182
        rts
@acc:   lda cbm_accent,x
        rts
hu_font:    .byte 132, 178, 170, 172, 139, 176, 174, 142, 168, 160  ; (160 : the degree sign, C= + pound)
            .byte 146, 179, 171, 173, 180, 177, 175, 155, 169, '_'
ctrl_pun:   .byte $81, $95, $96, $97, $98, $99, $9A, $9B
fkeys:  .byte $86, $87, $88
fmat2:  .byte 39, 38, 13, 41            ; N O S P (matrix)
fcode:  .byte $00, $01, $05, $50, $04   ; file_cmd : menu * 16 + item
ed_keys: .byte $1A, $19, $8B, $18, $89, $03, $8A, $16, $01   ; CTRL+Z Y, F6 CTRL+X, F2 CTRL+C, F4 CTRL+V, CTRL+A
ed_n = * - ed_keys
ed_c = 5
ed_cmd: .byte 0, 1, 2, 2, 3, 3, 4, 4, 5
fbits:  .byte 1, 2, 4
fmat:   .byte 4, 5, 6, 3
col_keys: .byte $90, $05, $1C, $9F, $9C, $1E, $1F, $9E
ks_t:   .byte 0
cbm_keys:   .byte $B1, $B2, $A3, $B0, $AB, $BC, $B8, $B7, $B9, $A2, $A1, $B6, $AF
cbm_accent: .byte 132, 133, 134, 128, 129, 131, 140, 141, 138, 136, 137, 135, 156

cycle_theme:
        ocall OV_STY, theme_next
        rts

move_right:
        mvw r0, cursor
@s:     lda r0
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @c
        jsr tget
        jsr mk_dec
        bcc @one
        incw r0
        jmp @s
@one:   cmp #IMG_C                      ; (26f-U : over an image code whole, 4 bytes)
        bne :+
        jsr r0p3
:       incw r0
        clc
        jsr fk_try                      ; (fix58 : between two letters of a cell : done)
        bcs :+
@c:     jsr canonical
        mvw cursor, r0
:       rts
; fix58 : r0 one letter right (C = 0) / left (C = 1) of the cursor in a table cell, both plain letters (not bold) and
; the cursor's place cached by tbh_cur : the new place from it (no OV_TBL for it, nor canonical's, nor tb_post2's) ;
; C = 1 : the cursor moved
fk_try: ror fk_d
        mvw r1, r0
        ldx #3                          ; (the cached place : this cursor's)
:       lda doclen,x
        cmp tc_key,x
        bne fk_no
        dex
        bpl :-
        jsr tb_curt                     ; (r0 = cursor)
        bne fk_no
        jsr fk_w                        ; the letter under the cursor : its width the cached one (not bold)
        cmp tc_vx+2
        bne fk_no
        mvw r0, r1                    ; the other one
        jsr fk_w
        bit fk_d
        bmi @l
        tax                             ; right : x + the cursor's letter
        lda tc_vx+2
        stx tc_vx+2
        bpl @a                          ; (always : widths < 128)
@l:     sta tc_vx+2                     ; left : x - the letter before it
        eor #$FF
        sec
@a:     adc tc_vx
        sta tc_vx
        bcs :+
        bit fk_d
        bpl @k
        dec tc_vx+1
        bmi @k                          ; (? : x < 32768 always)
:       bit fk_d
        bmi @k
        inc tc_vx+1
@k:     mvw cursor, r0
        mvw tc_key+2, r0
        lda #1
        sta tb_fast
        sec
        rts
fk_no:  mvw r0, r1
        clc
        rts
; r0's letter : plain -> its width ; else back out of fk_try's caller (the stack : fk_try's return dropped)
fk_w:   jsr tget
        cmp #$20
        bcc @n
        cmp #TB_BORD
        bcs @n
        tay
        lda FONT-32,y
        rts
@n:     pla
        pla
        jmp fk_no
fk_d:   .byte 0


; 26f-U : r0 inside an image code (IMG_C n k w : 1..3 bytes after IMG_C ; they are never IMG_C) -> on its IMG_C
pair_back:
        mvw pb_s, r0
        ldx #3
@l:     lda r0
        ora r0+1
        beq @no
        decw r0
        jsr tget
        cmp #IMG_C
        beq @x
        dex
        bne @l
@no:    mvw r0, pb_s
@x:     rts
pb_s:   .word 0
r0p3:   incw r0
        incw r0
        incw r0
        rts

move_left:
        lda cursor
        ora cursor+1
        beq @x
        mvw r0, cursor
        decw r0
        sec
        jsr fk_try                      ; (fix58 : between two letters of a cell : done)
        bcs @x
        jsr canonical
        lda r0                          ; behind an alignment code : to the end of the previous paragraph
        cmp cursor
        bne @s
        lda r0+1
        cmp cursor+1
        bne @s
        lda cursor+1
        bne @two
        lda cursor
        cmp #2
        bcc @s
@two:   mvw r0, cursor
        decw r0
        decw r0
        jsr canonical
@s:     jsr pair_back
        mvw cursor, r0
@x:     rts

; A = +1 / -1 (26d move_vertical)
move_vertical:
        sta mv_d
        jsr cur_geom                    ; X = line, cur_cx = x
        stx mv_l
        lda mv_d
        bmi @up
        inx
        cpx nlines
        bcs @x
        bcc @go
@up:    txa
        beq @x
        dex
@go:    jsr tb_isb                      ; 26f-U : over a table's border lines,
        beq @gs
        lda LSL,x                       ; over the empty lines under an image (the start of the line after)
        cmp LSL+1,x
        bne @g2
        lda LSH,x
        cmp LSH+1,x
        bne @g2
@gs:    lda mv_d
        bmi @gu
        inx
        cpx nlines
        bcc @go
        dex
        bcs @g2
@gu:    txa
        beq @x
        dex
        jmp @go
@g2:    jsr pl_pair                     ; an image's line : its start (never inside the pair)
        beq @st
        mvw r0, cursor                  ; from an image (its x is the image's, not the text's) : the line start
        jsr tget
        jsr is_al                       ; (the image's alignment code before it)
        bcc :+
        incw r0
:       jsr tget
        cmp #IMG_C
        bne @g3
@st:    lda LSL,x
        sta cursor
        lda LSH,x
        sta cursor+1
        rts
@g3:    lda cur_cx
        sec
        sbc #<TX0
        sta pa_x
        lda cur_cx+1
        sbc #>TX0
        sta pa_x+1
        inc tb_mv                       ; (fix61 : a table line : tbl_psc does tb_post2's work in the same call)
        jsr pos_at
        lsr tb_mv                       ; (not a table line : off again)
        mvw cursor, r0
@x:     rts
mv_d:   .byte 0
mv_l:   .byte 0

; HOME : line start ; already there : line end
; C= + cursor (26d selmove)
selmove:
        mvw sm_oc, cursor
        lda key
        cmp #$1D
        bne @l
        jsr move_right
        jmp @d
@l:     cmp #$9D
        bne @v
        jsr move_left
        jmp @d
@v:     cmp #$11
        bne @u
        lda #1
        jsr move_vertical
        jmp @d
@u:     lda #$FF
        jsr move_vertical
@d:     ocall OV_MS, sm_rest            ; (26f-U : the rest in OV_MS : room in OV_ED)
        rts

; ---------------- editing (26d) ----------------
        .segment "CODE"
; replace [rp_a, rp_b) by rp_n bytes at rp_src ; C = 0 if the document would overflow
replace:
        lda doclen                      ; new length
        sec
        sbc rp_b
        sta v_t
        lda doclen+1
        sbc rp_b+1
        sta v_t+1                       ; tail = doclen - b
        bmi @bad                        ; (b after the end, cannot be : nothing done - a move of 64 KB would wipe the program)
        lda rp_a
        clc
        adc rp_n
        sta rp_e
        lda rp_a+1
        adc #0
        sta rp_e+1                      ; e = a + n
        lda rp_e
        clc
        adc v_t
        sta v_u
        lda rp_e+1
        adc v_t+1
        sta v_u+1                       ; new doclen
        lda v_u
        cmp #<(MAXDOC+1)
        lda v_u+1
        sbc #>(MAXDOC+1)
        bcc @ok
@bad:   clc
        rts
@ok:    jsr del_img                     ; the deleted bytes to R (undo) ; an image among them ?
        lda rp_e                        ; move the tail
        clc
        adc #<TEXT
        sta mm_d
        lda rp_e+1
        adc #>TEXT
        sta mm_d+1
        lda rp_b
        clc
        adc #<TEXT
        sta mm_s
        lda rp_b+1
        adc #>TEXT
        sta mm_s+1
        mvw mm_n, v_t
        jsr memmove
        lda rp_a                        ; the new bytes
        clc
        adc #<TEXT
        sta p1
        lda rp_a+1
        adc #>TEXT
        sta p1+1
        ldy #0
@c:     cpy rp_n
        beq @cd
        lda (rp_src),y
        sta (p1),y
        iny
        bne @c
@cd:    mvw doclen, v_u
        lda dirty
        bne @dd
        inc dirty
        lda #1                          ; (the keyboard light : unsaved changes)
        sta led_go
        uidirty UI_TITLE
@dd:    inc ix_gen                      ; (the line index : a change, to be looked at)
        lda #14                         ; (spelling : the changed line soon)
        sta idle
        lda #1
        sta ix_go
        mvw jl_a, rp_a                  ; the journal
        lda rp_b
        sec
        sbc rp_a
        sta jl_d
        lda rp_b+1
        sbc rp_a+1
        sta jl_d+1
        lda rp_n
        sta jl_n
        lda #0
        sta jl_n+1
        ocall OV_UNDO, jr_log          ; (26f-U : the journal in OV_UNDO)
        bit quiet                       ; quiet bit 7 : laid out once at the end (alignment of many paragraphs)
        bmi @fin
        mvw rl_p, rp_a
        mvw rl_oe, rp_b
        mvw rl_ne, rp_e
        lda nlines                      ; (fewer lines : the old ones below are cleared too)
        sta rp_nl
        jsr relayout
        lda quiet                       ; (undo, paste : drawn once at the end)
        bne @fin
        lda rl_all                      ; refresh_after
        beq @part
        ldx rl_first
        ldy nlines
        cpy rp_nl
        bcs @ry
        ldy rp_nl
@ry:    jsr dr_addr
        jmp @fin
@part:  ldx rl_from
        ldy rl_last
        jsr dr_addr
@fin:   jsr set_vmax
        sec
        rts
; (fix73) the lines an edit changed : with OV_ED in (typing) noted, drawn as the free time allows (dr_add, OV_ED) ; else now
dr_addr:
        lda ovl_cur
        cmp #OV_ED
        bne :+
        jmp dr_edit
:       jmp draw_lines
rp_a:   .word 0
rp_b:   .word 0
rp_n:   .byte 0
rp_nl:  .byte 0
rp_e:   .word 0
rp_src = p2

; memmove mm_d <- mm_s, mm_n bytes (overlap safe)
memmove:
        lda mm_n
        ora mm_n+1
        beq @x
        lda mm_d
        cmp mm_s
        lda mm_d+1
        sbc mm_s+1
        bcs @back
        mvw p0, mm_s                    ; forward
        mvw p1, mm_d
        ldy #0
        ldx mm_n+1
        beq @fr
@fp:    lda (p0),y
        sta (p1),y
        iny
        bne @fp
        inc p0+1
        inc p1+1
        dex
        bne @fp
@fr:    ldx mm_n
        beq @x
@fb:    lda (p0),y
        sta (p1),y
        iny
        dex
        bne @fb
@x:     rts
@back:  lda mm_s                        ; backward : the top piece (n & $FF), then whole pages down (12 cycles / byte)
        sta p0
        lda mm_s+1
        clc
        adc mm_n+1
        sta p0+1
        lda mm_d
        sta p1
        lda mm_d+1
        clc
        adc mm_n+1
        sta p1+1
        ldy mm_n
        beq @pg
@r:     dey
        lda (p0),y
        sta (p1),y
        cpy #0
        bne @r
@pg:    ldx mm_n+1
        beq @bx
@p:     dec p0+1
        dec p1+1
        ldy #$FF
@b:     lda (p0),y
        sta (p1),y
        dey
        bne @b
        lda (p0),y
        sta (p1),y
        dex
        bne @p
@bx:    rts
mm_d:   .word 0
        .segment "CODEV"
mm_s:   .word 0
        .segment "CODE"
mm_n:   .word 0

        .segment "OV_ED"
; insert one character at the cursor (26d insert_char)
insert_char:
        sta ic_c
        jsr key_click
        jsr has_selection
        bcc @ns
        jsr delete_selection
        bcs @ns
        rts
@ns:    lda #$FF
        sta anchor
        sta anchor+1
        mvw rp_a, cursor
        mvw rp_b, cursor
        lda overwrite                   ; overwrite : the next character goes (not a marker, not a CR)
        beq @ow
        lda cursor
        cmp doclen
        lda cursor+1
        sbc doclen+1
        bcs @ow
        mvw r0, cursor
        jsr tget
        cmp #13
        beq @ow
        cmp #TB_BORD                    ; (26f-U : not a table code ; the markers above them : mk_dec)
        bcs @ow
        jsr mk_dec
        bcs @ow
        incw rp_b
@ow:    mvw r0, cursor
        jsr style_before
        sta ic_here
        ldx #0
        lda style
        cmp ic_here
        beq @c
        jsr mark_of
        sta ic_seq
        ldx #1
@c:     lda ic_c
        sta ic_seq,x
        inx
        stx ic_n                        ; (fix82) a CR : the paragraph's alignment after it (the new one keeps it)
        ocall OV_DOC2, para_al
        ldx ic_n
        sta ic_seq,x
        tay
        beq :+
        inx
:       lda style
        cmp ic_here
        beq @n
        lda rp_b                        ; b < doclen && !mark(text[b]) : back to the old style after
        cmp doclen
        lda rp_b+1
        sbc doclen+1
        bcs @n
        stx ic_n
        mvw r0, rp_b
        jsr tget
        jsr mk_dec
        ldx ic_n
        bcs @n
        lda ic_here
        jsr mark_of
        ldx ic_n
        sta ic_seq,x
        inx
@n:     stx rp_n
        ldw rp_src, ic_seq
        lda cursor                      ; cursor = p + (style != here ? 2 : 1)
        clc
        adc #1
        sta ic_cur
        lda cursor+1
        adc #0
        sta ic_cur+1
        lda style
        cmp ic_here
        beq @r
        incw ic_cur
@r:     jsr replace
        bcc @x
        mvw cursor, ic_cur
        lda ic_c
        ocall OV_DOC2, cr_can
        jmp cursor_typed                ; (fix82 : 26d insert_char : the style before the cursor, not the one after it)
@x:     rts
ic_c:   .byte 0
ic_here: .byte 0
ic_n:   .byte 0
ic_cur: .word 0
ic_seq: .res 4

; the key click (26d key_click : SID noise, 6 ms ; ? menu, on at start)
key_click:
        lda snd_off
        bne @x
        io_on
        lda #15                         ; CLICK_VOLUME
        sta $D418
        lda #$58                        ; CLICK_NOISE_FREQ
        sta $D401
        lda #0                          ; CLICK_NOISE_DECAY : 6 ms
        sta $D405
        sta $D406
        lda #$80                        ; gate off then on : the envelope again
        sta $D404
        lda #$81                        ; noise
        sta $D404
        io_off
@x:     rts
; C = 0 if abandoned (a selection beyond the window goes through bdel, 26d)
delete_selection:
        ocall OV_TBL, sel_in
        bcs @in
        ocall OV_DOC2, bdel
        rts
@in:    ocall OV_TBL, tbl_selok         ; (26f-U : a selection cutting a table : refused ; else dl_lo, dl_hi)
        bcc @r
        mvw dr_a, dl_lo
        mvw dr_b, dl_hi
        jsr delete_range
        sec
@r:     rts

delete_before:
        jsr key_click
        jsr has_selection
        bcc @n
        jsr delete_selection
        jmp cursor_moved
@n:     lda #$FF
        sta anchor
        sta anchor+1
        lda cursor
        ora cursor+1
        bne *+5
        jmp @x
        lda cursor+1                    ; behind an alignment code : the CR and the code go
        bne @t
        lda cursor
        cmp #2
        bcc @one
@t:     mvw r0, cursor
        decw r0
        jsr canonical
        lda r0
        cmp cursor
        bne @one
        lda r0+1
        cmp cursor+1
        bne @one
        mvw dr_b, cursor
        mvw dr_a, cursor
        decw dr_a
        decw dr_a
        jsr delete_range
        jmp cursor_moved
@one:   mvw r0, cursor                  ; (26f-U : an image code goes whole)
        decw r0
        jsr pair_back
        mvw dr_a, r0
        mvw dr_b, cursor
        jsr delete_range
        jmp cursor_moved
@x:     rts

delete_after:
        jsr key_click
        jsr has_selection
        bcc @n
        jsr delete_selection
        jmp cursor_moved
@n:     lda #$FF
        sta anchor
        sta anchor+1
        mvw r0, cursor
@s:     lda r0
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @x
        jsr tget
        jsr mk_dec
        bcc @g
        incw r0
        jmp @s
@g:     cmp #IMG_C                      ; (26f-U : an image code goes whole)
        bne :+
        jsr r0p3
:       incw r0
        jsr canonical
        mvw dr_b, r0
        mvw dr_a, cursor
        jsr delete_range
        jmp cursor_moved
@x:     rts

; delete [dr_a, dr_b) keeping the style of the text after it (26d delete_range)
delete_range:
        mvw r0, dr_a
        jsr canonical
        mvw dr_a, r0
        lda dr_a
        cmp dr_b
        lda dr_a+1
        sbc dr_b+1
        bcc *+5
        jmp @x
        mvw r0, dr_b
        jsr style_before
        sta dr_after
        jsr mark_of
        sta dr_mark
        lda #$FF
        sta anchor
        sta anchor+1
        mvw cursor, dr_a
        mvw rp_a, dr_a
        mvw rp_b, dr_b
        lda #0
        sta rp_n
        mvw r0, dr_a
        jsr style_before
        cmp dr_after
        beq @r
        lda dr_b                        ; b < doclen && !mark(text[b]) : keep the style with a marker
        cmp doclen
        lda dr_b+1
        sbc doclen+1
        bcs @r
        mvw r0, dr_b
        jsr tget
        jsr mk_dec
        bcs @r
        lda #1
        sta rp_n
        ldw rp_src, dr_mark
@r:     jmp replace
@x:     rts
dr_a:   .word 0
dr_b:   .word 0
dr_after: .byte 0
dr_mark: .byte 0


        .segment "CODE"
        .segment "CODED"
; ---------------- cursor movement (26d) ----------------
cursor_moved:
        clc                             ; the typing style follows the text under the cursor
cm_sel: mvw r0, cursor                  ; (C = 1 : cursor_typed)
        bcs cm_st
@s:     lda r0
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs cm_st
        jsr tget
        jsr mk_dec
        bcc cm_st
        incw r0
        jmp @s
cm_st:  jsr style_before
        sta style
        uidirty UI_STAT|UI_TOOLS
        jmp follow
        .segment "CODEB"                ; (no room in CODED)
; after typing (fix82, 26d insert_char) : the typing style is the one before the cursor - a style's end marker after
; it is not crossed (CTRL+3 at a line's end gave one red letter, the next one black again)
cursor_typed:
        sec
        jmp cm_sel
        .segment "CODED"

; ---------------- selection ----------------
clear_selection:
        lda anchor
        and anchor+1
        cmp #$FF
        beq @x
        jsr sel_lines
        lda #$FF
        sta anchor
        sta anchor+1
        jmp redraw_sel
@x:     rts
; lines of the current selection -> sl_a, sl_b
sel_lines:
        jsr sel_range
        mvw r0, dl_lo
        jsr line_of
        stx sl_a
        mvw r0, dl_hi
        jsr line_of
        stx sl_b
        rts
redraw_sel:
        ldx sl_a
        ldy sl_b
        jmp draw_lines
sl_a:   .byte 0
sl_b:   .byte 0

        .segment "OV_ED"
; matrix index key_i + modifiers key_m -> PETSCII in A : the KERNAL's tables, or the HUN tables of 26d (hunkey.s)
decode: ldx key_i
        lda key_m
        and #7
        ldy hun_on
        beq @c64
        cmp #3                          ; Shift + C=
        bne @h1
        lda hun_cs,x
        rts
@h1:    cmp #4
        bcs @hc
        cmp #2
        beq @hb
        cmp #1
        beq @hs
        lda hun_plain,x
        rts
@hs:    lda hun_shift,x
        rts
@hb:    lda hun_cbm,x
        rts
@hc:    lda hun_ctrl,x
        rts
@c64:   cmp #4
        bcs @cc
        cmp #2
        bcs @cb
        cmp #1
        beq @cs
        lda kt_norm,x
        rts
@cs:    lda c64_shift,x                 ; (Shift + CLR/HOME, INST/DEL : $94 / $FB as 26d)
        rts
@cb:    cpx #60                         ; C= + Space : HUN on again
        bne @cb1
        lda #$FA
        rts
@cb1:   lda kt_cbm,x
        rts
@cc:    lda kt_ctrl,x
        rts
        .include "hunkeys.inc"

; ---------------- KERNAL keyboard tables (matrix index -> PETSCII) ----------------
kt_norm:  .byte $14,$0D,$1D,$88,$85,$86,$87,$11, $33,$57,$41,$34,$5A,$53,$45,$01
          .byte $35,$52,$44,$36,$43,$46,$54,$58, $37,$59,$47,$38,$42,$48,$55,$56
          .byte $39,$49,$4A,$30,$4D,$4B,$4F,$4E, $2B,$50,$4C,$2D,$2E,$3A,$40,$2C
          .byte $5C,$2A,$3B,$94,$01,$3D,$5E,$2F, $31,$5F,$04,$32,$20,$02,$51,$03
kt_cbm:   .byte $94,$8D,$9D,$8C,$89,$8A,$8B,$91, $96,$B3,$B0,$97,$AD,$AE,$B1,$01
          .byte $98,$B2,$AC,$99,$BC,$BB,$A3,$BD, $9A,$B7,$A5,$9B,$BF,$B4,$B8,$BE
          .byte $29,$A2,$B5,$30,$A7,$A1,$B9,$AA, $A6,$AF,$B6,$DC,$3E,$5B,$A4,$3C
          .byte $A8,$DF,$5D,$93,$01,$3D,$DE,$3F, $81,$5F,$04,$95,$A0,$02,$AB,$83
kt_ctrl:  .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF, $1C,$17,$01,$9F,$1A,$13,$05,$FF
          .byte $9C,$12,$04,$1E,$03,$06,$14,$18, $1F,$19,$07,$9E,$02,$08,$15,$16
          .byte $12,$09,$0A,$92,$0D,$0B,$0F,$0E, $FF,$10,$0C,$FF,$FF,$1B,$00,$FF
          .byte $1C,$FF,$1D,$FF,$FF,$1F,$1E,$FF, $90,$06,$FF,$05,$FF,$FF,$11,$FF

        .segment "OV_UI"

; ---------------- start-up (from main) ----------------
main_ov:
        lda #1                          ; the line index : to be built ; the case LEDs : the theme, the keyboard
        sta ix_go
        sta led_go
        lda #$FF
        ocall OV_ED, layout_all
        ocall OV_DOC, pull_tail         ; the window fills from the suffix
        lda #0                          ; the cursor : the first position (after an alignment code)
        sta r0
        sta r0+1
        jsr canonical
        mvw cursor, r0
        jsr set_vmax
        lda #0
        sta vp
        sta vp+1
        sta vt
        sta vt+1
        jsr set_r0
        jsr ptr_hide
        jsr draw_chrome
        uidirty UI_THUMB                ; (26f-U : the first refresh works out the tables in the view)
        jsr ptr_show
        jsr draw_view
        jsr cur_wake
        lda has_cls                     ; the recent files for the File menu : the classic once (26d shows them at once)
        beq @x
        lda #14
        ocall OV_FILE, file_cmd
@x:     rts
; CTRL + F1 F3 F5 F7 (X = 0..3) : the picture up, down, left, right ; saved 3 s after the last key (ix_tick)
pos_key:
        tax
        lsr
        tay                             ; 0 : the line, 1 : the delay
        txa
        and #1
        bne @pl
        lda p_first,y
        cmp pmin,y
        beq @x
        sec
        sbc pstep,y
        bcs @st
@pl:    lda p_first,y
        cmp pmax,y
        beq @x
        clc
        adc pstep,y
@st:    sta p_first,y
        jsr pos_drv
        lda zr_frm
        sta p_t
        lda #1
        sta p_dirty
@x:     rts
pmin:   .byte 8, 1                   ; (the delay : 5 cycles a step ; some steps break the picture on some machines :
pmax:   .byte 60, 64                 ; one more step then)
pstep:  .byte 1, 1
pos_drv:                                ; the derived values and the raster IRQ line
        ldx p_first
        dex
        stx p_fm1
        dex
        dex
        stx p_irq
        txa
        clc
        adc #56
        sta p_i56
        sei
        io_on
        lda p_irq
        sta $D012
        io_off
        cli
        rts
; ---------------- strings ----------------
s_m1:   .byte "File", 0
s_m2:   .byte "Edit", 0
s_m3:   .byte "Style", 0
s_m4:   .byte "Color", 0
s_m5:   .byte "Align", 0
s_m6:   .byte "Print", 0
s_m7:   .byte "Prefs", 0
s_m8:   .byte "Table", 0
s_plum: .byte "Plum", 0
s_e:    .byte "E", 0
s_star: .byte "*", 0
s_line: .byte "Line ", 0
s_slash: .byte "/", 0
s_tilde: .byte "~", 0
s_chars: .byte " chars", 0
s_hun:  .byte "HUN", 0
s_c64:  .byte "C64", 0
s_ins:  .byte "I", 0
s_ovr:  .byte "O", 0
        .segment "CODE"
        .segment "CODE"
au_off: .byte 0                         ; 26f-U : Prefs > Autosave : 0 on (the default), 1 off (resident : menus, ix, settings)
sp_en:  .byte 0                         ; 26f-U : the spelling language : 0 Hungarian, 1 English (files.s spl_cmd ; spell.s)
