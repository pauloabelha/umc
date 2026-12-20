#!/usr/bin/env python3
"""Replay all five return-marker calls directly from the literals in Flag.lean.

Usage: python3 flag_audit.py [directory-containing-Flag.lean]
A visit is one primitive flip and route. A boundary exit adds no visit.
This independent check supplements Lean's proof of the full bank equalities.
"""
import argparse
from pathlib import Path
import re
import sys

BOUNDARY = 3332
SITES = 10


def check(condition, message):
    if not condition:
        raise ValueError(message)


def parse(path):
    source = re.sub(r"/-.*?-/|--[^\n]*", "", path.read_text(encoding="utf-8"), flags=re.S)

    def definition(name):
        match = re.search(rf"^def {name}\b[^\n]*?:=(.*?)(?=^\S)", source, re.M | re.S)
        check(match, f"Missing definition {name}")
        return " ".join(match[1].split())

    # The first ten arguments of 'ten' are the active leaves in site order.
    bank = definition("flag").split()
    check(bank == ["ten", "b", "b"] + ["true"] * 8 + ["false"], "Unexpected flag template")
    initial = [[{"b": b, "true": 1}[x] for x in bank[1:-1]] for b in (0, 1)]
    graph = definition("flagGraph")
    triple = r"\((\d+),\s*(\d+),\s*(\d+)\)"
    check(re.sub(triple, "T", graph).split() == ["ten"] + ["T"] * (SITES + 1),
          "Expected ten outlet triples and one padding triple")
    wires = [tuple(map(int, row)) for row in re.findall(triple, graph)]
    check(wires.pop() == (BOUNDARY,) * 3, "Unexpected padding")
    send = int(definition("setPort"))
    query = re.fullmatch(r"(\d+) \* j\.toNat", definition("askPort"))
    check(query, "Unexpected query entry expression")
    ask = [int(query[1]) * j for j in (0, 1)]
    check((send, ask) == (1, [0, 2]), "Unexpected inlet numbering")
    return initial, wires, send, ask


def trace(wires, entry, bank):
    bits, route, port = bank.copy(), [], entry
    while port < BOUNDARY:
        site, blind = divmod(port, 2)
        check(0 <= site < SITES, f"Reached inactive site {site} from entry {entry}")
        check(len(route) < 100, f"No exit within the certified fuel from entry {entry}")
        route.append(port)
        port = wires[site][2 if blind else bits[site]]
        bits[site] ^= 1
    return route, port, bits


def audit(path):
    initial, wires, send, ask = parse(path)
    # The reference values are checked only after a complete, unsteered trace.
    cases = [("SET", send, 0, 3332, 1, 18)]
    for b in (0, 1):
        for j in (0, 1):
            cases.append((f"ASK {j}", ask[j], b, (3335 if b else 3333) + j, 0, 6 if b else 10))
    touched = set()
    print("Call   Old  New  Exit  Visits  Inlet ports in order")
    for name, entry, old, target, new, cost in cases:
        route, exit_port, bits = trace(wires, entry, initial[old])
        check((exit_port, bits, len(route)) == (target, initial[new], cost),
              f"{name}, old={old}: exit={exit_port}, bits={bits}, visits={len(route)}")
        touched.update(p // 2 for p in route)
        print(f"{name:5}  {old:3}  {bits[0]:3}  {exit_port:4}  {len(route):6}  "
              + " ".join(map(str, route)))
    check(touched == set(range(SITES)), f"Unexpected sites visited: {sorted(touched)}")
    print("PASS | Five calls. Sites 0 through 9 visited. All eight auxiliary bits restored.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, nargs="?", default=Path(__file__).resolve().parent)
    root = parser.parse_args().root
    try:
        audit(root / "Flag.lean")
    except (OSError, ValueError) as error:
        sys.exit(f"FAIL | {error}")
