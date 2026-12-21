; PlumE 26f-U : a read Markdown file (the text in the REU, 0 .. md_len) -> styles, in place (never longer than what it read) :
; a run of * toggles italic (1), bold (2), both (3) - between two spaces it stays ; # at a line's start and a space : a bold line ;
; \ : the next character as it is. Called from load_rtf_c (OVERLAY8) ; its variables live in the overlay too.
        .export _md_fix, _md_len, _md_fm
        .import _reu_c64, _reu_addr, _reu_len, _reu_fetch, _reu_stash, _mark_of
        .segment "OVERLAY8"
IB      = $0540                         ; outbuf : 128 bytes in
OB      = $0540+128                     ; the bytes out (a chunk's + what was pending : < 256)
CR      = 13
BOLD    = 1
ITALIC  = 2
_md_len: .res 4                         ; in : the text's length ; out : the new one
_md_fm: .res 1                          ; out : a marker was written
md_r:   .res 3
md_w:   .res 3
md_c:   .res 1
md_i:   .res 1
md_j:   .res 1
md_k:   .res 1
md_st:  .res 1
md_ns:  .res 1
md_bl:  .res 1
md_sp:  .res 1
md_es:  .res 1
md_hd:  .res 1
md_nh:  .res 1
md_n:   .res 1

_md_fix:
        ldx #md_n-_md_fm
        lda #0
@z:     sta _md_fm,x
        dex
        bpl @z
        lda #1
        sta md_bl
        sta md_sp
@chunk: lda _md_len                     ; k = min(128, len - r)
        sec
        sbc md_r
        sta md_k
        lda _md_len+1
        sbc md_r+1
        tax
        lda _md_len+2
        sbc md_r+2
        bne @k128
        txa
        bne @k128
        lda md_k
        bne :+
        jmp @end
:       cmp #128
        bcc @kk
@k128:  lda #128
@kk:    sta md_k
        sta md_n
        ldx #md_r-md_r                  ; IB <- REU r (r is a multiple of 128 : never across a bank)
        lda #<IB
        ldy #>IB
        jsr xfer
        jsr _reu_fetch
        lda md_r
        clc
        adc md_k
        sta md_r
        bcc :+
        inc md_r+1
        bne :+
        inc md_r+2
:       lda #0
        sta md_i
        sta md_j
@ch:    ldx md_i
        lda IB,x
        sta md_c
        lda md_es
        beq @1
        lda #0
        sta md_es
        jmp @put
@1:     lda md_c
        cmp #$2A
        bne @2
        lda md_ns
        cmp #16
        bcs @nj
        inc md_ns
@nj:    jmp @nx
@2:     lda md_ns
        beq @3
        lda md_c
        cmp #$20
        bne @tg
        lda md_sp
        beq @tg
@lit:   lda #$2A
        jsr out
        dec md_ns
        bne @lit
        beq @3
@tg:    jsr tog
@3:     lda md_c
        cmp #$5C                        ; (\ : the number, ca65 maps the character)
        bne @4
        lda #1
        sta md_es
        bne @nj
@4:     cmp #$23
        bne @5
        lda md_bl
        beq @5
        lda md_nh
        cmp #16
        bcs @nx
        inc md_nh
        bcc @nx
@5:     lda md_nh
        beq @6
        lda md_c
        cmp #$20
        bne @h1
        lda #0
        sta md_nh
        sta md_bl
        lda #1
        sta md_hd
        lda md_st
        ora #BOLD
        sta md_st
        jsr mk
        jmp @nx
@h1:    jsr hs
@6:     lda md_c
        cmp #CR
        bne @put
        jsr out
        lda #1
        sta md_bl
        sta md_sp
        lda md_hd
        beq @nx
        lda #0
        sta md_hd
        lda md_st
        and #$FF-BOLD
        sta md_st
        jsr mk
        jmp @nx
@put:   lda md_c
        jsr out
        ldx #0
        stx md_bl
        lda md_c
        cmp #$20
        bne :+
        inx
:       stx md_sp
@nx:    inc md_i
        lda md_i
        cmp md_k
        bcs :+
        jmp @ch
:       jsr wr
        jmp @chunk
@end:   lda #0                          ; the end : what is pending
        sta md_j
        jsr hs
        lda md_ns
        beq :+
        jsr tog
:       jsr wr
        ldx #2
@l:     lda md_w,x
        sta _md_len,x
        dex
        bpl @l
        rts

tog:    lda md_ns                       ; the stars : 1 italic, 2 bold, 3 both
        lsr
        lda #0
        bcc :+
        lda #ITALIC
:       ldx md_ns
        cpx #2
        bcc :+
        ora #BOLD
:       eor md_st
        sta md_st
        lda #0
        sta md_ns
mk:     lda #1
        sta _md_fm
        lda md_st
        jsr _mark_of
out:    ldx md_j
        sta OB,x
        inc md_j
        rts
hs:     lda md_nh                       ; # that did not start a heading : as they were
        beq @x
        lda #$23
        jsr out
        dec md_nh
        jmp hs
@x:     rts

; OB (md_j bytes) -> REU w ; w += j (in two parts across a 64 KB bank)
wr:     lda md_j
        beq @x
        sta md_n
        lda md_w+1
        cmp #$FF
        bne @one
        lda md_w
        beq @one
        eor #$FF                        ; room in the bank = 256 - w_lo
        clc
        adc #1
        cmp md_j
        bcs @one
        sta md_n
        jsr @one
        lda md_j
        sec
        sbc md_n
        sta md_n
        lda #<OB
        clc
        adc md_k                        ; (md_k : the first part's length here)
        ldy #>OB
        bcc :+
        iny
:       jmp @put
@one:   lda md_n
        sta md_k
        lda #<OB
        ldy #>OB
@put:   ldx #md_w-md_r
        jsr xfer
        jsr _reu_stash
        lda md_w
        clc
        adc md_n
        sta md_w
        bcc @x
        inc md_w+1
        bne @x
        inc md_w+2
@x:     rts
; C64 address A/Y, REU address md_r + X (3 bytes), length md_n
xfer:   sta _reu_c64
        sty _reu_c64+1
        lda md_r,x
        sta _reu_addr
        lda md_r+1,x
        sta _reu_addr+1
        lda md_r+2,x
        sta _reu_addr+2
        lda md_n
        sta _reu_len
        lda #0
        sta _reu_len+1
        rts
