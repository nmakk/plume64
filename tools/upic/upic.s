; PlumE 26e-U : PlumE REU on the Upic display (C64 Ultimate). One assembly unit.
        .setcpu "6502"
        .include "defs.inc"
        .include "macros.inc"
        .include "ixcut.inc"
        .include "zp.inc"
        .import __BSS_RUN__, __BSS_SIZE__, __DFONTS_LOAD__
        .import __CODED_LOAD__, __CODED_RUN__, __CODED_SIZE__, __CODEF_LOAD__, __CODEF_RUN__, __CODEF_SIZE__
        .import __DOC0_LOAD__, __DOC0_SIZE__, __CODEB_LOAD__, __CODEB_RUN__, __CODEB_SIZE__
        .import __OV_ED_LOAD__, __OV_ED_SIZE__, __OV_UI_LOAD__, __OV_UI_SIZE__, __OV_DOC_LOAD__, __OV_DOC_SIZE__, __OV_MS_LOAD__, __OV_MS_SIZE__, __OV_STY_LOAD__, __OV_STY_SIZE__, __OV_MENU_LOAD__, __OV_MENU_SIZE__, __OV_DOC2_LOAD__, __OV_DOC2_SIZE__, __OV_DLG_LOAD__, __OV_DLG_SIZE__, __OV_FIND_LOAD__, __OV_FIND_SIZE__, __OV_FILE_LOAD__, __OV_FILE_SIZE__, __OV_UNDO_LOAD__, __OV_UNDO_SIZE__, __OV_IX_LOAD__, __OV_IX_SIZE__, __OV_IMG_LOAD__, __OV_IMG_SIZE__, __OV_TB2_LOAD__, __OV_TB2_SIZE__, __OV_FIX_LOAD__, __OV_FIX_SIZE__, __OV_CALC_LOAD__, __OV_CALC_SIZE__, __OV_SPL_SIZE__
        .ifdef CRT
        .import __STUB_LOAD__, __INSTL_LOAD__, __INSTL_SIZE__
        .include "cls.inc"
        .endif
        .include "buildid.inc"
        .import __GO2_LOAD__, __GO2_RUN__, __GO2_SIZE__
        .import __CODEX_LOAD__, __CODEX_RUN__, __CODEX_SIZE__, __CODEG_LOAD__, __CODEG_RUN__, __CODEG_SIZE__, __CODEH_LOAD__, __CODEH_RUN__, __CODEH_SIZE__
        .import __FRAG1_LOAD__, __FRAG1_RUN__, __FRAG1_SIZE__, __CODEL_LOAD__, __CODEL_RUN__, __CODEL_SIZE__, __CODEV_LOAD__, __CODEV_RUN__, __CODEV_SIZE__

        .segment "LOADADDR"
        .word $0801
        .segment "CODE"
        .word @nx, 10
        .byte $9E, "2061", 0
@nx:    .word 0
start:  sei                             ; (26f-U : the rest in INIT : the room in CODE)
        jmp init0

; after INIT : clear the picture buffer (INIT itself lives in it), then the main program (fix73 : run in NEWBUF, $0500, copied
; there by INIT : the room in CODE)
        .segment "GO2"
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
        lda #$FF                        ; (from main : the room in CODE)
        sta ovl_cur
        sta anchor
        sta anchor+1
        sta PD_LO                       ; (fix73 : no lines to draw)
        cli                             ; the picture runs from here (DMA waits for the free time)
        jmp main
        .segment "CODE"

        .include "kernel.s"
        .include "ovl.s"
        .include "gfx.s"
        .include "view.s"
        .include "view2.s"
        .include "chrome.s"
        .include "main.s"
        .include "lib24.s"
        .include "journal.s"
        .include "doc.s"
        .include "ms.s"
        .include "sty.s"
        .include "menu.s"
        .include "doc2.s"
        .include "undo.s"
        .include "ix.s"
        .include "dlg.s"
        .include "find.s"
        .include "files.s"
        .include "img.s"
        .include "tbl.s"
        .include "calc.s"
        .include "calcdrv.s"
        .include "spell.s"
        .include "spelldrv.s"
        .include "spellown.s"
        .include "near.s"
        .include "vars.inc"

        .segment "INIT"
