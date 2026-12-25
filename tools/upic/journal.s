; ======================================================================================
; Journal (26d) : quick save (.bck) and undo. Record : position (3), deleted bytes (2 : 14 bits + flags
; $80 block, $40 continuation), inserted bytes (2), then the inserted bytes. The deleted bytes go to R.
; The L stack keeps the start of every record. Consecutive typing extends the last record.
; ======================================================================================
        .segment "CODE"
; before a change : the deleted bytes [rp_a, rp_b) to R (undo)
jr_rem: lda jr_off
        bne @x
        lda rp_b
        sec
        sbc rp_a
        sta r2
        lda rp_b+1
        sbc rp_a+1
        sta r2+1
        ora r2
        beq @x
        ld24 rl                         ; rl + n <= u_cap
        lda r2
        ldy r2+1
        jsr add24w
        cp24 u_cap
        beq @ok
        bcs @x
@ok:    ld24 r_base
        ad24 rl
        lda rp_a
        clc
        adc #<TEXT
        sta r0
        lda rp_a+1
        adc #>TEXT
        sta r0+1
        lda #$90
        jmp reu_move
@x:     rts

        .segment "OV_UNDO"               ; (26f-U : out of CODEF, the room for the tables ; called with ocall)
; (jr_hdr, jr_clear : out of CODE too ; the other overlays call them with ocall)
jr_hdr: lda jr_lp
        sta jh
        lda jr_lp+1
        sta jh+1
        lda jr_lp+2
        sta jh+2
        lda jr_ld
        sta jh+3
        lda jr_ld+1
        and #$3F
        ora jr_lf
        sta jh+4
        lda jr_li
        sta jh+5
        lda jr_li+1
        sta jh+6
        ldw r0, jh
        ldw r2, 7
        ld24 jr_base
        ad24 jr_last
        lda #$90
        jmp reu_move
jh:     .res 7

jr_clear:
        lda #0
        sta jr_n
        sta jr_n+1
        sta redo_n
        sta redo_n+1
        z24 jr_len
        z24 jb
        z24 rl
        rts


; after a change at window offset jl_a : jl_d bytes deleted, jl_n inserted (26d jr_log_)
jr_log: lda jr_off
        beq @on
        rts
@on:    lda jl_d
        ora jl_d+1
        ora jl_n
        ora jl_n+1
        bne @g
        rts
@g:     ld24 win_base                   ; g = win_base + a
        lda jl_a
        ldy jl_a+1
        jsr add24w
        st24 jl_g
        lda #0
        sta redo_n
        sta redo_n+1
        sta jl_f
        lda jr_blk
        bne *+5
        jmp @nb
        lda #$80                        ; block operation (paste, large delete)
        sta jl_f
        lda jr_blk
        cmp #1
        beq *+5
        jmp @b2
        jsr jl_n0                       ; a continuation extends the last record when contiguous
        beq @b1
        lda jr_lf
        bpl @b1
        lda jl_n                        ; delete only, at the same place
        ora jl_n+1
        ora jr_li
        ora jr_li+1
        bne @bi
        ld24 jl_g
        cp24 jr_lp
        bne @bi
        lda jr_ld                       ; jr_ld + del <= $3FFF and rl + del <= u_cap
        clc
        adc jl_d
        sta jl_s
        lda jr_ld+1
        adc jl_d+1
        sta jl_s+1
        cmp #$40
        bcs @bi
        jsr rl_ok
        bcs @bi
        mvw jr_ld, jl_s
        jsr rl_add
        jmp jr_hdr
@bi:    lda jl_d                        ; insert only, right after the last insertion
        ora jl_d+1
        bne @b1
        lda jl_n
        ora jl_n+1
        beq @b1
        jsr at_end
        bne @b1
        lda jr_li+1                     ; jr_li + n <= $F000
        clc
        adc jl_n+1
        cmp #$F0
        bcs @b1
        jsr jl_fits
        bcs @b1
        jmp jl_ext
@b1:    lda jl_f
        ora #$40
        sta jl_f
@b2:    lda #1
        sta jr_blk
        jmp @new
@nb:    jsr jl_n0                       ; typing extends the last record
        bne *+5
        jmp @new
        lda jr_ld
        ora jr_ld+1
        beq *+5
        jmp @new
        lda jr_lf
        bpl *+5
        jmp @new
        lda jl_d                        ; typing : insert right after the last insertion
        ora jl_d+1
        bne @bs
        lda jl_n
        ora jl_n+1
        beq @new
        lda jr_li+1
        cmp #$F0
        bcs @new
        jsr at_end
        bne @new
        jsr jl_fits
        bcc @ext
        lda #0                          ; journal full : no quick save, a new history
        sta jr_ok
        jmp jr_clear
