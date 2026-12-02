#!/usr/bin/env python3
"""Read the editor state from the C64 Ultimate (REST readmem) using the label file."""
import subprocess, sys, emu
ULT='192.168.0.158'
def rd(addr, n):
    r = subprocess.run(['curl','-s',f'http://{ULT}/v1/machine:readmem?address={addr:04X}&length={n}'], capture_output=True)
    return r.stdout
def var(name, n=2):
    b = rd(emu.lbl[name], n); return int.from_bytes(b, 'little')
def inject(idx, mods=0):
    subprocess.run(['curl','-s','-X','PUT',f'http://{ULT}/v1/machine:writemem?address=02E0&data=%02X%02X'%(idx+1,mods)], capture_output=True)
def state():
    return dict(vp=var('vp'), vt=var('vt'), cur=var('cursor'), wb=var('win_base',3), dl=var('doclen'), nl=var('nlines',1),
                ovl=var('ovl_cur',1), kq=(var('kq_h',1),var('kq_t',1)), idle=var('idle',1), uid=var('ui_dirty',1), frm=rd(0xF5,1)[0], vmax=var('vmax'))
if __name__=='__main__': print(state())
