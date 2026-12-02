; Upic teszt (Aleksi Eeben technikaja, a leiras alapjan sajat kod) : 384x256, 16 szin, oszlopfolytonos puffer, gyuruspuffer-gorgetes.
; Csak C64 Ultimate-en (64 MHz, PAL). Billentyuk : 1-4 gorgetesi sebesseg (1 = all), SPACE = kilepes (ujrainditas).
FIRST   = 28            ; az elso megjelenitett raszter-sor (hangolando)
ROWS    = 256
DLY0    = 58            ; a sor eleji kesleltetes kezdoerteke (pixel), a +/- billentyuk hangoljak
REND    = $E800         ; a generalt kirajzolo
NYB     = $F200         ; nyb[i] = i >> 4
RTI_AT  = $E7F0
BORDER  = 15
zp_t    = $FB
zp_n    = $FC
zp_s    = $FD
zp_d    = $02
zp_c    = $04
zp_h    = $05
zp_row0 = $06
zp_spd  = $07
zp_acc  = $08
zp_ln   = $09
zp_cnt  = $0A
zp_dly  = $0B
zp_dbn  = $0C
zp_k    = $0D
zp_frac = $0E
zp_tgt  = $10
zp_cl   = $11
zp_cx   = $12
zp_wh   = $13
zp_p    = $14
zp_i    = $16
zp_nact = $17
zp_wp   = $18
zp_ck   = $19
zp_cp   = $1A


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
@w:     lda #$8F                        ; 64 MHz kerese (a vegleges beallitas a kirajzolas elott is megtortenik)
        sta $D031
        lda $A2                         ; ~6 masodperc varakozas : a gep indulas utan egy ideig 1 MHz-en jar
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
        ; RTI a vektoroknak
        lda #$40
        sta RTI_AT
        lda #<RTI_AT
        sta $FFFA
        sta $FFFE
        lda #>RTI_AT
        sta $FFFB
        sta $FFFF
        ; oszlop 0-7 a $E000-re
        lda #<c07
        sta zp_s
        lda #>c07
        sta zp_s+1
        lda #0
        sta zp_d
        lda #$E0
        sta zp_d+1
        ldy #0
        ldx #8
@cp:    lda (zp_s),y
        sta (zp_d),y
        iny
        bne @cp
        inc zp_s+1
        inc zp_d+1
        dex
        bne @cp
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
        adc #($18 - 8)
@st:    sta zp_h
        ldy #0
        lda #$BE                        ; ldx abs,y
        sta (zp_d),y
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
        lda #$EA                        ; 2 NOP (nelkul a 383. pixel elveszik)
        sta (zp_d),y
        iny
        sta (zp_d),y
        iny
        lda #$A9                        ; lda #BORDER
        sta (zp_d),y
        iny
        lda #BORDER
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
        iny
        lda #$60                        ; rts
        sta (zp_d),y
        ; kep ki
        lda #$0B                        ; DEN = 0
        sta $D011
        lda #0
        sta zp_row0
        lda #0
        sta zp_spd
        sta zp_acc
        sta zp_dbn
        sta zp_frac
        sta zp_tgt
        sta zp_wh
        sta zp_ck
        sta zp_cp
        sta zp_wp
        lda #DLY0
        sta zp_dly
        lda #10
        sta zp_cl
        sta zp_cx
        jsr curflip
frame:
@f1:    lda $D011                       ; keretvarakozas : a (27-es) sor ELOTT
        bmi @f1
        lda $D012
        cmp #FIRST-1
        bne @f1
        ldy zp_row0
        lda #FIRST
        sta zp_ln
        lda #<ROWS
        sta zp_cnt
row:    lda $D012
        cmp zp_ln
        bne row
        lda #$80                        ; a turbo ujraszinkronizalasa
        sta $D031
        lda #$8F
        sta $D031
        ldx zp_dly
        beq @d1
@d0:    dex                             ; 8 ciklus / iteracio = 1 pixel
        sta zp_t                        ; (3 ciklus, a zaszlokat nem erinti)
        bne @d0
@d1:
        jsr REND
        inc zp_ln
        iny
        dec zp_cnt
        bne row
        ; ---- szabad ido : billentyuk, gorgetes
        lda zp_dbn
        beq @kk
        dec zp_dbn
