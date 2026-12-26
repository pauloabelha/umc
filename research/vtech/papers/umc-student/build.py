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
c=canvas.Canvas(str(D/'Universal-Marble-Computer.pdf'),pagesize=A4);c.setTitle('Universal Marble Computer');c.setAuthor('Universal Marble Computer project');page=0;y=0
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
 global page,y
 page+=1;c.setFillColor(white);c.rect(0,0,W,H,fill=1,stroke=0);text('UNIVERSAL MARBLE COMPUTER  /  STUDENT EDITION',M,H-33,9,'Bold',green);c.setStrokeColor(line);c.line(M,H-43,W-M,H-43);text(k,M,H-70,10,'Bold',clay)
 size=min(28,28*CW/pdfmetrics.stringWidth(title,'Bold',28));text(title,M,H-107,size,'Title',ink);y=H-128
 if sub:para(sub,11,15,13)
def footer():
 if y<47:raise RuntimeError(f'page {page} overflow y={y}')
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
text('STUDENT EDITION  /  FROM ONE BIT TO A COMPUTER',M,H-55,10,'Bold',green)
text('Universal',M,H-145,53,'Title',ink)
text('Marble',M,H-210,53,'Title',ink)
text('Computer',M,H-275,53,'Title',ink)
# Original explanatory diagram: a marble meets a pivot, not a fabricated part.
cx=W/2; yy=H-421
c.setFillColor(amber);c.circle(cx,yy+92,15,fill=1,stroke=0)
c.setStrokeColor(green);c.setLineWidth(9);c.setLineCap(1);c.line(cx-98,yy-38,cx+98,yy+38)
c.setFillColor(green);p=c.beginPath();p.moveTo(cx,yy-1);p.lineTo(cx-32,yy-75);p.lineTo(cx+32,yy-75);p.close();c.drawPath(p,fill=1,stroke=0)
arrow(cx,yy+71,cx,yy+26,clay)
text('A bit retained in a mechanism.',M,H-551,18,'Title',green)
y=H-582
para('An illustrated course in mechanical computation: gates, memory, feedback, two universality proofs, and a verified compiler stack.',14,22,15)
para('<b>Reading contract.</b> The marble is an ideal token unless a diagram explicitly identifies a particular physical model. The toy-inspired component laws are conditional; an unmodified VTech assembly has not been qualified.',11,17,10)
text('DECEMBER 2026  ·  UMC RESEARCH PROJECT',M,58,10,'Bold',muted)
c.showPage()

section('PRELUDE / ONE BIT','The first experiment','Before a program, before an adder, there is one thing that can remember.')
pic('toggle-local-poses-v4.png',205,'Two source-derived rocker poses. These are drawings of a proposed part, not photographs of a qualified stock mechanism.')
para('UMC is short for Universal Marble Computer. Picture a single pivoting fork. It can rest in two stable positions. Call them 0 and 1. A marble enters from above, tips the fork, rolls out on the newly lowered side, and leaves the fork in its new position. Gravity moves the marble; the fork stores the bit. A second marble will see a different fork even though it enters through exactly the same opening.')
table(['old physical pose','new pose','physical exit'],[['0 (left-down)','1 (right-down)','right'],['1 (right-down)','0 (left-down)','left']],[CW/3,CW/3,CW/3],10.5,27)
para('To predict a visit you need only the old pose and the incoming port. To check it you must observe both the outgoing port and the retained pose. A marble arriving at the expected exit without actually changing the fork is not a successful computation.')
callout('THE HONESTY RULE','Follow, predict and change. Remove a necessary track or suppress a bit write. The computation must then fail or produce a different result; a program that still announces the expected answer has bypassed its circuit.')
footer()

section('PRELUDE / HOW TO READ','From parts to theorems','We use the same three questions at every scale.')
para('<b>What is it made of?</b> Draw the inlets, exits and retained state. <b>What does a visit do?</b> State the transition with its starting conditions. <b>Why does it work?</b> Follow a marble, then prove that every legal starting state behaves the same way the specification says.')
table(['part','lessons','what you will make or understand'],[['I','1–10','tracks, retained bit, Boolean gates, loop, counter'],['II','11–21','decrement, increment, a two-bit adder'],['III','22–29','shared memory, DECJZ, Minsky counters'],['IV','30–44','obstruction, barrel, universality and prior art'],['V','45–52','MarbleC, Marbly, UMC, VTech and verification'],['Appendix','A–D','complete bit trace, wire table, proof details']],[85,90,CW-175],10,32)
para('The diagrams are either a <b>port graph</b> (which outlet connects to which inlet), or a rendered <b>model assembly</b>. In the former, a line specifies a connection but not its geometric realization. The latter gives explicit parts and model coordinates but cannot establish stock fit or physical reliability without measurements.')
para('Every chapter depends only on ideas already introduced. When a familiar move also occurs in conventional computer science, we will name it. Follow the worked numerical examples with a pencil. The theoretical proof will come from the local behavior, rather than from the phrase “Turing-complete”.')
footer()

section('01 / THE QUESTION','Two numbers, five toggles, one marble','A student companion to the UMC project · from addition to universality')
para('Can we add two small numbers using nothing but a marble run? We will let two inputs A and B range from 0 to 3. The answer can be as large as 6, so we need three bits to store it.')
para('We will derive the adder from rails, a one-bit toggle, route selection, feedback, and a binary counter. Then we extend the ideas to INC, DECJZ, and Minsky’s two-counter machines. Each lesson separates the two-dimensional connection graph from the three-dimensional model. The final circuit is built from the same local rules, not from a numerical shortcut.')
pic('parts.png',225,'Opening figure. The current two-bit connected model, captured from the running UMC-View. This is a source-inspired static geometry model, not a photograph or a stock-fit verified assembly.')
callout('WHAT WE WILL ESTABLISH','A short mathematical correctness proof for all 16 input pairs; an exact, executable placed-component model; and a transparent distinction between the verified computer stack and this smaller direct circuit. The geometric model still needs physical qualification.')
para('Open the <link href="https://umc-mesfqrci0-pauloabelhas-projects.vercel.app/research/vtech/lab/collector-adder2.html" color="#355D4F"><b>interactive two-bit adder</b></link> alongside this paper. Select 2 + 3; use One leaf to follow the first visit. The route-only gates in Lessons 5–7 are a different prototype vocabulary, not hidden subcircuits of this adder.',11,15)
footer()

section('02 / LEAF COMPONENTS','What the marble run is made of','Syntax • semantics • 2D and 3D')
pic('part-atlas.png',205,'Part atlas. Representative instances from the model, rendered as isolated orthographic 3D views. Counts are from the exact 208-leaf manifest. Geometry and stock fidelity are not certified.')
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
pic('lesson-two-tracks.png',145,'3D prototype: the actual two-track lesson, extracted from UMC-View. The joined rails carry one control marble; their connection is explicit in the source circuit.')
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
pic('toggle-local-poses-v4.png',126,'Cutaway from the actual adder gate geometry, rotated into its own port frame. The rocker is shown in both starting poses, with named exits. The custom prototype follows this local law in tested collision runs; stock VTech identity and fit remain open.')
para('<b>The local law:</b> b′ = 1−b; o = b′. Thus T(in,b) = (1−b, 1−b), where outputs 0 and 1 mean L and R. The output and the settled physical state are the same bit.',11.5,16,7)
callout('THE LEAN BRIDGE','Relay.lean already defines this exact law as flip. PoseEncoding.lean checks its equivalence with the compiler’s older coordinate q=1−b, including sequences of shared calls. The old code “left” means next exit L, not left-down. Here b is the physical state; the existing arithmetic digit is d=1−b. Wiring stays unchanged.')
footer()

section('05 / BOOLEAN ROUTING','NOT: label the two exits','First distinguish a read from a write.')
para('Let a preset selector have an input and two exits labelled 0 and 1. Its state A ∈ {0,1} determines the exit and does not change during a pass. For NOT, give the 0-route the result label 1 and the 1-route result label 0. No arithmetic operation happens in the marble; the labeling is the meaning of the physical output.')
top=y-10; cx=M+180
box(cx-64,top-45,128,37,'Select A','preset, no write')
arrow(cx,top+2,cx,top-8,clay)
arrow(cx-40,top-45,M+70,top-89);arrow(cx+40,top-45,M+305,top-89)
text('A=0',M+92,top-73,11,'Bold',muted);text('A=1',M+265,top-73,11,'Bold',muted)
box(M+17,top-128,106,35,'Y = 1',fill=pale);box(M+252,top-128,106,35,'Y = 0',fill=light)
y=top-145
table(['input A','output route Y','selector state after'],[['0','1','0'],['1','0','1']],[100,145,CW-245])
pic('lesson-not.png',170,'3D prototype, NOT lesson: the input routing, two result rails, merge and powered return track are rendered from the actual lesson circuit. Output is observed before the paths rejoin.')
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
pic('gate-strip.png',105,'Three 3D prototype configurations. AND, OR and NAND use the same branch topology; different output rail labels encode different truth tables. One marble visits one result rail.')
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
pic('lesson-half-adder.png',205,'3D half-adder prototype. The single marble visits the XOR module, is transported through a powered lift into the AND module, and returns. The two output values are observations of visited rails, not new retained register bits.')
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
para('A second digit is worth twice as much as the first. We could assign ordinary binary weights directly to pose bits b; then carry would use exit 0 (L). Our existing circuit instead wires exit 1 (R) to carry, so it stores the complemented digit d=1−b. A pose 1 encodes digit 0, and pose 0 encodes digit 1. When d flips from 1 to 0, carry adds two to compensate for losing one. The net change is +1.')
top=y-5
box(M+55,top-46,135,40,'b₀','weight 1')
box(M+270,top-46,135,40,'b₁','weight 2')
arrow(M+190,top-23,M+270,top-23);text('R / carry',M+197,top-14,10,'Bold',muted)
arrow(M+122,top-46,M+122,top-83);arrow(M+337,top-46,M+337,top-83)
text('L / done',M+130,top-73,10,'Text',muted);text('L / done',M+345,top-73,10,'Text',muted)
arrow(M+405,top-23,M+CW,top-23,clay);text('wrap',M+437,top-14,10,'Bold',clay)
y=top-104
table(['value before','poses before','exits in order','poses after / value'],[['0','11','L','10 / 1'],['1','10','R, L','01 / 2'],['2','01','L','00 / 3'],['3','00','R, R','11 / 0 (wrap)']],[112,110,123,CW-345],10.4,24)
pic('lesson-two-bit-carry.png',110,'3D open two-bit carry prototype. The 01 → 10 demonstration ends at its output.')
pic('lesson-two-bit-counter.png',105,'3D closed counter prototype: a separate source assembly with four powered wheel lifts and explicit return. Its result is a modulo-four counter, not the final adder.')
footer()
section('11 / A COMPOSITE COMPONENT','Decrement B','Two toggles, one entry, two kinds of exit.')
para('Let the two gates named b₀ and b₁ have physical poses b₀,b₁; decode B=(1−b₀)+2(1−b₁). If the low gate’s pose is 0 (digit 1), it flips to pose 1 and exits R: the subtraction is finished. If its pose is 1 (digit 0), it flips to pose 0 and exits L: borrow from the next digit.')
para('Wire the <b>left</b> exit of b₀ to the input of b₁. Wire the <b>right</b> exits of both gates to the success continuation. If the high gate is also in pose 1 (digit 0), borrow runs out of digits; its left exit is the normal HALT boundary.')
top=y-8
x=M+100
box(x-53,top-44,106,37,'b₀','low bit');arrow(x,top-44,x,top-76);text('L / borrow',x+9,top-63,10,'Text',muted)
box(x-53,top-113,106,37,'b₁','high bit')
arrow(x+53,top-26,M+310,top-26);arrow(x+53,top-94,M+310,top-94);c.setStrokeColor(green);c.line(M+310,top-26,M+310,top-94);arrow(M+310,top-60,M+421,top-60)
text('R / done',x+65,top-18,10,'Text',muted);text('R / done',x+65,top-86,10,'Text',muted);text('DEC success',M+365,top-49,10,'Bold',green)
arrow(x,top-113,x,top-142,clay);text('L / HALT',x+9,top-138,10,'Bold',clay)
y=top-156
table(['B before','b₁b₀ before','b₁b₀ after','B after / exit'],[['0','11','00','3 / HALT'],['1','10','11','0 / success'],['2','01','10','1 / success'],['3','00','01','2 / success']],[100,126,125,CW-351],10.5,27)
para('The table is exhaustive. For B > 0, success leaves B−1. For B = 0, the marble leaves through HALT after flipping both poses to 0, so B becomes 3. <b>The final B is not a result; the sum register is.</b>')
callout('CHECK YOUR INTUITION','Starting from B=2, the poses are 01. The low rocker flips to 0 and exits L; the temporary poses are 00 (B=3). The high rocker flips to 1 and exits R: poses 10 (B=1). Read only the completed decrement.')
footer()

