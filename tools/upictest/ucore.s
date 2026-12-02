; Upic prototipus 1 ("ucore") : A elrendezes (384x240), a szoveget a gep rajzolja a PlumE betukeszletebol (src/font.s).
; Felul 16 es alul 16 soros rogzitett sav, kozte 208 soros gyuru ; a jobb szelen gorgetosav (fix oszlopok) ; szoftveres egermutato.
; Billentyuk : CRSR / W / S = 1 sor, 1-8 = folyamatos gorgetes, +/- = vizszintes igazitas, SPACE = kilepes. Egergorgo, gorgetosav huzasa.
; C64 Ultimate, 64 MHz, PAL.
COLS    = 176                   ; a kep szelessege bajt-oszlopokban (2 pixel / oszlop) : 176 = 352 px (a $C000-$CFFF lap szabad : az overlay-ablak)
FIXC    = COLS-4                ; a gorgetosav (fix oszlopok) elso oszlopa
LIM     = 2*COLS-24             ; a szoveg jobb hatara (pixel)
SBX     = 2*COLS-8              ; a gorgetosav x-e
FIRST   = 28                    ; 256 sor
RR      = 224                   ; a gyuru sorai (28 szovegsor)
REND    = $E800
COPYR   = $F900                 ; a nullalapos oszlopok bajtjait masolo rutin (generalt)
        .ifndef ZPOFF
ZPOFF   = 3                     ; a nullalapos oszlopok kiosztasa : ((oszlop + ZPOFF) & 3) == 3
        .endif
        .ifndef ZPG
ZPG     = 1                     ; 1 : minden 4. oszlop nullalapos (126 ciklus / 16 pixel) : a VIC 1/64 resz-lopasat kompenzalja ; 0 : minden oszlop 16 ciklus
        .endif
NZP     = FIXC/4 + (ZPOFF = 3)             ; a nullalapos oszlopok szama a gorgetosav elott (ZPOFF=3 : a 187. oszlop is nullalapos : a kompenzacio nem szakad meg a fix oszlopok elott)
FIX0    = REND + 12*FIXC - NZP*ZPG    ; a gorgetosav 1. csoportja (ZPG: 47 db 11 bajtos csoport elotte)
NYB     = $F200
RTI_AT  = $F8F0
CTAB    = $F100                 ; a szintablak (8 szin x 32 bajt)
SAVEBUF = $0200
COLHI   = $0300                 ; oszlop -> lap (192 bajt)
LSLO    = $0400                 ; sorkezdetek (alsó/felső bajt), a sor kezdő színe (MAXL + 2 bejegyzes)
LSHI    = $0448
LCOL    = $0490
DIRTY   = $03C0                 ; soronkent 1 bajt : ujrarajzolando
OLSLO   = $0280                 ; a szerkesztes elotti sorkezdetek (a valtozott sorok megallapitasahoz)
OLSHI   = $02C0
MAXL    = 60                    ; a sorok legfeljebb szama (a gorgetes igy 16 bites szorzassal szamolhato)
TEXT    = $FA00                 ; a dokumentum ablaka (a 26d text[] mintajara) : legfeljebb TMAX bajt
TMAX    = 1400
        .include "doc0len.inc"
        .include "cmdimg.inc"
PAPERB  = $FF                   ; papir : vilagosszurke (15)
BARB    = $BB                   ; sav : sotetszurke (11)
BORDER  = 11                     ; a keret a savok szine (a fenti es also kepernyosor nem kulon vilagos csik)

zp_t    = $FB
zp_u    = $FC
zp_s    = $FD
zp_d    = $02
zp_c    = $04
zp_h    = $05
zp_spd  = $07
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
zp_gx   = $48                   ; 16 bit
zp_gc   = $4A
zp_gr   = $4B
zp_gy   = $4C
zp_gcol = $4D
zp_gcs  = $4E                   ; gcol << 4
zp_gw   = $4F
zp_gb   = $50
zp_lp   = $51                   ; 16 bit
zp_le   = $53                   ; 16 bit
zp_R    = $55                   ; 16 bit : a rajzolando dokumentum-sor (kep-sor)
zp_L    = $57
zp_wx   = $58                   ; 16 bit : sorszelesseg
zp_ww   = $5A                   ; 16 bit : szoszelesseg
zp_wc   = $5C                   ; a szo vegi szin
zp_ap   = $5D                   ; 16 bit : szo kezdete
zp_o    = $5F                   ; a regi vp (rajzolashoz)
zp_o2   = $60
zp_lv   = $61                   ; 16 bit : az utolso vt (ugrashoz)
zp_jw   = $63                   ; hany keret ota stabil a messze cel
zp_gn   = $64                   ; a rajzolando sorok szama
zp_p0   = $66                   ; 5 oszlop-mutato (lo, hi) a gyors rajzolohoz
zp_p1   = $68
zp_p2   = $6A
zp_p3   = $6C
zp_p4   = $6E
zp_fnt  = $70                   ; 0 normal, 1 kis betukeszlet
zp_cl   = $71                   ; a kurzor sora (0..DOCL-1)
zp_cpo  = $72                   ; 16 bit : a kurzor alatti karakter helye a szovegfolyamban
zp_tx   = $74                   ; 16 bit : fuggoleges mozgas cel-x
zp_dfl  = $76                   ; a kurzor ki van rajzolva
zp_dcl  = $77
zp_dx   = $78                   ; 16 bit
zp_dw   = $7A
zp_dvp  = $7B                   ; 16 bit : a vp a kirajzolaskor
zp_ca   = $7D
zp_hasn  = $F2                  ; a dokumentumnak van neve
zp_ct    = $BD                  ; CTRL lenyomva
zp_modal = $BC                  ; requester nyitva (az overlay kezeli)
zp_len  = $86                   ; 16 bit : a dokumentum hossza
zp_nl   = $88                   ; az utolso sor indexe
zp_lcr  = $89                   ; az utolso sor bekezdesvegevel (CR) vegzodott
zp_eol  = $8A                   ; a sor vege (tordeleshez)
zp_vmx  = $8B                   ; 16 bit : a gorgetes vege (sor-egysegben)
zp_sh   = $C0                   ; SHIFT lenyomva
zp_ki   = $C1                   ; a lenyomott billentyu (0..63)
zp_kh   = $C2                   ; a tartott billentyu + 1 (0 : nincs)
zp_kr   = $C3                   ; ismetles-szamlalo
zp_nw   = $C4                   ; 1 : uj lenyomas
zp_ic   = $C5                   ; a beirando karakter
zp_onl  = $C6                   ; a szerkesztes elotti utolso sor
zp_ol   = $C7                   ; a szerkesztes elotti kurzorsor
zp_dd   = $CA                   ; a szerkesztes eltolasa : 1 (beszuras) / $FF (torles)
zp_dn   = $CC                   ; ebben a keretben meg rajzolhato sorok
zp_ed   = $CD                   ; ebben a keretben volt szerkesztes
zp_lc   = $CB                   ; a vizsgalt sor
zp_ls   = $C8                   ; az ujrarajzolando sorok kezdete
zp_lend = $C9                   ; vege
zp_pp   = $8D                   ; 16 bit : a pad-sled belepesi cime (RULER)
zp_ph   = $8F                   ; a pad ciklusai 0..15 (RULER)
zp_podd = $7E                   ; (RULER) paratlan ciklus
zp_jb   = $7F                   ; ugras mod : a gyuru sorait kihagyjuk, rajzolunk (a savok maradnak)
zp_drag = $80                   ; a fogo huzasa
zp_bp   = $81                   ; a gomb az elozo keretben le volt nyomva
zp_go   = $82                   ; a fogo megfogasi helye (sor a fogoban)
zp_jq   = $83                   ; lapozas : ugras kerese
zp_fh   = $84                   ; F gomb : az elozo keretben nyomva
zp_fp   = $85                   ; F gomb : ebben a keretben nyomva
zp_cb   = $7E

        .import _font_width, _font_bits
        .import __RODATA_LOAD__, __RODATA_RUN__, __RODATA_SIZE__
        .import __PARA_LOAD__, __PARA_RUN__, __PARA_SIZE__
        .import __CODE2_LOAD__, __CODE2_RUN__, __CODE2_SIZE__
        .import __STUB_LOAD__, __STUB_RUN__
        .import __OVL1_LOAD__, __OVL1_RUN__, __OVL1_SIZE__
        .import __SDB_LOAD__, __SDB_RUN__, __SDB_SIZE__

        .segment "LOADADDR"
        .word $0801
        .segment "CODE"
        .word nxt
        .word 10
        .byte $9E, "2061", 0
nxt:    .word 0
start:                                  ; $080D
        lda #0
        sta zp_hasn
        lda #<DOC0LEN
        sta zp_len
        lda #>DOC0LEN
        sta zp_len+1
        jsr init1
cont:
        ; a puffer : sav / papir / sav ; a gorgetosav oszlopai (188-191) : track
        lda #0
        sta zp_c
@ic:    ldx zp_c
        lda COLHI,x
        sta zp_d+1
        lda #0
        sta zp_d
        ldy #0
        lda #BARB
@i1:    sta (zp_d),y
        iny
        cpy #16
        bne @i1
        lda zp_c
        cmp #FIXC
        bcs @tr
        lda #PAPERB
        bne @i2
@tr:    lda #$CC
        ldx zp_c
        cpx #FIXC
        bne @i2
        lda #$C0                        ; az elso oszlop bal pixele fekete
@i2:    sta (zp_d),y
        iny
        cpy #RR+16
        bne @i2
        lda #BARB
