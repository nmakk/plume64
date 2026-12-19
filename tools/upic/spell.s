; ======================================================================================
; Spelling (docs : tools/spell/splib.py is the reference) : is a token (letters and hyphens) in the word list ?
; The list : 17 x 64 KB in the unused part of the image store (its banks + $0E..$1E), a Bloom filter ; the 6 bits of a word
; are in one 256-byte page. A probe is a DMA of one byte (done at once : too short to disturb the picture).
; ======================================================================================
        .segment "OV_SPL"
SP_BANK0 = $0E
SP_HYP  = $24
K_WORD  = 0                     ; sp_seed offsets
K_NAME  = 5
K_STEM  = 10
K_SUFF  = 15
SP_MAX  = 64                    ; (a longer token is taken as right)

; sp_w (sp_n bytes : sp_let codes, bit 7 a capital), sp_1st (<> 0 : starts a sentence) -> C = 1 : wrong
ow_add: inc ow_set                      ; (spellown.s : what is not right yet goes into the list ; ow_new <> 0 : there was some)
sp_tok: lda #0
        sta ow_new
        sta sp_p0
        sta sp_aft
@part:  ldx sp_p0                       ; the part sp_p0 .. sp_p1
        lda #$80
        sta sp_caps
@f:     cpx sp_n
        bcs @e
        lda sp_w,x
        cmp #SP_HYP
        beq @e
        and sp_caps                     ; (all capitals : an abbreviation)
        sta sp_caps
        inx
        bne @f
@e:     stx sp_p1
        txa
        sec
        sbc sp_p0
        cmp #2
        bcc @ok
        lda sp_caps
        bne @ok
        jsr sp_word
        bcc @ok
        lda ow_set
        beq @nf
        inc ow_set                      ; (2 : sp_hit sets the bits)
        inc ow_new
        ldy #K_WORD
        jsr sp_look
        dec ow_set
        bne @ok
@nf:    lda sp_1st                      ; not found : a capital inside a sentence is a name
        bne @bad
        lda sp_w
        bmi @good
@bad:   sec
        rts
@ok:    ldx sp_p1
        cpx sp_n
        bcs @good
        inx
        stx sp_p0
        lda #1
        sta sp_aft
        bne @part
@good:  lda #0
        sta ow_set
        clc
        rts

; the part sp_p0 .. sp_p1 (2 letters or more) -> C = 0 : found
sp_word:
        ldy #K_WORD
        jsr sp_look
        bcc @x
        ldy #K_NAME
        jsr sp_look
        bcs @nc
        ldx sp_p0                       ; a name : right with a capital, wrong without (not taken as a compound)
        lda sp_w,x
        bpl @no
        clc
        rts
@nc:    lda sp_aft
        beq @cmp
        ldy #K_SUFF
        jsr sp_look
        bcc @x
@cmp:   ldy #K_STEM                     ; a compound : a stem of 3 letters or more + a word of 4 or more
        jsr sp_start
        ldx sp_p0
@c:     stx sp_i
        lda sp_p1
        sec
        sbc sp_i
        cmp #4
        bcc @no
        txa
        sec
        sbc sp_p0
        cmp #3
        bcc @st
        jsr sp_hit
        bcs @st
        ldx #4                          ; the stem is there : the rest as a word, the stem's state kept
@sv:    lda sp_h,x
        sta sp_s,x
        dex
        bpl @sv
        ldy #K_WORD
        jsr sp_start
        ldx sp_i
        jsr sp_rest
        bcc @x
        ldx #4
@rs:    lda sp_s,x
        sta sp_h,x
        dex
        bpl @rs
@st:    ldx sp_i
        jsr sp_step
        inx
        bne @c
@no:    sec
@x:     rts

; the part with the key Y -> C = 0 : found
sp_look:
        jsr sp_start
        ldx sp_p0
sp_rest:                                ; (from the letter X on)
        jsr sp_step
        inx
        cpx sp_p1
        bcc sp_rest
        jmp sp_hit
sp_start:
        ldx #0
@l:     lda sp_seed,y
        sta sp_h,x
        iny
        inx
        cpx #5
        bcc @l
        rts
; the letter X into the state (X kept)
sp_step:
        lda sp_w,x
        and #$3F
        sta sp_c
        .repeat 5, I
        lda sp_h+I
        eor sp_c
        tay
        lda sp_t,y
        sta sp_h+I
        .endrepeat
        rts

; the state's 6 bits -> C = 0 : all set
sp_hit: lda sp_h+1                      ; the bank : h1 * 17 / 256
        lsr a
        lsr a
        lsr a
        lsr a
        sta sp_bk
        lda sp_h+1
        asl a
        asl a
        asl a
        asl a
        clc
        adc sp_h+1
        lda sp_bk
        adc #SP_BANK0+4                 ; (C = 0 after it ; + 4 : the Upic's own banks)
        adc img_bank
        sta sp_bk
        lda sp_h+3
        ora #1
        sta sp_by
        lda sp_h+4
        sta sp_m
        lda #6
        sta sp_k
        ldy sp_h+2
        io_on
        lda #>sp_b
        sta $DF03
        lda #0
        sta $DF08
        sta $DF0A
