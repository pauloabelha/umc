#!/usr/bin/env python3
"""Check shortest rejecting words in the UMC selective protection model.

Run with Python 3.10 or later, using only the standard library:
    python3 witness_bounds.py
    python3 witness_bounds.py --limit 30

The two input names are x and p. Every row of the primitive table returns
a destination port and a retained store. Output tags wire directly to the
port of the same name. A completed call ends at terminal z or y. A total
primitive table may still have a nonterminating call.

We enumerate actual paths up to the first repeated (port, store) pair.
The comparison of languages then uses exact breadth-first search with no
cutoff on word length. Distances count observed letters, not primitive visits.
These finite tests supplement the mathematical arguments for arbitrary sizes.
"""

from argparse import ArgumentParser
from collections import Counter, deque
from itertools import product

INPUTS = ("x", "p")
Letter = tuple[str, str]
Table = list[dict[str, tuple[str, int]]]
Strict = list[dict[Letter, int]]
Ordinary = list[set[tuple[Letter, int]]]


def require(condition: bool, detail: object) -> None:
    """Keep all checks active even under python -O."""
    if not condition:
        raise AssertionError(detail)


def terminating_table(N: int, q: int) -> Table:
    """N stores, q strict residuals, and at most two visits per call.

    Input x advances along a path ending in a cycle of length q.
    Input p always completes by resetting to 0, except in the q=1 case
    where the exceptional p routes to x. In both cases only state N-1
    admits an interrupted traversal.
    """
    require(1 <= q <= N, (N, q))
    table = []
    for s in range(N):
        successor = s + 1 if s < N - 1 else N - q
        output = "y" if q > 1 and s % q == (N - 2) % q else "z"
        p_row = ("z", 0)
        if s == N - 1:
            p_row = ("p", N - q) if q > 1 else ("x", 0)
        table.append({"x": (output, successor), "p": p_row})
    return table


def partial_table(n: int) -> Table:
    """N=2n+1 stores. The B cycle has n states and the A cycle has n+1.

    Number B_i by i and A_i by n+i. Only the p return from B_0 to A_0
    changes a store without completing. Some p calls loop forever.
    """
    require(n >= 2, n)
    table = []
    for s in range(2 * n + 1):
        successor = (s + 1) % n if s < n else n + (s - n + 1) % (n + 1)
        if s == 0:
            p_row = ("p", n)
        elif s == n - 1 or s > n:
            p_row = ("p", s)
        else:
            p_row = ("z", 0)
        table.append({"x": ("z", successor), "p": p_row})
    return table


def observations(table: Table, terminals: tuple[str, ...], mask=frozenset()):
    """Compute the strict and ordinary relations and lengths of completed calls.

    A protected inlet is still available to start a traversal. It ceases
    to be a genuine stopping place on a return. Inert loops remain legal.
    """
    strict: Strict = []
    ordinary: Ordinary = []
    lengths = []
    for s in range(len(table)):
        calls = {(b, b): s for b in INPUTS + terminals}
        visible = set(calls.items())
        for entry in INPUTS:
            seen = set()
            port, t = entry, s
            while (port, t) not in seen:
                seen.add((port, t))
                port, t = table[t][port]
                # Record the final positive return even if it closes a cycle.
                if port not in mask:
                    visible.add(((entry, port), t))
                if port in terminals:
                    calls[entry, port] = t
                    lengths.append(len(seen))
                    break
        strict.append(calls)
        ordinary.append(visible)
    return strict, ordinary, lengths


def residual_count(strict: Strict) -> int:
    """Refine by defined letters and successor classes until stable.

    All live states accept. A missing letter has an implicit rejecting
    successor. Idle self-loops can be omitted from the signatures.
    """
    rows = [sorted((a, t) for a, t in row.items() if a[0] != a[1])
            for row in strict]
    classes = [0] * len(rows)
    while True:
        index = {}
        refined = []
        for row in rows:
            signature = tuple((a, classes[t]) for a, t in row)
            refined.append(index.setdefault(signature, len(index)))
        if refined == classes:
            return len(index)
        classes = refined


