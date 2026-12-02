; ======================= overlay : fajlvalaszto ($C000-$CFFF) =======================
; Az Upic kepen rajzolt requester : a takart oszlopokat (lapokat) az REU 0. bankjaba menti, kirajzolja a panelt (a PlumE betukeszletevel), kezeli a
; billentyuket / gorgot, bezaraskor visszaallitja a kepet. A kep a megnyitas alatt nem gorog (modalis).
OV_C0   = 16                    ; a panel oszlopai : x 32 .. 319
OV_C1   = 159
OV_Y0   = 36                    ; a panel sorai (kepernyosor, a gyuru tartomanyaban : 16..239)
OV_Y1   = 213                   ; (kizarolag)
OV_LST  = 74                    ; a lista elso sora
OV_PITCH = 12
OV_ROWS = 7
SD_PROBE   = $CC00              ; az SD-modul (src/sd.s, sd_u.cfg : kod $FF00-tol, valtozok $CB00-tol)
SD_DIRBEG  = $CC0F
SD_DIRNEXT = $CC12
SD_CHDIR   = $CC1B
SD_GETPATH = $CC1E
SD_ABORT   = $CC21
SD_PATH    = $CB00              ; 64 bajt : az aktualis konyvtar
SD_ENT     = $C9FF              ; a legutobbi bejegyzes : attributum, nev
SD_NAME    = $CA80              ; 128 bajt : munkaterulet (a teljes ut)
RECB       = $C9A0              ; egy lista-rekord (32 bajt) rajzolashoz
LST_REU    = $E0                ; a lista az REU 0. bankjaban $E000-tol : 32 bajtos rekordok (attributum + 31 jegyu nev), legfeljebb 255
SV_REU  = $40                   ; az elmentett oszlopok az REU 0. bankjaban : $4000 + (oszlop - OV_C0) * 256

zp_ovs  = $E0                   ; kijelolt bejegyzes
zp_ovn  = $E1                   ; bejegyzesek szama
zp_ovt  = $E2                   ; az ablak teteje (index)
zp_ovr  = $E3                   ; eredmeny : 0 megszakitva, 1 + index
zp_ovc  = $E4
zp_ovy  = $E5
zp_fv   = $E6
zp_fc0  = $E7
zp_fc1  = $E8
zp_fy0  = $E9
zp_fy1  = $EA
zp_ovi  = $EB
zp_ovp  = $EC                   ; 2 bajt : a sztring mutatoja
zp_ovk  = $EE
zp_ovj  = $EF
zp_ovm  = $F0                   ; mod : 0 megnyitas, 1 mentes mint
zp_ovl  = $F1                   ; a nev hossza
zp_bx   = $F3                   ; a gomb origoja (oszlop)
zp_by   = $F4                   ; (sor)
NAMEB   = $C9C0                 ; a nev-mezo (legfeljebb 47 jegy + 0)
OV_NAMEY = OV_Y1-28

        .segment "OVL1"
ov_open:  jmp dlg_open          ; $C000
ov_key:   jmp dlg_key           ; $C003 : A = billentyu-index (zp_ki)
ov_poll:  jmp dlg_poll          ; $C006 : minden szabad idoben
ov_save_as: jmp dlg_saveas      ; $C009 : mentes mint
ov_save_cmd: jmp do_save_cmd    ; $C00C : CTRL+S

; kepernyosor (A) -> puffersor (A)
rowof:  clc
        adc zp_s16
        sec
        sbc #16
        cmp #240
        bcc @r
        sbc #224
@r:     rts

; teglalap : zp_fc0..zp_fc1 oszlopok (zarolt), zp_fy0..zp_fy1 kepernyosorok (zp_fy1 kizarolag), zp_fv ertek (2 pixel)
fillrect:
        lda zp_fc0
        sta zp_ovc
@c:     ldx zp_ovc
        lda COLHI,x
        sta zp_d+1
        lda #0
        sta zp_d
        lda zp_fy0
        sta zp_ovy
