#!/usr/bin/env python3
"""Sample document in the PlumE 26d text format -> doc0.bin (internal codes, markers, alignment codes)."""
lat1 = [143,169,144,63,63,167,165,145,147,146,148,149,63,171,150,151,63,63,63,173,152,63,180,63,
        166,153,175,154,155,63,63,63,128,168,129,63,130,164,162,131,133,132,134,135,63,170,136,137,
        63,63,63,172,138,63,139,63,163,140,174,141,142,63,63,63]
EXTRA = {'ő':176, 'Ő':177, 'ű':178, 'Ű':179, '«':158, '»':159, '°':160, '€':161,
         '„':182, '”':183, '“':184, '‘':185, '’':186, '–':187, '—':188, '•':189}
RVS = [0x18,0x19,0x1A,0x1B,0x1C,0x1D,0x1E,0x1F,0x01,0x02,0x03,0x04,0x05,0x06,0x07,0x08,0x0E,0x0F]
def code(ch):
    o = ord(ch)
    if 32 <= o < 127: return o
    if ch in EXTRA: return EXTRA[ch]
    if 0xC0 <= o <= 0xFF and lat1[o-0xC0] != 63: return lat1[o-0xC0]
    return ord('?')
def mark(st):
    if st & 0x80:
        k = (((st >> 3) & 7) + 1 if st & 0x40 else 0) * 2 + (st & 1)
        return RVS[k]
    if st & 0x40: return 0xC0 | (st & 0x3F)
    return 0x10 | (st & 7)
B, I, U = 1, 2, 4
def col(c, s=0): return 0x40 | (c << 3) | s
out = bytearray()
def t(s):
    for ch in s: out.append(13 if ch == '\n' else code(ch))
def m(st): out.append(mark(st))
CEN, RIG, JUS = 0x0B, 0x0C, 0x09
out.append(CEN); m(B); t("PlumE on Upic"); m(0); t("\n")
out.append(CEN); m(I); t("a word processor for the C64 Ultimate"); m(0); t("\n\n")
t("Sixteen colours per pixel, and no colour clash at all: "); m(col(2)); t("red"); m(0); t(", ")
m(col(5)); t("green"); m(0); t(", "); m(col(6)); t("blue"); m(0); t(" and "); m(col(4)); t("purple"); m(0)
t(" words sit right next to each other, even l"); m(col(2)); t("e"); m(col(5)); t("t"); m(col(6)); t("t"); m(col(4)); t("e"); m(col(7)); t("r"); m(0); t("s. ")
t("Styles: "); m(B); t("bold"); m(0); t(", "); m(I); t("italic"); m(0); t(", "); m(U); t("underlined"); m(0); t(" and "); m(B|I|U); t("all three"); m(0); t(". ")
m(0x80); t(" RVS marks a phrase "); m(0); t(" in reverse video.\n\n")
out.append(JUS)
t("Árvíztűrő tükörfúrógép, ÁRVÍZTŰRŐ TÜKÖRFÚRÓGÉP: accented letters are typed with C= and saved as UTF-8. "
  "This paragraph is justified: the spaces grow so that both edges of the text are straight, "
  "except on the last line of the paragraph, which stays flush left as it should.\n\n")
out.append(RIG); t("Right aligned line\n")
out.append(CEN); t("Centred line\n\n")
for k in range(1, 46):
    t("Line %d of the scrolling test. The quick brown fox jumps over the lazy dog.\n" % k)
    if k % 25 == 0:
        m(B); t("Section %d" % (k // 25)); m(0); t("\n")
t("„Typographic” ‘quotes’ – dashes — and • bullets.\n")
import sys
if 'empty' in sys.argv: out = bytearray()       # the cartridge build starts with an empty document
with open('doc0.bin', 'wb') as f_: f_.write(out)        # (closed now : PyPy flushes late)
print('doc0.bin', len(out), 'bytes')
