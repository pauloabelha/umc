"""Exercise closed feedback at the cumulative-law level, using
the submitted implementation of the open evaluator. A lower bound abort
is explicitly labelled, never confused with a diverging simulation.
"""
import sys
from pathlib import Path
from itertools import product
sys.path.insert(0,str(Path(__file__).parent/'submitted'))
import spacing as z

def closure(wired,obstruct=None):
    v={0:1}
    for _ in range(1000):
        out=z.evaluate(v)
        new={i:n for i,n in out.items() if wired(i)}
        new[0]=new.get(0,0)+1
        assert all(new.get(i,0)>=t for i,t in v.items())
        if new==v:return 'halt',v[0]
        if obstruct and new[0]>=4*z.b**obstruct:return 'obstruction',new[0]
        v=new
    raise RuntimeError('inconclusive')

if not __debug__:raise RuntimeError('Assertions required')
for k in [2,1]:
    if k==1:
        z.good={(0,0,0),(4,0,0)}
        z.bad=sorted(set(product((0,4,5),repeat=3))-z.good)
    first=352 if k==2 else 32
    for p in range(1,6):
        ans=closure(lambda i:i%p==0,p)
        print('k',k,'p',p,ans)
        if p<=k:assert ans[0]=='obstruction'
        else:assert ans==('halt',first)
    for N in range(13):
        actual=sum(all(j-i>k for i in range(N) for j in range(i+1,N)
                       if bits[i] and bits[j]) for bits in product((0,1),repeat=N))
        if not N: counts=[]
        counts.append(actual)
        assert actual==(N+1 if N<=k else counts[N-1]+counts[N-1-k])
    print('word counts',counts)
assert closure(lambda i:i in (-1,0))==('halt',32)
assert closure(lambda i:i in (0,1),1)==('obstruction',32)
print('fixed launch translation test passed')
