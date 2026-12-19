; zero-page variables (included before the code : 2-byte addressing)
        .segment "ZEROPAGE"
doclen:  .res 2
cursor:  .res 2
anchor:  .res 2
nlines:  .res 1
style:   .res 1
vp:      .res 2
vt:      .res 2
lbase:   .res 1
paper:   .res 1
ink:     .res 1
g_x:     .res 2
g_b:     .res 1
g_ra:    .res 1
g_rb:    .res 1
g_st:    .res 1
g_ch:    .res 1
g_w:     .res 1
g_hi:    .res 1
g_lo:    .res 1
g_t:     .res 1
g_th:    .res 1
g_c:     .res 1
g_c0:    .res 1
g_c1:    .res 1
g_km:    .res 1
g_cv:    .res 1
g_cc:    .res 1
g_x0:    .res 2
g_x1:    .res 2
g_y0:    .res 1
g_y1:    .res 1
g_pen:   .res 1
g_clip:  .res 1
g_j:     .res 1
g_nc:    .res 1
g_y0b:   .res 1
g_y1b:   .res 1
dl_p:    .res 2
dl_e:    .res 2
dl_x:    .res 2
dl_st:   .res 1
dl_L:    .res 1
dl_ra:   .res 1
dl_rb:   .res 1
dl_lo:   .res 2
dl_hi:   .res 2
dl_w:    .res 1
nl_x:    .res 2
nl_end:  .res 2
nl_st:   .res 1
nl_pos:  .res 2
v_t:     .res 2
v_u:     .res 2
ln_off:  .res 2
ln_ex:   .res 1
ln_rem:  .res 1
ln_sp:   .res 1
ln_done: .res 1
ln_al:   .res 1
mk_t:    .res 1
mk_u:    .res 1
rl_t:    .res 2
rl_d:    .res 2
rl_p:    .res 2
gm_x:    .res 2
gm_tw:   .res 2
lo_lo:   .res 1
lo_hi:   .res 1
dl_tp:   .res 2
gf0:     .res 2
gf1:     .res 2
gf2:     .res 2
gf3:     .res 2
gf4:     .res 2
        .segment "ZP2": zeropage
kq_h:    .res 1
ix_gen:  .res 1                 ; + 1 at each change of the text (the line index)
ss_d:    .res 1                 ; the glide : the distance left
p_first: .res 1                 ; the picture position (CTRL + F1..F7, plumeu.cfg) : its first raster line,
p_ph:    .res 1                 ; the line start delay (in this order : one DMA row) ; derived : first - 1, the IRQ line,
p_fm1:   .res 1                 ; 56 + the IRQ line (lines_left)
p_irq:   .res 1
p_i56:   .res 1
p_dirty: .res 1                 ; changed : saved when no key for p_t + 150 frames
p_t:     .res 1
mn_j:    .res 2                 ; the menu command (jmp (mn_j) : in the zero page, never across a page border)
dm_fast: .res 1                 ; a long move : DMA at any time, the picture off, a progress bar instead
fm_s:    .res 1                 ; its scale (shifts), the bar length, the part still to do
fm_t8:   .res 1
fm_rm:   .res 1
fm_dn:   .res 1
fm_vec:  .res 2
led_go:  .res 1                 ; the case LEDs : something may be to set (theme, unsaved changes, start)
led_th:  .res 1                 ;   the theme they show ($FF : none yet)
led_kb:  .res 1                 ;   the keyboard light : 1 on (unsaved changes), $FF : not set yet
led_wh:  .res 1                 ;   the wheel sensitivity set
kq_t:    .res 1
m_x:     .res 2
m_y:     .res 1
m_btn:   .res 1
m_whl:   .res 1
k_held:  .res 1
k_rpt:   .res 1
k_mods:  .res 1
nmi_hit: .res 1
cur_on:  .res 1
cur_cx:  .res 2
cur_cw:  .res 1
cur_vis: .res 1
cur_bl:  .res 1
a24:     .res 3
as_rd:   .res 2
as_q:    .res 2
as_end:  .res 2
        
g_pkh:   .res 1                 ; the pointer hidden by a key (until the mouse moves)
g_kx:    .res 1
g_ky:    .res 1
gl_on:   .res 1                 ; the glide goes on in an overlay change (ovl_gl) : 1 ; $81 : in its step
gl_sp:   .res 1
gl_fr:   .res 1                 ; the frame of the last scroll step
.segment "V24"
V24:                                    ; base of the 24-bit variables (lib24)
        .segment "CODE"
