; Plume : acces au REU (DMA). Edition REU seulement.
;
; Registres $DF00-$DF0A. Les parametres sont dans les variables exportees :
;   reu_c64  adresse en RAM C64 (2 octets)
;   reu_addr adresse REU (3 octets : poids faible, moyen, banque)
;   reu_len  longueur (2 octets ; 0 = 65536)
; Les E/S doivent etre visibles ($01 bits 0-2) pendant l'appel.
        .setcpu "6502"
        .export _reu_detect, _reu_stash, _reu_fetch
        .export _reu_c64, _reu_addr, _reu_len
        .ifdef CMDMODE
        .export _reu_base, _cmd_leave, _cmd_reenter, _cmd_save_sp, _cmd_kinit
        .import _cmd_run, _nmi_off
        .importzp sp
        .endif

REU_CMD  = $DF01
REU_C64  = $DF02        ; +0 poids faible, +1 poids fort
REU_ADDR = $DF04        ; +0, +1, +2 (banque)
REU_LEN  = $DF07        ; +0, +1
REU_IRQ  = $DF09
REU_CTRL = $DF0A
CMD_STASH = $90         ; execute, pas de declenchement par $FF00, C64 -> REU
CMD_FETCH = $91         ; REU -> C64

        .bss
_reu_c64:  .res 2
_reu_addr: .res 3
_reu_len:  .res 2
probe:     .res 2
        .ifdef CMDMODE
_reu_base: .res 1               ; a REU-cim banktol valo eltolasa (a Upic az also bankokat tartja fenn)
ssp:       .res 2
irqs:      .res 2
        .endif

        .code
setup:
        lda _reu_c64
        sta REU_C64
        lda _reu_c64+1
        sta REU_C64+1
        lda _reu_addr
        sta REU_ADDR
        lda _reu_addr+1
        sta REU_ADDR+1
        lda _reu_addr+2
        .ifdef CMDMODE
        clc
        adc _reu_base
        .endif
        sta REU_ADDR+2
        lda _reu_len
        sta REU_LEN
        lda _reu_len+1
        sta REU_LEN+1
        lda #0
        sta REU_IRQ
        sta REU_CTRL            ; les deux adresses s'incrementent
        rts

; void reu_stash(void) : RAM C64 -> REU
_reu_stash:
        jsr setup
        php                     ; a REU a C64 buszan olvas : a bitmap ($E000-) felett a KERNAL ROM latszana, ezert a DMA idejere a ROM-ok el vannak rejtve ($01 = $35)
        sei
        lda $01
        pha
        lda #$35
        sta $01
        lda #CMD_STASH
        sta REU_CMD
        pla
        sta $01
        plp
        rts

; void reu_fetch(void) : REU -> RAM C64
_reu_fetch:
        jsr setup
        lda #CMD_FETCH
        sta REU_CMD
        rts

; unsigned char reu_detect(void) : 1 si un REU repond. Epreuve reelle : deux
; octets partent dans le REU (adresse 0) et reviennent ; une cartouche a RAM
; en $DF00 (EasyFlash) ou un bus libre ne ferait pas revenir le motif.
_reu_detect:
        lda #<probe
        sta _reu_c64
        lda #>probe
        sta _reu_c64+1
        lda #0
        sta _reu_addr
        sta _reu_addr+1
        sta _reu_addr+2
        sta _reu_len+1
        lda #2
        sta _reu_len
        lda #$A5
        sta probe
        lda #$5A
        sta probe+1
        jsr _reu_stash
        lda #0
        sta probe
        sta probe+1
        jsr _reu_fetch
        ldx #0
        lda probe
        cmp #$A5
        bne no
        lda probe+1
        cmp #$5A
        bne no
        lda #1
        rts
no:     lda #0
        rts

; Az SD-fajlkezelo (src/sd.s) belepesei a $C700-on (led_theme(7) masolja oda indulaskor).
        .export _sd_probe, _sd_open, _sd_close, _sd_read, _sd_write, _sd_dirbeg, _sd_dirnext
        .export _sd_delete, _sd_chdir, _sd_getpath, _sd_size, _sd_loadreu, _sd_savereu, _sd_abort, _sd_time
