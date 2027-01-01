"""Offline checks for the published book. Use --dist after npm run build."""
import argparse
import json
import re
import subprocess
from collections import Counter, defaultdict
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlsplit

import pymupdf as pdf

COURSE = Path(__file__).resolve().parents[2]
REPO = COURSE.parents[3]
BOOK = COURSE / 'Universal-Marble-Computer-Fixed-Wiring.pdf'
LAB = 'research/vtech/lab/booklet/'
CHAPTERS = json.loads((REPO / LAB / 'chapters.json').read_text())
HOST = 'umc-rust.vercel.app'
TAGS = [str(i) for i in range(1, 13)] + list('ABCDE')
NUMBER = r'(?:[1-9]\d*|[A-Z])\.[1-9]\d*'
RELAY = {'lesson': ['direct-shared'], 'layer': ['umc'], 'returns': ['relay']}
# The first reference should reach the actual definition, even when pagination
# separates a motivating question or a drawing from the term it introduces.
INDEX_DEFINITIONS = {'RF-bit', 'Abelian', 'FLIP', 'READ', 'Branch', 'Blind', 'Shared Bit', 'Tag system', 'Finite-state machine',
                     'Phase rockers', 'Unsigned word', 'OR', 'Minsky, tape machine'}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def check_type(page, body):
    rect = page.rect
    for run in page.get_texttrace():
        for char, glyph, _, bounds in run['chars']:
            check(glyph and char != 0xfffd, f'missing glyph for U+{char:04X}')
            check(rect.contains(pdf.Rect(bounds)), f'text outside page at {bounds}')
    # A font's line box includes room above and below the ink. Allow minor overlap.
    blocks = body.extractDICT()['blocks']
    spans = [span for b in blocks for line in b['lines'] for span in line['spans']]
    active = []
    for span in sorted(spans, key=lambda s: s['bbox'][1]):
        box = pdf.Rect(span['bbox'])
        active = [(r, t) for r, t in active if r.y1 > box.y0]
        for prev, text in active:
            if box.intersects(prev):
                overlap = box & prev
                check(overlap.width < 1 or overlap.height < .25 * min(box.height, prev.height),
                      f"overlapping text {text!r} and {span['text']!r}")
        active.append((box, span['text']))


def check_url(url, shelf, dist):
    target = urlsplit(url)
    check(target.scheme == 'https' and target.hostname, f'invalid URL {url}')
    if target.hostname == 'github.com' and target.path.startswith('/pauloabelha/umc/'):
        file = re.sub(r'^/pauloabelha/umc/(?:blob|tree)/(?:main|[a-f0-9]{40})/', '', unquote(target.path))
        check(not file.startswith('/'), f'unrecognised GitHub target {url}')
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


def compact(s):
    return ' '.join(s.split())


def check_language(s):
    match = re.search(r'\bstudents?\b', s, re.I)
    check(not match, 'student label in the publication')


def destination(book, link):
    # MuPDF exposes ReportLab /Fit links as one-based named pages.
    kind = link['kind']
    check(kind in (pdf.LINK_GOTO, pdf.LINK_NAMED) and 'page' in link, f'unresolved link {link}')
    n = int(link['page']) + (kind == pdf.LINK_GOTO)
    check(1 <= n <= len(book), f'bad destination {n}')
    if 'to' in link:
        check(book[n - 1].rect.contains(link['to']), f'bad target on page {n}: {link["to"]}')
    return n


