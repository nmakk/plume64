        .segment "CODEB"
; ======================================================================================
; Document view 2 : drawing lines into the ring, visible rows, scrolling, cursor, positions.
; Line L lives in ring slot (L + lbase) mod NSLOT ; its row r at buffer row RING0 + slot*LH + r.
; The view shows document rows [vp, vp+RR).
; ======================================================================================
BORD0   = $E1                   ; left border bytes : white | blue, blue | black
BORD1   = $0E



; buffer row of line row 0 for line A -> A

; visible rows of line A -> dl_ra / dl_rb (C = 1 : not visible)
vis_rows:
        jsr mul10                       ; v_t = L*10
        lda vp                          ; ra = max(0, vp - Ly)
        sec
        sbc v_t
        tax
        lda vp+1
        sbc v_t+1
        bcc @r0
        bne @no                         ; vp >= Ly + 256
        cpx #LH
        bcs @no
        stx dl_ra
        bcc @rb
@r0:    lda #0
        sta dl_ra
@rb:    lda vp                          ; rb = min(10, vp + RR - Ly)
        clc
        adc #<RR
        tax
        lda vp+1
        adc #>RR
        tay
        txa
        sec
        sbc v_t
        tax
        tya
        sbc v_t+1
        bcc @no                         ; below the view
        bne @r10
        cpx #LH
        bcs @r10
        stx dl_rb
        jmp @ck
@r10:   lda #LH
        sta dl_rb
@ck:    lda dl_ra
        cmp dl_rb
        bcs @no
        clc
        rts
@no:    sec
        rts

; draw line A where visible
draw_vis:
        sta dl_L
        jsr vis_rows
        bcs @x
        jmp draw_line
@x:     rts

; draw lines X .. Y (inclusive) where visible
draw_lines:
        stx dv_a
        sty dv_b
@l:     lda dv_a
        jsr draw_vis
        lda dv_a
        cmp dv_b
        bcs @x
        inc dv_a
        bne @l
@x:     rts
dv_a:   .byte 0
dv_b:   .byte 0

; the whole view : lines from vp/10 to (vp+RR-1)/10
draw_view:
        lda vp
        sta r0
        lda vp+1
        sta r0+1
        jsr div10
        sta dv_a
        lda vp                          ; (div10 leaves the quotient in r0 : from vp again)
        clc
        adc #<(RR-1)
        sta r0
        lda vp+1
        adc #>(RR-1)
        sta r0+1
        jsr div10
        tay
        ldx dv_a
        jmp draw_lines

; document rows [r3, r4) : the lines crossing them, only those rows
draw_yrange:
        lda r3
        sta r0
        lda r3+1
        sta r0+1
        jsr div10
        sta dl_L
@l:     lda dl_L
        jsr mul10                       ; Ly
        lda r3                          ; ra = max(0, y0 - Ly)
        sec
        sbc v_t
        tax
        lda r3+1
        sbc v_t+1
        bcs @a
        ldx #0
@a:     stx dl_ra
        lda r4                          ; rb = min(10, y1 - Ly)
        sec
        sbc v_t
        tax
        lda r4+1
        sbc v_t+1
        bcc @x
        bne @b10
        cpx #LH
        bcc @b
@b10:   ldx #LH
@b:     stx dl_rb
        cpx dl_ra
        beq @x
        bcc @x
        jsr draw_line
        lda dl_rb
        cmp #LH
        bne @x
        inc dl_L
        bne @l
@x:     rts

; r0 / 10 -> A (r0 < 2560)

; ---------------- one line ----------------
; dl_L, rows dl_ra .. dl_rb-1 ; the pointer only goes away when the line is under it
draw_line:
        lda dl_L
        jsr slot_row
        sta g_b
        clc
        adc dl_ra
        sta g_y0
        sta dl_y0
        lda g_b
        clc
        adc dl_rb
        sta g_y1
        sta dl_y1
        lda sp_on                       ; (spelling : to look at again from this line on)
        beq @so
        lda dl_L
        eor #$FF
        cmp sp_on
        bcc @so
        sta sp_on
