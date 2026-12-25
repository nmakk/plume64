; variables (not loaded : zeroed at start), VARS area
        .segment "BSS"
kprev:  .res 8                  ; (fix70) the key matrix of the last frame
snd_off: .res 1                 ; key click : 0 on (26d sound_on = 1)
ix_seen: .res 1                 ; the line index (ix.s) : ix_gen seen, work to do, start again, checkpoints, total, k
ix_go:  .res 1
ix_rs:  .res 1
ix_n:   .res 2
ix_tot: .res 3
ix_k:   .res 2
dm_cmd: .res 1
dm_n:   .res 2
dm_l:   .res 1
; gfx
g_penh: .res 1
g_bv:   .res 1
g_bx:   .res 2
g_bw:   .res 2
g_by:   .res 1
g_bh:   .res 1
g_fsm:  .res 1
g_ui:   .res 1
g_pn:   .res 1                  ; pointer : saved bytes * 3
g_pr:   .res 1
g_pc:   .res 1
g_px:   .res 2
g_py:   .res 1
g_pbr:  .res 1
g_psr:  .res 1
g_pk:   .res 1
g_pq:   .res 1
g_pv:   .res 1
g_pon:  .res 1
g_plo:  .res 1
g_phi:  .res 1
g_pg:   .res 1
; document (26d names)
dirty:  .res 1
win_style: .res 1
d_small: .res 1                 ; document font : bit 0 small, bit 1 fixed width (font_load's A)
theme:  .res 1
selc:   .res 1                  ; selection background
; layout
nl_sp:  .res 2                  ; last space ($FFFF none)
nl_spst: .res 1
nl_beg: .res 2
lf_s:   .res 2
lf_st:  .res 1
rl_oe:  .res 2
rl_ne:  .res 2
rl_first: .res 1
rl_from: .res 1
rl_last: .res 1
rl_k:   .res 1
rl_j:   .res 1
rl_on:  .res 1
rl_all: .res 1
; geometry of a line
gm_n:   .res 1
gm_ns:  .res 1
gm_last: .res 1
; drawing
dl_bg:  .res 1                  ; background of the current char ($FF none)
dl_fg:  .res 1
dl_rx:  .res 2                  ; pending RVS spaces start ($FFFF none)
; view
vmax:   .res 2
cur_cb: .res 1                  ; buffer row of the cursor line
tx_x:   .res 2                  ; vertical movement target x
; keys
key:    .res 1
key_i:  .res 1
key_m:  .res 1
; fonts
f_tmp:  .res 1
gl_off: .res 1
; overlay calls
oc_a:   .res 2
oc_n:   .res 1
oc_ra:  .res 1
oc_rx:  .res 1
oc_ry:  .res 1
ov_sp:  .res 1
ov_stk: .res 8
; mouse
click_hold: .res 1
click_n: .res 1
click_p: .res 2
m_last: .res 1
sl_na:  .res 2
sl_nc:  .res 2
idle:   .res 1
kn_h:   .res 1
kn_y:   .res 1
act:    .res 1
hun_on: .res 1
overwrite: .res 1
menu_kbd: .res 1
dm_t:   .res 2
dm_1:   .res 2
dm_2:   .res 2
dm_3:   .res 2                  ; (a third line : only through dlg_show, cleared after drawing)
dm_yn:  .res 1
dm_res: .res 1
fr_n2:  .res 2
has_cls: .res 1
reu_banks: .res 1
; chrome
menu_x: .res 9
menu_xh: .res 9
ui_dirty: .res 1
ovl_cur: .res 1
ch_p:   .res 2
ui_k:   .res 1
        .segment "CODE"
