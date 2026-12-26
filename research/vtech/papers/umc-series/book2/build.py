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
c=canvas.Canvas(str(D/'UMC-Book-2-Why-Marble-Computers-Are-Universal.pdf'),pagesize=A4);c.setTitle('Universal Marble Computer');c.setAuthor('Universal Marble Computer project');page=0;y=0;lesson=None
QUESTIONS={22: 'Why is the old adder’s underflow not DECJZ?', 23: 'Start b=0. Branch then Blind: what happens?', 24: 'Count 5, three places: which gates flip and what is the new word?', 25: 'When old C=0, which named exit must occur?', 26: 'Start with count 2. Which borrow exits occur? Is repair needed?', 27: 'From X=2,Y=3, how many successful decrements occur?', 28: 'If R=12=2²·3, is the virtual counter for 5 zero?', 29: 'Why is finite storage insufficient for universality by itself?', 30: 'Repeat each pair three times. How many overflow arrivals differ?', 31: 'If H=2, could excess terminal arrivals be 3?', 32: 'Which marble may cross D during a Blind call?', 33: 'What if the helper goes first on the second discharge?', 34: 'If r₀=1, r₁=2 and c=12, how many contacts?', 35: 'What is being minimized: plastic pieces or logical sites?', 36: 'Start data pose 1. What can the adversarial replay leave?', 37: 'What two pieces of information must survive sensing the tape?', 38: 'With three clear markers before the hit, what is the call cost?', 39: 'Why can induction reuse the same local lemma?', 40: 'Use b→ab on baba. What is the resulting word?', 41: 'm=5, r=3. Write 0 and move left. What is (m′, scanned bit, r′)?', 42: 'At tape address 7, state p6 reads 0. Where is the head next?', 43: 'Why is halting equivalence alone not enough?', 44: 'What is shared between gravity-fed and powered-return machines?'}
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
 global page,y,lesson
 lesson=int(k[:2]) if k[:2].isdigit() else None
 page+=1;c.setFillColor(white);c.rect(0,0,W,H,fill=1,stroke=0);text('UNIVERSAL MARBLE COMPUTER  /  BOOK TWO',M,H-33,9,'Bold',green);c.setStrokeColor(line);c.line(M,H-43,W-M,H-43);text(k,M,H-70,10,'Bold',clay)
 size=min(28,28*CW/pdfmetrics.stringWidth(title,'Bold',28));text(title,M,H-107,size,'Title',ink);y=H-128
 if sub:para(sub,11,15,13)
def footer():
 if y<59 and lesson in QUESTIONS:raise RuntimeError(f'page {page}, lesson {lesson}, no prediction space y={y}')
 if y<47:raise RuntimeError(f'page {page} overflow y={y}')
 if lesson in QUESTIONS:
  text('PREDICT',M,61,9,'Bold',clay)
  p=Paragraph(QUESTIONS[lesson],ParagraphStyle('prediction',fontName='Body',fontSize=9.5,leading=12,textColor=ink));_,h=p.wrap(CW-70,40);p.drawOn(c,M+70,66-h)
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


def linepath(points,col=green):
 c.setStrokeColor(col);c.setLineWidth(1.5)
 for (x1,y1),(x2,y2) in zip(points[:-2],points[1:-1]):c.line(x1,y1,x2,y2)
 arrow(*points[-2],*points[-1],col)

page+=1
c.setFillColor(light);c.rect(0,0,W,H,fill=1,stroke=0)
text('BOOK TWO  /  REUSABLE MEMORY AND UNIVERSALITY',M,H-55,10,'Bold',green)
text('Universal',M,H-137,52,'Title',ink);text('Marble',M,H-201,52,'Title',ink);text('Computer',M,H-265,52,'Title',ink)
box(M+154,H-435,200,100,'Shared switch','Branch and Blind')
arrow(M+30,H-360,M+154,H-360,clay);arrow(M+30,H-408,M+154,H-408,green)
for i in range(3):arrow(M+354,H-354-i*34,M+510,H-354-i*34,clay if i<2 else green)
text('Why marble computers are universal',M,H-505,22,'Title',green)
y=H-535
para('For readers who have finished Book One and know elementary logic, algebra and induction. We teach the direct universality proof in full at the level of the stated ideal component laws. The fixed-wiring interpreter is a guided overview with links to its complete formal proof.',13,19)
para('One travelling control marble is not the only marble: the conditional barrel room needs a resident helper at every room. No stock-hardware universality is asserted.',11,16)
text('DECEMBER 2026  ·  UMC RESEARCH PROJECT',M,58,10,'Bold',muted)
c.showPage()
section('INTRODUCTION / THE READING PATH','From one adder to any program','Read this book after The Marble Adder.')
para('Book One established repeated addition in an ideal circuit with retained rocker poses. Here we ask whether the same store can serve different instructions without losing their caller. We introduce the Branch/Blind switch just once, and build a conditional implementation using distinguishable marbles and a tipping barrel.')
table(['lessons','purpose'],[['22–29','shared memory, counters and control'],['30–36','a conservation obstruction, barrel and bound'],['37–39','the direct universality argument'],['40–43','a guided fixed-interpreter overview'],['44','prior art and what is new']],[120,CW-120],11,31)
para('A Turing machine is a mathematical model of programs with extensible memory. We shall define the transition rules before using them. A finite marble board cannot run every program with unbounded memory. The theorem is about an ideal family with arbitrarily extensible cells, under the local rules specified here.')
footer()
section('22 / FROM AN ADDER TO A PROGRAM','What changes when we keep B?','A special-purpose circuit is not yet a programmable computer.')
para('The five toggles in Book One are enough to add two small numbers. But the last decrement destroys the zero in B: the B poses change from 11 to 00 (decoded value 0 to 3) and the marble halts. That was deliberate, because only S is the answer. A counter used by many instructions cannot behave this way. Later instructions need to be able to inspect the same counter again, including when it contains zero.')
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

section('23 / ONE SHARED BIT','One bit, two entrances','A primitive used by the formal proof; its construction will follow.')
para('The rocker of Book One has a single entrance: every visit flips the retained pose b and leaves by the newly lowered side. We want one additional entrance, which changes the same pose but has only one exit. We call the two entrances <b>Branch</b> and <b>Blind</b>. Branch leaves through the new pose (outlet 0 or 1). Blind always leaves through outlet 2. Neither operation creates a second independent bit.')
table(['entry','old pose b','exit','new pose b'],[['Branch','0','1','1'],['Branch','1','0','0'],['Blind','0','2','1'],['Blind','1','2','0']],[CW/4]*4,11,26)
top=y-7
box(M+165,top-90,164,76,'Shared switch','one retained pose b')
arrow(M+5,top-31,M+165,top-31,clay);text('Branch',M+12,top-20,11,'Bold',green)
arrow(M+5,top-73,M+165,top-73,green);text('Blind',M+12,top-61,11,'Bold',green)
for i,dy in enumerate([25,50,75]):
 arrow(M+329,top-dy,M+480,top-dy,clay if i<2 else green);text('out '+str(i),M+385,top-dy+7,10,'Bold',green)