@so:    jsr ptr_guard
        jsr draw_line0
        jsr img_hook                    ; (26f-U : the image rows)
        jmp ptr_unguard
draw_line0:
        lda dl_ra
        sta g_ra
        lda dl_rb
        sta g_rb
        lda #FIXC
        sta g_clip
        lda paper                       ; the left border (all rows) ; the paper : rows 0 and 9 now, the rest as the text goes
        asl
        asl
        asl
        asl
        ora paper
        sta dl_pb
        lda COLHI
        sta g_p+1
        lda #0
        sta g_p
        lda act                         ; left border : white | window colour, window colour | black
        asl
        asl
        asl
        asl
        ora #C_WHITE
        jsr @col
        lda COLHI+1
        sta g_p+1
        lda act
        jsr @col
        lda dl_ra                       ; row 0 in range ?
        bne @r9
        ldy g_b
        jsr @row
@r9:    lda dl_rb
        cmp #LH
        bne @rd
        lda g_b
        clc
        adc #LH-1
        tay
        jsr @row
@rd:    lda #<PX0
        sta dl_fx
        lda #>PX0
        sta dl_fx+1
        jmp @go
@col:   ldy dl_y0
@c1:    sta (g_p),y
        iny
        cpy dl_y1
        bne @c1
        rts
@row:   ldx #2                          ; one row, columns 2 .. FIXC-1
@rw:    lda COLHI,x
        sta g_p+1
        lda dl_pb
        sta (g_p),y
        inx
        cpx #FIXC
        bne @rw
        rts
@go:
        lda dl_L
        cmp nlines
        bcc @txt
        jmp dl_fillend
@txt:   jsr use_dfont
        ldx dl_L
        jsr line_geom
        ldx dl_L
        lda LSL,x
        sta dl_p
        clc
        adc #<TEXT
        sta dl_tp
        lda LSH,x
        sta dl_p+1
        adc #>TEXT
        sta dl_tp+1
        lda LSL+1,x
        sta dl_e
        lda LSH+1,x
        sta dl_e+1
        lda LSTY,x
        sta dl_st
        lda #<TX0
        clc
        adc ln_off
        sta dl_x
        lda #>TX0
        adc ln_off+1
        sta dl_x+1
        lda #$FF
        sta dl_rx+1
        sta dl_cst                      ; colour state not set yet
        jsr sel_rtm                     ; (fix76 : typing : the cursor)                   ; dl_lo .. dl_hi (empty : lo = hi)
        lda #0
        sta dl_hsel
        lda dl_lo
        cmp dl_hi
        bne @hs
        lda dl_lo+1
        cmp dl_hi+1
        beq @hs0
@hs:    inc dl_hsel                     ; 1 : a selection exists
@hs0:
@loop:  lda dl_p
        cmp dl_e
        lda dl_p+1
        sbc dl_e+1
        bcc @more
        ldx dl_L                        ; (fix76 : the last line : its end as a selected CR - typing : the cursor at the end)
        inx
        cpx nlines
        bne @fe
        jmp dl_cr
@fe:    jmp dl_fillend
@more:  ldy #0
        lda (dl_tp),y
        sta g_ch
        cmp #$20                        ; quick marker test : $20..$BD are characters
        bcc @lo
        cmp #TB_BORD
        bcc @ch
        cmp #$C0
        bcs @mk
        jsr tbl_ch                      ; (26f-U : $BE / $BF : a table line)
        jmp @next
@mk:    jsr mk_dec
        sta dl_st
        jmp @next
@lo:    jsr mk_dec
        bcs @mk2
        lda g_ch
        cmp #13
        beq *+5                       ; alignment code : nothing
        jmp @next
        jmp dl_cr                       ; (fix76 : in CODEF, the room here)
@mk2:   sta dl_st
        jmp @next
@ch:    sec                             ; width (+1 bold)
        sbc #32
        tay
        lda dl_st
        and #1
        clc
        adc FWID,y
        sta dl_w
        lda #0
        sta dl_xe
        lda g_ch
        cmp #' '
        bne @nsp
        jsr ln_add
        sta dl_xe