@p:     lda #<sp_b
        sta $DF02
        sty $DF04
        lda sp_h
        sta $DF05
        lda sp_bk                       ; (again each time : a byte at a bank's end moved it on)
        sta $DF06
        lda #1
        sta $DF07
        lda #$91
        sta $DF01
        lda sp_m
        and #7
        tax
        lda sp_b
        and sp_bit,x
        beq @no
@nb:    tya
        clc
        adc sp_by
        tay
        lda sp_m
        lsr a
        bcc :+
        ora #$80
:       sta sp_m
        dec sp_k
        bne @p
        io_off
        clc
        rts
@no:    lda ow_set                      ; Add word : the bit is set
        cmp #2
        bne @nf
        lda sp_b
        ora sp_bit,x
        sta sp_b
        lda #<sp_b
        sta $DF02
        sty $DF04
        lda sp_h
        sta $DF05
        lda sp_bk
        sta $DF06
        lda #1
        sta $DF07
        lda #$90
        sta $DF01
        bne @nb
@nf:    io_off
        sec
        rts
; ---------------- Edit > Spelling : on / off, the first time with the word list read into the REU ----------------
sp_toggle:
        lda sp_on
        beq @on
        lda #0
        sta sp_on
        jsr cur_hide                    ; (the waves away)
        jmp draw_view
@on:    lda sp_ok
        bne @y
        lda img_bank
        bne @r
        lda #MSG_SPRE
        bne @m
@r:     jsr sp_busy
        jsr sp_load
        jsr sp_idle
        bcc @l
        lda #MSG_SPNF
@m:     ocall OV_DLG, dlg_show
        rts
@l:     inc sp_ok
@y:     lda ow_ok                       ; the own words, once
        bne @z
        inc ow_ok
        jsr sp_busy
        jsr ow_load
        jsr sp_idle
@z:     lda #$FF                        ; (the whole view to look at)
        sta sp_on
        rts

sp_busy:
        ocall OV_IX, led_stop           ; (a LED command half done on the UCI)
        ocall OV_FILE, cc_on            ; (the pointer a little calculator meanwhile)
        rts
sp_idle:                                ; (C kept)
        php
        ocall OV_FILE, cc_off
        plp
        rts

; the word list file, the first one found in sp_dirs -> the REU ; C = 1 : none, or not whole
sp_load:
        jsr sp_ult
        bcs @x
        ldx #sp_dirs-ow_name
@f:     lda ow_name,x
        cmp #$FF
        beq @x                          ; (C = 1)
        lda #1
        jsr sp_open
        stx sp_i
        bcs @nx
        ldx #sp_lrow-ow_lrow
        jsr sp_reu
        bcs @nx
        lda ow_len+2                    ; all of it came ?
        cmp #SP_BANKS
        bne @nx
        lda ow_len
        ora ow_len+1
        bne @nx
        clc
@x:     rts
@nx:    ldx sp_i
        bne @f

; the file ow_name + X (a folder : and plume-hu.dic) opened, mode A ; C = 1 : an error ; X past the name
sp_open:
        sta sp_cb+2
        lda #1
        sta sp_cb
        lda #2
        sta sp_cb+1
        txa
        pha
        ldy #3
@d:     lda ow_name,x
        beq @e
        sta sp_cb,y
        inx
        iny
        bne @d
@e:     inx
        pla
        beq @s
        txa
        pha
        ldx #0
@n:     lda sp_name,x
        sta sp_cb,y
        iny
        inx
        cpx #sp_nend-sp_name
        bne @n
        pla
        tax
@s:     sty sp_cl
        stx sp_i
        jsr sp_send
        ldx sp_i
        rts

; LOAD_REU with the row ow_lrow + X, then CLOSE ; ow_len : the bytes that came ; C = 1 : an error
sp_reu: ldy #0
@c:     lda ow_lrow,x
        sta sp_cb,y
        inx
        iny
        cpy #10
        bne @c
        lda img_bank                    ; (C : below)
        clc
        adc sp_cb+4
        sta sp_cb+4
        sty sp_cl
        jsr sp_send
        php
        ldx #1                          ; "$110000 BYTES ..."
@d:     lda sp_rx,x
        cmp #'0'
        bcs :+
        lda #'0'                        ; (a space)
:       cmp #'A'
        bcc :+
        sbc #7
:       and #$0F
        ldy #4
:       asl ow_len
        rol ow_len+1
        rol ow_len+2
        dey
        bne :-
        ora ow_len
        sta ow_len
        inx
        cpx #7
        bne @d
        jsr sp_close
        plp
        rts
sp_close:
        lda #3
        sta sp_cb+1
        lda #2
        sta sp_cl
        jmp sp_send
ow_lrow: .byte 1, $21, 0, OW_HI, OW_BANK+4, 0, 0, OW_MAX, 0, 0
sp_lrow: .byte 1, $21, 0, 0, SP_BANK0+4, 0, 0, 0, SP_BANKS, 0
sp_name: .byte "plume-hu.dic"
sp_nend:
ow_name: .byte "/Flash/config/plume-words.txt", 0
sp_dirs: .byte 0, "/Usb0/", 0, "/Usb1/", 0, "/Usb2/", 0, "/SD/", 0, "/Flash/", 0, $FF      ; (first : the Ultimate's working folder)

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
sp_ok:  .byte 0                         ; the word list is in the REU
sp_to:  .res 3
sp_st:  .byte 0
sp_dn:  .byte 0
sp_sn:  .byte 0
sp_cl:  .byte 0
sp_rx:  .res 8
sp_rs:  .res 2
sp_cb:  .res 136                        ; (a word's letters may be 2 bytes each)
sp_bit: .byte 1, 2, 4, 8, 16, 32, 64, 128
sp_n:   .byte 0
sp_1st: .byte 0
sp_p0:  .byte 0
sp_p1:  .byte 0
sp_aft: .byte 0
sp_caps: .byte 0
sp_i:   .byte 0
sp_c:   .byte 0
sp_bk:  .byte 0
sp_by:  .byte 0
sp_m:   .byte 0
sp_k:   .byte 0
sp_b:   .byte 0
        .assert <sp_b <> $FF, error, "sp_hit : $DF03 is set once"
sp_h:   .res 5
sp_s:   .res 5
sp_w:   .res SP_MAX
        .include "spell.inc"
        .segment "CODE"
