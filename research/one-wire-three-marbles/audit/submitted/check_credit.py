#!/usr/bin/env python3
"""Regression tests for a periodic unary checker with a missing marble.

All checks use Python integers. The small tile language is a finite row of
continuation tiles followed by one marker. This tests the arithmetic and
the treatment of gaps, not the Turing-machine reduction or physical timing.
Run with python3 check_credit.py, with assertions enabled.
"""
from functools import lru_cache
from itertools import product
from random import Random

B = 4
# Raw digits 0 (end) and 1 (padding) both represent a blank tile.
BLANK, ROW, MARK = 0, 2, 3
TILE = (BLANK, BLANK, ROW, MARK)
LEGAL = {(BLANK, BLANK, BLANK), (ROW, ROW, BLANK),
         (ROW, MARK, BLANK), (MARK, BLANK, BLANK)}
BAD = sorted(set(product(set(TILE), repeat=3)) - LEGAL)
# One more forbidden clause tests the four consecutive digits on lane 3.
M = 2 * (len(BAD) + 1)
D = 1 << (M + 3).bit_length()  # at least M+4
K = 1 << (3 * M).bit_length()  # strictly greater than 3M
EXTRA = M * (D - 2)
assert EXTRA >= 3


def digits(n):
    return (n.bit_length() + 1) // 2


def at(x, pos=0):
    return (x >> (2 * pos)) & 3


def gap(x, size):
    return any(at(x, k) == 0 and at(x, k+1) != 0 for k in range(size-1))


def terminal(x):
    return int(at(x) != 0 and at(x, 1) == 0)


def bad_marker(x):
    return int(at(x) != MARK)


