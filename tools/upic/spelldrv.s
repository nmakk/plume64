; ======================================================================================
; Spelling on the screen : a red wave under the words that are not in the list (OV_SPL).
; sp_on : 0 off, 1 on and nothing to do, 2 on, a word left alone because of the cursor, else 255 - the first line to look at
; (draw_line lowers the line : whatever is drawn again lost its wave). sp_tick : a line a frame, down to the view's end.
; ======================================================================================
        .segment "OV_SPL"
sp_tick:
        lda vp                          ; (gliding : later)
        cmp vt
        bne @x
        lda vp+1
        cmp vt+1
        bne @x
        ldx #2                          ; the window slid : the line numbers are others, the whole view
@w:     lda win_base,x
        cmp sq_wb,x
        bne @ch
        dex
        bpl @w
        lda sp_on
        cmp #2
        beq sq_watch
@go:    mvw r0, vp
        jsr div10
        sta sq_L
        lda sp_on
        eor #$FF
        cmp sq_L
        bcc :+
        sta sq_L
:       lda vp
        clc
        adc #<(RR-1)
        sta r0
        lda vp+1
        adc #>(RR-1)
        sta r0+1
        jsr div10
        cmp sq_L
        bcc @end
        ldx sq_L
        cpx nlines
        bcs @end
        txa                             ; the next one after it
        eor #$FF
        sta sp_on
        dec sp_on
        lda #15                         ; (again in the next frame)
        sta idle
        jmp sq_line
@end:   ldx #1
        lda sq_sk
        beq :+
        inx
:       stx sp_on
        cpx #2                          ; (the cursor may have left that word meanwhile : idle is past 16, nobody asks again)
        beq sq_watch
@x:     bne sq_back                     ; (always)
@ch:    ldx #2
:       lda win_base,x
        sta sq_wb,x
        dex
        bpl :-
        lda #$FF
        sta sp_on
        bne @go
sq_back: lda #OV_ED                     ; the editor's overlay back : the next key does not wait for it
        jmp ovl_use                     ; (returns to the main loop)

; the word with the cursor was not marked : the cursor gone from it ? its line again
sq_watch:
        ldx #sq_sk0-sq_v
        jsr sq_incur
        bcs sq_back
        lda #0
        sta sq_sk
        mvw r0, sq_sk0
        jsr line_of
        txa
        eor #$FF
        sta sp_on
        lda #15
        sta idle
        rts
; C = 1 : start < cursor <= end, the pair at sq_v + X
sq_incur:
        lda sq_v,x
        cmp cursor
        lda sq_v+1,x
        sbc cursor+1
        bcs @n
        lda sq_v+2,x
        cmp cursor
        lda sq_v+3,x
        sbc cursor+1
        rts
@n:     clc
        rts

