#!/usr/bin/env python3
"""Adversarial tests for the single-marble cut theorem.  Python 3.10+, stdlib.

python3 check_cuts.py
Exhausts two-lane periodic tails with left absorption and optional repeated
stops. Tests two-sided tracks with only a central stop. Independently replays
finite strips by direct simulation, with no pruning by the cut rule.
"""
from itertools import product
from collections import Counter
from random import Random

# Cell type i alternates between rows 2i,2i+1. Each row equals (dx, type)
# or None (a terminal). Both types and phase bits are numbered from zero.
# x=0 is exceptional. The two homogeneous tails start at -1 and +1.
# Here left/right denotes the signed side, and a "mask" is a bit set
# of types proposed to have no static path to a terminal.
def mates(A,B):
    """Allowed consecutive masks on a cell of kind A and its right neighbour B."""
    q=len(A)//2
    def outward(W,m,sign):
        needed=0
        for i in range(q):
            if not m>>i&1:continue
            for e in W[2*i:2*i+2]:
                if e is None:return None
                dx,j=e
                if dx==0 and not m>>j&1:return None
                if dx==sign:needed|=1<<j
        return needed
    left=[outward(A,m,1) for m in range(1<<q)]
    right=[outward(B,m,-1) for m in range(1<<q)]
    return { (a,b) for a,x in enumerate(left) if x is not None
             for b,y in enumerate(right) if y is not None and not x&~b and not y&~a }

def static_dead(kinds):
    """Compute all static dead types, extending finite masks to both infinities."""
    links={}
    viable={}
    for s in (-1,1):
        def pairs(a,b):
            if s==1:return mates(kinds[a],kinds[b])
            return {(i,j) for j,i in mates(kinds[b],kinds[a])}
        p=links[s]=pairs(s,s)
        live={i for i,j in p}
        while True:
            new={i for i,j in p if j in live}
            if live==new:break
            live=new
        viable[s]={(i,j) for i,j in pairs(0,s) if j in live}
        links[s]={(i,j) for i,j in p if j in live}
    core={i for i,j in viable[-1]}&{i for i,j in viable[1]}
    levels={s:[core,{j for i,j in viable[s] if i in core}] for s in (-1,1)}
    def dead(x,i):
        s=1 if x>=0 else -1
        seq=levels[s]
        while len(seq)<=abs(x):
            seq.append({b for a,b in links[s] if a in seq[-1]})
        return any(m>>i&1 for m in seq[abs(x)])
    return dead

def route(kinds, start, phases, dead, limit=20000):
    q=len(kinds[0])//2
    p=dict(phases)
    x,i=start
    entries=Counter()
    radius=0
    seen_scalar_failure=False
    for time in range(limit):
        s=(x>0)-(x<0)
        if dead(x,i):return 'dead',time,radius,seen_scalar_failure
        if s:
            for j in range(1,abs(x)+1):
                c=[entries[s*j,k] for k in range(q)]
                if j>1 and sum(c)>=sum(first):seen_scalar_failure=True
                if j==1:first=c
                # At the very first moment a comparable pair arises, the
                # further cut can only be the one just entered. Comparing
                # every active pair is implemented explicitly for testing.
                if j==1:active=[]
                if any(all(a<=b for a,b in zip(left,c)) for left in active):
                    return 'cut',time,radius,seen_scalar_failure
                active.append(c)
        e=kinds[s][2*i+((p.get(x,0)>>i)&1)]
        p[x]=p.get(x,0)^1<<i
        if e is None:return 'halt',time+1,radius,seen_scalar_failure
        dx,i=e
        if abs(x+dx)>abs(x):entries[x+dx,i]+=1
        x+=dx
        radius=max(radius,abs(x))
    raise AssertionError(('decision bound in test harness exceeded',kinds,start,phases))

def finite(kinds,start,phases,bound,limit=500000):
    """Direct replay by tracking the entire finite rotor vector and head."""
    q=len(kinds[0])//2
    bits=sum(v<<((x+bound)*q) for x,v in phases.items())
    x,i=start
    seen=set()
    for time in range(limit):
        if abs(x)>bound:return 'boundary',time
        key=(x,i,bits)
        if key in seen:return 'cycle',time
        seen.add(key)
        k=(x+bound)*q+i
        a=kinds[1 if x>0 else -1 if x<0 else 0][2*i+(bits>>k&1)]
        bits^=1<<k
        if a is None:return 'halt',time+1
        dx,i=a
        x+=dx
    raise AssertionError(('finite test bound exceeded',kinds,start,phases))

def check(label,cases):
    count=Counter()
    time=radius=0
    for kinds,inputs in cases:
        dead=static_dead(kinds)
        for head,phases in inputs:
            ans,t,r,scalar=route(kinds,head,phases,dead)
            direct,n=finite(kinds,head,phases,max(8,r+4))
            assert (ans=='halt')==(direct=='halt'),(kinds,head,phases,ans,direct)
            if ans=='halt':
                assert t==n
                if scalar:count['bad_scalar']+=1
            count[ans]+=1
            count['cases']+=1
            time=max(time,t)
            radius=max(radius,r)
    print(label,dict(sorted(count.items())), 'max_steps',time,'max_radius',radius)

def stubs(q):
    return tuple(product((-1,0,1),range(q)))

def right():
    q=2
    for w in product((None,)+stubs(q),repeat=2*q):
        # The cell x=0 is the first blank. Every arrival at x=-1
        # halts. Cut pairs start at 1 and 2.
        yield {-1:(None,)*(2*q),0:w,1:w},[((0,i),{}) for i in range(q)]

def center():
    q=2
    # Unique central halt. Alternate core orientations and entry types.
    core=((1,0),(-1,1),(-1,0),None)
    for w in product(stubs(q),repeat=2*q):
        yield {-1:w,0:core,1:w},[((0,i),{0:phase}) for phase in range(4) for i in range(q)]

def random_cases():
    rnd=Random(11235813)
    q=3
    edges=stubs(q)
    for _ in range(800):
        row=lambda:tuple(rnd.choices(edges,k=q*2))
        board={i:row() for i in (-1,0,1)}
        board[0]=board[0][:-1]+(None,)
        yield board,[((0,i),{0:rnd.randrange(8)}) for i in range(q)]

def scalar_counterexample():
    # Types are A,B,X. All cuts between consecutive tail cells have the
    # same two inbound types A,B. X is just a straight launch track.
    w=((1,1),(1,1),(-1,0),(-1,1),(1,0),(1,0))
    board={0:w,1:w,-1:(None,)*6}
    result=route(board,(0,2),{},static_dead(board))
    assert result==('halt',10,2,True),result
    assert finite(board,(0,2),{},12)==('halt',10)
    print('Scalar counterexample, A0 notation for type A in cell 0')
    print('X0 A1 B2 A1 B2 B1 A0 B1 B0 A-1 halt')
    print('After second arrival at B2, cuts 1 and 2 have counts (1,0) and (0,2).')

if __name__=='__main__':
    if not __debug__:raise RuntimeError('Enable Python assertions.')
    scalar_counterexample()
    check('Exhaustive one-sided, two types',right())
    check('Exhaustive repeated two-type tail with fixed central wiring',center())
    check('Random distinct three-type tails with one central halt',random_cases())
    print('PASS. Finite replay checks bounded prefixes only. The proof covers unbounded walks.')