@y:     lda zp_ovy
        jsr rowof
        tay
        lda zp_fv
        sta (zp_d),y
        inc zp_ovy
        lda zp_ovy
        cmp zp_fy1
        bne @y
        inc zp_ovc
        lda zp_ovc
        cmp zp_fc1
        beq @c
        bcc @c
        rts

; egy betu : zp_gc, zp_gx (x), zp_ovy (kepernyosor) ; a gyuru atfordulasat kezeli
ov_char:
        lda zp_ovy
        jsr rowof
        sta zp_gy
        lda #240
        sec
        sbc zp_gy
        cmp #8
        bcs @one
        sta zp_gn                       ; a gyuru vegeig
        lda zp_gx
        pha
        lda zp_gx+1
        pha
        lda #0
        sta zp_gr
        jsr glyph_blk
        pla
        sta zp_gx+1
        pla
        sta zp_gx
        lda zp_gn
        sta zp_gr                       ; a maradek a gyuru elejen
        eor #$FF
        sec
        adc #8
        sta zp_gn
        lda #16
        sta zp_gy
        jmp glyph_blk
@one:   lda #8
        sta zp_gn
        lda #0
        sta zp_gr
        jmp glyph_blk

; sztring : zp_ovp, zp_gx, zp_ovy, A = szin (0-7)
ov_str: jsr setcol
        ldy #0
@l:     lda (zp_ovp),y
        beq @e
        sta zp_gc
        sty zp_ovj
        jsr ov_char
        ldy zp_ovj
        iny
        bne @l
@e:     rts

; teglalap-tablazat (zp_ovp) : c0, c1, y0, y1 (kizarolag), ertek ; a vege $FF
rects:  ldy #0
@l:     lda (zp_ovp),y
        cmp #$FF
        beq @x
        sta zp_fc0
        iny
        lda (zp_ovp),y
        sta zp_fc1
        iny
        lda (zp_ovp),y
        sta zp_fy0
        iny
        lda (zp_ovp),y
        sta zp_fy1
        iny
        lda (zp_ovp),y
        sta zp_fv
        iny
        sty zp_ovj
        jsr fillrect
        ldy zp_ovj
        bne @l
@x:     rts

; a panel : dupla keret, arnyek, a fehér listadoboz
ov_panel:
        lda #<pan_t
        sta zp_ovp
        lda #>pan_t
        sta zp_ovp+1
        jmp rects
pan_t:  .byte 16,159,36,213,$FF         ; papir
        .byte 16,16,36,213,$10          ; bal el + belso feher vonal
        .byte 159,159,36,213,$01
        .byte 16,159,36,37,$00          ; felso / also el
        .byte 16,159,212,213,$00
        .byte 17,158,37,38,$11          ; belso feher vonal felul
        .byte 17,160,213,216,$BB        ; arnyek alul
        .byte 160,160,39,213,$BB        ; arnyek jobbra
        .byte 20,155,58,159,$11         ; lista doboz : feher
        .byte 20,20,58,159,$10
        .byte 155,155,58,159,$01
        .byte 20,155,58,59,$00
        .byte 20,155,158,159,$00
        .byte $FF

; lapos sarkú gomb : origo zp_bx (oszlop), zp_by (sor) ; 43 x 26
ov_btn: ldy #0
@l:     lda btn_t,y
        cmp #$FF
        beq @x
        clc
        adc zp_bx
        sta zp_fc0
        iny
        lda btn_t,y
        clc
        adc zp_bx
        sta zp_fc1
        iny
        lda btn_t,y
        clc
        adc zp_by
        sta zp_fy0
        iny
        lda btn_t,y
        clc
        adc zp_by
        sta zp_fy1
        iny
        lda btn_t,y
        sta zp_fv
        iny
        sty zp_ovj
        jsr fillrect
        ldy zp_ovj
        jmp @l
