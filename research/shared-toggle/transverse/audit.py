"""Recompute the gate, receiver and cut scores from the archived measurements."""
from collections import Counter
from itertools import product
from pathlib import Path
import gzip
import json

ROOT = Path(__file__).resolve().parent
SIGNS = {"left": -1, "right": 1}
RATES = (960, 1920)
GRID = list(product((-1, 0, 1), repeat=2))
PAIRS = ("ST", "TS")
MIXED = ("STTS", "TSST")
WORDS = tuple(map("".join, product("ST", repeat=4)))


def require(ok, key):
    if not ok:
        raise ValueError(f"Inconsistent measurement or coverage at {key}")


def retained(run, side):
    event = run["exit"]
    sign = SIGNS[side]
    if not event:
        return False
    return (event["side"] == side and 0 < event["time"] - run["start"] <= 2
            and 0 < event["mm"][1] < 50 and sign * event["velocity"][0] > 0
            and run["flips"] == 1 and sign * run["atExit"] < 0
            and sign * run["final"] <= -0.35 and run["end"] - event["time"] >= .25 - 1e-9)


def plan(name):
    """Every point in the prespecified matrix must appear exactly once."""
    for hz, bit in product(RATES, SIGNS):
        for dx, dz in GRID:
            nominal = (dx, dz) == (0, 0)
            if name in ("open", "lip"):
                if not nominal:
                    continue
                rows = [("shelves", "intact", WORDS), ("shelves", "no-shelves", PAIRS),
                        ("shelves", "no-floor", PAIRS)]
            elif name == "offset":
                rows = [("shelves", mode, MIXED) for mode in ("intact", "no-shelves")]
            elif name == "tracks":
                rows = [("tracks", "intact", PAIRS + ("SS", "TT") if nominal else PAIRS)]
                if nominal:
                    rows.append(("tracks", "cut", PAIRS))
            else:
                rows = [(design, "intact", MIXED) for design in ("tracks", "shelves")]
                if nominal:
                    rows.extend([("tracks", "cut", PAIRS), ("shelves", "no-floor", PAIRS)])
            for design, control, words in rows:
                for word in words:
                    yield hz, bit, dx, dz, design, control, word


def delivery(events, design, side, symbol, start):
    if len(events) != 1:
        return False
    e = events[0]
    if design == "tracks":
        lane = "upper" if symbol == "S" else "lower"
        x, y, z = e["point"]["mm"]
        height = y + (60 if lane == "upper" else 120)
        offset = z - (120 if lane == "upper" else 60)
        return (e["side"] == side and e["lane"] == lane and abs(offset) < 19.5
                and 4 < height < 25 and abs(x - (90 + 390*SIGNS[side])) < 1e-6
                and 0 < e["point"]["time"] - start <= 3
                and e["point"]["velocity"][0] * SIGNS[side] > 0)
    if not 0 < e["time"] - start <= 2.5:
        return False
    x, y, z = e["mm"]
    if symbol == "T":
        return (e["port"] == "through" and abs(z + 470) < 1e-6 and abs(x - 90) < 14
                and -142 < y < -120 and e["velocity"][2] < 0)
    return (e["port"] == side and abs(x - (90 + 210*SIGNS[side])) < 1e-6
            and -10 < y < 12 and 99 < z < 111 and SIGNS[side] * e["velocity"][0] > 0)


def audit(name):
    passed, total, failures = Counter(), Counter(), Counter()
    expected = set(plan(name))
    with gzip.open(ROOT / f"{name}.jsonl.gz", "rt") as f:
        for line in f:
            row = json.loads(line)
            dx, dz = row.get("dx", 0), row.get("dz", 0)
            design = row.get("design", "tracks" if name == "tracks" else "shelves")
            mode = row.get("control", "cut" if row.get("cut") else "intact")
            key = row["hz"], row["bit"], dx, dz, design, mode, row["word"]
            require(key in expected, key)
            expected.remove(key)
            side = row["bit"]
            require("".join(c["input"] for c in row["calls"]) == row["word"], key)
            for i, call in enumerate(row["calls"]):
                events, symbol, run = call["exits"], call["input"], call["run"]
                require(run["start"] == i*3 and run["end"] == i*3+3, key)
                if i:
                    require(run["initial"] == row["calls"][i-1]["run"]["final"], key)
                live = retained(run, side) and SIGNS[side] * run["initial"] > 0
                removed = (mode == "no-shelves" and symbol == "S") or (
                    mode in ("cut", "no-floor") and symbol == "T")
                ok = live and (not events if removed else delivery(events, design, side, symbol, i*3))
                require(ok == call["ok"], key)
                if name in ("center", "offset"):
                    if mode == "no-shelves":
                        ok = live and delivery(events, design, side, "T", i*3)
                    elif live:
                        z = run["exit"]["mm"][2]
                        ok &= z < 90 if symbol == "T" else z > 90
                    require(ok == call[name+"Pass"], key)
                group = "offset" if name == "tracks" and (dx or dz) else mode
                label = f"{design} {group} {symbol}"
                passed[label] += int(ok)
                total[label] += 1
                if not ok:
                    outcome = ",".join(e.get("lane", e.get("port")) for e in events)
                    failures[label + " -> " + (outcome or "no accepted exit")] += 1
                side = "right" if side == "left" else "left"
    require(not expected, expected)
    return {"calls": {k: [passed[k], total[k]] for k in total}, "failures": dict(failures)}


def screen():
    count = Counter()
    expected = set(product(RATES, SIGNS, ("S", "T", "upperNear", "upperFar")))
    for row in json.loads((ROOT / "screen.json").read_text()):
        key = row["hz"], row["bit"], row["input"]
        require(key in expected, key)
        expected.remove(key)
        symbol = row["input"]
        z = row["exit"]["mm"][2]
        whole = retained(row, row["bit"]) and (z <= 79 if symbol in ("T", "upperNear") else z >= 101)
        require(whole == row["whole"], key)
        count[symbol] += int(whole)
    require(not expected, expected)
    return {k:[n,4] for k,n in count.items()}


if __name__ == "__main__":
    results = {"whole-ball clearance": screen()}
    for group in ("lip", "open", "offset", "tracks", "center"):
        results[group] = audit(group)
    print(json.dumps(results, indent=2, sort_keys=True))
