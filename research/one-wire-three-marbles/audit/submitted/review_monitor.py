"""Combined controller audit. Run alongside check_monitor.py with Python 3.

All controllers consist of a binary choice C dispatching to the sense or
silent entrance of a one-bit register (or an exit), followed by one of two
watched routines or an exit. A marked RB/BR pair D identifies checkpoint
entries, since the final U1 V1 tests are shared. Every watched routine
returns to C. The controller graph is taken from check_monitor.Track.
An independent Tarjan algorithm classifies all reachable cyclic SCCs.
"""
from collections import Counter
from itertools import product
import sys
from check_monitor import Track, OUT


def scc(vertices, graph):
    """Tarjan algorithm. Only return components with a cycle."""
    idx = {}
    low = {}
    active = set()
    stack = []
    comps = []
    def visit(x):
        idx[x] = low[x] = len(idx)
        active.add(x)
        stack.append(x)
        for y, _ in graph[x]:
            if y not in vertices:
                continue
            if y in active:
                low[x] = min(low[x], idx[y])
            elif y not in idx:
                visit(y)
                low[x] = min(low[x], low[y])
        if low[x] == idx[x]:
            comp = set()
            while True:
                z = stack.pop()
                active.remove(z)
                comp.add(z)
                if z == x:
                    break
            if len(comp) > 1 or any(y == x for y, _ in graph[x]):
                comps.append(comp)
    for z in vertices:
        if z not in idx:
            visit(z)
    return comps


def codes(states, graph, omit=None):
    out = set()
    allowed = {i for i, (_, pos) in enumerate(states)
               if omit is None or all(not x.startswith(omit) for x in pos)}
    for comp in scc(allowed, graph):
        moves = {k for i in comp for j, k in graph[i] if j in comp}
        living = {k for k, p in enumerate(states[next(iter(comp))][1]) if p != OUT}
        out.add((tuple(sorted(moves)), tuple(sorted(living))))
    return out


def expect(x, y, z, b):
    """Logical state is one bit. Every successful step toggles it."""
    reached = {b}
    transitions = []
    for i in (b, 1 - b):
        if i not in reached:
            continue
        for mode in (x, y):
            if mode == OUT:
                continue
            succ = z[2 if mode == 'ST' else i]
            if succ != OUT:
                reached.add(1 - i)
                transitions.append((i, succ))
    full = len({k for k, t in transitions}) == 2
    recurrent = full and any(t == 'U1' for i, t in transitions)
    return full, recurrent


def main():
    if not __debug__:
        raise RuntimeError("Run without -O to enable assertions.")
    sys.setrecursionlimit(100000)
    stats = Counter()
    modes = ['S', 'ST', OUT]
    results = ['U0', 'U1', OUT]
    for x, y, z, b in product(modes, modes, product(results, repeat=3), [0, 1]):
        tr = Track()
        tr.choice('C', x, y)
        targets = ['D' if k == 'U1' else k for k in z]
        tr.switch('S', *targets, b)
        tr.gate('D', 'dbr', 'dbr')
        tr.reverse('dbr', 'U1')
        tr.monitor('C')
        states, graph = tr.graph('C')
        ans = codes(states, graph)
        # Cyclic components always have all three marbles present.
        # A fair walk exists in one iff its internal edges move all three.
        assert all(r == (0, 1, 2) and l in [(0, 1), (0, 1, 2)]
                   for l, r in ans), (x, y, z, b, ans)
        assert (bool(ans), any(l == r for l, r in ans)) == expect(x, y, z, b), (x, y, z, b, ans)
        # After the last checkpoint entry every remaining cyclic component
        # leaves the witness stationary.
        assert all(l == (0, 1) for l, r in codes(states, graph, 'D')), (x, y, z, b, ans)
        stats['controllers'] += 1
        stats['states'] += len(states)
        stats['edges'] += sum(map(len, graph))
        stats['recurrent'] += any(l == r for l, r in ans)
    print(dict(stats))


if __name__ == '__main__':
    main()