@i3:    sta (zp_d),y
        iny
        bne @i3
        inc zp_c
        lda zp_c
        cmp #COLS
        bne @ic
        jsr layout
        ; allapot
        lda #0
        sta zp_vp
        sta zp_vp+1
        sta zp_vt
        sta zp_vt+1
        sta zp_spd
        sta zp_dbn
        sta zp_frac
        sta zp_wh
        sta zp_wp
        sta zp_ck
        sta zp_cp
        sta zp_ns3
        sta zp_btn
        sta zp_jw
        lda #$FF
        sta zp_tp
        sta zp_lv
        sta zp_lv+1
        lda #0
        sta zp_jb
        sta zp_drag
        sta zp_bp
        sta zp_jq
        sta zp_fh
        sta zp_fp
        sta zp_cl
        sta zp_dfl
        sta zp_tx+1
        lda #16
        sta zp_tx
        lda #0
        sta zp_cpo
        sta zp_cpo+1
        jsr calc_vmax
        lda #DLY0
        sta zp_dly
        .ifdef RULER
        lda #0
        sta zp_ph
        sta zp_podd
        .endif
        lda #<192
        sta zp_mx
        lda #0
        sta zp_mx+1
        lda #120
        sta zp_my
        lda $D419
        sta zp_px
        lda $D41A
        sta zp_py
        ; a kezdo ablak : 0..207. sor
        lda #0
        sta zp_R
        sta zp_R+1
        lda #<RR
        sta zp_wx
        lda #>RR
        sta zp_wx+1
        jsr draw_range
        .ifdef RULER
        jsr ruler
        .else
        jsr bands
        .endif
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
        ldy #0                          ; felso sav
@t:     jsr doline
        iny
        cpy #16
        bne @t
        lda zp_jb
        beq @ring
        jsr jump_work
        jmp @bot
@ring:  ldy zp_s16                      ; gyuru, 1. szakasz
@m1:    jsr doline
        iny
        cpy #RR+16
        bne @m1
        ldy #16                         ; gyuru, 2. szakasz
        cpy zp_s16
        beq @m2e
@m2:    jsr doline
        iny
        cpy zp_s16
        bne @m2
@m2e:
@bot:   ldy #RR+16                      ; also sav (puffersorok 224-239)
@b:     jsr doline
        iny
        bne @b
        jmp free

        .ifndef DLY0
        .if ZPG
DLY0    = 31                    ; 352 px-es kep, ZPOFF=3 : dx=0 (kozepre igazitva), 0 eltero pixel
        .else
DLY0    = 58
        .endif
        .endif

        .segment "TIMING"
doline:
        lda zp_sr                       ; a fix oszlopok (gorgetosav) sora = a kepernyosor
        sta FIX0+1
        sta FIX0+13
        sta FIX0+25
        sta FIX0+37
@w:     lda $D012
        cmp zp_ln
        bne @w
        lda #$80
        sta $D031
        lda #$8F
        sta $D031
        .if ZPG
        jsr COPYR                       ; a 4. oszlopok bajtjai a nullalapra (ez a kesleltetes resze)
        .endif
        .ifdef RULER
        jsr padcyc                      ; a fazis 1 ciklusos hangolasa
        .else
        .if ZPG
        ldx #8                          ; fix fazis-kesleltetes : 48 ciklus (a meresek szerint a 8-9. fazis rossz, a 0-1. kozepen van a jo tartomanynak)
@ph:    dex
        bne @ph
        .if ZPOFF <> 3
        bit zp_t
        nop
        nop
        .endif
        .endif
        .endif
        ldx zp_dly
        beq @d1
@d0:    dex
        sta zp_t
        bne @d0
@d1:    jsr REND
        inc zp_ln
        inc zp_sr
        rts
        .segment "CODE"

; REU DMA : A = parancs ($90 stash, $91 fetch), X = betukeszlet-hely (0/1), zp_s = C64 cim ; 1422 bajt
fontdma:
        sta zp_t
        lda zp_s
        sta $DF02
        lda zp_s+1
        sta $DF03
        lda #0
        sta $DF04
        txa
        asl
        asl
        asl
        clc
        adc #$10
        sta $DF05
        lda #0
        sta $DF06
        lda #<1422
        sta $DF07
        lda #>1422
        sta $DF08
        lda #0
        sta $DF0A
        lda zp_t
        sta $DF01
        rts

; betukeszlet-csere : az uj betukeszlet betoltese, uj tordeles, az ablak ujrarajzolasa
togfont:
        lda zp_fnt
        eor #1
        sta zp_fnt
        tax
        lda #<_font_width
        sta zp_s
        lda #>_font_width
        sta zp_s+1
        lda #$91
        jsr fontdma
        jsr layout
        jsr calc_vmax
        jsr find_line
        jsr cur_settx
        jmp jump_start

; vp-tol az egesz ablak ujrarajzolasa ugras modban
jump_start:
        lda zp_vp
        sta zp_R
        clc
        adc #RR
        sta zp_wx
        lda zp_vp+1
        sta zp_R+1
        adc #0
        sta zp_wx+1
        lda #1
        sta zp_jb
        rts

; ======================= szoveg =======================
; A = a dokumentum bajtja a zp_lp helyen (TEXT + zp_lp)
fetch:  lda zp_lp+1
        clc
        adc #>TEXT
        sta zp_s+1
        lda zp_lp
        sta zp_s
        ldy #0
        lda (zp_s),y
        rts

; a sorkezdetek felepitese : LSLO/LSHI/LCOL [0..nl+1] ; zp_nl = az utolso sor ; a CR (13) bekezdesvege
layout:
        lda #0
        sta zp_lp
        sta zp_lp+1
        sta zp_wc                       ; folyo szin (fekete)
        sta zp_L
        sta zp_lcr
@ln:    ldx zp_L
        lda zp_lp
        sta LSLO,x
        lda zp_lp+1
        sta LSHI,x
        lda zp_wc
        sta LCOL,x
        lda zp_lp                       ; a dokumentum vege ?
        cmp zp_len
        bne @lc
        lda zp_lp+1
        cmp zp_len+1
        bne @lc
        jmp @end
@lc:    cpx #MAXL-1
        bcc @l2
        jmp @end
@l2:    lda #0
        sta zp_wx
        sta zp_wx+1
        sta zp_eol
        sta zp_lcr
@wd:    lda zp_lp                       ; a szo kezdete
        sta zp_ap
        lda zp_lp+1
        sta zp_ap+1
        lda zp_wc
        sta zp_gcol                     ; (a szo vegi szin)
        lda #0
        sta zp_ww
        sta zp_ww+1
@ch:    lda zp_lp
        cmp zp_len
        bne @c1
        lda zp_lp+1
        cmp zp_len+1
        bne @c1
        lda #1                          ; a dokumentum vege a szon belul : a sor vege
        sta zp_eol
        jmp @s2
@c1:    jsr fetch
        cmp #32
        bne @c2
        jmp @sp
@c2:    cmp #13
        bne @c3
        jmp @cr
@c3:    cmp #$C0
        bcc @c4
        and #$0F                        ; szinjelzo
        sta zp_gcol
        jmp @nx
@c4:    cmp #32
        bcc @nx                         ; egyeb vezerlokod : kihagyjuk
        sec
        sbc #32
        tax
        lda _font_width,x
        clc
        adc zp_ww
        sta zp_ww
        bcc @nx
        inc zp_ww+1
@nx:    inc zp_lp
        bne @ch
        inc zp_lp+1
        jmp @ch
@cr:    inc zp_lp                       ; bekezdesvege : a CR elfogyasztva, a sor vege
        bne @cr1
        inc zp_lp+1
@cr1:   lda #1
        sta zp_eol
        sta zp_lcr
        jmp @s2
@sp:    inc zp_lp                       ; a szokoz a szohoz tartozik
        bne @s1
        inc zp_lp+1
@s1:    lda _font_width                 ; a szokoz szelessege (index 0)
        clc
        adc zp_ww
        sta zp_ww
        bcc @s2
        inc zp_ww+1
@s2:    lda zp_wx                       ; belefer ? x == 0 vagy x + szo <= 352
        ora zp_wx+1
        beq @take
        lda zp_wx
        clc
        adc zp_ww
        sta zp_t
        lda zp_wx+1
        adc zp_ww+1
        sta zp_u
        cmp #>LIM
        bcc @take
        bne @brk
        lda zp_t
        cmp #<LIM+1
        bcc @take
@brk:   lda zp_ap                       ; nem fer : a szo a kovetkezo soré
        sta zp_lp
        lda zp_ap+1
        sta zp_lp+1
        lda #0
        sta zp_lcr
        jmp @eol
@take:  lda zp_wx
        clc
        adc zp_ww
        sta zp_wx
        lda zp_wx+1
        adc zp_ww+1
        sta zp_wx+1
        lda zp_gcol
        sta zp_wc
        lda zp_eol
        bne @eol
        jmp @wd
@eol:   inc zp_L
        jmp @ln
@end:   lda zp_lcr                      ; a vegso (len-nel kezdodo) sor : csak ha az elozo CR-rel vegzodott, kulonben az elozo a vegso
        bne @e1
        lda zp_L
        beq @e1
        dec zp_L
        lda zp_L
        sta zp_nl
        rts
@e1:    lda zp_L
        sta zp_nl
        ldx zp_L
        lda zp_len
        sta LSLO+1,x
        lda zp_len+1
        sta LSHI+1,x
        rts

; a gorgetes vege : (nl + 1) * 8 - RR (nem negativ)
calc_vmax:
        lda zp_nl
        clc
        adc #1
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
        sbc #<RR
        sta zp_vmx
        lda zp_u
        sbc #>RR
        sta zp_vmx+1
        bcs @ok
        lda #0
        sta zp_vmx
        sta zp_vmx+1
@ok:    jmp clampvt


