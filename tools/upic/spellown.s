; ======================================================================================
; Spelling : the user's own words (Edit > Add word), in a text file on the Ultimate, a word a line (UTF-8) : made by itself, may be
; edited with PlumE. Read once, when Spelling is switched on first ; its words go into the word list in the REU (as whole words).
; The REU buffer : the image store's bank + $1F from $1000 (the classic keeps two names at $0000).
; ======================================================================================
        .segment "OV_SPL"
OW_BANK = $1F
OW_HI   = $10
OW_MAX  = $E0                           ; pages read at most
ow_u2:  .byte $A1, $A9, $AD, $B3, $B6, $91, $BA, $BC, $B1       ; the accented letters' second UTF-8 bytes (the first : $C5 for
        .byte $81, $89, $8D, $93, $96, $90, $9A, $9C, $B0       ; $90 / $91 / $B0 / $B1, else $C3), then the capitals'
ow_ok:  .byte 0                         ; the file was read
ow_st:  .byte 0                         ; Add word : 1 looking for the word, 2 added, 3 was there already, 4 added, not saved
ow_set: .byte 0                         ; sp_hit sets the bits
ow_new: .byte 0
ow_len: .res 3
ow_pos: .word 0
ow_ld:  .byte 0
ow_bad: .byte 0

; ---------------- Edit > Add word : the word at the cursor ----------------
sp_add: lda sp_on
        bne @on
        jsr sp_toggle
        lda sp_on
        bne @on
        rts                             ; (no list : the message was shown)
@on:    lda #1
        sta ow_st
        mvw r0, cursor
        jsr line_of
        stx sq_L
        jsr sq_line                     ; (-> ow_tok, for each word)
        jsr cur_hide                    ; its waves away, the whole view again
        jsr draw_view
        lda #$FF
        sta sp_on
        ldx ow_st
        lda #0
        sta ow_st
        lda ow_msg-1,x
        beq @x
        ocall OV_DLG, dlg_show
@x:     rts
ow_msg: .byte MSG_SPNW, 0, MSG_SPIN, MSG_SPNS

; from sq_flush : the token sp_w, sp_n, [sq_ts, sq_e) : the one at the cursor ?
ow_tok: lda ow_st
        cmp #1
        bne @x
        lda cursor
        cmp sq_ts
        lda cursor+1
        sbc sq_ts+1
        bcc @x
        lda sq_e
        cmp cursor
        lda sq_e+1
        sbc cursor+1
        bcc @x
        jsr ow_add
        ldx #3
        lda ow_new
        beq @s
        jsr sp_busy
        jsr ow_save
        jsr sp_idle
        ldx #2
        bcc @s
        ldx #4
@s:     stx ow_st
@x:     rts

; ---------------- the file -> the list ----------------
ow_load:
        jsr sp_ult
        bcs @x
        jsr ow_read
        bcs @x
        lda #0                          ; (ow_pos, ow_ld, ow_bad : still 0, the file is read once)
        sta sp_n
@l:     lda ow_pos
        cmp ow_len
        lda ow_pos+1
        sbc ow_len+1
        bcs ow_word
        mvw r0, ow_pos
        jsr ow_get
        jsr ow_byte
        incw ow_pos
        jmp @l
@x:     rts

; a byte of the file (A)
ow_byte:
        cmp #$80
        bcs @hi
        ldx #0
        stx ow_ld
        tax
        lda sp_let,x
        beq ow_word
        cmp #SP_HYP
        bne @put
        ldx sp_n
        bne @put
        rts
@hi:    ldx ow_ld
        bne @2
        sta ow_ld
        rts
@2:     ldy #0
        sty ow_ld
        ldy #17
@s:     cmp ow_u2,y
        beq @f
        dey
        bpl @s
@no:    inc ow_bad                      ; (a letter the list does not know)
        rts
@f:     and #$DE
        cmp #$90
        beq @c5
        cpx #$C3
        bne @no
        beq @ok
@c5:    cpx #$C5
        bne @no
@ok:    tya
        cmp #9
        bcc @lo
        adc #27-9-1+$80
        bne @put
@lo:    adc #27
@put:   ldx sp_n
        cpx #SP_MAX-1
        bcs @no
        sta sp_w,x
        inc sp_n
        rts
; the word ends
ow_word:
        ldx sp_n
@t:     beq @z
        lda sp_w-1,x
        cmp #SP_HYP
        bne @w
        dex
        jmp @t
@w:     stx sp_n
        lda ow_bad
        bne @z
        jsr ow_add
@z:     lda #0
        sta sp_n
        sta ow_bad
        rts

; the byte r0 of the buffer -> A
ow_get: io_on
        lda #<sp_b
        sta $DF02
        lda #>sp_b
        sta $DF03
        lda r0
        sta $DF04
        lda r0+1
        clc
        adc #OW_HI
        sta $DF05
        lda img_bank
        adc #OW_BANK+4                  ; (C = 0)
        sta $DF06
        lda #1
        sta $DF07
        lda #0
        sta $DF08
        sta $DF0A
        lda #$91
        sta $DF01
        io_off
        lda sp_b
        rts

; the file -> the buffer, ow_len ; C = 1 : none, or not read
ow_read:
        lda #0
        sta ow_len
        sta ow_len+1
        tax
        lda #1
        jsr sp_open
        bcs ow_x
        ldx #0
        jmp sp_reu
ow_x:   rts
ow_err: sec
        rts
ow_save:
        jsr sp_ult
        bcs ow_err
        jsr ow_read
        lda #6                          ; not there : write, only as a new file
        bcs @o
        lda ow_len+1
        cmp #OW_MAX-1                   ; (full)
        bcs ow_err
        lda #2                          ; write into the one there
@o:     ldx #0
        jsr sp_open
        bcs ow_err
        lda #4                          ; WRITE_DATA
        sta sp_i
        lda ow_len
        ora ow_len+1
        beq @w
        lda #6                          ; FILE_SEEK to its end
        sta sp_cb+1
        sta sp_cl
        lda ow_len
        sta sp_cb+2
        lda ow_len+1
        sta sp_cb+3
        lda #0
        sta sp_cb+4
        sta sp_cb+5
        jsr sp_send
        bcs @c
        lda ow_len                      ; its last line has no end : one first
        sec
        sbc #1
        sta r0
        lda ow_len+1
        sbc #0
        sta r0+1
        jsr ow_get
        cmp #10
        beq @w
        cmp #13
        beq @w
        lda #10
        jsr ow_put
@w:     ldx #0
@l:     txa
        pha
        lda sp_w,x
        jsr ow_enc
        pla
        tax
        inx
        cpx sp_n
        bne @l
        lda #10
        jsr ow_put
        lda #5
        sta sp_cb+1
        lda sp_i
        sta sp_cl
        jsr sp_send
@c:     php
        jsr sp_close
        bcs @cx
        plp
        rts
@cx:    plp
        sec
        rts

; the letter A as text
ow_enc: ldy #'-'
        cmp #SP_HYP
        beq @y
        tax
        and #$3F
        cmp #27
        bcs @ac
        cpx #$80
        ora #$60
        bcc @p
        and #$DF
@p:     bne ow_put
@y:     tya
        bne ow_put
@ac:    sbc #27
        cpx #$80
        bcc :+
        adc #9-1
:       tay
        lda ow_u2,y
        and #$DE
        cmp #$90
        beq :+
        lda #$C3
        bne @ld
:       lda #$C5
@ld:    jsr ow_put
        lda ow_u2,y
ow_put: ldx sp_i
        sta sp_cb,x
        inc sp_i
        rts
        .segment "CODE"
