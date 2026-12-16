"""svtest.py : the image tool before a save (PARAM+1 = 1) in py65 : a PNG (decoded), a JPEG (not read), a Koala picture and a
1-byte file in slots 0..3 : the PNG and the JPEG get their RTF shape text after the last picture in the raw area (the file
in hex, byte for byte ; the size as shown in twips), the others and an empty slot none (length 0)."""
import sys, os, re, io
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ittest as it
from py65.devices.mpu6502 import MPU
from py65.memory import ObservableMemory
from PIL import Image
s = it.samples()
png = s[1][1]; koala = s[7][1]
b = io.BytesIO(); Image.new('RGB', (50, 30), (200, 10, 10)).save(b, 'JPEG'); jpg = b.getvalue()
raws = [png, jpg, koala, png[:1]]
mem = ObservableMemory(); reu = it.Reu(mem); raw = mem._subject
code = open(os.path.join(HERE, 'it.bin'), 'rb').read(); raw[0x2000:0x2000 + len(code)] = code
PB = it.PB; raw[0x02C0] = PB; raw[0x02C1] = 1
off = 0
st = [(2, 133, 100), (3, 0, 0), (2, 160, 100), (2, 10, 10)]
for k, d in enumerate(raws):
    h = (PB << 16) + k * 0x2000 + it.HDR
    reu.reu[h:h + 9] = bytes([st[k][0]]) + off.to_bytes(3, 'little') + len(d).to_bytes(3, 'little') + bytes(st[k][1:])
    reu.reu[h + 9:h + 15] = b'\xAA' * 6
    a = ((PB + 0x20) << 16) + off; reu.reu[a:a + len(d)] = d; off += len(d)
reu.reu[(PB << 16) + 5 * 0x2000 + it.HDR + 9:(PB << 16) + 5 * 0x2000 + it.HDR + 15] = b'\x55' * 6   # an empty slot : must become 0
mpu = MPU(memory=mem, pc=0x2000); mpu.sp = 0xF0
n = 0
while mpu.pc != 0x0108:
    mpu.step(); n += 1
    if n > 50_000_000: raise SystemExit('runaway')
print('cycles', mpu.processorCycles, 'raw end', off)
bad = 0
for k in range(6):
    h = (PB << 16) + k * 0x2000 + it.HDR
    t = int.from_bytes(reu.reu[h + 9:h + 12], 'little'); L = int.from_bytes(reu.reu[h + 12:h + 15], 'little')
    txt = bytes(reu.reu[((PB + 0x20) << 16) + t:((PB + 0x20) << 16) + t + L])
    print(k, 'at', t, 'len', L)
    if k in (0, 1):
        tx = txt.replace(b'\x01', b'2').replace(b'\x02', b'2').replace(b'\x03', b'1').decode()
        print('  ', tx[:260].replace('\n', '|'))
        print('   ...', tx[-60:].replace('\n', '|'))
        m = re.search(r'blip\\picwgoal(\d+)\\pichgoal(\d+)\n([0-9a-f\n]+)\}', tx)
        data = bytes.fromhex(m.group(3).replace('\n', ''))
        ok = data == raws[k] and tx.count('{') == tx.count('}') and int(m.group(1)) == (st[k][1] or 160) * 24
        print('   data ok' if ok else '   BAD'); bad += not ok
    elif L != 0:
        print('   BAD : expected no text'); bad += 1
print('failures:', bad)
sys.exit(1 if bad else 0)