; start-up only : REU size, the demo document (with their own copy of the 24-bit helpers)
.scope ini
        .include "l24core.inc"
reu_probe:
        lda #$11                        ; bank 0 (document address 0 = REU bank 4)
        ldx #4
        jsr rp_put
        lda #1
        sta dc_l
@b:     lda dc_l
        clc
        adc #4
        tax
        lda #$22
        jsr rp_put
        ldx #4
        jsr rp_get
        cmp #$22
        beq @got
        asl dc_l
        bne @b
@got:   lda dc_l                        ; suf_end = banks * 64K - REU_RB (16 MB : 0 -> $1000000)
        sta reu_banks
        sec
        sbc #4
        sta suf_end+2
        lda #0
        sta suf_end
        sta suf_end+1
        sta img_bank
        lda suf_end+2                   ; >= 2 MB : 256 KB journal ; smaller : 16 KB
        cmp #$20
        bcc @small
        z24 u_cap
        lda #$04
        sta u_cap+2
        ldw l_max, 40000
        ldw d_max, 4096
        ld24 suf_end
        lda a24+2
        sec
        sbc #$0F
        sta a24+2                       ; - $F0000
        lda #0                          ; >= 4 MB : a 2 MB clipboard ($1C0000 more reserved)
        sta rp_v
        lda suf_end+2
        cmp #$40
        bcc @set
        inc rp_v
        lda a24+2
        sec
        sbc #$1C
        sta a24+2
        lda suf_end+2                   ; >= 8 MB : a 2 MB journal too ; reserved : $640000 in all (the classic
        cmp #$7C                        ; computes the same, src/main.c reu_probe_size_)
        bcc @set
        lda #$20
        sta u_cap+2
        ld24 suf_end
        lda a24+2
        sec
        sbc #$64
        sta a24+2
        lda suf_end+2                   ; 16 MB : the images (4 MB) above the reserve, under it the document
        cmp #$FC                        ; (img_bank = the new suf_end + $640000 ; the classic : the same)
        bcc @set
        lda a24+2
        sbc #$40
        sta a24+2
        clc
        adc #$64
        sta img_bank
        jmp @set
@small: z24 u_cap
        lda #$40
        sta u_cap+1
        ldw l_max, 2500
        ldw d_max, 256
        ld24 suf_end
        lda a24+2
        sec
        sbc #2
        sta a24+2                       ; - $20000
@set:   st24 suf_end
        ld24 u_cap
        st24 c_cap
        lda rp_v
        beq @cc
        z24 c_cap
        lda #$20
        sta c_cap+2
@cc:    ld24 suf_end                    ; jr_base = suf_end + $1000
        lda #0
        ldy #$10
        jsr add24w
        st24 jr_base
        ad24 u_cap
        st24 r_base
        ad24 u_cap
        st24 l_base
        lda l_max                       ; d_base = l_base + 3 * l_max
        sta dc_t
        lda l_max+1
        sta dc_t+1
        asl dc_t
        rol dc_t+1
        lda dc_t
        clc
        adc l_max
        sta dc_t
        lda dc_t+1
        adc l_max+1
        tay
        lda dc_t
        jsr add24w
        lda l_max+1
        cmp #>40000
        bne @dm
        inc a24+2                       ; 3*40000 = 120000 = $1D4C0 : add24w got the low 16 bits
@dm:    st24 d_base
        lda d_max
        ldy d_max+1
        jsr add24w
        st24 c_base
        ad24 c_cap
        st24 ix_base
        rts
rp_put: sta rp_v                        ; one byte to REU bank X offset 0
        stx $DF06
        lda #<rp_v
        sta $DF02
        lda #>rp_v
        sta $DF03
        lda #0
        sta $DF04
        sta $DF05
        sta $DF08
        sta $DF0A
        lda #1
        sta $DF07
        lda #$90
        sta $DF01
        rts
rp_get: stx $DF06
        lda #<rp_v
        sta $DF02
        lda #>rp_v
        sta $DF03
        lda #0
        sta $DF04
        sta $DF05
        sta $DF08
        sta $DF0A
        lda #1
        sta $DF07
        lda #$91
        sta $DF01
        lda rp_v
        rts
rp_v:   .byte 0
s_untit: .byte "untitled", 0
        .ifdef CRT
; the classic PlumE : the swap stub at $0100, its image (cartridge -> REU bank 2), the mailbox entry
classic:
        lda #0                          ; (an empty document : no base file)
        sta jr_ok
        ldx #<(stub_end-swap_top)
@st:    lda __STUB_LOAD__-1,x
        sta a:$0100-1,x
        dex
        bne @st
        ldx #<__INSTL_SIZE__
@in:    lda __INSTL_LOAD__-1,x
        sta $0500-1,x
        dex
        bne @in
        jsr inst
        lda #0
        rol
        sta has_cls
        lda #8*16                       ; 26f-U : the overlays from the cartridge (banks OVL_BANK0.., 4 KB each) : 0..7 ->
        ldx #OVL_BANK0                  ; REU bank 0 $8000.., 8..12 -> bank 3 $8000.. (as ovl_bank / ovl_reu)
        ldy #0
        jsr ov_cp
        lda #8*16                       ; (8..15)
        ldx #OVL_BANK0+4
        ldy #3
        jsr ov_cp
        lda #16                         ; (16 -> bank 3 $5000, after the image tool)
        sta is_n
        lda #$50
        sta is_d
        jsr icopy
        lda has_cls
        bne :+
        jmp @x
:       lda #TOOL_PAGES                 ; 26f-U : the image tool -> REU bank 3 $2000 (files.s run_tool)
        sta is_n
        lda #TOOL_BANK0
        sta is_b
        lda #$20
        sta is_d
        lda #3
        sta is_r
        lda #0
        sta is_o
        jsr icopy
        lda #0                          ; bank 2 $0400-$07FF (the screen) : zero from a cleared page
        tax
@zp:    sta $0400,x
        inx
        bne @zp
        lda #4
        sta cl_pg
@zl:    lda #0
        sta $DF02
        sta $DF04
        sta $DF07
        sta $DF09
        sta $DF0A
        lda #4
        sta $DF03
        lda cl_pg
        sta $DF05
        lda #2
        sta $DF06
        lda #1
        sta $DF08
        lda #$90
        sta $DF01
        inc cl_pg                       ; (and $C000-$DFFF : the classic's buffers beside its SD module - SD_NAME, sd_tmp,
        lda cl_pg                       ; sbuf, not in its BSS ; another program (26d) may have left anything there - and
        cmp #8                          ; its RAM under I/O, its long folder path)
        bne @z2
        lda #$C0
        sta cl_pg
@z2:    cmp #$E0
        bne @zl
        ldx #0                          ; then the stub, the entry
@r:     ldy #0
@c:     lda cl_rows,x
        sta $DF02,y
        inx
        iny
        cpy #9
        bne @c
        lda cl_rows,x
        sta $DF01
        inx
        .ifdef BRKTRAP
        cpx #40
        .else
        cpx #20
        .endif
        bne @r
@x:     rts
cl_rows: .byte $00, $01, $00, $01, 2, <(stub_end-swap_top), 0, 0, 0, $90
        .byte $06, $01, $06, $01, 3, 2, 0, 0, 0, $90
        .ifdef BRKTRAP
        .byte <cl_trap, >cl_trap, $D0, $02, 2, 3, 0, 0, 0, $90        ; (debug : BRK -> a loop at $02D0)
        .byte <cl_tv, >cl_tv, $16, $03, 2, 2, 0, 0, 0, $90
        .endif
cl_trap: .byte $4C, $D0, $02
cl_tv:  .word $02D0
cl_pg:  .byte 0
kst_row: .byte $02, $00, $02, $00, 2, $FE, $03, 0, 0
        .endif
; the demo document to the end of the suffix (26d load_big) : suf_len = n, window empty
load_doc0:
        ld24 suf_end
        lda #<__DOC0_SIZE__
        ldy #>__DOC0_SIZE__
        jsr sub24w
        ldw p0, __DOC0_LOAD__
        ldw dc_n, __DOC0_SIZE__
@l:     lda dc_n                        ; piece = min(n, 256)
        ora dc_n+1
        beq @d
        lda p0
        sta $DF02
        lda p0+1
        sta $DF03
        lda a24
        sta $DF04
        lda a24+1
        sta $DF05
        lda a24+2
        clc
        adc #4
        sta $DF06
        ldx #0
        lda dc_n+1
        bne @f
        ldx dc_n
@f:     stx $DF07
        lda #0
        cpx #0
        bne @s1
        lda #1
@s1:    sta $DF08
        lda #0
        sta $DF0A
        lda #$90
        sta $DF01
        lda dc_n+1                      ; advance 256 (or the rest)
        beq @last
        dec dc_n+1
        inc p0+1
        inc a24+1
        bne @l
        inc a24+2
        jmp @l
@last:  lda #0
        sta dc_n
@d:     ldw suf_len, __DOC0_SIZE__
        lda #0
        sta suf_len+2
        sta doclen
        sta doclen+1
        z24 win_base
        z24 lines_before
        z24 first_mark
        lda #1
        sta lines_exact
        sta jr_ok
        ldw fill_lim, FILL
        rts
.endscope
init0:  sei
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
        jsr vm_50                       ; a 60 Hz video mode (PAL-60, NTSC) : a message until it is a 50 Hz one
        bcs @ok
        jsr vm_msg
@vm:    jsr vm_50
        bcc @vm
@ok:    lda #$0B                        ; display off : the CPU draws the picture
        sta $D011
        lda #C_BAND
        sta $D020
        lda #$35
        sta $01
        jmp init
; C = 1 : the frame has the 312 lines of 50 Hz (the picture ends in line 283 ; a 60 Hz frame has 262 / 263). No zero page : the KERNAL's
; is saved later (init)
vm_50:  lda $D011
        bmi vm_50
@w:     lda $D011
        bpl @w
@l:     lda $D012
        cmp #$20                        ; line 288 ?
        bcs @x
        lda $D011
        bmi @l
        clc
@x:     rts
vm_msg: ldx #0
@c:     lda #' '
        sta $0400,x
        sta $0500,x
        sta $0600,x
        sta $06E8,x
        lda #1
        sta $D800,x
        sta $D900,x
        sta $DA00,x
        sta $DAE8,x
        inx
        bne @c
@t:     lda vm_t,x
        beq @e
        and #$3F                        ; (screen codes, capitals)
        sta $0400+6*40,x
        inx
        bne @t
@e:     tax
@u:     lda vm_t2,x
        beq @d
        and #$3F
        sta $0400+12*40,x
        inx
        bne @u
@d:     lda #6
        sta $D020
        sta $D021
        lda #$C8
        sta $D016
        lda #$1B
        sta $D011
        rts
vm_t:   .byte "  PLUME NEEDS A 50 HZ VIDEO MODE.       "
        .byte "                                        "
        .byte "  THIS MACHINE IS SET TO 60 HZ          "
        .byte "  (PAL-60 OR NTSC).                     ", 0
vm_t2:  .byte "  IN THE ULTIMATE MENU CHOOSE           "
        .byte "  U64 SPECIFIC SETTINGS, SYSTEM MODE,   "
        .byte "  AND SET IT TO PAL.                    "
        .byte "                                        "
        .byte "  PLUME THEN STARTS BY ITSELF.          ", 0
init:
        .ifdef CRT                      ; the classic's KERNAL state : the real $0002-$03FF the cartridge start-up left
        ldx #8                          ; (IOINIT, RAMTAS, RESTOR, CINT have run), into its image before anything changes it
@ks:    lda ini::kst_row,x
        sta $DF02,x
        dex
        bpl @ks
        lda #$90
        sta $DF01
        .endif
        lda $D031                       ; the machine's own speed (the classic runs at it)
        sta $02DF
        lda #<__BSS_RUN__               ; variables : zero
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
        ldx #0                          ; the 24-bit variables too ($0700 page ; CODEV is copied after) : after a reset
@zv:    sta $0700,x                     ; the RAM keeps the last run's values (the journal, the clipboard length ...)
        inx
        bne @zv
        sta $02E0                       ; (the test key hook : no key from the last run)
        sta $02E1
        ldw p0, __CODEF_LOAD__          ; resident code at the top
        ldw p1, __CODEF_RUN__
        ldx #>(__CODEF_SIZE__+255)
        jsr copyp
        ldx #<__CODEX_SIZE__            ; (26f-U : the little piece after the font)
@cx:    lda __CODEX_LOAD__-1,x
        sta __CODEX_RUN__-1,x
        dex
        bne @cx
        .ifdef CRT
        lda $01                         ; the document fonts : cartridge bank FONT_BANK -> REU bank 0 $1000 / $1800 (by DMA
        pha                             ; from the ROM), then the small one -> FONT (they no longer take room in the load area)
        lda #$37
        sta $01
        lda #0                  ; (on : the Megabyter ; a Magic Desk takes it as a bank, the right one follows)
        sta $DE02
        lda #FONT_BANK
        sta $DE00
        ldy #0
@fb:    ldx #0
@fr:    lda fdmc,y
        sta $DF02,x
        iny
        inx
        cpx #9
        bne @fr
        lda fdmc,y
        sta $DF01
        iny
        cpy #20
        bne @fb
        lda #$82                ; (off : Magic Desk bit 7, Megabyter mode 2 at $DE02)
        sta $DE02
        pla
        sta $01
        .else                           ; (the test build : the emulator puts both document fonts into REU bank 0 $1000 / $1800)
        ldx #0
@f:     lda fdma,x
        sta $DF02,x
        inx
        cpx #9
        bne @f
        lda #$91
        sta $DF01
        .endif
        lda #1
        sta d_small
        lda #$34                        ; RAM under I/O : the document, CODE2
        sta $01
        ldw p0, __CODED_LOAD__
        ldw p1, __CODED_RUN__
        ldx #>(__CODED_SIZE__+255)
        jsr copyp
        lda #$35
        sta $01
        ldw p0, __FRAG1_LOAD__          ; (after genrend : REND ends below it)
        ldw p1, __FRAG1_RUN__
        ldx #>(__FRAG1_SIZE__+255)
        jsr copyp
        ldx #<__CODEG_SIZE__            ; (26f-U : after FRAG1 : its whole pages reach $F1xx)
@cg:    lda __CODEG_LOAD__-1,x
        sta __CODEG_RUN__-1,x
        dex
        bne @cg
        ldx #<__CODEH_SIZE__            ; (26f-U : the piece after COPYR)
@ch:    lda __CODEH_LOAD__-1,x
        sta __CODEH_RUN__-1,x
        dex
        bne @ch
        ldy #0                          ; CODEL (in the variable area : copied after the zeroing)
@cl:    lda __CODEL_LOAD__,y
        sta __CODEL_RUN__,y
        iny
        cpy #<__CODEL_SIZE__
        bne @cl
        ldy #0                          ; CODEV (after the 24-bit variables)
@cv:    lda __CODEV_LOAD__,y
        sta __CODEV_RUN__,y
        iny
        cpy #<__CODEV_SIZE__
        bne @cv
        jmp @ovd                        ; (26f-U : the overlays are in the REU : the CRT copied them from the cartridge,
                                        ; the emulator put them there from upic.ovl)
        ldx #0                          ; overlays to the REU
@ov:    lda ovt,x
        sta $DF02
        lda ovt+1,x
        sta $DF03
        lda #0
        sta $DF04
        sta $DF0A
        txa
        pha
        lsr                             ; overlay number = X / 5
        lsr
        lsr
        ldy #0
        txa
@dv5:   cmp #5
        bcc @dvd
        sbc #5
        iny
        bne @dv5
@dvd:   lda ovl_bank,y
        sta $DF06
        pla
        tax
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
@ovd:   ldx #$28                        ; zero page variables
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
        jsr ini::reu_probe
        jsr ini::load_doc0
        ldw p0, __CODEB_LOAD__          ; (last : the overlays and the document above $B800 are in the REU now)
        ldw p1, __CODEB_RUN__
        ldx #>(__CODEB_SIZE__+255)
        jsr copyp
        ldx #8                          ; the title
@dn:    lda ini::s_untit,x
        sta DOCNAME,x
        dex
        bpl @dn
        .ifdef CRT
        jsr ini::classic
        jsr dic_cp
        .endif
        jsr mk_tables
        jsr genrend
        jsr copygen
        jsr mk_masks
        ldw $FFFE, irq
        ldw $FFFA, nmi
        lda #0                          ; REU : no end-of-block interrupt (it would hold the IRQ line)
        sta $DF09
        lda $DF00
        lda #FIRST                      ; the picture position : the defaults (plumeu.cfg later, via the classic)
        sta p_first
        lda #FIRST-1
        sta p_fm1
        lda #8
        sta p_ph
        lda #IRQL
        sta p_irq
        lda #56+IRQL
        sta p_i56
        lda #0
        sta p_dirty
        sta TM_ON                       ; (fix76 : not typing ; the page-2 variables from CODEF zeroed)
        ldx #15
:       sta $02D0,x
        cpx #8
        bcs :+
        sta $02A8,x
:       dex
        bpl :--
        lda p_irq                       ; raster IRQ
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
        lda #1                          ; the Hungarian keyboard (26d hu edition)
        sta hun_on
        lda #0
        sta theme
        sta lbase
        ldx theme                       ; (set_theme is in OV_STY)
        lda th_paper,x
        sta paper
        lda th_ink,x
        sta ink
        lda th_sel,x
        sta selc
        lda th_act,x
        sta act
        ldx #<__GO2_SIZE__
@g2:    lda __GO2_LOAD__-1,x
        sta __GO2_RUN__-1,x
        dex
        bne @g2
        jmp go2
        .ifdef CRT
; the word list in the cartridge (a Megabyter CRT : DIC_BANK0.., DIC_MARK says so) -> the image store, as sp_load puts it ; sp_ok set in
; the undo overlay's REU image. A Magic Desk CRT has none : Edit > Spelling reads the file.
DIC_MARK  = 32
DIC_BANK0 = 64
dic_cp: lda img_bank
        beq @x
        lda $01
        pha
        lda #$37
        sta $01
        lda #0
        sta $DE02
        lda #DIC_MARK
        sta $DE00
        ldx #7
@s:     lda $8000,x
        cmp dic_s,x
        bne @o
        dex
        bpl @s
        lda #DIC_BANK0
        sta dic_b
@b:     lda dic_b
        sta $DE00
        sec
        sbc #DIC_BANK0
        pha
        asl a                           ; 8 cartridge banks a REU bank
        asl a
        asl a
        asl a
        asl a
        sta dic_d+3
        pla
        lsr a
        lsr a
        lsr a
        clc
        adc #SP_BANK0+4
        adc img_bank
        sta dic_d+4
        ldy #0
        jsr @dma
        inc dic_b
        lda dic_b
        cmp #DIC_BANK0+SP_BANKS*8
        bne @b
        ldy #10                         ; sp_ok = 1
        jsr @dma
@o:     lda #$82
        sta $DE02
        pla
        sta $01
@x:     rts
@dma:   ldx #0
@r:     lda dic_d,y
        sta $DF02,x
        iny
        inx
        cpx #9
        bne @r
        lda #$90
        sta $DF01
        rts
dic_s:  .byte "PLUMEDIC"
dic_d:  .word $8000, 0
        .byte 0
        .word $2000
        .byte 0, 0, 0
        .word dic_1, $A000+sp_ok-$C000  ; (ovl_bank / ovl_reu of OV_UNDO : files.s sp_ok = 1, the Hungarian list ; spc_dic = 1)
        .byte 3
        .word 2
        .byte 0, 0
dic_1:  .byte 1, 1
        .assert spc_dic = sp_ok + 1, error, "dic_cp writes both"
dic_b:  .byte 0
ov_cp:  sta is_n                        ; A pages from cartridge bank X -> REU bank Y $8000..
        stx is_b
        sty is_r
        lda #$80
        sta is_d
        lda #0
        sta is_o
        jmp icopy
        .endif
ovt:    .word __OV_ED_LOAD__
        .byte REU_OVL, <__OV_ED_SIZE__, >__OV_ED_SIZE__
        .word __OV_UI_LOAD__
        .byte REU_OVL+$10, <__OV_UI_SIZE__, >__OV_UI_SIZE__
        .word __OV_DOC_LOAD__
        .byte REU_OVL+$20, <__OV_DOC_SIZE__, >__OV_DOC_SIZE__
        .word __OV_MS_LOAD__
        .byte REU_OVL+$30, <__OV_MS_SIZE__, >__OV_MS_SIZE__
        .word __OV_STY_LOAD__
        .byte REU_OVL+$40, <__OV_STY_SIZE__, >__OV_STY_SIZE__
        .word __OV_MENU_LOAD__
        .byte REU_OVL+$50, <__OV_MENU_SIZE__, >__OV_MENU_SIZE__
        .word __OV_DOC2_LOAD__
        .byte REU_OVL+$60, <__OV_DOC2_SIZE__, >__OV_DOC2_SIZE__
        .word __OV_DLG_LOAD__
        .byte REU_OVL+$70, <__OV_DLG_SIZE__, >__OV_DLG_SIZE__
        .word __OV_FIND_LOAD__
        .byte $80, <__OV_FIND_SIZE__, >__OV_FIND_SIZE__
        .word __OV_FILE_LOAD__
        .byte $90, <__OV_FILE_SIZE__, >__OV_FILE_SIZE__
        .word __OV_UNDO_LOAD__
        .byte $A0, <__OV_UNDO_SIZE__, >__OV_UNDO_SIZE__
        .word __OV_IX_LOAD__
        .byte $B0, <__OV_IX_SIZE__, >__OV_IX_SIZE__
        .word __OV_IMG_LOAD__
        .byte $C0, <__OV_IMG_SIZE__, >__OV_IMG_SIZE__
        .word __OV_TB2_LOAD__
        .byte $D0, <__OV_TB2_SIZE__, >__OV_TB2_SIZE__
        .word __OV_FIX_LOAD__
        .byte $E0, <__OV_FIX_SIZE__, >__OV_FIX_SIZE__
        .word __OV_CALC_LOAD__
        .byte $F0, <__OV_CALC_SIZE__, >__OV_CALC_SIZE__
        .ifdef CRT
FONT_BANK = 20
fdmc:   .word $8000, REU_FONT           ; (9 bytes for $DF02.., then the command)
        .byte 0
        .word $2000                     ; (all four : small, normal, both with a fixed width, 2 KB each)
        .byte 0, 0, $90
        .word FONT, REU_FONT
        .byte 0
        .word FLEN                      ; (not more : CODEX follows the font)
        .byte 0, 0, $91
        .endif
fdma:   .word FONT, REU_FONT
        .byte 0
        .word FLEN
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

        .segment "DFONTS"               ; (empty : the cartridge has the fonts in bank 20, the emulator puts them into the REU)
        .ifdef CRT
        .segment "STUB"
        .include "stub.inc"
        .segment "INSTL"
        .include "instl.inc"
        .endif
        .segment "DOC0"                 ; (empty : the program starts with an empty document ; the emulator puts the
                                        ; demo document doc0.bin into the REU at start, as a load would)
        .segment "CODE"

        .segment "TIMING"
sm_oc:  .word 0                         ; 26f-U : selmove (OV_ED) -> sm_rest (OV_MS) : the cursor before the move
lines_left:
        io_on
        lda $D011
        bmi @hi
        lda $D012
        tax
        io_off
        txa
        cmp p_irq
        bcs @z
        eor #$FF                        ; IRQL - r
        sec
        adc p_irq
        rts
@z:     lda #0                          ; inside the picture (should not happen in main code)
        rts
@hi:    lda $D012                       ; r = 256 + A : 312 - r + IRQL = 56 + IRQL - A
        tax
        io_off
        txa
        eor #$FF
        sec
        adc p_i56
        rts
        .segment "CODE"