setcol: and #7
        sta zp_gcol
        asl
        asl
        asl
        asl
        sta zp_gcs
        asl                             ; c*32 : a szin tablaja ($0700 + c*32)
        sta sm_a1+1
        sta sm_a2+1
        sta sm_a3+1
        sta sm_a4+1
        clc
        adc #16
        sta sm_b1+1
        sta sm_b2+1
        sta sm_b3+1
        sta sm_b4+1
        rts

        .ifndef RULER
; zp_gc = betu, zp_gx = x, zp_gr = glyph-sor, zp_gy = puffersor, zp_gcol/zp_gcs = szin ; zp_gx += szelesseg
glyph_row:
        lda zp_gc
        sec
        sbc #32
        tax
        lda _font_width,x
        sta zp_gw
        lda #0
        sta zp_s+1
        txa
        asl
        rol zp_s+1
        asl
        rol zp_s+1
        asl
        rol zp_s+1
        clc
        adc #<_font_bits
        sta zp_s
        lda zp_s+1
        adc #>_font_bits
        sta zp_s+1
        ldy zp_gr
        lda (zp_s),y
        sta zp_gb
        ldx zp_gw
        beq @r
@l:     asl zp_gb
        bcc @sk
        jsr putpix
@sk:    inc zp_gx
        bne @n
        inc zp_gx+1
@n:     dex
        bne @l
@r:     rts

putpix: lda zp_gx+1
        lsr
        lda zp_gx
        ror                             ; oszlop = x >> 1
        tay
        lda COLHI,y
        sta zp_d+1
        lda zp_gy
        sta zp_d
        ldy #0
        lda zp_gx
        and #1
        bne @odd
        lda (zp_d),y
        and #$F0
        ora zp_gcol
        sta (zp_d),y
        rts
@odd:   lda (zp_d),y
        and #$0F
        ora zp_gcs
        sta (zp_d),y
        rts

        .endif
; A (lo) / X (hi) mod 208
mod208:
@m:     cpx #0
        bne @s
        cmp #RR
        bcc @d
@s:     sec
        sbc #RR
        bcs @m
        dex
        jmp @m
@d:     rts

; ---- gyors rajzolo : a zp_R .. zp_wx (kizaro) kozotti dokumentum-sorok a gyuruben, soronkent legfeljebb 8 sor egyszerre
draw_range:
@l:     lda zp_R
        cmp zp_wx
        bne @go
        lda zp_R+1
        cmp zp_wx+1
        beq @e
@go:    jsr draw_step
        jmp @l
@e:     rts

; egy darab : a zp_R-tol legfeljebb a sor vegeig (8 sor), R-t lepteti
draw_step:
        lda zp_R
        and #7
        sta zp_gr
        lda zp_R+1
        sta zp_t
        lda zp_R
        lsr zp_t
        ror
        lsr zp_t
        ror
        lsr zp_t
        ror
        sta zp_L
        lda #8
        sec
        sbc zp_gr
        sta zp_gn
        lda zp_wx                       ; maradek = veg - R
        sec
        sbc zp_R
        sta zp_t
        lda zp_wx+1
        sbc zp_R+1
        bne @ok
        lda zp_t
        cmp zp_gn
        bcs @ok
        sta zp_gn
@ok:    lda zp_R
        ldx zp_R+1
        jsr mod208
        clc
        adc #16
        sta zp_gy
        jsr draw_rows
        lda zp_R
        clc
        adc zp_gn
        sta zp_R
        bcc @r
        inc zp_R+1
@r:     rts


; ugras mod a kepkeretben : a gyuru sorait kihagyjuk (sima papir), a rajzolasra felhasznaljuk az idot, a savok megmaradnak
jump_work:
        lda zp_ln
        clc
        adc #RR
        sta zp_ln
        lda zp_sr
        clc
        adc #RR
        sta zp_sr
@l:     lda $D011
        bmi @e
        lda $D012
        cmp #250
        bcs @e
        lda zp_R
        cmp zp_wx
        bne @w
        lda zp_R+1
        cmp zp_wx+1
        beq @fin
@w:     jsr draw_step
        jmp @l
@fin:   lda #0
        sta zp_jb
@e:     rts

; a zp_L sor szovege : zp_gr-tol zp_gn sor, a puffersorok zp_gy-tol (egymas utan)
draw_rows:
        ldx zp_L
        cpx zp_nl
        beq @ok
        bcc @ok
        lda #0                          ; a dokumentum utan : ures sor
        sta zp_lp
        sta zp_lp+1
        sta zp_le
        sta zp_le+1
        beq @sc
@ok:    lda LSLO,x
        sta zp_lp
        lda LSHI,x
        sta zp_lp+1
        lda LSLO+1,x
        sta zp_le
        lda LSHI+1,x
        sta zp_le+1
        lda LCOL,x
@sc:    jsr setcol
        lda #16
        sta zp_gx
        lda #0
        sta zp_gx+1
@t:     lda zp_lp
        cmp zp_le
        bne @go
        lda zp_lp+1
        cmp zp_le+1
        beq @tail
@go:    jsr fetch
        cmp #$C0
        bcs @mk
        cmp #32
        bcc @nx                         ; CR, vezerlokodok : nincs kirajzolas
        sta zp_gc
        jsr glyph_blk
        jmp @nx
@mk:    and #$0F
        jsr setcol
@nx:    inc zp_lp
        bne @t
        inc zp_lp+1
        jmp @t
@tail:  lda zp_gx+1                     ; a szoveg utani resz torlese : x>>1 .. 187. oszlop
        lsr
        lda zp_gx
        ror
        tax
@tc:    lda COLHI,x
        sta zp_p0+1
        lda zp_gy
        sta zp_p0
        ldy #0
        lda #PAPERB
@tr:    sta (zp_p0),y
        iny
        cpy zp_gn
        bne @tr
        inx
        cpx #FIXC
        bne @tc
        rts

; zp_gc = betu (szokoz is : nulla minta), zp_gx = x, zp_gr = elso glyph-sor, zp_gn sor, zp_gy = elso puffersor. A betu 8 pixeles teruletet
; teljesen felulirja (balrol jobbra haladva a kovetkezo betu felulirja a sajatjat), zp_gx += szelesseg.
glyph_blk:
        lda zp_gc
        sec
        sbc #32
        tax
        lda _font_width,x
        sta zp_gw
        lda #0
        sta zp_s+1
        txa
        asl
        rol zp_s+1
        asl
        rol zp_s+1
        asl
        rol zp_s+1
        clc
        adc #<_font_bits
        sta zp_s
        lda zp_s+1
        adc #>_font_bits
        sta zp_s+1
        lda zp_s                        ; + az elso glyph-sor
        clc
        adc zp_gr
        sta zp_s
        bcc @a
        inc zp_s+1
@a:     lda zp_gx+1                     ; oszlop = x >> 1
        lsr
        lda zp_gx
        ror
        tax
        lda zp_gy
        sta zp_p0
        sta zp_p1
        sta zp_p2
        sta zp_p3
        sta zp_p4
        lda COLHI,x
        sta zp_p0+1
        lda COLHI+1,x
        sta zp_p1+1
        lda COLHI+2,x
        sta zp_p2+1
        lda COLHI+3,x
        sta zp_p3+1
        lda COLHI+4,x
        sta zp_p4+1
        ldy #0
        lda zp_gx
        and #1
        bne gb_odd
gb_ev:    lda (zp_s),y
        sta zp_gb
        lsr
        lsr
        lsr
        lsr
        tax
sm_a1:  lda CTAB,x
        sta (zp_p0),y
sm_b1:  lda CTAB+16,x
        sta (zp_p1),y
        lda zp_gb
        and #15
        tax
sm_a2:  lda CTAB,x
        sta (zp_p2),y
sm_b2:  lda CTAB+16,x
        sta (zp_p3),y
        iny
        cpy zp_gn
        bne gb_ev
        jmp gb_adv
gb_odd:   lda (zp_s),y                    ; paratlan x : a minta 1 pixellel eltolva ; az 1. bajt also nibble-je a regi
        asl
        sta zp_gb
        lda (zp_p0),y
        and #$0F
        bcs gb_s0
        ora #$F0
        bne gb_w0
gb_s0:    ora zp_gcs
gb_w0:    sta (zp_p0),y
        lda zp_gb
        lsr
        lsr
        lsr
        lsr
        tax
sm_a3:  lda CTAB,x
        sta (zp_p1),y
sm_b3:  lda CTAB+16,x
        sta (zp_p2),y
        lda zp_gb
        and #15
        tax
sm_a4:  lda CTAB,x
        sta (zp_p3),y
sm_b4:  lda CTAB+16,x
        sta (zp_p4),y
        iny
        cpy zp_gn
        bne gb_odd
gb_adv:   lda zp_gx
        clc
        adc zp_gw
        sta zp_gx
        bcc @r
        inc zp_gx+1
@r:     rts

; ======================= szovegkurzor =======================
; A (karakter) -> A = szelesseg ; a vezerlokodok (CR, a doksi vege) szokoz-szelessegu cellak
cwid:   cmp #32
        bcs @a
        lda #32
@a:     sec
        sbc #32
        tax
        lda _font_width,x
        rts

; zp_cl, zp_cpo -> zp_gx (x), zp_gw (a karakter szelessege)
cur_geom:
        ldx zp_cl
        lda LSLO,x
        sta zp_lp
        lda LSHI,x
        sta zp_lp+1
        lda #16
        sta zp_gx
        lda #0
        sta zp_gx+1
@l:     lda zp_lp
        cmp zp_cpo
        bne @s
        lda zp_lp+1
        cmp zp_cpo+1
        beq @e
@s:     jsr fetch
        cmp #$C0
        bcs @nx
        jsr cwid
        clc
        adc zp_gx
        sta zp_gx
        bcc @nx
        inc zp_gx+1
