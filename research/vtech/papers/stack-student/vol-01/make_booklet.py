from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A5
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import Paragraph
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from pathlib import Path
import json, hashlib, html
P=Path(__file__).resolve().parent
S=P.parents[2]/'lab/vertical-slices'
font=Path('/usr/share/fonts/truetype/artifacts')
for name,fn in [('Serif',font/'lora/Lora_400Regular.ttf'),('SerifBold',font/'lora/Lora_700Bold.ttf'),('SerifItalic',font/'lora/Lora_400Regular_Italic.ttf'),('Sans',font/'inter/Inter_400Regular.ttf'),('SansBold',font/'inter/Inter_700Bold.ttf'),('Mono',font/'dm-mono/DMMono_400Regular.ttf')]:pdfmetrics.registerFont(TTFont(name,str(fn)))
pdfmetrics.registerFontFamily('Serif',normal='Serif',bold='SerifBold',italic='SerifItalic',boldItalic='SerifBold')
r=json.loads((S/'bit-receipt.json').read_text())
witness=next(x for x in r['detail'] if x['strategy']=='shared-alu')['samples'][0]['schedules'][0]
results=r['results']; W,H=A5; M=32; CW=W-2*M
paper=HexColor('#F4F3EF'); ink=HexColor('#252E30'); muted=HexColor('#667571'); green=HexColor('#426556'); line=HexColor('#DADFD8'); amber=HexColor('#E99750'); ice=HexColor('#DAE6E8'); peach=HexColor('#F4DFCB'); moss=HexColor('#DCE9DD'); lav=HexColor('#E4E0EC'); white=HexColor('#FCFBF7'); blue=HexColor('#4D78A2'); terracotta=HexColor('#B67559')
out=P/'UMC-Stack-Student-Vol-01.pdf'
c=canvas.Canvas(str(out),pagesize=A5,invariant=1)
c.setTitle('Von-Marble | UMC Stack Student — Volume 01')
c.setAuthor('UMC Research Programme')
pg=0;y=0
def t(x,yy,s,f='Sans',sz=10,color=ink):
 c.setFillColor(color);c.setFont(f,sz);c.drawString(x,yy,s)
def para(s,size=10.5,leading=15.5,after=9,width=CW,x=M,color=ink,fontname='Serif'):
 global y
 style=ParagraphStyle('a',fontName=fontname,fontSize=size,leading=leading,textColor=color,spaceAfter=0)
 p=Paragraph(s,style);_,height=p.wrap(width,1000)
 if y-height<37:raise RuntimeError(f'page {pg} overflow: {s[:60]} y={y} height={height}')
 p.drawOn(c,x,y-height);y-=height+after
def title(s):
 global y
 para(s,23,26,13,color=ink,fontname='SansBold')
def label(s):
 global y
 t(M,y-3,s.upper(),'SansBold',8,green);y-=18
def code(lines):
 global y
 h=14*len(lines)+24
 if y-h<42:raise RuntimeError(f'page {pg}: code overflow')
 c.setFillColor(white);c.roundRect(M,y-h,CW,h,5,fill=1,stroke=0);c.setFillColor(green);c.rect(M,y-h,2,h,fill=1,stroke=0)
 for i,s in enumerate(lines):t(M+12,y-16-i*14,s,'Mono',9,ink)
 y-=h+12
def callout(s,tag='CONTRACT',color=moss):
 global y
 st=ParagraphStyle('call',fontName='Serif',fontSize=10.2,leading=14.6,textColor=ink)
 p=Paragraph(s,st);_,h=p.wrap(CW-28,1000); h+=37
 if y-h<38:raise RuntimeError(f'page {pg} callout overflow')
 c.setFillColor(color);c.roundRect(M,y-h,CW,h,5,fill=1,stroke=0)
 t(M+13,y-14,tag,'SansBold',8,green);p.drawOn(c,M+13,y-h+11);y-=h+13
