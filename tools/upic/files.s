; ======================================================================================
; Files and printing (26d File / Print menus) : the classic PlumE (CMDMODE build, src/main.c) does them. It lives as a RAM
; image in REU bank 2 and is swapped in through the stub at $0100 (stub.inc). The document is shared : the same REU model,
; only the state variables and the window text travel in the mailbox (REU bank 3, raw) : +0 the record, +$1000 the text.
; The record (struct cmdrec in src/main.c) : m, item, flags, banks, 7 x dpos (4 bytes), 6 x word, 4 bytes, umax, title[28].
; ======================================================================================
CR_LEN  = 78
CRB     = NEWBUF                ; the record while it is built / read
UMAX    = MAXDOC-512            ; the classic hands back at most this much window (the rest goes to the suffix)
        .segment "OV_FILE"

; A = menu * 16 + item (menu 0 file, 5 print)
file_cmd:
        cmp #$0F                        ; (26f-U : Insert image : not in Markdown, plain text)
        bne :+
        ldx d_cl
        beq :+
        rts
:       tax
        and #15
        sta fc_i
        txa
        lsr
        lsr
        lsr
        lsr
        sta fc_m
        lda has_cls
        bne @c
        lda #MSG_NOCLS
        ocall OV_DLG, dlg_show
        rts
@c:     lda fc_m                        ; 26f-U : before a print (Print menu : graphics, text, wide) : the tables worked out
        cmp #5
        bne @c0
        lda fc_i
        cmp #3
        bcs @c0
        ocall OV_FILE, calc_all
@c0:    lda fc_i                        ; 26f-U insert image (15) : only with the image store
        cmp #15
        bne @c1
        lda img_bank
        bne @c1
        lda #MSG_NOIMG
        ocall OV_DLG, dlg_show
        rts
@c1:    lda fc_m                        ; New : the question here (the classic does not ask in command mode)
        ora fc_i
        bne @go
        lda dirty
        beq @go
        lda #MSG_NEW
        ocall OV_DLG, dlg_show
        lda dm_res
        bne @go
        rts
@go:    ocall OV_IX, led_stop           ; a LED command half done on the UCI : aborted (the classic reads directories there)
        ldx #CR_LEN-1                   ; the record
        lda #0
@z:     sta CRB,x
        dex
        bpl @z
        lda fc_m
        sta CRB
        lda fc_i                        ; (8..12 : the recent files, 100 + k ; 14 : only their list, 98 ; 15 : insert image, 96)
        cmp #15
        bne @r9
        ldx #12                         ; (the chooser's title)
@it:    lda st_ii,x
        sta CRB+50,x
        dex
        bpl @it
        lda #96
        bne @r2
@r9:    cmp #14
        bne @r0
        lda #98
        bne @r2
@r0:    cmp #13                         ; (13 : the picture position saved, 97)
        bne @r1
        lda #97
        bne @r2
@r1:    cmp #8
        bcc @r2
        adc #100-8-1