@nx:    inc zp_lp
        bne @l
        inc zp_lp+1
        jmp @l
@e:     jsr fetch
        jsr cwid
        sta zp_gw
        rts

; A = fetch a zp_lp helyen a markereket atlepve (elore)
skipmk: jsr fetch
        cmp #$C0
        bcc @r
        inc zp_lp
        bne skipmk
        inc zp_lp+1
        jmp skipmk
@r:     rts

; a kurzor sora a zp_cpo-bol : a legnagyobb L (<= nl), amelyre LSLO[L] <= cpo
find_line:
        ldx #0
@l:     cpx zp_nl
        bcs @d
        lda LSHI+1,x
        cmp zp_cpo+1
        bcc @n
        bne @d
        lda LSLO+1,x
        cmp zp_cpo
        beq @n
        bcs @d
@n:     inx
        bne @l
@d:     stx zp_cl
        rts

; a kurzor jobbra : a kovetkezo karakterre (a CR-en at a kovetkezo sor elejere), a dokumentum vege utan nem
cur_right:
        lda zp_cpo
        sta zp_lp
        lda zp_cpo+1
        sta zp_lp+1
        cmp zp_len+1
        bcc @go
        bne @x
        lda zp_lp
        cmp zp_len
        bcs @x
@go:    inc zp_lp
        bne @a
        inc zp_lp+1
@a:     jsr skipmk
        lda zp_lp
        sta zp_cpo
        lda zp_lp+1
        sta zp_cpo+1
        jsr find_line
        jmp cur_settx
@x:     rts

; a kurzor balra
cur_left:
        lda zp_cpo
        ora zp_cpo+1
        beq @x
        lda zp_cpo
        sec
        sbc #1
        sta zp_lp
        lda zp_cpo+1
        sbc #0
        sta zp_lp+1
@bk:    lda zp_lp                       ; markerek atlepese visszafele
        ora zp_lp+1
        beq @ok
        jsr fetch
        cmp #$C0
        bcc @ok
        lda zp_lp
        sec
        sbc #1
        sta zp_lp
        lda zp_lp+1
        sbc #0
        sta zp_lp+1
        jmp @bk
@ok:    lda zp_lp
        sta zp_cpo
        lda zp_lp+1
        sta zp_cpo+1
        jsr find_line
        jmp cur_settx
@x:     rts

cur_settx:
        jsr cur_geom
        lda zp_gx
        sta zp_tx
        lda zp_gx+1
        sta zp_tx+1
        rts

; fuggoleges mozgas : zp_cl mar az uj sor ; a kurzor a zp_tx-hez legkozelebbi karakterre
cur_place:
        ldx zp_cl
        lda LSLO,x
        sta zp_lp
        lda LSHI,x
        sta zp_lp+1
        lda LSLO+1,x
        sta zp_ca
        lda LSHI+1,x
        sta zp_cb
        jsr skipmk
        lda zp_lp                       ; alapertek : a sor elso karaktere
        sta zp_cpo
        lda zp_lp+1
        sta zp_cpo+1
        lda #16
        sta zp_gx
        lda #0
        sta zp_gx+1
@l:     lda zp_lp+1                     ; vege ?
        cmp zp_cb
        bcc @c
        bne @e
        lda zp_lp
        cmp zp_ca
        bcs @e
@c:     jsr skipmk
        lda zp_lp
        sta zp_cpo                      ; ez a legjobb eddig
        lda zp_lp+1
        sta zp_cpo+1
        jsr fetch
        jsr cwid
        sta zp_gw
        clc
        adc zp_gx                       ; x + w > tx ? akkor ez az
        sta zp_t
        lda zp_gx+1
        adc #0
        sta zp_u
        lda zp_u
        cmp zp_tx+1
        bcc @adv
        bne @e
        lda zp_t
        cmp zp_tx
        bcs @e
@adv:   lda zp_t
        sta zp_gx
        lda zp_u
        sta zp_gx+1
        inc zp_lp
        bne @l
        inc zp_lp+1
        jmp @l
@e:     rts

cur_up: lda zp_cl
        beq @x
        dec zp_cl
        jsr cur_place
        jmp cur_view
@x:     rts
cur_dn: lda zp_cl
        cmp zp_nl
        bcs @x
        inc zp_cl
        jsr cur_place
        jmp cur_view
@x:     rts

; a nezet kovesse a kurzort : 8*cl - vt a [24, 200) tartomanyban maradjon
cur_view:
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
        sta zp_ca
        lda zp_u
        sta zp_cb                       ; 8*cl
        sec
        lda zp_t
        sbc zp_vt
        sta zp_t
        lda zp_u
        sbc zp_vt+1
        sta zp_u
        bmi @up
        bne @dn
        lda zp_t
        cmp #24
        bcc @up
        cmp #200
        bcs @dn
        rts
@up:    lda zp_ca                       ; vt = 8*cl - 24
        sec
        sbc #24
        sta zp_vt
        lda zp_cb
        sbc #0
        sta zp_vt+1
        jmp clampvt
@dn:    lda zp_ca                       ; vt = 8*cl - 192
        sec
        sbc #192
        sta zp_vt
        lda zp_cb
        sbc #0
        sta zp_vt+1
        jmp clampvt

; kirajzolas / torles (ugyanaz a XOR) : a kurzor-cella lathato soraiban
cur_draw:
        jsr cur_geom
        lda zp_cl
        sta zp_dcl
        lda zp_gx
        sta zp_dx
        lda zp_gx+1
        sta zp_dx+1
        lda zp_gw
        sta zp_dw
        lda zp_vp
        sta zp_dvp
        lda zp_vp+1
        sta zp_dvp+1
        lda #1
        sta zp_dfl
        jmp cur_flip
cur_erase:
        lda zp_dfl
        beq @r
        lda #0
        sta zp_dfl
        jmp cur_flip
@r:     rts

cur_flip:
        lda zp_dcl                      ; (u:t) = 8*dcl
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
        sta zp_ca
        lda zp_u
        sta zp_cb
        ldx zp_u
        lda zp_t
        jsr mod208
        clc
        adc #16
        sta zp_gy                       ; a cella elso puffersora
        lda zp_dvp                      ; rmin = max(0, vp - 8*dcl), nincs lathato sor ha >= 8
        sec
        sbc zp_ca
        sta zp_t
        lda zp_dvp+1
        sbc zp_cb
        sta zp_u
        bmi @r0
        bne @none
        lda zp_t
        cmp #8
        bcs @none
        sta zp_e
        jmp @rx
@none: rts
@r0:    lda #0
        sta zp_e
@rx:    lda zp_dvp                      ; rmax1 = min(8, vp + 224 - 8*dcl)
        clc
        adc #<224
        sta zp_t
        lda zp_dvp+1
        adc #>224
        sta zp_u
        lda zp_t
        sec
        sbc zp_ca
        sta zp_t
        lda zp_u
        sbc zp_cb
        sta zp_u
        bmi @none
        bne @r8
        lda zp_t
        cmp #8
        bcc @rm
@r8:    lda #8
@rm:    sta zp_f
        cmp zp_e
        beq @none
        bcc @none
        lda zp_dx+1                     ; elso oszlop
        lsr
        lda zp_dx
        ror
        sta zp_h
        lda zp_dx                       ; utolso pixel : xe = dx + dw - 1
        clc
        adc zp_dw
        sta zp_t
        lda zp_dx+1
        adc #0
        sta zp_u
        lda zp_t
        sec
        sbc #1
        sta zp_t
        lda zp_u
        sbc #0
        lsr
        lda zp_t
        ror
        sta zp_gb                       ; utolso oszlop
        ldx zp_h
@c:     lda COLHI,x
        sta zp_p0+1
        lda zp_gy
        sta zp_p0
        lda #$FF
        sta zp_gc
        cpx zp_h
        bne @n1
        lda zp_dx
        and #1
        beq @n1
        lda #$F0
        sta zp_gc
@n1:    cpx zp_gb
        bne @n2
        lda zp_t                        ; xe paros : csak az also nibble
        and #1
        bne @n2
        lda zp_gc
        and #$0F
        sta zp_gc
@n2:    ldy zp_e
@r:     lda (zp_p0),y
        eor zp_gc
        sta (zp_p0),y
        iny
        cpy zp_f
        bne @r
        inx
        cpx zp_gb
        beq @c
        bcc @c
        rts

.ifdef RULER
        .segment "TIMING"
; pontos ciklus-kesleltetes : 2*(ph>>1) + (ph&1) ciklus a konstans folott
padcyc: lda zp_ph
        lsr
        sta zp_t
        lda #<padend
        sec
        sbc zp_t
        sta zp_pp
        lda #>padend
        sbc #0
        sta zp_pp+1
        jmp (zp_pp)
        nop
        nop
        nop
        nop
        nop
        nop
        nop
padend: lda zp_podd
        bne @o
@o:     rts
        .segment "CODE"
; meresi kep : a pixelek szine 1..15 ciklikusan (minden pixel kulon szin) : a megismetlodes / kihagyas a folyamban kimerheto
ruler:  lda #0
        sta zp_c
        lda #1
        sta zp_h                        ; az oszlop 0. sorabeli paros pixelenek szine
@c:     ldx zp_c
        lda COLHI,x
        sta zp_d+1
        lda #0
        sta zp_d
        tay
        lda zp_h
        sta zp_e                        ; a paros pixel szine ebben a sorban
@r:     lda zp_e                        ; a paratlan pixel : +1
        clc
        adc #1
        cmp #16
        bcc @a
        lda #1
@a:     asl
        asl
        asl
        asl
        ora zp_e
        sta (zp_d),y
        lda zp_e                        ; a kovetkezo sor : +1 (a szin a sorral is valtozik)
        clc
        adc #1
        cmp #16
        bcc @b
        lda #1
