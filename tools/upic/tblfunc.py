"""tblfunc.py : 26f-U formulas : big values, thousands, %, 4 decimals inside, functions, directions, circles, errors passed on,
results before their formula (passes), too narrow columns ; random expressions against Python."""
import sys, os, random
from fractions import Fraction as Fr
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
B, C = b'\xbe', b'\xbf'
def border(ws): return B + bytes([0x20 + len(ws)] + [0x20 + w for w in ws]) + b'\r'
def content(cells): return b''.join(C + c.encode('latin1') for c in cells) + b'\r'
def table(rows, T): return border(T) + b''.join(content(r) + border(T) for r in rows)
fails = 0; worst = 0
def run(rows, T, again=False):
    global worst
    with open('/tmp/tblfunc_doc%d.bin' % os.getpid(), 'wb') as f: f.write(b'Above.\r' + table(rows, T) + b'Below.\r')
    emu.DOC0 = '/tmp/tblfunc_doc%d.bin' % os.getpid()
    e = emu.Emu(); L = emu.lbl; ram = e.mem.ram; m = e.mpu
    e.run_frames(60); e.run_until('loop'); sp = m.sp; os.remove(emu.DOC0)
    TX = emu.const('TEXT'); txt = lambda: bytes(ram[TX:TX + (ram[L['doclen']] | ram[L['doclen'] + 1] << 8)])
    def calc():
        for addr, a in ((L['ovl_use'], L['OV_FILE'] if 'OV_FILE' in L else 9), (L['calc_all'], None)):
            ram[0x100 + sp] = 0xFF; ram[0xFF + sp] = 0xEF; m.sp = sp - 2; sv = m.pc; m.pc = addr
            if a is not None: m.a = a
            while m.pc != 0xFFF0: e.step()
            m.pc = sv; m.sp = sp
    c0 = m.processorCycles; calc(); t = txt()
    print('(%d formulas : %d cycles)' % (sum(x.startswith('=') for r in rows for x in r), m.processorCycles - c0))
    if again: calc(); check('worked out again : the same', txt() == t)
    cells = {}; r = 0
    for l in t.split(b'\r'):
        if l.startswith(B): r += 1; continue
        if l.startswith(C):
            for c, p in enumerate(l.split(C)[1:]): cells[(r, c)] = cells.get((r, c), b'') + p
    check('the table whole', t.startswith(b'Above.\r' + B) and t.endswith(b'Below.\r') and all(l.count(C) == len(T) for l in t.split(b'\r') if l.startswith(C)))
    firsts = [b for a, b in zip(t.split(b'\r'), t.split(b'\r')[1:]) if a.startswith(B) and b.startswith(C)]
    res = lambda r, c: cells[(r, c)][1:].split(b' =')[0].decode('latin1') if cells[(r, c)].startswith(b'=') else None
    for r in range(len(rows)):                  # the result starts on the row's first line (26f-U : a long one wraps on)
        for c in range(len(T)):
            if rows[r][c].startswith('='):
                f = firsts[r].split(C)[c + 1].decode('latin1').strip()
                check('', len(f) > 1 and ('=' + res(r + 1, c)).startswith(f), (firsts[r], cells[(r + 1, c)]))
    return res
def check(name, ok, info=''):
    global fails
    if name or not ok: print('%-52s %s %s' % (name[:52], 'OK' if ok else 'FAIL', '' if ok else info))
    fails += not ok
