; PlumE 26e-U : PlumE REU on the Upic display (C64 Ultimate). One assembly unit.
        .setcpu "6502"
        .include "defs.inc"
        .include "macros.inc"
        .include "zp.inc"
        .import __BSS_RUN__, __BSS_SIZE__, __UFONTS_LOAD__, __UFONTS_SIZE__, __DFONTS_LOAD__
        .import __DOC0_LOAD__, __DOC0_SIZE__, __CODEB_LOAD__, __CODEB_RUN__, __CODEB_SIZE__
        .import __OV_ED_LOAD__, __OV_ED_SIZE__, __OV_UI_LOAD__, __OV_UI_SIZE__
        .import __FRAG1_LOAD__, __FRAG1_RUN__, __FRAG1_SIZE__

        .segment "LOADADDR"
        .word $0801
        .segment "CODE"
        .word @nx, 10
        .byte $9E, "2061", 0
@nx:    .word 0
start:  sei
        cld
        ldx #$FF
        txs
        lda #$7F
        sta $DC0D
        sta $DD0D
        lda $DC0D
        lda $DD0D
        lda #0
        sta $D01A
        sta $D015
        lda #$0B                        ; display off : the CPU draws the picture
        sta $D011
        lda #C_BAND
        sta $D020
        lda #$35
        sta $01
        jmp init

; after INIT : clear the picture buffer (INIT itself lives in it), then the main program
go2:    ldx #0
@c:     lda COLHI,x
        sta p0+1
        lda #0
        sta p0
        tay
        lda #C_BAND*17
@r:     sta (p0),y
        iny
        bne @r
        inx
        cpx #COLS
        bne @c
        lda #$80
        sta $D031
        lda #$8F
        sta $D031
        io_off
        jmp main

        .include "kernel.s"
        .include "ovl.s"
        .include "gfx.s"
        .include "view.s"
        .include "view2.s"
        .include "chrome.s"
        .include "main.s"
        .include "vars.inc"

        .segment "INIT"
init:   lda #<__BSS_RUN__               ; variables : zero
        sta p0
        lda #>__BSS_RUN__
        sta p0+1
        ldy #0
        ldx #>(__BSS_SIZE__+255)
        tya
@z:     sta (p0),y
        iny
        bne @z
        inc p0+1
        dex
        bne @z
        ldw p0, __UFONTS_LOAD__         ; UI font
        ldw p1, $FA00
        ldx #>(__UFONTS_SIZE__+255)
        jsr copyp
        ldw p0, __DFONTS_LOAD__         ; document font : small
        ldw p1, FONT
        ldx #6
        jsr copyp
        ldx #0                          ; both document fonts to the REU (bank 0, $1000 / $1800)
@f:     lda fdma,x
        sta $DF02,x
        inx
        cpx #9
        bne @f
        lda #$90
        sta $DF01
        lda #<(__DFONTS_LOAD__+1422)
        sta $DF02
        lda #>(__DFONTS_LOAD__+1422)
        sta $DF03
        lda #<(REU_FONT+$800)
        sta $DF04
        lda #>(REU_FONT+$800)
        sta $DF05
        lda #0
        sta $DF06
        lda #<1422
        sta $DF07
        lda #>1422
        sta $DF08
        lda #$90
        sta $DF01
        lda #1
        sta d_small
        lda #$34                        ; RAM under I/O : the document, CODE2
        sta $01
        ldw p0, __DOC0_LOAD__
        ldw p1, TEXT
        ldx #>(__DOC0_SIZE__+255)
        jsr copyp
        lda #$35
        sta $01
        ldw p0, __FRAG1_LOAD__          ; (after genrend : REND ends below it)
        ldw p1, __FRAG1_RUN__
        ldx #>(__FRAG1_SIZE__+255)
        jsr copyp
        ldw p0, __CODEB_LOAD__
        ldw p1, __CODEB_RUN__
        ldx #>(__CODEB_SIZE__+255)
        jsr copyp
        ldx #0                          ; overlays to the REU
@ov:    lda ovt,x
        sta $DF02
        lda ovt+1,x
        sta $DF03
        lda #0
        sta $DF04
        sta $DF06
        sta $DF0A
        lda ovt+2,x
        sta $DF05
        lda ovt+3,x
        sta $DF07
        lda ovt+4,x
        sta $DF08
        lda #$90
        sta $DF01
        txa
        clc
        adc #5
        tax
        cpx #5*NOVL
        bne @ov
        ldx #$28                        ; zero page variables
        lda #0
@zz:    sta $00,x
        inx
        cpx #$90
        bne @zz
        ldx #$BA
@z2:    sta $00,x
        inx
        cpx #$F0
        bne @z2
        ldw doclen, __DOC0_SIZE__
        jsr mk_tables
        jsr genrend
        jsr copygen
        jsr mk_masks
        ldw $FFFE, irq
        ldw $FFFA, nmi
        lda #0                          ; REU : no end-of-block interrupt (it would hold the IRQ line)
        sta $DF09
        lda $DF00
        lda #IRQL                       ; raster IRQ
        sta $D012
        lda $D011
        and #$7F
        sta $D011
        lda #1
        sta $D01A
        lda #$FF
        sta $D019
        lda #$7F
        sta $DC00
        lda #DLY0
        sta zr_dly
        lda $D419
        sta zr_px
        lda $D41A
        sta zr_py
        ldw m_x, 176
        lda #128
        sta m_y
        lda #$FF
        sta k_held
        sta g_pen
        lda #0
        sta theme
        sta lbase
        jsr set_theme
        jmp go2
ovt:    .word __OV_ED_LOAD__
        .byte REU_OVL, <__OV_ED_SIZE__, >__OV_ED_SIZE__
        .word __OV_UI_LOAD__
        .byte REU_OVL+$10, <__OV_UI_SIZE__, >__OV_UI_SIZE__
fdma:   .word __DFONTS_LOAD__, REU_FONT
        .byte 0
        .word 1422
        .byte 0, 0
; X pages p0 -> p1
copyp:  ldy #0
@c:     lda (p0),y
        sta (p1),y
        iny
        bne @c
        inc p0+1
        inc p1+1
        dex
        bne @c
        rts

        .segment "UFONTS"
        .incbin "ufont.bin"
        .segment "DFONTS"
        .incbin "../../build/font-small.bin"
        .incbin "../../build/font-normal.bin"
        .segment "DOC0"
        .incbin "doc0.bin"
        .segment "CODE"
