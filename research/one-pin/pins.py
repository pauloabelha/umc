"""Independent count-obstacle and grain-dynamics checks. Python 3."""
from collections import defaultdict, deque
from math import pi,log
if not __debug__: raise RuntimeError("Run with assertions enabled")
def adj(x):
    a,b=x
    return ((a-1,b),(a+1,b),(a,b-1),(a,b+1))
def lap(u,x):
    return sum(u.get(y,0) for y in adj(x))-4*u.get(x,0)
def pinned(b,S,n):
    u={s:n for s in S}
    queue=deque(y for x in S for y in adj(x))
    while queue:
        x=queue.popleft()
        m=(b(x)+sum(u.get(y,0) for y in adj(x)))//4
        if m>u.get(x,0):
            u[x]=m
            queue.extend(adj(x))
    return u
def physical(b,q):
    delta=defaultdict(int,q)
    u=defaultdict(int)
    queue=deque(q)
    while queue:
        x=queue.popleft()
        m=(delta[x]+b(x))//4
        if m:
            u[x]+=m
            delta[x]-=4*m
            for y in adj(x):
                delta[y]+=m
                if delta[y]+b(y)>=4: queue.append(y)
    assert all(0<=v+b(x)<=3 for x,v in delta.items())
    return dict(u)
def leq(a,b):
    return all(v<=b.get(x,0) for x,v in a.items())
count=strict=0
for name,b in [('empty',lambda x:0),('two',lambda x:2),('grid',lambda x:2+int(all(i%3 for i in x))),('asym',lambda x:(x[0]+x[1]*2)%3)]:
    for S in [{(0,0)},{(0,0),(2,0),(0,1)},{(0,0),(1,1),(2,0),(1,-1)}]:
        last={}
        for n in list(range(41))+[64,128,256]:
            u=pinned(b,S,n)
            q={s:3-b(s)-lap(u,s) for s in S}
            assert leq(last,q) and all(v>=0 for v in q.values())
            last=q
            lo=physical(b,q)
            hi=physical(b,{s:v+1 for s,v in q.items()})
            assert leq(lo,u) and leq(u,hi) and min(hi.get(s,0) for s in S)>n
            assert all(u[s]==n for s in S)
            if name=='empty' and len(S)==1:
                assert sum(q.values())==3+4*(n-u.get((1,0),0))
                if n in (64,128,256):
                    print('Empty, n, deficit, Q, ratio deficit * log(n)/(pi*n)',n,n-u.get((1,0),0),sum(q.values()),round((n-u.get((1,0),0))*log(n)/(pi*n),4))
            if lo!=u: strict+=1
            count+=1
print('Experiments',count,'strict lower comparisons',strict)
assert strict

# A fixed pin need not be the legal odometer for the corresponding charge.
origin = (0, 0)
empty = lambda _: 0
u4 = pinned(empty, {origin}, 4)
assert u4 == {origin: 4, **{x: 1 for x in adj(origin)}}
assert 3 - lap(u4, origin) == 15
assert physical(empty, {origin: 15})[origin] == 3
assert physical(empty, {origin: 16})[origin] == 5
print("Origin counts for load 15, pin 4 and load 16: 3, 4, 5")
