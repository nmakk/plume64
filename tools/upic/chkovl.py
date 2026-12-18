"""chkovl.py main.s : cc65 puts a function's own tables (static const, the word of a goto label) in the rodata segment ; in an overlay
that is the code segment too, so they land at the function's entry and run as code (a jam or a BRK). Every such function is an error."""
import sys, re
proc = None; seg = None; bad = []
for l in open(sys.argv[1], errors='replace'):
    t = l.split(';')[0].strip()
    if t.startswith('.segment'): seg = t.split('"')[1]
    elif t.startswith('.proc'): proc = t.split()[1].rstrip(':'); pseg = None
    elif t.startswith('.endproc'): proc = None
    elif proc and t and not t.endswith(':') and not t.startswith('.dbg'):
        if t.startswith('.'):
            if re.match(r'\.(byte|word|addr|res|dword)\b', t) and seg.startswith('OVERLAY') and proc not in bad: bad.append(proc)
for p in bad: print('DATA INSIDE THE OVERLAY FUNCTION', p, ': move the table to file level, no goto')
sys.exit(bool(bad))