section('12 / THE MIRROR IMAGE','Increment S','Three toggles, the same local rule, different wiring.')
para('Let S=(1−s₀)+2(1−s₁)+4(1−s₂), where sᵢ is the pose of gate sᵢ. A pose 1 flips to 0 (digit 0→1) and exits L to finish. A pose 0 flips to 1 (digit 1→0) and exits R to carry. The <b>right</b> exit propagates carry; the <b>left</b> exit finishes.')
top=y-5; xs=[M+64,M+220,M+376]
for i,x in enumerate(xs):box(x-45,top-45,90,40,'s'+str(i),['weight 1','weight 2','weight 4'][i])
for i in range(2):arrow(xs[i]+45,top-24,xs[i+1]-45,top-24);text('R',xs[i]+65,top-16,10,'Bold',muted)
arrow(xs[2]+45,top-24,W-M,top-24,clay);text('fault',W-M-33,top-14,9,'Bold',clay)
for x in xs:arrow(x,top-45,x,top-80);text('L',x+7,top-67,10,'Text',muted)
c.setStrokeColor(green);c.line(xs[0],top-80,xs[2],top-80);arrow(xs[1],top-80,xs[1],top-102);text('increment complete → return',xs[1]-78,top-118,11,'Bold',green)
y=top-135
table(['S before','poses before','gate visits','poses after / S'],[['0','111','s₀','110 / 1'],['1','110','s₀, s₁','101 / 2'],['3','100','s₀, s₁, s₂','011 / 4'],['5','010','s₀, s₁','001 / 6'],['7','000','s₀, s₁, s₂','111 / fault']],[94,112,152,CW-358],10.5,26)
para('The reason is the same as in every binary ripple-carry adder: consecutive low-order 1s are reset to zero, and the first higher 0 becomes 1. For S &lt; 7, exactly one increment completes. If all three decoded digits were 1 (poses 000), all three poses become 1 and the final right exit signals overflow.')
callout('THE NEXT STEP','We do not need a separate NAND circuit, a software counter or a clock. The marble is the carry signal. A return path takes it from the successful increment exit back to the first decrement gate.')
footer()



section('13 / THE ACTUAL ROCKER BANKS','Same rules, different connections','3D isolations from the two-bit adder itself.')
para('The previous two diagrams use identical leaf symbols, but select different exits to advance. Here are the exact corresponding 3D subassemblies, without the other branches. No part is moved or invented; its position and orientation are copied from the placed model.')
h2('DEC: b₀ → wire0-0 → b₁')
pic('bank-dec.png',178,'The two purple gate housings are joined by the red borrow curve. The left exit of b₀ is connected to b₁; their other exits are omitted from this isolated view. The initial state shown is B=0.')
h2('INC: s₀ → wire2-0 → s₁ → wire3-0 → s₂')
pic('bank-inc.png',165,'Three purple gates and their two red carry curves. The initial value is S=3 (decoded 011). The poses are 100. Gates s₀ and s₁ flip to pose 1 and exit R; s₂ flips to pose 0 and exits L.')
para('These are source-derived mesh silhouettes of the placed model. They show the two chains at their original relative transforms; they do not establish actual stock fit, clearances or physical traversability.')
footer()

section('14 / THE TWO-BIT ADDER','Five toggles, wired together','The exact contracted connection graph of the dedicated adder.')
para('A and B are each in 0…3. Store A in S and B in B using complemented binary digits. A successful decrement transfers one unit out of B; a successful increment transfers one unit into S. The graph links these two operations by feedback. The upper half is DEC, the lower half is INC.')
top=y-6
# Hand-routed port graph: exact topology, not spatial layout.
def linepath(points,col=green):
 c.setStrokeColor(col);c.setLineWidth(1.5)
 for (x1,y1),(x2,y2) in zip(points[:-2],points[1:-1]):c.line(x1,y1,x2,y2)
 arrow(*points[-2],*points[-1],col)
def label(s,x,y0):text(s,x,y0,9,'Bold',muted)
bx=M+116;dx=M+325;ix=M+105
box(bx-40,top-42,80,34,'b₀')
box(bx-40,top-103,80,34,'b₁')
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
for i,x in enumerate(xs):box(x-37,sy-34,74,32,'s'+str(i))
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
text('return to b₀',M+24,my-77,10,'Bold',clay)
y=my-94
para('Each b or s box is one retained T-gate. Each dm or im box is a collector pair (M03 + T10) in the placed model. Lines contract the intervening transport, including curves, rails, ramps and powered wheels. They do not represent teleportation. L/R refers to the actual exit and hence to the new physical pose, never the old pose.',10.7,14.5)
callout('NO GATE ARRAY HIDDEN HERE','The earlier NOT/AND/half-adder examples establish intuition about routing. This adder uses no such modules. It is precisely a DEC bank, an INC bank, five merge pairs, and a return path. The next page gives the exact port table.')
footer()
section('15 / COMPOSITION','The complete circuit','A functional graph is not a physical floorplan.')
para('We can contract chains of stateless one-in/one-out transport leaves into directed edges. We cannot contract away a stateful toggle or forget a branch. The collectors below merge mutually exclusive routes; each is an M03-to-T10 pair in the placed model.')
table(['from (exit)','to (entry)','meaning'],[
['ENTRY','b₀ / in','start'],['b₀ / L','b₁ / in','borrow'],['b₀ / R','dm0 / L','decrement success'],['b₁ / R','dm0 / R','decrement success'],['b₁ / L','HALT','underflow'],['dm0 / out','dm1 / L','pass through'],['dm1 / out','s₀ / in','start increment'],['s₀ / R','s₁ / in','carry'],['s₁ / R','s₂ / in','carry'],['s₀ / L','im0 / L','increment success'],['s₁ / L','im0 / R','increment success'],['s₂ / L','im1 / L','increment success'],['s₂ / R','FAULT','overflow'],['im0 / out','im2 / L','merge'],['im1 / out','im2 / R','merge'],['im2 / out','b₀ / in','feedback']],[135,145,CW-280],10,21)
para('dm1 and im1 retain unused right inlets from the larger three-bit design; the manifest exposes them as unserved boundary inputs. Only the declared initial entry is legal for an adder run.',10.5,14)
callout('WHY MERGE IS SAFE HERE','Both DEC success paths require exactly the same next action, INC. All INC success paths require the same next action, DEC. Caller identity is not needed after the merge. A shared memory with different callers would need an additional return protocol.')
footer()


section('16 / THREE SMALL EXPERIMENTS','Predict the next visit','The same placed adder, not a second drawing or a different circuit.')
para('Before the longer proof, change only the initial poses and follow the first few useful events. These are exact traces from the 208-part model; each intervening transport event remains present in the manifest.')
h2('0 + 0: three visits')
top=y
box(M+8,top-47,120,40,'b₀ / L','visit 1 · flips')
box(M+181,top-47,138,40,'wire0-0','visit 2 · curve')
box(M+374,top-47,124,40,'b₁ / L','visit 3 · HALT')
arrow(M+128,top-27,M+181,top-27);arrow(M+319,top-27,M+374,top-27)
y=top-64
para('Nothing reaches S. The B poses change from 11 to 00 (decoded B wraps from 0 to 3), but S remains 0. This is why we must distinguish the retained result register from the scratch register.')
h2('0 + 1: the same entry, new state')
top=y
box(M+8,top-50,126,44,'b₀ / R','1 · B=00')
box(M+198,top-50,126,44,'s₀ / L','69 · S=001')
box(M+380,top-50,126,44,'b₀ / L','127 · B=01')
arrow(M+134,top-28,M+198,top-28);arrow(M+324,top-28,M+380,top-28)
text('67 leaves',M+140,top-17,8,'Text',muted);text('57 leaves',M+327,top-17,8,'Text',muted)
y=top-65
para('The first leg includes ten model lift wheels; the return includes twelve. At the two entries to b₀ the boundary pairs (S,B) are (0,1) and (1,0). The same marble and inlet now encounter different retained state. The second decrement underflows: HALT at visit 129.')
h2('3 + 1: the carry appears')
table(['visit','gate / old pose → exit','S after (digits)'],[['69','s₀ / 0 → R','010'],['71','s₁ / 0 → R','000'],['73','s₂ / 1 → L','100']],[90,260,CW-350],10.5,25)
para('The 0+1 and 3+1 runs follow the very same ports through visit 68. They diverge because of the retained state of s₀. Carry is visible in the trace rather than guessed from the final answer.',11,15)
footer()
section('17 / CORRECTNESS','Why the answer must be right','An invariant, a variant and a well-defined exit.')
para('Set the initial bits to S=A and B=B_init, where A and B_init range from 0 to 3. B_init denotes the original number B, not its low bit b₀. At the entry of each new decrement cycle, after k completed transfers, we claim')
callout('LOOP INVARIANT','S = A + k, &nbsp;&nbsp; B = B_init − k, &nbsp;&nbsp; 0 ≤ k ≤ B_init.<br/>Equivalently, S + B = A + B_init at each cycle boundary.')
h2('Base case')
para('Before the first release, k=0. The input initialization establishes exactly S=A and B=B_init. No marble visit is needed for the base case.')
h2('Inductive step')
para('Assume the invariant holds and B>0. The decrement contract from Lesson 11 yields B−1 and reaches INC. Since k&lt;B_init, S=A+k≤5, so the increment contract from Lesson 12 completes with S+1≤6. The return route restores the entry of DEC without changing either bank. Thus k increases by one and the invariant holds again.')
h2('Termination and the exceptional last pass')
para('The nonnegative integer B strictly decreases at every successful cycle boundary. After exactly B_init transfers it is zero. The next DEC traverses both zero digits (poses 11), flips both poses to 0, exits HALT, and never visits the S bank. Hence S=A+B_init. INC overflow is unreachable on legal inputs. The sum invariant is only asserted on cycle boundaries before the last underflow; it need not hold during individual bit changes or after HALT.')
callout('THEOREM (IDEAL / MODEL SEMANTICS)','For every legal input pair, the five-toggle circuit terminates at its normal halt and the three retained output bits encode A+B. The argument uses the local toggle and routing laws plus termination of each finite transport chain. It is a mathematical proof of the model, not a new Lean artifact or a claim about unmodified stock hardware.')
footer()

section('18 / EXECUTION RECEIPT','Follow 2 + 3','Actual recorded gate visits, not a simulated arithmetic shortcut.')
para('Initialize B=3 and S=2, giving physical poses 00 and 101 respectively. The full recorded run has <b>399 leaf visits and 70 M09-wheel visits</b>. This table shows every data-toggle event, preserving its actual ordinal. The omitted visits are named transport events in the full export; a gap in numbering is not a teleport.')
table(['visit','gate','exit','B digits','S digits','boundary'],[
['1','b₀','R','10','010','DEC done'],['69','s₀','L','10','011','INC done'],
['127','b₀','L','11','011','borrow'],['129','b₁','R','01','011','DEC done'],
['201','s₀','R','01','010','carry'],['203','s₁','R','01','000','carry'],['205','s₂','L','01','100','INC done'],
['271','b₀','R','00','100','DEC done'],['339','s₀','L','00','101','INC done'],
['397','b₀','L','01','101','borrow'],['399','b₁','L','11','101','HALT']],[55,55,44,88,102,CW-344],10,20.5)
para('The columns B and S show decoded digits, not poses. At visit 203 the sum temporarily appears as 000 (poses 111). It would be wrong to publish this as an answer. The next gate establishes 100, and only then is that increment complete. Finally, visit 399 produces the underflow exit. Sum poses 010 decode to 101, decimal 5.')
h2('Try the other 15 input pairs')
table(['A \\ B','0','1','2','3'],[['0','0','1','2','3'],['1','1','2','3','4'],['2','2','3','4','5'],['3','3','4','5','6']],[CW-4*91,91,91,91,91],11,23)
para('The result is decoded from three retained poses at HALT. In a regression test, suppressing the s₂ write at visit 205 preserved all 399 ordered route visits and the HALT, but changed the answer from 5 to 1. This isolates why retained state, not just marble motion, matters.',10.5,14)
footer()

section('19 / TWO VIEWS','One assembly, two renderings','Same IDs, same poses, same cursor; no separate cartoon circuit.')
pic('parts.png',218,'Part view. The actual placed-model part view before the first visit (2+3).')
pic('lattice.png',218,'Lattice view. Same camera and state, occupied coarse cells derived from those same model meshes. Sand cells denote overlapping ownership at modeled mates. The lattice is not a second layout.')
para('The geometric description provides a pose, port frame and model shape for each part. BoundAssembly validates the persisted mates and offers each exact semantic event. UMC-View projects that assembly in either mode, reading the same cursor and retained gate state. The orange halo denotes a semantic event; where model centerlines are unavailable no physical interior trajectory is claimed.',10.8,15)
footer()

section('20 / TWO IMPLEMENTATIONS','A circuit and a program','The same mathematical function can have different implementations.')
para('Imagine you are asked to add 2 and 3. The dedicated five-toggle circuit is a very good answer. It needs only enough memory for these numbers, and every wire is specialized for the transfer loop. To multiply instead, you would have to change the circuit.')
para('Another answer is to build a general small computer, and give it an addition program. Its internal arithmetic circuit, registers and instruction paths are built once. A program tells those circuits what to do. You would not expect the same sequence of marble visits as the five-toggle adder, even though both answers are 5.')
top=y-8
box(M+15,top-55,220,48,'Dedicated circuit','five rockers + connections')
box(M+280,top-55,220,48,'General computer','read instructions, use ALU')
arrow(M+125,top-55,M+125,top-93)
arrow(M+390,top-55,M+390,top-93)
box(M+65,top-135,120,39,'result 5');box(M+330,top-135,120,39,'result 5')
y=top-155
para('A good compiler translates a representation of a computation into a lower-level representation whose execution is equivalent. These two designs are not a compiler result of one another. We will revisit the general computer after proving that the simple switch vocabulary is powerful enough to execute arbitrary computable programs.')
callout('PREDICT AND TEST','We need to compare the observable answer, completion, memory and state at declared boundaries, not merely that an animation moves or one example returns five.')
footer()

section('21 / EXPERIMENT','How to catch a shortcut','The most useful test is often a deliberate failure.')
para('Begin from 3+3. Predict the normal completed transfer states: (S,B) = (3,3), (4,2), (5,1), (6,0). The last underflow exits at HALT. The state of B is no longer the mathematical second operand.')
para('Now disconnect the carry connection from s₁/right to s₂/in. The initial increment cannot finish when the low two bits of S are both 1. The marble has no legal route to the high bit. The assembly validator must reject a missing connection; an execution that silently computes 6 has not executed the circuit.')
para('A separate failure can occur without changing the visited path. Suppressing the s₂ write at the carry in the 2+3 example preserves the marble route and HALT, but changes the answer from 5 to 1. We therefore check the entire retained store as well as the path.')
pic('detail.png',195,'Model detail from the earlier adder: the individual parts own their states and routes. Geometry is not a proof of physical contact.')
callout('DISTINGUISH THREE KINDS OF EVIDENCE','A mathematical proof establishes a property of a model for all legal inputs. Executing the model checks implementation behavior. Experiments with hardware establish whether the assumptions of that model match a real device. None of the three substitutes for the others.')
footer()

section('22 / FROM AN ADDER TO A PROGRAM','What changes when we keep B?','A special-purpose circuit is not yet a programmable computer.')
para('The five toggles in the previous pages are enough to add two small numbers. But the last decrement destroys the zero in B: the B poses change from 11 to 00 (decoded value 0 to 3) and the marble halts. That was deliberate, because only S is the answer. A counter used by many instructions cannot behave this way. Later instructions need to be able to inspect the same counter again, including when it contains zero.')
para('We want a counter C with two callable operations, a genuine increment and a conditional decrement. A marble enters a named port, modifies the retained state, and leaves through a port indicating which instruction should follow.')
table(['instruction','condition','new counter','next exit'],[
['INC','C < capacity','C + 1','next'],['INC','C = capacity','wrap in model','capacity fault'],['DECJZ','C > 0','C − 1','nonzero'],['DECJZ','C = 0','0','zero']],[112,120,140,CW-372],10.2,29)
para('Here capacity is the highest integer representable at the chosen width. DECJZ means <b>decrement if nonzero, jump if zero</b>. A zero branch leaves the counter unchanged. INC has an explicit capacity condition in a finite build; there is no capacity failure in the ideal unbounded counter machine.')
top=y-4
box(M+24,top-54,180,49,'INC(C)','one normal exit')
box(M+300,top-54,180,49,'DECJZ(C)','two normal exits')
arrow(M+114,top+1,M+114,top-5,clay);arrow(M+390,top+1,M+390,top-5,clay)
arrow(M+114,top-54,M+114,top-80,clay)
arrow(M+350,top-54,M+322,top-88,clay);arrow(M+430,top-54,M+458,top-88,clay)
text('next',M+89,top-101,10,'Bold',green);text('nonzero',M+288,top-101,10,'Bold',green);text('zero',M+442,top-101,10,'Bold',green)
y=top-122
callout('THE SAME STORAGE','INC and DECJZ must access the very same logical counter. Duplicating it without synchronizing it is not allowed. The next lesson supplies an ideal reusable shared-bit interface. Its proof is at the ideal UMC level, not a new physical VTech build.')
footer()

section('23 / ONE SHARED BIT','A bit can have several callers','Syntax, semantics and the routing trick used in the universality proof.')
para('Lesson 4 gave a single-entrance rocker. The ideal primitive used by our formal universality proof has a second, blind entrance L. (Here the port name L means line, not left.) Both entrances flip the <i>same</i> retained bit. At S, the new pose names the exit; at L, there is only one exit. The blind entrance changes memory without reporting the pose.')
table(['entry','old pose b','exit','new pose b′'],[['S','0','S₁','1'],['S','1','S₀','0'],['L','0','L-out','1'],['L','1','L-out','0']],[100,125,130,CW-355],11,24)
para('With two equal copies U and V, an A call passes through V.L, then U.S; a B call uses U.L, then V.S. At the boundary both poses equal b. The blind flip changes the other copy; the S traversal flips the caller’s copy and reports its new pose 1−b. Both copies now have pose 1−b, and the last exit identifies the caller.')
top=y-5
for j,(a,first,second) in enumerate([('Caller A','V.L','U.S'),('Caller B','U.L','V.S')]):
 yy=top-49*j
 text(a,M+1,yy-28,10,'Bold',green)
 box(M+103,yy-40,86,36,first,fill=light);box(M+241,yy-40,86,36,second)
 arrow(M+71,yy-22,M+103,yy-22);arrow(M+189,yy-22,M+241,yy-22);arrow(M+327,yy-22,M+380,yy-22)
 text(('A₀ / A₁' if j==0 else 'B₀ / B₁'),M+388,yy-26,11,'Bold',clay)
y=top-116
para('The general construction in <link href="https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality/UMC-Universality.tex" color="#355D4F"><b>One Marble, Two Proofs, §§1–2</b></link> uses private blind paths and equal replicated groups to support any finite number of callers. This preserves a single common pose at every completed call. It also preserves the caller identity until the next wire can use it. The construction uses the toggle-line gadget of Ani et al. (2023).',11.3,16)
callout('FOR OUR COUNTER','Use private I, D and R entrances for increment, decrement and repair, each with the pose-flip law above and its own two exits. For a finite program with more callers, add private interfaces for each one. These are abstract components built from the shared-switch model, not the single-entrance T-gates of the 208-piece adder.')
footer()

section('24 / INC','Carry is a path','Syntax • semantics • state • 2D and 3D')
para('Write C = Σ (1−bᵢ)2ⁱ for a bank of w physical poses, with b₀ the least significant position. At private Iᵢ, a pose 0 becomes 1 and exits along output 1 to Iᵢ₊₁ (carry). A pose 1 becomes 0 and exits along output 0 to Done.')
top=y-5
xs=[M+90,M+252,M+414]
for i,x in enumerate(xs):box(x-46,top-55,92,43,'I'+str(i),'shared bit '+str(i))
arrow(xs[0],top+3,xs[0],top-12,clay)
for i in range(2):
 arrow(xs[i]+46,top-34,xs[i+1]-46,top-34);text('1',xs[i]+61,top-24,10,'Bold',clay)
arrow(xs[2]+46,top-34,W-M,top-34,clay);text('CAP',W-M-34,top-23,9,'Bold',clay)
for x in xs:
 arrow(x,top-55,x,top-103);text('0',x+7,top-80,10,'Bold',green)
c.setStrokeColor(green);c.line(xs[0],top-103,xs[2],top-103);arrow(xs[1],top-103,xs[1],top-126)
text('Done',xs[1]-22,top-140,11,'Bold',green);y=top-160
table(['C before','poses before','exit sequence','poses after / C'],[['2','101','0','100 / 3'],['3','100','1, 1, 0','011 / 4'],['7','000','1, 1, 1','111 / capacity fault']],[96,110,126,CW-332],10.5,24)
para('For a non-full word, suppose k low bits are 1 before the first 0. Their value changes by −(2ᵏ−1), and flipping the next bit adds 2ᵏ. The net change is +1. Higher bits are untouched. In the all-ones case there is no next bit: this finite instance raises capacity rather than returning a normal answer.')
pic('bank-inc.png',117,'3D reference: the actual carry bank in our earlier adder model. Its right exits advance carry through the same single-entry gate geometry. The new shared I/D/R interface is a logical refinement, not a fitted 3D stock assembly.')
footer()

section('25 / DECJZ','Borrow, then repair zero','Syntax • semantics • state • 2D')
para('Start at the private D₀ entrance of the <b>same</b> counter. A pose 1 becomes 0 (digit 0→1) and exits through 0 to borrow. A pose 0 becomes 1 (digit 1→0) and exits through 1 to Nonzero. If all digits were zero (all poses 1), borrow crosses the entire bank and leaves all poses 0. This is underflow, not a correct zero test.')
top=y-4;xs=[M+83,M+243,M+403]
for i,x in enumerate(xs):box(x-44,top-43,88,35,'D'+str(i))
arrow(xs[0],top+4,xs[0],top-8,clay)
for i in range(2):
 arrow(xs[i]+44,top-26,xs[i+1]-44,top-26);text('0',xs[i]+59,top-17,10,'Bold',clay)
# rightward all-zero path turns back via separate R entrances
pnt=[(xs[2]+44,top-26),(W-M-5,top-26),(W-M-5,top-128),(xs[2]+44,top-128)]
linepath(pnt,clay);text('0',xs[2]+54,top-17,10,'Bold',clay)
for x in xs:arrow(x,top-43,x,top-68);text('1',x+7,top-57,10,'Bold',green)
c.setStrokeColor(green);c.line(xs[0],top-68,xs[2],top-68);arrow(xs[1],top-68,xs[1],top-84);text('Nonzero',xs[1]-28,top-96,10,'Bold',green)
for i,x in enumerate(xs):box(x-44,top-147,88,36,'R'+str(i),fill=light)
for i in [2,1]:
 arrow(xs[i]-44,top-128,xs[i-1]+44,top-128,clay);text('0→1',xs[i]-105,top-120,9,'Bold',clay)
arrow(xs[0]-44,top-128,M+4,top-128,clay);text('Zero',M+2,top-157,10,'Bold',green)
y=top-176
para('The last borrow exit is wired to the private repair entrance R of the same bank, shown on a second row only to distinguish ports. Every pose on that path is 0. Visiting the R ports once each returns all of them to pose 1 (digit 0). Only then does the marble leave at Zero. The diagram repeats bit symbols for clarity; the state at each column is shared, not two registers.')
table(['C before','poses before','after borrow','final / exit'],[['4','011','100','100 / Nonzero'],['1','110','111','111 / Nonzero'],['0','111','000','111 / Zero']],[105,120,120,CW-345],10,26)
callout('IMPORTANT','The zero branch is not simply “C became zero.” Starting at C=1 takes Nonzero even though it finishes at zero. Starting at C=0 takes Zero and restores the entire counter. The old value determines the branch.')
footer()

section('26 / WHY DECJZ WORKS','Two cases, one invariant','A proof at completed instruction boundaries.')
h2('Case 1: C > 0')
para('Let k be the number of consecutive low-order zeros. The borrow chain changes those k zeros to ones; the first old 1 changes to 0. The total change is (2ᵏ−1)−2ᵏ = −1. After that first 1, the marble leaves through Nonzero. No higher bit was touched and no repair is invoked.')
h2('Case 2: C = 0')
para('Every digit is zero, so every initial pose is 1. The borrow chain reaches the final boundary leaving all w poses 0. The separate R chain now flips each back to pose 1, using its own private paths through the same shared bits. Only after all digits are zero again does the marble reach Zero. The repair takes exactly w logical calls after w borrow calls. There is no reset by the simulator or by a human.')
top=y-4
table(['initial poses','borrow poses','repair poses'],[['111','110','000 → 100'],['','100','100 → 110'],['','000','110 → 111 (Zero)']],[140,171,CW-311],10,26)
para('These successive intermediate words for w=3 show why we read the final value only at the public boundary.')
h2('Why three entrances matter')
para('One T-gate’s output 0 (L) cannot mean both “done” for INC and “borrow” for DEC. The shared I/D/R interface preserves the operation identity, with one fixed wire per exit. Private call-site paths or a proved return protocol preserve the caller through each completed counter operation.')
callout('CONTRACT','At each completed instruction: the selected counter has the specified value, all unrelated bits retain their values, temporary state is restored, and precisely one declared exit is reached. These finite-width diagrams are a mathematical teaching derivation using the established shared-toggle abstraction. The pose-encoding bridge is Lean-checked; no new Lean proof, netlist or physical test of this specific DECJZ bank is claimed.')
footer()

section('27 / FROM COUNTERS TO CONTROL','Two counters and a program','The location of the marble is the program counter.')
para('A counter machine has a finite program and two nonnegative integers X and Y. Each instruction has a label. INC names a counter and a successor label. DECJZ names a counter and two successor labels, for the zero and nonzero cases. HALT has no successor. An unconditional jump is simply a fixed continuation wire; the instruction need not remember a mutable numeric PC.')
top=y-4
box(M+10,top-47,180,43,'p: DECJZ(Y)','test old Y; subtract if >0')
box(M+300,top-47,185,43,'q: INC(X)','increase X by one')
arrow(M+190,top-24,M+300,top-24,clay);text('nonzero',M+220,top-15,9,'Bold',clay)
linepath([(M+392,top-47),(M+392,top-91),(M+100,top-91),(M+100,top-47)],clay)
linepath([(M+10,top-25),(M+2,top-25),(M+2,top-130),(M+60,top-130)],green)
box(M+60,top-149,125,36,'h: HALT')
text('zero',M+10,top-120,9,'Bold',green);y=top-165
para('This little program transfers Y into X. It is the programmer’s view of the earlier adder, now with a true zero test: Y is left at zero. Run it from X=2, Y=3.')
table(['at label','X','Y','what happens next'],[['p','2','3','decrement Y, go to q'],['q','2','2','increment X, go to p'],['p','3','2','decrement Y, go to q'],['q','3','1','increment X, go to p'],['p','4','1','decrement Y, go to q'],['q','4','0','increment X, go to p'],['p','5','0','zero branch, h'],['h','5','0','halt']],[89,60,60,CW-209],10,22)
para('Every address in this flowchart is a named port, and the branch is a wire. The data live in shared retained counters; the marble’s current instruction entry encodes the finite control state. Feedback re-enters p without human intervention. Distinct call sites must preserve their own return paths; no hidden program interpreter chooses the next rail.',10.9,15)
footer()

section('28 / MINSKY, 1967','Why two counters suffice','A remarkable classical result, and the exact scope of our own proof.')
para('In <link href="https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf#page=3" color="#355D4F"><b>Computation: Finite and Infinite Machines</b></link> (Prentice-Hall, 1967), §14.1, pp. 255–258, Theorem 14.1-1, Marvin Minsky proved that two unbounded integer registers with increment and conditional decrement, plus explicit successor control, can simulate any Turing machine under an appropriate effective encoding.')
h2('The reason is surprisingly concrete')
para('A finite collection of virtual registers can be packed into the exponent structure of one integer. For example, encode three counters x,y,z by R=2ˣ·3ʸ·5ᶻ, keeping a second counter S=0 for scratch work. Unique prime factorization means a single integer contains all three numbers.')
table(['virtual operation','integer operation'],[['increment x','multiply R by 2'],['decrement x when positive','divide R by 2 exactly'],['x is zero','R is not divisible by 2']],[CW*.54,CW*.46],10.2,27)
para('How is multiplication by 2 done without a multiply instruction? Repeat: subtract one from R, add two to S. When R reaches zero, move every unit of S back into R. Division uses repeated subtraction and a finite remainder stored in the control. If division is not exact, the same loops restore the original number and take the zero branch. The scratch register returns to zero. Other primes work in the same way. Minsky uses these operations to simulate the larger program machine of his earlier chapter. The encoding can be very expensive; universality is not efficiency.')
callout('HISTORICAL THEOREM, NOT A NEW UMC CLAIM','We cite Minsky for the counter-machine reduction. Our existing Lean proofs in <link href="https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality" color="#355D4F"><b>One Marble, Two Proofs</b></link> use a direct binary-tape compiler and a fixed seven-state/four-symbol Minsky tag interpreter (§14.8.1), not this two-counter reduction. The counter construction here is an explanatory alternative at the ideal level.')
para('With a finite w-bit counter, there are only finitely many states. For any finite run of the unbounded machine, choose w large enough for the largest counter value attained along that run, including scratch work. A uniform extension rule then preserves each completed instruction. A capacity fault must not be confused with HALT. Physical realization further requires reliable components, routing and energy.',10.9,15)
footer()

section('29 / REVIEW','From a counter to a theorem','What remains to show?')
para('The counter argument teaches the essential proof pattern: a small local operation, an invariant that is restored at each public exit, and a wiring rule that composes operations into arbitrary finite control. Minsky shows why two unbounded counters suffice. A useful mechanical proof must still explain how such operations are realized by reusable parts and how memory extends.')
para('Our own formal universality proof takes a different path through binary tape machines. In the next part we first expose a limitation of ordinary independent switches, then derive the shared room that permits the local proof. We then construct two tape machines: one whose circuit depends on the program, and one whose wiring is fixed independently of it.')
callout('EXERCISE WITH ANSWER','On the three-bit counter, DECJZ from zero changes the poses 111 → 000 during borrowing, then restores 111 on the repair path. From one, it changes 110 → 111 and leaves on Nonzero. Both finish at zero, but the continuation must distinguish their original values. Can you find where in the circuit that distinction survives? The repair path is entered only in the first case.')
footer()

section('30 / THE OBSTRUCTION','Why ordinary forks are not enough','Two histories can merge before the machine has saved their difference.')
para('Take one writable digit. Increment and decrement must reach the same physical memory, but they require opposite continuations: an increment carries on an old 1; a decrement borrows on an old 0. If their approach paths merge into one ordinary fork, the outgoing marble does not know which request it was carrying.')
para('This is more than a difficulty with a particular drawing. Consider a network in which each component has a predetermined list of departure destinations, for example left, right, left, right. Arrival time may change when a marble leaves, and a barrel may wait for another marble. But its j-th departure still has the same destination regardless of the arriving marble’s identity. Assume that the total number of marbles retained after any experiment is bounded by H.')
h2('A conservation theorem')
para('Compare two experiments that supply the same number at each entrance but in a different order. At component v, cancel common prefixes of its departure lists. Denote by Dᵥ the excess departures of the first experiment, by Iᵥ its excess internal arrivals, and by hᵥ its inventory in the second experiment. Let D and I be sums of the positive parts of the respective differences. Any positive excess at a chosen terminal, X, obeys X + I ≤ D: every excess departure can cause at most one excess arrival.')
para('Local conservation gives Dᵥ = Iᵥ + hᵥ − hᵥ(first). Hence D ≤ I + H. Combining them gives X ≤ H. Waiting changes neither inequality.')
callout('WHY IT MATTERS','Start a wrapping counter at zero. Compare r repetitions of DEC then INC with r repetitions of INC then DEC. Each pair restores zero. The former wraps on every increment; the latter never positively wraps. The supplies agree, but overflow outputs differ by r. Choose r > H. Contradiction. This excludes the stated interface in this model, not all mechanical computers.')
footer()

section('31 / SHARED SWITCH','Two entrances, one retained bit','The elementary object used by UMC itself.')
para('We now introduce a different ideal component. <b>S</b> means switch, also called sense; <b>L</b> means line, also called through. (L is not an abbreviation for left.) Both entrances flip the same stored bit. S reports the old routing bit through an exit numbered 0 or 1. L reports nothing about the bit and takes exit 2.')
top=y-8
for i,old in enumerate([0,1]):
 x=M+20+i*260
 text(f'old routing bit q = {old}',x,top-5,11,'Bold',green)
 c.setFillColor(pale);c.roundRect(x+52,top-120,125,94,8,fill=1,stroke=0)
 # sense route with two outlets
 text('S',x+4,top-54,12,'Bold',ink);text('L',x+4,top-98,12,'Bold',ink)
 arrow(x+20,top-50,x+92,top-50,clay)
 c.setStrokeColor(muted);c.line(x+92,top-50,x+132,top-38);c.line(x+92,top-50,x+132,top-66)
 arrow(x+132,top-38,x+197,top-38,clay if old==0 else muted)
 arrow(x+132,top-66,x+197,top-66,clay if old==1 else muted)
 text('0',x+202,top-42,11,'Bold',muted);text('1',x+202,top-70,11,'Bold',muted)
 arrow(x+20,top-94,x+197,top-94,green);text('2',x+202,top-98,11,'Bold',muted)
 c.setStrokeColor(green);c.setDash(3,3);c.line(x+106,top-51,x+106,top-94);c.setDash()
 c.setFillColor(white);c.circle(x+106,top-73,10,fill=1,stroke=0);text(str(old),x+103,top-77,10,'Bold',ink)
y=top-135
table(['entrance','old q','outlet r','new q'],[['S','0','0','1'],['S','1','1','0'],['L','0','2','1'],['L','1','2','0']],[CW/4]*4,11,25)
para('The hardware model and the earlier one-entrance pose convention have opposite labels: physical pose b is left-down 0, right-down 1; q=1−b is the next arm and equals the numbered outlet on a sense visit. Thus the exiting side equals the new physical pose b′, while it equals the old implementation state q. These are the same transition in two coordinate systems. Do not swap wire labels halfway through a proof.')
callout('WHY TWO ENTRANCES?','A blind visit lets one path alter memory without losing its calling context. An ordinary single-entrance fork cannot supply this exact reusable interface in an independent-departure-list network.')
footer()

section('32 / FROM TOY TO ROOM','Two meetings at a barrel','How to implement the blind flip without reading a clock.')
para('Use two distinguishable marbles: an orange control marble travels between rooms; a resident helper stays in its own room. A material sorter sends them along separate fixed outlets. An ordinary alternating lever works identically for either material. The barrel holds one arrival until both have arrived, then jointly discharges both.')
table(['part','local rule','destination'],[
['B (barrel)','one waits, two release','X'],
['X (sorter)','control / helper','C / H'],
['C (phase lever)','old 0 / old 1','B / line exit'],
['H (phase lever)','old 0 / old 1','D / B'],
['D (data lever)','old 0 / old 1','S0 / S1'],
['S0 (sorter)','control / helper','0 / B'],
['S1 (sorter)','control / helper','1 / B']],[140,180,CW-320],10.2,26)
top=y-6
# exact wiring diagram: labels rather than pretending geometric routes
box(M+13,top-52,106,40,'L inlet');box(M+154,top-52,90,40,'B');box(M+284,top-52,90,40,'X')
arrow(M+119,top-32,M+154,top-32);arrow(M+244,top-32,M+284,top-32)
box(M+240,top-110,90,40,'C');box(M+388,top-110,90,40,'H')
arrow(M+329,top-52,M+285,top-70,clay);arrow(M+329,top-52,M+433,top-70,green)
box(M+388,top-170,90,40,'D');arrow(M+433,top-110,M+433,top-130,green)
box(M+250,top-170,80,40,'S inlet');arrow(M+330,top-150,M+388,top-150,clay)
box(M+336,top-225,70,38,'S0');box(M+441,top-225,70,38,'S1')
arrow(M+432,top-170,M+371,top-187);arrow(M+435,top-170,M+476,top-187)
text('full return wiring in table above',M+13,top-225,10,'Bold',green)
y=top-243
para('The diagram is an overview; the table gives each fixed outlet and therefore the complete topology. The actual toy candidates for B and X are not known to satisfy all assumptions. In particular, the material sorter must have two continuing paths and the data lever must alternate reliably. This is a conditional construction, not a certified stock assembly.',10.8,15)
footer()

section('33 / THE TWO MEETINGS','Causality replaces timing','What has to happen before a blind flip can finish?')
para('Let C and H start at routing bit 0, and D at q. At the start the helper is waiting at B. The control enters through L and joins it. This first meeting sends both to X; the sorter distinguishes their material.')
table(['first discharge','control marble','helper marble'],[['sort','X → C','X → H'],['phase 0','C → B; C becomes 1','H → D; H becomes 1'],['data change','waits in barrel','D flips; selected sorter → B'],['second meeting','both now at B','both now at B']],[140,176,CW-316],10,29)
para('There is no need to compare velocities. The control cannot leave on its first phase-0 visit, because C sends it to the barrel. The second discharge cannot occur until the helper has arrived. The only route by which the helper arrives has already flipped D exactly once.')
table(['second discharge','control marble','helper marble'],[['sort','X → C','X → H'],['phase 1','C → exit 2; C becomes 0','H → B; H becomes 0']],[140,176,CW-316],10,29)
para('Now the control is allowed to leave. The phase levers are restored as each completes its second visit. The helper might still be on the way back, but its path after that second meeting never reaches D again. Every schedule that eventually completes the enabled local contacts obtains the same result.')
callout('FIRST-EXIT COMPLETION','We declare the call complete when the control reaches the room’s external exit. We do not pretend the helper is already home. In the next chapter we retain the exact remaining return stage.')
footer()

section('34 / A REUSABLE ROOM','The six possible boundary states','The next operation need not wait for global stillness.')
para('A room at a public boundary has a data bit q ∈ {0,1}, a control phase C=0, and a helper on one of three positions: home in B, on the final return sorter X, or at the final helper phase H. Denote this family by R(q,r), with r the number of remaining helper contacts to get home.')
table(['r','helper location','helper phase H'],[['0','B (already home)','0'],['1','H (one contact left)','1'],['2','X (two contacts left)','1']],[80,230,CW-310],11,28)
para('Sense from any of these states is safe because the pending helper return cannot touch D. The control crosses D and its arm sorter to the sense exit. The data flips exactly once. A through request, on the other hand, enters B and waits for the helper if necessary. The two-meeting argument then applies.')
h2('Count contacts, not seconds')
para('A fully finished sense requires two contacts. A fully finished through requires twelve: two barrel discharges, four sorter-X visits, two turns of each phase lever, one D visit and one arm-sorter visit. If a call starts with r₀ remaining contacts and ends with r₁, the actual contact count n obeys')
callout('CONTACT ACCOUNTING','n + r₁ = c + r₀, where c = 2 for S and 12 for L.<br/>Example: a through call from home may finish after 10 contacts. Two return contacts remain, so 10 + 2 = 12. When these later occur, count them once, never twice.')
para('The proof is local and compositional. Inactive helpers may finish their return without touching data, decreasing r one unit per event. Summing the equation across a network cancels intermediate r values. The actual measured number of contacts plus those still outstanding equals the accumulated call budget plus the initial outstanding count. This is an exact discrete conservation law, not an energy or timing estimate.')
footer()

section('35 / STRUCTURAL LOWER BOUND','Why seven logical sites?','A theorem inside a precisely specified architecture.')
para('Assume a direct-read room: one single-spout joint-release barrel, one D with two sense sorters, one resident helper. During a through call the control must never visit D or any sense exit; the helper never leaves the room. Ordinary levers alternate, sorters are stateless, and every enabled contact order is admissible. Require termination and a complemented D for either initial data bit.')
h2('At least three material sorters')
para('Immediately after joint discharge, the two marbles have the same position. Until a material-sensitive route distinguishes them, swapping the two names preserves the contact rules. If either could reach D, the swapped execution would allow control to reach D, which is forbidden. Thus some first effective sorter is needed. It cannot be either sense sorter, because in the swapped order control could take a forbidden sense exit. The first sorter must therefore be a distinct third one.')
h2('At least two ordinary phase levers')
para('Suppose there is just one P initialized to 0 (a circuit with none can be viewed as one with an unreachable P). Contract stateless control-only paths. A discharge must send control to P: an earlier stateless exit could occur while the helper has not yet written. Outlet P₀ must send it to B; a stateless exit or a return directly to P would permit premature exit. Outlet P₁ must send it to the line exit because a terminating execution must exit somewhere. Thus every discharge leads to P, and its first visit returns while its second can exit.')
para('The helper may visit D, P and any stateless paths. We do not assume two releases, a particular helper route or a bounded number of contacts. This makes the next schedule argument stronger than a finite enumeration.')
callout('SCOPE','One barrel + one data lever + three sorters + two phase levers = seven abstract sites. The theorem excludes fewer sites in this architecture, not every possible mechanical device; real tracks, merges, supports and lifts are additional pieces.')
footer()

section('36 / LOWER BOUND CONTINUED','The return-map argument','Try one allowed schedule, then replay it in another order.')
para('With P=0 after a release, run control first. It visits P, sets P=1, and returns to B. Run the helper until B. Safety and progress demand that this solo return finishes. Its action changes data x to z and leaves phase p. If p=0, repeat the round; if p=1, the next release lets control exit.')
para('Define M(x) to be the data when this chosen iteration first permits exit. Correctness for every schedule says that M(x)=1−x, on both possible values x. This defines M only through actual terminating paths, not an assumed helper itinerary.')
top=y-8
box(M+15,top-54,145,42,'start x','P=0')
box(M+200,top-54,145,42,'control first','P=1, C at B')
box(M+385,top-54,125,42,'helper return','state (z,p)')
arrow(M+160,top-33,M+200,top-33);arrow(M+345,top-33,M+385,top-33)
text('Repeat if p = 0; exit if p = 1',M+130,top-78,11,'Bold',green)
y=top-98
para('At the final release of the correct schedule data is already 1−x and P=1, with both marbles discharged. Now keep control waiting at the discharge and let helper go first. Its solo path is identical to the earlier helper path starting at phase 1; no contact reads control’s waiting position. If it returns with phase 0, let control visit P and return to B, then repeat helper-first. If it returns with phase 1, let control exit.')
para('This second schedule computes M(1−x)=x before the exit. But the required final data was 1−x. Contradiction. One phase lever cannot implement a timing-independent through call.')
callout('THE INSIGHT','The second phase must belong to the helper independently of the control. Without it, a schedule can replay the completed write and undo it. The two-meeting construction attains the lower bound and makes the causal dependency explicit.')
footer()

section('37 / DIRECT UNIVERSALITY','One tape square, many callers','A Turing machine is a finite rule table acting on extensible memory.')
para('A binary Turing machine has a tape of bits indexed by integers, a head at address i, and a finite control state q. Its rule for (q, old bit) says either HALT or write w, move left/right, and enter q′. Only the scanned square changes.')
top=y-5
for row,values,head,st in [(0,[0,1,0,0,0],2,'q₂'),(1,[0,1,1,0,0],3,'q₁')]:
 yy=top-48-row*85
 for j,v in enumerate(values):
  xx=M+100+j*70
  box(xx,yy,60,40,str(v),fill=pale if j==head else light)
  if j==head:c.setFillColor(amber);c.circle(xx+29,yy+52,6,fill=1,stroke=0);text(st,xx+40,yy+49,10,'Bold',green)
 text('before' if row==0 else 'after',M,yy+14,10,'Bold',muted)
y=top-157
para('In UMC, a marble’s tape-cell location encodes the head position. Its entrance port encodes the control state. Each cell holds a data bit and auxiliary markers. A local transaction must read the old bit, establish the desired new bit, restore every marker, and reach the correct neighbor’s entrance (or halt). All other cells remain untouched.')
h2('Save the caller, then return')
para('If two instructions enter the same data switch, its old-bit exit alone forgets which instruction called it. Instead, each caller i first sets its private marker Fᵢ. After sensing the one data bit, the marble scans the marker bank on the lane corresponding to the old bit. Each clear marker is tested and restored; the unique set marker clears and returns on its own (i, old bit) exit.')
callout('THE READY INVARIANT','At every instruction entry the data is canonical, all markers are clear and auxiliary bits have their declared ready values. The marker must not remain set even if the visible output is already correct.')
footer()

section('38 / MARKERS AND WRITES','The direct cell, explicitly','Build every caller from the same ten-switch marker.')
para('The marker uses two equal retained mark copies, one for each answer lane. Eight auxiliary switches provide separate blind paths. The pair and edge duplicator in the source manuscript allow a one-return path to have two distinct callers without losing the return identity. The mark setter flips both copies. A query on lane b senses copy b. A miss restores that copy and proceeds on lane b; a hit clears the other copy and returns on the selected caller’s exit.')
table(['marker operation','what happens','switch visits'],[['set','clear → both copies set','18'],['miss (either lane)','clear → clear; continue','10'],['hit (either lane)','set → clear; return','6']],[160,250,CW-410],10.5,27)
para('For caller i, set its marker, sense the data, then cross exactly i clear markers and hit marker i. Cost = 18 + 1 + 10i + 6 = 25 + 10i. The marker is once again clear. The sensed bit has been complemented.')
para('For source state q, provide callers 2q and 2q+1. The even caller observes old bit b. If the desired write is 1−b, the correct write is already done. Wire its exit to the required destination. If the desired write is b, its exit instead invokes the odd caller. The second visit restores b and observes 1−b, which determines the original b. Wire the odd exits to the stipulated destination. A source halt is an unchanged-bit transaction followed by the halt sink.')
table(['write case','calls','cost'],[['w ≠ b','even','25 + 20q'],['w = b','even, odd','60 + 40q']],[160,140,CW-300],11,30)
callout('DIRECT UNIVERSALITY','An n-state machine uses 2n ten-switch markers and one data switch per cell: 20n+1 switches. Every instruction takes at most 40n+20 primitive visits. Direction and next state are encoded in fixed wires. The logical cell is repeated along the tape; passive tracks and energy are extra physical obligations.')
footer()

section('39 / DIRECT PROOF','A theorem by induction','The standard simulation argument, now with a physical interpretation.')
para('Write an ideal tape configuration as (q,i,t). Its UMC encoding places the control marble at the even caller of q in cell i, with each cell’s bit equal to t(j) and every marker ready.')
h2('One instruction')
para('The marker calculation and the wiring of Lesson 38 imply a finite positive path to the unique designated continuation, with exactly the updated cell and restored auxiliaries. For a halt, the unchanged bit and the halt label preserve the entire final configuration. No other cell can change because every intermediate port in a transaction belongs to the current cell.')
h2('Many instructions')
para('Induct on the number of source instructions. At zero, the loaded configuration matches. If it matches before a source step, the local result gives the matching configuration after a positive finite traversal. The next induction step can use the identical local theorem because the ready invariant was restored. The halt route is separate. For the converse, a deterministic path to HALT must contain the entire positive first transaction. Cancel it and induct on the remaining path length; it cannot stop inside a transaction or at an undeclared sink.')
h2('Unbounded memory and finite boards')
para('No finite board is universal by itself: finitely many sites give finitely many states. For each finite source run, however, the initial nonblank support and all visited addresses fit inside a sufficiently large finite interval. Every extension of that interval reproduces the same run. A board that attempts to leave its interval signals capacity, never HALT. On the infinite ideal line, nonhalting corresponds to primitive paths of arbitrary finite length.')
callout('WHAT LEAN CHECKS','Direct.universal establishes the two directions, including the final state, absolute head location and tape. It is a theorem of the ideal switch model; it does not prove that the exact cell can be assembled from unmodified VTech parts.')
footer()
section('40 / FIXED UNIVERSALITY','Can the program be data?','A more demanding statement about the order of two quantifiers.')
para('In the direct proof, for each machine M we choose a wiring C(M). Different programs require different wires. A universal interpreter must instead have one wiring C that accepts a description of any M as part of its initial data. The same machine then carries out the instructions encoded in that data.')
top=y-6
box(M+10,top-50,145,43,'Program M','direct compilation')
box(M+210,top-50,145,43,'Circuit C(M)','wiring varies')
arrow(M+155,top-29,M+210,top-29)
box(M+10,top-122,145,43,'Program M + input','encoded inscription')
box(M+210,top-122,145,43,'Fixed circuit C','wiring unchanged')
arrow(M+155,top-101,M+210,top-101)
text('∀ M ∃ C(M)',M+376,top-29,12,'Bold',green)
text('∃ C ∀ M',M+376,top-101,12,'Bold',green)
y=top-145
para('The fixed construction uses a deletion-two tag system as an intermediate language. A tag system contains a finite word and a table of productions. For a word abv, remove its first two letters a,b, and append the word assigned to a. Only the first letter selects the production. A distinguished first letter stops the machine.')
table(['rule','starting word','result'],[['a → bc','aab','bbc'],['b → ab','bbc','cab']],[140,170,CW-310],11,30)
para('This is an example of a compiler pipeline: translate a binary tape machine to tag rules, represent those rules and their data as an inscription on a fixed four-symbol tape interpreter, then realize that interpreter by ideal marble cells. The proof must show that every simulated move advances and that the final inscription preserves the answer.')
callout('WHY THE EXTRA WORK?','A machine that only halts when a source machine halts might destroy the source output. Universality as a computation of functions must also recover the final state and tape, by a fixed decoding procedure.')
footer()

section('41 / TAG ENCODING','A tape becomes three integers','The head bit and the two halves of the tape carry all the information.')
para('Take the binary tape with head at address i. Let the scanned bit be σ. Encode the cells to its left as m, nearest bit of weight 1, the next of weight 2, and so on. Encode the right half similarly as r. Zeros infinitely far away contribute nothing. Together with the control state, (m,σ,r) determines the tape relative to the head.')
table(['source movement','left number','scanned bit','right number'],[['write w, right','2m+w','r mod 2','floor(r/2)'],['write w, left','floor(m/2)','m mod 2','2r+w']],[145,119,120,CW-384],11,30)
para('For instance, if m=1, σ=0 and r=6, writing 1 and moving right gives m′=3, σ′=0, r′=3. Verify it by drawing the six nearest tape squares. The arithmetic simply shifts one binary representation and extracts the nearest bit.')
para('The tag-language construction encodes m and r in unary repeated letter-pairs, and stores (q,σ) in the letter types. A right move doubles the left count and adds w by appending two pairs per old pair, with one extra if w=1. Deleting adjacent pairs from the right block retains its parity as the next scanned bit while halving its count. Phase-specific letters preserve which operation and instruction are in progress. The left move interchanges the roles.')
para('The source manuscript proves these word transformations, including the case of an empty block. It uses output terminal letters in identical pairs. Deleting a pair and appending the same pair rotates it rather than destroying its information. This allows the fixed interpreter to finish its stopping pass and still expose the whole answer.')
callout('PROOF OBLIGATION','Each ordinary source instruction must expand into a positive finite number of tag deletions, not an arbitrary sequence that can stop early. Cocke and Minsky’s deletion-two construction is the historical basis. The UMC proof explicitly carries state, scanned bit, and both half-tape counts through its terminal encoding.')
footer()

section('42 / THE FIXED CELL','Seven states, four symbols','The interpreter is a single repeated cell, designed once.')
para('The fixed machine uses Minsky’s seven-state interpreter of tag systems. Its alphabet is 0, y, 1, A. For each state and symbol the following transition specifies the new symbol, direction and next state. H is the sole halt. The program book and input are inscribed into the tape; the transition table itself never changes.')
table(['state','0','y','1','A'],[
['q1','0L1','0L1','1L2','1L1'],['q2','yR2','0L1','AR2','yR6'],
['q3','H','yL3','AL3','1L4'],['q4','yR5','yL4','1L7','1L4'],
['q5','yL3','yR5','AR5','1R5'],['q6','AL3','yR6','AR6','1R6'],
['q7','yR6','0R7','1R7','0R2']],[CW/5]*5,11,27)
para('An entry “0L1” means write 0, move left, enter state q1. Each symbol uses two stored bits. A cell has seven incoming state ports. Reading the high bit preserves the state identity; reading the low bit uses fourteen possible (state, high-bit) entrances. Shared read groups and blind restoration routes implement every case. The cell costs 1,666 ideal switches. The construction favors a simple checked proof, not small size.')
para('The 28 local cases are checked against the actual serialized wiring, with a 1,500-visit bound. All symbol-bearing copies and auxiliary switches must finish in their ready-bank pattern. For example, (q2,y) writes 0 and leaves left in q1 after 1,252 visits. An omitted final auxiliary restore can leave the displayed tape correct for six moves and fail at the seventh.')
callout('THE SAME INDUCTION','Once every local case has its first-exit contract and full-state restoration, repeating cells gives the same local-to-global induction as Lesson 39. This is the mathematical reason to formalize a boundary contract, not just a large simulation.')
footer()

section('43 / THE FIXED PROOF','Following the program book','Why loading a program really changes the computation.')
para('Each tag letter a receives a unary code A followed by c(a) copies of y. Its code is one plus the number of output-symbol slots in the preceding productions. The encoded rule book lies to the left of the data word, and the interpreter begins at a fixed entrance at cell zero. The seven-state table marks data and book positions, counts leftwards to select a production, copies its output to the right end, then restores the rule book.')
para('The encoded word I(a)I(b)I(v) is transformed into I(v)I(ρ(a)) with an enlarged blank gap. Here I denotes the letter encoding, ρ is the production table. This is exactly one deletion-two tag step. The proof separates selection, copying and restoration, then concatenates these positive simulations. At the stopping production, the terminal payload consists of repeated identical letter pairs containing the source state, scanned bit, and counts for both halves of the tape.')
para('The terminal sweep preserves the payload: pairs rotate intact until a delimiter, then the final traversal restores temporary marks. The fixed decoder reads the header and counts, and reconstructs each half with binary remainders. A stop on the marble graph therefore produces the original machine’s exact output, not just a boolean “halt”.')
h2('The theorem in both directions')
para('Forward: source steps become tag steps, tag steps become table moves, and table moves become positive switch traversals. If the source halts, the terminal sweep and decoder recover the result. Backward: determinism makes each simulated positive segment a prefix of any putative halting run. Cancel segments until the source has halted. Otherwise an earlier halt would contradict the segment contract. For any halting computation the finitely many cells touched fit in a finite extension; capacity is distinct from HALT.')
callout('TWO INDEPENDENT PROOFS','Seven.universal is the fixed-wiring theorem, and Direct.universal is the per-program wiring theorem. The former verifies the interpreter and explicit encodings; the latter uses the marker cell. Both recover output. Full formal lemmas and encoder details are in One Marble, Two Proofs, referenced in Appendix C.')
footer()

section('44 / PRIOR ART','What our machine shares with others','The important comparisons are local mechanisms and simulation contracts.')
para('<b>Neil Bickford, <link href="https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/" color="#355D4F">Marble Runs and Turing Machines</link> (2014).</b> A double-switch mechanism gives branching state at a local component. A caller marker and restoration can turn destructive readings into reusable memory. Our native formal reconstruction is not identical to the published argument; its added tape-cell proof is our extension.')
para('<b>Lenny Pitt, Turing Tumble.</b> Gear-linked bits, conditional second traversals and a trigger allow repeated computation with gravity-fed marbles. An ordinary simulated step uses a release protocol rather than returning a single travelling marble. A reservoir supplies gravitational energy; it can in principle be replenished. Our powered return uses electricity to raise a carrier instead. Logical continuation, carrier and energy are distinct concepts.')
para('<b>Ani, Demaine, Hendrickson and Lynch.</b> Input/output gadgets, the toggle with toggle line, and edge duplication are prior art for our ideal switch algebra. Their Factorio construction distinguishes material and synchronizes separate stored copies with a travelling pair. The special contribution of our toy-inspired room is a resident helper, one data lever and two causal barrel meetings with a specified direct-read lower bound.')
para('<b>Delay-insensitive circuits.</b> The idea that correctness must not depend on relative delays has a long history, including conservative asynchronous and Brownian circuits. Our result is not the invention of delay-insensitivity. It is a concrete realization and scoped obstruction in the declared mechanical component model.')
callout('THE SHARED MATHEMATICAL VIEW','A stateful port component maps an incoming port and retained state to an outgoing port and updated state. A graph of fixed connections composes such components. Local correctness, readiness for another call, storage extension and halt/output correspondence give a simulation theorem. The proof pattern is shared; the physical mechanisms and resources need separate evidence.')
footer()

section('45 / LAYERS','A compiler is a chain of maps','Now return to the general computer.')
para('The previous proofs show that ideal switches are sufficient to compute. They do not tell us how to make programming pleasant or computation efficient. We want a chain of representations so that the same program may be expressed in source code, instructions, local switch traversals, and eventually mechanical parts.')
table(['layer','representation','what changes'],[
['L5 MarbleC','source text, variables, statements','source meaning'],
['L4 Marbly','assembly instructions, ROM, data','instruction state'],
['L3 MarbleCore','registers, arithmetic, memory blocks','block state'],
['L2 UMC-IR','fixed directed S/L graph + bit array','one local switch visit'],
['L1 VTech-Net','one-barrel asynchronous room graph','one native contact'],
['L0 VTech-Geom','parts, poses, ports, rails, lifts','physical motion']],[128,216,CW-344],10,30)
para('IR means intermediate representation. ROM means read-only memory for program instructions. The compiler chain exposed to a student consists of three adjacent translations: MarbleC → Marbly, Marbly → UMC (elaborating hardware blocks), and UMC → VTech-Net. Geometry is the subsequent placement and routing problem inside the VTech backend. A graph is not a layout.')
para('A component contains a finite tree of instances. Wires may connect its descendants in cycles; the hierarchy itself is not cyclic. Flattening replaces each composite box by its leaves with fresh instance identifiers, preserving ports and wiring. This is standard netlist elaboration. Feedback is a connection, not recursive creation of new hardware.')
callout('NO BYPASS','The compiler consuming Marbly sees only the assembly artifact; it cannot ask a MarbleC evaluator for the answer. The VTech compiler sees only the ideal graph and initial state. A simulator advances its own representation and receives no higher-layer computed result.')
footer()

section('46 / A TINY PROGRAM','Flip one bit, preserve another','The first independent end-to-end stack lesson.')
para('We now return to the smallest source program worth testing: a bit x and an unrelated bit frame. In computer science a frame condition says what remains untouched. If the computation changes x correctly but corrupts frame, it is incorrect. Test both initial values for both bits.')
mono('bit x = 0;\nbit frame = 0;\nflip(x);\nhalt();')
table(['x initially','frame initially','x after','frame after'],[['0','0','1','0'],['0','1','1','1'],['1','0','0','0'],['1','1','0','1']],[CW/4]*4,11,26)
para('MarbleC assigns x to bit 0 and frame to bit 1. The source executor reads the statement flip, updates only the named variable and records the boundary. The first compiler emits text assembly and initial data, not the result of interpreting the source.')
mono('I0: TGL 0, I1, I1\nI1: HALT')
para('TGL means toggle a bit and choose the next instruction based on its old value. Both continuations are I1 in this program. On the instruction-level machine, TGL changes x and jumps to I1, which then halts. The other two supported instructions in this small teaching ISA are JMP (unconditional jump) and TEST (branch on a bit without changing it). This is the four-opcode bit ISA, separate from the verified sixteen-opcode Marbly-8 CPU.')
callout('A REAL NEGATIVE CONTROL','Two identical continuations hide a branch-selection bug. Test TGL with distinct destinations for old bit 0 and 1. Swapping them must change which HALT is reached. The actual test harness checks this, rather than merely checking the toggled bit.')
footer()

section('47 / FLATTENING','The machine below an instruction','Build the netlist, then execute only local updates.')
para('The second compiler assembles the Marbly instruction text into a ROM and loads it into a fixed shared-ALU bit CPU. The CPU is an actual ideal switch graph with 136 sites, each storing one routing bit q. Every site has three outlets, so 408 fixed wire entries specify all continuations. The two instruction-entry addresses are 51 and 107.')
para('An inlet (site j, entrance S or L) is encoded as a single integer called the <b>cursor</b>: 2j for S, 2j+1 for L. The marble is the control token located at that address. On entry, read old q from the site. Its output r is q for S, or 2 for L. Set the stored bit to 1−q and take the fixed wire W(j,r). No other bit changes.')
mono('j = cursor // 2\nentrance = cursor % 2\nold = bits[j]\nr = 2 if entrance == 1 else old\nbits[j] = 1 - old\ncursor = W[j][r]')
para('This pseudocode expresses the actual local rule in sl-network.mjs, not a shortcut invoking a source instruction. The HALT address −2 is a distinguished terminal outside the set of ordinary inlet addresses. A wire to a fault terminal is never evidence of successful completion.')
callout('A SIMPLE CHECK BY HAND','Initial cursor 51 means site 25, L. Its bit is 1. L chooses outlet 2, flips to 0, and wire W(25,2)=48 sends the marble to site 24, S. In Appendix A you can follow every step in exactly this fashion; Appendix B gives every wire and initial routing bit.')
footer()

section('48 / AN INSTRUCTION IS A TRACE','What happens between I0 and I1?','One high-level operation is a whole lower-level traversal.')
para('When the control first reaches a designated instruction entrance or HALT, we record a completed boundary. From I0 the actual graph executes 94 switch visits before reaching I1, then 16 visits before HALT. The sequence is not a 110-step software emulation of the answer: each visit reads one retained bit and follows one fixed wire.')
table(['visit','site','entry','old','out','new','next cursor'],[
['1','25','L','1','2','0','48'],['2','24','S','1','1','0','53'],['3','26','L','1','2','0','54'],['4','27','S','1','1','0','49'],['5','24','L','0','2','1','50']],[65,65,65,65,65,65,CW-390],10.5,23)
para('Try predicting visit 2 with the wire table: cursor 48 enters site 24 through S. Its old bit 1 selects outlet 1, flips to 0, and sends the marble to cursor 53. On visit 5 that same site is entered through L, so the old bit is now 0, the fixed outlet is 2, and the bit returns to 1. This is reuse of actual retained state. The remaining visits are in Appendix A.')
table(['checkpoint','cursor','decoded x','decoded frame'],[['initial','51','0','0'],['after TGL','107','1','0'],['after HALT','−2','1','0']],[180,100,110,CW-390],11,23)
para('A receipt records the starting state, every local visit and the ending state. Replay checks the entire retained array at boundaries, including ROM, temporary markers and the untouched frame bit. A high-level interpreter may check the result but never steer the marble.')
callout('WHY NOT COUNT ONE PER LINE?','A source statement may lower to several instructions, and each instruction to many component visits. The teaching slice has a one-to-one statement/instruction correspondence for flip and halt; more general compilers need a simulation that relates whole finite paths, not a promise that all instructions have equal size.')
footer()

section('49 / THE THIRD COMPILER','Ideal switches become rooms','A separate native machine executes local contacts.')
para('For each of the 136 ideal sites, the third compiler creates an instance of the seven-site conditional barrel room. It copies the three external wire destinations, creates the local room internals and initializes its resident helper. There are 952 computational native component sites, excluding passive merges, supports, tracks and lifts. The native simulator does not execute an S/L update as a host-language shortcut: it visits the barrel, levers and sorters according to their local rules.')
para('A sense always costs two contacts when no prior return remains; a line call has budget twelve. In the 110-crossing witness, the weighted total budget is 770 native contacts. Some may remain pending when the control reaches HALT.')
table(['schedule','done contacts','pending contacts','total'],[
['control first; hold','672','98','770'],['helper first; drain','770','0','770'],['random; hold','742','28','770']],[160,112,155,CW-427],10,28)
para('The native simulator has an independent retained data array and return-stage array. At each control exit it projects the bit and next cursor back to the ideal representation. The local room contract implies that the projection agrees for every admissible completed schedule, provided the actual initial native state matches the ideal one. Outstanding helper work is never silently reset.')
callout('THEOREM VS. THIS RUN','The established Lean theorem replayCheck_native relates accepted ideal receipts to native schedules. The eight concrete first-exit receipts for this bit lesson were accepted by the executable checker. Direct reduction into a kernel proof exhausted the process budget; those eight concrete proof obligations remain open. Tests are not a substitute for a Lean theorem.')
footer()

section('50 / PHYSICAL REALIZATION','Where gravity enters','Logical connectivity does not guarantee a buildable layout.')
para('A port graph specifies destinations independent of position. A geometric implementation assigns each part a pose, a shape and oriented inlet/outlet frames. Every connecting path must use actual pieces whose ports meet, whose swept volumes have clearance, and whose slope, capture and support are adequate for a moving marble.')
para('There is a useful algebraic distinction: concatenating two transparent transports is again a transparent transport semantically. Physically their height changes add. If h is height, the net height change around a closed cycle is zero; downhill paths dissipate usable energy, so powered lifts must restore it. A lift can be composed from repeated qualified lift parts; an invented long upward shaft is not a stock part.')
top=y-6
box(M+10,top-47,155,39,'upward lift','energy from motor')
box(M+330,top-47,155,39,'downhill track','gravity')
arrow(M+165,top-27,M+330,top-27);linepath([(M+407,top-47),(M+407,top-90),(M+87,top-90),(M+87,top-47)],clay)
text('closed cycle: net height change = 0',M+121,top-111,10,'Bold',green)
y=top-130
para('A sufficient physical refinement rule is this: every allowed arrival at a component reaches its next checkpoint in finite time and has the correct observed state and port; the delivered arrival must be admitted by the next component. Induction then composes the rule across connections. We still need measurements of real switch and sorter behavior, capture, mating geometry, supports and lifts to justify those assumptions.')
callout('ONE ASSEMBLY, TWO RENDERERS','A static part view and a lattice view must use the same instance identities, poses, occupancy and links. Semantic execution changes only modeled state and position. A physics engine must observe contact, motion and state change independently, not update them to agree with the semantic model. The physically qualified backend is open.')
footer()

section('51 / VERIFICATION','How a proof survives a compiler','A chain of commuting diagrams, rather than one giant assertion.')
para('Let the abstract machine have state a and the lower-level state be b, with projection π(b)=a at a public boundary. Execute one abstract step, or run the lower-level circuit to its next boundary. A simulation theorem says that the projected results agree, that progress reaches the boundary, and that all needed invariants hold again.')
top=y-5
box(M+30,top-48,145,40,'abstract a')
box(M+335,top-48,145,40,'abstract a′')
box(M+30,top-142,145,40,'concrete b')
box(M+335,top-142,145,40,'concrete b′')
arrow(M+175,top-28,M+335,top-28);arrow(M+175,top-122,M+335,top-122)
arrow(M+102,top-102,M+102,top-48);arrow(M+407,top-102,M+407,top-48)
text('one step',M+218,top-18,10,'Bold',green);text('finite traversal',M+205,top-112,10,'Bold',green)
text('π',M+115,top-76,15,'Text',green);text('π',M+420,top-76,15,'Text',green)
y=top-160
para('Prove this for each adjacent layer. Composition gives the outer relation. For the deterministic ideal graph, expanding a hierarchical receipt must recover the same ordered trace. For the asynchronous room layer, many interleavings may implement the same abstract transition, so correctness is weak refinement at declared boundaries, not exact equality of physical schedules.')
para('A fast executor may summarize a block only if its specification is connected to an elaboratable blueprint by a proved preservation and progress theorem. Translation validation checks a compiler’s concrete output instead of trusting the compiler itself. Lean is the proof checker; Python or JavaScript may produce the artifact. Tests execute both engines, and negative tests check that breaking an important link is detected.')
callout('PAUSE HONESTLY','At a completed instruction boundary all layer states can be related. During an unfinished traversal, the abstract instruction may still be in progress: show the current local state and the last completed abstract state, rather than inventing a half-executed source value.')
footer()

section('52 / THE PROGRAMMABLE MACHINE','From a bit CPU to Von-Marble','The first fully verified CPU and the intended larger system.')
para('The four-opcode bit example is a small lesson. The separately developed Marbly-8 machine has sixteen supported opcodes, shared registers, arithmetic/logic and 16×8 RAM. The marble’s instruction entrance represents the program counter. The same fixed graph reads a program loaded into sixteen 12-bit Harvard ROM words. Loading another program changes the initial ROM bits, not the wiring. The instruction ROM remains read-only during execution; the writable RAM is separate.')
para('The existing conditional CPU proof gives one completed instruction for every legal locally ready state of the fixed eight-bit architecture, with fault separated from HALT. A program computing Fibonacci reached B=89 after 57 instructions. It is a separate netlist from the two-bit adder and the current bit-ISA teaching slice. Larger word sizes, logarithmic TreeRAM and a general C frontend remain engineering and proof work.')
para('In a future fast engine, an arithmetic block can execute a proved macro-step, with a receipt that describes its exact local traversals. A microscope can then expand those traversals in the ideal or native model. Contact budgets are counts, not clock speed. A memory tree reduces address-route depth while its physical pieces still consume area, height and energy.')
callout('THE ROAD AHEAD','Small gates, shared memory, arithmetic blocks, a general instruction machine, tic-tac-toe, numerical kernels, and finally a tiny transformer before GPT-2. At each stage the next circuit must have separate tests for its own behavior and for every adjacent compilation boundary. A large program running in an accelerated model is not proof that the same stock toy assembly exists.')
footer()

# Source-pinned exact appendix.
import json,re,hashlib
S=D.parents[1]/'lab/vertical-slices'
raw=(S/'BitFlipData.lean').read_text()
def numbers(st):return list(map(int,re.findall(r'-?\d+',st)))
circ=next(l for l in raw.splitlines() if l.startswith('def circuit '))
wire=numbers(re.findall(r'#\[([^\]]*)\]',circ)[0])
entries=numbers(re.findall(r'#\[([^\]]*)\]',circ)[1])
init=None; events=[]
for ix in [0,1]:
 l=next(l for l in raw.splitlines() if l.startswith(f'def receipt00{ix} '))
 a=re.findall(r'#\[([^\]]*)\]',l)
 start=numbers(a[0]); ev=[numbers(x) for x in re.findall(r'⟨([^⟩]*)⟩',a[1])]; end=numbers(a[2])
 if init is None:init=start[:];bits=start[:];cursor=entries[0]
 assert bits==start
 for site,entrance,old,out,new,nextpos in ev:
  assert cursor==site*2+entrance and bits[site]==old and out==(2 if entrance else old) and new==1-old and wire[3*site+out]==nextpos
  events.append([len(events)+1,cursor,site,'L' if entrance else 'S',old,out,new,nextpos])
  bits[site]=new;cursor=nextpos
 assert bits==end
assert len(wire)==408 and len(events)==110 and cursor==-2
assert sum(12 if e[3]=='L' else 2 for e in events)==770

for i in range(0,110,28):
 section('APPENDIX A / REPLAY',f'Every crossing: {i+1}–{min(i+28,110)}','Initial x = 0, frame = 0 · shared-ALU bit CPU. One line is one local visit.')
 table(['#','cursor','site','port','old q','out','new q','next'],events[i:i+28],[55,65,65,60,65,60,65,CW-435],10,18)
 para('Read the initial state and fixed wire table in Appendix B. The cursor and old routing bit determine the outlet; update only the addressed bit. Continue from the next cursor. Crossing 94 reaches instruction I1 at 107. Crossing 110 reaches the genuine HALT sink at −2.',10.5,15)
 footer()
for i in range(0,136,34):
 section('APPENDIX B / NETLIST',f'Every wire: sites {i}–{i+33}','Initial routing bit q and the fixed destination of each of three outlets.')
 table(['site j','initial q','W(j,0)','W(j,1)','W(j,2)'],[[j,init[j],*wire[j*3:j*3+3]] for j in range(i,i+34)],[CW/5]*5,9.7,16)
 para('Nonnegative destinations are encoded inlet addresses. An even address 2j enters S; an odd address 2j+1 enters L. −2 means HALT; the other declared terminal is a fault. The wire table is identical across the four x/frame inputs; only initial loaded bits vary.',10.3,14)
 footer()

section('APPENDIX C / REPRODUCTION','What the evidence does and does not say','Pinned evidence and proof index; not part of the teaching sequence.')
table(['artifact','evidence'],[
['Direct universality','Direct.universal; Direct.instruction_exact'],
['Fixed universality','Seven.universal; Seven.finite_universal'],
['Local/model composition','FullImportCheck.replayCheck_sound'],
['Native refinement','FullImportCheck.replayCheck_native'],
['Native initialization','replayCheck_native_from_rest'],
['Marbly-8 CPU','frozen Gate 1A; 16/16 opcodes'],
['Physical placement','conditional model; stock qualification open']],[CW*.39,CW*.61],10,28)
para('The two-bit model passed 160 repeat runs (all 16 operand pairs), plus 211 independent wire removals and 208 displaced-part controls. This is discrete model evidence, not 160 hardware experiments. In the separate first compiler slice, four inputs, four architecture strategies, and five native schedules yield 80 executions and 13 named tests; 816 older frontend regression cases also passed.')
para('The first slice is staged against VTech 4fac0cf3b1f9212f0f02c173bac342e6f7508ca2; the eight-bit proof is pinned at c751a9b34fa535dce3db650bf7333e9c00191484. The book does not imply these have been merged to main. Source receipts are BitFlipData.lean and bit-receipt.json, generated by the three compilers and independent engines in research/vtech/lab/vertical-slices. Lean 4.24.0 rebuilt 82 pinned dependencies and audited the three general checker theorems with standard axioms only. Concrete kernel acceptance is still open.')
para('The earlier 208-part model is pinned at 5ee2a4280a07056899096457b91a56af565f4376. See the VTech branch collector-adder2-plan.json, collector-adder-machine.mjs, and lesson images. All renderings in the first two parts are model views or port schematics.',10.3,14)
footer()

section('APPENDIX C / SOURCES','Read the research papers','The booklet explains the construction; these are the formal sources.')
para('<b>UMC, One Marble, Two Proofs.</b> <link href="https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality/UMC-Universality.tex" color="#355D4F">Source manuscript</link>. Sections 1–6 give the local and global simulations; §§7–12 give the fixed tag interpreter, §§13–15 the direct compiler, §17 the conditional passage theorem, §18 the proof index.')
para('<b>UMC, Universal Computation in a Marble Run: Two Meetings at a Barrel.</b> <link href="https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/marble-rush-fun-edition/FUN.tex" color="#355D4F">FUN draft</link>. Conservation obstruction, one-barrel room, phase lower bound and universality.')
para('<b>L. Pitt (2023).</b> <link href="https://arxiv.org/abs/2110.09343" color="#355D4F">Turing Tumble is Turing-Complete.</link> Theoretical Computer Science 948, 113734. Theorem 5.4, and §6 for alternative arrangements.')
para('<b>H. Ani, E. D. Demaine, D. Hendrickson, J. Lynch (2023).</b> <link href="https://erikdemaine.org/papers/GadgetsIO_TCS/" color="#355D4F">Trains, Games, and Complexity: 0/1/2-Player Motion Planning through Input/Output Gadgets.</link> Theoretical Computer Science 969, 113945. Toggle line and edge duplicator; §5.4, Figs. 41–42 for material sorting.')
para('<b>M. L. Minsky (1967).</b> <i>Computation: Finite and Infinite Machines.</i> <link href="https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf" color="#355D4F">Primary excerpt</link>. §14.1 for two counters; §14.8.1 for the seven-state tag interpreter. <b>J. Cocke and M. Minsky (1964).</b> <link href="https://research.ibm.com/publications/universality-of-tag-systems-with-p-2" color="#355D4F">Universality of tag systems with P=2.</link> JACM 11(1), 15–20.')
para('<b>Further reading.</b> The FUN manuscript’s related-work section covers Bickford, early mechanical rockers, conservative delay-insensitive and Brownian circuits. See also Chalcraft and Greene, <link href="https://monochrom.at/turingtrainterminal/Chalcraft.pdf" color="#355D4F">Train Sets</link> (Eureka 53, 1994), and Libbey’s <link href="https://patents.google.com/patent/US3006082A/en" color="#355D4F">binary-computation device</link> (1961). The generic UMC boundary papers investigate when a marble may stop and which abstraction boundaries preserve computation. They should be read as separate mathematics, not as new stock-hardware demonstrations.')
footer()

section('APPENDIX D / MARKER','Two callers, one return path','The finite gadget beneath the direct compiler.')
para('Begin with two equal shared-switch bits U and V. Call A: V.L then U.S; call B: U.L then V.S. In either case the old bit of the sense site is reported and both bits flip. Distinct final sense sites preserve the caller; now their equal state is restored. This gives the two equally behaving operations U and V on one logical bit (here we reuse the letters to name the pair’s two ports).')
para('To duplicate an otherwise one-return path P, initialize the pair at 1 in routing-bit coordinates. Wire the end of P to U, U’s 1 outlet to V, and V’s 1 outlet to P. Keep U’s and V’s 0 outlets distinct. A call directly entering P executes P, U₁, V₀; the pair returns to 1. A call entering V executes V₁, P, U₀; the pair also returns to 1. Each reaches a distinct return outlet, visits P exactly once, and adds four primitive S/L visits (two pair calls).')
table(['call','path','pair states along calls'],[['enter P','P → U₁ → V₀','1 → 0 → 1'],['enter V','V₁ → P → U₀','1 → 0 → 1']],[120,200,CW-320],11,29)
para('The original through line of a switch plus two applications of this duplicator yields three independent one-return blind paths on that switch, at a total of five ideal sites. A flag has two such copies, one for either result lane, giving ten sites. The same state is read, set and cleared without duplicating independent unsynchronized memories.')
callout('EXERCISE','If you omitted the final V or U call, the pair would finish in state 0, and the next request would take a different branch. A ready-state invariant matters precisely because later behavior depends on what earlier calls leave behind.')
footer()

section('APPENDIX D / MARKER','The ten-site flag: exact wiring','Here is the complete local netlist used in the mathematical direct proof.')
para('Use the same address convention as Appendix B: S is 2j, L is 2j+1. The mark copies are sites 0,1; eight auxiliary sites start at 1. Set enters at address 1. Query lane 0 enters at 0, lane 1 at 2. E means set completed, M means miss, H means hit; these named external exits are fixed destinations when inserted in a caller bank.')
table(['site','S outlet 0','S outlet 1','L outlet 2'],[[0,9,13,7],[1,17,5,15],[2,'H1',5,6],[3,11,1,4],[4,'M0',9,10],[5,3,1,8],[6,'H0',13,14],[7,19,3,12],[8,'M1',17,18],[9,'E',3,16]],[CW/4]*4,11,24)
para('From a clear flag, set flips both mark copies and exits at E after 18 visits, leaving both marks one; auxiliary bits are all restored. From a clear flag a query on either lane exits at its matching miss after 10 visits and restores the clear marks. From a set flag either query hits after 6 visits, clearing both marks. These five cases can be checked by applying the local rule to the table; then the direct compiler’s scan lemma follows by induction on the number of preceding clear flags.')
callout('WHAT YOU CAN REPLAY','Take mark bits 0,0 and auxiliaries all 1. Start at 1; repeatedly use the rule of Lesson 47 and the table above until E. At the resulting state, start at query 0. Both mark copies must clear and the last port must be H0, with all eight auxiliaries again 1. This is the concrete local evidence supporting the larger tape proof.')
footer()

section('APPENDIX D / VOCABULARY','A small dictionary','Return here whenever a new abstraction seems unfamiliar.')
table(['term','meaning'],[
['port / inlet / outlet','named place where a token enters or leaves'],
['cursor','encoded address of the active inlet, 2j or 2j+1'],
['retained state','information that remains when the marble leaves'],
['frame condition','unrelated state must be unchanged'],
['helper','resident second marble; it never leaves its room'],
['pending return','one or two helper contacts remain after first exit'],
['boundary / checkpoint','declared completion point where layers agree'],
['receipt','replayable finite record of local transitions'],
['ready state','full precondition for another safe call'],
['netlist','instances and connections, not physical coordinates'],
['refinement','lower-level execution preserves abstract meaning'],
['L0','geometry and physical behavior; not yet qualified'],
['Gate 1A','verified fixed eight-bit CPU milestone, conditional L1'],
['universality','all computable programs via extensible ideal memory']],[CW*.34,CW*.66],10,27)
para('In the repository a gate is a project qualification milestone, as distinct from a Boolean logic gate. The narrative uses the mathematical objects; milestone labels belong in the evidence appendix.')
footer()

c.save()
print('wrote',page,'pages; verified all 110 crossings from the full 408-entry wire table')
