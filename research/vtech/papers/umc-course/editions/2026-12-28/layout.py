"""Page furniture and original vector diagrams. Coordinates start at the top left."""
import json, math, os
from pathlib import Path
from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics as fm
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen.canvas import Canvas
from reportlab.platypus import Paragraph

HERE = Path(__file__).resolve().parent
COURSE = HERE.parents[1]
LAB = COURSE.parents[1] / 'lab' / 'booklet'
CHAPTERS = json.loads((LAB/'chapters.json').read_text())
ROOT = 'https://umc-rust.vercel.app/'
RUN = ROOT+'research/vtech/lab/booklet/index.html?lesson='
GIT = 'https://github.com/pauloabelha/umc/blob/main/'
SOURCE = GIT+'research/vtech/lab/booklet/'
PDF = COURSE/'Universal-Marble-Computer-Fixed-Wiring.pdf'
W,H=A4
M=44
A=W-2*M
ink='#173731'
pine='#245949'
teal='#087562'
rust='#B44021'
orange='#F05A2A'
blue='#14678C'
gray='#51675F'
line='#CFDAD4'
sand='#F5F4EE'
mist='#EAF3EF'
white='#FFFFFF'
ice='#EAF4F9'
peach='#FCEDE5'
inter=Path(os.getenv('INTER_DIR','/usr/share/fonts/truetype/artifacts/inter'))
deja=Path(os.getenv('DEJAVU_DIR','/usr/share/fonts/truetype/dejavu'))
for name,path in [('Text',inter/'Inter_400Regular.ttf'),('Bold',inter/'Inter_700Bold.ttf'),
                  ('Mono',deja/'DejaVuSansMono.ttf'),('Code',deja/'DejaVuSansMono-Bold.ttf'),
                  ('Body',deja/'DejaVuSerif.ttf'),('Heavy',deja/'DejaVuSerif-Bold.ttf')]:
    fm.registerFont(TTFont(name,str(path)))
fm.registerFontFamily('Body',normal='Body',bold='Heavy')
fm.registerFontFamily('Text',normal='Text',bold='Bold')

def start(output):
    global c
    c=Canvas(output,pagesize=A4,pageCompression=1,invariant=1,lang='en')
    c.setTitle('Universal Marble Computer | The Fixed Wiring Edition')
    c.setAuthor('Paulo Abelha · UMC Project')
    c.setSubject('A student course in computation with marbles, from the rocker to a universal machine')
    return c

def width(s,font,size):
    return fm.stringWidth(str(s),font,size)

def text(x,y,s,size=11,font='Text',color=ink,align='left',limit=None):
    s=str(s)
    if limit and width(s,font,size)>limit:
        size=limit*size/width(s,font,size)
        if size<8: raise ValueError((s,size))
    c.setFillColor(HexColor(color))
    c.setFont(font,size)
    {'left':c.drawString,'right':c.drawRightString,'mid':c.drawCentredString}[align](x,H-y,s)

def rect(x,y,w,h,color=sand,r=0):
    c.setFillColor(HexColor(color))
    c.roundRect(x,H-y-h,w,h,r,fill=1,stroke=0)

def rule(x,y,u,v,color=line,w=1):
    c.setLineWidth(w)
    c.setLineCap(1)
    c.setStrokeColor(HexColor(color))
    c.line(x,H-y,u,H-v)

def dot(x,y,r,color=orange):
    c.setFillColor(HexColor(color))
    c.circle(x,H-y,r,fill=1,stroke=0)

def arrow(x,y,u,v,color=teal,w=1.6):
    a=math.atan2(v-y,u-x)
    rule(x,y,u,v,color,w)
    for d in [-.53,.53]:
        rule(u,v,u-6*math.cos(a+d),v-6*math.sin(a+d),color,w)

def link(x,y,w,h,to):
    b=(x,H-y-h,x+w,H-y)
    if isinstance(to,int):
        c.linkRect('',f'p{to}',b,relative=0,thickness=0)
    else:
        c.linkURL(to,b,relative=0,thickness=0)

def mark(n,title):
    c.bookmarkPage(f'p{n}')
    c.addOutlineEntry(f'{n:02}   {title}',f'p{n}',0)
    c.setLineCap(1)

def logo(x,y):
    dot(x,y,6,orange)
    dot(x+7,y+2,4.6,white)
    dot(x+7,y+2,3.3,pine)

def para(s,w=A,size=12.2,leading=18,font='Body',color=ink):
    obj=Paragraph(s,ParagraphStyle('copy',fontName=font,fontSize=size,leading=leading,
                                  textColor=HexColor(color),splitLongWords=False))
    _,h=obj.wrap(w,1000)
    return h,lambda x,y:obj.drawOn(c,x,H-y-h)

def section(title,s):
    h,draw=para(s)
    def paint(x,y):
        text(x,y+13,title,14.5,'Bold',pine)
        draw(x,y+21)
    return h+21,paint

def table(labels,rows,weights=None,rh=26,fs=11,highlight=(),mono=()):
    widths=weights or [1]*len(labels)
    widths=[v*A/sum(widths) for v in widths]
    def paint(x,y):
        rule(x,y,x+A,y,ink,1.2)
        for i,row in enumerate([labels]+list(rows)):
            assert len(row)==len(widths),row
            if i-1 in highlight: rect(x,y,A,rh,mist)
            u=x
            for j,(v,w) in enumerate(zip(row,widths)):
                font='Bold' if not i else ('Code' if j in mono else 'Text')
                text(u+7,y+rh*.5+fs*.34,v,fs-.6 if not i else fs,font,
                     pine if not i else ink,limit=w-14)
                u+=w
            y+=rh
            rule(x,y,x+A,y,ink if not i else line,.72)
    return rh*(len(rows)+1),paint

