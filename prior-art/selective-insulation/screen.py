"""Frozen finite one-site screening: 2 input locations, 2 terminal locations,
2 stores. All 8^4 total primitive tables. Path blocks may stop at unwrapped
input locations or outputs; stutter at any named public location is inert.
Strict blocks traverse until terminal or repeated (position,store).
Product reachability checks all finite histories, not a length cutoff.
This is an explicit finite model experiment, not a Lean theorem."""
from itertools import product
from collections import Counter, deque
import json
def transitions(table,s,w,strict):
    out={(p,p,s) for p in range(4)}
    for entry in range(2):
        p,t=entry,s
        seen=set()
        while (p,t) not in seen:
            seen.add((p,t))
            p,t=table[2*p+t]
            if p>=2:
                out.add((entry,p,t)); break
            if not strict and not (w>>p)&1:
                out.add((entry,p,t))
    return out
def bad(table,s,w):
    ordinary=[transitions(table,t,w,False) for t in range(2)]
    strict=[{(a,b):u for a,b,u in transitions(table,t,0,True)} for t in range(2)]
    q=deque([(s,s,[])])
    seen={(s,s)}
    while q:
        a,b,h=q.popleft()
        for i,o,t in sorted(ordinary[a]):
            u=strict[b].get((i,o))
            h1=h+[(i,o)]
            if u is None:return h1
            if (t,u) not in seen:
                seen.add((t,u));q.append((t,u,h1))
    return None
counts=Counter(); complete_counts=Counter(); ex={}
for table in product(tuple(product(range(4),range(2))),repeat=4):
    complete=all(sum(i==j and o>=2 for i,o,_ in transitions(table,s,0,True))==1 for j,s in product(range(2),repeat=2))
    good=[w for w in range(4) if all(bad(table,s,w) is None for s in range(2))]
    assert 3 in good
    assert all(v in good for w in good for v in range(4) if w&v==w)
    k=min(w.bit_count() for w in good)
    counts[k]+=1
    if complete:complete_counts[k]+=1
    if complete and k==1 and 'one' not in ex:ex['one']={'table':table,'valid_masks':good,'bad_unwrapped':[bad(table,s,0) for s in range(2)]}
    if complete and k==2 and 'two' not in ex:ex['two']={'table':table,'valid_masks':good,'bad_unwrapped':[bad(table,s,0) for s in range(2)]}
    if complete and k==0 and any(p<2 for p,t in table) and 'harmless_feedback' not in ex:ex['harmless_feedback']={'table':table,'valid_masks':good}
print(json.dumps(dict(all_tables=counts,all_completing=complete_counts,examples=ex),indent=2))