@ext:   jmp jl_ext
@bs:    lda jl_d                        ; backspace over typed text
        cmp #1
        bne @new
        lda jl_d+1
        ora jl_n
        ora jl_n+1
        bne @new
        lda jr_li
        ora jr_li+1
        beq @new
        ld24 jl_g                       ; g + 1 == jr_lp + jr_li
        lda #1
        ldy #0
        jsr add24w
        st24 jl_t
        ld24 jr_lp
        lda jr_li
        ldy jr_li+1
        jsr add24w
        ldx #jl_t-V24
        jsr cmp24
        bne @new
        ld24 jr_len
        lda #1
        ldy #0
        jsr sub24w
        st24 jr_len
        decw jr_li
        jmp jr_hdr
@new:   ld24 jr_len                     ; room : jr_len + 7 + n <= u_cap, rl + del <= u_cap, jr_n < l_max
        lda jl_n
        clc
        adc #7
        tax
        lda jl_n+1
        adc #0
        tay
        txa
        jsr add24w
        cp24 u_cap
        beq @r1
        bcs @full
@r1:    jsr rl_ok
        bcs @full
        lda jr_n
        cmp l_max
        lda jr_n+1
        sbc l_max+1
        bcc @room
@full:  lda #0
        sta jr_ok
        jmp jr_clear
@room:  ld24 jr_len                     ; jr_last = jr_len ; L stack : its start
        st24 jr_last
        lda jr_n                        ; l_base + 3 * jr_n
        sta dc_t
        lda jr_n+1
        sta dc_t+1
        asl dc_t
        rol dc_t+1
        lda dc_t
        clc
        adc jr_n
        sta dc_t
        lda dc_t+1
        adc jr_n+1
        sta dc_t+1
        php                             ; (3 * jr_n can pass 65535 : the carry)
        ld24 l_base
        lda dc_t
        ldy dc_t+1
        jsr add24w
        plp
        bcc @nc
        inc a24+2
@nc:    ldw r0, jr_last
        ldw r2, 3
        lda #$90
        jsr reu_move
        incw jr_n
        ld24 jl_g
        st24 jr_lp
        mvw jr_ld, jl_d
        mvw jr_li, jl_n
        lda jl_f
        sta jr_lf
        jsr jr_hdr
        lda jl_n                        ; the inserted bytes after the header
        ora jl_n+1
        beq @nn
        ld24 jr_base
        ad24 jr_len
        lda #7
        ldy #0
        jsr add24w
        jsr jl_src
        mvw r2, jl_n
        lda #$90
        jsr reu_move
@nn:    ld24 jr_len
        lda jl_n
        clc
        adc #7
        tax
        lda jl_n+1
        adc #0
        tay
        txa
        jsr add24w
        st24 jr_len
        jmp rl_add
; helpers
jl_n0:  lda jr_n                        ; Z = no record
        ora jr_n+1
        rts
at_end: ld24 jr_lp                      ; Z = g == jr_lp + jr_li
        lda jr_li
        ldy jr_li+1
        jsr add24w
        ldx #jl_g-V24
        jmp cmp24
rl_ok:  ld24 rl                         ; C = 1 if rl + del > u_cap
        lda jl_d
        ldy jl_d+1
        jsr add24w
        cp24 u_cap
        beq @y
        bcs @n
@y:     clc
        rts
@n:     sec
        rts
jl_fits:                                ; C = 1 if jr_len + n > u_cap
        ld24 jr_len
        lda jl_n
        ldy jl_n+1
        jsr add24w
        cp24 u_cap
        beq @y
        bcs @n
@y:     clc
        rts
@n:     sec
        rts
rl_add: ld24 rl
        lda jl_d
        ldy jl_d+1
        jsr add24w
        st24 rl
        rts
jl_src: lda jl_a                        ; r0 = text + a
        clc
        adc #<TEXT
        sta r0
        lda jl_a+1
        adc #>TEXT
        sta r0+1
        rts
jl_ext: ld24 jr_base                    ; the typed bytes go after the record, it grows
        ad24 jr_len
        jsr jl_src
        mvw r2, jl_n
        lda #$90
        jsr reu_move
        ld24 jr_len
        lda jl_n
        ldy jl_n+1
        jsr add24w
        st24 jr_len
        lda jr_li
        clc
        adc jl_n
        sta jr_li
        lda jr_li+1
        adc jl_n+1
        sta jr_li+1
        jmp jr_hdr
        .segment "CODEF"
jl_d:   .word 0
jl_n:   .word 0
        .segment "CODED"                ; (fix74 : the room in CODEF)
jl_a:   .word 0
jl_s:   .word 0
jl_f:   .byte 0
        .segment "V24"
jl_g:   .res 3
jl_t:   .res 3
        .segment "CODE"