y=top-110
para('The arithmetic decoding from Book One still applies: a pose 0 contributes one, pose 1 contributes zero. Thus the Branch outlet reports the old decoded value even though it equals the new pose. This is one state, not two memories.')
callout('AN INTERFACE IS A PROMISE','We will use this ideal shared-switch contract to reason about counters. Later we explain the conditional seven-site barrel room that realizes it, with one travelling control marble plus a resident helper marble in each room. We have not established a stock toy implementation.')
footer()

section('CONTINUED / COMPOSITION','Two callers sharing a bit','A pair of equal copies can provide distinct return paths.')
para('Let U and V be two shared switches with equal poses. Caller A first visits the Blind entrance of V, then the Branch entrance of U. Caller B does the reverse. Both calls complement both poses, so equality is restored. The last switch identifies which caller arrived, and its branch outlet reports the new pose.')
top=y-5
for j,(a,first,second) in enumerate([('Caller A','V.Blind','U.Branch'),('Caller B','U.Blind','V.Branch')]):
 yy=top-70*j
 text(a,M+1,yy-28,10,'Bold',green)
 box(M+100,yy-42,112,36,first,fill=light);box(M+250,yy-42,112,36,second)
 arrow(M+72,yy-24,M+100,yy-24);arrow(M+212,yy-24,M+250,yy-24);arrow(M+362,yy-24,M+391,yy-24)
 text(('A0 / A1' if j==0 else 'B0 / B1'),M+398,yy-28,10,'Bold',clay)
y=top-145
para('For a counter we want private increment, decrement and repair entrances, each with two branch outlets. The same construction generalizes: use one equal copy per caller; each caller blindly flips the others, then branches through its own copy. A completed transaction preserves equality. Separate blind paths are required so the caller is not forgotten; the exact edge duplication gadget is given in Appendix A.')
callout('THE CONTRACT','There is one logical stored pose, represented redundantly. The counter proofs use this contract, not a claim that the simple single-entrance five-rocker adder already has those entrances.')
lesson=None
footer()


section('24 / INC','Carry is a path','Syntax • semantics • state • routing diagram')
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

footer()

section('25 / DECJZ','Borrow, then repair zero','Syntax • semantics • state • 2D')
para('Start at the private D₀ entrance of the <b>same</b> counter. A pose 1 becomes 0 (digit 0→1) and exits through 0 to borrow. A pose 0 becomes 1 (digit 1→0) and exits through 1 to Nonzero. If all digits were zero (all poses 1), borrow crosses the entire bank and leaves all poses 0. This is underflow, not a correct zero test.')
top=y-4;xs=[M+83,M+243,M+403]
for i,x in enumerate(xs):box(x-44,top-43,88,35,'D'+str(i))
arrow(xs[0],top+4,xs[0],top-8,clay)
for i in range(2):
 arrow(xs[i]+44,top-26,xs[i+1]-44,top-26);text('0',xs[i]+59,top-17,10,'Bold',clay)
# rightward all-zero path turns back via separate R entrances
pnt=[(xs[2]+44,top-26),(W-M-5,top-26),(W-M-5,top-165),(M+4,top-165),(M+4,top-128),(xs[0]-44,top-128)]
linepath(pnt,clay);text('0',xs[2]+54,top-17,10,'Bold',clay)
for x in xs:arrow(x,top-43,x,top-68);text('1',x+7,top-57,10,'Bold',green)
c.setStrokeColor(green);c.line(xs[0],top-68,xs[2],top-68);arrow(xs[1],top-68,xs[1],top-84);text('Nonzero',xs[1]-28,top-96,10,'Bold',green)
for i,x in enumerate(xs):box(x-44,top-147,88,36,'R'+str(i),fill=light)
for i in [0,1]:
 arrow(xs[i]+44,top-128,xs[i+1]-44,top-128,clay);text('1',xs[i]+60,top-120,9,'Bold',clay)
arrow(xs[2]+44,top-128,W-M-25,top-128,clay);text('Zero',W-M-34,top-115,9,'Bold',green)
y=top-181
para('The last borrow exit is wired to R0, the low-place repair entrance of the same bank, shown on a second row only to distinguish ports. Every pose on that path is 0. Visiting the R ports once each returns all of them to pose 1 (digit 0). Only then does the marble leave at Zero. The diagram repeats bit symbols for clarity; the state at each column is shared, not two registers.')
table(['C before','poses before','after borrow','final / exit'],[['4','011','100','100 / Nonzero'],['1','110','111','111 / Nonzero'],['0','111','000','111 / Zero']],[105,120,120,CW-345],10,26)
callout('IMPORTANT','The zero branch is not simply “C became zero.” Starting at C=1 takes Nonzero even though it finishes at zero. Starting at C=0 takes Zero and restores the entire counter. The old value determines the branch.')
footer()

section('26 / WHY DECJZ WORKS','Two cases, one invariant','A proof at completed instruction boundaries.')
h2('Case 1: C > 0')
para('Let k be the number of consecutive low-order zeros. The borrow chain changes those k zeros to ones; the first old 1 changes to 0. The total change is (2ᵏ−1)−2ᵏ = −1. After that first 1, the marble leaves through Nonzero. No higher bit was touched and no repair is invoked.')
h2('Case 2: C = 0')
para('Every digit is zero, so every initial pose is 1. The borrow chain reaches the final boundary leaving all w poses 0. The separate R chain now flips each back to pose 1, using its own private paths through the same shared bits. Only after all digits are zero again does the marble reach Zero. The repair takes exactly w logical calls after w borrow calls. There is no reset by the simulator or by a human.')
top=y-4
table(['call','pose word (high to low)','decoded count'],[['initial','111','0'],['borrow D0','110','1'],['borrow D1','100','3'],['borrow D2','000','7'],['repair R0','001','6'],['repair R1','011','4'],['repair R2','111','0 (Zero)']],[135,220,CW-355],10.5,22)
para('The repair proceeds from the low place to the high place, just like borrow. The words always display high place first. These intermediate values are not instruction boundaries.')

callout('CONTRACT','At completion the selected counter has the specified value, unrelated bits are unchanged, and exactly one declared exit is reached. This ideal bank is a mathematical derivation, not a qualified physical assembly.')
footer()

