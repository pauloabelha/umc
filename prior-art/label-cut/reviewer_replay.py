"""Finite tests for the proposed UMC / directed label-cut equivalence.

Run with Python 3.10+ and no dependencies: python3 umc_label_cut.py
No repository checkout required. This is an independent test, not a Lean proof.
Colours are integers. A wire destination of -1 means the sole output.
A root store and a transition dictionary define a one-site machine.
"""
from itertools import product
from collections import defaultdict, deque
from functools import lru_cache

OUT = -1

def machine(edges, k, source, target):
    """One public input per colour for k>=2. Target outgoing arcs are irrelevant."""
    assert source != target and k >= 2
    outgoing = defaultdict(list)
    arcs = [(u, a, v) for u, a, v in edges if u != target]
    for i, (u, a, v) in enumerate(arcs):
        outgoing[u].append(i)
    dead = -1
    def head(u):
        return 2*outgoing[u][0] if outgoing[u] else dead
    delta = {dead: [(OUT, dead)]*k}
    for u in list(outgoing):
        ids = outgoing[u]
        for j, i in enumerate(ids):
            _, p, v = arcs[i]
            c = (p+1) % k  # the control for this edge is another colour
            ready, paused = 2*i, 2*i+1
            nxt = 2*ids[(j+1) % len(ids)]
            delta[ready] = [(OUT, ready)]*k
            if v == target:
                delta[ready][c] = (p, ready)
                delta[ready][p] = (OUT, nxt)
            else:
                delta[ready][c] = (OUT, nxt)
                delta[ready][p] = (p, paused)
                delta[paused] = [(OUT, paused)]*k
                delta[paused][p] = (OUT, ready)
                delta[paused][c] = (OUT, head(v))
    return head(source), delta

def blocks(delta, mask):
    """Trace literal wires, adding private junctions behind fresh public identities.

    Return all completed calls and every positive block ending at a public input.
    Zero-work self-loops are implicit. Positive self-returns are kept separately.
    """
    k = len(delta[-1])
    public = [a+k if mask & (1<<a) else a for a in range(k)]
    named = {port: a for a, port in enumerate(public)}
    complete, extra = {}, {}
    for s in delta:
        complete[s], extra[s] = {}, []
        for a, start in enumerate(public):
            x, t = start, s
            bound = 2 + int(start >= k)
            for _ in range(bound):
                x, t = (x-k, t) if x >= k else delta[t][x]
                if x == OUT:
                    complete[s][a] = t
                    break
                if x in named:
                    extra[s].append((a, named[x], t))
            else:
                raise AssertionError("visit bound exceeded")
    return complete, extra

def endpoints_that_can_fail(complete, extra):
    """Stores admitting some rejected observation, by reverse reachability.

    Every input completes at the same sole exit in every store. Hence the
    only forbidden letter is a positive crossing between distinct inputs.
    """
    pred = defaultdict(set)
    bad = set()
    for s, row in complete.items():
        for t in row.values():
            pred[t].add(s)
        for a, b, t in extra[s]:
            if a != b:
                bad.add(s)
            else:
                pred[t].add(s)
    todo = list(bad)
    while todo:
        for x in pred[todo.pop()] - bad:
            bad.add(x)
            todo.append(x)
    return bad

def product_cut(start, complete, extra):
    """Forward direction. Strict paths are closed before taking each tagged edge.

    The strict state is retained even though all its residual languages coincide
    in this family. Positive crossings between distinct inputs go to FAIL.
    """
    fail = None
    @lru_cache(None)
    def following(pair):
        seen, todo, arcs = {pair}, [pair], set()
        while todo:
            s, r = todo.pop()
            for a, t in complete[s].items():
                nxt = t, complete[r][a]
                if nxt not in seen:
                    seen.add(nxt)
                    todo.append(nxt)
            for a, b, t in extra[s]:
                arcs.add((b, (t, r) if a == b else fail))
        return arcs
    root = (start, start)
    verified, todo, edges = {root}, deque([root]), []
    while todo:
        pair = todo.popleft()
        for colour, nxt in following(pair):
            edges.append((pair, colour, nxt))
            if nxt != fail and nxt not in verified:
                verified.add(nxt)
                todo.append(nxt)
    return edges, root, fail