@kk:    lda #0
        sta zp_cp
        lda #$FF                        ; port 1 (egergorgo, joystick) a billentyuolvasas ELOTT : aktiv vonalak
        sta $DC00
        lda $DC01
        eor #$FF
        and #$1F
        tax
        eor #$FF
        sta zp_nact                     ; a nem lehuzott vonalak : csak ezeken lehet billentyu
        txa
        cmp zp_wp                       ; elvaltas : csak az uj impulzus szamit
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
        ldy zp_ck                       ; elso lenyomas : 1 sor ; tartva 12 kocka utan ismetlodik
        beq @cgo
        cpy #12
        bcc @kn
@cgo:   cmp #11
        beq @cu
        cmp #12
        beq @cd
        jsr shiftdn                     ; 13 : kurzor le/fel (SHIFT = fel)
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
@c1:    lda #$FF
        sta $DC00
        lda zp_wh                       ; egergorgo : 1 = fel, 2 = le, 3 sor / bemeneti jel
        beq @nwh
        pha
        lda #0
        sta zp_wh
        sta zp_spd
        lda zp_tgt
        sec
        sbc zp_row0
        bpl @wp
        eor #$FF
        clc
        adc #1
@wp:    cmp #72
        bcs @wskip
        pla
        and #1
        beq @wdn
        lda zp_tgt
        sec
        sbc #24
        sta zp_tgt
        jmp @nwh
@wdn:   lda zp_tgt
        clc
        adc #24
        sta zp_tgt
        jmp @nwh
@wskip: pla
@nwh:
        ; a folyamatos gorgetes (1-8) : acc += sebesseg (1/16 sor / kocka), a tort felett lepes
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
        adc zp_row0
        sta zp_row0
        sta zp_tgt
        lda zp_frac
        and #15
        sta zp_frac
@nr:    ; lepes a cel fele (kurzor / gorgo) : 1 sor/kocka, nagyobb tavolsagnal 2-3
        lda zp_tgt
        sec
        sbc zp_row0
        beq @done
        bmi @neg
        ldx #1
        cmp #17
        bcc @ap
        inx
        cmp #41
        bcc @ap
        inx
@ap:    txa
        clc
        adc zp_row0
        sta zp_row0
        jmp @done
@neg:   eor #$FF
        clc
        adc #1
        ldx #1
        cmp #17
        bcc @an
        inx
        cmp #41
        bcc @an
        inx
@an:    stx zp_t
        lda zp_row0
        sec
        sbc zp_t
        sta zp_row0
@done:  jmp frame

; ---- kurzor : a 8x8-as cella (4 bajtoszlop x 8 sor) invertalasa a pufferben
curflip:
        lda zp_cl
        asl
        asl
        asl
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
; carry set : a cel mar legalabb 16 sorral elorebb jar (nem teszunk ujabb lepest)
canmove:
        lda zp_tgt
        sec
        sbc zp_row0
        bpl @p
        eor #$FF
        clc
        adc #1
@p:     cmp #9
        rts
cup:    jsr canmove
        bcs @x
        lda #0
        sta zp_spd
        jsr curflip
        dec zp_cl
        lda zp_cl
        and #31
        sta zp_cl
        jsr curflip
        jsr scrpos
        cmp #3
        bcs @x
        lda zp_tgt
        sec
        sbc #8
        sta zp_tgt
@x:     rts
cdown:  jsr canmove
        bcs @x
        lda #0
        sta zp_spd
        jsr curflip
        inc zp_cl
        lda zp_cl
        and #31
        sta zp_cl
        jsr curflip
        jsr scrpos
        cmp #29
        bcc @x
        lda zp_tgt
        clc
        adc #8
        sta zp_tgt
@x:     rts
scrpos: lda zp_cl                       ; a kurzor kepernyo-sora (0-31) a cel gorgetesnel
        asl
        asl
        asl
        sec
        sbc zp_tgt
        lsr
        lsr
        lsr
        rts
shiftdn:                                ; carry set : SHIFT lenyomva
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
spdtab: .byte 0, 2, 4, 8, 12, 16, 24, 32   ; 1/16 sor / kocka

msg:    .byte "UPIC TEST - INDUL 6 MP MULVA", 13
        .byte "CRSR/W/S = KURZOR, EGERGORGO, 1-8 = SEBESSEG", 13, 0

        .segment "COLS07"
c07:    .incbin "cols07.bin"
        .segment "COLS8"
        .incbin "cols8.bin"
