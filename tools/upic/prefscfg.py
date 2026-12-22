"""prefscfg.py : the Prefs kept in plumeu.cfg (bytes 3-4 : the theme ; small font, fixed width, overwrite, key click, HUN keys) :
saved, and back at the next start. The classic is simulated (spellcfg.py's start)."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
src = open(os.path.join(HERE, 'spellcfg.py')).read()
exec(src[:src.index("u = start(None)")])
u = start(None); v = u.v; base = (v('d_small'), v('theme'), v('overwrite'), v('snd_off'), v('hun_on'))
for want in ((1, 0, 0, 0, 0), (0, 2, 1, 0, 0), (3, 3, 0, 1, 1), (2, 1, 1, 1, 0)):
    cfg = bytes([26, 6, want[1], (want[4] << 4 | want[3] << 3 | want[2] << 2 | want[0]) ^ 8])
    u = start(cfg); v = u.v; got = (v('d_small'), v('theme'), v('overwrite'), v('snd_off'), v('hun_on'))
    check('start : font %d, theme %d, overwrite %d, click off %d, HUN %d' % want, got == want, got)
    # and saved back the same
    u.e.mem.ram[L['has_cls']] = 1; call(u, 'file_cmd', 13); u.e.run_frames(30)
    check('   saved back the same', u.cfg == cfg, (u.cfg, cfg))
def prefs(u, item):                                     # with the keys : RUN/STOP, left to Prefs, up from its end to the item, RETURN
    e = u.e; e.press([K['STOP']]); e.run_frames(4); e.press([K['LSHIFT'], K['RIGHT']]); e.run_frames(2)
    for _ in range(12 - item): e.press([K['LSHIFT'], K['DOWN']]); e.run_frames(2)
    e.press([K['RET']]); e.run_frames(120)
u = start(None); f0 = u.v('d_small'); s0 = u.saves
prefs(u, 7); f1 = u.v('d_small')
check('Prefs > Small font with the keys : switched, saved', f1 == f0 ^ 1 and u.saves > s0 and u.cfg and u.cfg[3] != 0xFF, (f0, f1, u.saves, u.cfg))
prefs(u, 6); th = u.v('theme'); cfg = u.cfg
check('Prefs > Themes : saved', cfg and cfg[2] == th, (th, cfg))
u = start(cfg)
check('the next start : that font, that theme', (u.v('d_small'), u.v('theme')) == (f1, th), (u.v('d_small'), u.v('theme'), f1, th))
u = start(None); s0 = u.saves; h0, o0 = u.v('hun_on'), u.v('overwrite')
u.e.press([K['CBM'], K[' ']]); u.e.run_frames(10); u.e.press([K['LSHIFT'], K['DEL']]); u.e.run_frames(10); t0 = u.v('theme'); u.e.press([K['CTRL'], K['LEFT']]); u.e.run_frames(30)
h1, o1 = u.v('hun_on'), u.v('overwrite'); u.e.run_frames(250)
check('HUN keys and Overwrite by the keys : switched, saved a little later', (h1, o1) == (h0 ^ 1, o0 ^ 1) and u.saves == s0 + 1 and u.cfg, (h0, o0, h1, o1, u.saves, u.cfg))
u.e.run_frames(250); check('   saved once', u.saves == s0 + 1, u.saves)
check('   by the Upic itself : the classic not called (the screen stays)', 97 not in u.items, u.items)
u = start(u.cfg); check('   the next start : the same (and the theme CTRL+<-)', (u.v('hun_on'), u.v('overwrite'), u.v('theme')) == (h1, o1, (t0 + 1) & 3), (u.v('hun_on'), u.v('overwrite'), u.v('theme'), t0))
print('failures:', fails); sys.exit(fails > 0)
