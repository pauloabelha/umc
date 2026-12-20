#!/usr/bin/env python3
"""Execute five finite examples on the primitive wires serialized in Graph.lean.

Python 3.9+, no packages. Keep audit.py beside this file.
    python3 examples.py /path/to/umc
    python3 examples.py /path/to/staged/lean/sources

The encoder follows Minsky (1967), pp. 278-280, and minsky-array/minsky.py.
The protected terminal convention follows minsky-array-terminal/terminal.py.
The two-output decoder applies only to the four specified Boolean examples.
All checkpoints and outputs are read from the marble network's actual banks.
"""
import argparse
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from audit import BOUNDARY, EXITS, LIMIT, N, PIN, SYMBOLS, check, locate, parse


def encode(rules, word):
    """Zero-based symbol indices. The unique halt production occupies three slots."""
    check(word and rules.count(None) == 1, "Expected an initial word and one halt rule")
    sizes = []
    count = 1
    for rule in rules:
        sizes.append(count)
        count += 3 if rule is None else len(rule)
    blocks = ["110101" if r is None else "11" + "01".join("0" * sizes[s] for s in reversed(r))
              for r in rules]
    return "".join(reversed(blocks)) + "11", "A".join("y" * sizes[s] for s in word), sizes


class Board:
    """One immutable cell stencil with fixed destinations for every boundary wire."""

    def __init__(self, graph, lo, hi):
        wires, ready, inlets, _ = graph  # Fixture.lean's oracle is never consulted.
        self.wires = tuple(wires)
        self.ready = {s: bytes(bank[:N]) for s, bank in zip(SYMBOLS, ready)}
        self.symbol = {b: s for s, b in self.ready.items()}
        check(len(self.symbol) == 4, "Ready banks must be distinct")
        self.lo, self.hi = lo, hi
        self.cells = range(lo, hi + 1)
        self.entries = tuple(inlets)

        def destination(i, out):
            if out == "HALT":
                return "halt"
            j = i + (1 if out[0] == "R" else -1)
            if j < lo or j > hi:
                return "overflow"
            q = int(out[1])
            return j, q, self.entries[q - 1]

        self.links = tuple(tuple(destination(i, out) for out in EXITS) for i in self.cells)
        print(f"Board [{lo}, {hi}]: {len(self.cells)} cells, {len(self.cells)*N:,} sites, "
              f"{len(self.cells)*N*3:,} indexed wires.")

    def execute(self, prefix, data, book=False):
        image = prefix + data
        check(self.lo <= 0 and len(image) - 1 <= self.hi, "Inscription exceeds board")
        banks = {i: bytearray(self.ready[image[i] if 0 <= i < len(image) else "0"])
                 for i in self.cells}

        def readout():
            # Reject a noncanonical auxiliary state, even if both data bits look right.
            return "".join(self.symbol[bytes(banks[i])] for i in self.cells)

        head, q, port = len(prefix), 2, self.entries[1]
        moves = visits = 0
        wires = self.wires
        snapshots = []
        while True:
            if book and q == 2 and head >= len(prefix):
                tape = readout()[-self.lo:].rstrip("0")
                body = tape[head:]
                if (tape[:head] == prefix.ljust(head, "0") and body and
                        all(block in ("y", "yy", "yyyy") for block in body.split("A"))):
                    snapshots.append((moves, visits, head, body))

            bank = banks[head]
            for elapsed in range(1, LIMIT + 1):
                site = port >> 1
                old = bank[site]
                bank[site] ^= 1
                port = wires[site][2 if port & 1 else old]  # odd = line, even = switch
                if port >= BOUNDARY:
                    break
            else:
                raise ValueError("Single-cell visit budget exhausted")
            visits += elapsed
            check(visits <= 100_000_000, "Run budget exhausted")
            after = self.links[head - self.lo][port - BOUNDARY]
            check(after != "overflow", "Boundary overflow is not a halt")
            if after == "halt":
                tape = readout()
                check(tape[: -self.lo] == "0" * (-self.lo), "Unexpected negative-cell data")
                tape = tape[-self.lo:].rstrip("0")
                check(tape.startswith(prefix), "Program prefix damaged")
                return moves, visits, head, q, tape, snapshots
            head, q, port = after
            moves += 1


