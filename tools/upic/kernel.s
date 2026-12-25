; ======================================================================================
; Kernel : the Upic picture (raster IRQ), input, frame sync, REU DMA, renderer generator.
; The picture is drawn by the CPU writing $D020 for every pixel (VIC display off), 64 MHz.
; Timing constants measured on the C64 Ultimate (tools/upictest, compare.py : 0 pixel error).
; ======================================================================================
DLY0    = 42                    ; horizontal position (336 px picture centred ; 352 px : 31 with 43 COPYR entries)
; operand address of a fixed (non zero-page) column : REND + 12*c - (zero-page columns before c) + 1
.define FIXOP(c) REND + 12*(c) - (((c)+3)/4) + 1

; ---------------- IRQ : one picture per frame, then input ----------------
irq:    pha
        txa
        pha
        tya
        pha
        .ifdef DEBUG
        tsx                             ; the interrupted P, PC to $02F8 ; raster at entry to $02FB
        lda $0104,x
        sta $02F8
        lda $0105,x
        sta $02F9
        lda $0106,x
        sta $02FA
        .endif
        lda $01
        sta zr_01
        lda #$35
        sta $01
        lda $DF00                       ; (any REU interrupt)
        .ifdef DEBUG
        lda $D012
        sta $02FB
        lda $D011
        sta $02FC
        .endif
        lda dm_fast
        beq @rn
        jsr fm_cl
        jmp @in
@rn:    jsr render
@in:    jsr input
        inc zr_frm
        lda #$FF                        ; acknowledge at the end : at 64 MHz the start is still on the IRQ line,
        sta $D019                       ; where the flag would be set again
        lda zr_01
        sta $01
        pla
        tay
        pla
        tax
        pla
nmi_rti:
        rti


fm_cl:  jmp (fm_vec)

nmi:    pha                             ; RESTORE : a flag for the main loop (Undo)
        lda #1
        sta nmi_hit
        pla
        rti

render:
@f1:    lda $D011
        bmi @f1
        lda $D012
        cmp p_fm1
        bne @f1
        lda p_first
        sta zr_ln
        lda #0
        sta zr_sr
        ldy #0                          ; top band
@t:     jsr doline
        iny
        cpy #TOPB
        bne @t
        ldy zr_s16                      ; ring, first part
@m1:    jsr doline
        iny
        cpy #RING0+RR
        bne @m1
        ldy #RING0                      ; ring, second part
        cpy zr_s16
        beq @m2e
@m2:    jsr doline
        iny
        cpy zr_s16
        bne @m2
@m2e:   ldy #BOT0                       ; bottom band
@b:     jsr doline
        iny
        bne @b
        rts

        .segment "TIMING"
; one picture line : Y = buffer row of the scrolling columns, zr_sr = screen row (fixed columns)
doline:
        lda zr_sr
        sta FIXOP(FIXC+1)
        sta FIXOP(FIXC+2)
        sta FIXOP(FIXC+3)
        sta FIXOP(FIXC+5)
        sta FIXOP(FIXC+6)
        sta FIXOP(FIXC+7)
        ldx zr_sr
        lda $1000+FIXC*256,x            ; fixed zero-page columns FIXC and FIXC+4
        sta $90+FIXC/4
        lda $1000+(FIXC+4)*256,x
        sta $90+FIXC/4+1
@w:     lda $D012
        cmp zr_ln
        bne @w
        lda #$80
        sta $D031
        lda #$8F
        sta $D031
        jsr COPYR                       ; every 4th ring column to the zero page (part of the delay)
        nop                             ; 5 cycles (the measured 352 layout : 43 COPYR entries, DLY0 31)
        cmp #0                          ; (2 cycles : ldx p_ph takes one more than ldx #8 did)
        ldx p_ph                        ; phase delay (8 : the measured layout ; CTRL + F5 / F7 : 5 cycles a step)
@ph:    dex
        bne @ph
        ldx zr_dly
        beq @d1
@d0:    dex
        sta zr_t
        bne @d0
@d1:    jsr REND
        inc zr_ln
        inc zr_sr
        rts
        .segment "CODE"

