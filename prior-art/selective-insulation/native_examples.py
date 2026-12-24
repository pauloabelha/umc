"""Exhaustive language comparison for repository certificate circuits.

Two interfaces: the distinct inputs in first-exit claims (intended);
then every primitive input exposed (deliberately enlarged). This is a
finite operational comparison of those exact certified examples, NOT
of the complete published machines. All retained stores are enumerated.
"""
import hashlib
import itertools
import json
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def position(obj):
    if "exit" in obj:
        return ("o", obj["exit"]["port"])
    p = obj["inlet"]
    return ("i", p["site"], p["port"])

def next_step(c, pos, st):
    if pos[0] == "o":
        return None
    _, site, port = pos
    part = c["sites"][site]
    matches = [r for r in part["component"]["rows"]
               if r["inlet"] == port and r["old"] == st[site]]
    assert len(matches) <= 1
    if not matches:
        return None
    row = matches[0]
    t = list(st)
    t[site] = row["new"]
    return position(part["wires"][row["outlet"]]), tuple(t)

def language_tables(c, public, stores, protected):
    exits = [("o", o) for o in range(c["exitCount"])]
    ordinary, strict = {}, {}
    allpub = public + exits
    for s in stores:
        obs = {(p,p,s) for p in allpub}
        final = {(p,p): s for p in allpub}
        for p in public:
            seen = set()
            config = (p,s)
            while config not in seen:
                seen.add(config)
                config = next_step(c,*config)
                if config is None:
                    break
                q,t = config
                if q in exits:
                    obs.add((p,q,t))
                    final[p,q] = t
                    break
                if q in public and q not in protected:
                    obs.add((p,q,t))
        ordinary[s],strict[s] = obs, final
    return ordinary,strict

def bad_word(ordinary,strict,s):
    seen = {(s,s)}
    q = deque([(s,s,[])])
    while q:
        a,b,w = q.popleft()
        for i,o,t in sorted(ordinary[a]):
            v = strict[b].get((i,o))
            word = w + [(i,o)]
            if v is None:
                return word
            if (t,v) not in seen:
                seen.add((t,v))
                q.append((t,v,word))
    return None

def masks(c,public,stores):
    legal = []
    witnesses = []
    for size in range(len(public)+1):
        for subset in itertools.combinations(public,size):
            ordinary,strict = language_tables(c,public,stores,set(subset))
            bad = next(({"state": s, "word": w} for s in stores
                        if (w := bad_word(ordinary,strict,s)) is not None),None)
            if bad is None:
                legal.append(subset)
            elif size == 0:
                witnesses.append(bad)
        if legal:
            return {"min_protected":size,"min_masks":legal,"unprotected_bad":witnesses}
    raise AssertionError("full protection must suffice")

result = {}
for name in ("bickford","pitt","umc","ani"):
    src = ROOT / "certificates" / (name+".json")
    data = src.read_bytes()
    d = json.loads(data)
    c = d["circuit"]
    all_inputs = [("i",i,p) for i,site in enumerate(c["sites"])
                  for p in range(site["component"]["inputCount"])]
    public = sorted({position(cl["initial"]["pos"]) for cl in d["claims"]})
    stores = list(itertools.product(*(range(site["component"]["stateCount"]) for site in c["sites"])))
    # Verify exact archived first-exit claims as separate checks.
    for cl in d["claims"]:
        config = (position(cl["initial"]["pos"]),tuple(cl["initial"]["state"]))
        for _ in range(cl["steps"]):
            config = next_step(c,*config)
            assert config is not None
        assert config == (position(cl["expected"]["pos"]),tuple(cl["expected"]["state"]))
        assert config[0][0] == "o"
    result[name] = {
        "source_sha256":hashlib.sha256(data).hexdigest(),
        "stores":len(stores),"claims_replayed":len(d["claims"]),
        "declared_interface":public,"declared_result":masks(c,public,stores),
        "expanded_interface":all_inputs,"expanded_result":masks(c,all_inputs,stores)}
print(json.dumps(result,indent=2))
