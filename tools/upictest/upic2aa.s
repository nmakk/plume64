; Upic teszt 2 : rogzitett sávok, gorgetosav, szoftveres egermutato, kurzor, allapotsor. Csak C64 Ultimate (64 MHz, PAL).
; Billentyuk : CRSR / W / S = kurzor, 1-8 = folyamatos gorgetes, +/- = vizszintes igazitas, SPACE = kilepes. Egergorgo, egerhuzas a gorgetosavon.
FIRST   = 28
DLY0    = 58
REND    = $E800
NYB     = $F200
RTI_AT  = $E7F0
SAVEBUF = $0200
VMAX    = 1120                  ; a gorgetes vege (sor-egysegben) : 28 + 140 sor
        .ifndef BORDER
BORDER  = 15
        .endif
        .ifndef PAPERB
PAPERB  = $FF
        .endif
        .ifndef CURX
CURX    = $FF
        .endif
DOCL    = 168                   ; a "dokumentum" sorainak szama

zp_t    = $FB
zp_u    = $FC
zp_s    = $FD
zp_d    = $02
zp_c    = $04
zp_h    = $05
zp_spd  = $07
zp_acc  = $08
zp_ln   = $09
zp_cnt  = $0A
zp_dly  = $0B
zp_dbn  = $0C
zp_k    = $0D
zp_frac = $0E
zp_vp   = $20
zp_vt   = $22
zp_r0   = $24
zp_s16  = $25
zp_sr   = $26
zp_cl   = $27
zp_cx   = $28
zp_p    = $29
zp_i    = $2B
zp_wh   = $2C
zp_wp   = $2D
zp_nact = $2E
zp_ck   = $2F
zp_cp   = $30
zp_mx   = $31
zp_my   = $33
zp_px   = $34
zp_py   = $35
zp_btn  = $36
zp_tp   = $37
zp_dl   = $38
zp_br   = $39
zp_sg   = $3A
zp_ns3  = $3B
zp_pr   = $3C
zp_sr2  = $3D
zp_xm   = $3E
zp_wm   = $3F
zp_cc   = $40
zp_xl   = $41
zp_xh   = $42
zp_col  = $43
zp_e    = $44
zp_f    = $45
zp_clr  = $46
zp_n    = $47

        .segment "LOADADDR"
        .word $0801
        .segment "CODE"
        .word nxt
        .word 10
        .byte $9E, "2061", 0
nxt:    .word 0
start:                                  ; $080D
        lda #147
        jsr $FFD2
        ldx #0
@m:     lda msg,x
        beq @w
        jsr $FFD2
        inx
        bne @m
@w:     lda #$8F
        sta $D031
        lda $A2                         ; ~6 masodperc : a gep indulas utan egy ideig 1 MHz-en jar
        sta zp_t
        lda #0
        sta zp_n
@l:     lda $A2
        cmp zp_t
        beq @l
        sta zp_t
        inc zp_n
        lda zp_n
        cmp #250
        bne @l
        sei
        lda #$7F
        sta $DC0D
        sta $DD0D
        lda $DC0D
        lda $DD0D
        lda #0
        sta $D01A
        lda #$35
        sta $01
        lda #$7F                        ; POT-vonalak a 1-es porthoz (egér)
        sta $DC00
        lda #$40
        sta RTI_AT
        lda #<RTI_AT
        sta $FFFA
        sta $FFFE
        lda #>RTI_AT
        sta $FFFB
        sta $FFFF
        ; oszlop 0-7 ($E000) : sav / papir / sav
        lda #0
        sta zp_d
        lda #$E0
        sta zp_d+1
        ldx #8
@fc:    ldy #0
        lda #$BB
@f1:    sta (zp_d),y
        iny
        cpy #16
        bne @f1
        lda #PAPERB
@f2:    sta (zp_d),y
        iny
        cpy #240
        bne @f2
        lda #$BB
@f3:    sta (zp_d),y
        iny
        bne @f3
        inc zp_d+1
        dex
        bne @fc
        ; nyb tabla
        ldx #0
