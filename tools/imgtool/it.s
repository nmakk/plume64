; ======================================================================================
; PlumE 26f-U image tool (docs/IMAGES-DESIGN.md) : swapped in by the Upic (stub $0108), the whole RAM is its own.
; For every image slot marked 1 (raw picture captured by the classic RTF reader) : decode (PNG now, JPEG later),
; scale into 160 x 100 by area averaging, Floyd-Steinberg dither to the 16 Pepto colours, write the slot (4 bits a pixel,
; the left pixel in the low nibble (as the Upic's columns), a row (w + 1) / 2 bytes), header 2 + w, h ; an image it cannot read : header 3.
; Returns through the stub ($010B) ; the Upic RAM comes back from REU bank 1.
; Memory : code $2000-$4FFF, inflate window $5000-$CFFF, buffers $0300-$1FFF and $E000-$E7FF, $FFFA vectors.
; ======================================================================================
        .setcpu "6502"

PARAM   = $02C0                 ; from the Upic : +0 the store's physical REU bank, +1 the mode (1 : before a save)
RESULT  = $02D4                 ; to the Upic : images decoded, images not read
TOOLBACK = $0108
NSLOT   = 95
MAXW    = 160
MAXH    = 100
HDR_OFS = $1F40                 ; slot header : +0 state, +1..3 raw offset, +4..6 raw length, +7 w, +8 h

INBUF   = $0300                 ; raw stream, 256
PR      = $0400                 ; palette (PLTE) r, g, b
PG      = $0500
PB      = $0600
SR0     = $0700                 ; scaler sums (24 bit) and counts (16 bit), 160 each
SR1     = $07A0
SR2     = $0840
SG0     = $08E0
SG1     = $0980
SG2     = $0A20
SB0     = $0AC0
SB1     = $0B60
SB2     = $0C00
SC0     = $0CA0
SC1     = $0D40
LCL     = $1000                 ; inflate tables : counts per length (lo, hi), symbols (lo, hi)
LCH     = $1010
DCL     = $1020
DCH     = $1030
CCL     = $1040
CCH     = $1050
OFFL    = $1060
OFFH    = $1070
LSL     = $1100                 ; 288
LSH     = $1220
DSL     = $1340                 ; 30
DSH     = $1360
CSL     = $1380                 ; 19
CSH     = $13A0
LENS    = $1400                 ; 320 code lengths
CLENS   = $1580                 ; 19
HDR     = $15A0                 ; the slot header, 9
ROWB    = $15C0                 ; a packed output row, 80
PREVB   = $1800                 ; the previous PNG row, a 256-byte piece
CURB    = $1900                 ; the current PNG row, a 256-byte piece
SQL     = $1A00                 ; (d / 2) ^ 2, d = 0..255
SQH     = $1B00
EC      = $E000                 ; dither error (x 16, signed) : this row r, g, b (lo, hi), then the next row ; 162 each
ECRL    = EC
ECRH    = EC + $A2
ECGL    = EC + $A2 * 2
ECGH    = EC + $A2 * 3
ECBL    = EC + $A2 * 4
ECBH    = EC + $A2 * 5
ENRL    = EC + $A2 * 6
ENRH    = EC + $A2 * 7
ENGL    = EC + $A2 * 8
ENGH    = EC + $A2 * 9
ENBL    = EC + $A2 * 10
ENBH    = EC + $A2 * 11
LUT     = $E800                 ; the nearest colour of (r / 16, g / 16, b / 16) : 4096, built once a run
WIN     = $5000                 ; 32 KB inflate window
WINE    = $D0

; ---------------- zero page ----------------
zpb     = $02                   ; store bank (physical)
zslot   = $03
zsp     = $04                   ; the stack at the slot start (errors)
zinp    = $05                   ; raw stream : INBUF index, REU address (3), bytes left (3)
zraw    = $06
zrem    = $09
zsx     = $0C
zsy     = $0D
zda     = $0E                   ; DMA : REU address (3), C64 address (2), length (2)
zdc     = $11
zdl     = $13
zbits   = $15                   ; inflate : bit buffer, bits left
zbcnt   = $16
zwp     = $17                   ; window write pointer
zsrc    = $19                   ; copy source
zlen    = $1B
zdist   = $1D
zcode   = $1F
zfirst  = $21
zidx    = $23
zcount  = $25
zt0     = $27
zt1     = $28
zt2     = $29
zv      = $2A                   ; getbits value, mask
zm      = $2C
zp0     = $2E
zhcl    = $30                   ; decode tables : count lo / hi, symbol lo / hi
zhch    = $32
zhsl    = $34
zhsh    = $36
zlp     = $38                   ; construct : lengths, count
zn      = $3A
zob     = $3C
zfin    = $3D                   ; the final block
zcrem   = $3E                   ; IDAT bytes left (3)
zw      = $41                   ; PNG : width, height, depth, colour type, channels, bytes a pixel (filter), row bytes
zh      = $43
zdep    = $45
zct     = $46
zchn    = $47
zbpp    = $48
zrowb   = $49
zpst    = $4B                   ; 0 : a filter byte next, 1 : row bytes, 2 : all rows done
zflt    = $4C
zcol    = $4D                   ; byte in the row (16 bit)
zj      = $4F                   ; ring index (0 .. bpp - 1)
zfrow   = $50                   ; the first row (no row above)
zpvb    = $51                   ; previous / current row REU banks, piece index, position
zcvb    = $52
zpch    = $53
zpi     = $54
zcch    = $55
zci     = $56
zk      = $57                   ; pixel assembler : channel, byte parity (16 bit), pixels in the row (16 bit)
zpar    = $58
zpx     = $59
zc0     = $5B                   ; the pixel's channels
zc1     = $5C
zc2     = $5D
zc3     = $5E
zr      = $5F                   ; the pixel (scaler input)
zg      = $60
zb      = $61
zow     = $62                   ; output size
zoh     = $63
zox     = $64                   ; scaler : output column, column / row error (16 bit), output row, rows in
zex     = $65
zey     = $67
zoy     = $69
zyin    = $6A                   ; (16 bit)
za      = $6C                   ; filter neighbours a, b, c
zfb     = $6D
zfc     = $6E
zq      = $6F                   ; division : dividend / quotient (3), divisor (2), remainder (2)
zdv     = $72
zrm     = $74
zstr    = $76                   ; output row stride
zsh     = $77                   ; bits pending in a sub-byte sample, the byte
zsbyte  = $78
zerr    = $79                   ; dither : error (16 bit), best distance (16), best index, x, value
zbd     = $7B
zbi     = $7D
zdx     = $7E
zval    = $7F
zsum    = $80                   ; (16 bit)
zvr     = $82
zvg     = $83
zvb     = $84
zrc     = $85                   ; (A ring : cur, C ring : prev) 8 each
zra     = $86                   ; ring A : $8E .. $95, ring C : $96 .. $9D
RINGA   = $8E
RINGC   = $96
ze2     = $A0                   ; dither : 4e, 3e, 5e, 7e ; array pointers
ze3     = $A2
ze5     = $A4
ze7     = $A6
zep0    = $A8
zep1    = $AA
zisx    = $AC                   ; inb : X, Y
zisy    = $AD
zhh     = $AE
zl0     = $B0                   ; a chunk length (24 bit)
zl1     = $B1
zl2     = $B2
ztot    = $B3                   ; dynamic : lengths to read (16 bit)
zok     = $B5                   ; images decoded, not read (next to each other : the result)
zbad    = $B6
zlut    = $B7                   ; the LUT is built ; a pointer into it
zlpt    = $B8
zsa     = $BA                   ; patch : the piece's REU address (3), bytes left (3), state, the slot byte's address (3)
zsl     = $BD
zps     = $C0
zna     = $C1
zxk     = $D5                   ; xfer : the bytes to the bank's end, the command
zxc     = $D7
zxx     = $FD                   ; (xfer keeps X)

; this row x + 2 : +7e ; the next row x, x + 1, x + 2 : +3e, +5e, +e  (the arrays are indexed x + 1)
.macro SPREAD cl, ch, nl, nh
        ldy zdx
        clc
        lda cl+2,y
        adc ze7
        sta cl+2,y
        lda ch+2,y
        adc ze7+1
        sta ch+2,y
        clc
        lda nl,y
        adc ze3
        sta nl,y
        lda nh,y
        adc ze3+1
        sta nh,y
        clc
        lda nl+1,y
        adc ze5
        sta nl+1,y
        lda nh+1,y
        adc ze5+1
        sta nh+1,y
        clc
        lda nl+2,y
        adc zerr
        sta nl+2,y
        lda nh+2,y
        adc zerr+1
        sta nh+2,y
.endmacro

        .segment "CODE"
; ---------------- entry ----------------
start:  sei
        ldx #$FF                        ; its own stack from the top : the stub ($0100-$019F) must stay whole for the way back
        txs
        lda #$35
        sta $01
        lda #$0B                        ; (the picture off : the classic's screen is our buffers now ; only the border,
        sta $D011                       ; the PlumE band colour, a lighter one while a picture is worked on)
        lda #11
        sta $D020
        lda #<nmi_rti
        sta $FFFA
        lda #>nmi_rti
        sta $FFFB
        lda PARAM
        sta zpb
        lda PARAM+1                     ; 1 : before a save (the RTF shapes), else the decoding
        beq :+
        jsr sv_prep
        jmp TOOLBACK
:       jsr mk_sq
        lda #0
        sta zslot
        sta zok
        sta zbad
        sta zlut
@s:     jsr do_slot
        inc zslot
        lda zslot
        cmp #NSLOT
        bne @s
        lda zok                         ; images done now : their lines and width into the image codes of the text
        ora zbad
        beq :+
        jsr patch_doc
:       lda #<RESULT                    ; the counts into the Upic RAM copy (REU bank 1), then back
        sta zda
        lda #>RESULT
        sta zda+1
        lda #1
        sta zda+2
        lda #<zok
        ldx #>zok
        ldy #2
        jsr stashn
        jmp TOOLBACK
nmi_rti: rti
sl_col: .byte 11, 12

; (d / 2) ^ 2 for d = 0..255 : the colour distance
mk_sq:  ldx #0
@l:     txa
        lsr a
        sta zt0
        sta zm
        lda #0
        sta zv
        sta zv+1
        ldy #8                          ; zv = zt0 * zt0
@m:     asl zv
        rol zv+1
        asl zm
        bcc @n
        clc
        lda zv
        adc zt0
        sta zv
        lda zv+1
        adc #0
        sta zv+1
@n:     dey
        bne @m
        lda zv
        sta SQL,x
        lda zv+1
        sta SQH,x
        inx
        bne @l
        rts

; ---------------- one slot ----------------
; REU address of slot zslot + A:Y offset (A high) -> zda
slot_at:
        sta zt0
        sty zda
        lda zslot
        and #7
        asl a
        asl a
        asl a
        asl a
        asl a
        clc
        adc zt0
        sta zda+1
        lda zslot
        lsr a
        lsr a
        lsr a
        clc
        adc zpb
        sta zda+2
        rts

do_slot:
        lda zslot                       ; (the border : dark / mid grey by turns, a slot after the other)
        and #1
        tax
        lda sl_col,x
        sta $D020
        lda #>(HDR_OFS)
        ldy #<(HDR_OFS)
        jsr slot_at
        lda #<HDR
        ldx #>HDR
        ldy #9
        jsr fetchn
        lda HDR
        cmp #1
        beq @go
        rts
@go:    tsx
        stx zsp
        clc                             ; raw : offset + length within the 2 MB area
        lda HDR+1
        adc HDR+4
        lda HDR+2
        adc HDR+5
        lda HDR+3
        adc HDR+6
        cmp #$20
        bcc :+
        jmp fail
:       lda HDR+1
        sta zraw
        lda HDR+2
        sta zraw+1
        lda HDR+3
        clc
        adc #$20
        adc zpb
        sta zraw+2
        lda HDR+4
        sta zrem
        lda HDR+5
        sta zrem+1
        lda HDR+6
        sta zrem+2
        lda #0
        sta zinp
        lda HDR+6                       ; a C64 picture : told by its length (Koala 10003.., Art Studio 9002..)
        bne @pn
        lda HDR+5
        ldx HDR+4
        cmp #>10003
        bne @hr
        cpx #<10003
        bcc @pn
        cpx #<10011
        bcs @pn
        ldx #1
        bne @c64
@hr:    cmp #>9002
        bne @pn
        cpx #<9002
        bcc @pn
        cpx #<9011
        bcs @pn
        ldx #0
@c64:   jsr c64pic
        jmp @dn
@pn:    jsr rdb
        cmp #$89
        beq @pg
        cmp #$FF
        bne fail
        jsr jpeg
        jmp @dn
@pg:    jsr png
@dn:    lda #>(HDR_OFS+7)               ; done : w, h, then the state
        ldy #<(HDR_OFS+7)
        jsr slot_at
        lda zow
        sta HDR
        lda zoh
        sta HDR+1
        lda #<HDR
        ldx #>HDR
        ldy #2
        jsr stashn
        inc zok
        lda #2
        bne setst
fail:   ldx zsp
        txs
        inc zbad
        lda #3
setst:  sta HDR
        lda #>(HDR_OFS)
        ldy #<(HDR_OFS)
        jsr slot_at
        lda #<HDR
        ldx #>HDR
        ldy #1
        jmp stashn

; ---------------- the image codes in the document : IMG_C n k w (k = $20 + lines, w = $20 + width / 2) ----------------
MB      = 3                             ; the mailbox bank : +$08 suf_len (4), +$20 doclen (2), +$1000 the window text
patch_doc:
        lda #$20                        ; the record's lengths -> HDR
        sta zda
        lda #0
        sta zda+1
        lda #MB
        sta zda+2
        lda #<HDR
        ldx #>HDR
        ldy #2
        jsr fetchn
        lda #0                          ; the window text : bank 3 $1000, doclen bytes
        sta zsa
        sta zsl+2
        lda #$10
        sta zsa+1
        lda #MB
        sta zsa+2
        lda HDR
        sta zsl
        lda HDR+1
        sta zsl+1
        jsr patch
        lda #8                          ; the suffix : (store bank << 16) - $640000 - suf_len, suf_len bytes
        sta zda
        lda #0
        sta zda+1
        lda #MB
        sta zda+2
        lda #<HDR
        ldx #>HDR
        ldy #3
        jsr fetchn
        lda HDR
        sta zsl
        lda HDR+1
        sta zsl+1
        lda HDR+2
        sta zsl+2
        lda #0
        sec
        sbc zsl
        sta zsa
        lda #0
        sbc zsl+1
        sta zsa+1
        lda zpb
        sbc #$64
        sec
        sbc zsl+2
        sta zsa+2
        jmp patch

; the image codes in REU [zsa, zsa + zsl) : 128-byte pieces through INBUF
patch:  lda #0
        sta zps
@pc:    lda zsl
        ora zsl+1
        ora zsl+2
        bne :+
        rts
:       ldy #128                        ; n = min(128, left)
        lda zsl+1
        ora zsl+2
        bne @n
        lda zsl
        cmp #128
        bcs @n
        tay
@n:     sty zt2
        lda zsa
        sta zda
        lda zsa+1
        sta zda+1
        lda zsa+2
        sta zda+2
        lda #<INBUF
        ldx #>INBUF
        jsr fetchn
        ldy #0
@b:     lda zps
        beq @c
        lda INBUF,y                     ; the slot byte : its header -> k, w at the next two places
        sty zt1
        jsr ptoken
        ldy zt1
        lda #0
        sta zps
        beq @nx
@c:     lda INBUF,y
        cmp #$0A
        bne @nx
        inc zps                         ; the slot byte comes next : its address
        tya
        sec                             ; (+ 1)
        adc zsa
        sta zna
        lda zsa+1
        adc #0
        sta zna+1
        lda zsa+2
        adc #0
        sta zna+2
@nx:    iny
        cpy zt2
        bne @b
        lda zt2                         ; the next piece
        clc
        adc zsa
        sta zsa
        bcc :+
        inc zsa+1
        bne :+
        inc zsa+2
:       lda zsl
        sec
        sbc zt2
        sta zsl
        bcs @pc
        lda zsl+1
        bne :+
        dec zsl+2
:       dec zsl+1
        jmp @pc

; A = a slot byte at zna : k, w from its header into zna + 1, zna + 2
ptoken: sec
        sbc #$20
        bcc @x
        cmp #NSLOT
        bcs @x
        sta zslot
        lda #>(HDR_OFS)
        ldy #<(HDR_OFS)
        jsr slot_at
        lda #<HDR
        ldx #>HDR
        ldy #9
        jsr fetchn
        lda HDR
        cmp #2
        beq @dec
        cmp #3
        bne @x
        lda #$21                        ; not read : a line, a 40-pixel box
        sta HDR
        lda #$20+20
        sta HDR+1
        bne @put
@dec:   lda HDR+8                       ; k = ceil(h / 10)
        ldx #0
@k:     inx
        sec
        sbc #10
        beq @kd
        bcs @k
@kd:    txa
        ora #$20
        sta HDR
        lda HDR+7                       ; w = (width + 1) / 2
        clc
        adc #1
        lsr a
        clc
        adc #$20
        sta HDR+1
@put:   lda zna
        clc
        adc #1
        sta zda
        lda zna+1
        adc #0
        sta zda+1
        lda zna+2
        adc #0
        sta zda+2
        lda #<HDR
        ldx #>HDR
        ldy #2
        jmp stashn
@x:     rts

; ---------------- REU ----------------
; A/X = C64 address, Y = length (1..255), zda = REU address
fetchn: sty zdl
        ldy #$91
        bne xfern
stashn: sty zdl
        ldy #$90
xfern:  sta zdc
        stx zdc+1
        lda #0
        sta zdl+1
; (the C64U REU does not carry into the bank byte : a transfer over a 64 KB boundary goes in two)
xfer:   sty zxc
        stx zxx
@ag:    sec                             ; k = $10000 - the REU address (0 : the whole bank)
        lda #0
        sbc zda
        sta zxk
        lda #0
        sbc zda+1
        sta zxk+1
        ora zxk
        beq @one
        lda zdl                         ; (length 0 : 64 KB)
        ora zdl+1
        beq @sp
        lda zxk+1
        cmp zdl+1
        bcc @sp
        bne @one
        lda zxk
        cmp zdl
        bcs @one
@sp:    lda zxk                         ; the first part : k bytes
        ldx zxk+1
        jsr @go
        clc                             ; C64 += k, length -= k, the next bank from 0
        lda zdc
        adc zxk
        sta zdc
        lda zdc+1
        adc zxk+1
        sta zdc+1
        sec
        lda zdl
        sbc zxk
        sta zdl
        lda zdl+1
        sbc zxk+1
        sta zdl+1
        lda #0
        sta zda
        sta zda+1
        inc zda+2
        jmp @ag
@one:   lda zdl
        ldx zdl+1
@go:    sta $DF07
        stx $DF08
        lda zdc
        sta $DF02
        lda zdc+1
        sta $DF03
        lda zda
        sta $DF04
        lda zda+1
        sta $DF05
        lda zda+2
        sta $DF06
        lda #0
        sta $DF09
        sta $DF0A
        ldy zxc
        sty $DF01
        ldx zxx
        rts

; the next raw byte (keeps X, Y) ; past the end : the image is broken
rdb:    stx zsx
        sty zsy
        lda zrem
        ora zrem+1
        ora zrem+2
        beq @eof
        lda zrem
        bne @d0
        lda zrem+1
        bne @d1
        dec zrem+2
@d1:    dec zrem+1
@d0:    dec zrem
        ldy zinp
        bne @h
        lda zraw                        ; refill 256
        sta zda
        lda zraw+1
        sta zda+1
        lda zraw+2
        sta zda+2
        lda #<INBUF
        sta zdc
        lda #>INBUF
        sta zdc+1
        lda #0
        sta zdl
        lda #1
        sta zdl+1
        ldy #$91
        jsr xfer
        inc zraw+1
        bne :+
        inc zraw+2
:       ldy #0
@h:     lda INBUF,y
        iny
        sty zinp
        ldx zsx
        ldy zsy
        cmp #0
        rts
@eof:   jmp fail

; skip X raw bytes
rdskip: jsr rdb
        dex
        bne rdskip
        rts

; a big-endian 32-bit length -> zl0..zl2 (low 24 bits ; a bigger one : broken)
rdlen:  jsr rdb
        bne @f
        jsr rdb
        sta zl2
        jsr rdb
        sta zl1
        jsr rdb
        sta zl0
        rts
@f:     jmp fail

; ======================================================================================
; C64 pictures (X = 1 : Koala multicolour, 0 : Art Studio hires) : 320 x 200 (a multicolour pixel twice) -> 160 x 100
; The file : load address (2), bitmap 8000, screen 1000, (Koala : colour RAM 1000, background 1). Whole into RAWB.
; ======================================================================================
RAWB    = WIN
zrb     = $C2                   ; the bitmap row start, the screen / colour offset (row * 40), pointers, y, x, kind, byte
zsco    = $C4
zbmp    = $C6
zscp    = $C8
zcop    = $CA
zcy     = $CC
zcx     = $CD
zkoa    = $CE
zcb     = $CF
zcn     = $D0
zc4     = $D1                   ; the cell's 4 colours
c64pic: stx zkoa
        lda zraw
        sta zda
        lda zraw+1
        sta zda+1
        lda zraw+2
        sta zda+2
        lda #<RAWB
        sta zdc
        lda #>RAWB
        sta zdc+1
        lda HDR+4
        sta zdl
        lda HDR+5
        sta zdl+1
        ldy #$91
        jsr xfer
        lda #<320
        sta zw
        lda #>320
        sta zw+1
        lda #200
        sta zh
        lda #0
        sta zh+1
        jsr out_geom
        lda RAWB+10002                  ; (Koala) the background
        and #15
        sta zc4
        lda #<(RAWB+2)
        sta zrb
        lda #>(RAWB+2)
        sta zrb+1
        lda #0
        sta zsco
        sta zsco+1
        sta zcy
@row:   lda zrb
        sta zbmp
        lda zrb+1
        sta zbmp+1
        clc
        lda zsco
        adc #<(RAWB+8002)
        sta zscp
        lda zsco+1
        adc #>(RAWB+8002)
        sta zscp+1
        clc
        lda zsco
        adc #<(RAWB+9002)
        sta zcop
        lda zsco+1
        adc #>(RAWB+9002)
        sta zcop+1
        lda #0
        sta zcx
@cell:  ldy zcx
        lda (zscp),y
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        sta zc4+1
        pla
        and #15
        sta zc4+2
        lda (zcop),y
        and #15
        sta zc4+3
        ldy #0
        lda (zbmp),y
        sta zcb
        lda zkoa
        beq @hi
        lda #4
        sta zcn
@mc:    lda #0
        asl zcb
        rol a
        asl zcb
        rol a
        tay
        lda zc4,y
        pha
        jsr pxc
        pla
        jsr pxc
        dec zcn
        bne @mc
        beq @nc
@hi:    lda #8
        sta zcn
@hb:    lda zc4+2
        asl zcb
        bcc :+
        lda zc4+1
:       jsr pxc
        dec zcn
        bne @hb
@nc:    clc
        lda zbmp
        adc #8
        sta zbmp
        bcc :+
        inc zbmp+1
:       inc zcx
        lda zcx
        cmp #40
        bne @cell
        jsr pix_rowend
        inc zcy
        lda zcy
        cmp #200
        beq @x
        and #7
        beq @nr
        inc zrb
        bne :+
        inc zrb+1
:       jmp @row
@nr:    clc                             ; the next character row : bitmap + 320 - 7, screen + 40
        lda zrb
        adc #<313
        sta zrb
        lda zrb+1
        adc #>313
        sta zrb+1
        clc
        lda zsco
        adc #40
        sta zsco
        bcc :+
        inc zsco+1
:       jmp @row
@x:     rts
; a pixel of C64 colour A
pxc:    tax
        lda pal_r,x
        sta zr
        lda pal_g,x
        sta zg
        lda pal_b,x
        sta zb
        jmp put_px

; ======================================================================================
; PNG
; ======================================================================================
pngf:   jmp fail
png:    ldx #0
@sg:    jsr rdb
        cmp pngsig,x
        bne pngf
        inx
        cpx #7
        bne @sg
        lda #0
        sta zw                          ; (no IHDR yet)
        sta zw+1
png_ch: jsr rdlen
        jsr rdb
        sta zc0
        jsr rdb
        sta zc1
        jsr rdb
        sta zc2
        jsr rdb
        sta zc3
        lda zc0
        cmp #$49
        bne @o
        lda zc1
        cmp #$48                        ; IHDR
        beq @ihdr
        cmp #$44                        ; IDAT
        bne @o
        jmp idat
@o:     lda zc0
        cmp #$50                        ; PLTE
        bne @sk
        lda zc1
        cmp #$4C
        bne @sk
        jmp plte
@sk:    lda zc0                         ; IEND before IDAT : broken
        cmp #$49
        bne @sk2
        lda zc1
        cmp #$45
        beq @f
@sk2:   jsr skip24                      ; any other chunk : its data and CRC
        ldx #4
        jsr rdskip
        jmp png_ch
@f:     jmp fail
@ihdr:  jsr rdb                         ; width (< 32768), height (4 bytes each)
        bne @f
        jsr rdb
        bne @f
        jsr rdb
        bmi @f
        sta zw+1
        jsr rdb
        sta zw
        jsr rdb
        bne @f
        jsr rdb
        bne @f
        jsr rdb
        bmi @f
        sta zh+1
        jsr rdb
        sta zh
        jsr rdb
        sta zdep
        jsr rdb
        sta zct
        jsr rdb                         ; compression, filter : 0
        jsr rdb
        jsr rdb                         ; interlace : not read
        bne @f
        lda zw
        ora zw+1
        beq @f
        lda zh
        ora zh+1
        beq @f
        ldx #4                          ; CRC
        jsr rdskip
        jsr png_geom
        jmp png_ch
pngsig: .byte $50, $4E, $47, $0D, $0A, $1A, $0A

; skip zl0..zl2 bytes
skip24: lda zl0
        ora zl1
        ora zl2
        beq @x
        jsr rdb
        lda zl0
        bne @a
        lda zl1
        bne @b
        dec zl2
@b:     dec zl1
@a:     dec zl0
        jmp skip24
@x:     rts

plte:   lda zl1                         ; n = length / 3 entries (at most 256)
        ora zl2
        bne @big
        ldx #0
@l:     cpx #255
        beq @last
        lda zl0
        cmp #3
        bcc @rest
        jsr rdb
        sta PR,x
        jsr rdb
        sta PG,x
        jsr rdb
        sta PB,x
        lda zl0
        sec
        sbc #3
        sta zl0
        inx
        bne @l
@last:  lda zl0
        cmp #3
        bcc @rest
        jsr rdb
        sta PR,x
        jsr rdb
        sta PG,x
        jsr rdb
        sta PB,x
        lda zl0
        sec
        sbc #3
        sta zl0
@rest:  jsr skip24
        ldx #4
        jsr rdskip
        jmp png_ch
@big:   lda zl1                         ; 768 bytes : 256 entries
        cmp #3
        bne @bf
        lda zl0
        ora zl2
        bne @bf
        ldx #0
@bl:    jsr rdb
        sta PR,x
        jsr rdb
        sta PG,x
        jsr rdb
        sta PB,x
        inx
        bne @bl
        ldx #4
        jsr rdskip
        jmp png_ch
@bf:    jmp fail

; the geometry from IHDR : channels, bits, bytes a pixel, row bytes ; the output size ; the scaler start
png_geom:
        ldx zct
        cpx #7
        bcs @f
        lda chans,x
        beq @f
        sta zchn
        lda zdep                        ; 1, 2, 4 : grey or palette only ; 8 ; 16 : not palette
        cmp #8
        beq @ok
        cmp #16
        beq @d16
        cmp #1
        beq @lo
        cmp #2
        beq @lo
        cmp #4
        bne @f
@lo:    cpx #0
        beq @ok
        cpx #3
        beq @ok
@f:     jmp fail
@d16:   cpx #3
        beq @f
@ok:    lda zdep                        ; bits a pixel = channels * depth
        sta zt2
        lda zchn
        jsr mul8
        lda zv
        sta zt0                         ; bytes a pixel for the filter : max(1, bits / 8)
        lsr a
        lsr a
        lsr a
        bne :+
        lda #1
:       sta zbpp
        lda zw                          ; row bytes = (w * bits + 7) / 8  (w * bits < 2^21)
        sta zq
        lda zw+1
        sta zq+1
        lda #0
        sta zq+2
        lda zt0
        jsr mul24x8                     ; zq *= A
        clc
        lda zq
        adc #7
        sta zq
        bcc :+
        inc zq+1
        bne :+
        inc zq+2
:       ldx #3
@sh:    lsr zq+2
        ror zq+1
        ror zq
        dex
        bne @sh
        lda zq+2
        bne @f
        lda zq
        sta zrowb
        lda zq+1
        sta zrowb+1
        jmp out_geom
chans:  .byte 1, 0, 3, 1, 2, 0, 4

; zq (24 bit) *= A (zq small enough)
mul24x8:
        sta zt2
        lda zq
        sta zv
        lda zq+1
        sta zv+1
        lda zq+2
        sta zm
        lda #0
        sta zq
        sta zq+1
        sta zq+2
        ldx #8
@l:     asl zq
        rol zq+1
        rol zq+2
        asl zt2
        bcc @n
        clc
        lda zq
        adc zv
        sta zq
        lda zq+1
        adc zv+1
        sta zq+1
        lda zq+2
        adc zm
        sta zq+2
@n:     dex
        bne @l
        rts

; zq (24 bit) / zdv (16 bit) -> zq, remainder zrm
div24:  lda #0
        sta zrm
        sta zrm+1
        ldx #24
@l:     asl zq
        rol zq+1
        rol zq+2
        rol zrm
        rol zrm+1
        sec
        lda zrm
        sbc zdv
        tay
        lda zrm+1
        sbc zdv+1
        bcc @n
        sta zrm+1
        sty zrm
        inc zq
@n:     dex
        bne @l
        rts

; the output size (fit in 160 x 100, no enlarging), the scaler and dither start
out_geom:
        lda zw+1
        bne @sc
        lda zw
        cmp #MAXW+1
        bcs @sc
        lda zh+1
        bne @sc
        lda zh
        cmp #MAXH+1
        bcs @sc
        lda zw
        sta zow
        lda zh
        sta zoh
        jmp @st
@sc:    lda zw                          ; W * 100 >= H * 160 : full width
        sta zq
        lda zw+1
        sta zq+1
        lda #0
        sta zq+2
        lda #MAXH
        jsr mul24x8
        lda zq
        sta zl0
        lda zq+1
        sta zl1
        lda zq+2
        sta zl2
        lda zh
        sta zq
        lda zh+1
        sta zq+1
        lda #0
        sta zq+2
        lda #MAXW
        jsr mul24x8
        lda zl0                         ; W*100 - H*160
        cmp zq
        lda zl1
        sbc zq+1
        lda zl2
        sbc zq+2
        bcc @tall
        lda #MAXW                       ; oh = (H * 160 + W / 2) / W
        sta zow
        lda zw
        sta zdv
        lda zw+1
        sta zdv+1
        jsr @half
        jsr div24
        lda zq
        bne :+
        lda #1
:       sta zoh
        jmp @st
@tall:  lda #MAXH                       ; ow = (W * 100 + H / 2) / H
        sta zoh
        lda zl0
        sta zq
        lda zl1
        sta zq+1
        lda zl2
        sta zq+2
        lda zh
        sta zdv
        lda zh+1
        sta zdv+1
        jsr @half
        jsr div24
        lda zq
        bne :+
        lda #1
:       sta zow
@st:    lda zlut
        bne :+
        jsr mk_lut
:       lda zow                         ; stride, the scaler, the dither, the PNG row state
        clc
        adc #1
        lsr a
        sta zstr
        lda #0
        sta zox
        sta zex
        sta zex+1
        sta zey
        sta zey+1
        sta zoy
        sta zyin
        sta zyin+1
        sta zpst
        sta zk
        sta zpar
        sta zpx
        sta zpx+1
        sta zsh
        lda #1
        sta zfrow
        lda zpb                         ; PNG rows : banks + $0C / + $0D of the store
        clc
        adc #$0C
        sta zpvb
        adc #1
        sta zcvb
        jsr clr_acc
        ldx #0                          ; dither errors : 0
        txa
@e:     sta EC,x
        sta EC+$100,x
        sta EC+$200,x
        sta EC+$300,x
        sta EC+$400,x
        sta EC+$500,x
        sta EC+$600,x
        sta EC+$700,x
        inx
        bne @e
        rts
@half:  lda zdv+1                       ; zq += zdv / 2
        lsr a
        sta zt1
        lda zdv
        ror a
        clc
        adc zq
        sta zq
        lda zt1
        adc zq+1
        sta zq+1
        bcc :+
        inc zq+2
:       rts

clr_acc:
        ldx #MAXW
        lda #0
@c:     sta SR0-1,x
        sta SR1-1,x
        sta SR2-1,x
        sta SG0-1,x
        sta SG1-1,x
        sta SG2-1,x
        sta SB0-1,x
        sta SB1-1,x
        sta SB2-1,x
        sta SC0-1,x
        sta SC1-1,x
        dex
        bne @c
        rts


; ---------------- IDAT : zlib -> inflate -> rows ----------------
idat:   lda zw+1                        ; (IHDR first)
        ora zw
        bne :+
        jmp fail
:       lda zl0
        sta zcrem
        lda zl1
        sta zcrem+1
        lda zl2
        sta zcrem+2
        jsr inb                         ; zlib header : deflate, no dictionary
        and #$0F
        cmp #8
        bne @f
        jsr inb
        and #$20
        bne @f
        lda #<WIN
        sta zwp
        lda #>WIN
        sta zwp+1
        jsr inflate
        lda zpst                        ; all the rows ?
        cmp #2
        bne @f
        rts
@f:     jmp fail

; the next compressed byte : across IDAT chunks (keeps X, Y)
inb:    stx zisx
        sty zisy
@a:     lda zcrem
        ora zcrem+1
        ora zcrem+2
        bne @g
        ldx #4                          ; CRC, the next chunk : IDAT only
        jsr rdskip
        jsr rdlen
        jsr rdb
        cmp #$49
        bne @f
        jsr rdb
        cmp #$44
        bne @f
        jsr rdb
        jsr rdb
        lda zl0
        sta zcrem
        lda zl1
        sta zcrem+1
        lda zl2
        sta zcrem+2
        jmp @a
@g:     lda zcrem
        bne @d0
        lda zcrem+1
        bne @d1
        dec zcrem+2
@d1:    dec zcrem+1
@d0:    dec zcrem
        jsr rdb
        ldx zisx
        ldy zisy
        rts
@f:     jmp fail

; ======================================================================================
; inflate (after puff.c, Mark Adler) : output through outb
; ======================================================================================
getbit: lda zbcnt                       ; A = the next bit (keeps X, Y)
        bne @h
        jsr inb
        sta zbits
        lda #8
        sta zbcnt
@h:     dec zbcnt
        lsr zbits
        lda #0
        rol a
        rts

; A = n (0..13) -> zv = n bits, the first is the lowest (keeps Y)
getbits:
        tax
        lda #0
        sta zv
        sta zv+1
        sta zm+1
        lda #1
        sta zm
        cpx #0
        beq @x
@l:     jsr getbit
        beq @z
        lda zv
        ora zm
        sta zv
        lda zv+1
        ora zm+1
        sta zv+1
@z:     asl zm
        rol zm+1
        dex
        bne @l
@x:     rts

inflate:
        lda #0
        sta zbcnt
@blk:   jsr getbit
        sta zfin
        lda #2
        jsr getbits
        lda zv
        beq @st
        cmp #1
        beq @fx
        cmp #2
        beq @dy
        jmp fail
@st:    jsr stored
        jmp @nx
@fx:    jsr fixed
        jsr codes
        jmp @nx
@dy:    jsr dynamic
        jsr codes
@nx:    lda zfin
        beq @blk
        rts

stored: lda #0                          ; (the rest of the byte goes)
        sta zbcnt
        jsr inb
        sta zlen
        jsr inb
        sta zlen+1
        jsr inb
        eor #$FF
        cmp zlen
        bne @f
        jsr inb
        eor #$FF
        cmp zlen+1
        bne @f
@l:     lda zlen
        ora zlen+1
        beq @x
        jsr inb
        jsr outb
        lda zlen
        bne :+
        dec zlen+1
:       dec zlen
        jmp @l
@x:     rts
@f:     jmp fail

; the window and the PNG rows
outb:   ldy #0
        sta (zwp),y
        inc zwp
        bne @c
        inc zwp+1
        ldy zwp+1
        cpy #WINE
        bne @c
        ldy #>WIN
        sty zwp+1
@c:     jmp png_byte

; the table pointers : L (literal / length), D (distance), C (code lengths)
set_l:  lda #<LCL
        ldx #<LCH
        ldy #<LSL
        sty zhsl
        ldy #>LSL
        sty zhsl+1
        ldy #<LSH
        sty zhsh
        ldy #>LSH
        sty zhsh+1
        jmp set_c2
set_d:  lda #<DCL
        ldx #<DCH
        ldy #<DSL
        sty zhsl
        ldy #>DSL
        sty zhsl+1
        ldy #<DSH
        sty zhsh
        ldy #>DSH
        sty zhsh+1
        jmp set_c2
set_c:  lda #<CCL
        ldx #<CCH
        ldy #<CSL
        sty zhsl
        ldy #>CSL
        sty zhsl+1
        ldy #<CSH
        sty zhsh
        ldy #>CSH
        sty zhsh+1
set_c2: sta zhcl
        stx zhch
        lda #>LCL                       ; (all the count tables in page $10)
        sta zhcl+1
        sta zhch+1
        rts

; decode a symbol with the current tables -> A = low, X = high
decode: lda #0
        sta zcode
        sta zcode+1
        sta zfirst
        sta zfirst+1
        sta zidx
        sta zidx+1
        ldy #1
@l:     jsr getbit
        ora zcode
        sta zcode
        lda (zhcl),y
        sta zcount
        lda (zhch),y
        sta zcount+1
        sec
        lda zcode
        sbc zfirst
        sta zt0
        lda zcode+1
        sbc zfirst+1
        sta zt1
        lda zt0
        cmp zcount
        lda zt1
        sbc zcount+1
        bcc @fd
        clc
        lda zidx
        adc zcount
        sta zidx
        lda zidx+1
        adc zcount+1
        sta zidx+1
        clc
        lda zfirst
        adc zcount
        sta zfirst
        lda zfirst+1
        adc zcount+1
        sta zfirst+1
        asl zfirst
        rol zfirst+1
        asl zcode
        rol zcode+1
        iny
        cpy #16
        bne @l
        jmp fail
@fd:    clc
        lda zidx
        adc zt0
        sta zt0
        lda zidx+1
        adc zt1
        sta zt1
        clc
        lda zhsh
        adc zt0
        sta zp0
        lda zhsh+1
        adc zt1
        sta zp0+1
        ldy #0
        lda (zp0),y
        tax
        clc
        lda zhsl
        adc zt0
        sta zp0
        lda zhsl+1
        adc zt1
        sta zp0+1
        lda (zp0),y
        rts

; the canonical code from the lengths at zlp, zn of them, into the current tables
construct:
        ldy #15
        lda #0
@c0:    sta (zhcl),y
        sta (zhch),y
        dey
        bpl @c0
        lda zlp                         ; counts
        sta zp0
        lda zlp+1
        sta zp0+1
        lda zn
        sta zt0
        lda zn+1
        sta zt1
@cn:    lda zt0
        ora zt1
        beq @of
        ldy #0
        lda (zp0),y
        tay
        lda (zhcl),y
        clc
        adc #1
        sta (zhcl),y
        bcc :+
        lda (zhch),y
        adc #0
        sta (zhch),y
:       inc zp0
        bne :+
        inc zp0+1
:       lda zt0
        bne :+
        dec zt1
:       dec zt0
        jmp @cn
@of:    lda #0                          ; offsets : offs[1] = 0, offs[n + 1] = offs[n] + count[n]
        sta OFFL+1
        sta OFFH+1
        ldy #1
@o:     clc
        lda OFFL,y
        adc (zhcl),y
        sta OFFL+1,y
        lda OFFH,y
        adc (zhch),y
        sta OFFH+1,y
        iny
        cpy #15
        bne @o
        lda zlp                         ; symbols : sym[offs[len]++] = s
        sta zp0
        lda zlp+1
        sta zp0+1
        lda #0
        sta zcode                       ; s (16 bit)
        sta zcode+1
@s:     lda zcode
        cmp zn
        lda zcode+1
        sbc zn+1
        bcs @x
        ldy #0
        lda (zp0),y
        beq @nx
        tax
        clc                             ; zt = sym table + offs[len]
        lda zhsl
        adc OFFL,x
        sta zt0
        lda zhsl+1
        adc OFFH,x
        sta zt1
        lda zcode
        sta (zt0),y
        clc
        lda zhsh
        adc OFFL,x
        sta zt0
        lda zhsh+1
        adc OFFH,x
        sta zt1
        lda zcode+1
        sta (zt0),y
        inc OFFL,x
        bne @nx
        inc OFFH,x
@nx:    inc zp0
        bne :+
        inc zp0+1
:       inc zcode
        bne @s
        inc zcode+1
        bne @s
@x:     rts

fixed:  ldx #0                          ; 0..143 : 8, 144..255 : 9, 256..279 : 7, 280..287 : 8 ; distances : 5
@a:     lda #8
        cpx #144
        bcc :+
        lda #9
:       sta LENS,x
        inx
        bne @a
        ldx #0
@b:     lda #7
        cpx #24
        bcc :+
        lda #8
:       sta LENS+256,x
        inx
        cpx #32
        bne @b
        jsr set_l
        lda #<LENS
        sta zlp
        lda #>LENS
        sta zlp+1
        lda #<288
        sta zn
        lda #>288
        sta zn+1
        jsr construct
        ldx #29
        lda #5
@d:     sta CLENS,x                     ; (CLENS has room : 19 + more before HDR)
        dex
        bpl @d
        jsr set_d
        lda #<CLENS
        sta zlp
        lda #>CLENS
        sta zlp+1
        lda #30
        sta zn
        lda #0
        sta zn+1
        jmp construct

dynamic:
        lda #5
        jsr getbits
        clc
        lda zv
        adc #<257
        sta zlen                        ; nlen (16 bit)
        lda #>257
        adc #0
        sta zlen+1
        lda #5
        jsr getbits
        ldx zv
        inx
        stx zdist                       ; ndist
        lda #4
        jsr getbits
        lda zv
        clc
        adc #4
        sta zt2                         ; ncode
        ldx #18
        lda #0
@z:     sta CLENS,x
        dex
        bpl @z
        lda #0
        sta zob
@cl:    lda #3
        jsr getbits
        ldx zob
        ldy clord,x
        lda zv
        sta CLENS,y
        inc zob
        lda zob
        cmp zt2
        bne @cl
        jsr set_c
        lda #<CLENS
        sta zlp
        lda #>CLENS
        sta zlp+1
        lda #19
        sta zn
        lda #0
        sta zn+1
        jsr construct
        clc                             ; lengths to read : nlen + ndist
        lda zlen
        adc zdist
        sta ztot
        lda zlen+1
        adc #0
        sta ztot+1
        lda #<LENS
        sta zsrc
        lda #>LENS
        sta zsrc+1
        lda #0
        sta zob                         ; the last length
@ln:    lda zsrc                        ; index = zsrc - LENS
        sec
        sbc #<LENS
        sta zt0
        lda zsrc+1
        sbc #>LENS
        cmp ztot+1
        bne :+
        lda zt0
        cmp ztot
:       bcc @more
        jmp @built
@more:  jsr set_c
        jsr decode
        sta zt2
        cmp #16
        bcs @rep
        lda zt2
        sta zob
        ldy #0
        sta (zsrc),y
        inc zsrc
        bne @ln
        inc zsrc+1
        jmp @ln
@rep:   cmp #16
        bne @r17
        lda zsrc                        ; (16 : the previous length, there must be one)
        cmp #<LENS
        bne :+
        lda zsrc+1
        cmp #>LENS
        beq @f
:       lda #2
        jsr getbits
        lda zv
        clc
        adc #3
        tax
        lda zob
        jmp @put
@r17:   cmp #17
        bne @r18
        lda #3
        jsr getbits
        lda zv
        clc
        adc #3
        tax
        lda #0
        jmp @put
@r18:   lda #7
        jsr getbits
        lda zv
        clc
        adc #11
        tax
        lda #0
@put:   sta zob
        ldy #0
@p:     lda zob
        sta (zsrc),y
        inc zsrc
        bne :+
        inc zsrc+1
:       dex
        bne @p
        jmp @ln
@f:     jmp fail
@built: jsr set_l
        lda #<LENS
        sta zlp
        lda #>LENS
        sta zlp+1
        lda zlen
        sta zn
        lda zlen+1
        sta zn+1
        jsr construct
        jsr set_d
        clc
        lda #<LENS
        adc zlen
        sta zlp
        lda #>LENS
        adc zlen+1
        sta zlp+1
        lda zdist
        sta zn
        lda #0
        sta zn+1
        jmp construct
clord:  .byte 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15

codes:
@l:     jsr set_l
        jsr decode
        cpx #0
        bne @hi
        jsr outb                        ; a literal
        jmp @l
@hi:    cmp #0
        bne @len
        rts                             ; 256 : the end of the block
@len:   sec
        sbc #1
        cmp #29
        bcc :+
        jmp fail
:       tax
        lda lbl,x
        sta zlen
        lda lbh,x
        sta zlen+1
        lda lext,x
        jsr getbits
        clc
        lda zlen
        adc zv
        sta zlen
        lda zlen+1
        adc zv+1
        sta zlen+1
        jsr set_d
        jsr decode
        cmp #30
        bcs @f
        tax
        lda dbl,x
        sta zdist
        lda dbh,x
        sta zdist+1
        lda dext,x
        jsr getbits
        clc
        lda zdist
        adc zv
        sta zdist
        lda zdist+1
        adc zv+1
        sta zdist+1
        sec                             ; src = wp - dist (in the window)
        lda zwp
        sbc zdist
        sta zsrc
        lda zwp+1
        sbc zdist+1
        bcc @wr                         ; (below $0000 or below the window : + 32 KB)
        cmp #>WIN
        bcs @ok
@wr:    adc #$80
@ok:    sta zsrc+1
@cp:    ldy #0
        lda (zsrc),y
        inc zsrc
        bne :+
        inc zsrc+1
        ldx zsrc+1
        cpx #WINE
        bne :+
        ldx #>WIN
        stx zsrc+1
:       jsr outb
        lda zlen
        bne :+
        dec zlen+1
:       dec zlen
        lda zlen
        ora zlen+1
        bne @cp
        jmp @l
@f:     jmp fail
lbl:    .byte <3, <4, <5, <6, <7, <8, <9, <10, <11, <13, <15, <17, <19, <23, <27, <31
        .byte <35, <43, <51, <59, <67, <83, <99, <115, <131, <163, <195, <227, <258
lbh:    .byte 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
        .byte 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, >258
lext:   .byte 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0
dbl:    .byte <1, <2, <3, <4, <5, <7, <9, <13, <17, <25, <33, <49, <65, <97, <129, <193
        .byte <257, <385, <513, <769, <1025, <1537, <2049, <3073, <4097, <6145, <8193, <12289, <16385, <24577
dbh:    .byte >1, >2, >3, >4, >5, >7, >9, >13, >17, >25, >33, >49, >65, >97, >129, >193
        .byte >257, >385, >513, >769, >1025, >1537, >2049, >3073, >4097, >6145, >8193, >12289, >16385, >24577
dext:   .byte 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13

; ======================================================================================
; PNG rows : filters (the row above from the REU), the pixels
; ======================================================================================
png_byte:
        ldx zpst
        beq @flt
        dex
        beq @row
        rts                             ; (after the last row)
@flt:   cmp #5
        bcc :+
        jmp fail
:       sta zflt
        lda #0
        sta zcol
        sta zcol+1
        sta zj
        sta zpch
        sta zpi
        sta zcch
        sta zci
        lda #1
        sta zpst
        rts
@row:   sta zob                         ; x
        lda #0                          ; a, b, c
        sta za
        sta zfb
        sta zfc
        ldx zj
        lda zcol+1
        bne @hasa
        lda zcol
        cmp zbpp
        bcc @noa
@hasa:  lda RINGA,x
        sta za
        lda RINGC,x
        sta zfc
@noa:   lda zfrow
        bne @nob
        jsr prev_next
        sta zfb
@nob:   lda zfrow                       ; (the first row : c = 0 too)
        beq :+
        lda #0
        sta zfc
:       ldx zflt
        beq @f0
        dex
        beq @f1
        dex
        beq @f2
        dex
        beq @f3
        jsr paeth                       ; 4
        jmp @fa
@f1:    lda za
        jmp @fa
@f2:    lda zfb
        jmp @fa
@f3:    lda za
        clc
        adc zfb
        ror a
@fa:    clc
        adc zob
        sta zob
@f0:    ldx zj
        lda zob
        sta RINGA,x
        lda zfb
        sta RINGC,x
        inx
        cpx zbpp
        bne :+
        ldx #0
:       stx zj
        lda zob
        jsr cur_put
        lda zob
        jsr pix_byte
        inc zcol
        bne :+
        inc zcol+1
:       lda zcol
        cmp zrowb
        bne @x
        lda zcol+1
        cmp zrowb+1
        bne @x
        jsr cur_flush                   ; the end of the row
        lda zpvb
        ldx zcvb
        sta zcvb
        stx zpvb
        lda #0
        sta zfrow
        sta zpst
        jsr pix_rowend
@x:     rts

; Paeth : pa = |b - c|, pb = |a - c|, pc = |a + b - 2c|
paeth:  lda zfb
        sec
        sbc zfc
        bcs :+
        eor #$FF
        adc #1
:       sta zt0                         ; pa
        lda za
        sec
        sbc zfc
        bcs :+
        eor #$FF
        adc #1
:       sta zt1                         ; pb
        lda za                          ; pc (9 bit) : (a - c) + (b - c)
        sec
        sbc zfc
        sta zv
        lda #0
        sbc #0
        sta zv+1
        lda zfb
        sec
        sbc zfc
        sta zm
        lda #0
        sbc #0
        sta zm+1
        clc
        lda zv
        adc zm
        sta zv
        lda zv+1
        adc zm+1
        sta zv+1
        bpl :+
        lda #0
        sec
        sbc zv
        sta zv
        lda #0
        sbc zv+1
        sta zv+1
:       lda zt0                         ; pa <= pb && pa <= pc : a
        cmp zt1
        beq :+
        bcs @nb
:       lda zv+1
        bne @ra
        lda zt0
        cmp zv
        beq @ra
        bcs @nb
@ra:    lda za
        rts
@nb:    lda zv+1                        ; pb <= pc : b
        bne @rb
        lda zt1
        cmp zv
        beq @rb
        bcs @rc
@rb:    lda zfb
        rts
@rc:    lda zfc
        rts

prev_next:
        ldy zpi
        bne @h
        lda zpch
        sta zda+1
        lda #0
        sta zda
        lda zpvb
        sta zda+2
        lda #<PREVB
        ldx #>PREVB
        sty zdl
        ldy #1
        sty zdl+1
        sta zdc
        stx zdc+1
        ldy #$91
        jsr xfer
        ldy #0
@h:     lda PREVB,y
        iny
        sty zpi
        bne :+
        inc zpch
:       rts

cur_put:
        ldy zci
        sta CURB,y
        iny
        sty zci
        bne @x
        lda #0
        sta zdl
        lda #1
        sta zdl+1
        jsr cur_w
        inc zcch
@x:     rts
cur_flush:
        lda zci
        beq @x
        sta zdl
        lda #0
        sta zdl+1
        jmp cur_w
@x:     rts
cur_w:  lda zcch
        sta zda+1
        lda #0
        sta zda
        lda zcvb
        sta zda+2
        lda #<CURB
        sta zdc
        lda #>CURB
        sta zdc+1
        ldy #$90
        jmp xfer

; a reconstructed byte -> samples -> pixels (zr, zg, zb) -> scaler
pix_byte:
        ldx zpx+1                       ; (padding past the last pixel)
        cpx zw+1
        bne :+
        ldx zpx
        cpx zw
        beq @x
:       ldx zdep
        cpx #8
        beq @s8
        cpx #16
        beq @s16
        sta zsbyte                      ; 1, 2, 4 bits : MSB first
        lda #8
        sta zsh
@sb:    lda zsbyte                      ; the top zdep bits
        ldx zdep
        ldy #0
        sty zt0
@sbl:   asl a
        rol zt0
        dex
        bne @sbl
        sta zsbyte
        lda zt0
        jsr sample
        lda zpx+1                       ; (the row may end inside the byte)
        cmp zw+1
        bne :+
        lda zpx
        cmp zw
        beq @x
:       lda zsh
        sec
        sbc zdep
        sta zsh
        bne @sb
@x:     rts
@s16:   ldx zpar                        ; 16 bits : the high byte
        inc zpar
        lda zpar
        and #1
        sta zpar
        cpx #0
        bne @x
        txa
        lda zob
@s8:    jmp sample8

; a sample of zdep < 8 bits : grey (scaled) or a palette index
sample: ldx zct
        bne @pal
        ldx zdep
        cpx #4
        beq @g4
        cpx #2
        beq @g2
        cmp #0                          ; 1 bit
        beq @g
        lda #255
        bne @g
@g2:    tax
        lda g2tab,x
        jmp @g
@g4:    asl a
        asl a
        asl a
        asl a
        sta zt0
        lsr a
        lsr a
        lsr a
        lsr a
        ora zt0
@g:     sta zr
        sta zg
        sta zb
        jmp put_px
@pal:   tax
        lda PR,x
        sta zr
        lda PG,x
        sta zg
        lda PB,x
        sta zb
        jmp put_px
g2tab:  .byte 0, 85, 170, 255

; an 8-bit sample : collect the channels
sample8:
        ldx zk
        sta zc0,x
        inx
        cpx zchn
        beq :+
        stx zk
        rts
:       lda #0
        sta zk
        ldx zct
        beq @grey
        cpx #3
        beq @pal
        cpx #4
        beq @ga
        lda zc0                         ; 2, 6 : RGB (A)
        sta zr
        lda zc1
        sta zg
        lda zc2
        sta zb
        cpx #6
        bne put_px
        lda zc3
        jmp @alpha
@grey:  lda zc0
        sta zr
        sta zg
        sta zb
        jmp put_px
@pal:   ldx zc0
        lda PR,x
        sta zr
        lda PG,x
        sta zg
        lda PB,x
        sta zb
        jmp put_px
@ga:    lda zc0
        sta zr
        sta zg
        sta zb
        lda zc1
@alpha: eor #$FF                        ; over white : c + ((255 - c) * (255 - a)) >> 8
        sta zt2
        ldx #2
@al:    lda zr,x
        eor #$FF
        jsr mul8                        ; zv = A * zt2
        clc
        lda zv+1
        adc zr,x
        sta zr,x
        dex
        bpl @al
        jmp put_px

; zv = A * zt2 (8 x 8 -> 16, keeps X, zt2)
mul8:   sta zt0
        lda #0
        sta zv
        sta zv+1
        ldy #8
@m:     asl zv
        rol zv+1
        asl zt0
        bcc @n
        clc
        lda zv
        adc zt2
        sta zv
        lda zv+1
        adc #0
        sta zv+1
@n:     dey
        bne @m
        rts

; a pixel (zr, zg, zb) into the scaler's column ; the next column
put_px: inc zpx
        bne :+
        inc zpx+1
:       ldx zox
        clc
        lda SR0,x
        adc zr
        sta SR0,x
        bcc :+
        inc SR1,x
        bne :+
        inc SR2,x
:       clc
        lda SG0,x
        adc zg
        sta SG0,x
        bcc :+
        inc SG1,x
        bne :+
        inc SG2,x
:       clc
        lda SB0,x
        adc zb
        sta SB0,x
        bcc :+
        inc SB1,x
        bne :+
        inc SB2,x
:       inc SC0,x
        bne :+
        inc SC1,x
:       clc                             ; e += ow ; e >= W : e -= W, the next column
        lda zex
        adc zow
        sta zex
        bcc :+
        inc zex+1
:       lda zex
        cmp zw
        lda zex+1
        sbc zw+1
        bcc @x
        sta zex+1
        lda zex
        sec
        sbc zw
        sta zex
        inc zox
@x:     rts

; the end of a PNG row : the next output row when it is complete
pix_rowend:
        lda #0
        sta zox
        sta zex
        sta zex+1
        sta zk
        sta zpar
        sta zpx
        sta zpx+1
        inc zyin
        bne :+
        inc zyin+1
:       clc
        lda zey
        adc zoh
        sta zey
        bcc :+
        inc zey+1
:       lda zey
        cmp zh
        lda zey+1
        sbc zh+1
        bcc @x
        sta zey+1
        lda zey
        sec
        sbc zh
        sta zey
        jsr emit_row
        inc zoy
        lda zyin                        ; the last row : done
        cmp zh
        bne @x
        lda zyin+1
        cmp zh+1
        bne @x
        lda #2
        sta zpst
@x:     rts

; ======================================================================================
; an output row : average, dither, pack, into the slot
; ======================================================================================
emit_row:
        lda #0
        sta zdx
@px:    ldx zdx
        lda SC0,x                       ; divisor : the count
        sta zdv
        lda SC1,x
        sta zdv+1
        lda SR0,x
        ldy SR1,x
        lda SR2,x
        sta zt2
        lda SR0,x
        sty zt1
        jsr avg
        sta zvr
        ldx zdx
        lda SG1,x
        sta zt1
        lda SG2,x
        sta zt2
        lda SG0,x
        jsr avg
        sta zvg
        ldx zdx
        lda SB1,x
        sta zt1
        lda SB2,x
        sta zt2
        lda SB0,x
        jsr avg
        sta zvb
        jsr dither                      ; -> A = colour 0..15
        sta zt0
        lda zdx                         ; (the Upic's order : the left pixel in the low nibble)
        lsr a
        tax
        bcs @hi
        lda zt0
        sta ROWB,x
        jmp @nx
@hi:    lda zt0
        asl a
        asl a
        asl a
        asl a
        ora ROWB,x
        sta ROWB,x
@nx:    inc zdx
        lda zdx
        cmp zow
        bne @px
        lda zoy                         ; the row into the slot : zoy * stride
        sta zt2
        lda zstr
        jsr mul8
        lda zv+1
        ldy zv
        jsr slot_at
        lda #<ROWB
        ldx #>ROWB
        ldy zstr
        jsr stashn
        jsr clr_acc
        ldx #0                          ; the errors : next -> this row, next = 0
@e:     lda ENRL,x
        sta ECRL,x
        lda ENRH,x
        sta ECRH,x
        lda ENGL,x
        sta ECGL,x
        lda ENGH,x
        sta ECGH,x
        lda ENBL,x
        sta ECBL,x
        lda ENBH,x
        sta ECBH,x
        lda #0
        sta ENRL,x
        sta ENRH,x
        sta ENGL,x
        sta ENGH,x
        sta ENBL,x
        sta ENBH,x
        inx
        cpx #MAXW+2
        bne @e
        rts

; A, zt1, zt2 = sum (24 bit), zdv = count -> A = (sum + count / 2) / count
avg:    sta zq
        lda zt1
        sta zq+1
        lda zt2
        sta zq+2
        lda zdv+1
        lsr a
        sta zhh
        lda zdv
        ror a
        clc
        adc zq
        sta zq
        lda zhh
        adc zq+1
        sta zq+1
        bcc :+
        inc zq+2
:       lda zdv+1                       ; (a count of 1 : the sum itself)
        bne @dv
        lda zdv
        cmp #1
        bne @dv
        lda zq
        rts
@dv:    lda zq+1                        ; the average < 256 : sum < count * 256, 8 quotient bits
        sta zrm
        lda zq+2
        sta zrm+1
        ldx #8
@l:     asl zq
        rol zrm
        rol zrm+1
        bcs @s                          ; (17 bits : always >= the divisor)
        lda zrm
        cmp zdv
        lda zrm+1
        sbc zdv+1
        bcc @n
@s:     lda zrm
        sbc zdv
        sta zrm
        lda zrm+1
        sbc zdv+1
        sta zrm+1
        inc zq
@n:     dex
        bne @l
        lda zq
        rts

; Floyd-Steinberg at column zdx : zvr / zvg / zvb + error -> the colour of the LUT, its error spread
dither: lda zvr                         ; (errors at x + 1)
        sta zt0
        ldx zdx
        inx
        lda ECRL,x
        ldy ECRH,x
        jsr addclamp
        sta zvr
        lda zvg
        sta zt0
        ldx zdx
        inx
        lda ECGL,x
        ldy ECGH,x
        jsr addclamp
        sta zvg
        lda zvb
        sta zt0
        ldx zdx
        inx
        lda ECBL,x
        ldy ECBH,x
        jsr addclamp
        sta zvb
        lda zvr                         ; LUT[r / 16][g / 16 * 16 + b / 16]
        lsr a
        lsr a
        lsr a
        lsr a
        clc
        adc #>LUT
        sta zlpt+1
        lda #0
        sta zlpt
        lda zvb
        lsr a
        lsr a
        lsr a
        lsr a
        sta zt0
        lda zvg
        and #$F0
        ora zt0
        tay
        lda (zlpt),y
        sta zbi
        tax                             ; the errors (value - colour) spread : 7 right, 3 / 5 / 1 below
        lda zvr
        ldy pal_r,x
        jsr errs
        SPREAD ECRL, ECRH, ENRL, ENRH
        ldx zbi
        lda zvg
        ldy pal_g,x
        jsr errs
        SPREAD ECGL, ECGH, ENGL, ENGH
        ldx zbi
        lda zvb
        ldy pal_b,x
        jsr errs
        SPREAD ECBL, ECBH, ENBL, ENBH
        lda zbi
        rts

; the nearest colour to zvr, zvg, zvb : the smallest sum of (d / 2) ^ 2, the first on a tie -> zbi
nearest:
        lda #$FF
        sta zbd
        sta zbd+1
        ldx #0
@k:     lda zvr
        sec
        sbc pal_r,x
        bcs :+
        eor #$FF
        adc #1
:       tay
        lda SQL,y
        sta zsum
        lda SQH,y
        sta zsum+1
        lda zvg
        sec
        sbc pal_g,x
        bcs :+
        eor #$FF
        adc #1
:       tay
        clc
        lda SQL,y
        adc zsum
        sta zsum
        lda SQH,y
        adc zsum+1
        sta zsum+1
        lda zvb
        sec
        sbc pal_b,x
        bcs :+
        eor #$FF
        adc #1
:       tay
        clc
        lda SQL,y
        adc zsum
        sta zsum
        lda SQH,y
        adc zsum+1
        sta zsum+1
        lda zsum
        cmp zbd
        lda zsum+1
        sbc zbd+1
        bcs @nk
        lda zsum
        sta zbd
        lda zsum+1
        sta zbd+1
        stx zbi
@nk:    inx
        cpx #16
        bne @k
        rts

; the LUT : for r, g, b = 0..15 the colour nearest to (r * 17, g * 17, b * 17)
mk_lut: lda #>LUT
        sta zlpt+1
        lda #0
        sta zlpt
        sta zt2                         ; r
@r:     lda zt2
        jsr x17
        sta zvr
        ldy #0                          ; g * 16 + b
@gb:    tya
        lsr a
        lsr a
        lsr a
        lsr a
        jsr x17
        sta zvg
        tya
        and #15
        jsr x17
        sta zvb
        sty zt1
        jsr nearest
        ldy zt1
        lda zbi
        sta (zlpt),y
        iny
        bne @gb
        inc zlpt+1
        inc zt2
        lda zt2
        cmp #16
        bne @r
        lda #1
        sta zlut
        rts
x17:    sta zt0                         ; A * 17
        asl a
        asl a
        asl a
        asl a
        ora zt0
        rts

; A = value, Y = the colour's value -> zerr = A - Y, ze3, ze5, ze7
errs:   sty zt0
        sec
        sbc zt0
        sta zerr
        lda #0
        sbc #0
        sta zerr+1
        lda zerr
        asl a
        sta ze2
        lda zerr+1
        rol a
        sta ze2+1
        clc
        lda ze2
        adc zerr
        sta ze3
        lda ze2+1
        adc zerr+1
        sta ze3+1
        asl ze2
        rol ze2+1
        clc
        lda ze2
        adc zerr
        sta ze5
        lda ze2+1
        adc zerr+1
        sta ze5+1
        clc
        lda ze2
        adc ze3
        sta ze7
        lda ze2+1
        adc ze3+1
        sta ze7+1
        rts

; zt0 + (A/Y >> 4) (signed, the shift rounds down) -> A, clamped to 0..255
addclamp:
        sta zt1
        sty zt2
        ldx #4
@s:     lda zt2
        cmp #$80
        ror zt2
        ror zt1
        dex
        bne @s
        clc
        lda zt1
        adc zt0
        sta zt1
        lda zt2
        adc #0
        beq @ok
        bmi @z
        lda #255
        rts
@z:     lda #0
        rts
@ok:    lda zt1
        rts

pal_r:  .byte $00, $FF, $68, $70, $6F, $58, $35, $B8, $6F, $43, $9A, $44, $6C, $9A, $6C, $95
pal_g:  .byte $00, $FF, $37, $A4, $3D, $8D, $28, $C7, $4F, $39, $67, $44, $6C, $D2, $5E, $95
pal_b:  .byte $00, $FF, $2B, $B2, $86, $43, $79, $6F, $25, $00, $59, $44, $6C, $84, $B5, $95

; ======================================================================================
; Before a save (PARAM+1 = 1) : every image slot with a picture file (PNG / JPEG as read or inserted) gets its RTF shape text
; (the form the classic's reader takes, tools/imgtest/mkrtf.py), written after the last picture in the raw area ; its
; place and length into the slot header +9 (3) / +12 (3) (length 0 : none). The classic copies it into the RTF and puts
; the side in : the bytes 1, 2, 3 stand for \shpwr, \shpwrk, posh (from the paragraph's alignment). Size as shown :
; 1 px = 24 twips (an image line of 10 px is a 12 pt line). C64 pictures : not yet (a PNG encoder, later).
; ======================================================================================
OUTB    = $1C00                 ; the text being written, 256
zout    = $D8                   ; the raw area write offset (3)
zt3     = $DB                   ; the shape's text start (3)
zop     = $DE                   ; OUTB index
zhc     = $DF                   ; hex : bytes on this line
zv16    = $E0                   ; a number to print (16 bit)
zpd     = $E2                   ; a digit printed (no leading zeros)
zblp    = $E3                   ; 0 : png, 1 : jpeg
zbig    = $E4                   ; the size to print : w, h (as shown)
zbih    = $E5
zenc    = $E6                   ; 1 : the PNG is made from the slot (C64 pictures)
zc32    = $E7                   ; CRC-32 (4)
zs1     = $EB                   ; Adler-32 : s1, s2 (16 bit each)
zs2     = $ED
zad     = $EF                   ; Adler on
zry     = $F0                   ; rows left
zsx2    = $F2                   ; sv_pb : X, Y
zsy2    = $F3
zpbv    = $F4
zrx     = $F1                   ; byte in the row

sv_prep:
        lda #0
        sta zout
        sta zout+1
        sta zout+2
        sta zslot
@p1:    jsr sv_hdr                      ; the end of the pictures : max(offset + length)
        bcc @n1
        clc
        lda HDR+1
        adc HDR+4
        tax
        lda HDR+2
        adc HDR+5
        tay
        lda HDR+3
        adc HDR+6
        cmp zout+2
        bcc @n1
        bne @s1
        cpy zout+1
        bcc @n1
        bne @s1
        cpx zout
        bcc @n1
@s1:    sta zout+2
        sty zout+1
        stx zout
@n1:    inc zslot
        lda zslot
        cmp #NSLOT
        bne @p1
        lda #0
        sta zslot
@p2:    jsr sv_hdr
        lda #0
        ldx #5
@z:     sta HDR+9,x
        dex
        bpl @z
        bcc @w
        jsr sv_one
@w:     lda #>(HDR_OFS+9)
        ldy #<(HDR_OFS+9)
        jsr slot_at
        lda #<(HDR+9)
        ldx #>(HDR+9)
        ldy #6
        jsr stashn
        inc zslot
        lda zslot
        cmp #NSLOT
        bne @p2
        rts

; the header of slot zslot -> HDR ; C = 1 : a picture file (state 1..3, a length)
sv_hdr: lda #>(HDR_OFS)
        ldy #<(HDR_OFS)
        jsr slot_at
        lda #<HDR
        ldx #>HDR
        ldy #9
        jsr fetchn
        lda HDR
        beq @no
        cmp #4
        bcs @no
        lda HDR+4
        ora HDR+5
        ora HDR+6
        beq @no
        sec
        rts
@no:    clc
        rts

; the raw stream from the slot's picture (offset HDR+1, length HDR+4)
sv_raw: lda HDR+1
        sta zraw
        lda HDR+2
        sta zraw+1
        lda HDR+3
        clc
        adc #$20
        adc zpb
        sta zraw+2
        lda HDR+4
        sta zrem
        lda HDR+5
        sta zrem+1
        lda HDR+6
        sta zrem+2
        lda #0
        sta zinp
        rts

; one slot's shape text (HDR+9.. : its place and length)
sv_one: lda HDR+5                       ; (2 bytes at least : the signature)
        ora HDR+6
        bne :+
        lda HDR+4
        cmp #2
        bcc @r
:       jsr sv_raw
        lda #0
        sta zenc
        jsr rdb
        cmp #$89
        beq @png
        cmp #$FF
        bne @enc
        jsr rdb
        cmp #$D8
        bne @enc
        lda #1
        bne @bl
@enc:   lda HDR                         ; another file (a C64 picture), decoded : a PNG of the slot
        cmp #2
        bne @r
        lda HDR+7
        beq @r
        inc zenc
@png:   lda #0
        beq @bl
@r:     rts
@big:   lda zenc                        ; no room for the file in hex (a big photo) : the picture as shown, a PNG of the slot
        bne @r                          ; (about 8 KB : counted as 16 KB here)
        lda HDR
        cmp #2
        bne @r
        lda HDR+7
        beq @r
        inc zenc
        lda #0
        sta HDR+4
        sta HDR+6
        lda #$40
        sta HDR+5
        lda #0
@bl:    sta zblp
        lda HDR+4                       ; room : the text is about 2 x the length + 400 ; the raw area is 2 MB
        asl a
        lda HDR+5
        rol a
        tax
        lda HDR+6
        rol a
        tay                             ; Y:X = 2 x length / 256
        txa
        sec                             ; + 2 pages
        adc zout+1
        tax
        tya
        adc zout+2
        bcs @big
        cmp #$20
        bcs @big
        inx                             ; (+1 more page)
        bne :+
        cmp #$1F
        bcs @big
:       lda zout                        ; the start
        sta zt3
        sta HDR+9
        lda zout+1
        sta zt3+1
        sta HDR+10
        lda zout+2
        sta zt3+2
        sta HDR+11
        lda HDR+7                       ; the size as shown (not decoded : the largest box)
        ldx HDR+8
        ldy HDR
        cpy #2
        bne :+
        cmp #0
        bne :++
:       lda #MAXW
        ldx #MAXH
:       sta zbig
        stx zbih
        lda #0
        sta zop
        ldx #<sv_t1
        ldy #>sv_t1
        jsr sv_tmpl
        lda #0                          ; the picture in hex, 32 bytes a line
        sta zhc
        lda zenc
        beq :+
        jsr sv_enc
        jmp @end
:       jsr sv_raw
@hx:    lda zrem
        ora zrem+1
        ora zrem+2
        beq @end
        jsr rdb
        jsr sv_hx
        jmp @hx
@end:   ldx #<sv_t2
        ldy #>sv_t2
        jsr sv_tmpl
        jsr sv_flush
        sec                             ; the length = zout - start
        lda zout
        sbc zt3
        sta HDR+12
        lda zout+1
        sbc zt3+1
        sta HDR+13
        lda zout+2
        sbc zt3+2
        sta HDR+14
@x:     rts

; A -> two hex digits in the text (a new line every 32 bytes ; keeps Y)
sv_hx:  pha
        lda zhc
        bne :+
        lda #10
        jsr sv_put
        lda #32
        sta zhc
:       dec zhc
        pla
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        tax
        lda hexd,x
        jsr sv_put
        pla
        and #15
        tax
        lda hexd,x
        jmp sv_put

; ---- the slot as a PNG (4-bit palette, the 16 colours ; zlib "stored" : no compression), straight into the text in hex
sv_enc: lda #0
        sta zad
        tax                             ; signature, IHDR length and type
@s:     lda png_h,x
        cpx #12
        bne :+
        jsr crc_0                       ; (the CRC from the chunk type on)
        lda png_h,x
:       jsr sv_pb
        inx
        cpx #16
        bne @s
        lda #0                          ; width, height (32 bit, big end)
        jsr sv_pb
        jsr sv_pb
        jsr sv_pb
        lda HDR+7
        jsr sv_pb
        lda #0
        jsr sv_pb
        jsr sv_pb
        jsr sv_pb
        lda HDR+8
        jsr sv_pb
        ldx #0                          ; depth 4, palette, deflate, filter 0, no interlace
@i:     lda png_i,x
        jsr sv_pb
        inx
        cpx #5
        bne @i
        jsr crc_out
        ldx #0                          ; PLTE : 48
@p0:    lda png_p,x
        cpx #4
        bne :+
        jsr crc_0
        lda png_p,x
:       jsr sv_pb
        inx
        cpx #8
        bne @p0
        ldx #0
@p:     lda pal_r,x
        jsr sv_pb
        lda pal_g,x
        jsr sv_pb
        lda pal_b,x
        jsr sv_pb
        inx
        cpx #16
        bne @p
        jsr crc_out
        lda HDR+7                       ; stride (w + 1) / 2, n = h * (stride + 1)
        clc
        adc #1
        lsr a
        sta zstr
        lda #0
        sta zq
        sta zq+1
        ldx HDR+8
@m:     lda zq
        sec                             ; (+ stride + 1)
        adc zstr
        sta zq
        bcc :+
        inc zq+1
:       dex
        bne @m
        lda #0                          ; IDAT length = n + 11 (zlib 2, stored block 5, Adler 4)
        jsr sv_pb
        jsr sv_pb
        lda zq
        clc
        adc #11
        pha
        lda zq+1
        adc #0
        jsr sv_pb
        pla
        jsr sv_pb
        jsr crc_0
        ldx #0
@t:     lda png_d,x                     ; "IDAT", zlib $78 $01, the final stored block
        jsr sv_pb
        inx
        cpx #7
        bne @t
        lda zq                          ; LEN, NLEN (little end)
        jsr sv_pb
        lda zq+1
        jsr sv_pb
        lda zq
        eor #$FF
        jsr sv_pb
        lda zq+1
        eor #$FF
        jsr sv_pb
        lda #1                          ; Adler-32 = 1
        sta zs1
        lda #0
        sta zs1+1
        sta zs2
        sta zs2+1
        inc zad
        lda #0
        sta zoy
        lda HDR+8
        sta zry
@row:   lda #0                          ; filter 0, then the row (the left pixel in the high nibble)
        jsr sv_pb
        lda zoy                         ; the row from the slot : + y * stride
        sta zq
        lda #0
        sta zq+1
        ldx zstr
        lda #0
        sta zv16
        sta zv16+1
@mr:    clc
        lda zv16
        adc zq
        sta zv16
        lda zv16+1
        adc #0
        sta zv16+1
        dex
        bne @mr
        lda zv16+1
        ldy zv16
        jsr slot_at
        lda #<ROWB
        ldx #>ROWB
        ldy zstr
        jsr fetchn
        lda #0
        sta zrx
@b:     ldx zrx
        lda ROWB,x
        asl a                           ; swap the nibbles
        adc #$80
        rol a
        asl a
        adc #$80
        rol a
        jsr sv_pb
        inc zrx
        lda zrx
        cmp zstr
        bne @b
        inc zoy
        dec zry
        bne @row
        lda #0
        sta zad
        lda zs2+1                       ; Adler-32 (big end), the CRC, IEND
        jsr sv_pb
        lda zs2
        jsr sv_pb
        lda zs1+1
        jsr sv_pb
        lda zs1
        jsr sv_pb
        jsr crc_out
        ldx #0
@e:     lda png_e,x
        jsr sv_pb
        inx
        cpx #12
        bne @e
        rts

; A -> the PNG : the CRC (and the Adler sum while zad), then hex (keeps A, X, Y)
sv_pb:  stx zsx2
        sty zsy2
        sta zpbv
        pha
        eor zc32                        ; CRC-32 (reflected, $EDB88320), a bit at a time
        sta zc32
        ldy #8
@c:     lsr zc32+3
        ror zc32+2
        ror zc32+1
        ror zc32
        bcc @n
        lda zc32+3
        eor #$ED
        sta zc32+3
        lda zc32+2
        eor #$B8
        sta zc32+2
        lda zc32+1
        eor #$83
        sta zc32+1
        lda zc32
        eor #$20
        sta zc32
@n:     dey
        bne @c
        pla
        pha
        ldy zad
        beq @h
        clc                             ; s1 = (s1 + b) mod 65521, s2 = (s2 + s1) mod 65521
        adc zs1
        sta zs1
        bcc :+
        inc zs1+1
        bne :+
        jsr ad_s1w                      ; (past 65535 : + 15)
:       jsr ad_s1m
        clc
        lda zs2
        adc zs1
        sta zs2
        lda zs2+1
        adc zs1+1
        sta zs2+1
        bcc :+
        lda zs2                         ; (past 65535 : + 15, then mod)
        adc #14                         ; (C = 1 : + 15)
        sta zs2
        bcc :+
        inc zs2+1
:       lda zs2+1                       ; >= 65521 : - 65521
        cmp #$FF
        bcc @h
        lda zs2
        cmp #$F1
        bcc @h
        sbc #$F1
        sta zs2
        lda #0
        sta zs2+1
@h:     pla
        jsr sv_hx
        ldx zsx2
        ldy zsy2
        lda zpbv
        rts
ad_s1w: lda zs1
        clc
        adc #15
        sta zs1
        rts
ad_s1m: lda zs1+1
        cmp #$FF
        bcc :+
        lda zs1
        cmp #$F1
        bcc :+
        sbc #$F1
        sta zs1
        lda #0
        sta zs1+1
:       rts

; the CRC from here : $FFFFFFFF ; out : its complement, big end
crc_0:  pha
        lda #$FF
        sta zc32
        sta zc32+1
        sta zc32+2
        sta zc32+3
        pla
        rts
crc_out:
        lda zc32+3
        eor #$FF
        pha
        lda zc32+2
        eor #$FF
        pha
        lda zc32+1
        eor #$FF
        pha
        lda zc32
        eor #$FF
        pha
        pla                             ; (the bytes go through sv_pb : the CRC changes, it is out already)
        sta zt0
        pla
        sta zt1
        pla
        sta zt2
        pla
        jsr sv_pb
        lda zt2
        jsr sv_pb
        lda zt1
        jsr sv_pb
        lda zt0
        jmp sv_pb

png_h:  .byte $89, "PNG", $0D, $0A, $1A, $0A, 0, 0, 0, 13, "IHDR"
png_i:  .byte 4, 3, 0, 0, 0
png_p:  .byte 0, 0, 0, 48, "PLTE"
png_d:  .byte "IDAT", $78, $01, $01
png_e:  .byte 0, 0, 0, 0, "IEND", $AE, $42, $60, $82

; a template (Y:X) : 4 / 5 the width / height in twips, 6 the blip name, 0 the end ; other bytes as they are
sv_tmpl:
        stx zp0
        sty zp0+1
@l:     ldy #0
        lda (zp0),y
        beq @x
        inc zp0
        bne :+
        inc zp0+1
:       cmp #4
        beq @w
        cmp #5
        beq @h
        cmp #6
        beq @b
        jsr sv_put
        jmp @l
@w:     lda zbig
        jsr sv_tw
        jmp @l
@h:     lda zbih
        jsr sv_tw
        jmp @l
@b:     ldx #0                          ; png / jpeg
        lda zblp
        beq @bn
        ldx #4
@bn:    lda blips,x
        beq @l
        jsr sv_put
        inx
        bne @bn
@x:     rts

; A px -> A * 24 twips, printed
sv_tw:  sta zv16                        ; x 24 = x 8 + x 16
        lda #0
        sta zv16+1
        asl zv16
        rol zv16+1
        asl zv16
        rol zv16+1
        asl zv16
        rol zv16+1
        lda zv16                        ; x 8 -> x 24 : + 2 x (x 8)
        sta zt0
        lda zv16+1
        sta zt1
        asl zt0
        rol zt1
        clc
        lda zv16
        adc zt0
        sta zv16
        lda zv16+1
        adc zt1
        sta zv16+1
        lda #0
        sta zpd
        ldx #3                          ; 10000 is never needed (<= 3840)
@d:     ldy #'0'
@s:     lda zv16
        sec
        sbc dec_l,x
        sta zt0
        lda zv16+1
        sbc dec_h,x
        bcc @o
        sta zv16+1
        lda zt0
        sta zv16
        iny
        bne @s
@o:     cpy #'0'
        bne @p
        lda zpd
        beq @nx
@p:     tya
        jsr sv_put
        inc zpd
@nx:    dex
        bpl @d
        lda zpd
        bne :+
        lda #'0'
        jmp sv_put
:       rts

; A -> the text (keeps X, Y)
sv_put: sty zsy
        ldy zop
        sta OUTB,y
        inc zop
        ldy zsy
        lda zop
        bne :+
        jsr sv_flush
:       rts

; OUTB (zop bytes, 0 : 256) -> the raw area at zout ; zout += n
sv_flush:
        stx zsx
        sty zsy
        lda zout
        sta zda
        lda zout+1
        sta zda+1
        lda zout+2
        clc
        adc #$20
        adc zpb
        sta zda+2
        lda #<OUTB
        sta zdc
        lda #>OUTB
        sta zdc+1
        lda zop
        sta zdl
        lda #0
        sta zdl+1
        lda zop
        bne :+
        inc zdl+1
:       ldy #$90
        jsr xfer
        lda zop                         ; zout += n (0 : 256)
        bne @n
        inc zout+1
        bne @d
        inc zout+2
        bne @d
@n:     clc
        adc zout
        sta zout
        bcc @d
        inc zout+1
        bne @d
        inc zout+2
@d:     lda #0
        sta zop
        ldx zsx
        ldy zsy
        rts

dec_l:  .byte <1, <10, <100, <1000
dec_h:  .byte >1, >10, >100, >1000
hexd:   .byte "0123456789abcdef"
blips:  .byte "png", 0, "jpeg", 0
sv_t1:  .byte "{\shp{\*\shpinst\shpleft0\shptop0\shpright", 4, "\shpbottom", 5
        .byte "\shpfhdr0\shpbxcolumn\shpbxignore\shpbypara\shpwr", 1, "\shpwrk", 2, "\shpfblwtxt0\shpz0"
        .byte "{\sp{\sn shapeType}{\sv 75}}{\sp{\sn posrelh}{\sv 2}}{\sp{\sn posh}{\sv ", 3, "}}"
        .byte "{\sp{\sn pib}{\sv {\pict\", 6
        .byte "blip\picwgoal", 4, "\pichgoal", 5, 0
sv_t2:  .byte "}}}}{\shprslt{\*\do\dobxcolumn\dobypara}}}", 0

; ======================================================================================
; JPEG : baseline (SOF0 / SOF1), Huffman, 8-bit ; 1 or 3 components, H / V 1 or 2 (4:4:4, 4:2:2, 4:2:0) ; restart markers.
; The integer model : ref.py jpeg_rgb (IJG "ifast" IDCT, every step 16 bits ; the chroma by the nearest sample).
; A big picture (W >= 8 ow and H >= 8 oh) : only the DC of each block, a pixel each (fast, a small plane).
; Progressive / arithmetic / 12-bit : not read (state 3). Planes : one MCU row a component, $5400-$CFFF.
; ======================================================================================
JQT     = $1000                 ; quantisation table t : + t * 128 : lo 64, hi 64 (zigzag order, AAN prescaled)
JHB     = $1200                 ; Huffman table t (0 DC0, 1 DC1, 2 AC0, 3 AC1) : + t * 64 : bound lo 16, hi 16, delta 16
JCBG    = $1340                 ; G : 0.344 (Cb - 128) + 64, 0.714 (Cr - 128) + 128
JCRG    = $1440
JBLKL   = $1800                 ; the block (natural order), the IDCT workspace
JBLKH   = $1840
JWSL    = $1880
JWSH    = $18C0
JCRRL   = $1C00                 ; R : 1.402 (Cr - 128), B : 1.772 (Cb - 128) (16 bit)
JCRRH   = $1D00
JCBBL   = $1E00
JCBBH   = $1F00
JHV     = $5000                 ; Huffman values, t * 256
JPL     = $5400                 ; the planes
JPLE    = $D0
jbuf    = $15                   ; bit reader : byte, bits left, a marker met
jbn     = $16
jmark   = $17
jdc     = $18                   ; 1 : DC only
jcode   = $19
jl      = $1B
jk      = $1C
jrs     = $1D
jv      = $1E
jmx     = $20                   ; MCUs across, down ; this one
jmy     = $22
jcx     = $24
jci     = $26
IV      = $2A                   ; IDCT : the 8 inputs / outputs (16 bit) ; the pixel pointers in the output phase
jp0     = $2A
jp1     = $2C
jp2     = $2E
ja      = $3A                   ; a segment's bytes left ; multiply : a, b, result
jb      = $3C
jr      = $3E
jt1     = $40
IO      = $45                   ; t7, t11, z5, t10, t12, t6, t5, t4
jt2     = $55
jt3     = $56
jy      = $5B
jt4     = $5C
jhb     = $5D
jnc     = $5E
IE      = $D8                   ; t0 .. t3
IA      = $E0                   ; t10 .. t13
IZ      = $E8                   ; z10 .. z13
jhvp    = $F0                   ; the Huffman values of the table
jp      = $F2                   ; the block's place in its plane
mcx     = $F5                   ; x * c >> 8 : x (24), the sum (24), c (16)
mcs     = $F8
mcc     = $FB

jpeg:   jsr rdb
        cmp #$D8
        beq :+
        jmp fail
:       lda #0
        sta jdri
        sta jdri+1
        sta jnc
        sta jmark
        jsr j_tabs
@mk:    jsr rdb                         ; the next marker
        cmp #$FF
        bne @mk
@ff:    jsr rdb
        cmp #$FF
        beq @ff
        cmp #$D8
        beq @mk
        cmp #$01
        beq @mk
        cmp #$D9
        beq @bad
        tax
        and #$F8
        cmp #$D0
        beq @mk
        stx jt1
        jsr rdb                         ; the segment length - 2
        sta ja+1
        jsr rdb
        sec
        sbc #2
        sta ja
        bcs :+
        dec ja+1
:       lda jt1
        cmp #$C0
        beq @sof
        cmp #$C1
        beq @sof
        cmp #$C4
        beq @dht
        cmp #$DB
        beq @dqt
        cmp #$DD
        beq @dri
        cmp #$DA
        beq @sos
        cmp #$C8
        beq @sk
        cmp #$CC
        beq @sk
        and #$F0
        cmp #$C0
        beq @bad                        ; (progressive, lossless, arithmetic)
@sk:    jsr jskip
        jmp @mk
@bad:   jmp fail
@sof:   jsr j_sof
        jmp @mk
@dht:   jsr j_dht
        jmp @mk
@dqt:   jsr j_dqt
        jmp @mk
@dri:   jsr jrd
        sta jdri+1
        jsr jrd
        sta jdri
        jsr jskip
        jmp @mk
@sos:   jmp j_sos

; a byte of the segment
jrd:    jsr rdb
        pha
        lda ja
        bne :+
        dec ja+1
:       dec ja
        pla
        rts
jskip:  lda ja
        ora ja+1
        beq :+
        jsr jrd
        jmp jskip
:       rts

j_sof:  jsr jrd
        cmp #8
        bne @bad
        jsr jrd
        sta zh+1
        jsr jrd
        sta zh
        jsr jrd
        sta zw+1
        jsr jrd
        sta zw
        ora zw+1
        beq @bad
        lda zh
        ora zh+1
        beq @bad
        jsr jrd
        sta jnc
        cmp #1
        beq :+
        cmp #3
        bne @bad
:       ldx #0
@c:     jsr jrd
        sta jcid,x
        jsr jrd
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        sta jch,x
        pla
        and #15
        sta jcv,x
        jsr jrd
        and #3
        sta jctq,x
        lda jnc
        cmp #1
        bne :+
        lda #1
        sta jch
        sta jcv
:       lda jch,x                       ; H, V : 1 or 2
        beq @bad
        cmp #3
        bcs @bad
        lda jcv,x
        beq @bad
        cmp #3
        bcs @bad
        inx
        cpx jnc
        bne @c
        jmp jskip
@bad:   jmp fail

j_dqt:  lda ja
        ora ja+1
        bne :+
        rts
:       jsr jrd
        cmp #4
        bcs @bad                        ; (16-bit tables)
        lsr a                           ; t * 128 -> X
        ror a
        sta jt2
        lda #0
        sta jk
@q:     jsr jrd                         ; (q * aan[zz[k]] + 2048) >> 12
        sta jt3
        ldx jk
        lda #0
        sta dq_p
        sta dq_p+1
        sta dq_p+2
        ldy #8
@m:     asl dq_p
        rol dq_p+1
        rol dq_p+2
        asl jt3
        bcc @n
        clc
        lda dq_p
        adc aanzl,x
        sta dq_p
        lda dq_p+1
        adc aanzh,x
        sta dq_p+1
        bcc @n
        inc dq_p+2
@n:     dey
        bne @m
        clc
        lda dq_p+1
        adc #>2048
        sta dq_p+1
        bcc :+
        inc dq_p+2
:       lda dq_p+1                      ; >> 12
        lsr dq_p+2
        ror a
        lsr dq_p+2
        ror a
        lsr dq_p+2
        ror a
        lsr dq_p+2
        ror a
        pha
        txa
        ora jt2
        tax
        pla
        sta JQT,x
        lda dq_p+2
        sta JQT+64,x
        inc jk
        lda jk
        cmp #64
        bne @q
        jmp j_dqt
@bad:   jmp fail
dq_p:   .res 3

j_dht:  lda ja
        ora ja+1
        bne :+
        rts
:       jsr jrd                         ; t = class * 2 + id
        cmp #2
        bcc @t
        cmp #$10
        bcc @bd
        cmp #$12
        bcs @bd
        sec                             ; ($10 -> 2, $11 -> 3)
        sbc #$0E
        jmp @t
@bd:    jmp fail
@t:     sta jt2
        asl a                           ; X = t * 64
        asl a
        asl a
        asl a
        asl a
        asl a
        sta jhb
        ldx #0
@b:     jsr jrd
        sta jbits,x
        inx
        cpx #16
        bne @b
        lda #0                          ; code = k = 0 (16 bit)
        sta jcode
        sta jcode+1
        sta jk
        sta jt3
        ldx jhb
        ldy #0
@l:     clc                             ; bound = code + bits, delta = k - code
        lda jcode
        adc jbits,y
        sta JHB,x
        lda jcode+1
        adc #0
        sta JHB+16,x
        lda jk
        sec
        sbc jcode
        sta JHB+32,x
        lda jk                          ; k += bits (n : 256 at most)
        clc
        adc jbits,y
        sta jk
        bcc :+
        inc jt3
:       lda JHB,x                       ; code = bound << 1
        asl a
        sta jcode
        lda JHB+16,x
        rol a
        sta jcode+1
        inx
        iny
        cpy #16
        bne @l
        lda jt3                         ; n -> the values (k = 256 : jt3 = 1, k = 0)
        beq :+
        lda jk
        bne @bad
:       lda jt2
        clc
        adc #>JHV
        sta jhvp+1
        lda #0
        sta jhvp
        ldy #0
@v:     cpy jk
        bne :+
        lda jt3
        beq @d
        dec jt3
:       jsr jrd
        sta (jhvp),y
        iny
        bne @v
@d:     jmp j_dht
@bad:   jmp fail
jbits:  .res 16

j_sos:  lda jnc
        beq @bad
        jsr jrd
        cmp jnc
        bne @bad
        sta jt2
@c:     jsr jrd                         ; a component : its id -> its tables
        ldx #0
@f:     cmp jcid,x
        beq @g
        inx
        cpx jnc
        bne @f
        beq @bad
@g:     jsr jrd
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        and #1
        sta jctd,x
        pla
        and #1
        ora #2
        sta jcta,x
        dec jt2
        bne @c
        jsr jskip
        jmp j_scan
@bad:   jmp fail

; ---- the scan
j_scan: lda #0                          ; hm, vm
        sta jhm
        sta jvm
        ldx #0
@hv:    lda jch,x
        cmp jhm
        bcc :+
        sta jhm
:       lda jcv,x
        cmp jvm
        bcc :+
        sta jvm
:       inx
        cpx jnc
        bne @hv
        ldx #0                          ; the chroma shifts
@sh:    lda #0
        ldy jch,x
        cpy jhm
        beq :+
        lda #1
:       sta jcsx,x
        lda #0
        ldy jcv,x
        cpy jvm
        beq :+
        lda #1
:       sta jcsy,x
        inx
        cpx jnc
        bne @sh
        lda jhm                         ; mx = (W + hm*8 - 1) / (hm*8) ; my likewise
        ldx zw
        ldy zw+1
        jsr j_cnt
        stx jmx
        sty jmx+1
        lda jvm
        ldx zh
        ldy zh+1
        jsr j_cnt
        stx jmy
        sty jmy+1
        lda zw                          ; DC only : W >= 8 ow and H >= 8 oh
        sta jw
        lda zw+1
        sta jw+1
        lda zh
        sta jh
        lda zh+1
        sta jh+1
        jsr out_geom
        lda #0
        sta jdc
        lda zow
        jsr j_x8
        lda jw
        cmp jt16
        lda jw+1
        sbc jt16+1
        bcc @full
        lda zoh
        jsr j_x8
        lda jh
        cmp jt16
        lda jh+1
        sbc jt16+1
        bcc @full
        inc jdc
        lda jw                          ; the picture : (W + 7) / 8 x (H + 7) / 8
        ldx jw+1
        jsr j_d8
        sta zw
        stx zw+1
        lda jh
        ldx jh+1
        jsr j_d8
        sta zh
        stx zh+1
        jsr out_geom
@full:  lda #8                          ; bs
        ldx jdc
        beq :+
        lda #1
:       sta jbs
        lda #<JPL                       ; the planes : stride = mx * h * bs, rows v * bs
        sta jt16
        lda #>JPL
        sta jt16+1
        ldx #0
@pl:    lda jt16
        sta jcbl,x
        lda jt16+1
        sta jcbh,x
        lda jch,x                       ; h * bs
        ldy jbs
        cpy #1
        beq :+
        asl a
        asl a
        asl a
:       sta jcw,x                       ; (a block row's columns : h * bs)
        sta jt2
        lda #0
        sta jcsl,x
        sta jcsh,x
        lda jmx                         ; stride = mx * (h * bs)
        sta jt4
        lda jmx+1
        sta jt3
@ms:    lsr jt2
        bcc :+
        clc
        lda jcsl,x
        adc jt4
        sta jcsl,x
        lda jcsh,x
        adc jt3
        sta jcsh,x
:       asl jt4
        rol jt3
        lda jt2
        bne @ms
        lda jcsl,x                      ; a block row : bs * stride
        sta jcrl,x
        lda jcsh,x
        sta jcrh,x
        lda jbs
        cmp #1
        beq @r1
        ldy #3
@r8:    asl jcrl,x
        rol jcrh,x
        dey
        bne @r8
@r1:    lda jcv,x                       ; the plane : v * bs * stride
        tay
@pv:    clc
        lda jt16
        adc jcrl,x
        sta jt16
        lda jt16+1
        adc jcrh,x
        sta jt16+1
        bcs @big
        dey
        bne @pv
        inx
        cpx jnc
        beq :+
        jmp @pl
:       lda jt16+1
        cmp #JPLE
        bcc :+
        bne @big
        lda jt16
        beq :+
@big:   jmp fail
:       lda #0
        sta jbn
        sta jmark
        sta jcy
        sta jcy+1
        sta jgy
        sta jgy+1
        ldx #5
@z:     sta jpred,x
        dex
        bpl @z
        lda jdri
        sta jleft
        lda jdri+1
        sta jleft+1
@row:   lda #0                          ; an MCU row
        sta jcx
        sta jcx+1
        ldx #5
@zc:    sta jcol,x                      ; the columns : 0
        dex
        bpl @zc
@mcu:   lda jdri
        ora jdri+1
        beq @nr
        lda jleft
        ora jleft+1
        bne @lt
        jsr j_rst
        lda jdri
        sta jleft
        lda jdri+1
        sta jleft+1
@lt:    lda jleft
        bne :+
        dec jleft+1
:       dec jleft
@nr:    lda #0
        sta jci
@cmp:   ldx jci                         ; a component's blocks
        lda #0
        sta jby
@by:    lda #0
        sta jbx
@bx:    jsr j_blk
        ldx jci
        inc jbx
        lda jbx
        cmp jch,x
        bne @bx
        inc jby
        lda jby
        cmp jcv,x
        bne @by
        lda jcw,x                       ; its column += h * bs
        clc
        adc jcol,x
        sta jcol,x
        bcc :+
        inc jcol+3,x
:       inc jci
        lda jci
        cmp jnc
        bne @cmp
        inc jcx
        bne :+
        inc jcx+1
:       lda jcx
        cmp jmx
        bne @mcu
        lda jcx+1
        cmp jmx+1
        bne @mcu
        jsr j_out                       ; the rows -> the scaler ; C = 1 : all done
        bcs @done
        inc jcy
        bne :+
        inc jcy+1
:       lda jcy
        cmp jmy
        bne @row2
        lda jcy+1
        cmp jmy+1
        beq @done
@row2:  jmp @row
@done:  rts

; A = hm (or vm), Y:X = W -> Y:X = (W + A*8 - 1) / (A*8)
j_cnt:  stx jt16
        sty jt16+1
        sta jt2
        cmp #2
        php
        lda jt16                        ; + 7 (+ 8 more for 2)
        clc
        adc #7
        sta jt16
        bcc :+
        inc jt16+1
:       plp
        bne :+
        lda jt16
        clc
        adc #8
        sta jt16
        bcc :+
        inc jt16+1
:       ldy #3                          ; / 8, / 16 for 2
        lda jt2
        cmp #2
        bne @s
        iny
@s:     lsr jt16+1
        ror jt16
        dey
        bne @s
        ldx jt16
        ldy jt16+1
        rts
; A -> jt16 = A * 8
j_x8:   sta jt16
        lda #0
        sta jt16+1
        ldx #3
:       asl jt16
        rol jt16+1
        dex
        bne :-
        rts
; X:A -> X:A = (X:A + 7) / 8
j_d8:   clc
        adc #7
        sta jt16
        txa
        adc #0
        sta jt16+1
        ldx #3
:       lsr jt16+1
        ror jt16
        dex
        bne :-
        lda jt16
        ldx jt16+1
        rts

; a restart : the bits go, to the marker (if not met yet), the DC predictions 0
j_rst:  lda #0
        sta jbn
        ldx #5
@z:     sta jpred,x
        dex
        bpl @z
        lda jmark
        bne @x
@f:     jsr rdb
        cmp #$FF
        bne @f
@g:     jsr rdb
        cmp #$FF
        beq @g
        cmp #0
        beq @f
@x:     lda #0
        sta jmark
        rts

; ---- the bit reader
jbyte:  lda jmark
        bne @z
        jsr rdb
        cmp #$FF
        bne @x
        jsr rdb
        cmp #0
        beq @ff
        sta jmark
@z:     lda #0
        rts
@ff:    lda #$FF
@x:     rts
jbit:   dec jbn
        bpl @g
        jsr jbyte
        sta jbuf
        lda #7
        sta jbn
@g:     asl jbuf
        rts
; A = s -> jv : s bits, then extended (keeps nothing)
jgetx:  sta jt1
        tax
        lda #0
        sta jv
        sta jv+1
        cpx #0
        beq @x
@l:     jsr jbit
        rol jv
        rol jv+1
        dex
        bne @l
        ldx jt1                         ; the top bit 0 : v - 2^s + 1
        lda p2l-1,x
        and jv
        sta jt4
        lda p2h-1,x
        and jv+1
        ora jt4
        bne @x
        sec
        lda jv
        sbc p2l,x
        sta jv
        lda jv+1
        sbc p2h,x
        sta jv+1
        inc jv
        bne @x
        inc jv+1
@x:     rts
; table jhb (offset t * 64), jhvp -> A = the symbol
jdec:   lda #0
        sta jcode
        sta jcode+1
        ldx jhb
@l:     jsr jbit
        rol jcode
        rol jcode+1
        lda jcode+1
        cmp JHB+16,x
        bcc @f
        bne @n
        lda jcode
        cmp JHB,x
        bcc @f
@n:     inx
        txa
        and #15
        bne @l
        lda #0
        rts
@f:     lda jcode
        clc
        adc JHB+32,x
        tay
        lda (jhvp),y
        rts
; jr = ja * jb (low 16 bits ; jb unsigned)
jmul:   lda #0
        sta jr
        sta jr+1
@l:     lsr jb+1
        ror jb
        bcc @s
        clc
        lda jr
        adc ja
        sta jr
        lda jr+1
        adc ja+1
        sta jr+1
@s:     asl ja
        rol ja+1
        lda jb
        ora jb+1
        bne @l
        rts

; ---- a block of component jci (block jbx, jby of this MCU) into its plane
j_blk:  ldx jci
        lda jcbl,x                      ; jp = base + col + bx * bs + (by ? bs * stride : 0)
        clc
        adc jcol,x
        sta jp
        lda jcbh,x
        adc jcol+3,x
        sta jp+1
        lda jbx
        beq :+
        lda jbs
        clc
        adc jp
        sta jp
        bcc :+
        inc jp+1
:       lda jby
        beq :+
        clc
        lda jp
        adc jcrl,x
        sta jp
        lda jp+1
        adc jcrh,x
        sta jp+1
:       lda jctq,x                      ; the quantisation table : jqt = t * 128
        lsr a
        ror a
        sta jqt
        lda jdc
        bne @dc0
        lda #0                          ; the block : 0
        ldy #63
:       sta JBLKL,y
        sta JBLKH,y
        dey
        bpl :-
@dc0:   ldx jci                         ; DC
        lda jctd,x
        jsr j_tab
        jsr jdec
        jsr jgetx
        ldx jci
        clc
        lda jpred,x
        adc jv
        sta jpred,x
        sta ja
        lda jpred+3,x
        adc jv+1
        sta jpred+3,x
        sta ja+1
        ldy jqt
        lda JQT,y
        sta jb
        lda JQT+64,y
        sta jb+1
        jsr jmul
        lda jr
        sta JBLKL
        lda jr+1
        sta JBLKH
        ldx jci                         ; AC
        lda jcta,x
        jsr j_tab
        lda #1
        sta jk
@ac:    jsr jdec
        sta jrs
        and #15
        bne @nz
        lda jrs
        cmp #$F0
        bne @eob
        lda jk
        clc
        adc #16
        sta jk
        cmp #64
        bcc @ac
        bcs @eob
@nz:    pha
        lda jrs
        lsr a
        lsr a
        lsr a
        lsr a
        clc
        adc jk
        sta jk
        pla
        jsr jgetx
        lda jk
        cmp #64
        bcs @nx
        lda jdc
        bne @nx
        lda jv
        sta ja
        lda jv+1
        sta ja+1
        lda jk
        ora jqt
        tay
        lda JQT,y
        sta jb
        lda JQT+64,y
        sta jb+1
        jsr jmul
        ldx jk
        ldy zzt,x
        lda jr
        sta JBLKL,y
        lda jr+1
        sta JBLKH,y
@nx:    inc jk
        lda jk
        cmp #64
        bcc @ac
@eob:   lda jdc
        beq @idct
        lda JBLKL                       ; DC only : (v >> 5) + 128, clamped
        sta IV
        lda JBLKH
        sta IV+1
        ldx #0
        jsr j_pix
        ldy #0
        sta (jp),y
        rts
@idct:  jmp j_idct
; A = the table (0..3) -> jhb, jhvp
j_tab:  pha
        asl a
        asl a
        asl a
        asl a
        asl a
        asl a
        sta jhb
        pla
        clc
        adc #>JHV
        sta jhvp+1
        lda #0
        sta jhvp
        rts
; IV + X (16 bit) -> A = (v >> 5) + 128, clamped
j_pix:  lda IV+1,x
        sta jt4
        lda IV,x
        ldy #5
@s:     lsr jt4                         ; (arithmetic)
        ror a
        dey
        bne @s
        sta jt3
        lda IV+1,x                      ; the sign back in the top bits
        bpl :+
        lda jt4
        ora #$F8
        sta jt4
:       clc
        lda jt3
        adc #128
        tay
        lda jt4
        adc #0
        beq @y
        bmi @z
        lda #255
        rts
@z:     lda #0
        rts
@y:     tya
        rts

; ---- the IDCT (jidctfst) : columns -> the workspace, rows -> the plane (stride of component jci)
j_idct: lda #0
        sta jt2
@col:   ldx jt2                         ; the column : all AC 0 -> the DC down it
        ldy #7
@zt:    txa
        clc
        adc #8
        tax
        lda JBLKL,x
        ora JBLKH,x
        bne @full
        dey
        bne @zt
        jmp @cfill
@full:  ldx jt2                         ; v[r] = blk[r * 8 + c]
        ldy #0
@ld:    lda JBLKL,x
        sta IV,y
        lda JBLKH,x
        sta IV+1,y
        txa
        clc
        adc #8
        tax
        iny
        iny
        cpy #16
        bne @ld
        jsr idct1
        ldx jt2
        ldy #0
@st:    lda IV,y
        sta JWSL,x
        lda IV+1,y
        sta JWSH,x
        txa
        clc
        adc #8
        tax
        iny
        iny
        cpy #16
        bne @st
        jmp @cn
@cfill: ldx jt2                         ; ws[r * 8 + c] = blk[c]
        lda JBLKL,x
        sta jt3
        lda JBLKH,x
        sta jt4
        ldy #8
@cf:    lda jt3
        sta JWSL,x
        lda jt4
        sta JWSH,x
        txa
        clc
        adc #8
        tax
        dey
        bne @cf
@cn:    inc jt2
        lda jt2
        cmp #8
        beq :+
        jmp @col
:       lda #0                          ; the rows
        sta jt2
@row:   lda jt2
        asl a
        asl a
        asl a
        tax
        ldy #0
@lr:    lda JWSL,x
        sta IV,y
        lda JWSH,x
        sta IV+1,y
        inx
        iny
        iny
        cpy #16
        bne @lr
        jsr idct1
        ldx #0
@o:     stx jt1
        jsr j_pix
        pha
        lda jt1
        lsr a
        tay
        pla
        sta (jp),y
        ldx jt1
        inx
        inx
        cpx #16
        bne @o
        ldx jci                         ; the next row of the plane
        clc
        lda jp
        adc jcsl,x
        sta jp
        lda jp+1
        adc jcsh,x
        sta jp+1
        inc jt2
        lda jt2
        cmp #8
        bne @row
        rts

; the 8-point IDCT on IV (16 bit each, 0..7) in place
.macro ADD16 pd, pa, pb
        clc
        lda pa
        adc pb
        sta pd
        lda pa+1
        adc pb+1
        sta pd+1
.endmacro
.macro SUB16 pd, pa, pb
        sec
        lda pa
        sbc pb
        sta pd
        lda pa+1
        sbc pb+1
        sta pd+1
.endmacro
.macro MC pd, pa, pc
        lda pa
        ldx pa+1
        ldy #<pc
        sty mcc
        ldy #>pc
        sty mcc+1
        jsr mulc
        sta pd
        stx pd+1
.endmacro
idct1:  ADD16 IA, IV, IV+8              ; t10 = v0 + v4, t11 = v0 - v4
        SUB16 IA+2, IV, IV+8
        ADD16 IA+6, IV+4, IV+12         ; t13 = v2 + v6
        SUB16 IZ, IV+4, IV+12           ; t12 = mc(v2 - v6, 362) - t13
        MC IZ, IZ, 362
        SUB16 IA+4, IZ, IA+6
        ADD16 IE, IA, IA+6              ; t0 = t10 + t13, t3 = t10 - t13, t1 = t11 + t12, t2 = t11 - t12
        SUB16 IE+6, IA, IA+6
        ADD16 IE+2, IA+2, IA+4
        SUB16 IE+4, IA+2, IA+4
        ADD16 IZ+6, IV+10, IV+6         ; z13 = v5 + v3, z10 = v5 - v3, z11 = v1 + v7, z12 = v1 - v7
        SUB16 IZ, IV+10, IV+6
        ADD16 IZ+2, IV+2, IV+14
        SUB16 IZ+4, IV+2, IV+14
        ADD16 IO, IZ+2, IZ+6            ; t7 = z11 + z13
        SUB16 IO+2, IZ+2, IZ+6          ; t11 = mc(z11 - z13, 362)
        MC IO+2, IO+2, 362
        ADD16 IO+4, IZ, IZ+4            ; z5 = mc(z10 + z12, 473)
        MC IO+4, IO+4, 473
        MC IO+6, IZ+4, 277              ; t10 = mc(z12, 277) - z5
        SUB16 IO+6, IO+6, IO+4
        MC IO+8, IZ, 669                ; t12 = z5 - mc(z10, 669)
        SUB16 IO+8, IO+4, IO+8
        SUB16 IO+10, IO+8, IO           ; t6 = t12 - t7, t5 = t11 - t6, t4 = t10 + t5
        SUB16 IO+12, IO+2, IO+10
        ADD16 IO+14, IO+6, IO+12
        ADD16 IV, IE, IO                ; the outputs
        SUB16 IV+14, IE, IO
        ADD16 IV+2, IE+2, IO+10
        SUB16 IV+12, IE+2, IO+10
        ADD16 IV+4, IE+4, IO+12
        SUB16 IV+10, IE+4, IO+12
        SUB16 IV+6, IE+6, IO+14
        ADD16 IV+8, IE+6, IO+14
        rts
; X:A (signed) * mcc >> 8 -> X:A (the product's bits 8..23 : 24-bit sums are enough)
mulc:   sta mcx
        stx mcx+1
        txa
        and #$80
        beq :+
        lda #$FF
:       sta mcx+2
        lda #0
        sta mcs
        sta mcs+1
        sta mcs+2
@l:     lsr mcc+1
        ror mcc
        bcc @s
        clc
        lda mcs
        adc mcx
        sta mcs
        lda mcs+1
        adc mcx+1
        sta mcs+1
        lda mcs+2
        adc mcx+2
        sta mcs+2
@s:     asl mcx
        rol mcx+1
        rol mcx+2
        lda mcc
        ora mcc+1
        bne @l
        lda mcs+1
        ldx mcs+2
        rts

; ---- an MCU row's pixel rows -> the scaler ; C = 1 : the last picture row done
j_out:  lda #0
        sta jy0
@r:     lda jgy                         ; done ?
        cmp zh
        lda jgy+1
        sbc zh+1
        bcc :+
        rts                             ; (C = 1)
:       ldx #0                          ; the row pointers : base + (y >> sy) * stride
@p:     lda jcbl,x
        sta jt16
        lda jcbh,x
        sta jt16+1
        lda jy0
        ldy jcsy,x
        beq :+
        lsr a
:       tay
        beq @pz
@pm:    clc
        lda jt16
        adc jcsl,x
        sta jt16
        lda jt16+1
        adc jcsh,x
        sta jt16+1
        dey
        bne @pm
@pz:    txa
        asl a
        tay
        lda jt16
        sta jp0,y
        lda jt16+1
        sta jp0+1,y
        inx
        cpx jnc
        bne @p
        lda #0
        sta jx
        sta jx+1
@px:    ldy #0
        lda (jp0),y
        sta zr
        sta zg
        sta zb
        lda jnc
        cmp #1
        beq @put
        lda zr
        sta jy
        lda (jp1),y
        tax
        lda (jp2),y
        tay
        clc                             ; R = Y + crr[Cr]
        lda jy
        adc JCRRL,y
        sta jt3
        lda #0
        adc JCRRH,y
        jsr @cl
        sta zr
        clc                             ; B = Y + cbb[Cb]
        lda jy
        adc JCBBL,x
        sta jt3
        lda #0
        adc JCBBH,x
        jsr @cl
        sta zb
        clc                             ; G = Y + 192 - cbg'[Cb] - crg'[Cr]
        lda jy
        adc #192
        sta jt3
        lda #0
        adc #0
        sta jt4
        sec
        lda jt3
        sbc JCBG,x
        sta jt3
        lda jt4
        sbc #0
        sta jt4
        sec
        lda jt3
        sbc JCRG,y
        sta jt3
        lda jt4
        sbc #0
        jsr @cl
        sta zg
@put:   jsr put_px
        inc jx                          ; x + 1 : the pointers (a halved component : on even x)
        bne :+
        inc jx+1
:       ldx #0
@ad:    lda jcsx,x
        beq @inc
        lda jx
        lsr a
        bcs @na
@inc:   txa
        asl a
        tay
        lda jp0,y
        clc
        adc #1
        sta jp0,y
        bcc @na
        lda jp0+1,y
        adc #0
        sta jp0+1,y
@na:    inx
        cpx jnc
        bne @ad
        lda jx
        cmp zw
        lda jx+1
        sbc zw+1
        bcs :+
        jmp @px
:       jsr pix_rowend
        inc jgy
        bne :+
        inc jgy+1
:       inc jy0
        lda jvm                         ; the MCU row's rows : vm * bs
        ldx jbs
        cpx #1
        beq :+
        asl a
        asl a
        asl a
:       cmp jy0
        beq :+
        jmp @r
:       clc
        rts
@cl:    beq @y                          ; A = hi, jt3 = lo -> 0..255
        bmi @z
        lda #255
        rts
@z:     lda #0
        rts
@y:     lda jt3
        rts

; the colour tables : v = ((c - 128) * K + 128) >> 8, c = 0..255
j_tabs: ldx #11
@i:     lda jtab0,x
        sta jacc,x
        dex
        bpl @i
        ldx #0
@c:     lda jacc+1                      ; R : 1.402 (359)
        sta JCRRL,x
        lda jacc+2
        sta JCRRH,x
        lda jacc+4                      ; B : 1.772 (454)
        sta JCBBL,x
        lda jacc+5
        sta JCBBH,x
        lda jacc+7                      ; G : 0.344 (88) + 64, 0.714 (183) + 128
        clc
        adc #64
        sta JCBG,x
        lda jacc+10
        clc
        adc #128
        sta JCRG,x
        ldy #0
@a:     clc
        lda jacc,y
        adc jtk,y
        sta jacc,y
        lda jacc+1,y
        adc jtk+1,y
        sta jacc+1,y
        lda jacc+2,y
        adc #0
        sta jacc+2,y
        iny
        iny
        iny
        cpy #12
        bne @a
        inx
        bne @c
        rts
jtab0:  .byte <(-128*359+128), >(-128*359+128), ^(-128*359+128)
        .byte <(-128*454+128), >(-128*454+128), ^(-128*454+128)
        .byte <(-128*88+128), >(-128*88+128), ^(-128*88+128)
        .byte <(-128*183+128), >(-128*183+128), ^(-128*183+128)
jtk:    .byte <359, >359, 0, <454, >454, 0, <88, >88, 0, <183, >183, 0
jacc:   .res 12

jdri:   .res 2
jleft:  .res 2
jhm:    .res 1
jvm:    .res 1
jbs:    .res 1
jqt:    .res 1
jbx:    .res 1
jby:    .res 1
jy0:    .res 1
jx:     .res 2
jcy:    .res 2
jgy:    .res 2
jw:     .res 2
jh:     .res 2
jt16:   .res 2
jcid:   .res 3                  ; the components : id, H, V, quantisation table, DC / AC table, chroma shifts
jch:    .res 3
jcv:    .res 3
jctq:   .res 3
jctd:   .res 3
jcta:   .res 3
jcsx:   .res 3
jcsy:   .res 3
jcw:    .res 3                  ; h * bs
jcbl:   .res 3                  ; plane base, stride, block-row (bs * stride)
jcbh:   .res 3
jcsl:   .res 3
jcsh:   .res 3
jcrl:   .res 3
jcrh:   .res 3
jcol:   .res 6                  ; this MCU's column in the plane (lo 3, hi 3)
jpred:  .res 6                  ; DC predictions (lo 3, hi 3)

aanzl:  .byte $00, $C5, $C5, $9F, $21, $9F, $42, $FC, $FC, $42, $00, $62, $41, $62, $00, $49
        .byte $C5, $54, $54, $C5, $49, $A3, $BF, $9F, $7E, $9F, $BF, $A3, $A8, $0B, $B3, $42
        .byte $42, $B3, $0B, $A8, $7E, $41, $21, $00, $21, $41, $7E, $12, $BA, $49, $49, $BA
        .byte $12, $C3, $A3, $82, $A3, $C3, $A8, $37, $37, $A8, $E0, $BF, $E0, $8E, $8E, $DF
aanzh:  .byte $40, $58, $58, $53, $7B, $53, $4B, $73, $73, $4B, $40, $68, $6D, $68, $40, $32
        .byte $58, $62, $62, $58, $32, $22, $45, $53, $58, $53, $45, $22, $11, $30, $41, $4B
        .byte $4B, $41, $30, $11, $18, $2D, $3B, $40, $3B, $2D, $18, $17, $28, $32, $32, $28
        .byte $17, $14, $22, $27, $22, $14, $11, $1B, $1B, $11, $0D, $12, $0D, $09, $09, $04
zzt:    .byte $00, $01, $08, $10, $09, $02, $03, $0A, $11, $18, $20, $19, $12, $0B, $04, $05
        .byte $0C, $13, $1A, $21, $28, $30, $29, $22, $1B, $14, $0D, $06, $07, $0E, $15, $1C
        .byte $23, $2A, $31, $38, $39, $32, $2B, $24, $1D, $16, $0F, $17, $1E, $25, $2C, $33
        .byte $3A, $3B, $34, $2D, $26, $1F, $27, $2E, $35, $3C, $3D, $36, $2F, $37, $3E, $3F
p2l:    .byte $01, $02, $04, $08, $10, $20, $40, $80, $00, $00, $00, $00, $00, $00, $00, $00
        .byte $00
p2h:    .byte $00, $00, $00, $00, $00, $00, $00, $00, $01, $02, $04, $08, $10, $20, $40, $80
        .byte $00
