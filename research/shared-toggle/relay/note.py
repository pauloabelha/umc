"""Build the illustrated relay note with ReportLab and the UMC paper fonts."""
from math import atan2, cos, sin, pi
from pathlib import Path
from os import environ
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics as fm
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit

root = Path(environ.get("UMC_FONTS", "/usr/share/fonts/truetype/artifacts"))
for key, family, weight in [
    ('Text','Lora','400Regular'), ('Title','Lora','700Bold'),
    ('Sans','Lato','400Regular'),('Bold','Lato','700Bold'),('Code','DMMono','400Regular')
]:
    name = family+'_'+weight+'.ttf'
    path = next(root.rglob(name))
    fm.registerFont(TTFont(key,str(path)))

W,H = 516,708
L,R = 42,474
ink,green,red,gray,fog,rule = map(HexColor, ['#142B36','#006C5A','#B04925','#4B6067','#EDF5F1','#BBCBC8'])
pdf = canvas.Canvas('After-Left-Comes-Right.pdf',pagesize=(W,H),invariant=1)
pdf.setTitle('After Left Comes Right | A shared bit with a single inlet')
pdf.setAuthor('Universal Marble Computer project')
pdf.setLineCap(1)
repo='https://github.com/pauloabelha/umc/tree/main/research/shared-toggle/'

def label(x,y,t,f='Sans',s=10,c=ink,align='left',url=None):
    length = fm.stringWidth(t,f,s)
    x-=length*{'left':0,'center':.5,'right':1}[align]
    if x<20 or x+length>W-20:
        raise ValueError((t,x,length))
    pdf.setFillColor(c)
    pdf.setFont(f,s)
    pdf.drawString(x,H-y,t)
    if url:
        pdf.linkURL(url,(x,H-y-2,x+length,H-y+s),relative=0,thickness=0)

def para(y,t,w=R-L,x=L,s=11.4,l=16.4,f='Text',c=ink):
    lines=simpleSplit(t,f,s,w)
    for row in lines:
        label(x,y,row,f,s,c)
        y+=l
    return y

def seg(x,y,x2,y2,c=rule,th=.65):
    pdf.setLineWidth(th)
    pdf.setStrokeColor(c)
    pdf.line(x,H-y,x2,H-y2)

def dot(x,y,r,col):
    pdf.setFillColor(col)
    pdf.circle(x,H-y,r,fill=1,stroke=0)

def band(x,y,w,h):
    pdf.setFillColor(fog)
    pdf.roundRect(x,H-y-h,w,h,6,fill=1,stroke=0)

def head(i,topic,title):
    pdf.setLineCap(1)
    label(L,31,'UNIVERSAL MARBLE COMPUTER     /     20 DEC 2026','Bold',8.5,green)
    label(R,31,topic.upper(),'Bold',8.5,gray,'right')
    seg(L,42,R,42)
    label(L,83,title,'Title',25.6)
    seg(L,666,R,666)
    label(L,685,'AFTER LEFT COMES RIGHT     /     RESEARCH NOTE','Bold',8.5,gray)
    label(R,685,str(i)+'     /     3','Bold',9,green,'right')

def section(y,t):
    label(L,y,t,'Title',14.1)

def table(y,cols,rows,ht=22,font='Code',size=10):
    for row_index,row in enumerate(rows):
        for x,t in zip(cols,row):
            label(x,y,t,'Bold' if not row_index else font,9.1 if not row_index else size,
                  gray if not row_index else green if x==cols[0] else ink)
        seg(L,y+6,R,y+6,green if not row_index else rule,1 if not row_index else .45)
        y+=ht
    return y

def ref(y,t,path):
    label(L,y,t,'Bold',9,green,url=path if path.startswith('http') else repo+path)

