; ======================================================================================
; 26f-U : pages on paper (src/main.c print_run : a counting pass, then the pages asked for).
; unsigned char __fastcall__ pg_line(unsigned char k) : k printer lines next (a picture : its estimate) ; returns 1 : send
; them, +2 : a page ended before them (pg_prev : its lines ; graphics only, text pages are the printer's own).
; In the print overlays (src/pgline13.s : pg_line13 in OVERLAY13, src/pgline20.s : pg_line20 in OVERLAY20) ; the variables resident.
; ======================================================================================
.ifdef OV13
        .segment "OVERLAY13"
        .export _pg_line13
        .import _pg_n, _pg_from, _pg_to, _pg_l, _pg_prev, _pg_lpp, _pg_dry, _pg_any, _pg_stop, pg_t
_pg_line13:
.elseif .defined(OV20)
        .segment "OVERLAY20"
        .export _pg_line20
        .import _pg_n, _pg_from, _pg_to, _pg_l, _pg_prev, _pg_lpp, _pg_dry, _pg_any, _pg_stop, pg_t
_pg_line20:
.else
        .export _pg_line, _pg_n, _pg_from, _pg_to, _pg_r
        .export _pg_l, _pg_prev, _pg_lpp, _pg_dry, _pg_any, _pg_stop, _pg_k, pg_t
        .bss
_pg_n:    .res 2
_pg_r:    .res 2
_pg_l:    .res 1
_pg_any:  .res 1
_pg_stop: .res 1
_pg_from: .res 2
_pg_to:   .res 2
_pg_prev: .res 1
_pg_lpp:  .res 1
_pg_dry:  .res 1
_pg_k:    .res 1
pg_t:     .res 1
        .segment "OVERLAY2"
.endif
_pg_line:
        sta pg_t
        ldx #0
        lda _pg_l
        beq @in                         ; (a page's first line : always on it)
        clc
        adc pg_t
        bcs @brk
        cmp _pg_lpp
        bcc @in
        beq @in
@brk:   inc _pg_n
        bne :+
        inc _pg_n+1
:       lda _pg_l
        sta _pg_prev
        lda #0
        sta _pg_l
        lda _pg_any                     ; (something printed : the paper on ; text : the printer's own pages, bit 1 unused)
        beq @in
        ldx #2
@in:    lda _pg_l
        clc
        adc pg_t
        sta _pg_l
        lda _pg_to                      ; past the last page asked for : stop
        cmp _pg_n
        lda _pg_to+1
        sbc _pg_n+1
        bcs @rg
        lda #1
        sta _pg_stop
        bne @no
@rg:    lda _pg_dry
        bne @no
        lda _pg_n
        cmp _pg_from
        lda _pg_n+1
        sbc _pg_from+1
        bcc @no
        lda #1
        sta _pg_any
        txa
        ora #1
        ldx #0
        rts
@no:    lda #0
        tax
        rts
