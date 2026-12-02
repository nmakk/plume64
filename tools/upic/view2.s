        .segment "CODEB"
; ======================================================================================
; Document view 2 : drawing lines into the ring, visible rows, scrolling, cursor, positions.
; Line L lives in ring slot (L + lbase) mod NSLOT ; its row r at buffer row RING0 + slot*LH + r.
; The view shows document rows [vp, vp+RR).
; ======================================================================================
BORD0   = $E1                   ; left border bytes : white | blue, blue | black
BORD1   = $0E

; A = line -> v_t = A * 10
mul10:  sta v_t
        lda #0
        sta v_t+1
        asl v_t
        rol v_t+1                       ; *2
        lda v_t
        ldx v_t+1
        asl v_t
        rol v_t+1
        asl v_t
        rol v_t+1                       ; *8
        clc
        adc v_t
        sta v_t
        txa
        adc v_t+1
        sta v_t+1
        rts

; buffer row of line row 0 for line A -> A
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
        lda r0
        clc
        adc #<(RR-1)
        sta r0
        lda r0+1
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

; ---------------- one line ----------------
; dl_L, rows dl_ra .. dl_rb-1
draw_line:
        lda dl_L
        jsr slot_row
        sta g_b
        clc
        adc dl_ra
        sta dl_y0
        lda g_b
        clc
        adc dl_rb
        sta dl_y1
        lda dl_ra
        sta g_ra
        lda dl_rb
        sta g_rb
        lda #FIXC
        sta g_clip
        lda paper                       ; the paper and the left border
        asl
        asl
        asl
        asl
        ora paper
        sta dl_pb
        ldx #0
@pc:    lda COLHI,x
        sta g_p+1
        lda #0
        sta g_p
        lda dl_pb
        cpx #2
        bcs @pv
        lda #BORD0
        cpx #0
        beq @pv
        lda #BORD1
@pv:    ldy dl_y0
@pr:    sta (g_p),y
        iny
        cpy dl_y1
        bne @pr
        inx
        cpx #FIXC
        bne @pc
        lda dl_L
        cmp nlines
        bcc @txt
        rts
@txt:   jsr use_dfont
        ldx dl_L
        jsr line_geom
        ldx dl_L
        lda LSL,x
        sta dl_p
        lda LSH,x
        sta dl_p+1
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
        jsr sel_range                   ; dl_lo .. dl_hi (empty : lo = hi)
@loop:  lda dl_p
        cmp dl_e
        lda dl_p+1
        sbc dl_e+1
        bcc @more
        rts
@more:  lda dl_p
        sta r0
        lda dl_p+1
        sta r0+1
        jsr tget
        sta g_ch
        jsr mk_dec
        bcc @nm
        sta dl_st
        jmp @next
@nm:    lda g_ch
        cmp #13
        bne @ch
        jsr in_sel                      ; selected CR : 4 pixels
        bcc @cr
        lda #4
        sta dl_w
        lda selc
        jsr dl_bgfill
@cr:    rts
@ch:    cmp #32
        bcs *+5                       ; alignment code : nothing
        jmp @next
        ldx dl_st
        jsr cwidth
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
        jsr in_sel
        bcc @ns
        lda dl_w                        ; selected : selection background, normal ink
        clc
        adc dl_xe
        sta dl_w
        lda selc
        jsr dl_bgfill
        lda #$FF
        sta dl_rx+1
        lda dl_st
        jsr st_ink
        jmp @gl
@ns:    lda dl_st
        bpl @nr
        and #1                          ; RVS : only bold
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
@rv:    lda dl_rx+1                     ; RVS letter : the pending spaces and itself
        cmp #$FF
        beq @rv1
        lda dl_x
        pha
        lda dl_x+1
        pha
        lda dl_x
        sec
        sbc dl_rx
        sta dl_w2
        lda dl_rx
        sta dl_x
        lda dl_rx+1
        sta dl_x+1
        lda dl_w
        pha
        lda dl_w2
        sta dl_w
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
        jsr dl_bgfill
        lda paper
        jmp @gl
@nr:    lda #$FF                        ; plain : the pending RVS spaces are dropped
        sta dl_rx+1
        lda dl_st
        jsr st_ink
@gl:    jsr pen
        lda g_ch
        cmp #' '
        beq @adv
        lda dl_x
        sta g_x
        lda dl_x+1
        sta g_x+1
        jsr glyph
@adv:   lda dl_x
        clc
        adc dl_w
        sta dl_x
        bcc @a1
        inc dl_x+1
