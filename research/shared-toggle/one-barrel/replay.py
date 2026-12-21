"""Compare every single-helper history to Lean. Run python3 replay.py with Lean 4.24.0.

Each snapshot contains the control location, helper location, then the
three next outlets (data, control phase, helper phase). B is the barrel,
X its sorter, C and H the phase levers, D the data lever and L/R its arm
sorters. External exits are 0 (left), 1 (right), and 2 (through).
"""
from collections import Counter, deque
from itertools import product
import os
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
SITES = HERE.parent / "universality"

# Each lever has a private next outlet, regardless of which marble hits it.
LEVERS = {"D": (2, "LR"), "C": (3, "B2"), "H": (4, "DB")}
# Each sorter has a fixed destination per material (control first, helper second).
SORTERS = {"X": "CH", "L": "0B", "R": "1B"}
ENTRIES = {"S": "D", "T": "B"}
CHECKPOINTS = {place + bit + "0" + phase for bit in "01"
               for place, phase in (("B", "0"), ("X", "1"), ("H", "1"))}


def lean_rows():
    with tempfile.TemporaryDirectory() as build:
        env = dict(os.environ, LEAN_PATH=build)

        def invoke(*args):
            result = subprocess.run(["lean", "-DwarningAsError=true", *args],
                                    cwd=SITES, env=env, stdout=subprocess.PIPE, text=True)
            if result.returncode:
                raise RuntimeError(result.stdout)
            return result.stdout

        for name in ("Relay", "OneBarrel"):
            invoke("-o", str(Path(build) / (name + ".olean")), name + ".lean")
        return invoke("--run", str(HERE / "Trace.lean")).splitlines()


def successors(state, *, sorters=SORTERS, levers=LEVERS, tips_early=False):
    if state[:2] == "BB":
        yield "XX" + state[2:]
        return
    for i, at in enumerate(state[:2]):
        nxt = list(state)
        if at in levers:
            bit, outlets = levers[at]
            nxt[i] = outlets[int(state[bit])]
            nxt[bit] = "10"[int(state[bit])]
        elif at in sorters:
            nxt[i] = sorters[at][i]
        elif at == "B" and i == 0 and tips_early:
            nxt[i] = "X"
        else:
            continue
        yield "".join(nxt)


def histories(path):
    s = path[-1]
    if any(pos.isdigit() for pos in s[:2]):
        yield path
        return
    if s in path[:-1]:
        raise ValueError(f"loop {path}")
    choices = list(successors(s))
    if not choices:
        raise ValueError(f"deadlock {path}")
    for nxt in choices:
        yield from histories(path + [nxt])


# Count only the two releases and the contacts at the data lever.
# These checks use before/after positions, independently of the Lean log.
DEBT = {"B": 0, "H": 1, "X": 2}


def audit_path(call, before, path):
    events = []
    for prev, nxt in zip(path, path[1:]):
        if prev[:2] == "BB" and nxt[:2] == "XX":
            events.append("tip")
        for index, who in enumerate(("control", "helper")):
            if prev[index] == "D" and nxt[index] in ("L", "R"):
                events.append((who, nxt[index]))
    arm = "LR"[int(before[1])]
    expected = [("control", arm)] if call == "S" else ["tip", ("helper", arm), "tip"]
    if events != expected:
        raise ValueError(f"wrong causal order {events} on {path}")
    work = len(path)-1 + DEBT[path[-1][1]] - DEBT[before[0]]
    if work != (2 if call == "S" else 12):
        raise ValueError(f"wrong contact budget {work} on {path}")


def compare():
    rows = []
    lengths = Counter()
    table = {}
    for (call, inlet), before in product(ENTRIES.items(), sorted(CHECKPOINTS)):
        expected = before[1] if call == "S" else "2"
        outcomes = Counter()
        for path in histories([inlet + before]):
            audit_path(call, before, path)
            last = path[-1]
            if last[0] != expected or last[2] == before[1] or last[1:] not in CHECKPOINTS:
                raise ValueError(f"bad first exit {path}")
            outcomes[last[1:]] += 1
            lengths[call, len(path)-1] += 1
            rows.append(" ".join([call, *path]))
        table[call, before] = outcomes

    exported = Counter(lean_rows())
    generated = Counter(rows)
    if len(rows) != len(generated) or generated != exported:
        raise ValueError(f"duplicate or mismatched traces. Python only {(generated-exported).most_common(1)} "
                         f"Lean only {(exported-generated).most_common(1)}")
    counts = Counter(row[0] for row in rows)
    longest = max(n for _, n in lengths)
    if counts != {"S": 20, "T": 540} or longest != 14:
        raise ValueError(f"unexpected histories {lengths}")
    print(f"Lean and Python agree on {len(rows)} histories from {len(table)} starts "
          f"({counts['S']} S, {counts['T']} T). Longest path uses {longest} events.")
    print("Every causal itinerary and exact first-exit cost agrees.")
    return table


def reuse(table):
    # Start with both phase levers at zero. Carry all four internal fields
    # straight across each boundary, even if the helper is still in flight.
    fresh = {"B000", "B100"}
    reached = {after for s in fresh for after in table["T", s]}
    if reached != CHECKPOINTS:
        raise ValueError(f"unreachable checkpoint {CHECKPOINTS - reached}")
    total = 0
    for word in product("ST", repeat=4):
        for start in CHECKPOINTS:
            frontier = Counter({start: 1})
            for call in word:
                later = Counter()
                for before, count in frontier.items():
                    for after, paths in table[call, before].items():
                        later[after] += count * paths
                frontier = later
            if not frontier or any(s[1] != start[1] for s in frontier):
                raise ValueError(f"failed reuse {word} {start}")
            total += sum(frontier.values())
    print(f"All {len(CHECKPOINTS)} checkpoints are reachable and closed under S and T. "
          f"{total:,} four-call histories restore the data bit.")


def witness(initial, expected, fault):
    # A broken circuit can loop. Keep only a shortest path to each state.
    pending = deque([[initial]])
    seen = {initial}
    while pending:
        path = pending.popleft()
        s = path[-1]
        if s[:3] == expected:
            return path
        if not any(pos.isdigit() for pos in s[:2]):
            for nxt in successors(s, **fault):
                if nxt not in seen:
                    pending.append(path + [nxt])
                    seen.add(nxt)
    return None


def faults():
    # Each intervention must produce a specific visible failure from rest.
    tests = [
        ("control alone tips barrel", "0", {"tips_early": True}, "2X0"),
        ("control misses X pickup", "0", {"sorters": dict(SORTERS, X="HH")}, "0X1"),
        ("helper escapes left", "0", {"sorters": dict(SORTERS, L="00")}, "X01"),
        ("helper escapes right", "1", {"sorters": dict(SORTERS, R="11")}, "X10"),
        ("helper bypasses D", "0", {"levers": dict(LEVERS, H=(4, "BB"))}, "2X0"),
    ]
    for name, bit, fault, expected in tests:
        bad = witness("BB" + bit + "00", expected, fault)
        if bad is None:
            raise ValueError(f"missing counterexample for {name}")
        print(name + "   " + " → ".join(bad))


if __name__ == "__main__":
    reuse(compare())
    faults()
