"""Typeset the four-page mathematical note with ReportLab and system fonts."""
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
pdf = canvas.Canvas('One-Arm.pdf',pagesize=(W,H),invariant=1)
pdf.setTitle('One Arm Is Enough | A marble computer with a single split exit')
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
    label(L,685,'ONE ARM IS ENOUGH     /     RESEARCH NOTE','Bold',8.5,gray)
    label(R,685,str(i)+'     /     4','Bold',9,green,'right')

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

def curve(x,y,xa,ya,xb,yb,xc,yc,col):
    pdf.setStrokeColor(col)
    pdf.setLineWidth(1.55)
    pdf.bezier(x,H-y,xa,H-ya,xb,H-yb,xc,H-yc)

head(1,'The mechanism','One Arm Is Enough')
para(112,'Can a marble remember how it entered a pit? Suppose that on the left it forgets everything, while on the right a faster marble can clear a gap. This small asymmetry is enough for universal computation.')
band(L,168,R-L,180)
# The common rail and the two right-hand receivers. Schematic, side view.
for a,b,c,d in [(66,273,156,266),(227,266,249,266),(285,319,356,319),(353,292,454,292)]:
    seg(a,b,c,d,ink,3)
seg(157,252,224,267,green,5)
seg(191,260,198,231,green,5)
dot(191,260,4,ink)
seg(191,218,191,232,gray,1)
seg(191,196,191,205,gray,1)
for x,y,col,t in [(191,212,green,'A'),(191,190,red,'B')]:
    dot(x,y,5.5,col)
    label(x-11,y+3,t,'Bold',10,col,'right')
curve(185,249,161,265,143,262,94,265,gray)
curve(220,255,261,253,291,279,312,312,green)
curve(220,255,302,249,351,262,401,285,red)
for x,y,col in [(94,265,gray),(312,312,green),(401,285,red)]: dot(x,y,4.7,col)
label(66,296,'COMMON','Bold',9,gray)
label(326,336,'SHORT','Bold',9,green,'center')
label(421,308,'LONG','Bold',9,red,'center')
label(451,193,'RIGHT ARM','Bold',9,gray,'right')
label(451,210,'Two possible ranges','Sans',10,ink,'right')
label(451,224,'for one direction','Sans',10,ink,'right')
label(L,364,'Figure 1    Alternative paths on successive visits. The catchers are fixed. Schematic side view.','Sans',9.5,gray)
section(396,'What the lever remembers')
para(416,'The marble flips the upright and leaves on the side it now points to. Label the bit by the next exit. A lever pointing right stores 0. A lever pointing left stores 1. Both feeds complement this bit.')
table(486,[47,179,285,396],[['Bit before','Feed A','Feed B','Bit after'],['0','Common','Common','1'],['1','Short','Long','0']])
section(569,'The claim')
para(590,'Three such levers implement one reusable shared switch. With fixed connections, a single marble and extensible memory, a line of these switches simulates any binary Turing machine. The table is the hypothesis about the hardware. Its computational consequence is proved in Lean.',s=11.1,l=15.3)
pdf.showPage()

head(2,'The local proof','Three levers, one shared bit')
para(111,'A switch call S must return the old bit. A through call T must always take the same exit. Both must flip the bit. To see why this matters, try S then T from zero, and then reverse the order. The S answer changes.')
section(182,'The wiring')
para(202,'Call the levers X, Y and Z. Write XA for feed A of X. Start S at XA and T at YA. From then on, the track reached selects the next inlet or exit.')
table(255,[48,140,262,380],[['Lever','Common','Short','Long'],['X','ZA','exit 1','ZA'],['Y','ZB','XB','exit 0'],['Z','YA','through','YB']])
section(362,'Follow a switch call from zero')
# Draw a time sequence of states. Each column is an actual physical lever.
xs=[62,140,218,296,374,452]
for index,(x,row) in enumerate(zip(xs,['000','100','101','111','110','100'])):
    label(x,390,row,'Code',11.5,ink,'center')
    for k,b in enumerate(row): dot(x+(k-1)*11,404,3.6,green if b=='1' else rule)
    if index<5:
        mid=x+39
        seg(x+19,401,x+59,401,gray,1)
        seg(x+55,398,x+59,401,gray,1)
        seg(x+55,404,x+59,401,gray,1)
        label(mid,391,['XA','ZA','YA','ZB','YB'][index],'Bold',9,red,'center')
