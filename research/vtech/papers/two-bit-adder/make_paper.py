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
c=canvas.Canvas(str(D/'UMC-Two-Bit-Adder-Student.pdf'),pagesize=A4);c.setTitle('Two numbers, five toggles, one marble');c.setAuthor('UMC Project · Student companion');page=0;y=0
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

section('01 / THE QUESTION','Two numbers, five toggles, one marble','A student companion to the UMC project · December 2026')
para('Can we add two small numbers using nothing but a marble run? We will let two inputs A and B range from 0 to 3. The answer can be as large as 6, so we need three bits to store it.')
para('The construction is deliberately simple: place A in a three-bit sum register S and B in a two-bit register. A single marble repeatedly subtracts one from B, adds one to S, and returns. When B can no longer be decremented without underflow, the marble stops. No external calculator supplies the answer.')
pic('parts.png',260,'Figure 1. The current two-bit connected model, captured from the running UMC-View. This is a source-inspired static geometry model, not a photograph or a stock-fit verified assembly.')
callout('WHAT WE WILL ESTABLISH','A short mathematical correctness proof for all 16 input pairs; an exact, executable placed-component model; and a transparent distinction between the verified computer stack and this smaller direct circuit. The geometric model still needs physical qualification.')
para('Open the <link href="https://umc-mesfqrci0-pauloabelhas-projects.vercel.app/research/vtech/lab/collector-adder2.html" color="#355D4F"><b>interactive two-bit adder</b></link> alongside this paper. Select 2 + 3; use One leaf to follow the first visit.',11,15)
footer()

section('02 / THE LEAF COMPONENT','A bit lives in the toggle','Syntax, semantics, state and a physical model.')
para('A bit is not the color of a rolling marble. It is the retained orientation of a T-gate. The gate has one input port, named <b>in</b>, and two output ports, named <b>left</b> and <b>right</b>. Before a marble arrives, the gate points to exactly one of those exits. We call left state 0 and right state 1.')
para('The moving marble is a control token. Its entry and exit identify the next action. On each visit it follows the <b>old</b> orientation and then flips the gate. The new orientation persists after the marble leaves.')
table(['old state','input','output (old state)','new state'],[['0 · left','in','left','1 · right'],['1 · right','in','right','0 · left']],[111,85,184,CW-380])
# schematic
top=y-3;x1=M+110;x2=W-M-110
for x,old in [(x1,0),(x2,1)]:
 cy=top-50
 arrow(x,top,x,cy+13,clay);c.setFillColor(pale);c.circle(x,cy,17,fill=1,stroke=0);text(str(old),x-4,cy-4,13,'Bold')
 arrow(x-12,cy-12,x-48,cy-41,clay if old==0 else muted);arrow(x+12,cy-12,x+48,cy-41,clay if old==1 else muted)
 text('L',x-56,cy-53,10,'Bold');text('R',x+42,cy-53,10,'Bold');text('old '+str(old)+' → new '+str(1-old),x-45,cy-71,10,'Bold',green)
y=top-134
pic('toggle-poses.png',145,'Figure 2. Cutaway of two states of the actual model gate. Housing faces are translucent to expose the retained rocker; the underlying source geometry is unchanged. The physical behavior and dimensions of an unmodified stock VTech toggle are not established.')
para('<b>Formal transition.</b> For b ∈ {0,1}, T(in,b) = (exit(b),1−b). The marble identity is preserved. This tiny function is the local operational semantics used by the model. It is not a mechanical dynamics equation.',11.5,16)
footer()

