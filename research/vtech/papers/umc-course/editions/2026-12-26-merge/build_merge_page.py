"""Replace only page 12 of the exact Fixed-Wiring edition, preserving all links.

Run: python build_merge_page.py INPUT.pdf OUTPUT.pdf
Requires ReportLab, pypdf and DejaVu/Inter fonts as in the original course.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
from math import atan2, cos, sin
import sys
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor, white
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from pypdf import PdfReader, PdfWriter
from pypdf.generic import NameObject

W,H=595.2756,841.8898
M=49
R=W-M
INK='#263832';PINE='#376957';RUST='#B7462B';BLUE='#126F96';ORANGE='#D46119'
GRAY='#D0DCD5';MUTED='#596D63';PALE='#F3F0EC';GREEN='#E4ECE7';ICE='#E3F0F5'
fonts={'Title':'/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
       'Sans':'/usr/share/fonts/truetype/artifacts/inter/Inter_400Regular.ttf',
       'Bold':'/usr/share/fonts/truetype/artifacts/inter/Inter_700Bold.ttf',
       'Serif':'/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf',
       'Mono':'/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'}
for name,path in fonts.items():pdfmetrics.registerFont(TTFont(name,path))
def render(out):
    c=canvas.Canvas(str(out),pagesize=(W,H))
    def txt(x,y,s,font='Sans',size=11,fill=INK,align='left'):
        c.setFont(font,size);c.setFillColor(HexColor(fill))
        {'left':c.drawString,'center':c.drawCentredString,'right':c.drawRightString}[align](x,H-y,s)
    def line(x1,y1,x2,y2,col=GRAY,w=1):
        c.setStrokeColor(HexColor(col));c.setLineWidth(w);c.line(x1,H-y1,x2,H-y2)
    def arrow(x1,y1,x2,y2,col=PINE,w=2.2):
        line(x1,y1,x2,y2,col,w);a=atan2(y2-y1,x2-x1)
        p=c.beginPath();p.moveTo(x2,H-y2)
        for d in [-.42,.42]:p.lineTo(x2-8*cos(a+d),H-(y2-8*sin(a+d)))
        p.close();c.setFillColor(HexColor(col));c.drawPath(p,fill=1,stroke=0)
    def box(x,y,w,h,fill=PALE,r=8):
        c.setFillColor(HexColor(fill));c.roundRect(x,H-y-h,w,h,r,stroke=0,fill=1)
    def ball(x,y):
        c.setFillColor(HexColor(ORANGE));c.setStrokeColor(white);c.setLineWidth(1.4);c.circle(x,H-y,7,fill=1,stroke=1)
        c.setFillColor(white);c.circle(x-2,H-y+2,1.5,fill=1,stroke=0)
    def para(y,s,x=M,w=W-2*M,size=12.1,leading=16.8):
        st=ParagraphStyle('body',fontName='Serif',fontSize=size,leading=leading,textColor=HexColor(INK))
        p=Paragraph(s,st);_,h=p.wrap(w,1000);p.drawOn(c,x,H-y-h);return y+h
    # Reproduce the existing page frame; the original annotations remain active.
    txt(M,34,'UNIVERSAL MARBLE COMPUTER','Bold',9.5,PINE)
    txt(R,34,'READING MAP    /    03','Bold',9.5,PINE,'right')
    line(M,45,R,45,GRAY,.75)
    txt(M,74,'FOUNDATION  /  06     ·     THE RETURN TRACK','Bold',10.5,RUST)
    txt(M,111,'What is lost at the merge?','Title',23,INK)
    para(127,'A <b>merge</b> is a junction with two (or more) input tracks and one output track. It does not combine two marbles. Either marble can enter independently. In our ideal model it has no memory: after the junction both arrivals occupy the same track.',size=12,leading=16)
    # Two input routes, illustrated side by side. Colors identify histories,
    # not different material marbles. One orange marble per execution.
    box(M,208,W-2*M,263,PALE,10)
    txt(M+14,230,'BEFORE THE MERGE','Bold',10,PINE)
    txt(R-14,230,'Alternative runs (one marble each)','Sans',9.8,MUTED,'right')
    lx=M+120;rx=R-120;cx=W/2
    box(M+14,242,231,57,GREEN,6);box(R-245,242,231,57,ICE,6)
    txt(lx+9,260,'Fresh request','Bold',11,PINE,'center')
    txt(lx+9,280,'11   (three tickets)','Mono',11,INK,'center')
    txt(rx-9,260,'Return from underflow','Bold',11,BLUE,'center')
    txt(rx-9,280,'00 → 01 → 11','Mono',11,INK,'center')
    # The arrows actually meet, the common segment is a single gray track.
    l=lx+9;r=rx-9
    arrow(l,301,cx,338,PINE,2.8);arrow(r,301,cx,338,BLUE,2.8)
    ball(l+24,310);ball(r-24,310)
    c.setFillColor(HexColor(INK));c.circle(cx,H-338,3.7,fill=1,stroke=0)
    txt(cx,330,'MERGE','Bold',9.5,INK,'center')
    txt(M+14,350,'AFTER THE MERGE','Bold',10,PINE)
    arrow(cx,342,cx,380,INK,3);ball(cx,361)
    txt(cx+15,359,'same inlet · same kind of marble','Sans',10,INK)
    # Same switch state and single left outlet.
    box(cx-66,382,132,43,'#FFFFFF',6)
    txt(cx,398,'A flips: 1 → 0','Bold',10.8,INK,'center')
    txt(cx,416,'11  →  10','Mono',14,INK,'center')
    arrow(cx,426,cx-80,426,INK,2.8);ball(cx-55,426)
    txt(cx-83,429,'Left outlet','Bold',10,INK,'right')
    txt(cx,452,'Same state. Same exit. One fixed track.','Bold',11.4,INK,'center')
    # Explain the semantics, then contrast the two possible fixed choices.
    y=para(484,'Before the merge, position tells us whether the marble is a fresh request or a repair. Afterwards that distinction is gone, unless something else in the machine stored it. Both arrivals see A=1, B=1 and the same input port. Both flip A and leave the left outlet with 10.',size=12,leading=16)
    txt(M,y+25,'One outlet; two incompatible requirements','Bold',14.5,PINE)
    y0=y+38
    cw=(W-2*M-12)/2
    def alternative(x,color,label,required,passlabel,fail):
        box(x,y0,cw,78,color,7)
        txt(x+12,y0+17,label,'Bold',10.7,INK)
        txt(x+12,y0+33,required,'Mono',10,INK)
        txt(x+12,y0+49,passlabel,'Sans',10,PINE)
        txt(x+12,y0+65,fail,'Sans',10,RUST)
    alternative(M,GREEN,'Wire left to dispenser','10 → DECREMENTED','Fresh request: correct.','Repair: wrongly leaves 10.')
    alternative(M+cw+12,ICE,'Wire left to B','10 → 00','Repair: restores B; needs ZERO.','Fresh request: wrongly erases 2 tickets.')
    y1=y0+91
    box(M,y1,W-2*M,62,GREEN,7)
    txt(M+14,y1+18,'DESIGN THE NEXT PART','Bold',10,PINE)
    para(y1+25,'The track cannot decide based on a history it cannot observe. What could carry that missing information through the merge?',M+14,W-2*M-28,11.6,15.5)
    assert y1+62<790, (y1,y)
    line(M,802,R,802,GRAY,.7)
    txt(M,815,'STUDENT COURSE    /    CONDITIONAL MODEL · STOCK PHYSICS OPEN','Bold',8.4,MUTED)
    txt(R,815,'12','Sans',9,MUTED,'right')
    txt(M,831,'Open the original lab  ·  direct dec','Sans',8.5,PINE)
    txt(R,831,'Follow the repaired path    →    18','Bold',8.5,PINE,'right')
    c.showPage();c.save()
def main():
    if len(sys.argv)!=3:raise SystemExit(__doc__)
    src,dest=map(Path,sys.argv[1:])
    with TemporaryDirectory() as d:
        p=Path(d)/'p12.pdf';render(p)
        reader=PdfReader(src);fresh=PdfReader(p)
        assert len(reader.pages)==54
        writer=PdfWriter(clone_from=reader)
        target=writer.pages[11];new=fresh.pages[0]
        # Page object and existing annotation destinations stay unchanged.
        target[NameObject('/Contents')]=new.raw_get('/Contents').clone(writer)
        target[NameObject('/Resources')]=new.raw_get('/Resources').clone(writer)
        with dest.open('wb') as f:writer.write(f)
        check=PdfReader(dest)
        assert len(check.pages)==54
        assert 'What is lost at the merge?' in check.pages[11].extract_text()
        for i in range(54):
            assert len(reader.pages[i].get('/Annots',[]))==len(check.pages[i].get('/Annots',[]))
            if i!=11:assert reader.pages[i].get_contents().get_data()==check.pages[i].get_contents().get_data(),i
if __name__=='__main__':main()