@nb:    txa
        lsr
        lsr
        lsr
        lsr
        sta NYB,x
        inx
        bne @nb
        ; a kirajzolo generalasa
        lda #<REND
        sta zp_d
        lda #>REND
        sta zp_d+1
        lda #0
        sta zp_c
@g:     lda zp_c
        cmp #8
        bcs @hi
        clc
        adc #$E0
        bne @st
@hi:    clc
        adc #$10
@st:    sta zp_h
        ldy #0
        lda zp_c
        cmp #188
        lda #$BE                        ; ldx abs,y (gyuru)
        bcc @op
        lda #$AE                        ; ldx abs (a gorgetosav oszlopai : fix sor, soronkent patchelve)
@op:    sta (zp_d),y
        iny
        lda #0
        sta (zp_d),y
        iny
        lda zp_h
        sta (zp_d),y
        iny
        lda #$8E                        ; stx $D020
        sta (zp_d),y
        iny
        lda #$20
        sta (zp_d),y
        iny
        lda #$D0
        sta (zp_d),y
        iny
        lda #$BD                        ; lda nyb,x
        sta (zp_d),y
        iny
        lda #<NYB
        sta (zp_d),y
        iny
        lda #>NYB
        sta (zp_d),y
        iny
        lda #$8D                        ; sta $D020
        sta (zp_d),y
        iny
        lda #$20
        sta (zp_d),y
        iny
        lda #$D0
        sta (zp_d),y
        lda zp_d
        clc
        adc #12
        sta zp_d
        bcc @nc
        inc zp_d+1
@nc:    inc zp_c
        lda zp_c
        cmp #192
        bne @g
        ldy #0
        lda #$EA
        sta (zp_d),y
        iny
        sta (zp_d),y
        iny
        lda #$A9
        sta (zp_d),y
        iny
        lda #BORDER
        sta (zp_d),y
        iny
        lda #$8D
        sta (zp_d),y
        iny
        lda #$20
        sta (zp_d),y
        iny
        lda #$D0
        sta (zp_d),y
        iny
        lda #$60
        sta (zp_d),y
        ; allapot
        lda #0
        sta zp_vp
        sta zp_vp+1
        sta zp_vt
        sta zp_vt+1
        sta zp_spd
        sta zp_acc
        sta zp_dbn
        sta zp_frac
        sta zp_wh
        sta zp_wp
        sta zp_ck
        sta zp_cp
        sta zp_ns3
        sta zp_btn
        lda #$FF
        sta zp_tp
        sta zp_dl
        lda #DLY0
        sta zp_dly
        lda #10
        sta zp_cl
        sta zp_cx
        lda #<192
        sta zp_mx
        lda #0
        sta zp_mx+1
        lda #128
        sta zp_my
        lda $D419
        sta zp_px
        lda $D41A
        sta zp_py
        jsr curflip
        lda #$0B                        ; DEN = 0
        sta $D011
frame:
@f1:    lda $D011
        bmi @f1
        lda $D012
        cmp #FIRST-1
        bne @f1
        lda #FIRST
        sta zp_ln
        lda #0
        sta zp_sr
        ldy #0                          ; felso sav : 0-15
@t:     jsr doline
        iny
        cpy #16
        bne @t
        ldy zp_s16                      ; gyuru, 1. szakasz
@m1:    jsr doline
        iny
        cpy #240
        bne @m1
        ldy #16                         ; gyuru, 2. szakasz
        cpy zp_s16
        beq @m2e
@m2:    jsr doline
        iny
        cpy zp_s16
        bne @m2
@m2e:   ldy #240                        ; also sav : 240-255
@b:     jsr doline
        iny
        bne @b
        jmp free

doline:
        lda zp_sr                       ; a fix oszlopok (gorgetosav) sora = a kepernyosor
        sta REND+1+12*188
        sta REND+1+12*189
        sta REND+1+12*190
        sta REND+1+12*191
@w:     lda $D012
        cmp zp_ln
        bne @w
        lda #$80
        sta $D031
        lda #$8F
        sta $D031
        ldx zp_dly
        beq @d1
