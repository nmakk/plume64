"""filetest.py : the Upic side of the file commands (build with UOPT="-D CRT"), the classic simulated at the $0100 stub."""
import sys, struct
sys.path.insert(0, '.')
import emu
from emu import K
e = emu.Emu()
L = emu.lbl; ram = e.mem.ram
w = lambda n: ram[L[n]] | ram[L[n]+1] << 8
w3 = lambda n: ram[L[n]] | ram[L[n]+1] << 8 | ram[L[n]+2] << 16
log = []
def classic(e):
    r = e.reu
    m, item, fl, banks = r[0x30000:0x30004]
    wb, sl = struct.unpack('<II', bytes(r[0x30004:0x3000C]))
    dl, cur = struct.unpack('<HH', bytes(r[0x30020:0x30024]))
    dirty = r[0x3002C]; umax = r[0x30030] | r[0x30031] << 8
    txt = bytes(r[0x31000:0x31000 + dl])
    log.append(dict(m=m, item=item, banks=banks, wb=wb, sl=sl, dl=dl, cur=cur, dirty=dirty, umax=umax, txt=txt[:20]))
    title = b''
    if (m, item) == (0, 5):                     # save
        r[0x30002] = 2; r[0x3002C] = 0; title = b'hello.rtf'
    elif (m, item) == (0, 1):                   # open : a new document
        doc = b'Opened document\rSecond line of it.\r'
        r[0x31000:0x31000 + len(doc)] = doc
        r[0x30002] = 3
        r[0x30004:0x3000C] = struct.pack('<II', 0, 0)
        r[0x30020:0x30024] = struct.pack('<HH', len(doc), 0)
        r[0x3000C:0x30020] = bytes(20); r[0x30024:0x3002C] = bytes(8)
        r[0x3002C] = 0; title = b'new.rtf'
    r[0x30032:0x30032 + 28] = title.ljust(28, b'\0')
def step(orig=e.step):
    m = e.mpu
    if m.pc == 0x0100:
        classic(e)
        m.pc = (m.memory[m.sp + 0x101] | m.memory[m.sp + 0x102] << 8) + 1
        m.sp = (m.sp + 2) & 255
        ram[1] = 0x35
        return
    orig()
e.step = step
e.run_frames(60)
ram[L['has_cls']] = 1
for ch in 'hello': e.press([K[ch]])
e.run_frames(10)
print('dirty', ram[L['dirty']])
e.press([K['s'], K['CTRL']]); e.run_frames(30)
print(log[-1]); print('title', bytes(ram[0x2E2:0x2E2+12]), 'dirty', ram[L['dirty']], 'doclen', w('doclen'), bytes(ram[0xD000:0xD000+5]) if False else '')
e.snapshot('/tmp/f1.png')
e.press([K['o'], K['CTRL']]); e.run_frames(40)
print(log[-1]); print('title', bytes(ram[0x2E2:0x2E2+12]), 'doclen', w('doclen'), 'nlines', ram[L['nlines']] if 'nlines' in L else '?', 'cursor', w('cursor'))
e.snapshot('/tmp/f2.png')
for ch in 'ab': e.press([K[ch]])
e.run_frames(10)
print('after typing doclen', w('doclen'))
