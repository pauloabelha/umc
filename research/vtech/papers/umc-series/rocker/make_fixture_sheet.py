from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor,white
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from pathlib import Path
import math,json
D=Path(__file__).parent
for n,p in [('Body','/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf'),('Bold','/usr/share/fonts/truetype/artifacts/inter/Inter_700Bold.ttf'),('Mono','/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf')]:pdfmetrics.registerFont(TTFont(n,p))
W,H=A4;M=45;CW=W-2*M;green=HexColor('#355D4F');ink=HexColor('#23382F');amber=HexColor('#E9BA36');clay=HexColor('#B55320');pale=HexColor('#E8EFE5');light=HexColor('#F4F3EF');c=canvas.Canvas(str(D/'UMC-Rocker-Prototype-Test-Sheet.pdf'),pagesize=A4)
def tx(s,x,y,size=11,font='Body',col=ink):
 c.setFillColor(col);c.setFont(font,size);c.drawString(x,y,s)
def para(s,y,size=11.6,lead=16):
 p=Paragraph(s,ParagraphStyle('p',fontName='Body',fontSize=size,leading=lead,textColor=ink));_,h=p.wrap(CW,H);p.drawOn(c,M,y-h);return y-h-10
def header(n,title):
 c.setFillColor(light);c.rect(0,0,W,H,fill=1,stroke=0);tx('UNIVERSAL MARBLE COMPUTER / BENCH TEST',M,H-39,9,'Bold',green);tx(title,M,H-84,25,'Bold');tx('CONDITIONAL MODEL • REAL HARDWARE NOT YET TESTED',M,28,8,'Bold',green);tx(str(n),W-M-8,28,8,'Mono')
def arrow(x1,y1,x2,y2):
 c.setStrokeColor(clay);c.setLineWidth(1.4);c.line(x1,y1,x2,y2);a=math.atan2(y2-y1,x2-x1);p=c.beginPath();p.moveTo(x2,y2);p.lineTo(x2-8*math.cos(a-.4),y2-8*math.sin(a-.4));p.lineTo(x2-8*math.cos(a+.4),y2-8*math.sin(a+.4));p.close();c.setFillColor(clay);c.drawPath(p,fill=1,stroke=0)
header(1,'One rocker: the first real test')
y=para('The current collision-driven prototype has an upper inlet, one free hinge, a central fin and two lower outlets. The numbers below are the existing model dimensions at its unit scale, not measured VTech specifications. A physical fixture will need a real pin, bearings, clearance and hard stops.',H-112)
# Draw exact local dimension geometry in front elevation, b=0/1. Schematic not fabrication geometry.
for i,b in enumerate((0,1)):
 x=M+123+i*250; cy=H-340
 angle=(.4 if b==0 else -.4)
 c.setFillColor(pale);c.roundRect(x-110,cy-72,220,190,8,stroke=0,fill=1)
 tx(f'OLD POSE {b}',x-100,cy+95,11,'Bold',green)
 c.setFillColor(amber);c.circle(x,cy+68,13,stroke=0,fill=1);arrow(x,cy+50,x,cy+23)
 c.saveState();c.translate(x,cy);c.rotate(angle*180/math.pi);c.setFillColor(amber);c.rect(-85,-4,170,8,fill=1,stroke=0);c.rect(-4,0,8,47,fill=1,stroke=0);c.restoreState()
 c.setFillColor(green);c.circle(x,cy,6,fill=1,stroke=0)
 tx('left',x-93,cy-44,10,'Bold');tx('right',x+60,cy-44,10,'Bold')
 if b==0:arrow(x+60,cy-8,x+96,cy-31)
 else:arrow(x-60,cy-8,x-96,cy-31)
 tx('exit '+('right' if b==0 else 'left')+' → pose '+str(1-b),x-100,cy-63,10,'Bold',green)
y=H-430
tx('Nominal dimensions from the existing source',M,y,14,'Bold',green);y-=23
data=[('Envelope','180 × 120 × 180 mm (x, y, z)'),('Marble','22 mm diameter; modeled mass 5 g'),('Rocker plate','90 × 4 × 44 mm'),('Vertical divider','4 × 25 × 44 mm'),('Hinge center','90, 25, 90 mm; axis along z'),('Stops','−0.4 and +0.4 radians (≈23° each way)'),('Rocker mass','1 g model; 80% assigned to divider')]
for i,(a,b) in enumerate(data):
 if i%2==0:c.setFillColor(white);c.rect(M,y-20,CW,22,fill=1,stroke=0)
 tx(a,M+8,y-12,10,'Bold',green);tx(b,M+171,y-12,10);y-=24
y=para('Fabrication caution: the mathematical hinge is a constraint, not a printable axle. Treat these dimensions as a starting fixture. Verify the actual center of mass, pivot friction and stop angle before choosing material or mounting the part.',y-10,10.6,14.5)
c.showPage();header(2,'Observe the motion, not the answer')
y=para('Release one marble into the upper inlet and let it leave. Record the old pose, the actual outlet, the final settled pose and any jam. Reintroduce the same marble only after it has exited; do not touch or reinitialize the rocker between passes. Film one uninterrupted series from the same local viewing direction. Show the old pose, outlet crossing, and settled pose after the marble fully clears the outlet and before each reentry. Record continued oscillation as unsettled.',H-110)
y-=6;tx('Fresh CPU rigid-body experiment',M,y,15,'Bold',green);y-=22
data=json.loads((D/'rocker-cpu-receipt.json').read_text())['results']
for i,v in enumerate((0,-2,2,-4,4)):
 rows=[r for r in data if round(r['offsetMetres']*1000)==v]
 c.setFillColor(white if i%2==0 else pale);c.rect(M,y-22,CW,24,fill=1,stroke=0);tx(f'Inlet offset {v:+d} mm',M+10,y-14,11,'Bold',green);tx(f'{sum(r["ok"] for r in rows)}/{len(rows)} alternating contacts and exits',M+200,y-14,11);y-=26
y=para('100/100 modeled visits passed: five inlet offsets, two starting poses, ten consecutive reentries each. The backend observed simulated hinge rotations and ball crossings, not a semantic assignment. Terminal hinge magnitude was approximately 0.4 rad in every case. This does not test real contact friction, tolerances, pin play, or commercial part fit.',y-10)
y-=6;tx('Real bench acceptance record',M,y,15,'Bold',green);y-=24
y=para('Before testing, complete the mass and pivot measurement record on page 3. First test both starting poses, ten consecutive releases each at center. Repeat at ±2 mm and ±4 mm if the inlet physically admits those offsets. A failed case is evidence; do not manually correct it or discard it. The same pose must remain stable after departure. Record the part or fabricated prototype, measured dimensions, marble diameter, and video for each series.',y,11,15)
for x,l in [(M+4,'Old pose'),(M+102,'Exit left/right'),(M+245,'New pose'),(M+365,'Pass/fail')]:tx(l,x,y,10,'Bold',green)
y-=6
for i in range(5):c.setStrokeColor(green);c.setLineWidth(.5);c.line(M,y-16,CW+M,y-16);y-=22
para('Success means both the actual exit and the settled pose equal 1−old pose. The real-world experiment is still open.',y-5,10.7,14)
c.showPage();header(3,'Match the mass, not just the shape')
y=para('A mechanical drawing does not determine inertia. The source model assigns 80% of the 1 g rocker mass to its divider. A homogeneous solid with the same two collision boxes would assign only about 21.7% to that divider. Neither value is a measurement of a fabricated part.',H-111)
tx('Static comparison at the upright position',M,y,15,'Bold',green);y-=24
rows=[('Source model','1.000 g','10.00 mm','7.74 µJ'),('Equal-mass uniform boxes','1.000 g','2.72 mm','2.10 µJ'),('Hypothetical solid union','23.866 g','2.75 mm','50.8 µJ')]
for x,l in [(M+6,'assumption'),(M+213,'mass'),(M+306,'COM above pin'),(M+421,'barrier')]:tx(l,x,y,9,'Bold',green)
y-=8
for i,(a,b,d,e) in enumerate(rows):
 c.setFillColor(white if i%2==0 else pale);c.rect(M,y-23,CW,25,fill=1,stroke=0)
 tx(a,M+6,y-14,9.5,'Body');tx(b,M+213,y-14,9.5,'Mono');tx(d,M+306,y-14,9.5,'Mono');tx(e,M+421,y-14,9.5,'Mono');y-=26
y=para('COM means center of mass. The gravity-only barrier is mgh(1−cos 0.4) from either stop to upright. The hypothetical solid uses 1.2 g/cm³ and subtracts the 0.352 cm³ overlap; it is not a material specification. Its inertia and bearing friction may differ. The actual solver matrix also passed the 24.288 g uniform separate-collider variant (24/24); all six mass-only variants passed 144/144. A locked hinge and a very heavy configuration each failed. These are model results only.',y-9,10.8,14.7)
tx('Record before first physical release',M,y,15,'Bold',green);y-=24
for label in ('Actual marble mass and diameter','Actual moving rocker mass (include attached moving pieces)','Measured COM relative to pin: height and lateral offset','Actual stop angles and pivot dimensions / play','Build classification: geometry-only or mass-calibrated'):
 tx(label,M+5,y-3,10.2,'Bold',green);c.setStrokeColor(green);c.setLineWidth(.5);c.line(M+5,y-24,M+CW-5,y-24);y-=40
y=para('Find COM before assembly by balancing or suspending the rocker from two points and marking the intersection of the plumb lines in its rocking plane. Record the measurement uncertainty. An outline-only build is useful, but a mismatch is not an exact falsification of the original mass-calibrated model. A successful run is evidence for that measured physical build.',y-5,10.6,14.2)
c.showPage();c.save()