@a1:    lda g_ch                        ; justification extra after a space (when not added to dl_w)
        cmp #' '
        bne @next
        jsr in_sel
        bcs @next
        lda dl_x
        clc
        adc dl_xe
        sta dl_x
        bcc @next
        inc dl_x+1
@next:  incw dl_p
        jmp @loop

; background [dl_x, dl_x + dl_w) of the current rows, colour A (buffer rows dl_y0..dl_y1)
dl_bgfill:
        sta dl_bc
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
        sec
        rts
@n:     clc
        rts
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
        cmp #RR
        bcc @step
@jmp:   mvw vp, vt
        jsr set_r0
        jmp draw_view
@step:  ldx #1                          ; step grows with the distance (multiples avoid strobing)
        cmp #11
        bcc @s
        ldx #2
        cmp #31
        bcc @s
        ldx #5
        cmp #61
        bcc @s
        ldx #10
        cmp #121
        bcc @s
        ldx #20
@s:     stx v_u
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
        jmp set_r0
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
        jmp set_r0
ss_dn:  .byte 0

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
; x of the cursor in its line (26d cursor_x) -> cur_cx (screen x), cur_cw (block width), line X
cur_geom:
        mvw r0, cursor
        jsr line_of
        stx cg_l
        jsr line_geom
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
@nx:    incw r0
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
        lda ink
        eor paper
        jmp xorb
@x:     rts
cur_cl: .byte 0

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

cur_hide:
        lda cur_on
        beq @x
        jsr cur_xor
        lda #0
        sta cur_on
@x:     rts
; draw the cursor if its blink phase is on (position recomputed)
cur_show:
        lda cur_on
        bne @x
        lda cur_vis
        beq @x
        jsr cur_geom
        stx cur_cl
        jsr cur_xor
        lda #1
        sta cur_on
@x:     rts
; blink : every 20 frames
cur_blink:
        dec cur_bl
        bne @x
        lda #20
        sta cur_bl
        jsr cur_hide
        lda cur_vis
        eor #1
        sta cur_vis
@x:     rts
cur_wake:                               ; after a key : visible, full period
        lda #1
        sta cur_vis
        lda #30
        sta cur_bl
        rts

        .segment "OV_ED"
; ---------------- positions ----------------
; window offset at x (relative to TX0) on line X (26d pos_at) -> cursor candidate in r0
pos_at: stx pa_l
        stx gm_n
        jsr line_geom
        ldx pa_l
        lda LSTY,x
        sta pa_st
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda LSL+1,x
        sta r2
        lda LSH+1,x
        sta r2+1
        inx
        cpx nlines
        bcc @e
        mvw r2, doclen
@e:     mvw pa_px, ln_off
@l:     lda r0
        cmp r2
        lda r0+1
        sbc r2+1
        bcs @end
        jsr tget
        sta pa_c
        jsr mk_dec
        bcc @nm
        sta pa_st
        incw r0
        jmp @l
@nm:    lda pa_c
        cmp #13
        beq @end
        ldx pa_st
        jsr cwidth
        sta pa_w
        lsr                             ; px + w/2 >= x ?
        clc
        adc pa_px
        sta v_t
        lda pa_px+1
        adc #0
        sta v_t+1
        lda v_t
        cmp pa_x
        lda v_t+1
        sbc pa_x+1
        bcs @end
        lda pa_px
        clc
        adc pa_w
        sta pa_px
        bcc @a
        inc pa_px+1
@a:     lda pa_c
        cmp #' '
        bne @n
        jsr ln_add
        clc
        adc pa_px
        sta pa_px
        bcc @n
        inc pa_px+1
@n:     incw r0
        jmp @l
@end:   lda r0                          ; at the end of a wrapped line : before its last space
        cmp r2
        bne @c
        lda r0+1
        cmp r2+1
        bne @c
        lda r2                          ; end < doclen
        cmp doclen
        lda r2+1
        sbc doclen+1
        bcs @c
        ldx pa_l
        lda r0
        cmp LSL,x
        bne @p
        lda r0+1
        cmp LSH,x
        beq @c
@p:     decw r0
        jsr tget
        cmp #' '
        beq @c
        incw r0
@c:     jmp canonical
pa_l:   .byte 0
pa_st:  .byte 0
pa_c:   .byte 0
pa_w:   .byte 0
pa_px:  .word 0
pa_x:   .word 0

        .segment "CODED"
; canonical position (before the markers that follow a character ; after a paragraph's alignment code) : r0 -> r0
canonical:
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