@x:     rts
btn_t:  .byte 0,42,0,26,$00             ; fekete alap
        .byte 1,41,1,25,$FF             ; belso
        .byte 0,0,1,25,$F0
        .byte 42,42,1,25,$0F
        .byte 40,42,0,1,$FF             ; jobb felso sarok levagva
        .byte 39,39,0,1,$00
        .byte 41,42,1,2,$FF
        .byte 40,40,1,2,$00
        .byte 42,42,2,3,$FF
        .byte 41,41,2,3,$00
        .byte 42,42,3,4,$00
        .byte 0,2,25,26,$FF             ; bal also sarok levagva
        .byte 3,3,25,26,$00
        .byte 0,1,24,25,$FF
        .byte 2,2,24,25,$00
        .byte 0,0,23,24,$FF
        .byte 1,1,23,24,$00
        .byte 0,0,22,23,$00
        .byte $FF

; a takart oszlopok mentese / visszaallitasa az REU-ba : A = $90 mentes, $91 vissza
ov_save:
        sta zp_ovi
        lda #OV_C0
        sta zp_ovc
@c:     ldx zp_ovc
        lda #0
        sta $DF02
        lda COLHI,x
        sta $DF03
        lda #0
        sta $DF04
        txa
        clc
        adc #($40-OV_C0)
        sta $DF05
        lda #0
        sta $DF06
        sta $DF07
        lda #1
        sta $DF08
        lda #0
        sta $DF0A
        lda zp_ovi
        sta $DF01
        inc zp_ovc
        lda zp_ovc
        cmp #OV_C1+2
        bne @c
        rts

; --- a konyvtar beolvasasa az REU-ba (32 bajtos rekordok) ---
add_rec:                                ; a SD_ENT elso 32 bajtja -> az REU lista n. rekordja
        lda #0
        sta SD_ENT+31
        lda zp_ovn
        and #7
        asl
        asl
        asl
        asl
        asl
        sta $DF04
        lda zp_ovn
        lsr
        lsr
        lsr
        clc
        adc #LST_REU
        sta $DF05
        lda #0
        sta $DF06
        sta $DF08
        sta $DF0A
        lda #<SD_ENT
        sta $DF02
        lda #>SD_ENT
        sta $DF03
        lda #32
        sta $DF07
        lda #$90
        sta $DF01
        inc zp_ovn
        rts

get_rec:                                ; A = index -> RECB (32 bajt)
        pha
        and #7
        asl
        asl
        asl
        asl
        asl
        sta $DF04
        pla
        lsr
        lsr
        lsr
        clc
        adc #LST_REU
        sta $DF05
        lda #0
        sta $DF06
        sta $DF08
        sta $DF0A
        lda #<RECB
        sta $DF02
        lda #>RECB
        sta $DF03
        lda #32
        sta $DF07
        lda #$91
        sta $DF01
        rts

rd_dir:
        lda #0
        sta zp_ovn
        sta zp_ovs
        sta zp_ovt
        jsr SD_PROBE
        cmp #0                          ; sd_probe : 1 = van Ultimate (a modul X-szel ter vissza : a Z jelzo nem az A-e)
        beq @x
        lda SD_PATH+1                   ; nem a gyoker : ".." az elso
        beq @nd
        lda #$10
        sta SD_ENT
        lda #'.'
        sta SD_ENT+1
        sta SD_ENT+2
        lda #0
        sta SD_ENT+3
        jsr add_rec
@nd:    jsr SD_DIRBEG
@l:     jsr SD_DIRNEXT
        cmp #0
        bne @x
        jsr add_rec
        lda zp_ovn
        cmp #255
        bne @l
        jsr SD_ABORT
@x:     rts

; az eleresi ut es a lista kirajzolasa
ov_path:
        lda #46
        sta zp_gx
        lda #0
        sta zp_gx+1
        lda #62
        sta zp_ovy
        lda #<SD_PATH
        sta zp_ovp
        lda #>SD_PATH
        sta zp_ovp+1
        lda #$11
        jsr ov_clr                      ; a sor torlese
        lda #7
        jmp ov_str

