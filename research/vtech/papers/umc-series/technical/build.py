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
c=canvas.Canvas(str(D/'UMC-Technical-Report-The-Verified-Stack.pdf'),pagesize=A4);c.setTitle('Universal Marble Computer');c.setAuthor('Universal Marble Computer project');page=0;y=0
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
 page+=1;c.setFillColor(white);c.rect(0,0,W,H,fill=1,stroke=0);text('UNIVERSAL MARBLE COMPUTER  /  TECHNICAL REPORT',M,H-33,9,'Bold',green);c.setStrokeColor(line);c.line(M,H-43,W-M,H-43);text(k,M,H-70,10,'Bold',clay)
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


def linepath(points,col=green):
 c.setStrokeColor(col);c.setLineWidth(1.5)
 for (x1,y1),(x2,y2) in zip(points[:-2],points[1:-1]):c.line(x1,y1,x2,y2)
 arrow(*points[-2],*points[-1],col)

page+=1;c.setFillColor(light);c.rect(0,0,W,H,fill=1,stroke=0)
text('TECHNICAL REPORT  /  REPRODUCIBLE EVIDENCE',M,H-55,10,'Bold',green)
text('Universal',M,H-137,52,'Title',ink);text('Marble',M,H-201,52,'Title',ink);text('Computer',M,H-265,52,'Title',ink)
y=H-325
for label in ['MarbleC','Marbly','UMC','VTech-Net']:
 box(M+110,y-49,287,42,label)
 if label!='VTech-Net':arrow(M+253,y-49,M+253,y-68,clay)
 y-=69
y-=8
para('The verified compiler stack',19,26)
para('Companion engineering report for readers familiar with the shared switch of Book Two. Three adjacent compilers, the actual 110-crossing bit program, the complete wire table, and explicit verification limits.',12,17)
para('The model proof is conditional on local component laws. Stock geometry remains unqualified. A proof of a traversal is not proof of rigid-body motion.',10.5,15)
text('DECEMBER 2026  ·  UMC RESEARCH PROJECT',M,48,10,'Bold',muted)
c.showPage()
section('45 / LAYERS','A compiler is a chain of maps','From the shared-switch contract to a programmable system.')
para('Book Two shows that ideal switches are sufficient to compute. They do not tell us how to make programming pleasant or computation efficient. We want a chain of representations so that the same program may be expressed in source code, instructions, local switch traversals, and eventually mechanical parts.')
table(['layer','representation','what changes'],[
['L5 MarbleC','source text, variables, statements','source meaning'],
['L4 Marbly','assembly instructions, ROM, data','instruction state'],
['L3 MarbleCore','registers, arithmetic, memory blocks','block state'],
['L2 UMC-IR','directed switch graph + pose array','one local switch visit'],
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
para('The second compiler assembles the Marbly instruction text into a ROM and loads it into a fixed shared-ALU bit CPU. The CPU is an actual ideal switch graph with 136 sites, each storing one pose b. Every site has three outlets, so 408 fixed wire entries specify all continuations. The two instruction-entry addresses are 51 and 107.')
para('An inlet (site j, entrance Branch or Blind) is encoded as a single integer called the <b>cursor</b>: 2j for Branch, 2j+1 for Blind. The marble is the control token located at that address. On entry, flip the stored pose b and set the outlet r to the new pose for Branch, or 2 for Blind. Follow W(j,r). No other pose changes.')
mono('j = cursor // 2\nentrance = cursor % 2\nold = poses[j]\nposes[j] = 1 - old\nr = 2 if entrance == 1 else poses[j]\ncursor = W[j][r]')
para('This pseudocode expresses the actual local rule in sl-network.mjs, not a shortcut invoking a source instruction. The HALT address −2 is a distinguished terminal outside the set of ordinary inlet addresses. A wire to a fault terminal is never evidence of successful completion.')
callout('A SIMPLE CHECK BY HAND','Initial cursor 51 means site 25, Blind. Its pose is 0. Blind chooses outlet 2, flips to 1, and wire W(25,2)=48 sends the marble to site 24, Branch. In Appendix A you can follow every step in exactly this fashion; Appendix B gives every wire and initial pose.')
footer()

section('48 / AN INSTRUCTION IS A TRACE','What happens between I0 and I1?','One high-level operation is a whole lower-level traversal.')
para('When the control first reaches a designated instruction entrance or HALT, we record a completed boundary. From I0 the actual graph executes 94 switch visits before reaching I1, then 16 visits before HALT. The sequence is not a 110-step software emulation of the answer: each visit reads one retained bit and follows one fixed wire.')
table(['visit','site','entry','old pose','out','new pose','next cursor'],[
['1','25','Blind','0','2','1','48'],['2','24','Branch','0','1','1','53'],['3','26','Blind','0','2','1','54'],['4','27','Branch','0','1','1','49'],['5','24','Blind','1','2','0','50']],[65,65,65,65,65,65,CW-390],10.5,23)
para('Try predicting visit 2: cursor 48 enters site 24 through Branch; pose 0 flips to 1, selecting outlet 1 and cursor 53. Visit 5 enters the same site through Blind. Pose 1 returns to 0, selecting the fixed outlet 2. This is reuse of actual retained state. The remaining visits are in Appendix A.')
table(['checkpoint','cursor','decoded x','decoded frame'],[['initial','51','0','0'],['after TGL','107','1','0'],['after HALT','−2','1','0']],[180,100,110,CW-390],11,23)
para('A receipt records the starting state, every local visit and the ending state. Replay checks the entire retained array at boundaries, including ROM, temporary markers and the untouched frame bit. A high-level interpreter may check the result but never steer the marble.')
callout('WHY NOT COUNT ONE PER LINE?','A source statement may lower to several instructions, and each instruction to many component visits. The teaching slice has a one-to-one statement/instruction correspondence for flip and halt; more general compilers need a simulation that relates whole finite paths, not a promise that all instructions have equal size.')
footer()

section('49 / THE THIRD COMPILER','Ideal switches become rooms','A separate native machine executes local contacts.')
para('For each of the 136 ideal sites, the third compiler creates an instance of the seven-site conditional barrel room. It copies the three external wire destinations, creates the local room internals and initializes its resident helper. There are 952 computational native component sites, excluding passive merges, supports, tracks and lifts. The native simulator does not execute an Branch/Blind update as a host-language shortcut: it visits the barrel, levers and sorters according to their local rules.')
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

section('52 / THE PROGRAMMABLE MACHINE','From a bit CPU to Von-Marble','A conditionally verified CPU model and the intended larger system.')
para('The four-opcode bit example is a small lesson. The separately developed Marbly-8 machine has sixteen supported opcodes, shared registers, arithmetic/logic and 16×8 RAM. The marble’s instruction entrance represents the program counter. The same fixed graph reads a program loaded into sixteen 12-bit Harvard ROM words. Loading another program changes the initial ROM bits, not the wiring. The instruction ROM remains read-only during execution; the writable RAM is separate.')
para('The existing conditional CPU proof gives one completed instruction for every legal locally ready state of the fixed eight-bit architecture, with fault separated from HALT. A program computing Fibonacci reached B=89 after 57 instructions. It is a separate netlist from the two-bit adder and the current bit-ISA teaching slice. Larger word sizes, logarithmic TreeRAM and a general C frontend remain engineering and proof work.')
para('In a future fast engine, an arithmetic block can execute a proved macro-step, with a receipt that describes its exact local traversals. A microscope can then expand those traversals in the ideal or native model. Contact budgets are counts, not clock speed. A memory tree reduces address-route depth while its physical pieces still consume area, height and energy.')
callout('THE ROAD AHEAD','Small gates, shared memory, arithmetic blocks, a general instruction machine, tic-tac-toe, numerical kernels, and finally a tiny transformer before GPT-2. At each stage the next circuit must have separate tests for its own behavior and for every adjacent compilation boundary. A large program running in an accelerated model is not proof that the same stock toy assembly exists.')
footer()

# Source-pinned exact appendix.
import json,re,hashlib
S=D.parents[2]/'lab/vertical-slices'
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
  events.append([len(events)+1,cursor,site,'Bld' if entrance else 'Br',1-old,out,1-new,nextpos])
  bits[site]=new;cursor=nextpos
 assert bits==end
assert len(wire)==408 and len(events)==110 and cursor==-2
pose=[1-b for b in init]; pc=entries[0]
for _,cursor,site,port,old,out,new,nextpos in events:
 assert pc==cursor and pose[site]==old and new==1-old
 assert out==(2 if port=='Bld' else new)
 pose[site]=new; pc=wire[3*site+out]
 assert pc==nextpos
assert pc==-2
assert sum(12 if e[3]=='Bld' else 2 for e in events)==770

for i in range(0,110,28):
 section('APPENDIX A / REPLAY',f'Every crossing: {i+1}–{min(i+28,110)}','Initial x = 0, frame = 0 · shared-ALU bit CPU. One line is one local visit.')
 table(['#','cursor','site','port','old b','out','new b','next'],events[i:i+28],[55,65,65,60,65,60,65,CW-435],10,18)
 para('Read the initial state and fixed wire table in Appendix B. Flip the addressed pose, then use the new pose at Branch or outlet 2 at Blind. Continue from the next cursor. Crossing 94 reaches instruction I1 at 107. Crossing 110 reaches the genuine HALT sink at −2.',10.5,15)
 footer()
for i in range(0,136,34):
 section('APPENDIX B / NETLIST',f'Every wire: sites {i}–{i+33}','Initial pose b and the fixed destination of each of three outlets.')
 table(['site j','initial b','W(j,0)','W(j,1)','W(j,2)'],[[j,1-init[j],*wire[j*3:j*3+3]] for j in range(i,i+34)],[CW/5]*5,9.7,16)
 para('Nonnegative destinations are encoded inlet addresses. An even address 2j enters Branch (Br); an odd 2j+1 enters Blind (Bld). −2 means HALT; the other declared terminal is a fault. The wire table is identical across the four x/frame inputs; only initial loaded bits vary.',10.3,14)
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
para('The first slice is staged against VTech 4fac0cf3b1f9212f0f02c173bac342e6f7508ca2; the eight-bit proof is pinned at c751a9b34fa535dce3db650bf7333e9c00191484. These staged artifacts are not represented as merged to main. Source receipts are BitFlipData.lean and bit-receipt.json, generated by the three compilers and independent engines in research/vtech/lab/vertical-slices. Lean 4.24.0 rebuilt 82 pinned dependencies and audited the three general checker theorems with standard axioms only. Concrete kernel acceptance is still open. The code stores the next-branch number; the printed pose is one minus that raw bit. The wire IDs remain identical. The replay tables are generated by this change of coordinates, not by changing the circuit.')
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
print('wrote',page,'pages; all 110 pose-coded crossings verified')
