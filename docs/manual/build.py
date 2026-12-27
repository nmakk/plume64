#!/usr/bin/env python3
"""build.py : the PlumE user's manual as a PDF (and one HTML page), from the Markdown chapters.

    build/docenv/bin/python docs/manual/build.py          (from the repository's top folder)

Needs pandoc, Google Chrome and pypdf (python3 -m venv build/docenv && build/docenv/bin/pip install pypdf pillow).
Everything that changes with a release is in manual.json (edition, date, the chapter list) ; the chapters are plain
Markdown that GitHub shows as they are. Conventions in the chapters:
  <kbd>F1</kbd>                    a key (a C64 key cap in the PDF)
  > [!TIP] / [!NOTE] / [!IMPORTANT] / [!WARNING]   a box (as on GitHub)
  ![caption](../images/x.png)      a picture on its own line becomes a numbered figure
  1. 2. 3.                         numbered steps (circled numbers in the PDF)
Two passes : the first PDF tells on which page each heading landed, the second prints the contents with them."""
import html, json, os, re, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
META = json.load(open(os.path.join(HERE, 'manual.json')))
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
OUT_PDF = os.path.join(HERE, META['pdf'])
OUT_HTML = os.path.join(HERE, 'manual.html')
LABELS = {'NOTE': 'Note', 'TIP': 'Tip', 'IMPORTANT': 'Important', 'WARNING': 'Careful', 'CAUTION': 'Careful'}
STRIPES = '<i></i>' * 5

def alerts(md):                                    # GitHub's > [!TIP] boxes -> pandoc fenced divs
    out, box = [], None
    for line in md.split('\n'):
        m = re.match(r'>\s*\[!(\w+)\]\s*$', line)
        if m:
            box = m.group(1).upper(); out += ['', '::: {.box .%s}' % box.lower(), '[%s]{.label}' % LABELS.get(box, box.title()), '']
            continue
        if box:
            if line.startswith('>'): out.append(line[1:].lstrip() if line[1:2] == ' ' else line[1:]); continue
            out += [':::', '']; box = None
        out.append(line)
    if box: out += [':::', '']
    return '\n'.join(out)

def chapter_html(path):
    md = alerts(open(path, encoding='utf-8').read())
    r = subprocess.run(['pandoc', '-f', 'markdown+smart-auto_identifiers+gfm_auto_identifiers', '-t', 'html5', '--wrap=none'],
                       input=md.encode(), capture_output=True, check=True)
    return r.stdout.decode()

def assemble(pages):
    chapters, toc = [], []
    for n, name in enumerate(META['chapters'], 1):
        h = chapter_html(os.path.join(HERE, 'chapters', name))
        h = h.replace('src="../images/', 'src="images/')
        m = re.search(r'<h1[^>]*>(.*?)</h1>', h, re.S)
        title = m.group(1) if m else name
        app = name.startswith('a')                 # (appendices : a-*.md, lettered)
        label = ('Appendix ' + 'ABCDEFGH'[sum(1 for c in META['chapters'][:n] if c.startswith('a')) - 1]) if app else \
                'Chapter ' + ['One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine', 'Ten', 'Eleven', 'Twelve',
                              'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen', 'Seventeen'][n - 1 - sum(1 for c in META['chapters'][:n] if c.startswith('a'))]
        key = 'c%d' % n
        opener = ('<div class="opener"><div class="num">%s</div><h1>%s</h1><div class="band">%s</div></div>'
                  '<span class="marker">@@%s@@</span>' % (label, title, STRIPES, key))
        h = h[:m.start()] + opener + h[m.end():] if m else opener + h
        toc.append(('ch', label.split()[-1] if not app else label.split()[-1], title, key))
        fig = [0]
        def figure(mm):
            fig[0] += 1
            return '<figcaption><span class="fn">Figure %s.%d</span>' % (label.split()[-1][0] if app else n - sum(1 for c in META['chapters'][:n] if c.startswith('a')), fig[0])
        h = re.sub(r'<figcaption>', figure, h)
        k = [0]
        def sec(mm):
            k[0] += 1; sk = '%s-%d' % (key, k[0])
            toc.append(('sec', '', mm.group(2), sk))
            return '<h2%s>%s</h2><span class="marker">@@%s@@</span>' % (mm.group(1), mm.group(2), sk)
        h = re.sub(r'<h2([^>]*)>(.*?)</h2>', sec, h, flags=re.S)
        chapters.append('<section class="chapter">%s</section>' % h)
    rows = []
    for kind, num, title, key in toc:
        p = pages.get(key, '')
        rows.append('<li class="%s"><span class="n">%s</span><span class="t">%s</span><span class="dots"></span><span class="p">%s</span></li>'
                    % (kind, num if kind == 'ch' else '', title, p))
    holes = ''.join('<span style="top:%.1fmm"></span>' % (8 + i * 20.5) for i in range(11))
    cover = ('<div class="cover"><div class="rings">%s</div><div class="brand"><div class="script">Plum<em>E</em></div>'
             '<div class="sub">User\u2019s Manual</div><div class="ed">%s</div></div>'
             '<img class="shot" src="images/shot-letter.png"><div class="stripes">%s</div>'
             '<div class="foot">%s</div></div>' % (holes, META['subtitle'], STRIPES, META['cover_foot']))
    title = ('<div class="front titlepage"><div class="script">PlumE %s</div><div class="sc">User\u2019s Manual</div>'
             '<div class="small">%s</div></div>' % (META['edition'], META['imprint']))
    tocp = '<div class="front toc"><h1>Contents</h1><ol>%s</ol></div>' % ''.join(rows)
    return ('<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>PlumE %s User\u2019s Manual</title>'
            '<link rel="stylesheet" href="style/manual.css"></head><body><div class="rings">%s</div>%s%s%s%s'
            '<div class="endmark">Happy writing!</div></body></html>' % (META['edition'], holes, cover, title, tocp, ''.join(chapters)))

def pdf(htmlfile, out):
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--no-pdf-header-footer', '--generate-pdf-document-outline',
                    '--allow-file-access-from-files', '--virtual-time-budget=20000', '--print-to-pdf=' + out, 'file://' + htmlfile],
                   check=True, capture_output=True)

def heading_pages(path):
    import pypdf
    pages = {}
    for i, pg in enumerate(pypdf.PdfReader(path).pages, 1):
        for key in re.findall(r'@@(c\d+(?:-\d+)?)@@', pg.extract_text() or ''): pages.setdefault(key, i)
    return pages

if __name__ == '__main__':
    open(OUT_HTML, 'w', encoding='utf-8').write(assemble({}))
    pdf(OUT_HTML, OUT_PDF)
    pages = heading_pages(OUT_PDF)
    open(OUT_HTML, 'w', encoding='utf-8').write(assemble(pages))
    pdf(OUT_HTML, OUT_PDF)
    again = heading_pages(OUT_PDF)
    print('%s : %d headings, contents %s' % (os.path.basename(OUT_PDF), len(again), 'ok' if again == pages else 'MOVED (run again)'))
