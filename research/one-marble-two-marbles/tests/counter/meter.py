"""Unit-event tests for the three-rail strip with clipped output.

The input is external. The feedback arc has been removed. The second
strip is spatially periodic with transient unary gates on its two rails.
It uses a fresh quiescent apparatus for each independent input.
"""
from collections import Counter, deque
from random import Random
from binary import word_at
from three import HEAD, Strip, System, examples, random_systems


ENTRY = ('input',)
OUTPUT = ('output',)
A, B = ('first',0), ('second',0)
EXTRA = {'input','first','second','pair','sum','output'}


class Meter:
    def __init__(self, spec=None):
        self.open = Strip(spec, closed=False) if spec else None
        self.cache = {}

    def event(self, u, k, fault):
        """Execute the (k+1)-st receipt at a single vertex."""
        kind = u[0]
        if u == ENTRY:
            return (HEAD,A)
        if u == OUTPUT:
            return ()
        if kind in ('first','second'):
            depth = u[1]
            # The first receipt diverts to the shared local counter. The
            # absorbing state of this two-state gate forwards all later ones.
            if k==0:
                return (('pair',depth),)
            more = ((kind,depth+1),)
            return more+(('pair',depth),) if fault=='repeat' else more
        if kind=='pair':
            # In correct wiring, two visits are possible exactly when
            # there was a signal from each of the two distinct rails.
            if not fault:
                assert k<=1
            fire = (k==0) if fault=='first' else (k==1)
            return (('sum',u[1]),) if fire else ()
        if kind=='sum':
            return (('sum',u[1]-1),) if u[1] else (OUTPUT,)
        if u==('back',0):
            return (B,) if (k+1)%self.open.div==0 else ()
        if u not in self.cache:
            self.cache[u] = word_at(self.open,u)
        word = self.cache[u]
        return word[k%len(word)]

    def run(self, initial, policy, fault=None):
        seen = Counter()
        q = list(initial) if policy=='random' else deque(initial)
        rng = Random(4742+len(q))
        while q:
            if policy=='random':
                j = rng.randrange(len(q))
                q[j],q[-1] = q[-1],q[j]
                u=q.pop()
            else:
                u=q.popleft() if policy=='FIFO' else q.pop()
            q.extend(self.event(u,seen[u],fault))
            seen[u]+=1
        return seen

    def audit(self, seen, n, r):
        """Independently predict the visits of all transient and cyclic gates."""
        if self.open:
            ordinary = Counter({u:k for u,k in seen.items() if u[0] not in EXTRA})
            assert ordinary[HEAD]==n==seen[ENTRY]
            self.open.audit(ordinary)
            assert seen['back',0]//self.open.div == r
            valid = self.open.s.errors(n)==0
            assert seen[OUTPUT] == n-int(valid)
        k = min(n,r)
        expected = Counter({OUTPUT:k})
        for i in range(max(n,r)):
            expected['first',i] = max(n-i,0)
            expected['second',i] = max(r-i,0)
            expected['pair',i] = int(i<n)+int(i<r)
            expected['sum',i] = max(k-i,0)
        actual = Counter({u:c for u,c in seen.items() if u[0] in EXTRA-{'input'}})
        assert expected==actual, (expected-actual,actual-expected)

    def test(self, n, r):
        initial = [ENTRY]*n if self.open else [A]*n+[B]*r
        ref = self.run(initial,'FIFO')
        self.audit(ref,n,r)
        for policy in ('LIFO','random'):
            assert ref==self.run(initial,policy)
        return 3*sum(ref.values())


def main():
    if not __debug__:
        raise SystemExit('Run with assertions enabled.')
    m=Meter()
    pairs = sum(m.test(n,r) for n in range(15) for r in range(15))
    print('Isolated minimum: 225 pairs, 675 schedules,',pairs,'unit contacts.')
    assert m.run([A,A],'FIFO','repeat')[OUTPUT]==1
    assert m.run([A],'FIFO','first')[OUTPUT]==1
    print('Negative controls: repeat taps return 1 on (2,0). Early trigger returns 1 on (1,0).')
    one,all_tiles = frozenset([1]),frozenset([0,1,2])
    overshoot = System(3,((one,all_tiles,all_tiles),),frozenset([0,2]))
    checks=hits=events=0
    cases = [(s, sorted(set(range(20))|{k for k in (n,36,132,164) if k is not None}))
             for _,s,n in examples()]
    cases += [(s,[0,1,2,5,13,35]) for s in random_systems()]
    cases += [(overshoot,[363])]
    for s,inputs in cases:
        m=Meter(s)
        for n in inputs:
            v = s.errors(n)
            r = n+(v-1)//(3*len(s.clauses)+1)
            events+=m.test(n,r)
            checks+=1
            hits+=v==0
    print('Combined meter:',len(cases),'systems,',checks,'inputs,',checks*3,'schedules,',events,'unit contacts.')
    print('Clipped return n-1 on',hits,'valid inputs, n on',checks-hits,'invalid inputs.')
    assert overshoot.errors(363)==5 and r==364
    print('At n=363 five violations give raw 364, clipped 363. Omitting the minimum fails.')
    print('FIFO, LIFO and seeded random scheduling agreed at every site.')


if __name__ == '__main__':
    main()
