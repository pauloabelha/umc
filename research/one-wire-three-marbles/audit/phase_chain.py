"""Critical into critical. Dynamics are event-driven at the downstream sites."""
from collections import Counter,deque
def check(m):
    V=lambda j:max(m-abs(j),0)
    c=Counter({2*j:int(j==0)+V(j-1)+V(j+1) for j in range(-m,m+1)})
    for j in range(-m-1,m+2):assert (c[2*j]+int(abs(j)<m))//2==V(j)
    b=c.copy()
    q=deque(c)
    v=Counter()
    while q:
        i=q.popleft()
        n=b[i]//2-v[i]
        if n:
            v[i]+=n
            for j in [i-1,i+1]:b[j]+=n;q.append(j)
    assert b[0]-b[1]==2*m-1-b[1]%2
    print(m,c[0],b[0],b[1],b[0]-b[1])
if __name__=='__main__':
    if not __debug__:raise RuntimeError('Assertions required')
    print('m c0 b0 b1 gap')
    for m in range(1,11): check(m)
