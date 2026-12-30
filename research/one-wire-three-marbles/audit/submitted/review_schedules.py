"""Independent cycle checks of the guarded pair using check_monitor's wiring.

Run with Python 3 alongside check_monitor.py. The sample is deterministic.
The graph builder is shared with the paper. The logical simulator and cycle
test are separate. Each graph is explored fully, including delayed sorters.
"""

from collections import Counter
from itertools import product
from random import Random

from check_monitor import OUT, Track


def cyclic(graph, omit=None):
    """Kahn elimination after optionally deleting all turns of one marble."""
    degree = [0] * len(graph)
    for edges in graph:
        for target, marble in edges:
            if marble != omit:
                degree[target] += 1
    queue = [i for i, d in enumerate(degree) if d == 0]
    for i in queue:
        for target, marble in graph[i]:
            if marble != omit:
                degree[target] -= 1
                if degree[target] == 0:
                    queue.append(target)
    return len(queue) < len(graph)


def address(i):
    # -1 exits. S_i has address 2i and T_i has address 2i+1.
    return OUT if i < 0 else "s" + str(i // 2) + "T" * (i % 2)


def logical_divergence(pos, bits, successor):
    seen = set()
    while pos >= 0:
        if (pos, bits) in seen:
            return True
        seen.add((pos, bits))
        i, blind = divmod(pos, 2)
        branch = 2 if blind else (bits >> i) & 1
        pos = successor[3 * i + branch]
        bits ^= 1 << i
    return False


def test(n, pos, bits, successor, stats):
    """Compare the physical graph with deterministic logical execution."""
    track = Track()
    for i in range(n):
        targets = [address(j) for j in successor[3 * i : 3 * i + 3]]
        track.switch(address(2 * i), *targets, (bits >> i) & 1)
    states, graph = track.graph(address(pos), with_witness=False)
    case = n, pos, bits, successor
    assert cyclic(graph) == logical_divergence(pos, bits, successor), case
    # Every original state is reachable, so a cycle anywhere in either
    # restricted graph would give a reachable solo infinite suffix.
    assert not cyclic(graph, 0) and not cyclic(graph, 1), case
    dead = [p for (_, p), edges in zip(states, graph) if not edges]
    assert dead and all(p == (OUT, OUT) for p in dead), case
    stats["graphs"] += 1
    stats["states"] += len(graph)
    stats["edges"] += sum(map(len, graph))


def main():
    if not __debug__:
        raise RuntimeError("Run without -O to enable assertions.")
    seed = 913
    rng = Random(seed)
    total = Counter()
    print("Seed", seed)
    for n in (1, 2, 4):
        stats = Counter()
        if n == 1:
            for p, b, targets in product(range(2), range(2), product(range(-1, 2), repeat=3)):
                test(n, p, b, targets, stats)
        else:
            for _ in range(1500):
                p = rng.randrange(2 * n)
                b = rng.randrange(1 << n)
                targets = [rng.randrange(-1, 2 * n) for _ in range(3 * n)]
                test(n, p, b, targets, stats)
        print(n, "switches", dict(stats))
        total.update(stats)
    assert total == {"graphs": 3108, "states": 871780, "edges": 1506400}, total
    print("Total", dict(total))


if __name__ == "__main__":
    main()