def outline(book):
    front, *toc = book.get_toc(simple=False)
    check(front[:3] == [1, 'Universal Marble Computer', 1] and destination(book, front[3]) == 1,
          'missing cover bookmark')
    check([row[1] for row in toc[-2:]] == ['Contents', 'Index'], 'missing back matter')
    contents, index = toc[-2][2], toc[-1][2]
    check(index == contents + 1, 'index must immediately follow contents')
    starts = {}
    for i, (level, raw, n, link) in enumerate(toc):
        title = compact(raw)
        check_language(title)
        check(level == 1 and destination(book, link) == n, f'wrong bookmark {title!r}')
        if i >= len(toc) - 2:
            check(book[n-1].get_textbox(pdf.Rect(40, 60, 555, 115)).strip() == title,
                  f'missing heading {title!r} on page {n}')
            continue
        tag, name = title.split(' ', 1)
        check(i < len(TAGS) and tag == TAGS[i] and n < contents and 'to' in link,
              f'bad chapter bookmark {title!r}')
        y = link['to'].y
        check(not starts or (n, y) > starts[next(reversed(starts))], 'out-of-order chapters')
        starts[title] = (n, y)
        heading = book[n-1].get_textbox(pdf.Rect(40, y + 12, 555, y + 82)).splitlines()
        label = ('CHAPTER ' if tag.isdigit() else 'APPENDIX ') + tag
        check(heading and heading[0] == label and compact(heading[-1]) == name,
              f'bookmark {title!r} does not match printed heading on page {n}')
    check(starts.get('1 The one-bit loop', (None,))[0] == 2, 'wrong opening chapter')
    return starts, contents, index


def check_index(page, refs, contents):
    # Each row has a clickable term followed by one or more clickable folios.
    rows = defaultdict(list)
    for box, label, dest in refs:
        rows[box.x0 > page.rect.width / 2, round(box.y0, 1)].append((box.x0, label, dest))
    terms = []
    for _, row in sorted(rows.items()):
        (_, term, first), *numbers = sorted(row)
        pages = [n for _, _, n in numbers]
        check(term and pages and pages == sorted(set(pages)) and first == pages[0],
              f'bad references for index entry {term!r}')
        for _, label, n in numbers:
            check(str(n) == label and n < contents, f'wrong index folio for {term!r}: {label} → {n}')
        if term in INDEX_DEFINITIONS:
            target = compact(page.parent[first - 1].get_textbox(pdf.Rect(40, 54, 556, 785)))
            # The lower-case conjunction “or” is not the name of a gate.
            flags = 0 if term.isupper() else re.IGNORECASE
            words = term.split(', ')
            check(all(re.search(rf'\b{re.escape(word)}\b', target, flags) for word in words),
                  f'first index reference for {term!r} misses the definition on page {first}')
        terms.append(term)
    body = page.get_textbox(pdf.Rect(40, 113, 556, 784))
    check(terms and Counter(body.split()) == Counter(word for _, t, _ in refs for word in t.split()),
          'unlinked index text')
    return terms


def check_lesson(label, slug, uri):
    query = parse_qs(urlsplit(uri).query)
    relay = query == RELAY
    check(relay or query == {'lesson': [slug]}, f'unexpected lesson options {uri}')
    name = slug.removeprefix('direct-').replace('-', ' ').upper()
    names = {'direct-fixed-counter': 'SIX SWITCHES', 'direct-bidirectional': 'FOUR SWITCHES',
             'direct-problem': 'UNDERFLOW', 'simple-loop': 'BARE LOOP', 'direct-loop': 'ONE-BIT LOOP'}
    title = 'TWO BARRELS' if relay else names.get(slug, name)
    check(label == f'Run {title} ↗', f'wrong lesson label {label!r} for {uri}')
    return relay


def check_exercises(questions, answers):
    check(questions and questions.keys() == answers.keys(),
          f'unpaired exercises {questions.keys() ^ answers.keys()}')
    for num, (q, question) in questions.items():
        a, answer = answers[num]
        for link, n, target in [(question, a, answer), (answer, q, question)]:
            # flow.py places each bookmark 13 pt above its block. Several
            # exercises can share a page, so a page number alone is ambiguous.
            check(link['kind'] == pdf.LINK_GOTO and link['page'] + 1 == n and 'to' in link
                  and abs(link['to'].y + 13 - target['from'].y0) < .2,
                  f'exercise {num} points to the wrong block on page {n}')