; ---------------- input (inside the IRQ, after the picture) ----------------
input:  jsr mouse_read
        lda #$FF                        ; port 1 (wheel, buttons) before the keyboard matrix
        sta $DC00
        lda $DC01
        eor #$FF
        and #$1F
        tax
        and #$10
        sta m_btn
        txa
        eor #$FF
        sta zr_nact                     ; port 1 lines pulled low : not keys
        txa
        cmp zr_wp
        beq @kb
        sta zr_wp
        cmp #4
        bne @w8
        dec m_whl                       ; wheel up
        jmp @kb
@w8:    cmp #8
        bne @kb
        inc m_whl                       ; wheel down
@kb:    lda $02E0                       ; test hook : a key written over the REST API (index + 1, modifiers at $02E1)
        beq @kn
        ldy $02E1
        sec
        sbc #1
        jsr @kq
        lda #0
        sta $02E0
@kn:    ldx #7                          ; the matrix : kmat[column] = pressed rows
@sc:    lda colsel,x
        sta $DC00
        lda $DC01
        eor #$FF
        and zr_nact
        sta kmat,x
        dex
        bpl @sc
        lda #$7F                        ; POT lines to port 1 (mouse) for the next frame
        sta $DC00
        lda #0
        sta zr_k
        lda kmat+1                      ; left shift (1,7)
        and #$80
        bne @sh
        lda kmat+6                      ; right shift (6,4)
        and #$10
        beq @nsh
@sh:    lda #1
        sta zr_k
@nsh:   lda kmat+7                      ; C= (7,5)
        and #$20
        beq @nc
        lda zr_k
        ora #2
        sta zr_k
@nc:    lda kmat+7                      ; CTRL (7,2)
        and #$04
        beq @nt
        lda zr_k
        ora #4
        sta zr_k
@nt:    lda zr_k
        sta k_mods
        lda kmat+1
        and #$7F
        sta kmat+1
        lda kmat+6
        and #$EF
        sta kmat+6
        lda kmat+7
        and #$DB
        sta kmat+7
        ldx #7                          ; (fix70 : KMNEW = the keys pressed since the last frame, before kmat in the
@nf:    lda kprev,x                     ; scan : typing fast, the next key goes down before the last one is up ; the
        eor #$FF                        ; first pressed key in the matrix's order waited for the other's release)
        and kmat,x
        sta KMNEW,x
        lda kmat,x
        sta kprev,x
        dex
        bpl @nf
        inx                             ; the first new key, else the first pressed key
@fk:    lda KMNEW,x
        bne @got
        inx
        cpx #16
        bne @fk
        lda #$FF
        sta k_held                      ; (26f-U : CTRL alone, released : Tab as CTRL+I)
        lda k_mods
        beq @rel
        cmp #4
        bne @sp
        lda m_btn
        bne @sp
        lda ct_s                        ; CTRL alone : armed (0 -> 1 ; spoiled stays)
        bne @x
        inc ct_s
        rts
@rel:   lda ct_s
        ldx #0
        stx ct_s
        cmp #1
        bne @x
        lda #4
        sta k_mods
        lda #33                         ; (I)
        bne @eq2
@got:   jsr @sp
        ldy #0
@bt:    lsr
        bcs @bi
        iny
        bne @bt
@bi:    sty zr_t
        lda k_held                      ; $FE : keys held from before (back from the classic) count only after a release
        cmp #$FE
        beq @x
        txa
        asl
        asl
        asl
        ora zr_t
        and #$3F
        cmp k_held
        beq @rep
        cpx #8                          ; (fix70 : not a new key : an older one still held, no repeat, not entered again)
        bcc @nw
        lda #$FD
        sta k_held
        rts
@nw:    sta k_held
        lda #12                         ; first repeat after 12 frames
        sta k_rpt
        bne @enq
@rep:   dec k_rpt
        bne @x
        lda #2                          ; then every 2 frames, and only when the queue is empty (KERNAL-like)
        sta k_rpt
        lda kq_t
        cmp kq_h
        bne @x