def bad_root(n):
    return int(at(n, 1) != ROW or gap(n // B, 3))


def correction(n):
    return (K - 3 * M) * n + bad_root(n) - 1


def terminal_feed(x):
    return 2 * x - terminal(x)


def marker_feed(x):
    return 2 * x + bad_marker(x) - bad_marker(0)


def predicate(clause, r, x):
    if clause is None:
        return int(r < 3 or gap(x, 4))
    return int(TILE[at(x)] == clause[r-1])


def side(clause, r, x):
    a = 2 * x - x // B**r
    return 4 * a + predicate(clause, r, x) - predicate(clause, r, 0)


def check_cycle(f, period):
    assert f(0) == 0
    for x in range(period):
        inc = f(x+1) - f(x)
        assert inc >= 0 and inc == f(x+1+period) - f(x+period)
    return period


def cyclic_checks():
    increments = sum(check_cycle(f, p) for f, p in
                     [(correction, B**4), (terminal_feed, B**2), (marker_feed, B)])
    for clause in BAD + [None]:
        for r in (1, 2, 3):
            period = B**4 if clause is None and r == 3 else B**r
            increments += check_cycle(lambda x: side(clause, r, x), period)
    return increments


def carry_checks():
    cases = 0
    for m in range(1, 65):
        copies = 2*m
        d = 1 << (copies + 3).bit_length()
        k = 1 << (3 * copies).bit_length()
        for v, t, e, q in product(range(m+1), range(2), range(2), range(2)):
            delta = 2*v - t - e
            assert delta // d == -int(v == 0 and (t or e))
            assert (d + delta + 2*q) // d == int(q or v > 0 or not (t or e))
            assert (d - 1 + 2*v + e) // d == int(v > 0 or e)
            assert (e + q - 1) // k == -int(not q and not e)
            assert (q - e) // k == -int(not q and e)
            cases += 1
    return cases


@lru_cache(maxsize=65536)
def local(xs, omit_window=False):
    """Evaluate clause gates from their actual cumulative input counts."""
    s = sum(xs)
    snext = sum(x // B**r for r, x in enumerate(xs, 1))
    clauses = 0
    for clause in BAD + [None]:
        if omit_window and clause is None:
            # Keep the baseline while disabling just the window predicate.
            clauses += 2 * (2*s - snext)
            continue
        c = sum(predicate(clause, r, 0) for r in (1, 2, 3))
        feeds = [side(clause, r, x) for r, x in enumerate(xs, 1)]
        assert 0 <= c <= 2 and min(feeds) >= 0
        clauses += 2 * ((sum(feeds) + c + 1) // 4)
    v = int(tuple(TILE[at(x)] for x in xs) not in LEGAL)
    v += int(not omit_window and gap(xs[2], 4))
    assert clauses == M * (2*s - snext) + 2*v
    return clauses, v


def run(n, j=None, omit_window=False):
    """At j=None evaluate the open strip. With j evaluate S A^(j-1) B.

    For fixed j, n counts all visits to inlet zero, including the S marble.
    Origins of other copies of the inlet have no traffic. The positive tail
    receives no local traffic above max(digits(n), j) and has zero return
    there by minimality. Include two such layers to test silence.
    """
    assert n >= 0 and (j is None or j >= 1)
    y = 0
    for i in range(max(digits(n), j or 0) + 2, 0, -1):
        xs = tuple(n >> (2*r*i) for r in (1, 2, 3))
        x, s = xs[0], sum(xs)
        snext = sum(a // B**r for r, a in enumerate(xs, 1))
        y_next = y
        clauses, violations = local(xs, omit_window)
        a = int(j is not None and i < j)
        b = int(i == j)
        # A supplies one marble to the T divider. B supplies one to the
        # marker divider. All other contributions are exact gate outputs.
        t_out = (terminal_feed(x) + a) // 2
        m_out = (marker_feed(x) + bad_marker(0) + b) // 2
        extra = EXTRA * s - 3*x + t_out + 2*m_out
        assert extra == EXTRA*s - (1-a)*terminal(x) + 2*b*bad_marker(x)
        y = (clauses + extra + y_next + a*(D-1) + b*D) // D
        assert y >= 0
        delta = y_next - M*snext
        if a:
            assert delta in (0, 1)
            expected = int(delta or violations > 0)
        else:
            assert delta in (-1, 0)
            valid = violations == 0 and (terminal(x) or delta == -1)
            expected = int(bad_marker(x) or not valid) if b else -int(valid)
        assert y == M*s + expected
        if i > max(digits(n), j or 0):
            assert y == 0
    # Inlet route skips the tests. The S preload changes floor to ceiling.
    s1 = sum(n // B**r for r in (1, 2, 3))
    y0 = (M * (3*D*n - s1) + y + (D-1 if j is not None else 0)) // D
    assert y0 - 3*M*n == y - M*s1
    result = (y0 + correction(n) + int(j is None)) // K
    # Negative layers receive only the inward return. No preload is there.
    left = y0
    steps = 0
    while left:
        steps += 1
        previous, left = left, left // D
        assert 0 <= left < previous and left == y0 // D**steps
    assert steps <= y0.bit_length()
    return result, steps


def oracle(n, j=None):
    """Read the first contiguous prefix directly, independently of gates."""
    d = [at(n, i) for i in range(3*digits(n) + 5)]
    if d[1] != ROW:
        return False
    k = d.index(0, 1) - 1
    if any(d[k+1:3*k+4]):
        return False
    if j is not None and (k < j or d[j] != MARK):
        return False
    return all((TILE[d[i]], TILE[d[2*i]], TILE[d[3*i]]) in LEGAL
               for i in range(1, k+1))


def tests():
    assert __debug__, 'Run with assertions enabled'
    increments = cyclic_checks()
    carries = carry_checks()
    rng = Random(20261229)
    values = list(range(B**7)) + [rng.getrandbits(rng.randrange(1, 160))
                                  for _ in range(384)]
    # A witness at j=8, a harmless nonzero digit far beyond the gap,
    # and a forbidden one just beyond the first gap.
    witness8 = sum(d * B**i for i, d in enumerate([0,2,2,1,2,1,1,1,3]))
    values.extend([witness8, 56 + B**10, 56 + B**9])
    assert oracle(witness8, 8) and oracle(56 + B**10, 2)
    assert not oracle(56 + B**9, 2)
    checked = successes = max_left = 0
    minima = {}
    for j in [None, 1, 2, 4, 8]:
        for n in values:
            r, left = run(n, j)
            passed = oracle(n, j)
            assert r == n - int(passed), (n, j, r, passed)
            checked += 1
            max_left = max(max_left, left)
            successes += int(passed)
            if passed:
                minima[j] = min(minima.get(j, n), n)
    assert minima[None] == minima[2] == 56 and minima[4] == 872
    assert 1 not in minima
    # Monotone feedback finds the first fixed point, when tested to it.
    for j in (None, 2, 4):
        n = 0
        for step in range(minima[j]+1):
            nxt = 1 + run(n, j)[0]
            if nxt == n:
                break
            assert nxt == n+1
            n = nxt
        assert n == minima[j] and 1 + run(n, j)[0] == n
    # Without the four-digit window a gap at 3 lets an unchecked 4
    # satisfy the continuation demand at 2. There is no marker anywhere.
    false_witness = 2*B + 2*B**2 + 2*B**4
    assert not oracle(false_witness) and run(false_witness)[0] == false_witness
    assert run(false_witness, omit_window=True)[0] == false_witness-1
    print(f'M={M}, D={D}, K={K}. Checked {increments} periodic increments, '
          f'{carries} carry cases, {checked} input/mode pairs, '
          f'{successes} passing witnesses, at most {max_left} nonzero leftward steps.')
    print('First fixed points: open + feedback 56, marker 2 at 56, marker 4 at 872.')
    print(f'Negative control: removing the window falsely accepts n={false_witness}.')


if __name__ == '__main__':
    tests()
