"""Acyclic binary implementation of the exact cumulative meter.

The alphabet is padded with aliases of the blank. The clause list is
unchanged in length. Every selector has a power-of-two period. The checks
include the physical graph at two representative depths and use branch-level
asynchronous scheduling both with the output open and with single feedback.
"""
from collections import Counter
from random import Random
from binary import Scheduler, compile_word, word_at
from three import HEAD, RAILS, System, examples, random_systems
from cyclic_meter import Meter, LAST, OUT, POLICIES
from unary import cyclic


def power(n):
    assert n>=1
    return 1 << (n-1).bit_length()


def lift(original):
    d = original.d
    b = power(d)
    # Copy raw digits 0,...,d-2. Map the new endpoint b-1 to d-1.
    # This preserves even an original root test that separates 0 and d-1.
    pi = tuple(i if i<d-1 else (d-1 if i==b-1 else 0) for i in range(b))
    assert set(pi)==set(range(d)) and pi[0]==0
    def back(p):
        return frozenset(i for i in range(b) if pi[i] in p)
    clauses = tuple(tuple(back(p) for p in c) for c in original.clauses)
    s = System(b,clauses,back(original.root_bad))
    assert len(clauses)==len(original.clauses)
    return s,pi


def project(n,b,d,pi):
    x,weight = 0,1
    while n:
        n,digit=divmod(n,b)
        x += weight*pi[digit]
        weight *= d
    return x


