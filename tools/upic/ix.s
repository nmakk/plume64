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

        .scope fu
sp_cb:  .res 32
        .include "uci.inc"
        .endscope
; the settings record pf_rec (4 bytes) from the variables
pf_build:
        lda p_first                     
        ldx ss_rr
        cpx #RR
        beq :+
        ora #$80
:       ldx md_on
        beq :+
        ora #$40
:       sta pf_rec
        lda sp_on
        cmp #1
        lda p_ph
        bcc :+
        ora #$80
:       sta pf_rec+1
        lda theme                       ; 26f-U : the Prefs : the theme ; fonts (bits 0-1), HUN keys, key click off, overwrite
        sta pf_rec+2
        lda hun_on
        asl
        ora snd_off
        asl
        ora overwrite
        asl
        asl
        ora d_small
        eor #$08                        ; (bit 3 : the key click on : 0 in an old record)
        sta pf_rec+3
        rts
; 26f-U : the settings (pf_rec) -> /Flash/config/plumeu.cfg by the Upic itself : no classic, the screen stays
pf_save:
        jsr pf_build
        jsr fu::sp_ult
        bcs @x
        ldx #pf_on-pf_open-1
@c:     lda pf_open,x
        sta fu::sp_cb,x
        dex
        bpl @c
        lda #pf_on-pf_open
        sta fu::sp_cl
        jsr fu::sp_send
        bcs @x
        lda #5                          ; WRITE_DATA : the 4 bytes
        sta fu::sp_cb+1
        lda #0
        sta fu::sp_cb+2
        sta fu::sp_cb+3
        ldx #3
@d:     lda pf_rec,x
        sta fu::sp_cb+4,x
        dex
        bpl @d
        lda #8
        sta fu::sp_cl
        jsr fu::sp_send
        jmp fu::sp_close
@x:     rts
pf_open: .byte 1, 2, $0A, "/Flash/config/plumeu.cfg"      ; (OPEN_FILE : write, made anew)
pf_on:
pf_rec: .res 4
pf_tmp: .byte 0
ix_tick:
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
        jsr pf_save                     ; (26f-U : the Upic writes plumeu.cfg itself : no classic, the screen stays)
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
@ok:    lda xa_rec                      ; a checkpoint : ix_n < ix_max and g >= ix_n * 2048 (not between an image and
        beq @nl                         ; its empty lines)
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
        lda #0                          ; (no checkpoint is kept beside or under an image)
        sta xa_pad
        sta xa_band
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
        lda xa_pad
        sta ix_pad
        lda xa_band
        sta ix_band
        lda xa_bw
        sta ix_bw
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
xa_e:   .res 8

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
        bne *+5
        jmp le_pick
        cmp #1
        bne *+5
        jmp le_cmd
        cmp #2
        bne *+5
        jmp le_wi
        cmp #3
        bne *+5
        jmp le_wd
        jmp le_wi2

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
        jsr le_build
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
@u:     lda (p0),y                      ; the item : tokens 1..5 (the category paths), then literal bytes
        beq @ud
        cmp #6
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
        jsr le_build
        lda #2
        sta le_st
        rts
@nx:    inc le_i
        lda #1
        sta le_st
        rts
; no answer for 8 seconds : not again in this session (26d dead)
le_time:
        inc le_tmo
        bne @c
        inc le_tmo+1
@c:     lda le_tmo+1
        cmp #2
        bcc @x
        inc le_dead
        lda #0
        sta led_go
@x:     rts

le_pre: .byte "127.0.0.1/v1/configs/", 0
le_tk1: .byte "Keyboard%20Lighting/Fixed%20Color?value=", 0
le_tk2: .byte "Keyboard%20Lighting/LedStrip%20Mode?value=", 0
le_tk3: .byte "Keyboard%20Lighting/Color%20tint?value=", 0
le_tk4: .byte "LED%20Strip%20Settings/Fixed%20Color?value=", 0
le_tk5: .byte "LED%20Strip%20Settings/LedStrip%20Mode?value=", 0
le_toks: .word le_tk1, le_tk2, le_tk3, le_tk4, le_tk5
le_sfix: .byte 5, "Fixed%20Color", 0
le_soff: .byte 5, "Off", 0
le_swhite: .byte 4, "White", 0
le_sroyal: .byte 4, "Royal%20Blue", 0
le_kfix: .byte 2, "Fixed%20Color", 0
le_koff: .byte 2, "Off", 0
le_kchart: .byte 1, "Chartreuse", 0
le_kindigo: .byte 1, "Indigo", 0
le_kamber: .byte 1, "Amber", 0
le_kwhite: .byte 1, "White", 0
le_ktpure: .byte 3, "Pure", 0
le_ktbright: .byte 3, "Bright", 0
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
le_buf  = IXBUF                         ; (the command : the line index's piece buffer, never at the same time)