@d0:    dex
        sta zp_t
        bne @d0
@d1:    jsr REND
        inc zp_ln
        inc zp_sr
        rts

; ======================= szabad ido =======================
free:
        jsr ptr_erase
        jsr mouse_read
        lda #0
        sta zp_cp
        lda zp_dbn
        beq @kk
        dec zp_dbn
@kk:    lda #$FF                        ; port 1 (gorgo, gombok) a billentyuolvasas ELOTT
        sta $DC00
        lda $DC01
        eor #$FF
        and #$1F
        tax
        and #$10
        sta zp_btn
        txa
        eor #$FF
        sta zp_nact
        txa
        cmp zp_wp
        beq @wsame
        sta zp_wp
        cmp #4
        bne @w8
        lda zp_wh
        ora #1
        sta zp_wh
        bne @wsame
@w8:    cmp #8
        bne @wsame
        lda zp_wh
        ora #2
        sta zp_wh
@wsame: ldx #0
@ks:    stx zp_k
        lda keytab,x
        sta $DC00
        lda $DC01
        eor #$FF
        and keytab+1,x
        and zp_nact
        beq @kn
        lda keytab+2,x
        cmp #8
        bcc @spd
        beq @qt
        cmp #11
        bcs @cur
        ldy zp_dbn
        bne @kn
        ldy #5
        sty zp_dbn
        cmp #9
        beq @inc
        jmp @dec
@cur:   ldy #1
        sty zp_cp
        ldy zp_ck
        beq @cgo
        cpy #12
        bcc @kn
@cgo:   cmp #11
        beq @cu
        cmp #12
        beq @cd
        jsr shiftdn
        bcs @cu
@cd:    jsr cdown
        jmp @kn
@cu:    jsr cup
        jmp @kn
@inc:   inc zp_dly
        jmp @kn
@dec:   dec zp_dly
        jmp @kn
@qt:    jmp quit
@spd:   tay
        lda spdtab,y
        sta zp_spd
@kn:    ldx zp_k
        inx
        inx
        inx
        stx zp_k
        cpx #42
        bcc @ks
        lda zp_cp
        beq @c0
        lda zp_ck
        cmp #255
        beq @c1
        inc zp_ck
        bne @c1
@c0:    lda #0
        sta zp_ck
@c1:    lda zp_wh                       ; egergorgo : 1 = fel, 2 = le
        beq @nwh
        pha
        lda #0
        sta zp_wh
        sta zp_spd
        pla
        and #1
        beq @wdn
        lda zp_vt
        sec
        sbc #24
        sta zp_vt
        lda zp_vt+1
        sbc #0
        sta zp_vt+1
        jmp @wcl
@wdn:   lda zp_vt
        clc
        adc #24
        sta zp_vt
        bcc @wcl
        inc zp_vt+1
@wcl:   jsr clampvt
@nwh:   ; gorgetosav : bal gomb + az egermutato a savban (x >= 376) -> a fogo koveti
        lda zp_btn
        beq @nbj
        lda zp_mx+1
        beq @nbj
        lda zp_mx
        cmp #(376-256)
        bcs @bar
@nbj:   jmp @nb
@bar:
        lda zp_my
        sec
        sbc #32
        bcs @t1
        lda #0
@t1:    cmp #193
        bcc @t2
        lda #192
@t2:    sta zp_e                        ; t = 0..192
        lda #0
        sta zp_f
        sta zp_spd
        ; vt = t * 93 / 16  (16 bites)
        lda zp_e
        sta zp_t
        lda #0
        sta zp_u                        ; (u:t) = t
        ldx #6
@s64:   asl zp_t
        rol zp_u
        dex
        bne @s64                        ; t*64
        lda zp_t
        sta zp_vt
        lda zp_u
        sta zp_vt+1
        lda zp_e                        ; + t*16
        sta zp_t
        lda #0
        sta zp_u
        ldx #4
