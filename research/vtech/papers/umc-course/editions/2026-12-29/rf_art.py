"""The wire endpoints come from the composed boards. Only the drawing is laid out here."""
from flow import *
from component_records import COMPOSITE, OPEN


def cups(heads, examples, final):
    """Count arrivals by port, forgetting their order. One dot per completed request."""
    def paint(x,y):
        rect(x,y,A,128,sand)
        for u,label in [(13,'Requests'),(159,'Exits in order'),(301,'Final'),(363,heads[0]),(417,heads[1]),(471,heads[2])]:
            text(x+u,y+20,label,9.8,'Bold',pine,'mid' if u>=301 else 'left')
        rule(x+147,y+7,x+147,y+120,line,.8)
        for i,(calls,outs) in enumerate(examples):
            t=y+51+i*45
            rule(x+9,t-22,x+A-9,t-22,line,.7)
            text(x+13,t+4,'   '.join(calls),10.7,'Code',ink)
            outs=['2' if o=='Lexit' else o for o in outs]
            text(x+159,t+4,'   '.join(outs),10.7,'Code',ink)
            text(x+301,t+4,final,11,'Code',ink,'mid')
            for j,name in enumerate(heads):
                u=x+363+j*54
                for a,b,c,d in [(-17,-8,-14,11),(-14,11,14,11),(14,11,17,-8)]:
                    rule(u+a,t+b,u+c,t+d,gray,1.25)
                n=outs.count(name)
                for p in range(n):
                    dot(u+(p-(n-1)/2)*11,t+4,5,orange if j!=2 else teal)
    return 128,paint


def encoding():
    def paint(x,y):
        rect(x,y,A,119,sand)
        for k,(label,pairs) in enumerate([('Equal      d = 0',['00','11']),('Different      d = 1',['01','10'])]):
            u=x+(k+.5)*A/2
            text(u,y+20,label,11,'Bold',pine,'mid')
            if k:rule(x+A/2,y+9,x+A/2,y+110)
            for i,xy in enumerate(pairs):
                v=u+(i-.5)*118
                for j,pose in enumerate(xy):
                    a=v+(j-.5)*48
                    text(a,y+42,'XY'[j],9.5,'Code',gray,'mid')
                    tilt=7 if pose=='1' else -7
                    rule(a-17,y+65-tilt,a+17,y+65+tilt,teal,5)
                    dot(a,y+65,4.3,ink)
                    dot(a,y+65,1.7,white)
                    text(a,y+96,pose,12,'Code',ink,'mid')
                rule(v-39,y+104,v+39,y+104,teal if k==0 else rust,1.4)
    return 119,paint


def parts(guard=False):
    # Reuse the actual views of the child assemblies, without inventing lifts
    # or suggesting that the two new parent components have a placement.
    h=129 if guard else 151
    def paint(x,y):
        rect(x,y,A,h,sand)
        text(x+10,y+17,'3D · UNPLACED PARTS',10.2,'Bold',pine)
        text(x+A-10,y+17,'DECJZ' if guard else 'RF-bit',10.2,'Bold',pine,'right')
        if guard:
            for i,d in enumerate('AB'):
                u=x+6+211*i
                for j,sub in enumerate(['X','Y','J']):
                    w=76 if j<2 else 51
                    photo('direct-shared' if j<2 else 'merge',u+j*76,y+26,w-3,74)
                    text(u+j*76+w/2,y+112,d+'.'+sub,9.7,'Code',ink,'mid')
                rule(u+207,y+25,u+207,y+117)
            photo('merge',x+431,y+26,68,74)
            text(x+465,y+112,'M',9.7,'Code',ink,'mid')
        else:
            for i,(a,w,name) in enumerate([(7,175,'X · Shared Bit'),(189,175,'Y · Shared Bit'),(371,129,'J · Merge')]):
                photo('merge' if i==2 else 'direct-shared',x+a,y+24,w,99)
                text(x+a+w/2,y+138,name,10.1,'Bold',ink,'mid')
    return h,paint


