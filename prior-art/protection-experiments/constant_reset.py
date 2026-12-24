#!/usr/bin/env python3
"""Finite checks for entrance protection when every completed call resets.

Run with Python 3.10 or later. No dependencies or input files are required.
The source is vertex 0 and the target is vertex n-1. Graph labels are
0,...,k-1. A table also has a fresh public control c(p) = k+p for each p.

One store holds the entire state of a single site. An output names either
the sole terminal z or the input that receives the next visit. A protected
input remains callable, but a feedback visit ending there cannot be stopped.
The code checks the original table and uses this endpoint rule for masks.
It does not simulate the physical motion of a marble or check a Lean proof.
"""

from collections import deque
from itertools import combinations, product
from random import Random

Edge = tuple[int, int, int]  # (tail, label, head)
Graph = tuple[Edge, ...]

Z = -1
ROOT = 0


def require(condition: bool, detail: object) -> None:
    if not condition:
        raise AssertionError(detail)


class Table:
    """A sparse one-site table with a common default row (z, ROOT)."""

    def __init__(self, k: int):
        self.k = k
        self.stores = 1
        self.rows: dict[tuple[int, int], tuple[int, int]] = {}

    def control(self, p: int) -> int:
        return self.k + p

    def fresh(self) -> int:
        state = self.stores
        self.stores += 1
        return state

    def feedback(self, state: int, inlet: int, dest: int, after: int) -> None:
        require((state, inlet) not in self.rows, ("duplicate row", state, inlet))
        require(0 <= state < self.stores and 0 <= after < self.stores,
                ("unknown store", state, after))
        require(0 <= inlet < 2 * self.k and 0 <= dest < self.k,
                ("invalid inlet or non-graph feedback label", inlet, dest))
        self.rows[state, inlet] = (dest, after)

    def visit(self, state: int, inlet: int) -> tuple[int, int]:
        return self.rows.get((state, inlet), (Z, ROOT))

    def check_completions(self) -> None:
        """Run each original call from each store, including control calls."""
        for state in range(self.stores):
            for inlet in range(2 * self.k):
                dest, after = self.visit(state, inlet)
                if dest != Z:
                    dest, after = self.visit(after, dest)
                require((dest, after) == (Z, ROOT),
                        ("call failed to reset in two visits", state, inlet))

    def interruptions(self) -> list[list[tuple[int, int, int]]]:
        """Extract actual one-visit returns from the checked primitive table."""
        out: list[list[tuple[int, int, int]]] = [[] for _ in range(self.stores)]
        for (state, inlet), (dest, after) in self.rows.items():
            out[state].append((inlet, dest, after))
        return out


def shortest_bad(out: list[list[tuple[int, int, int]]], mask: int,
                 uniform: bool = False) -> int | None:
    """Return the shortest separating word length, or None for safety.

    Every strict letter is an idle loop or a call ending at z. Therefore the
    first bad letter is a return between different inputs. Before it, a
    genuine same-input return may change the store. Inert loops do nothing
    and a completed call only restarts at ROOT, which is already a start.
    """
    starts = range(len(out)) if uniform else [ROOT]
    seen = set(starts)
    queue = deque((s, 0) for s in starts)
    while queue:
        state, distance = queue.popleft()
        for inlet, dest, after in out[state]:
            if mask & (1 << dest):
                continue
            if inlet != dest:
                return distance + 1
            if after not in seen:
                seen.add(after)
                queue.append((after, distance + 1))
    return None


def reachable(edges: Graph, source: int, allowed: int) -> set[int]:
    """Direct reachability in the graph using only bits set in allowed."""
    reached = {source}
    changed = True
    while changed:
        changed = False
        for u, p, v in edges:
            if u in reached and (allowed & (1 << p)) and v not in reached:
                reached.add(v)
                changed = True
    return reached


def add_pair_mode(table: Table, n: int, edges: Graph, p: int, q: int,
                  selector: int, dead: int) -> None:
    """At selector, p has already been exposed. Test q to enter this mode."""
    free = (1 << p) | (1 << q)
    closure = [reachable(edges, u, free) for u in range(n)]
    target = n - 1
    if target in closure[0]:
        # The forbidden letter (c(q),q) completes the two-colour test.
        table.feedback(selector, table.control(q), q, dead)
        return

    # Every compressed edge consists of a free prefix, one edge of a third
    # colour r and a free suffix. Multiplicities do not affect reachability.
    outgoing = [
        sorted({(r, w) for x, r, v in edges if x in closure[u] and r not in (p, q)
                for w in closure[v]})
        for u in range(n)
    ]
    ready = [[table.fresh() for _ in row] for row in outgoing]
    between = [[table.fresh() for _ in row] for row in outgoing]

    # A second successful interruption certifies that both p and q are
    # available. They can now cycle through the choices at a graph vertex.
    table.feedback(selector, q, q, ready[0][0] if ready[0] else dead)
    for u, row in enumerate(outgoing):
        for i, (r, v) in enumerate(row):
            a = ready[u][i]
            b = between[u][i]
            table.feedback(a, p, p, b)
            table.feedback(b, q, q, ready[u][(i + 1) % len(row)])
            if v == target:
                table.feedback(a, table.control(r), r, dead)
            else:
                # Enter the last between-state of v. Its q-return reaches
                # the first ready state. Its row at r always resets, even
                # if the first edge leaving v is itself coloured r.
                table.feedback(a, r, r, between[v][-1] if between[v] else dead)