@s16:   asl zp_t
        rol zp_u
        dex
        bne @s16
        lda zp_vt
        clc
        adc zp_t
        sta zp_vt
        lda zp_vt+1
        adc zp_u
        sta zp_vt+1
        lda zp_e                        ; + t*8 + t*4 + t*1 = t*13
        sta zp_t
        lda #0
        sta zp_u
        asl zp_t
        rol zp_u
        asl zp_t
        rol zp_u                        ; t*4
        lda zp_vt
        clc
        adc zp_t
        sta zp_vt
        lda zp_vt+1
        adc zp_u
        sta zp_vt+1
        asl zp_t
        rol zp_u                        ; t*8
        lda zp_vt
        clc
        adc zp_t
        sta zp_vt
        lda zp_vt+1
        adc zp_u
        sta zp_vt+1
        lda zp_vt                       ; + t
        clc
        adc zp_e
        sta zp_vt
        bcc @sh
        inc zp_vt+1
@sh:    ldx #4                          ; / 16
@d16:   lsr zp_vt+1
        ror zp_vt
        dex
        bne @d16
        jsr clampvt
@nb:    ; folyamatos gorgetes (1-8)
        lda zp_frac
        clc
        adc zp_spd
        sta zp_frac
        lsr
        lsr
        lsr
        lsr
        beq @nr
        clc
        adc zp_vt
        sta zp_vt
        bcc @ar
        inc zp_vt+1
@ar:    lda zp_frac
        and #15
        sta zp_frac
        jsr clampvt
@nr:    jsr diffabs                     ; lepes a cel fele
        lda zp_t
        ora zp_u
        beq @done
        ldx #1
        lda zp_u
        bne @big
        lda zp_t
        cmp #17
        bcc @go
        inx
        cmp #41
        bcc @go
        ldx #4
        cmp #121
        bcc @go
@big:   ldx #8
@go:    stx zp_t
        lda zp_sg
        bne @back
        lda zp_vp
        clc
        adc zp_t
        sta zp_vp
        bcc @done
        inc zp_vp+1
        jmp @done
@back:  lda zp_vp
        sec
        sbc zp_t
        sta zp_vp
        bcs @done
        dec zp_vp+1
@done:  ; row0 = vp mod 224
        lda zp_vp
        ldx zp_vp+1
@mm:    cpx #0
        bne @sb
        cmp #224
        bcc @md
@sb:    sec
        sbc #224
        bcs @mm
        dex
        jmp @mm
@md:    sta zp_r0
        clc
        adc #16
        sta zp_s16
        jsr thumb
        jsr digits
        jsr ptr_draw
        lda #$7F
        sta $DC00
        jmp frame

; ---- a gorgetes celja es a jelenlegi hely kulonbsege : |vt - vp| -> (u:t), sg = 1 ha negativ
diffabs:
        lda zp_vt
        sec
        sbc zp_vp
        sta zp_t
        lda zp_vt+1
        sbc zp_vp+1
        sta zp_u
        lda #0
        sta zp_sg
        lda zp_u
        bpl @x
        inc zp_sg
        lda #0
        sec
        sbc zp_t
        sta zp_t
        lda #0
        sbc zp_u
        sta zp_u
@x:     rts

clampvt:
        lda zp_vt+1
        bmi @z
        cmp #>VMAX
        bcc @ok
        bne @max
        lda zp_vt
        cmp #<VMAX+1
        bcc @ok
@max:   lda #<VMAX
        sta zp_vt
        lda #>VMAX
        sta zp_vt+1
@ok:    rts
@z:     lda #0
        sta zp_vt
        sta zp_vt+1
        rts

; ---- kurzor : a 8x8 cella invertalasa (4 bajtoszlop x 8 sor), a gyuru sora = cl mod 28
curflip:
        lda zp_cl
@m:     cmp #28
        bcc @d
        sbc #28
        bcs @m
@d:     asl
        asl
        asl
        clc
        adc #16
        sta zp_p
        lda zp_cx
        asl
        asl
        clc
        adc #8
        sta zp_i
        ldx #4
@c:     lda zp_i
        cmp #8
        bcs @h
        clc
        adc #$E0
        bne @s
@h:     clc
        adc #$10
@s:     sta zp_p+1
        ldy #0
