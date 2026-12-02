; Kozos "csere" stub a $0100-on (a verem lapjanak legalja) (a verem lapjanak also resze : mindket program ugyanitt latja, a visszaallitas nem irja felul)
; $0100 swap_out : az egesz RAM az REU 1. bankjaba, a klasszikus program betoltese az REU 2. bankjabol, indulas
; $0103 swap_back: az REU 1. bankjabol vissza minden, ret a swap_out hivojahoz
CLS     = $0801
        .org $0100
        jmp swap_out            ; $0100
        jmp swap_back           ; $0103
swap_out:
        tsx
        stx sp_sv
        ldx #6*8
        lda #3*8
        bne run
swap_back:
        sei
        ldx #2*8
        lda #0
run:    sta lim
@l:     ldy #0
@c:     lda tab,x               ; DF02..DF08, majd a parancs
        sta $DF02,y
        inx
        iny
        cpy #7
        bne @c
        lda #0
        sta $DF0A
        lda tab,x
        sta $DF01
        txa
        sec
        sbc #15                 ; X a kovetkezo sor elejere (vissza : -8-7)
        tax
        cpx lim
        bcs @l
        lda lim
        bne @go
        ldx sp_sv
        txs
        lda #$35
        sta $01
        rts
@go:    ldx #$FF
        txs
        lda #$37
        sta $01
        jsr $FF84               ; IOINIT
        jsr $FF8A               ; RESTOR
        jsr $FF81               ; CINT
        cli
        jmp CLS+12              ; a klasszikus belepesi pontja
; sorok (8 bajt) : c64 lo/hi, reu lo/hi/bank, hossz lo/hi, parancs ; 0-2 visszaallitas, 3 a klasszikus, 4-6 mentes
tab:    .byte $00,$00, $00,$00, 1, $00,$01, $91
        .byte $A0,$01, $A0,$01, 1, $60,$CE, $91
        .byte $00,$E0, $00,$E0, 1, $00,$20, $91
cls:    .byte <CLS,>CLS, $00,$00, 2
cls_len:.word 0
        .byte $91
        .byte $00,$00, $00,$00, 1, $00,$01, $90
        .byte $A0,$01, $A0,$01, 1, $60,$CE, $90
        .byte $00,$E0, $00,$E0, 1, $00,$20, $90
sp_sv:  .byte 0
lim:    .byte 0
stub_end:
        .assert stub_end <= $01A0, error, "stub tul nagy"
