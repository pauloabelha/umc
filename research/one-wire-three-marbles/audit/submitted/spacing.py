"""Direct multi-inlet open response versus separated excess. The toy
language has a live row of continuation tiles ending in one marker."""
from itertools import product
from random import Random
from collections import defaultdict
b=8
good={(0,0,0),(4,4,0),(4,5,0),(5,0,0)}
bad=sorted(set(product((0,4,5),repeat=3))-good)
m=40
M,D,K=2*m,128,256
assert len(bad)+1<=m and D>=max(8*b,M+4) and 3*M+1<K<=4*M-1
def digit(x,i=0):return x//b**i%b
def decode(x):return digit(x) if digit(x) in (4,5) else 0
def gap(x,w):return any(not digit(x,i) and digit(x,i+1) for i in range(w-1))
def root(x):return int(digit(x,1)!=4 or gap(x//b,3))
def evaluate(launch):
    start=min(launch); stop=max(launch)
    y=0
    x=(0,0,0)
    row={}
    i=start
    while any(x) or i<=stop:
        n=launch.get(i,0)
        t=[n//b**r for r in (1,2,3)]
        out=[w//b**r for r,w in enumerate(x,1)]
        term=int(digit(x[0])!=0 and digit(x[0],1)==0)
        gates=0
        for j in range(m):
            if j<len(bad):
                bits=[decode(w)==code for w,code in zip(x,bad[j])]
                init=[not code for code in bad[j]]
            elif j==len(bad):
                bits=[1,1,gap(x[2],4)]
                init=[1,1,0]
            else:
                bits=init=[0,0,0]
            arr=sum(4*(2*w-o)+c-a for w,o,c,a in zip(x,out,bits,init))
            gates+=2*((arr+sum(init)+1)//4)
        feed=gates+M*(D-2)*sum(x)-term+M*(3*D*n-sum(t))
        v=int(tuple(map(decode,x)) in bad)+int(gap(x[2],4))
        row[i]=(n,sum(x),feed,term,v)
        i+=1
        x=tuple(a+c for a,c in zip(t,out))
    nxt=0
    excess=0
    response={}
    while i>start or y:
        i-=1
        n,s,feed,term,v=row.get(i,(0,0,0,0,0))
        y=(y+feed)//D
        excess=(3*M*nxt+excess+2*v-term)//D
        assert y-M*(s+3*n)==excess>=-1
        exit_count=(y+(K-3*M)*n+root(n))//K
        assert exit_count==n+(M*s+excess+root(n))//K
        if s>=4: assert exit_count>n
        if exit_count:response[i]=exit_count
        nxt=n
    return response
rng=Random(917)
for _ in range(2000):
    launch={j:rng.randrange(8**9) for j in rng.sample(range(-8,9),5)}
    evaluate(launch)
first=None
seen=set()
for n in range(1,4097):
    out=evaluate({0:n})
    if out.get(0,0)==n-1:
        if first is None:first=n
        for p in range(1,7):
            match=all(i==0 or i%p!=0 for i in out)
            assert match==(n<4*b**p)
            if match:seen.add(p)
assert first==4*b+5*b**2 and seen=={3,4,5,6}
print('Multi-inlet trials',2000,'single-inlet inputs',4096,'first witness',first,'successful spacings up to 6',sorted(seen))