@r:     lda (zp_p),y
        eor #$FF
        sta (zp_p),y
        iny
        cpy #8
        bne @r
        inc zp_i
        dex
        bne @c
        rts

canmove:
        jsr diffabs
        lda zp_u
        bne @b
        lda zp_t
        cmp #9
        rts
@b:     sec
        rts

; a kurzor sora * 8 - vt -> (u:t)
curdiff:
        lda zp_cl
        sta zp_t
        lda #0
        sta zp_u
        asl zp_t
        rol zp_u
        asl zp_t
        rol zp_u
        asl zp_t
        rol zp_u
        lda zp_t
        sec
        sbc zp_vt
        sta zp_t
        lda zp_u
        sbc zp_vt+1
        sta zp_u
        rts

cup:    lda zp_cl
        beq @x
        jsr canmove
        bcs @x
        lda #0
        sta zp_spd
        jsr curflip
        dec zp_cl
        jsr curflip
        jsr curdiff
        lda zp_u
        bmi @mv
        bne @x
        lda zp_t
        cmp #24
        bcs @x
@mv:    lda zp_vt
        sec
        sbc #8
        sta zp_vt
        lda zp_vt+1
        sbc #0
        sta zp_vt+1
        jsr clampvt
@x:     rts
cdown:  lda zp_cl
        cmp #DOCL-1
        bcs @x
        jsr canmove
        bcs @x
        lda #0
        sta zp_spd
        jsr curflip
        inc zp_cl
        jsr curflip
        jsr curdiff
        lda zp_u
        bmi @x
        bne @mv
        lda zp_t
        cmp #200
        bcc @x
@mv:    lda zp_vt
        clc
        adc #8
        sta zp_vt
        bcc @cl
        inc zp_vt+1
@cl:    jsr clampvt
@x:     rts

shiftdn:
        lda #$FD
        sta $DC00
        lda $DC01
        and #$80
        beq @y
        lda #$BF
        sta $DC00
        lda $DC01
        and #$10
        beq @y
        clc
        rts
@y:     sec
        rts

; ---- gorgetosav fogoja : t = vp*11/64 (0..192), 32 sor magas
thumb:
        lda zp_vp
        sta zp_t
        lda zp_vp+1
        sta zp_u                        ; (u:t) = vp
        sta zp_f
        lda zp_vp
        sta zp_e                        ; (f:e) = vp
        asl zp_e
        rol zp_f                        ; vp*2
        lda zp_t
        clc
        adc zp_e
        sta zp_t
        lda zp_u
        adc zp_f
        sta zp_u                        ; vp*3
        asl zp_e
        rol zp_f
        asl zp_e
        rol zp_f                        ; vp*8
        lda zp_t
        clc
        adc zp_e
        sta zp_t
        lda zp_u
        adc zp_f
        sta zp_u                        ; vp*11
        ldx #6
@s:     lsr zp_u
        ror zp_t
        dex
        bne @s
        lda zp_t                        ; t = 0..192
        cmp #193
        bcc @ok
        lda #192
@ok:    cmp zp_tp
        beq @r
        pha
        lda zp_tp                       ; regi fogo torlese
        cmp #$FF
        beq @nr
        ldx #0                          ; track
        jsr thfill
@nr:    pla
        sta zp_tp
        ldx #1                          ; fogo
        jsr thfill
@r:     rts
; X = 0 : track-bajtok, 1 : fogo (fekete) ; a sorok : 16 + tp .. +31
thfill: stx zp_f
        lda #0
        sta zp_p
        lda #$CC
        sta zp_p+1
        ldx #4
@c:     lda zp_tp
        clc
        adc #16
        tay
        lda #32
        sta zp_e
@r:     lda zp_f
        bne @bl
        lda #$CC                        ; track
        cpx #4
        bne @w
        lda #$C0                        ; az elso oszlop bal pixele fekete
        bne @w
@bl:    lda #$00
@w:     sta (zp_p),y
        iny
        dec zp_e
        bne @r
        inc zp_p+1
        dex
        bne @c
        rts