_sd_probe   = $C700
_sd_open    = $C703
_sd_close   = $C706
_sd_read    = $C709
_sd_write   = $C70C
_sd_dirbeg  = $C70F
_sd_dirnext = $C712
_sd_time    = $C715
_sd_delete  = $C718
_sd_chdir   = $C71B
_sd_getpath = $C71E
_sd_abort   = $C721
_sd_size    = $C724
_sd_loadreu = $C727
_sd_savereu = $C72A

; led_theme(theme) : couleur des leds selon le theme. Le code (src/led.s) est dans la
; banque 62 de la cartouche Magic Desk. ROML ($8000) masque la RAM pendant la copie,
; et ce code peut etre au-dessus de $8000 : la copie se fait donc depuis un petit
; chargeur recopie dans le tampon cassette ($0334) ; il copie 4 pages en $0400
; (ecran texte inutilise), coupe la cartouche et saute dans le code.
        .export _led_theme
        .code
_led_theme:
        pha
        ldx #ld_end - ld - 1
@i:     lda ld_img,x
        sta $0334,x
        dex
        bpl @i
        pla
        ldx #62
        cmp #8
        bcc @b
        ldx #63                 ; A >= 8 : a nyomtato-bank (src/led.s -D PR)
@b:     stx ld_bank+1
        jmp $0334
ld_img:
        .org $0334
ld:     pha
        php
        sei
        lda $01
        pha
        lda #$37
        sta $01
        lda #0                  ; (on : the Megabyter ; a Magic Desk takes it as a bank, the right one follows)
        sta $DE02
ld_bank: lda #62
        sta $DE00
        ldx #0
@c:     lda $8000,x
        sta $0400,x
        lda $8100,x
        sta $0500,x
        lda $8200,x
        sta $0600,x
        inx
        bne @c
@d:     lda $8300,x            ; a 4. oldalnak csak az elso $A0 bajtja ($07A0-$07F7 a csere-szoveg : nem irjuk at)
        sta $0700,x
        inx
        cpx #$A0
        bne @d
        lda #$82                ; (off : Magic Desk bit 7, Megabyter mode 2 at $DE02)
        sta $DE02
        pla
        sta $01
        plp
        pla
        jmp $0400
ld_end:
        .assert ld_end <= $03BA, error
        .reloc

; void __fastcall__ font_load(unsigned char small) : la police (font_width + font_bits, 1422 octets) est
; recopiee de la banque 59 (normale) ou 60 (petite) sur la table du programme. Meme technique qu'ovl_load.
        .import _font_width
        .export _font_load
FONT_BANK0 = 59
_font_load:
        clc
        adc #FONT_BANK0
        ldx #fnt_end - fnt - 1
        pha
@i:     lda fnt_img,x
        sta $0334,x
        dex
        bpl @i
        pla
        jmp $0334
fnt_img:
        .org $0334
fnt:    tax                     ; (la banque)
        php
        sei
        lda $01
        pha
        lda #$37
        sta $01
        lda #0                  ; (on : the Megabyter ; a Magic Desk takes it as a bank, the right one follows)
        sta $DE02
        stx $DE00
        sta $FB                 ; (0)
        lda #$80
        sta $FC
        lda #<_font_width
        sta $FD
        lda #>_font_width
        sta $FE
        ldx #5
        ldy #0
@p:     lda ($FB),y
        sta ($FD),y
        iny
        bne @p
        inc $FC
        inc $FE
        dex
        bne @p
@q:     lda ($FB),y             ; les 142 octets restants (1422 = 5 * 256 + 142)
        sta ($FD),y
        iny
        cpy #142
        bne @q
        lda #$82                ; (off : Magic Desk bit 7, Megabyter mode 2 at $DE02)
        sta $DE02
        pla
        sta $01
        plp
        rts
