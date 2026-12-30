"""Finite checks for the 2-D proof attempts. Python 3.10+, standard library.

No clipping, torus or sink at a finite boundary. An event limit raises an
exception, never a verdict. Directions in each output tuple may repeat.
"""
from collections import Counter, deque
from itertools import product


E, W, N, S = (1, 0), (-1, 0), (0, 1), (0, -1)
ORIGIN = (0, 0)


def add(x, step):
    return x[0] + step[0], x[1] + step[1]


def run(law, stock, lifo=False, limit=100_000):
    queue = deque(p for p, n in stock.items() for _ in range(n))
    hits = Counter()
    for _ in range(limit):
        if not queue:
            return hits
        x = queue.pop() if lifo else queue.popleft()
        for move in law(x, hits[x]):
            queue.append(add(x, move))
        hits[x] += 1
    raise RuntimeError("inconclusive contact limit")


def matching(x, axis):
    if axis == 0:
        return W if x[0] % 2 else E
    return S if x[1] % 2 else N


def directed(x, k):
    # Two reciprocal matchings, then four split or doubled packets.
    if k % 2 == 0:
        return ()
    j = (k // 2) % 6
    return (matching(x, j),) * 2 if j < 2 else ((E, N), (E, S), (S, W), (E, E))[j - 2]


def check_pops(stock, transient):
    # Optionally discard the first two packets forever after using them.
    def original(x, k):
        return directed(x, 4 + (k - 4) % 8 if transient and k >= 4 else k)

    old = run(original, stock)
    assert old == run(original, stock, True)
    assert sum(n % 2 for n in old.values()) == sum(stock.values())
    baseline = old.copy()
    exc = set(stock) | {x for x in old if old[x] % 2}
    frozen = []
    pops = [0, 0]
    for axis in (0, 1):
        # Freeze every translate meeting the pre-existing exceptional set.
        exc |= {add(x, matching(x, axis)) for x in exc}
        frozen.append(exc.copy())
        expected = old.copy()
        for x in old:
            if x in exc:
                continue
            y = add(x, matching(x, axis))
            assert y not in exc and add(y, matching(y, axis)) == x
            assert old[x] >= 2 and old[y] >= 2
            assert old[x] > 2 or old[y] > 2
            expected[x] -= 2
            pops[axis] += x < y

        def advanced(x, k):
            return original(x, k + 2 * sum(x not in group for group in frozen))

        old = run(advanced, stock)
        assert old == +expected
        assert all(old[x] % 2 == 0 or x in exc for x in old)

    # At phase two lossless activity forces east and north up to E.
    for x in old:
        for d in (E, N):
            y = x
            for _ in range(len(old) + 1):
                if y in exc:
                    break
                assert old[y] >= 2 and old[add(y, d)] > 0
                y = add(y, d)
            else:
                raise AssertionError("missing exceptional endpoint")
    assert {x[1] for x in old} <= {x[1] for x in exc}
    assert all(any(abs(x[0]-y[0]) + abs(x[1]-y[1]) <= 2 for y in old)
               for x in baseline)
    return pops


def test_drift():
    cell = list(product(range(2), repeat=2))
    increments = [d for x in cell for k in range(12) for d in directed(x, k)]
    assert tuple(map(sum, zip(*increments))) == (12, -4)
    for x in cell:
        assert all(sum(len(directed(x, j)) for j in range(k)) <= k for k in range(25))
    for transient in (False, True):
        totals = [0, 0]
        trials = 0
        for counts in product(range(5), repeat=4):
            stock = {x: n for x, n in zip(cell, counts) if n}
            result = check_pops(stock, transient)
            totals = [a+b for a, b in zip(totals, result)]
            trials += 1
        for x in cell:
            for n in (20, 35, 64, 100):
                result = check_pops({x: n}, transient)
                totals = [a+b for a, b in zip(totals, result)]
                trials += 1
        assert min(totals) > 0
        print("phase subtraction", "transient" if transient else "recurrent",
              trials, "stocks, nonempty pair subtractions", totals)


def test_drifting_escape():
    # First two headings are a reciprocal matching, then east at both sites.
    # The remaining packets give positive means to all four directions.
    def law(x, k):
        if k % 2 == 0:
            return ()
        j = k // 2 % 4
        return ((matching(x, 0),) * 2, (E, E), (N, E), (S, W))[j]

    assert run(law, {ORIGIN: 1}) == Counter({ORIGIN: 1})
    for x in (ORIGIN, E):
        assert all(sum(len(law(x, j)) for j in range(k)) <= k for k in range(9))
        assert {d for j in range(8) for d in law(x, j)} == {N, S, E, W}
    moves = [d for x in (ORIGIN, E) for k in range(8) for d in law(x, k)]
    assert tuple(map(sum, zip(*moves))) == (4, 0)
    # Check one exact induction step without removing the onward queue.
    queue, seen = deque([ORIGIN, ORIGIN]), Counter()
    for _ in range(8):
        x = queue.popleft()
        assert x in (ORIGIN, E)
        queue.extend(add(x, d) for d in law(x, seen[x]))
        seen[x] += 1
    assert seen == {ORIGIN: 4, E: 4} and list(queue) == [(2, 0), (2, 0)]
    print("positive drift: 1 stops, 2 regenerate on a fresh translated pair in 8 contacts")


def test_zero_drift():
    def law(x, k):
        dirs = (W, E, S, N) if sum(x) % 2 else (E, W, N, S)
        return (dirs[(k // 2) % 4],) * 2 if k % 2 else ()
    for x in product(range(2), repeat=2):
        assert [law(x, k) for k in range(8)] == [law(x, k + 8) for k in range(8)]
        for j in range(4):
            step, other = law(x, 2*j+1)
            assert step == other
            y = add(x, step)
            assert all(add(y, m) == x for m in law(y, 2*j+1))
    assert run(law, {ORIGIN: 1}) == Counter({ORIGIN: 1})
    # Inductive divergence certificate: two chips always leave as one pair.
    for parity in range(2):
        for j in range(4):
            assert law((parity, 0), 2*j) == ()
            a, b = law((parity, 0), 2*j+1)
            assert a == b
    print("zero drift: four reciprocal phases repeat, singleton stops, pair invariant checked")


def test_grid():
    def packet(d, r, outputs=(E, W, N, S)):
        return lambda x, k: outputs if (k+r+1) % d == 0 else ()

    for period, outputs in ((3, (E, W, N, S)), (4, (E, W, N, S)),
                            (5, (E, W, N, S)), (5, (E, E, W, N, S))):
        early, late = packet(period, period-1, outputs), packet(period, 0, outputs)
        assert run(late, {ORIGIN: 1}) == Counter({ORIGIN: 1})
        # First-contact replication along an infinite east ray.
        assert E in early(ORIGIN, 0) and E in early(E, 0)
    print("same means, opposite one-chip outcomes: subcritical, critical, supercritical, drift")

    def two_waves(x, k):
        px, py = ((a + 2) % 5 - 2 for a in x)
        dist = abs(px) + abs(py)
        d = 4 if dist == 0 else 5
        return packet(d, d-1 if dist <= 1 else 0)(x, k)
    u = run(two_waves, {ORIGIN: 1})
    assert u[ORIGIN] == 5 and all(u[x] == 2 for x in (E, W, N, S))
    assert sum(u.values()) == 25

    gaps = set()
    for gap in range(3, 67):
        u = run(packet(5, 0), {ORIGIN: 5, (0, gap): 5})
        cut = {x[1]: count for x, count in u.items() if x[0] == 1}
        assert cut == {0: 1, gap: 1}
        gaps.add(max(cut) - min(cut))
    print("two-wave fixture: 25 contacts. Incomparable translated cuts:", len(gaps))

    peak = 0
    for n in range(1, 97):
        u = run(packet(4, 0), {ORIGIN: n})
        for x, count in u.items():
            for step in (E, N, S, W):
                jump = abs(count-u[add(x, step)])
                peak = max(peak, jump)
                # h=4, high deficit <1; C=n+3, predecessor weight 1/4.
                assert jump <= 4*(4+n+3)
    print("critical gradients: 96 stocks, maximum adjacent contact difference", peak)


def test_preloads():
    for d in (2, 3, 8, 32):
        # A seeded persistent unary count divider and an unseeded one.
        def gate(x, k):
            return (E,) if x == ORIGIN and (k+1) % d == 0 else ()
        for n in range(3*d+1):
            assert run(gate, {ORIGIN: n+d-1})[E] == (n+d-1)//d
            assert run(gate, {ORIGIN: n})[E] == n//d
            assert n//d + ((n % d) != 0) == (n+d-1)//d

    # One extra message at B_0 switches the response from 0 to n.
    # Rows A, B, C and D repeat, with D a passive observed sink.
    def gate4(x, k):
        t = x[1] % 4
        if t == 0:
            return (N,) if k == 0 else (E,)
        if t == 1:
            return (E, N, N) if k == 1 else ()
        if t == 2 and k > 0:
            return W, N
        return ()

    for n in range(97):
        off = run(gate4, {ORIGIN: n})
        assert not any(y == 3 for x, y in off)
        assert sum(off.values()) == n*(n+1)//2 + n
        stock = {ORIGIN: n, N: 1}
        u = run(gate4, stock)
        assert u == run(gate4, stock, True)
        assert sum(u.values()) == n*(n+1)//2 + (2*n+1) + (n+1)**2 - 1 + n*n
        assert all(u[j, 3] == max(0, n-abs(j)) for j in range(-n-1, n+2))
        assert u[0, 3] == n and u[1, 3] == max(0, n-1)
        assert all(0 <= y <= 3 for x, y in u)
        for j in range(-n-1, n+2):
            assert u[j, 2] == (max(0, n+1-abs(j)) if j < n else 0)
    print("divider offsets: 4 moduli. One-chip gate: 97 inputs × 2 settings, both schedules when on")


def test_crossings():
    total = disjoint = 0
    for a, b in ((1, 1), (1, 2), (2, 2), (3, 2)):
        def pos(x, y):
            return x % a * b + y % b

        cell = list(product(range(a), range(b)))
        slides = [([pos(x+i, y+j-1) for x, y in cell],
                   [pos(x+i-1, y+j) for x, y in cell]) for i, j in cell]
        paths = Counter()
        for length in range(1, 5):
            for moves in product((E, W, N, S), repeat=length):
                dx, dy = map(sum, zip(*moves))
                if dx % a or dy % b or not (dx or dy):
                    continue
                for x, y in cell:
                    h, v, vertices = [0]*(a*b), [0]*(a*b), set()
                    for i, j in moves:
                        vertices.add(pos(x, y))
                        h[pos(x+min(i, 0), y)] += i
                        v[pos(x, y+min(j, 0))] += j
                        x, y = x+i, y+j
                    assert (sum(h), sum(v)) == (dx, dy)
                    paths[tuple(h), tuple(v), frozenset(vertices)] += 1
        # Walks with the same two currents and same support give identical tests.
        for (h, v, left), ca in paths.items():
            for (g, w, right), cb in paths.items():
                total += ca*cb
                det = sum(h)*sum(w) - sum(v)*sum(g)
                if left.isdisjoint(right):
                    assert det == 0
                    disjoint += ca*cb
                for i, j in slides:
                    cross = sum(g[k]*v[i[k]]-w[k]*h[j[k]] for k in right)
                    assert cross*a*b == -det
    assert disjoint > 0
    print("torus crossing identity:", total, "ordered pairs including", disjoint, "disjoint")


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Run without -O")
    test_drift()
    test_drifting_escape()
    test_zero_drift()
    test_grid()
    test_preloads()
    test_crossings()
    print("All finite checks passed.")
