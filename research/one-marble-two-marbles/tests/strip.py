"""Try to break cut comparisons and the linear range estimate on fixed strips.
Raw simulation with a single left terminal and no cutoff inside the asserted
halting range. Finite tests cannot prove an asymptotic bound."""
from itertools import product
from collections import Counter
from random import Random
def direct(row,init,n):
    bits=dict(init); x=1; u=0; length=0; far=1
    h=Counter()
    while x>0 and x<=16*n+100 and length<200000:
        h[x,u]+=1
        p=bits.get(x,0)
        d,j=row[2*u+((p>>u)&1)]; bits[x]=p^(1<<u)
        x+=d; u=j; length+=1; far=max(x,far)
    if x: return
    return length,far,max(h.values())
def check():
    rnd=Random(1219)
    # Includes lifts with shift gcd 2, reducible type graphs, zero drift
    # and one-sided drift. U,D use zero for forward departures here.
    graphs=[
        ((1,1),(-1,1),(1,0),(-1,0)),
        ((1,0),(-1,0),(1,1),(-1,1)),
        ((1,0),(0,1),(1,1),(-1,1)),
        ((1,1),(0,1),(1,0),(-1,0)),
        ((-1,0),(-1,1),(1,0),(0,1)),
        ((1,1),(-1,0),(1,1),(-1,0))]
    arcs=[(d,i) for d in (-1,0,1) for i in range(2)]
    graphs+= [tuple(rnd.choices(arcs,k=4)) for _ in range(40)]
    yes=total=0; maxovershoot=0; maxstep=0
    for row in graphs:
        for n in (1,2,3,4,8,12,24,48):
            seqs=product(range(4),repeat=n) if n<=3 else (rnd.choices(range(4),k=n) for _ in range(24))
            for seq in seqs:
                total+=1
                seen=set(); x=1; i=0; p=sum(b<<(2*j) for j,b in enumerate(seq));t=0
                entries=Counter(); cut=False;radius=1
                while x>0 and x<=16*n+100 and t<200000:
                    key=(x,i,p)
                    if key in seen:break
                    seen.add(key)
                    k=2*(x-1)+i
                    d,i=row[2*i+((p>>k)&1)]
                    p^=1<<k;x+=d;t+=1;radius=max(x,radius)
                    if d==1 and x>n:
                        entries[x,i]+=1
                        for a in range(n+1,x):
                            if all(entries[a,v]<=entries[x,v] for v in (0,1)):
                                cut=True;break
                        if cut:break
                if x>0 and not cut and (x>16*n+100 or t>=200000):
                    raise RuntimeError('cycle / cut / halt not found within test budget')
                y=direct(row,dict(enumerate(seq,1)),n) if x==0 else None
                if x==0:
                    assert y and t==y[0] and radius==y[1]
                    maxovershoot=max(maxovershoot,radius-n)
                    maxstep=max(maxstep,t);yes+=1
                elif cut:
                    # Ignore the cut and continue the exact run well past it.
                    for _ in range(512):
                        k=2*(x-1)+i;d,i=row[2*i+((p>>k)&1)]
                        p^=1<<k;x+=d
                        assert x>0
    print('Single left terminal:',total,'phase words on',len(graphs),'fixed strips,',yes,'halts.')
    print('Maximum overshoot and time among halts:',maxovershoot,maxstep)
    print('No halt during 512 additional steps after any cut certificate.')
if __name__=='__main__':check()
