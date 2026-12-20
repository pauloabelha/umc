"""Independent structural checkpoint detector; only the pinned data are imported."""
import hashlib
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(sys.argv[1]).resolve() /
                       "research/shared-toggle/minsky-array-terminal"))
from minsky import TABLE, encode

RULES = ((0, 1), (1, 0, 2), (0,), None)
INPUT = (1, 0, 2, 1)
MAX_MICROSTEPS = 5000

def detect(tape, head, state, program, code):
    """Return queue only at an exact (possibly right-translated) ready image."""
    if state != 2 or head < len(program) or tape.get(head) != "y":
        return None
    if any(tape.get(i, "0") != character for i, character in enumerate(program)):
        return None
    if any(i < 0 or len(program) <= i < head for i in tape):
        return None
    encoded = "".join(tape.get(i, "0") for i in range(head, max(tape) + 1))
    blocks = encoded.split("A")
    if any(set(block) != {"y"} or len(block) not in code for block in blocks):
        return None
    return tuple(code.index(len(block)) for block in blocks)

def source_step(word):
    assert len(word) >= 2 and RULES[word[0]] is not None
    return word[2:] + RULES[word[0]]

def main():
    tape, head, state, program, code = encode(RULES, INPUT)
    tape = {i:v for i,v in tape.items() if v != "0"}
    expected = INPUT
    boundaries = []
    digest = hashlib.sha256()
    for tick in range(MAX_MICROSTEPS + 1):
        hit = detect(tape, head, state, program, code)
        digest.update((json.dumps([tick, head, state, sorted(tape.items())],
                                  separators=(",", ":")) + "\n").encode())
        if hit is not None:
            assert hit == expected, (tick, head, hit, expected)
            if boundaries:
                assert head > boundaries[-1]["head"]
            boundaries.append(dict(tick=tick, head=head, word=hit,
                                   tape="".join(tape.get(i,"0") for i in range(max(tape)+1))))
            if len(boundaries) == 4:
                break
            expected = source_step(expected)
        inst = TABLE[tape.get(head, "0")][state-1]
        assert inst is not None, ("premature halt", tick)
        symbol, direction, target = inst
        if symbol == "0":
            tape.pop(head, None)
        else:
            tape[head] = symbol
        head += 1 if direction == "R" else -1
        state = int(target)
    else:
        raise AssertionError("fewer than four exact structural checkpoints")
    bad_work = tape | {len(program): "A"}
    bad_program = tape | {0: "y"}
    wrong, wronghead, wrongstate, _, _ = encode(RULES, (0, 0))
    wrong = {i:v for i,v in wrong.items() if v != "0"}
    assert detect(wrong, wronghead+1, wrongstate, program, code) is None
    assert detect(bad_work, head, state, program, code) is None
    assert detect(bad_program, head, state, program, code) is None
    assert detect(wrong, wronghead, wrongstate, program, code) == (0, 0)
    print(json.dumps(dict(rules=RULES, unary_code=code, boundaries=boundaries,
                          all_microstates_sha256=digest.hexdigest(),
                          malformed_images_rejected=3,
                          wrong_but_well_formed_image_accepted=True), indent=2))

if __name__ == "__main__":
    main()