fnt_end:
        .assert fnt_end <= OVL_TMP, error
        .reloc

; Overlays du programme : l'overlay n (1...) est dans la banque OVL_BANK0 + n de la
; cartouche, a l'adresse $8000 ; il est recopie dans la zone __OVERLAYSTART__ (taille
; __OVERLAYSIZE__, voir plume-reu.cfg). Meme technique que le code des leds : un petit
; chargeur dans le tampon cassette, car ROML ($8000) n'est visible qu'avec la cartouche active.
; void __fastcall__ ovl_load(unsigned char n)
        .import __OVERLAYSTART__, __OVERLAYSIZE__
        .export _ovl_load, _ovl_cur
OVL_BANK0 = 48
OVL_TMP   = $03BA

        .bss
_ovl_cur: .res 1                ; overlay present (0 : aucun)
ovl_cur = _ovl_cur
        .code
_ovl_load:
        cmp ovl_cur
        beq @ret
        sta ovl_cur
        clc
        adc #OVL_BANK0
        cmp #OVL_BANK0 + 11     ; les overlays 11... sont dans les banques 40... (49-58 : 1-10)
        bcc :+
        sbc #19
        cmp #49                 ; (26f-U : overlay 20 in bank 39)
        bne :+
        lda #39
:       ldx #ovl_end - ovl - 1
        pha                     ; banque
@i:     lda ovl_img,x
        sta $0334,x
        dex
        bpl @i
        pla
        jmp $0334
@ret:   rts
ovl_img:
        .org $0334
ovl:    tax                     ; (la banque)
        php
        sei
        lda $01
        pha
        lda #$37
        sta $01
        lda #0                  ; (on : the Megabyter ; a Magic Desk takes it as a bank, the right one follows)
        sta $DE02
        stx $DE00
        sta $FB                 ; (0)
        lda #$80
        sta $FC
        lda #<__OVERLAYSTART__
        sta $FD
        lda #>__OVERLAYSTART__
        sta $FE
        ldx #>__OVERLAYSIZE__
        ldy #0
@p:     lda ($FB),y
        sta ($FD),y
        iny
        bne @p
        inc $FC
        inc $FE
        dex
        bne @p
        lda #$82                ; (off : Magic Desk bit 7, Megabyter mode 2 at $DE02)
        sta $DE02
        pla
        sta $01
        plp
        rts
ovl_end:
        .assert ovl_end <= OVL_TMP, error
        .reloc

; --- parancs-mod (-DCMDMODE) : a Upic-motor inditja a klasszikus kepet a $0100-as stubon at (tools/upictest/stub_inc.s) ---
        .ifdef CMDMODE
        .code
; kilepes : a kovetkezo belepes a _cmd_reenter ; a stub elmenti a klasszikus kepet es visszaallitja az Upic RAM-ot
_cmd_leave:
        sei
        jmp $0103
; ujrabelepes (a stub $0106-rol) : I=1, a KERNAL-vektorok a RAM-ban szemet
_cmd_reenter:
        ldx #$FF
        txs
        lda #$36
        sta $01
        jsr _cmd_kinit
        lda ssp
        sta sp
        lda ssp+1
        sta sp+1
        cli
        jsr _cmd_run
        jmp _cmd_leave
; a KERNAL es a VIC alapallapota (a Upic-motor a sajat kepet hagyta ott) ; I=1 marad, a hivo engedelyezi
_cmd_kinit:
        lda irqs+1              ; az elso hivaskor : a cc65 IRQ-csonkja (IRQStub : cld / jsr callirq / jmp IRQInd) a $0314-ben
        bne @k
        lda $0314
        sta irqs
        lda $0315
        sta irqs+1
