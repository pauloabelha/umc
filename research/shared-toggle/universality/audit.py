#!/usr/bin/env python3
"""Replay the 28 fixed UMC cell transactions from the serialized Lean graph.

Run python3 audit.py in this directory or pass the UMC repository root. An explicit path to minsky-cell-lean works too. Python 3.9+
and the standard library suffice. The program reads only three text files.

This cross-check does not run Lean. It checks the pinned data against a
separate transcription of Minsky's table and the primitive routing rule.
Neither the Lean oracle nor the printed table steers any simulated step.
"""
import argparse
import ast
from collections import Counter
from hashlib import sha256
from pathlib import Path
import re

PIN = "321bb4a1b595c6152452d34c6d5195d9fde00478"
HASH = {
    "Core.lean": "6a8c06b36f95c49c5a7e6d08bedb7873c229f29e6ecddff287ce24ad1706517d",
    "Fixture.lean": "3281ecf0e06fe43600e11f810f5e5d94779d93640a22e172817f453d5fade7cf",
    "Graph.lean": "a61dfc8e52e8540763134a6cf32eab715d16340746450b4f5e38e153953864ed",
}
# M. Minsky, Computation: Finite and Infinite Machines (1967), p. 279.
# https://cba.mit.edu/events/03.11.ASE/docs/Minsky.pdf#page=27
# Table 14.8-1, columns q1 through q7. Unmarked state changes mean stay
# in the same state. Each command below is write symbol, direction, state.
PRINTED = {
    "y": "0L1 0L1 yL3 yL4 yR5 yR6 0R7".split(),
    "0": "0L1 yR2 HALT yR5 yL3 AL3 yR6".split(),
    "1": "1L2 AR2 AL3 1L7 AR5 AR6 1R7".split(),
    "A": "1L1 yR6 1L4 1L4 1R5 1R6 0R2".split(),
}
SYMBOLS = "0y1A"
EXITS = "L1 L2 L3 L4 L7 R2 R5 R6 R7 HALT".split()
N = 1666
BOUNDARY = 2 * N
LIMIT = 1500


def check(ok, message):
    if not ok:
        raise ValueError(message)


def locate(root):
    roots = [root] if root else [Path.cwd(), *Path(__file__).resolve().parents]
    for base in roots:
        for sub in ("", "research/shared-toggle/", "lean/", "shared-toggle/"):
            for folder in (base / sub, base / sub / "minsky-cell-lean"):
                if all((folder / f).is_file() for f in HASH):
                    return folder
    raise SystemExit("Pass the path to the UMC repository or its minsky-cell-lean directory.")


def read(folder, name):
    source = (folder / name).read_text(encoding="utf-8")
    check(sha256(source.encode("utf-8")).hexdigest() == HASH[name],
          f"{name} differs from pinned commit {PIN}")
    return source


def balanced(items):
    """Render the exact binary lookup shape used by Tree.read and Tree.put."""
    if len(items) == 1:
        return items[0]
    mid = len(items) // 2
    return f".node ({balanced(items[:mid])}) ({balanced(items[mid:])})"


def tree(defs, name):
    refs = [f"{name}_chunk{i}" for i in range(64)]
    check(defs[name] == balanced(refs), f"Invalid top-level tree for {name}")
    result = []
    for ref in refs:
        leaves = re.findall(r"\.leaf (?:true|false|\(\d+, \d+, \d+\))", defs[ref])
        check(len(leaves) == 32 and defs[ref] == balanced(leaves),
              f"Invalid leaf tree for {ref}")
        for leaf in leaves:
            value = leaf[6:]
            result.append(ast.literal_eval(value) if name == "wires" else int(value == "true"))
    return result


def parse(folder):
    read(folder, "Core.lean")
    graph = read(folder, "Graph.lean")
    fixture = read(folder, "Fixture.lean")
    defs = dict(re.findall(r"^def (\w+) : .*? := (.*)$", graph, re.MULTILINE))
    wires = tree(defs, "wires")
    ready = [tree(defs, f"s{i}") for i in range(4)]
    inlets = ast.literal_eval(defs["inlets"][1:])
    oracle = ast.literal_eval(fixture.split("def oracle", 1)[1].split("#", 1)[1]
                              .split("def initial", 1)[0].strip())
    check(len(oracle) == 28, "Fixture must contain 28 entries")
    check(len(set(inlets)) == len(inlets) == 7 and all(0 <= p < BOUNDARY for p in inlets),
          "Bad inlet identifiers")
    check(all(w == (0, 0, 0) for w in wires[N:]) and not any(any(b[N:]) for b in ready),
          "Nonzero padding")
    wires = wires[:N]
    targets = {p for triple in wires for p in triple}
    check(targets == set(range(BOUNDARY + len(EXITS))), "Unexpected destination domain")
    return wires, ready, inlets, oracle