; ---- allapotsor : a kurzor sora (1-168), 3 szamjegy
digits:
        lda zp_cl
        cmp zp_dl
        beq @r
        sta zp_dl
        clc
        adc #1
        ldx #0                          ; szazasok
@h:     cmp #100
        bcc @hd
        sbc #100
        inx
        bne @h
@hd:    pha
        txa
        ldy #0
        jsr dgdraw
        pla
        ldx #0
@t:     cmp #10
        bcc @td
        sbc #10
        inx
        bne @t
@td:    pha
        txa
        ldy #1
        jsr dgdraw
        pla
        ldy #2
        jsr dgdraw
@r:     rts
; A = szamjegy, Y = pozicio (0-2) : 4 oszlop x 8 sor masolasa
dgdraw: sta zp_e
        sty zp_f
        lda #0
        sta zp_s+1
        lda zp_e                        ; * 32
        asl
        rol zp_s+1
        asl
        rol zp_s+1
        asl
        rol zp_s+1
        asl
        rol zp_s+1
        asl
        rol zp_s+1
        clc
        adc #<digtab
        sta zp_s
        lda zp_s+1
        adc #>digtab
        sta zp_s+1
        lda zp_f                        ; oszlop = 28 + 4*poz
        asl
        asl
        clc
        adc #28
        sta zp_i
        ldx #4
@c:     lda zp_i
        clc
        adc #$10
        sta zp_d+1
        lda #244
        sta zp_d
        ldy #0
@b:     lda (zp_s),y
        sta (zp_d),y
        iny
        cpy #8
        bne @b
        lda zp_s
        clc
        adc #8
        sta zp_s
        bcc @n
        inc zp_s+1
@n:     inc zp_i
        dex
        bne @c
        rts

; ======================= egér (1351, 1-es port) =======================
mouse_read:
        lda $D419                       ; X
        tax
        sec
        sbc zp_px
        stx zp_px
        and #$7F
        cmp #$40
        bcs @nx
        lsr
        jmp @ax
@nx:    ora #$80
        sec
        ror
        ora #$80
@ax:    jsr sext                        ; A = dx (elojeles) -> (u:t) = 16 bites
        lda zp_mx
        clc
        adc zp_t
        sta zp_mx
        lda zp_mx+1
        adc zp_u
        sta zp_mx+1
        bpl @xp
        lda #0
        sta zp_mx
        sta zp_mx+1
@xp:    lda zp_mx+1                     ; max 383
        cmp #2
        bcs @xm
        cmp #1
        bne @xo
        lda zp_mx
        cmp #$80
        bcc @xo
@xm:    lda #<383
        sta zp_mx
        lda #>383
        sta zp_mx+1
@xo:    lda $D41A                       ; Y
        tax
        sec
        sbc zp_py
        stx zp_py
        and #$7F
        cmp #$40
        bcs @ny
        lsr
        jmp @ay
@ny:    ora #$80
        sec
        ror
        ora #$80
@ay:    eor #$FF                        ; a Y iranya forditott (lent = no) : -dy
        clc
        adc #1
        jsr sext
        lda zp_my
        clc
        adc zp_t
        sta zp_t
        lda zp_u
        adc #0
        sta zp_u
        lda zp_u                        ; 16 bites eredmeny : (u:t)
        bmi @yz
        bne @ym
        lda zp_t
        sta zp_my
        rts
@ym:    lda #255
        sta zp_my
        rts
@yz:    lda #0
        sta zp_my
        rts
; A (elojeles bajt) -> (u:t) 16 bites
sext:   sta zp_t
        lda #0
        sta zp_u
        lda zp_t
        bpl @p
        lda #$FF
        sta zp_u
@p:     rts

; ======================= szoftveres egermutato =======================
ptr_erase:
@l:     lda zp_ns3
        beq @r
        sec
        sbc #3
        sta zp_ns3
        tax
        lda SAVEBUF,x
        sta zp_d
        lda SAVEBUF+1,x
        sta zp_d+1
        lda SAVEBUF+2,x
        ldy #0
        sta (zp_d),y
        jmp @l
@r:     rts

ptr_draw:
        lda #0
        sta zp_ns3
        sta zp_pr
