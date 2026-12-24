#!/usr/bin/env python3
"""PlumE 26e-U on a 6502 emulator (py65) with the hardware it needs:
$01 banking (RAM under I/O), raster + raster IRQ (the picture itself is skipped : `render` returns
at once and the clock jumps over the picture lines), REU DMA (immediate and $FF00-triggered),
keyboard matrix, 1351 POT, port 1 buttons / wheel.  Snapshot : the buffer as the renderer shows it."""
import os, re, sys
from py65.devices.mpu6502 import MPU
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PRG = os.environ.get('UPRG', os.path.join(HERE, 'upic'))
lbl = {}
for l in open(PRG + '.lbl'):
    m = re.match(r'al ([0-9A-F]+) \.(\S+)', l)
    if m: lbl[m.group(2)] = int(m.group(1), 16)
D = open(os.path.join(HERE, 'defs.inc')).read()
def const(n): return int(re.search(r'^%s\s*=\s*(\S+)' % n, D, re.M).group(1).replace('$', '0x'), 0)
COLS, TOPB, RR = const('COLS'), const('TOPB'), const('RR')
FIXC = COLS - 8
RING0, BOT0 = TOPB, TOPB + RR
OFF = (384 - 2 * COLS) // 2
CPL = 4064                      # cycles per raster line at 64 MHz
DMA_CYC = int(os.environ.get('UDMA', '0'))      # CPU cycles a DMA byte costs (64 : 1 MHz bus, 64 MHz CPU)
FIRST = 28; IRQL = FIRST - 3
WF_LOOP = lbl['wait_frame'] + 2   # its cmp zr_frm / beq loop
MAIN = lbl['main']
DOC0 = os.path.join(HERE, 'doc0.bin')
PAL = [(0,0,0),(255,255,255),(136,57,50),(103,182,189),(139,63,150),(85,160,73),(64,49,141),(191,206,114),
       (139,84,41),(87,66,0),(184,105,98),(80,80,80),(120,120,120),(148,224,137),(120,105,196),(159,159,159)]

class Mem:
    def __init__(self, emu):
        self.ram = bytearray(65536); self.io = bytearray(4096); self.e = emu
    def _io(self, a):
        return 0xD000 <= a <= 0xDFFF and (self.ram[1] & 3) != 0 and (self.ram[1] & 4)
    def __getitem__(self, a):
        try:
            if a < 0xD000 or a >= 0xE000:
                if self.e.cart and 0x7FFF < a < 0xA000 and self.ram[1] & 3 == 3 and self.e.cart_on:
                    b = self.e.cart.get(self.e.cart_bank)               # (the CRT build : cartridge ROML)
                    if b is not None: return b[a - 0x8000]
                return self.ram[a]                                      # (the fast way : plain RAM)
        except TypeError:
            return [self[i] for i in range(*a.indices(65536))]
        if self._io(a): return self.e.io_read(a)
        return self.ram[a]
    def __setitem__(self, a, v):
        v &= 255
        if 0xD000 <= a < 0xE000 and self._io(a): self.e.io_write(a, v); return
        self.ram[a] = v
        if a == 0xFF00 and self.e.reu_armed: self.e.reu_go()

