"""Single-controller direct compiler. Python 3.10+, no dependencies.
Each step in Circuit.run is one shared-switch call, with no macro shortcuts.
"""
from random import Random
from itertools import product
from math import ceil, log2
from collections import Counter

class Edge:
    def __init__(self, dest=None):
        self.dest = dest
    def to(self,dest):
        assert self.dest is None
        self.dest = dest
    def get(self):
        x=self.dest
        while isinstance(x,Edge): x=x.dest
        assert x is not None
        return x
class Circuit:
    def __init__(self): self.edges=[]; self.initial=[]
    def switches(self,bits):
        top=len(self.initial)
        self.initial.extend(bits)
        self.edges.extend([Edge() for _ in range(3*len(bits))])
        return top
    def run(self,port,bits,budget):
        # Pure fixed wiring, one call per iteration. No host-level dispatch.
        calls=0
        while isinstance(port,int):
            i,k=divmod(port,2)
            port=self.spliced[3*i+(2 if k else bits[i])]
            bits[i]^=1
            calls+=1
            assert calls<=budget
        return port,calls
    def inspect(self,port,bits,budget):
        calls=0
        while isinstance(port,int):
            i,k=divmod(port,2)
            port=self.wires[3*i+(2 if k else bits[i])]
            bits[i]^=1
            calls+=1
            assert calls<=budget
        return port,calls
    def duplicate(self,entrance,exit):
        # Appendix A, two distinct returns from a single path.
        p=self.switches([1,1]); m=p+1
        exit.to(2*m+1)
        self.edges[3*m+2].to(2*p)
        self.edges[3*p+1].to(2*p+1)
        self.edges[3*p+2].to(2*m)
        self.edges[3*m+1].to(entrance)
        return [(entrance,self.edges[3*m]),(2*p+1,self.edges[3*p])]
    def two_lane(self):
        # Paper's literal ten-room flag. Additional two-room detour on set.
        r=self.switches([0,0]+[1]*8)
        miss=[Edge(),Edge()]; hit=[Edge(),Edge()]; e=Edge()
        for i,row in enumerate([
                (9,13,7),(17,5,15),(hit[1],5,6),(11,1,4),
                (miss[0],9,10),(3,1,8),(hit[0],13,14),
                (19,3,12),(miss[1],17,18),(e,3,16)]):
            for j,v in enumerate(row):
                self.edges[3*(r+i)+j].to(2*r+v if isinstance(v,int) else v)
        mark=self.duplicate(2*r+1,e)
        return ([2*r,2*r+2],miss,hit,mark,r)
    def tape(self,radius):
        order=[0]+[x for i in range(1,radius+1) for x in (i,-i)]
        self.head={}; self.dat={}; ret=[Edge(),Edge()]
        for x in order:
            self.head[x]=self.two_lane()
            self.dat[x]=self.switches([0])
        for j,x in enumerate(order):
            a,miss,hit,mark,r=self.head[x]; d=self.dat[x]
            for b in [0,1]:
                miss[b].to(self.head[order[j+1]][0][b] if j+1<len(order) else 'capacity')
                mark[b][1].to(ret[b])
                self.edges[3*d+b].to(self.head[x+1][3][b][0] if x<radius else 'capacity')
            self.edges[3*d+2].to('error')
            hit[0].to(2*d)
            hit[1].to(self.head[x-1][3][0][0] if x>-radius else 'capacity')
        return self.head[0][0],ret
    def tree(self,commands,roots,cost=0):
        # A leaf returns its two upward entrances and two unbound downward exits.
        if len(commands)==1:
            i=commands[0]
            u=[Edge(),Edge()]; leaf=[Edge(),Edge()]
            leaf[0].to(roots[i][0]); leaf[1].to(roots[i][1])
            self.cost[i]=cost
            self.launch[i]=u[self.ops[i]]
            return u,leaf
        k=len(commands)//2
        l,lv=self.tree(commands[:k],roots,cost+10)
        r,rv=self.tree(commands[k:],roots,cost+28)
        query,m,h,mark,_=self.two_lane()
        u=[Edge(),Edge()]
        for b in [0,1]:
            l[b].to(u[b]); r[b].to(mark[b][0]); mark[b][1].to(u[b])
            m[b].to(lv[b]); h[b].to(rv[b])
        return u,query
    def compile(self,table,radius):
        n=len(table); self.n=n; self.radius=radius
        # Commands 0 and 1 are R and L. The first n commands observe the symbol.
        self.ops=[0]*n; self.boundary=[('q',i) for i in range(n)]
        self.roots=[[None,None] for _ in range(n)]
        for q,row in enumerate(table):
            for b,act in enumerate(row):
                if act is None:
                    seq=[1,0,1]; dest=('halt',q)
                else:
                    w,d,nextq=act
                    seq=([1,0] if w==b else [])+([1,1] if d<0 else [])
                    dest=self.boundary[nextq]
                for a in reversed(seq):
                    self.ops.append(a); self.roots.append([dest,dest]); dest=('inner',len(self.ops)-1)
                self.roots[q][b]=dest
        N=len(self.ops)
        self.cost=[None]*N
        self.launch=[None]*N
        u,v=self.tree(list(range(N)),self.roots)
        assert N<=9*n and len(self.initial)==12*(N-1)
        self.ctl=len(self.initial)
        ta,tb=self.tape(radius)
        assert len(self.initial)==self.ctl+13*(2*radius+1)
        for b in [0,1]:
            u[b].to(ta[b]); tb[b].to(v[b])
        self.wires=[e.get() if e.dest is not None else 'unused' for e in self.edges]
        self.launch=[e.get() for e in self.launch]
        self.budget=28*ceil(log2(N))+10*2*radius+29
        assert all(isinstance(x,int) and 0<=x<2*len(self.initial) for x in self.launch)
        self.spliced=[self.launch[d[1]] if isinstance(d,tuple) and d[0] in ('inner','q') else d
                      for d in self.wires]
        assert all((0<=d<2*len(self.initial)) if isinstance(d,int)
                   else (d in ('error','capacity') or isinstance(d,tuple) and d[0]=='halt')
                   for d in self.spliced)
    def encode(self,head,tape):
        b=self.initial[:]
        t=self.head[head][4]
        b[t]=b[t+1]=1
        for x in tape: b[self.dat[x]]=1
        return b
    def step(self,q,h,bits):
        dest=self.boundary[q]; total=0; num=0
        while True:
            i=dest[1]
            dest,cost=self.inspect(self.launch[i],bits,self.budget)
            rank=2*abs(h)-int(h>0)
            assert cost==self.cost[i]+10*rank+29-self.ops[i]
            h += 1-2*self.ops[i]
            total+=cost; num+=1
            assert num<=5
            if dest[0]!='inner': return dest,total,num

