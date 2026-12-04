; ======================================================================================
; The exact line number (26d ix_tick_ / ix_adv) : while the program is idle, the whole document is laid out line by
; line in the background and a checkpoint (place, lines so far, style) is kept every 2 KB in the REU. After a jump the
; lines before the window come from the nearest checkpoint ; when the index reaches the end, the total is shown.
; ======================================================================================
        .segment "OV_IX"
.scope ixr                              ; (a copy of the document reader)
        .include "dread.inc"
.endscope
IXP     = 320                           ; a piece of the document
IXM     = 160                           ; kept back at its end (the lines must be whole in it)
IXBUF   = $CE00                         ; the piece (above the overlay's code, not part of its image)
IXREL   = (IXBUF - TEXT) & $FFFF        ; next_line works on TEXT + offset : the piece as an offset
; the V24 temporaries of the clipboard / undo overlays (never at the same time)
XPOS    = cl_lo                         ; the running place
XLINE   = cl_hi                         ;            lines
XN      = cl_g                          ; the document length
XLIM    = ugp                           ; the limit of a step
XBASE   = ura                           ; ix_base
XG      = ug                            ; a place inside the piece

ix_tick:
        lda u_cap+2                     ; only with a 256 KB or bigger journal (>= 2 MB REU), as 26d
        cmp #4
        bcc @off
        lda suf_end+2
        cmp #$20
        bcs @on
@off:   lda #0
        sta ix_go
        rts
@on:    ld24 c_base                     ; ix_base = c_base + c_cap ; ix_max = (reserve end - ix_base) / 8
        ad24 c_cap
        st24 XBASE
        ld24 suf_end                    ; reserve end : suf_end + $640000 (2 MB journal), else + $F0000 + rsv
        lda u_cap+2
        cmp #$20
        bne @r1
        lda a24+2
        clc
        adc #$64
        sta a24+2
        jmp @r2
@r1:    lda a24+2
        clc
        adc #$0F
        sta a24+2
        ad24 c_cap
        sb24 u_cap
@r2:    sb24 XBASE
        ldx #3
@m8:    lsr a24+2
        ror a24+1
        ror a24
        dex
        bne @m8
        mvw ix_mx, a24
        lda ix_gen                      ; changes in the window since the last look : the checkpoints after its start go
        cmp ix_seen
        beq ixt_ng
        sta ix_seen
        ld24 win_base
        IXCUT
ixt_ng:    lda ix_rs                       ; start again (after a change)
        beq @nr
        lda #0
        sta ix_rs
        sta ix_st
        sta cu_on
@nr:    ld24 win_base                   ; N = the document length
        lda doclen
        ldy doclen+1
        jsr add24w
        ad24 suf_len
        st24 XN
; ---- the lines before the window, if the index reaches it
        lda lines_exact
        bne @bj
        ld24 win_base                   ; k = win_base >> 11
        jsr ix_k11
        lda ix_k
        cmp ix_n
        lda ix_k+1
        sbc ix_n+1
        bcc @cu
@bj:    jmp @bld
@cu:    lda cu_on                       ; (a new target : from the checkpoint)
        beq @cs
        ldx #2
@cw:    lda win_base,x
        cmp cu_wb,x
        bne @cs
        dex
        bpl @cw
        jmp @cg
@cs:    ldx #2
@cc:    lda win_base,x
        sta cu_wb,x
        lda #0
        sta cu_pos,x
        sta cu_line,x
        dex
        bpl @cc
        sta cu_st
        inc cu_on
        lda ix_k
        ora ix_k+1
        beq @cg
        jsr ix_get                      ; checkpoint k (k - 1 if it lies after the window start)
        ld24 XPOS
        cp24 win_base
        beq @c1
        bcc @c1
        lda ix_k
        bne *+5
        dec ix_k+1
        dec ix_k
        jsr ix_get
@c1:    jsr cu_save
@cg:    jsr cu_load                     ; one piece towards the window start
        ld24 XPOS
        cp24 win_base
        bcs @cd
        ld24 win_base
        st24 XLIM
        lda #0
        sta xa_rec
        jsr ix_adv
        jmp cu_save
@cd:    lda #0
        sta cu_on
        ld24 XPOS
        cp24 win_base
        bne @cx
        ld24 XLINE                      ; exact
        st24 lines_before
        lda #1
        sta lines_exact
        uidirty UI_STAT
        rts
@cx:    lda #0                          ; (the window starts inside a line : not again, as 26d)
        sta ix_go
        rts
; ---- the index on towards the end
@bld:   lda ix_st
        bne @go
        z24 XPOS
        z24 XLINE
        lda #0
        sta xa_st
        lda ix_n
        ora ix_n+1
        beq @s0
        lda ix_n
        sec
        sbc #1
        sta ix_k
        lda ix_n+1
        sbc #0
        sta ix_k+1
        jsr ix_get
@s0:    jsr st_save
        inc ix_st
@go:    jsr st_load
        ld24 XPOS                       ; the end : the total
        cp24 XN
        bcc @more
        lda #13
        sta IXBUF
        lda XN
        ora XN+1
        ora XN+2
        beq @t0
        ld24 XN
        lda #1
        ldy #0
        jsr sub24w
        ldw r0, IXBUF
        ldw r2, 1
        jsr ixr::dread
@t0:    ld24 XLINE                      ; (after the last CR one more empty line)
        lda IXBUF
        cmp #13
        bne @t1
        lda #1
        ldy #0
        jsr add24w
@t1:    lda a24
        sta ix_tot
        lda a24+1
        sta ix_tot+1
        lda a24+2
        sta ix_tot+2
        uidirty UI_STAT
        lda #0
        sta ix_go
        rts
@more:  lda ix_n
        cmp ix_mx
        lda ix_n+1
        sbc ix_mx+1
        bcc @adv
        lda #0
        sta ix_go
        rts
@adv:   ld24 XN
        st24 XLIM
        lda #1
        sta xa_rec
        jsr ix_adv
        jmp st_save

; ---- one piece : (XPOS, XLINE, xa_st) on by whole lines while XPOS < XLIM ; xa_rec : checkpoints every 2 KB
ix_adv: ld24 XPOS
        cp24 XN
        bcc @in
        ld24 XLIM
        st24 XPOS
        rts
@in:    ld24 XN                         ; n = min(N - pos, IXP)
        sb24 XPOS
        lda a24+2
        bne @full
        lda a24
        cmp #<IXP
        lda a24+1
        sbc #>IXP
        bcs @full
        mvw xa_n, a24
        jmp @rd
@full:  ldw xa_n, IXP
@rd:    ld24 XPOS
        ldw r0, IXBUF
        mvw r2, xa_n
        jsr ixr::dread
        lda #0
        sta xa_p
        sta xa_p+1
@l:     ld24 XPOS                       ; g = pos + p
        lda xa_p
        ldy xa_p+1
        jsr add24w
        st24 XG
        cp24 XLIM                       ; g >= limit : done
        bcc *+5
        jmp @e
        lda xa_n                        ; n - p < IXM and pos + n < N : the rest next time
        sec
        sbc xa_p
        tax
        lda xa_n+1
        sbc xa_p+1
        bne @ok
        cpx #IXM
        bcs @ok
        ld24 XPOS
        lda xa_n
        ldy xa_n+1
        jsr add24w
        cp24 XN
        bcs @ok
        jmp @e
@ok:    lda xa_rec                      ; a checkpoint : ix_n < ix_max and g >= ix_n * 2048
        beq @nl
        lda ix_n
        cmp ix_mx
        lda ix_n+1
        sbc ix_mx+1
        bcs @nl
        lda ix_n                        ; a24 = ix_n << 11
        asl
        asl
        asl
        sta a24+1
        lda ix_n+1
        asl
        asl
        asl
        sta a24+2
        lda ix_n
        lsr
        lsr
        lsr
        lsr
        lsr
        ora a24+2
        sta a24+2
        lda #0
        sta a24
        cp24 XG
        beq @rec
        bcs @nl
@rec:   ldx #2                          ; the entry : place (4), lines (3), style
@e1:    lda XG,x
        sta xa_e,x
        lda XLINE,x
        sta xa_e+4,x
        dex
        bpl @e1
        lda #0
        sta xa_e+3
        lda xa_st
        sta xa_e+7
        jsr ix_addr
        ldw r0, xa_e
        ldw r2, 8
        lda #$90
        jsr reu_move
        incw ix_n
@nl:    mvw xa_dl, doclen               ; next_line on the piece
        lda #<IXREL
        clc
        adc xa_p
        sta nl_pos
        lda #>IXREL
        adc xa_p+1
        sta nl_pos+1
        lda #<IXREL
        clc
        adc xa_n
        sta doclen
        lda #>IXREL
        adc xa_n+1
        sta doclen+1
        lda xa_st
        sta nl_st
        jsr next_line
        sec
        sbc #<IXREL
        sta r0
        txa
        sbc #>IXREL
        sta r0+1
        mvw doclen, xa_dl
        lda nl_st
        sta xa_st
        lda xa_p                        ; no progress (cannot be) : the piece goes
        cmp r0
        lda xa_p+1
        sbc r0+1
        bcc @pp
        mvw r0, xa_n
@pp:    mvw xa_p, r0
        ld24 XLINE
        lda #1
        ldy #0
        jsr add24w
        st24 XLINE
        jmp @l
@e:     ld24 XPOS                       ; pos += p
        lda xa_p
        ldy xa_p+1
        jsr add24w
        st24 XPOS
        rts

; checkpoint ix_k -> XPOS, XLINE, xa_st
ix_get: lda ix_k
        pha
        lda ix_k+1
        pha
        mvw ix_n2, ix_n
        mvw ix_n, ix_k
        jsr ix_addr
        mvw ix_n, ix_n2
        pla
        sta ix_k+1
        pla
        sta ix_k
        ldw r0, xa_e
        ldw r2, 8
        lda #$91
        jsr reu_move
        ldx #2
@g:     lda xa_e,x
        sta XPOS,x
        lda xa_e+4,x
        sta XLINE,x
        dex
        bpl @g
        lda xa_e+7
        sta xa_st
        rts
; a24 = ix_base + ix_n * 8
ix_addr:
        lda ix_n
        sta a24
        lda ix_n+1
        sta a24+1
        lda #0
        sta a24+2
        ldx #3
@s:     asl a24
        rol a24+1
        rol a24+2
        dex
        bne @s
        ad24 XBASE
        rts
; ix_k = a24 >> 11
ix_k11: lda a24+1
        lsr
        lsr
        lsr
        sta ix_k
        lda a24+2
        asl
        asl
        asl
        asl
        asl
        ora ix_k
        sta ix_k
        lda a24+2
        lsr
        lsr
        lsr
        sta ix_k+1
        rts
; the build state / the catch-up state <-> XPOS, XLINE, xa_st
st_save:
        ldx #2
@s:     lda XPOS,x
        sta ix_pos,x
        lda XLINE,x
        sta ix_line,x
        dex
        bpl @s
        lda xa_st
        sta ix_sty
        rts
st_load:
        ldx #2
@s:     lda ix_pos,x
        sta XPOS,x
        lda ix_line,x
        sta XLINE,x
        dex
        bpl @s
        lda ix_sty
        sta xa_st
        rts
cu_save:
        ldx #2
@s:     lda XPOS,x
        sta cu_pos,x
        lda XLINE,x
        sta cu_line,x
        dex
        bpl @s
        lda xa_st
        sta cu_st
        rts
cu_load:
        ldx #2
@s:     lda cu_pos,x
        sta XPOS,x
        lda cu_line,x
        sta XLINE,x
        dex
        bpl @s
        lda cu_st
        sta xa_st
        rts
ix_mx:  .word 0
ix_n2:  .word 0
ix_st:  .byte 0
ix_pos: .res 3
ix_line: .res 3
ix_sty: .byte 0
cu_on:  .byte 0
cu_wb:  .res 3
cu_pos: .res 3
cu_line: .res 3
cu_st:  .byte 0
xa_st:  .byte 0
xa_rec: .byte 0
xa_n:   .word 0
xa_p:   .word 0
xa_dl:  .word 0
xa_e:   .res 8