@b:     sta zp_e
        iny
        bne @r
        lda zp_h                        ; a kovetkezo oszlop : +2
        clc
        adc #2
        cmp #16
        bcc @d
        sbc #15
@d:     sta zp_h
        inc zp_c
        lda zp_c
        cmp #COLS
        bne @c
        rts
.endif

        .ifndef RULER
; a savok szovege es a gorgetosav (egyszer, indulaskor)
bands:  lda #<mtxt
        sta zp_lp
        lda #>mtxt
        sta zp_lp+1
        lda #8
        sta zp_gx
        lda #0
        sta zp_gx+1
        lda #1
        jsr setcol                      ; feher
        lda #4
        sta zp_gy
        jsr btxt
        lda #<stxt
        sta zp_lp
        lda #>stxt
        sta zp_lp+1
        lda #16
        sta zp_gx
        lda #0
        sta zp_gx+1
        lda #RR+16+4
        sta zp_gy
        jsr btxt
        rts
; zp_lp : nullaval lezart szoveg (ASCII), zp_gx, zp_gy = a sav felso pixelsora
btxt:   lda zp_gx
        sta zp_wx
        lda zp_gx+1
        sta zp_wx+1
        lda #0
        sta zp_gr
@r:     lda zp_wx
        sta zp_gx
        lda zp_wx+1
        sta zp_gx+1
        ldy #0
        sty zp_o
@c:     ldy zp_o
        lda (zp_lp),y
        beq @e
        sta zp_gc
        jsr glyph_row
        inc zp_o
        jmp @c
@e:     inc zp_gy
        inc zp_gr
        lda zp_gr
        cmp #8
        bne @r
        rts

        .endif

; ======================= szabad ido =======================
free:
        lda #0
        sta zp_ed
        lda zp_jb
        bne @nj
        jsr ptr_erase
        jsr cur_erase
@nj:
        jsr mouse_read
        lda zp_fp
        sta zp_fh
        lda #0
        sta zp_fp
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
@wsame: jsr keys                       ; billentyuk (CODE2)
        jsr draw_dirty
        lda zp_modal                    ; requester : modalis
        beq @c1
        jsr ov_poll
        jmp @done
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
@nwh:   ; gorgetosav : a fogora nyomva huzas, a szabad reszre nyomva lapozas
        lda zp_btn
        bne @bd
        lda #0
        sta zp_bp
        sta zp_drag
        jmp @nb
@bd:    lda zp_drag
        beq @nd1
        jmp @dgo
@nd1:   lda zp_bp
        beq @pr
        jmp @nb                         ; tartott gomb, nem huzas
@pr:    lda #1
        sta zp_bp
        lda zp_mx+1
        beq @nbj
        lda zp_mx
        cmp #(SBX-256)
        bcs @bar
@nbj:   jmp @nb
@bar:   lda zp_my                       ; hol : a fogo sorai 16+tp .. +31
        sec
        sbc #16
        bcc @above
        sec
        sbc zp_tp
        bcc @above
        cmp #32
        bcs @below
        sta zp_go                       ; megfogtuk a fogot
        lda #1
        sta zp_drag
        jmp @dgo
@above: lda zp_vt                       ; lapozas fel : egy ablaknyi - 2 sor
        sec
        sbc #<(RR-16)
        sta zp_vt
        lda zp_vt+1
        sbc #>(RR-16)
        sta zp_vt+1
        jmp @pg
@below: lda zp_vt
        clc
        adc #<(RR-16)
        sta zp_vt
        lda zp_vt+1
        adc #>(RR-16)
        sta zp_vt+1
@pg:    jsr clampvt
        lda #1
        sta zp_jq
        jmp @nb
@dgo:   lda zp_my                       ; huzas : a fogo teteje = my - 16 - go
        sec
        sbc #16
        bcs @g1
        lda #0
@g1:    sec
        sbc zp_go
        bcs @g2
        lda #0
@g2:    cmp #193
        bcc @t2
        lda #192
@t2:    pha                             ; vt = t * vmx / 192
        lda zp_vmx
        sta zp_ca
        lda zp_vmx+1
        sta zp_cb
        pla
        jsr mul168
        lda #192
        sta zp_e
        lda #0
        sta zp_f
        jsr div16
        lda zp_t
        sta zp_vt
        lda zp_u
        sta zp_vt+1
        jsr clampvt
@nb:
@nr:    lda zp_jb                       ; ugras alatt nincs lepes
        beq @nr1
        jmp @done
@nr1:   lda zp_vp                       ; lepes a cel fele, a beuszo sorok kirajzolasa
        sta zp_o
        lda zp_vp+1
        sta zp_o2
        lda zp_jq                       ; lapozas : ugras
        beq @nq
        lda #0
        sta zp_jq
        lda zp_vt
        cmp zp_vp
        bne @jmp
        lda zp_vt+1
        cmp zp_vp+1
        beq @nq
@jmp:   lda zp_vt
        sta zp_vp
        lda zp_vt+1
        sta zp_vp+1
        jsr jump_start
        jmp @done
@nq:    jsr diffabs
        lda zp_t
        ora zp_u
        bne @stp
        jmp @done
@stp:   lda zp_u                        ; a lepes a tavolsaggal no (a sormagassag tobbszorosei : nincs strobing)
        bne @big
        lda zp_t
        ldx #1
        cmp #17
        bcc @go
        inx
        cmp #41
        bcc @go
        ldx #4
        cmp #73
        bcc @go
        ldx #8
        cmp #105
        bcc @go
        ldx #16
        cmp #169
        bcc @go
        ldx #16
        bne @go
@big:   ldx #16
@go:    cpx #17                         ; kis betunel legfeljebb 16 sor / keret (tobb betu soronkent)
        bcc @gs
        lda zp_fnt
        beq @gs
        ldx #16
@gs:    stx zp_t
        lda zp_sg
        bne @back
        lda zp_vp                       ; lefele : az uj sorok alul (vp_regi+208 ...)
        clc
        adc zp_t
        sta zp_vp
        bcc @dn1
        inc zp_vp+1
@dn1:   lda zp_o                        ; R = regi vp + RR
        clc
        adc #RR
        sta zp_R
        lda zp_o2
        adc #0
        sta zp_R+1
        lda zp_vp                       ; veg = uj vp + RR
        clc
        adc #RR
        sta zp_wx
        lda zp_vp+1
        adc #0
        sta zp_wx+1
@dn2:   jsr draw_range
        jmp @done
@back:  lda zp_vp
        sec
        sbc zp_t
        sta zp_vp
        lda zp_vp+1
        sbc #0
        sta zp_vp+1
        lda zp_vp                       ; folfele : az uj sorok felul (uj vp .. regi vp-1)
        sta zp_R
        lda zp_vp+1
        sta zp_R+1
        lda zp_o
        sta zp_wx
        lda zp_o2
        sta zp_wx+1
        jsr draw_range
@done:  ; gyuru-kezdet = vp mod 208
        lda zp_vp
        ldx zp_vp+1
        jsr mod208
        sta zp_r0
        clc
        adc #16
        sta zp_s16
        jsr thumb
        lda zp_jb
        bne @nd
        lda zp_modal
        bne @pm
        jsr cur_draw
@pm:    jsr ptr_draw
@nd:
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
        cmp zp_vmx+1
        bcc @ok
        bne @max
        lda zp_vt
        cmp zp_vmx
        bcc @ok
        beq @ok
@max:   lda zp_vmx
        sta zp_vt
        lda zp_vmx+1
        sta zp_vt+1
@ok:    rts
@z:     lda #0
        sta zp_vt
        sta zp_vt+1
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

; (u:t) = A * X (8 x 8 bit)
mul8:   sta zp_e
        lda #0
        sta zp_u
        sta zp_t
        stx zp_f
        ldx #8
@l:     asl zp_t
        rol zp_u
        asl zp_f
        bcc @n
        lda zp_t
        clc
        adc zp_e
        sta zp_t
        bcc @n
        inc zp_u
@n:     dex
        bne @l
        rts

; (u:t) = (zp_ca:zp_cb) * A  (16 x 8 bit, az eredmeny 16 bit)
mul168: sta zp_e
        lda #0
        sta zp_t
        sta zp_u
        ldx #8
@l:     asl zp_t
        rol zp_u
        asl zp_e
        bcc @n
        lda zp_t
        clc
        adc zp_ca
        sta zp_t
        lda zp_u
        adc zp_cb
        sta zp_u
@n:     dex
        bne @l
        rts

; (u:t) = (u:t) / (zp_f:zp_e)  (16 / 16 bit)
div16:  lda #0
        sta zp_ca
        sta zp_cb
        ldx #16
@l:     asl zp_t
        rol zp_u
        rol zp_ca
        rol zp_cb
        lda zp_ca
        sec
        sbc zp_e
        tay
        lda zp_cb
        sbc zp_f
        bcc @n
        sta zp_cb
        sty zp_ca
        inc zp_t
@n:     dex
        bne @l
        rts

; ---- gorgetosav fogoja : t = vt * 192 / vmx (0..192), 32 sor magas
thumb:  lda zp_vmx
        ora zp_vmx+1
        beq @zero
        lda zp_vt
        sta zp_ca
        lda zp_vt+1
        sta zp_cb
        lda #192
        jsr mul168
        lda zp_vmx
        sta zp_e
        lda zp_vmx+1
        sta zp_f
        jsr div16
        lda zp_t
        cmp #193
        bcc @ok
        lda #192
        bne @ok
@zero:  lda #0
@ok:    cmp zp_tp
        beq @r
        pha
        lda zp_tp
        cmp #$FF
        beq @nr
        ldx #0
        jsr thfill
