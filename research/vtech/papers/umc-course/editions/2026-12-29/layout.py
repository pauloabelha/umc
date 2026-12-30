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
fm.registerFont(TTFont('Slant',str(deja/'DejaVuSerif-Italic.ttf')))
fm.registerFontFamily('Body',normal='Body',bold='Heavy',italic='Slant',boldItalic='Heavy')
fm.registerFontFamily('Text',normal='Text',bold='Bold')

def start(output):
    global c
    c=Canvas(output,pagesize=A4,pageCompression=1,invariant=1,lang='en')
    c.setTitle('Universal Marble Computer | The Fixed Wiring Edition')
    c.setAuthor('Paulo Abelha · UMC Project')
    c.setSubject('From one alternating marble to a universal machine')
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

def logo(x,y):
    dot(x,y,6,orange)
    dot(x+7,y+2,4.6,white)
    dot(x+7,y+2,3.3,pine)

def para(s,w=A,size=12.2,leading=18,font='Body',color=ink):
    obj=Paragraph(s,ParagraphStyle('copy',fontName=font,fontSize=size,leading=leading,
                                  textColor=HexColor(color),splitLongWords=False))
    _,h=obj.wrap(w,1000)
    return h,lambda x,y:obj.drawOn(c,x,H-y-h)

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
    img=ImageReader(str(HERE.parent/'2026-12-28'/'views'/(name+'.jpg')))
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

def semantics(inlets, states, outlets, rows, *, repeat=False, rh=25, weights=None,
              highlight=(), number=False, digits=None):
    """One column per port or retained variable. Present changes in one cell."""
    groups = [('Inlets', inlets), ('State', states), ('Outlets', outlets)]
    labels = inlets + states + outlets
    gutters = 35 if number else 0
    margin = 54 if digits is not None else 0
    if digits is not None and len(digits) != len(rows):
        raise ValueError('One output digit required per visit')
    weights = weights or [1]*len(inlets) + [1.32]*len(states) + [1]*len(outlets)
    if len(weights) != len(labels) or any(len(row) != len(labels) for row in rows):
        raise ValueError('One semantic column required per port or state variable')
    ends = [gutters]
    for w in weights:
        ends.append(ends[-1] + w*(A-gutters-margin)/sum(weights))
    h = 47 + rh*len(rows) + (20 if repeat else 0)

    def paint(x, y):
        p = 0
        for (title, cols), colour in zip(groups, (pine, ink, pine)):
            u, v = x+ends[p], x+ends[p+len(cols)]
            rect(u, y, v-u, 24, colour)
            text((u+v)/2, y+16, title, 11.6, 'Bold', white, 'mid')
            rect(u, y+24, v-u, 23, sand if title == 'State' else mist)
            if p: rule(u, y+24, u, y+h, line, .85)
            p += len(cols)
        if number:
            text(x+gutters/2, y+40, 'Visit', 10, 'Bold', gray, 'mid')
        if digits is not None:
            u=x+A-margin
            rect(u,y,margin,24,rust)
            rect(u,y+24,margin,23,peach)
            text(u+margin/2,y+16,'Output',11,'Bold',white,'mid')
            text(u+margin/2,y+40,'Digit',10.8,'Bold',rust,'mid')
            if repeat:
                for d in (6,10,14): dot(u+margin/2,y+h-d,1,gray)
        for i, label in enumerate(labels):
            u, v = x+ends[i], x+ends[i+1]
            text((u+v)/2, y+40, label, 10.8, 'Bold', pine, 'mid', v-u-6)
            if repeat:
                for d in (6, 10, 14):
                    dot((u+v)/2, y+h-d, 1, gray)
        for j, row in enumerate(rows):
            top = y+47+j*rh
            if j in highlight: rect(x+gutters, top, A-gutters, rh, peach)
            if number: text(x+gutters/2, top+rh/2+3.7, j+1, 10.5, 'Code', gray, 'mid')
            if digits is not None:
                text(x+A-margin/2,top+rh/2+4,digits[j],11.7,'Code',rust,'mid')
            for i, value in enumerate(row):
                u, v = x+ends[i], x+ends[i+1]
                state = len(inlets) <= i < len(inlets)+len(states)
                if state and j not in highlight: rect(u, top, v-u, rh, '#F9F9F5')
                colour = gray if value == '∅' else ink if state else rust
                text((u+v)/2, top+rh/2+4, value, 11.7,
                     'Mono' if value == '∅' else 'Code', colour, 'mid', v-u-8)
            rule(x, top+rh, x+A, top+rh, line, .62)
        rule(x, y+h, x+A, y+h, pine, .9)
    return h, paint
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


def transition_grid(groups, rows, *, rh=22):
    """Four group bands; named inlets and state fields, plus actual outlets."""
    assert [title for title,_ in groups]==['Inlets','State before','State after','Outlets']
    blocks=[(g,title,subs) for g,(_,vs) in enumerate(groups) for title,subs in vs]
    labels=[sub for _,_,subs in blocks for sub in subs]
    if any(len(row)!=len(labels) for row in rows):
        raise ValueError(('transition row shape',labels,rows))
    widths=[]
    for i,label in enumerate(labels):
        values=[str(row[i]) for row in rows]
        widths.append(max(25,width(label,'Bold',10)+8,*(width(v,'Text',10)+8 for v in values)))
    at=0
    for _,label,subs in blocks:
        n=len(subs);extra=max(0,width(label,'Bold',10)+8-sum(widths[at:at+n]))/n
        for j in range(at,at+n):widths[j]+=extra
        at+=n
    at=0
    for title,items in groups:
        n=sum(len(subs) for _,subs in items)
        extra=max(0,width(title,'Bold',10.8)+8-sum(widths[at:at+n]))/n
        for j in range(at,at+n):widths[j]+=extra
        at+=n
    factor=A/sum(widths)
    widths=[w*factor for w in widths]
    ends=[0]
    for w in widths:ends.append(ends[-1]+w)
    third=any(labels)
    header=59 if third else 44
    height=header+rh*len(rows)
    def paint(x,y):
        i=0
        for g,(title,items) in enumerate(groups):
            n=sum(len(subs) for _,subs in items);u,v=x+ends[i],x+ends[i+n]
            rect(u,y,v-u,22,pine if g in (0,3) else ink)
            text((u+v)/2,y+15,title,10.5,'Bold',white,'mid',v-u-4)
            rect(u,y+22,v-u,header-22,mist if g in (0,3) else sand)
            if i:rule(u,y+22,u,y+height,line,1)
            i+=n
        i=0
        for _,title,subs in blocks:
            n=len(subs);u,v=x+ends[i],x+ends[i+n]
            text((u+v)/2,y+(35 if third else 37),title,10,'Bold',pine,'mid',v-u-4)
            for j,sub in enumerate(subs):
                a,b=x+ends[i+j],x+ends[i+j+1]
                if sub:text((a+b)/2,y+51,sub,9.6,'Code',gray,'mid',b-a-3)
            if i:rule(u,y+(40 if third else 22),u,y+height,line,.55)
            i+=n
        for j,row in enumerate(rows):
            top=y+header+j*rh
            for i,val in enumerate(row):
                u,v=x+ends[i],x+ends[i+1]
                text((u+v)/2,top+rh/2+3.6,val,10.5,'Code' if str(val).isdigit() else 'Text',ink,'mid',v-u-4)
            rule(x,top+rh,x+A,top+rh,line,.65)
        rule(x,y+height,x+A,y+height,pine,.9)
    return height,paint
