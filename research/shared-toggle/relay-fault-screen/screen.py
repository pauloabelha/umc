"""Exhaustive discrete sorter fault screen; no Lean or physics dependency."""
from itertools import product
import json

ROUTES = (dict(a="B", L="0", R="1", b="2"), dict(a="Q", L="B", R="B", b="A"))
FAULTS = tuple(product(range(2), ROUTES[0], ("block", "swap")))
CASES = tuple((bit, "".join(word)) for length in range(1, 5)
              for bit, word in product("01", product("ST", repeat=length)))


def successors(state, fault):
    control, helper, bit = state
    if control == helper and control in "AB":
        yield control.lower(), helper.lower(), bit
        return
    for material, (position, routes) in enumerate(zip(state[:2], ROUTES)):
        result = list(state)
        if position == "Q":
            result[material] = "LR"[int(bit)]
            result[2] = str(1 - int(bit))
        elif position in routes:
            if fault and fault[:2] == (material, position):
                if fault[2] == "block":
                    continue
                result[material] = ROUTES[1 - material][position]
            else:
                result[material] = routes[position]
        else:
            continue
        yield tuple(result)


def check(bit, word, fault, full):
    pending = [(0, ("Q" if word[0] == "S" else "A", "A", bit))]
    seen = set()
    while pending:
        node = pending.pop()
        if node in seen:
            continue
        seen.add(node)
        index, state = node
        control, helper, stored = state
        if full and helper.isdigit():
            continue
        if not control.isdigit():
            pending.extend((index, nxt) for nxt in successors(state, fault))
            continue
        expected = str(int(bit) ^ (index % 2)) if word[index] == "S" else "2"
        if control != expected:
            continue
        if full and (stored != str(int(bit) ^ ((index + 1) % 2)) or helper not in "Ab"):
            continue
        if index + 1 == len(word):
            return True
        entry = "Q" if word[index + 1] == "S" else "A"
        pending.append((index + 1, (entry, helper, stored)))
    return False


def audit(full):
    masks = [sum(1 << i for i, fault in enumerate(FAULTS) if not check(*case, fault, full))
             for case in CASES]
    target = 0
    for mask in masks:
        target |= mask
    best = {0: (0, ())}
    for case, mask in zip(CASES, masks):
        for covered, (cost, suite) in tuple(best.items()):
            merged = covered | mask
            pick = (cost + len(case[1]), suite + (case,))
            if merged not in best or pick < best[merged]:
                best[merged] = pick
    return {"minimum_test_calls": best[target][0], "suite": best[target][1],
            "first_witness": [
                [*fault, next((case for case, mask in zip(CASES, masks) if mask & (1 << i)), None)]
                for i, fault in enumerate(FAULTS)]}


def main():
    assert all(check(*case, None, True) for case in CASES)
    print(json.dumps({"starts_and_words": len(CASES), "faults": len(FAULTS),
                      "control_exit_only": audit(False), "full_oracle": audit(True)}, indent=2))


if __name__ == "__main__":
    main()
