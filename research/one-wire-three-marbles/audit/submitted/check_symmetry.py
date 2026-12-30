"""Finite tests for the critical comparison and the prefix identity.

A_i sends two to B_i. Every fourth B_i contact emits one A to each
neighbour. Some B sites have altered initial phases. The mean matrix
has Perron right vector (2,4). There are no reflecting boundaries.
"""
from collections import defaultdict, deque
from fractions import Fraction as Q
from itertools import product
from random import Random

h = (2,4)

def plus(x,y):
    return {v:x.get(v,0)+y.get(v,0) for v in x.keys()|y.keys()
            if x.get(v,0)+y.get(v,0)}

def G(s,phase,u):
    z = defaultdict(int,s)
    for (i,a),n in u.items():
        if a == 0:
            z[i,1] += 2*n
        else:
            for d in (-1,1):
                z[i+d,0] += (n+phase.get(i,0))//4
    return {v:n for v,n in z.items() if n}

def predecessors(v):
    i,a = v
    return [((i,0),Q(1))] if a else [((i+d,1),Q(1,2)) for d in (-1,1)]

def bound(S):
    # Normalized residual is at most max supply/2 + 1 on lane A,
    # and zero on lane B. Supply in this fixture is at most 24.
    targets = {(i+d,a) for i,a in S for d in (-1,0,1)}
    K = 0
    for peak in S:
        b = {peak:1}
        queue = deque([peak])
        while not targets <= b.keys():
            v = queue.popleft()
            for w,p in predecessors(v):
                if w not in b:
                    b[w] = (b[v]+(0 if v[1] else 13))/p
                    queue.append(w)
        K=max(K,max(b[w] for w in targets))
    return K

def level(u,i,a):
    return u.get((i,a),0)

def test(n,phase,rng):
    s = {(0,0):n}
    S=set(s)|{(i+d,0) for i in phase for d in (-1,1)}
    p = {}
    steps=0
    # Kleene iteration, and literal prefix translations on partial runs.
    while True:
        new=G(s,phase,p)
        if new == p: break
        if steps in (0,1,3,7,31):
            pending=plus(new,{v:-a for v,a in p.items()})
            assert all(k>0 for k in pending.values())
            residual_phase={i:(phase.get(i,0)+level(p,i,1))%4
                            for i in set(phase)|{i for i,a in p}}
            x={(i,a):rng.randrange(9) for i in range(-3,4) for a in range(2)}
            assert G(s,phase,plus(p,x))==plus(p,G(pending,residual_phase,x))
        p=new
        steps+=1
        assert steps<10000, 'iteration test limit, no inference of divergence'
    c=max((level(p,i,a)+h[a]-1)//h[a] for i,a in S)
    assert all(val<=c*h[a] for (i,a),val in p.items())
    K=bound(S)
    span=range(min(i for i,a in p)-2,max(i for i,a in p)+3)
    normalized_slope=max(Q(abs(level(p,i+1,a)-level(p,i,a)),h[a])
                         for i in span for a in (0,1))
    assert normalized_slope<=K
    assert all(c-Q(level(p,i+d,a),h[a])<=K for i,a in S for d in (-1,0,1))
    # Minimal integer shift sufficient at the exceptional comparison rows.
    for d in (-1,1):
        E=S|{(i-d,a) for i,a in S}
        k=max([0]+[(level(p,i,a)-level(p,i+d,a)+h[a]-1)//h[a]
                    for i,a in E])
        assert all(level(p,i,a)<=level(p,i+d,a)+k*h[a] for i in span for a in (0,1))
        # Strict-excess connectivity at every threshold of the two translated solutions.
        if not phase:
            for j in range(k+1):
                excess={(i,a) for i in span for a in (0,1)
                        if level(p,i,a)>level(p,i+d,a)+j*h[a]}
                seen={(0,0)} & excess
                while True:
                    larger=seen|{v for v in excess if any(w in seen for w,_ in predecessors(v))}
                    if larger==seen: break
                    seen=larger
                assert seen==excess
    return sum(p.values()),normalized_slope

if __name__=="__main__":
    rng=Random(1337)
    samples=[]
    for n in range(1,25):
        for vals in product((0,1,2,3),repeat=2):
            phase={i:v for i,v in zip((-2,1),vals) if v}
            samples.append(test(n,phase,rng))
    print(len(samples),'critical-strip cases passed. Maximum contacts',
          max(x for x,y in samples),'maximum normalized slope',max(y for x,y in samples))