def arrow(*points, col=ink,th=1.55,tip=6):
    for a,b in zip(points,points[1:]):
        seg(*a,*b,col,th)
    x,y=points[-1]
    u,v=points[-2]
    angle=atan2(y-v,x-u)
    for sign in [-1,1]:
        direction=angle+sign*pi/6
        seg(x,y,x-tip*cos(direction),y-tip*sin(direction),col,th)

def sort(x,y):
    corners=[(x-9,y),(x,y-9),(x+9,y),(x,y+9),(x-9,y)]
    for a,b in zip(corners,corners[1:]):
        seg(*a,*b,ink,1.5)

def barrel(x,y,name):
    for a,b in [(-18,-13),(18,13)]:
        seg(x+a,y-10,x+b,y+10,ink,1.6)
    seg(x-13,y+10,x+13,y+10,ink,1.6)
    label(x,y+4,name,'Bold',12,ink,'center')

def gate(x,y):
    seg(x-18,y+4,x+18,y-4,green,4)
    seg(x,y,x-3,y-14,green,4)
    dot(x,y,3.4,ink)

head(1,'The mechanism','After Left Comes Right')
para(111,'The previous marble went left. The green lever still points left. The next marble falls into the pit, flips the lever right and rolls out on the right. Then comes a left exit. The lever has one mouth. How can a second path flip it and go its own way?')
band(L,164,R-L,269)
dot(60,181,4,red)
label(70,184,'Control','Bold',9.5,red)
dot(127,181,4,green)
label(137,184,'Helper','Bold',9.5,green)
sort(384,181)
label(399,184,'Sorter','Bold',9.5)
label(55,217,'T','Bold',13,red)
arrow((73,213),(108,213),col=red)
barrel(130,213,'A')
arrow((130,226),(130,239))
sort(130,250)
arrow((141,250),(299,250),col=green)
label(216,240,'Helper enters the pit','Bold',9,green,'center')
label(302,188,'S','Bold',13,red,'center')
arrow((302,197),(302,248),col=red)
dot(302,250,2.7,ink)
arrow((302,251),(302,261))
gate(302,278)
label(325,262,'One mouth','Bold',9.4)
arrow((282,284),(246,307))
arrow((322,284),(358,307))
for x,d,name in [(240,-1,'Left'),(364,1,'Right')]:
    sort(x,316)
    arrow((x+11*d,316),(x+47*d,316),col=red)
    label(x+55*d,319,name,'Bold',10,red,'left' if d==1 else 'right')
    arrow((x,327),(x,349),(302+3*d,349),col=green)
dot(302,349,2.5,green)
arrow((302,349),(302,363),col=green)
arrow((130,261),(130,376),(281,376),col=red)
label(207,367,'Control waits here','Bold',9.3,red,'center')
barrel(302,376,'B')
arrow((302,389),(302,399))
sort(302,411)
arrow((314,411),(398,411),col=red)
label(408,414,'Through','Bold',10,red)
arrow((291,411),(88,411),(88,234),(113,223),col=green)
label(187,403,'Helper returns','Bold',9.3,green,'center')
para(449,'Fig. 1    Two tipping barrels, four material sorters and one ordinary lever. Dark lines carry either material. The arrows give connections and omit lifts, supports and clearances.',f='Sans',s=9.5,l=12.5,c=gray)
section(497,'Two ways to spend a flip')
y=para(519,'At S the control marble goes straight to the lever. A sorter on the chosen arm lets it leave on that side. At T it joins a waiting helper in barrel A. The pair tips A. Their materials now decide which of them enters the pit.')
y=para(y+5,'The helper flips the lever. Either arm sends it to B. The control goes straight to B, where the pair must meet before either can leave. The helper returns to A. The same control marble continues through.',s=11.25)
ref(649,'Lean   /   The single-mouth lever and all arrival orders','universality/Relay.lean')
pdf.showPage()

