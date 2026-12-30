"""Test a purely cyclic open strip and its closed one-message variant.

The open strip is a directed acyclic graph. Its turnback at every depth
maps w input messages to ceil(w/(m+1)) messages towards the next lower
layer. Correction goes to a separate final divider, never through the ceil
gate. The exact same finite tables are used with or without feedback.
"""
from collections import Counter
from random import Random
from binary import Scheduler, word_at
from three import HEAD, RAILS, Strip, System, examples, random_systems

LAST = ('last',)
OUT = ('out',)
POLICIES = ('FIFO','LIFO','random')


class Meter(Strip):
    def __init__(self, s, closed=False, fault=None):
        super().__init__(s,closed)
        self.m = len(s.clauses)
        self.D = self.m+1
        self.fault = fault

    def contacts(self,u):
        if u==OUT:
            return ()
        if u==LAST:
            return ((HEAD if self.closed else OUT, (0,)*(self.div-1)+(1,)),)
        if u==HEAD:
            to = ('back',0) if self.fault=='early' else LAST
            return tuple(((rail,0),(1,)) for rail in RAILS)+((to,self.correction),)
        kind,i=u[:2]
        if kind=='back':
            t = (1,)+(0,)*(self.D-1)
            if self.fault=='floor':
                t=t[::-1]
            return ((('back',i-1) if i else LAST, t),)
        if kind=='test':
            return super().contacts(u)
        extra=self.m*(self.D-1)
        if self.fault=='missing':
            extra=0
        return super().contacts(u)+((('back',i),(extra,)),)

    def audit(self,seen):
        """Compare all counts, with independent direct evaluation of the
        disjunction of forbidden clauses in the unprocessed suffix."""
        d,s,n = self.s.d,self.s,seen[HEAD]
        a = s.digits(n)
        nz = len(a)//3
        want = Counter({HEAD:n})
        flag = False
        y = 0
        for i in reversed(range(nz)):
            x = [n//d**(r*i) for r in (1,2,3)]
            base = sum(x)-sum(n//d**(r*(i+1)) for r in (1,2,3))
            for rail,value in zip(RAILS,x):
                want[rail,i] = value
            errors = 0
            for j,c in enumerate(s.clauses):
                bits = [a[r*i] in p for r,p in enumerate(c,1)]
                shift = sum(bits)-sum(0 in p for p in c) if i else 0
                want['test',i,j] = 3*base+shift
                errors += int(i>0 and all(bits))
            w = y + self.m*(base+(self.D-1)*sum(x)) + errors
            want['back',i] = w
            flag = flag or errors>0
            y = self.m*sum(x)+int(flag)
            assert (w+self.D-1)//self.D == y
        want[LAST] = y+n+int(a[1] in s.root_bad)-1
        expected = n-int(s.errors(n)==0)
        assert expected == want[LAST]//self.div
        if self.closed:
            assert 1+expected==n
        else:
            want[OUT] = expected
        assert want==seen,(want-seen,seen-want)

    def execute(self,order,n,limit=0,pulsed=False):
        """When pulsed, drain after each new input without resetting phases."""
        assert not self.closed or (n==1 and not pulsed)
        seen = Counter()
        q = []
        rng = Random(1409+n)
        schedules = {}
        for _ in range(n if pulsed else 1):
            q.extend([HEAD]*(1 if pulsed else n))
            while q:
                if order=='random':
                    j=rng.randrange(len(q))
                    q[j],q[-1]=q[-1],q[j]
                u = q.pop(0 if order=='FIFO' else -1)
                if u not in schedules:
                    schedules[u]=word_at(self,u)
                w = schedules[u]
                q.extend(w[seen[u]%len(w)])
                seen[u]+=1
                if self.closed and seen[HEAD] > limit:
                    assert q
                    return None
            if self.fault is None:
                self.audit(seen)
        return seen


def negative_controls():
    # This tile-alphabet choice makes the first positive digit a root.
    # Only the pair (1,0) at indices i,2i is prohibited. At n=3, i=1
    # contributes the only violation. A floor would suppress that pulse.
    one,blank,any_ = frozenset([1]),frozenset([0,2]),frozenset([0,1,2])
    s = System(3,((one,blank,any_),),blank)
    assert s.errors(3)==1 and s.first(4) is None
    assert Meter(s).execute('FIFO',3)[OUT]==3
    assert Meter(s,fault='floor').execute('FIFO',3)[OUT]==2
    assert Meter(s,True,fault='floor').execute('FIFO',1,4)[HEAD]==3
    print('One missing carry at n=3: output 2 instead of 3, a false closed halt at 3.')
    for fault,n in (('missing',1),('early',2)):
        faulty=Meter(s,fault=fault)
        assert faulty.execute('LIFO',n)[OUT]==n-1
        assert Meter(s,True,fault=fault).execute('LIFO',1,4)[HEAD]==n
        assert Meter(s).execute('LIFO',n)[OUT]==n
    print('Omitting rail copies falsely halts at 1. Early correction falsely halts at 2.')
    # Exact identity refers to cumulative output. The first input after
    # a run of valid words can emit two messages in one increment.
    _,empty,_ = next(examples())
    y = [Meter(empty).execute('random',n,pulsed=True)[OUT] for n in range(9)]
    jumps = [b-a for a,b in zip(y,y[1:])]
    assert jumps == [1,1,1,0,1,1,1,2]
    print('One-token increments at inputs 1 through 8:',jumps)
    # At one level all m clauses fire, and a deeper level sends another
    # carry. The sum m+1 must still generate exactly one extra message.
    c = (one,any_,any_)
    t = System(3,(c,c,c),blank)
    n = 363
    assert t.errors(n)==15
    h = Meter(t).execute('random',n)
    assert h[OUT]==n and h[LAST]==10*n
    print('Fifteen violations, including three plus an incoming carry: one flag, output 363.')


def main():
    if not __debug__:
        raise SystemExit('Run with assertions enabled.')
    negative_controls()
    named = list(examples())
    samples = [(s,a,180) for _,s,a in named]+[(s,s.first(48),48) for s in random_systems()]
    opened=pulses=closed=prefix=gates=events=0
    for case,(s,answer,limit) in enumerate(samples):
        live = Meter(s,True)
        cut = Meter(s)
        ref=live.execute('FIFO',1,limit)
        for order in POLICIES[1:]:
            assert ref==live.execute(order,1,limit)
        if answer is None:
            assert ref is None
            prefix+=3
        else:
            assert ref and ref[HEAD]==answer
            closed+=3
            events+=3*sum(ref.values())
        for n in sorted({0,1,2,3,5,13,29,41,answer or 7}):
            seen=cut.execute('FIFO',n)
            for order in POLICIES[1:]:
                assert cut.execute(order,n)==seen
            opened+=3
            events+=3*sum(seen.values())
        # Reuse an open strip for successive inputs to test every prefix.
        u = cut.execute('random',limit,pulsed=True)
        assert u==cut.execute('FIFO',limit)
        pulses+=limit
        if case>=len(named):
            continue
        # The optional binary expansion adds routing cycles. Asynchronous
        # gate-internal feedback must preserve totals at quiescence.
        for network,n,expected in [(live,1,ref),(cut,17,cut.execute('FIFO',17))]:
            odometer=None
            for order in POLICIES:
                net=Scheduler(lambda site:word_at(network,site),seed=case+8)
                net.issue(HEAD,n)
                done=net.run(order,((HEAD,0),limit+1))
                assert done==(expected is not None)
                if done:
                    assert net.counts()==expected
                    net.local_audit()
                    assert odometer is None or net.moves==odometer
                    odometer=net.moves
                gates+=1
    print(len(samples),'systems,',opened,'open runs,',pulses,'sequential pulses without resetting.')
    print(closed,'closed halts,',prefix,'closed prefixes at the cap,',gates,'binary expansion trials.')
    print(events,'unit contacts in completed scheduled batches, every site count matched.')
    print('The closed prefixes are finite observations, not evidence of divergence.')


if __name__=='__main__':
    main()
