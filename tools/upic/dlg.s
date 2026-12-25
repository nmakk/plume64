; ======================================================================================
; Dialogs (26d message) : a requester over the text with a title, two lines and OK, or Yes / No buttons.
; The covered columns go to the REU (bank 0, $4000) and come back.
; ======================================================================================
DW      = 220                   ; size
DH      = 74                    ; (room for three lines)
DX      = (2*FIXC-DW)/2 & $FFFE
DY      = TOPB+60
BW      = 64                    ; buttons
BH      = 13
        .segment "OV_DLG"
.scope dlu
        .include "uidraw.inc"
.endscope

; dm_t (title), dm_1, dm_2 (lines, 0 = none), dm_yn (0 : OK only) -> dm_res (1 : OK / Yes, 0 : No / cancelled)
dlg_msg:
        jsr ptr_hide
        jsr cur_hide
        lda #DX/2-2                     ; save the columns (with the shadow)
        sta dg_c0
        lda #(DX+DW)/2+2
        sta dg_c1
        lda #$90
        jsr dg_cols
        ldw r0, DX+3                    ; shadow, frame, face, title bar
        ldw r1, DW
        lda #DY+3
        sta t1
        lda #DH
        sta t2
        lda #C_DGRY
        jsr dlu::box
        ldw r0, DX
        ldw r1, DW
        lda #DY
        sta t1
        lda #DH
        sta t2
        lda #C_LGRY                     ; a grey face : the bevel shows
        sta t3
        lda #0
        jsr dlu::bevel
        ldw r0, DX
        ldw r1, DW
        lda #DY
        sta t1
        lda #DH
        sta t2
        lda #C_BLACK
        jsr dg_frame
        ldw r0, DX+1
        ldw r1, DW-2
        lda #DY+1
        sta t1
        lda #11
        sta t2
        lda #C_ACT
        sta t3
        lda #0
        jsr dlu::bevel
        jsr dlu::use_ufont
        lda #C_BLACK
        jsr pen
        lda #1
        sta g_st
        ldw g_x, DX+8
        lda #DY+3
        sta t1
        mvw p0, dm_t
        jsr dlu::utext
        lda #0
        sta g_st
        ldw g_x, DX+10
        lda #DY+18
        sta t1
        mvw p0, dm_1
        lda p0+1
        beq @l2
        jsr dlu::utext
@l2:    ldw g_x, DX+10
        lda #DY+29
        sta t1
        mvw p0, dm_2
        lda p0+1
        beq @l3
        jsr dlu::utext
@l3:    ldw g_x, DX+10
        lda #DY+40
        sta t1
        mvw p0, dm_3
        lda #0
        sta dm_3+1
        lda p0+1
        beq @bt
        jsr dlu::utext
@bt:    lda #0                          ; buttons : OK / Yes at the left, No at the right
        jsr dg_button
        lda dm_yn
        beq @lp
        lda #1
        jsr dg_button
@lp:    jsr dlu::font_restore
        jsr ptr_show
        lda m_btn                       ; (a click that opened it : wait for the release)
        sta dg_btn