def advance(wires, bits, port):
    site, blind = divmod(port, 2)
    old = bits[site]
    edge = 2 if blind else old
    target = wires[site][edge]
    bits[site] = 1 - old
    return port, site, old, edge, target


def transaction(wires, initial, port):
    """Run only the leaf rule and stop at the very first boundary."""
    bits = initial.copy()
    trace = []
    for _ in range(LIMIT):
        trace.append(advance(wires, bits, port))
        target = trace[-1][-1]
        if target >= BOUNDARY:
            return target, bits, trace
        port = target
    raise ValueError(f"Failed to reach a boundary within {LIMIT} visits")


def first_cycle(wires, initial, port):
    """Compare exact states, including every auxiliary bit, before the next visit."""
    bits, seen = initial.copy(), {}
    for elapsed in range(LIMIT):
        check(port < BOUNDARY, "Unexpected exit on the damaged run")
        state = (port, bytes(bits))
        if state in seen:
            return seen[state], elapsed, port
        seen[state] = elapsed
        port = advance(wires, bits, port)[-1]
    raise ValueError("No exact cycle found within the search bound")


def shortcut_control(wires, ready, inlets):
    """Skip a single cleanup visit, then restore the original wiring."""
    intact = {i: ready[SYMBOLS.index(s)] for i, s in enumerate("01yy", -2)}
    damaged = intact.copy()  # transaction always copies a bank before writing it
    head, q = 0, 2
    data = [i for i in range(N) if len({bank[i] for bank in ready}) > 1]
    check(len(data) == 42, "Unexpected data bank size")
    print("\nNegative control: a single missed cleanup visit.")
    print("Tape order -2,-1,0,+1. All other cells are blank. Heads use signed addresses.")
    print("A visit is one completed primitive flip and route. Each row starts at zero.")
    print("Row 1 alone routes 3319 to 3332 once, bypassing the flip at port 3316.")
    print("Before and after show (head, control, data). The faulty run agrees through row 6.")
    print("The final column shows auxiliary 1658 at address 0 after each completed row.")
    print("Row  Before       Intact after  Faulty after  Visits I/F    Bit I/F")
    def checkpoint(h, control, tape):
        # This is defined only at checkpoints, never inside a transaction.
        # A canonical bank is required at every address of the intact tape.
        return f"{h:2} q{control} " + "".join(SYMBOLS[ready.index(tape[i])] for i in range(-2, 2))

    for step in range(1, 8):
        start = checkpoint(head, q, intact)
        entry = inlets[q - 1]
        before = intact[head]
        out, intact[head], trace = transaction(wires, before, entry)
        command = EXITS[out - BOUNDARY]
        check(command != "HALT", "Unexpected halt")
        next_head = head + (1 if command[0] == "R" else -1)
        next_q = int(command[1])
        finish = checkpoint(next_head, next_q, intact)
        check(intact[0][1658] == 1, "Good run failed to restore auxiliary 1658")
        if step == 1:
            check(trace[-2][-1] == 3316 and trace[-1] == (3316, 1658, 0, 0, 3332),
                  "Expected final cleanup visit was absent")
            # Follow the first 1,251 visits exactly. Send the token from 3319
            # to the ordinary exit 3332 once, skipping only the flip at 3316.
            bits, pos = damaged[head].copy(), entry
            for _ in range(len(trace) - 1):
                previous, _, _, _, pos = advance(wires, bits, pos)
            check((previous, pos) == (3319, 3316), "Wrong shortcut origin")
            bad_out, damaged[head] = 3332, bits
            visits = len(trace) - 1
        elif step < 7:
            bad_out, damaged[head], bad_trace = transaction(wires, damaged[head], entry)
            visits = len(bad_trace)
        else:
            check((head, q, ready.index(before), out, len(trace)) == (0, 1, 1, 3332, 1196),
                  "Unexpected seventh transaction on the intact tape")
            cycle = first_cycle(wires, damaged[head], entry)
            check(cycle == (1170, 1222, 3317), "Unexpected damaged cycle")
            print(f"  7  {start}   {finish}    no exit       1196/cycle    1/-")
            print("The faulty run reaches port 3317 with identical full banks at elapsed")
            print("visits 1,170 and 1,222 of row 7, without first leaving the cell.")
            print("The route is deterministic, so the 52-visit cycle repeats forever.")
            break
        check(bad_out == out, "Unexpected early exit disagreement")
        different = [(i, j) for i in intact for j, (a, b) in
                     enumerate(zip(intact[i], damaged[i])) if a != b]
        check(different == [(0, 1658)] and 1658 not in data and damaged[0][1658] == 0,
              "Expected one hidden mismatch throughout the first six steps")
        print(f"{step:3}  {start}   {finish}    {finish}    {len(trace):4}/{visits:<4}     1/0")
        head, q = next_head, next_q


def audit(folder):
    wires, ready, inlets, oracle = parse(folder)
    signatures = list(zip(*(s[:N] for s in ready)))
    hi = signatures.index((0, 0, 1, 1))
    lo = signatures.index((0, 1, 0, 1))
    high_count = signatures.count((0, 0, 1, 1))
    low_count = signatures.count((0, 1, 0, 1))
    aux_count = signatures.count((1, 1, 1, 1))
    check(high_count + low_count + aux_count == N, "Unexpected ready-state bit pattern")
    print(f"UMC cell replay at {PIN}")
    print("Core.lean, Graph.lean and Fixture.lean match pinned SHA-256 digests.")
    print(f"{N:,} sites. {high_count} high-bit copies, {low_count} low-bit copies, "
          f"{aux_count:,} auxiliaries initially set to 1.")
    print(f"Decode at zero-based sites ({hi}, {lo}): 00=0, 01=y, 10=1, 11=A.")
    print(f"q1 through q7 inlet ports: {inlets}")
    print("\nState  Symbol  Input   Visits   Exit  Command  Unique wires")
    used = set()
    samples = []
    example = None
    for q, inlet in enumerate(inlets, 1):
        for s, symbol in enumerate(SYMBOLS):
            desc = f"q{q} reading {symbol}"
            command = PRINTED[symbol][q - 1]
            if command == "HALT":
                expected_symbol, expected_exit = symbol, "HALT"
            else:
                expected_symbol, expected_exit = command[0], command[1:]
            new = SYMBOLS.index(expected_symbol)
            destination = EXITS.index(expected_exit)
            check(oracle[4 * (q - 1) + s] == (destination, new),
                  f"Printed table disagrees with Fixture.lean at {desc}")
            port, bits, trace = transaction(wires, ready[s], inlet)
            check(port == BOUNDARY + destination, f"Wrong first exit at {desc}")
            check(2 * bits[hi] + bits[lo] == new, f"Wrong decoded symbol at {desc}")
            check(bits == ready[new], f"Incomplete bank restoration at {desc}")
            taken = {(site, edge) for _, site, _, edge, _ in trace}
            used.update(taken)
            samples.append(len(trace))
            if q == 2 and symbol == "y":
                example = trace
            print(f"q{q}     {symbol:>3}    {inlet:4}    {len(trace):5}   "
                  f"{port:4}   {command:<4}         {len(taken):4}")

    check(used == {(i, j) for i in range(N) for j in range(3)}, "Unvisited wire")
    print(f"\n{len(samples)}/28 exact first exits and complete ready banks.")
    print(f"{len(used):,}/{3*N:,} indexed wires traversed at least once. "
          f"{BOUNDARY + len(EXITS):,} distinct destination ports.")
    print(f"Total visits: {sum(samples):,}. Range: {min(samples):,} to {max(samples):,}.")
    print("Visits x cases: " + ", ".join(f"{k} x {v}" for k, v in sorted(Counter(samples).items())))
    print("\nq2 on y. L denotes the blind line, S0 and S1 the two switch outputs.")
    print("Visit  Port  Site  Old->New  Edge  Target")
    for i, (port, site, old, edge, target) in enumerate(example, 1):
        if 8 < i <= len(example) - 3:
            if i == 9:
                print(f"       ... {len(example) - 11:,} intermediate visits ...")
            continue
        print(f"{i:5}  {port:4}  {site:4}    {old}->{1-old}     "
              f"{('S0', 'S1', 'L')[edge]:>2}    {target:4}")
    print("Exit 3332 means move left into q1. The bank now encodes 0.")
    shortcut_control(wires, ready, inlets)
    print("\nScope: finite cell data and primitive routing. No Lean build or physics simulation.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", type=Path, help="UMC root or minsky-cell-lean directory")
    audit(locate(parser.parse_args().root))
