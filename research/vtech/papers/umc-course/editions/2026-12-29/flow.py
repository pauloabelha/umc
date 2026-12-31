"""Paragraph and figure pagination for Fixed Wiring. No authored page numbers."""
from dataclasses import dataclass
from collections import defaultdict, OrderedDict
from functools import lru_cache
from io import BytesIO
from html import escape
import re
import layout as L
from layout import *
from opening import cover

TOP, BASE = 65, 773
DEPTH = BASE-TOP
MEASURE = 455
OFFSET = (A-MEASURE)/2


@dataclass
class Block:
    h: float
    draw: object
    gap: float
    kind: str
    chapter: str
    anchors: list
    terms: list
    lessons: list


class Book:
    def __init__(self):
        self.blocks = []
        self.sections = OrderedDict()
        self.key = None
        self.anchors, self.terms = [], []
        self.questions, self.links = [], OrderedDict()
        self.ids = set()
        self.tag = ''

    def anchor(self, key):
        if key in self.ids: raise ValueError('duplicate reference '+key)
        self.anchors.append(key)
        self.ids.add(key)

    def ix(self, *terms):
        self.terms.extend(terms)

    @staticmethod
    def ref(key, label):
        return f'<link href="#{key}" color="{teal}"><b>{label}</b></link>'

    def add(self, block, gap, kind):
        h,draw = block
        if h>DEPTH: raise ValueError((self.key,kind,h))
        self.blocks.append(Block(h,draw,gap,kind,self.key,self.anchors,self.terms,[]))
        self.anchors, self.terms = [], []

    def block(self, block):
        self.add(block,15,'figure')

    def p(self, s):
        self.prose(s)

    def prose(self, s, kind='para', gap=9.5):
        h,draw = para(s,MEASURE,12.35,18.35)
        self.add((h,lambda x,y: draw(x+OFFSET,y)),gap,kind)

    def chapter(self,key,title):
        self.key=key
        n=len(self.sections)+1
        self.tag= str(n) if n<=12 else chr(65+n-13)
        label = ('Chapter '+str(n)) if n<=12 else 'Appendix '+self.tag
        self.sections[key]=(self.tag,title)
        self.anchor(key)
        def paint(x,y):
            u=x+OFFSET
            if n>1: rule(u,y,u+MEASURE,y,line,.8)
            t=label.upper()
            text(u,y+19,t,10.2,'Bold',rust)
            text(u-1,y+55,title,29,'Bold',ink,limit=MEASURE)
        self.add((61,paint),34,'chapter')

    def h(self, title):
        self.add((21,lambda x,y: text(x+OFFSET,y+17,title,16.2,'Bold',pine,limit=MEASURE)),21,'heading')

    def note(self,title,s):
        h,draw=para(s,MEASURE-17,11.45,16.35,'Text',ink)
        def paint(x,y):
            u=x+OFFSET
            rule(u,y+2,u,y+h+19,teal,1.85)
            text(u+15,y+10,title.upper(),9.25,'Bold',pine,limit=MEASURE-17)
            draw(u+15,y+17)
        self.add((h+20,paint),14,'note')

    def exercise(self,level,q,a):
        assert level in [1,2,3]
        num = self.tag+'.'+str(1+sum(t==self.tag for t,*_ in self.questions))
        self.anchor('q'+num)
        self.questions.append((self.tag,num,q,a))
        h,draw=para(q,MEASURE-105,11.4,16,'Text')
        def paint(x,y):
            u=x+OFFSET
            rule(u,y,u+MEASURE,y,line,.7)
            text(u,y+17,'Exercise '+num,10.3,'Bold',pine)
            text(u,y+32,'Grade '+str(level)+'   →',9.6,'Text',rust)
            L.c.linkRect('', 'a'+num,(u,H-y-39,u+98,H-y),relative=0,thickness=0)
            draw(u+105,y+7)
        self.add((max(37,h+8),paint),10,'exercise')

    def lesson(self,key):
        if key not in self.blocks[-1].lessons: self.blocks[-1].lessons.append(key)

    def sources(self,links):
        for label,url in links:
            if url not in self.links: self.links[url]=(self.key,label)

    def answers(self):
        self.chapter('answers','Answers')
        for tag,num,q,a in self.questions:
            self.anchor('a'+num)
            self.prose(self.ref('q'+num,num)+'   '+a,'answer',14)

    def bibliography(self):
        for key,(num,title) in self.sections.items():
            entries=[(label,url) for url,(ch,label) in self.links.items() if ch==key]
            if not entries: continue
            parts=[]
            for label,url in entries:
                parts.append(f'<link href="{escape(url,quote=True)}" color="{teal}">{escape(label)}</link>')
            h,draw=para(self.ref(key,title)+'     '+'  ·  '.join(parts),MEASURE,11.4,16.5,'Text')
            self.add((h,lambda x,y,draw=draw:draw(x+OFFSET,y)),11,'resource')

    def paginate(self):
        # Choose breaks jointly, keeping headings with their first argument and
        # charts together. An optional section can move without tearing a paragraph.
        bs=self.blocks
        opening_end=next((i for i,block in enumerate(bs) if block.kind=='opening-table'),-1)
        @lru_cache(None)
        def fit(i):
            if i==len(bs): return 0,[]
            best=(float('inf'),[])
            h=0
            for j in range(i,len(bs)):
                b=bs[j]
                if j>i and b.chapter!=bs[j-1].chapter and (h>420 or b.chapter in ('parts','traces','wires','answers','sources')): break
                h+=b.h+(b.gap if j>i else 0)
                if h>DEPTH: break
                if i==0 and j<opening_end:continue
                if b.kind in ('heading','chapter'): continue
                if j>i and bs[j-1].kind=='chapter' and j+1<len(bs) and bs[j+1].chapter==b.chapter: continue
                if j+1<len(bs) and bs[j+1].kind=='exercise' and j+2<len(bs) and bs[j+2].chapter!=b.chapter: continue
                penalty=(DEPTH-h)**2
                if j+1==len(bs) or bs[j+1].chapter!=b.chapter: penalty*=.34
                if j+1<len(bs) and bs[j+1].kind=='figure' and b.kind=='para': penalty+=1300
                if j+1<len(bs) and bs[j+1].kind=='heading': penalty-=400
                cost,tail=fit(j+1)
                score=penalty+cost+17500
                if score<best[0]: best=score,[(i,j+1,h)]+tail
            return best
        cost,pages=fit(0)
        if not pages: raise ValueError('Unplaceable section')
        return pages

    def render(self):
        pages=self.paginate()
        buf=BytesIO()
        c=start(buf)
        first=2   # The cover occupies physical page 1.
        contents=len(pages)+first
        index=contents+1
        cover(c,first,contents)
        pageof={}
        terms=defaultdict(set)
        lessons=defaultdict(list)
        relay_page=None
        for num,(i,j,_) in enumerate(pages,first):
            for b in self.blocks[i:j]:
                for key in b.anchors: pageof[key]=num
                for term in b.terms: terms[term].add(num)
        def furniture(n,section):
            c.bookmarkPage(f'p{n}')
            logo(M+6,33)
            text(M+26,36,'UNIVERSAL MARBLE COMPUTER',9.55,'Bold',pine)
            for offset,title,dest in [(82,'CONTENTS',contents),(0,'INDEX',index)]:
                u=W-M-offset
                text(u,36,title,9.1,'Bold',pine,'right')
                link(u-width(title,'Bold',9.1)-5,19,width(title,'Bold',9.1)+10,27,dest)
            rule(M,48,W-M,48)
            rule(M,789,W-M,789)
            text(M,810,section,10,'Bold',pine,limit=207)
            text(W-M,810,f'{n:02}',11,'Code',ink,'right')

        for num,(i,j,h) in enumerate(pages,first):
            items=self.blocks[i:j]
            k=items[-1].chapter
            tag,title=self.sections[k]
            furniture(num,tag+'    /    '+title)
            y=TOP
            extra=min(4.4,(DEPTH-h)/max(1,len(items)-1))
            run=[]
            for pos,b in enumerate(items):
                if pos: y+=b.gap+extra
                for key in b.anchors:
                    c.bookmarkHorizontalAbsolute(key,H-y+13)
                    if key in self.sections:
                        code,name=self.sections[key]
                        c.addOutlineEntry(code+'   '+name,key)
                b.draw(M,y)
                for key in b.lessons:
                    if key not in run: run.append(key)
                y+=b.h
            assert y<=BASE+.1
            u=W-M-38
            for key in reversed(run):
                slug=key.split('&')[0]
                if "returns=relay" in key: relay_page=num
                name=slug.removeprefix('direct-').replace('-',' ').upper()
                name={'FIXED COUNTER':'SIX SWITCHES','BIDIRECTIONAL':'FOUR SWITCHES','PROBLEM':'UNDERFLOW',
                      'SIMPLE LOOP':'BARE LOOP'}.get(name,name)
                if key=='direct-loop': name='ONE-BIT LOOP'
                if '&' in key: name='TWO BARRELS'
                name='Run '+name
                size=9.6 if len(run)<3 else 8.65
                w=width(name,'Bold',size)+14
                u-=w
                text(u,810,name,size,'Bold',teal)
                text(u+w-11,810,'↗',10,'Code',rust)
                link(u-2,794,w+3,26,RUN+key)
                u-=12
                if num not in lessons[slug]: lessons[slug].append(num)
            if u<M+width(tag+'    /    '+title,'Bold',10):raise ValueError(('footer',num,run))
            c.showPage()

        furniture(contents,'Contents')
        c.addOutlineEntry('Contents',f'p{contents}')
        text(M,98,'Contents',30,'Bold')
        y=121
        for key,(tag,title) in list(self.sections.items())+[('index',('','Index'))]:
            if key=='parts': y+=11
            n=pageof.get(key,index)
            rule(M,y,W-M,y)
            text(M+5,y+19,tag,11.4,'Code',rust)
            text(M+44,y+19,title,12.4,'Bold',pine)
            text(W-M-5,y+19,str(n),11.5,'Code',ink,'right')
            link(M,y,A,27,n)
            y+=28
        para('The green rules mark definitions, proofs, costs and other details you can skip on a first reading. Grade 1 asks you to follow a run, grade 2 to explain it and grade 3 to construct or challenge an argument. Select an exercise number for its answer, and the answer number to return.',A,11.5,16.5,'Text',gray)[1](M,y+22)
        text(M,753,'Open the virtual booklet   ↗',11,'Bold',teal)
        link(M,734,168,31,ROOT)
        c.showPage()
        order=sorted(terms,key=str.casefold)
        per=math.ceil(len(order)/(2*math.ceil(len(order)/68)))
        leading=min(19.65,628/max(1,per-1))
        for a in range(0,len(order),2*per):
            n=index+a//(2*per)
            furniture(n,'Index')
            if n==index:c.addOutlineEntry('Index',f'p{n}')
            text(M,97,'Index' if a==0 else 'Index continued',27,'Bold')
            items=order[a:a+2*per]
            rows=(len(items)+1)//2
            for i,term in enumerate(items):
                x=M+(i//rows)*(A+24)/2
                y=132+(i%rows)*leading
                rule(x,y+5,x+(A-24)/2,y+5,line,.5)
                u=x+(A-24)/2-2
                for p in reversed(sorted(terms[term])):
                    text(u,y,p,10.4,'Code',rust,'right')
                    link(u-16,y-12,18,17,p)
                    u-=21
                text(x,y,term,11,'Text',ink,limit=u-x)
                link(x,y-12,u-x,17,min(terms[term]))
            c.showPage()
        c.save()
        if relay_page:
            shared=lessons["direct-shared"]
            shared.append(shared.pop(shared.index(relay_page)))
        mapping=json.dumps(dict(sorted(lessons.items())),indent=2)+'\n'
        PDF.write_bytes(buf.getvalue())
        (LAB/'chapters.json').write_text(mapping)
        print('Pages',n,'exercises',len(self.questions),'index',len(terms),'lessons',len(lessons))
        print('Starts', {key:pageof[key] for key in self.sections})
        print('Open space',[(j,round(DEPTH-h)) for j,(_,_,h) in enumerate(pages,first) if DEPTH-h>138])