section('03 / A COMPOSITE COMPONENT','Decrement B','Two toggles, one entry, two kinds of exit.')
para('Let B = b₀ + 2b₁. The low bit b₀ is tested first. Because the toggle sends the marble along the old-state exit and flips itself, an old 1 becomes 0 and the subtraction is finished. An old 0 becomes 1; we must then borrow from the next bit.')
para('Wire the <b>left</b> exit of b₀ to the input of b₁. Wire the <b>right</b> exits of both gates to the success continuation. If b₁ is also 0, the borrow runs out of bits, so its left exit is the normal HALT boundary.')
top=y-8
x=M+100
box(x-53,top-44,106,37,'b₀','low bit');arrow(x,top-44,x,top-76);text('L / borrow',x+9,top-63,10,'Text',muted)
box(x-53,top-113,106,37,'b₁','high bit')
arrow(x+53,top-26,M+310,top-26);arrow(x+53,top-94,M+310,top-94);c.setStrokeColor(green);c.line(M+310,top-26,M+310,top-94);arrow(M+310,top-60,M+421,top-60)
text('R / done',x+65,top-18,10,'Text',muted);text('R / done',x+65,top-86,10,'Text',muted);text('DEC success',M+365,top-49,10,'Bold',green)
arrow(x,top-113,x,top-142,clay);text('L / HALT',x+9,top-138,10,'Bold',clay)
y=top-156
table(['B before','visits (old state)','B after','exit'],[['00','b₀:0, b₁:0','11','underflow / HALT'],['01','b₀:1','00','success'],['10','b₀:0, b₁:1','01','success'],['11','b₀:1','10','success']],[100,150,90,CW-340],10.5,27)
para('The table is exhaustive. For B > 0, the success exit leaves B−1. For B = 0, the marble leaves through HALT after flipping both bits, so B becomes 3. <b>The final B is not a result; the sum register is.</b>')
callout('CHECK YOUR INTUITION','Starting from 10 (binary two), the intermediate state is 11 after b₀ flips. The high bit then flips to zero, producing 01. The intermediate 11 is not the completed decrement.')
footer()

section('04 / THE MIRROR IMAGE','Increment S','Three toggles, the same local rule, different wiring.')
para('Let S = s₀ + 2s₁ + 4s₂. Addition by one is the mirror of subtraction: an old 0 becomes 1 and finishes; an old 1 becomes 0 and carries to the next bit. This time the <b>right</b> exit propagates the carry and the <b>left</b> exit finishes.')
top=y-5; xs=[M+64,M+220,M+376]
for i,x in enumerate(xs):box(x-45,top-45,90,40,'s'+str(i),['weight 1','weight 2','weight 4'][i])
for i in range(2):arrow(xs[i]+45,top-24,xs[i+1]-45,top-24);text('R',xs[i]+65,top-16,10,'Bold',muted)
arrow(xs[2]+45,top-24,W-M,top-24,clay);text('fault',W-M-33,top-14,9,'Bold',clay)
for x in xs:arrow(x,top-45,x,top-80);text('L',x+7,top-67,10,'Text',muted)
c.setStrokeColor(green);c.line(xs[0],top-80,xs[2],top-80);arrow(xs[1],top-80,xs[1],top-102);text('increment complete → return',xs[1]-78,top-118,11,'Bold',green)
y=top-135
table(['S before','gate visits','S after'],[['000','s₀','001'],['001','s₀, s₁','010'],['011','s₀, s₁, s₂','100'],['101','s₀, s₁','110'],['111','s₀, s₁, s₂','000 · fault']],[112,200,CW-312],10.5,26)
para('The reason is the same as in every binary ripple-carry adder: consecutive low-order 1s are reset to zero, and the first higher 0 becomes 1. For S &lt; 7, exactly one increment completes. If all three bits were 1, all three are reset and the final right exit signals overflow.')
callout('THE NEXT STEP','We do not need a separate NAND circuit, a software counter or a clock. The marble is the carry signal. A return path takes it from the successful increment exit back to the first decrement gate.')
footer()

section('05 / COMPOSITION','The complete circuit','A functional graph is not a physical floorplan.')
para('We can contract chains of stateless one-in/one-out transport leaves into directed edges. We cannot contract away a stateful toggle or forget a branch. The collectors below merge mutually exclusive routes; each is an M03-to-T10 pair in the placed model.')
table(['from (exit)','to (entry)','meaning'],[
['ENTRY','b₀ / in','start'],['b₀ / L','b₁ / in','borrow'],['b₀ / R','dm0 / L','decrement success'],['b₁ / R','dm0 / R','decrement success'],['b₁ / L','HALT','underflow'],['dm0 / out','dm1 / L','pass through'],['dm1 / out','s₀ / in','start increment'],['s₀ / R','s₁ / in','carry'],['s₁ / R','s₂ / in','carry'],['s₀ / L','im0 / L','increment success'],['s₁ / L','im0 / R','increment success'],['s₂ / L','im1 / L','increment success'],['s₂ / R','FAULT','overflow'],['im0 / out','im2 / L','merge'],['im1 / out','im2 / R','merge'],['im2 / out','b₀ / in','feedback']],[135,145,CW-280],10,21)
para('dm1 and im1 retain unused right inlets from the larger three-bit design; the manifest exposes them as unserved boundary inputs. Only the declared initial entry is legal for an adder run.',10.5,14)
callout('WHY MERGE IS SAFE HERE','Both DEC success paths require exactly the same next action, INC. All INC success paths require the same next action, DEC. Caller identity is not needed after the merge. A shared memory with different callers would need an additional return protocol.')
footer()

