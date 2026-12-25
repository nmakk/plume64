; ======================================================================================
; The exact line number (26d ix_tick_ / ix_adv) : while the program is idle, the whole document is laid out line by
; line in the background and a checkpoint (place, lines so far, style) is kept every 2 KB in the REU. After a jump the
; lines before the window come from the nearest checkpoint ; when the index reaches the end, the total is shown.
; ======================================================================================
        .segment "OV_IX"
led_th: .byte $FF               ; the case LEDs : the theme they show ($FF : none yet)
led_kb: .byte $FF               ;   the keyboard light : 1 on (unsaved changes), $FF : not set yet
led_wh: .byte 0                 ;   the wheel sensitivity set
.scope ixr                              ; (a copy of the document reader)
        .include "dread.inc"
.endscope
IXP     = 256                           ; a piece of the document (26f-U : was 320 : the page count, Autosave needed the room)
IXM     = 160                           ; kept back at its end (the lines must be whole in it)
IXBUF   = $D000 - IXP                   ; the piece (above the overlay's code, not part of its image ; 26f-U : was $CE00)
IXREL   = (IXBUF - TEXT) & $FFFF        ; next_line works on TEXT + offset : the piece as an offset
; the V24 temporaries of the clipboard / undo overlays (never at the same time)
XPOS    = cl_lo                         ; the running place
XLINE   = cl_hi                         ;            lines
XN      = cl_g                          ; the document length
XLIM    = ugp                           ; the limit of a step
XBASE   = ura                           ; ix_base
XG      = ug                            ; a place inside the piece

pf_tmp: .byte 0
ta_sig: .byte $FF
ix_tick:
        lda TM_ON                       ; (fix76 : idle 40 frames : typing's cursor ends)
        beq :+
        lda idle
        cmp #40
        bcc :+
        ocall OV_ED, tm_end
:       jsr pg_upd                      ; (26f-U : the page in the status bar)
        lda doclen                      ; (fix47) the tables' rows rewrapped where wider than their cells (an RTF's rows :
        eor doclen+1                    ; one line each) : when the window changed (its text, its place, the font) since
        eor win_base                    ; the last time all was done
        eor win_base+1
        eor suf_len
        eor suf_len+1
        eor d_small
        cmp ta_sig
        beq @ta
        pha
        ocall OV_DLG, tb_auto
        pla
        bcc @ta
        sta ta_sig
@ta:
        lda idle                        ; (26f-U : Autosave : at the 40th idle frame, every 256 frames while idle)
        cmp #40
        bne :+
        ocall OV_DLG, au_tick
:
        lda theme                       ; 26f-U : the Prefs a key changes (theme, fonts, HUN keys, key click, overwrite) :
        asl                             ; a snapshot ; changed : saved as the picture position (150 frames after)
        asl
        asl
        asl
        asl
        sta pf_tmp
        lda hun_on
        asl
        ora snd_off
        asl
        ora overwrite
        asl
        asl
        ora d_small
        ora pf_tmp
        ldx pf_snap                     ; ($FF : after a file command, the file as the state : only the snapshot)
        bmi @ps
        cmp pf_snap
        beq @pd
        ldx has_cls                     ; (no classic : nothing to save it)
        beq @ps
        ldx zr_frm
        stx p_t
        ldx #1
        stx p_dirty
@ps:    sta pf_snap
@pd:    lda p_dirty                     ; the picture position changed : saved when no CTRL + F key for 150 frames
        beq @nd
        lda zr_frm
        sec
        sbc p_t
        cmp #150
        bcc @nd
        lda #0
        sta p_dirty
        ocall OV_MS, pf_save            ; (26f-U : the Upic writes plumeu.cfg itself : no classic, the screen stays)
        rts
@nd:    lda led_go                      ; the case LEDs first (a step a frame), then the line index
        beq @ix
        jmp led_tick
@ix:    lda ix_go
        bne *+3
        rts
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
        ldx #4                          ; (26f-U : 16 bytes an entry : the page state too)
@m8:    lsr a24+2
        ror a24+1
        ror a24
        dex
        bne @m8
        mvw ix_mx, a24
        dec ix_mx+1                     ; (26f-U : the last 4 KB : the page starts)
        lda ix_n
        pha
        lda ix_n+1
        pha
        mvw ix_n, ix_mx
        jsr ix_addr
        ldx #2
:       lda a24,x
        sta pg_tb,x
        dex
        bpl :-
        pla
        sta ix_n+1
        pla
        sta ix_n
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
        lda #1                          ; (26f-U : page 1, empty)
        sta XPC
        lda #0
        sta XPC+1
        sta XPF
        sta XPF+1
        sta xa_st
        sta xa_pad
        sta xa_band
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
        lda xa_pad                      ; (26f-U : an image at the end : its empty lines)
        ldy #0
        jsr add24w
        lda IXBUF
        cmp #13
        bne @t1
        lda #1
        ldy #0
        jsr add24w
@t1:    mvw pg_tot, XPC                 ; (26f-U : the pages)
        lda a24
        sta ix_tot
        lda a24+1
        sta ix_tot+1
        lda a24+2
        sta ix_tot+2
        lda #0
        sta ix_go
        jsr pg_upd                      ; (26f-U : the pages known now ; UI_STAT in it or here)
        uidirty UI_STAT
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
@ok:    lda xa_rec                      ; a checkpoint : ix_n < ix_max and g >= ix_n * 2048 (not between an image and
        bne *+5                         ; its empty lines)
        jmp @nl
        lda xa_pad
        ora xa_band
        bne @nl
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
        ldx #3                          ; 26f-U : the pages so far, the current page's fill
@e2:    lda XPC,x
        sta xa_e+8,x
        dex
        bpl @e2
        jsr ix_addr
        ldw r0, xa_e
        ldw r2, 16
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
        lda xa_pad                      ; (26f-U : the empty lines under an image are lines too, of no length ;
        sta nl_pad                      ; the lines beside it narrower)
        lda xa_band
        sta nl_band
        lda xa_bw
        sta nl_bw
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
        ldy nl_band
        sty xa_band
        ldy nl_bw
        sty xa_bw
        jsr pg_acc                      ; (26f-U : on paper)
        lda xa_pad                      ; an empty line : no progress, a line all the same
        ldy nl_pad
        sty xa_pad
        cmp #0
        bne @pp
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
        ldw r2, 16
        lda #$91
        jsr reu_move
        ldx #3
@g2:    lda xa_e+8,x
        sta XPC,x
        dex
        bpl @g2
        ldx #2
@g:     lda xa_e,x
        sta XPOS,x
        lda xa_e+4,x
        sta XLINE,x
        dex
        bpl @g
        lda xa_e+7
        sta xa_st
        lda #0                          ; (no checkpoint is kept beside or under an image)
        sta xa_pad
        sta xa_band
        rts
; a24 = ix_base + ix_n * 16
ix_addr:
        lda ix_n
        sta a24
        lda ix_n+1
        sta a24+1
        lda #0
        sta a24+2
        ldx #4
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
        lda xa_pad
        sta ix_pad
        lda xa_band
        sta ix_band
        lda xa_bw
        sta ix_bw
        mvw ix_pc, XPC
        mvw ix_pf, XPF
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
        lda ix_pad
        sta xa_pad
        lda ix_band
        sta xa_band
        lda ix_bw
        sta xa_bw
        mvw XPC, ix_pc
        mvw XPF, ix_pf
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
        lda xa_pad
        sta cu_pad
        lda xa_band
        sta cu_band
        lda xa_bw
        sta cu_bw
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
        lda cu_pad
        sta xa_pad
        lda cu_band
        sta xa_band
        lda cu_bw
        sta xa_bw
        rts
ix_mx:  .word 0
ix_n2:  .word 0
ix_st:  .byte 0
ix_pos: .res 3
ix_line: .res 3
ix_sty: .byte 0
ix_pad: .byte 0
cu_pad: .byte 0
ix_band: .byte 0
cu_band: .byte 0
ix_bw:  .byte 0
cu_bw:  .byte 0
cu_on:  .byte 0
cu_wb:  .res 3
cu_pos: .res 3
cu_line: .res 3
cu_st:  .byte 0
xa_st:  .byte 0
xa_pad: .byte 0                 ; (26f-U : empty lines still to come under an image, lines beside it, its width)
xa_band: .byte 0
xa_bw:  .byte 0
xa_rec: .byte 0
xa_n:   .word 0
xa_p:   .word 0
xa_dl:  .word 0
xa_e:   .res 16
; 26f-U : pages on paper (the classic's graphics print, estimated : a screen line 304 px, a print line 354 px in the same font ;
; a paragraph's last line, a table line : a whole print line ; a picture : 2 n + 1 lines, never cut ; 64 units a print line)
PG_U    = 64 * 88                       ; a page
PG_R    = 52                            ; a full screen line (64 * 304 / 354 = 55 ; measured on printouts : 52 small font, 53 big)
XPC:    .word 0                         ; the pages so far (from 1)
XPF:    .word 0                         ; the current page's fill
ix_pc:  .word 0                         ; (the build's own)
ix_pf:  .word 0
pg_tot: .word 0
pg_buf: .res 16
pg_tb:  .res 3                          ; the page starts in the REU (4 bytes a page, after the checkpoints)
pg_e:   .res 3
s_pg:   .byte "Page "                   ; (with the ~ after it : "Page ~")
        .byte "~", 0
pg_st:  .byte 1                         ; 1 : a page shown (0 : "Page ~" shown : not again while counting)
pg_tl:  .byte <1000, <100, <10
pg_th:  .byte >1000, >100, >10
; r7 more units : on a new page if they do not fit on this one (a page never empty)
pg_add: lda XPF
        clc
        adc r7
        sta t0
        lda XPF+1
        adc r7+1
        sta t1
        lda XPF
        ora XPF+1
        beq @in
        lda #<PG_U
        cmp t0
        lda #>PG_U
        sbc t1
        bcs @in
        inc XPC
        bne :+
        inc XPC+1
:       mvw XPF, r7
        lda xa_rec                      ; (the build : this line's place = the page's start)
        beq @r
        lda r0
        pha
        lda r0+1
        pha
        mvw r6, XPC
        jsr pg_addr
        ldw r0, XG
        ldw r2, 3
        lda #$90
        jsr reu_move
        pla
        sta r0+1
        pla
        sta r0
@r:     rts
@in:    lda t0
        sta XPF
        lda t1
        sta XPF+1
        rts
; the line xa_p .. r0 of the piece (ix_adv, xa_pad still the old one) on paper
pg_acc: lda xa_pad                      ; an empty line under an image : nothing
        bne @x
        lda #<IXBUF
        clc
        adc xa_p
        sta p3
        lda #>IXBUF
        adc xa_p+1
        sta p3+1
        ldy #0
        lda (p3),y
        cmp #$BE                        ; a table line : a whole line
        beq @one
        cmp #$BF
        beq @one
        cmp #$0B                        ; an alignment code first ?
        beq @al
        cmp #$0C
        beq @al
        cmp #$09
        bne @np
@al:    iny
        lda (p3),y
@np:    cmp #$0A                        ; a picture : its strips (2 n + 1 lines) at once
        bne @tx
        iny
        iny
        lda (p3),y
        sec
        sbc #$20
        beq @tx
        lsr                             ; 64 (2 n + 1) = 128 n + 64
        sta r7+1
        lda #0
        ror
        ora #64
        sta r7
        jsr pg_add
@tx:    lda #<(IXBUF - 1)               ; its last byte a CR : a whole line, else a full line on screen
        clc
        adc r0
        sta p3
        lda #>(IXBUF - 1)
        adc r0+1
        sta p3+1
        ldx #PG_R                       ; (the big font : one more, measured)
        lda d_small
        lsr
        bcs :+
        inx
:       ldy #0
        lda (p3),y
        cmp #13
        bne :+
@one:   ldx #64
:       stx r7
        sty r7+1                        ; (Y 0)
        jmp pg_add
@x:     rts
; r7 as decimal -> pg_buf, X
pg_dec: lda #0
        sta t0
        ldy #0
@nx:    lda #0
        sta t1
@sub:   lda r7
        sec
        sbc pg_tl,y
        sta t2
        lda r7+1
        sbc pg_th,y
        bcc @put
        sta r7+1
        lda t2
        sta r7
        inc t1
        bne @sub
@put:   lda t1
        ora t0
        beq @sk
        lda t1
        ora #'0'
        sta pg_buf,x
        inx
        sta t0
@sk:    iny
        cpy #3
        bne @nx
        lda r7
        ora #'0'
        sta pg_buf,x
        inx
        rts
; a24 = pg_tb + r6 * 4 : page r6's start (its first line's place) in the REU
pg_addr: lda r6
        asl
        sta a24
        lda r6+1
        rol
        sta a24+1
        lda #0
        rol
        sta a24+2
        asl a24
        rol a24+1
        rol a24+2
        ldx #0
        clc
:       lda a24,x
        adc pg_tb,x
        sta a24,x
        inx
        txa
        eor #3
        bne :-
        rts
; "Page n/m" (the cursor's page : the last page start not after it ; all of them) -> the status field (OV_UI's sc_new,
; written into its REU image : no room in the resident memory) ; "Page ~" until the index has got to the end
pg_upd: lda ix_tot
        ora ix_tot+1
        ora ix_tot+2
        bne @c
        lda pg_st                       ; "Page ~" : once
        bne :+
        rts
:       lda #0
        sta pg_st
        tax
:       lda s_pg,x
        sta pg_buf,x
        inx
        cmp #0
        bne :-
        jmp @out
@c:     lda #1
        sta pg_st
        ld24 win_base                   ; g = the cursor's place
        lda cursor
        ldy cursor+1
        jsr add24w
        st24 XG
        lda #1                          ; lo = 1, hi = the pages
        sta r4
        lda #0
        sta r4+1
        mvw r5, pg_tot
@b:     lda r4                          ; lo < hi : mid = (lo + hi + 1) / 2
        cmp r5
        lda r4+1
        sbc r5+1
        bcs @f
        lda r4
        sec
        adc r5
        sta r6
        lda r4+1
        adc r5+1
        lsr
        sta r6+1
        ror r6
        jsr pg_addr
        ldw r0, pg_e
        ldw r2, 3
        lda #$91
        jsr reu_move
        ld24 XG                         ; its start <= g : lo = mid, else hi = mid - 1
        ldx #2
:       lda pg_e,x
        cmp a24,x
        bne @ne
        dex
        bpl :-
@le:    mvw r4, r6                      ; (equal : not after it)
        jmp @b
@ne:    bcc @le
        lda r6
        sec
        sbc #1
        sta r5
        lda r6+1
        sbc #0
        sta r5+1
        jmp @b
@f:     ldx #0                          ; ("Page n/m" ; 100 pages or more : "n/m" : 12 bytes at most)
        ldy #0
        lda pg_tot+1
        bne @nop
        lda pg_tot
        cmp #100
        bcs @nop
:       lda s_pg,y
        sta pg_buf,x
        inx
        iny
        cpy #5
        bne :-
@nop:   mvw r7, r4
        jsr pg_dec
        lda #'/'
        sta pg_buf,x
        inx
        mvw r7, pg_tot
        jsr pg_dec
        lda #0
        sta pg_buf,x
@out:   ldw r0, pg_buf                  ; -> OV_UI's sc_new in its REU image (dma : the overlay banks)
        lda #<(sc_new - OVL)
        sta r1
        lda ovl_reu+OV_UI
        clc
        adc #>(sc_new - OVL)
        sta r1+1
        lda ovl_bank+OV_UI
        sta t0
        ldw r2, 12
        lda #$90
        jsr dma
        uidirty UI_STAT
        rts

; ======================================================================================
; The case LEDs as the theme (26d led.s) : the Ultimate Command Interface's HTTP target calls the machine's own
; REST API (PUT /v1/configs/...). 26d does it in one blocking call of about a second ; here a state machine,
; one step a frame while the program is idle, so the picture never stops.
; ======================================================================================
UCI_ST  = $DF1C                         ; status (read) / control (write)
UCI_CMD = $DF1D                         ; command bytes (write) ; $C9 read : an Ultimate
UCI_RSP = $DF1E
UCI_STD = $DF1F
led_stop:                               ; before the classic : no LED command left on the UCI (done again later)
        lda le_st
        beq @x
        io_on
        lda #4                          ; abort
        sta UCI_ST
        io_off
        lda #0
        sta le_st
        lda #1
        sta led_go
@x:     rts
led_tick:
        lda le_dead
        beq @a
        lda #0
        sta led_go
        rts
@a:     lda le_st
        asl
        tax
        lda le_jt+1,x
        pha
        lda le_jt,x
        pha
        rts
le_jt:  .word le_pick-1, le_cmd-1, le_wi-1, le_wd-1, le_wi2-1

; what is to set : the theme (lists 0-3), the keyboard light (5 on / 6 off), the wheel (4, once) ; nothing : done
le_pick:
        io_on
        ldx UCI_CMD                     ; an Ultimate at all ?
        io_off
        cpx #$C9
        beq @u
        inc le_dead
        rts
@u:     lda theme
        cmp led_th
        beq @k
        sta le_val
        sta le_lst
        lda #0
        beq @go
@k:     ldx #0                          ; keyboard : on with unsaved changes
        lda dirty
        beq @k0
        inx
@k0:    cpx led_kb
        beq @w
        stx le_val
        lda #6
        cpx #0
        beq @k1
        lda #5
@k1:    sta le_lst
        lda #1
        bne @go
@w:     lda led_wh
        beq @wh
        lda #0                          ; all as wanted
        sta led_go
        rts
@wh:    lda #4
        sta le_lst
        lda #2
@go:    sta le_kind
        lda #0
        sta le_i
        lda #1
        sta le_st
        rts

; the next setting of the list (its FREE_ALL command), or the list done
le_cmd: lda le_lst
        asl
        tax
        lda le_tab,x
        sta p0
        lda le_tab+1,x
        sta p0+1
        lda le_i
        asl
        tay
        lda (p0),y
        sta le_sp
        iny
        lda (p0),y
        sta le_sp+1
        ora le_sp
        bne @s
        lda le_kind                     ; done : what the LEDs show now
        bne @k
        lda le_val
        sta led_th
        jmp @p
@k:     cmp #1
        bne @wh
        lda le_val
        sta led_kb
        jmp @p
@wh:    lda #1
        sta led_wh
@p:     lda #0
        sta le_st
        rts
@s:     lda #0
        sta le_ph
        lda #2
        sta le_st
        rts

; the command of phase le_ph : 0 FREE_ALL, 1 HEADER_CREATE PUT url, 2 DO_EXCHANGE_RAW (26d led.s)
le_build:
        lda #0
        sta le_tmo
        sta le_tmo+1
        lda #6
        sta le_buf
        lda le_ph
        bne @p1
        lda #$10
        sta le_buf+1
        lda #2
        sta le_len
        rts
@p1:    cmp #1
        bne @p2
        lda #$11
        sta le_buf+1
        lda #2
        sta le_buf+2
        ldx #3
        ldy #0
@pr:    lda le_pre,y                    ; "127.0.0.1/v1/configs/"
        beq @pd
        sta le_buf,x
        inx
        iny
        bne @pr
@pd:    lda le_sp
        sta p0
        lda le_sp+1
        sta p0+1
        ldy #0
@u:     lda (p0),y                      ; the item : tokens 1..6 (paths, keys, a value), then literal bytes
        beq @ud
        cmp #7
        bcs @lit
        sty le_y
        asl
        tay
        lda le_toks-2,y
        sta p1
        lda le_toks-1,y
        sta p1+1
        ldy #0
@tk:    lda (p1),y
        beq @td
        sta le_buf,x
        inx
        iny
        bne @tk
@td:    ldy le_y
        iny
        bne @u
@lit:   sta le_buf,x
        inx
        iny
        bne @u
@ud:    stx le_len
        rts
@p2:    lda #$32
        sta le_buf+1
        lda le_fb
        sta le_buf+2
        lda #$FF
        sta le_buf+3
        lda #4
        sta le_len
        rts

; the interface idle : the command out, then to the data state
le_wi:  io_on
        lda UCI_ST
        and #$30
        bne @w
        io_off                          ; (fix46 : built now : le_buf is above the overlay's code, any other overlay
        jsr le_build                    ; loaded since the last frame overwrote it : the Ultimate got junk, no answer)
        io_on
        ldx #0
@o:     lda le_buf,x
        sta UCI_CMD
        inx
        cpx le_len
        bne @o
        lda #1
        sta UCI_ST
        io_off
        lda #3
        sta le_st
        lda #0
        sta le_tmo
        sta le_tmo+1
        rts
@w:     io_off
        jmp le_time
; the answer : its first byte kept (the handle), the status read off, then acknowledged
le_wd:  io_on
        lda UCI_ST
        and #$20
        bne @d0
        io_off
        jmp le_time
@d0:    lda #0
        sta le_gf
@d:     lda UCI_ST
        bpl @s
        lda UCI_RSP
        ldx le_gf
        bne @d
        sta le_fb
        inc le_gf
        jmp @d
@s:     lda UCI_ST
        and #$40
        beq @e
        lda UCI_STD
        jmp @s
@e:     lda #2
        sta UCI_ST
        io_off
        lda #4
        sta le_st
        lda #0
        sta le_tmo
        sta le_tmo+1
        rts
; idle again : the next phase, or the next setting
le_wi2: io_on
        lda UCI_ST
        and #$30
        tax
        io_off
        txa
        beq @n
        jmp le_time
@n:     inc le_ph
        lda le_ph
        cmp #3
        beq @nx
        lda #2
        sta le_st
        rts
@nx:    inc le_i
        lda #1
        sta le_st
        rts
; no answer for 8 seconds : the command aborted, again at the next change (26f-U : 26d gave up for the session ;
; the Ultimate may be busy for a while just after a load)
le_time:
        inc le_tmo
        bne @c
        inc le_tmo+1
@c:     lda le_tmo+1
        cmp #2
        bcc @x
        jsr led_stop
        lda #0
        sta led_go
@x:     rts

le_pre: .byte "127.0.0.1/v1/configs/", 0
le_tk1: .byte "Keyboard%20Lighting/", 0                ; (tokens : an item is a category token, a key token, the value)
le_tk2: .byte "LED%20Strip%20Settings/", 0
le_tk3: .byte "Fixed%20Color?value=", 0
le_tk4: .byte "LedStrip%20Mode?value=", 0
le_tk5: .byte "Color%20tint?value=", 0
le_tk6: .byte "Fixed%20Color", 0
le_toks: .word le_tk1, le_tk2, le_tk3, le_tk4, le_tk5, le_tk6
le_sfix: .byte 2, 4, 6, 0
le_soff: .byte 2, 4, "Off", 0
le_swhite: .byte 2, 3, "White", 0
le_sroyal: .byte 2, 3, "Royal%20Blue", 0
le_kfix: .byte 1, 4, 6, 0
le_koff: .byte 1, 4, "Off", 0
le_kchart: .byte 1, 3, "Chartreuse", 0
le_kindigo: .byte 1, 3, "Indigo", 0
le_kamber: .byte 1, 3, "Amber", 0
le_kwhite: .byte 1, 3, "White", 0
le_ktpure: .byte 1, 5, "Pure", 0
le_ktbright: .byte 1, 5, "Bright", 0
le_swheel: .byte "U64%20Specific%20Settings/Mouse%20Wheel%20Sensitivity?value=1", 0
le_tab: .word le_t0, le_t1, le_t2, le_t3, le_t4, le_t5, le_t6
le_t0:  .word le_sfix, le_swhite, le_kwhite, le_ktpure, 0          ; black on white
le_t1:  .word le_soff, le_kchart, le_ktbright, 0                   ; green on black
le_t2:  .word le_sfix, le_sroyal, le_kindigo, le_ktbright, 0       ; Commodore blue
le_t3:  .word le_soff, le_kamber, le_ktpure, 0                     ; yellow on black
le_t4:  .word le_swheel, 0                                         ; at start : the wheel sensitivity
le_t5:  .word le_kfix, 0                                           ; keyboard on (unsaved changes)
le_t6:  .word le_koff, 0                                           ; keyboard off (all saved)
le_st:  .byte 0
le_dead: .byte 0
le_val: .byte 0
le_lst: .byte 0
le_kind: .byte 0
le_i:   .byte 0
le_ph:  .byte 0
le_sp:  .word 0
le_y:   .byte 0
le_fb:  .byte 0
le_gf:  .byte 0
le_len: .byte 0
le_tmo: .word 0
le_buf  = IXBUF                         ; (the command : the line index's piece buffer ; other overlays overwrite it : built
                                        ; in le_wi, just before it is sent)