@k:     jsr $FF84               ; IOINIT
        lda #$36                ; (az IOINIT $37-et allit : a BASIC ROM eltakarna a valtozoinkat, igy az irqs-t is)
        sta $01
        jsr $FF8A               ; RESTOR (a vektorok a RAM-ban szemet : ez elott semmi mas KERNAL-hivas)
        jsr _nmi_off            ; RESTORE : a PlumE NMI-je
        jsr $FFCC               ; CLRCHN
        lda #4
        sta $0288               ; a kepernyo lapja (RAMTAS-t nem hivunk : torolne a RAM-ot)
        lda #0
        sta $C6
        jsr $FF81               ; CINT
        sei                     ; (a lanc a vegen : a gep KERNAL-ja a CINT-ben is visszaallithatja a vektorokat)
        lda $0314               ; (mar a csonkra mutat : nincs teendo)
        cmp irqs
        bne @pt
        lda $0315
        cmp irqs+1
        beq @nq
@pt:    lda irqs                ; a cc65 lanca vissza : IRQInd -> a KERNAL IRQ-ja, a $0314 -> IRQStub (egerkezelo, _inp_irq)
        sta $FB
        lda irqs+1
        sta $FC
        ldy #0                  ; (csak ha az tenyleg az IRQStub : cld / jsr / jmp)
        lda ($FB),y
        cmp #$D8
        bne @nq
        ldy #4
        lda ($FB),y
        cmp #$4C
        bne @nq
        ldy #5
        lda ($FB),y
        tax
        iny
        lda ($FB),y
        stx $FB
        sta $FC
        ldy #1
        lda $0314
        sta ($FB),y
        iny
        lda $0315
        sta ($FB),y
        lda irqs
        sta $0314
        lda irqs+1
        sta $0315
@nq:    cli
        lda #$36                ; az IOINIT $37-et allit : a program a BASIC ROM alatt fut ($A000-), ezert BASIC ki
        sta $01
        rts
; a cc65 szoftveres verem mutatojanak mentese (az elso belepeskor)
_cmd_save_sp:
        lda sp
        sta ssp
        lda sp+1
        sta ssp+1
        rts
        .endif

; --- 26f-U images (docs/IMAGES-DESIGN.md) : the RTF reader's \pict capture (OVERLAY1, with the reader) ---
; The store is at bank img_bank (slot k at k * $2000, its header at + $1F40 : 1 = raw to decode, raw offset (3), length (3)) ;
; the raw area at img_bank * 64K + $200000 (2 MB ; the bytes past it are counted, not written).
        .ifdef CMDMODE
        .export _img_bank, _rraw, _r_picbeg, _r_pich, _r_picend
        .bss
_img_bank: .res 1
_rraw:     .res 3
rraw0:     .res 3
rhn:       .res 1
rhb:       .res 1
rhdr:      .res 7
        .segment "OVERLAY1"
_r_picbeg:
        ldx #2
@c:     lda _rraw,x
        sta rraw0,x
        dex
        bpl @c
        lda #0
        sta rhn
        rts

; A = a byte of the \pict group : a hex digit (ASCII) adds a nibble
_r_pich:
        cmp #$3A
        bcs @al
        cmp #$30
        bcc @x
        sbc #$30
        jmp @d
@al:    ora #$20
        cmp #$61
        bcc @x
        cmp #$67
        bcs @x
        sbc #$56                        ; (C = 0 : - $57)
@d:     asl rhb
        asl rhb
        asl rhb
        asl rhb
        ora rhb
        sta rhb
        lda rhn
        eor #1
        sta rhn
        bne @x
        lda _rraw+2
        cmp #$20
        bcs @n
        adc #$20
        adc _img_bank
        sta _reu_addr+2
        lda _rraw
        sta _reu_addr
        lda _rraw+1
        sta _reu_addr+1
        lda #<rhb
        sta _reu_c64
        lda #>rhb
        sta _reu_c64+1
        lda #1
        sta _reu_len
        lda #0
        sta _reu_len+1
        jsr _reu_stash
@n:     inc _rraw
        bne @x
        inc _rraw+1
        bne @x
        inc _rraw+2
@x:     rts