def book_example(graph):
    print("\nMinsky's example. Rules a1 -> a2, a2 -> a2 a3, a3 -> halt.")
    prefix, data, sizes = encode(((1,), (1, 2), None), (1, 1, 1))
    check(sizes == [1, 2, 4], "Unexpected book encoding")
    board = Board(graph, -8, 64)
    moves, visits, head, q, tape, snapshots = board.execute(prefix, data, book=True)
    print(f"Program {prefix}, data {data}")
    print("Moves    Visits      Head  State   Encoded word     Decoded word")
    words = []
    for step, tick, h, body in snapshots:
        word = tuple(sizes.index(len(b)) + 1 for b in body.split("A"))
        words.append(word)
        letters = " ".join("a" + str(i) for i in word)
        print(f"{step:5} {tick:10,}    {h:4}    q2    {body:16} {letters}")
    check(words == [(2, 2, 2), (2, 2, 3), (3, 2, 3)], "Wrong word checkpoints")
    check((moves, visits, head, q) == (1929, 2073948, 47, 3), "Unexpected terminal record")
    check(tape == prefix.ljust(48, "0") + "yAAAA", "Wrong book halt tape")
    print(f"{moves:5} {visits:10,}    {head:4}    q{q}    HALT on {tape[head]}")
    print(f"Final tape from address 0, without trailing blanks: {tape}")


H, B, C, PAD, J, Z = range(6)


def boolean_program(invert):
    a, b = (C, B) if invert else (B, C)
    return ((a, a, Z, Z, PAD), (B, B), (C, C), (PAD, PAD), (b, b, Z, Z, PAD), None)


def decode_bit(data, sizes):
    """Remove the cleanup header and optional pad pair. Require one output pair."""
    raw = data.lstrip("0")
    check(raw.startswith("yA") and raw.endswith("A"), "Malformed terminal envelope")
    payload = raw[3:-1] if raw.startswith("yAA") else raw[2:-1]
    labels = {"y" * sizes[k]: k for k in (B, C, PAD)}
    blocks = [labels.get(block) for block in payload.split("A")]
    if blocks[:2] == [PAD, PAD]:
        blocks = blocks[2:]
    check(blocks in ([B, B], [C, C]), "Expected one protected Boolean pair")
    return int(blocks[0] == C)


def boolean_examples(graph):
    print("\nOne fixed board. Alphabet H,B,C,PAD,J,Z. Input 0 = HB, input 1 = JB.")
    board = Board(graph, -8, 384)
    print("Initial head 204 at q2 (port 45). B decodes to 0 and C to 1.")
    print("Program    Input  Result     Moves        Visits  Halt head    Terminal suffix")
    prefixes, inputs = {}, {}
    for invert, name in enumerate(("ID", "NOT")):
        for x, first in enumerate((H, J)):
            prefix, data, sizes = encode(boolean_program(invert), (first, B))
            check(len(prefix) == 204 and sizes == [1, 6, 8, 10, 12, 17], "Encoding changed")
            check(prefixes.setdefault(name, prefix) == prefix, "Program depends on input")
            check(inputs.setdefault(x, data) == data, "Data depend on program")
            moves, visits, head, q, tape, _ = board.execute(prefix, data)
            check(q == 3 and tape[head] == "0", "Unexpected halt state")
            suffix = tape[len(prefix):].lstrip("0")
            result = decode_bit(suffix, sizes)
            check(result == x ^ invert, "Incorrect Boolean output")
            print(f"{name:<9} {x:6}  {result:6} {moves:9,} {visits:13,} {head:10}    {suffix}",
                  flush=True)
    check(len(set(prefixes.values())) == len(set(inputs.values())) == 2, "Duplicate cases")
    print("PASS. All four runs share the same line, initial head, inlet and decoder.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", type=Path, help="UMC root or staged Lean directory")
    graph = parse(locate(parser.parse_args().root))
    print(f"UMC examples at {PIN}")
    book_example(graph)
    boolean_examples(graph)
    print("Moves exclude the halt test. Visits include the halt transaction.")
    print("These are finite ideal-routing experiments, not a general compiler theorem.")