ov_clr:                                 ; A = kitoltes : a sor torlese a doboz belsejeben (zp_ovy-1 .. +10)
        sta zp_fv
        lda #21
        sta zp_fc0
        lda #154
        sta zp_fc1
        lda zp_ovy
        sec
        sbc #1
        sta zp_fy0
        clc
        adc #11
        sta zp_fy1
        jsr fillrect
        lda zp_fy0
        clc
        adc #1
        sta zp_ovy
        rts

; a lista kirajzolasa : OV_ROWS bejegyzes a zp_ovt-tol
ov_list:
        lda #0
        sta zp_ovi
@r:     ldx zp_ovi
        lda lrow,x
        sta zp_ovy
        lda zp_ovi
        clc
        adc zp_ovt
        sta zp_ovk
        ldx #$11
        cmp zp_ovs
        bne @w
        ldx #$FF                        ; a kijelolt sor : szurke sav
@w:     txa
        jsr ov_clr
        lda zp_ovk
        cmp zp_ovn
        bcs @n
        jsr get_rec
        ldx #1                          ; nev : a nem ASCII bajtok helyett '?'
@c:     lda RECB,x
        beq @e
        bpl @ok
        lda #'?'
        sta RECB,x
@ok:    inx
        cpx #31
        bne @c
@e:     lda RECB                        ; konyvtar : DIR jelzes
        and #$10
        beq @nm
        lda #<dirs
        sta zp_ovp
        lda #>dirs
        sta zp_ovp+1
        lda #46
        sta zp_gx
        lda #0
        sta zp_gx+1
        jsr rowcol
        jsr ov_str
@nm:    lda #<(RECB+1)
        sta zp_ovp
        lda #>(RECB+1)
        sta zp_ovp+1
        lda #84
        sta zp_gx
        lda #0
        sta zp_gx+1
        jsr rowcol
        jsr ov_str
@n:     inc zp_ovi
        lda zp_ovi
        cmp #OV_ROWS
        bne @r
        rts
dirs:   .byte "DIR", 0
rowcol: ldx #7                          ; a kijelolt sor : fekete a szurke savon, a tobbi : fekete a fehéren (a 7. szintabla atirva)
        lda zp_ovk
        cmp zp_ovs
        bne @a
        ldx #0
@a:     txa
        rts
; a 7. szintabla : 7 -> 0 es 15 -> 1 (A = 0), vissza (A != 0) : 0 -> 7, 1 -> 15 ; a lista fekete betui a fehér dobozon
ov_tab: sta zp_ovi
        ldy #0
@l:     lda CTAB+7*32,y
        pha
        lsr
        lsr
        lsr
        lsr
        jsr xn
        asl
        asl
        asl
        asl
        sta zp_ovk
        pla
        and #15
        jsr xn
        ora zp_ovk
        sta CTAB+7*32,y
        iny
        cpy #32
        bne @l
        rts
xn:     ldx zp_ovi
        bne @r
        cmp #7
        bne @a
        lda #0
        rts
@a:     cmp #15
        bne @x
        lda #1
@x:     rts
@r:     cmp #0
        bne @b
        lda #7
        rts
@b:     cmp #1
        bne @x
        lda #15
        rts
lrow:   .byte OV_LST, OV_LST+OV_PITCH, OV_LST+2*OV_PITCH, OV_LST+3*OV_PITCH, OV_LST+4*OV_PITCH, OV_LST+5*OV_PITCH, OV_LST+6*OV_PITCH, OV_LST+7*OV_PITCH

; megnyitas
dlg_open:
        lda #0
        sta zp_ovm
        beq dlg_cmn
dlg_saveas:
        lda #1
        sta zp_ovm
        lda #0
        sta zp_ovl
        sta NAMEB
dlg_cmn:
        lda #0
        jsr ov_tab
        lda #$90
        jsr ov_save
        jsr ov_panel
        lda #28
        sta zp_bx
        lda #174
        sta zp_by
        jsr ov_btn
        lda #108
        sta zp_bx
        jsr ov_btn
        lda #0
        sta zp_gx+1
        sta zp_ovr
        lda #1
        sta zp_modal
        lda #44
        sta zp_gx
        lda #OV_Y0+8
        sta zp_ovy
        lda #<ttl
        ldx #>ttl
        ldy zp_ovm
        beq @t1
        lda #<ttl2
        ldx #>ttl2
