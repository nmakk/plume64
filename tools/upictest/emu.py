#!/usr/bin/env python3
"""A ucore.prg futtatasa 6502-emulatoron (py65), kamu hardverrel (raszter, billentyuzet, eger).
Hasznalat : emu.py <forgatokonyv> ; a kepkockakat PNG-be menti (kep_NN.png).
A kirajzolo (REND) kimarad, a keppufferbol rekonstrualjuk, mit mutatna a gep."""
import sys, re
from py65.devices.mpu6502 import MPU
from py65.memory import ObservableMemory
from PIL import Image

import os
PRG = os.environ.get('UPRG', 'ucore'); 
lbl = {}
for l in open(PRG + '.lbl'):
    m = re.match(r'al ([0-9A-F]+) \.(\S+)', l)
    if m: lbl[m.group(2)] = int(m.group(1), 16)
COLS = int(re.search(r'^COLS\s*=\s*(\d+)', open('ucore.s').read(), re.M).group(1))
FIXC = COLS - 4
OFF = (384 - 2 * COLS) // 2        # a kep kozepre igazitva, a keret a sav-szinu (11)
PAL = [(0,0,0),(255,255,255),(136,57,50),(103,182,189),(139,63,150),(85,160,73),(64,49,141),(191,206,114),
       (139,84,41),(87,66,0),(184,105,98),(80,80,80),(120,120,120),(148,224,137),(120,105,196),(159,159,159)]

class Emu:
    def __init__(self):
        mem = ObservableMemory()
        self.mpu = MPU(memory=mem)
        self.m = mem
        data = open(PRG + '.prg', 'rb').read()
        base = data[0] | data[1] << 8
        for i, b in enumerate(data[2:]): mem[base + i] = b
        # a stash-ekbol a bekezdes/betukeszlet : a program maga masolja a go utan
        self.raster = 0
        self.keys = set()           # (oszlop-bit index, sor-bit index)
        self.potx = 0x40; self.poty = 0x40
        self.btn = 0
        self.wheel = 0
        mem.subscribe_to_read([0xD011], self.r_d011)
        mem.subscribe_to_read([0xD012], self.r_d012)
        mem.subscribe_to_read([0xDC01], self.r_dc01)
        mem.subscribe_to_read([0xD419], lambda a: self.potx)
        mem.subscribe_to_read([0xD41A], lambda a: self.poty)
        mem.subscribe_to_write([0xDC00], self.w_dc00)
        self.dc00 = 0xFF
        self.reu = bytearray(1 << 20)
        mem.subscribe_to_write([0xDF01], self.w_reu)
        n = int(re.search(r'DOC0LEN\s*=\s*(\d+)', open('doc0len.inc').read()).group(1))
        mem[0x86] = n & 255; mem[0x87] = n >> 8       # zp_len : a start rutin allitja (az emulator a go-nal indul)
        self.mpu.pc = lbl['go']
        ret = lbl['cont'] - 1
        mem[0x1FF] = ret >> 8; mem[0x1FE] = ret & 255
        self.mpu.sp = 0xFD
        self.frames = 0
        self.patched = False
    def _ras(self):
        if os.environ.get('URASTER') == 'cycle':
            self.raster = (self.mpu.processorCycles // 3969) % 312
        else:
            self.raster = (self.raster + 1) % 312
    def r_d011(self, a):
        self._ras()
        return 0x80 if self.raster > 255 else 0x00
    def r_d012(self, a):
        self._ras()
        return self.raster & 255
    def w_dc00(self, a, v): self.dc00 = v
    def w_reu(self, a, v):
        g = lambda i: self.m._subject[0xDF00 + i]
        c64 = g(2) | g(3) << 8; reu = g(4) | g(5) << 8 | g(6) << 16; n = g(7) | g(8) << 8 or 65536
        if v & 0x80:
            if v & 3 == 0:                        # stash : C64 -> REU
                for i in range(n): self.reu[reu + i] = self.m._subject[(c64 + i) & 0xFFFF]
            elif v & 3 == 1:                      # fetch : REU -> C64
                for i in range(n): self.m._subject[(c64 + i) & 0xFFFF] = self.reu[reu + i]
        self.m._subject[0xDF01] = v
    def r_dc01(self, a):
        v = 0xFF
        for col, row in self.keys:
            if not (self.dc00 >> col) & 1: v &= ~(1 << row)
        if self.btn: v &= ~0x10
        if self.wheel == 1: v &= ~0x04
        if self.wheel == 2: v &= ~0x08
        return v & 0xFF
    def run_frame(self):
        """a kovetkezo 'frame' cimkeig fut"""
        n = 0
        first = True
        while True:
            self.mpu.step()
            n += 1
            if self.mpu.pc == lbl['free']:
                if not self.patched:
                    self.m[0xE800] = 0x60        # REND = RTS
                    self.patched = True
                self.frames += 1
                return n
            if n > 5_000_000: raise RuntimeError('tul sok utasitas')
    def mem(self, a): return self.m[a]
    def indices(self):
        import numpy as np
        vp = self.m[0x20] | self.m[0x21] << 8
        r0 = vp % 224
        def page(c): return 0xE0 + c if c < 8 else 0x10 + c
        a = np.full((256, 384), 11, dtype=np.uint8)
        for sy in range(256):
            brow = sy if (sy < 16 or sy >= 240) else 16 + (sy - 16 + r0) % 224
            for c in range(COLS):
                row = sy if c >= FIXC else brow
                b = self.m[page(c) * 256 + row]
                a[sy, OFF + 2 * c] = b & 15; a[sy, OFF + 2 * c + 1] = b >> 4
        return a
    def snapshot(self, name):
        vp = self.m[0x20] | self.m[0x21] << 8
        r0 = vp % 224
        def page(c): return 0xE0 + c if c < 8 else 0x10 + c
        im = Image.new('RGB', (384, 256), PAL[11])
        px = im.load()
        for sy in range(256):
            if sy < 16 or sy >= 240: brow = sy
            else: brow = 16 + (sy - 16 + r0) % 224
            for c in range(COLS):
                row = sy if c >= FIXC else brow
                b = self.m[page(c) * 256 + row]
                px[OFF + 2 * c, sy] = PAL[b & 15]; px[OFF + 2 * c + 1, sy] = PAL[b >> 4]
        im.save(name)
        return vp

if __name__ == '__main__':
    e = Emu()
    e.run_frame()           # a megjelenito indul (init + elso keret)
    e.snapshot('kep_00.png')
    print('indulas kesz, vp =', e.m[0x20] | e.m[0x21] << 8)
    # forgatokonyv : 1) lefele 30 sor-egyseg a W/S gombokkal -> S = (col1,row5) ; 2) vissza
    def hold(keys, frames):
        e.keys = set(keys)
        for _ in range(frames): e.run_frame()
        e.keys = set()
    # S : oszlop-bit 1 (PA1), sor-bit 5
    hold([(1, 5)], 3)
    for _ in range(12): e.run_frame()
    vp = e.snapshot('kep_01.png'); print('S utan vp =', vp)
    hold([(1, 5)], 3)
    for _ in range(30): e.run_frame()
    vp = e.snapshot('kep_02.png'); print('masodik S utan vp =', vp)
    hold([(1, 1)], 3)       # W : fel
    for _ in range(30): e.run_frame()
    vp = e.snapshot('kep_03.png'); print('W utan vp =', vp)
