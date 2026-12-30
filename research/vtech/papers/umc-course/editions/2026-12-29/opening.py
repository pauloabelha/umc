"""The first experiment and the direct circuits that grow out of it."""
import subprocess
from layout import *
from layout import text as t
import layout as L

BOARDS = SOURCE+'audit/Boards.lean'
COMPACT = SOURCE+'compact/README.md'


def cover(c,first,contents):
    """Keep the original title treatment and direct links in the continuous edition."""
    c.bookmarkPage('p1')
    c.addOutlineEntry('Universal Marble Computer','p1')
    rect(0,0,W,H,sand)
    logo(M+7,46)
    t(M+28,49,'PAULO ABELHA',10.5,'Bold',pine)
    t(W-M,49,'FIXED WIRING EDITION     /     2026',10,'Bold',pine,'right')
    rule(M,70,W-M,70,ink)
    for i,s in enumerate(['Universal','Marble','Computer']):
        t(M-4,153+74*i,s,78,'Bold')
    dot(M+width('Computer','Bold',78)+10,294,9,orange)
    photo('direct-loop',M+106,318,A-106,348)
    rule(M,697,W-M,697,ink)
    t(M,744,'From one bit to a universal machine',23,'Bold')
    t(M,802,'Chapter 1   →',11,'Bold',rust)
    link(M,780,100,36,first)
    t(W/2,802,'Contents',11,'Bold',pine,'mid')
    link(W/2-44,780,88,36,contents)
    t(W-M,802,'Open the simulator   ↗',11,'Bold',pine,'right')
    link(W-M-149,780,149,36,ROOT)
    c.showPage()


def path(points, colour=teal, weight=2):
    p = L.c.beginPath()
    p.moveTo(points[0][0], H-points[0][1])
    for point in points[1:]:
        if len(point) == 2:
            p.lineTo(point[0], H-point[1])
        else:
            a,b,c,d,e,f = point
            p.curveTo(a,H-b,c,H-d,e,H-f)
    L.c.setStrokeColor(HexColor(colour))
    L.c.setLineWidth(weight)
    L.c.drawPath(p)


def rocker(u,v,pose=0,scale=1):
    d = (1-2*pose)*scale
    path([(u-10*scale,v+14*scale),(u,v),(u+10*scale,v+14*scale),(u-10*scale,v+14*scale)],pine,2)
    rule(u-30*scale,v+8*d,u+30*scale,v-8*d,ink,6*scale)
    dot(u,v,5*scale,ink)
    dot(u,v,2.5*scale,white)


def schematic(u,v):
    # Both UMC wires reach A.in. Highlight the first departure from pose 0.
    rect(u-60,v-29,120,65,mist,10)
    rocker(u,v-1,0,1.12)
    for sign, label, colour in [(-1,'Left',teal),(1,'Right',rust)]:
        a, b = u+sign*36, u+sign*94
        path([(a,v+36),(a,v+55),(a,v+75,b,v+75,b,v+50),
              (b,v-53),(b,v-74,b-sign*10,v-80,b-sign*30,v-80),(u,v-80)],
             colour,2.4)
        arrow(b,v+6,b,v-11,colour,2.4)
        arrow(b-sign*34,v-80,b-sign*52,v-80,colour,2)
        dot(a,v+36,3.8,colour)
        t(u+sign*64,v+51,label,10.8,'Bold',colour,'mid')
    dot(u,v-80,3.1,ink)
    arrow(u,v-80,u,v-30,ink,2.2)
    dot(u,v-61,8,white)
    dot(u,v-61,5.8,orange)
    t(u+13,v-57,'B',10.5,'Code',rust)
    t(u-9,v-38,'in',10.5,'Bold',pine,'right')
    t(u,v+29,'A = 0',10.8,'Code',ink,'mid')
    t(u,v+88,'Both paths feed the same inlet.',10.5,'Text',gray,'mid')


def states(x,y):
    a,b,v = x+106,x+A-106,y+63
    for start,end,sign,label in [(a,b,-1,'Right turn writes 0'), (b,a,1,'Left turn writes 1')]:
        d = -sign
        path([(start+25*d,v+13*sign),(start+66*d,v+51*sign,end-66*d,v+51*sign,end-25*d,v+13*sign)],teal,2)
        arrow(end-35*d,v+21*sign,end-24*d,v+12*sign,teal,2)
        t(x+A/2,v+55*sign+4,label,11.3,'Bold',rust if sign<0 else pine,'mid')
    for j,u in enumerate((a,b)):
        dot(u,v,28,ink)
        t(u,v+7,j,21,'Code',white,'mid')
        t(u,v+49,['Left down','Right down'][j],10.3,'Text',gray,'mid')


def chain(x,y):
    rect(x+77,y,A-154,90,sand,4)
    t(x+A/2,y+21,'One return path',11,'Bold',pine,'mid')
    for i,(u,label) in enumerate([(32,'in'),(135,'Wheel'),(250,'Tracks'),(364,'Ramp'),(476,'out')]):
        t(x+u,y+57,label,12,'Bold',ink,'mid')
        if i: arrow(x+u-74,y+53,x+u-37,y+53,teal)
    dot(x+66,y+53,5.2,orange)


def pair(x,y):
    sep=x+272
    for u,label in [(x,'VTech construction'),(sep+16,'UMC schematic')]:
        t(u,y+11,label,11.9,'Bold',pine)
    rule(sep,y+2,sep,y+231)
    img=ImageReader(str(HERE/'art/loop-hero.png'))
    L.c.drawImage(img,x-3,H-y-238,268,222,preserveAspectRatio=True,anchor='c')
    from component_records import catalogue,diagram
    image,(iw,ih)=diagram(catalogue()['direct-loop'])
    gw=A-288;gh=211;sw=min(gw,gh*iw/ih);sh=sw*ih/iw
    L.c.drawImage(image,sep+12+(gw-sw)/2,H-y-22-(gh+sh)/2,sw,sh,mask='auto')
    link(x,y,268,237,RUN+'direct-loop&layer=physics')
    link(sep+6,y,A-278,237,RUN+'direct-loop&layer=umc')
    t(x,y+249,'Model with a custom wheel and join.',10.2,'Text',gray)
    t(sep+16,y+249,'Red: powered rise.',10.2,'Text',gray)


def beside(name,s,height=164,frac=.48):
    """A plate and the paragraph that needs it travel together."""
    w=A*frac
    h,draw=para(s,A-w-22,12.1,17.8)
    high=max(h+5,height)
    def paint(x,y):
        rect(x,y,w,high,sand)
        photo(name,x+5,y+5,w-10,high-10)
        draw(x+w+22,y+(high-h)/2)
    return high,paint