def wiring(record,guard=False,reverse=False):
    h=364 if reverse else 245 if guard else 217
    root='Shared' if reverse else 'Guard' if guard else 'RF'
    def paint(x,y):
        rect(x,y,A,h,sand)
        text(x+10,y+18,'WIRING · COMPONENTS',10.2,'Bold',pine)
        text(x+A-10,y+18,'Dashed tracks have no assigned height.',9.5,'Text',gray,'right')
        sockets={}
        via={}
        def box(a,b,w,t,title):
            rect(x+a,y+b,w,t,COMPOSITE,6)
            rect(x+a+1.45,y+b+1.45,w-2.9,t-2.9,white,5)
            text(x+a+w/2,y+b+17,title,10.3,'Bold',COMPOSITE,'mid',w-7)
            rule(x+a+5,y+b+24,x+a+w-5,y+b+24,line,.6)
        def pin(name,a,b,side=1):
            sockets[name]=(a,b)
            text(x+a+7*side,y+b+3.3,name.split('.')[-1],10,'Code',ink,
                 'left' if side==1 else 'right')
        def port(name,a,b,side=1):
            sockets[root+'.'+name]=(a,b)
            text(x+a+side*7,y+b+4,name,11,'Code',pine if name in ('READ','FLIP','L','S','in') else rust,
                 'left' if side==1 else 'right')
        if reverse:
            port('L',35,99,-1)
            port('S',478,164)
            port('Lexit',437,99)
            port('0',124,246,-1)
            port('1',124,289,-1)
            box(56,48,71,96,'J · Merge')
            pin('J.left',56,99)
            pin('J.out',127,99,-1)
            sockets['J.right']=(85,144)
            text(x+85,y+135,'right',10,'Code',ink,'mid')
            box(161,48,90,263,'T · RF-bit')
            pin('T.FLIP',161,99)
            pin('T.Done',251,99,-1)
            pin('T.READ',251,267,-1)
            pin('T.R0',161,246)
            pin('T.R1',161,289)
            rule(x+169,y+181,x+243,y+181,line,.8)
            text(x+206,y+172,'Data',10,'Bold',pine,'mid')
            box(284,48,83,162,'P · RF-bit')
            pin('P.READ',284,99)
            pin('P.R0',367,99,-1)
            pin('P.R1',367,143,-1)
            pin('P.FLIP',367,184,-1)
            sockets['P.Done']=(307,210)
            text(x+307,y+199,'Done',10,'Code',ink,'mid')
            box(393,107,66,93,'K · Merge')
            pin('K.right',393,143)
            pin('K.left',459,164,-1)
            pin('K.out',393,184)
            box(284,226,83,123,'Q · RF-bit')
            pin('Q.FLIP',367,267,-1)
            via['P.Done']=[(307,218),(396,218),(396,267)]
            pin('Q.Done',367,303,-1)
            pin('Q.READ',367,331,-1)
            via['Q.Done']=[(396,303),(396,331)]
            pin('Q.R0',284,267)
            pin('Q.R1',284,331)
            via['Q.R1']=[(85,331)]
        elif guard:
            port('in',40,90,-1)
            port('Zero',457,90)
            port('Decremented',401,216)
            box(75,38,108,195,'A · RF-bit')
            pin('A.READ',75,90)
            for s,t in [('R0',90),('R1',128),('FLIP',184),('Done',216)]:
                pin('A.'+s,183,t,-1)
            box(321,38,99,159,'B · RF-bit')
            pin('B.READ',321,90)
            pin('B.R0',420,90,-1)
            pin('B.R1',420,128,-1)
            pin('B.FLIP',420,164,-1)
            via['B.R1']=[(451,128),(451,164)]
            pin('B.Done',321,146)
            box(216,95,74,74,'M · Merge')
            pin('M.left',216,128)
            pin('M.right',290,146,-1)
            # Route the two inputs to distinct mouths of the same passive join.
            sockets['M.out']=(249,169)
            text(x+249,y+163,'out',9.6,'Code',ink,'mid')
            via['M.out']=[(249,184)]
        else:
            port('READ',55,140,-1)
            port('FLIP',55,184,-1)
            port('Done',449,184)
            port('R0',449,112)
            port('R1',449,144)
            box(91,78,65,79,'J · Merge')
            pin('J.right',91,112)
            pin('J.left',91,140)
            pin('J.out',156,126,-1)
            box(186,59,91,142,'X · Shared Bit')
            pin('X.S',186,126)
            pin('X.L',186,184)
            pin('X.0',277,112,-1)
            pin('X.1',277,144,-1)
            pin('X.Lexit',277,184,-1)
            box(316,59,94,105,'Y · Shared Bit')
            pin('Y.S',316,112)
            pin('Y.L',316,144)
            pin('Y.0',410,112,-1)
            pin('Y.1',410,144,-1)
            # The fixed return comes out of the top of Y.
            sockets['Y.Lexit']=(363,59)
            text(x+352,y+51,'Lexit',9.5,'Code',ink,'right')
            via['Y.Lexit']=[(363,34),(69,34),(69,112)]
        used=set()
        for src,dest in record['wires']:
            points=[sockets[src],*via.get(src,[]),sockets[dest]]
            used.update([src,dest])
            L.c.saveState()
            L.c.setDash(4,3)
            for (a,b),(u,v) in zip(points,points[1:]):
                assert a==u or b==v
                rule(x+a,y+b,x+u,y+v,OPEN,1.45)
            L.c.restoreState()
            a,b=points[-2];u,v=points[-1]
            d=math.hypot(u-a,v-b)
            arrow(x+u+6*(a-u)/d,y+v+6*(b-v)/d,x+u,y+v,OPEN,1.35)
            dot(x+points[0][0],y+points[0][1],2.1,teal)
        assert set(sockets)==used
    return h,paint



def reverse_parts():
    def paint(x,y):
        rect(x,y,A,125,sand)
        text(x+10,y+17,'3D · UNPLACED PARTS',10.2,'Bold',pine)
        text(x+A-10,y+17,'Three RF-bits and two Merges',10.2,'Bold',pine,'right')
        for i,label in enumerate('TPQ'):
            u=x+6+i*128
            photo('direct-shared',u,y+26,60,50)
            photo('direct-shared',u+60,y+26,60,50)
            photo('merge',u+39,y+71,42,22)
            text(u+60,y+111,label+' · RF-bit',9.8,'Bold',pine,'mid')
            rule(u+124,y+25,u+124,y+115)
        for i,label in enumerate('JK'):
            u=x+397+i*54
            photo('merge',u,y+34,48,52)
            text(u+24,y+111,label,10,'Code',ink,'mid')
    return 125,paint
