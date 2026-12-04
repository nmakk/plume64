; the line index loses its checkpoints from document position a24 on (26d ix_inv) : ix_n = min(ix_n, a24 >> 11),
; the build starts again from there, the total is not known any more
.macro IXCUT
        .local ixc_k
        lda a24+1                       ; k = a24 >> 11 (16 bits) -> ix_k
        lsr
        lsr
        lsr
        sta ix_k
        lda a24+2
        asl
        asl
        asl
        asl
        asl
        ora ix_k
        sta ix_k
        lda a24+2
        lsr
        lsr
        lsr
        sta ix_k+1
        lda ix_k                        ; ix_n > k : ix_n = k
        cmp ix_n
        lda ix_k+1
        sbc ix_n+1
        bcs ixc_k
        mvw ix_n, ix_k
ixc_k:  lda #1
        sta ix_rs
        sta ix_go
        lda #0
        sta ix_tot
        sta ix_tot+1
        sta ix_tot+2
.endmacro
