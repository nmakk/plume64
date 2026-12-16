"""Reference for the image tool (it.s): the same integer scaling and dithering, for byte-exact comparison.

slot(rgb, W, H) -> (ow, oh, bytes)   rgb: list of rows, each a list of (r, g, b)
png_rgb(data) -> (rgb, W, H)         decodes with Pillow, converted the way it.s does
"""
import io

PAL = [(0x00, 0x00, 0x00), (0xFF, 0xFF, 0xFF), (0x68, 0x37, 0x2B), (0x70, 0xA4, 0xB2),
       (0x6F, 0x3D, 0x86), (0x58, 0x8D, 0x43), (0x35, 0x28, 0x79), (0xB8, 0xC7, 0x6F),
       (0x6F, 0x4F, 0x25), (0x43, 0x39, 0x00), (0x9A, 0x67, 0x59), (0x44, 0x44, 0x44),
       (0x6C, 0x6C, 0x6C), (0x9A, 0xD2, 0x84), (0x6C, 0x5E, 0xB5), (0x95, 0x95, 0x95)]
MAXW, MAXH = 160, 100


def nearest(v):
    best, bi = None, 0
    for i, p in enumerate(PAL):
        d = sum((abs(v[k] - p[k]) >> 1) ** 2 for k in range(3))
        if best is None or d < best:
            best, bi = d, i
    return bi


LUT = [nearest((r * 17, g * 17, b * 17)) for r in range(16) for g in range(16) for b in range(16)]


