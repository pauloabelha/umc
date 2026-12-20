"""Minsky (1967), Table 14.8-1 and printed pp. 278–280; signed tape indices."""
# Order by the printed columns q1 .. q7 and rows y 0 1 A.
# Each entry is: symbol written, direction and target state.
TABLE = {
    "y": ("0L1", "0L1", "yL3", "yL4", "yR5", "yR6", "0R7"),
    "0": ("0L1", "yR2", None, "yR5", "yL3", "AL3", "yR6"),
    "1": ("1L2", "AR2", "AL3", "1L7", "AR5", "AR6", "1R7"),
    "A": ("1L1", "yR6", "1L4", "1L4", "1R5", "1R6", "0R2"),
}

def encode(rules, word):
    """rules/word use zero-based integers; None is the unique halt rule."""
    assert word and sum(p is None for p in rules) == 1
    assert all(p is None or len(p) for p in rules)
    code = []
    n = 1
    for p in rules:
        code.append(n)
        n += 3 if p is None else len(p)
    blocks = ["110101" if p is None else
              "11" + "01".join("0" * code[a] for a in reversed(p))
              for p in rules]
    prefix = "".join(reversed(blocks)) + "11"
    base = len(prefix)
    initial = prefix + "A".join("y" * code[a] for a in word)
    return dict(enumerate(initial)), base, 2, prefix, code

def run(rules, word, limit):
    tape, head, q, prefix, code = encode(rules, word)
    frontier = len(prefix)
    events = []
    for tick in range(limit + 1):
        if q == 2 and head >= frontier and tape.get(head) == "y":
            current = "".join(tape.get(i,"0") for i in range(head, max(tape)+1)).rstrip("0")
            if current and set(current) <= {"A", "y"} and all(len(w) in code for w in current.split("A")):
                program = "".join(tape.get(i,"0") for i in range(frontier))
                if program == prefix:
                    events.append((tick, head, tuple(code.index(len(w))+1 for w in current.split("A"))))
        inst = TABLE[tape.get(head,"0")][q-1]
        if inst is None:
            return events, tick, head, q, "".join(tape.get(i,"0") for i in range(min(tape),max(tape)+1))
        sym, move, target = inst
        tape[head] = sym
        head += 1 if move == "R" else -1
        q = int(target)
    raise RuntimeError("finite test cap reached")

if __name__ == "__main__":
    rules = ((1,), (1, 2), None)
    events, tick, head, q, final = run(rules, (1, 1, 1), 2000)
    print(events)
    print("halt", tick, head, q, final)
    assert [e[2] for e in events[:3]] == [(2,2,2), (2,2,3), (3,2,3)]
    assert q == 3
    print("Minsky's printed example: checkpoints and terminal rule reproduced.")
