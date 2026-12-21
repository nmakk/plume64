; 26f-U : the Ultimate's command interface (DOS target 1) : open, send, wait, close. In OV_SPL (spell.s) and, in the scope fu,
; in OV_FILE (the Prefs written by the Upic itself). The includer gives sp_cb (the command buffer).
sp_close:
        lda #3
        sta sp_cb+1
        lda #2
        sta sp_cl
        jmp sp_send
; C = 1 : no Ultimate
sp_ult: io_on
        ldx UCI_CMD
        io_off
        cpx #$C9
        clc
        beq :+
        sec
:       rts

; the command sp_cb (sp_cl bytes) -> the first bytes of the answer : sp_rx, of the status : sp_rs ; C = 1 : an error
sp_send:
        io_on
        lda UCI_ST                      ; something left half read : dropped
        and #$B1
        beq :+
        lda #4
        sta UCI_ST
:       lda #$31
        ldx #0
        jsr sp_wait
        bcc :+
        jmp @e
:
        ldx #0
@c:     lda sp_cb,x
        sta UCI_CMD
        inx
        cpx sp_cl
        bne @c
        lda #1
        sta UCI_ST
        lda #0
        sta sp_dn
        sta sp_sn
@pk:    lda #$30                        ; a packet : wait while busy
        ldx #$10
        jsr sp_wait
        bcs @e
        sta sp_st
@d:     lda UCI_ST
        bpl @s
        lda UCI_ST+2
        ldx sp_dn
        cpx #8
        bcs @d
        sta sp_rx,x
        inc sp_dn
        bne @d
@s:     bit UCI_ST
        bvc @a
        lda UCI_ST+3
        ldx sp_sn
        cpx #2
        bcs @s
        sta sp_rs,x
        inc sp_sn
        bne @s
@a:     lda #2
        sta UCI_ST
        lda sp_st
        cmp #$30
        beq @pk
        lda #$31
        ldx #0
        jsr sp_wait
        bcs @e
        io_off
        lda sp_sn                       ; "00,OK", or nothing
        beq @ok
        lda sp_rs
        cmp #'0'
        bne @e2
        lda sp_rs+1
        cmp #'0'
        bne @e2
@ok:    clc
        rts
@e:     io_off
@e2:    sec
        rts
; waits : X = 0 : until the status bits A are 0 ; X = $10 : while they are $10 ; A = the bits, C = 1 : too long
sp_wait:
        sta sp_wm+1
        stx sp_wx+1
        lda #0
        sta sp_to
        sta sp_to+1
        lda #$C0
        sta sp_to+2
sp_wl:     lda UCI_ST
sp_wm:  and #$31
sp_wx:  ldx #0
        bne sp_wb
        tax
        beq sp_wok
        bne sp_wn
sp_wb:     cmp #$10
        bne sp_wok
sp_wn:     inc sp_to
        bne sp_wl
        inc sp_to+1
        bne sp_wl
        dec sp_to+2
        bne sp_wl
        sec
        rts
sp_wok:    clc
        rts
sp_to:  .res 3
sp_st:  .byte 0
sp_dn:  .byte 0
sp_sn:  .byte 0
sp_cl:  .byte 0
sp_rx:  .res 8
sp_rs:  .res 2
