"""Find the least per-edge lift tiers for the optimistic staged head model."""
import itertools
import json
import math
from pathlib import Path
import sys

data, wires_path = map(Path, sys.argv[1:])
wires = dict(line.split() for line in wires_path.read_text().splitlines())
edge_ports = {p: q for p,q in wires.items() if "." in p and len(q)==2}
samples = {p: [] for p in edge_ports}
for f in sorted(data.glob("*.jsonl")):
    for line in f.read_text().splitlines():
        row = json.loads(line)
        if row["cut"]:
            continue
        for call in row["calls"]:
            for h, h_next in itertools.zip_longest(call["hits"],call["hits"][1:]):
                assert len(h["outs"])==1
                o, = h["outs"]
                p = h["inlet"][0] + "." + o["name"]
                if h_next is None:
                    assert p not in edge_ports
                    continue
                assert edge_ports[p]==h_next["inlet"]
                head = max(y+(sum(v*v for v in vel)+.011**2*sum(w*w for w in spin))/(2*9.81)
                       for y, vel, spin in o["energy"])
                samples[p].append(head)
assert all(samples.values())
target_m = {'A':.073,'B':.150}
cell_m = .060
edges = {}
for p, v in edge_ports.items():
    credit = max(samples[p])
    cells = (target_m[v[1]]-credit)/cell_m
    # Positions and budgets are integer cells; don't round a near tie.
    assert abs(cells-round(cells)) > 1e-6
    edges[p] = (v,len(samples[p]),credit,math.ceil(cells))

def allocation(y,z):
    datum = {'X':0, 'Y':y, 'Z':z}
    return {p:max(0,n+datum[q[0]]-datum[p[0]]) for p,(q,_,_,n) in edges.items()}

flat = allocation(0,0)
incumbent = sum(flat.values())
# Each edge of any solution costing <= incumbent satisfies
# datum[dest] - datum[src] <= incumbent - n. Thus paths both
# directions, at most two hops each here, bound Y and Z in both directions.
assert {('X','Z'),('Z','Y'),('Y','X')} <= {(p[0],q[0]) for p,(q,_,_,_) in edges.items()}
bound = 2*(incumbent + max(abs(n) for _,_,_,n in edges.values()))
solutions = []
best = incumbent
for y,z in itertools.product(range(-bound,bound+1),repeat=2):
    counts = allocation(y,z)
    total = sum(counts.values())
    if total < best:
        best, solutions = total,[]
    if total == best:
        solutions.append([y,z,counts])
# Two edge-disjoint cycles give an offset-independent lower certificate.
cycles = [('X.long','Z.long','Y.short'), ('Y.common','Z.common')]
assert len({p for cycle in cycles for p in cycle})==sum(map(len,cycles))
for cycle in cycles:
    assert all(edges[p][0][0]==q[0] for p,q in zip(cycle,cycle[1:]+cycle[:1]))
cycle_floors = [sum(edges[p][3] for p in cycle) for cycle in cycles]
assert sum(cycle_floors)==best
witness = min(solutions,key=lambda item:max(item[2].values()))
print(json.dumps(dict(edges=edges,flat=flat,flat_total=incumbent,search_bound=bound,
                      cycles=cycles,cycle_floors=cycle_floors,minimum=best,
                      number_of_optima=len(solutions),lowest_peak_witness=witness),indent=2))
