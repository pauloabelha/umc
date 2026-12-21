"""Exhaust the one-barrel event graph, retaining every helper between calls.

Run python3 many.py with Python 3.9 or later. Helpers of the same material
at one location are interchangeable. A contact moves just one of them.
A is the arrival wire and B is inside the barrel. X is the common sorter,
D the data lever, L/R its arm sorters, C/H the private phase levers.
Each numbered location is a selector inlet. This is a discrete model of
lossless transport, with no prediction of clearance, velocity or jamming.

A checkpoint retains the data and phase lever tilts, the full selector
and every helper location. The graph counts room states and outgoing
contacts during idle returns and both calls, stopping at the first exit.
Arrivals on A count as a separate event before B, unlike the contracted
single-helper model in replay.py. A request starts at D or A.
"""
from collections import deque
from functools import lru_cache
from typing import NamedTuple


class Room(NamedTuple):
    control: str
    helpers: tuple
    # Bits 0,1,2 are the next data, control and helper exits respectively.
    # Higher bits are the selector lever exits, starting at the inlet.
    bits: int


def verify(m):
    # The most significant bit of m-1 chooses the first left-arm wire.
    digits = format(m - 1, "b") if m > 1 else ""
    sites = tuple("ABXHDLR") + tuple(range(len(digits)))
    index = {site: i for i, site in enumerate(sites)}
    home = tuple(m if site == "B" else 0 for site in sites)
    discharged = tuple(m if site == "X" else 0 for site in sites)
    first = 0 if digits else "H"

    def moves(s):
        c, bag, bits = s
        if c == "B" and bag[index["B"]] == m:
            yield Room("X", discharged, bits)
            return
        # The control can interleave with any individual helper contact.
        if c == "C":
            yield Room("2" if bits & 2 else "A", bag, bits ^ 2)
        elif c == "D":
            yield Room("LR"[bits & 1], bag, bits ^ 1)
        elif c in "AXLR":
            yield Room({"A": "B", "X": "C", "L": "0", "R": "1"}[c], bag, bits)
        for i, n in enumerate(bag):
            at = sites[i]
            if n == 0 or at == "B":
                continue
            flip = 0
            if isinstance(at, int):
                flip = 1 << (3 + at)
                if bits & flip:
                    dest = "H" if at + 1 == len(digits) else at + 1
                else:
                    dest = "A" if digits[at] == "1" else first
            elif at == "H":
                flip, dest = 4, "A" if bits & 4 else "D"
            elif at == "D":
                flip, dest = 1, "LR"[bits & 1]
            elif at == "X":
                dest = first
            else:
                dest = "B" if at == "A" else "A"
            after = list(bag)
            after[i] -= 1
            after[index[dest]] += 1
            if dest == "H":
                # Selection must be the final selector contact of this group.
                returning = after[index["A"]] + after[index["B"]]
                if returning != m - 1 or (bits ^ flip) >> 3:
                    raise ValueError(f"selection before reset at {s}")
            yield Room(c, tuple(after), bits ^ flip)

    # Compute the least set of checkpoints reachable from either initial
    # tilt. Between calls the helper returns may progress or stay pending.
    queue = deque()
    checkpoints = set()
    active = set()
    edges = 0

    def enqueue(bag, bits):
        key = bag, bits
        if key not in checkpoints:
            checkpoints.add(key)
            queue.append(key)

    @lru_cache(None)
    def solve(s):
        """Return the unique (exit, final data bit, flips, tips) and longest path."""
        nonlocal edges
        if s in active:
            raise ValueError(f"cycle at {s}")
        c, bag, bits = s
        if sum(bag) != m or min(bag) < 0:
            raise ValueError(f"lost or duplicated helper at {s}")
        if c.isdigit():
            if bits & 2:
                raise ValueError(f"control phase not restored at {s}")
            enqueue(bag, bits)
            return (c, bits & 1, 0, 0), 0
        active.add(s)
        results = set()
        longest = 0
        for child in moves(s):
            edges += 1
            (out, bit, flips, tips), length = solve(child)
            results.add((out, bit, flips + ((bits ^ child.bits) & 1),
                         tips + (c == "B" and child.control == "X")))
            longest = max(longest, length + 1)
        active.remove(s)
        if not results:
            if c != "-" or bag != home or bits > 1:
                raise ValueError(f"stalled at {s}")
            return ("-", bits, 0, 0), 0
        if len(results) != 1:
            raise ValueError(f"order dependence at {s} gives {results}")
        return results.pop(), longest

    for b in (0, 1):
        enqueue(home, b)
    maximum = 0
    while queue:
        bag, bits = queue.popleft()
        b = bits & 1
        for c, expected in (("-", ("-", b, 0, 0)), ("D", (str(b), 1-b, 1, 0)),
                            ("A", ("2", 1-b, 1, 2))):
            s = Room(c, bag, bits)
            if c == "-":
                for child in moves(s):
                    enqueue(child.helpers, child.bits)
            result, length = solve(s)
            if result != expected:
                raise ValueError(f"at {s} expected {expected}, observed {result}")
            maximum = max(maximum, length)

    # Let the barrel release the load one helper early. Reach this partial
    # load through legal component contacts, then let C take the lead.
    fresh = Room("A", home, 0)
    pending = deque([(fresh, 0)])
    seen = {fresh}
    while pending:
        s, length = pending.popleft()
        c, bag, bits = s
        if c == "B" and bag[index["B"]] == m - 1 and bits & 3 == 2:
            released = list(bag)
            released[index["B"]] = 0
            released[index["X"]] += m - 1
            bad = Room("X", tuple(released), bits)
            for pos in ("C", "2"):
                bad = next(t for t in moves(bad) if t.control == pos)
            if bad.bits & 1 or sum(bad.helpers) != m:
                raise ValueError("expected unchanged data and conserved helpers")
            print(f"{m:>2}  {len(checkpoints):>11} {solve.cache_info().currsize:>8}"
                  f" {edges:>8} {maximum:>8} {length+3:>12}")
            return
        if c == "B" and bag[index["B"]] == m - 1:
            # Under this fault the load must tip as soon as it is reached.
            continue
        if not c.isdigit():
            for child in moves(s):
                if child not in seen:
                    seen.add(child)
                    pending.append((child, length + 1))
    raise ValueError(f"missing early-release witness for {m} helpers")


if __name__ == "__main__":
    print(" m  checkpoints   states    edges  longest  early fault")
    for count in range(1, 13):
        verify(count)
    print("All legal orders pass. Last column gives events to a wrong through exit")
    print("when the barrel tips with the control and one helper too few.")
