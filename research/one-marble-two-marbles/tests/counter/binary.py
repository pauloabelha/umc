"""Check asynchronous binary expansion of periodic unary gates.

Run from the directory containing unary.py. A tree's zeroth address is its
input wire, with internal routing separate from that wire. Padding returns
to the first physical fork, never to the input wire. Sinks consume a token.
"""
from collections import Counter
from math import lcm
from random import Random
from unary import Machine, Spec, ROOT


def word_at(m, site):
    ports = m.contacts(site)
    p = lcm(*(len(table) for _, table in ports))
    return tuple(tuple(dest for dest, table in ports
                       for _ in range(table[t % len(table)])) for t in range(p))


def compile_word(site, word):
    """A low-bit-first complete binary tree, with a copier tree per leaf.
    A zero-depth selector can be omitted. A wire carries no mutable state."""
    p = len(word)
    assert p
    k = (p-1).bit_length()
    ops = [('in',)]
    def add(op):
        ops.append(op)
        return (site, len(ops)-1)
    def distribute(bag):
        if not bag:
            return add(('sink',))
        if len(bag) == 1:
            return (bag[0],0)
        half = len(bag)//2
        return add(('copy', distribute(bag[:half]), distribute(bag[half:])))
    def tree(depth, rank):
        if depth == k:
            return distribute(word[rank]) if rank < p else (site,1)
        _, slot = add(None)
        ops[slot] = ('fork', tree(depth+1,rank),
                     tree(depth+1,rank+(1<<depth)))
        return (site,slot)
    start = tree(0,0)
    ops[0] = ('wire',start)
    assert sum(op[0]=='fork' for op in ops) == (1<<k)-1
    assert sum(op[0]=='copy' for op in ops) == sum(max(len(b)-1,0) for b in word)
    return ops


class Scheduler:
    """Schedule a pending token at any address. Count every wire and gate."""
    def __init__(self, get_word, seed=2):
        self.get_word = get_word
        self.prog, self.word = {}, {}
        self.moves = Counter()
        self.pending = []
        self.history = []
        self.rng = Random(seed)

    def issue(self, site, n=1):
        self.pending.extend([(site,0)]*n)

    def step(self, i):
        at = self.pending.pop(i)
        site, slot = at
        if site not in self.prog:
            word = self.get_word(site)
            if word is None:   # output wire of an isolated selector
                self.history.append(site)
                return
            self.word[site] = word
            self.prog[site] = compile_word(site,word)
        instr = self.prog[site][slot]
        past = self.moves[at]
        self.moves[at] += 1
        if instr[0] == 'fork':
            self.pending.append(instr[1+past%2])
        else:
            self.pending.extend(instr[1:])

    def run(self, order, cap=None):
        for _ in range(2_000_000):
            if not self.pending:
                return True
            if order == 'random':
                self.step(self.rng.randrange(len(self.pending)))
            elif order == 'LIFO':
                self.step(-1)
            else:
                assert order == 'FIFO'
                self.step(0)
            if cap and self.moves[cap[0]] >= cap[1]:
                assert self.pending
                return False
        raise RuntimeError('contact budget exceeded')

    def counts(self):
        return Counter({s:n for (s,i),n in self.moves.items() if i==0})

    def local_audit(self):
        """Check all physical odometers against serial selector activations."""
        for s, prog in self.prog.items():
            n = self.moves[s,0]
            if not n:
                continue
            word, m = self.word[s], Counter({0:n})
            p = len(word)
            q, r = divmod(n-1,p)
            raw_launches = q*(1<<(p-1).bit_length())+r+1
            launched = 0
            # Include feedback to the selector root, stopping at every
            # outgoing interface, including macro self-loops.
            stack = [prog[0][1]]*n
            while stack:
                u, j = stack.pop()
                if j == 0:
                    continue
                assert u == s
                if j == 1 and p > 1:
                    launched += 1
                op = prog[j]
                if op[0] == 'fork':
                    stack.append(op[1+m[j]%2])
                else:
                    stack.extend(op[1:])
                m[j] += 1
            if p > 1:
                assert launched == raw_launches
            assert all(m[j] == self.moves[s,j] for j in range(len(prog)))


def selectors():
    trials = 0
    for p in range(1,34):
        for extras in (False,True):
            word = tuple((i,)*(i%4 if extras else 1) for i in range(p))
            wrap = lambda s: word if s == 'input' else None
            for n in sorted({1,p,p+1,2*p+3}):
                wanted = [y for i in range(n) for y in word[i%p]]
                serial = Scheduler(wrap)
                for _ in range(n):
                    serial.issue('input')
                    serial.run('LIFO')
                assert serial.history == wanted
                for order in ('FIFO','LIFO','random'):
                    sim = Scheduler(wrap, seed=n*p)
                    sim.issue('input',n)
                    assert sim.run(order)
                    assert Counter(sim.history)==Counter(wanted)
                    assert sim.moves == serial.moves
                    sim.local_audit()
                    trials += 1
    print(trials, 'interleavings, periods 1 through 33, including padded trees and empty bags.')

    # Counterexample to chronological order. Overlap both inputs at the root
    # then take the right branch before the left. The output bag is unchanged.
    sim = Scheduler(lambda s: ((0,),(1,),(2,)) if s == 'input' else None)
    sim.issue('input',2)
    for i in (0,0,0,0):
        sim.step(i)
    assert sim.run('LIFO')
    assert sim.history == [1,0]
    print('Two inputs at a period-3 selector, observed outputs',sim.history,
          'instead of [0, 1].')


def feedback():
    for order in ('FIFO','LIFO','random'):
        # Self-loop is real external traffic. Four initial inputs create
        # eight more across four productive periods before termination.
        net = Scheduler(lambda s: ((s,s),(),()))
        net.issue('self',4)
        assert net.run(order)
        assert net.counts() == {'self':12}
        net.local_audit()
    print('Self-copy feedback stabilises at 12 logical inputs, 15 physical root contacts.')

    fixtures = [
        (Spec(4,1,((2,2,2),)),4),
        (Spec(4,1,((2,1,0),(2,1,1))),36),
        (Spec(4,1,((2,1,0),(2,1,1),(3,1,0),(3,1,1))),164),
        (Spec(3,1,((2,1,0),)),None),
        (Spec(3,1,((3,1,0),)),None),
    ]
    halts = prefixes = steps = 0
    for s, first in fixtures:
        for mode in ('single','planar'):
            m = Machine(s,mode)
            prev = None
            for order in ('FIFO','LIFO','random'):
                net = Scheduler(lambda site: word_at(m,site))
                net.issue(m.origin)
                stop = net.run(order,((ROOT,0),180))
                if first is None:
                    assert not stop
                    prefixes += 1
                    continue
                assert stop and net.counts()[ROOT] == first
                m.audit(net.counts(),1)
                net.local_audit()
                assert prev is None or prev == net.moves
                prev = net.moves
                halts += 1
                steps += sum(net.moves.values())
    print(halts,'closed halts,',steps,'wire and gate contacts,',prefixes,
          'nonempty prefixes at root count 180.')
    print('All completed runs agree at every physical gate. No planarity claim for the expansion.')


if __name__ == '__main__':
    if not __debug__:
        raise SystemExit('This checker requires assertions.')
    selectors()
    feedback()
