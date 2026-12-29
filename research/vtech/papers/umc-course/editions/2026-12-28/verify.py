"""Offline checks for the published book. Use --dist after npm run build."""
import argparse
import json
import re
import subprocess
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlsplit

import pymupdf as pdf

COURSE = Path(__file__).resolve().parents[2]
REPO = COURSE.parents[3]
BOOK = COURSE / 'Universal-Marble-Computer-Fixed-Wiring.pdf'
LAB = 'research/vtech/lab/booklet/'
CHAPTERS = json.loads((REPO / LAB / 'chapters.json').read_text())
HOST = 'umc-rust.vercel.app'
PAGES = 61


def check(condition, message):
    if not condition:
        raise ValueError(message)


def check_type(page):
    for run in page.get_texttrace():
        for char, glyph, _, bounds in run['chars']:
            check(glyph and char != 0xfffd, f'missing glyph for U+{char:04X}')
            check(page.rect.contains(pdf.Rect(bounds)), f'text outside page at {bounds}')
    # A font's line box includes room above and below the ink. Allow minor overlap.
    blocks = page.get_text('dict', flags=pdf.TEXTFLAGS_DICT & ~pdf.TEXT_PRESERVE_IMAGES)['blocks']
    seen = []
    for block in blocks:
        for line in block['lines']:
            for span in line['spans']:
                box = pdf.Rect(span['bbox'])
                for prev, text in seen:
                    if box.intersects(prev):
                        overlap = box & prev
                        check(overlap.width < 1 or overlap.height < .25 * min(box.height, prev.height),
                              f"overlapping text {text!r} and {span['text']!r}")
                seen.append((box, span['text']))


def check_url(url, shelf, dist):
    target = urlsplit(url)
    check(target.scheme == 'https' and target.hostname, f'invalid URL {url}')
    if target.hostname == 'github.com' and target.path.startswith('/pauloabelha/umc/'):
        file = unquote(target.path).split('/main/')[-1]
        check((REPO / file).exists(), f'missing repository target {url}')
    if target.hostname != HOST:
        return None
    path = target.path.lstrip('/') or 'index.html'
    check((REPO / shelf.get(path, path)).is_file(), f'missing web source {url}')
    if dist:
        check((REPO / 'dist' / path).is_file(), f'missing web build target {url}')
    if path == LAB + 'index.html':
        query = parse_qs(target.query).get('lesson', [])
        check(len(query) == 1 and query[0] in CHAPTERS, f'unknown lesson {url}')
        return query[0]
    return None


def check_page(page, shelf, dist):
    n = page.number + 1
    check_type(page)
    if n > 1:
        check(page.get_textbox(pdf.Rect(525, 797, 560, 824)).strip() == f'{n:02}', 'wrong folio')
    lessons = set()
    destinations = []
    links = page.get_links()
    for link in links:
        box = link['from']
        check(page.rect.contains(box) and not box.is_empty, f'invalid link bounds {box}')
        if link['kind'] == pdf.LINK_URI:
            lesson = check_url(link['uri'], shelf, dist)
            if lesson:
                if n == 61:
                    params = parse_qs(urlsplit(link['uri']).query)
                    check(params == {'lesson': ['direct-shared'], 'layer': ['umc'], 'returns': ['relay']},
                          'the two-barrel lesson needs its own UMC link')
                lessons.add(lesson)
            continue
        # ReportLab /Fit links can be read as one-based named pages by MuPDF.
        dest = int(link['page']) + (link['kind'] == pdf.LINK_GOTO)
        check(1 <= dest <= PAGES, f'bad destination {dest}')
        destinations.append(dest)
        label = page.get_textbox(box)
        number = re.match(r'(\d+)\b', label) if n == 3 else re.search(r'PAGE\s+(\d+)\s+→', label)
        if number or n == 3:
            check(number and int(number[1]) == dest, f'wrong destination {dest} for {label!r}')
    if n == 1:
        check(2 in destinations or 3 in destinations, "missing start link")
    elif n == 3:
        check(len(set(destinations)) == 19 and 61 in destinations, 'incomplete contents')
    else:
        check(3 in destinations, 'missing contents link')
    if n in (20, 23):
        check(61 in destinations, 'missing two-barrel comparison')
    if n == 61:
        check(61 in CHAPTERS['direct-shared'], 'missing two-barrel chapter entry')
    required = {key for key, pages in CHAPTERS.items() if n in pages}
    check(required <= lessons, f'missing lesson links {required - lessons}')
    return len(links)


def verify(dist=False):
    sources = json.loads(subprocess.check_output([
        'node', '--input-type=module', '-e',
        "import {library} from './vite.config.js'; console.log(JSON.stringify(library))",
    ], cwd=REPO))
    shelf = {'book/' + key: path for key, path in sources.items()}
    path = 'book/' + BOOK.name
    check(REPO / shelf[path] == BOOK, 'wrong published PDF source')
    if dist:
        check((REPO / 'dist' / path).read_bytes() == BOOK.read_bytes(), 'stale PDF in dist')
    with pdf.open(BOOK) as book:
        toc = book.get_toc()
        check(len(book) == len(toc) == PAGES, f'expected {PAGES} pages and {PAGES} bookmarks')
        check(len(CHAPTERS) == 26 and all(p and set(p) <= set(range(1, PAGES+1))
                                         for p in CHAPTERS.values()), 'bad chapter map')
        links = 0
        for n, (level, title, dest) in enumerate(toc, 1):
            check(level == 1 and dest == n and title.startswith(f'{n:02} '), f'bad bookmark {title}')
            try:
                links += check_page(book[n-1], shelf, dist)
            except ValueError as error:
                raise ValueError(f'page {n}: {error}') from error
        print(f'Checked {PAGES} pages and bookmarks, {links} links, {len(CHAPTERS)} lessons.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dist', action='store_true', help='also check built files under dist/')
    verify(parser.parse_args().dist)
