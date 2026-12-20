"""Read-only observer around the pinned deterministic interpreter."""
import ast
import json
import sys
from pathlib import Path
root = Path(sys.argv[1]) / 'research/shared-toggle'
sys.path.insert(0, str(root / 'minsky-array-terminal'))
from minsky import TABLE, encode

fixture = ast.parse((root / 'minsky-parity/verify.py').read_text())
assignment = next(a for a in fixture.body if isinstance(a, ast.Assign)
                  and isinstance(a.targets[0], ast.Name)
                  and a.targets[0].id == 'base_rules')
rules = dict((head, tuple(body.split())) for head, body in
             (rule.split(':') for rule in ast.literal_eval(assignment.value).split(';')))
for head in 'A0 a0 B0 b0 A1 a1 B1 b1'.split():
    rules[head] = (head, head)
rules['H'] = None
alphabet = tuple(rules)
index = {head: i for i, head in enumerate(alphabet)}
production = tuple(None if p is None else tuple(map(index.__getitem__, p))
                   for p in rules.values())

def test(m):
    word = ('A', 'a', 'a', 'a', 'B') + ('b',) * (2*m+1)
    target = (f'A{m}',) + (f'a{m}',) * 5 + (f'B{m}', f'b{m}')
    trace = [word]
    for _ in range(11+m):
        w = trace[-1]
        assert len(w) >= 2 and rules[w[0]] is not None
        trace.append(w[2:] + rules[w[0]])
    assert trace[-1] == target and target not in trace[:-1]
    tape, head, state, prog, sizes = encode(production, tuple(map(index.__getitem__, word)))
    tape = {i:x for i,x in tape.items() if x != '0'}
    shapes = dict(zip(sizes, alphabet))
    prefix = {i:x for i,x in enumerate(prog) if x != '0'}
    observations = []
    for tick in range(5_000_001):
        x = tape.get(head, '0')
        if state == 2 and x == 'y' and head >= len(prog) and not any(
                i < 0 or len(prog) <= i < head for i in tape):
            if {i:x for i,x in tape.items() if i < len(prog)} == prefix:
                blocks = ''.join(tape.get(i, '0') for i in range(head, max(tape)+1)).split('A')
                if all(len(b) in shapes and b == 'y'*len(b) for b in blocks):
                    decoded = tuple(shapes[len(b)] for b in blocks)
                    if decoded != trace[len(observations)]:
                        return dict(m=m, result='wrong-first-checkpoint', tick=tick, got=decoded)
                    observations.append(tick)
                    if len(observations) == len(trace):
                        return dict(m=m, result='pass', moves=tick, tag_steps=len(trace)-1,
                                    min_queue=min(map(len, trace)), checkpoints=observations)
        if tick == 5_000_000:
            return dict(m=m, result='step-cap', checkpoints=observations)
        command = TABLE[x][state-1]
        if command is None:
            return dict(m=m, result='early-halt', tick=tick, checkpoints=observations)
        y, direction, following = command
        if y == '0':
            tape.pop(head, None)
        else:
            tape[head] = y
        head += 1 if direction == 'R' else -1
        state = int(following)

for m in (0, 1):
    print(json.dumps(test(m), sort_keys=True), flush=True)
