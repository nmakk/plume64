"""sbclick.py LINES FRAMES : quick clicks on the scroller under the knob : the knob only goes down, never to the end and back"""
import sys, os
sys.path.insert(0, '.')
import emu
L = emu.lbl
N_ = int(sys.argv[1]); d = b'\r'.join(b'Line number %d of the page. It has some more words, so that it is a longer one and goes on in the next line.' % i for i in range(N_))
fn = '/tmp/sbc%d.bin' % os.getpid()
with open(fn, 'wb') as f: f.write(d)
emu.DOC0 = fn; e = emu.Emu(); ram = e.mem.ram; m = e.mpu; e.run_frames(60); e.run_until('loop'); os.remove(fn)
go = e.reu_go
def reu_go(): m.processorCycles += 32 * ((e.mem.io[0xF07] | e.mem.io[0xF08] << 8) or 65536); go()
e.reu_go = reu_go
w = lambda n: ram[L[n]] | ram[L[n] + 1] << 8

g3=lambda n: ram[L[n]]|ram[L[n]+1]<<8|ram[L[n]+2]<<16
log=[]
def step(orig=type(e).step):
    if m.pc==L['draw_knob'] and ram[L['ovl_cur']]==1: log.append((fr[0],ram[L['kn_y']],ram[L['kn_h']],g3('kn_t24'),g3('kn_p24'),g3('kn_v24'),'vp',w('vp'),w('vt'),'wb',g3('win_base'),'exact',ram[L['lines_exact']],'lb',ram[L['lines_before']]|ram[L['lines_before']+1]<<8))
    orig(e)
fr=[0]; e.step=step
def frames(n):
    for _ in range(n): e.run_frames(1); fr[0]+=1
def click(y,dn,gap): ram[L['m_x']]=72; ram[L['m_x']+1]=1; ram[L['m_y']]=y; e.btn=1; frames(dn); e.btn=0; frames(gap)
frames(int(sys.argv[2]))
for y,gaps in ((200,(4,9,15)),):
    for gap in gaps:
        for i in range(14): click(y,3,gap)
ys=[x[1] for x in log]; bad=[(a,b) for a,b in zip(ys,ys[1:]) if b<a]
ok=len(ys)>10 and ys[-1]>ys[0] and not bad
print('quick clicks under the knob : %d drawings, knob %s..%s, back steps %s'%(len(ys),ys[:1],ys[-1:],bad[:6]),'OK' if ok else 'FAIL')
print('failures:',int(not ok)); sys.exit(not ok)
