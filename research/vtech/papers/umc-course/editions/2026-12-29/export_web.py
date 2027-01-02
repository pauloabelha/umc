"""Export the canonical Book's prose, block positions and simulator anchors.
No alternate editorial copy. Figures are rendered from the actual PDF at runtime.
Run after building the PDF; refuse pagination or prose mismatches.
"""
from pathlib import Path
import hashlib, html, json, re, unicodedata
from html.parser import HTMLParser
from urllib.parse import urlsplit, parse_qs
import fitz
import build
import flow
import layout

ROOT = layout.COURSE.parents[3]
DEST = ROOT / 'book' / 'edition.json'

class Markup(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.parts = []
    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == 'link':
            url = attrs['href']
            if not (url.startswith('#') or url.startswith('https://')):
                raise ValueError(url)
            self.parts.append(f'<a href="{html.escape(url, quote=True)}">')
        elif tag == 'font':
            self.parts.append('<code>')
        elif tag in ('b','i','br','super','sub'):
            self.parts.append('<' + ('sup' if tag == 'super' else tag) + '>')
        else:
            raise ValueError('Unexpected book markup: ' + tag)
    def handle_endtag(self, tag):
        tag = {'link':'a','font':'code','super':'sup'}.get(tag,tag)
        if tag not in ('a','code','b','i','sup','sub','br'): raise ValueError(tag)
        self.parts.append(f'</{tag}>')
    def handle_data(self, data):
        self.parts.append(html.escape(data))

def markup(s):
    p=Markup()
    p.feed(s)
    return ''.join(p.parts)

def normalize(s):
    return re.sub(r'\s+', '', unicodedata.normalize('NFKC', s)).replace('\u00ad','')

class WebBook(flow.Book):
    def __init__(self):
        super().__init__()
        self.web = {}
    def record(self, **data):
        self.web[len(self.blocks)-1] = data
    def chapter(self,key,title):
        super().chapter(key,title)
        self.record(type='chapter',title=title,tag=self.tag)
    def prose(self,s,kind='para',gap=9.5):
        super().prose(s,kind,gap)
        self.record(type=kind,html=markup(s))
    def h(self,title):
        super().h(title)
        self.record(type='heading',title=title)
    def note(self,title,s):
        super().note(title,s)
        self.record(type='note',title=title,html=markup(s))
    def exercise(self,level,q,a):
        super().exercise(level,q,a)
        self.record(type='exercise',grade=level,num=self.questions[-1][1],html=markup(q))
    def render(self):
        pdf = fitz.open(layout.PDF)
        pages=self.paginate()
        toc=pdf.get_toc()
        expected={row[1]:row[2] for row in toc}
        sections=[dict(id='cover',tag='',title='Cover',page=1,blocks=[])]
        blocks_by_key={}
        for key,(tag,title) in self.sections.items():
            item=dict(id=key,tag=tag,title=title,page=expected[f'{tag}   {title}'],blocks=[])
            sections.append(item)
            blocks_by_key[key]=item['blocks']
        anchors={'cover':'cover'}
        lessons={}
        checked=0
        mismatches=[]
        def links(page,rect):
            result=[]
            for link in page.get_links():
                r=link['from']
                if not rect.contains(r & rect) or not (r & rect).get_area(): continue
                if (r & rect).get_area()<.90*r.get_area(): continue
                href=link.get('uri')
                target=link.get('page')
                if href is None and isinstance(target,int) and target>=0: href=f'#page-{target+1}'
                elif href is None and isinstance(target,str) and target.isdigit(): href=f'#page-{target}'
                if href is None: continue
                if not href.startswith(('https://','#')): continue
                result.append(dict(rect=[r.x0-rect.x0,r.y0-rect.y0,r.width,r.height],href=href))
            return result
        def figure(page,rect):
            return dict(type='figure',rect=list(rect),text=page.get_text('text',clip=rect).strip(),links=links(page,rect))
        full=pdf[0].rect
        sections[0]['blocks'].append(dict(figure(pdf[0],full),page=1,anchors=[]))
        assert len(pages)+2==expected['Contents']
        for num,(i,j,h) in enumerate(pages,2):
            page=pdf[num-1]
            y=flow.TOP
            extra=min(4.4,(flow.DEPTH-h)/max(1,j-i-1))
            for pos,idx in enumerate(range(i,j)):
                b=self.blocks[idx]
                if pos:y+=b.gap+extra
                rect=fitz.Rect(layout.M-1,y-1,layout.W-layout.M+1,y+b.h+1)
                meta=self.web.get(idx)
                if meta is None:
                    meta=figure(page,rect)
                else:
                    # Source text and released PDF must agree (whitespace and
                    # typographic line breaks are immaterial).
                    if 'html' in meta:
                        plain=html.unescape(re.sub(r'<[^>]+>','',meta['html']))
                        actual=page.get_text('text',clip=rect)
                        if normalize(plain) not in normalize(actual):
                            mismatches.append((num,idx,plain[:90],actual[:120]))
                        else: checked+=1
                meta=dict(meta,page=num,anchors=b.anchors,lessons=b.lessons)
                for k in b.anchors:anchors[k]=b.chapter
                for lesson in b.lessons:
                    lessons.setdefault(lesson.split('&')[0],set()).add(num)
                blocks_by_key[b.chapter].append(meta)
                y+=b.h
            assert y<=flow.BASE+.1
        for title in ('Contents','Index'):
            n=expected[title]
            end=expected['Index'] if title=='Contents' else len(pdf)+1
            sections.append(dict(id=title.lower(),tag='',title=title,page=n,
                blocks=[dict(figure(pdf[p-1],pdf[p-1].rect),page=p,anchors=[]) for p in range(n,end)]))
        assert set(p for s in sections for b in s['blocks'] for p in [b['page']])==set(range(1,len(pdf)+1))
        # The generated companion map is checked against the actual PDF.
        actual_lessons={}
        for i,page in enumerate(pdf,1):
            for l in page.get_links():
                u=l.get('uri','')
                if '/lab/booklet/index.html?' not in u:continue
                q=parse_qs(urlsplit(u).query)
                if q.get('lesson'):actual_lessons.setdefault(q['lesson'][0],set()).add(i)
        assert set(lessons)==set(actual_lessons) and all(v<=actual_lessons[k] for k,v in lessons.items()), (lessons,actual_lessons)
        if mismatches:
            print('Prose mismatches',len(mismatches),mismatches[:12])
            raise ValueError('Released PDF differs from source; do not publish.')
        result=dict(pdf=layout.PDF.name,sha256=hashlib.sha256(layout.PDF.read_bytes()).hexdigest(),
                    pages=len(pdf),sections=sections,anchors=anchors,lessons={k:sorted(v) for k,v in lessons.items()})
        DEST.write_text(json.dumps(result,ensure_ascii=False,separators=(',',':'))+'\n')
        print(f'{len(pdf)} pages, {len(self.blocks)} blocks, {checked} exact prose blocks; {len(lessons)} simulator lessons.')

if __name__=='__main__':
    build.Book=WebBook
    build.build()
