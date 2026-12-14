#!/usr/bin/env python3
"""Test RTFs with pictures for PlumE 26f-U (docs/IMAGES-DESIGN.md).

usage: mkrtf.py OUTDIR   (needs Pillow)

Writes:
  img_png.rtf     inline \\pict\\pngblip, truecolour 240x180 (scaled down to 133x100 on load)
  img_jpg.rtf     inline \\pict\\jpegblip, baseline 4:2:0, 200x150
  img_shp.rtf     Word style floating shape (\\shp, \\shppict + \\nonshppict), palette PNG 64x48, left; JPEG at the right
  img_prog.rtf    progressive JPEG (expected: [IMG] placeholder) and an \\emfblip to skip
  img_many.rtf    twelve small pictures between paragraphs (store, layout, paging)
"""
import io
import os
import sys

from PIL import Image, ImageDraw

TEXT = ("A kis herceg egy aprócska bolygón élt, amely alig volt nagyobb egy háznál. "
        "Minden reggel kitakarította a vulkánjait, és kigyomlálta a majomkenyérfák hajtásait, "
        "mert ha az ember elkésik velük, soha többé nem szabadulhat meg tőlük. "
        "Egy nap egy rózsa nyílt ki a bolygón, és a kis herceg nagyon büszke volt rá. ")


def picture(w, h, seed=0):
    im = Image.new("RGB", (w, h))
    px = im.load()
    for y in range(h):
        for x in range(w):
            px[x, y] = ((x * 255) // w, (y * 255) // h, ((x + y + seed * 40) * 3) & 255)
    d = ImageDraw.Draw(im)
    d.ellipse((w // 4, h // 4, w * 3 // 4, h * 3 // 4), fill=(255, 255, 0), outline=(0, 0, 0), width=2)
    d.rectangle((2, 2, w - 3, h - 3), outline=(255, 255, 255), width=2)
    d.text((6, 6), "PlumE %d" % seed, fill=(0, 0, 0))
    return im


def enc(im, fmt, **kw):
    b = io.BytesIO()
    im.save(b, fmt, **kw)
    return b.getvalue()


def hexlines(data):
    h = data.hex()
    return "\n".join(h[i:i + 128] for i in range(0, len(h), 128))


def pict(data, blip, w, h):
    tw = w * 15                                  # twips (1 px = 15 twips at 96 dpi)
    return ("{\\pict\\%s\\picw%d\\pich%d\\picwgoal%d\\pichgoal%d\n%s}"
            % (blip, w, h, tw, h * 15, hexlines(data)))


def shape(data, blip, w, h, right=False):
    tw, th = w * 15, h * 15
    p = pict(data, blip, w, h)
    return ("{\\shp{\\*\\shpinst\\shpleft0\\shptop0\\shpright%d\\shpbottom%d\\shpfhdr0\\shpbxcolumn\\shpbypara"
            "\\shpwr2\\shpwrk%d\\shpfblwtxt0\\shpz0"
            "{\\sp{\\sn shapeType}{\\sv 75}}{\\sp{\\sn posh}{\\sv %d}}{\\sp{\\sn pib}{\\sv %s}}}"
            "{\\shprslt{\\*\\do\\dobxcolumn\\dobypara}}}"
            % (tw, th, 1 if right else 2, 3 if right else 1, p))


def doc(body):
    return ("{\\rtf1\\ansi\\ansicpg1250\\deff0{\\fonttbl{\\f0 Times New Roman;}}\\f0\\fs24\n"
            + body + "}\n")


def u(s):
    return "".join(c if ord(c) < 128 else "\\u%d?" % ord(c) for c in s)


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    files = {}

    big = picture(240, 180, 1)
    files["img_png.rtf"] = doc("\\pard " + u("PNG kép, sorba illesztve:") + "\\par\n"
                               + pict(enc(big, "PNG"), "pngblip", 240, 180)
                               + u(TEXT * 2) + "\\par\n" + u(TEXT) + "\\par\n")

    mid = picture(200, 150, 2)
    files["img_jpg.rtf"] = doc("\\pard " + pict(enc(mid, "JPEG", quality=85, subsampling=2), "jpegblip", 200, 150)
                               + u(TEXT * 3) + "\\par\n")

    small = picture(64, 48, 3).quantize(16)
    jp = picture(120, 90, 4)
    files["img_shp.rtf"] = doc("\\pard " + u("Lebegő alakzat balra (Word):") + "\\par\n"
                               + "{\\*\\shppict" + shape(enc(small, "PNG"), "pngblip", 64, 48) + "}"
                               + "{\\nonshppict" + pict(enc(small, "PNG"), "pngblip", 64, 48) + "}"
                               + u(TEXT * 2) + "\\par\n"
                               + "\\pard\\qr " + shape(enc(jp, "JPEG", quality=80), "jpegblip", 120, 90, right=True)
                               + u(TEXT * 2) + "\\par\n")

    files["img_prog.rtf"] = doc("\\pard " + u("Progresszív JPEG:") + "\\par\n"
                                + pict(enc(mid, "JPEG", quality=80, progressive=True), "jpegblip", 200, 150)
                                + u(TEXT) + "\\par\n"
                                + "{\\pict\\emfblip\\picw10\\pich10 0102030405060708}" + u("EMF után.") + "\\par\n")

    body = ""
    for i in range(12):
        im = picture(48 + i * 8, 32 + i * 5, i)
        body += "\\pard%s " % ("\\qr" if i % 3 == 1 else "\\qc" if i % 3 == 2 else "")
        body += pict(enc(im, "PNG"), "pngblip", im.width, im.height) + u("%d. kép. " % (i + 1) + TEXT) + "\\par\n"
    files["img_many.rtf"] = doc(body)

    for n, s in files.items():
        with open(os.path.join(out, n), "w", encoding="ascii") as f:
            f.write(s)
        print(n, len(s))


if __name__ == "__main__":
    main()
