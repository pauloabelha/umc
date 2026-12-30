"""A direct unit-message test of Production.graph and Dilate.Valid.

The repeated layer is indexed by i >= 1. Layer 0 contributes its baseline
only. No conjunction is checked at index zero. All tables are literal lists
of emissions. The oracle expands the digits independently of those tables.
"""
from collections import Counter
from dataclasses import dataclass
from random import Random
from binary import Scheduler, word_at
from unary import cyclic

HEAD = ('head',)
RAILS = ('slow','mid','fast')


@dataclass(frozen=True)
class System:
    d: int
    # A predicate is a set of raw digits. It contains d-1 iff it contains 0.
    clauses: tuple
    root_bad: frozenset

    def __post_init__(self):
        assert self.d >= 2 and 0 in self.root_bad
        for c in self.clauses:
            assert len(c)==3 and not all(0 in p for p in c)
            assert all((0 in p) == (self.d-1 in p) for p in c)

    def digits(self, n):
        a = []
        while n:
            n,t = divmod(n,self.d)
            a.append(t)
        return a+[0]*(2*len(a)+3)

    def errors(self,n):
        a = self.digits(n)
        return int(a[1] in self.root_bad)+sum(
            a[i] in p and a[2*i] in q and a[3*i] in r
            for i in range(1,len(a)//3) for p,q,r in self.clauses)

    def first(self,limit):
        return next((i for i in range(limit+1) if self.errors(i)==0),None)


class Strip:
    def __init__(self,s,closed=True):
        self.s, self.closed = s, closed
        d = s.d
        self.div = 3*len(s.clauses)+1
        self.correction = cyclic(d*d,lambda n:n+((n//d)%d in s.root_bad)-1)
        self.test, self.sender = {}, {}
        for j,c in enumerate(s.clauses):
            for normal in (False,True):
                bias = sum(0 in p for p in c) if normal else 0
                self.test[j,normal] = cyclic(3, lambda u:(u+bias)//3)
                for rate,p in enumerate(c,1):
                    step = d**rate
                    self.sender[rate,j,normal] = cyclic(step, lambda x:
                        3*(x-x//step) + ((x%d in p)-(0 in p) if normal else 0))

    def contacts(self,u):
        if u==HEAD:
            return tuple(((row,0),(1,)) for row in RAILS)+((('back',0),self.correction),)
        k,i = u[:2]
        if k=='back':
            if i>0:
                return ((('back',i-1),(1,)),)
            return ((HEAD,(0,)*(self.div-1)+(1,)),) if self.closed else ()
        if k=='test':
            return ((('back',i),self.test[u[2],i>0]),)
        rate = RAILS.index(k)+1
        forward = ((k,i+1),(0,)*(self.s.d**rate-1)+(1,))
        return (forward,)+tuple((('test',i,j), self.sender[rate,j,i>0])
                                  for j in range(len(self.s.clauses)))

    def audit(self,seen):
        n = seen[HEAD]
        d,a = self.s.d,self.s.digits(n)
        want = Counter({HEAD:n})
        height = len(a)//3
        suffix = 0
        for i in reversed(range(height)):
            x = [n//d**(r*i) for r in (1,2,3)]
            for rail,value in zip(RAILS,x):
                want[rail,i] = value
            base = sum(v-v//d**r for r,v in enumerate(x,1))
            for j,c in enumerate(self.s.clauses):
                bits = [a[r*i] in p for r,p in enumerate(c,1)]
                shift = sum(bits)-sum(0 in p for p in c) if i else 0
                want['test',i,j] = 3*base+shift
                suffix += base + (i>0 and all(bits))
            want['back',i] = suffix+(n+(a[1] in self.s.root_bad)-1 if not i else 0)
        assert want==seen,(want-seen,seen-want)
        v = self.s.errors(n)
        assert seen['back',0] == self.div*n+v-1
        F = 1 + seen['back',0]//self.div
        assert F>=n and (F==n)==(v==0)
        if self.closed:
            assert F==n

    def run(self,n,order,limit):
        q = [HEAD]*n
        rng = Random(n+129)
        seen = Counter()
        programs = {}
        while q:
            pos = {'FIFO':0,'LIFO':-1}.get(order)
            u = q.pop(rng.randrange(len(q)) if pos is None else pos)
            if u not in programs:
                programs[u] = word_at(self,u)
            word = programs[u]
            q.extend(word[seen[u]%len(word)])
            seen[u] += 1
            if self.closed and seen[HEAD]>limit:
                assert q
                return None
        self.audit(seen)
        return seen


def examples():
    # Base 4 has blank digits 0,3 and tiles 1 and 2. The intended neighbours
    # of the origin tile 1 are checked at positions 2 and 3, respectively.
    first, second, blank = frozenset([1]),frozenset([2]),frozenset([0,3])
    any_tile = first|second|blank
    not_second = first|blank
    bad = second|blank
    east, north = (first,not_second,any_tile),(first,any_tile,not_second)
    yield 'no clauses',System(4,(),bad),4
    yield 'east requires 2',System(4,(east,),bad),36
    yield 'north requires 2',System(4,(north,),bad),132
    yield 'both require 2',System(4,(east,north),bad),164
    yield 'exclude (1,0,0)',System(4,((first,blank,blank),),bad),36
    yield 'east forces 1 forever',System(4,((first,bad,any_tile),),bad),None
    # Here the root digit d-1 is accepted even though all predicates map
    # d-1 and 0 to the same truth value. Only rootBad(0) is required.
    yield 'root at d-1',System(2,(),frozenset([0])),2


def random_systems():
    rng = Random(2501)
    for case in range(32):
        d = rng.choice((2,3,4,5))
        rules = []
        while len(rules)<1+case%4:
            c = tuple(frozenset(v for v in range(d) if (mask>>(v%(d-1)))&1)
                      for mask in [rng.randrange(1<<(d-1)) for _ in range(3)])
            if not all(0 in p for p in c):
                rules.append(c)
        bad = frozenset([0]+[i for i in range(1,d) if rng.randrange(2)])
        yield System(d,tuple(rules),bad)


def main():
    if not __debug__:
        raise SystemExit('This checker requires assertions.')
    samples = list(examples())
    for title,s,n in samples:
        assert s.first(200)==n
        print(title,'first =',n)
    trials = [(s,n,200) for _,s,n in samples]
    trials += [(s,s.first(48),48) for s in random_systems()]
    opened = halted = prefix = events = binary = digits = 0
    for case,(s,answer,limit) in enumerate(trials):
        core = Strip(s,closed=False)
        for n in (0,1,2,3,5,11,37,67,99):
            run = core.run(n,'FIFO',limit)
            for policy in ('LIFO','random'):
                assert run == core.run(n,policy,limit)
            opened += 3
            events += 3*sum(run.values())
        # Exercise deep carries without replaying the enormous unary words.
        for k in range(1,51):
            for delta in (-1,0,1):
                n = s.d**k+delta
                back = n+((n//s.d)%s.d in s.root_bad)-1
                for i in range(k+1):
                    for j in range(len(s.clauses)):
                        u=0
                        for r in (1,2,3):
                            t = core.sender[r,j,i>0]
                            q,rem = divmod(n//s.d**(r*i),len(t))
                            u+=q*sum(t)+sum(t[:rem])
                        t=core.test[j,i>0]
                        back += (u//3)*sum(t)+sum(t[:u%3])
                assert back==core.div*n+s.errors(n)-1
                digits+=1
        live = Strip(s)
        pending = live.run(1,'FIFO',limit)
        for policy in ('LIFO','random'):
            assert pending == live.run(1,policy,limit)
        if answer is None:
            assert pending is None
            prefix += 3
        else:
            assert pending and pending[HEAD]==answer
            halted += 3
            events += 3*sum(pending.values())
        if case<len(samples):
            for policy in ('FIFO','LIFO','random'):
                net = Scheduler(lambda site: word_at(live,site))
                net.issue(HEAD)
                settled = net.run(policy,((HEAD,0),limit+1))
                assert settled==(answer is not None)
                if settled:
                    assert net.counts()==pending
                    net.local_audit()
                binary+=1
    print('Production.graph:',len(trials),'systems,',digits,'large carry checks through exponent 50.')
    print(opened,'open evaluations,',halted,'closed halts,',prefix,'prefixes at cap.')
    print(events,'unit events on completed tests, every node count checked.')
    print(binary,'binary expansion trials at the original three-rail interfaces.')
    print('Prefix tests alone make no claim about infinite executions.')


if __name__ == '__main__':
    main()