class Emu:
    def __init__(self):
        self.cart = None; self.cart_on = True; self.cart_bank = 0; self.mb = os.environ.get('UEMU_CART') == 'mb'     # (Megabyter or Magic Desk)
        self.mem = Mem(self)
        self.mpu = MPU(memory=self.mem)
        if not os.environ.get('UEMU_CLEAN'):        # RAM after a reset keeps the last run's values : junk, as on the machine
            import random
            rnd = random.Random(int(os.environ.get('UEMU_SEED', '64')))
            self.mem.ram[2:] = bytes(rnd.getrandbits(8) for _ in range(65534))
        data = open(PRG + '.prg', 'rb').read()
        base = data[0] | data[1] << 8
        self.mem.ram[base:base + len(data) - 2] = data[2:]
        self.reu = bytearray(1 << 24); self.reu_armed = False; self.dma_bytes = 0
        fs = open(os.path.join(HERE, 'fsmall.bin'), 'rb').read()      # the document fonts, as the cartridge start-up leaves them
        fn = open(os.path.join(HERE, 'fnormal.bin'), 'rb').read()
        self.reu[0x1000:0x1000 + len(fs)] = fs
        self.reu[0x1800:0x1800 + len(fn)] = fn
        for a, n in ((0x2000, 'fsmallw.bin'), (0x2800, 'fnormalw.bin')):                # (fixed width)
            with open(os.path.join(HERE, n), 'rb') as f: b = f.read()
            self.reu[a:a + len(b)] = b
        self.fonts_rom = b''.join(bytes(self.reu[x:x + 0x800]) for x in (0x1000, 0x1800, 0x2000, 0x2800))      # (the CRT build : cartridge
                                                                        # bank 20 as mkcart.sh makes it, see reu_go)
        self.cart = None                                                # the CRT build : the overlays in banks 23.. (upic.ovl)
        ovf = PRG + '.ovl'
        if os.path.exists(ovf):
            o = open(ovf, 'rb').read()
            if 'ov_cp' in lbl:                                          # the CRT build copies them from the cartridge
                self.cart = {23 + k // 0x2000: o[k:k + 0x2000].ljust(0x2000, b'\0') for k in range(0, len(o), 0x2000)}
                df = os.path.join(HERE, '../../build/spell/plume-hu.dic')
                if self.mb and os.path.exists(df):                      # the word list inside
                    w = open(df, 'rb').read(); de = df.replace('-hu.', '-en.'); en = os.path.exists(de)
                    self.cart[32] = (b'PLUMEDICH' + b'E' * en).ljust(0x2000, b'\xff')      # (mkcart.sh : "E" : the English list too)
                    self.cart.update({64 + k // 0x2000: w[k:k + 0x2000] for k in range(0, len(w), 0x2000)})
                    if en: w = open(de, 'rb').read(); self.cart.update({200 + k // 0x2000: w[k:k + 0x2000] for k in range(0, len(w), 0x2000)})
            else:                                                       # else straight into the REU (ovl_bank / ovl_reu)
                for n in range(len(o) // 0x1000):
                    a = (0x8000 + n * 0x1000) if n < 8 else (0x38000 + (n - 8) * 0x1000) if n < 16 else 0x35000
                    self.reu[a:a + 0x1000] = o[n * 0x1000:(n + 1) * 0x1000]
        self.keys = set(); self.btn = 0; self.wheel = 0
        self.potx = 0x40; self.poty = 0x40
        self.dc00 = 0xFF; self.irq_pending = False; self.last_line = 0
        self.mem.ram[1] = 0x37
        self.mpu.pc = lbl['start']; self.mpu.sp = 0xFF
        self.nirq = IRQL * CPL                   # the cycle count where the next raster IRQ line starts
        self.frames = 0
        self.doc_in = False
    # raster from the cycle counter
    def line(self): return (self.mpu.processorCycles // CPL) % 312
    def io_read(self, a):
        r = a & 0xFFF
        if a == 0xD012: return self.line() & 255
        if a == 0xD011: return (0x80 if self.line() > 255 else 0) | (self.mem.io[r] & 0x7F)
        if a == 0xD419: return self.potx
        if a == 0xD41A: return self.poty
        if a == 0xDC01:
            v = 0xFF
            for col, row in self.keys:
                if not (self.dc00 >> col) & 1: v &= ~(1 << row)
            if self.dc00 == 0xFF:
                if self.btn: v &= ~0x10
                if self.wheel == 1: v &= ~0x04
                if self.wheel == 2: v &= ~0x08
            return v & 255
        return self.mem.io[r]
    def io_write(self, a, v):
        r = a & 0xFFF
        self.mem.io[r] = v
        if a == 0xDC00: self.dc00 = v
        if 0xDE00 <= a < 0xDF00:                # the cartridge : Megabyter : bank at $DE00, mode at $DE02 ; Magic Desk : any address
            if not self.mb: self.cart_bank = v & 63; self.cart_on = v < 0x80
            elif a & 2: self.cart_on = not v & 2
            else: self.cart_bank = v
        if a == 0xDF01 and v & 0x80:
            if v & 0x10: self.reu_go()
            else: self.reu_armed = True
    def reu_go(self):
        self.reu_armed = False
        g = lambda i: self.mem.io[0xF00 + i]
        cmd = g(1); c64 = g(2) | g(3) << 8; ra = g(4) | g(5) << 8 | g(6) << 16; n = g(7) | g(8) << 8 or 65536
        if DMA_CYC: self.mpu.processorCycles += n * DMA_CYC; self.dma_bytes += n   # (UDMA=n : the C64U's DMA at the bus speed)
        fix = g(0xA) & 0x80
        io_vis = (self.mem.ram[1] & 3) != 0 and (self.mem.ram[1] & 4)
        if cmd & 3 == 0 and 0x8000 <= c64 < 0xA000 and self.mem.ram[1] & 3 == 3 and self.cart_on and self.cart_bank == 20:
            # the CRT start-up copies the fonts from cartridge bank 20 ($8000 : small, normal, both with a fixed width, 2 KB each) : the real fonts here
            rom = self.fonts_rom
            self.reu[ra:ra + n] = rom[c64 - 0x8000:c64 - 0x8000 + n].ljust(n, b'\0')
            return
        if cmd & 3 == 0 and self.cart and 0x8000 <= c64 < 0xA000 and self.mem.ram[1] & 3 == 3 and self.cart_on and self.cart_bank in self.cart:
            self.reu[ra:ra + n] = self.cart[self.cart_bank][c64 - 0x8000:c64 - 0x8000 + n]; return
        if not fix and c64 + n <= 0x10000 and (ra & 0xFFFF) + n <= 0x10000 and (not io_vis or c64 + n <= 0xD000 or c64 >= 0xE000):
            if cmd & 3 == 0: self.reu[ra:ra + n] = self.mem.ram[c64:c64 + n]          # (plain RAM : a slice)
            elif cmd & 3 == 1: self.mem.ram[c64:c64 + n] = self.reu[ra:ra + n]
            return
        bank = ra & 0xFF0000                    # (as the C64U : no carry into the bank byte, the address wraps in its bank)
        for i in range(n):
            ca = c64 if fix else (c64 + i) & 0xFFFF
            a = bank | ((ra + i) & 0xFFFF)
            if cmd & 3 == 0: self.reu[a] = self.mem[ca]
            elif cmd & 3 == 1: self.mem[ca] = self.reu[a]
    def step(self):
        m = self.mpu
        if m.pc == lbl['render']:              # the picture : skip its lines
            m.processorCycles += 259 * CPL
            m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1
            m.sp = (m.sp + 2) & 255
            return
        if m.pc == MAIN and not self.doc_in:   # the demo document (doc0.bin) : into the REU as load_doc0 would
            self.doc_in = True
            if not os.environ.get('UEMU_NODOC') and os.path.exists(DOC0):
                d = open(DOC0, 'rb').read()
                se = self.mem.ram[lbl['suf_end']] | self.mem.ram[lbl['suf_end'] + 1] << 8 | self.mem.ram[lbl['suf_end'] + 2] << 16
                self.reu[0x40000 + se - len(d):0x40000 + se] = d
                a = lbl['suf_len']; self.mem.ram[a:a + 3] = bytes([len(d) & 255, len(d) >> 8 & 255, len(d) >> 16])
        if m.pc == WF_LOOP and m.a == self.mem.ram[0xF5] and not (m.p & m.INTERRUPT) and (self.mem.io[0x1A] & 1):
            # wait_frame's loop (cmp zr_frm / beq) : straight to the raster IRQ line, the timing as if it had looped
            if m.processorCycles < self.nirq: m.processorCycles = self.nirq
        if m.processorCycles >= self.nirq:      # the start of the IRQ line passed (the edge, as before by line)
            if self.mem.io[0x1A] & 1: self.irq_pending = True
            fr = 312 * CPL
            self.nirq += fr * ((m.processorCycles - self.nirq) // fr + 1)
        if self.irq_pending and not (m.p & m.INTERRUPT):
            self.irq_pending = False
            m.irq(); return
        m.step()
    def run_frames(self, n=1, limit=50_000_000):
        f0 = self.mem.ram[0xF5]; k = 0
        while (self.mem.ram[0xF5] - f0) & 255 < n:
            self.step(); k += 1
            if k > limit: raise RuntimeError('too many steps, pc=%04X' % self.mpu.pc)
    def run_until(self, label, limit=50_000_000):
        k = 0
        while self.mpu.pc != lbl[label]:
            self.step(); k += 1
            if k > limit: raise RuntimeError('too many steps, pc=%04X' % self.mpu.pc)
    def press(self, keys, hold=2, idle=4):
        self.keys = set(keys); self.run_frames(hold)
        self.keys = set(); self.run_frames(idle)
    def indices(self):
        """the picture as colour indices (256 x 384), built in a bytearray (fast in CPython and PyPy alike)"""
        import numpy as np
        ram = self.mem.ram
        s16 = ram[0xF3]
        colhi = ram[0x200:0x200 + COLS]
        buf = bytearray(b'\x0b' * (256 * 384))
        fixed = [colhi[c] * 256 for c in range(COLS)]
        for sy in range(256):
            if sy < TOPB or sy >= BOT0: br = sy
            else:
                br = s16 + (sy - TOPB)
                if br >= RING0 + RR: br -= RR
            o = sy * 384 + OFF
            for c in range(COLS):
                b = ram[fixed[c] + (sy if c >= FIXC else br)]
                buf[o] = b & 15; buf[o + 1] = b >> 4; o += 2
        return np.frombuffer(bytes(buf), dtype=np.uint8).reshape(256, 384).copy()
    def snapshot(self, name, scale=2):
        a = self.indices()
        im = Image.new('RGB', (384, 256))
        im.putdata([PAL[v] for v in a.flatten()])
        if scale > 1: im = im.resize((384 * scale, 256 * scale), Image.NEAREST)
        im.save(name)

# matrix keys (column = PA bit, row = PB bit)
K = {}
_kt = ['DEL','RET','RIGHT','F7','F1','F3','F5','DOWN','3','w','a','4','z','s','e','LSHIFT',
       '5','r','d','6','c','f','t','x','7','y','g','8','b','h','u','v',
       '9','i','j','0','m','k','o','n','+','p','l','-','.',':','@',',',
       'POUND','*',';','HOME','RSHIFT','=','UP','/','1','LEFT','CTRL','2',' ','CBM','q','STOP']
for i, n in enumerate(_kt): K[n] = (i >> 3, i & 7)

if __name__ == '__main__':
    e = Emu()
    e.run_frames(3)
    e.snapshot(sys.argv[1] if len(sys.argv) > 1 else 'shot.png')
    print('frames ok, pc=%04X' % e.mpu.pc)
