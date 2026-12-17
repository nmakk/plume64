"""Runs the image tool (it.bin) in py65 with an emulated REU and compares every slot with ref.py.

usage: ittest.py [png ...]    (default: a set of generated test images)
"""
import io
import os
import sys
import time

from py65.devices.mpu6502 import MPU
from py65.memory import ObservableMemory

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ref

HERE = os.path.dirname(os.path.abspath(__file__))
PB = 0x44                      # the store's physical bank in the test
HDR = 0x1F40


class Reu:
    def __init__(self, mem):
        self.m = mem
        self.reu = bytearray(1 << 24)
        self.regs = bytearray(16)
        mem.subscribe_to_write(range(0xDF00, 0xDF10), self.w)
        mem.subscribe_to_read(range(0xDF00, 0xDF10), self.r)

    def r(self, a):
        return self.regs[a & 15]

    def w(self, a, v):
        self.regs[a & 15] = v
        if a == 0xDF01 and v & 0x80:
            g = self.regs
            c64 = g[2] | g[3] << 8
            ra = g[4] | g[5] << 8 | g[6] << 16
            n = (g[7] | g[8] << 8) or 0x10000
            ram = self.m._subject
            if (ra & 0xFFFF) + n <= 0x10000 and c64 + n <= 0x10000:     # (the fast way : no bank end crossed)
                if v & 3 == 0:
                    self.reu[ra:ra + n] = bytes(ram[c64:c64 + n])
                elif v & 3 == 1:
                    ram[c64:c64 + n] = self.reu[ra:ra + n]
                return v
            bank = ra & 0xFF0000                    # (as the C64U : no carry into the bank byte, the address wraps in its bank)
            for i in range(n):
                a = bank | ((ra + i) & 0xFFFF)
                if v & 3 == 0:
                    self.reu[a] = ram[(c64 + i) & 0xFFFF]
                elif v & 3 == 1:
                    ram[(c64 + i) & 0xFFFF] = self.reu[a]
        return v


