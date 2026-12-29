"""The direct circuits. All page numbers are physical PDF page numbers."""
from layout import *
from layout import text as t

BOARDS=SOURCE+'audit/Boards.lean'
ROOM=GIT+'research/vtech/papers/umc-course/engine/room-topology.mjs'
LABS=SOURCE+'discharge/README.md'
def poses(x,y):
    rect(x,y,A,115,sand)
    for j in range(2):
        u=x+126+j*254
        d=17*(1-2*j)
        rule(u-56,y+56+d,u+56,y+56-d,ink,7)
        dot(u,y+56,6,teal)
        dot(u+(1-2*j)*33,y+24,9)
        t(u,y+99,['0    left end down','1    right end down'][j],11,'Bold',pine,'mid')
    arrow(x+231,y+56,x+275,y+56,rust)
    t(x+253,y+40,'one visit',10,'Bold',rust,'mid')

def borrow(bit,flip):
    rows=[]
    for n in range(4):
        a=n^1
        second=(a&1)==flip
        end=a^2 if second else a
        path=f'{n:02b}   →   {a:02b}'+(f'   →   {end:02b}' if second else '')
        rows.append((f'{n:02b}',path,'A then B' if second else 'A only',bit if second and (end>>1)==flip else 'Normal'))
    return table(['Start BA','After each flip','Visit','Exit'],rows,[.75,1.8,1,1],rh=28,highlight=[0 if flip else 3],mono=[0,1])

ROLES=SOURCE+'mechanisms/contracts.mjs'
SORTER=GIT+'research/vtech/lab/m56/'
EVIDENCE=SOURCE+'connected/README.md'


def visits(trips,h=75):
    """One row per traveller. Each column is the next stop on its own path."""
    def paint(x,y):
        for i,(who,stops) in enumerate(trips):
            v=y+h*i
            colour=blue if who=='B' else rust
            rect(x,v,A,h-3,ice if who=='B' else peach)
            dot(x+26,v+h/2-2,13,colour)
            t(x+26,v+h/2+2,who,12,'Code',white,'mid')
            stride=(A-52)/len(stops)
            for j,s in enumerate(stops):
                u=x+46+stride*(j+.5)
                t(u,v+h/2+2,s,12,'Bold',ink,'mid',stride-24)
                if j:
                    a=u-stride/2
                    arrow(a-8,v+h/2-2,a+8,v+h/2-2,colour,1.4)
    return h*len(trips),paint


def board_map():
    """Draw the labelled DECJZ routes only if they match the live builder."""
    import subprocess
    edges=json.loads(subprocess.check_output([
        'node','--input-type=module','-e',
        """import {boardComponent} from './connected/contract.mjs';
        console.log(JSON.stringify(boardComponent(0).wires.map(w=>[w.from,w.to])))"""
    ],cwd=LAB))
    if sorted(edges)!=sorted([
        ['direct-decjz.in','R0.S'],['R0.0','join0.left'],['R1.0','join0.right'],
        ['join0.out','direct-decjz.decremented'],['R0.1','R1.S'],['R1.1','R0.L'],
        ['R0.Lexit','R1.L'],['R1.Lexit','direct-decjz.zero']
    ]):
        raise ValueError('DECJZ diagram out of date')

    def paint(x,y):
        # Two entrances to each room, with the fixed return below the borrow.
        rect(x,y,A,172,sand)
        y+=18
        for u,label in [(111,'A'),(317,'B')]:
            for v,entry,bg in [(38,'S',mist),(112,'L',peach)]:
                rect(x+u-30,y+v-16,60,32,bg,5)
                t(x+u,y+v+5,label+'.'+entry,14,'Code',ink,'mid')
            rule(x+u,y+22,x+u,y+9,teal,1.4)
        arrow(x+111,y+9,x+162,y+9)
        arrow(x+317,y+9,x+266,y+9)
        rule(x+162,y+9,x+266,y+9,teal,1.4)
        dot(x+214,y+9,3.5,teal)
        rule(x+214,y+9,x+214,y-6,teal,1.4)
        arrow(x+214,y-6,x+377,y-6)
        t(x+386,y-2,'Decremented',11,'Bold',pine)
        for u in [111,317]:
            t(x+u-9,y+20,'0',10,'Code',pine,'right')
        t(x+14,y+42,'Start',11,'Bold',pine)
        arrow(x+50,y+38,x+80,y+38)
        arrow(x+142,y+38,x+286,y+38)
        t(x+214,y+33,'1   borrow',10.5,'Bold',pine,'mid')
        rule(x+317,y+55,x+317,y+75,rust)
        rule(x+317,y+75,x+111,y+75,rust)
        arrow(x+111,y+75,x+111,y+95,rust)
        t(x+214,y+69,'1   underflow',10.5,'Bold',rust,'mid')
        arrow(x+142,y+112,x+286,y+112,rust)
        t(x+214,y+107,'2   fixed',10.5,'Bold',rust,'mid')
        arrow(x+348,y+112,x+424,y+112,rust)
        t(x+386,y+107,'2   fixed',10.5,'Bold',rust,'mid')
        t(x+433,y+116,'Zero',11,'Bold',rust)
        t(x+111,y+144,'Low bit',10,'Bold',gray,'mid')
        t(x+317,y+144,'High bit',10,'Bold',gray,'mid')
    return 172,paint