def inspect_book(book, shelf, dist=False):
    check_language(' '.join(v or '' for v in book.metadata.values()))
    check_language(book.get_xml_metadata())
    starts, contents, index = outline(book)
    toc = [(f'{title} {n}', n) for title, (n, _) in starts.items()] + [(f'Index {index}', index)]
    titles = {}
    for heading, start in starts.items():
        tag, title = heading.split(' ', 1)
        titles[title] = titles[('Chapter ' if tag.isdigit() else 'Appendix ') + tag] = start
    terms, uris, lessons, relay = [], set(), defaultdict(list), []
    questions, answers = {}, {}
    count = 0

    def section(n, y):
        return next(t for t in reversed(starts) if starts[t] <= (n, y))

    for n, page in enumerate(book, 1):
        try:
            body = page.get_textpage(flags=pdf.TEXTFLAGS_DICT & ~pdf.TEXT_PRESERVE_IMAGES)
            check_type(page, body)
            text = body.extractText()
            check_language(text)
            if n == 1:
                for phrase in ['Universal Marble Computer', 'PAULO ABELHA', 'FIXED WIRING EDITION',
                               'From one bit to a universal machine']:
                    check(phrase in compact(text), f'missing cover text {phrase!r}')
                check(page.get_images() and 'CHAPTER 1' not in text, 'missing illustrated cover')
                actions = []
                for link in page.get_links():
                    count += 1
                    box = link['from']
                    check(page.rect.contains(box) and not box.is_empty, 'bad cover link bounds')
                    if link['kind'] == pdf.LINK_URI:
                        target = link['uri']
                        check_url(target, shelf, dist)
                        uris.add(target)
                    else:
                        target = destination(book, link)
                    actions.append((compact(body.extractTextbox(box)), target))
                check(actions == [('Chapter 1 →', starts['1 The one-bit loop'][0]),
                                  ('Contents', contents), ('Open the simulator ↗', f'https://{HOST}/')],
                      f'incorrect cover links {actions}')
                continue
            if n == starts['1 The one-bit loop'][0]:
                lead = page.search_for('The marble run circuit above')
                plates = page.get_image_info()
                check(lead and plates and max(image['bbox'][3] for image in plates) < lead[0].y0,
                      'the circuit must appear above the opening explanation')
                check('writes the string 01010101…' in compact(text),
                      'missing output of the one-bit loop')
                column = page.search_for('Port : marble')
                check(len(column) == 1, 'missing compact outlet column')
                turns = [(box.y0, digit) for name,digit in [('right: M',0),('left: M',1)]
                         for box in page.search_for(name) if box.y0>column[0].y1]
                check([digit for _,digit in sorted(turns)] == [0,1,0,1], 'incorrect opening output')
            check(body.extractTextbox(pdf.Rect(525, 797, 560, 824)).strip() == f'{n:02}', 'wrong folio')
            footer = section(n, 775).replace(' ', ' / ', 1) if n < contents else (
                'Contents' if n == contents else 'Index')
            links = page.get_links()
            edge = min((l['from'].x0 for l in links if l['from'].y0 >= 790), default=525)
            check(compact(body.extractTextbox(pdf.Rect(40, 797, edge, 824))) == footer, 'wrong section footer')
            nav, refs, exercises = [], [], []
            for link in links:
                count += 1
                box = link['from']
                check(page.rect.contains(box) and not box.is_empty, f'invalid link bounds {box}')
                label = compact(body.extractTextbox(box))
                if link['kind'] == pdf.LINK_URI:
                    uri = link['uri']
                    uris.add(uri)
                    slug = check_url(uri, shelf, dist)
                    # Illustrations can open extra views. Only the Run links
                    # in the footer are reciprocal links in chapters.json.
                    if box.y0 >= 790:
                        check(slug, 'footer must link to a lesson')
                        if check_lesson(label, slug, uri):
                            relay.append(n)
                        else:
                            lessons[slug].append(n)
                    continue
                dest = destination(book, link)
                if box.y0 < 50:
                    nav.append((label, dest))
                elif n >= contents:
                    refs.append((box, label, dest))
                elif match := re.fullmatch(rf'Exercise ({NUMBER}) Grade [123] →', label):
                    num = match[1]
                    check(num not in questions and num.split('.')[0] == section(n, box.y0).split()[0],
                          f'bad exercise number {num}')
                    questions[num] = n, link
                    exercises.append(num)
                elif re.fullmatch(NUMBER, label) and section(n, box.y0).endswith(' Answers'):
                    check(label not in answers, f'duplicate answer {label}')
                    answers[label] = n, link
                elif label in titles:
                    target, y = titles[label]
                    check(dest == target and 'to' in link and abs(link['to'].y - y) < .2,
                          f'wrong chapter reference {label!r}')
            check(nav == [('CONTENTS', contents), ('INDEX', index)], 'wrong navigation links')
            check(re.findall(rf'(?m)^Exercise ({NUMBER})$', text) == exercises, 'unlinked exercise')
            if n == contents:
                rows = [(label, dest) for _, label, dest in refs]
                check(rows == toc, f'contents differs from bookmarks: {rows}')
            if n >= index:
                terms.extend(check_index(page, refs, contents))
        except ValueError as error:
            raise ValueError(f'page {n}: {error}') from error
    check(terms == sorted(terms, key=str.casefold) and len(set(terms)) == len(terms),
          'duplicate or out-of-order index terms')
    check(INDEX_DEFINITIONS.issubset(terms), f'missing index terms: {INDEX_DEFINITIONS.difference(terms)}')
    check_exercises(questions, answers)
    print(f'Checked {len(book)} pages, {len(book.get_toc())} bookmarks, {count} links, '
          f'{len(terms)} index entries and {len(questions)} exercises.')
    return starts, lessons, relay, uris