@t1:    sta zp_ovp
        stx zp_ovp+1
        lda #0
        jsr ov_str
        lda #<lab_ok
        ldx #>lab_ok
        ldy zp_ovm
        beq @t2
        lda #<lab_sv
        ldx #>lab_sv
@t2:    sta zp_ovp
        stx zp_ovp+1
        lda #85
        sta zp_gx
        lda #183
        sta zp_ovy
        lda #0
        jsr ov_str
        lda #<lab_cn
        sta zp_ovp
        lda #>lab_cn
        sta zp_ovp+1
        lda #239
        sta zp_gx
        lda #183
        sta zp_ovy
        lda #0
        jsr ov_str
        lda zp_ovm
        beq @nu
        lda #54                         ; a nev-mezo alahuzasa
        sta zp_fc0
        lda #150
        sta zp_fc1
        lda #54
        sta zp_fy0
        lda #55
        sta zp_fy1
        lda #0
        sta zp_fv
        jsr fillrect
@nu:
        jsr SD_PROBE
        cmp #0
        beq @nodrv
        jsr SD_GETPATH
        ldx #0                          ; a vegso / levagasa (a gyoker kivetelevel)
@t:     lda SD_PATH,x
        beq @te
        inx
        bne @t
@te:    cpx #2
        bcc @nodrv
        lda SD_PATH-1,x
        cmp #'/'
        bne @nodrv
        lda #0
        sta SD_PATH-1,x
@nodrv: jsr rd_dir
        jsr ov_path
        jsr ov_name
        jmp ov_list

take_name:                              ; mentes mint : a kiemelt fajl neve a nev-mezobe
        ldy #0
@t:     lda RECB+1,y
        sta NAMEB,y
        beq @te
        bmi @bad
        iny
        cpy #34
        bcc @t
        lda #0
        sta NAMEB,y
@te:    sty zp_ovl
        jmp ov_name
@bad:   lda #0
        sta NAMEB
        sta zp_ovl
        rts

do_enter:
        lda zp_ovn
        beq @x
        lda zp_ovs
        jsr get_rec
        lda RECB
        and #$10
        bne @dir
        lda zp_ovm
        beq @pf
        jmp take_name
@pf:    jmp pick_file
@dir:   lda RECB+1                      ; ".." ?
        cmp #'.'
        bne @sub
        lda RECB+2
        cmp #'.'
        bne @sub
        lda RECB+3
        bne @sub
        ldx #0                          ; az utolso komponens levagasa
        ldy #0
@f:     lda SD_PATH,x
        beq @fe
        cmp #'/'
        bne @fn
        txa
        tay
@fn:    inx
        bne @f
@fe:    tya
        tax
        bne @cut
        inx
@cut:   lda #0
        sta SD_PATH,x
        beq @go
@sub:   ldx #0                          ; "/" + nev hozzafuzese
@e1:    lda SD_PATH,x
        beq @e2
        inx
        bne @e1
@e2:    cpx #1
        beq @ns
        lda #'/'
        sta SD_PATH,x
        inx
@ns:    ldy #1
@e3:    lda RECB,y
        sta SD_PATH,x
        beq @go
        inx
        iny
        cpx #62
        bcc @e3
        lda #0
        sta SD_PATH,x
@go:    jsr SD_CHDIR
        jsr rd_dir
        jsr ov_path
        jmp ov_list
@x:     rts

; fajl kivalasztva : a nyers nev (ujra vegigolvassuk a konyvtarat a rekord sorszamaig) -> teljes ut -> a levelezo-bank
pick_file:
        lda zp_ovs
        ldx SD_PATH+1
        beq @a
        sec
        sbc #1
@a:     sta zp_ovk
        jsr SD_DIRBEG
        lda #0
        sta zp_ovi
