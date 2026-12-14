; The swap stub at $0100 (bottom of the stack page), the same bytes in both RAM images : a transfer over it writes what is
; already there. It keeps no state but sp_sv, which travels with the Upic image.
; $0100 swap_out  : Upic RAM ($0000-$CFFF, $E000-$FFFF) -> REU bank 1 ; the classic image ($0002-$CFFF) <- REU bank 2 ; its entry <- mailbox +$0106
; $0103 swap_back : the classic image -> REU bank 2 ; the Upic RAM <- bank 1 (its stack and sp_sv too) ; rts to the swap_out caller
; $0106 ent       : the classic entry (the first one : the cc65 start-up ; then cmd_reenter, set by the classic)
; $0108 tool_back : the image tool is done : the Upic RAM <- bank 1, rts to the run_tool caller (files.s)
; The Upic RAM under I/O ($D000-$DFFF) is saved and restored by files.s with its own DMA ($FF00 trigger).
swap_top:
        jmp swap_out            ; $0100
        jmp swap_back           ; $0103
ent:    .word $080D             ; $0106
        jmp tool_back           ; $0108 : the image tool returns (26f-U ; files.s run_tool swapped it in)
swap_out:
        tsx
        stx sp_sv
        ldx #<(rows_out-swtab)
        bne swrun
tool_back:
        ldx #<(rows_back+6-swtab)       ; (only the Upic rows : nothing to keep of the tool)
        bne sb2
swap_back:
        ldx #<(rows_back-swtab)
sb2:    sei
        lda #$35
        sta $01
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
        sty $DF01               ; (immediate : I/O visible, $D000-$DFFF is not swapped)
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
        .byte $90, $02,$00, $FE,$CF, 2          ; classic $0002-$CFFF -> bank 2
        .byte $91, $00,$00, $00,$D0, 1          ; Upic $0000-$CFFF <- bank 1
        .byte $91, $00,$E0, $00,$20, 1          ; Upic $E000-$FFFF <- bank 1
rows_back_end:
        .byte 0
rows_out:
        .byte $90, $00,$00, $00,$D0, 1
        .byte $90, $00,$E0, $00,$20, 1
        .byte $91, $02,$00, $FE,$CF, 2
        .byte $91, $06,$01, $02,$00, 3          ; ent <- mailbox +$0106
        .byte 0
sp_sv:  .byte 0
stub_end:
