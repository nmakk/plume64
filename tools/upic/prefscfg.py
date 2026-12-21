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
print('failures:', fails); sys.exit(fails > 0)
