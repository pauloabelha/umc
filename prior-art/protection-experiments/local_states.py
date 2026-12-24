"""Finite checks for entrance protection on networks of small sites.

Run with Python 3.10+ and no packages.  A public input is named by its own
(site, inlet) pair. Each row specifies a local update and a fixed destination,
equivalently an output tag wired to that destination. None is the sole exit.
Masks remove positive stops at protected inputs, preserving complete calls.

The reference checker explores entire stores. The binary algorithm only uses
local rows and unary implications. The ternary test constructs explicit
networks from oriented subcubic graphs and compares safety with vertex cover.
These finite checks are complements to the arguments, not proofs.
"""
from collections import defaultdict, deque
from dataclasses import dataclass
from itertools import combinations, product
from random import Random

Port = tuple[int, str]
Store = tuple[int, ...]
Row = tuple[int, Port | None]
SEED = 239017


@dataclass
class Network:
    states: int
    start: Store
    public: tuple[Port, ...]
    rows: dict[tuple[Port, int], Row]


def two_visits(net):
    """Test the promise for every store, including unreachable ones."""
    for entry in net.public:
        for bit in range(net.states):
            after, dest = net.rows[entry, bit]
            if dest is not None:
                possible = [after] if dest[0] == entry[0] else range(net.states)
                if any(net.rows[dest, other][1] is not None for other in possible):
                    return False
    return True


def visit(net, store, port):
    index = port[0]
    new, dest = net.rows[port, store[index]]
    return store[:index] + (new,) + store[index + 1:], dest


def safe(net, mask):
    """Direct search. With total one-exit calls, only cross-returns reject."""
    exposed = set(net.public) - set(mask)
    seen = {net.start}
    todo = deque([net.start])

    def discover(state):
        if state not in seen:
            seen.add(state)
            todo.append(state)

    while todo:
        store = todo.popleft()
        for entry in net.public:
            middle, dest = visit(net, store, entry)
            if dest in exposed:
                if dest != entry:
                    return False
                discover(middle)
            if dest is None:
                discover(middle)
            else:
                end, last = visit(net, middle, dest)
                assert last is None
                discover(end)
    return True


def binary_clauses(net):
    """Return the unit clauses and the residual bipartite graph."""
    assert net.states == 2 and two_visits(net)
    # causes[j] records which one unprotected seed suffices to reach the
    # noninitial bit at j. None means no open seed is needed.
    causes = [set() for _ in net.start]
    implications = defaultdict(set)
    seeds = set()
    crosses = []
    public = set(net.public)
    for entry in net.public:
        j = entry[0]
        for bit in (0, 1):
            middle, dest = net.rows[entry, bit]
            initial = bit == net.start[j]
            if dest == entry and initial and middle != bit:
                seeds.add(entry)
                causes[j].add(entry)
            if dest in public and dest != entry:
                crosses.append((j, initial, dest))

            final = middle
            if dest is not None:
                k = dest[0]
                if k == j:
                    final, _ = net.rows[dest, middle]
                else:
                    received, _ = net.rows[dest, net.start[k]]
                    if received != net.start[k]:
                        if initial:
                            causes[k].add(None)
                        else:
                            implications[j].add(k)
            if initial and final != bit:
                causes[j].add(None)

    todo = deque((j, label) for j, labels in enumerate(causes) for label in labels)
    while todo:
        j, label = todo.popleft()
        for k in implications[j]:
            if label not in causes[k]:
                causes[k].add(label)
                todo.append((k, label))

    forced, pairs = set(), set()
    for j, initial, dest in crosses:
        if dest in seeds:
            # A remote return to a seed would contradict the two-visit bound.
            assert dest[0] == j
            forced.add(dest)
        elif initial or None in causes[j]:
            forced.add(dest)
        else:
            pairs.update((label, dest) for label in causes[j])
    pairs = {(a, b) for a, b in pairs if a not in forced and b not in forced}
    assert all(a in seeds and b not in seeds for a, b in pairs)
    return forced, pairs


def cover_size(pairs):
    """Maximum matching size equals minimum bipartite cover size."""
    graph = defaultdict(set)
    for a, b in pairs:
        graph[a].add(b)
    mate = {}

    def augment(a, seen):
        for b in graph[a]:
            if b not in seen:
                seen.add(b)
                if b not in mate or augment(mate[b], seen):
                    mate[b] = a
                    return True
        return False

    return sum(augment(a, set()) for a in graph)


def subsets(items):
    for k in range(len(items) + 1):
        for chosen in combinations(items, k):
            yield set(chosen)


def small_networks():
    """All binary tables for two public inputs, shared or separate sites.

    Each site also has a private end-of-call inlet with an arbitrary bit
    update. Start at all zeros (other starts are local bit renamings).
    """
    for n in (1, 2):
        public = ((0, 'a'), (n - 1, 'b'))
        private = tuple((j, 'x') for j in range(n))
        choices = tuple(product((0, 1), (None,) + public + private))
        for values in product(choices, repeat=4):
            rows = dict(zip(product(public, range(2)), values))
            for updates in product((0, 1), repeat=2 * n):
                rows.update(zip(product(private, range(2)), ((b, None) for b in updates)))
                net = Network(2, (0,) * n, public, rows)
                if two_visits(net):
                    yield net