@nsp:   lda dl_st
        and #7
        sta g_st
        lda #$FF                        ; background : none / selection / RVS
        sta dl_bgc
        lda #0
        sta dl_isel
        lda dl_hsel
        beq @ns
        jsr in_sel
        bcc @ns
        lda dl_w                        ; selected : selection background, normal ink
        clc
        adc dl_xe
        sta dl_w
        lda #$FF
        sta dl_rx+1
        lda selc
        sta dl_bgc
        inc dl_isel
        lda dl_st
        jsr st_ink
        jmp @gl
@ns:    lda dl_st
        bpl @nr
        and #1                          ; RVS : only bold ; ink background, paper letters
        sta g_st
        lda g_ch
        cmp #' '
        bne @rv
        lda dl_rx+1                     ; RVS space : pending until a letter follows
        cmp #$FF
        beq *+5
        jmp @adv
        lda dl_x
        sta dl_rx
        lda dl_x+1
        sta dl_rx+1
        jmp @adv
@rv:    lda dl_rx+1                     ; the pending spaces
        cmp #$FF
        beq @rv1
        lda dl_x
        pha
        lda dl_x+1
        pha
        lda dl_w
        pha
        lda dl_x
        sec
        sbc dl_rx
        sta dl_w
        lda dl_rx
        sta dl_x
        lda dl_rx+1
        sta dl_x+1
        lda dl_st
        jsr st_ink
        jsr dl_bgfill
        pla
        sta dl_w
        pla
        sta dl_x+1
        pla
        sta dl_x
        lda #$FF
        sta dl_rx+1
@rv1:   lda dl_st
        jsr st_ink
        sta dl_bgc
        lda paper
        jmp @gl
@nr:    lda #$FF                        ; plain : the pending RVS spaces are dropped
        sta dl_rx+1
        lda dl_st
        jsr st_ink
@gl:    sta dl_fg
        lda g_ch
        cmp #' '
        bne @g1
        lda dl_bgc                      ; a space with a background (selection) : the fill
        bmi @g1
        jsr dl_bgfill
        jmp @adv