@enq:   lda k_held
@eq2:   ldy k_mods
@kq:    ldx kq_t                        ; the key A, modifiers Y into the queue
        sta KEYQ,x
        tya
        sta KEYQ+KQN,x
        inx
        txa
        and #KQN-1
        cmp kq_h
        beq @x                          ; queue full : the key is dropped
        sta kq_t
@x:     rts
@sp:    sec                             ; CTRL with another key, a button or a modifier : no Tab
        ror ct_s
        rts
ct_s:   .byte 0

colsel: .byte $FE, $FD, $FB, $F7, $EF, $DF, $BF, $7F

; 1351 mouse : POT X / Y deltas (7 bits, the lowest bit is noise)
mouse_read:
        lda $D419
        tax
        sec
        sbc zr_px
        stx zr_px
        jsr potd
        clc
        adc m_x
        sta m_x
        lda zr_u
        adc m_x+1
        sta m_x+1
        bpl @x1
        lda #0
        sta m_x
        sta m_x+1
@x1:    lda m_x+1                       ; x <= SW-1
        cmp #>(SW-1)
        bcc @x2
        bne @x3
        lda m_x
        cmp #<(SW-1)
        bcc @x2
@x3:    lda #<(SW-1)
        sta m_x
        lda #>(SW-1)
        sta m_x+1
@x2:    lda $D41A
        tax
        sec
        sbc zr_py
        stx zr_py
        jsr potd
        sta zr_t                        ; y grows downwards : m_y - delta, kept in 0..255
        lda m_y
        sec
        sbc zr_t
        sta zr_t
        lda #0
        sbc zr_u
        bmi @yz
        bne @ym
        lda zr_t
        .byte $2C                       ; (bit abs : skips the next lda)
@ym:    lda #255
        .byte $2C
@yz:    lda #0
        sta m_y
        rts
; POT delta (A = new - old) -> A = signed delta, zr_u = sign extension
potd:   and #$7F
        cmp #$40                        ; (C = 1 : negative, rotated into bit 7)
        ldx #0
        bcc @p
        ora #$80
        dex
@p:     ror
        stx zr_u
        rts

; ---------------- main code helpers ----------------
; wait for the next picture : returns at the start of the free time (raster ~284)
wait_frame:
        lda zr_frm
@w:     cmp zr_frm
        beq @w
        rts

; A = raster lines left before the next picture (0..53)

; REU DMA : r0 = C64 address, r1 (+t0 bank) = REU address, r2 = length (0 < len <= 65535), A = $90 stash / $91 fetch.
; The transfer is cut into 2 KB pieces, each started only when it ends before the next picture, and
; triggered by a write to $FF00 with $01 = $34, so the RAM under I/O ($D000-$DFFF) is reachable.
dma:    and #$01
        ora #$80                        ; execute on the $FF00 write
        sta dm_cmd
@ch:    lda r2+1                        ; piece = min(len, 2048)
        cmp #8
        bcc @sm
        lda #0
        sta dm_n
        lda #8
        sta dm_n+1
        bne @go
@sm:    sta dm_n+1
        lda r2
        sta dm_n
@go:    lda r1                          ; not across a 64 KB bank boundary
        clc
        adc dm_n
        lda r1+1
        adc dm_n+1
        bcc @nb0
        lda #0
        sec
        sbc r1
        sta dm_n
        lda #0
        sbc r1+1
        sta dm_n+1
@nb0:   lda dm_n+1                      ; lines needed : n/256 * 4 + 3 (stash and fetch alike : fix59 : the C64U moves
        asl                             ;  a byte a microsecond, 63 a line, not 128 : a longer move ran into the IRQ)
        asl                             ; (at most 8 * 4 : C = 0)
        adc #3
        sta dm_l
        lda dm_fast                     ; (a long move : no waiting for the free time)
        bne @ok
        jsr lines_left
        cmp dm_l
        bcs @ok
        sbc #2                          ; not enough (C = 0 : - 3) : a smaller piece that fits ((lines - 3) / 4 pages), else wait
        bcc @wf
        lsr
        lsr
        beq @wf
        cmp dm_n+1
        bcs @wf
        sta dm_n+1
        lda #0
        sta dm_n
        beq @ok