def seq(values,labels=(),height=80,accent=-1):
    """Each label describes the transition INTO the value below it."""
    def paint(x,y):
        n=len(values)
        dx=A/n
        rect(x,y,A,height,sand)
        for i,val in enumerate(values):
            u=x+(i+.5)*dx
            if labels:text(u,y+height*.32,labels[i],10,'Bold',gray,'mid',dx-5)
            v=y+height*(.70 if labels else .60)
            text(u,v,val,19 if n<6 else 15,'Code',rust if i==accent%n else ink,'mid',dx-26)
            if i:
                a=u-dx/2
                arrow(a-7,v-6,a+7,v-6,rust,1.35)
    return height,paint

def photo(name,x,y,w,h):
    img=ImageReader(str(HERE/'views'/(name+'.jpg')))
    iw,ih=img.getSize()
    ratio=min(w/iw,h/ih)
    w0,h0=iw*ratio,ih*ratio
    c.drawImage(img,x+(w-w0)/2,H-y-(h+h0)/2,w0,h0)

def figure(name,caption,h=193):
    desc,draw=para(caption,A,10.1,14,'Text',gray)
    def paint(x,y):
        rect(x,y,A,h,sand)
        photo(name,x+7,y+6,A-14,h-12)
        draw(x,y+h+7)
    return h+7+desc,paint

def plate(name,items,h=202,frac=.54):
    def paint(x,y):
        w=A*frac
        rect(x,y,A,h,sand)
        photo(name,x+7,y+8,w-14,h-16)
        u=x+w+14
        dy=(h-14)/len(items)
        for i,(label,desc) in enumerate(items):
            hh,draw=para(desc,A-w-26,11,14.7,'Text')
            if hh+18>dy+2:raise ValueError((name,desc,hh+18,dy))
            v=y+7+(dy-hh-18)/2+dy*i
            text(u,v+11,label,10.5,'Bold',pine)
            draw(u,v+18)
    return h,paint

def duo(items,h=180):
    def paint(x,y):
        w=(A-10)/2
        for i,(name,label,url) in enumerate(items):
            u=x+(w+10)*i
            rect(u,y,w,h,sand)
            photo(name,u+6,y+7,w-12,h-44)
            text(u+11,y+h-12,label,11.2,'Bold',pine)
            text(u+w-11,y+h-12,'↗',12,'Code',rust,'right')
            link(u,y,w,h,url)
    return h,paint

def readout(items,dy=52):
    def paint(x,y):
        for i,(name,desc) in enumerate(items):
            v=y+i*dy
            rule(x,v,x+A,v)
            color=rust if i==0 else pine
            text(x,v+18,name,11.5,'Bold',color,limit=123)
            h,draw=para(desc,A-136,11.6,16,'Text')
            if h>dy-4:raise ValueError((name,h,dy))
            draw(x+136,v+5)
    return len(items)*dy,paint

def page(n,topic,title,deck,*blocks,task=None,lab=None,more=None):
    assert n==c.getPageNumber(),(n,c.getPageNumber())
    mark(n,title)
    logo(M+6,33)
    text(M+26,36,'UNIVERSAL MARBLE COMPUTER',9.2,'Bold',pine)
    text(W-M,36,'CONTENTS    /    03',9.2,'Bold',pine,'right')
    link(W-M-116,15,116,32,3)
    rule(M,50,W-M,50)
    text(M,76,topic.upper(),10,'Bold',rust)
    text(M,116,title,30.5,'Bold',ink,limit=A)
    hd,lead=para(deck,A,13.65,19.9)
    lead(M,133)
    top=133+hd
    bottom=768
    if task:
        name,question,*dest=task
        hh,draw=para(question,A-32,11.9,16.5,'Text')
        h=hh+46
        bottom-=h
        rect(M,bottom,A,h,mist)
        rect(M,bottom,3,h,teal)
        text(M+15,bottom+19,name.upper(),9.7,'Bold',pine)
        if dest:
            text(W-M-15,bottom+19,f'PAGE  {dest[0]:02}  →',9.5,'Bold',teal,'right')
            link(M,bottom,A,h,dest[0])
        draw(M+15,bottom+27)
    room=bottom-top-sum(b[0] for b in blocks)
    count=len(blocks)+(1 if task else 0)
    gap=min(35,room/count)
    if gap<9:raise ValueError(('overflow',n,round(room,1),gap))
    if gap>32 and room-count*gap>50:print('Space',n,int(room-count*gap))
    for h,draw in blocks:
        top+=gap
        draw(M,top)
        top+=h
    assert top<=bottom+.1
    rule(M,789,W-M,789)
    if lab is None:
        lab=next((k for k,v in CHAPTERS.items() if n in v),None)
    options=[]
    if lab:options.append(('Open lesson',RUN+lab))
    if more:options.extend(more)
    if not options:options.append(('Virtual booklet',ROOT))
    u=M
    for label,dest in options:
        text(u,811,label,10.2,'Bold',pine)
        z=width(label,'Bold',10.2)
        text(u+z+4,811,'↗' if not isinstance(dest,int) else '→',10,'Code',rust)
        link(u-2,793,z+18,30,dest)
        u+=z+34
    if u>W-M-36:raise ValueError(options)
    text(W-M,811,f'{n:02}',11,'Code',ink,'right')
    c.showPage()
