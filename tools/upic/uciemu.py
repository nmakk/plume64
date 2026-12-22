"""uciemu.py : the emulator with the Ultimate's command interface simulated (files : a dictionary) ; a menu item by the keys."""
import emu
from emu import K
class U:
    def __init__(s, files, there=True):
        s.f = files; s.there = there; s.cmd = bytearray(); s.d = b''; s.s = b''; s.st = 0; s.busy = 0; s.log = []; s.open = None; s.deny = (); s.fail = []
        e = s.e = emu.Emu(); r0, w0 = e.io_read, e.io_write
        def rd(a):
            if a == 0xDF1D: return 0xC9 if s.there else 0xFF
            if a == 0xDF1C:
                if s.busy: s.busy -= 1; return 0x10
                return s.st | (0x80 if s.d else 0) | (0x40 if s.s else 0)
            if a == 0xDF1E: c = s.d[0]; s.d = s.d[1:]; return c
            if a == 0xDF1F: c = s.s[0]; s.s = s.s[1:]; return c
            return r0(a)
        def wr(a, v):
            if a == 0xDF1D: s.cmd.append(v); return
            if a == 0xDF1C:
                if v & 1: s.run(bytes(s.cmd)); s.cmd = bytearray()
                if v & 2: s.st = 0
                if v & 4: s.st = 0; s.d = s.s = b''
                return
            w0(a, v)
        e.io_read, e.io_write = rd, wr
        e.run_frames(60); e.run_until('loop')
    def run(s, c):
        s.busy = 40; s.st = 0x20; s.d = b''; s.s = b'00,OK'
        if c[0] != 1: return                                            # (the case LEDs : another target)
        s.log.append(c)
        if c[1] == 2:
            n = c[3:].decode('latin1'); m = c[2]; s.pos = 0; s.wr = m & 2; s.open = None
            if n in s.deny or (n not in s.f and not m & 0x0C) or (n in s.f and m & 4): s.s = b'FILE EXISTS' if n in s.f else b'82,FILE NOT FOUND'; s.fail.append(n)
            else:
                if m & 8: s.f[n] = b''                                  # (create always : made anew)
                s.name = n; s.open = s.f.setdefault(n, b'')
        elif c[1] == 6: s.pos = int.from_bytes(c[2:6], 'little'); assert s.pos <= len(s.f[s.name])
        elif c[1] == 5: assert s.wr; f = s.f[s.name]; s.f[s.name] = f[:s.pos] + c[4:] + f[s.pos + len(c) - 4:]; s.pos += len(c) - 4
        elif c[1] == 0x21:
            a = int.from_bytes(c[2:6], 'little'); n = min(int.from_bytes(c[6:10], 'little'), len(s.open))
            s.e.reu[a:a + n] = s.open[:n]; s.d = b'$%6x BYTES LOADED TO REU $%6x' % (n, a)
        elif c[1] == 3: s.open = None
    def menu(s, up=2):                                  # 2 : Prefs > Spelling (its 2nd item from the end) ; 1 : Edit > Learn word (its last)
        e = s.e; e.press([K['STOP']]); e.run_frames(4); e.press([K['RIGHT']] if up == 1 else [K['LSHIFT'], K['RIGHT']]); e.run_frames(2); 
        for _ in range(up + (up == 2)): e.press([K['LSHIFT'], K['DOWN']]); e.run_frames(2)     # (26f-U : Autosave after Spelling, Overwrite)
        s.pic = e.indices(); e.press([K['RET']]); e.run_frames(40)
    def v(s, n): return s.e.mem.ram[emu.lbl[n]]
    def dlg(s): return s.v('ovl_cur') == emu.lbl.get('OV_DLG', 7)
