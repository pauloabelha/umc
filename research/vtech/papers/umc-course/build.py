"""Generate the sequential student course from actual linked compiler receipts."""
from pathlib import Path
import json, math, textwrap
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor, white
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.utils import ImageReader
D=Path(__file__).parent
IMG=D/'images'
R={x['id']:x for x in json.loads((D/'receipts.json').read_text())}
CI=json.loads((D/'component-index.json').read_text())
INDEX={x['id']:x for x in CI['examples']}
for n,f in [('Sans','/usr/share/fonts/truetype/artifacts/inter/Inter_700Bold.ttf'),('Text','/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),('Bold','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'),('Body','/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf'),('BodyBold','/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'),('Mono','/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf')]:pdfmetrics.registerFont(TTFont(n,f))
pdfmetrics.registerFontFamily('Body',normal='Body',bold='BodyBold',italic='Body',boldItalic='BodyBold')
W,H=A4;M=49;CW=W-2*M
ink=HexColor('#253731'); green=HexColor('#3B6959'); amber=HexColor('#DE9D37'); orange=HexColor('#B44B2B'); cyan=HexColor('#087E9A'); light=HexColor('#F5F3EF'); pale=HexColor('#E7EEE8'); muted=HexColor('#60716A'); line=HexColor('#D9E1DB')
C=canvas.Canvas(str(D/'Universal-Marble-Computer.pdf'),pagesize=A4);C.setTitle('Universal Marble Computer: From a Bit to a Universal Machine');C.setAuthor('Paulo Abelha / UMC project'); page=0;y=0
def txt(t,x,Y,size=10,font='Text',color=ink):
 C.setFillColor(color);C.setFont(font,size);C.drawString(x,Y,str(t))
def center(t,x,Y,size=10,font='Bold',color=ink):
 C.setFillColor(color);C.setFont(font,size);C.drawCentredString(x,Y,str(t))
def p(t,size=12,leading=18,gap=9,x=M,width=CW):
 global y
 st=ParagraphStyle('body',fontName='Body',fontSize=size,leading=leading,textColor=ink)
 a=Paragraph(t,st); _,h=a.wrap(width,H);a.drawOn(C,x,y-h);y-=h+gap
def start(k,t,sub=None):
 global page,y
 page+=1
 C.setFillColor(white);C.rect(0,0,W,H,fill=1,stroke=0)
 txt('UNIVERSAL MARBLE COMPUTER',M,H-34,9,'Bold',green)
 C.setStrokeColor(line);C.line(M,H-45,W-M,H-45)
 txt(k,M,H-74,10,'Bold',orange)
 fs=min(28,28*CW/pdfmetrics.stringWidth(t,'Sans',28));txt(t,M,H-113,fs,'Sans');y=H-140
 if sub:p(sub,11.3,15.5,11)
def finish():
 if y<54: raise RuntimeError(f'page {page}: overflow y={y}')
 C.setStrokeColor(line);C.line(M,42,W-M,42)
 txt('STUDENT COURSE   /   CONDITIONAL MODEL · STOCK PHYSICS OPEN',M,28,8,'Bold',muted)
 C.setFillColor(muted);C.setFont('Mono',9);C.drawRightString(W-M,28,str(page));C.showPage()
def h(t):
 global y
 y-=3;txt(t,M,y,14,'Bold',green);y-=19
def block(label,body):
 global y
 st=ParagraphStyle('call',fontName='Body',fontSize=11.3,leading=16,textColor=ink);a=Paragraph(body,st);_,hh=a.wrap(CW-28,H)
 C.setFillColor(pale);C.roundRect(M,y-hh-32,CW,hh+30,8,stroke=0,fill=1)
 txt(label,M+14,y-14,9.5,'Bold',green);a.drawOn(C,M+14,y-hh-23);y-=hh+43
def tbl(headers,rows,widths=None,fs=9.8,rh=23):
 global y
 widths=widths or [CW/len(headers)]*len(headers)
 C.setFillColor(green);C.roundRect(M,y-rh,CW,rh,4,stroke=0,fill=1);x=M
 for j,a in enumerate(headers):txt(a,x+7,y-rh+7,fs,'Bold',white);x+=widths[j]
 y-=rh
 for i,row in enumerate(rows):
  C.setFillColor(light if i%2==0 else white);C.rect(M,y-rh,CW,rh,fill=1,stroke=0);x=M
  for j,v in enumerate(row):txt(v,x+7,y-rh+7,fs,'Text');x+=widths[j]
  y-=rh
 y-=10
def arr(x1,Y1,x2,Y2,color=green):
 C.setStrokeColor(color);C.setFillColor(color);C.setLineWidth(1.5);C.line(x1,Y1,x2,Y2);a=math.atan2(Y2-Y1,x2-x1)
 P=C.beginPath();P.moveTo(x2,Y2);P.lineTo(x2-6*math.cos(a-.45),Y2-6*math.sin(a-.45));P.lineTo(x2-6*math.cos(a+.45),Y2-6*math.sin(a+.45));P.close();C.drawPath(P,fill=1,stroke=0)
def box(cx,Y,w,h,a,b=None,color=pale):
 C.setFillColor(color);C.roundRect(cx-w/2,Y-h/2,w,h,6,stroke=0,fill=1)
 center(a,cx,Y+(5 if b else -4),11,'Bold')
 if b:center(b,cx,Y-10,9,'Text',muted)
def path(points,color=green):
 C.setStrokeColor(color);C.setLineWidth(1.5)
 for a,b in zip(points,points[1:-1]):C.line(*a,*b)
 if len(points)>1:arr(*points[-2],*points[-1],color)
def pic(f,maxh,cap):
 global y
 image=ImageReader(str(IMG/f));iw,ih=image.getSize();w=min(CW,maxh*iw/ih);hh=w*ih/iw
 C.drawImage(image,(W-w)/2,y-hh,w,hh,mask='auto');y-=hh+7;p(cap,9.5,13,8)
def code_pair(source,asm):
 global y
 w=(CW-16)/2;ls=source.splitlines();rs=asm.splitlines();nh=max(len(ls),len(rs));hh=nh*12+34
 for i,(label,lines) in enumerate([('MarbleC · source',ls),('Marbly · actual output',rs)]):
  x=M+i*(w+16);C.setFillColor(light);C.roundRect(x,y-hh,w,hh,7,fill=1,stroke=0);txt(label,x+10,y-16,9,'Bold',green)
  for j,r in enumerate(lines):txt(r,x+10,y-30-j*12,8.5,'Mono')
 y-=hh+12
def display(s,n):
 return '  '.join(f"{k}={((n>>v['offset'])&((1<<v['width'])-1))}" for k,v in s['variables'].items())
def execpage(id,n,title,why,extra=None):
 global y
 r=R[id];s=r['sample'];start(f'{n} / {title.upper()}','Inside the programmed component',('Read the hand-written assembly, then follow its actual lower layers.' if id=='jump' else 'Use the printed source, then read the assembly as a control-flow graph.'))
 code_pair(s.get('source') or '// Direct Marbly example\n// No MarbleC goto yet.',s['assembly'])
 p(why,11.5,16.5,8)
 h('UMC · actual instruction boundaries')
 steps=s['steps'];rows=[]
 for i,b in enumerate(steps):
  if len(steps)>8 and i==4:rows.append(['…','…','remaining trace in receipt','…'])
  if len(steps)>8 and 4<=i<len(steps)-2:continue
  rows.append([f"I{b['pc']}",'HALT' if b['halt'] else f"I{b['next']}",display(s,b['data']),b['visits']])
 tbl(['entered','next','retained program data','switch visits'],rows,[72,77,CW-248,99],9.3,20)
 total=len(s['events']);rec=s['receipts'][0];t=s['topology']
 p(f"Component: {t['sites']:,} ideal switch instances; this run: {total:,} visits, including repeats. The next entry is the actual wire destination.",10.7,15,7)
 h('VTech · the expanded logical machine')
 b=next((e for e in s['dataVisits'] if e['entrance']=='S'),None)
 if b:
  p(f"<b>Follow the data:</b> crossing {b['visit']} enters Branch at site {b['site']} (program bit {b['dataIndex']}). Its internal bit changes {b['old']}→{b['bit']}, so the control crosses that switch component’s D rocker and leaves via arm {b['out']} toward cursor {b['next']}.",10.6,14.8,5)
 else:
  b=s['first'][0]
  p(f"<b>Follow the decoder:</b> crossing 1 enters Blind at site {b['site']}, changes internal bit {b['old']}→{b['bit']} and follows outlet 2 to cursor {b['next']}. No program-data site is visited.",10.6,14.8,5)
 p(f"Expand each switch into 7 device sites: {7*t['sites']:,} sites, before transport and lifts. Native control-first: {rec['contacts']:,} completed + {rec['debt']:,} pending = {rec['baseCost']:,} contacts. All three schedules match the ideal trace and store. Stock geometry remains open.",10.6,14.8,7)
 if b and s['dataVisits'] and y>190:
  top=y-7;Q=M+CW*.28;L=M+CW*.7
  # A literal Branch traversal, determined by the observed D contact.
  C.setFillColor(light);C.roundRect(M,top-88,CW,88,8,fill=1,stroke=0)
  txt(f"{title} / Switch {b['site']} / D rocker → arm sorter",M+12,top-15,9,'Bold',green)
  box(Q,top-48,150,39,'D · rocker',f"pose {1-b['old']} → {1-b['bit']}",white)
  box(L,top-48,138,39,f"A{b['out']} · sorter",'control leaves',white)
  arr(Q+75,top-48,L-69,top-48,orange);C.setFillColor(amber);C.circle(Q-91,top-48,6,fill=1,stroke=0);arr(Q-82,top-48,Q-75,top-48,orange)
  y=top-99
  p('A view of the actual logical contact path, not a fitted 3D rail.',9.5,13,5)
 if extra:p(extra,10.5,14.5,6)
 finish()
def diagram_chain(labels):
 global y
 top=y-8; step=CW/len(labels)
 for i,(a,b) in enumerate(labels):
  xx=M+(i+.5)*step;box(xx,top-25,step-20,45,a,b)
  if i:arr(xx-step/2-10,top-25,xx-step/2+10,top-25)
 y=top-65
def rocker():
 global y
 top=y-10
 for i,(b,sgn) in enumerate([(0,1),(1,-1)]):
  x=M+CW*(.25+.5*i);cy=top-60
  C.setStrokeColor(green);C.setLineWidth(10);C.setLineCap(1);C.line(x-61,cy-19*sgn,x+61,cy+19*sgn)
  C.setFillColor(muted);P=C.beginPath();P.moveTo(x,cy);P.lineTo(x-20,cy-42);P.lineTo(x+20,cy-42);P.close();C.drawPath(P,fill=1,stroke=0)
  C.setFillColor(amber);C.circle(x+sgn*40,cy+49,9,fill=1,stroke=0);arr(x+sgn*40,cy+37,x+sgn*40,cy+24,orange)
  center('before: pose '+str(b),x,cy-58,10)
  center('after: '+str(1-b)+' · exit '+('right' if b==0 else 'left'),x,cy-74,9,'Text')
 y=top-155
def decision(id):
 global y
 top=y-5;cx=M+CW/2;Dpos=top-24
 box(cx,Dpos,130,38,'TEST a','does not write a')
 if id=='not':
  for j,(lab,result) in enumerate([('a = 0','y ← 1'),('a = 1','y ← 0')]):
   x=M+CW*(.25+.5*j);arr(cx+(-30 if j==0 else 30),Dpos-19,x,Dpos-66);center(lab,x,Dpos-48,9,'Text');box(x,Dpos-86,145,34,result)
  y=top-133;return
 if id=='if':
  for j,lab in enumerate(['flip left','flip right']):
   x=M+CW*(.25+.5*j);arr(cx+(-28 if j==0 else 28),Dpos-19,x,Dpos-66);center('a = '+str(j),x,Dpos-48,9,'Text');box(x,Dpos-86,145,34,lab)
  y=top-133;return
 short,other=(0,1) if id in ['and','nand'] else (1,0)
 shortout={'and':0,'or':1,'nand':1}[id]
 L=M+CW*.24;RR=M+CW*.75
 arr(cx-25,Dpos-19,L,Dpos-64);center('a = '+str(short),L,Dpos-48,9,'Text');box(L,Dpos-84,139,37,f'y ← {shortout}','skip b')
 arr(cx+25,Dpos-19,RR,Dpos-64);center('a = '+str(other),RR,Dpos-48,9,'Text');box(RR,Dpos-84,139,37,'TEST b')
 for j in [0,1]:
  xx=RR+(-67 if j==0 else 67);arr(RR+(-18 if j==0 else 18),Dpos-103,xx,Dpos-141);center('b = '+str(j),xx,Dpos-124,8.8,'Text')
  out=(j if id!='nand' else 1-j);box(xx,Dpos-158,102,28,f'y ← {out}')
 y=top-211
def ripple():
 global y
 top=y-4;xs=[M+65,M+185,M+305,M+425]
 for i,x in enumerate(xs):
  box(x,top-31,84,42,'TGL '+str(i),f'weight {2**i}')
  if i:arr(xs[i-1]+42,top-31,x-42,top-31);center('1',x-60,top-19,9,'Bold',orange)
  arr(x,top-52,x,top-86);center('0',x+13,top-74,10,'Text',green)
 C.setStrokeColor(green);C.line(xs[0],top-86,xs[-1],top-86)
 arr(xs[1],top-86,xs[1],top-108);center('done',xs[1],top-123,10)
 arr(xs[-1]+42,top-31,W-M,top-31,orange);center('wrap',W-M-11,top-17,8,'Text',orange)
 y=top-140

# 1 — Cover
page+=1;C.setFillColor(light);C.rect(0,0,W,H,fill=1,stroke=0)
txt('A STUDENT COURSE',M,H-58,11,'Bold',green)
for i,t in enumerate(['Universal','Marble','Computer']):txt(t,M,H-149-i*68,53,'Sans')
y=H-335;rocker()
p('From a bit to a universal machine',24,31,10)
p('An illustrated course in computation through moving marbles, retained state, programs, and verified refinement.',14,21,12)
p('For a reader who knows elementary logic, algebra and binary numbers, and wants to rebuild the theory patiently. The computer we study is an executable mathematical model inspired by marble-run toys; actual stock-part fit and physical reliability remain open.',11.5,17,10)
txt('26 DECEMBER 2026   /   PAULO ABELHA · UMC PROJECT',M,51,9,'Bold',green);C.showPage()

start('00 / MOTIVATION','Why a marble?')
p('A computer is usually encountered through a screen. The operations that move data and change memory are invisible. A marble run offers a different starting point: the location of a moving ball can identify the instruction in progress, while the orientation of a mechanical part can store a bit. We can ask how far those two ideas take us.')
p('Mechanical computation is not new. The interest here is to start with the modest parts of a children’s toy, understand exactly which local behaviors are sufficient for computation, and trace the resulting programs all the way to those behaviors. We should be able to point to the exact part that would act next.')
diagram_chain([('Motion','where next?'),('Memory','what remains?'),('Program','which path?')])
h('Three predecessors')
p('<b>Neil Bickford (2014).</b> His <link href="https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/">Marble Runs and Turing Machines</link> developed mechanical computing using double switches. The crucial lesson is that access to a stored state matters as much as a way to flip it.')
p('<b>Lenny Pitt (2021 preprint; 2023 publication).</b> <link href="https://arxiv.org/abs/2110.09343">Turing Tumble is Turing-Complete</link> constructs a Turing-machine simulation with an ideal extensible board and replenished balls. The returning signal, not the identity of a particular ball, continues the computation.')
p('<b>Ani, Demaine, Hendrickson and Lynch (2023).</b> <link href="https://erikdemaine.org/papers/GadgetsIO_TCS/">Trains, Games, and Complexity</link> studies state-changing gadgets connected by directed wires. This is the appropriate broader mathematical setting for our switch networks.')
block('OUR QUESTION','Can we recover shared memory and reusable control from the simple single-entrance rocker, gravity, a barrel and distinguishable marbles? The formal answer is conditional on specified mechanical contracts. It is not a claim that a commercial set has already been demonstrated universal.')
finish()

start('00 / READING MAP','One small step at a time')
p('The first part of the course asks what we can build with the simplest rocker. We do not introduce a stronger component until the need for it appears. A second part follows actual programs through all of the software and hardware layers.')
tbl(['part','concept','what changes'],[
 ['I · 1','Bit','one retained pose'],['I · 2','Loop','repeated visits'],['I · 3','Modulo four','carry between two bits'],
 ['I · 4','INC','a single increment'],['I · 5','DEC','borrow and underflow'],['I · 5A–C','Shared INC / DEC','one memory, two operations'],['I · 6','Forgotten path','why repair fails'],
 ['I · 7','DECJZ','explicit repair and two exits'],['I · 8','Two meetings','shared memory and synchronization'],
 ['II','Programmed circuits','gates, IF, adder, JMP, INC, DECJZ'],['III','Universality and stack','extensible memory, proof, compilers']
 ],[76,154,CW-230],9.2,23)
h('Two kinds of circuit')
p('A direct circuit is a special-purpose component; a compiled program runs on a reusable processor. Both execute the same local UMC switch rules. The former is smaller and lets us see the idea before the compiler adds control machinery. We will explicitly identify which construction is used.')
block('HOW TO READ','Predict each outcome before reading the experiment. The ideal graph and the native device model are rigorously distinct from a stock plastic assembly. Never infer physical qualification from a successful simulated execution.')
finish()

start('00 / PARTS','The three roles of a part')
p('Think of a marble entering a track through a named opening, called an <b>inlet</b>. It eventually leaves through an <b>outlet</b>. A rail merely transports it. A stateful part has internal memory, so its old pose can change where the marble leaves. A powered lift transports the marble uphill by using energy from outside the machine.')
pic('part-atlas.png',233,'Representative source-inspired 3D part models from the adder study. The rocker is proposed; the exact fit of the parts is not yet established.')
h('Connections are not operations')
p('If two one-inlet, one-outlet rails are joined end to end, the combination acts like one transport. We can simplify them to a wire when proving logical behavior. But physical assembly must restore every segment, support, connection and height change. A wire drawn across empty space is not a mechanical realization.')
diagram_chain([('Rail','no state'),('Rail','no state'),('Next part','may write')])
p('A rail, rocker and lift are each a leaf component. A connected assembly of components is also a component. The port graph tells us which destination is next; the physical version must connect those ports.',11.4,16)
finish()


start('00 / COMPONENTS','One idea, at every scale','A component is a thing we can enter, use, and connect to another thing.')
p('Consider a single rail. It has an entrance and an exit. We can connect two such rails and treat the resulting pair as one longer rail, without changing how a marble enters or leaves it. We have built a new component out of two smaller components.')
top=y-2
C.setStrokeColor(green);C.setFillColor(light);C.roundRect(M+35,top-120,CW-70,112,8,stroke=1,fill=1)
txt('COMPOSITE: two connected rails',M+49,top-27,10,'Bold',green)
box(M+150,top-70,129,43,'Rail A','leaf component',white)
box(M+CW-150,top-70,129,43,'Rail B','leaf component',white)
arr(M+8,top-70,M+85,top-70,orange);arr(M+214.5,top-70,M+CW-214.5,top-70,orange);arr(M+CW-85,top-70,M+CW-8,top-70,orange)
center('inlet',M+24,top-53,9,'Text');center('outlet',M+CW-24,top-53,9,'Text')
y=top-144
p('For a rocker, its behavior also depends on retained state. We describe a component by its named entrances and exits, its private state and the rule telling us what happens when a marble enters. A leaf has no smaller children in our model; a composite has children and explicit connections between their ports.')
h('Two different structures')
p('The <b>component tree</b> records ownership: the composite owns Rail A and Rail B. The <b>wiring graph</b> records the path: the exit of Rail A leads to the entrance of Rail B. A tree has no cycles, but its wiring graph may contain a loop. Repeated visits to a child use its same retained state; they do not create new copies.')
block('THE RECURSIVE RULE','A component is either a leaf or an assembly of components. To understand the assembly, follow its connections and apply each child’s local rule. At a higher level we may use a proved summary of the same traversal instead.')
p('We use exactly this idea for a bit, a gate, an adder and eventually a CPU. A physical version must also realize the ports and every connecting track; the tree does not establish that the parts fit.',10.9,15)
finish()

# Bit
start('01 / BIT','What is a bit?','The simplest memory has two distinguishable, stable states.')
p('A bit is a variable that can have two values, traditionally 0 and 1. It does not need to be an electrical voltage. A rocker that rests in two positions can store a bit. With no marble present, its pose remains as it was.')
rocker()
p('Define physical pose b=0 when the left end is down and b=1 when the right end is down. A visit is assumed to flip the rocker and leave through the newly lowered end. Its transition changes two observable things: the retained pose and the outlet. We do not infer the new pose merely from the observed exit.')
tbl(['old pose','new pose','physical outlet'],[['0 · left','1 · right','right'],['1 · right','0 · left','left']], [CW/3]*3,10.4,25)
p('In the first part of this book, b itself is the bit: left pose 0, right pose 1. The outlet identifies the new pose. Later, when we look at the verified compiler, we will explain its different internal coordinate explicitly.')
block('PREDICT','Start with the left end down. Where does the second successive marble leave, and what pose remains?')
finish()

# The direct circuit ladder deliberately precedes the shared switch and the
# compiler: a reader first discovers why one entrance is insufficient.
PTRACE=json.loads((D/'primitives/two-bit-traces.json').read_text())
def word(n):return format(n,'02b')
def exitname(cursor,kind):
 return 'return' if cursor==0 else ('normal' if cursor==-2 else 'zero' if kind=='decjz' else 'overflow' if kind=='inc' else 'underflow')
def trace_table(kind):
 rows=[]
 for x in PTRACE[kind]:
  z=x['boundaries'][-1]
  visits=' → '.join(('A' if e['site']==0 else 'B')+(' (blind)' if e['entrance']=='L' else '') for e in x['events'])
  rows.append([word(x['initial']),visits,word(z['value']),exitname(z['cursor'],kind)])
 tbl(['before (BA)','actual visits','after (BA)','exit'],rows,[101,175,101,CW-377],9.5,25)

start('FOUNDATION / 02','The smallest loop','A single bit can alternate indefinitely in the ideal model.')
p('Connect both branches of a rocker back to its inlet. Begin with the left end down, which we call pose 0. Each passage flips the rocker. The same control marble returns to its starting point, and the next passage finds the opposite pose. The retained state is 0, 1, 0, 1, and so on.')
top=y-6;cx=M+CW/2
box(cx,top-41,170,49,'A · rocker','pose 0 or 1')
arr(cx,top+8,cx,top-16,orange)
path([(cx-85,top-42),(M+48,top-42),(M+48,top-108),(cx,top-108)],green)
path([(cx+85,top-42),(W-M-48,top-42),(W-M-48,top-108),(cx,top-108)],green)
arr(cx,top-108,cx,top-113,green)
center('new pose 0',M+96,top-30,9,'Text');center('new pose 1',W-M-96,top-30,9,'Text')
box(cx,top-131,190,35,'Return + powered lift',color=light)
path([(cx-95,top-131),(M+21,top-131),(M+21,top+8),(cx,top+8)],orange)
y=top-167
tbl(['completed laps','0','1','2','3','4'],[['pose of A','0','1','0','1','0']],[142]+[(CW-142)/5]*5,10.5,26)
p('This is a finite-state machine. It has only two possible retained states; repeated motion does not make it universal. In a real run, returning to the original height needs an explicit energy source. The line marked return is a logical connection, not an unbuilt rail.')
block('PREDICT','If the rocker starts at 1, what will be its state after three completed laps?')
finish()

start('FOUNDATION / 03','Two rockers, four states','A carry is what happens when the low bit returns to zero.')
p('Put a second rocker B beside A. A is the least significant bit. Read the two poses as BA, so that 00 means zero, 01 means one, 10 means two, and 11 means three. Every lap visits A. When A becomes 1, the marble returns immediately. When A becomes 0, send the marble through B before returning.')
top=y-10
box(M+113,top-43,155,45,'A · low bit','flips each lap')
box(M+CW-113,top-43,155,45,'B · high bit','flips on carry')
arr(M+190.5,top-43,M+CW-190.5,top-43,orange);center('new A = 0',M+CW/2,top-30,9,'Bold',orange)
path([(M+113,top-66),(M+113,top-111),(M+CW/2,top-111)],green)
path([(M+CW-113,top-66),(M+CW-113,top-111),(M+CW/2,top-111)],green)
center('new A = 1',M+112,top-87,9,'Text');center('either B outlet',M+CW-112,top-87,9,'Text')
arr(M+CW/2,top-111,M+CW/2,top-118,green)
box(M+CW/2,top-137,188,38,'Return + powered lift',color=light)
path([(M+CW/2-94,top-137),(M+21,top-137),(M+21,top+5),(M+113,top+5),(M+113,top-20)],orange)
y=top-171
r=PTRACE['counter'][0]
seq=[r['initial']]+[b['value'] for b in r['boundaries']]
tbl(['laps','0','1','2','3','4'],[['BA']+[word(n) for n in seq]],[120]+[(CW-120)/5]*5,11,27)
p('The table comes from the actual two-switch UMC wiring, not from assigning a numerical counter after each lap. A full lap is observed when the control marble returns to A. No bit is reset between laps. The native model independently follows the same route.')
block('WHAT WE HAVE','A modulo-four counter has four states. We have discovered how one bit can trigger an operation on another, but we have not yet constructed a universal machine.')
finish()

def two_bit_flow(mode):
 global y
 top=y-5;ax=M+112;bx=M+CW-112;nx=M+CW/2
 box(ax,top-35,155,43,'A · low bit','Branch')
 box(bx,top-35,155,43,'B · high bit','Branch')
 trigger='0' if mode=='inc' else '1'
 done='1' if mode=='inc' else '0'
 arr(ax+77.5,top-35,bx-77.5,top-35,orange);center('new A = '+trigger,nx,top-22,9,'Bold',orange)
 path([(ax,top-57),(ax,top-95),(nx-65,top-95)],green);center('A = '+done,ax-29,top-81,9,'Text')
 path([(bx,top-57),(bx,top-95),(nx+65,top-95)],green);center('B = '+done,bx-29,top-81,9,'Text')
 box(nx,top-95,130,29,'normal',color=pale)
 path([(bx+77.5,top-35),(W-M-12,top-35),(W-M-12,top-132),(nx+75,top-132)],orange)
 center('B = '+trigger,W-M-40,top-71,8.5,'Text',orange)
 box(nx,top-132,150,29,'overflow' if mode=='inc' else 'underflow',color=light)
 y=top-156

start('FOUNDATION / 04','Separate the increment (INC)','Remove the loop. One marble now performs exactly one increment.')
p('The modulo-four circuit already contains the essential operation. Instead of returning the marble automatically, give it a public entrance and two observable exits. A normal exit means the increment finished. Overflow means the carry left the available word.')
two_bit_flow('inc')
trace_table('inc')
p('The marble visits A. If its new pose is 1, it leaves normally. If A becomes 0, the carry sends it through B. A new B pose of 0 signals overflow. The other bit is not touched when there is no carry. This is the smallest direct model, using two stateful switches.')
p('The same rule works for any fixed width. If k trailing ones are cleared, they lose 2<super>k</super>−1. Setting the next zero adds 2<super>k</super>. The net increase is one. If no zero exists, the word wraps, and overflow is a separate outcome.')
block('PREDICT','Begin with 10. Which rocker does the marble visit, and where does it leave?')
finish()

start('FOUNDATION / 05','Now reverse the carry (DEC)','A decrement is a mirror image of the increment.')
p('Use the same idea, but change the wiring. If A ends in 0, it was previously 1: subtraction is complete. If it ends in 1, it was previously 0: borrow from B. At B, a new 0 completes the decrement; a new 1 means we borrowed beyond the word.')
two_bit_flow('dec')
trace_table('dec')
p('If k trailing zeros become ones, they gain 2<super>k</super>−1. Clearing the first old one loses 2<super>k</super>. The net loss is one. Only the all-zero word has no old one to clear: it wraps to all ones and takes the underflow exit.')
block('ONE SMALL STEP','INC and DEC are distinct direct wiring patterns. At this point we can implement either one, not yet call both on the same retained memory. This distinction will matter for universality.')
finish()

start('FOUNDATION / 05A','One register, two operations','Can INC and DEC use the same two bits without moving a rail?')
p('Both INC and DEC begin at rocker A and complement its pose. But they disagree about where the marble must go next. The problem is not arithmetic; it is what the path remembers.',11.4,16)
tbl(['new pose of A','INC demands','DEC demands'],[['0','visit B (carry)','stop'],['1','stop','visit B (borrow)']],[CW*.32,CW*.34,CW*.34],10.5,28)
p('Begin at A = 0. In both experiments the rocker flips to 1 and the marble leaves to the right. Yet INC must stop and DEC must continue to B.',11.4,16)
diagram_chain([('INC or DEC','different requests'),('A becomes 1','same outlet'),('Which next?','carry or borrow?')])
p('Joining the entrance tracks erases the distinction. A fixed wire cannot give two different destinations to the same outlet. No extra ordinary rail can recover the lost history.',11.4,16)
h('What a stronger bit must provide')
p('Imagine a component with two entrances into <b>one</b> retained bit: Branch and Blind. Both flip it. Later we will build this component using a barrel, rockers, sorters and a resident helper marble.',11.4,16)
tbl(['entrance','new pose','outlet'],[['Branch','1 − old pose','new pose (0 or 1)'],['Blind','1 − old pose','fixed outlet 2']],[CW*.31,CW*.28,CW*.41],10,25)
block('THE KEY DISTINCTION','The shared switch adds a fixed Blind outlet. But its two entrances still do not give two separate branching paths. We need one more composition.')
finish()

start('FOUNDATION / 05B','One bit, two callers','Keep two equal copies, and let the last switch identify the operation.')
p('Take two shared-switch components, P and M. Both begin with the same pose b. Together they encode one logical bit, not two independent data bits. Connect P’s Blind outlet to M’s Branch entrance, and M’s Blind outlet to P’s Branch entrance. These two wires are permanent.')
top=y-6
for j,(op,first,second,col) in enumerate([('INC','M · Blind','P · Branch',orange),('DEC','P · Blind','M · Branch',cyan)]):
 Y=top-28-j*62
 box(M+58,Y,92,38,op,color=light)
 box(M+CW*.42,Y,130,38,first,color=pale)
 box(M+CW*.77,Y,130,38,second,color=pale)
 arr(M+104,Y,M+CW*.42-65,Y,col);arr(M+CW*.42+65,Y,M+CW*.77-65,Y,col)
 arr(M+CW*.77+65,Y,W-M-2,Y,col)
 center('fixed exit' if j==0 else 'fixed exit',M+CW*.595,Y+12,8,'Text',col)
y=top-126
p('The two lines are alternative traversals of the <b>same P and M</b>, not four switches. INC visits M blindly, then branches at P. DEC visits P blindly, then branches at M. Each operation therefore changes both copies, but their final branch outlets belong to different components.')
tbl(['request','initial (P,M)','after Blind','after Branch'],[['INC','(0,0)','(0,1)','(1,1)'],['DEC','(0,0)','(1,0)','(1,1)'],['INC','(1,1)','(1,0)','(0,0)'],['DEC','(1,1)','(0,1)','(0,0)']],[CW*.19,CW*.27,CW*.27,CW*.27],10,25)
p('Equality need not hold halfway through the operation. It holds before entry and after exit. This is a boundary invariant: both components receive exactly one visit, so both complement the same original value. No state is copied or reset invisibly. At the exit we know the new bit from the outlet and the request from whether we left P or M.')
block('WHY THIS WORKS','Unlike the merged approach to a bare rocker, the last switch is different for INC and DEC. The paths never forget which operation is executing. A single logical bit now has two independent branching entrances.')
finish()

start('FOUNDATION / 05C','Two bits of shared memory','The complete fixed wiring, and two operations on the very same register.')
p('A.P and A.M encode the low bit A; B.P and B.M encode the high bit B. INC enters A.M Blind; DEC enters A.P Blind. Every outlet is wired as follows (0 and 1 denote new poses).',11.3,15.5)
tbl(['component','Branch 0','Branch 1','Blind outlet'],[['A.P','B.M Blind','INC done','A.M Branch'],['A.M','DEC done','B.P Blind','A.P Branch'],['B.P','overflow','INC done','B.M Branch'],['B.M','DEC done','underflow','B.P Branch']],[CW*.20,CW*.26,CW*.27,CW*.27],9.6,24)
p('Start at BA = 01. In each pair, read P then M. A dash marks unequal copies; only “done” rows are public exits. These visits were replayed independently in both UMC and VTech-Net.',10.9,15,5)
rec=json.loads((D/'primitives/bidirectional-two-bit-traces.json').read_text())
rows=[['Start','—','11','00','01']]
for label,part in [('INC',rec['worked']['first']),('DEC',rec['worked']['second'])]:
 for i,e in enumerate(part['rows']):
  a,b,c,d=e['poses']
  w=word(a+2*c) if a==b and c==d else '—'
  rows.append([label if i==0 else (label+' done' if i==len(part['rows'])-1 else ''),e['part']+' '+e['inlet'],f'{a}{b}',f'{c}{d}',w])
tbl(['request','actual visit','A.P/M','B.P/M','BA'],rows,[65,166,83,83,CW-397],9.6,17)
p('INC exits at 10. We collect the control marble and launch it at DEC’s entrance. No wire, data bit or pending helper state is changed by this new request. DEC exits at 01.',10.9,15,6)
p('The four shared switches expand to 28 modeled device sites before transport and lifts. Stock fit is open. This is a direct FUN circuit, not compiled Marbly. See the <link href="https://github.com/pauloabelha/umc/blob/main/research/vtech/papers/umc-course/primitives/bidirectional-two-bit.mjs">exact netlist</link>, executable <link href="https://github.com/pauloabelha/umc/blob/main/research/vtech/papers/umc-course/primitives/test-bidirectional-two-bit.mjs">replay</link>, and the FUN paper’s shared-memory corollary.',10.2,14,5)
block('PREDICT','Starting at 11, where will an INC request leave, and what will the next DEC request do?')
finish()

start('FOUNDATION / 06','Where did the path go?','A single entrance forgets why the marble arrived.')
p('A counter-machine instruction called DECJZ must distinguish two situations. A positive number is decremented and takes the nonzero continuation. Zero stays zero and takes the zero continuation. The choice refers to the old number, not the final one.')
tbl(['old BA','required new BA','continuation'],[['00','00','ZERO'],['01','00','DECREMENTED'],['10','01','DECREMENTED'],['11','10','DECREMENTED']],[130,145,CW-275],10,25)
p('Our direct DEC almost does this: underflow occurs exactly when the old word is zero. But it changes 00 into 11. We must repair both bits before leaving through ZERO.')
diagram_chain([('00','original'),('11','after DEC'),('10','same inlet again')])
p('A natural attempt is to bring the marble back to the same DEC inlet. It fails: the machine treats 11 like an ordinary input and changes it to 10. It has no way to know the marble is returning in repair mode. A different path into the single inlet cannot help; once those paths merge, the history is absent from the local state.')
block('THE CENTRAL PROBLEM','We need two operations on one retained bit: a Branch visit that flips the bit and chooses an outlet, and a Blind visit that flips it and always uses one fixed outlet. We must preserve the operation’s continuation, not silently restore memory or treat independent copies as one.')
p('This is a specific obstruction for this simple wiring, not a proof that every conceivable single-entrance collection is incapable of DECJZ. It tells us precisely which interface our next construction must provide.',10.5,15)
finish()

start('FOUNDATION / 07','The repair path (DECJZ)','Assume the shared switch with Branch and Blind entrances. We will construct it next.')
p('Keep the two bits and the DEC path. Attach the underflow exit to A’s Blind entrance. Its fixed outlet leads to B’s Blind entrance; B’s fixed outlet leads to ZERO. This way the return path can flip both bits without letting their poses decide the next destination.')
top=y-8;ax=M+114;bx=M+CW-114;mid=M+CW/2
for cx,title in [(ax,'A · one retained bit'),(bx,'B · one retained bit')]:
 C.setFillColor(light);C.setStrokeColor(line);C.roundRect(cx-87,top-153,174,149,9,stroke=1,fill=1)
 center(title,cx,top-20,10,'Bold',green)
 box(cx,top-48,151,32,'Branch',color=white)
 box(cx,top-119,151,32,'Blind',color=white)
arr(ax+75.5,top-48,bx-75.5,top-48,orange);center('A becomes 1',mid,top-35,9,'Bold',orange)
path([(bx,top-64),(bx,top-81),(mid,top-81),(mid,top-119),(ax+75.5,top-119)],orange)
center('B becomes 1',mid+45,top-72,8.5,'Text',orange)
# Blind A outlet must enter Blind B; route around the topological call line.
path([(ax,top-135),(ax,top-160),(bx,top-160),(bx,top-135)],cyan)
center('fixed repair connection',mid,top-172,9,'Bold',cyan)
path([(ax-75.5,top-48),(M+10,top-48),(M+10,top-184)],green)
path([(bx+75.5,top-48),(W-M-10,top-48),(W-M-10,top-184)],green)
center('NORMAL',M+30,top-196,8.7,'Bold',green);center('NORMAL',W-M-30,top-196,8.7,'Bold',green)
arr(bx+75.5,top-119,W-M-15,top-119,cyan)
center('ZERO',W-M-34,top-107,8.5,'Bold',cyan)
y=top-214
trace_table('decjz')
p('The two NORMAL paths merge at the same public outlet. For input 00 the actual path visits A.Branch, B.Branch, A.Blind and B.Blind. The successive words are 01, 11, 10, 00. For positive inputs neither Blind repair entrance is used. The repair is an explicit traversal through the same memory, not a hidden assignment.')
block('THE CONTRACT','DECJZ now has the right outcomes in the ideal two-entrance model. The next question is how to make the two entrances act on the same physical data rocker.')
finish()

start('FOUNDATION / 08 · SHARED SWITCH','Two entrances, one stored bit')
p('The preceding repair circuit explains why a one-entrance rocker is not enough for the direct construction. Our reusable switch provides two named entrances: <b>Branch</b> and <b>Blind</b>. Both flip the same retained bit. Branch leaves by the new physical pose; Blind leaves by a fixed third outlet.')
tbl(['entrance','old x','new x','outlet'],[['Branch (S)','0','1','0'],['Branch (S)','1','0','1'],['Blind (L)','0','1','2'],['Blind (L)','1','0','2']], [CW*.37,CW*.19,CW*.19,CW*.25],10.4,25)
p('In the earlier pages we used the physical pose b. Here x is the internal coordinate stored by the verified model, equal to 1−b; S and L are the names in the code. In a Branch visit, the outlet number is the <i>old</i> x, which equals the new physical pose. This lets us read the previous decoded value. The Blind entrance flips x without separating the routes.')
diagram_chain([('Branch','reports old x'),('Blind','restores x'),('Continue','remember result')])
p('A non-destructive read is obtained by Branch followed by Blind, while preserving the outcome of Branch in the path used to return. Both possible continuations must remain distinguishable; this requires explicit routing or return markers, not simply joining both outputs into one inlet. A real compiler therefore also builds entry and return markers. It does not perform an invisible restoration.')
block('MARBLY','TEST i, z, o inspects the old program bit i and leaves it unchanged; TGL i, z, o complements bit i and chooses z or o according to the old value. JMP d goes to instruction d; HALT exits. Labels I0, I1 and so on denote actual instruction entries.')
finish()


start('FOUNDATION / 08 · COMPONENTS','Open one shared switch','At one level it is a switch; at the next it is seven device components.')
p('An ideal UMC switch stores one bit, with Branch and Blind entrances and three exits. Its VTech-Net implementation exposes the same public ports. It also contains two phase bits and a resident helper marble. These details are private to the component.',11,15.5)
top=y-4;root=M+CW/2
box(root,top-22,210,40,'Bit-flip example','136 shared-switch instances')
arr(root,top-42,root,top-65)
box(root,top-87,210,43,'Shared switch 25','7 modeled device children')
C.setStrokeColor(green);C.setLineWidth(1.2);C.line(root,top-109,root,top-129)
leaves=[('B','barrel'),('X','sorter'),('C','phase'),('H','phase'),('D','data'),('A0','sorter'),('A1','sorter')]
xs=[M+(i+.5)*CW/7 for i in range(7)]
C.line(xs[0],top-129,xs[-1],top-129)
for x,(a,b) in zip(xs,leaves):
 arr(x,top-129,x,top-143);box(x,top-163,CW/7-6,39,a,b)
y=top-195
p('Switch 25 is the first instance visited in our bit example. The diagram shows ownership, not wiring. A0 and A1 are the arm sorters (S0 and S1 in code).',11,15.5)
tbl(['child type','instances','what it does'],[['Barrel','B','rendezvous: two marbles'],['Sorter','X, A0, A1','separate marble types'],['Rocker','C, H, D','retain phase or data pose'],['Transport merge','5 logical sites','combine incoming paths']],[115,106,CW-221],9.8,24)
p('Five pairwise merges and twenty directed local transport connections are recorded separately. Tracks, lifts, supports and stock-compatible geometry remain open.',11,15.5)
block('ONE BIT, MANY VISITS','The parent’s bit summarizes D. At a public boundary a helper may still be returning, provided the next traversal remains correct.')
finish()

# Shared-switch page from actual traces
start('FOUNDATION / 08 · VTECH-NET','A shared switch is a component')
p('The physical challenge is the Blind entrance. How do we flip a rocker but let the moving control marble leave through one fixed exit? We use a second, locally resident marble. A material sorter X separates control from helper. A barrel B waits for both and releases both; two phase levers C and H distinguish the two releases; D is the data rocker. A0 and A1 sort the two data outlets.')
# Two rounds of the Blind protocol. Each path is a subsequence of the
# actual component wiring; drawing paths separately avoids false crossings.
top=y-5
for j,(kind,label,route,col) in enumerate([
 ('FIRST','control',['B','X','C','B'],orange),
 ('FIRST','helper',['B','X','H','D','A0/1','B'],cyan),
 ('SECOND','control',['B','X','C','exit 2'],orange),
 ('SECOND','helper',['B','X','H','B'],cyan)]):
 Y=top-20-j*39;txt(kind,M,Y+4,8,'Bold',muted);txt(label,M+56,Y+4,10,'Bold',col)
 startx=M+124;step=(CW-126)/6
 for i,name in enumerate(route):
  xx=startx+i*step+step/2
  box(xx,Y+7,step-15,25,name,color=light)
  if i:arr(xx-step/2-7,Y+7,xx-step/2+7,Y+7,col)
y=top-174
p('The four lines show the possible paths of the two marbles, not a timing diagram. A0/1 means the sorter selected by the data rocker D. At a barrel, the marbles wait until both are present before the next discharge. The complete connections are on the next page.',10.9,15)
tbl(['part','local role'],[['B','wait for two; discharge both'],['X','sort by material'],['C','first return, second exit'],['H','first write, second return'],['D','one retained pose, flips on visit'],['A0, A1','control leaves; helper returns']],[93,CW-93],10,24)
block('WHY TWO MARBLES?','The barrel makes the second release dependent on the helper having visited D. It is a causal lock, not a guess about which marble moves faster. We will see the actual contacts after the wiring table.')
finish()

start('FOUNDATION / 08 · COMPONENTS','Connect the children','The tree tells us what exists; the port graph tells us where a marble goes.')
p('Here is the complete logical connection table for a shared switch. A marble is never moved from one child to an unrelated child by a hidden operation. Each selected output has a declared destination. The names A0 and A1 identify the two arm sorters. Merges and transport refine these ideal connections.')
rows=[]
for e in CI['logicalWires']:
 def label(n):
  a,b=n.split('.')
  return {'S':'Branch','L':'Blind','S0':'A0','S1':'A1','Lexit':'exit 2','0':'exit 0','1':'exit 1'}.get(a,a)+'.'+b
 rows.append([label(e['from']),label(e['to'])])
tbl(['output port','next input port'],rows,[CW*.50,CW*.50],10.2,20)
p('Trace a Blind visit: enter B; after the first release the sorter sends the helper through H to D. The data exit is sorted so that the helper returns to B. The second release sends control through C to exit 2. Every destination is in the table; the rocker poses decide which row is followed.')
block('KEEP THE TWO GRAPHS SEPARATE','The component tree can be expanded once. The traversal can visit the same expanded child many times. The two graphs are not interchangeable; it is the wiring that makes feedback possible.')
finish()

start('FOUNDATION / 08 · VTECH-NET','Watch both marbles')
p('Begin with data pose 0. Both phase levers rest at 1, and the two marbles are together at B. The first discharge separates them. After twelve contacts both phase levers are restored and the data is complemented. The orange control marble may reach its public exit before the helper arrives home.')
# actual sample first room trace from native contact log, canonical coordinate -> b
s=R['bit']['sample'];rows=[]
for i,e in enumerate(s['micro'][:12],1):
 r=e['room'];loc=lambda k: {'barrel':'B','sorter':'X','phase':'C' if k=='control' else 'H','mouth':'D','arm0':'A0','arm1':'A1'}.get(r[k],r[k])
 rows.append([i,e['part'].split(' · ')[0],e['who'],str(loc('control')),str(loc('helper'))])
# actual first contact stream may include next room once public exit; only room 25.
rows=[]
for i,e in enumerate([e for e in s['micro'] if e['site']==s['first'][0]['site']],1):
 r=e['room'];loc=lambda k: {'barrel':'B','sorter':'X','phase':'C' if k=='control' else 'H','mouth':'D','arm0':'A0','arm1':'A1'}.get(r[k],r[k])
 rows.append([i,e['part'].split(' · ')[0],e['who'],str(loc('control')),str(loc('helper')),f"{1-r['cPhase']}{1-r['hPhase']}{1-r['bit']}"])
# native stream stops after first exit if helper not yet drained; show up to 10
tbl(['contact','device','who','control','helper','C H D poses'],rows[:10],[64,58,75,91,91,CW-379],8.9,23)
p('These are actual first contacts from the first shared-switch component visited by our compiled bit-flip example, not a hand-drawn animation. At the public exit, the control phase is restored, the data has changed, and the final helper return is still pending. The helper’s last two contacts cannot touch D.')
block('REUSABILITY','The exact invariant permits three helper arrival stages: home, at X on the final return, or at H. A new Blind call waits for the helper if it is still returning. A Branch call can already use D. The full local theorem covers all admissible schedules, not only the displayed order.')
p('Counting contacts: a fully finished Blind visit costs 12 and a Branch visit 2. Add the remaining helper contacts to the completed count. The sum is conserved across successive public boundaries; no helper is silently reset.',11,16)
finish()


# These snapshots are taken from the actual Lean executable rule, not
# interpolated coordinates. No geometry claim is made.
import ast,re
room=ast.literal_eval(re.findall(r'\[[^\]]*\]',(D/'room-story-lean.txt').read_text())[0])
def roomshots(numbers,captions):
 global y
 top=y-3
 for j,(k,cap) in enumerate(zip(numbers,captions)):
  x=M+ (j%2)*(CW/2+4);Y=top-(j//2)*137;ww=CW/2-7
  cpos,hpos,cp,hp,dp=room[k].split(',')
  cpos=cpos.replace('S','A');hpos=hpos.replace('S','A')
  C.setFillColor(light);C.roundRect(x,Y-130,ww,128,7,stroke=0,fill=1)
  txt(f'{k:02}  {cap}',x+8,Y-17,9,'Bold',green)
  co={'B':(28,68),'X':(84,68),'C':(144,68),'H':(144,39),'D':(144,9),'A0':(84,9),'A1':(28,9),'out2':(205,68)}
  for a,b in [('B','X'),('X','C'),('X','H'),('C','out2'),('H','D'),('D','A0'),('A0','B'),('A1','B'),('H','B')]:
   x1,y1=co[a];x2,y2=co[b];C.setStrokeColor(line);C.setLineWidth(.7);C.line(x+x1,Y-111+y1,x+x2,Y-111+y2)
  for pts in [[(144,9),(144,-8),(28,-8),(28,9)],[(144,68),(144,91),(28,91),(28,68)]]:
   for a,b in zip(pts,pts[1:]):C.line(x+a[0],Y-111+a[1],x+b[0],Y-111+b[1])
  for name,(dx,dy) in co.items():
   C.setFillColor(white);C.roundRect(x+dx-21,Y-111+dy-8,42,16,3,fill=1,stroke=0)
   center({'C':'C='+cp,'H':'H='+hp,'D':'D='+dp,'out2':'exit 2'}.get(name,name),x+dx,Y-111+dy-3,8,'Bold')
  for pos,tag,color,delta in [(cpos,'c',orange,-7),(hpos,'h',cyan,7)]:
   dx,dy=co[pos];xx=x+dx+delta;yy=Y-111+dy+11
   C.setFillColor(color);C.circle(xx,yy,5.5,fill=1,stroke=0);center(tag,xx,yy-2,6.4,'Bold',white)
 y=top-137*((len(numbers)+1)//2)-4

start('FOUNDATION / 08 · VTECH-NET','First meeting: the helper writes','Orange c is control; blue h is the resident helper. Numbers are lever poses.')
roomshots([0,1,2,3,4,5],['both at B','joint discharge','control at C','control waits','helper at H','helper at D'])
p('Notice the dependency: control is already waiting at B at contact 3, but the barrel cannot discharge while helper is away. No choice of marble speed can bypass that condition. At contact 5 helper reaches the data lever; the write is the next contact.',11.4,16.5)
finish()
start('FOUNDATION / 08 · VTECH-NET','Second meeting: ready again')
roomshots([6,7,8,9,10,12],['D flips to 1','helper returns','second discharge','control at C','exit 2','helper home'])
p('The stored data pose changes at contact 6. The second discharge at contact 8 is enabled by both arrivals. Control exits at 10; helper finishes its final return at 12 (contact 11 is the sorter, omitted from this final illustration). H returns to pose 1 and D remains 1. The panels are drawn from the isolated executable Lean model. A helper-first execution instead exits at contact 12, with identical data and both phase levers restored.',11.2,16)
finish()

start('FOUNDATION / 08 · THE ABSTRACTION','A rendezvous preserves the continuation','It synchronizes work and continuation.')
p('The puzzle in the failed repair was not the arithmetic. It was the lost identity of the operation. Our protocol separates the two roles: control carries the continuation, while a resident helper changes the shared datum. During the first meeting they are released together; during the second, they reunite only after the write. The phase levers distinguish the two meetings.')
diagram_chain([('Call','control + helper'),('Work','helper flips D'),('Return','second meeting')])
p('The barrel does not reconstruct a path that has disappeared. A two-participant rendezvous prevents the control continuation from resuming before the helper has finished its required visit. This resembles a call-and-return protocol with a join. The stored data bit is different from the temporary protocol state, which includes the marbles’ roles, positions and phase lever poses.')
h('Does the toy already have the barrel?')
p('VTech documents a green fill-and-tip barrel (M-18) in the <link href="https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges">Tip & Swirl gravity challenge</link>. Its purpose is to accumulate marbles until their combined mass tips it, releasing its contents. The manufacturer explicitly suggests counting the marbles needed to make it tip; it does not establish our two-participant contract.')
p('If a stock barrel reliably requires k ≥ 2 participants, we may investigate a padded rendezvous: one control, one writer and k−2 other participants. Those additional marbles must be admitted exactly once per meeting, released and returned without causing any extra writes. The threshold must not fire before both required roles arrive. This is an abstract adaptation, not a proven stock mechanism.')
block('THE PROOF BOUNDARY','The existing Lean proof establishes conditional VTech-Net refinement under specified two-marble local rules. A physical k-marble replacement must first prove the same public port behavior and reusability. No new universality proof is needed once such a refinement is established.')
finish()

start('PART II / PROGRAMMED CIRCUITS','From direct wiring to programs')
p('We have just developed small direct circuits and the abstract interface that lets them share a data bit. In the rest of the course, we use a reusable processor built from that interface. Here the notation x denotes the internal decoded bit, not the pose b of Part I. A program specifies the operation; the compiler constructs the wire table and initializes the retained state.')
diagram_chain([('MarbleC','intention'),('Marbly','instructions'),('UMC','switch graph')])
diagram_chain([('UMC','ideal visits'),('VTech-Net','device contacts'),('VTech-Geom','stock fit open')])
p('The processor uses independently implemented execution engines: actual assembly steps, ideal switch crossings and native device events. It does not compute the answer in software and animate a guessed path. Conversely, a direct two-switch circuit need not contain the entire processor. We do not present a specialized direct circuit as the output of the general compiler.')
h('First direct results')
p('The separate test harness runs the four direct circuits in all four initial states, with two fixed scheduler policies and one hundred seeded randomized policies. It checks exact native vs. ideal crossings, retained bits and the live contact accounting. For modulo four, each test observes twelve completed laps without resetting memory.')
tbl(['direct cases','ideal visits','native contacts'],[['1,632','9,384','20,701']],[CW/3]*3,10.5,26)
p('The numbers establish regression evidence over the modeled executions, not testing of stock hardware. The formal local refinement is separate. Full input traces and the generator are included with the companion source.',10.8,15)
finish()

execpage('bit','01','Bit','TGL 0 flips x irrespective of its old value because both successor labels are I1. The other allocated bit, frame, is initialized to 1 and is preserved. HALT is a real terminal exit. The two source statements become exactly the two printed Marbly instructions.')

# PROGRAMMED LOOP: finite guard builds on the direct loop, not vice versa.
start('02 / LOOP · PROGRAMMED','Make the loop stop','A counter supplies a finite bound on repeated visits.')
p('The direct one-bit loop in Part I has no stopping condition. Now we are ready to add a finite loop counter: while laps is positive, flip x and decrement laps. When laps is zero, stop. The counter is retained state, not a number supplied by the simulator.')
diagram_chain([('Test laps','read'),('Flip x','one visit'),('DEC laps','return to test')])
pic('lesson-toggle-loop.png',185,'Earlier one-bit loop prototype. The powered return is explicit; these are model shapes, not a qualification of the compiled processor floorplan.')
p('In the forthcoming compiled example, every iteration performs the guard and the decrement through UMC switches. The bounded loop terminates because the old nonnegative counter decreases by one on every completed iteration.')
block('PREDICT','If x starts at 0 and laps starts at 2, what are the final values? Why must the program stop?')
finish()
execpage('loop','02','Loop','MarbleC reserves four bits for laps and one for x. I0–I3 test each lap-counter bit until a 1 is found; I5 flips x; I6–I9 propagate the borrow of subtraction. Both the repeated and the terminating paths are in the same ROM. This is a finite loop, not a host loop that supplies answers.')

# Boolean gate chapters
gates=[
('not','03','NOT','What is a NOT gate?','A Boolean gate is a function of one or more bits. It does not have to be an electronic device. Here we compute the complement of a preserved input a into a different output bit y. If a=0 the result is 1; if a=1 the result is 0. Unlike a raw rocker visit, the gate’s contract preserves a.','A TEST on a reads the old input without changing it. For zero, go to the TGL that changes initially-zero y to 1. For one, go directly to HALT. Both paths are explicit.','a=1; predict y and whether a changes.'),
('and','04','AND','What is an AND gate?','The AND operation answers whether two conditions both hold. A false first condition settles the answer immediately; a true first condition requires looking at the second condition. We start with y=0 and change it only when both tests succeed.','The compiler generates short-circuit control flow. If a=0, I1 halts. If a=1, I2 tests b. Only b=1 reaches I3, which flips the output. This uses exactly the same TEST and TGL contracts introduced before.','a=1, b=1; which instructions execute, and what are a, b and y afterwards?'),
('or','05','OR','What is an OR gate?','OR answers whether at least one condition holds. This is inclusive OR: two true inputs still give one true output. If a is true we can skip b entirely. If a is false we test b. It is a different arrangement of the same local components, not a new sort of physics.','If a=1 the test jumps straight to I3, which flips y. Otherwise I1 tests b and either reaches I3 or halts. Because y starts at 0 and only one path to I3 is used, it cannot accidentally flip twice when both inputs are true.','a=0, b=1; does the marble skip the second test? What is y?'),
('nand','06','NAND','What is a NAND gate?','NAND is the negation of AND. The result is false only when both inputs are true. The same decision tree can implement it by changing which continuations lead to a write. NAND alone can express every Boolean function: NOT(a)=NAND(a,a), AND is NOT(NAND), and OR follows by De Morgan’s law. Boolean completeness alone does not provide shared memory or repeated control.','A zero first input immediately selects I1; otherwise I3 tests b. When b=0 it selects I1, and when b=1 it goes straight to HALT. The resulting y is the complement of the AND truth table.','a=1, b=1; does the output-writing instruction execute?')]
for id,n,name,title,intro,why,q in gates:
 start(f'{n} / {name}',title)
 p(intro)
 decision(id)
 rows=[]
 for a in [0,1]:
  for b in ([0] if id=='not' else [0,1]):
   z=int({'not':not a,'and':a and b,'or':a or b,'nand':not(a and b)}[id]);rows.append([a,'—' if id=='not' else b,z])
 tbl(['a','b','y'],rows,[CW/3]*3,10.5,23)
 p('We will implement this decision diagram by selecting instructions in Marbly, rather than by permanently presetting duplicate mechanical input selectors. The primitive read restores the input; the output is recorded in separate storage. This allows a later gate to consume the actual answer.')
 block('PREDICT',q)
 finish()
 execpage(id,n,name,why)

# if, adder
start('07 / IF','What is a branching IF?')
p('Up to now, a branch decided whether to write an output bit. But branches can choose whole operations, not just truth values. An IF says: when a condition is true, execute one group of instructions; otherwise execute another. After either group, the program may resume at a common continuation.')
decision('if')
p('For this experiment, define two initially-zero bits called left and right. If a=1, change right; if a=0, change left. Exactly one operation must happen. A non-destructive test of a makes the choice; a transparent merge later reunites the control routes. The two result bits are observations of retained state, not hidden flags in the simulator.')
tbl(['a','left after','right after'],[[0,1,0],[1,0,1]],None,11,26)
block('PREDICT','With a=0, the zero successor differs from the one successor. Which output changes? Can the other output be overwritten by the branch merge?')
finish()
execpage('if','07','IF','The actual test is I0. Its zero successor is I1, whose TGL targets left (bit 1); its one successor is I3, whose TGL targets right (bit 2). Both continue to I2, HALT. This is a control-flow graph with two paths and one reconvergence.')

start('08 / TWO-BIT ADDER','What is a two-bit adder?','Add any two integers between 0 and 3.')
p('A two-bit word has a low digit of weight one and a high digit of weight two. Two two-bit inputs have sixteen combinations; their sum may require three bits. For example, 3+3=6, written 110 in binary.')
tbl(['A','B','A+B'],[['10 (2)','11 (3)','101 (5)'],['11 (3)','11 (3)','110 (6)']],None,10.5,23)
h('A surprising implementation')
p('Rather than build a combinational adder tree, we will transfer units from B to A. If B is nonzero, decrease it by one, increase A by one and return to the test. The sum A+B does not change during a complete transfer. Once B is zero, A equals the original sum.')
diagram_chain([('Test B','zero?'),('B decreases','one unit'),('A increases','one unit')])
p('Our actual MarbleC compiler supports u4 and u8, so the example reserves two four-bit words. Its inputs are two-bit numbers; its maximum result, 6, fits in four bits. This is a programmable implementation, distinct from the earlier dedicated five-rocker adder.',11.4,16)
tbl(['completed transfers','A','B','A+B'],[[0,2,3,5],[1,3,2,5],[2,4,1,5],[3,5,0,5]],None,10,23)
block('PREDICT','Run A=3 and B=2. What are the values after the first transfer? At what point can you read the final answer?')
finish()
execpage('adder','08','Adder','I0–I3 inspect B. I5–I8 decrement it; I9–I12 increment A. The last successor returns to I0. At the final boundary B=0; the original B is consumed.',None)

start('08 / TWO-BIT ADDER · GEOMETRY','Two ways to build the same function')
p('The previous page follows the programmable bit machine. It is useful because the very same compiler accepts the later counter programs. A much smaller circuit performs addition directly: a two-rocker B bank, a three-rocker sum bank, a path from successful decrement to increment, and a return path.')
pic('parts.png',220,'Dedicated two-bit-input adder model, 208 modeled parts. The five retained data rockers implement the arithmetic; tracks and lifts connect them. This is a distinct circuit from the compiled CPU, not its physical view.')
pic('bank-dec-annotated.png',123,'A detailed model view of the decrement bank: B0 borrows into B1. Call completion is an output boundary, not a rail teleportation.')
p('This is why one cannot estimate physical size simply from a Marbly instruction count. A specialized circuit and a general processor implement the same mathematical function in different ways. Both still owe a physical realization. To claim stock realization, every port must mate, every path must be supported, every elevation gain must be an explicit lift, and every local contact must be independently measured.',10.7,15)
finish()

start('09 / JUMP','What is a jump?')
p('An instruction’s successor does not need to be the next printed line. An unconditional jump specifies a different instruction entry. In the ideal machine the marble itself is the program counter: it is located at the current instruction boundary. Moving it to another boundary changes where computation continues.')
top=y-6; xs=[M+58,M+185,M+311,M+437]
for i,x in enumerate(xs):box(x,top-52,99,46,'I'+str(i),['JMP I2','TGL x','JMP I3','HALT'][i],light if i==1 else pale)
path([(xs[0],top-29),(xs[0],top-13),(xs[2],top-13),(xs[2],top-29)],orange)
arr(xs[2]+50,top-52,xs[3]-50,top-52,orange)
center('I1 is never visited',xs[1],top-91,10,'Bold',muted);y=top-113
p('In a dedicated wired program, this can be a fixed transport from the jumping instruction to its destination. In the stored-program bit CPU, however, the destination is encoded in the instruction’s ROM bits. The marble traverses the decoder, which reads and restores those bits and reaches the selected entry. The execution log therefore contains real switch visits even when no program data changes.')
block('PREDICT','If the program starts with x=0, will it flip x? What would happen if I0 instead jumped to I1?')
p('MarbleC in this implementation has structured loops and conditions, but no goto syntax. We introduce JMP directly in Marbly. In other chapters, the compiler selects the related successor labels when lowering structured programs. We do not pretend a source feature exists that has not yet been implemented.')
finish()
execpage('jump','09','Jump','I0 selects I2 rather than I1. I2 selects I3. I1, whose TGL would flip x, is never reached; x remains 1 in the demonstrated run. On this CPU a jump requires a traversal of ROM and decoder switches, not merely changing a software integer PC.')

start('10 / INC','What is an increment?','Carry is a path rather than a separate operation.')
p('Adding one to a binary number begins at the least significant bit. If that bit is zero, change it to one and stop. If it is one, change it to zero and carry the increment to the next bit. Repeat until a zero is encountered or the finite word runs out.')
ripple()
tbl(['start','visited digits (old value)','finish'],[['0010 = 2','0','0011 = 3'],['0011 = 3','1, 1, 0','0100 = 4'],['1111 = 15','1, 1, 1, 1','0000; wrap']], [CW*.31,CW*.38,CW*.31],10,26)
p('Consider a number with k trailing ones followed by a zero. Those k ones together contribute 2<super>k</super>−1. Clearing them and setting the following digit contributes +2<super>k</super>. The difference is exactly one; all higher digits are unchanged. This is the usual ripple-carry proof, expressed here as a sequence of physical visits.')
p('In a finite four-bit word, 15 wraps to 0. The Marbly example deliberately has modular arithmetic. Later, an ideal unbounded counter-machine program must instead extend its bank, or signal capacity failure separately from HALT. The finite implementation is not an unbounded counter.')
block('PREDICT','Increment 0111. Which digits change? What is the resulting word?')
finish()
execpage('inc','10','INC','Every TGL instruction branches on the old bit. Old zero goes to I1 (done). Old one carries to the next TGL. I4 is the last bit and both destinations are I1: this is exactly modulo-16 increment. The exhibited input 3 crosses three successive bit writes before reaching HALT.')

start('11 / DECJZ','What is a DECJZ?','Decrement when nonzero; jump when zero.')
p('At this point we know how to test a bit, select a path, increment a word and repeat. A particularly powerful instruction combines a zero test with decrement. If the counter is positive, subtract one and take the nonzero successor. If it was zero, leave it unchanged and take the zero successor. The branch depends on the <i>old</i> number.')
tbl(['old n','new n','exit'],[[0,0,'zero'],[1,0,'nonzero'],[2,1,'nonzero'],[3,2,'nonzero']],None,11,25)
top=y-8;cx=M+CW/2
box(cx,top-30,166,43,'Is n zero?','read retained digits')
arr(cx-35,top-52,M+112,top-101);arr(cx+35,top-52,M+CW-112,top-101)
center('yes',M+112,top-83,9,'Text');center('no',M+CW-112,top-83,9,'Text')
box(M+112,top-123,177,43,'Zero successor','n stays zero')
box(M+CW-112,top-123,177,43,'Decrement','then nonzero successor')
y=top-158
p('A binary decrement borrows through trailing zeros, changing them to one, until the first old one becomes zero. As in increment, the value change is local: the lower bits gain 2<super>k</super>−1 while the first old one loses 2<super>k</super>. The net change is −1. If n was zero there is no such bit; therefore we must not blindly subtract.')
block('PREDICT','Should DECJZ from n=1 take the zero successor? Explain why the answer differs from n=0, even though both finish at zero.')
finish()
execpage('decjz','11','DECJZ','I0–I3 test n’s four bits. If each is zero, the marble reaches I4 and sets output flag z=1; it never enters the decrement path. If any is one, the executable program enters I6 and borrows through I9 as needed; z stays zero. In a program with separate continuations these two paths would enter the appropriate next instructions.')

start('11 / SHARED COUNTER','From DEC to conditional DEC','An independent repair continuation is still needed.')
p('Recall the two-bit bidirectional register in Part I. Its two permanent request entrances change the same logical number. INC and DEC leave through separate normal and wrap exits. We can now ask for ZERO or DECREMENTED rather than a wrapping subtraction.')
p('If the old number was positive, DEC’s normal exit already gives the required result. If it was zero, DEC wraps to all ones. A modular INC of that all-ones value restores zero, but if we simply connect the underflow to the ordinary INC entrance, both its regular overflow and the repair have the same exit. The lost-continuation problem reappears at this larger scale.')
diagram_chain([('DEC underflow','all ones'),('INC repair','returns to zero'),('Which exit?','overflow or ZERO')])
p('The direct DECJZ example earlier gives the repair its own Blind path. When both INC and DECJZ must share a fully reusable register, the additional access must itself preserve the caller. The formal construction uses explicit caller-return components and paired switches, never an invisible reset. The fixed-interpreter proof uses a direct tape construction rather than relying on this illustrative counter alone.')
block('BEFORE CLAIMING UNIVERSALITY','Both instructions must operate on the same extensible storage, with correct continuations, no hidden reset, and distinct capacity and HALT outcomes. A bounded shared INC/DEC circuit is not yet a universal machine.')
finish()

start('12 / UNIVERSALITY','A tiny instruction set, a big result')
p('A counter machine has a finite list of labeled instructions and nonnegative integer counters. An instruction either increments a specified counter and continues, conditionally decrements it with two continuations, jumps unconditionally, or halts. Real machines have finite capacity; the mathematical model allows counters to grow without bound.')
p('Minsky showed that two unbounded counters with increment and conditional decrement are sufficient to simulate arbitrary Turing computations. This is not an obvious consequence of Boolean completeness. The important observation is that natural numbers can encode other finite information, and the control can transform this encoding using loops.')
h('A small example')
p('Pack three virtual counters x, y and z into R=2<super>x</super>3<super>y</super>5<super>z</super>. Unique prime factorization recovers the three values. Incrementing virtual x means multiplying R by two. Testing x=0 means checking whether R is odd. Decrementing positive x means dividing R by two.')
p('With one scratch counter S initially zero, multiplication by two is a simple sequence of DECJZ instructions on R and two INC instructions on S. Then transfer S back into R. Division similarly transfers groups of two, while the finite control records the remainder. If the remainder is nonzero, restore the original number rather than losing it. These are slow but effective programs using only the two counters.')
block('WHAT THIS ESTABLISHES','If an extensible mechanical machine correctly implements INC and DECJZ over shared storage for every completed call, it can implement the counter-machine simulation. The finite machine examples in this course test the instructions; they do not alone prove unbounded universality.')
p('Source: M. L. Minsky, <link href="https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf">Computation: Finite and Infinite Machines</link> (1967), §14.1. The UMC research proofs use direct binary tape simulation and a fixed tag interpreter instead; the counter argument is an explanatory route to the classical theorem.',10.8,15)
finish()

start('12 / UNIVERSALITY','The proof obligation is composition')
p('A proof of mechanical universality is not a large list of gate simulations. We must establish a relation between configurations of a universal symbolic machine and configurations of the mechanical model. One completed symbolic instruction must correspond to a finite mechanical traversal. At its public boundary, the decoded data, successor and ready-state invariant must all match.')
diagram_chain([('Symbolic step','(p, memory)'),('Mechanical run','finite contacts'),('Next boundary','same result')])
p('Suppose the relation is true initially and is preserved by every legal instruction. Induct on the number of completed instructions: the initial match is the base case; the local simulation supplies each inductive step. This is the usual move in compiler correctness and machine simulation proofs.')
h('The unbounded-memory qualification')
p('For every finite run of a Turing machine or an unbounded counter machine, only finitely much memory is used. An extensible construction must be able to provide a large enough region, uniformly and with correct boundary contracts. A finite board cannot itself have infinitely many states. Overflows, exhausted supplies and mechanical faults must not be identified with successful termination.')
h('What UMC adds')
p('Our shared-switch proof replaces the abstract two-entrance device by the seven-device shared-switch component under stated mechanical contracts. The two meetings ensure that the write is done before continuation, and independent phase levers restore readiness. The direct-read lower-bound result shows why removing one phase lever cannot work for every admitted order in that restricted architecture. The fixed interpreter is a separate stronger quantifier: one finite transition table coupled to extensible data, rather than a different circuit for every source program.')
block('THE SCIENTIFIC CLAIM','Conditional universality of the modeled vocabulary, not unqualified universality of a stock toy. See the original <link href="https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/marble-rush-fun-edition/FUN.tex">FUN manuscript</link> and the pinned <link href="https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality/UMC-Universality.tex">universality proof manuscript</link> for the complete constructions and their scopes.')
finish()


start('13 / STACK','A component can be a program','The compiler chain produces implementations, not answers.')
p('At the start of this course we connected two rails. At the end we can regard a whole machine as one composite component. Its entrances include instruction entries; its observable effects include retained memory changes and exits. Here input values are loaded initially; an interactive machine needs a separately specified input interface. The details are recursively expanded below that interface.')
tbl(['layer','representation','what executes'],[['MarbleC','source statements','source semantics'],['Marbly','instruction program','TEST, TGL, JMP, HALT'],['MarbleCore','hardware blocks','decoder and shared storage'],['UMC-IR','switches and wires','one ideal visit at a time'],['VTech-Net','device components','barrel, sorter, rocker'],['VTech-Geom','physical assembly','tracks, gravity, lifts']],[115,157,CW-272],9.5,26)
p('In the course implementation, the Marbly compiler builds a bit-CPU with retained ROM and data, then exports its flat UMC-IR network. Every ideal switch has its own native shared-switch instance. The native interpreter acts on the same instance IDs and local states. A later geometry backend must place those device components with actual mechanical connections.')
h('Refinement is the contract')
p('To replace an abstract component by a more detailed one, compare their public state and exit after a completed traversal. The detailed implementation may take many contacts; it must return the same result and preserve readiness for the next call. This lets the proof for a larger composite use the local component’s theorem instead of repeating its internals.')
block('WHAT IS NOT YET PROVED','The chapter examples are tested through the logical native model. The complete C compiler, all higher-level hardware blocks, and stock-toy physical placement are different obligations. A successful logical run is not a measured physical run.')
finish()

start('13 / VERIFY','Follow an actual switch traversal')
p('We can look below a single Marbly instruction and replay the exact port graph. In the compiled switch network, a cursor is encoded by 2 times the site index plus 0 for Branch or 1 for Blind. Each site stores one internal bit x. Branch returns old x, Blind returns outlet 2; both complement it. The wire table selected by (site, outlet) gives the next cursor. This is the entire local execution rule.')
s=R['bit']['sample'];rows=[]
for i,e in enumerate(s['first'],1):
 rows.append([i,e['site'],'Branch' if e['entrance']=='S' else 'Blind',e['old'],e['bit'],e['out'],e['next']])
tbl(['visit','site','inlet','old x','new x','outlet','next cursor'],rows,[48,63,97,67,67,63,CW-405],9.1,23)
p('For the first row, the marble enters the Blind entrance of switch 25, with internal bit 1. Its new bit is 0, it leaves outlet 2, and the wire destination is cursor 48. Decode 48 as site 24 with Branch entrance. This predicts the second row. Repeating the rule reproduces the full 110-visit trace; after 94 visits the next instruction is I1.')
p('To make the proof honest, the simulator executes the switch rule using only its wire table and bit array. The high-level source is not in the executor. The VTech-Net interpreter independently executes barrel, sorter and rocker events; then an observation compares its retained store and each completed ideal crossing.')
block('TRY TO BREAK IT','Change a destination, or suppress a required write. All layers must no longer agree. This is a negative control: a simulator that still reports the expected output may have used an answer oracle.')
finish()

start('13 / VERIFY','What the evidence says')
p('The eleven demonstrations in this edition use a single class of fixed bit-CPU hardware, elaborated at the needed size, and the actual MarbleC-to-Marbly compiler except for the explicitly hand-written jump. Each source case was independently interpreted, assembled, executed as a UMC graph, and replayed in three native scheduler configurations. The direct Marbly jump starts at the assembly layer.')
tbl(['example','input cases','native runs','ideal visits, all cases'],[[r['id'],r['cases'],r['replays'],f"{r['crossCount']:,}"] for r in R.values()],[125,89,93,CW-307],10,22)
p('In total: 72 cases, 216 native replays, and 55,814 ideal switch visits across the input cases. These are fresh regression results, not a proof of the whole compiler for arbitrary programs. The formal shared-switch theorem is a separate Lean-checked result parameterized by the local model.')
block('WHERE THE CHAIN ENDS','The ideal graph and VTech-Net component executions are checked against each other. L0 physical placement and actual VTech stock component fit are not closed. A topology and a source-inspired static render cannot guarantee real-world movement. No physical trials were run for this edition.')
finish()
start('14 / ANSWERS','Check your predictions')
for title,t in [
('Bit','The first marble exits right and leaves right down; the second exits left and restores left down.'),
('Direct loop','Starting at 1, three flips give 0.'),
('Modulo four','00, 01, 10, 11, 00 at successive returns.'),
('Direct INC','10 becomes 11; only A is visited.'),
('Shared INC/DEC','INC from 11 wraps to 00 and overflows. DEC from 00 wraps to 11 and underflows; no wiring changes.'),
('Programmed loop','After two laps x=0, laps=0; the guard now selects HALT.'),
('NOT','a remains 1, y=0.'),
('AND','For 1,1 the visited assembly entries are I0, I2, I3, I1 (HALT). Both inputs stay 1 and y=1.'),
('OR','With a=0 the second test is required. b=1 gives y=1.'),
('NAND','For 1,1 neither test selects the output write; y remains 0.'),
('IF','Only left becomes 1. A merge transports control and does not change stored bits.'),
('Adder','(3,2) becomes (4,1) after one transfer. At B=0, A=5.'),
('Jump','The programmed jump skips I1, so x stays zero. Jumping to I1 would flip it to one.'),
('INC','0111 becomes 1000; all four bits change.'),
('DECJZ','A starting one is positive, so decrement and use the nonzero successor; an initial zero uses the zero successor.')]:
 p(f'<b>{title}.</b> {t}',11.3,16,7)
finish()
start('14 / READING','Sources and next steps')
p('<b>Direct predecessors.</b> N. Bickford, <link href="https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/">Marble Runs and Turing Machines</link> (2014); L. Pitt, <link href="https://arxiv.org/abs/2110.09343">Turing Tumble is Turing-Complete</link> (Theoretical Computer Science, 2023); H. Ani et al., <link href="https://erikdemaine.org/papers/GadgetsIO_TCS/">Trains, Games, and Complexity</link> (TCS, 2023).')
p('<b>Classical computation.</b> Minsky, <link href="https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf">Computation: Finite and Infinite Machines</link>, 1967. For the fixed interpreter, see Cocke and Minsky, <link href="https://research.ibm.com/publications/universality-of-tag-systems-with-p-2">Universality of tag systems with P=2</link>, JACM 11(1), 1964.')
p('<b>Our research.</b> <link href="https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/marble-rush-fun-edition/FUN.tex">Universal Computation in a Marble Run: Two Meetings at a Barrel</link>; <link href="https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality/UMC-Universality.tex">One Marble, Two Proofs</link>. The source manuscripts are version-pinned so the proof can be compared against the course.')
p('<b>Physical starting point.</b> VTech, <link href="https://www.vtechtoys.com/marblerush/tip-and-swirl-set-challenges">Marble Rush Tip & Swirl Gravity Challenge</link>, describes accumulation and tipping, but does not qualify the threshold or full reset for our protocol.',10.6,15)
h('Reproduce the course')
p('The companion source includes the four small direct circuits and their recorded native traces, the chapter program generators, an independent interpreter, a component index reconstructed from the actual device template, and a JSON record of the full flat wire and initial state arrays, every visited switch in the representative examples, instruction boundaries, and first native contacts. The generator runs each input through separately implemented executors and compares the complete retained state at each boundary. No source-level answer is passed into the UMC or VTech-Net executors.')
p('The book is intentionally not an engineering status report. Exact build provenance and regression receipts belong with the source bundle; the text explains what each experiment means.')
finish()
C.save();print('Wrote',page,'pages')
