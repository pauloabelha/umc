"""Rescore the experiment from the raw release, gate and receiver events."""
from collections import Counter, defaultdict
from hashlib import sha256
from itertools import product
import json
import sys


def planned(rolling):
    for hz, bit in product((960, 1920), ("left", "right")):
        if rolling:
            for speed, shift in product((.45, .475, .50), (-1, 0, 1)):
                yield hz, bit, "RRSS", speed, shift
            continue
        for dx, dz, word in product((-1, 0, 1), (-1, 0, 1), ("RRSS", "SRRS")):
            yield hz, bit, word, dx, dz, False, 115
        for word in ("RS", "SR"):
            yield hz, bit, word, 0, 0, True, 115
        if bit == "left":
            yield hz, bit, "R", 0, 0, False, 90


def require(ok, key):
    if not ok:
        raise ValueError(f"Invalid measurement or coverage at {key}")


def delivered(exits, sign, reset, start):
    if len(exits) != 1:
        return False
    point = exits[0]["point"]
    x, y, z = point["mm"]
    floor, center = (-120, 60) if reset else (-60, 120)
    return (abs(x - (90 + 390 * sign)) < 1e-6 and 4 < y - floor < 25
            and abs(z - center) < 19.5 and point["velocity"][0] * sign > 0
            and 0 < point["time"] - start <= 3)


def audit(rows, rolling=False):
    pending = set(planned(rolling))
    digest = sha256()
    counts, passes = Counter(), Counter()
    stats = defaultdict(list)
    failures = []
    for line in rows:
        digest.update(line)
        row = json.loads(line)
        columns = ("hz", "bit", "word")
        columns += ("speed", "shift") if rolling else ("dx", "dz", "cut", "x")
        key = tuple(row[k] for k in columns)
        require(key in pending, key)
        pending.remove(key)
        hz, bit, word = key[:3]
        if rolling:
            cut = centered = False
            phase = "rolling"
        else:
            require(row["y"] == 80 and row["z"] == 81.5, key)
            cut, centered = row["cut"], row["x"] == 90
            phase = "centered" if centered else "no_lower" if cut else "intact"
        require("".join(c["input"] for c in row["calls"]) == word, key)
        old = int(bit == "right")
        for i, call in enumerate(row["calls"]):
            run, exits, symbol = call["run"], call["exits"], call["input"]
            require(run["start"] == i * 3 and run["end"] == (i+1) * 3, key)
            if i:
                require(run["initial"] == row["calls"][i-1]["run"]["final"], key)
            reset = symbol == "R" and not centered
            new = 0 if reset else 1 - old
            sign = 1 - 2 * new
            gate = run["exit"]
            gate_ok = bool(gate and 0 < gate["time"] - run["start"] <= 2
                           and abs(gate["mm"][0] - (90 + 90 * sign)) < 1e-6
                           and 0 < gate["mm"][1] < 50 and gate["velocity"][0] * sign > 0
                           and run["flips"] == int(new != old)
                           and run["initial"] * (2 * old - 1) >= .35
                           and run["atExit"] * sign < 0 and run["final"] * sign <= -.35)
            track_ok = (not exits if cut and reset else
                        delivered(exits, sign, reset, run["start"]))
            ok = gate_ok and (centered or track_ok)
            # The center control must violate the reset contract.
            require(call["ok"] == (ok and not centered), (key, i))
            feed_ok = True
            if rolling and reset:
                lip = [p for p in row["lip"] if run["start"] < p["time"] <= run["end"]]
                fall = [p for p in row["fall"] if run["start"] < p["time"] <= run["end"]]
                feed_ok = bool(gate and len(lip) == len(fall) == 1
                               and lip[0]["time"] < fall[0]["time"] < gate["time"]
                               and abs(lip[0]["mm"][0] - 60) < 1e-6
                               and abs(lip[0]["mm"][1] - 131) <= 2
                               and lip[0]["velocity"][0] > 0
                               and abs(fall[0]["mm"][1] - 80) < 1e-6
                               and fall[0]["velocity"][1] < 0)
                if feed_ok:
                    stats["R_fall_x_mm"].append(fall[0]["mm"][0])
                    stats["R_lip_speed_m_s"].append(lip[0]["velocity"][0])
                ok = ok and feed_ok
            group = f"{phase}/{symbol}{old}"
            counts[group] += 1
            passes[group] += int(ok)
            if not ok:
                failures.append(dict(key=key, call=i, gate_ok=gate_ok, track_ok=track_ok, feed_ok=feed_ok))
            if ok and phase in ("intact", "rolling"):
                stats[symbol + "_gate_z_mm"].append(gate["mm"][2])
                point = exits[0]["point"]
                stats[symbol + "_receiver_offset_mm"].append(abs(point["mm"][2] - (60 if reset else 120)))
                stats[symbol + "_receiver_speed_m_s"].append(sign * point["velocity"][0])
                stats[symbol + "_delivery_s"].append(point["time"] - run["start"])
            old = new
    require(not pending, pending)
    return dict(trace_sha256=digest.hexdigest(),
                outcomes={k: dict(passed=passes[k], total=v) for k, v in counts.items()},
                ranges={k: [min(v), max(v)] for k, v in stats.items()},
                failures=failures)


if __name__ == "__main__":
    print(json.dumps(audit(sys.stdin.buffer, "--rolling" in sys.argv), indent=2, sort_keys=True))