section('06 / CORRECTNESS','Why the answer must be right','An invariant, a variant and a well-defined exit.')
para('Set the initial bits to S=A and B=B_init, where A and B_init range from 0 to 3. B_init denotes the original number B, not its low bit b₀. At the entry of each new decrement cycle, after k completed transfers, we claim')
callout('LOOP INVARIANT','S = A + k, &nbsp;&nbsp; B = B_init − k, &nbsp;&nbsp; 0 ≤ k ≤ B_init.<br/>Equivalently, S + B = A + B_init at each cycle boundary.')
h2('Base case')
para('Before the first release, k=0. The input initialization establishes exactly S=A and B=B_init. No marble visit is needed for the base case.')
h2('Inductive step')
para('Assume the invariant holds and B>0. The decrement contract from Section 3 yields B−1 and reaches INC. Since k&lt;B_init, S=A+k≤5, so the increment contract from Section 4 completes with S+1≤6. The return route restores the entry of DEC without changing either bank. Thus k increases by one and the invariant holds again.')
h2('Termination and the exceptional last pass')
para('The nonnegative integer B strictly decreases at every successful cycle boundary. After exactly B_init transfers it is zero. The next DEC traverses both zero bits, wraps them to 11, exits HALT, and never visits the S bank. Hence S=A+B_init. INC overflow is unreachable on legal inputs. The sum invariant is only asserted on cycle boundaries before the last underflow; it need not hold during individual bit changes or after HALT.')
callout('THEOREM (IDEAL / MODEL SEMANTICS)','For every legal input pair, the five-toggle circuit terminates at its normal halt and the three retained output bits encode A+B. The argument uses the local toggle and routing laws plus termination of each finite transport chain. It is a mathematical proof of the model, not a new Lean artifact or a claim about unmodified stock hardware.')
footer()

section('07 / EXECUTION RECEIPT','Follow 2 + 3','Actual recorded gate visits, not a simulated arithmetic shortcut.')
para('Initialize B=11 and S=010. The full recorded run has <b>399 leaf visits and 70 M09-wheel visits</b>. This table shows every data-toggle event, preserving its actual ordinal. The omitted visits are named transport events in the full export; a gap in numbering is not a teleport.')
table(['visit','gate','exit','B (b₁b₀)','S (s₂s₁s₀)','boundary'],[
['1','b₀','R','10','010','DEC done'],['69','s₀','L','10','011','INC done'],
['127','b₀','L','11','011','borrow'],['129','b₁','R','01','011','DEC done'],
['201','s₀','R','01','010','carry'],['203','s₁','R','01','000','carry'],['205','s₂','L','01','100','INC done'],
['271','b₀','R','00','100','DEC done'],['339','s₀','L','00','101','INC done'],
['397','b₀','L','01','101','borrow'],['399','b₁','L','11','101','HALT']],[55,55,44,88,102,CW-344],10,23)
para('At visit 203 the sum temporarily appears as 000. It would be wrong to publish this as an answer. The next gate establishes 100, and only then is that increment complete. Finally, visit 399 produces the underflow exit. The retained sum is 101, decimal 5.')
h2('Try the other 15 input pairs')
table(['A \\ B','0','1','2','3'],[['0','0','1','2','3'],['1','1','2','3','4'],['2','2','3','4','5'],['3','3','4','5','6']],[CW-4*91,91,91,91,91],11,23)
para('The displayed result is decoded from the three retained switches at HALT. All 16 pairs were also checked against ordinary addition as an independent test oracle.',10.5,14)
footer()

