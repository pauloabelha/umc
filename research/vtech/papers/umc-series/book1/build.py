from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor, white
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import ImageReader
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from math import atan2, cos,sin,pi
from pathlib import Path
D=Path(__file__).parent
for n,f in [('Text','/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),('Bold','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'),('Mono','/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf')]:pdfmetrics.registerFont(TTFont(n,f))
pdfmetrics.registerFontFamily('Text',normal='Text',bold='Bold',italic='Text',boldItalic='Bold')
pdfmetrics.registerFont(TTFont('Body','/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf'))
pdfmetrics.registerFont(TTFont('BodyBold','/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'))
pdfmetrics.registerFont(TTFont('BodyItalic','/usr/share/fonts/truetype/dejavu/DejaVuSerif-Italic.ttf'))
pdfmetrics.registerFontFamily('Body',normal='Body',bold='BodyBold',italic='BodyItalic',boldItalic='BodyBold')
pdfmetrics.registerFont(TTFont('Title','/usr/share/fonts/truetype/artifacts/inter/Inter_700Bold.ttf'))

W,H=A4; M=44; CW=W-2*M
ink=HexColor('#23382F'); green=HexColor('#355D4F'); muted=HexColor('#62746B'); clay=HexColor('#B55320'); amber=HexColor('#E9BA36'); light=HexColor('#F4F3EF'); pale=HexColor('#E8EFE5'); line=HexColor('#DADFD6'); blue=HexColor('#2768AE')
c=canvas.Canvas(str(D/'UMC-Book-1-The-Marble-Adder.pdf'),pagesize=A4);c.setTitle('Universal Marble Computer');c.setAuthor('Universal Marble Computer project');page=0;y=0;current_lesson=None
PREDICTIONS={'1': 'What is the largest sum of two inputs in 0…3?', '2': 'Which listed part changes a retained bit?', '3': 'Do two successive rails change the bit?', '4': 'If b starts at 0, which outlet does the third marble take?', '5': 'If A=1, which result rail does NOT select?', '6': 'If A=1, B=0, what are AND, OR, NAND and XOR?', '7': 'What sum and carry labels encode 1+1?', '8': 'What happens when you remove the powered return?', '9': 'Starting from b=1, what is b after three laps?', '10': 'Value 1, poses 10: which two exits are visited?', '10a': 'Which assembly can repeat without another release?', '11': 'What happens to B=2 during one successful decrement?', '12': 'Start S=3. Which three gates change pose?', '13': 'Why do the two banks use opposite carry and borrow exits?', '14': 'Which bank gets the marble after a successful decrement?', '15': 'If B1 leaves via its left outlet, where does the marble go?', '16': 'When 0+0 runs, is any sum rocker visited?', '17': 'For A=1, B=3, what holds after two complete transfers?', '18': 'What is the sum at visit 203, and why is it not the answer?', '19': 'If a rocker is selected in one view, what must the other show?', '20': 'Can the five-toggle adder add any two arbitrarily large integers?', '21': 'Why does the write-suppression test catch a route-only bug?'}
def text(s,x,yy,size=11,font='Text',col=ink):
 c.setFillColor(col);c.setFont(font,size);c.drawString(x,yy,s)
def para(s,size=12,leading=16.7,space=9,x=M,w=CW):
 global y
 sty=ParagraphStyle('p',fontName='Body',fontSize=size,leading=leading,textColor=ink,spaceAfter=0)
 p=Paragraph(s,sty);_,h=p.wrap(w,H);p.drawOn(c,x,y-h);y-=h+space
def h2(s):
 global y
 y-=5;text(s,M,y,15,'Bold',green);y-=17
def section(k,title,sub=None):
 global page,y,current_lesson
 current_lesson=(k.split(' / ')[0].lstrip('0') if k[:2].isdigit() else None)
 if k=='10 / CARRY IN THREE DIMENSIONS':current_lesson='10a'
 page+=1;c.setFillColor(white);c.rect(0,0,W,H,fill=1,stroke=0);text('UNIVERSAL MARBLE COMPUTER  /  BOOK ONE',M,H-33,9,'Bold',green);c.setStrokeColor(line);c.line(M,H-43,W-M,H-43);text(k,M,H-70,10,'Bold',clay)
 size=min(28,28*CW/pdfmetrics.stringWidth(title,'Bold',28));text(title,M,H-107,size,'Title',ink);y=H-128
 if sub:para(sub,11,15,13)
def footer():
 if y<59 and current_lesson in PREDICTIONS:
  # Use the margin only; never overlap body content.
  raise RuntimeError(f'page {page} no prediction space y={y}')
 if y<47:raise RuntimeError(f'page {page} overflow y={y}')
 if current_lesson in PREDICTIONS:
  text('PREDICT',M,61,9,'Bold',clay)
  sty=ParagraphStyle('prediction',fontName='Body',fontSize=9.5,leading=12,textColor=ink)
  p=Paragraph(PREDICTIONS[current_lesson],sty);_,h=p.wrap(CW-70,40);p.drawOn(c,M+70,66-h)
 c.setStrokeColor(line);c.line(M,39,W-M,39);text('UNIVERSAL MARBLE COMPUTER  ·  LOGICAL MODEL; STOCK FIT OPEN',M,25,8,'Bold',muted);c.setFillColor(muted);c.setFont('Mono',9);c.drawRightString(W-M,25,f'{page:02}');c.showPage()
def pic(f,maxh,cap=None):
 global y
 img=ImageReader(str(D/f));iw,ih=img.getSize();w=min(CW,maxh*iw/ih);h=w*ih/iw;c.drawImage(img,(W-w)/2,y-h,w,h,mask='auto');y-=h+8
 if cap:para(cap,9.5,13,10)
def callout(label,s):
 global y
 sty=ParagraphStyle('box',fontName='Body',fontSize=11.2,leading=15.5,textColor=ink);p=Paragraph(s,sty);_,h=p.wrap(CW-26,H)
 c.setFillColor(pale);c.roundRect(M,y-h-32,CW,h+30,8,fill=1,stroke=0);text(label,M+13,y-14,10,'Bold',green);p.drawOn(c,M+13,y-h-23);y-=h+43
def table(headers,rows,widths,fs=10,rh=25):
 global y
 x=M;c.setFillColor(green);c.roundRect(x,y-rh,CW,rh,4,fill=1,stroke=0)
 for j,h in enumerate(headers):text(h,x+8,y-rh+8,fs,'Bold',white);x+=widths[j]
 y-=rh
 for i,row in enumerate(rows):
  c.setFillColor(light if i%2==0 else white);c.rect(M,y-rh,CW,rh,fill=1,stroke=0);x=M
  for j,v in enumerate(row):text(str(v),x+8,y-rh+8,fs,'Text',ink);x+=widths[j]
  y-=rh
 y-=12
def arrow(x1,y1,x2,y2,col=green):
 c.setStrokeColor(col);c.setFillColor(col);c.setLineWidth(1.6);c.line(x1,y1,x2,y2);a=atan2(y2-y1,x2-x1);p=c.beginPath();p.moveTo(x2,y2);p.lineTo(x2-7*cos(a-.42),y2-7*sin(a-.42));p.lineTo(x2-7*cos(a+.42),y2-7*sin(a+.42));p.close();c.drawPath(p,fill=1,stroke=0)
def box(x,yy,w,h,a,b=None,fill=pale):
 c.setFillColor(fill);c.roundRect(x,yy,w,h,7,stroke=0,fill=1);c.setFillColor(ink);c.setFont('Bold',13);c.drawCentredString(x+w/2,yy+h-(18 if b else h/2+4),a)
 if b:c.setFont('Text',10);c.drawCentredString(x+w/2,yy+10,b)
def mono(s):
 global y
 for row in s.splitlines():text(row,M+12,y-11,11,'Mono');y-=16
 y-=12

# Cover and opening
page+=1
c.setFillColor(light);c.rect(0,0,W,H,fill=1,stroke=0)
text('BOOK ONE  /  THE MARBLE ADDER',M,H-55,10,'Bold',green)
text('Universal',M,H-145,53,'Title',ink)
text('Marble',M,H-210,53,'Title',ink)
text('Computer',M,H-275,53,'Title',ink)
# Original explanatory diagram: a marble meets a pivot, not a fabricated part.
cx=W/2; yy=H-421
c.setFillColor(amber);c.circle(cx,yy+92,15,fill=1,stroke=0)
c.setStrokeColor(green);c.setLineWidth(9);c.setLineCap(1);c.line(cx-98,yy-38,cx+98,yy+38)
c.setFillColor(green);p=c.beginPath();p.moveTo(cx,yy-1);p.lineTo(cx-32,yy-75);p.lineTo(cx+32,yy-75);p.close();c.drawPath(p,fill=1,stroke=0)
arrow(cx,yy+71,cx,yy+26,clay)
text('The marble adder',M,H-551,18,'Title',green)
y=H-582
para('A first course in mechanical computation. From one rocker to a five-toggle circuit that adds two numbers.',14,22,15)
para('<b>Reading contract.</b> For a curious reader who knows addition, multiplication and binary notation, but has not studied computer architecture. The parts are modeled; powered lifts are explicit. One circulating control marble here; the later shared-memory construction needs resident helper marbles. A stock toy assembly has not been qualified.',11,17,10)
text('DECEMBER 2026  ·  UMC RESEARCH PROJECT',M,58,10,'Bold',muted)
c.showPage()

section('PRELUDE / ONE BIT','The first experiment','Before a program, before an adder, there is one thing that can remember.')
pic('toggle-local-poses-v4.png',205,'A proposed rocker seen from its own inlet frame. Model views, not photographs of stock hardware.')
para('UMC is short for Universal Marble Computer. Picture a single pivoting fork. It can rest in two stable positions. Call them 0 and 1. A marble enters from above, tips the fork, rolls out on the newly lowered side, and leaves the fork in its new position. Gravity moves the marble; the fork stores the bit. A second marble will see a different fork even though it enters through exactly the same opening.')
table(['old physical pose','new pose','physical exit'],[['0 (left-down)','1 (right-down)','right'],['1 (right-down)','0 (left-down)','left']],[CW/3,CW/3,CW/3],10.5,27)
para('To predict a visit you need only the old pose and the incoming port. To check it you must observe both the outgoing port and the retained pose. A marble arriving at the expected exit without actually changing the fork is not a successful computation.')
callout('THE HONESTY RULE','Follow, predict and change. Remove a necessary track or suppress a bit write. The computation must then fail or produce a different result; a program that still announces the expected answer has bypassed its circuit.')
footer()

section('PRELUDE / HOW TO READ','From parts to theorems','We use the same three questions at every scale.')
para('<b>What is it made of?</b> Draw the inlets, exits and retained state. <b>What does a visit do?</b> State the transition with its starting conditions. <b>Why does it work?</b> Follow a marble, then prove that every legal starting state behaves the same way the specification says.')
table(['lessons','what you will make or understand'],[['1–4','parts, transport and one retained bit'],['5–7','Boolean decisions and the half-adder'],['8–10','feedback, memory and carry'],['11–15','decrement, increment, and their connections'],['16–21','execute, prove, and deliberately break the adder']],[104,CW-104],11,32)
para('Read this book with a pencil. Each lesson invites a prediction; the answers are at the back. The reader needs only arithmetic and binary place values. A proof here is an argument about the stated local rules. A model assembly is a particular drawing and executable arrangement of parts. A physical trial is an experiment with actual moving parts; we do not confuse the three.')
para('A directed connection diagram specifies which outlet goes to which inlet. It does not promise that a rail can actually fit. When a figure shows a three-dimensional arrangement, it is a model, not a photograph. The colored arrows in the schematic are the exact route choices.')
footer()

section('01 / THE QUESTION','Two numbers, five toggles, one marble','Two operands, one retained answer')
para('Can we add two small numbers using a marble run with electrically powered return lifts? We will let two inputs A and B range from 0 to 3. The answer can be as large as 6, so we need three bits to store it.')
para('We will derive the adder from rails, a one-bit toggle, route selection, feedback, and a binary counter. Each lesson separates the two-dimensional connection graph from the three-dimensional model. The final circuit is built from the rocker and transport rules, not from a numerical shortcut.')
pic('parts.png',225,'Opening figure. The current two-bit connected model, captured from the running model viewer. This is a source-inspired static geometry model, not a photograph or a stock-fit verified assembly.')
callout('WHAT WE WILL ESTABLISH','A short mathematical correctness proof for all 16 input pairs; an executable arrangement of modeled parts; and deliberate failure tests. The geometric model still needs physical qualification.')
para('Open the <link href="https://umc-mesfqrci0-pauloabelhas-projects.vercel.app/research/vtech/lab/collector-adder2.html" color="#355D4F"><b>interactive two-bit adder</b></link> alongside this paper. Select 2 + 3; use One leaf to follow the first visit. The route-only gates in Lessons 5–7 are a different prototype vocabulary, not hidden subcircuits of this adder.',11,15)
footer()

section('02 / LEAF COMPONENTS','What the marble run is made of','Parts, behavior, and model views')
pic('part-atlas.png',205,'Part atlas. Representative instances from the model, rendered as isolated orthographic 3D views. Counts are from the exact list of 208 modeled parts. Geometry and stock fidelity are not certified.')
para('<b>Syntax and state.</b> Five T-gates store the bits and select routes. M03 collectors receive the two possible incoming paths; T10 spirals continue the merged route. These collectors have no retained computational bit in this model.')
para('<b>Transport.</b> Straight pieces, curves and ramps carry the same marble, with no bit update. B01 channel blocks model explicit junctions rather than invented bare rail mates. The M09-inspired wheels model powered height recovery. Each wheel is counted separately; one convenient long shaft would not be a legitimate replacement.')
para('The source models use evidence from the Marble Rush manuals, but their dimensions are estimates. In particular the T-gate is a proposed one-input/two-output mechanism, not an identified, proven stock part. The 34 wheel instances supply modeled elevation gains, not measured lift reliability.')
callout('ENERGY IS NOT INFORMATION','A straight rail, a curve and a ramp each have one entry and one exit. The semantic transport contract is the identity on retained state. A powered wheel also has one entry and exit but consumes external energy. A collector has multiple inlets and one outlet. Feedback is a logical loop; physical recirculation needs externally supplied energy and valid connections. A graph proof cannot establish either stock fit or rigid-body motion.')
footer()

section('03 / WIRING','What a wire means','A port-to-port connection is more fundamental than a line on a drawing.')
para('A leaf component is an indivisible part at the chosen level of description. Its syntax names the inlets and outlets; its semantics describes what a marble arriving through an inlet does. A composite Component is constructed by joining compatible ports of its children. There is no requirement that two children be geometrically adjacent in the drawing: there must be an actual transport path between their ports.')
top=y-5
box(M+5,top-45,125,42,'Rail 1','in → out');box(M+180,top-45,125,42,'Rail 2','in → out')
arrow(M+130,top-24,M+180,top-24);arrow(M+305,top-24,M+440,top-24)
text('compose',M+10,top-69,10,'Bold',green)
box(M+5,top-118,300,40,'Transport','same marble, no retained state change')
arrow(M+305,top-98,M+440,top-98)
y=top-140
pic('lesson-two-tracks.png',145,'3D prototype: the actual two-track lesson, extracted from the model viewer. The joined rails carry one control marble; their connection is explicit in the circuit description.')
para('Abstractly, two rails in series can be replaced by one directed edge. This is contraction of stateless one-input/one-output vertices. We keep the original path for rendering, physical placement, delays, and energy accounting; the abstract edge does not authorize a jump across empty space.')
callout('WHAT CANNOT DISAPPEAR','Neither a branch nor a retained bit may be discarded by contraction. A merge is also an explicit junction; a powered lift is an explicit physical component even when its abstract transport is an identity.')
footer()

section('04 / A RETAINED BIT','A bit lives in the toggle','The new state is the output.')
para('The rocker has two settled poses. Let physical pose bit <b>b=0</b> mean the left end is down, and <b>b=1</b> mean the right end is down. L and R name the real local exit ports, viewed from the same direction in both figures. The marble enters through one inlet, strikes the raised side, tips it down and exits on that side.',11.5,16)
table(['old pose b','output o','new pose b′'],[['0 · left down','1 · R','1 · right down'],['1 · right down','0 · L','0 · left down']],[190,125,CW-315],11,25)
top=y-3;x1=M+110;x2=W-M-110
for x,old in [(x1,0),(x2,1)]:
 cy=top-37
 arrow(x,top,x,cy+13,clay);c.setFillColor(pale);c.circle(x,cy,17,fill=1,stroke=0);text('b='+str(old),x-12,cy-4,11,'Bold')
 arrow(x-12,cy-12,x-48,cy-41,clay if old==1 else muted);arrow(x+12,cy-12,x+48,cy-41,clay if old==0 else muted)
 text('L',x-56,cy-53,10,'Bold');text('R',x+42,cy-53,10,'Bold');text('old b='+str(old)+' → new b='+str(1-old),x-65,cy-70,9.5,'Bold',green)
y=top-116

para('<b>The local law:</b> b′ = 1−b; o = b′. Thus T(in,b) = (1−b, 1−b), where outputs 0 and 1 mean L and R. The output and the settled physical state are the same bit.',11.5,16,7)
callout('DO NOT CONFUSE POSE WITH OUTPUT','Before the marble arrives, the rocking piece holds b. After the visit it holds 1−b. The outlet number tells you that new pose. Both are observable. If the marble exits on the correct side but the rocker stays in its old pose, the next traversal will be wrong.')
footer()

section('05 / BOOLEAN ROUTING','NOT: label the two exits','First distinguish a read from a write.')
para('Let a preset selector have an input and two exits labelled 0 and 1. Its state A, either 0 or 1, determines the exit and does not change during a pass. For NOT, give the 0-route the result label 1 and the 1-route result label 0. No arithmetic operation happens in the marble; the labeling is the meaning of the physical output.')
top=y-10; cx=M+180
box(cx-64,top-45,128,37,'Select A','preset, no write')
arrow(cx,top+2,cx,top-8,clay)
arrow(cx-40,top-45,M+70,top-89);arrow(cx+40,top-45,M+305,top-89)
text('A=0',M+63,top-62,11,'Bold',muted);text('A=1',M+280,top-62,11,'Bold',muted)
box(M+17,top-128,106,35,'Y = 1',fill=pale);box(M+252,top-128,106,35,'Y = 0',fill=light)
y=top-145
table(['input A','output route Y','selector state after'],[['0','1','0'],['1','0','1']],[100,145,CW-245])
pic('lesson-not.png',140,'3D prototype, NOT lesson: the input routing, two result rails, merge and powered return track are rendered from the actual lesson circuit. Output is observed before the paths rejoin.')
callout('READ ≠ TOGGLE','The preset selectors used in this Boolean lesson do not flip. The retained T-gate in Lesson 4 does. Both can select a route; only the T-gate stores a new bit after a visit. Do not silently identify these two local rules.')
footer()

section('06 / BOOLEAN ROUTING','AND, OR and NAND','One decision tree, three different output meanings.')
para('For two preset input bits, first route on A, then route on B. The physical prototype has a selector for B on each of the two A branches. Both are preset to the same input B. This is not shared writable memory. Exactly one of four result rails is visited.')
top=y-5;cx=M+CW/2
box(cx-50,top-38,100,34,'A')
bx=[M+125,M+CW-125]
for i,x in enumerate(bx):
 arrow(cx+(-18 if i==0 else 18),top-38,x,top-76);text(str(i),cx+(-75 if i==0 else 62),top-54,10,'Bold',muted)
 box(x-48,top-112,96,35,'B'+str(i))
for i,x in enumerate(bx):
 for j,dx in enumerate([-57,57]):
  xx=x+dx;arrow(x,top-112,xx,top-148);box(xx-37,top-180,74,31,str(i)+str(j),fill=pale if i==j else light)
y=top-198
table(['A B','AND','OR','NAND','XOR'],[['00','0','0','1','0'],['01','0','1','1','1'],['10','0','1','1','1'],['11','1','1','0','0']],[92,104,104,104,CW-404],10.6,23)
pic('gate-strip.png',92,'Three 3D prototype configurations. AND, OR and NAND use the same branch topology; different output rail labels encode different truth tables. One marble visits one result rail.')
para('In conventional digital logic, NAND is functionally complete. That is a result about Boolean expressions, not by itself a proof of persistent memory, reusable mechanical components, or Turing universality. Here the selector tree implements the truth table of each gate by explicit routing.',11,15)
footer()

section('07 / BOOLEAN ROUTING','From truth tables to a half-adder','Two output bits describe the sum of two one-bit inputs.')
para('When A and B are each a single bit, their sum can be 0, 1 or 2. Write it as S + 2C, where S is the low bit (sum) and C is the high bit (carry). Then S = A XOR B and C = A AND B. Both bits must be exposed if we want to distinguish 0 from 2.')
table(['A','B','S = XOR','C = AND','decimal'],[['0','0','0','0','0'],['0','1','1','0','1'],['1','0','1','0','1'],['1','1','0','1','2']],[78,78,119,119,CW-394],10.8,24)
top=y-8
box(M+10,top-52,125,44,'XOR','preset A,B')
box(M+191,top-52,125,44,'AND','preset A,B')
arrow(M+135,top-30,M+191,top-30)
arrow(M+316,top-30,M+460,top-30)
text('S observed',M+15,top-70,10,'Bold',green);text('C observed',M+196,top-70,10,'Bold',green)
y=top-90
pic('lesson-half-adder.png',190,'3D half-adder prototype. The single marble visits the XOR module, is transported through a powered lift into the AND module, and returns. The two output values are observations of visited rails, not new retained register bits.')
para('This is the usual Boolean decomposition of a half-adder. Our final two-bit adder will use a different, especially economical construction. It does not instantiate this truth-table tree: it transfers units from B to a writable sum register. We need to understand feedback and retained state first.')
footer()

section('08 / FEEDBACK','A loop makes another visit possible','A logical return is an energy obligation in a gravity machine.')
para('A path need not finish at an exit. We may connect its output back to its input. In the abstract graph, this makes a directed cycle. In a real marble run, however, the marble loses height and dissipates energy. A powered lift must return it to a height from which the next traversal is possible.')
top=y-8
box(M+58,top-52,156,45,'Downhill track','state unchanged')
box(M+292,top-52,156,45,'Powered lift','energy supplied')
arrow(M+214,top-30,M+292,top-30)
c.setStrokeColor(green);c.setLineWidth(1.6);c.line(M+370,top-52,M+370,top-95);c.line(M+370,top-95,M+136,top-95);arrow(M+136,top-95,M+136,top-52)
text('same marble returns',M+178,top-111,10,'Bold',green)
y=top-128
pic('lesson-closed-loop.png',205,'3D closed-loop prototype from the circuit ladder. Its powered wheel and return path are part of the actual source layout. This is not a certified stock VTech arrangement.')
para('The elevator supplies energy, not an answer. The logic still follows the retained state and the declared connections. Connecting two circuits in series says what action comes next; feedback says how the next cycle begins. A repeatable computation needs both a rule for the next state and a way to execute it again.')
callout('STOPPING','A loop alone does not halt. To build a program, one route must leave the loop at the correct condition; a jam or an exhausted power supply is not a successful halt.')
footer()

section('09 / FEEDBACK WITH MEMORY','The one-bit loop','Now a repeated traversal changes the world.')
para('Insert one T-gate from Lesson 4 into a return loop. Merge both of its exit paths into the same return route. At the start of each lap its physical pose b is defined. The gate flips to b′=1−b and takes exit b′. The collector returns the token without changing b′.')
top=y-4
box(M+178,top-43,150,38,'T(b)','new b selects L or R')
arrow(M+253,top+2,M+253,top-5)
for x in [M+132,M+374]:
 arrow(M+253,top-43,x,top-72);c.setStrokeColor(green);c.line(x,top-72,x,top-105);c.line(x,top-105,M+253,top-105)
text('L',M+139,top-64,10,'Bold',muted);text('R',M+358,top-64,10,'Bold',muted)
box(M+192,top-145,122,35,'Merge')
arrow(M+253,top-105,M+253,top-110);arrow(M+253,top-145,M+253,top-172)
text('return via lift',M+265,top-166,10,'Bold',green)
c.setStrokeColor(green);c.line(M+253,top-172,M+55,top-172);c.line(M+55,top-172,M+55,top-22);arrow(M+55,top-22,M+178,top-22)
y=top-190
table(['completed laps','0','1','2','3','4'],[['retained bit','0','1','0','1','0']],[157,70,70,70,70,CW-437],10,25)
pic('lesson-toggle-loop.png',165,'3D one-bit loop prototype, from the same circuit ladder. Both directions return to the same leaf gate; the marble is not duplicated.')
para('The physical pose after n laps is b_initial XOR (n mod 2). A bit plus a repeatable traversal is already a counter modulo two. The exact physical prototype is separate from the adder model, but the local update rule is the same.')
footer()

section('10 / TWO BITS','The carry: how a counter grows','From 01 to 10, one marble changes two rockers.')
para('The physical pose is always b: 0 means left down and 1 means right down. To read the number stored by this particular circuit, count a lowered left end as one unit of its place value, and a lowered right end as zero. Thus each place contributes (1−b) times its weight. This is a decoding rule, not another stored bit. The right exit carries into the next place when a contribution changes from one to zero.')
top=y-5
box(M+55,top-46,135,40,'B0','weight 1')
box(M+270,top-46,135,40,'B1','weight 2')
arrow(M+190,top-23,M+270,top-23);text('R / carry',M+197,top-14,10,'Bold',muted)
arrow(M+122,top-46,M+122,top-83);arrow(M+337,top-46,M+337,top-83)
text('L / done',M+130,top-73,10,'Text',muted);text('L / done',M+345,top-73,10,'Text',muted)
arrow(M+405,top-23,M+CW,top-23,clay);text('wrap',M+437,top-14,10,'Bold',clay)
y=top-104
table(['value before','poses before','exits in order','poses after / value'],[['0','11','L','10 / 1'],['1','10','R, L','01 / 2'],['2','01','L','00 / 3'],['3','00','R, R','11 / 0 (wrap)']],[112,110,123,CW-345],10.4,24)
para('Try the second row. You begin with value 1, poses 10 (high place, low place). The low rocker becomes right-down; its right outlet leads to the high rocker. That rocker becomes left-down, and its left outlet finishes the operation. The final poses 01 read as 2. The separate physical-model views on the next page let you inspect the carry and return paths.')
footer()
section('10 / CARRY IN THREE DIMENSIONS','Carry and return','Two different modeled assemblies; the wiring graph explains the route.')
pic('lesson-two-bit-carry.png',220,'Open carry prototype. The red connecting curve is the carry path between the two rocker housings; the completed visit stops at its output.')
pic('lesson-two-bit-counter.png',230,'Closed counter prototype. Blue tracks carry the marble back; the modeled powered wheel lifts are explicit. A completed lap can repeat. This is not the same assembly as the open carry prototype.')
footer()
section('11 / A COMPOSITE COMPONENT','Decrement B','Two toggles, one entry, two kinds of exit.')
para('Let the low and high gates be named B0 and B1. Write b(B0) and b(B1) for their physical poses. Read B=(1−b(B0))+2(1−b(B1)). If the low gate’s pose is 0 (digit 1), it flips to pose 1 and exits R: the subtraction is finished. If its pose is 1 (digit 0), it flips to pose 0 and exits L: borrow from the next digit.')
para('Wire the <b>left</b> exit of B0 to the input of B1. Wire the <b>right</b> exits of both gates to the success continuation. If the high gate is also in pose 1 (digit 0), borrow runs out of digits; its left exit is the normal HALT boundary.')
top=y-8
x=M+100
box(x-53,top-44,106,37,'B0','low bit');arrow(x,top-44,x,top-76);text('L / borrow',x+9,top-63,10,'Text',muted)
box(x-53,top-113,106,37,'B1','high bit')
arrow(x+53,top-26,M+310,top-26);arrow(x+53,top-94,M+310,top-94);c.setStrokeColor(green);c.line(M+310,top-26,M+310,top-94);arrow(M+310,top-60,M+421,top-60)
text('R / done',x+65,top-18,10,'Text',muted);text('R / done',x+65,top-86,10,'Text',muted);text('DEC success',M+365,top-49,10,'Bold',green)
arrow(x,top-113,x,top-142,clay);text('L / HALT',x+9,top-138,10,'Bold',clay)
y=top-156
table(['B before','B1 B0 before','B1 B0 after','B after / exit'],[['0','11','00','3 / HALT'],['1','10','11','0 / success'],['2','01','10','1 / success'],['3','00','01','2 / success']],[100,126,125,CW-351],10.5,27)
para('The table is exhaustive. For B > 0, success leaves B−1. For B = 0, the marble leaves through HALT after flipping both poses to 0, so B becomes 3. <b>The final B is not a result; the sum register is.</b>')
callout('CHECK YOUR INTUITION','Starting from B=2, the poses are 01. The low rocker flips to 0 and exits L; the temporary poses are 00 (B=3). The high rocker flips to 1 and exits R: poses 10 (B=1). Read only the completed decrement.')
footer()

section('12 / THE MIRROR IMAGE','Increment S','Three toggles, the same local rule, different wiring.')
para('Name the sum gates S0, S1 and S2. Read S=(1−b(S0))+2(1−b(S1))+4(1−b(S2)). A pose 1 flips to 0 (digit 0→1) and exits L to finish. A pose 0 flips to 1 (digit 1→0) and exits R to carry. The <b>right</b> exit propagates carry; the <b>left</b> exit finishes.')
top=y-5; xs=[M+64,M+220,M+376]
for i,x in enumerate(xs):box(x-45,top-45,90,40,'S'+str(i),['weight 1','weight 2','weight 4'][i])
for i in range(2):arrow(xs[i]+45,top-24,xs[i+1]-45,top-24);text('R',xs[i]+65,top-16,10,'Bold',muted)
arrow(xs[2]+45,top-24,W-M,top-24,clay);text('fault',W-M-33,top-14,9,'Bold',clay)
for x in xs:arrow(x,top-45,x,top-80);text('L',x+7,top-67,10,'Text',muted)
c.setStrokeColor(green);c.line(xs[0],top-80,xs[2],top-80);arrow(xs[1],top-80,xs[1],top-102);text('increment complete → return',xs[1]-78,top-118,11,'Bold',green)
y=top-135
table(['S before','poses before','gate visits','poses after / S'],[['0','111','S0','110 / 1'],['1','110','S0, S1','101 / 2'],['3','100','S0, S1, S2','011 / 4'],['5','010','S0, S1','001 / 6'],['7','000','S0, S1, S2','111 / fault']],[94,112,152,CW-358],10.5,26)
para('The reason is the same as in every binary ripple-carry adder: consecutive low-order 1s are reset to zero, and the first higher 0 becomes 1. For S &lt; 7, exactly one increment completes. If all three decoded digits were 1 (poses 000), all three poses become 1 and the final right exit signals overflow.')
callout('THE NEXT STEP','We do not need a separate NAND circuit, a software counter or a clock. The marble is the carry signal. A return path takes it from the successful increment exit back to the first decrement gate.')
footer()



section('13 / THE ACTUAL ROCKER BANKS','Same rules, different connections','3D isolations from the two-bit adder itself.')
para('The previous two diagrams use identical leaf symbols, but select different exits to advance. Here are the exact corresponding 3D subassemblies, without the other branches. No part is moved or invented; its position and orientation are copied from the placed model.')
h2('DEC: B0 → wire0-0 → B1')
pic('bank-dec-annotated.png',178,'The two purple gate housings are joined by the red borrow curve. The left exit of B0 is connected to B1; their other exits are omitted from this isolated view. The initial state shown is B=0. Names B0 and B1 mean the two actual gate instances.')
h2('INC: S0 → wire2-0 → S1 → wire3-0 → S2')
pic('bank-inc-annotated.png',165,'Three purple gates and their two red carry curves. The initial value is S=3 (decoded 011). The poses are 100. Gates S0 and S1 flip to pose 1 and exit R; S2 flips to pose 0 and exits L.')
para('These are source-derived mesh silhouettes of the placed model. They show the two chains at their original relative transforms; they do not establish actual stock fit, clearances or physical traversability.')
footer()

section('14 / THE TWO-BIT ADDER','Five toggles, wired together','The exact connected routing graph of the dedicated adder.')
para('A and B are each in 0…3. Store A in S and B in B by counting left-down poses at the binary place weights. A successful decrement transfers one unit out of B; a successful increment transfers one unit into S. The graph links these two operations by feedback. The upper half is DEC, the lower half is INC.')
top=y-6
# Hand-routed port graph: exact topology, not spatial layout.
def linepath(points,col=green):
 c.setStrokeColor(col);c.setLineWidth(1.5)
 for (x1,y1),(x2,y2) in zip(points[:-2],points[1:-1]):c.line(x1,y1,x2,y2)
 arrow(*points[-2],*points[-1],col)
def label(s,x,y0):text(s,x,y0,9,'Bold',muted)
bx=M+116;dx=M+325;ix=M+105
box(bx-40,top-42,80,34,'B0')
box(bx-40,top-103,80,34,'B1')
box(dx-40,top-62,80,34,'dm0')
box(dx-40,top-114,80,34,'dm1')
arrow(bx,top+1,bx,top-8,clay);label('entry',bx+10,top-2)
arrow(bx,top-42,bx,top-69);label('L',bx+8,top-55)
linepath([(bx+40,top-25),(dx-62,top-25),(dx-62,top-39),(dx-40,top-39)]);label('R',bx+50,top-19)
linepath([(bx+40,top-86),(dx-78,top-86),(dx-78,top-52),(dx-40,top-52)]);label('R',bx+50,top-80)
arrow(bx,top-103,bx,top-129,clay);text('HALT (L)',bx-33,top-143,10,'Bold',clay)
arrow(dx,top-62,dx,top-80)
# INC arranged horizontally
sy=top-194;xs=[M+94,M+243,M+392]
for i,x in enumerate(xs):box(x-37,sy-34,74,32,'S'+str(i))
linepath([(dx,top-114),(dx,sy+17),(xs[0],sy+17),(xs[0],sy-2)])
for i in range(2):arrow(xs[i]+37,sy-18,xs[i+1]-37,sy-18);label('R',xs[i]+48,sy-12)
arrow(xs[2]+37,sy-18,M+CW,sy-18,clay);text('FAULT',M+CW-45,sy-8,9,'Bold',clay)
im0=M+170;im1=M+392;im2=M+282;my=sy-104
box(im0-38,my,76,31,'im0')
box(im1-38,my,76,31,'im1')
for i,x in enumerate(xs[:2]):
 linepath([(x,sy-34),(x,sy-52),(im0+(-15 if i==0 else 15),sy-52),(im0+(-15 if i==0 else 15),my+31)]);label('L',x+6,sy-44)
arrow(xs[2],sy-34,im1,my+31);label('L',xs[2]+8,sy-47)
box(im2-40,my-65,80,31,'im2')
for i,x in enumerate([im0,im1]):linepath([(x,my),(x,my-16),(im2+(-12 if i==0 else 12),my-16),(im2+(-12 if i==0 else 12),my-34)])
# exact return (left perimeter)
linepath([(im2,my-65),(im2,my-84),(M+12,my-84),(M+12,top+9),(bx,top+9),(bx,top+1)],clay)
text('return to B0',M+24,my-77,10,'Bold',clay)
y=my-94
para('Each B or S box is one retained T-gate. Each dm or im box names a collector pair (M03 + T10) in the model. Lines contract the intervening transport, including curves, rails, ramps and powered wheels. They do not represent teleportation. L/R refers to the actual exit and hence to the new physical pose, never the old pose.',10.7,14.5)
callout('NO GATE ARRAY HIDDEN HERE','The adder uses no hidden Boolean gate modules: only the DEC bank, INC bank, five merge pairs and a return path. The exact port table follows.')
footer()
section('15 / COMPOSITION','The complete circuit','A functional graph is not a physical floorplan.')
para('We can contract chains of stateless one-in/one-out transport leaves into directed edges. We cannot contract away a stateful toggle or forget a branch. The collectors below merge mutually exclusive routes; each is an M03-to-T10 pair in the placed model.')
table(['from (exit)','to (entry)','meaning'],[
['ENTRY','B0 / in','start'],['B0 / L','B1 / in','borrow'],['B0 / R','dm0 / L','decrement success'],['B1 / R','dm0 / R','decrement success'],['B1 / L','HALT','underflow'],['dm0 / out','dm1 / L','pass through'],['dm1 / out','S0 / in','start increment'],['S0 / R','S1 / in','carry'],['S1 / R','S2 / in','carry'],['S0 / L','im0 / L','increment success'],['S1 / L','im0 / R','increment success'],['S2 / L','im1 / L','increment success'],['S2 / R','FAULT','overflow'],['im0 / out','im2 / L','merge'],['im1 / out','im2 / R','merge'],['im2 / out','B0 / in','feedback']],[135,145,CW-280],10,21)
para('dm1 and im1 retain unused right inlets from the larger three-bit design; the model lists them as unused entry ports. Only the declared initial entry is legal for an adder run.',10.5,14)
callout('WHY MERGE IS SAFE HERE','Both DEC success paths require exactly the same next action, INC. All INC success paths require the same next action, DEC. Caller identity is not needed after the merge. A shared memory with different callers would need an additional return protocol.')
footer()


section('16 / THREE SMALL EXPERIMENTS','Predict the next visit','The same placed adder, not a second drawing or a different circuit.')
para('Before the longer proof, change only the initial poses and follow the first few useful events. These are exact traces from the 208-part model; each intervening transport event remains present in the assembly’s part list.')
h2('0 + 0: three visits')
top=y
box(M+8,top-47,120,40,'B0 / L','visit 1 · flips')
box(M+181,top-47,138,40,'wire0-0','visit 2 · curve')
box(M+374,top-47,124,40,'B1 / L','visit 3 · HALT')
arrow(M+128,top-27,M+181,top-27);arrow(M+319,top-27,M+374,top-27)
y=top-64
para('Nothing reaches S. The B poses change from 11 to 00 (decoded B wraps from 0 to 3), but S remains 0. This is why we must distinguish the retained result register from the scratch register.')
h2('0 + 1: the same entry, new state')
top=y
box(M+8,top-50,126,44,'B0 / R','1 · B=00')
box(M+198,top-50,126,44,'S0 / L','69 · S=001')
box(M+380,top-50,126,44,'B0 / L','127 · B=01')
arrow(M+134,top-28,M+198,top-28);arrow(M+324,top-28,M+380,top-28)
text('67 leaves',M+140,top-17,8,'Text',muted);text('57 leaves',M+327,top-17,8,'Text',muted)
y=top-65
para('The first leg includes ten model lift wheels; the return includes twelve. At the two entries to B0 the boundary pairs (S,B) are (0,1) and (1,0). The same marble and inlet now encounter different retained state. The second decrement underflows: HALT at visit 129.')
h2('3 + 1: the carry appears')
table(['visit','gate / old pose → exit','S after (digits)'],[['69','S0 / 0 → R','010'],['71','S1 / 0 → R','000'],['73','S2 / 1 → L','100']],[90,260,CW-350],10.5,25)
para('The 0+1 and 3+1 runs follow the very same ports through visit 68. They diverge because of the retained state of S0. Carry is visible in the trace rather than guessed from the final answer.',11,15)
footer()
section('17 / CORRECTNESS','Why the answer must be right','An invariant, a variant and a well-defined exit.')
para('Set the initial bits to S=A and B=B_init, where A and B_init range from 0 to 3. B_init denotes the original number B, not its low bit B0. At the entry of each new decrement cycle, after k completed transfers, we claim')
callout('LOOP INVARIANT','S = A + k, &nbsp;&nbsp; B = B_init − k, &nbsp;&nbsp; 0 ≤ k ≤ B_init.<br/>Equivalently, S + B = A + B_init at each cycle boundary.')
h2('Base case')
para('Before the first release, k=0. The input initialization establishes exactly S=A and B=B_init. No marble visit is needed for the base case.')
h2('Inductive step')
para('Assume the invariant holds and B>0. The decrement contract from Lesson 11 yields B−1 and reaches INC. Since k&lt;B_init, S=A+k≤5, so the increment contract from Lesson 12 completes with S+1≤6. The return route restores the entry of DEC without changing either bank. Thus k increases by one and the invariant holds again.')
h2('Termination and the exceptional last pass')
para('The nonnegative integer B strictly decreases at every successful cycle boundary. After exactly B_init transfers it is zero. The next DEC traverses both zero digits (poses 11), flips both poses to 0, exits HALT, and never visits the S bank. Hence S=A+B_init. INC overflow is unreachable on legal inputs. The sum invariant is only asserted on cycle boundaries before the last underflow; it need not hold during individual bit changes or after HALT.')
callout('THEOREM (IDEAL / MODEL SEMANTICS)','For every legal input pair, the five-toggle circuit terminates at its normal halt and the three retained output bits encode A+B. The argument uses the local toggle and routing laws plus termination of each finite transport chain. It is a mathematical proof of the model, not a claim about unmodified stock hardware.')
footer()

section('18 / EXECUTION RECEIPT','Follow 2 + 3','Actual recorded gate visits, not a simulated arithmetic shortcut.')
para('Initialize B=3 and S=2, giving physical poses 00 and 101 respectively. The full recorded run has <b>399 leaf visits and 70 M09-wheel visits</b>. This table shows every data-toggle event, preserving its actual ordinal. The omitted visits are named transport events in the complete event record; a gap in numbering is not a teleport.')
table(['visit','gate','exit','B digits','S digits','boundary'],[
['1','B0','R','10','010','DEC done'],['69','S0','L','10','011','INC done'],
['127','B0','L','11','011','borrow'],['129','B1','R','01','011','DEC done'],
['201','S0','R','01','010','carry'],['203','S1','R','01','000','carry'],['205','S2','L','01','100','INC done'],
['271','B0','R','00','100','DEC done'],['339','S0','L','00','101','INC done'],
['397','B0','L','01','101','borrow'],['399','B1','L','11','101','HALT']],[55,55,44,88,102,CW-344],10,18.5)
para('The columns B and S show decoded digits, not poses. At visit 203 the sum temporarily appears as 000 (poses 111). It would be wrong to publish this as an answer. The next gate establishes 100, and only then is that increment complete. Finally, visit 399 produces the underflow exit. Sum poses 010 decode to 101, decimal 5.')
h2('Try the other 15 input pairs')
table(['A \\ B','0','1','2','3'],[['0','0','1','2','3'],['1','1','2','3','4'],['2','2','3','4','5'],['3','3','4','5','6']],[CW-4*91,91,91,91,91],11,23)
para('The result is decoded from three retained poses at HALT. In a regression test, suppressing the S2 write at visit 205 preserved all 399 ordered route visits and the HALT, but changed the answer from 5 to 1. This isolates why retained state, not just marble motion, matters.',10.5,14)
footer()

section('19 / TWO VIEWS','One assembly, two renderings','Same IDs, same poses, same cursor; no separate cartoon circuit.')
pic('parts.png',218,'Part view. The actual placed-model part view before the first visit (2+3).')
pic('lattice.png',218,'Lattice view. Same camera and state, occupied coarse cells derived from those same model meshes. Sand cells denote overlapping ownership at modeled mates. The lattice is not a second layout.')
para('The geometric description provides a pose, port frame and model shape for each part. The model viewer draws the same stored part locations in both pictures. When the model advances, it highlights the active part and reads the retained pose of each rocker. The highlighted position identifies a model visit, not measured motion.',10.8,15)
footer()

section('20 / TWO IMPLEMENTATIONS','A circuit and a program','The same mathematical function can have different implementations.')
para('Imagine you are asked to add 2 and 3. The dedicated five-toggle circuit is a very good answer. It needs only enough memory for these numbers, and every wire is specialized for the transfer loop. To multiply instead, you would have to change the circuit.')
para('Another answer is to build a general small computer, and give it an addition program. Its internal arithmetic circuit, registers and instruction paths are built once. A program tells those circuits what to do. You would not expect the same sequence of marble visits as the five-toggle adder, even though both answers are 5.')
top=y-8
box(M+15,top-55,220,48,'Dedicated circuit','five rockers + connections')
box(M+280,top-55,220,48,'General computer','read instructions, operate on bits')
arrow(M+125,top-55,M+125,top-93)
arrow(M+390,top-55,M+390,top-93)
box(M+65,top-135,120,39,'result 5');box(M+330,top-135,120,39,'result 5')
y=top-155
para('These are two ways of doing addition. The dedicated one is what we have built and proved here. A general machine requires more kinds of instructions and reusable memory. That is the subject of Book Two.')
callout('PREDICT AND TEST','We need to compare the observable answer, completion, memory and state at declared boundaries, not merely that an animation moves or one example returns five.')
footer()

section('21 / EXPERIMENT','How to catch a shortcut','The most useful test is often a deliberate failure.')
para('Begin from 3+3. Predict the normal completed transfer states: (S,B) = (3,3), (4,2), (5,1), (6,0). The last underflow exits at HALT. The state of B is no longer the mathematical second operand.')
para('Now disconnect the carry connection from S1/right to S2/in. The initial increment cannot finish when the low two bits of S are both 1. The marble has no legal route to the high bit. The assembly validator must reject a missing connection; an execution that silently computes 6 has not executed the circuit.')
para('A separate failure can occur without changing the visited path. Suppressing the S2 write at the carry in the 2+3 example preserves the marble route and HALT, but changes the answer from 5 to 1. We therefore check the entire retained store as well as the path.')
h2('Same route, different result')
table(['run','all 399 model visits','sum poses','read sum'],[['normal','identical','010','5'],['high write suppressed','identical','110','1']],[145,154,110,CW-409],10.5,29)
para('The missing write changes only the high pose from left-down (0) to right-down (1). The marble still halts. This is why observing only the marble is not a sufficient test.')
callout('DISTINGUISH THREE KINDS OF EVIDENCE','A mathematical proof establishes a property of a model for all legal inputs. Executing the model checks implementation behavior. Experiments with hardware establish whether the assumptions of that model match a real device. None of the three substitutes for the others.')
footer()


ANSWERS=[('01', '6. Write 110 in ordinary binary; three places are needed.'), ('02', 'The rocker stores its old pose and flips it. Rails and the powered lift transport; a collector merges routes.'), ('03', 'No. Both transport edges preserve retained state.'), ('04', 'The sequence is right, left, right. The third marble leaves through right, with b=1.'), ('05', 'Result 0. NOT labels the input-1 rail as output-0.'), ('06', 'AND 0, OR 1, NAND 1, XOR 1.'), ('07', 'Sum 0 and carry 1. Their weighted reading is 0 + 2 = 2.'), ('08', 'Without a return, the marble cannot repeat the lap. That is a physical or routing failure, not a logical HALT.'), ('09', '0: 1 → 0 → 1 → 0.'), ('10', 'Right, then left. The poses 10 become 11 temporarily, then 01, which reads 2.'), ('10a', 'Only the closed counter has a return path. Both models still require physical qualification.'), ('11', 'Starting poses 01, the low place borrows via left, then the high place finishes via right; final poses 10 decode to 1.'), ('12', 'S0, S1 and S2. Starting poses 100, carry visits the first two right exits, then the third left exit; final poses 011 read 4.'), ('13', 'A right-down pose contributes zero. Increment carries when a contribution is lost; decrement borrows when a zero contribution becomes one.'), ('14', 'The increment bank. All successful decrement routes merge into its same entry.'), ('15', 'HALT: the underflow tells this particular adder that no more units remain to transfer.'), ('16', 'No. Both decrement gates borrow and the second leads to HALT; the sum stays zero.'), ('17', 'S=3, B=1 and S+B=4 at the next decrement entry.'), ('18', 'The temporary sum is 0. The high place has not yet received its carry.'), ('19', 'The same physical-model part ID and retained pose, rendered differently.'), ('20', 'No. It only has two input places and three output places. A larger circuit is needed for a larger input range.'), ('21', 'The marble takes the same 399 visits and halts, but the high pose remains wrong; the sum reads 1 rather than 5.')]

section('AFTERWORD / WHAT WE KNOW','One complete idea','We can add without electronics doing the arithmetic.')
para('We have proved a five-rocker arithmetic circuit in a specified model. Each success is a consequence of a visit and a retained change. It is still not a general programmable computer. To get there we need a way for more than one operation to use the same bit, while retaining which route should be taken afterwards.')
para('Book Two begins with that question. It introduces a shared switch once, explains a room with a resident helper marble, develops increment and conditional decrement, and then gives the direct universality proof. The separate technical report explains the fixed interpreter and compiler chain with full replay tables.')
callout('PHYSICAL STATUS','The proposed rocker and its pose law are the next decisive hardware qualification task. Rendered geometry and model tests establish neither that it is a stock Marble Rush component nor that its connections work reliably. A photograph or video of a successful real experiment is evidence only when the test, starting poses and outcomes are recorded.')
footer()
for begin,end in [(0,8),(8,15),(15,len(ANSWERS))]:
 section('ANSWERS / PENCIL WORK',f'Check your predictions ({ANSWERS[begin][0]}–{ANSWERS[end-1][0]})','Compare the state, the visited route and the declared endpoint.')
 for name,answer in ANSWERS[begin:end]:
  h2('Lesson '+name);para(answer,11.6,16,10)
 footer()
c.save()
print('wrote',page,'pages')