class Dyadic(Meter):
    def __init__(self,s,closed=False,fault=None):
        super().__init__(s,closed,fault)
        b,m=s.d,self.m
        assert b==power(b)
        self.div=power(3*m+1)
        self.D=power(m+1)
        coef=1 if fault=='short' else self.div-3*m
        self.correction=cyclic(b*b,lambda n:coef*n+((n//b)%b in s.root_bad)-1)
        for j,c in enumerate(s.clauses):
            for normal in (False,True):
                bias = (sum(0 in p for p in c)+(fault!='bias')) if normal else 0
                self.test[j,normal]=cyclic(4,lambda u:(u+bias)//4)
                for r,p in enumerate(c,1):
                    step=b**r
                    self.sender[r,j,normal]=cyclic(step,lambda x:
                        4*(x-x//step)+((x%b in p)-(0 in p) if normal else 0))

    def candidate(self,n):
        """Direct digit oracle, independent of all physical routing tables."""
        s=self.s
        a=s.digits(n)
        seen=Counter({HEAD:n})
        y=0
        forbidden=False
        for i in reversed(range(len(a)//3)):
            x=[n//s.d**(r*i) for r in (1,2,3)]
            lost=sum(x)-sum(n//s.d**(r*(i+1)) for r in (1,2,3))
            for name,value in zip(RAILS,x):
                seen[name,i]=value
            hits=0
            for j,c in enumerate(s.clauses):
                flags=[a[i*r] in p for r,p in enumerate(c,1)]
                shift=sum(flags)-sum(0 in p for p in c) if i else 0
                seen['test',i,j]=4*lost+shift
                hits+=int(i>0 and all(flags))
            seen['back',i]=y+self.m*(lost+(self.D-1)*sum(x))+hits
            forbidden=forbidden or hits>0
            y=self.m*sum(x)+int(forbidden)
        seen[LAST]=y+(self.div-3*self.m)*n+int(a[1] in s.root_bad)-1
        out=n-int(s.errors(n)==0)
        assert out==seen[LAST]//self.div
        if self.closed:
            assert 1+out==n
        else:
            seen[OUT]=out
        return seen

    def audit(self,seen):
        want=self.candidate(seen[HEAD])
        assert want==seen,(want-seen,seen-want)


def stage(u):
    if u==HEAD:
        return 0,0
    if u[0] in RAILS:
        return 1,u[1]
    if u[0]=='test':
        return 2,0
    if u[0]=='back':
        return 3,-u[1]
    if u==LAST:
        return 4,0
    assert u==OUT
    return 5,0


def architecture(meter):
    """Every edge is internal to an acyclic selector or increases the
    lexicographic stage. At the feedback version check after cutting one arc."""
    sites=[HEAD,LAST,OUT]
    for i in (0,1,2):
        sites.extend((r,i) for r in RAILS)
        sites.append(('back',i))
        sites.extend(('test',i,j) for j in range(meter.m))
    n=0
    for u in sites:
        word=word_at(meter,u)
        assert power(len(word))==len(word)
        prog=compile_word(u,word)
        n+=len(prog)
        checked=set()
        visiting=set()
        def dfs(v):
            assert v not in visiting
            if v in checked:
                return
            visiting.add(v)
            op,*edges=prog[v]
            assert op in ('sink','wire','fork','copy')
            assert len(edges)=={'sink':0,'wire':1,'fork':2,'copy':2}[op]
            for dest,slot in edges:
                if slot:
                    assert dest==u
                    dfs(slot)
                elif not (meter.closed and u==LAST and dest==HEAD):
                    assert stage(u)<stage(dest)
            visiting.remove(v)
            checked.add(v)
        dfs(0)
        assert len(checked)==len(prog)
    return n


def binary(meter,policy,external,limit=0,pulse=False):
    sim=Scheduler(lambda u:word_at(meter,u),seed=28654)
    cap=((HEAD,0),limit+1) if meter.closed else None
    for _ in range(external if pulse else 1):
        sim.issue(HEAD,1 if pulse else external)
        if not sim.run(policy,cap):
            return None
        meter.audit(sim.counts())
    sim.local_audit()
    return sim.moves


def faults():
    selected=frozenset([1])
    blank=frozenset([0,3])
    all_=frozenset(range(4))
    c=(selected,blank,all_)
    s=System(4,(c,),blank)
    assert s.errors(4)==1
    assert Dyadic(s).execute('FIFO',4)[OUT]==4
    assert Dyadic(s,True,'bias').execute('LIFO',1,6)[HEAD]==4
    t=System(4,(c,c),blank)
    assert Dyadic(t).execute('LIFO',1)[OUT]==1
    assert Dyadic(t,True,'short').execute('FIFO',1,6)[HEAD]==1
    print('Dropping the extra bias gives a false halt at 4. Keeping the old correction with F=8 gives one at 1.')
    # A bad implementation with a three-position selector has a return
    # edge within the selector even when its input-output DAG is acyclic.
    word=((OUT,),(),())
    p=compile_word(HEAD,word)
    assert any((HEAD,1) in row[1:] for row in p[2:])
    print('A period-3 replacement has internal feedback. The dyadic replacements have none.')


def main():
    if not __debug__:
        raise SystemExit('Run with assertions enabled.')
    faults()
    named=[s for _,s,_ in examples()]
    cases=named+list(random_systems())
    total=opened=closed=prefix=pulses=sites=checks=0
    rng=Random(1709)
    for case,src in enumerate(cases):
        s,pi=lift(src)
        for n in list(range(32))+[rng.getrandbits(72) for _ in range(12)]:
            assert s.errors(n)==src.errors(project(n,s.d,src.d,pi))
            checks+=1
        cut,live=Dyadic(s),Dyadic(s,True)
        sites+=architecture(cut)+architecture(live)
        for n in ([0,1,7,19,45] if case<len(named) else [2,11]):
            prev=None
            for policy in POLICIES:
                moves=binary(cut,policy,n)
                assert moves is not None
                assert prev is None or moves==prev
                prev=moves
                opened+=1
                total+=sum(moves.values())
            if case<len(named) and n==19:
                assert binary(cut,'random',19,pulse=True)==prev
                pulses+=19
        limit=180 if case<len(named) else 24
        answer=s.first(limit)
        prev=None
        for policy in POLICIES:
            moves=binary(live,policy,1,limit)
            if answer is None:
                assert moves is None
                prefix+=1
            else:
                assert moves is not None and moves[HEAD,0]==answer
                assert prev is None or moves==prev
                prev=moves
                closed+=1
                total+=sum(moves.values())
    print(len(cases),'systems without clause padding,',checks,'digit projection checks.')
    print('Structure checked at head and levels 0,1,2:',sites,'physical gates and input wires across both variants.')
    print(opened,'open binary runs,',pulses,'additional pulses without resetting.')
    print(closed,'closed binary halts and',prefix,'capped prefixes.')
    print(total,'completed batch contacts. FIFO, LIFO and random orders agree at every physical site.')
    print('Prefix tests alone do not establish divergence.')


if __name__=='__main__':
    main()