; 26f-U : cell sq_col of line sq_L : a formula cell (its first piece, in the row's first content line, starts with '=') ?
; -> sq_eq '=' or 0 (a formula's lines after the first : no spelling waves under them, shown or hidden)
sq_fc:  ldx sq_L
@u:     dex
        cpx #$FF
        beq @t
        jsr tb_isc
        beq @u
@t:     inx
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        ldy sq_col
        iny
        sty sq_k
@f:     jsr tget                        ; its (sq_col + 1)-th $BF
        cmp #13
        beq @no
        incw r0
        cmp #TB_CELL
        bne @f
        dec sq_k
        bne @f
@s:     jsr tget                        ; past the style markers : '=' ?
        cmp #'='
        beq @y
        cmp #13
        beq @no
        cmp #$20
        bcc @sk
        cmp #$C0
        bcc @no
@sk:    incw r0
        jmp @s
@y:     sta sq_eq
        rts
@no:    lda #0
        sta sq_eq
        rts

; ---------------- line sq_L : its tokens ----------------
sq_line:
        ldx sq_L
        jsr tb_isb                      ; (a table's border line : no text)
        beq @x
        ldx sq_L
        lda LSL,x
        sta sq_q
        lda LSH,x
        sta sq_q+1
        lda LSL+1,x
        sta sq_qe
        lda LSH+1,x
        sta sq_qe+1
        lda #0
        sta sq_n
        sta sq_eq
        sta sq_pv
        lda #$FF                        ; (26f-U : the cell's column, counted at each $BF)
        sta sq_col
        lda sq_q                        ; the character before (a letter : a word cut by the line's end)
        ora sq_q+1
        beq @l
        lda sq_q
        sec
        sbc #1
        sta r0
        lda sq_q+1
        sbc #0
        sta r0+1
        jsr tget
        sta sq_pv
@l:     lda sq_q
        cmp sq_qe
        lda sq_q+1
        sbc sq_qe+1
        bcc @m
        lda #0                          ; the end : a token up to it is cut, unless the text ends here
        sta sq_c
        lda sq_qe
        cmp doclen
        bne @cut
        lda sq_qe+1
        cmp doclen+1
        beq @fl
@cut:   inc sq_bad
@fl:    jmp sq_flush
@x:     rts
@m:     mvw r0, sq_q
        jsr tget
        sta sq_c
        cmp #$C0
        bcs @nx                         ; a style marker : the word goes on
        cmp #$20
        bcs @ch
        cmp #IMG_C
        bne @ct
        jsr sq_flush                    ; an image : its 4 bytes
        lda sq_q
        clc
        adc #3
        sta sq_q
        bcc @nx
        inc sq_q+1
        bcs @nx
@ct:    jsr mk_dec
        bcs @nx
@sep:   jsr sq_flush
        lda sq_c
        cmp #TB_CELL
        bne :+
        inc sq_col
        jsr sq_fc                       ; (26f-U : a formula cell, all its lines : not looked at)
:       lda sq_c
        cmp #'='
        bne @pv
        ldx sq_pv
        cpx #TB_CELL
        bne @pv
        sta sq_eq                       ; (a formula cell)
@pv:    lda sq_c
        sta sq_pv
@nx:    incw sq_q
        jmp @l
@ch:    tax
        lda sp_let,x
        beq @sep
        cmp #SP_HYP
        bne @let
        ldx sq_n
        beq @pv
        bne @ap
@let:   ldx sq_n
        bne @in
        pha                             ; a token starts
        mvw sq_ts, sq_q
        jsr sq_pbad
        sta sq_bad
        pla
        ldx #0
@in:    cmp #$40                        ; (a foreign letter : left alone)
        bne :+
        inc sq_bad
:       pha
        lda sq_q
        clc
        adc #1
        sta sq_e
        lda sq_q+1
        adc #0
        sta sq_e+1
        pla
@ap:    cpx #SP_MAX-1
        bcs @big
        sta sp_w,x
        inc sq_n
        bne @nx
@big:   inc sq_bad
        bne @nx

; A <> 0 : the character before the token (sq_pv) joins it to something : a letter, a hyphen, a digit, . / @ _
sq_pbad:
        ldx sq_pv
        lda sp_let,x
        bne @y
        cpx #'@'
        beq @y1
        cpx #'_'
        beq @y1
        cpx #'.'
        bcc @n
        cpx #'9'+1
        bcs @n
@y1:    lda #1
@y:     rts
@n:     lda #0
        rts

; the token ends before the character sq_c : looked up, marked
sq_flush:
        ldx sq_n
        bne @tr
        rts
@tr:    lda sp_w-1,x                    ; hyphens at its end do not belong to it
        cmp #SP_HYP
        bne @t1
        dex
        bne @tr
@t1:    stx sp_n
        lda sq_bad
        ora sq_eq
        bne @z
        lda sq_c
        cmp #'@'
        beq @z
        cmp #'_'
        beq @z
        cmp #'0'
        bcc @dt
        cmp #'9'+1
        bcc @z
@dt:    cmp #'.'                        ; "www.name" : no word
        bne @cu
        lda sq_q
        clc
        adc #1
        sta r0
        lda sq_q+1
        adc #0
        sta r0+1
        jsr tget
        tax
        lda sp_let,x
        bne @z
@cu:    lda ow_st                       ; Edit > Add word
        beq :+
        jsr ow_tok
        jmp @z
:       ldx #sq_ts-sq_v                 ; being typed : later
        jsr sq_incur
        bcc @lk
        ldx #3
:       lda sq_ts,x
        sta sq_sk0,x
        dex
        bpl :-
        stx sq_sk
@z:     lda #0
        sta sq_n
        sta sq_bad
        rts
@lk:    lda #1
        sta sp_1st
        jsr sp_tok
        bcc @z
        lda sp_w                        ; a capital inside a sentence : a name
        bpl @bad
        jsr sq_first
        bcc @z
@bad:   jsr sq_wave
        jmp @z

; C = 1 : the token starts a sentence, a paragraph or a cell
sq_first:
        mvw r0, sq_ts
@l:     lda r0
        ora r0+1
        beq @no                         ; (the window's start : not known)
        lda r0
        bne :+
        dec r0+1
:       dec r0
        jsr tget
        ldx #sq_stn-sq_st-1
:       cmp sq_st,x
        beq @y
        dex
        bpl :-
        cmp #'0'
        bcc @nd
        cmp #'9'+1
        bcc @no
@nd:    tax
        lda sp_let,x
        beq @l
        cmp #SP_HYP
        beq @l
@no:    clc
        rts
@y:     sec
        rts

; the wave under [sq_ts, sq_e) of line sq_L : rows 8 and 9, two pixels up, two down ; over a letter's tail only row 9
sq_wave:
        jsr cur_hide                    ; (shown by the main loop before sp_tick : a wave is drawn without it ; cur_geom below)
        mvw sq_cu, cursor               ; (the cursor's own geometry gives the x, in tables and beside images too)
        mvw cursor, sq_ts
        jsr cur_geom
        mvw sq_x, cur_cx
        mvw cursor, sq_e
        jsr cur_geom
        mvw cursor, sq_cu
        cpx sq_L
        beq :+
        rts
:       lda cur_cx                      ; the columns : x / 2 .. (end - 1) / 2
        sec
        sbc #1
        sta sq_t
        lda cur_cx+1
        sbc #0
        lsr a
        bne @no                         ; (fix47 : x >= 512 : off the screen, it wrapped round)
        lda sq_t
        ror a
        sta sq_c1
        lda sq_x+1
        lsr a
        lda sq_x
        ror a
        sta sq_c0
        lda sq_L
        jsr vis_rows
        bcs @no
        lda dl_rb
        cmp #LH-1
        bcs @yes
@no:    rts
@yes:
        lda sq_L
        jsr slot_row
        clc
        adc #LH-2
        sta g_y0
        tay
        iny
        iny
        sty g_y1
        jsr ptr_guard
        ldx theme
        lda sq_red,x
        sta sq_rd
        lda #0
        sta g_p
@c:     ldx sq_c0
        cpx #FIXC
        bcs @e
        cpx sq_c1
        beq :+
        bcs @e
:       lda COLHI,x
        sta g_p+1
        ldy g_y0
        txa
        lsr a
        bcs @up
        lda dl_rb                       ; row 9
        cmp #LH
        bcc @n
        iny
        lda sq_rd
        sta (g_p),y
        bcs @n
@up:    lda dl_ra                       ; row 8, the paper only
        cmp #LH-1
        bcs @n
        lda (g_p),y
        pha
        and #$0F
        cmp paper
        bne :+
        lda sq_rd
        and #$0F
:       sta sq_t
        pla
        lsr a
        lsr a
        lsr a
        lsr a
        cmp paper
        bne :+
        lda sq_rd
:       asl a
        asl a
        asl a
        asl a
        ora sq_t
        sta (g_p),y
@n:     inc sq_c0
        bne @c
@e:     jmp ptr_unguard
sq_st:  .byte 13, TB_CELL, ".!?:"         ; (a sentence starts after these)
sq_stn:
sq_red: .byte $22, $AA, $AA, $AA        ; (the themes' papers : white, black, blue, black)
sq_wb:  .byte $FF, $FF, $FF
sq_sk:  .byte 0
sq_v:
sq_ts:  .word 0
sq_e:   .word 0
sq_sk0: .word 0, 0
sq_L:   .byte 0
sq_q:   .word 0
sq_qe:  .word 0
sq_c:   .byte 0
sq_pv:  .byte 0
sq_n:   .byte 0
sq_eq:  .byte 0
sq_col: .byte 0
sq_k:   .byte 0
sq_bad: .byte 0
sq_cu:  .word 0
sq_x:   .word 0
sq_t:   .byte 0
sq_c0:  .byte 0
sq_c1:  .byte 0
sq_rd:  .byte 0
        .segment "CODE"