@l:     jsr SD_DIRNEXT
        cmp #0
        bne @fail
        lda zp_ovi
        cmp zp_ovk
        beq @got
        inc zp_ovi
        bne @l
@fail:  rts
@got:   jsr SD_ABORT
        ldx #0
@c1:    lda SD_PATH,x
        sta SD_NAME,x
        beq @c1e
        inx
        bne @c1
@c1e:   cpx #1
        beq @ns
        lda #'/'
        sta SD_NAME,x
        inx
@ns:    ldy #0
@c2:    lda SD_ENT+1,y
        sta SD_NAME,x
        beq @dn
        inx
        iny
        cpx #126
        bcc @c2
        lda #0
        sta SD_NAME,x
@dn:    lda #<SD_NAME                   ; a levelezo-bank (REU 3. bank, +8) fajlnev-mezoje
        sta $DF02
        lda #>SD_NAME
        sta $DF03
        lda #8
        sta $DF04
        lda #0
        sta $DF05
        lda #3
        sta $DF06
        lda #128
        sta $DF07
        lda #0
        sta $DF08
        sta $DF0A
        lda #$90
        sta $DF01
        lda zp_ovs
        clc
        adc #1
        sta zp_ovr
        jsr dlg_close
        lda #2                          ; OPEN parancs
        sta $02F1
        jmp swaptest

; a nev-mezo (csak mentes alatt)
ov_name:
        lda zp_ovm
        beq @x
        lda #55
        sta zp_fc0
        lda #150
        sta zp_fc1
        lda #OV_Y0+7
        sta zp_fy0
        lda #54
        sta zp_fy1
        lda #$FF
        sta zp_fv
        jsr fillrect
        lda #112
        sta zp_gx
        lda #0
        sta zp_gx+1
        lda #OV_Y0+8
        sta zp_ovy
        lda #<NAMEB
        sta zp_ovp
        lda #>NAMEB
        sta zp_ovp+1
        lda #0
        jsr ov_str
        lda #'_'                        ; kurzor
        sta zp_gc
        jsr ov_char
@x:     rts

; egy jel a nevhez (A = kod) ; DEL = A $FF
name_add:
        ldx zp_ovl
        cmp #$FF
        beq @del
        cpx #34
        bcs @x
        sta NAMEB,x
        inx
        lda #0
        sta NAMEB,x
        stx zp_ovl
        jmp ov_name
@del:   cpx #0
        beq @x
        dex
        lda #0
        sta NAMEB,x
        stx zp_ovl
        jmp ov_name
@x:     rts

; mentes a kivalasztott mappaba : teljes ut = SD_PATH + "/" + nev (+ ".rtf", ha nincs kiterjesztes)
do_save:
        ldx #0
@c1:    lda SD_PATH,x
        sta SD_NAME,x
        beq @c1e
        inx
        bne @c1
@c1e:   cpx #1
        beq @ns
        lda #'/'
        sta SD_NAME,x
        inx
@ns:    ldy #0
        sty zp_ovk                      ; 0 : meg nincs pont
@c2:    lda NAMEB,y
        beq @c2e
        cmp #'.'
        bne @nd
        sty zp_ovk
        inc zp_ovk                      ; a pont helye + 1
@nd:    sta SD_NAME,x
        inx
        iny
        bne @c2
@c2e:   lda #1                          ; formatum : alapertelmezett RTF
        sta zp_ovi
        lda zp_ovk
        bne @ext
        ldy #0                          ; nincs kiterjesztes : .rtf
@a1:    lda dotrtf,y
        sta SD_NAME,x
        inx
        iny
        cpy #4
        bne @a1
        beq @fm
@ext:   tay                             ; a kiterjesztes elso jele a pont utan
        lda NAMEB,y
        ora #$20
        cmp #'p'
        bne @e1
        lda #0                          ; .plm
        sta zp_ovi
        beq @fm
@e1:    cmp #'t'
        bne @fm
        lda #2                          ; .txt
        sta zp_ovi