section('27 / FROM COUNTERS TO CONTROL','Two counters and a program','The location of the marble is the program counter.')
para('A counter machine has a finite program and two nonnegative integers X and Y. Each instruction has a label. INC names a counter and a successor label. DECJZ names a counter and two successor labels, for the zero and nonzero cases. HALT has no successor. An unconditional jump is simply a fixed continuation wire; the instruction need not remember a mutable numeric PC.')
top=y-4
box(M+10,top-47,180,43,'p: DECJZ(Y)','test old Y; subtract if >0')
box(M+300,top-47,185,43,'n: INC(X)','increase X by one')
arrow(M+190,top-24,M+300,top-24,clay);text('nonzero',M+220,top-15,9,'Bold',clay)
linepath([(M+392,top-47),(M+392,top-91),(M+100,top-91),(M+100,top-47)],clay)
linepath([(M+10,top-25),(M+2,top-25),(M+2,top-130),(M+60,top-130)],green)
box(M+60,top-149,125,36,'h: HALT')
text('zero',M+10,top-120,9,'Bold',green);y=top-165
para('This little program transfers Y into X. It is the programmer’s view of the earlier adder, now with a true zero test: Y is left at zero. Run it from X=2, Y=3.')
table(['at label','X','Y','what happens next'],[['p','2','3','decrement Y, go to n'],['n','2','2','increment X, go to p'],['p','3','2','decrement Y, go to n'],['n','3','1','increment X, go to p'],['p','4','1','decrement Y, go to n'],['n','4','0','increment X, go to p'],['p','5','0','zero branch, h'],['h','5','0','halt']],[89,60,60,CW-209],10,22)
para('Every address in this flowchart is a named port, and the branch is a wire. The data live in shared retained counters; the marble’s current instruction entry encodes the finite control state. Feedback re-enters p without human intervention. Distinct call sites must preserve their own return paths; no hidden program interpreter chooses the next rail.',10.9,15)
footer()

section('28 / MINSKY, 1967','Why two counters suffice','A remarkable classical result, and the exact scope of our own proof.')
para('In <link href="https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf#page=3" color="#355D4F"><b>Computation: Finite and Infinite Machines</b></link> (Prentice-Hall, 1967), §14.1, pp. 255–258, Theorem 14.1-1, Marvin Minsky proved that two unbounded integer registers with increment and conditional decrement, plus explicit successor control, can simulate any Turing machine under an appropriate effective encoding.')
h2('The reason is surprisingly concrete')
para('A finite collection of virtual registers can be packed into the exponent structure of one integer. For example, encode three counters x,y,z by R=2ˣ·3ʸ·5ᶻ, keeping a second counter S=0 for scratch work. Unique prime factorization means a single integer contains all three numbers.')
table(['virtual operation','integer operation'],[['increment x','multiply R by 2'],['decrement x when positive','divide R by 2 exactly'],['x is zero','R is not divisible by 2']],[CW*.54,CW*.46],10.2,27)
para('How is multiplication by 2 done without a multiply instruction? Repeat: subtract one from R, add two to S. When R reaches zero, move every unit of S back into R. Division uses repeated subtraction and a finite remainder stored in the control. If division is not exact, the same loops restore the original number and take the zero branch. The scratch register returns to zero. Other primes work in the same way. Minsky uses these operations to simulate the larger program machine of his earlier chapter. The encoding can be very expensive; universality is not efficiency.')
callout('HISTORICAL THEOREM, NOT A NEW UMC CLAIM','We cite Minsky for the counter-machine reduction. Our machine-checked proofs in <link href="https://github.com/pauloabelha/umc/tree/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality" color="#355D4F"><b>One Marble, Two Proofs</b></link> use a direct binary-tape compiler and a fixed seven-state/four-symbol Minsky tag interpreter (§14.8.1), not this two-counter reduction. The counter construction here is an explanatory alternative at the ideal level.')
para('With a finite w-bit counter, there are only finitely many states. For any finite run of the unbounded machine, choose w large enough for the largest counter value attained along that run, including scratch work. A uniform extension rule then preserves each completed instruction. A capacity fault must not be confused with HALT. Physical realization further requires reliable components, routing and energy.',10.9,15)
footer()

section('29 / REVIEW','From a counter to a theorem','What remains to show?')
para('The counter argument teaches the essential proof pattern: a small local operation, an invariant that is restored at each public exit, and a wiring rule that composes operations into arbitrary finite control. Minsky shows why two unbounded counters suffice. A useful mechanical proof must still explain how such operations are realized by reusable parts and how memory extends.')
para('Our own formal universality proof takes a different path through binary tape machines. In the next part we first expose a limitation of ordinary independent switches, then derive the shared room that permits the local proof. We then construct two tape machines: one whose circuit depends on the program, and one whose wiring is fixed independently of it.')
callout('EXERCISE WITH ANSWER','On the three-bit counter, DECJZ from zero changes the poses 111 → 000 during borrowing, then restores 111 on the repair path. From one, it changes 110 → 111 and leaves on Nonzero. Both finish at zero, but the continuation must distinguish their original values. Can you find where in the circuit that distinction survives? The repair path is entered only in the first case.')
footer()

section('30 / THE OBSTRUCTION','Can a wrapping counter remember order?','Two experiments with the same requests, but different output counts.')
para('Start a two-bit counter at number 0. Use ordinary arithmetic modulo 4 for this thought experiment. Increment from 3 wraps to 0 and emits a marble at a special overflow outlet. Decrement from 0 wraps to 3; it does not emit at that increment-overflow outlet. Both requests must revisit the same retained state.')
table(['request','value after','overflow count'],[['start','0','0'],['decrement','3','0'],['increment','0','1'],['decrement','3','1'],['increment','0','2']],[CW/3]*3,11,24)
para('Now reverse the ordering of the four requests. The number of requests of each kind is unchanged, and the final counter value is still zero.')
table(['request','value after','overflow count'],[['start','0','0'],['increment','1','0'],['decrement','0','0'],['increment','1','0'],['decrement','0','0']],[CW/3]*3,11,24)
callout('A PROBLEM, NOT JUST A TABLE','The desired counter distinguishes the two histories by two extra overflow arrivals. We will prove that a network with predetermined departure destinations and at most one retained marble cannot do this. A larger finite inventory H may hide a bounded difference, but repeat the pair r times and the difference becomes r. Taking r > H defeats every fixed bound.')
footer()

section('31 / CONSERVATION','The inventory bound','Why an order-sensitive public interface cannot be built this way.')
para('Suppose each component has a predetermined sequence of departure destinations, independent of the arriving marble. Compare the decrement-first and increment-first runs, with equal supplies at each inlet. At each component cancel the common prefix of departures. Let D count excess departures in the first run, taking only positive differences component by component. Let I count positive excess internal arrivals. Let X be the positive excess at the chosen overflow outlet.')
para('An excess arrival must come from an excess departure; each departure has only one destination. Some excess arrivals cancel each other at a merge. Therefore X + I ≤ D.')
para('Local conservation says that departures in the first run minus departures in the second equal the internal-arrival difference plus the inventory in the second minus the inventory in the first. External supplies cancel. At each site the positive excess departure count is therefore at most the positive excess internal-arrival count plus the second run’s retained inventory.')
para('Sum over components. With H an upper bound on retained inventory, D ≤ I + H. Combining the two inequalities gives')
callout('INVENTORY BOUND','X + I ≤ D ≤ I + H, hence X ≤ H. If H=1 the two experiments of Lesson 30 demand X=2, which is impossible in this restricted model.')
para('For an arbitrary finite H, repeat the pair r > H times. The two experiments have equal request totals, return the same counter value, but their required overflow difference is r. We have obtained a contradiction without assuming any particular track geometry or timing.')
callout('WHAT MUST CHANGE','The departure-list assumption must break. The next room distinguishes the material of the arriving marble and uses its retained phase levers to implement the Branch/Blind contract.')
footer()

section('32 / FROM TOY TO ROOM','Two meetings at a barrel','How to implement the blind flip without reading a clock.')
para('Use two distinguishable marbles: an orange control marble travels between rooms; a resident helper stays in its own room. A material sorter sends them along separate fixed outlets. An ordinary alternating lever works identically for either material. The barrel holds one arrival until both have arrived, then jointly discharges both.')
table(['part','local rule','destination'],[
['B (barrel)','one waits, two release','X'],
['X (sorter)','control / helper','C / H'],
['C (phase lever)','new pose 0 / 1','B / Blind exit'],
['H (phase lever)','new pose 0 / 1','D / B'],
['D (data lever)','new pose 0 / 1','A0 / A1'],
['A0 (sorter)','control / helper','0 / B'],
['A1 (sorter)','control / helper','1 / B']],[140,180,CW-320],10.2,24)
top=y-6
# exact wiring diagram: labels rather than pretending geometric routes
box(M+13,top-52,106,40,'Blind');box(M+154,top-52,90,40,'B');box(M+284,top-52,90,40,'X')
arrow(M+119,top-32,M+154,top-32);arrow(M+244,top-32,M+284,top-32)
box(M+240,top-110,90,40,'C');box(M+388,top-110,90,40,'H')
arrow(M+329,top-52,M+285,top-70,clay);arrow(M+329,top-52,M+433,top-70,green)
box(M+388,top-170,90,40,'D');arrow(M+433,top-110,M+433,top-130,green)
box(M+250,top-170,80,40,'Branch');arrow(M+330,top-150,M+388,top-150,clay)
box(M+336,top-225,70,38,'A0');box(M+441,top-225,70,38,'A1')
arrow(M+432,top-170,M+371,top-187);arrow(M+435,top-170,M+476,top-187)
text('full return wiring in table above',M+13,top-225,10,'Bold',green)
y=top-243
para('The diagram is an overview; the table gives each fixed outlet and therefore the complete topology. The actual toy candidates for B and X are not known to satisfy all assumptions. In particular, the material sorter must have two continuing paths and the data lever must alternate reliably. This is a conditional construction, not a certified stock assembly.',10.8,15)
footer()

# Exact trace from MarbleRelay.OneBarrel.tick, converted to physical pose.
import re
trace_text=(D/'room-story-lean.txt').read_text()
traces=[re.findall(r'"([^"]+)"',x) for x in re.findall(r'\[(.*?)\]',trace_text,re.S)]
assert [len(x) for x in traces]==[13,13]
trace=[v.split(',') for v in traces[0]]
assert trace[0]==['B','B','1','1','0'] and trace[10]==['out2','X','1','0','1'] and trace[12]==['out2','B','1','1','1']
cyan=HexColor('#0085A6')
def room_panel(x,top,n,caption,state):
 # Schematic positions, never physical placement. Each contact follows
 # the actual executable room transition, with visible token identities.
 state=[v.replace('S0','A0').replace('S1','A1') for v in state]
 cp,hp,cb,hb,db=state
 c.setFillColor(light);c.roundRect(x,top-154,247,149,8,fill=1,stroke=0)
 text(f'{n:02}  {caption}',x+9,top-21,9.7,'Bold',green)
 coords={'B':(30,76),'X':(88,76),'C':(150,76),'H':(150,45),'D':(150,12),'A0':(88,12),'A1':(30,12),'out2':(215,76)}
 # Draw just the layout's structural links faintly; highlight the
 # actual occupied nodes, not an invented continuous marble route.
 c.setStrokeColor(line);c.setLineWidth(.8)
 for u,v in [('B','X'),('X','C'),('X','H'),('H','D'),('D','A0'),('A0','B'),('A1','B'),('C','out2'),('H','B')]:
  x1,y1=coords[u];x2,y2=coords[v];c.line(x+x1,top-132+y1,x+x2,top-132+y2)
 # Distinguish the two data arms without passing through the other arm.
 for pts in [[(150,12),(150,-7),(30,-7),(30,12)],[(150,76),(150,100),(30,100),(30,76)]]:
  for (a,b),(d,e) in zip(pts,pts[1:]):c.line(x+a,top-132+b,x+d,top-132+e)
 for k,(px,py) in coords.items():
  yy=top-132+py;xx=x+px
  c.setFillColor(white);c.roundRect(xx-23,yy-10,46,20,3,fill=1,stroke=0)
  label={'C':'C='+cb,'H':'H='+hb,'D':'D='+db,'out2':'out 2'}.get(k,k)
  c.setFillColor(ink);c.setFont('Bold',8.7);c.drawCentredString(xx,yy-3,label)
 for who,where,col in [('c',cp,clay),('h',hp,cyan)]:
  assert where in coords
  px,py=coords[where];xx=x+px+(-7 if who=='c' else +7);yy=top-132+py+13
  c.setFillColor(col);c.circle(xx,yy,6,fill=1,stroke=0)
  c.setFillColor(white);c.setFont('Bold',6.7);c.drawCentredString(xx,yy-2,who)
