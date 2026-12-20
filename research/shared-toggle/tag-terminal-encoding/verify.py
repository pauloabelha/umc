import json
import sys
from pathlib import Path
from runpy import run_path

root = Path(sys.argv[1]).resolve() / "research/shared-toggle"
sys.path.insert(0, str(root / "minsky-array-terminal"))
from minsky import TABLE, encode
detect = run_path(str(root / "tag-cycle-invariant" / "verify.py"))["detect"]

assert TABLE["0"][1] == "yR2"
rules = ((0, 1), (1, 0, 2), (0,), None)
rows = []
for letter in range(len(rules)):
    tape, head, state, prefix, code = encode(rules, (letter,))
    tape = {i:s for i,s in tape.items() if s != "0"}
    for tick in range(5001):
        if tick:
            assert detect(tape, head, state, prefix, code) is None
        step = TABLE[tape.get(head, "0")][state-1]
        assert step is not None
        if state == 2 and all(i < head for i in tape):
            rows.append(dict(letter=letter,tick=tick,head=head,state=state,nonblank=sorted(tape.items())))
            break
        symbol, move, dest = step
        if symbol == "0":
            tape.pop(head, None)
        else:
            tape[head] = symbol
        head += 1 if move == "R" else -1
        state = int(dest)
    else:
        raise AssertionError("no blank-ray entry")
print(json.dumps(rows, separators=(",", ":")))