def connected(edges, source, target, mask):
    """Reachability after deleting every edge of each selected colour."""
    reach = {source}
    old = -1
    while len(reach) != old:
        old = len(reach)
        for u, p, v in edges:
            if u in reach and not mask & (1<<p):
                reach.add(v)
    return target in reach

def inspect(edges, k, target):
    root, d = machine(edges, k, 0, target)
    base, extra = blocks(d, 0)
    cut, src, fail = product_cut(root, base, extra)
    incoming = {p for u, p, v in edges if u != target and v == target}
    for mask in range(1<<k):
        complete, literal = blocks(d, mask)
        assert complete == base
        for s in d:
            assert literal[s] == [e for e in extra[s] if not mask & (1<<e[1])]
        bad = endpoints_that_can_fail(complete, literal)
        path = connected(edges, 0, target, mask)
        assert (root in bad) == path == connected(cut, src, fail, mask), (edges, mask)
        assert bool(bad) == any(not mask & (1<<p) for p in incoming), (edges, mask)
    return 1<<k

def simple_four():
    pairs = [(u,v) for u in range(3) for v in range(4) if u != v]
    for labels in product((-1, 0, 1), repeat=len(pairs)):
        yield [(u,p,v) for (u,v),p in zip(pairs,labels) if p != -1]

def subsets_three(k, loops):
    arcs = [(u,p,v) for u in range(2) for v in range(3)
            if loops or u != v for p in range(k)]
    for flags in product((False, True), repeat=len(arcs)):
        yield [e for e,b in zip(arcs, flags) if b]

def word_check():
    """Independently compare literal shielding with a bad-word endpoint test.

    All partial runs of a deterministic one-site table on two inputs, states and
    exits are accounted for via configuration cycles, with no word-length bound.
    """
    def paths(table, protected):
        # Initial position 4 or 5 is a fresh identity, followed by old 0 or 1.
        public = [i+4 if protected & (1<<i) else i for i in range(2)]+[2,3]
        exposed = {x: i for i,x in enumerate(public)}
        ordinary, strict = [set(),set()], [{},{}]
        for s in (0,1):
            for a in range(4):
                ordinary[s].add((a,a,s))
                strict[s][a,a] = s
            for a in (0,1):
                x,t = public[a], s
                seen = set()
                while (x,t) not in seen:
                    seen.add((x,t))
                    x,t = (x-4,t) if x >= 4 else table[2*x+t]
                    if x in exposed:
                        ordinary[s].add((a,exposed[x],t))
                    if x in (2,3):
                        strict[s][a,x] = t
                        break
        return ordinary, strict

    def bad(initial, edges, strict, forbidden):
        # When forbidden != 0, disallow every letter ending at a chosen
        # input, including inert loops. This depends only on the visible word.
        seen, todo = {(initial,initial)}, [(initial,initial)]
        while todo:
            s,r = todo.pop()
            for a,b,t in edges[s]:
                if (1<<b) & forbidden:
                    continue
                u = strict[r].get((a,b))
                if u is None:
                    return True
                if (t,u) not in seen:
                    todo.append((t,u))
                    seen.add((t,u))
        return False

    n = 0
    for table in product(tuple(product(range(4),range(2))),repeat=4):
        unwrapped, strict = paths(table,0)
        for mask in range(4):
            wrapped, after = paths(table,mask)
            assert strict == after
            for s in (0,1):
                assert bad(s,wrapped,strict,0) == bad(s,unwrapped,strict,mask)
                n += 1
    assert n == 32768
    print(f"Word criterion: {n:,} table-mask-start triples. All checks passed.")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Use normal Python with assertions enabled.")
    word_check()
    ng = npairs = 0
    for k, t, family in ((2,3,simple_four()), (2,2,subsets_three(2,True)),
                         (3,2,subsets_three(3,False))):
        cases = [inspect(g,k,t) for g in family]
        print(f"{t+1} vertices, {k} colours: {len(cases):,} graphs, {sum(cases):,} masks across graphs")
        ng += len(cases)
        npairs += sum(cases)
    assert (ng, npairs) == (27875,127884)
    print(f"{ng:,} graph instances, {npairs:,} graph-mask pairs. All checks passed.")