@row:   lda zp_my
        clc
        adc zp_pr
        bcc @ok
        rts
@ok:    sta zp_sr2
        cmp #16                         ; a gyuru sora (a savokban a kepernyosor)
        bcc @fix
        cmp #240
        bcs @fix
        sec
        sbc #16
        clc
        adc zp_r0
        bcs @w1
        cmp #224
        bcc @w2
        sec
        sbc #224
        jmp @w2
@w1:    clc
        adc #32
@w2:    clc
        adc #16
        jmp @sb
@fix:   lda zp_sr2
@sb:    sta zp_br
        ldx zp_pr
        lda arrx,x
        sta zp_xm
        lda arrw,x
        sta zp_wm
        lda #0
        sta zp_cc
@col:   ldy #$FF
        asl zp_wm
        bcc @nw
        ldy #1
@nw:    asl zp_xm
        bcc @nk
        ldy #0
@nk:    cpy #$FF
        beq @next
        sty zp_clr
        lda zp_mx                       ; x = mx + c
        clc
        adc zp_cc
        sta zp_xl
        lda zp_mx+1
        adc #0
        sta zp_xh
        beq @xin
        lda zp_xl
        bmi @next                       ; x >= 384
@xin:   lda zp_xh
        lsr
        lda zp_xl
        ror                             ; oszlop = x >> 1
        sta zp_col
        cmp #8
        bcs @c8
        clc
        adc #$E0
        bne @hs
@c8:    clc
        adc #$10
@hs:    sta zp_d+1
        lda zp_col
        cmp #188
        lda zp_br
        bcc @rw
        lda zp_sr2                      ; fix oszlop : kepernyosor
@rw:    sta zp_d
        ldy #0
        ldx zp_ns3
        lda zp_d
        sta SAVEBUF,x
        lda zp_d+1
        sta SAVEBUF+1,x
        lda (zp_d),y
        sta SAVEBUF+2,x
        inx
        inx
        inx
        stx zp_ns3
        lda zp_xl
        and #1
        bne @odd
        lda (zp_d),y
        and #$F0
        ora zp_clr
        sta (zp_d),y
        jmp @next
@odd:   lda zp_clr
        asl
        asl
        asl
        asl
        sta zp_e
        lda (zp_d),y
        and #$0F
        ora zp_e
        sta (zp_d),y
@next:  inc zp_cc
        lda zp_cc
        cmp #8
        beq @cdn
        jmp @col
@cdn:   inc zp_pr
        lda zp_pr
        cmp #10
        beq @e
        jmp @row
@e:     rts

quit:   lda #$1B
        sta $D011
        lda #0
        sta $D031
        lda #$37
        sta $01
        jmp $FCE2

keytab:                                 ; oszlopvalaszto, maszk, kod
        .byte $7F, $01, 0               ; 1
        .byte $7F, $08, 1               ; 2
        .byte $FD, $01, 2               ; 3
        .byte $FD, $08, 3               ; 4
        .byte $FB, $01, 4               ; 5
        .byte $FB, $08, 5               ; 6
        .byte $F7, $01, 6               ; 7
        .byte $F7, $08, 7               ; 8
        .byte $7F, $10, 8               ; SPACE
        .byte $DF, $01, 9               ; +
        .byte $DF, $08, 10              ; -
        .byte $FE, $80, 13              ; CRSR le/fel
        .byte $FD, $02, 11              ; W = kurzor fel
        .byte $FD, $20, 12              ; S = kurzor le
spdtab: .byte 0, 2, 4, 8, 12, 16, 24, 32
arrx:   .byte $80, $C0, $A0, $90, $88, $84, $82, $EC, $28, $18
arrw:   .byte $00, $00, $40, $60, $70, $78, $7C, $10, $10, $00

msg:    .byte "UPIC TEST 2 - INDUL 6 MP MULVA", 13
        .byte "CRSR/W/S, EGER, GORGO, SPACE = KI", 13, 0

digtab: .incbin "digits.bin"

        .segment "COLS8"
        .incbin "cols8aa.bin"