@fm:    lda #0
        sta SD_NAME,x
        lda zp_ovi                      ; a formatum a levelezo-bank 4. bajtjara (a fejlec)
        sta RECB
        lda #<RECB
        sta $DF02
        lda #>RECB
        sta $DF03
        lda #4
        sta $DF04
        lda #0
        sta $DF05
        lda #3
        sta $DF06
        lda #1
        sta $DF07
        lda #0
        sta $DF08
        sta $DF0A
        lda #$90
        sta $DF01
        jsr stash_name
        lda #0
        sta zp_ovr
        jsr dlg_close
        lda #1                          ; SAVE parancs
        sta $02F1
        jmp swaptest

stash_name:                             ; SD_NAME (128 bajt) -> levelezo-bank +8
        lda #<SD_NAME
        sta $DF02
        lda #>SD_NAME
        sta $DF03
        lda #8
        sta $DF04
        lda #0
        sta $DF05
        lda #3
        sta $DF06
        lda #128
        sta $DF07
        lda #0
        sta $DF08
        sta $DF0A
        lda #$90
        sta $DF01
        rts

; CTRL+S : van neve -> mentes ugyanoda ; nincs -> mentes mint
do_save_cmd:
        lda zp_hasn
        bne @sv
        jmp dlg_saveas
@sv:    lda #1
        sta $02F1
        jmp swaptest

dlg_close:
        lda #1
        jsr ov_tab
        lda #$91
        jsr ov_save
        lda #0
        sta zp_modal
        rts

; billentyuk : A = billentyu-index
dlg_key:
        ldx zp_ovm
        beq @nsm
        cmp #7                          ; mentes mint : a lista mozgatasa es a megszakitas marad, a tobbi a nev-mezoe
        beq @nsm
        cmp #63
        beq @nsm
        cmp #0
        bne @k1
        lda #$FF                        ; DEL
        jmp name_add
@k1:    cmp #1
        bne @k2
        lda zp_ovl                      ; RETURN : ha van nev, mentes ; ha nincs, a kiemelt mappa / fajl
        beq @en
        jmp do_save
@en:    jmp do_enter
@k2:    tay
        lda zp_sh
        bne @sh
        lda ktab,y
        jmp @pc
@sh:    lda ktab+64,y
@pc:    cmp #32
        bcc @pcx
        cmp #127
        bcs @pcx
        jmp name_add
@pcx:   rts
@nsm:   cmp #7                          ; CRSR le (SHIFT : fel)
        bne @n1
        lda zp_sh
        bne @up
@dn:    lda zp_ovs
        clc
        adc #1
        cmp zp_ovn
        bcs @x
        sta zp_ovs
        jmp @fix
@up:    lda zp_ovs
        beq @x
        dec zp_ovs
@fix:   lda zp_ovs
        cmp zp_ovt
        bcs @a
        sta zp_ovt
@a:     lda zp_ovs
        sec
        sbc zp_ovt
        cmp #OV_ROWS
        bcc @b
        lda zp_ovs
        sec
        sbc #OV_ROWS-1
        sta zp_ovt
@b:     jmp ov_list
@n1:    cmp #1                          ; RETURN : mappa : belep ; fajl : megnyit
        bne @n2
        jmp do_enter
@n2:    cmp #63                         ; RUN/STOP : megszakit
        bne @x
        lda #0
        sta zp_ovr
        jmp dlg_close
@x:     rts

dlg_poll:
        lda zp_wh                       ; gorgo : 1 fel, 2 le
        beq @x
        pha
        lda #0
        sta zp_wh
        pla
        and #1
        beq @d
        lda #1
        sta zp_sh
        lda #7
        jmp dlg_key
@d:     lda #0
        sta zp_sh
        lda #7
        jmp dlg_key
@x:     rts

