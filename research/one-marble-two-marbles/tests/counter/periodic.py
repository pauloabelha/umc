"""One input and one observed exit. Every integer layer has the same wiring.
Check both signs of the open discrepancy by individual contacts, including
all unobserved outputs. Only the minus variant has a first-visit detector.
"""
from collections import Counter
from random import Random
from three import System, examples, random_systems

def pow2(x):
    return 1 << (x-1).bit_length()

def run(s,n,plus,policy,origin,dyadic,pulses=False):
    b=s.d
    m=len(s.clauses)
    assert m>0 and (not dyadic or pow2(b)==b)
    D,K,L=(pow2(m+1),pow2(3*m+1),4) if dyadic else (m+1,3*m+1,3)
    rng=Random(239+n)
    seen=Counter()
    todo=[]
    def send(v,k=1):
        assert k>=0
        todo.extend([v]*k)
    def step(u):
        # Nothing in the transition rule refers to origin or the input count.
        i,kind,*suffix=u
        a=seen[u]
        seen[u]+=1
        def delta(f):
            return f(a+1)-f(a)
        if kind=='in':
            for r in range(1,4):
                send((i,'base',r))
            def correction(t):
                q=int((t//b)%b in s.root_bad)
                return (K-3*m)*t + (1-q if plus else q-1)
            send((i,'final'),delta(correction))
            if not plus: send((i,'first'))
        elif kind in ('base','lane'):
            r=suffix[0]
            j=b**r
            send((i+1,'lane',r),int((a+1)%j==0))
            send((i,'back'),m*(D-1))
            if kind=='base':
                send((i,'back'),m*int((a+1)%j!=0))
            else:
                if r==1 and not plus: send((i,'first'))
                for h,c in enumerate(s.clauses):
                    p=c[r-1]
                    def side(t):
                        return L*(t-t//j)+(-1 if plus else 1)*(int(t%b in p)-int(0 in p))
                    send((i,'test',h),delta(side))
        elif kind=='test':
            c=sum(0 in p for p in s.clauses[suffix[0]])
            bias=(2-c if plus else L-3+c)
            assert 0<=bias<L
            send((i,'back'),int((a+1+bias)%L==0))
        elif kind=='first':
            assert not plus
            if a==0: send((i,'back'),D-1)
        elif kind=='back':
            if (a+1)%D==0:
                send((i-1,'back'))
                send((i,'final'))
        elif kind=='final':
            if (a if plus else a+1)%K==0: send((i,'out'))
        else:
            assert kind=='out'
    for stage in range(1 if not pulses else n):
        send((origin,'in'),1 if pulses else n)
        while todo:
            if policy==2:
                j=rng.randrange(len(todo))
                todo[j],todo[-1]=todo[-1],todo[j]
            step(todo.pop(0 if policy==0 else -1))
        count=stage+1 if pulses else n
        assert seen[origin,'out']==count+(1 if plus else -1)*int(s.errors(count)==0)
    # Recover the counts on the entire negative tail from the source divider.
    y=seen[origin,'back']//D
    k=1
    while y:
        assert seen[origin-k,'back']==y
        y//=D
        assert seen[origin-k,'final']==y
        assert seen[origin-k,'out']==(y+(K-1 if plus else 0))//K
        k+=1
    assert all(i>origin-k for i,*_ in seen)
    return Counter({(i-origin,*u):v for (i,*u),v in seen.items()})

if __name__=='__main__':
    systems=[s for _,s,_ in examples()]+list(random_systems())
    runs=hits=0
    for s in systems:
        if not s.clauses:
            s=System(s.d,((frozenset(),)*3,),s.root_bad)
        for dyadic in ([False,True] if s.d==pow2(s.d) else [False]):
            for n in [0,1,2,s.d,9,36,75,164]:
                for plus in [False,True]:
                    samples=[run(s,n,plus,p,o,dyadic,n<=9 and p==2) for p,o in enumerate([-7,0,19])]
                    assert samples[0]==samples[1]==samples[2]
                    runs+=3
                    hits+=int(samples[0][0,'out']!=n)*3
    print('Fully periodic open strips:',runs,'histories,',hits,'nonidentity observations.')
    print('All site counts match after translation. Both signs checked, including the negative tail.')