def web_sources():
    sources = json.loads(subprocess.check_output([
        'node', '--input-type=module', '-e',
        "import {library} from './vite.config.js';"
        "import {catalog} from './research/vtech/lab/booklet/booklet.mjs';"
        "console.log(JSON.stringify({library, ids:[...catalog.keys()]}))",
    ], cwd=REPO))
    return {'book/' + key: path for key, path in sources['library'].items()}, set(sources['ids'])


def verify(dist=False, previous=None):
    shelf, ids = web_sources()
    path = 'book/' + BOOK.name
    check(REPO / shelf[path] == BOOK, 'wrong published PDF source')
    if dist:
        check((REPO / 'dist' / path).read_bytes() == BOOK.read_bytes(), 'stale PDF in dist')
    check(len(ids) == 29 and ids == CHAPTERS.keys(), 'chapter map differs from the lesson catalog')
    with pdf.open(BOOK) as book:
        starts, lessons, relay, uris = inspect_book(book, shelf, dist)
    check(len(starts) == len(TAGS), 'expected 12 chapters and 5 appendices')
    check(len(relay) == 1, 'expected one dedicated two-barrel lesson link')
    # The companion opens the final direct-shared page for the relay variant.
    lessons['direct-shared'].extend(relay)
    for slug, pages in CHAPTERS.items():
        check(pages and len(pages) == len(set(pages)) and pages == lessons[slug],
              f'{slug}: chapters.json lists {pages}, footer links give {lessons[slug]}')
    print(f'Checked {len(ids)} lessons and {len(uris)} distinct URLs.')
    if previous:
        with pdf.open(previous) as old:
            before = {link['uri'] for page in old for link in page.get_links()
                      if link['kind'] == pdf.LINK_URI}
        check(not before - uris, f'missing URLs from {previous}: {sorted(before - uris)}')
        print(f'Preserved all {len(before)} distinct URLs in {previous}.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dist', action='store_true', help='also check built files under dist/')
    parser.add_argument('--previous', type=Path, metavar='PATH', help='require all URLs from an earlier PDF')
    args = parser.parse_args()
    verify(args.dist, args.previous)
