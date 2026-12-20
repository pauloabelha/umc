"""Check the Lean executable against a literal, independent two-gadget table."""
import csv
import itertools
import sys

TABLE = {
    ("line", 0): ("L", 1),
    ("line", 1): ("L", 0),
    ("switch", 0): ("0", 1),
    ("switch", 1): ("1", 0),
}
WIRE = {
    "A": (("B", "line"), ("A", "switch")),
    "B": (("A", "line"), ("B", "switch")),
}


def route(bit, word):
    latch = {"A": bit, "B": bit}
    out = []
    for entry in word:
        for target, port in WIRE[entry]:
            exit_, latch[target] = TABLE[(port, latch[target])]
        out.append(entry + exit_)
    return ";".join(out), f"{latch['A']}{latch['B']}"


expected = {
    (b, "".join(word)): route(b, word)
    for n in range(7)
    for word in itertools.product("AB", repeat=n)
    for b in (0, 1)
}
actual = {}
for bit, word, output, state in csv.reader(sys.stdin):
    key = int(bit), word
    if key in actual:
        raise ValueError(f"duplicate trace: {key}")
    actual[key] = output, state
if expected != actual:
    raise ValueError(f"expected {len(expected)} matching cases, got {len(actual)}")
print(f"Matched {len(actual)}/{len(expected)} exact traces (two initial states, lengths 0–6).")