@nr:    pla
        sta zp_tp
        ldx #1
        jsr thfill
@r:     rts
; X = 0 : track-bajtok, 1 : fogo (fekete) ; a sorok : 16 + tp .. +31
thfill: stx zp_f
        lda #0
        sta zp_d
        lda COLHI+FIXC
        sta zp_d+1
        ldx #4
@c:     lda zp_tp
        clc
        adc #16
        tay
        lda #32
        sta zp_e
@r:     lda zp_f
        bne @bl
        lda #$CC
        cpx #4
        bne @w
        lda #$C0
        bne @w
@bl:    lda #$00
@w:     sta (zp_d),y
        iny
        dec zp_e
        bne @r
        inc zp_d+1
        dex
        bne @c
        rts

; ======================= eger (1351, 1-es port) =======================
mouse_read:
        lda $D419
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
@ax:    jsr sext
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
@xp:    lda zp_mx+1
        cmp #2
        bcs @xm
        cmp #1
        bne @xo
        lda zp_mx
        cmp #$80
        bcc @xo
@xm:    lda #<(2*COLS-1)
        sta zp_mx
        lda #>(2*COLS-1)
        sta zp_mx+1
@xo:    lda $D41A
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
@ay:    eor #$FF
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
        lda zp_u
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
        cmp #RR+16
        bcs @fix
        sec
        sbc #16
        clc
        adc zp_r0
        bcs @w1
        cmp #RR
        bcc @w2
        sec
        sbc #RR
        jmp @w2
@w1:    clc
        adc #(256-RR)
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
        lda zp_mx
        clc
        adc zp_cc
        sta zp_xl
        lda zp_mx+1
        adc #0
        sta zp_xh
        beq @xin
        lda zp_xl
        bmi @next
@xin:   lda zp_xh
        lsr
        lda zp_xl
        ror
        sta zp_col
        tax
        lda COLHI,x
        sta zp_d+1
        lda zp_col
        cmp #FIXC
        lda zp_br
        bcc @rw
        lda zp_sr2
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

arrx:   .byte $80, $C0, $A0, $90, $88, $84, $82, $EC, $28, $18
arrw:   .byte $00, $00, $40, $60, $70, $78, $7C, $10, $10, $00

        .ifndef RULER
mtxt:   .byte "PlumE   File  Edit  View  Tools  Help      UCORE 352x256", 0
stxt:   .byte "352x256 / font.s", 0
        .endif


; ======================================================================================================
; CODE2 : billentyuzet es szerkesztes ($0500-tol fut, a PRG-bol indulaskor ide masolodik)
        .segment "CODE2"
; billentyuk : SHIFT, majd az elso lenyomott (nem SHIFT) billentyu ; uj lenyomas azonnal, tartva 12 keret utan ismetel
keys:
        .ifdef SWAPTEST
        lda $02F2
        beq @no
        ldx #0
        stx $02F2
        cmp #2
        beq @sa
        jsr ov_open
        jmp @no
@sa:    jsr ov_save_as
@no:      lda $02F3                       ; csak proba : billentyu a requesternek (REST writemem : a billentyu-index + 1)
        beq @nk2
        tax
        lda #0
        sta $02F3
        dex
        txa
        jsr ov_key
@nk2:
        lda $02F0                       ; csak proba : kulso inditas (REST writemem)
        cmp #$5A
        bne @nk
        lda #0
        sta $02F0
        jsr swaptest
@nk:
        .endif
        lda #$FD
        sta $DC00
        lda $DC01
        eor #$FF
        and zp_nact
        and #$80
        sta zp_sh
        lda #$BF
        sta $DC00
        lda $DC01
        eor #$FF
        and zp_nact
        and #$10
        ora zp_sh
        sta zp_sh
        lda #$7F                        ; CTRL : PA7 / PB2
        sta $DC00
        lda $DC01
        eor #$FF
        and zp_nact
        and #$04
        sta zp_ct
        ldx #0
@c:     lda colsel,x
        sta $DC00
        lda $DC01
        eor #$FF
        and zp_nact
        and kmask,x
        bne @f
        inx
        cpx #8
        bne @c
        lda #0
        sta zp_kh
        rts
@f:     ldy #0                          ; a legalacsonyabb bit
@b:     lsr
        bcs @g
        iny
        bne @b
@g:     txa
        asl
        asl
        asl
        sty zp_e
        ora zp_e
        sta zp_ki
        clc
        adc #1
        cmp zp_kh
        beq @rep
        sta zp_kh
        lda #12
        sta zp_kr
        lda #1
        sta zp_nw
        jmp act
@rep:   dec zp_kr
        bne @r
        lda #2
        sta zp_kr
        lda #0
        sta zp_nw
        jmp act
@r:     rts

; a billentyu hatasa : specialis billentyuk, majd a nyomtathato karakter
act:    lda zp_modal
        beq @nm
        lda zp_ki
        jmp ov_key
@nm:    lda zp_ct                       ; CTRL + billentyu (a PlumE szerint) : CTRL+O = Open, CTRL+S = Save
        beq @nc
        lda zp_ki
        cmp #38
        bne @c2
        jmp ov_open
@c2:    cmp #13
        bne @cx
        jmp ov_save_cmd
@cx:    rts
@nc:    lda zp_ki
        .ifdef SWAPTEST
        cmp #4                          ; F1 : (csak proba) csere a klasszikus kepernyore
        bne @nt
        jmp swaptest
@nt:    lda zp_ki
        .endif
        bne @n0
        jmp del_back                    ; DEL = visszatorles
@n0:    cmp #1
        bne @n1
        lda #13                         ; RETURN = bekezdesvege
        jmp ins_char
@n1:    cmp #2
        bne @n2
        lda zp_sh                       ; CRSR jobbra / (SHIFT) balra
        bne @lf
        jsr cur_right
        jmp cur_view
@lf:    jsr cur_left
        jmp cur_view
@n2:    cmp #7
        bne @n3
        lda zp_sh                       ; CRSR le / (SHIFT) fel
        bne @up
        jmp cur_dn
@up:    jmp cur_up
@n3:    cmp #51                         ; HOME : a sor elejere, ujra : a sor vegere ; SHIFT+HOME : torles elore
        bne @n6
        lda zp_sh
        beq @hm
        lda zp_cpo                      ; elore torles : a kurzor utani karakter
        cmp zp_len
        bne @fd
        lda zp_cpo+1
        cmp zp_len+1
        beq @x
@fd:    inc zp_cpo
        bne @f2
        inc zp_cpo+1
@f2:    jmp del_back
@hm:    ldx zp_cl
        lda LSLO,x
        cmp zp_cpo
        bne @hs
        lda LSHI,x
        cmp zp_cpo+1
        bne @hs
        lda LSLO+1,x                    ; mar a sor elejen : a sor vege (az utolso karakter)
        sec
        sbc #1
        sta zp_cpo
        lda LSHI+1,x
        sbc #0
        sta zp_cpo+1
        jmp @hd
@hs:    lda LSLO,x
        sta zp_cpo
        lda LSHI,x
        sta zp_cpo+1
@hd:    jsr find_line
        jsr cur_settx
        jmp cur_view
@n6:    tay
        lda zp_sh
        bne @sh
        lda ktab,y
        jmp @ch
@sh:    lda ktab+64,y
@ch:    beq @x
        jmp ins_char
@x:     rts

ins_char:
        sta zp_ic
        lda zp_len+1                    ; hely van-e
        cmp #>(TMAX-2)
        bcc @ok
        bne @full
        lda zp_len
        cmp #<(TMAX-2)
        bcs @full
@ok:    lda zp_nl
        cmp #MAXL-4
        bcs @full
        lda zp_nl
        sta zp_onl
        lda zp_cl
        sta zp_ol
        lda #1
        sta zp_dd
        jsr shift_up
        lda zp_cpo
        sta zp_s
        lda zp_cpo+1
        clc
        adc #>TEXT
        sta zp_s+1
        ldy #0
        lda zp_ic
        sta (zp_s),y
        inc zp_len
        bne @a
        inc zp_len+1
@a:     inc zp_cpo
        bne @b
        inc zp_cpo+1
@b:     jmp edit_done
@full:  rts

del_back:
        lda zp_cpo
        ora zp_cpo+1
        beq @x
        lda zp_nl
        sta zp_onl
        lda zp_cl
        sta zp_ol
        lda #$FF
        sta zp_dd
        jsr shift_down
        lda zp_len
        bne @a
        dec zp_len+1
@a:     dec zp_len
        lda zp_cpo
        bne @b
        dec zp_cpo+1
@b:     dec zp_cpo
        jmp edit_done
@x:     rts

; a szerkesztes utan : uj tordeles, csak a megvaltozott sorok ujrarajzolasa (a lathato ablakban), a nezet kovesse a kurzort
edit_done:
        lda #1
        sta zp_ed
        ldx zp_onl                      ; a regi sorkezdetek mentese
        inx
@cp:    lda LSLO,x
        sta OLSLO,x
        lda LSHI,x
        sta OLSHI,x
        dex
        bpl @cp
        jsr layout
        jsr calc_vmax
        jsr find_line
        jsr cur_settx
        lda zp_nl                       ; az utolso vizsgalando sor : max(nl, onl)
        cmp zp_onl
        bcs @m
        lda zp_onl
@m:     sta zp_lend
        lda zp_ol                       ; az elso : a szerkesztes elotti sor - 1
        beq @s0
        sec
        sbc #1
@s0:    sta zp_lc
@l:     lda zp_lc
        cmp zp_lend
        beq @in
        bcs @done
@in:    ldx zp_lc
        cpx zp_ol
        beq @draw                       ; a szerkesztett sor mindig
        cpx zp_nl
        beq @v1
        bcs @draw
