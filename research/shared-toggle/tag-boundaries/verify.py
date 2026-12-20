import json
import sys
from collections import Counter
from itertools import product
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve() / "research/shared-toggle"
sys.path.insert(0, str(ROOT / "minsky-array-terminal"))
sys.path.insert(1, str(ROOT / "tag-cycle-invariant"))
from minsky import TABLE, encode
from runpy import run_path
detect = run_path(str(ROOT / "tag-cycle-invariant" / "verify.py"))["detect"]

RULES = ((0, 1), (1, 0, 2), (0,), None)
LIMIT = 5000

def source(word):
    if word and word[0] == 3:
        return "halt-letter", None
    if len(word) < 2:
        return "short", None
    return "step", word[2:] + RULES[word[0]]

def observe(word):
    try:
        tape, head, q, prefix, code = encode(RULES, word)
    except AssertionError:
        return "encoder-reject", 0, None
    tape = {i: sym for i, sym in tape.items() if sym != "0"}
    assert detect(tape, head, q, prefix, code) == word
    for tick in range(LIMIT+1):
        if tick:
            hit = detect(tape, head, q, prefix, code)
            if hit is not None:
                return "ready", tick, hit
        inst = TABLE[tape.get(head, "0")][q-1]
        if inst is None:
            return "halt", tick, dict(head=head, q=q, nonblank=len(tape),
                                      tape="".join(tape.get(i,"0") for i in range(min(tape),max(tape)+1)))
        sym, move, state = inst
        if sym == "0":
            tape.pop(head, None)
        else:
            tape[head] = sym
        head += 1 if move == "R" else -1
        q = int(state)
    return "cap", LIMIT, None

rows = []
counts = Counter()
for size in range(5):
    for word in product(range(4), repeat=size):
        kind, want = source(word)
        got, tick, value = observe(word)
        key = (kind, got, value == want if kind == "step" else None)
        counts[key] += 1
        rows.append(dict(word=word, source=kind, length_only="short" if len(word)<2 else ("undefined" if word[0]==3 else "step"),
                         expected_next=want, observed=got, tick=tick, witness=value))
print(json.dumps(dict(summary=[[*k,v] for k,v in counts.items()], rows=rows), indent=2))
