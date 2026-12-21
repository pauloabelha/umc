"""Run python3 replay.py with Lean 4.24.0 on PATH. No prebuilt modules needed.

Every state records the control's place, helper's place and next outlet.
A and B are barrels, a and b their outgoing sorters. Q is the lever mouth,
L and R its arms. An exit is numbered 0, 1 or 2.
"""
from collections import Counter
from itertools import product
import os
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
SITES = HERE.parent / "universality"


def lean_rows():
    with tempfile.TemporaryDirectory() as build:
        env = dict(os.environ, LEAN_PATH=build)
        lean = ["lean", "-DwarningAsError=true"]
        def invoke(*arguments):
            result = subprocess.run(lean + list(arguments), cwd=SITES, env=env,
                                    stdout=subprocess.PIPE, text=True)
            if result.returncode:
                raise RuntimeError(result.stdout)
            return result.stdout

        invoke("-o", str(Path(build) / "Relay.olean"), "Relay.lean")
        return invoke("--run", str(HERE / "Trace.lean")).splitlines()


def moves(state, remove_b):
    # Each marble has its own destinations at the four sorting sites.
    # Whichever can move may move. A single marble in a barrel must wait.
    if state[:2] in ("AA", "BB"):
        yield state.lower()
        return
    for i, routes in enumerate((dict(a="B", L="0", R="1", b="2"),
                                dict(a="Q", L="B", R="B", b="A"))):
        place = state[i]
        new = list(state)
        if place == "Q":
            new[i] = "LR"[int(state[2])]
            new[2] = str(1 - int(state[2]))
        elif place in routes:
            target = routes[place]
            new[i] = "b" if remove_b and target == "B" else target
        else:
            continue
        yield "".join(new)


def histories(path, remove_b=False):
    state = path[-1]
    if state[0].isdigit():
        yield path
        return
    if len(path) > 9:
        raise ValueError(f"event bound exceeded {path}")
    possible = list(moves(state, remove_b))
    if not possible:
        raise ValueError(f"stalled {path}")
    for nxt in possible:
        yield from histories(path + [nxt], remove_b)


def local_paths():
    table = {}
    rows = []
    for call, bit, helper in product("ST", "01", "Ab"):
        initial = ("Q" if call == "S" else "A") + helper + bit
        paths = list(histories([initial]))
        table[call, bit, helper] = paths
        for path in paths:
            exit_no, location, after = path[-1]
            if (exit_no != (bit if call == "S" else "2") or
                    location not in "Ab" or after == bit):
                raise ValueError(f"bad first exit {path}")
            rows.append(" ".join([call] + path))
    exported = lean_rows()
    if sorted(exported) != sorted(rows) or len(set(rows)) != len(rows):
        raise ValueError(f"Lean and Python disagree {Counter(rows) - Counter(exported)} "
                         f"{Counter(exported) - Counter(rows)}")
    print(f"Lean and Python agree on {len(rows)} first-exit histories from {len(table)} starts.")
    return table


def reuse(table):
    # Count complete histories without resetting the helper between calls.
    total = 0
    for word, first, home in product(product("ST", repeat=4), "01", "Ab"):
        frontier = Counter({(first, home): 1})
        for call in word:
            later = Counter()
            for (bit, location), count in frontier.items():
                for path in table[call, bit, location]:
                    _, helper, after = path[-1]
                    later[after, helper] += count
            frontier = later
        if not frontier or any(b != first for b, _ in frontier):
            raise ValueError(f"failed reuse {word} {first} {home}")
        total += sum(frontier.values())
    print(f"All {total} four-call histories restore the bit across 16 words and 4 initial states.")


def fault():
    # Remove barrel B, leaving both arriving tracks connected to its sorter.
    paths = list(histories(["AA0"], remove_b=True))
    early = min(paths, key=len)
    if early[-1] != "2a0":
        raise ValueError(f"expected a premature through exit, got {early}")
    print("Bypassing B allows an early through exit with unchanged bit " + " → ".join(early))


if __name__ == "__main__":
    reuse(local_paths())
    fault()
