; Kozos "csere" stub a $0100-on (a verem lapjanak legalja). A stub bajtjai mindket kepben azonosak, ezert az atvitelek (a teljes $0002-$CFFF) nyugodtan
; felulirjak: a CPU az atvitel alatt all, utana ugyanaz a bajt kovetkezik. A stub nem tarol allapotot (csak az sp_sv-t, ami az Upic kepevel egyutt mentodik / allitodik vissza).
; $0100 swap_out : az Upic RAM-ja -> REU 1. bank ; a klasszikus kep <- REU 2. bank ; a belepesi cim <- a levelezo-bank +$0106 ; ugras
; $0103 swap_back: a klasszikus kep -> REU 2. bank ; az Upic RAM vissza (verem es sp_sv is) ; rts a swap_out hivojahoz
; $0106 ent      : a klasszikus belepesi cime (a levelezo-bank $0106-rol toltodik minden belepes elott ; az elso : a cc65 indito, utana a klasszikus program allitja)
swap_out_top:
        jmp swap_out            ; $0100
        jmp swap_back           ; $0103
ent:    .word $080D             ; $0106
swap_out:
        tsx
        stx sp_sv
        ldx #<(rows_out - tab)
        bne run
swap_back:
        sei
        ldx #<(rows_back - tab)
run:
@l:     ldy tab,x               ; parancs (0 : vege)
        beq @e
        lda tab+1,x
        sta $DF02
        sta $DF04
        lda tab+2,x
        sta $DF03
        sta $DF05
        lda tab+3,x
        sta $DF07
        lda tab+4,x
        sta $DF08
        lda tab+5,x
        sta $DF06
        lda #0
        sta $DF0A
        sty $DF01
        txa
        clc
        adc #6
        tax
        bne @l
@e:     cpx #<(rows_back_end - tab)
        beq @back
        ldx #$FF                ; belepes a klasszikusba (a verem uj)
        txs
        lda #$37
        sta $01
        jmp (ent)               ; I=1 : a klasszikus program RESTOR utan engedelyezi (cli)
@back:  ldx sp_sv
        txs
        lda #$35
        sta $01
        rts
; sorok (6 bajt) : parancs, c64 es reu cim lo/hi (azonos), hossz lo/hi, reu bank ; a $0000-$00FF is az Upic-kep resze
tab:
rows_back:                      ; swap_back : a klasszikus mentese, az Upic visszaallitasa
        .byte $90, $02,$00, $FE,$CF, 2          ; klasszikus : $0002-$CFFF -> bank 2
        .byte $91, $00,$00, $00,$D0, 1          ; Upic : $0000-$CFFF <- bank 1
        .byte $91, $00,$E0, $00,$20, 1          ; Upic : $E000-$FFFF <- bank 1
rows_back_end:
        .byte 0
rows_out:                       ; swap_out : az Upic mentese, a klasszikus betoltese, a belepesi cim
        .byte $90, $00,$00, $00,$D0, 1
        .byte $90, $00,$E0, $00,$20, 1
        .byte $91, $02,$00, $FE,$CF, 2
        .byte $91, $06,$01, $02,$00, 3          ; ent <- levelezo-bank +$0106 (azonos cim : a bank 3-ban a $0106 a belepesi cim)
        .byte 0
sp_sv:  .byte 0
stub_end:
