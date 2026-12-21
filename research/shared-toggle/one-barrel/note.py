"""Typeset Two Meetings with ReportLab and the UMC paper fonts."""
from math import atan2, cos, sin, pi
from pathlib import Path
from os import environ
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics as fm
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit

root = Path(environ.get("UMC_FONTS", "/usr/share/fonts/truetype/artifacts"))
for key, family, weight in [
    ('Text','Lora','400Regular'), ('Title','Lora','700Bold'),
    ('Sans','Lato','400Regular'),('Bold','Lato','700Bold'),('Code','DMMono','400Regular')
]:
    name = family+'_'+weight+'.ttf'
    path = next(root.rglob(name))
    fm.registerFont(TTFont(key,str(path)))

W,H = 516,708
L,R = 42,474
ink,green,red,gray,fog,rule = map(HexColor, ['#142B36','#006C5A','#B04925','#4B6067','#EDF5F1','#BBCBC8'])
pdf = canvas.Canvas('Two-Meetings.pdf',pagesize=(W,H),invariant=1)
pdf.setTitle('Two Meetings | A single-barrel construction for universal marble computation')
pdf.setAuthor('Universal Marble Computer project')
pdf.setLineCap(1)
repo='https://github.com/pauloabelha/umc/tree/main/research/shared-toggle/'

def label(x,y,t,f='Sans',s=10,c=ink,align='left',url=None):
    length = fm.stringWidth(t,f,s)
    x-=length*{'left':0,'center':.5,'right':1}[align]
    if x<20 or x+length>W-20:
        raise ValueError((t,x,length))
    pdf.setFillColor(c)
    pdf.setFont(f,s)
    pdf.drawString(x,H-y,t)
    if url:
        pdf.linkURL(url,(x,H-y-2,x+length,H-y+s),relative=0,thickness=0)

def para(y,t,w=R-L,x=L,s=11.4,l=16.4,f='Text',c=ink):
    lines=simpleSplit(t,f,s,w)
    for row in lines:
        label(x,y,row,f,s,c)
        y+=l
    return y

def seg(x,y,x2,y2,c=rule,th=.65):
    pdf.setLineWidth(th)
    pdf.setStrokeColor(c)
    pdf.line(x,H-y,x2,H-y2)

def dot(x,y,r,col):
    pdf.setFillColor(col)
    pdf.circle(x,H-y,r,fill=1,stroke=0)

def band(x,y,w,h):
    pdf.setFillColor(fog)
    pdf.roundRect(x,H-y-h,w,h,6,fill=1,stroke=0)

def head(i,topic,title):
    pdf.setLineCap(1)
    label(L,31,'UNIVERSAL MARBLE COMPUTER     /     21 DEC 2026','Bold',8.5,green)
    label(R,31,topic.upper(),'Bold',8.5,gray,'right')
    seg(L,42,R,42)
    label(L,83,title,'Title',25.6)
    seg(L,666,R,666)
    label(L,685,'TWO MEETINGS     /     RESEARCH NOTE','Bold',8.5,gray)
    label(R,685,str(i)+'     /     5','Bold',9,green,'right')

def section(y,t):
    label(L,y,t,'Title',14.1)

def table(y,cols,rows,ht=22,font='Code',size=10):
    for row_index,row in enumerate(rows):
        for x,t in zip(cols,row):
            label(x,y,t,'Bold' if not row_index else font,9.1 if not row_index else size,
                  gray if not row_index else green if x==cols[0] else ink)
        seg(L,y+6,R,y+6,green if not row_index else rule,1 if not row_index else .45)
        y+=ht
    return y

def ref(y,t,path):
    label(L,y,t,'Bold',9,green,url=path if path.startswith('http') else repo+path)

def arrow(*points, col=ink,th=1.55,tip=6):
    for a,b in zip(points,points[1:]):
        seg(*a,*b,col,th)
    x,y=points[-1]
    u,v=points[-2]
    angle=atan2(y-v,x-u)
    for sign in [-1,1]:
        direction=angle+sign*pi/6
        seg(x,y,x-tip*cos(direction),y-tip*sin(direction),col,th)

def sort(x,y):
    corners=[(x-9,y),(x,y-9),(x+9,y),(x,y+9),(x-9,y)]
    for a,b in zip(corners,corners[1:]):
        seg(*a,*b,ink,1.5)

def barrel(x,y,name):
    for a,b in [(-18,-13),(18,13)]:
        seg(x+a,y-10,x+b,y+10,ink,1.6)
    seg(x-13,y+10,x+13,y+10,ink,1.6)
    label(x,y+4,name,'Bold',12,ink,'center')

def gate(x,y):
    seg(x-18,y+4,x+18,y-4,green,4)
    seg(x,y,x-3,y-14,green,4)
    dot(x,y,3.4,ink)


def legend(x,y,t,col=ink):
    label(x,y,t,'Bold',9.8,col,'center')

def marker(x,y,s):
    dot(x,y,10,ink)
    label(x,y+3.4,s,'Bold',9.6,HexColor('#FFFFFF'),'center')

def main(y,t):
    return para(y,t,s=11.1,l=15.9)

def small(y,t):
    return para(y,t,s=9.6,l=12.7,f='Sans',c=gray)

def finish(y,t,path):
    if y > 651:
        raise ValueError(('bottom',y))
    ref(650,t,path)
    pdf.showPage()

head(1,'The construction','Two Meetings')
main(112,'A marble leaves by the left arm. The next one flips the green lever to the right and follows it. There is one entrance. How can a second track change this very same bit without sending its traveller down either arm?')
band(L,165,R-L,262)
dot(61,183,4,red)
label(71,186,'Control','Bold',9.4,red)
dot(129,183,4,green)
label(139,186,'Helper','Bold',9.4,green)
sort(345,183)
label(361,186,'Material sorter','Bold',9.4)
# A through visit. The outlet labels B refer to the same physical barrel.
legend(61,242,'T',red)
arrow((73,238),(99,238),col=red)
barrel(121,238,'B')
arrow((141,238),(161,238))
sort(172,238)
legend(172,222,'X')
arrow((182,238),(204,218),(234,218),col=red)
arrow((182,238),(204,281),(234,281),col=green)
for y,name in [(218,'C'),(281,'H')]:
    gate(254,y)
    legend(255,y+18,name)
arrow((275,218),(318,208),(363,208),col=red)
arrow((275,218),(318,238),(363,238),col=red)
arrow((275,281),(318,294),(363,294),col=green)
marker(377,208,'B')
marker(377,294,'B')
label(373,241,'Through','Bold',10,red)
legend(337,204,'1',red)
legend(337,234,'2',red)
legend(337,290,'2',green)
arrow((254,302),(254,339),col=green)
legend(264,317,'1',green)
legend(61,333,'S',red)
arrow((73,330),(250,330),col=red)
dot(254,330,2.6,ink)
gate(254,355)
label(276,347,'D   Data lever','Bold',9.6)
arrow((234,355),(181,377))
arrow((274,355),(327,377))
sort(172,381)
sort(336,381)
arrow((161,381),(99,381),col=red)
label(90,384,'Left','Bold',10,red,'right')
arrow((347,381),(409,381),col=red)
label(418,384,'Right','Bold',10,red)
arrow((172,393),(172,406),(240,406),col=green)
arrow((336,393),(336,406),(268,406),col=green)
marker(254,406,'B')
small(445,'Fig. 1    Every B leads to the same barrel. The numbers on the two private levers C and H give the first and second exits. Arrows specify wiring. Lifts and supports are omitted.')
section(493,'Send a helper through the lever')
y=main(516,'At S the control marble visits D itself. A sorter on each arm lets the control leave on that side. At T it joins a waiting helper in B. When the pair tips the barrel, a sorter sends each marble to its own alternating lever.')
y=main(y+5,'On the first release C sends the control back to B. H sends the helper through D. Both arms return the helper to B. On the second release C lets the control leave and H sends the helper home. The two private levers are ready for another pair of visits.')
finish(y,'Lean    /    The room and the first control exit','universality/OneBarrel.lean')

head(2,'Order and memory','A flip before departure')
y=main(112,'Let the bit name the next side, so that a lever pointing left stores a one. For a read S we want the exit named by the bit. For a through call T we want one fixed exit. Both calls must complement the bit.')
table(181,[L,146,260,404],[('Last exit','Call order','Control exits','Last tilt'),
   ('Left','S then T','Right, through','Left'),('Left','T then S','Through, left','Left'),
   ('Right','S then T','Left, through','Right'),('Right','T then S','Through, right','Right')],ht=19,font='Sans',size=10.5)
section(298,'Lemma 1    The control cannot get ahead of the write')
y=main(323,'On its first trip back to the barrel the control may beat the helper by any margin. It waits. A second release requires both marbles, and the only way home for the helper on its first trip leads through D. Thus the flip must have occurred before the control can leave.')
section(414,'Lemma 2    A new call may start at once')
y=main(438,'When the control leaves, C is restored. The helper may be home, at the barrel sorter, or on its way to H. In the latter two cases H still owes its second flip. Its only possible continuation sends the helper home without touching D. A new S may therefore proceed. A new T waits for the helper.')
y=main(y+5,'These three stages and the two data tilts give six possible checkpoints. A case analysis on each enabled move proves that every call reaches such a checkpoint in at most fourteen events. Counting stops at the first control exit. No reset is inserted between calls.')
band(L,588,R-L,44)
para(605,'A counterexample. If the control alone can tip B on its return, it can take its second turn at C and leave before the helper has reached D.',w=408,x=54,s=10.2,l=13.4,f='Bold',c=green)
finish(636,'Audit    /    All 560 histories and the failures caused by five interventions','one-barrel/replay.py')

head(3,'Arbitrary batches','One helper from any group')
y=main(111,'A real barrel may require several helpers. Suppose it holds every proper part of a group consisting of the control and m helpers, yet tips with the whole group. We must send exactly one helper to H on each release.')
section(183,'The construction for three helpers')
band(L,201,R-L,147)
label(55,222,'From X','Bold',9.5,green)
label(55,234,'helper side','Sans',9,green)
arrow((57,253),(140,253),col=green)
gate(161,253)
legend(161,224,'1')
arrow((182,253),(274,253),col=green)
gate(295,253)
legend(295,224,'0')
arrow((316,253),(410,253),col=green)
marker(424,253,'H')
arrow((161,265),(161,295),col=ink)
marker(161,310,'B')
arrow((295,265),(295,327),(95,327),(95,258),col=ink)
legend(226,245,'Right',green)
legend(358,245,'Right',green)
label(169,283,'Left','Bold',9)
label(304,283,'Left','Bold',9)
label(306,330,'Back to the inlet','Bold',9.4)
dot(95,253,2.5,green)
small(367,'Fig. 2    Read the digits of m − 1 from left to right. A left exit on a 1 goes to B. A left exit on a 0 goes back to the inlet. Every right exit carries. Both levers initially send left.')
section(418,'Lemma 3    The last carry restores the entire bank')
y=main(441,'With three helpers the four successive trips from the inlet end at B, the inlet, B and H. In general, start with the empty chain and one carry. Appending a gate replaces that last carry by its left route, then repeats the whole old cycle. The number sent to B doubles and the new digit is added. The digits therefore give m − 1 returns and one final carry. Each lever has then made an even number of turns.')
y=main(y+4,'Even overlapping trips work. Enabled contacts at distinct levers commute. Two helpers at the same lever are interchangeable. Any available contact can therefore be moved to the front of a finite completion, shortening it by one. Every order finishes. A final left turn would leave its own lever unrestored, so selection is last.')
finish(y,'Lean    /    The selector, commuting contacts and the last carry','universality/SelectorFlow.lean')

head(4,'Universality','From one room to a tape')
section(119,'Theorem    A fixed interpreter')
y=main(143,'Assume the stated lever, sorting and release laws, together with lossless fixed connections that deliver each marble in finite time. For each suitable positive helper count, a fixed extensible line of rooms simulates every binary Turing machine on finite input. It halts exactly when the machine halts and recovers the final state and tape relative to the final head.')
section(258,'Proof')
y=main(283,'The original UMC interpreter uses a row of two-input switches at each tape square. An inscription encodes the program and its input. Replace each switch by Fig. 1. Insert Fig. 2 on the helper side of the barrel sorter when necessary. Fix all wiring before choosing the inscription.')
y=main(y+5,'By Lemma 3 each release sends one helper to H. All others are committed to B. Since every proper load must wait, the next tip also waits for these returns. Lemmas 1 and 2 now apply. Each exit gives exactly the old successor wire and the old change of bit. Other rooms can complete returns without changing their data.')
y=main(y+5,'Induction on completed calls gives the same position and entire store at every checkpoint. The original seven-state interpreter theorem now gives halting, readout and divergence. Each finite prefix fits on some finite strip and survives extension. Left and right overflow remain distinct from halt.')
y=main(y+5,'The second UMC compiler chooses wiring for the program. The identical substitution preserves its absolute head, state and tape. The audit checks that this second proof is independent of the seven-state circuit.')
band(L,591,R-L,42)
para(608,'Per site    One barrel, three sorters, three levers, m helpers and one extra lever per digit of m − 1 (none for m = 1). One control serves all sites.',w=408,x=54,s=10.2,l=13.4,f='Bold',c=green)
finish(637,'Lean    /    The general theorem and the assumptions on release','universality/OneBarrelBatch.lean')

head(5,'The physical question','Can the kit do it?')
y=main(110,'A tipping barrel may respond to mass, timing or both. Can it take over the job of the magnetic sorters? There is a counting obstruction.')
section(166,'Proposition    Waiting alone cannot route the marbles')
y=main(189,'Consider any finite room whose parts have fixed sequences of destinations indexed by departure number. A lever alternates. A one-spout barrel may hold any load and release it at any time. Compare two trials with identical initial settings and the same number of arrivals at each external input.')
y=main(y+4,'At each part, cancel the common prefix of the two departure sequences. Count only the positive excess in the first trial. Merging paths can only decrease this sum. Conservation at each part bounds its excess departures by its excess internal arrivals plus the inventory left there in the second trial. Sum and cancel the internal arrivals. The excess at any exit is at most that remaining inventory.')
y=main(y+4,'Start with bit zero. Repeating S T gives one left exit per pair. Repeating T S gives none. With h resident helpers, h + 1 pairs contradict the bound. Some routing has to escape the fixed sequences. A genuine material sorter would do it.')
section(460,'What remains to establish on VTech parts')
y=main(483,'The M-18 challenge asks how many marbles tip the barrel. Check mixed loads in every order, full discharge and automatic reset. For the M-56 zipline, verify separate usable paths for both materials, even in a burst. Test the alternating lever with both kinds, then close the returns and connect sites using ordinary kit joints.')
small(592,'This is a proof for ideal components. The commercial implementation is open. The linked protocol gives the build sheets, loss conditions, Lean declarations and reproduction commands.')
finish(636,'Sources and tests    /    VTech manuals, the UMC proofs and the counting bound','one-barrel/README.md')
pdf.save()