def shortest(strict: Strict, ordinary: Ordinary, start: int = 0) -> int | None:
    """Shortest word accepted only by ordinary traversal, or None if safe."""
    queue = deque([(start, start, 0)])
    seen = {(start, start)}
    while queue:
        actual, monitor, length = queue.popleft()
        for letter, t in ordinary[actual]:
            u = strict[monitor].get(letter)
            if u is None:
                return length + 1
            if (t, u) not in seen:
                seen.add((t, u))
                queue.append((t, u, length + 1))
    return None


def check_families(limit: int) -> None:
    total = 0
    for N in range(1, limit + 1):
        for q in range(1, N + 1):
            terminals = ("z",) if q == 1 else ("z", "y")
            table = terminating_table(N, q)
            strict, ordinary, lengths = observations(table, terminals)
            require(len(lengths) == 2 * N and max(lengths) <= 2, (N, q, lengths))
            measured_q = residual_count(strict)
            require(measured_q == q, (N, q, measured_q))
            distance = shortest(strict, ordinary)
            require(distance == N + q - 1, (N, q, distance))
            total += 1
    print(f"All calls complete: {total:,} pairs with 1 <= q <= N <= {limit}. "
          "Every measured q and distance N+q-1 matched.")

    for n in range(2, limit + 1):
        table = partial_table(n)
        strict, ordinary, lengths = observations(table, ("z",))
        require(len(lengths) < 2 * len(table), ("expected divergence", n))
        distance = shortest(strict, ordinary)
        require(distance == n * n + 1, (n, distance))
    print(f"Some calls diverge: {limit-1:,} cases with 2 <= n <= {limit}. "
          "Every distance n^2+1 matched for N=2n+1.")


def check_small_tables() -> None:
    """All two-store, two-input, two-terminal total primitive tables."""
    terminals = ("z", "y")
    choices = tuple(product(INPUTS + terminals, range(2)))
    masks = [frozenset(), {"x"}, {"p"}, set(INPUTS)]
    triples = completing = 0
    uniform_minima = Counter()
    maxima = Counter()
    for rows in product(choices, repeat=4):
        table = [{"x": rows[2 * s], "p": rows[2 * s + 1]} for s in range(2)]
        strict, _, lengths = observations(table, terminals)
        total = len(lengths) == 4
        completing += int(total)
        q = residual_count(strict)
        good = []
        for mask in masks:
            same, ordinary, _ = observations(table, terminals, mask)
            require(same == strict, (rows, mask))
            distances = [shortest(strict, ordinary, s) for s in range(2)]
            triples += len(distances)
            if distances == [None, None]:
                good.append(len(mask))
            for distance in distances:
                if distance is None:
                    continue
                require(distance <= 4, (rows, mask, distance))
                if total:
                    require(distance <= 2 + q - 1, (rows, mask, q, distance))
                    maxima[q] = max(maxima[q], distance)
        require(good, ("full protection failed", rows))
        uniform_minima[min(good)] += 1
    require(triples == 32768 and completing == 2048, (triples, completing))
    require(uniform_minima == {0: 1024, 1: 2192, 2: 880}, uniform_minima)
    require(maxima == {1: 2, 2: 3}, maxima)
    print(f"Two-store screen: {triples:,} table-mask-start triples, "
          f"{completing:,} of 4,096 tables with all calls complete.")
    print("Uniform minima by size 0, 1, 2: 1,024 / 2,192 / 880.")
    print("Maximum shortest distances when all calls complete: q=1 gives 2, "
          "q=2 gives 3.")


def main() -> None:
    parser = ArgumentParser(description="Check the UMC witness length examples.")
    parser.add_argument("--limit", type=int, default=100,
                        help="maximum N for terminating examples and n for "
                             "partial examples (default 100)")
    args = parser.parse_args()
    if args.limit < 2:
        parser.error("--limit must be at least 2")
    check_families(args.limit)
    check_small_tables()


if __name__ == "__main__":
    main()
