; document read (included in the document overlay, and a copy in the find overlay)
; n bytes (r2) from the document position a24 to r0 (26d doc_read)
dread:  st24 dr_g
        mvw dc_n, r2
@l:     lda dc_n
        ora dc_n+1
        bne @m
        rts
@m:     mvw r2, dc_n                    ; k = n
        ld24 dr_g
        cp24 win_base
        bcs @w
        ld24 win_base                   ; prefix : k = min(n, win_base - g)
        sb24 dr_g
        jsr k_min
        ld24 dr_g
        lda #$91
        jsr reu_move
        jmp @adv
@w:     ld24 win_base                   ; window end
        lda doclen
        ldy doclen+1
        jsr add24w
        st24 dr_e
        ld24 dr_g
        cp24 dr_e
        bcs @suf
        ld24 dr_e                       ; window : k = min(n, wend - g), memcpy
        sb24 dr_g
        jsr k_min
        ld24 dr_g
        sb24 win_base
        lda a24
        clc
        adc #<TEXT
        sta mm_s
        lda a24+1
        adc #>TEXT
        sta mm_s+1
        mvw mm_d, r0
        mvw mm_n, r2
        jsr memmove
        jmp @adv
@suf:   ld24 suf_end                    ; suffix : REU at suf_end - suf_len + (g - wend)
        sb24 suf_len
        ad24 dr_g
        sb24 dr_e
        lda #$91
        jsr reu_move
@adv:   lda r0                          ; dst += k, g += k, n -= k
        clc
        adc r2
        sta r0
        lda r0+1
        adc r2+1
        sta r0+1
        ld24 dr_g
        lda r2
        ldy r2+1
        jsr add24w
        st24 dr_g
        lda dc_n
        sec
        sbc r2
        sta dc_n
        lda dc_n+1
        sbc r2+1
        sta dc_n+1
        jmp @l
; r2 = min(r2, a24) (a24 < 65536 assumed when smaller)
k_min:  lda a24+2
        bne @x
        lda a24
        cmp r2
        lda a24+1
        sbc r2+1
        bcs @x
        mvw r2, a24
@x:     rts

