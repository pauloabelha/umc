"""Compare both orders using the existing seven-site contact rules."""

from collections import Counter
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "one-barrel"))
from replay import ENTRIES, histories, successors  # noqa: E402


def experiment(word, bit):
    start = f"B{bit}00"
    runs = 0
    for first in histories([ENTRIES[word[0]] + start]):
        # Begin again at the first exit even when the helper is still moving.
        for second in histories([ENTRIES[word[1]] + first[-1][1:]]):
            # Drain only after both requests, to compare identical inventories.
            while second[-1][1] != "B":
                [next_state] = successors(second[-1])
                second.append(next_state)
            events = Counter()
            arms = {}
            for path in (first, second):
                for prev, nxt in zip(path, path[1:]):
                    if prev[:2] == "BB":
                        events["B"] += 1
                        continue
                    [who] = [i for i in (0, 1) if prev[i] != nxt[i]]
                    site = prev[who]
                    events[site] += 1
                    if site in "LR":
                        arms[site] = ("control", "helper")[who]
            sense = bit ^ (word[0] == "T")
            expected = {"LR"[sense]: "control", "LR"[1-sense]: "helper"}
            exits = first[-1][0] + second[-1][0]
            if (second[-1][1:] != start or arms != expected or
                    exits != word.replace("S", str(sense)).replace("T", "2") or
                    events != Counter(B=2, X=4, C=2, H=2, D=2, L=1, R=1)):
                raise ValueError((word, bit, first, second, events, arms))
            runs += 1
    if not runs:
        raise ValueError("no completing history")
    print(f"initial {bit}, {word}: {runs} histories, L={arms['L']}, R={arms['R']}, "
          f"exits={exits.replace('2', 't')}, restored {start}")


if __name__ == "__main__":
    for initial in (0, 1):
        for order in ("ST", "TS"):
            experiment(order, initial)
