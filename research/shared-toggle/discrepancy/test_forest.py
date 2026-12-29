"""Independent score tests and replay of the FUN appendix certificates."""

from fractions import Fraction
from itertools import product
from random import Random
import unittest

from forest import analyse


def connected(rows):
    for p in range(len(rows)):
        seen, todo = {p}, [p]
        while todo:
            for q in rows[todo.pop()]:
                if q not in seen:
                    seen.add(q)
                    todo.append(q)
        if len(seen) != len(rows):
            return False
    return True


def has_potential(table):
    """Solve g = rate + phi(next) - phi(current) with exact rationals.

    A unary cycle determines each rate. Then one path to every state
    fixes phi up to a constant, so disagreement rules out any solution.
    """
    rates = []
    for a in range(len(table[0])):
        q, total, first = 0, 0, {}
        while q not in first:
            first[q] = len(first), total
            q, score = table[q][a]
            total += score
        time, before = first[q]
        rates.append(Fraction(total - before, len(first) - time))

    phi, todo = {0: Fraction(0)}, [0]
    while todo:
        p = todo.pop()
        for a, (q, score) in enumerate(table[p]):
            value = phi[p] + score - rates[a]
            if q not in phi:
                phi[q] = value
                todo.append(q)
            elif phi[q] != value:
                return False
    return True


def binary_optimum(table, start, limit):
    """Exhaust all binary count vectors up to limit.

    Each layer fixes length. Within a layer keep both score extremes
    for each (number of ones, end state), without assuming a potential.
    """
    best = 0
    layer = [{start: (0, 0)}]
    for _ in range(limit):
        nxt = [{} for _ in range(len(layer) + 1)]
        for ones, cell in enumerate(layer):
            for p, (lo, hi) in cell.items():
                for a, (q, g) in enumerate(table[p]):
                    dest = nxt[ones + a]
                    if q in dest:
                        x, y = dest[q]
                        dest[q] = min(lo + g, x), max(hi + g, y)
                    else:
                        dest[q] = lo + g, hi + g
        layer = nxt
        for cell in layer:
            best = max(best, max(y for _, y in cell.values()) - min(x for x, _ in cell.values()))
    return best


def run(table, state, word):
    score = 0
    for a in word:
        state, g = table[state][a]
        score += g
    return state, score


