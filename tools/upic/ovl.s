; ======================================================================================
; Overlays : code modules kept in the REU (bank 0, $8000 + n * $1000), run at $C000.
; Resident stubs load the module (REU DMA, ~1 ms for 4 KB, only in the free time) and jump in.
; ======================================================================================
OV_ED   = 0                     ; editing : layout, keys, cursor movement, selection, replace
OV_UI   = 1                     ; chrome : menu bar, title, tool buttons, status fields
OV_DOC  = 2                     ; document : REU window slides, undo
OV_MS   = 3                     ; mouse
OV_STY  = 4                     ; styles, alignment, fonts, themes
OV_MENU = 5                     ; menus
OV_DOC2 = 6                     ; undo, redo, clipboard
OV_DLG  = 7                     ; dialogs
OV_FIND = 8                     ; find / replace
OV_FILE = 9                     ; files, printing (the classic)
OV_UNDO = 10                    ; undo / redo
OV_IX   = 11                    ; the line index
OV_IMG  = 12                    ; 26f-U : (the images' slot, empty now) the tables
OV_TBL  = 12
OV_TB2  = 13                    ; 26f-U tables : the dialog, the row and column operations
OV_FIX  = 14                    ; 26f-U tables : the row rewrap (tbl_fix)
OV_CALC = 15                    ; 26f-U tables : Recalculate (calc.s)
OV_SPL  = 16                    ; spelling (spell.s)
NOVL    = 17

; A = overlay number : make it resident in the window (r0..r2, t0 kept)
ovl_use:
        cmp ovl_cur
        bne @ld
        rts
@ld:    pha
        ldx #5
@s:     lda r0,x
        pha
        dex
        bpl @s
        lda t0
        pha
        ldx ovl_cur                     ; the current overlay back to the REU first : its variables persist
        bmi @nst
        jsr ovl_regs
        lda #$90
        jsr dma
@nst:   tsx                             ; the new one (pushed below the saved registers)
        lda $0108,x
        sta ovl_cur
        tax
        jsr ovl_regs
        lda #$91
        jsr dma
        pla
        sta t0
        ldx #0
@r:     pla
        sta r0,x
        inx
        cpx #6
        bne @r
        pla
        rts
; DMA registers for overlay X
ovl_regs:
        lda #<OVL
        sta r0
        lda #>OVL
        sta r0+1
        lda #0
        sta r1
        lda ovl_bank,x
        sta t0
        lda ovl_reu,x
        sta r1+1
        lda ovl_szl,x
        sta r2
        lda ovl_szh,x
        sta r2+1
        rts
sp_on:  .byte 0                         ; spelling on
ovl_reu: .byte REU_OVL, REU_OVL+$10, REU_OVL+$20, REU_OVL+$30, REU_OVL+$40, REU_OVL+$50, REU_OVL+$60, REU_OVL+$70, $80, $90, $A0, $B0, $C0, $D0, $E0, $F0, $50
ovl_bank: .byte 0, 0, 0, 0, 0, 0, 0, 0, 3, 3, 3, 3, 3, 3, 3, 3, 3
ovl_szh: .byte >__OV_ED_SIZE__, >__OV_UI_SIZE__, >__OV_DOC_SIZE__, >__OV_MS_SIZE__, >__OV_STY_SIZE__, >__OV_MENU_SIZE__, >__OV_DOC2_SIZE__, >__OV_DLG_SIZE__, >__OV_FIND_SIZE__, >__OV_FILE_SIZE__, >__OV_UNDO_SIZE__, >__OV_IX_SIZE__, >__OV_IMG_SIZE__, >__OV_TB2_SIZE__, >__OV_FIX_SIZE__, >__OV_CALC_SIZE__, >__OV_SPL_SIZE__
        .segment "CODEH"
ovl_szl: .byte <__OV_ED_SIZE__, <__OV_UI_SIZE__, <__OV_DOC_SIZE__, <__OV_MS_SIZE__, <__OV_STY_SIZE__, <__OV_MENU_SIZE__, <__OV_DOC2_SIZE__, <__OV_DLG_SIZE__, <__OV_FIND_SIZE__, <__OV_FILE_SIZE__, <__OV_UNDO_SIZE__, <__OV_IX_SIZE__, <__OV_IMG_SIZE__, <__OV_TB2_SIZE__, <__OV_FIX_SIZE__, <__OV_CALC_SIZE__, <__OV_SPL_SIZE__
        .segment "CODE"

; overlay A from the main loop (the cursor hidden) : the view glides on while it is copied
ovl_gl: ldx gl_off
        beq @g
        dec gl_off
        bpl @u                          ; (always)
@g:     pha
        jsr ss_go                       ; (the work before it ran into this frame)
        pla
        inc gl_on
@u:     jsr ovl_use
gl_e:   lsr gl_on
        jmp cur_hide
; a step at the start of a new frame : all of its free time for the work after it
gl_step:
        lda gl_off
        bne gl_x
        inc gl_on
        jsr gl_wait
        jmp gl_e
; dma's wait for the next frame ; C = 1 : a step of the glide was done, the piece worked out again
gl_wait:
        jsr wait_frame
        lda gl_on
        cmp #1
        bne gl_x
        ldx #5
@s:     lda r0,x
        pha
        dex
        bpl @s
        lda t0
        pha
        lda dm_cmd
        pha
        lda #$81
        sta gl_on
        tsx
        stx gl_sp
        mvw gl_vp, vp
        jsr cur_hide
        jsr ss_go
        mvw gl_vp, vp
        jsr cur_show
gl_ab:  ldx gl_sp                       ; (from ovl_call too : a picture, a table : the step not done)
        txs
        lda vp
        cmp gl_vp
        beq @k
        mvw vp, gl_vp
        lda #100                        ; (not tried again for a while)
        sta gl_off
@k:     lda #1
        sta gl_on
gl_rs:  pla                             ; (font_load ends here too)
        sta dm_cmd
        pla
        sta t0
        ldx #$FA                        ; (r0..r2 : the index wraps in the zero page)
@r:     pla
        sta r0+6,x
        inx
        bne @r
        sec
gl_x:   rts
; call target X/Y in overlay oc_n with A passed through ; the current overlay comes back afterwards (A, X, Y, P kept)
ovl_call:
        stx oc_a
        sty oc_a+1
oc_go:  bit gl_on                       ; (in a glide step : no overlay can come in now)
        bmi gl_ab
        sta oc_ra
        ldx ov_sp
        lda ovl_cur
        sta ov_stk,x
        inc ov_sp
        lda oc_n
        jsr ovl_use
        lda oc_ra
        jsr @go
        php
        sta oc_ra
        stx oc_rx
        sty oc_ry
        dec ov_sp
        ldx ov_sp
        lda ov_stk,x
        bmi @n
        jsr ovl_use
@n:     ldy oc_ry
        ldx oc_rx
        lda oc_ra
        plp
        rts
@go:    jmp (oc_a)
; (fix73) ocall's call : jsr ocx / .word target / .byte overlay ; A kept, X Y not (as before)
ocx:    sta oc_ra
        pla
        sta @r+1
        tax
        pla
        sta @r+2
        tay
        txa
        clc
        adc #3
        bcc :+
        iny
:       tax
        tya
        pha
        txa
        pha                             ; (back after the 3 bytes)
        ldx #3
@r:     lda $FFFF,x                     ; (the return address - 1 : the bytes from +1)
        sta oc_a-1,x                    ; oc_a (2), oc_n
        dex
        bne @r
        lda oc_ra
        jmp oc_go
.macro ocall n, target                  ; A = the argument (fix73 : the target and the overlay after the jsr : 6 bytes, not 12)
        jsr ocx
        .word target
        .byte n
.endmacro
.macro ostub name, n, target
name:   lda #n
        jsr ovl_use
        jmp target
.endmacro
        .segment "CODEV"
lp_vp:  .byte 0
e_handle_key:
        jsr gl_ed
        jmp handle_key
        .segment "CODE"
; C = 1 : no step in this frame yet, and time for it
gl_rdy: lda zr_frm
        cmp gl_fr
        clc
        beq gl_x
        jsr lines_left
        cmp #GL_LN
        rts
        .segment "CODEF"
; one scroll step a frame
ss_go:  jsr gl_rdy
        bcc @x
        lda zr_frm
        sta gl_fr
        jmp scroll_step
@x:     rts
        .segment "CODE"
        .segment "CODEL"
gl_vp:  .word 0
        .segment "CODE"
m_click:
        jsr cur_show                    ; (the cursor stays in the picture while the overlay comes)
        lda #OV_MS
        jsr ovl_gl
        jmp ms_click
        ostub e_wheel, OV_ED, wheel_view
        ostub e_restore, OV_ED, restore_key

; UI refresh requests (bits) : the chrome overlay draws them when the keys are done
UI_STAT = 1
UI_TITLE = 2
UI_TOOLS = 4
UI_THUMB = 8
.macro ss_toggle                         ; Soft scroll on <-> off : the jump from 17 rows, the near step all at once (view2.s scroll_step)
        lda ss_rr
        eor #RR^17
        sta ss_rr
        lda ss_mn
        eor #$A9^$A5
        sta ss_mn
        lda ss_mn+1
        eor #SS_MIN^ss_d
        sta ss_mn+1
.endmacro
.macro uidirty m
        lda ui_dirty
        ora #m
        sta ui_dirty
.endmacro