@v1:    cpx zp_onl
        beq @v2
        bcs @draw
@v2:    jsr ckx
        bne @draw
        inx
        jsr ckx
        bne @draw
        jmp @next                       ; valtozatlan sor
@draw:  ldx zp_lc
        lda #1
        sta DIRTY,x                     ; a sor ujrarajzolando (keretenkent keves, nem villan)
@next:  inc zp_lc
        jmp @l
@done:  jmp cur_view

; a jelolt sorok ujrarajzolasa (szerkesztes utan 2, egyebkent 5 soronkent keretenkent)
draw_dirty:
        ldx #0
@l:     lda DIRTY,x
        beq @n
        jsr canstart                    ; marad-e ido a kovetkezo keret kezdeteig egy sorra ?
        bcc @x
        lda #0
        sta DIRTY,x
        stx zp_lc
        txa
        sta zp_R
        lda #0
        sta zp_R+1
        asl zp_R
        rol zp_R+1
        asl zp_R
        rol zp_R+1
        asl zp_R
        rol zp_R+1
        lda zp_R
        clc
        adc #8
        sta zp_wx
        lda zp_R+1
        adc #0
        sta zp_wx+1
        jsr clip_draw
        ldx zp_lc
@n:     inx
        cpx #MAXL+2
        bne @l
@x:     rts

; C=1 ha egy teljes sor (legrosszabb eset ~19 rasztersor) belefer a kovetkezo keret kezdeteig (a 27. raszterig) ; a szabad ido a 284. sor utan kezdodik
canstart:
        lda $D011
        bmi @y                          ; a 256. sor utan : a 28..55 kozotti ertek mindig elegendo
        lda $D012
        cmp #8                          ; az uj keretben csak a 0..7. sorig
        rts
@y:     sec
        rts

; Z = 1 ha a LSx[X] - OLSx[X] a vart eltolas : X <= ol : 0, kulonben dd
ckx:    lda LSLO,x
        sec
        sbc OLSLO,x
        sta zp_t
        lda LSHI,x
        sbc OLSHI,x
        sta zp_u
        cpx zp_ol
        beq @z0
        bcc @z0
        lda zp_dd
        cmp zp_t
        bne @no
        lda zp_dd
        bpl @h0
        lda #$FF
        bne @hc
@h0:    lda #0
@hc:    cmp zp_u
        rts
@z0:    lda zp_t
        ora zp_u
        rts
@no:    lda #1
        rts

        .segment "CODE"
        .segment "TIMING"
; (zp_s) -> TEXT + zp_cpo ; a (zp_ca:zp_cb) bajtszam = len - cpo + 1
setup_mv:
        lda zp_len
        sec
        sbc zp_cpo
        sta zp_ca
        lda zp_len+1
        sbc zp_cpo+1
        sta zp_cb
        inc zp_ca
        bne @a
        inc zp_cb
@a:     rts

; a [cpo .. len] 1 bajttal feljebb (hatulrol), len-ig a lezaro 0 is
shift_up:
        jsr setup_mv
        lda zp_len
        sta zp_s
        lda zp_len+1
        clc
        adc #>TEXT
        sta zp_s+1
@l:     ldy #0
        lda (zp_s),y
        iny
        sta (zp_s),y
        lda zp_s
        bne @d
        dec zp_s+1
@d:     dec zp_s
        lda zp_ca
        bne @e
        dec zp_cb
@e:     dec zp_ca
        lda zp_ca
        ora zp_cb
        bne @l
        rts

; a [cpo .. len] 1 bajttal lejjebb (elorol)
shift_down:
        jsr setup_mv
        lda zp_cpo
        sec
        sbc #1
        sta zp_s
        lda zp_cpo+1
        sbc #0
        clc
        adc #>TEXT
        sta zp_s+1
@l:     ldy #1
        lda (zp_s),y
        dey
        sta (zp_s),y
        inc zp_s
        bne @d
        inc zp_s+1
@d:     lda zp_ca
        bne @e
        dec zp_cb
@e:     dec zp_ca
        lda zp_ca
        ora zp_cb
        bne @l
        rts

        .segment "CODE"
colsel: .byte $FE, $FD, $FB, $F7, $EF, $DF, $BF, $7F
kmask:  .byte $FF, $7F, $FF, $FF, $FF, $FF, $EF, $FF   ; a SHIFT-ek bitjei kimaradnak (PA1/PB7, PA6/PB4)

; billentyu -> karakter (PETSCII-matrix szerint : oszlop * 8 + sor) ; nem nyomtathato : 0
ktab:   .byte 0,0,0,0,0,0,0,0                                         ; PA0 : DEL RET CRSR F7 F1 F3 F5 CRSR
        .byte '3','w','a','4','z','s','e',0                           ; PA1
        .byte '5','r','d','6','c','f','t','x'                         ; PA2
        .byte '7','y','g','8','b','h','u','v'                         ; PA3
        .byte '9','i','j','0','m','k','o','n'                         ; PA4
        .byte '+','p','l','-','.',':','@',','                         ; PA5
        .byte '#','*',';',0,0,'=','^','/'                             ; PA6 (HOME, RSHIFT)
        .byte '1','_',0,'2',' ',0,'q',0                               ; PA7
        .byte 0,0,0,0,0,0,0,0                                         ; SHIFT
        .byte '#','W','A','$','Z','S','E',0
        .byte '%','R','D','&','C','F','T','X'
        .byte 39,'Y','G','(','B','H','U','V'
        .byte ')','I','J','0','M','K','O','N'
        .byte '+','P','L','-','>','[','@','<'
        .byte '#','*',']',0,0,'=','^','?'
        .byte '!','_',0,'"',' ',0,'Q',0

; zp_R .. zp_wx a lathato ablakra szukitve (vp .. vp+RR), majd rajzolas
clip_draw:
        lda zp_R+1
        cmp zp_vp+1
        bcc @c1
        bne @n1
        lda zp_R
        cmp zp_vp
        bcs @n1
@c1:    lda zp_vp
        sta zp_R
        lda zp_vp+1
        sta zp_R+1
@n1:    lda zp_vp
        clc
        adc #<RR
        sta zp_t
        lda zp_vp+1
        adc #>RR
        sta zp_u
        lda zp_wx+1
        cmp zp_u
        bcc @n2
        bne @c2
        lda zp_wx
        cmp zp_t
        bcc @n2
        beq @n2
@c2:    lda zp_t
        sta zp_wx
        lda zp_u
        sta zp_wx+1
@n2:    lda zp_R+1
        cmp zp_wx+1
        bcc @go
        bne @x
        lda zp_R
        cmp zp_wx
        bcs @x
@go:    jmp draw_range
@x:     rts

        .segment "PARA"
        .incbin "doc0.bin"
        .segment "SFONT"
smallfont:
        .incbin "small.bin"

        .segment "INIT"
init1:
        jsr install_cls
        jsr stash_tmb
        ldx #0                          ; a DIRTY tabla torlese
        txa
@dc:    sta DIRTY,x
        inx
        cpx #64
        bne @dc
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
go:     sei
        lda #$7F
        sta $DC0D
        sta $DD0D
        lda $DC0D
        lda $DD0D
        lda #0
        sta $D01A
        lda #$35
        sta $01
        lda #$7F                        ; POT-vonalak az 1-es porthoz (eger)
        sta $DC00
        lda #$40
        sta RTI_AT
        lda #<RTI_AT
        sta $FFFA
        sta $FFFE
        lda #>RTI_AT
        sta $FFFB
        sta $FFFF
        ; a betukeszlet es a bekezdes a vegleges helyere
        lda #<__RODATA_LOAD__
        sta zp_s
        lda #>__RODATA_LOAD__
        sta zp_s+1
        lda #<__RODATA_RUN__
        sta zp_d
        lda #>__RODATA_RUN__
        sta zp_d+1
        ldx #>(__RODATA_SIZE__ + 255)
        jsr copyp
        lda #<__PARA_LOAD__
        sta zp_s
        lda #>__PARA_LOAD__
        sta zp_s+1
        lda #<__PARA_RUN__
        sta zp_d
        lda #>__PARA_RUN__
        sta zp_d+1
        ldx #>(__PARA_SIZE__ + 255)
        jsr copyp
        lda #<__CODE2_LOAD__            ; a CODE2 a $0500-ra
        sta zp_s
        lda #>__CODE2_LOAD__
        sta zp_s+1
        lda #<__CODE2_RUN__
        sta zp_d
        lda #>__CODE2_RUN__
        sta zp_d+1
        ldx #>(__CODE2_SIZE__ + 255)
        jsr copyp
        lda #<__OVL1_LOAD__
        sta zp_s
        lda #>__OVL1_LOAD__
        sta zp_s+1
        lda #<__OVL1_RUN__
        sta zp_d
        lda #>__OVL1_RUN__
        sta zp_d+1
        ldx #>(__OVL1_SIZE__+255)
        jsr copyp
        lda #<__SDB_LOAD__              ; az SD-modul ($CC00)
        sta zp_s
        lda #>__SDB_LOAD__
        sta zp_s+1
        lda #<__SDB_RUN__
        sta zp_d
        lda #>__SDB_RUN__
        sta zp_d+1
        ldx #>(__SDB_SIZE__+255)
        jsr copyp
        ldx #stub_end-swap_out_top      ; a csere-stub a $0100-ra (csak a stub bajtjai : a verem folotte van), a klasszikus kep az REU 2. bankjaba