def encode(n: int, k: int, edges: Graph) -> Table:
    """Compile directed label cut to a constant-reset table.

    A surviving path using one colour enables an immediate forbidden return.
    Otherwise choose two surviving colours p < q. If they already connect
    source to target, two interruptions suffice. In every other case, the
    selected pair lets us traverse the corresponding compressed graph.

    Conversely, consider the segment since the last reset. To reach a pair
    mode, p and q must both be unprotected. Each advance uses a surviving
    compressed edge, so a forbidden return expands to a surviving graph path.
    A control never receives feedback and protecting it cannot remove a stop.
    """
    require(n >= 2 and k >= 0, ("invalid graph size", n, k))
    require(all(0 <= x < n and 0 <= y < n and 0 <= p < k for x, p, y in edges),
            ("invalid graph edge", edges))
    table = Table(k)
    dead = table.fresh()
    selectors = [table.fresh() for _ in range(k)]
    for p in range(k):
        if n - 1 in reachable(edges, 0, 1 << p):
            table.feedback(ROOT, table.control(p), p, dead)
        table.feedback(ROOT, p, p, selectors[p])
    for p, q in combinations(range(k), 2):
        add_pair_mode(table, n, edges, p, q, selectors[p], dead)
    return table


def one_bit_star(leaves: int) -> Table:
    """Labels 0 and 1,...,leaves play the roles of a and the b_i.

    The unused control c(0) can be omitted. All completed calls reset this bit.
    """
    table = Table(leaves + 1)
    on = table.fresh()
    table.feedback(ROOT, 0, 0, on)
    for b in range(1, leaves + 1):
        table.feedback(on, table.control(b), b, on)
    return table


def vertex_cover(n: int, edges: tuple[tuple[int, int], ...]) -> Table:
    """An uncovered edge u < v gives the two-letter word (u,u)(c(v),v)."""
    table = Table(n)
    selected = [table.fresh() for _ in range(n)]
    for u in range(n):
        table.feedback(ROOT, u, u, selected[u])
    for u, v in edges:
        require(0 <= u < v < n, ("expected oriented simple edge", u, v))
        table.feedback(selected[u], table.control(v), v, selected[u])
    return table


def graph_cases():
    # Exhaust all distinct edge sets up to each size limit. Include loops
    # and parallel edges with different colours. Omit edges leaving target.
    for n, k, limit in ((3, 3, 4), (4, 4, 3), (5, 5, 2)):
        universe = tuple(product(range(n - 1), range(k), range(n)))
        for size in range(limit + 1):
            for edges in combinations(universe, size):
                yield n, k, edges

    # Include literal duplicate edges and edges leaving the target.
    rng = Random(101)
    for _ in range(1000):
        n = rng.randint(2, 8)
        k = rng.randint(1, 7)
        edges = tuple((rng.randrange(n), rng.randrange(k), rng.randrange(n))
                      for _ in range(rng.randrange(20)))
        yield n, k, edges


def check_graphs() -> None:
    graphs = pairs = 0
    for n, k, edges in graph_cases():
        graphs += 1
        table = encode(n, k, edges)
        table.check_completions()
        out = table.interruptions()
        labels = (1 << k) - 1
        controls = labels << k
        for mask in range(1 << k):
            pairs += 1
            survives = n - 1 in reachable(edges, 0, labels ^ mask)
            distance = shortest_bad(out, mask)
            require(survives == (distance is not None),
                    ("cut mismatch", n, k, edges, mask, distance))
            require(distance == shortest_bad(out, mask | controls),
                    ("control effect", n, k, edges, mask))
    print(f"Label cut         {graphs:,} graphs, {pairs:,} graph/label-mask pairs")
    print(f"                  {2 * pairs:,} checks with no controls or all controls protected")


def check_stars() -> None:
    cases = 0
    for leaves in range(1, 8):
        table = one_bit_star(leaves)
        table.check_completions()
        out = table.interruptions()
        all_b = (1 << table.k) - 2
        for mask in range(1 << (2 * table.k)):
            cases += 1
            exposed_b = (mask & all_b) != all_b
            fixed_bad = (mask & 1) == 0 and exposed_b
            require(shortest_bad(out, mask) == (2 if fixed_bad else None),
                    ("star fixed", leaves, mask))
            require(shortest_bad(out, mask, uniform=True) == (1 if exposed_b else None),
                    ("star uniform", leaves, mask))
    print(f"One-bit gap       7 stars, {cases:,} table/mask pairs, both quantifiers")


def check_covers() -> None:
    graphs = cases = 0
    for n in range(1, 5):
        possible = tuple(combinations(range(n), 2))
        for bits in range(1 << len(possible)):
            edges = tuple(edge for i, edge in enumerate(possible) if bits & (1 << i))
            graphs += 1
            table = vertex_cover(n, edges)
            table.check_completions()
            out = table.interruptions()
            for mask in range(1 << (2 * n)):
                cases += 1
                uncovered = any(not mask & ((1 << u) | (1 << v)) for u, v in edges)
                require(shortest_bad(out, mask) == (2 if uncovered else None),
                        ("vertex cover", n, edges, mask))
                exposed = any(not mask & (1 << v) for _, v in edges)
                require(shortest_bad(out, mask, uniform=True) == (1 if exposed else None),
                        ("vertex cover uniform", n, edges, mask))
    print(f"Vertex cover      {graphs:,} simple graphs, {cases:,} table/mask pairs, both quantifiers")


if __name__ == "__main__":
    check_stars()
    check_covers()
    check_graphs()
    print("All comparisons passed.")
