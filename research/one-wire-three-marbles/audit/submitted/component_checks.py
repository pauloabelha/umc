"""Critical displacement classes, finite phase changes, reducible mixed
spectral radii. A test limit always aborts; it never signals divergence."""
from collections import Counter
from itertools import product

def pair(x,phase,d):
    y=Counter()
    for i,n in x.items():
        sent=(n+phase.get(i,0))//2
        if sent:y[i-d]+=sent; y[i+d]+=sent
    return y

def least(F):
    x=Counter()
    for _ in range(20000):
        y=F(x)
        assert x<=y
        if y==x:return y
        x=y
    raise RuntimeError("test limit")

def split(m):
    phase={2*j:1 for j in range(1-m,m)}
    u=least(lambda x:Counter({0:1})+pair(x,phase,2))
    v=lambda j:max(m-abs(j),0)
    assert u==Counter({2*j:int(j==0)+v(j-1)+v(j+1) for j in range(-m,m+1)})
    assert abs(u[0]-u[1])==2*m-1
    assert max(abs(u[i]-u[i+2]) for i in range(-2*m-3,2*m+2))<=2
    return u[0]

def mixed(n,q,offset):
    # A -> C -> D with internal radii 1/2, 1, 2.
    phase={0:offset,2:1-offset}
    def A(x):
        z=Counter({0:n})
        for i,a in x.items():
            if a>=4:z[i+1]+=a//4;z[i-1]+=a//4
        return z
    a=least(A)
    c=least(lambda x:a+pair(x,phase,2))
    direct=Counter({i:v//q for i,v in c.items() if v>=q})
    ok=all(d<2 for d in direct.values())
    # Independent last-in-first-out firing until empty or a D site obtains
    # two arrivals. Every second D visit produces two local D and one D at
    # each neighbour. A pair at one D admits infinite local firing.
    todo=[('A',0)]*n
    counts=Counter(); arrivals=Counter()
    for _ in range(200000):
        if not todo:
            assert ok
            measured=Counter({('A',i):x for i,x in a.items()})
            measured.update({('C',i):x for i,x in c.items()})
            measured.update({('D',i):x for i,x in direct.items()})
            assert measured==counts
            return True
        kind,i=todo.pop()
        counts[kind,i]+=1
        t=counts[kind,i]
        if kind=='A':
            todo.append(('C',i))
            if t%4==0:todo.extend([('A',i-1),('A',i+1)])
        elif kind=='C':
            if (t+phase.get(i,0))%2==0:todo.extend([('C',i-2),('C',i+2)])
            if t%q==0:
                arrivals[i]+=1
                if arrivals[i]==2:
                    assert not ok
                    return False
                todo.append(('D',i))
        else:
            assert t==1
    raise RuntimeError("test limit")

if __name__=='__main__':
    if not __debug__:raise RuntimeError('Assertions required')
    centers=[split(m) for m in range(1,33)]
    print(len(centers),'parity examples passed, largest adjacent gap',max(centers))
    verdicts=[mixed(*z) for z in product(range(1,15),(1,2,4,8,16,32,64,128),range(2))]
    print(len(verdicts),'mixed chains,',sum(verdicts),'halts,',verdicts.count(False),'divergences certified by productive D loop')
    assert 0<sum(verdicts)<len(verdicts)