; A = slot code ($20..) : the header (1, raw offset, length)
_r_picend:
        sec
        sbc #$20
        tax
        lsr a
        lsr a
        lsr a
        clc
        adc _img_bank
        sta _reu_addr+2
        txa
        and #7
        asl a
        asl a
        asl a
        asl a
        asl a
        ora #>$1F40
        sta _reu_addr+1
        lda #<$1F40
        sta _reu_addr
        lda #1
        sta rhdr
        ldx #2
@h:     lda rraw0,x
        sta rhdr+1,x
        dex
        bpl @h
        sec                             ; length = rraw - rraw0
        lda _rraw
        sbc rraw0
        sta rhdr+4
        lda _rraw+1
        sbc rraw0+1
        sta rhdr+5
        lda _rraw+2
        sbc rraw0+2
        sta rhdr+6
        lda #<rhdr
        sta _reu_c64
        lda #>rhdr
        sta _reu_c64+1
        lda #7
        sta _reu_len
        lda #0
        sta _reu_len+1
        jmp _reu_stash

; --- 26f-U the RTF writer (OVERLAY6) : an image's shape text, as the image tool wrote it before the save (the slot header
; +9 : its offset in the raw area (3), +12 : its length (3)) ; the bytes 1, 2, 3 in it -> the side's digits
        .export _r_imgbeg, _r_imgget
        .bss
rimga:     .res 3                       ; the text's REU address, then bytes left (fetched together)
rimgn:     .res 3
rimgs:     .res 2                       ; the side : 0 left, 3 centred, 6 right ; (a scratch byte)
        .segment "OVERLAY6"
; A = the slot code ($20..), X = the side
_r_imgbeg:
        stx rimgs
        sec
        sbc #$20
        tax
        lsr a
        lsr a
        lsr a
        clc
        adc _img_bank
        sta _reu_addr+2
        txa
        and #7
        asl a
        asl a
        asl a
        asl a
        asl a
        ora #>$1F49
        sta _reu_addr+1
        lda #<$1F49
        sta _reu_addr
        lda #<rimga
        sta _reu_c64
        lda #>rimga
        sta _reu_c64+1
        lda #6
        sta _reu_len
        lda #0
        sta _reu_len+1
        jsr _reu_fetch
        lda rimga+2                     ; (the raw area : + $200000)
        clc
        adc #$20
        adc _img_bank
        sta rimga+2
        rts

; the next piece -> outbuf ($0540) ; A = its length (0 : the end)
_r_imgget:
        ldx #128                        ; n = min(128, left, to the bank's end : the C64U REU does not carry into the bank)
        lda rimgn+1
        ora rimgn+2
        bne @n
        cpx rimgn
        bcc @n
        ldx rimgn
@n:     lda rimga+1
        cmp #$FF
        bne @n2
        lda rimga
        beq @n2
        eor #$FF                        ; $100 - low
        clc
        adc #1
        stx rimgs+1
        cmp rimgs+1
        bcs @n2
        tax
@n2:    txa
        bne :+
        rts
:       stx _reu_len
        lda #0
        sta _reu_len+1
        ldx #2
@a:     lda rimga,x
        sta _reu_addr,x
        dex
        bpl @a
        lda #<$0540
        sta _reu_c64
        lda #>$0540
        sta _reu_c64+1
        jsr _reu_fetch
        lda _reu_len                    ; address += n, left -= n
        clc
        adc rimga
        sta rimga
        bcc :+
        inc rimga+1
        bne :+
        inc rimga+2
:       sec
        lda rimgn
        sbc _reu_len
        sta rimgn
        bcs :+
        lda rimgn+1
        bne @d1
        dec rimgn+2
@d1:    dec rimgn+1
:       ldy _reu_len                    ; the side's digits
@s:     dey
        lda $0540,y
        beq @nx
        cmp #4
        bcs @nx
        adc rimgs
        tax
        lda sdtab-1,x
        sta $0540,y
@nx:    tya
        bne @s
        lda _reu_len
        ldx #0
        rts
sdtab:  .byte "221102213"               ; \shpwr, \shpwrk, posh : left (text at the right), centred, right
        .endif