@sc:    dex
        lda __STUB_LOAD__,x
        sta __STUB_RUN__,x
        cpx #0
        bne @sc
        lda #<$0100                     ; a stub-lap a klasszikus kepbe is (REU 2. bank $0100) : az atvitelek azonos tartalommal irjak felul
        sta $DF02
        sta $DF04
        lda #>$0100
        sta $DF03
        sta $DF05
        lda #0
        sta $DF07
        lda #1
        sta $DF08
        lda #2
        sta $DF06
        lda #0
        sta $DF0A
        lda #$90
        sta $DF01
        ; a ket betukeszlet az REU-ba (0. es 1. hely, 2 KB-onkent)
        lda #<_font_width
        sta zp_s
        lda #>_font_width
        sta zp_s+1
        ldx #0
        lda #$90
        jsr fontdma
        lda #<smallfont
        sta zp_s
        lda #>smallfont
        sta zp_s+1
        ldx #1
        lda #$90
        jsr fontdma
        lda #<_font_width               ; alapertelmezett : kis betukeszlet (a PlumE-ban is)
        sta zp_s
        lda #>_font_width
        sta zp_s+1
        ldx #1
        lda #$91
        jsr fontdma
        lda #1
        sta zp_fnt
        ; oszlop -> lap tabla : 0-7 : $E0+c, 8-191 : $10+c
        ldx #0
@ch:    txa
        cmp #8
        bcs @c8
        clc
        adc #$E0
        bne @cs
@c8:    clc
        adc #$10
@cs:    sta COLHI,x
        inx
        cpx #COLS
        bne @ch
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
        jsr genrend
        .if ZPG
        jsr copygen
        .endif
        jsr gentabs
        rts

; X lap masolasa (zp_s -> zp_d)
copyp:  ldy #0
@c:     lda (zp_s),y
        sta (zp_d),y
        iny
        bne @c
        inc zp_s+1
        inc zp_d+1
        dex
        bne @c
        rts

; a kirajzolo generalasa
genrend:
        lda #<REND
        sta zp_d
        lda #>REND
        sta zp_d+1
        lda #0
        sta zp_c
@g:     ldx zp_c
        lda COLHI,x
        sta zp_h
        ldy #0
        lda zp_c
        cmp #FIXC
        bcs @abs                        ; gorgetosav : ldx abs
        .if ZPG
        .if ZPOFF = 3
        cmp #FIXC-1
        beq @zp
        .endif
        clc
        adc #ZPOFF
        and #3
        cmp #3
        bne @ring
@zp:
        .else
        jmp @ring
        .endif
        lda #$A6                        ; minden 4. oszlop : ldx zp (3 ciklus) -> 16 pixel = 126 ciklus
        sta (zp_d),y
        iny
        lda zp_c
        clc
        adc #ZPOFF
        lsr
        lsr
        clc
        adc #$90
        sta (zp_d),y
        iny
        bne @rest
@ring:  lda #$BE                        ; ldx abs,y (gyuru)
        bne @ab2
@abs:   lda #$AE                        ; ldx abs (fix sor, soronkent patchelve)
@ab2:   sta (zp_d),y
        iny
        lda #0
        sta (zp_d),y
        iny
        lda zp_h
        sta (zp_d),y
        iny
@rest:  lda #$8E                        ; stx $D020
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
        iny
        tya
        clc
        adc zp_d
        sta zp_d
        bcc @nc
        inc zp_d+1
@nc:    inc zp_c
        lda zp_c
        cmp #COLS
        beq @gd
        jmp @g
@gd:
        ldy #0                          ; a kirajzolo vege : lda #BORDER ; nop ; sta $D020 = pontosan 8 ciklus az utolso pixel utan
        lda #$A9
        sta (zp_d),y
        iny
        lda #BORDER
        sta (zp_d),y
        iny
        lda #$EA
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
        rts

; a COPYR rutin : a ring oszlopok minden 4. oszlopanak (3, 7, ..., 187) aktualis sorbajtjat a nullalapra masolja ($90..)
copygen:
        lda #<COPYR
        sta zp_d
        lda #>COPYR
        sta zp_d+1
        lda #((3-ZPOFF)&3)
        sta zp_c
        lda #0
        sta zp_h
@l:     ldx zp_c
        lda COLHI,x
        sta zp_e
        ldy #0
        lda #$B9                        ; lda abs,y
        sta (zp_d),y
        iny
        lda #0
        sta (zp_d),y
        iny
        lda zp_e
        sta (zp_d),y
        iny
        lda #$85                        ; sta zp
        sta (zp_d),y
        iny
        lda zp_h
        clc
        adc #$90
        sta (zp_d),y
        iny
        tya
        clc
        adc zp_d
        sta zp_d
        bcc @n
        inc zp_d+1
@n:     inc zp_h
        lda zp_c
        clc
        adc #4
        sta zp_c
        cmp #FIXC
        bcc @l
        .if ZPOFF = 3
        bne @cd                         ; a 188 : egy kor meg a 187. oszloppal (nullalapos)
        lda #FIXC-1
        sta zp_c
        bne @l
        .endif
@cd:    ldy #0
        lda #$60
        sta (zp_d),y
        rts

; a szintablak : 8 szin x (A[16], B[16]) a $0700-tol ; A = a 4 pixeles minta elso 2 pixele, B = a masodik 2 (kijelolt = szin, torolt = papir 15)
gentabs:
        ldx #0
@gc:    stx zp_e
        txa
        asl
        asl
        asl
        asl
        asl
        sta zp_d
        lda #>CTAB
        sta zp_d+1
        ldy #0
@gh:    sty zp_f
        lda #4
        jsr pick
        asl
        asl
        asl
        asl
        sta zp_h
        lda #8
        jsr pick
        ora zp_h
        sta (zp_d),y
        lda #1
        jsr pick
        asl
        asl
        asl
        asl
        sta zp_h
        lda #2
        jsr pick
        ora zp_h
        pha
        tya
        clc
        adc #16
        tay
        pla
        sta (zp_d),y
        ldy zp_f
        iny
        cpy #16
        bne @gh
        ldx zp_e
        inx
        cpx #8
        bne @gc
        rts
pick:   and zp_f
        beq @p
        lda zp_e
        rts
@p:     lda #15
        rts

msg:    .byte "UCORE - INDUL 6 MP MULVA", 13
        .byte "F = BETU, SPACE = KI", 13, 0

        .segment "STUB"
        .include "stub_inc.s"
        .segment "INIT"
zrows:  .byte $00,$2E, $00,$02, 2, $00,$02, 0     ; $2E00 -> REU 2. bank $0200, 512 bajt
        .byte $00,$2E, $02,$00, 2, $FE,$00, 0     ; $2E00 -> REU 2. bank $0002, 254 bajt
        .segment "INIT"
; a klasszikus PlumE kepe : a kazetta CLS_BANK0.. bankjaibol az REU 2. bankjaba ($0801-tol, azonos cimek), egy lapnyi puffer a $C000-en
install_cls:
        lda #CLS_BANK0
        sta zp_c
        lda #CLS_PAGES
        sta zp_n
        lda #$08
        sta zp_wx+1
        lda #$80
        sta zp_s+1
        lda #0
        sta zp_s
@pg:    lda zp_c
        sta $DE00
        ldy #0
@cp:    lda (zp_s),y
        sta $C000,y
        iny
        bne @cp
        lda #0
        sta $DF02
        lda #$C0
        sta $DF03
        lda #$01
        sta $DF04
        lda zp_wx+1
        sta $DF05
        lda #2
        sta $DF06
        lda #0
        sta $DF07
        lda #1
        sta $DF08
        lda #0
        sta $DF0A
        lda #$90
        sta $DF01
        inc zp_wx+1
        inc zp_s+1
        lda zp_s+1
        cmp #$A0
        bne @nb
        lda #$80
        sta zp_s+1
        inc zp_c
@nb:    dec zp_n
        bne @pg
        lda #$80
        sta $DE00                       ; a kazetta lekapcsolva
        ldx #0                          ; a klasszikus nullalapja es alacsony RAM-ja (REU 2. bank) : kezdetben nulla (a C64 Ultimate REU-ja nem torlodik : az elozo munkamenet maradna)
@z:     lda zfill,x
        sta $DF02,x
        inx
        cpx #7
        bne @z
        lda #$40                        ; a C64-cim fix : egyetlen nullbajt ismetlodik
        sta $DF0A
        lda #$90
        sta $DF01
        ldx #0
@z2:    lda zfill+8,x
        sta $DF02,x
        inx
        cpx #7
        bne @z2
        lda #$90
        sta $DF01
        lda #0
        sta $DF0A
        rts
zfill:  .byte <zbyte,>zbyte, $00,$02, 2, $00,$02, 0     ; nulla -> REU 2. bank $0200 (512 bajt)
        .byte <zbyte,>zbyte, $02,$00, 2, $FE,$00, 0     ; nulla -> REU 2. bank $0002 (254 bajt)
zbyte:  .byte 0
stash_tmb:
        ldx #0
@e:     lda entrow,x
        sta $DF02,x
        inx
        cpx #7
        bne @e
        lda #0
        sta $DF0A
        lda #$90
        sta $DF01
        ldx #0
@t:     lda tmbrow,x
        sta $DF02,x
        inx
        cpx #7
        bne @t
        lda #0
        sta $DF0A
        lda #$90
        sta $DF01
        rts
entrow: .byte <entb,>entb, $06,$01, 3, $02,$00         ; a belepesi cim (az elso : a cc65 indito) -> levelezo-bank $0106
entb:   .word $080D
tmbrow: .byte <tmb,>tmb, $00,$00, 3, $88,$00
tmb:    .byte 1,0,0,0,2,1,0,0                   ; SAVE, eredmeny, hossz, TXT, SD
        .byte "/Temp/plume-upic.txt"
        .res 128-19, 0
        .segment "CODE2"

        .include "ovl_file.s"

        .segment "SDB"
        .incbin "sd_u.bin"
