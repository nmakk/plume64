; ======================================================================================
; Spelling (docs : tools/spell/splib.py is the reference) : is a token (letters and hyphens) in the word list ?
; The list (Hungarian) : 17 x 64 KB in the unused part of the image store (its banks + $0E..$1E), a Bloom filter ; the 6 bits of a word
; are in one 256-byte page. A probe is a DMA of two bytes (done at once : too short to disturb the picture).
; Hungarian : the filter is the first 14 banks, the last 3 are the stems' table : a stem -> its class, the filter has the class's endings.
; ======================================================================================
        .segment "OV_SPL"
SP_BANK0 = $0E
SP_HYP  = $24
K_WORD  = $40                   ; the keys (splib.py)
K_NAME  = $41
K_STEM  = $42
K_SUFF  = $43
K_INFL  = $44                   ; + the class's high byte (0..3)
K_TAB   = $48
SP_FILT = 14                    ; the Hungarian filter's banks
SP_MAX  = 64
SP_BANKS_EN = 7                 ; (the English list : tools/spell/mkdic_en.py)                    ; (a longer token is taken as right)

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
        lda #K_WORD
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
        ldx sp_p0
        jsr sp_wi
        bcc @x
        lda #K_NAME
        jsr sp_look
        bcs @nc
        ldx sp_p0                       ; a name : right with a capital, wrong without (not taken as a compound)
        lda sp_w,x
        bpl @no
        clc
        rts
@nc:    lda sp_aft
        beq @cmp
        lda #K_SUFF
        jsr sp_look
        bcc @x
@cmp:   lda #K_STEM                     ; a compound : a stem of 2 letters (el, ki ..) or more + a word of 4 or more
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
        cmp #2
        bcc @st
        jsr sp_hit
        bcs @st
        ldx #4                          ; the stem is there : the rest as a word, the stem's state kept
@sv:    lda sp_h,x
        pha
        dex
        bpl @sv
        ldx sp_i
        jsr sp_wi
        ldx #$FB
@rs:    pla                             ; (C kept)
        sta sp_h-$FB,x
        inx
        bne @rs
        bcc @x
@st:    ldx sp_i
        jsr sp_step
        inx
        bne @c
@no:    sec
@x:     rts

; the letters X .. sp_p1 : a word, or a stem and an ending of its class (a letter or more) -> C = 0 : found
sp_wi:  stx sp_j
        lda #K_WORD
        jsr sp_start
        ldx sp_j
        jsr sp_rest
        bcc @x
        lda sp_en                       ; (the English list : words only)
        bne @x
        lda #K_TAB
        jsr sp_start
@l:     ldx sp_j
        jsr sp_step
        inx
        stx sp_j
        cpx sp_p1
        bcs @x
        jsr sp_cell
        bcs @l
        ldx #4                          ; a stem (or looks like one) : the rest as an ending, the state kept
@sv:    lda sp_h,x
        pha
        dex
        bpl @sv
        lda sp_v+1
        ora #K_INFL
        jsr sp_start
        lda sp_v
        jsr sp_stp
        ldx sp_j
        jsr sp_rest
        ldx #$FB
@rs:    pla                             ; (C kept)
        sta sp_h-$FB,x
        inx
        bne @rs
        bcs @l
@x:     rts

; the part with the key A -> C = 0 : found
sp_look:
        jsr sp_start
        ldx sp_p0
sp_rest:                                ; (from the letter X on)
        jsr sp_step
        inx
        cpx sp_p1
        bcc sp_rest
        jmp sp_hit
; the state at the key A : the seed, a step with the key
sp_start:
        ldx #4
        pha
@l:     lda sp_seed,x
        sta sp_h,x
        dex
        bpl @l
        pla
        bne sp_stp                      ; (always)
; the letter X into the state (X kept) ; sp_stp : the code A
sp_step:
        lda sp_w,x
        and #$3F
sp_stp: sta sp_c
        stx sp_x
        ldx #4
@l:     lda sp_h,x
        eor sp_c
        tay
        lda sp_t,y
        sta sp_h,x
        dex
        bpl @l
        ldx sp_x
        rts

; the state's three cells of the table (one a bank), together : sp_v ; C = 0 : a class (below 1024)
sp_cell:
        jsr sp_dmi
        sta sp_v                        ; (A = 0)
        sta sp_v+1
        lda sp_h
        eor sp_h+2
        sta sp_h+5
        lda img_bank
        clc
        adc #SP_BANK0+4+SP_FILT+2
        sta sp_bk
        ldx #4