ttl:    .byte "Open file", 0
ttl2:   .byte "Save as", 0
dotrtf: .byte ".rtf"
lab_ok: .byte "Open", 0
lab_sv: .byte "Save", 0
lab_cn: .byte "Cancel", 0
swaptest:                               ; a SAVE / OPEN parancs a klasszikus PlumE-val ($02F1 : 1 mentes, 2 megnyitas)
        lda #0
        jsr cvdoc                       ; a jelolobajtok az Upic-formatumbol a klasszikusba
        ldx #0
        ldy #24
        jsr dmarows                     ; a parancsot, a hosszt es a dokumentumot a levelezo-bankba
        jsr $0100                       ; a stub : parancs a klasszikus PlumE-ban, vissza
        lda #$7F                        ; az I/O visszaallitasa (a klasszikus IOINIT-je atallitotta)
        sta $DC0D
        sta $DD0D
        lda $DC0D
        lda $DD0D
        lda #0
        sta $D01A
        sta $D015
        lda #$7F
        sta $DC00
        lda #$0B
        sta $D011
        lda #$8F
        sta $D031
        ldx #24
        ldy #40
        jsr dmarows                     ; az eredmeny es a dokumentum vissza
        lda $02F9                       ; a parancs sikerult : a dokumentumnak van neve
        beq @h
        lda #1
        sta zp_hasn
@h:     lda $02F8
        cmp #2
        bne @r
        lda $02F9
        beq @r
        lda $02FB                       ; megnyitas sikerult : az uj dokumentum (hossz, szoveg) az ablakba, ujrainditas
        cmp #>(TMAX+256)                ; legfeljebb TMAX
        bcs @r
        sta zp_len+1
        lda $02FA
        sta zp_len
        lda #1
        jsr cvdoc                       ; az uj dokumentum : klasszikus -> Upic jelolobajtok
        ldx #$FF
        txs
        jmp cont
@r:     lda #1                          ; mentes / sikertelen megnyitas : a doksi (klasszikus formatum) vissza az Upic-formatumra
        jmp cvdoc
; a dokumentum jelolobajtjainak atalakitasa (A = 0 : Upic -> klasszikus, 1 : klasszikus -> Upic) ; Upic : $C0 | szin ; klasszikus : $C0 | szin << 3 | stilus
cvdoc:  sta zp_ovi
        lda #<TEXT
        sta zp_d
        lda #>TEXT
        sta zp_d+1
        lda zp_len
        sta zp_e
        lda zp_len+1
        sta zp_f
        ldy #0
@l:     lda zp_e
        ora zp_f
        beq @x
        lda (zp_d),y
        cmp #$C0
        bcc @n
        ldx zp_ovi
        bne @cu
        cmp #$C8
        bcs @n
        and #7
        asl
        asl
        asl
        ora #$C0
        sta (zp_d),y
        jmp @n
@cu:    cmp #$F8
        bcs @n
        lsr
        lsr
        lsr
        and #7
        ora #$C0
        sta (zp_d),y
@n:     inc zp_d
        bne @a
        inc zp_d+1
@a:     lda zp_e
        bne @b
        dec zp_f
@b:     dec zp_e
        jmp @l
@x:     rts

srows:  .byte $F1,$02, $00,$00, 3, $01,$00, $90              ; a parancs ($02F1) -> level+0
        .byte zp_len,0, $02,$00, 3, $02,$00, $90              ; a hossz -> level+2
        .byte <TEXT,>TEXT, $00,$10, 3, <TMAX,>TMAX, $90       ; a dokumentum -> level+$1000
        .byte $F8,$02, $00,$00, 3, $08,$00, $91               ; az eredmeny <- level+0 -> $02F8
        .byte <TEXT,>TEXT, $00,$10, 3, <TMAX,>TMAX, $91       ; a dokumentum vissza
dmarows:                                ; X : elso tablasor (8 bajt), Y : a vege ; sor : c64 lo/hi, reu lo/hi/bank, hossz lo/hi, parancs
        sty zp_t
@rw:    ldy #0
@c:     lda srows,x
        sta $DF02,y
        inx
        iny
        cpy #7
        bne @c
        lda srows,x
        inx
        sta $DF01
        cpx zp_t
        bne @rw
        rts
ov_end:
