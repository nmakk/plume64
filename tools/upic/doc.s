; ======================================================================================
; Document in the REU (26d) : prefix [0, win_base) at REU position, window in TEXT, suffix ending at
; suf_end ; the journal (quick save, undo), the window slides. REU addresses are document addresses
; (lib24 reu_move adds the 4 Upic banks), so the classic PlumE (CMDMODE, REU_RB) sees the same layout.
; ======================================================================================
ROOM    = 200                   ; free room kept in the window
FILL    = MAXDOC-ROOM-100       ; fill after a slide
BKLIM   = MAXDOC-ROOM-8         ; slide_back : the fill limit with such a piece
BKCH    = 512                   ; slide_back : the piece of a too long paragraph
STEP    = 384                   ; minimum chunk that leaves the window
VISIBLE = NSLOT
FBUF    = NEWBUF                ; read buffer, 192 bytes (relayout's buffer : not used at the same time)
FBN     = 192

        .segment "V24"
win_base:     .res 3
suf_len:      .res 3
suf_end:      .res 3
agl:          .res 3
lines_before: .res 3
jr_len:       .res 3
jr_last:      .res 3
rl:           .res 3
jb:           .res 3
jr_base:      .res 3
r_base:       .res 3
l_base:       .res 3
d_base:       .res 3
c_base:       .res 3
c_cap:        .res 3
u_cap:        .res 3
ix_base:      .res 3
jr_lp:        .res 3
first_mark:   .res 3
sc_lo1:       .res 3
sc_hi:        .res 3
cliplen:      .res 3
dr_g:         .res 3            ; dread
dr_e:         .res 3
ps_p:         .res 3            ; para_start
ps_q:         .res 3
ps_lim:       .res 3
sa_p:         .res 3            ; style_at
sa_q:         .res 3
sa_lo:        .res 3
bk_s0:        .res 3            ; slide_back
rel_b:        .res 3            ; relocate
nm_b:         .res 3            ; note_marks
an_t:         .res 3
        .segment "BSS"
img_bank: .res 1                ; 26f-U : the image store's REU bank (classic offsets, as suf_end ; 0 : none, REU under 16 MB)
l_max:  .res 2
d_max:  .res 2
jr_n:   .res 2
redo_n: .res 2
jr_ld:  .res 2
jr_li:  .res 2
jr_lf:  .res 1
jr_ok:  .res 1
jr_off: .res 1
jr_blk: .res 1
sc_st:  .res 1
sc_ok:  .res 1
win_al: .res 1
win_al_ok: .res 1
lines_exact: .res 1
fill_lim: .res 2
clip_st: .res 1
clip_end: .res 1
clip_m0: .res 1
quiet:  .res 1
bpl_est: .res 2
dc_t:   .res 2
dc_l:   .res 1
dc_n:   .res 2
        .segment "OV_DOC"

; ---------------- REU size and the reserved areas (26d reu_probe_size_, with REU_RB) : at start, IRQ off ----------------
        .segment "OV_DOC"

; ---------------- reading the document ----------------
        .include "dread.inc"
; the first line start at or after bk_s0 when the paragraph is laid out from tl_p0 (the same next_line, run on
; pieces of the REU text copied to the end of the window buffer) : C = 1 and bk_s0 = that start (< win_base)
SCRN    = 160
SCR     = MAXDOC-SCRN
tl_walk:
        lda #0
        sta tl_f
        lda win_base                    ; (over 64 KB after the paragraph's start : no table)
        cmp tl_p0
        lda win_base+1
        sbc tl_p0+1
        lda win_base+2
        sbc tl_p0+2
        bne @far
        lda tl_n                        ; the table of this paragraph's line starts (para_l : 0 for another paragraph, or
        bne @look                       ; after an edit)
@bld:   inc tl_f
        jsr tl_build
@look:  lda bk_s0                       ; T - p0 (16 bits)
        sec
        sbc tl_p0
        sta r1
        lda bk_s0+1
        sbc tl_p0+1
        sta r1+1
        bcs @tp
        lda #0                          ; T before the paragraph (the piece longer than it) : its start, a true line start
        sta r1
        sta r1+1
@tp:    lda r1                          ; before the table's first one : another table
        cmp tl_lo
        lda r1+1
        sbc tl_hi
        bcc @reb
        lda win_base                    ; win_base - p0
        sec
        sbc tl_p0
        sta r3
        lda win_base+1
        sbc tl_p0+1
        sta r3+1
        ldx #0                          ; the first start >= T ; it must be < win_base (else the one before)
@f:     cpx tl_n
        bcs @last
        lda tl_lo,x
        cmp r1
        lda tl_hi,x
        sbc r1+1
        bcs @got
        inx
        bne @f
@last:
@reb:   lda tl_f                        ; (T not in the table's range : once more, up to this win_base)
        beq @bld
@far:   clc
        rts
@got:   lda tl_lo,x                     ; >= win_base : the one before
        cmp r3
        lda tl_hi,x
        sbc r3+1
        bcc @ok
        dex
        bmi @no
@ok:    txa                             ; 0 : the paragraph start itself, even when the piece ends before it (within its
        bne @set                        ; first line : a cut there gave other line breaks than the screen's) ; if the room
        lda r1                          ; is not enough, later, when the view is higher - only at the very top the cut
        cmp tl_lo
        beq @s0
        jsr view_top                    ; (div10 ends with lda)
        beq @no
@s0:    ldx #0
@set:   lda tl_p0
        clc
        adc tl_lo,x
        sta bk_s0
        lda tl_p0+1
        adc tl_hi,x
        sta bk_s0+1
        lda tl_p0+2
        adc #0
        sta bk_s0+2
        sec
        rts
@no:    clc
        rts

; the line starts of the paragraph at tl_p0 up to win_base (the last TLN/2 .. TLN) -> tl_lo / tl_hi (offsets), tl_n
TLN     = 128
tl_build:
        ldx #2
@c:     lda tl_p0,x
        sta tl_q,x
        sta a24,x
        dex
        bpl @c
        lda #0
        sta tl_n
        sta nl_band                     ; (26f-U : from the paragraph start, the lines beside an image narrower)
        jsr style_at
        sta tl_st
@l:     lda tl_q                        ; q - p0 -> the table
        sec
        sbc tl_p0
        ldx tl_n
        sta tl_lo,x
        lda tl_q+1
        sbc tl_p0+1
        sta tl_hi,x
        inc tl_n
        lda tl_n
        cmp #TLN
        bcc @nf
        ldx #0                          ; full : the older half goes (the last lines before win_base are wanted)
@sh:    lda tl_lo+TLN/2,x
        sta tl_lo,x
        lda tl_hi+TLN/2,x
        sta tl_hi,x
        inx
        cpx #TLN/2
        bne @sh
        stx tl_n
@nf:
        lda tl_q                        ; q >= win_base : done
        cmp win_base
        lda tl_q+1
        sbc win_base+1
        lda tl_q+2
        sbc win_base+2
        bcc *+5
        jmp @x
        ldx #2
@ca:    lda tl_q,x
        sta a24,x
        dex
        bpl @ca
        ldw r0, TEXT+SCR
        ldw r2, SCRN
        jsr dread
        mvw tl_dl, doclen
        ldw doclen, SCR+SCRN
        ldw nl_pos, SCR
        lda tl_st
        sta nl_st
        lda #0                          ; (26f-U : the line starts only : no empty lines under an image)
        sta nl_pad
        jsr next_line
        sec
        sbc #<SCR
        sta r0
        txa
        sbc #>SCR
        sta r0+1
        mvw doclen, tl_dl
        lda nl_st
        sta tl_st
        lda r0
        ora r0+1
        bne @ad
        lda #SCRN
        sta r0
@ad:    lda tl_q
        clc
        adc r0
        sta tl_q
        lda tl_q+1
        adc r0+1
        sta tl_q+1
        bcs *+5
        jmp @l
        inc tl_q+2
        jmp @l
@x:     rts
tl_f:   .byte 0
tl_q:   .res 3
; the text changed since the index looked : its checkpoints from the window start go (before the window moves)
ix_chk: lda ix_gen
        cmp ix_seen
        bne ixc_go
        rts
ixc_go: sta ix_seen
        ld24 win_base
        IXCUT
        rts
tl_inval:                               ; (after an edit outside the journal)
        lda #$FF
        sta tl_cp+2
        rts
tl_cp:  .byte $FF, $FF, $FF            ; the paragraph of the table
tl_n:   .byte 0
tl_cj:  .res 3
tl_cf:  .byte 0
tl_cg:  .byte 0
tl_e:   .res 3
tl_p0   = tl_cp
tl_lo:  .res TLN
tl_hi:  .res TLN
tl_st:  .byte 0
tl_dl:  .word 0

; win_al : the alignment code at the start of the paragraph the window starts inside (26d win_align_)
wa_calc:
        lda #0
        sta win_al
        lda win_base
        ora win_base+1
        ora win_base+2
        beq @x
        ld24 win_base
        jsr para_l
        cp24 win_base
        bcs @x                          ; the window starts the paragraph
        ldw r0, FBUF
        ldw r2, 1
        jsr dread
        lda FBUF
        jsr is_al
        bcc @x
        sta win_al
@x:     lda #1
        sta win_al_ok
        rts

; start of the paragraph containing a24 (26d para_start : back to a CR, at most 8 KB) -> a24
para_start:
        st24 ps_p
        st24 ps_q
        lda #0
        sta dc_l
        lda a24+2                       ; lim = p > 8192 ? p - 8192 : 0
        bne @lim
        lda a24+1
        cmp #$20
        bcc @z
        beq @z
@lim:   inc dc_l
        lda #0
        ldy #$20
        jsr sub24w
        jmp @sl
@z:     z24 a24
@sl:    st24 ps_lim
        jsr ps_scan
        bcs @x
        lda dc_l                        ; nothing found : lim ? p : 0
        beq @zero
        ld24 ps_p
        rts
@zero:  z24 a24
@x:     rts
; the same, back to 64 KB, remembered in tl_cp : no CR from there to tl_e while the text stays the same (a long paragraph is not
; looked through again at every slide) ; nothing in 64 KB : a place 63 KB back
para_l: st24 ps_p
        st24 ps_q
        ldx #2                          ; the same text (the journal's length, the changes) and font ?
@s:     lda jr_len,x
        cmp tl_cj,x
        bne @new
        lda tl_e,x
        sta ps_lim,x
        dex
        bpl @s
        lda ix_gen
        cmp tl_cg
        bne @new
        lda d_small
        cmp tl_cf
        bne @new
        lda ps_p
        cmp tl_cp
        lda ps_p+1
        sbc tl_cp+1
        lda ps_p+2
        sbc tl_cp+2
        bcc @new
        jsr ps_scan                     ; from tl_e on (nothing when before it)
        bcs @f
        ld24 ps_p
        cp24 ps_lim
        bcc @c
        jsr @e
@c:     ldx #2
@g:     lda tl_cp,x
        sta a24,x
        dex
        bpl @g
        rts
@new:   ld24 ps_p
        lda #0
        jsr pstart
        lda a24+2
        cmp #$FF
        bne @f
        ld24 ps_lim
        lda #0
        ldy #4
        jsr add24w
@f:     lda #0
        sta tl_n
        lda ix_gen
        sta tl_cg
        lda d_small
        sta tl_cf
        ldx #2
@p:     lda a24,x
        sta tl_cp,x
        lda jr_len,x
        sta tl_cj,x
        dex
        bpl @p
@e:     ldx #2
@q:     lda ps_p,x
        sta tl_e,x
        dex
        bpl @q
        rts
; start of the paragraph containing a24 back to 64 KB (A = 1 : all the way) -> a24, $FFFFFF if none (26d pstart)
pstart:
        sta ps_f
        st24 ps_q
        lda #0
        sta dc_l
        lda ps_f
        bne @z
        lda a24+2                       ; lim = g > 65536 ? g - 65536 : 0
        beq @z
        cmp #1
        bne @lim
        lda a24
        ora a24+1
        beq @z
@lim:   inc dc_l
        dec a24+2
        jmp @sl
@z:     z24 a24
@sl:    st24 ps_lim
        jsr ps_scan
        bcs @x
        lda dc_l
        beq @zero
        lda #$FF
        sta a24
        sta a24+1
        sta a24+2
        rts
@zero:  z24 a24
@x:     rts
ps_f:   .byte 0
; back from ps_q to ps_lim for a CR : C = 1, a24 = the place after it
ps_scan:
@l:     ld24 ps_q                       ; while q > lim
        cp24 ps_lim
        bcc @e
        beq @e
        sb24 ps_lim                     ; n = min(FBN, q - lim)
        lda #FBN
        sta r2
        lda #0
        sta r2+1
        jsr k_min
        ld24 ps_q
        lda r2
        ldy r2+1
        jsr sub24w                      ; q - n
        ldw r0, FBUF
        jsr dread
        ldy r2                          ; i = n .. 1 : fbuf[i-1] == CR -> q - n + i
@f:     dey
        lda FBUF,y
        cmp #13
        beq @hit
        cpy #0
        bne @f
        ld24 ps_q                       ; q -= n
        lda r2
        ldy r2+1
        jsr sub24w
        st24 ps_q
        jmp @l
@hit:   iny
        sty dc_t
        ld24 ps_q
        lda r2
        ldy r2+1
        jsr sub24w
        lda dc_t
        ldy #0
        jsr add24w
        sec
        rts
@e:     clc
        rts

; style in force at a24 (the last marker before it ; 26d style_at with its cache) -> A
style_at:
        st24 sa_p
        cp24 first_mark                 ; p <= first_mark : no marker before
        beq @z
        bcc @z
        lda sc_ok
        beq @scan
        cp24 sc_lo1                     ; cache : sc_lo1 <= p <= sc_hi
        bcc @scan
        cp24 sc_hi
        beq @hit
        bcs @scan
@hit:   st24 sc_hi
        lda sc_st
        rts
@z:     lda #0
        rts
@scan:  st24 sa_q                       ; q = p ; back in 256-byte pieces
        lda #0
        sta dc_l
        z24 a24
        st24 sa_lo
@l:     ld24 sa_q
        lda a24
        ora a24+1
        ora a24+2
        bne *+5
        jmp @done
        lda sc_ok                       ; reached the cached interval
        beq @rd
        cp24 sc_lo1
        bcc @rd
        cp24 sc_hi
        beq @c
        bcs @rd
@c:     lda sc_st
        sta dc_l
        ld24 sc_lo1
        st24 sa_lo
        jmp @done
@rd:    lda #FBN                        ; n = min(FBN, q)
        sta r2
        lda #0
        sta r2+1
        jsr k_min
        ld24 sa_q
        lda r2
        ldy r2+1
        jsr sub24w
        ldw r0, FBUF
        jsr dread
        ldy r2
@f:     dey
        lda FBUF,y
        jsr mk_dec
        bcs @mk
        cpy #0
        bne @f
        ld24 sa_q
        lda r2
        ldy r2+1
        jsr sub24w
        st24 sa_q
        jmp @l
@mk:    sta dc_l                        ; lo = q - n + i
        iny
        sty dc_t
        ld24 sa_q
        lda r2
        ldy r2+1
        jsr sub24w
        lda dc_t
        ldy #0
        jsr add24w
        st24 sa_lo
@done:  ld24 sa_lo
        st24 sc_lo1
        ld24 sa_p
        st24 sc_hi
        lda dc_l
        sta sc_st
        lda #1
        sta sc_ok
        lda dc_l
        rts

; first_mark must never pass the document's first marker : r2 bytes at r0 (document position a24)
note_marks:
        cp24 first_mark
        bcc @go
        rts
@go:    st24 nm_b
        mvw p0, r0
        mvw dc_n, r2
@l:     lda dc_n
        ora dc_n+1
        beq @x
        ldy #0
        lda (p0),y
        jsr mk_dec
        bcs @hit
        incw p0
        decw dc_n
        jmp @l
@hit:   lda p0                          ; first_mark = base + (p0 - r0)
        sec
        sbc r0
        pha
        lda p0+1
        sbc r0+1
        tay
        ld24 nm_b
        pla
        jsr add24w
        st24 first_mark
@x:     rts

; ---------------- the window slides (26d, overlay 11) ----------------
; text from line X leaves the window : back to the front of the suffix
cut_tail:
        stx ct_t
        lda LSL,x
        sta ct_c
        lda LSH,x
        sta ct_c+1
        lda LSTY,x
        sta ct_st
        lda doclen                      ; extra = doclen - c
        sec
        sbc ct_c
        sta r2
        lda doclen+1
        sbc ct_c+1
        sta r2+1
        ld24 suf_len
        lda r2
        ldy r2+1
        jsr add24w
        st24 suf_len
        ld24 suf_end
        sb24 suf_len
        lda ct_c
        clc
        adc #<TEXT
        sta r0
        lda ct_c+1
        adc #>TEXT
        sta r0+1
        lda #$90
        jsr reu_move
        mvw doclen, ct_c
        jsr anchor_fix
        ldx ct_t
        stx nlines
        lda ct_c                        ; text[c-1] == CR : an empty last line
        sec
        sbc #1
        sta r0
        lda ct_c+1
        sbc #0
        sta r0+1
        jsr tget
        cmp #13
        bne @n
        ldx nlines
        lda ct_st
        sta LSTY,x
        lda ct_c
        sta LSL,x
        lda ct_c+1
        sta LSH,x
        inc nlines
@n:     ldx nlines
        lda ct_c
        sta LSL,x
        lda ct_c+1
        sta LSH,x
        rts
ct_t:   .byte 0
ct_c:   .word 0
ct_st:  .byte 0

trim_lines:
        lda nlines
        cmp #MAXL
        bcc @x
        ldx nlines
        dex
        jmp cut_tail
@x:     rts

; fill the window from the suffix up to fill_lim
pull_tail:
        lda doclen
        cmp fill_lim
        lda doclen+1
        sbc fill_lim+1
        bcs @x
        lda suf_len
        ora suf_len+1
        ora suf_len+2
        beq @x
        lda fill_lim                    ; m = min(fill_lim - doclen, suf_len)
        sec
        sbc doclen
        sta r2
        lda fill_lim+1
        sbc doclen+1
        sta r2+1
        ld24 suf_len
        jsr k_min
        lda doclen
        clc
        adc #<TEXT
        sta r0
        lda doclen+1
        adc #>TEXT
        sta r0+1
        ld24 suf_end
        sb24 suf_len
        lda #$91
        jsr reu_move
        ld24 suf_len
        lda r2
        ldy r2+1
        jsr sub24w
        st24 suf_len
        lda doclen
        clc
        adc r2
        sta doclen
        lda doclen+1
        adc r2+1
        sta doclen+1
        jsr anchor_fix
        ldx nlines
        dex
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda LSTY,x
        jsr layout_from
        jmp trim_lines
@x:     rts

; the first L (X) lines leave the window at the top
drop_head:
        stx dh_l
        lda LSL,x
        sta dh_c
        lda LSH,x
        sta dh_c+1
        ld24 win_base                   ; note the markers, then to the REU at win_base
        ldw r0, TEXT
        mvw r2, dh_c
        jsr note_marks
        ldw r0, TEXT
        mvw r2, dh_c
        ld24 win_base
        lda #$90
        jsr reu_move
        ldw mm_d, TEXT                  ; text moves down
        lda dh_c
        clc
        adc #<TEXT
        sta mm_s
        lda dh_c+1
        adc #>TEXT
        sta mm_s+1
        lda doclen
        sec
        sbc dh_c
        sta mm_n
        sta doclen
        lda doclen+1
        sbc dh_c+1
        sta mm_n+1
        sta doclen+1
        jsr memmove
        ld24 win_base
        lda dh_c
        ldy dh_c+1
        jsr add24w
        st24 win_base
        lda #0
        sta win_al_ok
        ldx dh_l
        lda LSTY,x
        sta win_style
        ld24 lines_before
        lda dh_l
        ldy #0
        jsr add24w
        st24 lines_before
        ldy #0                          ; the tables move down by L (starts - c)
        ldx dh_l
@t:     lda LSTY,x
        sta LSTY,y
        lda LSL,x
        sec
        sbc dh_c
        sta LSL,y
        lda LSH,x
        sbc dh_c+1
        sta LSH,y
        cpx nlines
        beq @te
        inx
        iny
        bne @t
@te:    lda nlines
        sec
        sbc dh_l
        sta nlines
        lda cursor
        sec
        sbc dh_c
        sta cursor
        lda cursor+1
        sbc dh_c+1
        sta cursor+1
        jsr anchor_fix
        lda dh_l                        ; the view : the same ring rows, L lines higher
        jsr mul10
        lda vp
        sec
        sbc v_t
        sta vp
        lda vp+1
        sbc v_t+1
        sta vp+1
        lda vt
        sec
        sbc v_t
        sta vt
        lda vt+1
        sbc v_t+1
        sta vt+1
        lda dh_l
        jmp lb_add
dh_l:   .byte 0
dh_c:   .word 0

; top line of the view (from the target) -> A
view_top:
        mvw r0, vt
        jmp div10

; towards the end of the document : the top leaves, the suffix comes in
slide_fwd:
        jsr ix_chk
        lda nlines
        sec
        sbc #1
        sta sf_i
        jsr view_top                    ; lim = top > 3 ? top - 3 : 0
        sec
        sbc #3
        bcs @l0
        lda #0
@l0:    sta sf_lim
        ldx #1                          ; L : first line starting at or after STEP
@f:     cpx nlines
        bcs @fl
        lda LSH,x
        cmp #>STEP
        bcc @fn
        bne @fl
        lda LSL,x
        cmp #<STEP
        bcs @fl
@fn:    inx
        bne @f
@fl:    cpx sf_lim
        bcc @l1
        ldx sf_lim
@l1:    jsr img_back                    ; (26f-U : an image block is dropped whole or not at all)
        stx sf_l
        txa
        beq @nodrop
        jsr drop_head
        jmp @pull
@nodrop:
        ldw fill_lim, MAXDOC-ROOM
@pull:  jsr pull_tail
        ldw fill_lim, FILL
        lda sf_i                        ; draw from the old last line
        sec
        sbc sf_l
        bcs @d
        lda #0
@d:     tax
        ldy nlines
        jmp draw_lines
sf_i:   .byte 0
sf_lim: .byte 0
sf_l:   .byte 0

; towards the start : the paragraph before the window comes back, the bottom leaves if needed
slide_back:
        jsr ix_chk
        lda #0
        sta bk_lp
        ldw bk_lim, FILL+1              ; the cut limit (+1) : FILL, or BKLIM for a piece of a long paragraph
        lda win_base
        ora win_base+1
        ora win_base+2
        bne @go
        rts
@go:    ld24 win_base                   ; s0 = para_start(win_base - 1)
        lda #1
        ldy #0
        jsr sub24w
        jsr para_l                      ; (and tl_p0)
        st24 bk_s0
        ld24 win_base                   ; len = win_base - s0 (<= FILL)
        ldx #(bk_s0-V24)
        jsr sub24
        lda a24+2
        bne @long
        lda a24
        ora a24+1
        bne *+5
        jmp @x
        lda a24
        cmp #<(FILL+1)
        lda a24+1
        sbc #>(FILL+1)
        bcs *+5
        jmp @ok0
@long:  lda bk_lp                       ; a paragraph too long for the room : a piece that fits under the screen
        beq *+5
        jmp @x
        inc bk_lp
        ldw bk_lim, BKLIM+1
        jsr view_top                    ; room = FILL - lstart[top + VISIBLE + 2] (the cut stays below the screen)
        clc
        adc #VISIBLE+2
        tax
        cpx nlines
        bcc @rm
        ldx nlines
@rm:    lda #<(BKLIM-32)               ; (here the cut may leave the window fuller than FILL)
        sec
        sbc LSL,x
        sta bk_len
        lda #>(BKLIM-32)
        sbc LSH,x
        sta bk_len+1
        bcs *+5
        jmp @x
        lda bk_len+1                    ; piece = min(BKCH, room)
        cmp #>BKCH
        bcc @pc
        ldw bk_len, BKCH
@pc:    lda bk_len+1
        bne @p2
        lda bk_len
        cmp #32
        bcs *+5
        jmp @x
@p2:    lda win_base+2                  ; (win_base < piece : from 0)
        bne @p4
        lda win_base
        cmp bk_len
        lda win_base+1
        sbc bk_len+1
        bcs @p4
        z24 a24
        jmp @p3
@p4:    ld24 win_base
        lda bk_len
        ldy bk_len+1
        jsr sub24w
@p3:    st24 bk_s0
        lda a24
        ora a24+1
        ora a24+2
        beq @fz
        jsr tl_walk                     ; a true line start of the paragraph (no reflow when its start comes in)
        bcs @fz
        ld24 bk_s0
        ldw r0, FBUF
        ldw r2, 64
        jsr dread
        ldx #64                         ; (the space within the piece : min(64, len - 1), else the start went past
        lda bk_len+1                    ; the window's and the length below 0 - a wrapped fetch over all RAM)
        bne @sl
        ldx bk_len
        dex
@sl:    stx v_t
        ldy #0
@sp:    lda FBUF,y
        cmp #' '
        beq @fs
        iny
        cpy v_t
        beq @nf
        cpy #64
        bne @sp
@nf:
        ldy #$FF
@fs:    iny
        ld24 bk_s0
        tya
        ldy #0
        jsr add24w
        st24 bk_s0
@fz:    ld24 win_base
        ldx #(bk_s0-V24)
        jsr sub24
@ok0:   mvw bk_len, a24
        ldx #(bk_s0-V24)
        jsr l24
        jsr style_at
        sta bk_st
        lda doclen                      ; doclen + len > FILL : the bottom goes
        clc
        adc bk_len
        tax
        lda doclen+1
        adc bk_len+1
        cpx bk_lim
        sbc bk_lim+1
        bcc @room
        ldx nlines
@ct:    txa
        beq @ctd
        lda LSL,x                       ; lstart[T] + len > FILL ?
        clc
        adc bk_len
        tay
        lda LSH,x
        adc bk_len+1
        cpy bk_lim
        sbc bk_lim+1
        bcc @ctd
        dex
        jmp @ct
@ctd:   stx bk_t
        jsr view_top                    ; T < top + VISIBLE + 2 : not below the screen
        clc
        adc #VISIBLE+2
        cmp bk_t
        beq @ok
        bcc *+5
        jmp @long
@ok:    ldx bk_t
        jsr cut_tail
@room:  lda bk_len                      ; the window moves up by len
        clc
        adc #<TEXT
        sta mm_d
        lda bk_len+1
        adc #>TEXT
        sta mm_d+1
        ldw mm_s, TEXT
        mvw mm_n, doclen
        jsr memmove
        ldw r0, TEXT
        mvw r2, bk_len
        ldx #(bk_s0-V24)
        jsr l24
        lda #$91
        jsr reu_move
        st24 win_base
        lda doclen
        clc
        adc bk_len
        sta doclen
        lda doclen+1
        adc bk_len+1
        sta doclen+1
        lda #0
        sta win_al_ok
        lda bk_st
        sta win_style
        sta LSTY
        lda #0                          ; relayout : an insertion of len at 0
        sta rl_p
        sta rl_p+1
        sta rl_oe
        sta rl_oe+1
        mvw rl_ne, bk_len
        jsr relayout
        mvw r0, bk_len
        jsr line_of
        stx bk_np                       ; lines that came in
        ld24 lines_before
        lda bk_np
        ldy #0
        jsr sub24w
        bcs @lb
        z24 a24
@lb:    st24 lines_before
        lda bk_s0
        ora bk_s0+1
        ora bk_s0+2
        bne @nz
        z24 lines_before
        lda #1
        sta lines_exact
@nz:    lda cursor
        clc
        adc bk_len
        sta cursor
        lda cursor+1
        adc bk_len+1
        sta cursor+1
        jsr anchor_fix
        lda bk_np                       ; the view : same ring rows, nP lines lower
        jsr mul10
        lda vp
        clc
        adc v_t
        sta vp
        lda vp+1
        adc v_t+1
        sta vp+1
        lda vt
        clc
        adc v_t
        sta vt
        lda vt+1
        adc v_t+1
        sta vt+1
        lda bk_np
        jsr lb_sub
        lda TEXT                        ; (fix60 : the window starts inside a table row (a $BF line, its border not in) :
        cmp #$BF                        ;  the line before it too, nothing drawn - the row comes in whole, drawn once with
        bne :+                          ;  its own columns, not each line up again with equal ones)
        jmp slide_back
:       ldx bk_np                       ; (fix49 : and the table cells below the old first line, down to their border : drawn
@d1:    inx                             ; with no border in the window they had equal columns)
        jsr tb_isc
        beq @d1
        txa
        tay
        ldx bk_np
        beq @d0
        dex
@d0:    jsr draw_lines
        jmp trim_lines
@x:     rts
bk_len: .word 0
bk_st:  .byte 0
bk_t:   .byte 0
bk_lp:  .byte 0
bk_lim: .word 0
bk_np:  .byte 0
; lbase += A / -= A (mod NSLOT)
lb_add: jsr mod22
        clc
        adc lbase
        cmp #NSLOT
        bcc @s
        sbc #NSLOT
@s:     sta lbase
        rts
lb_sub: jsr mod22
        sta dc_t
        lda lbase
        sec
        sbc dc_t
        bcs @s
        adc #NSLOT
@s:     sta lbase
        rts
mod22:  cmp #NSLOT
        bcc @x
        sbc #NSLOT
        jmp mod22
@x:     rts

; the window starts again at a24 (a paragraph start) : everything else goes to the REU (26d relocate)
fm_dist: ld24 win_base                  ; a24 = |rel_b - win_base|
        cp24 rel_b
        bcs @p
        ld24 rel_b
        sb24 win_base
        rts
@p:     sb24 rel_b
        rts
fm_test: jsr fm_dist
fm_step: lda dm_fast                    ; the bar : done / still to do
        beq @r
        jsr fm_dist
        jmp fm_sa
@r:     rts
        .include "fmbar.inc"
relocate:
        st24 rel_b
        jsr ix_chk
        ocall OV_SPL, rl_est
        ld24 win_base                   ; the window to the prefix
        ldw r0, TEXT
        mvw r2, doclen
        lda #$90
        jsr reu_move
        lda doclen
        ldy doclen+1
        jsr add24w
        st24 win_base
        lda #0
        sta doclen
        sta doclen+1
        jsr fm_test                     ; far (over ~3 s the normal way) : the fast way with a progress screen
@fw:    ld24 win_base                   ; while win_base < B : suffix -> prefix
        cp24 rel_b
        bcs @bk
        ld24 rel_b
        sb24 win_base
        lda #<MAXDOC
        sta r2
        lda #>MAXDOC
        sta r2+1
        jsr k_min
        ldw r0, TEXT
        ld24 suf_end
        sb24 suf_len
        lda #$91
        jsr reu_move
        ld24 win_base
        lda #$90
        jsr reu_move
        lda r2
        ldy r2+1
        jsr add24w
        st24 win_base
        ld24 suf_len
        lda r2
        ldy r2+1
        jsr sub24w
        st24 suf_len
        jsr fm_step
        jmp @fw
@bk:    ld24 win_base                   ; while win_base > B : prefix -> suffix
        cp24 rel_b
        beq @dn
        bcc @dn
        sb24 rel_b
        lda #<MAXDOC
        sta r2
        lda #>MAXDOC
        sta r2+1
        jsr k_min
        ld24 win_base
        lda r2
        ldy r2+1
        jsr sub24w
        st24 win_base
        ldw r0, TEXT
        lda #$91
        jsr reu_move
        ld24 suf_len
        lda r2
        ldy r2+1
        jsr add24w
        st24 suf_len
        ld24 suf_end
        sb24 suf_len
        lda #$90
        jsr reu_move
        jsr fm_step
        jmp @bk
@dn:    lsr dm_fast                     ; (fix56 : 2 - files.s tb_doc's pass : the fast way goes on, no flash of the picture)
        lda #0
        sta win_al_ok
        ld24 rel_b
        jsr style_at
        sta win_style
        lda rel_b                         ; lines before : not known exactly
        ora rel_b+1
        ora rel_b+2
        bne @ne
        lda #1
        sta lines_exact
        z24 lines_before
        jmp @la
@ne:    lda #0
        sta lines_exact
        ld24 rel_b                      ; an estimate : B / bpl_est (26d)
        ocall OV_SPL, rl_lb
@la:    lda #1                          ; the line index : the exact number when it gets there
        sta ix_go
        jsr anchor_fix
        jsr layout_all
        jsr pull_tail
        lda #0                          ; the view starts again
        sta lbase
        rts

; after each key or click : the cursor away from the window's edges, ROOM free (26d maybe_slide) ; then the scroll limit
maybe_slide:
        jsr ms_core
        jmp set_vmax
ms_core:
        lda #<MAXDOC                    ; MAXDOC - doclen < ROOM
        sec
        sbc doclen
        tax
        lda #>MAXDOC
        sbc doclen+1
        cpx #<ROOM
        sbc #>ROOM
        bcs @n1
        jsr view_top
        cmp #12
        bcc @back
        jmp slide_fwd
@back:  jmp slide_back
@n1:    lda suf_len                     ; suffix and the screen's bottom near the window end
        ora suf_len+1
        ora suf_len+2
        beq @n2
        jsr view_top
        clc
        adc #VISIBLE+2
        bcs @fw
        cmp nlines
        bcc @n2
        beq @n2
@fw:    jmp slide_fwd
@n2:    lda win_base                    ; prefix and the screen's top near the window start
        ora win_base+1
        ora win_base+2
        beq @x
        jsr view_top
        cmp #3
        bcc @back
@x:     rts

; anchor (window part) from agl
anchor_fix:
        lda anchor
        and anchor+1
        cmp #$FF
        beq @x
        ld24 agl
        cp24 win_base
        bcs @a
        lda #0
        sta anchor
        sta anchor+1
        jmp @r
@a:     sb24 win_base
        lda a24+2
        bne @e
        lda a24
        cmp doclen
        lda a24+1
        sbc doclen+1
        bcs @e
        mvw anchor, a24
        jmp @r
@e:     mvw anchor, doclen
@r:
@x:     rts
        .segment "CODE"