def fmt(v):
    s = '-' if v < 0 else ''; n = int(abs(v) * 100 + Fr(1, 2))
    if not n: return '0'
    return s + str(n // 100) + (',%02d' % (n % 100) if n % 100 else '')
def many(title, data, forms, w=38):
    """data : cells of column A ; forms : (formula, the result) in column B"""
    n = max(len(data), len(forms)); rows = [[data[i] if i < len(data) else '', forms[i][0] if i < len(forms) else ''] for i in range(n)]
    res = run(rows, [76 - w, w])
    for i, (f, want) in enumerate(forms): check(title + f, res(i + 1, 1) == want, (res(i + 1, 1), want))
D = ['50 000', '1.250.000', '2,5', '-3', 'text', '', '1,250,000.50', '0.125', '12 db', '2 000 000 000', '1250 000']
many('', D, [('=A1*2', '100000'), ('=A2', '1250000'), ('=A3*A4', '-7,50'), ('=A7', '1250000,50'), ('=A8*1000', '125'), ('=A10*500', '1000000000000'),
    ('=A10*A10', '?'), ('=A1*27%', '13500'), ('=1000*5,5%', '55'), ('=200*0,125', '25'), ('=A11', '1250'), ('=10/3*3', '10')])
many('', D, [('=SUM(A1:A4)', '1299999,50'), ('=AVERAGE(A3:A6)', '-0,25'), ('=MIN(A1:A6)', '-3'), ('=max(a1:a6)', '1250000'), ('=COUNT(A1:A6)', '4'),
    ('=SUM(A3;A4;10)', '9,50'), ('=SUM(A3,A4,A1:A1)', '49999,50'), ('=COUNT(A5;A6;A1)', '1'), ('=MAX(A4*2;-7)', '-6'), ('=MIN(5;3;4)+1', '4'),
    ('=AVERAGE(1;2)*SUM(2;SUM(3;MAX(1;4)))', '13,50')])
many('', D, [('=SUM(LEFT)', '50000'), ('=sum(left)+1', '1250001'), ('=AVERAGE(A5:A6)', '?'), ('=MIN(A5:A6)', '0'), ('=SUM(A1', '?'), ('=SUM()', '?'), ('=ABOVE', '?'),
    ('=FOO(A1)', '?'), ('=1/0', '?'), ('=SUM(A1:A2;)', '?'), ('=-(2+3)*-4', '20')])
many('', D, [('=ROUND(1234,567;0)', '1235'), ('=ROUND(-2,5;0)', '-3'), ('=ROUND(1,2345;3)*1000', '1235'), ('=ROUND(1,2344;3)*1000', '1234'), ('=ROUND(1249;-2)', '1200'),
    ('=ROUND(A2/3;0)', '416667'), ('=ROUND(1,2345;9)*10000', '12345'), ('=ROUND(0,04;1)', '0'), ('=INT(7,99)', '7'), ('=INT(-7,99)+INT(A1)', '49993'), ('=ABS(A4)+ABS(3)', '6')])
many('', D, [('=PRODUCT(A3:A6)', '-7,50'), ('=PRODUCT(2;3;A3:A4)', '-45'), ('=PRODUCT(A5:A6)', '0'), ('=product(left)', '-3'), ('=MOD(17;5)', '2'), ('=MOD(-7,5;2)', '-1,50'),
    ('=MOD(5;0)', '?'), ('=SIGN(-3)+SIGN(0)*10+SIGN(A1)*100', '99'), ('=2^10', '1024'), ('=-2^2', '-4'), ('=10^12', '1000000000000')])
many('', D, [('=1,1^2', '1,21'), ('=5^0', '1'), ('=2^-1', '?'), ('=4^0,5', '?'), ('=10^13', '?'), ('=2*3^2+1', '19'), ('=(1+1)^3%', '0,08'), ('=ROUND(5)', '?'), ('=INT(1;2)', '?'),
    ('=ROUND(SUM(A3;PRODUCT(2;INT(1,9)));0)', '5'), ('=ROUND(A2*27%;0)', '337500')])
r = run([['Item', 'Price', 'Qty', 'Sum'], ['a', '50 000', '2', '=B2*C2'], ['b', '9 000', '2', '=B3*C3'], ['', '', '', ''], ['total', '', '', '=SUM(ABOVE)'],
         ['', '=SUM(BELOW)', '=SUM(RIGHT)', '=D5'], ['', '7', '=D7', '=C7']], [16, 20, 20, 20], again=True)
check('=SUM(ABOVE) 118000', r(5, 3) == '118000', r(5, 3)); check('=SUM(BELOW) 7, =SUM(RIGHT) 118000', (r(6, 1), r(6, 2)) == ('7', '118000'), (r(6, 1), r(6, 2)))
check('a circle of two : ?', (r(7, 2), r(7, 3)) == ('?', '?'), (r(7, 2), r(7, 3)))
r = run([['=B3*2', '=A1+1'], ['x', '=SUM(ABOVE)+A1'], ['', '=B4+1'], ['', '=SUM(B5:B6)'], ['', '3'], ['', '4']], [38, 38], again=True)
check('results used before their formula', (r(1, 0), r(1, 1), r(2, 1), r(3, 1), r(4, 1)) == ('16', '17', '33', '8', '7'), [r(1, 0), r(1, 1), r(2, 1), r(3, 1), r(4, 1)])
r = run([['=SUM(ABOVE)', '=A3'], ['=A4*1', '=SUM(LEFT)'], ['=1/0', '=A3+1'], ['=SUM(ABOVE)', '=B3*0']], [38, 38])
check('circles through a direction, errors passed on', [r(i, c) for i in (1, 2, 3, 4) for c in (0, 1)] == ['0', '?', '?', '?', '?', '?', '?', '?'], [r(i, c) for i in (1, 2, 3, 4) for c in (0, 1)])
r = run([['1 250 000', '=A1', '=A1*1000', '=A1+0,55', '=C1']], [16, 12, 12, 12, 24])
check('narrow columns : the result whole (wrapped, no #)', [r(1, c) for c in range(1, 5)] == ['1250000', '1250000000', '1250000,55', '1250000000'], [r(1, c) for c in range(1, 5)])
rnd = random.Random(int(sys.argv[1]) if len(sys.argv) > 1 else 1)
t4 = lambda x: Fr(int(abs(x) * 10000), 10000) * (1 if x >= 0 else -1)
def expr(d):
    k = rnd.random()
    if d == 0 or k < .25:
        v = rnd.choice([rnd.randint(0, 99), rnd.randint(0, 10 ** 9), Fr(rnd.randint(0, 10 ** 6), 100), Fr(rnd.randint(0, 99999), 10000)])
        i = int(v); f = v - i; s = format(i, ',').replace(',', rnd.choice(['', ' '])) if i < 10 ** 12 else str(i)
        return s + (',' + ('%04d' % int(f * 10000)).rstrip('0') if f else ''), Fr(v)
    a, x = expr(d - 1)
    if k < .35: return '(' + a + ')%', t4(x / 100)
    if k < .42: return '-(' + a + ')', -x
    b, y = expr(d - 1); o = rnd.choice('+-*/')
    if o == '/' and not y: o = '+'
    v = {'+': lambda: x + y, '-': lambda: x - y, '*': lambda: t4(x * y), '/': lambda: t4(x / y)}[o]()
    return '(' + a + ')' + o + '(' + b + ')', v
F = []
while len(F) < 36:
    f, v = expr(3)
    if len(f) < 90: F.append(('=' + f, fmt(v) if abs(v) < 10 ** 12 else None))
LIM = 2 ** 55 / 10 ** 4
for k in range(0, len(F), 12):
    part = F[k:k + 12]; res = run([['', f] for f, v in part], [10, 66])
    for i, (f, v) in enumerate(part):
        g = res(i + 1, 1); check('random ' + f, g == v or (v is None) or g == '?' and len(f) > 30 and False, (g, v))
print('failures:', fails)
sys.exit(fails != 0)
