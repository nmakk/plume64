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