@r2:    sta CRB+1
        lda reu_banks
        sta CRB+3
        ldw CRB+48, UMAX
        lda doclen                      ; (at least as much as now : a quick save, a cancelled window, a saved setting changes nothing, and the
        cmp #<UMAX                      ; line table stays - with the end cut off its last lines pointed past the text)
        lda doclen+1
        sbc #>UMAX
        bcc :+
        mvw CRB+48, doclen
:
        lda #0                          ; the variables -> the record
        jsr fc_copy
        ld24 win_base                   ; the cursor's global place (a save keeps the reader there, 26d)
        lda cursor
        ldy cursor+1
        jsr add24w
        st24 ug
        jsr pos_build                   ; (the settings the classic saves with item 97)
        ldx #mb_put-mb_rows             ; record and text -> the mailbox ; the RAM under I/O -> bank 1 $D000
        jsr fc_dma
        jsr cur_hide
        jsr ptr_hide
        sei                             ; the classic : I/O visible (first !), 1 MHz, no Upic interrupt, the cartridge off
        lda #$35
        sta $01
        lda #0
        sta $D01A
        lda #$FF
        sta $D019
        lda #$8F                        ; the classic at 64 MHz too
        sta $D031
        lda #$82                ; (off : Magic Desk bit 7, Megabyter mode 2 at $DE02)
        sta $DE02
        lda #$35
        sta $01
        lda #$7F                        ; both CIAs : no interrupt, timers stopped (a running CIA2 timer gave an NMI storm)
        sta $DC0D
        sta $DD0D
        lda #0
        sta $DC0E
        sta $DC0F
        sta $DD0E
        sta $DD0F
        lda $DC0D
        lda $DD0D
        .ifdef CRT
        lda CRB                         ; 26f-U : Open, Save, Save as, a recent file (a save may come first) : the images'
        bne @ns                         ; RTF shapes ready
        lda CRB+1
        cmp #1
        beq @sv
        cmp #5
        beq @sv
        cmp #6
        beq @sv
        cmp #100
        bcc @ns
@sv:    lda #1
        jsr run_tool
@ns:
        .endif
        jsr $0100
        .ifdef CRT
        lda #0
        jsr run_tool                    ; 26f-U : pictures the classic read -> the image slots
        .endif
        jsr hw_init                     ; back : the Upic hardware state again (I = 1, $01 = $35)
        io_off
        cli
        ldx #mb_dio-mb_rows             ; the RAM under I/O back (the classic may have used it)
        jsr fc_dma
        ldx #mb_get-mb_rows             ; the record <- the mailbox
        jsr fc_dma
        lda fc_i                        ; at start (14) : the picture position from plumeu.cfg, if the classic found one
        cmp #14
        bne @pn
        ldx #mb_pos-mb_rows
        jsr fc_dma
        lda pos_t
        and #$3F
        cmp #8
        bcc @pn
        cmp #61
        bcs @pn
        lda pos_t+1                     ; (bit 7 : Spelling was on)
        and #$7F
        beq @pn
        cmp #65
        bcs @pn
        sta p_ph
        lda pos_t+1
        bpl :+
        inc sp_rst
:       lda pos_t                       ; (bit 7 : Soft scroll off, bit 6 : Show markdown)
        asl
        bcc :+
        pha
        ss_toggle
        pla
:       asl
        lda #0
        rol
        sta md_on
        lda pos_t
        and #$3F
        sta p_first
        jsr pf_read
        ocall OV_UI, pos_drv
@pn:    lda #1                          ; the record -> the variables
        jsr fc_copy
        ldx #mb_txt-mb_rows             ; then the text (the new doclen)
        jsr fc_dma
        ldx #0                          ; the title
@t:     lda CRB+50,x
        sta DOCNAME,x
        beq @te
        inx
        cpx #27
        bne @t
        lda #0
        sta DOCNAME,x
@te:    lda #1                          ; (the keyboard light may change : saved / a new document)
        sta led_go
        lda CRB+2                       ; 26f-U : the document's format (bits 4-5) -> what the menus allow
        lsr
        lsr
        lsr
        lsr
        and #3
        sta d_fmt
        ldx #2
        lda md_on
        bne @cl
        lda d_fmt
        cmp #2
        beq @cl
        ldx #0
        cmp #3
        bne @cl
        inx
@cl:    stx d_cl
        lda CRB+2                       ; a new document : the journal, the view
        and #1
        bne @nw
        jmp @old
@nw:    lda #$FF
        sta anchor
        sta anchor+1
        lda fc_m                        ; a save or a print (File 4-6, Print) : the same document (its window
        cmp #5                          ; moved) : the journal stays, the view back at the cursor
        beq @kp
        cmp #0
        bne @nd
        lda fc_i
        cmp #4
        bcc @nd
        cmp #7
        bcs @nd
@kp:    jmp fc_keep
@nd:    lda #$FF                        ; (fix58 : no place to keep : fms, fme after everything - td_pre leaves
        ldx #5                          ;  cursor and vp alone)
:       sta fms,x
        dex
        bpl :-
        ocall OV_MS, tb_doc             ; (fix55 : its tables rewrapped now, all of them)
        lda jr_ok                       ; a new document : an empty journal ; jr_ok as the classic set it (after a
        pha                             ; load : 1, the file is the base ; New : 0) - quick save and .bck need it
        ocall OV_UNDO, jr_clear
        pla
        sta jr_ok
        lda #0
        sta jr_blk
        sta jr_off
        lda #0                          ; the line count : from the start ; the line index again
        sta ix_n
        sta ix_n+1
        sta ix_tot
        sta ix_tot+1
        sta ix_tot+2
        z24 lines_before
        lda #1
        sta lines_exact
        sta ix_rs
        sta ix_go
        lda #0
        sta vp
        sta vp+1
        sta vt
        sta vt+1
        sta lbase
        jsr layout_all
        jsr set_vmax
        jsr set_r0
        ocall OV_FILE, calc_all         ; (26f-U : a document opened : its tables worked out)
        jsr draw_view
        jsr cursor_moved
        jmp @ui
@old:   lda fc_i                        ; 26f-U : the image the classic loaded (the tool decoded it) into the text
        cmp #15
        bne @o2
        jsr ins_img
@o2:    jsr cursor_moved
@ui:    uidirty UI_STAT|UI_TITLE|UI_THUMB|UI_TOOLS
        jsr ptr_show
        jsr cur_show
@tl:    lda pf_th                       ; 26f-U, at start : the theme and the fonts as they were left (set, not toggled)
        bpl @fn
        and #3
        cmp theme
        bne :+
        lda #0
        sta pf_th
        beq @fn
:       ocall OV_STY, theme_next
        jmp @tl
@fn:    lda pf_fn
        bpl @sr
        ldx #0
        stx pf_fn
        and #3
        eor d_small
        beq @sr
        ocall OV_STY, font_togg
@sr:    lda #$FF                        ; 26f-U : the Prefs as the file holds them now (ix_tick : a new snapshot)
        sta pf_snap
        lda sp_rst                      ; at start : Spelling on as it was left
        bne :+
        rts
:       dec sp_rst
        jsr spl_st
        ora #$80                        ; (as on : saved only when the list is not there, the message comes once)
        sta sp_was
        ocall OV_UNDO, spl_on
        jmp spl_c
; Prefs > Spelling (A = 13) : off -> the keyboard layout's language -> the other one -> off ; Add word (14) ; kept in plumeu.cfg
spl_cmd:
        pha
        jsr spl_st
        sta sp_was
        pla
        cmp #14
        beq spl_a
        lda sp_on
        beq @ly
        lda sp_en                       ; (0 Hungarian, 1 English ; hun_on 1 : the HUN layout)
        eor hun_on
        beq @of                         ; (the other one : off)
        jsr spl_off
        lda sp_en
        eor #1
        bpl @set
@ly:    lda hun_on
        eor #1
@set:   sta sp_en
        ocall OV_UNDO, spl_on
        jmp spl_c
@of:    jsr spl_off
        jmp spl_c
spl_a:  lda sp_on                       ; Add word : spelling on first (in its language)
        bne @a
        ocall OV_UNDO, spl_on
        lda sp_on
        beq spl_c
@a:     lda ml_ov                       ; (the list still being copied : not yet)
        cmp #OV_SPL
        bne spl_c
        ocall OV_SPL, sp_add
spl_c:  ocall OV_UNDO, spl_lbl
        jsr spl_st
        cmp sp_was
        beq spl_x
        ocall OV_MS, pf_save            ; (26f-U : by the Upic itself)
spl_x:  rts
spl_st: lda sp_on                       ; -> $80 on | the language
        beq :+
        lda #$80
:       ora sp_en
        rts
sp_was: .byte 0
spl_off:
        lda #0
        sta sp_on
        jsr cur_hide                    ; (the waves away)
        jmp draw_view

        .segment "OV_MS"                  ; (fix55 : the room is there)
; ---------------- 26f-U fix55 : an opened document's tables, every row rewrapped at once ----------------
; window by window from the start (tb_auto : the rows whole in it ; the next window from its last border, so a row cut
; by the end comes in whole), no journal ; anything changed : no quick save for this document (jr_ok 0, a full save).
; The view's scrolling has nothing left to do then.
tb_doc:
        ldw vp, 1100                    ; (no line visible : nothing drawn on the way ; the load sets the view after it)
        ldw vt, 1100
        lda #1
        sta jr_off
        lda #0
        sta td_chg
        jsr layout_all                  ; (the first window's lines : not laid out yet)
@w:     lda #<dk_x                      ; the fast way : no picture (the band colour), the raster time to the work ;
        sta fm_vec                      ; (a resident rts : the overlays change on the way ; relocate ends it)
        lda #>dk_x
        sta fm_vec+1
        lda #2                          ; (relocate halves it : on through it)
        sta dm_fast
        lda #0
        sta cursor
        sta cursor+1
        mvw td_dl, doclen
        ocall OV_DOC2, td_pre           ; (fix57 : the places kept)
@a:     ocall OV_DLG, tb_auto           ; (C = 0 : it stopped for a waiting key : on)
        bcc @a
        lda doclen
        cmp td_dl
        bne @c
        lda doclen+1
        cmp td_dl+1
        beq @c1
@c:     inc td_chg
        mvw r0, td_dl                   ; (r0 : the old length - td_dl is in this overlay)
        ocall OV_DOC2, td_post
@c1:    lda suf_len                     ; the end in the window : done
        ora suf_len+1
        ora suf_len+2
        beq @end
        ldx cl_hi                       ; a row left (no room for it ?) : the next window from its border
        cpx #2
        bcc @ru
        dex
        bne @p
@ru:    ldx nlines                      ; the next window : the last line's paragraph ; a table row : from the line
        dex                             ; above it (its border), so it comes in whole ; (one row over the window : its
        lda LSL,x                       ; last line, it stays as it is) ; (an empty last line : the one before)
        cmp doclen
        bne @k
        dex
@k:     jsr tb_isc
        bne @p
        dex
        bne @k
        ldx nlines
        dex
@p:     lda LSL,x                       ; (ld24 takes X)
        sta td_dl
        lda LSH,x
        sta td_dl+1
        ld24 win_base
        lda td_dl
        ldy td_dl+1
        jsr add24w                      ; (a line start, not the paragraph's : only the table rows (their own paragraphs)
        cp24 win_base                   ; must be laid out right) ; (no step : the window's end)
        beq @f
        bcs @r
@f:     ld24 win_base
        lda doclen
        ldy doclen+1
        jsr add24w
@r:     ocall OV_DOC, relocate
        jmp @w
@end:   lsr dm_fast                     ; (1 : the last relocate ends it)
        z24 a24
        ocall OV_DOC, relocate
        lda #0
        sta cursor
        sta cursor+1
        sta jr_off
        lda td_chg
        beq :+
        lda #0
        sta jr_ok
:       rts
td_chg: .byte 0
td_dl:  .word 0
        .segment "OV_FILE"

        .segment "OV_UNDO"               ; (26f-U : the room is there)
sp_ok:  .byte 0                         ; the list in the REU : 0 none, 1 Hungarian, 2 English ; + $80 : its own words added
spc_dic: .byte 0                        ; 1 : the lists are in the cartridge (upic.s dic_cp writes both : 1, 1)
; spelling on in the language sp_en : its list into the REU (the cartridge, else the file), then its own words
spl_on: lda img_bank
        bne @r
        lda #MSG_SPRE
        bne @m
@r:     ldx sp_en
        inx
        txa
        eor sp_ok
        and #$7F
        beq spl_ow
        ocall OV_SPL, sp_lng
        jsr spc_go                      ; (the cartridge : copied in the background, spc_step ; sp_on meanwhile $FF)
        bcc spl_z
        jsr spl_busy
        ocall OV_SPL, sp_load
        jsr spl_idle
        ldx sp_en
        inx
        bcc @k
        ldx #0
@k:     stx sp_ok
        bcc spl_ow
        lda #MSG_SPNF
@m:     ocall OV_DLG, dlg_show
        rts
spl_ow: lda sp_ok                       ; the list is there : its own words, once
        bmi spl_z
        ora #$80
        sta sp_ok
        jsr spl_busy
        ocall OV_SPL, ow_load
        jsr spl_idle
spl_z:  lda #$FF                        ; (the whole view to look at)
        sta sp_on
        rts
spl_busy:
        ocall OV_IX, led_stop           ; (a LED command half done on the UCI)
        ocall OV_FILE, cc_on            ; (the pointer a little calculator meanwhile)
        rts
spl_idle:                               ; (C kept)
        php
        ocall OV_FILE, cc_off
        plp
        rts
; Prefs > Spelling's right column : the language (OV_MENU's REU image)
spl_lbl:
        lda sp_on
        beq @w
        lda sp_en
        asl a
        adc #2                          ; (C = 0)
@w:     clc
        adc #<spl_lt
        sta r0
        lda #>spl_lt
        adc #0
        sta r0+1
        lda #<(ml_spl - OVL)
        sta r1
        lda ovl_reu+OV_MENU
        clc
        adc #>(ml_spl - OVL)
        sta r1+1
        lda ovl_bank+OV_MENU
        sta t0
        ldw r2, 2
        lda #$90
        jmp dma
spl_lt: .byte "  HUEN"
        .ifdef CRT
; the list sp_en from the cartridge (bank DIC_MARK : "PLUMEDIC", then "H" / "E" : which lists are there) -> the REU as dic_cp
; puts it, in the background : 1 KB pieces in the free time of the frames while nothing else happens (2 KB took longer than the
; free time : flicker) ; C = 1 : not there ; C = 1 : not there
DIC_EN0 = 200
spc_go: ldx sp_en
        lda spc_b0,x
        sta spc_b
        lda spc_e0,x
        sta spc_e
        lda img_bank
        clc
        adc #SP_BANK0+4
        sta spc_k
        lda #$80
        sta spc_a
        lda #0
        sta spc_h
        sta sp_ok
        lda spc_dic
        beq @x
        jsr spc_on
        lda #DIC_MARK
        sta $DE00
        ldx sp_en
        lda $8008,x
        cmp spc_l,x
        bne @no
        jsr spc_of
        lda #OV_UNDO                    ; the main loop calls spc_step instead of sp_tick (each frame while idle)
        ldx #<spc_step
        ldy #>spc_step
        bne spc_hk                      ; (always)
@no:    jsr spc_of
@x:     sec
        rts
spc_hk: sta ml_ov
        stx ml_tk
        sty ml_tk+1
        clc
        rts
; from the main loop (sp_on >= 2, idle 16) : 1 KB pieces while the free time lasts, then again in the next frame
spc_step:
@p:     jsr lines_left
        cmp #22                         ; (1 KB : 16 lines at the bus speed a cartridge is read with, + room)
        bcs @go
        lda #15                         ; (again in the next frame, unless a key or the mouse comes)
        sta idle
        rts
@go:    jsr spc_on
        lda spc_b
        sta $DE00
        lda #0
        sta $DF02
        sta $DF04
        sta $DF07
        sta $DF0A
        lda spc_a
        sta $DF03
        lda spc_h
        sta $DF05
        lda spc_k
        sta $DF06
        lda #4
        sta $DF08
        lda #$90
        sta $DF01
        jsr spc_of
        lda spc_h
        clc
        adc #4
        sta spc_h
        bne :+
        inc spc_k
:       lda spc_a
        clc
        adc #4
        sta spc_a
        cmp #$A0
        bne @p
        lda #$80
        sta spc_a
        inc spc_b
        lda spc_b
        cmp spc_e
        bne @p
        lda #OV_SPL                     ; all of it : sp_tick again, the own words, the whole view
        ldx #<sp_tick
        ldy #>sp_tick
        jsr spc_hk
        ldx sp_en
        inx
        stx sp_ok
        lda #15
        sta idle
        jmp spl_ow
spc_on: sei                             ; the cartridge in at $8000 (the ROMs too : no interrupt ; always called with I = 0)
        lda $01
        sta spc_1
        lda #$37
        sta $01
        lda #0
        sta $DE02
        rts
spc_of: lda #$82
        sta $DE02
        lda spc_1
        sta $01
        cli
        rts
spc_l:  .byte "HE"
spc_b0: .byte DIC_BANK0, DIC_EN0
spc_e0: .byte DIC_BANK0+SP_BANKS*8, <(DIC_EN0+SP_BANKS_EN*8)
spc_b:  .byte 0
spc_e:  .byte 0
spc_k:  .byte 0
spc_h:  .byte 0
spc_a:  .byte 0
spc_1:  .byte 0
        .else
spc_go: sec
        rts
        .endif
        .segment "OV_FILE"
; the settings record pos_t (4 bytes) from the variables
pos_build:
        lda p_first                     
        ldx ss_rr
        cpx #RR
        beq :+
        ora #$80
:       ldx md_on
        beq :+
        ora #$40
:       sta pos_t
        lda sp_on
        cmp #1
        lda p_ph
        bcc :+
        ora #$80
:       sta pos_t+1
        lda theme                       ; 26f-U : the Prefs : the theme ; fonts (bits 0-1), HUN keys, key click off, overwrite
        sta pos_t+2
        lda sp_en                       ; (bit 6 : English spelling, bit 5 : Autosave off)
        asl
        ora au_off
        asl
        ora hun_on
        asl
        ora snd_off
        asl
        ora overwrite
        asl
        asl
        ora d_small
        eor #$08                        ; (bit 3 : the key click on : 0 in an old record)
        sta pos_t+3
        rts
sp_rst: .byte 0

        .ifdef CRT
; 26f-U : the image tool (tools/imgtool, REU bank 3 $2000) decodes the slots the classic marked ; only with the image store
; (16 MB). I = 1, $01 = $35. The Upic RAM goes to bank 1 (as for the classic), the tool comes in over $2000.. and returns
; through the stub ($0108), which brings the Upic RAM back and returns from here. A = the mode : 0 decode, 1 before a save
; (each image's RTF shape text into the raw area, for the classic's writer).
run_tool:
        sta rt_md
        lda img_bank
        beq @x
        tsx
        stx sp_sv
        ldx #0
@r:     ldy #0
@c:     lda rt_rows,x
        sta $DF02,y
        inx
        iny
        cpy #7
        bne @c
        lda #0
        sta $DF09
        sta $DF0A
        lda rt_rows,x
        sta $DF01
        inx
        cpx #24
        bne @r
        lda img_bank                    ; (written after the save : the Upic's own byte comes back)
        clc
        adc #4
        sta $02C0
        lda rt_md
        sta $02C1
        lda #$91                        ; the tool
        sta $DF01
        jmp $2000
@x:     rts
rt_md:  .byte 0
rt_rows: .byte $00, $00, $00, $00, 1, $00, $D0, $90     ; $0000-$CFFF -> bank 1
        .byte $00, $E0, $00, $E0, 1, $00, $20, $90      ; $E000-$FFFF -> bank 1
        .byte $00, $20, $00, $20, 3, $00, TOOL_PAGES, $00         ; bank 3 $2000 -> $2000 (set here, started above)
        .endif

; the File menu rows (26d rc_rows) : New, Open, the recent files (the classic leaves them in the mailbox +$200 :
; a count, then 5 names of 28 bytes), Reload, Restore, Quick save, Save, Save as -> REU bank 3 $0300 ; A = their count
FRB     = $CF00                         ; (above this overlay's code : 26f-U, was $CE00 : the CRT build's code reached it ; the
                                        ; menu's MFBUF, filled from the REU after this)
fc_rows:
        lda #0
        sta FRB
        lda has_cls
        beq @c0
        ldw r0, FRB
        ldw r1, $0200
        ldw r2, 1
        lda #3
        sta t0
        lda #$91
        jsr dma
@c0:    lda FRB
        cmp #6
        bcc @c1
        lda #0
@c1:    sta fw_cnt
        ldw p1, FRB
        ldx #0                          ; New, its key, Open, its key
        jsr fr_str4
        lda #0
        sta fw_k
@n:     lda fw_k                        ; the names : straight from the mailbox, then an empty key
        cmp fw_cnt
        bcs @nd
        tax
        lda #<($0201)
        sta r1
        lda #>($0201)
        sta r1+1
@m:     cpx #0
        beq @g
        lda r1
        clc
        adc #28
        sta r1
        bcc *+4
        inc r1+1
        dex
        bne @m
@g:     mvw r0, p1
        ldw r2, 28
        lda #3
        sta t0
        lda #$91
        jsr dma
        ldy #0
@z:     lda (p1),y                      ; past its 0, an empty key
        beq @zd
        iny
        cpy #27
        bne @z
        lda #0
        sta (p1),y
@zd:    iny
        lda #0
        sta (p1),y
        iny
        tya
        clc
        adc p1
        sta p1
        bcc *+4
        inc p1+1
        inc fw_k
        jmp @n
@nd:    ldx #fr_rest-fr_head            ; the rest, $FF
        ldy #0
@r:     lda fr_head,x
        sta (p1),y
        iny
        inx
        cmp #$FF
        bne @r
        ldw r0, FRB
        ldw r1, $0300
        ldw r2, 256
        lda #3
        sta t0
        lda #$90
        jsr dma
        lda fw_cnt
        rts
; the 4 head strings (New ... CTRL+O) to p1
fr_str4:
        ldy #0
@l:     lda fr_head,x
        sta (p1),y
        iny
        inx
        cpx #fr_rest-fr_head
        bne @l
        tya
        clc
        adc p1
        sta p1
        bcc *+4
        inc p1+1
        rts
fr_head: .byte "New", 0, "CTRL+N", 0, "Open...", 0, "CTRL+O", 0
fr_rest: .byte "Reload file", 0, 0, "Restore from .bck", 0, 0
        .byte "Quick save", 0, "F1", 0, "Save", 0, "CTRL+S", 0, "Save as...", 0, 0, $FF
fw_cnt: .byte 0
fw_k:   .byte 0
st_ii:  .byte "Insert image", 0

; 26f-U Edit > Insert image... : mailbox +$2F2 = the slot code (0 cancelled, $FF not read) ; its header (state 2 : decoded, w, h) ->
; IMG_C n k w as the first thing of a paragraph : at a paragraph start there, else the paragraph split at the cursor (the new one
; keeps the alignment code) ; the cursor after the code (the text beside the image)
ins_img:
        ldw r0, ii_h
        ldw r1, $02F2
        ldw r2, 1
        lda #3
        sta t0
        lda #$91
        jsr dma
        lda ii_h
        bne :+
        rts
:       cmp #$7F
        bcs @bad
        sta ii_s+1
        sec                             ; the slot's header : bank img_bank + 4 + k / 8, (k & 7) * $2000 + $1F40
        sbc #$20
        pha
        lsr
        lsr
        lsr
        sec
        adc img_bank
        adc #3
        sta t0
        pla
        and #7
        asl
        asl
        asl
        asl
        asl
        ora #>$1F40
        sta r1+1
        lda #<$1F40
        sta r1
        ldw r0, ii_h
        ldw r2, 9
        lda #$91
        jsr dma
        lda ii_h                        ; decoded ?
        cmp #2
        beq @ok
@bad:   lda #MSG_BADIMG
        ocall OV_DLG, dlg_show
        rts
@ok:    lda #IMG_C
        sta ii_s
        lda ii_h+8                      ; k = $20 + (h + 9) / 10
        clc
        adc #9
        sta r0
        lda #0
        sta r0+1
        jsr div10
        clc
        adc #$20
        sta ii_s+2
        lda ii_h+7                      ; w = $20 + (w + 1) / 2
        clc
        adc #1
        ror
        clc
        adc #$20
        sta ii_s+3
        lda #$FF
        sta anchor
        sta anchor+1
        mvw r0, cursor                  ; back over markers and an alignment code : a CR or the start -> a paragraph start
@b:     lda r0
        ora r0+1
        bne :+
        jmp @ps
:       decw r0
        jsr tget
        cmp #13
        bne :+
        jmp @ps1
:
        jsr mk_dec
        bcs @b
        jsr tget
        jsr is_al
        bcs @b
@sp:    lda r0                          ; inside : find the paragraph's alignment code (in the window)
        ora r0+1
        beq @na0
        decw r0
        jsr tget
        cmp #13
        bne @sp
        incw r0
@na0:   lda #0
        sta ii_al
        jsr tget
        jsr is_al
        bcc @na
        jsr tget
        sta ii_al
@na:    ldx #0                          ; CR, (the code), IMG_C n k w at the cursor
        lda #13
        sta ii_o
        inx
        lda ii_al
        beq :+
        sta ii_o,x
        inx
:       ldy #0
@cp:    lda ii_s,y
        sta ii_o,x
        inx
        iny
        cpy #4
        bne @cp
        stx rp_n
        ldw rp_src, ii_o
        mvw r0, cursor
        jmp @put
@ps1:   incw r0                         ; past the CR
@ps:    jsr tget                        ; past an alignment code
        jsr is_al
        bcc :+
        incw r0
:       lda #4
        sta rp_n
        ldw rp_src, ii_s
@put:   mvw rp_a, r0
        mvw rp_b, r0
        lda #2                          ; one block in the journal (as a paste) : undone / redone whole
        sta jr_blk
        jsr replace
        lda #0
        sta jr_blk
        bcs :+
        lda #MSG_FULL
        ocall OV_DLG, dlg_show
        rts
:       lda rp_a                        ; the cursor after the image code
        clc
        adc rp_n
        sta cursor
        lda rp_a+1
        adc #0
        sta cursor+1
        rts
ii_h:   .res 9
ii_s:   .res 4
ii_o:   .res 6
ii_al:  .byte 0

; the keys of their own (from handle_key) : A = the key code -> the key to go on with (0 : done)
; $FC, the up arrow : the document's start ; already there : its end. $FD, the 0 key : 0 after a digit, after , . : with a digit before it,
; and in a formula ; else o umlaut
key_sp: cmp #$FC
        bne :+
        jmp doc_ends
:
        cmp #$FD
        beq key_0
        rts
key_0:  mvw r0, cursor
        jsr has_selection               ; (a selection goes : what is before it)
        bcc :+
        jsr sel_range
        mvw r0, dl_lo
:       mvw ks_p, r0
        jsr ks_prev
        jsr ks_dig
        bcs @z
        cmp #','
        beq @p
        cmp #'.'
        beq @p
        cmp #':'
        bne @f
@p:     jsr ks_prev
        jsr ks_dig
        bcs @z
@f:     mvw r0, ks_p                    ; a cell that starts with = ?
        lda #0
@l:     sta ks_l
        jsr ks_prev
        beq @o
        cmp #13
        beq @o
        cmp #TB_CELL
        bne @l
        lda ks_l
        cmp #'='
        beq @z
@o:     lda #$E4
        rts
@z:     lda #'0'
        rts
; the character before r0 (markers passed over) -> A, Z = 1 : none
ks_prev:
        lda r0
        ora r0+1
        beq @x
        decw r0
        jsr tget
        sta ks_c
        jsr mk_dec
        bcs ks_prev
        lda ks_c
@x:     rts
ks_dig: cmp #'0'                        ; C = 1 : a digit (A kept)
        bcc @x
        cmp #'9'+1
        bcs @n
        sec
        rts
@n:     clc
@x:     rts
ks_p:   .word 0
ks_l:   .byte 0
ks_c:   .byte 0

doc_ends:
        jsr clear_selection
        lda win_base                    ; at the first place ?
        ora win_base+1
        ora win_base+2
        bne @s
        sta r0
        sta r0+1
        jsr canonical
        lda r0
        cmp cursor
        bne @s
        lda r0+1
        cmp cursor+1
        bne @s
        ld24 win_base                   ; yes : the end
        lda doclen
        ldy doclen+1
        jsr add24w
        ad24 suf_len
        jmp @g
@s:     z24 a24
@g:     st24 ug
        jsr fc_keep
        jsr cur_hide
        mvw r0, cursor                  ; (after an alignment code)
        jsr canonical
        mvw cursor, r0
        jsr cursor_moved
@w:     jsr wait_frame                  ; held : once (its repeats go too)
        lda k_held
        cmp #54
        beq @w
        lda kq_t
        sta kq_h
        lda #0
        rts

; after a save / print : the window round the cursor's old global place (ug), the cursor there, its line 4 below the top
fc_keep:
        ld24 ug                         ; a24 = g > 400 ? g - 400 : 0
        lda a24+2
        bne @s
        lda a24
        cmp #<400
        lda a24+1
        sbc #>400
        bcs @s
        z24 a24
        jmp @ps
@s:     lda #<400
        ldy #>400
        jsr sub24w
@ps:    ocall OV_SPL, para_near
        ocall OV_DOC, relocate
        ld24 ug                         ; cursor = g - win_base (within the window)
        sb24 win_base
        lda a24+2
        bne @end
        lda a24
        cmp doclen
        lda a24+1
        sbc doclen+1
        bcc @in
@end:   mvw a24, doclen
@in:    mvw cursor, a24
        jsr layout_all
        jsr set_vmax
        mvw r0, cursor
        jsr line_of
        txa
        sec
        sbc #4
        bcs @t
        lda #0
@t:     jsr mul10
        mvw vt, v_t
        jsr clamp_vt
        mvw vp, vt
        jsr set_r0
        ocall OV_DOC, maybe_slide       ; the window round the view first, then all of it drawn once (as u_end)
        mvw vp, vt
        jsr set_r0
        jsr draw_view
        jsr cursor_moved
        uidirty UI_STAT|UI_TITLE|UI_THUMB|UI_TOOLS
        jsr ptr_show
        jmp cur_show

; A = 0 : the variables -> CRB, 1 : CRB -> the variables (table : address, record offset, bytes)
fc_copy:
        sta fc_d
        ldx #0
@r:     lda fc_tab,x
        sta p0
        lda fc_tab+1,x
        sta p0+1
        lda fc_tab+2,x
        sta fc_o
        lda fc_tab+3,x
        sta fc_n
        ldy #0
@b:     sty fc_y
        tya
        clc
        adc fc_o
        tay
        lda fc_d
        bne @in
        sty fc_y2                       ; out : (p0),fc_y -> CRB+o+y
        ldy fc_y
        lda (p0),y
        ldy fc_y2
        sta CRB,y
        jmp @nx
@in:    lda CRB,y
        ldy fc_y
        sta (p0),y
@nx:    ldy fc_y
        iny
        cpy fc_n
        bne @b
        inx
        inx
        inx
        inx
        cpx #fc_tend-fc_tab
        bne @r
        rts
fc_tab: .word win_base
        .byte 4, 3
        .word suf_len
        .byte 8, 3
        .word jr_len
        .byte 12, 3
        .word jr_last
        .byte 16, 3
        .word jb
        .byte 20, 3
        .word rl
        .byte 24, 3
        .word jr_lp
        .byte 28, 3
        .word doclen
        .byte 32, 2
        .word cursor
        .byte 34, 2
        .word jr_n
        .byte 36, 2
        .word redo_n
        .byte 38, 2
        .word jr_ld
        .byte 40, 2
        .word jr_li
        .byte 42, 2
        .word dirty
        .byte 44, 1
        .word jr_ok
        .byte 45, 1
        .word jr_lf
        .byte 46, 1
        .word theme
        .byte 47, 1
fc_tend:

; mailbox transfers from row X (c64 lo/hi, REU lo/hi, bank 3, length : 0 = doclen, command) until a 0 command
fc_dma:
@r:     lda mb_rows,x                   ; rows : command, C64 address, REU address (bank 3), length (0 : doclen) ; 0 : end
        beq @x
        sta fc_c
        lda mb_rows+1,x
        sta r0
        lda mb_rows+2,x
        sta r0+1
        lda mb_rows+3,x
        sta r1
        lda mb_rows+4,x
        sta r1+1
        lda #3                          ; (commands $80 / $81 : bank 1, $A0 / $A1 : bank 2, as $90 / $91)
        sta t0
        lda fc_c
        and #$10
        bne @b3
        lda #1
        sta t0
        lda fc_c
        and #$20
        beq @b3
        inc t0
@b3:    lda mb_rows+5,x
        sta r2
        lda mb_rows+6,x
        sta r2+1
        ora r2
        bne @g
        mvw r2, doclen                  ; (the text : doclen bytes, none if empty)
        lda r2
        ora r2+1
        beq @n
@g:     stx fc_y
        lda fc_c
        jsr dma
        ldx fc_y
@n:     txa
        clc
        adc #7
        tax
        bne @r
@x:     rts
mb_rows:
mb_put: .byte $90
        .word pos_t, $02E0, 4           ; (the picture position, Spelling on, the Prefs : the classic saves them with item 97)
        .byte $90
        .word CRB, $0000, CR_LEN
        .byte $90
        .word TEXT, $1000, 0
        .byte $80
        .word $D000, $D000, $1000       ; (bank 1 : see fc_dma)
        .byte $A1                       ; the classic's own RAM under I/O (bank 2 $D000 : its folder path ...)
        .word $D000, $D000, $1000
        .byte 0
mb_dio: .byte $A0                       ; the classic's RAM under I/O kept, then the Upic's back
        .word $D000, $D000, $1000
        .byte $81
        .word $D000, $D000, $1000
        .byte 0
mb_pos: .byte $91
        .word pos_t, $02E0, 4
        .byte 0
pos_t:  .byte 0, 0, 0, 0
pf_read:                                ; 26f-U, at start : the Prefs from plumeu.cfg (bit 7 : to set ; theme, font)
        lda pos_t+3                     ; ($FF : an old record)
        cmp #$FF
        beq pf_x
        eor #$08                        ; (bits 0-1 fonts, 2 overwrite, 3 key click off, 4 HUN keys)
        tax
        and #3
        ora #$80
        sta pf_fn
        txa
        lsr
        lsr
        tax
        and #1
        sta overwrite
        txa
        lsr
        tax
        and #1
        sta snd_off
        txa
        lsr
        and #1
        sta hun_on
        txa                             ; (26f-U : bit 5 : Autosave off)
        lsr
        lsr
        tay
        and #1
        sta au_off
        tya                             ; (bit 6 : English spelling)
        lsr
        and #1
        sta sp_en
        lda pos_t+2
        and #3
        ora #$80
        sta pf_th
pf_x:   rts
pf_th:  .byte 0                         ; (at start : the theme and the fonts as they were left)
pf_fn:  .byte 0
mb_get: .byte $91
        .word CRB, $0000, CR_LEN
        .byte 0
mb_txt: .byte $91
        .word TEXT, $1000, 0
        .byte 0
; the Upic hardware state after the classic (as INIT sets it) ; I = 1
hw_init:
        lda #$7F
        sta $DC0D
        sta $DD0D
        lda $DC0D
        lda $DD0D
        lda #0
        sta $D015
        sta $DF09                       ; REU : no end-of-block interrupt
        lda $DF00
        lda #$0B                        ; display off : the CPU draws the picture
        sta $D011
        lda #C_BAND
        sta $D020
        lda p_irq
        sta $D012
        lda #1
        sta $D01A
        lda #$FF
        sta $D019
        lda #$FE                        ; a key still held (RETURN of the menu) : not a new press
        sta k_held
        lda #$FF                        ; CIA1 : port A out, port B in (the classic left port B as an output : all 0)
        sta $DC02
        lda #0
        sta $DC03
        lda #$7F
        sta $DC00
        lda $D419                       ; the mouse : no jump
        sta zr_px
        lda $D41A
        sta zr_py
        lda kq_t                        ; no keys from before
        sta kq_h
        lda #$80
        sta $D031
        lda #$8F
        sta $D031
        rts
fc_m:   .byte 0
fc_i:   .byte 0
fc_d:   .byte 0
fc_o:   .byte 0
fc_n:   .byte 0
fc_y:   .byte 0
fc_y2:  .byte 0
fc_c:   .byte 0
        .segment "CODE"
        .segment "OV_DOC2"
; fix57 : a font change : the whole document's tables rewrapped for it (sty.s font_togg) ; its first visible character
; and the cursor (fms, fme : global) kept : in their window the pass's tb_auto keeps cursor and vp (td_pre, td_post)
tb_font:
        z24 a24                         ; (from the start)
        ocall OV_DOC, relocate
        ocall OV_MS, tb_doc             ; (fms, fme : nothing else takes them on the way)
        rts
; before a window's pass : the cursor at fme, the view's top at fms when they are in it
td_pre: ldx #3
        jsr td_in
        bne :+
        mvw cursor, tq
:       ldx #0
        jsr td_in
        bne @x
        mvw r0, tq
        jsr line_of
        txa
        jsr mul10
        mvw vp, v_t
        mvw vt, v_t
@x:     rts
; td_s,x = 0 : fms / fme (X = 0 / 3) before the window, 1 : in it (tq : its place there ; Z = 1), 2 : after it
td_in:  lda #0
        sta td_s,x
        sec
        lda fms,x
        sbc win_base
        sta tq
        lda fms+1,x
        sbc win_base+1
        sta tq+1
        lda fms+2,x
        sbc win_base+2
        bcc @n
        bne @a
        lda tq
        cmp doclen
        lda tq+1
        sbc doclen+1
        bcs @a
        lda #1
        sta td_s,x
        lda #0                          ; (Z = 1)
        rts
@a:     lda #2
        sta td_s,x
@n:     rts                             ; (Z = 0)
; after it (r0 : the window's old length) : the places from cursor and vp ; after it : moved by the growth
td_post:
        lda doclen
        sec
        sbc r0
        sta td_d
        lda doclen+1
        sbc r0+1
        sta td_d+1
        lda #0                          ; (shrunk : $FF)
        sbc #0
        sta td_d+2
        lda td_s+3
        cmp #1
        bne :+
        lda cursor
        ldy cursor+1
        ldx #3
        jsr td_set
:       lda td_s
        cmp #1
        bne :+
        mvw r0, vp
        jsr div10
        tax
        lda LSL,x
        ldy LSH,x
        ldx #0
        jsr td_set
:       ldx #0
        jsr td_sh
        ldx #3
td_sh:  lda td_s,x                      ; after it : + the growth
        cmp #2
        bne @x
        clc
        lda fms,x
        adc td_d
        sta fms,x
        lda fms+1,x
        adc td_d+1
        sta fms+1,x
        lda fms+2,x
        adc td_d+2
        sta fms+2,x
@x:     rts
td_set: clc                             ; fms / fme (X) = win_base + YA
        adc win_base
        sta fms,x
        tya
        adc win_base+1
        sta fms+1,x
        lda win_base+2
        adc #0
        sta fms+2,x
        rts
tq:     .word 0
td_s:   .res 4
td_d:   .res 3