def table(headers,rows,widths=None,fs=8.7,rowh=28):
 global y
 widths=widths or [CW/len(headers)]*len(headers)
 hh=25+rowh*len(rows)
 if y-hh<43:raise RuntimeError(f'page {pg} table overflow')
 c.setFillColor(moss);c.roundRect(M,y-25,CW,25,3,fill=1,stroke=0)
 x=M
 for val,w in zip(headers,widths):t(x+7,y-16,val,'SansBold',fs,green);x+=w
 y-=25
 for i,row in enumerate(rows):
  if i%2==0:c.setFillColor(white);c.rect(M,y-rowh,CW,rowh,fill=1,stroke=0)
  c.setStrokeColor(line);c.line(M,y-rowh,M+CW,y-rowh)
  x=M
  for val,w in zip(row,widths):
   style=ParagraphStyle('cell',fontName='Sans',fontSize=fs,leading=fs+2,textColor=ink)
   p=Paragraph(html.escape(str(val)),style);_,h=p.wrap(w-13,1000)
   if h>rowh-5:raise RuntimeError(f'table overlap {val} on {pg}')
   p.drawOn(c,x+7,y-5-h);x+=w
  y-=rowh
 y-=14
def link(text,url):
 global y
 para('<link href="'+html.escape(url,quote=True)+'" color="#426556"><u>'+html.escape(text)+'</u></link>',9.1,13,5,fontname='Sans')
def page(k,head):
 global y,pg
 if pg:c.showPage()
 pg+=1;c.setFillColor(paper);c.rect(0,0,W,H,fill=1,stroke=0)
 c.setStrokeColor(line);c.line(M,42,W-M,42)
 t(M,25,'UMC  /  VON-MARBLE    •    VOLUME 01','Sans',7.5,muted)
 t(W-M-15,25,f'{pg:02d}','Mono',8,green)
 t(M,H-31,k.upper(),'Mono',8,green)
 y=H-53;title(head)
def boxes(items):
 global y
 for i,(name,desc,col) in enumerate(items):
  h=43
  c.setFillColor(col);c.roundRect(M,y-h,CW,h,4,fill=1,stroke=0)
  t(M+11,y-15,name,'SansBold',10,ink);t(M+11,y-30,desc,'Sans',8.6,muted)
  if i<len(items)-1:
   c.setStrokeColor(green);c.line(W/2,y-h,W/2,y-h-9)
  y-=h+9
 y-=5
# 1 cover
pg=1;c.setFillColor(paper);c.rect(0,0,W,H,fill=1,stroke=0)
t(M,H-39,'RESEARCH NOTEBOOK    /    VOL. 01','Mono',9,green)
t(M,H-101,'Von-Marble','SansBold',35,ink)
t(M,H-137,'A computer you can','Serif',20,green)
t(M,H-163,'follow with a marble.','Serif',20,green)
t(M,H-196,'UMC STACK  /  STUDENT EDITION','SansBold',10,ink)
# actual logical stack layers, schematic only
for i,(name,col) in enumerate([('MarbleC',moss),('Marbly',ice),('UMC-IR',peach),('VTech',lav)]):
 yy=H-256-i*48
 c.setFillColor(col);c.roundRect(M,yy-33,CW-44,33,4,fill=1,stroke=0)
 t(M+13,yy-21,name,'SansBold',12)
 c.setFillColor(green);c.circle(W-M-12,yy-16,5,fill=1,stroke=0)
 if i<3:c.setStrokeColor(green);c.line(W-M-12,yy-21,W-M-12,yy-59)
t(M,78,'01    ONE BIT. THREE COMPILERS.','SansBold',10,green)
t(M,58,'Living engineering booklet 0.2  •  25 Dec 2026','Sans',8.8,muted)
t(M,31,'Small steps; big gains.','SerifItalic',10,ink)
# 2
page('01 / Premise','A book that follows the code')
para('A computer can be understood at several levels. A source command describes what must happen. An instruction says how a machine asks for it. A circuit determines which physical state changes. Finally, a moving marble makes each operation visible.')
para('We will learn by building one complete vertical slice at a time. The first slice flips a bit. It is tiny as a computation, but it makes every interface observable: source, assembly, retained state, local crossings, and native room contacts.')
callout('Each layer must run independently. A test may compare two layers, but an execution engine may not consult the expected answer. A broken wire must matter.','THE HONESTY RULE')
para('This edition is tied to a tested working snapshot built on VTech <b>4fac0cf3</b>. The new slice is staged, not yet integrated into main. Gate 1A is a separate verified Marbly-8 snapshot at <b>c751a9b</b>.')
para('The bit ISA used here has four opcodes. It is not Marbly-8, and the source compiler does not yet target that CPU. Stock VTech physics remains open.',size=10,leading=14,after=4,color=muted)
#3
page('02 / Architecture','Four representations')
boxes([('MarbleC','Typed source program and source-level state',moss),('Marbly','Textual bit ISA and its assembled image',ice),('UMC-IR','Fixed S/L switch graph, retained bits, cursor',peach),('VTech','Native room graph and conditional geometry',lav)])
para('Three explicit compiler passes stand between these representations. Each takes only its immediate input artifact. UMC-IR is the narrow waist: a deterministic transition system of ideal shared switches.')
para('VTech has two sublayers: VTech-Net (conditional native contacts) and VTech-Geom (actual placement and mechanical qualification). MarbleCore hardware lies between Marbly and UMC-IR. These sublayers are important, but do not add a second source compiler.',size=10,leading=14)
#4
page('03 / Compiler passes','The contracts')
table(['Pass','Consumes','Produces'],[
 ['C1: MarbleC → Marbly','Source text','Assembly + initial data'],
 ['C2: Marbly → UMC','Marbly artifact','ROM-loaded fixed graph'],
 ['C3: UMC → VTech','Wire table, bits, entry','Native room graph'],
 ['VTech internal','Native room graph','Conditional route layout']
], [114,113,CW-227], fs=8.5,rowh=42)
para('C1 emits text, not a switch graph. C2 assembles the text and loads the ROM and retained data into real hardware. C3 copies the UMC wire table into native room IDs, with explicit initial helper states. It cannot read MarbleC, Marbly instructions or their expected result.')
callout('The legacy MarbleC driver still emits a program and ROM for the old UI. The new staged compiler calls the separate text-only emitter. All 816 legacy regression cases pass.','COMPATIBILITY')
#5
page('04 / First lesson','One bit, one instruction')
para('Start with a bit x and an unrelated bit frame. The frame is deliberately included. If flipping x accidentally changes another bit, we want a test that catches it.')
code(['bit x = 0;','bit frame = 0;','flip(x);','halt();'])
table(['x before','frame before','x after','frame after'],[['0','0','1','0'],['0','1','1','1'],['1','0','0','0'],['1','1','0','1']],rowh=24)
para('The independent source engine parses the declaration and executes the flip by changing its own logical state. It executes halt next. This mathematical reference plays no role in the emitter, the UMC machine, or the native VTech scheduler.')
callout('In this lesson we test all four choices of initial retained bits. The program text and hardware wiring do not change with the chosen input.','FINITE EXHAUSTION')
#6
page('05 / Marbly','Assembly has meaning')
code(['I0: TGL 0, I1, I1','I1: HALT'])
para('The bit ISA TGL instruction flips an addressed bit and chooses a continuation according to the <b>old</b> bit. Here both continuations are I1, so the program simply performs NOT and stops. The assembler encodes the two words and loads the same fixed machine.')
table(['Opcode','Meaning'],[['HALT','Stop with the retained data.'],['JMP','Continue at an explicit instruction.'],['TEST','Branch on the old bit; do not change it.'],['TGL','Flip bit; branch on the old bit.']], [90,CW-90],rowh=36)
para('A useful negative control uses TGL 0, Z, O, with distinct halted destinations. Swapping Z and O must fail even when the final bit is correct. This catches a selector reversal invisible in an ordinary NOT test.',size=10,leading=14)
#7
page('06 / UMC-IR','A switch is not an opcode')
para('The hardware builder makes a fixed network. The instruction table is retained switch state, not a host-language callback. The control marble enters an inlet, changes one state and follows one wire. Fetch, decode and return are actual switch traversals.')
table(['Inlet','Old bit','Exit','New bit'],[['S','0','0','1'],['S','1','1','0'],['L','0','2','1'],['L','1','2','0']],rowh=25)
para('For the chosen shared-ALU bit CPU, the network has 136 stateful S/L sites, 408 wire destinations and two instruction entries, at cursor IDs 51 and 107. It can execute other programs in its tiny ROM without rewiring.')
callout('This is the cost of a small reusable interpreter, not the minimal circuit for NOT. A direct specialized compiler is a research alternative. It must be a separate, checked transformation.','NO HIDDEN FETCH')
#8
page('07 / Follow the marble','A real traversal')
para('The following five events are copied from the actual run with x = 0 and frame = 0. The incoming cursor 51 is the L inlet of site 25. The next cursor is determined by the observed output and the stored wire.')
rows=[[a['site'],a['entrance'],a['old'],a['out'],a['bit'],a['next']] for a in witness['trace']['crossings'][:5]]
table(['Site','In','Old','Out','New','Next'],rows,[58,44,48,49,51,CW-250],rowh=25)
table(['Checkpoint','Crossings','Decoded data'],[['I0 entry','0','0'],['I1 entry','94','1'],['HALT','110','1']],[125,100,CW-225],rowh=29)
para('All 136 retained switch bits, including ROM, unused data and auxiliary caller marks, are compared at each instruction boundary against the canonical encoded state. Merely observing the right answer would miss internal corruption.')
#9
page('08 / VTech-Net','Seven parts per switch')
para('The conditional one-barrel room refines an ideal S/L site. One control marble visits the room; a private helper marble permits the shared mechanism to be reused. This is an asynchronous local event model, not a claim that the stock parts have been fitted.')
table(['ID','Function','Stock status'],[['B','Tipping barrel','M-18 candidate'],['X','Material sorter','M-56 candidate'],['C','Control phase lever','Unidentified'],['H','Helper phase lever','Unidentified'],['D','Data lever','Unidentified'],['S0','Left-arm sorter','M-56 candidate'],['S1','Right-arm sorter','M-56 candidate']],[43,143,CW-186],rowh=27)
para('The explicit room topology has 15 directed logical paths; fan-in elaborates into five passive merges and twenty transport runs. Every native contact is mapped to an existing route ID. None of the unqualified parts is treated as a stock success.',size=10,leading=14)
#10
page('09 / VTech execution','Semantic or physics?')
para('The execution toggle belongs at the VTech layer. Both engines must refer to the same component instances, ports and assembly, rather than two pictures that merely resemble each other.')
boxes([('Shared assembly','Stable IDs, typed ports, retained state, positions',moss),('Semantic backend','Local event transitions; no rigid-body work',ice),('Physical backend','Gravity, contacts, joints, powered lifts',lav)])
para('The real component abstraction already has semantic and physical definitions. In the semantic engine, the component transition changes the abstract state. In the physical engine, it is the moving mechanism that changes state; observation decodes it. The semantic result is never applied to repair physical motion.')
callout('The current native model executes. The fitted stock assembly is not qualified. The physical toggle must therefore remain unavailable for this bit-CPU assembly.','L0 IS OPEN',peach)
#11
page('10 / Synchronization','One program, four clocks')
para('A source statement, a Marbly instruction, a UMC crossing and a VTech contact have different durations. Synchronization happens at declared observation boundaries, not by forcing their step counts to match.')
table(['Model','What finishes','Observed'],[['MarbleC','Statement','x = 1'],['Marbly','TGL','PC = I1'],['UMC','94 crossings','All bits canonical'],['VTech','Native first exits','Matched projected bits']],[91,127,CW-218],rowh=37)
para('At program termination, independent native runs agree on the retained state even when helper timing differs. For the selected 110-crossing trace, control-first with delayed helpers records 672 contacts and 98 owed; draining all helpers records 770 and 0.')
code(['672 + 98 = 770','770 +  0 = 770'])
para('This is discrete contact accounting, not electrical consumption or physical run time.',size=9.8,leading=14,color=muted)
#12
page('11 / Verification','Test the layers and the arrows')
table(['Local tests','Boundary tests'],[['Source flip and frame','Source statements ↔ Marbly'],['Marbly instruction semantics','Assembly ↔ actual ROM image'],['Fixed hardware / S/L truth table','CPU checkpoint ↔ all UMC bits'],['Native room return law','UMC events ↔ independent native'],['Conditional route topology','Native contacts ↔ route IDs']],[CW*.48,CW*.52],fs=8.4,rowh=36)
para('The first slice passes 13 named tests, 16 input/architecture combinations and 80 native schedules. Faults deliberately introduced include the wrong instruction, a modified loaded bit, an early HALT wire, a different native wire, a missing local route, and a switched old-bit branch.')
callout('The existing Lean executable checker accepts all eight actual selected instruction receipts. Its soundness theorem connects an accepted traversal to every admissible native schedule. This is concrete translation validation, not a universal compiler-correctness theorem.','KERNEL AND CHECKER')
#13
page('12 / Optimization','Smaller or faster?')
para('The same MarbleC program and four initial states were executed on four existing hardware strategies. The tests compare complete behavior, not just the final answer.')
table(['Strategy','S/L sites','Crossings'],[[x['strategy'],x['sites'],str(x['minCrossings']) if x['minCrossings']==x['maxCrossings'] else f"{x['minCrossings']}–{x['maxCrossings']}"] for x in results],[CW-134,68,66],rowh=30)
para('The shared-ALU strategy is smallest among these four: 136 sites. Caller-return is faster for this tiny program: 86 crossings instead of 110, with 168 sites. Neither dominates the other in both dimensions. At seven conditional native sites per switch, the selected 136-site network represents 952 logical VTech native sites, before passive routing and actual geometry.')
callout('Measure every circuit at the same semantic input and with the same correctness checks. Do not sell a site count as a stock-piece count.','PARETO, NOT HYPE')
#14
page('13 / Geometry','Why L0 is the frontier')
para('The VTech conditional placement model gives specific instances, ports and route IDs. That is not sufficient to establish that the plastic fits. Actual layout also needs simultaneous mating, no colliding swept bodies, adequate slopes, supports, and captured exits.')
para('Our separate gravity study illustrates the right kind of abstraction. The two- and three-bit adder graphs admit height-only minimum installed gains of 38 and 54 planning cells and anchor spans of 8 and 12 cells. Moving a vertex height redistributes edge gain while preserving a closed path’s total. These are checked mathematical results, not fitted wheel counts.')
label('Next physical evidence')
para('Identify and measure the bistable rocker. Demonstrate both initial orientations and both repeatable exit/state transitions. Qualify actual dual-input capture, lift handoff, return, support and clearance. Only then should the same diagram become a stock 3D assembly.')
link('Height-morphism source and audit','https://github.com/pauloabelha/umc/tree/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2/research/vtech/layout-proof/evidence/height-morphisms-2026-12-25')
#15
page('14 / Reproduce','The living book')
label('First vertical slice — staged source')
code(['vertical-slices/bit.mjs','vertical-slices/test-bit.mjs','vertical-slices/compilers/','vertical-slices/engines/'])
para('Run node --test test-bit.mjs from the slice directory. The test writes an auditable receipt with fixed wire hashes, all boundary states and one literal native contact/route trace. The concrete Lean data is generated by emit-bit-lean.mjs from the executed circuit; CheckBitFlip.lean checks the actual receipt using the frozen Gate 0 checker.')
label('Pinned authorities')
link('VTech source baseline 4fac0cf3','https://github.com/pauloabelha/umc/tree/4fac0cf3b1f9212f0f02c173bac342e6f7508ca2')
link('Verified stack proof snapshot c751a9b','https://github.com/pauloabelha/umc/tree/c751a9b34fa535dce3db650bf7333e9c00191484/research/verified-stack')
link('FUN scientific manuscript','https://github.com/pauloabelha/umc/blob/c751a9b34fa535dce3db650bf7333e9c00191484/prior-art/marble-rush-fun-edition/FUN.pdf')
para('Next chapters: loop, reusable gates, carry, increment, conditional decrement, shared memory, a tiny stored-program CPU. Work on one circuit, preserve all earlier tests, then refactor the interface. The full Von-Marble machine is the destination, not the starting assumption.',size=10,leading=14)
c.save()
print(out,pg,'pages')