label(L,428,'Figure 2    Bits in XYZ order. Each contact changes exactly one dot. YB leads to exit 0.','Sans',9.5,gray)
para(455,'The same bit pattern 100 occurs twice. At the first occurrence the marble is bound for ZA. At the second it has finished. Its location is part of the computation.',s=11.15,l=15.5)
table(517,[48,120,204,347,421],[['Call','Start','Contacts in order','Exit','Finish'],
    ['S','000','XA ZA YA ZB YB','0','100'],['S','100','XA','1','000'],
    ['T','000','YA ZB YA XB ZA','T','100'],['T','100','YA ZB YA XB ZA','T','000']],ht=19,size=9.9)
para(623,'These four rows exhaust the possible calls from (b, 0, 0). Each ends at (1 − b, 0, 0). Induction therefore gives every finite call sequence.',s=10.9,l=15)
pdf.showPage()
head(3,'The global proof','From a switch to a machine')
para(112,'Consider the ideal UMC interpreter. Its wiring and starting port are fixed. A finite inscription encodes a binary Turing machine and its initial tape. All other cells begin in the same ready state.')
section(182,'Substitute at every site')
para(204,'Replace a switch storing b by the triple (b, 0, 0). Attach the old inputs to XA and YA. Attach each of the three exits to its old destination. Only the lever under the marble can move. Nothing restores a helper bit from outside.')
band(L,274,R-L,74)
label(56,295,'SIMULATION AND REFLECTION','Bold',9,green)
para(314,'A run of n old steps expands to between n and 5n contacts. Every arrival at a terminal comes from an old run to that same terminal.',w=400,x=56,s=11.1,l=15.6)
para(374,'Proof. The four traces on page 2 are first exits. No proper prefix leaves its triple. Concatenating them proves the forward claim, since each final triple is again ready for use.')
para(437,'Conversely, stop the marble at any terminal. If it started there the claim is immediate. Otherwise its first local trace was forced and must have finished. Remove this trace. The remaining run starts from the encoding of the next old state and is strictly shorter. Induction recovers the entire old run and every bit of its final store.')
para(541,'The positive lower bound and finite upper bound rule out a spurious infinite computation inside a triple. Thus halting, the decoded answer and nontermination agree. A halting run visits finitely many cells, so a sufficiently large finite board suffices for that run.')
ref(627,'Lean     OneArmNetwork.lean    /    simulate, reflect, unbounded, Height.universal','universality/OneArmNetwork.lean')
ref(645,'Source theorem     One Marble, Two Proofs    /    fixed interpreter and direct compiler','universality/')
pdf.showPage()

head(4,'The experiment','Where the evidence ends')
para(111,'In the CPU model a 22 mm marble drops from rest at 65 or 260 mm above the gate datum. Both feeds enter on the same vertical line. The chart shows the range of the marble’s center as it descends to one radius above the Long track’s floor.')
band(L,181,R-L,111)
scale=lambda x: 110+(x-280)*1.47
for x in [280,320,360,400,440,480]:
    seg(scale(x),210,scale(x),261,rule,.55)
    label(scale(x),278,str(x),'Sans',8.5,gray,'center')
seg(scale(360),204,scale(360),262,ink,1)
label(scale(360),198,'Lip at 360 mm','Bold',9,ink,'center')
for name,y,x1,x2,col in [('A',220,296.5947,325.6351,green),('B',249,376.0472,497.0785,red)]:
    label(61,y+3,name,'Bold',10,col)
    seg(scale(x1),y,scale(x2),y,col,6)
label(450,278,'x (mm)','Sans',8.5,gray,'right')
label(L,308,'Figure 3    Right exits only, 216 drops per feed. The bars show the observed minimum and maximum.','Sans',9.3,gray)
para(335,'All 864 staged drops took the intended track, including 432 to the common left track. The initial receiver pilot missed one of 48 drops. We lowered both right tracks and moved Short before the larger test.',s=11.15,l=15.8)
section(405,'A test of the whole triple')
para(427,'For distinct entries we used the original ramp for A and the high drop for B. After moving Short closer and allowing more time, three simulated levers passed every four-call word from both initial bits at two step rates. All 256 calls returned correctly. Removing Long at Z sent S from zero to the through exit and left Y set, as predicted.',s=11.15,l=15.8)
para(524,'The test repositioned one marble between contacts using the measured exit and the wires exported from Lean. A physical build must carry it there unaided. Stock receivers, support spacing, return lifts and repeatable arrival speeds still need verification.',s=11.15,l=15.8)
ref(610,'Experiment     Measured trajectories, control and replay instructions','one-arm/')
ref(628,'Alternative     Four levers suffice if an off-center entry always resets the bit','reset-feed/')
ref(646,'Related work     Ani et al. (WALCOM 2022), §2.2, toggle switches and set lines','https://erikdemaine.org/papers/GadgetsIO_WALCOM2022/paper.pdf')
pdf.showPage()
pdf.save()
