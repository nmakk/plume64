#!/usr/bin/env python3
"""Rewrite out-of-range branches reported by ca65 as  b<inv> *+5 / jmp target."""
import re, subprocess, sys
INV = {'bcc':'bcs','bcs':'bcc','beq':'bne','bne':'beq','bmi':'bpl','bpl':'bmi','bvc':'bvs','bvs':'bvc'}
for it in range(20):
    r = subprocess.run(['ca65','-g','-o','upic.o','upic.s'], capture_output=True, text=True)
    errs = re.findall(r'^(\S+)\((\d+)\): Error: Range error', r.stderr, re.M)
    if not errs:
        print(r.stderr.strip() or 'ok'); break
    byfile = {}
    for f, n in errs: byfile.setdefault(f, set()).add(int(n))
    for f, ns in byfile.items():
        L = open(f).read().split('\n')
        for n in sorted(ns, reverse=True):
            line = L[n-1]
            m = re.match(r'^(\s*(?:[@\w]+:)?\s*)(b(?:cc|cs|eq|ne|mi|pl|vc|vs))\s+(\S+)(.*)$', line)
            if not m: print('cannot fix', f, n, line); sys.exit(1)
            pre, op, tgt, rest = m.groups()
            L[n-1] = f"{pre}{INV[op]} *+5{rest}"
            L.insert(n, f"        jmp {tgt}")
        open(f,'w').write('\n'.join(L))
