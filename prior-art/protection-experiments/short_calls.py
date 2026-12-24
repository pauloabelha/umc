#!/usr/bin/env python3
"""Finite tests of two bounded-visit simulations of branchless read/set circuits.

Run with Python 3.10+ and assertions enabled. Standard library only.
For n bits, address 3*i+op names read, set-0 or set-1 at bit i (op 0,1,2).
Each bit has fixed successor addresses for read-0, read-1, set-0, set-1.
GOAL and DEAD are distinct halt locations. The source starts at an instruction.
The generated systems are actual networks of finite site tables. Only a public
input can begin a call. A completed call always exits at a single terminal.
"""
from collections import deque
from itertools import product
from random import Random

GOAL, DEAD = -2, -1
EXIT = None
FLAG = ("goal", "p")


def source(wires, bits, pc):
    seen = set()
    while pc >= 0 and (pc, bits) not in seen:
        seen.add((pc, bits))
        i, op = divmod(pc, 3)
        if op == 0:
            pc = wires[i][bits[i]]
        else:
            pc = wires[i][op + 1]
            bits = bits[:i] + (op-1,) + bits[i+1:]
    return pc == GOAL


class Network:
    """rows[(site, port)] holds (next local state, destination) by old state."""
    def __init__(self, radix, bound):
        self.radix, self.bound = radix, bound
        self.rows, self.initial, self.public = {}, {}, []
        self.port(FLAG, 0, {}, True)

    def port(self, address, old, cases, public=False):
        site = address[0]
        assert self.initial.setdefault(site, old) == old
        assert address not in self.rows
        self.rows[address] = [cases.get(s, (s, EXIT)) for s in range(self.radix)]
        if public:
            self.public.append(address)

    def check_structure(self):
        # Overapproximate every store by permitting every state at every visit.
        # This verifies the all-store bound even on unreachable configurations.
        public = set(self.public)
        def check(address, remaining):
            assert remaining > 0
            for new, dest in self.rows[address]:
                assert 0 <= new < self.radix
                if dest is not EXIT:
                    assert dest not in public or dest == FLAG
                    check(dest, remaining-1)
        for a in self.public:
            check(a, self.bound)

    def unsafe(self):
        # Explore all complete-call schedules. The sole possible extra is
        # an immediate forbidden cross-return to FLAG, where the search ends.
        index = {s: i for i, s in enumerate(self.initial)}
        start = tuple(self.initial.values())
        queue, seen = deque([start]), {start}
        while queue:
            state = queue.popleft()
            for address in self.public:
                t = list(state)
                for _ in range(self.bound):
                    i = index[address[0]]
                    t[i], address = self.rows[address][t[i]]
                    if address == FLAG:
                        return True
                    if address is EXIT:
                        break
                else:
                    raise AssertionError("visit limit")
                if tuple(t) not in seen:
                    seen.add(tuple(t))
                    queue.append(tuple(t))
        return False


def binary(wires, bits, pc):
    g = Network(2, 3)
    def send(a):
        return FLAG if a == GOAL else EXIT if a == DEAD else (a, "load")
    for i, links in enumerate(wires):
        for op in range(3):
            a = 3*i+op
            hot = int(a == pc)
            g.port((a, "load"), hot, {s: (1, EXIT) for s in range(2)})
            g.port((a, "tick"), hot, {1: (0, (("bit", i), op))}, True)
            cases = {b: (b, send(links[b])) if op == 0 else
                     (op-1, send(links[op+1])) for b in range(2)}
            g.port((("bit", i), op), bits[i], cases)
    return g


def ternary(wires, bits, pc):
    g = Network(3, 2)
    def send(a):
        return FLAG if a == GOAL else EXIT if a == DEAD else ((a, 0), "load")
    load = {s: (1, EXIT) for s in range(3)}
    for i, links in enumerate(wires):
        read = 3*i
        hot = int(read == pc)
        g.port(((read, 0), "load"), hot, load)
        for b in (0, 1):
            test = ("test", i, b)
            val = int(bits[i] == b)
            g.port(((read, 0), b), hot, {1: (0, (test, "probe"))}, True)
            g.port((test, "probe"), val, {1: (2, EXIT)})
            g.port((test, "emit"), val, {2: (1, send(links[b]))}, True)
            for target in (0, 1):
                g.port((test, ("set", target)), val,
                       {s: (int(b == target), EXIT) for s in range(3)})
        for target in (0, 1):
            a = 3*i+1+target
            for b in (0, 1):
                w = (a, b)
                hot = int(pc == a and b == 0)
                g.port((w, "load"), hot, load)
                write = (("test", i, b), ("set", target))
                follow = ((a, 1), "load") if b == 0 else send(links[2+target])
                g.port((w, "tick"), hot, {1: (2, write), 2: (0, follow)}, True)
    return g


def examples():
    for row in product(range(-2, 3), repeat=4):
        for bit in (0, 1):
            for pc in range(3):
                yield (row,), (bit,), pc
    rng = Random(335)
    for n in (2, 3, 4):
        for _ in range(500):
            rows = tuple(tuple(rng.randrange(-2, n*3) for _ in range(4)) for _ in range(n))
            yield rows, tuple(rng.randrange(2) for _ in range(n)), rng.randrange(n*3)


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Run with assertions enabled")
    total = positive = 0
    for case in examples():
        expected = source(*case)
        for build in (binary, ternary):
            network = build(*case)
            network.check_structure()
            assert network.unsafe() == expected, (case, build.__name__, expected)
        total += 1
        positive += int(expected)
    print(f"{total:,} circuits with initial conditions, {positive:,} reach the goal.")
    print(f"{2*total:,} network simulations agree. All structural visit checks passed.")
