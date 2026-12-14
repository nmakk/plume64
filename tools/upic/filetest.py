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
SIMBACK = '--simback' in sys.argv
TRACE = '--trace' in sys.argv
it = open('../imgtool/it.bin', 'rb').read()     # 26f-U : the image tool in REU bank 3 $2000 (the cartridge would put it there)
e.reu[0x32000:0x32000 + len(it)] = it
def step(orig=e.step):
    m = e.mpu
    if TRACE and m.pc in (0x2000, 0x0108, 0x0113, 0x0119):
        print('pc %04X sp %02X $01 %02X ram2000 %s' % (m.pc, m.sp, ram[1], bytes(ram[0x2000:0x2004]).hex()))
    if m.pc == 0x0108 and SIMBACK:              # the stub's tool_back : the Upic RAM from bank 1, rts with sp_sv
        ram[0:0xD000] = e.reu[0x10000:0x1D000]
        ram[0xE000:0x10000] = e.reu[0x1E000:0x20000]
        m.sp = ram[L['sp_sv']]
        m.pc = (ram[m.sp + 0x101] | ram[m.sp + 0x102] << 8) + 1
        m.sp = (m.sp + 2) & 255
        ram[1] = 0x35
        log.append('tool %d %d' % (ram[0x2D4], ram[0x2D5]))
        return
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
