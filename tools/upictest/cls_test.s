; proba-"klasszikus" program : allapotkepernyo (mit csinal, meddig), hivasszamlalo (megmarad a hivasok kozott) ; kep a $0801-en, belepes $080D
        .org $0801
        .res 12, 0
first:  lda #0                  ; az elso belepes (a cc65 indito helyett)
        sta cnt
reent:  jsr $FF84               ; IOINIT
        jsr $FF8A               ; RESTOR (a KERNAL-vektorok : ez utan hivhato barmi)
        jsr $FFCC               ; CLRCHN
        lda #4
        sta $0288               ; a kepernyo lapja (a RAMTAS allitana, azt nem hivjuk : torolne a RAM-ot)
        jsr $FF81               ; CINT
        lda #0
        sta $C6                 ; billentyuzet-puffer uritese
        cli
        inc cnt
        lda #147
        jsr $FFD2
        ldx #0
@m:     lda msg,x
        beq @n
        jsr $FFD2
        inx
        bne @m
@n:     lda cnt                 ; hivasszam (1 jegy)
        clc
        adc #'0'
        jsr $FFD2
        lda #13
        jsr $FFD2
        lda #13
        jsr $FFD2
        ldx #0
@w:     lda msg2,x
        beq @b
        jsr $FFD2
        inx
        bne @w
@b:     ldy #0                  ; folyamatjelzo : 40 lepes
@p:     lda #$A0                ; teli cella a 12. soron
        sta $0400+40*8,y
        lda #5
        sta $D800+40*8,y
        lda $A2
@d:     cmp $A2
        beq @d
        iny
        cpy #40
        bne @p
@k:     jsr $FFE4
        beq @k
        lda cnt
        sta $01BF
        lda #<reent
        sta $0106
        lda #>reent
        sta $0107
        jmp $0103
cnt:    .byte 0
msg:    .byte "PLUME - PARANCS FUTAS",13,13,"MENTES, HIVAS: ",0
msg2:   .byte "ALLAPOT:",0