def random_networks(count):
    """Generate larger valid networks with independently chosen initial bits."""
    rng = Random(SEED)
    for _ in range(count):
        n = rng.randint(2, 6)
        public = tuple((j, str(i)) for j in range(n) for i in range(rng.randint(1, 2)))
        private = tuple((j, 'x') for j in range(n))
        start = tuple(rng.randrange(2) for _ in range(n))
        terminal = {key for key in product(public, range(2)) if rng.random() < 0.48}
        terminal.update(product(private, range(2)))
        remote = [p for p in public + private if all((p, b) in terminal for b in (0, 1))]
        rows = {key: (rng.randrange(2), None) for key in sorted(terminal)}
        for p, b in product(public, range(2)):
            if (p, b) in terminal:
                continue
            after = rng.randrange(2)
            options = remote + [q for q in public if q[0] == p[0] and (q, after) in terminal]
            if (p, 1 - b) in terminal and rng.random() < 0.38:
                rows[p, b] = (1 - b, p)
            else:
                rows[p, b] = (after, rng.choice(options))
        yield Network(2, start, public, rows)


def check_binary(networks, name):
    tables = masks = nontrivial = max_matching = 0
    for net in networks:
        forced, pairs = binary_clauses(net)
        matching = cover_size(pairs)
        max_matching = max(max_matching, matching)
        nontrivial += bool(pairs)
        optimum = len(net.public) + 1
        for mask in subsets(net.public):
            prediction = forced <= mask and all(a in mask or b in mask for a, b in pairs)
            observed = safe(net, mask)
            assert observed == prediction, (net, mask, forced, pairs)
            if observed:
                optimum = min(optimum, len(mask))
            masks += 1
        assert optimum == len(forced) + matching, (net, forced, pairs, optimum)
        tables += 1
    print(f'{name}: {tables:,} networks, {masks:,} masks, '
          f'{nontrivial:,} networks with residual pairs, maximum matching {max_matching}')


def check_bipartite():
    """Realize every 3-by-3 bipartite vertex-cover problem using binary sites.

    Opening left input a allows a self-return setting its bit. From there
    each incident control can set a right bit by a private remote call. A
    right bit of one lets q return to b. No other input can be a stop.
    """
    graphs = masks = 0
    left = tuple((i, 'a') for i in range(3))
    right = tuple((j, 'b') for j in range(3, 6))
    for edges in subsets(tuple(product(left, right))):
        public = list(left + right)
        rows = {}
        for a in left:
            rows[a, 0] = (1, a)
            rows[a, 1] = (0, None)
        for b in right:
            q, x = (b[0], 'q'), (b[0], 'x')
            public.append(q)
            rows[q, 0] = (0, None)
            rows[q, 1] = (1, b)
            for bit in (0, 1):
                rows[b, bit] = (bit, None)
                rows[x, bit] = (1, None)
        for a, b in sorted(edges):
            control = (a[0], 'c' + str(b[0]))
            public.append(control)
            rows[control, 0] = (0, None)
            rows[control, 1] = (1, (b[0], 'x'))
        net = Network(2, (0,) * 6, tuple(public), rows)
        forced, pairs = binary_clauses(net)
        assert not forced and pairs == edges
        optimum = 6
        for mask in subsets(left + right):
            prediction = all(a in mask or b in mask for a, b in edges)
            assert safe(net, mask) == prediction, (edges, mask)
            if prediction:
                optimum = min(optimum, len(mask))
            masks += 1
        assert cover_size(pairs) == optimum
        graphs += 1
    print(f'Binary bipartite: {graphs:,} graphs, {masks:,} projected masks')


def vertex_cover_network(n, edges):
    """One copy of a fixed three-state site per vertex, varying only wires."""
    idle, armed, targeted = range(3)
    outgoing = [[] for _ in range(n)]
    for u, v in edges:
        outgoing[u].append(v)
    entries = ('p', 'q', 'c0', 'c1', 'c2')
    public = tuple(product(range(n), entries))
    rows = {}
    for j in range(n):
        assert len(outgoing[j]) <= 3
        p, q, x = (j, 'p'), (j, 'q'), (j, 'x')
        for state in range(3):
            for entry in entries:
                rows[(j, entry), state] = (state, None)
            rows[x, state] = (targeted, None)
        rows[p, idle] = (armed, p)
        rows[p, armed] = (idle, None)
        rows[q, targeted] = (targeted, p)
        for i in range(3):
            dest = (outgoing[j][i], 'x') if i < len(outgoing[j]) else None
            rows[(j, 'c' + str(i)), armed] = (idle, dest)
    return Network(3, (idle,) * n, public, rows)


def check_ternary():
    graphs = masks = 0
    for n in range(1, 6):
        for edges in subsets(tuple(combinations(range(n), 2))):
            if any(sum(j in e for e in edges) > 3 for j in range(n)):
                continue
            # Every orientation through four vertices. Increasing order at five.
            for flips in product((False, True) if n < 5 else (False,), repeat=len(edges)):
                oriented = [e[::-1] if flip else e for e, flip in zip(sorted(edges), flips)]
                net = vertex_cover_network(n, oriented)
                assert two_visits(net)
                graphs += 1
                for cover in subsets(range(n)):
                    mask = {(j, 'p') for j in cover}
                    prediction = all(u in cover or v in cover for u, v in edges)
                    # Every return is to p. Masks on the other ports are immaterial.
                    assert safe(net, mask) == prediction, (n, oriented, cover)
                    masks += 1
    print(f'Ternary vertex cover: {graphs:,} oriented graphs, {masks:,} projected masks')


if __name__ == '__main__':
    if not __debug__:
        raise SystemExit('Run with assertions enabled, without -O.')
    check_binary(small_networks(), 'Exhaustive binary')
    check_binary(random_networks(1500), f'Generated binary (seed {SEED})')
    check_bipartite()
    check_ternary()
    print('All comparisons agree.')
