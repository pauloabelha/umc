"""Finite descriptions of locally cyclic unary networks on infinite strips.

Each input event advances one gate by one position. The returned tuple lists
destinations, with repetition for multiple emissions. Coordinates in a node
name specify the vertical strip, level and lane. No truncation of the strip.
"""
from collections import Counter, deque
from dataclasses import dataclass
from random import Random


@dataclass(frozen=True)
class Spec:
    B: int
    root: int
    # (horizontal or vertical dilation, forbidden source tile, forbidden neighbour)
    rules: tuple

    def __post_init__(self):
        assert self.B >= 3 and 1 <= self.root < self.B - 1 and self.rules
        for j, a, b in self.rules:
            assert j in (2, 3)
            assert 0 <= a < self.B-1 and 0 <= b < self.B-1 and (a or b)

    def tile(self, n):
        return (n % self.B) % (self.B - 1)  # 0 and B-1 are both blank

    def bad_root(self, n):
        return int(self.tile(n // self.B) != self.root)

    def violation_counts(self, n):
        # Independent oracle. Read all digits first, then test the whole
        # multiplicative constraint system directly, including the zero layer.
        digits = []
        while n:
            n, d = divmod(n, self.B)
            digits.append(0 if d == self.B - 1 else d)
        padded = digits + [0]*(2*len(digits)+1)
        return [sum(t == a and padded[i*j] == b for i, t in enumerate(digits))
                for j, a, b in self.rules]

    def good(self, n):
        return not self.bad_root(n) and not any(self.violation_counts(n))

    def first(self, limit):
        return next((n for n in range(limit+1) if self.good(n)), None)


def cyclic(period, f):
    """Compile a cumulative output count to a literal table of emissions."""
    assert f(0) == 0
    t = tuple(f(k+1) - f(k) for k in range(period))
    assert min(t) >= 0, ('negative output', t)
    assert all(f(k+period)-f(k) == sum(t) for k in range(period+1))
    return t


def unary_fee(s, factor, label):
    return cyclic(factor, lambda x:
                  2*(x-x//factor) + (s.tile(x) == label) - int(label == 0))


BROADCAST = ('broadcast',)
ROOT = ('root',)
DIVIDE = ('divide',)


class Machine:
    """mode 'single' has one shared head. 'planar' uses a cycle of heads.
    'open' cuts the feedback of the single-head version just after DIVIDE.
    """
    def __init__(self, spec, mode):
        assert mode in ('single', 'planar', 'open')
        self.spec, self.mode = spec, mode
        b = spec.B
        self.rays = range(len(spec.rules))
        self.origin = ('head', 0) if mode == 'planar' else BROADCAST
        self.d = 2*len(spec.rules)+1
        self.table = {}
        self.outputs = {}
        self.connect(ROOT, self.origin if mode == 'planar' else DIVIDE,
                     cyclic(b*b, lambda n: n + spec.bad_root(n)-1))
        if mode != 'planar':
            self.connect(BROADCAST, ROOT, (1,))
            if mode == 'single':
                self.connect(DIVIDE, BROADCAST, (0,)*(self.d-1)+(1,))
        for p, (j, a, c) in enumerate(spec.rules):
            if mode == 'planar':
                head = ('head', p)
                self.connect(head, ('L', p, 0), (1,0,0,0,0))
                self.connect(head, ('fork', p), (1,0,0,0,0))
                self.connect(('fork', p), ('R', p, 0), (1,))
                nxt = ROOT if p+1 == len(self.rays) else ('head', p+1)
                self.connect(('fork', p), nxt, (1,))
            else:
                for rail in 'LR':
                    self.connect(BROADCAST, (rail, p, 0), (1,))
            # One period per gate type, identical at every level.
            for rail, factor, label in (('L', b, a), ('R', b**j, c)):
                self.table[rail,p] = ((0,)*(factor-1)+(1,),
                                      unary_fee(spec, factor, label))
            scale = 2 if mode == 'planar' else 1
            bias = int(a == 0) + int(c == 0)
            self.table['gate', p] = cyclic(2, lambda x: scale*((x+bias)//2))

    def connect(self, u, v, t):
        self.outputs.setdefault(u, []).append((v, t))

    def contacts(self, node):
        if len(node) != 3:
            return self.outputs.get(node, ())
        kind, p, i = node
        if kind in ('L', 'R'):
            f, g = self.table[kind,p]
            return (((kind,p,i+1), f), (('gate',p,i), g))
        if kind == 'gate':
            if self.mode == 'planar':
                v = ('gate',p,i-1) if i else ('head',p)
            else:
                v = DIVIDE
            return ((v, self.table[kind,p]),)
        raise ValueError(node)

    def run(self, order, external=1, cap=None):
        """One pending event is one token. Stop on an observed prefix only
        when the broadcaster has actually sent cap messages per branch."""
        assert order in ('FIFO','LIFO')
        assert external == 1 or self.mode == 'open'
        q = deque([self.origin]*external)
        counts = Counter()
        take = q.pop if order == 'LIFO' else q.popleft
        while q:
            site = take()
            k = counts[site]
            counts[site] += 1
            for dest, table in self.contacts(site):
                copies = table[k % len(table)]
                if copies:
                    q.extend([dest]*copies)
            if cap is not None and site == self.origin:
                if k+1 == (5*cap-4 if self.mode == 'planar' else cap):
                    assert q
                    return None
        self.audit(counts, external)
        return counts

    def audit(self, count, external):
        """Check every odometer against formulas independent of event order."""
        B, s = self.spec.B, self.spec
        planar = self.mode == 'planar'
        n = count[ROOT]
        assert external == (n if self.mode == 'open' else 1)
        vs = s.violation_counts(n)
        expected = Counter({ROOT:n})
        if self.mode != 'open':
            assert s.good(n)
        if not planar:
            expected[BROADCAST] = n
            expected[DIVIDE] = self.d*n + sum(vs) + s.bad_root(n)-1
            if self.mode == 'single':
                assert 1 + count[DIVIDE]//self.d == n
        for p, (j,a,b) in enumerate(s.rules):
            if planar:
                expected['head', p] = 5*n
                expected['fork', p] = n
            i, x, y = 0, n, n
            rows = []
            while x or y:
                expected['L',p,i] = x
                expected['R',p,i] = y
                x1, y1 = x//B, y//(B**j)
                miss = int((s.tile(x),s.tile(y)) == (a,b))
                base = x-x1+y-y1
                local = 2*base+(s.tile(x)==a)+(s.tile(y)==b)-(a==0)-(b==0)
                rows.append((i,local,base+miss))
                x,y,i = x1,y1,i+1
            suffix = 0
            for i,local,fee in reversed(rows):
                expected['gate',p,i] = local+(2*suffix if planar else 0)
                suffix += fee
            assert suffix == 2*n+vs[p]
        assert expected == count, (expected-count, count-expected)


def lattice(spec, height):
    """Explicit unit lattice embedding of a finite truncation. Discard only
    the two upward exits of each highest row. Nodes along bends are relays."""
    at = {}
    paths = []
    def put(who, point):
        assert who not in at and point not in at.values()
        at[who] = point
    def path(u, v, *bends):
        paths.append((u,v,bends))
    put(ROOT,(0,-2))
    for p in range(len(spec.rules)):
        x = 4*p
        head, fork = ('head',p), ('fork',p)
        put(head,(x,0))
        put(fork,(x+1,0))
        path(head,fork)
        path(head,('L',p,0),(x-1,0))
        path(fork,('R',p,0))
        if p+1 < len(spec.rules):
            path(fork,('head',p+1),(x+2,0),(x+2,-1),(x+4,-1))
        else:
            path(fork,ROOT,(x+2,0),(x+2,-2))
        for i in range(height):
            gate = ('gate',p,i)
            put(gate, (x,i+1))
            path(gate, ('gate',p,i-1) if i else head)
            for dx,rail in ((-1,'L'),(1,'R')):
                side = (rail,p,i)
                put(side,(x+dx,i+1))
                path(side,gate)
                if i+1 < height:
                    path(side,(rail,p,i+1))
    path(ROOT,('head',0))
    m = Machine(spec,'planar')
    arcs = {(u,v) for u in at for v,t in m.contacts(u) if v in at}
    assert arcs == {(u,v) for u,v,_ in paths}
    used = set(at.values())
    adj = {}
    for u,v,bends in paths:
        x,y = at[u]
        for a,b in (*bends,at[v]):
            assert (a==x) != (b==y)
            while (x,y)!=(a,b):
                nxt = (x+(x<a)-(x>a),y+(y<b)-(y>b))
                assert nxt not in adj.get((x,y),set())
                adj.setdefault((x,y),set()).add(nxt)
                adj.setdefault(nxt,set()).add((x,y))
                if nxt != at[v]:
                    assert nxt not in used
                    used.add(nxt)
                x,y = nxt
    assert used == set(adj)
    assert max(map(len,adj.values())) == 4
    return len(used), sum(map(len,adj.values()))//2


if __name__ == '__main__':
    if not __debug__:
        raise SystemExit('This checker requires assertions.')
    # No alias at the wrap would force a negative output on a transition.
    wrong = [2*(x-x//4)+int(x%4 == 3) for x in range(5)]
    assert wrong[-2:] == [7,6]
    print('Bad wrap, forbidden residue 3 at base 4:', wrong, 'last increment = -1')
    cases = [
        ('root alone', Spec(4,1,((2,2,2),)), 4),
        ('east neighbour required', Spec(4,1,((2,1,0),(2,1,1))), 36),
        ('north neighbour required', Spec(4,1,((3,1,0),(3,1,1))), 132),
        ('both directions', Spec(4,1,((2,1,0),(2,1,1),(3,1,0),(3,1,1))), 164),
        # In the last two, the root 1 forces a nonblank ray by induction.
        ('east infinite', Spec(3,1,((2,1,0),)), None),
        ('north infinite', Spec(3,1,((3,1,0),)), None),
    ]
    for title, s, answer in cases:
        assert s.first(200) == answer
        print(title, 'first =',answer, 'lattice vertices and edges',lattice(s,12))
    rng = Random(4711)
    for _ in range(24):
        B = rng.choice((3,4,5))
        rules = [(j,a,b) for j in (2,3) for a in range(B-1)
                 for b in range(B-1) if a or b]
        s = Spec(B,rng.randrange(1,B-1),tuple(rng.sample(rules,rng.randint(1,min(7,len(rules))))))
        lattice(s,5)
        cases.append(('random',s,s.first(100)))

    exact, reject, opens, events = 0,0,0,0
    for title,s,answer in cases:
        m = Machine(s,'open')
        for n in (0, 1, 2, 5, 13, 27, 49, 90):
            a = m.run('FIFO',external=n)
            b = m.run('LIFO',external=n)
            assert a == b
            events += sum(a.values())*2
            opens += 2
        for mode in ('single','planar'):
            m = Machine(s,mode)
            cap = (200 if title != 'random' else 100) + 1
            a = m.run('FIFO',cap=cap)
            b = m.run('LIFO',cap=cap)
            assert a == b
            if answer is None:
                assert a is None
                reject += 2
            else:
                assert a is not None and a[ROOT] == answer
                events += sum(a.values())*2
                exact += 2
    print(len(cases),'specifications, including 24 seeded random tables.')
    print(opens,'open evaluations,', exact,'closed halts,',reject,'closed prefixes at the cap.')
    print(events,'events on completed tests. All odometers match.')
    print('Prefixes do not establish divergence. Lattice checks cover the finite core and repeated rays.')
