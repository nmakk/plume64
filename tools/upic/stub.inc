; The swap stub at $0100 (bottom of the stack page), the same bytes in both RAM images : a transfer over it writes what is
; already there. It keeps no state but sp_sv, which travels with the Upic image.
; $0100 swap_out  : Upic RAM ($0000-$FFFF) -> REU bank 1 ; the classic image ($0002-$FFFF) <- REU bank 2 ; its entry <- mailbox +$0106
; $0103 swap_back : the classic image -> REU bank 2 ; the Upic RAM <- bank 1 (its stack and sp_sv too) ; rts to the swap_out caller
; $0106 ent       : the classic entry (the first one : the cc65 start-up ; then cmd_reenter, set by the classic)
; Each transfer is triggered through $FF00 with $01 = $34 : all 64 KB of RAM, the RAM under I/O and the ROMs included.
swap_top:
        jmp swap_out            ; $0100
        jmp swap_back           ; $0103
ent:    .word $080D             ; $0106
swap_out:
        tsx
        stx sp_sv
        ldx #<(rows_out-swtab)
        bne swrun
swap_back:
        sei
        lda #$35
        sta $01
        ldx #<(rows_back-swtab)
swrun:
@l:     ldy swtab,x             ; command ($80 stash, $81 fetch ; 0 : end)
        beq @e
        lda swtab+1,x           ; the C64 and the REU address are the same
        sta $DF02
        sta $DF04
        lda swtab+2,x
        sta $DF03
        sta $DF05
        lda swtab+3,x
        sta $DF07
        lda swtab+4,x
        sta $DF08
        lda swtab+5,x
        sta $DF06
        lda #0
        sta $DF09
        sta $DF0A
        sty $DF01
        lda #$34
        sta $01
        lda $FF00
        sta $FF00
        lda #$35
        sta $01
        txa
        clc
        adc #6
        tax
        bne @l
@e:     cpx #<(rows_back_end-swtab)
        beq @back
        ldx #$FF                ; into the classic (a new stack)
        txs
        lda #$37
        sta $01
        jmp (ent)               ; I = 1 : the classic enables it after its KERNAL set-up
@back:  ldx sp_sv
        txs
        rts
swtab:
rows_back:
        .byte $80, $02,$00, $FE,$FF, 2          ; classic $0002-$FFFF -> bank 2
        .byte $81, $00,$00, $00,$00, 1          ; Upic $0000-$FFFF <- bank 1 (length 0 : 64 KB)
rows_back_end:
        .byte 0
rows_out:
        .byte $80, $00,$00, $00,$00, 1
        .byte $81, $02,$00, $FE,$FF, 2
        .byte $81, $06,$01, $02,$00, 3          ; ent <- mailbox +$0106
        .byte 0
sp_sv:  .byte 0
stub_end:
