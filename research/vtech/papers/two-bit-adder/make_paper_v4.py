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
W,H=A4; M=44; CW=W-2*M
ink=HexColor('#23382F'); green=HexColor('#355D4F'); muted=HexColor('#62746B'); clay=HexColor('#B55320'); amber=HexColor('#E9BA36'); light=HexColor('#F4F3EF'); pale=HexColor('#E8EFE5'); line=HexColor('#DADFD6'); blue=HexColor('#2768AE')
c=canvas.Canvas(str(D/'UMC-Two-Bit-Adder-Student-v4.pdf'),pagesize=A4);c.setTitle('Two numbers, five toggles, one marble');c.setAuthor('UMC Project · Student companion');page=0;y=0
def text(s,x,yy,size=11,font='Text',col=ink):
 c.setFillColor(col);c.setFont(font,size);c.drawString(x,yy,s)
def para(s,size=12,leading=17.3,space=10,x=M,w=CW):
 global y
 sty=ParagraphStyle('p',fontName='Text',fontSize=size,leading=leading,textColor=ink,spaceAfter=0)
 p=Paragraph(s,sty);_,h=p.wrap(w,H);p.drawOn(c,x,y-h);y-=h+space
def h2(s):
 global y
 y-=5;text(s,M,y,15,'Bold',green);y-=17
def section(k,title,sub=None):
 global page,y
 page+=1;c.setFillColor(white);c.rect(0,0,W,H,fill=1,stroke=0);text('UMC  /  STUDENT SERIES',M,H-33,9,'Bold',green);c.setStrokeColor(line);c.line(M,H-43,W-M,H-43);text(k,M,H-70,10,'Bold',clay)
 size=min(28,28*CW/pdfmetrics.stringWidth(title,'Bold',28));text(title,M,H-107,size,'Bold',ink);y=H-128
 if sub:para(sub,11,15,13)
def footer():
 if y<47:raise RuntimeError(f'page {page} overflow y={y}')
 c.setStrokeColor(line);c.line(M,39,W-M,39);text('TWO-BIT ADDER  ·  MODEL CANDIDATE  /  L0 OPEN',M,25,8,'Bold',muted);c.setFillColor(muted);c.setFont('Mono',9);c.drawRightString(W-M,25,f'{page:02}');c.showPage()
def pic(f,maxh,cap=None):
 global y
 img=ImageReader(str(D/f));iw,ih=img.getSize();w=min(CW,maxh*iw/ih);h=w*ih/iw;c.drawImage(img,(W-w)/2,y-h,w,h,mask='auto');y-=h+8
 if cap:para(cap,9.5,13,10)
def callout(label,s):
 global y
 sty=ParagraphStyle('box',fontName='Text',fontSize=11.2,leading=15.5,textColor=ink);p=Paragraph(s,sty);_,h=p.wrap(CW-26,H)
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

section('01 / THE QUESTION','Two numbers, five toggles, one marble','A student companion to the UMC project · from addition to universality')
para('Can we add two small numbers using nothing but a marble run? We will let two inputs A and B range from 0 to 3. The answer can be as large as 6, so we need three bits to store it.')
para('We will derive the adder from rails, a one-bit toggle, route selection, feedback, and a binary counter. Then we extend the ideas to INC, DECJZ, and Minsky’s two-counter machines. Each lesson separates the two-dimensional connection graph from the three-dimensional model. The final circuit is built from the same local rules, not from a numerical shortcut.')
pic('parts.png',260,'Opening figure. The current two-bit connected model, captured from the running UMC-View. This is a source-inspired static geometry model, not a photograph or a stock-fit verified assembly.')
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

section('20 / THE VERIFIED STACK','How the layers relate','Two implementations of addition must not be conflated.')
para('At the top level the task is simply add(A,B). There are two legitimate implementations: the small dedicated component graph in this paper, and a program on the general Marbly-8 CPU. They agree on the mathematical output, but they are not the same circuit or trace.')
table(['layer','artifact / role','status for this adder'],[
['L5 MarbleC','return a + b;','specification, not compiled here'],
['L4 Marbly','LDIA, LDIB, ADD, HALT','separate 8-bit CPU route'],
['L3 MarbleCore','registers / ALU / RAM','dedicated DEC + INC analogous'],
['L2 UMC-IR','ideal shared-switch graph','direct T-gate graph differs'],
['L1 VTech-Net','7-site asynchronous rooms','not used by direct T-gate design'],
['L0 VTech-Geom','placement, tracks and lifts','208-part model; stock fit open'],
['UMC-View','passive projection and trace','same bound assembly, two views']],[100,165,CW-265],9.4,27)
h2('The corresponding Marbly-8 program')
mono('LDIA 2\nLDIB 3\nADD       ; B := A + B\nHALT')
para('This program belongs to the independently verified 16-opcode Marbly-8 architecture (the <b>noite-feliz-89</b> snapshot). Its instruction visits would expand into that CPU’s shared-switch netlist and conditional asynchronous room refinement. The compact adder instead specializes the task directly to five read-and-flip gates; its DEC/INC/HALT tags are observed component boundaries, not Marbly opcodes. No claim is made that MarbleC or Marbly currently automatically synthesizes this compact layout.')
callout('A CENTRAL DESIGN PRINCIPLE','To bind the layers, prove a simulation at each boundary. A macro-step receipt must expand to the same leaf events; a geometric placement must realize the same ports and local state transitions. Output equality alone is not sufficient.')
footer()

section('21 / QUALIFICATION','What is proved, what is tested','A reproducible result with a deliberately visible limit.')
table(['evidence','result'],[
['Mathematical contract','All 16 input pairs; proof on page 17'],
['Deterministic repeated tests','160/160 (10 per pair)'],
['Completed leaf visits','32,400; all 208 leaves reached'],
['Modeled wheel visits','5,580'],
['Observed DEC/INC/HALT boundaries','640'],
['Each wire removed independently','211/211 rejected'],
['Each part displaced independently','208/208 rejected'],
['Coarse occupancy screen','12,565 cells; 1,387 local seam pairs'],
['Physical trials / pose bridge proof','0 / Lean 4.24 checked']],[CW*.56,CW*.44],10,24)
para('The tests validate the executable component model. The coarse screen found no distant/nonmate collision across the three sampled state assignments, which cover both toggle poses. It is not continuous swept clearance. The connector audit leaves 8 collector capture approaches and 13 toggle connections unresolved. Supports, reliable physical routing, dimensions, input cradle, catcher and powered lift behavior still need qualification. Ten equal deterministic executions are not ten independent hardware trials.',11,15.5)
h2('Reproduce and inspect')
para('Repository: <link href="https://github.com/pauloabelha/umc/blob/VTech/research/vtech/lab/COLLECTOR-ADDER2.md" color="#355D4F"><b>VTech branch, adder report</b></link>. Snapshot: 5ee2a4280a07056899096457b91a56af565f4376. The route-only lessons use src/logic/circuit.js and research/vtech/lab/curriculum.mjs. Their 3D illustrations are captures, not artistic reconstructions. The adder source graph is in compact-adder-blueprint.mjs; the width restriction and placement are in collector-adder-blueprint.mjs and collector-adder2-plan.json. Bind and execute via collector-adder-machine.mjs; run test-collector-adder2.mjs with Node. The interactive trace can export every exact completed event.',10.5,14.5)
para('Plan SHA-256: <font name="Mono" size="8">f038f4fda48eba7e43f595ba9295568ee3cfa22f2a901b5cc75bc61291b469bb</font>. Opening figure and part/lattice views are captures of that model. Part atlas and the two toggle poses are generated directly from its component geometry.',10,14)
callout('EXERCISE','Predict 3+3, including the final B state. Then remove the carry connection s₁/right → s₂/in: the assembly validator must reject the missing route. If the answer still emerged without this link, the model would be cheating.')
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

section('29 / THE COMPUTATION IS THE TRACE','Where the proof ends','What you can explain, what Lean checks, and what a toy still owes us.')
para('We began with one retained bit and a marble. In the adder the marble transfers units until underflow. Then we repaired that underflow to preserve zero, and introduced private caller ports so that INC and DECJZ share storage honestly. Arbitrary instruction labels and feedback let those two operations form programs. The classical theorem explains why counters with unlimited capacity can be enough.')
table(['claim','evidence / limit'],[
['Two-bit adder','mathematical proof + actual 160 replays'],
['Shared-switch universality','Lean: two independent tape-based proofs'],
['Physical pose encoding','Lean: same exits; arbitrary shared callers'],
['Counter-machine connection','Minsky theorem + teaching construction'],
['Stock toy','unidentified toggle and geometry remain open']],[CW*.43,CW*.57],10.2,27)
para('The <link href="https://github.com/pauloabelha/umc/tree/6dff5daffcfa6dc14c6e59b62c8d5814d2e3dc52/research/vtech/lab/evidence/adder2-stock-qualification-2026-12-25" color="#355D4F"><b>L0 audit</b></link> found that the 3+3 run traverses all 211 connected model edges and nine reachable toggle-state rules, in 407 leaf visits. Fault injection showed that even a correct sum can hide a wrong retained bit. Stock splitter alternation and fit are not verified.')
h2('References and next reading')
para('<b>M. L. Minsky (1967).</b> <i>Computation: Finite and Infinite Machines.</i> Prentice-Hall. §14.1, pp. 255–258, theorem 14.1-1; §14.8.1 for the different tag interpreter. <link href="https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf" color="#355D4F">Primary excerpt.</link>',10.7,15)
para('<b>H. Ani, E. D. Demaine, D. Hendrickson and J. Lynch (2023).</b> Trains, Games, and Complexity: 0/1/2-Player Motion Planning through Input/Output Gadgets. <i>Theoretical Computer Science</i> 969, 113945. <link href="https://erikdemaine.org/papers/GadgetsIO_TCS/" color="#355D4F">Paper and source gadget.</link>',10.7,15)
para('<b>UMC.</b> <link href="https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality" color="#355D4F"><i>One Marble, Two Proofs.</i></link> Sections 1–2, direct and fixed-interpreter theorem statements and reproducible Lean audit. For local counter and physical qualification, start with the VTech branch adder and evidence dossiers.',10.7,15)
callout('TRY THIS','On a three-bit counter, follow DECJZ from 0 and from 1. Draw both routes and write each intermediate word. Why must the branches differ even though the final data word equals zero in both cases? Then trace the 2+3 program on page 27.')
footer()

c.save()
print('wrote',page,'pages')
