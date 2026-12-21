import collections
import itertools
import json
from pathlib import Path
import sys

def relations(wires):
    labels = "XYZ"
    events = []
    for initial, label in itertools.product((0,1), "ST"):
        bits = [initial,0,0]
        point = wires[label]
        seen = set()
        while len(point)==2:
            state = (point,tuple(bits))
            assert state not in seen
            seen.add(state)
            i = labels.index(point[0])
            out = 'common' if not bits[i] else 'short' if point[1]=='A' else 'long'
            bits[i] ^= 1
            port = point[0]+'.'+out
            following = wires[port]
            if len(following)==2:
                events.append((port, ''.join(map(str,bits)), following, initial, label))
            point = following
        assert bits==[1-initial,0,0] and point == (str(initial) if label=='S' else '2')
    return sorted(set(events))

def partitions(keys):
    if not keys:
        yield ()
        return
    first, *rest = keys
    for tail in partitions(rest):
        yield ((first,),)+tail
        for i,g in enumerate(tail):
            yield tail[:i]+((first,)+g,)+tail[i+1:]

wires = dict(line.split() for line in Path(sys.argv[1]).read_text().splitlines())
events = relations(wires)
assert len(events)==len(set(events))
ports = sorted({e[0] for e in events})
assert {p for p in wires if "." in p and len(wires[p])==2}==set(ports)
dest_count = len({e[2] for e in events})
conflicts, edges = [], set()
for a,b in itertools.combinations(events,2):
    if a[0]!=b[0] and a[1]==b[1] and a[2]!=b[2]:
        conflicts.append([a,b])
        edges.add(frozenset([a[0],b[0]]))
valid = [p for p in partitions(ports)
         if all(not any(frozenset(e) in edges for e in itertools.combinations(g,2)) for g in p)]
min_lanes = min(map(len,valid))
best = [p for p in valid if len(p)==min_lanes]

triangle = ('X.common','Y.short','Z.common')
assert len(triangle)==min_lanes and all(
    frozenset(pair) in edges for pair in itertools.combinations(triangle,2))
# Three lanes grouped by source station need only two additional
# observations in total, not a free reader of the entire store.
for port,bits,dest,*_ in events:
    expected = {'X': 'ZA', 'Y': 'ZB' if bits[1]=='1' else 'XB',
                'Z': 'YA' if bits[2]=='1' else 'YB'}[port[0]]
    assert dest==expected

# Physical evidence is post-contact state and crossing IDs, not a merge test.
coverage = collections.Counter()
assert len(list(Path(sys.argv[2]).glob("*.jsonl")))==4
for p in sorted(Path(sys.argv[2]).glob("*.jsonl")):
    for line in p.read_text().splitlines():
        row = json.loads(line)
        if row['cut']:
            continue
        for c in row['calls']:
            initial = int(c['hits'][0]['before'][0]>0)
            assert [int(v>0) for v in c['hits'][0]['before'][1:]]==[0,0]
            for h,n in zip(c["hits"],c["hits"][1:]):
                out,=h["outs"]
                port=h["inlet"][0]+"."+out["name"]
                bits=''.join(str(int(v>0)) for v in h["after"])
                coverage[(port,bits,n["inlet"],initial,c["label"])]+=1
assert set(coverage)==set(events)
print(json.dumps(dict(ports=ports, fixed_lanes=dest_count, memoryless_lanes=min_lanes,
                      best=best, triangle=triangle, witnesses=conflicts,
                      coverage=[[e,coverage[e]] for e in events]),indent=2))