def run(raws):
    mem = ObservableMemory()
    reu = Reu(mem)
    code = open(os.path.join(HERE, 'it.bin'), 'rb').read()
    raw = mem._subject
    raw[0x2000:0x2000 + len(code)] = code
    raw[0x02C0] = PB
    raw[0x02C1] = 0
    off = 0
    for k, data in enumerate(raws):
        h = (PB << 16) + k * 0x2000 + HDR
        reu.reu[h] = 1
        reu.reu[h + 1:h + 4] = off.to_bytes(3, 'little')
        reu.reu[h + 4:h + 7] = len(data).to_bytes(3, 'little')
        a = ((PB + 0x20) << 16) + off
        reu.reu[a:a + len(data)] = data
        off += len(data)
    mpu = MPU(memory=mem, pc=0x2000)
    mpu.sp = 0xF0
    t = time.time()
    n = 0
    while mpu.pc != 0x0108:
        mpu.step()
        n += 1
        if n > 2_000_000_000:
            raise SystemExit('runaway')
    dt = time.time() - t
    out = []
    for k in range(len(raws)):
        base = (PB << 16) + k * 0x2000
        st = reu.reu[base + HDR]
        w, h = reu.reu[base + HDR + 7], reu.reu[base + HDR + 8]
        out.append((st, w, h, bytes(reu.reu[base:base + ((w + 1) // 2) * h])))
    return out, mpu.processorCycles, n, dt


def samples():
    from PIL import Image, ImageDraw
    def pic(w, h, seed):
        im = Image.new('RGB', (w, h))
        px = im.load()
        for y in range(h):
            for x in range(w):
                px[x, y] = ((x * 255) // w, (y * 255) // h, ((x + y + seed * 40) * 3) & 255)
        d = ImageDraw.Draw(im)
        d.ellipse((w // 4, h // 4, w * 3 // 4, h * 3 // 4), fill=(255, 255, 0), outline=(0, 0, 0), width=2)
        return im
    def enc(im, **kw):
        b = io.BytesIO()
        im.save(b, 'PNG', **kw)
        return b.getvalue()
    s = []
    s.append(('pal 64x48', enc(pic(64, 48, 3).quantize(16))))
    s.append(('rgb 240x180', enc(pic(240, 180, 1))))
    s.append(('rgba 90x120', enc(pic(90, 120, 2).convert('RGBA'))))
    s.append(('grey 50x40', enc(pic(50, 40, 4).convert('L'))))
    s.append(('1bit 33x20', enc(pic(33, 20, 5).convert('1'))))
    s.append(('stored 30x30', enc(pic(30, 30, 6), compress_level=0)))
    s.append(('pal4 37x25', enc(pic(37, 25, 7).quantize(16), bits=4)))
    s.append(('koala', c64pic(1)))
    s.append(('artstudio', c64pic(0)))
    def jpg(im, **kw):
        b = io.BytesIO()
        im.save(b, 'JPEG', quality=85, **kw)
        return b.getvalue()
    s.append(('jpeg420 64x48', jpg(pic(64, 48, 1))))
    s.append(('jpeg444 40x30', jpg(pic(40, 30, 2), subsampling=0)))
    s.append(('jpeg422 50x26', jpg(pic(50, 26, 3), subsampling=1)))
    s.append(('jpegL 36x20', jpg(pic(36, 20, 4).convert('L'))))
    s.append(('jpegodd 23x17', jpg(pic(23, 17, 5))))
    s.append(('jpegrst 48x32', jpg(pic(48, 32, 6), restart_marker_blocks=2)))
    s.append(('jpegprog 40x30', jpg(pic(40, 30, 7), progressive=True)))
    return s


def c64pic(koala):
    """a C64 picture : stripes and a circle in the bitmap, varied cell colours"""
    bm = bytearray(8000)
    for y in range(200):
        for x in range(320):
            on = (x - 160) ** 2 + (y - 100) ** 2 < 70 ** 2
            if koala:
                v = (x // 2 + y // 3) % 4 if on else (y // 25) % 4
                if x % 2 == 0:
                    c = (y >> 3) * 40 + x // 8
                    bm[c * 8 + (y & 7)] |= v << (6 - 2 * ((x // 2) % 4))
            elif on ^ ((x // 6 + y // 6) % 2 == 0):
                c = (y >> 3) * 40 + x // 8
                bm[c * 8 + (y & 7)] |= 0x80 >> (x % 8)
    sc = bytes(((c * 7) % 16) << 4 | (c * 3 + 1) % 16 for c in range(1000))
    if koala:
        co = bytes((c * 5 + 2) % 16 for c in range(1000))
        return b'\x00\x60' + bytes(bm) + sc + co + b'\x06'
    return b'\x00\x20' + bytes(bm) + sc + b'\x00' + bytes(6)


def main():
    if len(sys.argv) > 1:
        items = [(p, open(p, 'rb').read()) for p in sys.argv[1:]]
    else:
        items = samples()
    out, cyc, n, dt = run([d for _, d in items])
    print('%d instructions, %d cycles (%.2f s at 64 MHz), %.1f s emulated' % (n, cyc, cyc / 64e6, dt))
    bad = 0
    for (name, data), (st, w, h, px) in zip(items, out):
        r = ref.any_rgb(data)
        if r is None:                                       # (a picture it does not read : state 3)
            ok = st == 3
            print('%s  %-14s not read (state %d)' % ('ok ' if ok else 'FAIL', name, st))
            bad += not ok
            continue
        rgb, W, H = r
        ow, oh, exp = ref.slot(rgb, W, H)
        ok = st == 2 and (w, h) == (ow, oh) and px == exp
        if not ok:
            bad += 1
            diff = sum(1 for a, b in zip(px, exp) if a != b) if len(px) == len(exp) else -1
            print('FAIL %-14s state %d size %dx%d (ref %dx%d) bytes differing %d' % (name, st, w, h, ow, oh, diff))
        else:
            print('ok   %-14s %dx%d -> %dx%d' % (name, W, H, w, h))
        if st == 2:
            ref.to_image(w, h, px).save('/tmp/it_%s.png' % os.path.basename(name.split()[0]))
    print('failures:', bad)
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