head(2,'The proof','Why the second barrel matters')
y=para(112,'If the control could leave A and go straight to the next instruction, it could reach the same switch again before the helper had touched it. Barrel B makes the flip a condition of departure.')
section(184,'Lemma 1    One helper gives one flip per call')
y=para(206,'Let b be the next outlet, opposite the last. An ordinary call S exits at b. A through call T exits at its dedicated outlet. In either case the next outlet becomes 1 − b. The helper may still be on its way home. A new S can proceed at once. A new T must wait at A for the helper.')
table(299,[L,170,286,427],[('Last exit','Calls','Control exits','Final tilt'),
     ('Left','S then T','Right, through','Left'),('Left','T then S','Through, left','Left')],ht=20,font='Sans',size=10.6)
para(362,'Exchanging the calls changes the observed branch even though the lever ends in the same position. Independent single-inlet levers alone cannot realize this table.',s=9.7,l=12.7,f='Sans',c=gray)
section(411,'Lemma 2    An even batch can give an odd number of flips')
para(433,'Suppose a barrel releases m helpers with the control, and no smaller part of this group can tip it. Factor m as a power of two times an odd number. For each factor of two, install one more ordinary lever on the helper path.')
band(L,488,R-L,79)
for x,n in [(63,'4'),(195,'2'),(322,'1')]:
    label(x,520,n,'Bold',12,green)
    arrow((x+15,516),(x+50,516),col=green)
    gate(x+73,516)
    if n!='1':
        arrow((x+73,525),(x+73,541),col=gray,tip=4)
        label(x+73,556,str(int(n)//2)+' to B','Bold',9,gray,'center')
    else:
        label(x+73,543,'Data lever','Bold',9,green,'center')
        label(x+73,556,'Either arm to B','Sans',9,gray,'center')
para(585,'Each extra lever receives an even count. It sends half on and half directly to B, restoring its own position. Only the data lever receives an odd count. B waits for everyone, including the control. This proves the same net change for every positive batch size.',s=11.05,l=15)
ref(651,'Lean   /   Individual passages and the batch proof','universality/BatchRelay.lean')
pdf.showPage()

head(3,'The scope','From a switch to a machine')
section(116,'Theorem    A conditional construction')
y=para(140,'Assume each site has its own helpers, repeatable releases of the complete group, reliable sorting by material, and the alternating lever of Fig. 1. Assume fixed tracks and lifts deliver every marble in finite time. With extensible storage these ideal components can simulate every binary Turing machine with a finite input.')
y=para(y+5,'Proof. Replace each shared switch of the UMC interpreter by Fig. 1, adding the dividers of Lemma 2 if needed. At each control exit the complete logical store and the next wire agree with the original machine. The only unfinished motion at an inactive site is a return to A, covered by Lemma 1.')
y=para(y+5,'Induction on completed calls now gives the same position and store at every step. The fixed interpreter theorem transfers halting, decoded output and divergence. Every halting computation fits on some finite board. The same substitution works for the direct compiler.  ∎')
section(401,'Two experiments that could rule it out')
y=para(425,'1.  Barrel. Start with the unaltered M-18 from set 5296. Can it hold one metal-core marble alone and a group of ordinary marbles alone, yet release all of them together? Vary which marble arrives last. Check both barrels for early release, stragglers and failure to reset.',s=11.1,l=15.3)
y=para(y+5,'2.  Sorter. In set 5716, build 6, the M-56 zipline crosses a yellow T-14 track. From the same feed, does a metal-core marble reach F7 while an ordinary one falls onto H7? Check that both outputs stay usable in either order, including a burst from the barrel.',s=11.1,l=15.3)
band(L,589,R-L,45)
para(606,'The manuals identify candidates. These tests and a repeatable, connected layout remain open. No physical VTech machine has been verified.',w=408,x=L+12,s=10.2,l=13.5,f='Bold',c=green)
ref(650,'Proof, source manuals and experimental protocol','relay/README.md')
pdf.showPage()
pdf.save()