@wf:    jsr gl_wait
        bcs @ch
@ok:    io_on
        lda r0
        sta $DF02
        lda r0+1
        sta $DF03
        lda r1
        sta $DF04
        lda r1+1
        sta $DF05
        lda t0
        sta $DF06
        lda dm_n
        sta $DF07
        lda dm_n+1
        sta $DF08
        lda #0
        sta $DF0A
        lda dm_cmd
        sta $DF01
        io_off
        lda TRIG                        ; the transfer runs now (RAM view) ; the byte keeps its value
        sta TRIG
        lda r0                          ; advance
        clc
        adc dm_n
        sta r0
        lda r0+1
        adc dm_n+1
        sta r0+1
        lda r1
        clc
        adc dm_n
        sta r1
        lda r1+1
        adc dm_n+1
        sta r1+1
        bcc @nb
        inc t0
@nb:    lda r2
        sec
        sbc dm_n
        sta r2
        lda r2+1
        sbc dm_n+1
        sta r2+1
        ora r2
        beq *+5
        jmp @ch
        rts

; ---------------- generators (run once at start, from INIT) ----------------
        .segment "INIT"
; renderer : per column  ldx col,y (ring) / ldx zp (every 4th) / ldx col (fixed) ; stx $D020 ; lda NYB,x ; sta $D020
genrend:
        ldw p0, REND
        lda #0
        sta t0
@g:     ldx t0
        lda COLHI,x
        sta t1
        ldy #0
        lda t0
        and #3
        bne @nz
        lda #$A6                        ; ldx zp
        sta (p0),y
        iny
        lda t0
        lsr
        lsr
        clc
        adc #$90
        sta (p0),y
        iny
        bne @rest
@nz:    lda t0
        cmp #FIXC
        bcs @abs
        lda #$BE                        ; ldx abs,y
        bne @ab2
@abs:   lda #$AE                        ; ldx abs (operand patched per line)
@ab2:   sta (p0),y
        iny
        lda #0
        sta (p0),y
        iny
        lda t1
        sta (p0),y
        iny
@rest:  ldx #0
@r:     lda rtail,x
        sta (p0),y
        iny
        inx
        cpx #9
        bne @r
        tya
        clc
        adc p0
        sta p0
        bcc @nc
        inc p0+1
@nc:    inc t0
        lda t0
        cmp #COLS
        bne @g
        ldy #0
@e:     lda rend_end,y
        sta (p0),y
        iny
        cpy #7
        bne @e
        rts
rtail:  .byte $8E, $20, $D0, $BD, <NYB, >NYB, $8D, $20, $D0
rend_end: .byte $A9, C_BAND, $EA, $8D, $20, $D0, $60     ; lda #band ; nop ; sta $D020 ; rts : 8 cycles after the last pixel

; COPYR : the current row byte of the ring columns 0, 4, ... 164 to $90.. (Y = buffer row)
copygen:
        ldw p0, COPYR
        lda #0
        sta t0
@l:     ldx t0
        ldy #0
        lda #$B9                        ; lda abs,y
        sta (p0),y
        iny
        lda #0
        sta (p0),y
        iny
        lda COLHI,x
        sta (p0),y
        iny
        lda #$85                        ; sta zp
        sta (p0),y
        iny
        lda t0
        lsr
        lsr
        clc
        adc #$90
        sta (p0),y
        lda p0
        clc
        adc #5
        sta p0
        bcc @n
        inc p0+1
@n:     lda t0
        clc
        adc #4
        sta t0
        cmp #FIXC
        bcc @l
        ldy #0
        lda #$60
        sta (p0),y
        rts

; column -> page : 0-7 at $E0-$E7, 8-175 at $18-$BF ; the nibble table
mk_tables:
        ldx #0
@ch:    txa
        cmp #8
        bcs @c8
        adc #$E0
        bne @cs
@c8:    clc
        adc #$10
@cs:    sta COLHI,x
        inx
        cpx #COLS
        bne @ch
        ldx #0
@nb:    txa
        lsr
        lsr
        lsr
        lsr
        sta NYB,x
        inx
        bne @nb
        rts
        .segment "CODE"
