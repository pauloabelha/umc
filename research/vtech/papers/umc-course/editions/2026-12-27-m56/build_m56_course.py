"""Replace page 13 and insert 14A-C, preserving numbered lessons and mapped links."""
import sys, math
from pathlib import Path
from tempfile import TemporaryDirectory
import fitz
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor,white
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from PIL import Image
D=Path(__file__).parent
W,H=595.2756,841.8898;M=49;R=W-M
INK='#263832';PINE='#376957';RUST='#B7462B';ORANGE='#D46119';BLUE='#126F96';GRAY='#D0DCD5';MUTED='#596D63';PALE='#F3F0EC';GREEN='#E4ECE7';ICE='#E3F0F5'
fonts={'Title':'/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf','Sans':'/usr/share/fonts/truetype/artifacts/inter/Inter_400Regular.ttf','Bold':'/usr/share/fonts/truetype/artifacts/inter/Inter_700Bold.ttf','Serif':'/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf','Mono':'/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf'}
for name,path in fonts.items():pdfmetrics.registerFont(TTFont(name,path))
pdfmetrics.registerFontFamily('Serif',normal='Serif',bold='Title',italic='Serif',boldItalic='Title')
def render(path):
 c=canvas.Canvas(str(path),pagesize=(W,H))
 def text(x,y,s,font='Sans',size=11,fill=INK,align='left'):
  c.setFont(font,size);c.setFillColor(HexColor(fill));{'left':c.drawString,'center':c.drawCentredString,'right':c.drawRightString}[align](x,H-y,s)
 def line(x,y,X,Y,col=GRAY,w=1):
  c.setStrokeColor(HexColor(col));c.setLineWidth(w);c.line(x,H-y,X,H-Y)
 def arrow(x,y,X,Y,col=PINE):
  line(x,y,X,Y,col,2);a=math.atan2(Y-y,X-x);q=c.beginPath();q.moveTo(X,H-Y)
  for d in [-.42,.42]:q.lineTo(X-7*math.cos(a+d),H-Y+7*math.sin(a+d))
  q.close();c.setFillColor(HexColor(col));c.drawPath(q,fill=1,stroke=0)
 def box(x,y,w,h,fill=PALE):
  c.setFillColor(HexColor(fill));c.roundRect(x,H-y-h,w,h,7,fill=1,stroke=0)
 def ball(x,y,col):
  c.setFillColor(HexColor(col));c.setStrokeColor(white);c.circle(x,H-y,8,fill=1,stroke=1)
 def p(y,s,x=M,w=W-2*M,size=12,leading=17):
  a=Paragraph(s,ParagraphStyle('body',fontName='Serif',fontSize=size,leading=leading,textColor=HexColor(INK)));_,h=a.wrap(w,1000);a.drawOn(c,x,H-y-h);return y+h
 def start(k,title):
  text(M,34,'UNIVERSAL MARBLE COMPUTER','Bold',9.5,PINE);text(R,34,'READING MAP   /   03','Bold',9.5,PINE,'right');line(M,45,R,45)
  text(M,74,k,'Bold',10.5,RUST);text(M,111,title,'Title',min(23,23*(W-2*M)/pdfmetrics.stringWidth(title,'Title',23)))
 def heading(y,s):text(M,y,s,'Bold',15,PINE)
 def finish(num,footer=''):
  line(M,802,R,802);text(M,815,'STUDENT COURSE   /   CONDITIONAL MODEL · STOCK PHYSICS OPEN','Bold',8.4,MUTED);text(R,815,num,'Sans',9,MUTED,'right')
  if footer:text(M,831,footer,'Sans',8.5,PINE)
  c.showPage()
 def card(y,title,body):
  box(M,y,W-2*M,72,GREEN);text(M+12,y+18,title,'Bold',10,PINE);e=p(y+25,body,M+12,W-2*M-24,11,15);assert e<y+72
 start('FOUNDATION / 07   ·   THE BARREL','Wait for a second marble')
 p(127,'We want the repair to flip A without losing the route that tells control to continue. Use two marbles, a control marble c and a resident helper h. The helper can do the work; control must wait until it is done. A longer track cannot guarantee that the helper has arrived.')
 heading(237,'One inlet, one outlet, a count of arrivals')
 box(M,253,W-2*M,215)
 for i,(label,balls,sub) in enumerate([('EMPTY',[], 'No release'),('WAITING',[BLUE],'No release'),('SECOND ARRIVAL',[BLUE,ORANGE],'Release both')]):
  x=M+16+i*161;cx=x+75
  text(cx,274,label,'Bold',10,PINE,'center');arrow(cx,286,cx,318)
  line(cx-37,318,cx-32,382,PINE,3);line(cx-32,382,cx+32,382,PINE,3);line(cx+32,382,cx+37,318,PINE,3)
  for j,col in enumerate(balls):ball(cx-12+j*23,365,col)
  if i==2:arrow(cx,386,cx,425);ball(cx-12,431,BLUE);ball(cx+12,431,ORANGE)
  text(cx,451,sub,'Sans',10,INK,'center')
 p(485,'The abstract barrel holds its first arrival. On its second arrival it releases both and returns to the empty state. There are not two type-specific outlets: the two marbles leave through the same outlet. Their identities survive.')
 heading(588,'What the VTech piece contributes')
 p(601,'The M-18 tipping bowl is a physical candidate. It accumulates weight and tips. Our two-arrival threshold, safe discharge and rearm are contracts, not measured stock guarantees. If the real threshold differs, its implementation needs a separate proof.')
 card(705,'REMOVE THE BARREL','With only tracks, control can outrun the helper. It could leave while A still stores the wrong value. The barrel makes the next action depend on both arrivals.')
 finish('13','Compare the merge on page 12')
 start('FOUNDATION / 07   ·   THE SORTER','A difference that survives a merge')
 p(127,'The barrel releases both marbles through one outlet. If they are indistinguishable, the shared path cannot know which should flip A and which should wait. We need a component that reads a property of the marble itself.')
 box(M,219,W-2*M,237)
 text(W/2,242,'ONE INLET','Bold',11,PINE,'center');ball(W/2-11,262,ORANGE);ball(W/2+11,262,BLUE)
 arrow(W/2,278,W/2,302);box(W/2-67,303,134,48,'#FFFFFF');text(W/2,323,'Material sorter X','Bold',12,INK,'center');text(W/2,340,'No retained state','Sans',10,MUTED,'center')
 arrow(W/2-35,353,M+105,398,ORANGE);arrow(W/2+35,353,R-105,398,BLUE)
 ball(M+105,407,ORANGE);ball(R-105,407,BLUE);text(M+105,429,'control c','Bold',12,ORANGE,'center');text(R-105,429,'helper h','Bold',12,BLUE,'center')
 p(474,'In the model, the sorter has one entrance, two exits and no memory. Control and helper always take different exits, independent of their order. If the sorter is removed, both can reach the wrong phase rocker. The barrel alone does not distinguish their jobs.')
 heading(579,'A material can carry the role')
 p(592,'For the M-56 candidate, let the control marble have a metal core and the resident helper be ordinary plastic. The orange and blue role colors in the logical diagrams are just a convention; the experimental 3D replay colors metal cyan and plastic orange.')
 card(705,'PREDICT','Send h first, then c. Which outlet should each use? Does reversing their order change the answer?')
 finish('14A','Next: build the candidate from real part families')
 start('FOUNDATION / 07   ·   M-56 GEOMETRY','Turn a material into a route')
 p(127,'VTech magnetic zipline M-56 attracts a MagiTech metal-core marble. An ordinary plastic marble is not attracted. To obtain a sorter, we need both exits to lead into receiving tracks. The following is the actual candidate used in our 3D model.')
 im=Image.open(D/'m56-replay-frame.png').crop((105,92,935,560))
 from reportlab.lib.utils import ImageReader
 c.drawImage(ImageReader(im),M,H-196-260,width=W-2*M,height=260,mask='auto')
 text(M,473,'Replay at 0.58 s: metal (cyan) under the strip; ordinary (orange) on the lower track.','Sans',9.4,MUTED)
 heading(504,'Separate the subcomponents')
 y=518
 for title,desc in [('M-56 magnetic strip','Attracts metal and guides its descent; plastic falls away.'),('Two M-56 end clips','Mount the bar to its supports. Their internal contact surfaces remain unknown.'),('B-01 straight receiver','Candidate passive handoff for the metal marble leaving the bar.'),('T-17 lower track','Candidate ordinary-marble route; its exact mating to this assembly is open.'),('Supports and base','Position parts. Translucent shells in the model are not collision geometry.')]:
  text(M,y+12,title,'Bold',10.8,PINE);y=p(y+18,desc,size=10.8,leading=14)+7
 assert y<795,y
 finish('14B','Model only · manufacturer build manual, step 3-3')
 start('FOUNDATION / 07   ·   M-56 EVIDENCE','Does it actually sort?')
 p(127,'Our model uses gravity, rigid-body contacts and a material-dependent magnetic force. A successful launch must cross the correct modeled outlet. A programmed choice of destination would not be evidence.')
 heading(219,'One complete simulated pair')
 box(M,235,W-2*M,128)
 for i,(t,desc) in enumerate([('0.00 s','Ordinary enters beneath the bar.'),('0.50 s','Metal enters; the ordinary is on its lower route.'),('0.63 s','Ordinary has crossed the lower outlet.'),('0.88 s','Metal has crossed the far outlet.')]):
  text(M+14,258+i*27,t,'Mono',10,PINE);text(M+112,258+i*27,desc,'Sans',10,INK)
 p(376,'Times are sampled from the recorded physics trace, not a timing assumption used to make the sorter work. We repeat the experiment at different speeds, offsets, gaps and model parameters.')
 heading(459,'What has been checked?')
 rows=[('3^8 parameter configurations','2,845 / 6,561 both correct'),('Local parameter refinement','477 / 486 launches'),('Simultaneous tolerance changes','128 / 128 launches'),('Four-marble sequences','320 / 320 launches'),('Long streams, narrowed envelope','238 / 240 launches')]
 for i,(a,b) in enumerate(rows):
  yy=476+i*25;box(M,yy,W-2*M,23,GREEN if i%2==0 else PALE);text(M+8,yy+16,a,'Sans',10,INK);text(R-8,yy+16,b,'Bold',10,PINE,'right')
 p(615,'The two failures in the final long-stream test remain failures. Other runs show ordinary marbles stalling at the lower inlet and being hit by a later marble. Waiting longer alone did not always fix this. Physical readiness and robust port mating still need certificates.')
 card(705,'NEXT QUESTION','Now that the barrel synchronizes and the sorter distinguishes the two marbles, which fixed paths let the first release repair the bit and the second release continue?')
 finish('14C','Replay and interactive 3D model: main laboratory')
 c.save()
def build(src,dest):
 old=fitz.open(src);assert len(old)==54
 with TemporaryDirectory() as tmp:
  pages=Path(tmp)/'new.pdf';render(pages);new=fitz.open(pages);out=fitz.open()
  # Original pages keep printed numbering. Added pages carry 14A-C.
  order=[('old',i) for i in range(12)]+[('new',0),('old',13),('new',1),('new',2),('new',3)]+[('old',i) for i in range(14,54)]
  mapping={i:k for k,(src,i) in enumerate(order) if src=='old'};mapping[12]=12
  for source,i in order:out.insert_pdf(old if source=='old' else new,from_page=i,to_page=i,links=False,annots=False)
  for k,(source,i) in enumerate(order):
   p=out[k]
   if source=='old':
    for link in old[i].get_links():
     if link['kind']==fitz.LINK_GOTO:
      target=14 if i==15 and link['page']==12 else mapping[link['page']]
      p.insert_link({'kind':fitz.LINK_GOTO,'from':link['from'],'page':target,'to':link['to'],'zoom':link.get('zoom',0)})
     elif link['kind']==fitz.LINK_URI:p.insert_link({'kind':fitz.LINK_URI,'from':link['from'],'uri':link['uri']})
   else:
    p.insert_link({'kind':fitz.LINK_GOTO,'from':fitz.Rect(420,18,548,42),'page':2})
    if i==0:p.insert_link({'kind':fitz.LINK_GOTO,'from':fitz.Rect(49,818,295,840),'page':11})
    if i==3:p.insert_link({'kind':fitz.LINK_URI,'from':fitz.Rect(49,818,546,840),'uri':'https://umc-rust.vercel.app/research/vtech/lab/m56/index.html'})
  # Reading map and old return-to-left-arm now refer to the inserted section.
  p=out[2];p.draw_rect(fitz.Rect(121,347,545,371),fill=(1,1,1),color=None,overlay=True);p.insert_text((126,363),'Barrel and magnetic separator',fontsize=11,color=(.15,.25,.20));p.insert_text((340,363),'Understand each primitive.',fontsize=9,color=(.30,.40,.34))
  p=out[mapping[15]];p.draw_rect(fitz.Rect(315,819,550,840),fill=(1,1,1),color=None,overlay=True);p.insert_text((331,831),'Return to the sorter  >  14A',fontsize=9,color=(.22,.41,.34))
  out.set_metadata(old.metadata)
  out.set_page_labels([{'startpage':0,'prefix':'','style':'D','firstpagenum':1},{'startpage':14,'prefix':'14A','style':''},{'startpage':15,'prefix':'14B','style':''},{'startpage':16,'prefix':'14C','style':''},{'startpage':17,'prefix':'','style':'D','firstpagenum':15}])
  out.save(dest,garbage=4,deflate=True);check=fitz.open(dest);assert len(check)==57
  for k,(source,i) in enumerate(order):
   if source=='old' and i not in (2,15):
    a=old[i].get_pixmap(matrix=fitz.Matrix(.4,.4));b=check[k].get_pixmap(matrix=fitz.Matrix(.4,.4));assert a.samples==b.samples,(i,k)
  for k in (12,14,15,16):check[k].get_pixmap(matrix=fitz.Matrix(1.25,1.25)).save(str(D/f'page-{k+1}.png'))
if __name__=='__main__':build(sys.argv[1],sys.argv[2])