@t:     stx sp_k
        lda sp_h+1,x
        sta sp_pg
        lda sp_h,x
        and #$FE
        tay
        jsr sp_dma
        dec sp_bk
        ldx #1
@e:     lda sp_b,x
        eor sp_v,x
        sta sp_v,x
        dex
        bpl @e
        ldx sp_k
        dex
        dex
        bpl @t
        io_off
        lda sp_v+1
        cmp #4
        rts

; the DMA registers that stay ; I/O on ; A = 0
sp_dmi: io_on
        lda #>sp_b
        sta $DF03
        lda #0
        sta $DF08
        sta $DF0A
        rts
; two bytes from the byte Y of the page sp_pg, bank sp_bk -> sp_b ; sp_dmx : X = the command
sp_dma: ldx #$91
sp_dmx: lda #<sp_b                      ; (all again each time : a transfer moves them on)
        sta $DF02
        sty $DF04
        lda sp_pg
        sta $DF05
        lda sp_bk
        sta $DF06
        lda #2
        sta $DF07
        stx $DF01
        rts

; the state's 6 bits -> C = 0 : all set
sp_hit: lda sp_h+1                      ; the bank : h1 * sp_nb / 256 (14 Hungarian, 7 English)
        sta sp_by
        lda #0
        ldx #8
        lsr sp_by
@mu:    bcc :+
        clc
        adc sp_nb
:       ror a
        ror sp_by
        dex
        bne @mu
        clc
        adc #SP_BANK0+4                 ; (+ 4 : the Upic's own banks)
        adc img_bank
        sta sp_bk
        lda sp_h+3
        ora #1
        sta sp_by
        lda sp_h+4
        sta sp_m
        lda #6
        sta sp_k
        lda sp_h
        sta sp_pg
        jsr sp_dmi
        ldy sp_h+2
@p:     jsr sp_dma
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
        clc
        bcc @of
@no:    lda ow_set                      ; Add word : the bit is set
        cmp #2
        bne @nf
        lda sp_b
        ora sp_bit,x
        sta sp_b
        ldx #$90
        jsr sp_dmx
        bne @nb
@nf:    sec
@of:    io_off
        rts
; ---------------- the language sp_en (0 Hungarian, 1 English) : the list's size, its file, the own words' file (files.s : spl_on) ----------------
sp_lng: ldx sp_en
        lda sp_nbt,x                    ; (the file's banks, the filter's)
        sta sp_lrow+8
        lda sp_nbf,x
        sta sp_nb
        lda sp_c1,x
        sta sp_name+6
        lda sp_c2,x
        sta sp_name+7
        txa
        asl a
        asl a
        asl a
        tax
        ldy #0
@c:     lda ow_sx,x
        sta ow_name+OW_SFX,y
        inx
        iny
        cpy #8
        bne @c
        rts
sp_nbt: .byte SP_BANKS, SP_BANKS_EN
sp_nbf: .byte SP_FILT, SP_BANKS_EN
sp_c1:  .byte "he"
sp_c2:  .byte "un"
ow_sx:  .byte ".txt", 0, 0, 0, 0, "-en.txt", 0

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
        cmp sp_lrow+8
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
ow_lrow: .byte 1, $21, 0, OW_HI, OW_BANK+4, 0, 0, OW_MAX, 0, 0
sp_lrow: .byte 1, $21, 0, 0, SP_BANK0+4, 0, 0, 0, SP_BANKS, 0
sp_name: .byte "plume-hu.dic"
sp_nend:
ow_name: .byte "/Flash/config/plume-words.txt", 0, 0, 0, 0       ; (sp_lng : English "-en.txt" from OW_SFX on)
OW_SFX  = 25
sp_dirs: .byte 0, "/Usb0/", 0, "/Usb1/", 0, "/Usb2/", 0, "/SD/", 0, "/Flash/", 0, $FF      ; (first : the Ultimate's working folder)

        .include "uci.inc"
sp_nb:  .byte SP_FILT                   ; the filter's 64 KB banks (sp_lng)
sp_cb   = NEWBUF                        ; (136 bytes : a word's letters may be 2 bytes each) 26f-U : the relayout's buffer,
        .assert 136 <= 192, error, "sp_cb in NEWBUF"   ; free while a command goes to the Ultimate (not part of the overlay)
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
sp_b:   .byte 0, 0
        .assert <sp_b <> $FF, error, "sp_dma : sp_b in one page"
sp_v:   .res 2
sp_pg:  .byte 0
sp_x:   .byte 0
sp_j:   .byte 0
sp_h:   .res 6                          ; (5, and sp_cell's)
sp_w:   .res SP_MAX
        .include "spell.inc"
        .segment "CODE"