def fit(W, H):
    if W <= MAXW and H <= MAXH:
        return W, H
    if W * MAXH >= H * MAXW:
        return MAXW, max(1, (H * MAXW + W // 2) // W)
    return max(1, (W * MAXH + H // 2) // H), MAXH


def over_white(c, a):
    return c + (((255 - c) * (255 - a)) >> 8)


def slot(rgb, W, H):
    ow, oh = fit(W, H)
    stride = (ow + 1) // 2
    out = bytearray(stride * oh)
    acc = [[0, 0, 0, 0] for _ in range(ow)]
    ecur = [[0, 0, 0] for _ in range(ow + 2)]
    enext = [[0, 0, 0] for _ in range(ow + 2)]
    oy = 0
    ey = 0
    for y in range(H):
        ox, ex = 0, 0
        for x in range(W):
            r, g, b = rgb[y][x]
            a = acc[ox]
            a[0] += r; a[1] += g; a[2] += b; a[3] += 1
            ex += ow
            if ex >= W:
                ex -= W
                ox += 1
        ey += oh
        if ey >= H:
            ey -= H
            row = out[oy * stride:(oy + 1) * stride]
            for x in range(ow):
                s = acc[x]
                c = s[3]
                v = [(s[k] + c // 2) // c for k in range(3)]
                v = [max(0, min(255, v[k] + (ecur[x + 1][k] >> 4))) for k in range(3)]
                bi = LUT[(v[0] >> 4) * 256 + (v[1] >> 4) * 16 + (v[2] >> 4)]
                for k in range(3):
                    e = v[k] - PAL[bi][k]
                    ecur[x + 2][k] += 7 * e
                    enext[x][k] += 3 * e
                    enext[x + 1][k] += 5 * e
                    enext[x + 2][k] += e
                if x & 1:
                    row[x >> 1] |= bi << 4
                else:
                    row[x >> 1] = bi
            out[oy * stride:(oy + 1) * stride] = row
            ecur = enext
            enext = [[0, 0, 0] for _ in range(ow + 2)]
            acc = [[0, 0, 0, 0] for _ in range(ow)]
            oy += 1
    return ow, oh, bytes(out)


def png_rgb(data):
    from PIL import Image
    im = Image.open(io.BytesIO(data))
    W, H = im.size
    m = im.mode
    if m in ('I;16', 'I;16B', 'I'):
        px = list(im.getdata())
        rows = [[(v >> 8,) * 3 for v in px[y * W:(y + 1) * W]] for y in range(H)]
        return rows, W, H
    if m == 'P':
        im = im.convert('RGB')
        m = 'RGB'
    if m in ('1', 'L'):
        im = im.convert('L')
        px = list(im.getdata())
        return [[(v, v, v) for v in px[y * W:(y + 1) * W]] for y in range(H)], W, H
    if m == 'LA':
        px = list(im.getdata())
        return [[(over_white(v, a),) * 3 for v, a in px[y * W:(y + 1) * W]] for y in range(H)], W, H
    if m == 'RGBA':
        px = list(im.getdata())
        return [[tuple(over_white(c, a) for c in (r, g, b)) for r, g, b, a in px[y * W:(y + 1) * W]]
                for y in range(H)], W, H
    im = im.convert('RGB')
    px = list(im.getdata())
    return [px[y * W:(y + 1) * W] for y in range(H)], W, H


def c64_rgb(data):
    """Koala (10003..10010 bytes) / Art Studio hires (9002..9010) -> 320 x 200 rgb ; None : not one"""
    n = len(data)
    koala = 10003 <= n <= 10010
    if not koala and not 9002 <= n <= 9010:
        return None
    bm, sc, co = data[2:8002], data[8002:9002], data[9002:10002]
    bg = data[10002] & 15 if koala else 0
    rows = []
    for y in range(200):
        row = []
        for cx in range(40):
            c = (y >> 3) * 40 + cx
            b = bm[c * 8 + (y & 7)]
            if koala:
                cols = (bg, sc[c] >> 4, sc[c] & 15, co[c] & 15)
                for i in range(4):
                    row += [PAL[cols[(b >> (6 - 2 * i)) & 3]]] * 2
            else:
                for i in range(8):
                    row.append(PAL[sc[c] >> 4 if b & (0x80 >> i) else sc[c] & 15])
        rows.append(row)
    return rows, 320, 200


def any_rgb(data):
    if data[:2] == b'\xff\xd8':
        return jpeg_rgb(data)
    return c64_rgb(data) or png_rgb(data)


def to_image(ow, oh, data, scale=3):
    from PIL import Image
    stride = (ow + 1) // 2
    im = Image.new('RGB', (ow, oh))
    for y in range(oh):
        for x in range(ow):
            b = data[y * stride + (x >> 1)]
            im.putpixel((x, y), PAL[(b & 15) if not x & 1 else (b >> 4)])
    return im.resize((ow * scale, oh * scale), Image.NEAREST)


# ---------------- JPEG (baseline) : the integer model of it.s (IJG "ifast" IDCT, 16-bit wrapping arithmetic) ----------------
ZZ = [0, 1, 8, 16, 9, 2, 3, 10, 17, 24, 32, 25, 18, 11, 4, 5, 12, 19, 26, 33, 40, 48, 41, 34, 27, 20, 13, 6, 7, 14, 21,
      28, 35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23, 30, 37, 44, 51, 58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61,
      54, 47, 55, 62, 63]
AAN = [16384, 22725, 21407, 19266, 16384, 12873, 8867, 4520, 22725, 31521, 29692, 26722, 22725, 17855, 12299, 6270,
       21407, 29692, 27969, 25172, 21407, 16819, 11585, 5906, 19266, 26722, 25172, 22654, 19266, 15137, 10426, 5315,
       16384, 22725, 21407, 19266, 16384, 12873, 8867, 4520, 12873, 17855, 16819, 15137, 12873, 10114, 6967, 3552,
       8867, 12299, 11585, 10426, 8867, 6967, 4799, 2446, 4520, 6270, 5906, 5315, 4520, 3552, 2446, 1247]


def s16(x):
    x &= 0xFFFF
    return x - 0x10000 if x & 0x8000 else x


def _mc(x, c):
    return s16((x * c) >> 8)


def _idct1(v):
    """one 8-point pass (jidctfst), every result 16 bits"""
    t10 = s16(v[0] + v[4]); t11 = s16(v[0] - v[4])
    t13 = s16(v[2] + v[6]); t12 = s16(_mc(s16(v[2] - v[6]), 362) - t13)
    t0 = s16(t10 + t13); t3 = s16(t10 - t13); t1 = s16(t11 + t12); t2 = s16(t11 - t12)
    z13 = s16(v[5] + v[3]); z10 = s16(v[5] - v[3]); z11 = s16(v[1] + v[7]); z12 = s16(v[1] - v[7])
    t7 = s16(z11 + z13)
    t11 = _mc(s16(z11 - z13), 362)
    z5 = _mc(s16(z10 + z12), 473)
    t10 = s16(_mc(z12, 277) - z5)
    t12 = s16(z5 - _mc(z10, 669))
    t6 = s16(t12 - t7); t5 = s16(t11 - t6); t4 = s16(t10 + t5)
    return [s16(t0 + t7), s16(t1 + t6), s16(t2 + t5), s16(t3 - t4), s16(t3 + t4), s16(t2 - t5), s16(t1 - t6),
            s16(t0 - t7)]


def idct(blk):
    ws = [0] * 64
    for c in range(8):
        o = _idct1([blk[r * 8 + c] for r in range(8)])
        for r in range(8):
            ws[r * 8 + c] = o[r]
    out = [0] * 64
    for r in range(8):
        o = _idct1(ws[r * 8:r * 8 + 8])
        for c in range(8):
            out[r * 8 + c] = max(0, min(255, (o[c] >> 5) + 128))
    return out


CRR = [((c - 128) * 359 + 128) >> 8 for c in range(256)]
CBB = [((c - 128) * 454 + 128) >> 8 for c in range(256)]
CBG = [((c - 128) * 88 + 128) >> 8 for c in range(256)]
CRG = [((c - 128) * 183 + 128) >> 8 for c in range(256)]


def ycc(y, cb, cr):
    cl = lambda v: max(0, min(255, v))
    return cl(y + CRR[cr]), cl(y - CBG[cb] - CRG[cr]), cl(y + CBB[cb])


class _Bits:
    def __init__(self, d, p):
        self.d, self.p, self.buf, self.n, self.mark = d, p, 0, 0, None

    def byte(self):
        if self.mark is not None or self.p >= len(self.d):
            return 0
        b = self.d[self.p]; self.p += 1
        if b == 0xFF:
            c = self.d[self.p] if self.p < len(self.d) else 0
            if c == 0:
                self.p += 1
            else:
                self.mark = c; self.p += 1
                return 0
        return b

    def bit(self):
        if self.n == 0:
            self.buf, self.n = self.byte(), 8
        self.n -= 1
        return (self.buf >> self.n) & 1

    def get(self, s):
        v = 0
        for _ in range(s):
            v = v * 2 + self.bit()
        return v

    def restart(self):
        self.n = 0
        if self.mark is None:                      # (to the next marker)
            while self.p < len(self.d) - 1 and not (self.d[self.p] == 0xFF and self.d[self.p + 1] not in (0, 0xFF)):
                self.p += 1
            self.p += 2
        self.mark = None


def _huff(bits, vals):
    """canonical table : for each length 1..16 the bound (mincode + count) and vals index - mincode (low byte)"""
    code, k, bound, delta = 0, 0, [], []
    for l in range(16):
        bound.append(code + bits[l]); delta.append((k - code) & 255)
        k += bits[l]; code = (code + bits[l]) << 1
    return bound, delta, vals


def _dec(b, h):
    bound, delta, vals = h
    code = 0
    for l in range(16):
        code = code * 2 + b.bit()
        if code < bound[l]:
            return vals[(code + delta[l]) & 255]
    return 0


def _ext(v, s):
    return v - (1 << s) + 1 if s and v < (1 << (s - 1)) else v


def jpeg_rgb(data):
    """-> (rgb rows, W, H) as it.s feeds its scaler (a big picture : one pixel per 8 x 8 block, DC only) ; None : not one it reads"""
    d = data
    if d[:2] != b'\xff\xd8':
        return None
    p, q, hts, comps, dri = 2, {}, {}, None, 0
    while True:
        while p < len(d) and d[p] != 0xFF:
            p += 1
        while p < len(d) and d[p] == 0xFF:
            p += 1
        if p >= len(d):
            return None
        m = d[p]; p += 1
        if m in (0xD8, 0x01) or 0xD0 <= m <= 0xD7:
            continue
        if m == 0xD9:
            return None
        ln = d[p] << 8 | d[p + 1]; seg = d[p + 2:p + ln]; p += ln
        if m in (0xC0, 0xC1):
            if seg[0] != 8:
                return None
            H, W, nf = seg[1] << 8 | seg[2], seg[3] << 8 | seg[4], seg[5]
            if nf not in (1, 3) or not W or not H:
                return None
            comps = [(seg[6 + i * 3], seg[7 + i * 3] >> 4, seg[7 + i * 3] & 15, seg[8 + i * 3]) for i in range(nf)]
            if nf == 1:
                comps = [(comps[0][0], 1, 1, comps[0][3])]
            hm = max(c[1] for c in comps); vm = max(c[2] for c in comps)
            for c in comps:
                if c[1] not in (1, 2) or c[2] not in (1, 2) or hm // c[1] not in (1, 2) or hm % c[1] or vm // c[2] not in (1, 2) or vm % c[2]:
                    return None
        elif 0xC2 <= m <= 0xCF and m not in (0xC4, 0xC8, 0xCC):
            return None
        elif m == 0xDB:
            i = 0
            while i < len(seg):
                if seg[i] >> 4:
                    return None
                q[seg[i] & 3] = list(seg[i + 1:i + 65]); i += 65
        elif m == 0xC4:
            i = 0
            while i < len(seg):
                tc, th = seg[i] >> 4, seg[i] & 3
                bits = list(seg[i + 1:i + 17]); n = sum(bits)
                hts[(tc, th)] = _huff(bits, list(seg[i + 17:i + 17 + n]) + [0] * (256 - n)); i += 17 + n
        elif m == 0xDD:
            dri = seg[0] << 8 | seg[1]
        elif m == 0xDA:
            if comps is None or seg[0] != len(comps):
                return None
            sel = {seg[1 + i * 2]: seg[2 + i * 2] for i in range(seg[0])}
            break
    hm = max(c[1] for c in comps); vm = max(c[2] for c in comps)
    mx = (W + hm * 8 - 1) // (hm * 8); my = (H + vm * 8 - 1) // (vm * 8)
    ow, oh = fit(W, H)
    dc = W >= 8 * ow and H >= 8 * oh
    qs = {t: [(v[k] * AAN[ZZ[k]] + 2048) >> 12 for k in range(64)] for t, v in q.items()}
    b = _Bits(d, p)
    pred = [0] * len(comps)
    bs = 1 if dc else 8
    planes = [[[0] * (mx * c[1] * bs) for _ in range(my * c[2] * bs)] for c in comps]
    left = dri
    for mr in range(my):
        for mcx in range(mx):
            if dri:
                if not left:
                    b.restart(); pred = [0] * len(comps); left = dri
                left -= 1
            for ci, (cid, ch, cv, tq) in enumerate(comps):
                hd = hts.get((0, sel[cid] >> 4)); ha = hts.get((1, sel[cid] & 15))
                if hd is None or ha is None or tq not in qs:
                    return None
                for by in range(cv):
                    for bx in range(ch):
                        blk = [0] * 64
                        s = _dec(b, hd)
                        pred[ci] = s16(pred[ci] + _ext(b.get(s), s))
                        blk[0] = s16(pred[ci] * qs[tq][0])
                        k = 1
                        while k < 64:
                            rs = _dec(b, ha); r, s = rs >> 4, rs & 15
                            if s == 0:
                                if r != 15:
                                    break
                                k += 16
                                continue
                            k += r
                            v = _ext(b.get(s), s)
                            if k < 64:
                                blk[ZZ[k]] = s16(v * qs[tq][k])
                            k += 1
                        X = (mcx * ch + bx) * bs; Y = (mr * cv + by) * bs
                        pl = planes[ci]
                        if dc:
                            pl[Y][X] = max(0, min(255, (blk[0] >> 5) + 128))
                        else:
                            o = idct(blk)
                            for r in range(8):
                                pl[Y + r][X:X + 8] = o[r * 8:r * 8 + 8]
    if dc:
        W2, H2 = (W + 7) // 8, (H + 7) // 8
    else:
        W2, H2 = W, H
    sh = [(1 if hm // c[1] == 2 else 0, 1 if vm // c[2] == 2 else 0) for c in comps]
    rows = []
    for y in range(H2):
        row = []
        for x in range(W2):
            yv = planes[0][y >> sh[0][1]][x >> sh[0][0]]
            if len(comps) == 1:
                row.append((yv, yv, yv))
            else:
                row.append(ycc(yv, planes[1][y >> sh[1][1]][x >> sh[1][0]], planes[2][y >> sh[2][1]][x >> sh[2][0]]))
        rows.append(row)
    return rows, W2, H2