def check(circuit,table,q,h,tape,bits,counts):
    source=q; act=table[q][int(h in tape)]
    if act is None: expect=('halt',q)
    else:
        w,d,q=act
        if w: tape.add(h)
        else: tape.discard(h)
        h+=d; expect=('q',q)
    before=bits[:]
    old_h=h if act is None else h-d
    out,cost,n=circuit.step(source,old_h,bits)
    assert n==(4 if act is None else 1+2*(w==int(before[circuit.dat[old_h]]))+2*(d<0))
    # Replay this same prefix on the spliced wires. Only the stop point is supplied.
    pc=circuit.launch[source]
    for _ in range(cost):
        i,k=divmod(pc,2)
        pc=circuit.spliced[3*i+(2 if k else before[i])]
        before[i]^=1
    assert pc==(expect if act is None else circuit.launch[q]) and before==bits
    assert out==expect and bits==circuit.encode(h,tape),(out,expect,h,tape,[(i,a,b) for i,(a,b) in enumerate(zip(bits,circuit.encode(h,tape))) if a!=b])
    counts[n]+=1
    return q,h,act is None

def complete(table,h,tape,q,radius):
    # Reference run. Computes the expected answer independently of the circuit.
    c=Circuit(); c.compile(table,radius); port=c.launch[q]; bits=c.encode(h,tape)
    moves=0
    while True:
        a=table[q][int(h in tape)]
        if a is None: break
        w,d,q=a
        if w: tape.add(h)
        else: tape.discard(h)
        h+=d; moves+=1
        assert moves<100
    # Single launch. No source-machine callback, no stops at boundaries.
    out,total=c.run(port,bits,100*5*c.budget)
    assert out==('halt',q) and bits==c.encode(h,tape)
    return moves,total

def main():
    # Complete local row coverage, active heads on both sides and at the fold.
    R=3; count=Counter()
    for q,b in product(range(2),repeat=2):
        for act in [None]+list(product(range(2),(-1,1),range(2))):
            table=[[None,None] for _ in range(2)]; table[q][b]=act
            c=Circuit(); c.compile(table,R)
            for h in range(-R+1,R):
                for vals in product(range(2),repeat=2*R):
                    tape={i for i,v in zip([j for j in range(-R,R+1) if j!=h],vals) if v}
                    if b: tape.add(h)
                    bits=c.encode(h,tape)
                    check(c,table,q,h,tape,bits,count)
    print('Two-state cases:',sum(count.values()),'commands by count:',sorted(count.items()))
    r=Random(42); count=Counter(); tests=0
    for n in [1,2,3,5,11,17]:
        for trial in range(16):
            table=[[(r.randrange(2),r.choice((-1,1)),r.randrange(n)) for _ in range(2)] for q in range(n)]
            c=Circuit(); c.compile(table,27)
            q=r.randrange(n); h=0; tape={i for i in range(-5,6) if r.randrange(2)}
            bits=c.encode(h,tape)
            for _ in range(26):
                q,h,halt=check(c,table,q,h,tape,bits,count)
                assert not halt
            tests+=1
    print('Multi-step:',tests,'tables,',sum(count.values()),'steps. All exits and all switch bits agree.')
    # Two writers from the manuscript. Then 60 acyclic tables.
    for w in [0,1]:
        table=[[(1,1,1),(1,1,1)],[(w,-1,1),None]]
        moves,total=complete(table,0,set(),0,2)
        print('Writer',w,'from one launch:',moves,'moves,',total,'switch calls.')
    totals=[]
    for n in [1,2,3,5,11,17]:
        for trial in range(10):
            table=[[(r.randrange(2),r.choice((-1,1)),q+1) for _ in range(2)]
                   for q in range(n-1)]+[[None,None]]
            totals.append(complete(table,0,{i for i in range(-n,n+1) if r.randrange(2)},0,n+1))
    print('Single-launch checks:',len(totals),'acyclic machines,',
          sum(i for i,j in totals),'moves,',sum(j for i,j in totals),'switch calls.')
    # On the rightmost square even a source halt needs a transient right move.
    for radius in [0,1]:
        c=Circuit(); c.compile([[None,None]],radius)
        out,_=c.run(c.launch[0],c.encode(0,set()),100*c.budget)
        assert out==('capacity' if not radius else ('halt',0))
    print('Right-edge counterexample: one square reports capacity on a source halt. Padding restores the halt.')
if __name__=='__main__':
    if not __debug__: raise SystemExit('Run with assertions enabled.')
    main()