class ForestTests(unittest.TestCase):
    def check_pair(self, table, start, x, y, gap, returning):
        self.assertEqual(sorted(x), sorted(y))
        p, a = run(table, start, x)
        q, b = run(table, start, y)
        self.assertEqual(a - b, gap)
        if returning:
            self.assertEqual((p, q), (start, start))
            self.assertGreater(gap, 0)

    def check_table(self, table, start, bounded):
        n, k = len(table), len(table[0])
        result = analyse(table, start)
        self.assertEqual(result.unbounded, not bounded, (table, start))
        self.assertLessEqual(result.inspected, n * k * (k - 1) // 2 + (n - 1) * k)
        self.assertLessEqual(len(result.left), n * (3 * n - 1))
        self.check_pair(table, start, result.left, result.right, result.gap, result.unbounded)
        return result

    def test_switch(self):
        table = [[(1, 1), (1, 0)], [(0, 0), (0, 0)]]
        cert = self.check_table(table, 0, False)
        self.assertEqual((cert.left, cert.right, cert.gap), ((0, 1), (1, 0), 1))

    def test_delay(self):
        table = [[(0, q), (1, q)] for q in range(2)]
        self.assertEqual(self.check_table(table, 0, True).gap, 1)

    def test_unreachable_combinations(self):
        # Each letter changes parity. Even and odd endpoints can never
        # be compared, so the global potential range 103 is too large.
        phi = [0, 100, 1, 103]
        table = [[(q, 200 + phi[q] - phi[p]) for q in ((p + 1) % 4, 3 if p == 0 else (p + 1) % 4)]
                 for p in range(4)]
        self.assertEqual(self.check_table(table, 0, True).gap, 3)

    def test_suffix(self):
        # The first three swaps pass. A common suffix reveals the gap.
        table = [[(0, 0), (1, 0)], [(0, 0), (2, 0)], [(1, 0), (0, 1)]]
        self.assertGreater(self.check_table(table, 0, False).inspected, 3)

    def test_degenerate(self):
        self.assertEqual(self.check_table([[]], 0, True).gap, 0)
        self.assertEqual(self.check_table([[(1, 1)], [(0, 0)]], 1, True).gap, 0)

    def test_reject_invalid(self):
        for table in ([], [[(1, 0)]], [[(0, -1)]], [[(1, 0)], []],
                      [[(0, 0)], [(0, 0)]], [[(1, 0)], [(1, 0)]]):
            with self.assertRaises(ValueError):
                analyse(table)
        with self.assertRaises(ValueError):
            analyse([[]], -1)

    def test_cerny(self):
        for n in range(2, 31):
            table = [[((q + 1) % n, 0), (0, 1) if q == n - 1 else (q, 0)] for q in range(n)]
            cert = self.check_table(table, 0, False)
            self.assertGreaterEqual(len(cert.left), n * n)
            x = ((0,) * (n - 1) + (1,)) * n
            y = (1,) * n + (0,) * (n * (n - 1))
            self.check_pair(table, 0, x, y, n, True)

    def test_quadratic_bounded(self):
        for k in range(2, 16):
            n = 4 * k
            height = [min(q, n - q) for q in range(n)]
            table = []
            for p in range(n):
                q = (p + 1) % n
                table.append([(q, (1 + height[q] - height[p]) // 2), (2, 1) if p == 0 else (p, 0)])
            cert = self.check_table(table, 0, True)
            self.assertEqual(cert.gap, k)
            self.assertGreaterEqual(len(cert.left), k * (n - 3))
            x = ((1,) + (0,) * (n - 2)) * k
            y = (0,) + (1,) * k + (0,) * (k * (n - 2) - 1)
            self.check_pair(table, 0, x[:-2*k], y[:-2*k], k, False)

    def test_seeded(self):
        rng = Random(1729)
        count = 0
        for n in range(4, 20):
            for i in range(138):
                k = rng.randrange(2, 7)
                phi = [rng.randrange(100) for _ in range(n)]
                table = []
                for p in range(n):
                    row = []
                    for a in range(k):
                        q = (p + 1) % n if a == 0 else rng.randrange(n)
                        if i % 2 == 0:
                            # A cycle and a reset can attain every endpoint
                            # pair by varying how many steps follow the reset.
                            if a == 1:
                                q = 0
                            g = 100 + a + phi[q] - phi[p]
                        else:
                            g = rng.randrange(1000)
                        row.append((q, g))
                    table.append(row)
                cert = self.check_table(table, rng.randrange(n), has_potential(table))
                if i % 2 == 0:
                    self.assertEqual(cert.gap, max(phi) - min(phi))
                count += 1
        self.assertEqual(count, 2208)

    def test_exhaustive(self):
        bounded = unbounded = 0
        for n in range(1, 4):
            for targets in product(range(n), repeat=2 * n):
                if not connected([targets[i:i+2] for i in range(0, 2 * n, 2)]):
                    continue
                for scores in product((0, 1), repeat=2 * n):
                    transitions = list(zip(targets, scores))
                    table = [transitions[i:i+2] for i in range(0, 2 * n, 2)]
                    finite = has_potential(table)
                    for start in range(n):
                        cert = self.check_table(table, start, finite)
                        if finite:
                            bounded += 1
                            self.assertEqual(cert.gap, binary_optimum(table, start, n * (3 * n - 1)))
                        else:
                            unbounded += 1
        self.assertEqual((bounded, unbounded), (5132, 51992))


if __name__ == "__main__":
    unittest.main()