@l:     jsr ptr_refresh
        jsr wait_frame
        ldx kq_h
        cpx kq_t
        beq @ms
        lda KEYQ+KQN,x                   ; (the modifiers : the table dialog's Shift)
        sta dg_km
        lda KEYQ,x
        inx
        pha
        txa
        and #KQN-1
        sta kq_h
        pla
        cmp #1                          ; RETURN : OK / Yes
        beq @yes
        cmp #63                         ; RUN/STOP : No / cancelled
        beq @no
        cmp #13                         ; (Y / N keys)
        beq @yes
        cmp #39
        beq @no
        ldy dg_kh                       ; (26f-U : the table dialog : its keys)
        beq :+
        jsr tbl_dk
:       jmp @l
@ms:    lda m_btn
        cmp dg_btn
        beq @l
        sta dg_btn
        cmp #0
        beq @l
        lda m_y                         ; a click on a button
        cmp #DY+DH-BH-6
        bcc @l
        cmp #DY+DH-6
        bcs @l
        lda m_x+1
        bne @r
        lda m_x
        cmp #<(DX+10)
        bcc @l
        cmp #<(DX+10+BW)
        bcc @yes
@r:     lda dm_yn
        beq @l
        lda m_x
        sec
        sbc #<(DX+DW-10-BW)
        tax
        lda m_x+1
        sbc #>(DX+DW-10-BW)
        bne @l
        cpx #BW
        bcs @l
@no:    lda #0
        beq @end
@yes:   lda #1
@end:   sta dm_res
@rel:   jsr ptr_refresh                 ; the button released before the dialog goes
        jsr wait_frame
        lda m_btn
        bne @rel
        jsr ptr_hide
        lda #$91
        jsr dg_cols
        jmp ptr_show

; ---------------- 26f-U : Insert table (tb_nc columns 1..10, tb_nr rows 1..30 ; dm_res 1 : insert) ----------------
tbl_dlg:
        jsr td_str
        ldw dm_t, st_tins
        ldw dm_1, st_tc
        ldw dm_2, st_tr
        ldw dm_3, st_th
        lda #1
        sta dm_yn
        sta dg_kh
        jsr dlg_msg
        lda #0
        sta dg_kh
        rts
; a key (A : the matrix index ; dg_km : Shift) : RIGHT / LEFT the columns, DOWN / UP the rows
tbl_dk: ldx #0
        cmp #2
        beq @c
        cmp #7
        beq :+
        rts
:       inx
@c:     lda dg_km
        and #1
        bne @dec
        lda tb_nc,x
        cmp td_max,x
        bcs @x
        inc tb_nc,x
        bne @d
@dec:   lda tb_nc,x
        cmp #2
        bcc @x
        dec tb_nc,x
@d:     jsr td_str
        jsr ptr_hide
        ldw r0, DX+8
        ldw r1, DW-16
        lda #DY+16
        sta t1
        lda #23
        sta t2
        lda #C_LGRY
        jsr dlu::box
        jsr dlu::use_ufont
        lda #C_BLACK
        jsr pen
        lda #0
        sta g_st
        ldw g_x, DX+10
        lda #DY+18
        sta t1
        ldw p0, st_tc
        jsr dlu::utext
        ldw g_x, DX+10
        lda #DY+29
        sta t1
        ldw p0, st_tr
        jsr dlu::utext
        jsr dlu::font_restore
        jsr ptr_show
@x:     rts
td_max: .byte 10, 30
; the two numbers into the lines (2 digits, a leading space)
td_str: lda tb_nc
        ldx #10
        jsr td_n
        lda tb_nr
        ldx #10+st_tr-st_tc
td_n:   ldy #' '
        cmp #10
        bcc :+
        ldy #'0'
:       cmp #10
        bcc :+
        iny
        sbc #10
        bcs :-
:       pha
        tya
        sta st_tc,x
        pla
        ora #'0'
        sta st_tc+1,x
        rts
dg_kh:  .byte 0
dg_km:  .byte 0

; a black frame round r0 / r1 / t1 / t2
dg_frame:
        sta dg_fc
        lda t2
        pha
        lda #1
        sta t2
        lda dg_fc
        jsr dlu::box
        pla
        sta t2
        lda t1
        clc
        adc t2
        sec
        sbc #1
        sta t1
        lda #1
        sta t2
        lda dg_fc
        jmp dlu::box

; button A (0 : OK / Yes, 1 : No)
dg_button:
        sta dg_b
        tax
        lda dg_bx,x
        sta r0
        lda dg_bxh,x
        sta r0+1
        ldw r1, BW
        lda #DY+DH-BH-6
        sta t1
        lda #BH
        sta t2
        lda #C_ACT
        sta t3
        lda #0
        jsr dlu::bevel
        jsr dlu::use_ufont
        lda #C_BLACK
        jsr pen
        lda #1
        sta g_st
        ldx dg_b                        ; the label
        lda dm_yn
        beq @ok
        lda dg_lyn,x
        sta p0
        lda dg_lynh,x
        sta p0+1
        jmp @lb
@ok:    ldw p0, s_dok
@lb:    jsr dlu::utextw                 ; centred
        ldx dg_b
        lda dg_bx,x
        clc
        adc #BW/2
        sta g_x
        lda dg_bxh,x
        adc #0
        sta g_x+1
        lsr r1+1
        ror r1
        lda g_x
        sec
        sbc r1
        sta g_x
        bcs @c
        dec g_x+1
@c:     lda #DY+DH-BH-3
        sta t1
        jsr dlu::utext
        lda #0
        sta g_st
        rts
dg_bx:  .byte <(DX+10), <(DX+DW-10-BW)
dg_bxh: .byte >(DX+10), >(DX+DW-10-BW)
dg_lyn: .byte <s_dyes, <s_dno
dg_lynh: .byte >s_dyes, >s_dno
s_dok:  .byte "OK", 0
s_dyes: .byte "Yes", 0
s_dno:  .byte "No", 0

; save ($90) / restore ($91) the columns dg_c0 .. dg_c1
dg_cols:
        sta dg_cmd
        lda dg_c0
        sta dg_c
@l:     ldx dg_c
        lda #0
        sta r0
        lda COLHI,x
        sta r0+1
        lda #0                          ; REU bank 1 from $0000 (bank 0 from $4000 ran into the overlays at $8000)
        sta r1
        lda #1
        sta t0
        txa
        sec
        sbc dg_c0
        sta r1+1
        ldw r2, 256
        lda dg_cmd
        jsr dma
        lda dg_c
        cmp dg_c1
        beq @x
        inc dg_c
        bne @l
@x:     rts

; ---------------- the messages (26d texts) ----------------
; X = message number -> dm_t, dm_1, dm_2, dm_yn
dlg_show:
        tax
        lda dg_tab,x
        sta dm_t
        lda dg_tab+1,x
        sta dm_t+1
        lda dg_tab+2,x
        sta dm_1
        lda dg_tab+3,x
        sta dm_1+1
        lda dg_tab+4,x
        sta dm_2
        lda dg_tab+5,x
        sta dm_2+1
        lda dg_tab+6,x
        sta dm_3
        lda dg_tab+7,x
        sta dm_3+1
        lda dg_tab+8,x
        sta dm_yn
        jmp dlg_msg
MSG_QUIT  = 0
MSG_UNDO  = 9
MSG_REDO  = 18
MSG_ABOUT = 27
MSG_FULL  = 36
MSG_CLIP  = 45
MSG_FAR   = 54
MSG_NFOUND = 63
MSG_REPL  = 72
MSG_NOCLS = 81
MSG_NEW   = 90
MSG_BIGDEL = 99
MSG_BIGSEL = 108
MSG_ALSKIP = 117
MSG_POS   = 126
MSG_NOIMG = 135
MSG_BADIMG = 144
MSG_CELL  = 153
MSG_TIMG  = 162
MSG_TSEL  = 171
MSG_SPNF  = 180
MSG_SPRE  = 189
MSG_SPNW  = 198
MSG_SPIN  = 207
MSG_SPNS  = 216
dg_tab: .word st_quit, st_lose, 0, 0
        .byte 1
        .word st_undo, st_nundo, 0, 0
        .byte 0
        .word st_redo, st_nredo, 0, 0
        .byte 0
        .word st_about, st_ab1, st_ab2, st_ab3
        .byte 0
        .word st_edit, st_full, 0, 0
        .byte 0
        .word st_copy, st_cfull, 0, 0
        .byte 0
        .word st_undo, st_far, 0, 0
        .byte 0
        .word st_find, st_nfound, 0, 0
        .byte 0
        .word st_find, st_cnt, 0, 0
        .byte 0
        .word st_file, st_nocls, st_nocl2, 0
        .byte 0
        .word st_new, st_lose, 0, 0
        .byte 1
        .word st_del, st_bd1, st_bd2, 0
        .byte 1
        .word st_style, st_bs1, 0, 0
        .byte 0
        .word st_align, st_alsk, 0, 0
        .byte 0
        .word st_pos, st_po1, st_po2, st_po3
        .byte 0
        .word st_img, st_ni1, 0, 0
        .byte 0
        .word st_img, st_bi1, st_bi2, 0
        .byte 0
        .word st_tbl, st_cfl, 0, 0
        .byte 0
        .word st_tbl, st_tim, 0, 0
        .byte 0
        .word st_tbl, st_ts1, st_ts2, 0
        .byte 0
        .word st_spl, st_sp1, st_sp2, 0
        .byte 0
        .word st_spl, st_sp3, 0, 0
        .byte 0
        .word st_spa, st_sp4, 0, 0
        .byte 0
        .word st_spa, st_sp5, 0, 0
        .byte 0
        .word st_spa, st_sp6, st_sp7, 0
        .byte 0
st_spl:   .byte "Spelling", 0
st_sp1:   .byte "The word list cannot be read.", 0
st_sp2:   .byte "Copy plume-hu/en.dic to USB or SD.", 0
st_sp3:   .byte "Needs a 16 MB REU.", 0
st_spa:   .byte "Add word", 0
st_sp4:   .byte "No word at the cursor.", 0
st_sp5:   .byte "The word is in the list already.", 0
st_sp6:   .byte "The word could not be saved.", 0
st_sp7:   .byte "It is known until the next start.", 0
st_img:   .byte "Insert image", 0
st_ni1:   .byte "Images need a 16 MB REU.", 0
st_bi1:   .byte "The picture cannot be read.", 0
st_bi2:   .byte "PNG, JPEG, Koala, Art Studio", 0
st_tbl:   .byte "Table", 0
st_tins:  .byte "Insert table", 0
st_tc:    .byte "Columns:   3   (LEFT / RIGHT)", 0
st_tr:    .byte "Rows:      2   (UP / DOWN)", 0
st_th:    .byte "RETURN : insert", 0
st_cfl:   .byte "Cell full (24 lines).", 0
st_ts1:   .byte "Select whole tables,", 0
st_ts2:   .byte "or text inside one cell.", 0
st_tim:   .byte "No pictures in a table.", 0
st_del:   .byte "Delete", 0
st_bd1:   .byte "Too large to undo.", 0
st_bd2:   .byte "Delete anyway?", 0
st_style: .byte "Style", 0
st_align: .byte "Align", 0
st_alsk:  .byte "Paragraph over 64 KB: not aligned", 0
st_bs1:   .byte "Selection too big (~2500).", 0
st_quit:  .byte "Quit", 0
st_lose:  .byte "Discard unsaved changes?", 0
st_undo:  .byte "Undo", 0
st_nundo: .byte "Nothing to undo.", 0
st_redo:  .byte "Redo", 0
st_nredo: .byte "Nothing to redo.", 0
st_about: .byte "About PlumE", 0
st_pos:   .byte "Screen position", 0
st_po1:   .byte "CTRL+F1/F3/F5/F7: up/down/left/right", 0
st_po2:   .byte "If letters are broken, adjust position.", 0
st_po3:   .byte "Saved automatically.", 0
st_ab1:   .byte "PlumE 26f-U HU ", BUILD_ID, 0
st_ab2:   .byte "C64 Ultimate + REU", 0
st_ab3:   .byte "(c) Norbert Makk - NST Software 2026", 0
st_edit:  .byte "Edit", 0
st_full:  .byte "Document full.", 0
st_copy:  .byte "Copy", 0
st_cfull: .byte "Too long to copy.", 0
st_far:   .byte "Too far from the window.", 0
st_find:  .byte "Find", 0
st_file:  .byte "File", 0
st_nocls: .byte "Files and printing need", 0
st_nocl2: .byte "the cartridge.", 0
st_new:   .byte "New", 0
st_nfound: .byte "Text not found.", 0
st_repd:  .byte " replaced", 0
st_cnt:   .res 16
; "n replaced" (fr_n2) in a message
dlg_count:
        pha
        mvw r0, fr_n2
        ldx #0
@d:     lda #0
        sta v_u
        ldy #16
@l:     asl r0
        rol r0+1
        rol v_u
        lda v_u
        cmp #10
        bcc @n
        sbc #10
        sta v_u
        inc r0
@n:     dey
        bne @l
        lda v_u
        ora #'0'
        pha
        inx
        lda r0
        ora r0+1
        bne @d
        ldy #0
@r:     pla
        sta st_cnt,y
        iny
        dex
        bne @r
        ldx #0
@c:     lda st_repd,x
        sta st_cnt,y
        beq @s
        iny
        inx
        bne @c
@s:     pla
        jmp dlg_show
dg_c0:  .byte 0
dg_c1:  .byte 0
dg_c:   .byte 0
dg_cmd: .byte 0
dg_b:   .byte 0
dg_fc:  .byte 0
dg_btn: .byte 0
        .segment "CODE"

; ---------------- 26f-U : after a font change : every table row laid out in the window rewrapped (the old font's
; breaks : the cells too wide or too narrow) ; fix47 : tb_auto with every row (was its own loop, tb_rewall)
        .segment "OV_DLG"
tb_rewall:
        lda #1
        sta ta_all
        jsr tb_auto
        lsr ta_all
        jmp cursor_moved

; ---------------- 26f-U (fix47) : idle (ix_tick, after a change of the window) : a table row in the window whose text is
; wider than its cell (an RTF's rows come one line each ; another font) rewrapped, one a call. The view and the cursor
; kept ; the document unchanged for the title and the LEDs (dirty kept) ; its journal records join the edit before them
; (one undo takes both back, the row is rewrapped again). A row not whole in the window : left (when it comes in).
; C = 1 : none left that can be done
tb_auto:
        lda anchor                      ; (a selection : later)
        and anchor+1
        cmp #$FF
        beq :+
        clc
        rts
:       jsr cur_hide
        ldx #0
        stx ta_chg
        stx cl_hi
@l:     cpx nlines
        bcc :+
        jsr ta_draw                     ; (fix54 : all the rows of the window in one pass, one drawing at the end)
        sec
        rts
:       stx ta_l
        jsr tb_isc
        bne @nx
        jsr ta_over
        bcs @row
@nx:    ldx ta_l
        inx
        bne @l
@row:   ldx ta_l                        ; the row : ta_r0 .. ta_r1, whole in the window
@up:    dex
        cpx #$FF
        beq @nx
        jsr tb_isc
        beq @up
        inx
        stx ta_r0
        ldx ta_l
@dn:    inx
        jsr tb_isc
        beq @dn
        dex
        stx ta_r1
        stx ta_l                        ; (the scan goes on after it)
        inx
        cpx nlines
        bcs @nx
        mvw ta_c, cursor                ; the cursor in it : tbl_fix maps it ; else one in it for a while
        mvw r0, cursor
        jsr line_of
        lda #0
        sta ta_t
        cpx ta_r0
        bcc @tmp
        cpx ta_r1
        beq @go
        bcc @go
@tmp:   inc ta_t
        ldx ta_r0
        lda LSL,x
        clc
        adc #1
        sta cursor
        lda LSH,x
        adc #0
        sta cursor+1
@go:    ldx ta_r0
        lda LSL,x
        sta ta_rs
        lda LSH,x
        sta ta_rs+1
        mvw ta_dl, doclen
        mvw ta_vt, vt
        lda dirty
        sta ta_d
        lda led_go
        sta ta_lg
        lda #0
        sta tb_ins
        lda #1
        sta jr_blk
        ocall OV_FIX, tbl_fix
        lda ta_t
        beq @c1
        lda ta_rs                       ; the row before the cursor : the cursor moved by its change
        cmp ta_c
        lda ta_rs+1
        sbc ta_c+1
        bcs @c0
        lda ta_c
        clc
        adc doclen
        sta ta_c
        lda ta_c+1
        adc doclen+1
        sta ta_c+1
        lda ta_c
        sec
        sbc ta_dl
        sta ta_c
        lda ta_c+1
        sbc ta_dl+1
        sta ta_c+1
@c0:    mvw cursor, ta_c
        jsr cursor_moved
@c1:    mvw vt, ta_vt                   ; (the view stays : cursor_moved's follow undone)
        lda ta_d
        bne :+
        sta dirty
        lda ta_lg
        sta led_go
        uidirty UI_TITLE
:       lda doclen                      ; nothing changed (left as it is, or as it was) : the next row
        cmp ta_dl
        bne @ch
        lda doclen+1
        cmp ta_dl+1
        bne @ch
        lda ta_r0                       ; (fix55 : the last row left : cl_hi, for files.s tb_doc's next window)
        sta cl_hi
        jmp @nx
@ch:    lda ta_all                      ; (all : the next row)
        beq :+
        jmp @nx
:       inc ta_chg
        lda ta_r0                       ; a row whose top is above the view : the view down by its new lines
        jsr mul10
        lda v_t
        cmp vp
        lda v_t+1
        sbc vp+1
        bcs @in
        ldx ta_r0
@n2:    inx
        jsr tb_isc
        beq @n2
        txa
        sec
        sbc ta_r1
        sec
        sbc #1
        bmi @in
        beq @in
        jsr mul10
        ldx #0
        jsr @add
        ldx #vt-vp
        jsr @add
@in:    ldx ta_r0                       ; on after the row (it fits now) ; (fix52 : the ring's first row from the new vp
        stx ta_l                        ; in ta_draw : the picture was shifted by the new lines, the top one never drawn)
        lda kq_h                        ; a key waiting : the picture now, the rest at the next idle
        cmp kq_t
        bne :+
        jmp @nx
:       jsr ta_draw
        clc
        rts
@add:   lda vp,x
        clc
        adc v_t
        sta vp,x
        lda vp+1,x
        adc v_t+1
        sta vp+1,x
        rts
; rows changed : the ring's first row from vp (fix52 : the view moved down by rows above it), the whole view drawn
ta_draw:
        lda ta_chg
        beq :+
        jsr r0_ptr
        jmp draw_view
:       rts
; line ta_l (a content line) : C = 1 : a piece wider than its cell (its first character and the spaces aside, as tbl_fix
; breaks)
ta_over:
        lda ta_all                      ; (all : every row)
        beq :+
        sec
        rts
:       jsr tbl_geom
        ldx ta_l
        lda LSTY,x
        sta ta_st
        lda LSL,x
        sta r0
        lda LSH,x
        sta r0+1
        lda #$FF
        sta ta_ci
@cel:   inc ta_ci
        ldx ta_ci
        cpx tc_n
        bcs @no
        lda #0
        sta ta_w
        sta ta_w+1
        sta ta_f
        sta ta_in+1
        lda tc_wd,x                     ; inner width = 4 w - 6
        asl a
        rol ta_in+1
        asl a
        rol ta_in+1
        sec
        sbc #6
        sta ta_in
        bcs @nx
        dec ta_in+1
@nx:    incw r0
        jsr tget
        cmp #13
        beq @no
        cmp #TB_CELL
        beq @cel
        jsr mk_dec
        bcc :+
        sta ta_st
        bcs @nx
:       cmp #32
        bcc @nx
        sta ta_ch
        ldx ta_st
        jsr cwidth
        clc
        adc ta_w
        sta ta_w
        bcc :+
        inc ta_w+1
:       lda ta_ch
        cmp #' '
        beq @nx
        lda ta_f
        ldx #1
        stx ta_f
        tax
        beq @nx
        lda ta_in
        cmp ta_w
        lda ta_in+1
        sbc ta_w+1
        bcs @nx
        sec
        rts
@no:    clc
        rts
ta_l:   .byte 0
ta_all: .byte 0
ta_chg: .byte 0
ta_r0:  .byte 0
ta_r1:  .byte 0
ta_t:   .byte 0
ta_d:   .byte 0
ta_lg:  .byte 0
ta_st:  .byte 0
ta_ci:  .byte 0
ta_f:   .byte 0
ta_ch:  .byte 0
ta_c:   .word 0
ta_rs:  .word 0
ta_dl:  .word 0
ta_vt:  .word 0
ta_w:   .word 0
ta_in:  .word 0

; 26f-U : font_togg (OV_STY) : A = d_small : the font loaded, the line index again (26d font_fix : other line breaks)
ft_load:
        jsr dlu::font_load
        ldx #4
        lda #0
@z:     sta ix_n,x                      ; (ix_n, ix_tot)
        dex
        bpl @z
        lda #1
        sta ix_rs
        sta ix_go
        rts

; 26f-U : Autosave (Prefs, on by default) : called at the 40th idle frame (ix_tick), again every 256 frames while it stays
; idle (nothing changed : keys, cursor, view, text ; not the frame count, the loop may take more frames on the
; machine). The 7th call in a row (about 30 s) : unsaved changes, a named
; document, the classic there : F1 (Quick save) into the key queue, as typed. Not again until something happens.
        .segment "OV_DLG"
au_tick:
        ldy #0                          ; (anything changed since the last call : the count from the start)
.macro au_chk v, s
        lda v
        cmp s
        beq :+
        iny
        sta s
:
.endmacro
        au_chk kq_t, au_s
        au_chk cursor, au_s+1
        au_chk cursor+1, au_s+2
        au_chk vp, au_s+3
        au_chk vp+1, au_s+4
        au_chk ix_gen, au_s+5
        tya
        beq :+
        lda #0
        sta au_n
:       inc au_n
        lda au_n
        cmp #7
        bne @x
        lda au_off                      ; (off : no)
        bne @x
        lda has_cls                     ; (no classic : no)
        beq @x
        lda dirty
        beq @x
        ldx #8                          ; "untitled" : no
:       lda DOCNAME,x
        cmp au_unt,x
        bne @f1
        dex
        bpl :-
@x:     rts
@f1:    ldx kq_t                        ; F1 (matrix index 4), "modifier" $40 : an autosave (fix71 : the classic shows
        lda #4                          ; "Autosave..." only)
        sta KEYQ,x
        lda #$40
        sta KEYQ+KQN,x
        inx
        txa
        and #KQN-1
        cmp kq_h
        beq @x
        sta kq_t
        rts
au_s:   .res 6
au_n:   .byte 0
au_unt: .byte "untitled", 0
; Prefs items 10 (Overwrite : as SHIFT+DEL) and 11 (Autosave : on / off)
pr_more:
        cmp #11
        bne @ow
        lda au_off
        eor #1
        sta au_off
        rts
@ow:    lda #$FB
        sta key
        lda #0
        sta key_m
        ocall OV_ED, handle_pet
        rts
