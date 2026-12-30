"""Independent test extensions. Run with submitted ZIP contents in ./submitted."""
from itertools import product
from pathlib import Path
from collections import Counter
import sys
sys.path.insert(0,str(Path(__file__).parent/'submitted'))
from check_monitor import Track, OUT
from check_counter import DUAL, PLAIN, initial
from review_schedules import cyclic

def dec(k):
    # Truncate just beyond the initial marker. Any visit past it is a failure.
    def node(i,a):
        return f'v{i}_b{a//2}_'+('T' if a%2 else '')
    def resolve(i,a):
        if type(a)==int: return node(i,a)
        if a=='M1':return node(i+1,2) if i<k else 'bad'
        if a=='H1':return node(i-1,1) if i else node(0,21)
        return a if a in ('E','ZERO') else 'bad'
    t=Track()
    goal=0
    for i in range(k+1):
        table=DUAL if i==0 else PLAIN
        post=initial(i==max(k-1,0),table)
        for j,bit in enumerate(initial(i==k,table)):
            name=node(i,2*j)
            t.switch(name,*[resolve(i,row[j]) for row in table],bit)
            for suffix in ('d0','d1'):
                goal|=t.nodes[name+suffix][0]*post[j]
    for port in ('E','ZERO','bad'):t.sort(port,OUT,OUT)
    states,edges=t.graph(node(0,2),False)
    assert not cyclic(edges)
    expected='E' if k else 'ZERO'
    seen=False
    for bits,pos in states:
        for p in pos:
            if p in ('E','ZERO','bad'):assert p==expected
        if pos==(expected,expected):assert bits==goal;seen=True
    assert seen
    return len(states),sum(map(len,edges))

def fixed(f,src):
    x=Counter()
    for _ in range(20000):
        v=Counter(src)
        for i,k in x.items():
            a=f(i,k)
            if a:v[i-1]+=a;v[i+1]+=a
        if v==x:return x
        assert x<=v
        x=v
    raise RuntimeError('Unclassified, iteration cap')

def test(n,ps):
    # Upstream C has column sum 1. C feeds B every contact and D every q-th contact.
    # D sends four copies back to itself on every 2nd contact. B sends one
    # to each adjacent B on every 4th. No downstream edge feeds upstream.
    phase=dict(zip((-2,-1,0,1,2),ps))
    x=fixed(lambda i,k:(k+phase.get(i,0))//2,{0:n})
    y=fixed(lambda i,k:k//4,x)
    # Compute a bound from exceptions, without reading x. h=2.
    # Supplied/modified rows are at most [-3,3], shifts in [-4,4].
    # Defect residual |u-Pu| <= n+1. Each reverse step costs 2b+n+1.
    S={0}|{i+d for i in phase if phase[i] for d in (-1,1)}
    K=1
    for _ in range(max(S)-min(S)+1): K=2*K+n+1
    gap=max(abs(x[i+1]-x[i]) for i in range(min(x)-1,max(x)+1))
    assert gap<=2*K
    # D phase offset varies at zero. Every second arrival creates an
    # immortal group, so detect this without using a time limit.
    sig=[]
    for q,a in product((1,2,4,8,16,32,64,128),(0,1)):
        arrivals=Counter({i:v//q for i,v in x.items() if v>=q})
        diverge=any(v+(a if i==0 else 0)>=2 for i,v in arrivals.items())
        todo=[('C',0)]*n
        cnt=Counter()
        fail=False
        while todo:
            lane,i=todo.pop()
            cnt[lane,i]+=1
            v=cnt[lane,i]
            if lane=='C':
                todo.append(('B',i))
                if v%q==0:todo.append(('D',i))
                if (v+phase.get(i,0))%2==0:todo.extend([('C',i-1),('C',i+1)])
            elif lane=='B':
                if v%4==0:todo.extend([('B',i-1),('B',i+1)])
            elif (v+(a if i==0 else 0))%2==0:
                fail=True
                break
        assert fail==diverge
        if not fail:
            assert all(Counter({i:v for (u,i),v in cnt.items() if u==lane})==m
                       for lane,m in [('C',x),('D',arrivals),('B',y)])
        sig.append(fail)
    return gap,sig
if __name__=='__main__':
    if not __debug__:raise RuntimeError('Assertions required')
    print('DECJZ starting mark, states, edges')
    for k in range(7): print(k,*dec(k),flush=True)
    s=[test(n,p) for n in range(1,13) for p in product((0,1),repeat=5)]
    v=[b for _,vs in s for b in vs]
    print('mixed',len(v),'C profiles',len(s),'max slope',max(z[0] for z in s),
          'halt',v.count(False),'divergence',v.count(True))