@g1:    jsr tb_clip                     ; (26f-U : a letter past a table cell's edge : not drawn)
        bcs @adv
        lda dl_x
        sta g_x
        lda dl_x+1
        sta g_x+1
        jsr dl_fillto                   ; paper up to here
        lda g_st                        ; plain letters : the fast path (full bytes, fg on bg) ; near the right edge : the clipped one
        bne @slow
        lda dl_x+1
        beq @fok
        lda dl_x
        cmp #<(2*(FIXC-5))
        bcs @slow
@fok:
        lda dl_bgc
        bmi @fp                         ; a background (selection, RVS) : the whole line height first
        jsr dl_bgfill
        ldx dl_bgc
        bpl @fb
@fp:    ldx paper
@fb:    lda dl_fg
        jsr pen2
        jsr glyph_fast
        jmp @fx
@slow:  lda dl_bgc                      ; styled : background (paper or its own), then the glyph OR-drawn
        bpl @s0
        lda paper
@s0:    jsr dl_bgfill
        lda dl_fg
        jsr pen
        jsr glyph
@fx:    lda dl_x                        ; filled up to the end of the letter
        clc
        adc dl_w
        sta dl_fx
        lda dl_x+1
        adc #0
        sta dl_fx+1
@adv:   lda dl_x
        clc
        adc dl_w
        sta dl_x
        bcc @a1
        inc dl_x+1
@a1:    lda g_ch                        ; justification extra after a space (when not added to dl_w)
        cmp #' '
        bne @next
        lda dl_isel
        bne @next
        lda dl_x
        clc
        adc dl_xe
        sta dl_x
        bcc @next
        inc dl_x+1
@next:  lda g_ch                        ; (26f-U : over an image code's bytes)
        jsr tk_dl
        inc dl_p
        bne @n1
        inc dl_p+1
@n1:    inc dl_tp
        bne @n2
        inc dl_tp+1
@n2:    jmp @loop
; paper from dl_fx up to dl_x (the gaps : spaces, justification), rows dl_y0..dl_y1
dl_fillto:
        lda dl_fx
        cmp dl_x
        lda dl_fx+1
        sbc dl_x+1
        bcs @x
        lda dl_fx
        sta g_x0
        lda dl_fx+1
        sta g_x0+1
        lda dl_x
        sta g_x1
        lda dl_x+1
        sta g_x1+1
        lda dl_y0
        sta g_y0
        lda dl_y1
        sta g_y1
        lda paper
        jsr fillb
        lda dl_x
        sta dl_fx
        lda dl_x+1
        sta dl_fx+1
@x:     rts
; paper to the end of the text area
dl_fillend:
        lda #<PX1
        sta dl_x
        lda #>PX1
        sta dl_x+1
        jmp dl_fillto
dl_fx:  .word 0
dl_hsel: .byte 0
dl_isel: .byte 0
dl_bgc: .byte 0
dl_cst: .byte 0

; background [dl_x, dl_x + dl_w) of the current rows, colour A (buffer rows dl_y0..dl_y1)
dl_bgfill:
        sta dl_bc
        jsr dl_fillto
        lda dl_x
        clc
        adc dl_w
        sta dl_fx
        lda dl_x+1
        adc #0
        sta dl_fx+1
        lda dl_x
        sta g_x0
        clc
        adc dl_w
        sta g_x1
        lda dl_x+1
        sta g_x0+1
        adc #0
        sta g_x1+1
        lda dl_y0
        sta g_y0
        lda dl_y1
        sta g_y1
        lda dl_bc
        jmp fillb

; selection bounds -> dl_lo, dl_hi (lo == hi : none)
sel_range:
        lda anchor+1
        and anchor
        cmp #$FF
        bne @s
        lda #0
        sta dl_lo
        sta dl_lo+1
        sta dl_hi
        sta dl_hi+1
        rts
@s:     lda anchor
        cmp cursor
        lda anchor+1
        sbc cursor+1
        bcc @a
        mvw dl_lo, cursor
        mvw dl_hi, anchor
        rts
@a:     mvw dl_lo, anchor
        mvw dl_hi, cursor
        rts
; C = 1 if dl_lo <= dl_p < dl_hi
in_sel: lda dl_p
        cmp dl_lo
        lda dl_p+1
        sbc dl_lo+1
        bcc @n
        lda dl_p
        cmp dl_hi
        lda dl_p+1
        sbc dl_hi+1
        bcs @n
        jmp tb_insel                    ; (26f-U : a selection in a table cell : only that column)
@n:     clc
        rts
tm_hv:  .word 0                         ; (fix76) typing's cursor : after its letter (sel_rtm)
dl_y0:  .byte 0
dl_y1:  .byte 0
dl_pb:  .byte 0
dl_xe:  .byte 0
dl_w2:  .byte 0
dl_bc:  .byte 0

; rectangle with buffer rows (scrolling columns) : g_x0, g_x1, g_y0..g_y1-1 buffer rows, A = colour
fillb:  and #15
        sta g_t
        asl
        asl
        asl
        asl
        ora g_t
        sta g_cc
        lda g_x0+1
        lsr
        lda g_x0
        ror
        sta g_c0
        lda g_x1
        sec
        sbc #1
        sta g_t
        lda g_x1+1
        sbc #0
        lsr
        lda g_t
        ror
        sta g_c1
        cmp #FIXC
        bcc @c1
        lda #FIXC-1
        sta g_c1
@c1:    lda g_c0
        sta g_c
@col:   lda g_c
        cmp g_c1
        beq @in
        bcs @x
@in:    lda #0
        sta g_km
        lda g_c
        cmp g_c0
        bne @nl
        lda g_x0
        and #1
        beq @nl
        lda #$0F
        sta g_km
@nl:    lda g_c
        cmp g_c1
        bne @nr
        lda g_x1
        and #1
        beq @nr
        lda g_km
        ora #$F0
        sta g_km
@nr:    lda g_km
        eor #$FF
        and g_cc
        sta g_cv
        ldx g_c
        lda COLHI,x
        sta g_p+1
        lda #0
        sta g_p
        ldy g_y0
@r:     lda (g_p),y
        and g_km
        ora g_cv
        sta (g_p),y
        iny
        cpy g_y1
        bne @r
        inc g_c
        bne @col
@x:     rts

; ---------------- view position ----------------
; vmax = max(0, nlines*10 - RR) ; clamp vt
set_vmax:
        lda nlines
        jsr mul10
        lda v_t
        sec
        sbc #<RR
        sta vmax
        lda v_t+1
        sbc #>RR
        sta vmax+1
        bcs clamp_vt
        lda #0
        sta vmax
        sta vmax+1
clamp_vt:
        lda vt+1
        bmi @z
        cmp vmax+1
        bcc @x
        bne @m
        lda vt
        cmp vmax
        bcc @x
@m:     mvw vt, vmax
@x:     rts
@z:     lda #0
        sta vt
        sta vt+1
        rts

; zr_s16 from vp (r0 = (vp + lbase*10) mod RR), and the ROWMAP
set_r0: lda lbase
        jsr mul10
        lda vp
        clc
        adc v_t
        sta r0
        lda vp+1
        adc v_t+1
        sta r0+1
@m:     lda r0+1                        ; mod 220
        bne @s
        lda r0
        cmp #RR
        bcc @d
@s:     lda r0
        sec
        sbc #RR
        sta r0
        bcs @m
        dec r0+1
        jmp @m
@d:     clc
        adc #RING0
        sta zr_s16
        jmp mk_rowmap

; one scroll step towards vt (in the free time : drawing and the new start before the next picture)
scroll_step:
        lda vt
        cmp vp
        bne @go
        lda vt+1
        cmp vp+1
        bne @go
        lda #1                          ; at rest : the next glide starts slowly
        sta ss_v
        rts
@go:    lda vt                          ; d = |vt - vp|
        sec
        sbc vp
        sta v_u
        lda vt+1
        sbc vp+1
        sta v_u+1
        lda #0
        sta ss_dn
        lda v_u+1
        bmi @neg
        inc ss_dn
        jmp @abs
@neg:   lda #0
        sec
        sbc v_u
        sta v_u
        lda #0
        sbc v_u+1
        sta v_u+1
@abs:   lda v_u+1                       ; far : jump (redraw the view)
        bne @jmp
        lda v_u
:       cmp #RR                         ; (Soft scroll off, ? menu : 17 here, ss_rr - every move of a page, the knob, the wheel jumps)
        bcc @step
@jmp:   mvw vp, vt
        jsr r0_ptr
        jmp draw_view
@step:  sta ss_d                        ; following the cursor / an arrow (d <= 16) : SS_MIN rows every frame, even ;
        cmp #17                         ; further (knob, page, wheel) : the eased glide of before (26e-U b7cda36)
        bcs @far
:       lda #SS_MIN                     ; (SS_MIN = 1 <= d ; Soft scroll off : lda ss_d, all of it at once - ss_mn)
        bne @s
@far:   clc                             ; the wanted step (d + 3) / 4, at most 12 ; the speed follows it by 1 a frame
        adc #3
        lsr
        lsr
        cmp #13
        bcc @t
        lda #12
@t:     ldx ss_dn
        cpx ss_ld
        beq @sm
        stx ss_ld
        ldx #1
        stx ss_v
@sm:    sec
        sbc ss_v
        bcc @lo
        cmp #2
        bcc @k
        inc ss_v
        bne @k
@lo:    cmp #$FF
        beq @k
        dec ss_v
        bne @k
        inc ss_v
@k:     lda ss_v
        cmp ss_d
        bcc @s
        lda ss_d
@s:     sta v_u
        lda ss_dn
        beq @up
        lda vp                          ; down : rows [vp+RR, vp+step+RR)
        clc
        adc #<RR
        sta r3
        lda vp+1
        adc #>RR
        sta r3+1
        lda vp
        clc
        adc v_u
        sta vp
        bcc @d1
        inc vp+1
@d1:    lda vp
        clc
        adc #<RR
        sta r4
        lda vp+1
        adc #>RR
        sta r4+1
        jsr draw_yrange
        jmp r0_ptr
@up:    lda vp                          ; up : rows [vp-step, vp)
        sta r4
        lda vp+1
        sta r4+1
        lda vp
        sec
        sbc v_u
        sta vp
        sta r3
        lda vp+1
        sbc #0
        sta vp+1
        sta r3+1
        jsr draw_yrange
        jmp r0_ptr
SS_MIN  = 1                     ; rows a frame when following the cursor
ss_rr = :-- + 1
ss_mn = :-
ss_dn:  .byte 0
ss_ld:  .byte 0
ss_v:   .byte 1

; keep the cursor line in view (target)
follow: mvw r0, cursor
        jsr line_of
        txa
        jsr mul10                       ; Ly
        lda v_t                         ; above : vt = Ly
        cmp vt
        lda v_t+1
        sbc vt+1
        bcs @b
        mvw vt, v_t
        jmp clamp_vt
@b:     lda v_t                         ; below : Ly + 10 > vt + RR -> vt = Ly + 10 - RR
        clc
        adc #LH
        sta v_t
        bcc @c
        inc v_t+1
@c:     lda vt
        clc
        adc #<RR
        sta v_u
        lda vt+1
        adc #>RR
        sta v_u+1
        lda v_u
        cmp v_t
        lda v_u+1
        sbc v_t+1
        bcs @x
        lda v_t
        sec
        sbc #<RR
        sta vt
        lda v_t+1
        sbc #>RR
        sta vt+1
        jmp clamp_vt
@x:     rts

; ---------------- cursor ----------------
tk_vp:  .word 0                         ; (ms.s tick's : the room in CODED)
cur_hide:                               ; (back from tbl.s)
        lda cur_on
        beq @x
        jsr cur_xor
        lda #0
        sta cur_on
@x:     rts

; x of the cursor in its line (26d cursor_x) -> cur_cx (screen x), cur_cw (block width), line X
cur_geom:
        mvw r0, cursor
        jsr line_of
        stx cg_l
        jsr tb_isc                      ; (26f-U : in a table's cells : OV_TBL)
        bne :+
        jmp tbh_cur
:       jsr line_geom
        ldx cg_l
        lda LSTY,x
        sta cg_st
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda #<TX0
        clc
        adc ln_off
        sta cur_cx
        lda #>TX0
        adc ln_off+1
        sta cur_cx+1
@l:     lda r0
        cmp cursor
        lda r0+1
        sbc cursor+1
        bcs @w
        jsr tget
        sta cg_c
        jsr mk_dec
        bcc @nm
        sta cg_st
        jmp @nx
@nm:    lda cg_c
        ldx cg_st
        jsr cwidth
        clc
        adc cur_cx
        sta cur_cx
        bcc @n1
        inc cur_cx+1
@n1:    lda cg_c
        cmp #' '
        bne @nx
        jsr ln_add
        clc
        adc cur_cx
        sta cur_cx
        bcc @nx
        inc cur_cx+1
@nx:    lda cg_c
        jsr tk_r0
        incw r0
        jmp @l
@w:     lda #5                          ; block width : the next character (markers skipped), else 5
        sta cur_cw
@w2:    lda r0
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @x
        jsr tget
        sta cg_c
        jsr mk_dec
        bcc @wc
        sta cg_st
        incw r0
        jmp @w2
@wc:    lda cg_c
        cmp #32
        bcc @x
        ldx cg_st
        jsr cwidth
        sta cur_cw
@x:     ldx cg_l
        rts
cg_l:   .byte 0
cg_st:  .byte 0
cg_c:   .byte 0

; XOR the cursor block (ink <-> paper), rows 1..9 of its line where visible
cur_xor:
        lda cur_cl
        jsr vis_rows
        bcs @x
        lda dl_ra
        bne @a
        lda #1
        sta dl_ra
@a:     lda cur_cl
        jsr slot_row
        sta g_t
        clc
        adc dl_ra
        sta g_y0
        lda g_t
        clc
        adc dl_rb
        sta g_y1
        lda g_y0
        cmp g_y1
        bcs @x
        lda cur_cx
        sta g_x0
        clc
        adc cur_cw
        sta g_x1
        lda cur_cx+1
        sta g_x0+1
        adc #0
        sta g_x1+1
        jsr ptr_guard
        lda ink
        eor paper
        jsr xorb
        jmp ptr_unguard
@x:     rts
cur_cl: .byte 0

        .segment "CODEL"
; XOR rectangle, buffer rows : g_x0, g_x1, g_y0..g_y1-1, A = nibble value
xorb:   and #15
        sta g_t
        asl
        asl
        asl
        asl
        ora g_t
        sta g_cc
        lda g_x0+1
        lsr
        lda g_x0
        ror
        sta g_c0
        lda g_x1
        sec
        sbc #1
        sta g_t
        lda g_x1+1
        sbc #0
        lsr
        lda g_t
        ror
        sta g_c1
        cmp #FIXC
        bcc @c1
        lda #FIXC-1
        sta g_c1
@c1:    lda g_c0
        sta g_c
@col:   lda g_c
        cmp g_c1
        beq @in
        bcs @x
@in:    lda g_cc
        sta g_cv
        lda g_c
        cmp g_c0
        bne @nl
        lda g_x0
        and #1
        beq @nl
        lda g_cv
        and #$F0
        sta g_cv
@nl:    lda g_c
        cmp g_c1
        bne @nr
        lda g_x1
        and #1
        beq @nr
        lda g_cv
        and #$0F
        sta g_cv
@nr:    ldx g_c
        lda COLHI,x
        sta g_p+1
        lda #0
        sta g_p
        ldy g_y0
@r:     lda (g_p),y
        eor g_cv
        sta (g_p),y
        iny
        cpy g_y1
        bne @r
        inc g_c
        bne @col
@x:     rts

        .segment "CODEB"
; draw the cursor if its blink phase is on (position recomputed)
        .segment "CODEV"
has_selection:                          ; C = 1 if a non-empty selection
        lda anchor
        and anchor+1
        cmp #$FF
        beq @n
        lda anchor
        cmp cursor
        bne @y
        lda anchor+1
        cmp cursor+1
        bne @y
@n:     clc
        rts
@y:     sec
        rts

; blink : every 20 frames
cur_blink:                              ; by the frames (zr_frm), not the loop's passes : a pass may take two frames, or two
        lda zr_frm                      ; passes one (gl_rdy) ; 16 frames visible, 16 not, from cur_wake on (C : +- 1 frame)
        sbc cur_bl
        and #16
        eor #16                         ; (16 : visible)
        cmp cur_vis
        beq @x
        sta cur_vis
        jsr cur_hide
@x:     rts
cur_wake:                               ; after a key : visible, a whole phase
        lda #16
        sta cur_vis
        lda zr_frm
        sta cur_bl
        rts

        .segment "CODEB"
        .segment "OV_ED"
; ---------------- positions ----------------
        .include "posat.inc"
        .segment "CODED"
; canonical position (before the markers that follow a character ; after a paragraph's alignment code) : r0 -> r0
canonical:
        jsr tbh_can                     ; (26f-U : a table line : C = 1, done)
        bcs @x
@b:     lda r0
        ora r0+1
        beq @al
        decw r0
        jsr tget
        jsr mk_dec
        bcs @b
        incw r0
@al:    lda r0                          ; p < doclen && is_al(text[p]) && (p == 0 || text[p-1] == CR) : p + 1
        cmp doclen
        lda r0+1
        sbc doclen+1
        bcs @x
        jsr tget
        jsr is_al
        bcc @x
        lda r0
        ora r0+1
        beq @inc
        decw r0
        jsr tget
        php
        incw r0
        plp
        cmp #13
        bne @x
@inc:   incw r0
@x:     rts

        .segment "CODE"

        .segment "CODE"
div10:  lda #0
        sta v_u
        ldx #16
@l:     asl r0
        rol r0+1
        rol v_u
        lda v_u
        cmp #10
        bcc @n
        sbc #10
        sta v_u
        inc r0
@n:     dex
        bne @l
        lda r0
        rts
        .segment "FRAG1"
slot_row:
        clc
        adc lbase
@m:     cmp #NSLOT
        bcc @ok
        sbc #NSLOT
        bcs @m
@ok:    sta v_u
        asl
        asl
        adc v_u                         ; *5
        asl                             ; *10
        adc #RING0
        rts
        .segment "CODE"