section('08 / THE PHYSICAL VOCABULARY','Eight part families','The 3D shapes below are extracted from the placed model itself.')
pic('part-atlas.png',235,'Figure 3. Representative instances from the model, rendered as isolated orthographic 3D views. Counts are from the exact 208-leaf manifest. Geometry and stock fidelity are not certified.')
para('<b>State and decision.</b> Five T-gates store the bits and select routes. M03 collectors receive the two possible incoming paths; T10 spirals continue the merged route. These collectors have no retained computational bit in this model.')
para('<b>Transport.</b> Straight pieces, curves and ramps carry the same marble, with no bit update. B01 channel blocks model explicit junctions rather than invented bare rail mates. The M09-inspired wheels model powered height recovery. Each wheel is counted separately; one convenient long shaft would not be a legitimate replacement.')
para('The source models use evidence from the Marble Rush manuals, but their dimensions are estimates. In particular the T-gate is a proposed one-input/two-output mechanism, not an identified, proven stock part. The 34 wheel instances supply modeled elevation gains, not measured lift reliability.')
callout('ENERGY IS NOT INFORMATION','Contracting a transport path does not erase gravity, elevation, delay or power. Feedback is a logical loop; physical recirculation needs externally supplied energy and valid connections. A graph proof cannot establish either stock fit or rigid-body motion.')
footer()

section('09 / TWO VIEWS','One assembly, two renderings','Same IDs, same poses, same cursor; no separate cartoon circuit.')
pic('parts.png',218,'Figure 4a. The actual placed-model part view before the first visit (2+3).')
pic('lattice.png',218,'Figure 4b. Same camera and state, occupied coarse cells derived from those same model meshes. Sand cells denote overlapping ownership at modeled mates. The lattice is not a second layout.')
para('The geometric description provides a pose, port frame and model shape for each part. BoundAssembly validates the persisted mates and offers each exact semantic event. UMC-View projects that assembly in either mode, reading the same cursor and retained gate state. The orange halo denotes a semantic event; where model centerlines are unavailable no physical interior trajectory is claimed.',10.8,15)
footer()

section('10 / THE VERIFIED STACK','How the layers relate','Two implementations of addition must not be conflated.')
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

section('11 / QUALIFICATION','What is proved, what is tested','A reproducible result with a deliberately visible limit.')
table(['evidence','result'],[
['Mathematical contract','All 16 input pairs; proof on page 6'],
['Deterministic repeated tests','160/160 (10 per pair)'],
['Completed leaf visits','32,400; all 208 leaves reached'],
['Modeled wheel visits','5,580'],
['Observed DEC/INC/HALT boundaries','640'],
['Each wire removed independently','211/211 rejected'],
['Each part displaced independently','208/208 rejected'],
['Coarse occupancy screen','12,565 cells; 1,387 local seam pairs'],
['Physical trials / new Lean theorem','0 / not claimed']],[CW*.56,CW*.44],10,25)
para('The tests validate the executable component model. The coarse screen found no distant/nonmate collision across the three sampled state assignments, which cover both toggle poses. It is not continuous swept clearance. The connector audit leaves 8 collector capture approaches and 13 toggle connections unresolved. Supports, reliable physical routing, dimensions, input cradle, catcher and powered lift behavior still need qualification. Ten equal deterministic executions are not ten independent hardware trials.',11,15.5)
h2('Reproduce and inspect')
para('Repository: <link href="https://github.com/pauloabelha/umc/blob/VTech/research/vtech/lab/COLLECTOR-ADDER2.md" color="#355D4F"><b>VTech branch, adder report</b></link>. Snapshot: 5ee2a4280a07056899096457b91a56af565f4376. The source graph is in compact-adder-blueprint.mjs; the width restriction and placement are in collector-adder-blueprint.mjs and collector-adder2-plan.json. Bind and execute via collector-adder-machine.mjs; run test-collector-adder2.mjs with Node. The interactive trace can export every exact completed event.',10.5,14.5)
para('Plan SHA-256: <font name="Mono" size="8">f038f4fda48eba7e43f595ba9295568ee3cfa22f2a901b5cc75bc61291b469bb</font>. Figures 1, 4a and 4b are captures of that model. Figure 3 and the two toggle poses are generated directly from its component geometry.',10,14)
callout('EXERCISE','Predict 3+3, including the final B state. Then remove the carry connection s₁/right → s₂/in: the assembly validator must reject the missing route. If the answer still emerged without this link, the model would be cheating.')
footer()
c.save()
print('wrote',page,'pages')
