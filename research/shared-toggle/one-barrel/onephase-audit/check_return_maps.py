"""Independent finite sanity check of the return-map iteration.

This does not assume or certify that every function can be produced by a
physical or semantic network. The theorem derives its reachable paths.
Enumerating the 16 total maps is only a check on the proof's macro argument.
"""
from itertools import product


def iterate(table: tuple[tuple[int, int], ...], bit: int) -> int | None:
    seen: set[int] = set()
    while bit not in seen:
        seen.add(bit)
        bit, phase = table[bit]
        if phase:
            return bit
    return None


def main() -> None:
    calls = 0
    terminating_both = 0
    complement_both = 0
    surviving_replay = 0
    for table in product(tuple(product(range(2), repeat=2)), repeat=2):
        calls += 1
        outputs = tuple(iterate(table, b) for b in range(2))
        if None in outputs:
            continue
        terminating_both += 1
        if outputs != (1, 0):
            continue
        complement_both += 1
        replay_outputs = tuple(iterate(table, 1 - b) for b in range(2))
        if replay_outputs == (1, 0):
            surviving_replay += 1
        assert replay_outputs == (0, 1)
    print(f"maps={calls}, terminating_both={terminating_both}, "
          f"complement_both={complement_both}, surviving_replay={surviving_replay}")
    assert calls == 16 and complement_both > 0 and surviving_replay == 0


if __name__ == "__main__":
    main()