def story_grid(indices,captions):
 global y
 top=y-7
 for k,i in enumerate(indices):room_panel(M+(k%2)*258,top-(k//2)*160,i,captions[k],trace[i])
 y=top-160*((len(indices)+1)//2)-3

section('33 / THE FIRST MEETING','They meet, then separate','Follow one actual admitted contact order, choosing control first when possible.')
para('Every panel shows the same logical room. Orange c is the moving control marble; blue h is the resident helper. Their positions and all three lever poses come from the executable local transition rule. A panel is a snapshot after one contact, not a physical travel animation.')
story_grid([0,1,2,3,4],['both wait at B','first joint discharge','control sorts to C','control returns to B','helper sorts to H'])
para('The control is now waiting at B. It cannot trigger a second discharge alone. The helper has reached its own phase lever, still in pose 1. Notice that D has not yet been touched.',10.8,14.5)
lesson=None;footer()

section('CONTINUED / THE WRITE','Only the helper writes','The second release is enabled by completion of the write, not by equal travel times.')
story_grid([5,6,7,8],['H flips to 0, helper at D','D flips to 1, helper at A1','helper returns to B','second joint discharge'])
para('At contact 5 the helper phase flips and takes the data route. Contact 6 actually changes D. The material sorter on the selected data arm returns the helper to B. Only contact 8 is the second joint discharge. This is the reason the control cannot race ahead of the write.')
callout('CAUSAL DEPENDENCY','The second meeting requires both marbles. The helper reaches that meeting only after crossing D. This dependency, not a clock or a chosen speed, makes the write occur before the control is released.')
footer()

section('CONTINUED / THE SECOND MEETING','The room becomes reusable','The control leaves before the helper necessarily reaches home.')
story_grid([9,10,11,12],['control sorts to C','C flips, control exits','helper sorts to H','H flips, helper home'])
para('Contact 10 is the public first exit. The data pose is 1 and control phase is restored to 1. Two helper contacts are still pending. H is 0 until contact 12, and the helper’s return no longer touches D. Since the remaining helper route is disjoint from D, a new Branch call is already safe. A new Blind call waits at B if the helper has not arrived.')
callout('PREDICT','If the order is changed so the helper returns before the control leaves, what changes at the exit: the data, the contact count at first exit, or the number of pending contacts? Check the back of the book.')
footer()

section('34 / A REUSABLE ROOM','The six possible boundary states','The next operation need not wait for global stillness.')
para('A room at a public boundary has data pose b, control phase pose C=1, and a helper on one of three positions: home in B, on the final return sorter X, or at the final helper phase H. Denote this family by R(b,r), with r the number of remaining helper contacts to get home.')
table(['r','helper location','helper phase H'],[['0','B (already home)','1'],['1','H (one contact left)','0'],['2','X (two contacts left)','0']],[80,230,CW-310],11,28)
para('Branch from any of these states is safe because the pending helper return cannot touch D. The control crosses D and its arm sorter to outlet 0 or 1. The data flips exactly once. A Blind request, on the other hand, enters B and waits for the helper if necessary. The two-meeting argument then applies.')
h2('Count contacts, not seconds')
para('A fully finished Branch call requires two contacts. A fully finished Blind call requires twelve: two barrel discharges, four sorter-X visits, two turns of each phase lever, one D visit and one arm-sorter visit. If a call starts with r₀ remaining contacts and ends with r₁, the actual contact count n obeys')
callout('CONTACT ACCOUNTING','n + r₁ = c + r₀, where c = 2 for Branch and 12 for Blind.<br/>Example: a Blind call from home may finish after 10 contacts. Two return contacts remain, so 10 + 2 = 12. When these later occur, count them once, never twice.')
para('The proof is local and compositional. Inactive helpers may finish their return without touching data, decreasing r one unit per event. Summing the equation across a network cancels intermediate r values. The actual measured number of contacts plus those still outstanding equals the accumulated call budget plus the initial outstanding count. This is an exact discrete conservation law, not an energy or timing estimate.')
footer()

section('35 / STRUCTURAL LOWER BOUND','Why seven logical sites?','A theorem inside a precisely specified architecture.')
para('Assume a direct-read room: one single-spout joint-release barrel, one D with two branch-arm sorters, one resident helper. During a Blind call the control must never visit D or either Branch outlet; the helper never leaves the room. Ordinary levers alternate, sorters are stateless, and every enabled contact order is admissible. Require termination and a complemented D for either initial data bit.')
h2('At least three material sorters')
para('Immediately after joint discharge, the two marbles have the same position. Until a material-sensitive route distinguishes them, swapping the two names preserves the contact rules. If either could reach D, the swapped execution would allow control to reach D, which is forbidden. Thus some first effective sorter is needed. It cannot be either branch-arm sorter, because in the swapped order control could take a forbidden Branch outlet. The first sorter must therefore be a distinct third one.')
h2('At least two ordinary phase levers')
para('Suppose there is just one P initialized to pose 1 (a circuit with none can be viewed as one with an unreachable P). Contract stateless control-only paths. A discharge must send control to P: an earlier stateless exit could occur while the helper has not yet written. Outlet P₀ must send it to B; a stateless exit or a return directly to P would permit premature exit. Outlet P₁ must send it to the Blind exit because a terminating execution must exit somewhere. Thus every discharge leads to P, and its first visit returns while its second can exit.')
para('The helper may visit D, P and any stateless paths. We do not assume two releases, a particular helper route or a bounded number of contacts. This makes the next schedule argument stronger than a finite enumeration.')
callout('SCOPE','One barrel + one data lever + three sorters + two phase levers = seven abstract sites. The theorem excludes fewer sites in this architecture, not every possible mechanical device; real tracks, merges, supports and lifts are additional pieces.')
footer()

section('36 / A BROKEN ROOM','Remove the helper phase lever','A concrete example of the forbidden schedule.')
para('Try this plausible shortcut: keep the barrel, material sorter, data lever and the control phase P; remove H and route the helper from X directly to D on every discharge. Its selected arm sorter returns it to B. The control visits P; pose 0 returns to B, pose 1 exits through 2. Initially P=1, D=0.')
top=y-6
box(M+25,top-45,90,40,'B','barrel');box(M+195,top-45,90,40,'X','sorter');box(M+365,top-45,90,40,'P','control phase')
arrow(M+115,top-25,M+195,top-25);arrow(M+285,top-25,M+365,top-25,clay)
box(M+195,top-104,90,37,'D','data');arrow(M+240,top-45,M+240,top-67,cyan)
linepath([(M+195,top-83),(M+95,top-83),(M+95,top-45)],cyan)
linepath([(M+410,top-45),(M+410,top-125),(M+70,top-125),(M+70,top-45)],clay)
arrow(M+455,top-25,M+500,top-25,clay);text('out 2',M+453,top-12,9,'Bold',muted)
text('both data arms return to B',M+115,top-111,9,'Bold',cyan);text('P output 0 returns',M+325,top-143,9,'Bold',clay);y=top-160
table(['event','control','helper','P','D'],[['initial','B','B','1','0'],['first release, returns','B','B','0','1'],['second release','X','X','0','1'],['helper goes first','X','D → A0 → B','0','0'],['control exits','out 2','B','1','0']],[145,96,130,63,CW-434],9.8,28)
para('The first round writes D exactly once. On the second release the helper may move first, visits D again, and undoes that write before the control can leave. If control happened to be faster, the observed first exit might be right but the room could still corrupt D afterwards. No speed choice can establish the required contract for every allowed order.')
callout('FAILED CONTRACT','D should finish in pose 1. This admitted schedule finishes at the normal exit 2 with D=0. The counterexample is for this simple one-phase candidate; the following argument covers every one-phase candidate in the restricted architecture.')
lesson=None;footer()

section('CONTINUED / LOWER BOUND','The return-map argument','Try one allowed schedule, then replay it in another order.')
para('With P=1 after a release, run control first. It visits P, sets P=0, and returns to B. Run the helper until B. Safety and progress demand that this solo return finishes. Its action changes data x to z and leaves phase pose p. If p=1, repeat the round; if p=0, the next release lets control exit.')
para('Define M(x) to be the data when this chosen iteration first permits exit. Correctness for every schedule says that M(x)=1−x, on both possible values x. This defines M only through actual terminating paths, not an assumed helper itinerary.')
top=y-8
box(M+15,top-54,145,42,'start x','P=1')
box(M+200,top-54,145,42,'control first','P=0, C at B')
box(M+385,top-54,125,42,'helper return','state (z,p)')
arrow(M+160,top-33,M+200,top-33);arrow(M+345,top-33,M+385,top-33)
text('Repeat if p = 1; exit if p = 0',M+130,top-78,11,'Bold',green)
y=top-98
para('At the final release of the correct schedule data is already 1−x and P=0, with both marbles discharged. Now keep control waiting at the discharge and let helper go first. Its solo path is identical to the earlier helper path starting at pose 0; no contact reads control’s waiting position. If it returns with pose 1, let control visit P and return to B, then repeat helper-first. If it returns with pose 0, let control exit.')
para('This second schedule computes M(1−x)=x before the exit. But the required final data was 1−x. Contradiction. One phase lever cannot implement a timing-independent Blind call.')
callout('THE INSIGHT','The second phase belongs to the helper independently of the control. Without it, a schedule can replay the completed write and undo it. The two-meeting construction attains the lower bound.')
para('Predict: if the initial data pose is 1, what will the adversarial schedule leave behind?',10.8,14)
footer()

section('37 / DIRECT UNIVERSALITY','One tape square, many callers','A Turing machine is a finite rule table acting on extensible memory.')
para('A binary Turing machine has a tape of bits indexed by integers, a head at address i, and a finite control state p. Its rule for (p, old bit) says either HALT or write w, move left/right, and enter p′. Only the scanned square changes.')
top=y-5
for row,values,head,st in [(0,[0,1,0,0,0],2,'p₂'),(1,[0,1,1,0,0],3,'p₁')]:
 yy=top-48-row*85
 for j,v in enumerate(values):
  xx=M+100+j*70
  box(xx,yy,60,40,str(v),fill=pale if j==head else light)
  if j==head:c.setFillColor(amber);c.circle(xx+29,yy+52,6,fill=1,stroke=0);text(st,xx+40,yy+49,10,'Bold',green)
 text('before' if row==0 else 'after',M,yy+14,10,'Bold',muted)
y=top-157
para('In UMC, a marble’s tape-cell location encodes the head position. Its entrance port encodes the control state. Each cell holds a data bit and auxiliary markers. A local transaction must read the old bit, establish the desired new bit, restore every marker, and reach the correct neighbor’s entrance (or halt). All other cells remain untouched.')
h2('Save the caller, then return')
para('If two instructions enter the same data switch, its old-bit exit alone forgets which instruction called it. Instead, each caller i first sets its private marker Fᵢ. After reading the one data bit, the marble scans the marker bank on the lane corresponding to the old bit. Each clear marker is tested and restored; the unique set marker clears and returns on its own (i, old bit) exit.')
callout('THE READY INVARIANT','At every instruction entry the data is canonical, all markers are clear and auxiliary bits have their declared ready values. The marker must not remain set even if the visible output is already correct.')
footer()

section('38 / MARKERS AND WRITES','The direct cell, explicitly','Build every caller from the same ten-switch marker.')
para('The marker uses two equal retained mark copies, one for each answer lane. Appendix A prints the exact local wire table and its five replay cases. Eight auxiliary switches provide separate blind paths. The pair and edge duplicator in Appendix A allow a one-return path to have two distinct callers without losing the return identity. The mark setter flips both copies. A query on lane j branches through copy j. A miss restores that copy and proceeds on lane j; a hit clears the other copy and returns on the selected caller’s exit.')
table(['marker operation','what happens','switch visits'],[['set','clear → both copies set','18'],['miss (either lane)','clear → clear; continue','10'],['hit (either lane)','set → clear; return','6']],[160,250,CW-410],10.5,27)
para('For caller i, set its marker, branch through the data switch, then cross exactly i clear markers and hit marker i. Cost = 18 + 1 + 10i + 6 = 25 + 10i. The marker is once again clear. The data pose has been complemented.')
para('For source state p, provide callers 2p and 2p+1. The even caller observes old decoded tape value v. If the desired write is 1−v, the correct write is already done. Wire its exit to the required destination. If the desired write is v, its exit instead invokes the odd caller. The second visit restores the old decoded value and observes 1−v, which determines v. Wire the odd exits to the stipulated destination. A source halt is an unchanged-bit transaction followed by the halt sink.')
table(['write case','calls','cost'],[['w ≠ v','even','25 + 20p'],['w = v','even, odd','60 + 40p']],[160,140,CW-300],11,30)
callout('DIRECT UNIVERSALITY','An n-state machine uses 2n ten-switch markers and one data switch per cell: 20n+1 switches. Every instruction takes at most 40n+20 primitive visits. Direction and next state are encoded in fixed wires. The logical cell is repeated along the tape; passive tracks and energy are extra physical obligations.')
footer()

section('39 / DIRECT PROOF','A theorem by induction','The standard simulation argument, now with a physical interpretation.')
para('Write an ideal tape configuration as (p,i,t). Its UMC encoding places the control marble at the even caller of p in cell i, with each data pose read as 1−b = t(j) and every marker ready.')
h2('One instruction')
para('The Appendix A marker verification and the wiring of Lesson 38 imply a finite positive path to the unique designated continuation, with exactly the updated cell and restored auxiliaries. For a halt, the unchanged bit and the halt label preserve the entire final configuration. No other cell can change because every intermediate port in a transaction belongs to the current cell.')
h2('Many instructions')
para('Induct on the number of source instructions. At zero, the loaded configuration matches. If it matches before a source step, the local result gives the matching configuration after a positive finite traversal. The next induction step can use the identical local theorem because the ready invariant was restored. The halt route is separate. For the converse, a deterministic path to HALT must contain the entire positive first transaction. Cancel it and induct on the remaining path length; it cannot stop inside a transaction or at an undeclared sink.')
h2('Unbounded memory and finite boards')
para('No finite board is universal by itself: finitely many sites give finitely many states. For each finite source run, however, the initial nonblank support and all visited addresses fit inside a sufficiently large finite interval. Every extension of that interval reproduces the same run. A board that attempts to leave its interval signals capacity, never HALT. On the infinite ideal line, nonhalting corresponds to primitive paths of arbitrary finite length.')
callout('THE FORMAL SOURCE','The machine-checked theorem Direct.universal establishes the two directions, including the final state, absolute head location and tape. It is a theorem of the ideal switch model; it does not prove that the exact cell can be assembled from unmodified VTech parts.')
footer()
section('40 / FIXED UNIVERSALITY OVERVIEW','Can the program be data?','A more demanding statement about the order of two quantifiers.')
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
para('The tag-language construction encodes m and r in unary repeated letter-pairs, and stores (p,σ) in the letter types. A right move doubles the left count and adds w by appending two pairs per old pair, with one extra if w=1. Deleting adjacent pairs from the right block retains its parity as the next scanned bit while halving its count. Phase-specific letters preserve which operation and instruction are in progress. The left move interchanges the roles.')
para('The source manuscript proves these word transformations, including the case of an empty block. It uses output terminal letters in identical pairs. Deleting a pair and appending the same pair rotates it rather than destroying its information. This allows the fixed interpreter to finish its stopping pass and still expose the whole answer.')
callout('PROOF OBLIGATION','Each ordinary source instruction must expand into a positive finite number of tag deletions, not an arbitrary sequence that can stop early. Cocke and Minsky’s deletion-two construction is the historical basis. The UMC proof explicitly carries state, scanned bit, and both half-tape counts through its terminal encoding.')
footer()

section('42 / THE FIXED CELL','Seven states, four symbols','The interpreter is a single repeated cell, designed once.')
para('The fixed machine uses Minsky’s seven-state interpreter of tag systems. Its alphabet is 0, y, 1, A. For each state and symbol the following transition specifies the new symbol, direction and next state. H is the sole halt. The program book and input are inscribed into the tape; the transition table itself never changes.')
table(['state','0','y','1','A'],[
['p1','0L1','0L1','1L2','1L1'],['p2','yR2','0L1','AR2','yR6'],
['p3','H','yL3','AL3','1L4'],['p4','yR5','yL4','1L7','1L4'],
['p5','yL3','yR5','AR5','1R5'],['p6','AL3','yR6','AR6','1R6'],
['p7','yR6','0R7','1R7','0R2']],[CW/5]*5,11,27)
para('An entry “0L1” means write 0, move left, enter state p1. Each symbol uses two stored bits. A cell has seven incoming state ports. Reading the high bit preserves the state identity; reading the low bit uses fourteen possible (state, high-bit) entrances. Shared read groups and blind restoration routes implement every case. The cell costs 1,666 ideal switches. The construction favors a simple checked proof, not small size.')
para('The 28 local cases are checked against the actual serialized wiring, with a 1,500-visit bound. All symbol-bearing copies and auxiliary switches must finish in their ready-bank pattern. For example, (p2,y) writes 0 and leaves left in p1 after 1,252 visits. An omitted final auxiliary restore can leave the displayed tape correct for six moves and fail at the seventh.')
callout('THE SAME INDUCTION','Once every local case has its first-exit contract and full-state restoration, repeating cells gives the same local-to-global induction as Lesson 39. This is the mathematical reason to formalize a boundary contract, not just a large simulation.')
footer()

section('43 / FIXED PROOF ROADMAP','Following the program book','Why loading a program really changes the computation.')
para('Each tag letter a receives a unary code A followed by c(a) copies of y. Its code is one plus the number of output-symbol slots in the preceding productions. The encoded rule book lies to the left of the data word, and the interpreter begins at a fixed entrance at cell zero. The seven-state table marks data and book positions, counts leftwards to select a production, copies its output to the right end, then restores the rule book.')
para('The encoded word I(a)I(b)I(v) is transformed into I(v)I(ρ(a)) with an enlarged blank gap. Here I denotes the letter encoding, ρ is the production table. This is exactly one deletion-two tag step. The proof separates selection, copying and restoration, then concatenates these positive simulations. At the stopping production, the terminal payload consists of repeated identical letter pairs containing the source state, scanned bit, and counts for both halves of the tape.')
para('The terminal sweep preserves the payload: pairs rotate intact until a delimiter, then the final traversal restores temporary marks. The fixed decoder reads the header and counts, and reconstructs each half with binary remainders. A stop on the marble graph therefore produces the original machine’s exact output, not just a boolean “halt”.')
h2('The theorem in both directions')
para('Forward: source steps become tag steps, tag steps become table moves, and table moves become positive switch traversals. If the source halts, the terminal sweep and decoder recover the result. Backward: determinism makes each simulated positive segment a prefix of any putative halting run. Cancel segments until the source has halted. Otherwise an earlier halt would contradict the segment contract. For any halting computation the finitely many cells touched fit in a finite extension; capacity is distinct from HALT.')
callout('WHERE THE FULL FIXED PROOF LIVES','Seven.universal is the fixed-wiring theorem, and Direct.universal is the per-program wiring theorem. The former verifies the interpreter and explicit encodings; the latter uses the marker cell. Both recover output. This chapter is a guided overview, not a self-contained proof of the fixed interpreter. The full definitions, lemmas and encoders are in the linked formal manuscript in Appendix B.')
footer()

section('44 / PRIOR ART','What our machine shares with others','The important comparisons are local mechanisms and simulation contracts.')
para('<b>Neil Bickford, <link href="https://nbickford.wordpress.com/2014/03/25/images-from-marble-runs-and-turing-machines/" color="#355D4F">Marble Runs and Turing Machines</link> (2014).</b> A double-switch mechanism gives branching state at a local component. A caller marker and restoration can turn destructive readings into reusable memory. Our native formal reconstruction is not identical to the published argument; its added tape-cell proof is our extension.')
para('<b>Lenny Pitt, Turing Tumble.</b> Gear-linked bits, conditional second traversals and a trigger allow repeated computation with gravity-fed marbles. An ordinary simulated step uses a release protocol rather than returning a single travelling marble. A reservoir supplies gravitational energy; it can in principle be replenished. Our powered return uses electricity to raise a carrier instead. Logical continuation, carrier and energy are distinct concepts.')
para('<b>Ani, Demaine, Hendrickson and Lynch.</b> Input/output gadgets, the toggle with toggle line, and edge duplication are prior art for our ideal switch algebra. Their Factorio construction distinguishes material and synchronizes separate stored copies with a travelling pair. The special contribution of our toy-inspired room is a resident helper, one data lever and two causal barrel meetings with a specified direct-read lower bound.')
para('<b>Delay-insensitive circuits.</b> The idea that correctness must not depend on relative delays has a long history, including conservative asynchronous and Brownian circuits. Our result is not the invention of delay-insensitivity. It is a concrete realization and scoped obstruction in the declared mechanical component model.')
callout('THE SHARED MATHEMATICAL VIEW','A stateful port component maps an incoming port and retained state to an outgoing port and updated state. A graph of fixed connections composes such components. Local correctness, readiness for another call, storage extension and halt/output correspondence give a simulation theorem. The proof pattern is shared; the physical mechanisms and resources need separate evidence.')
footer()

section('APPENDIX A / MARKER','Two callers, one return path','The finite gadget beneath the direct compiler.')
para('Begin with two equal shared-switch bits U and V. Call A: V.Blind then U.Branch; call B: U.Blind then V.Branch. In either case the new pose of the Branch site is reported and both bits flip. Distinct final Branch sites preserve the caller; now their equal state is restored. This gives the two equally behaving operations U and V on one logical bit (here we reuse the letters to name the pair’s two ports).')
para('To duplicate an otherwise one-return path P, initialize both poses to 0. Wire the end of P to U, U’s 1 outlet to V, and V’s 1 outlet to P. Keep U’s and V’s 0 outlets distinct. A call directly entering P executes P, U₁, V₀; the pair returns to pose 0. A call entering V executes V₁, P, U₀; the pair also returns to pose 0. Each reaches a distinct return outlet, visits P exactly once, and adds four primitive component visits (two pair calls).')
table(['call','path','pair states along calls'],[['enter P','P → U₁ → V₀','0 → 1 → 0'],['enter V','V₁ → P → U₀','0 → 1 → 0']],[120,200,CW-320],11,29)
para('The original through line of a switch plus two applications of this duplicator yields three independent one-return blind paths on that switch, at a total of five ideal sites. A flag has two such copies, one for either result lane, giving ten sites. The same state is read, set and cleared without duplicating independent unsynchronized memories.')
callout('EXERCISE','If you omitted the final V or U call, the pair would finish in pose 1, and the next request would take a different branch. A ready-state invariant matters precisely because later behavior depends on what earlier calls leave behind.')
footer()

section('APPENDIX A / MARKER','The ten-site flag: exact wiring','Here is the complete local netlist used in the mathematical direct proof.')
para('A cursor is an inlet address: 2j means Branch at site j, 2j+1 means Blind. The mark copies are sites 0,1. A clear mark is pose 1; a set mark is pose 0. Eight auxiliary sites start in pose 0. At Branch choose the new pose as outlet, at Blind choose outlet 2; flip only the addressed pose. Set enters at address 1. Query lane 0 enters at 0, lane 1 at 2. E means set completed, M means miss, H means hit; these named external exits are fixed destinations when inserted in a caller bank.')
table(['site','outlet 0','outlet 1','outlet 2'],[[0,9,13,7],[1,17,5,15],[2,'H1',5,6],[3,11,1,4],[4,'M0',9,10],[5,3,1,8],[6,'H0',13,14],[7,19,3,12],[8,'M1',17,18],[9,'E',3,16]],[CW/4]*4,11,24)
para('From a clear flag, set flips both mark copies and exits at E after 18 visits, leaving both mark poses zero; auxiliary bits are all restored. From a clear flag a query on either lane exits at its matching miss after 10 visits and restores the clear marks. From a set flag either query hits after 6 visits, restoring both mark poses to one. These five cases can be checked by applying the local rule to the table; then the direct compiler’s scan lemma follows by induction on the number of preceding clear flags.')
callout('WHAT YOU CAN REPLAY','Take mark poses 1,1 and auxiliary poses all 0. Start at 1; repeatedly apply the Branch/Blind rule in the preceding paragraph and the table until E. At the resulting state, start at query 0. Both mark copies must clear and the last port must be H0, with all eight auxiliaries again 0. This is the concrete local evidence supporting the larger tape proof.')
footer()

section('APPENDIX B / SOURCES','Read the research papers','The booklet explains the construction; these are the formal sources.')
para('<b>UMC, One Marble, Two Proofs.</b> <link href="https://github.com/pauloabelha/umc/blob/2f4d19b9d8f7de0ae236949ccd9462225a02a00f/research/shared-toggle/universality/UMC-Universality.tex" color="#355D4F">Source manuscript</link>. Sections 1–6 give the local and global simulations; §§7–12 give the fixed tag interpreter, §§13–15 the direct compiler, §17 the conditional passage theorem, §18 the proof index.')
para('<b>UMC, Universal Computation in a Marble Run: Two Meetings at a Barrel.</b> <link href="https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/marble-rush-fun-edition/FUN.tex" color="#355D4F">FUN draft</link>. Conservation obstruction, one-barrel room, phase lower bound and universality.')
para('<b>L. Pitt (2023).</b> <link href="https://arxiv.org/abs/2110.09343" color="#355D4F">Turing Tumble is Turing-Complete.</link> Theoretical Computer Science 948, 113734. Theorem 5.4, and §6 for alternative arrangements.')
para('<b>H. Ani, E. D. Demaine, D. Hendrickson, J. Lynch (2023).</b> <link href="https://erikdemaine.org/papers/GadgetsIO_TCS/" color="#355D4F">Trains, Games, and Complexity: 0/1/2-Player Motion Planning through Input/Output Gadgets.</link> Theoretical Computer Science 969, 113945. Toggle line and edge duplicator; §5.4, Figs. 41–42 for material sorting.')
para('<b>M. L. Minsky (1967).</b> <i>Computation: Finite and Infinite Machines.</i> <link href="https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf" color="#355D4F">Primary excerpt</link>. §14.1 for two counters; §14.8.1 for the seven-state tag interpreter. <b>J. Cocke and M. Minsky (1964).</b> <link href="https://research.ibm.com/publications/universality-of-tag-systems-with-p-2" color="#355D4F">Universality of tag systems with P=2.</link> JACM 11(1), 15–20.')
para('<b>Further reading.</b> The FUN manuscript’s related-work section covers Bickford, early mechanical rockers, conservative delay-insensitive and Brownian circuits. See also Chalcraft and Greene, <link href="https://monochrom.at/turingtrainterminal/Chalcraft.pdf" color="#355D4F">Train Sets</link> (Eureka 53, 1994), and Libbey’s <link href="https://patents.google.com/patent/US3006082A/en" color="#355D4F">binary-computation device</link> (1961). The generic UMC boundary papers investigate when a marble may stop and which abstraction boundaries preserve computation. They should be read as separate mathematics, not as new stock-hardware demonstrations.')
footer()


ANSWERS={22: ('Why is the old adder’s underflow not DECJZ?', 'It wraps the zero counter rather than preserving zero. DECJZ must restore it.'), 23: ('Start b=0. Branch then Blind: what happens?', 'Branch exits 1 and sets pose 1; Blind exits 2 and sets pose 0.'), 24: ('Count 5, three places: which gates flip and what is the new word?', 'I0 then I1; exits 1 then 0, poses 010 → 001, count 6.'), 25: ('When old C=0, which named exit must occur?', 'Zero only after repairing all poses to 1.'), 26: ('Start with count 2. Which borrow exits occur? Is repair needed?', 'D0 takes 0, then D1 takes 1; poses 101 → 110, count 1. No repair.'), 27: ('From X=2,Y=3, how many successful decrements occur?', 'Three, followed by one zero branch; final X=5,Y=0.'), 28: ('If R=12=2²·3, is the virtual counter for 5 zero?', 'Yes; 5 does not divide 12.'), 29: ('Why is finite storage insufficient for universality by itself?', 'It cannot contain arbitrarily large counter values or tapes.'), 30: ('Repeat each pair three times. How many overflow arrivals differ?', 'Three. Any H<3 contradicts this desired interface.'), 31: ('If H=2, could excess terminal arrivals be 3?', 'No under the stated fixed-departure assumptions: X≤H.'), 32: ('Which marble may cross D during a Blind call?', 'Only the resident helper.'), 33: ('What if the helper goes first on the second discharge?', 'At first exit, D is still 1; all 12 contacts have completed and zero are pending. No extra write occurs.'), 34: ('If r₀=1, r₁=2 and c=12, how many contacts?', 'n=12+1−2=11.'), 35: ('What is being minimized: plastic pieces or logical sites?', 'Logical sites in the restricted direct-read architecture.'), 36: ('Start data pose 1. What can the adversarial replay leave?', 'Pose 1 again, although it should be complemented to 0.'), 37: ('What two pieces of information must survive sensing the tape?', 'The caller (control state) and the old decoded tape value.'), 38: ('With three clear markers before the hit, what is the call cost?', '25+10×3=55 switch visits.'), 39: ('Why can induction reuse the same local lemma?', 'The transaction restores all auxiliary readiness and the next cell boundary.'), 40: ('Use b→ab on baba. What is the resulting word?', 'baab: remove ba and append ab.'), 41: ('m=5, r=3. Write 0 and move left. What is (m′, scanned bit, r′)?', '(2, 1, 6): halve m, retain its parity, and double r plus 0.'), 42: ('At tape address 7, state p6 reads 0. Where is the head next?', 'Entry AL3 writes A at address 7, moves to address 6 and enters p3.'), 43: ('Why is halting equivalence alone not enough?', 'An execution could halt while destroying the output payload.'), 44: ('What is shared between gravity-fed and powered-return machines?', 'Repeated logical control, not necessarily the same physical carrier.')}
for group in [range(22,30),range(30,38),range(38,45)]:
 section('ANSWERS / PENCIL WORK',f'Lessons {min(group)}–{max(group)}','Check your predicted ports, state and boundary.')
 for n in group:
  h2('Lesson '+str(n));para(ANSWERS[n][1],11.4,15.5,9)
 footer()
c.save()
print('wrote',page,'pages')
