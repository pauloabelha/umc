from itertools import product
from collections import defaultdict, Counter, deque
import json

# Literal graph: named physical vertices I0,I1,O0,O1 and added fresh F0/F1.
# Each vertex is paired with bit of original site; wrappers are stateless.
def graph(table,mask):
    public={p:p for p in range(4)}
    edges={(i,b):{table[i,b]} for i,b in product(range(2),range(2))}
    for j in range(2):
        if mask & (1 << j):
            public[j]=4+j
            for b in range(2): edges[4+j,b]={(j,b)}
    return public,edges

def block_automata(table,mask):
    public,edges=graph(table,mask)
    reverse={v:k for k,v in public.items()}
    ordinary=defaultdict(set)
    strict=defaultdict(set)
    for startbit in range(2):
        for p in public:
            # Nonempty raw stutter block.
            ordinary[startbit,(p,p)].add(startbit)
            strict[startbit,(p,p)].add(startbit)
            # Positive actual traversals: move first before noting a boundary.
            seen=set()
            todo=list(edges.get((public[p],startbit),()))
            while todo:
                a,b=todo.pop()
                if (a,b) in seen:continue
                seen.add((a,b))
                if a in reverse:
                    ordinary[startbit,(p,reverse[a])].add(b)
                    if p<2 and a in (2,3):strict[startbit,(p,reverse[a])].add(b)
                todo.extend(edges.get((a,b),()))
    return ordinary, strict

def language_equal(a,b,start):
    # Complete powerset reachability, every nonempty subset accepting.
    todo=[(frozenset([start]),frozenset([start]))]
    seen=set()
    while todo:
        p,q=todo.pop()
        if (p,q) in seen:continue
        seen.add((p,q))
        if bool(p)!=bool(q):return False
        for label in product(range(4),repeat=2):
            pp=frozenset(t for u in p for t in a.get((u,label),()))
            qq=frozenset(t for u in q for t in b.get((u,label),()))
            todo.append((pp,qq))
    return True

def bad_endpoint_masks(table, start, baseline):
    # Enumerate literal unwrapped block paths, distinguish positive arrivals
    # to entrance from idle stutters. Product includes endpoint bitmask.
    public,edges=graph(table,0)
    arcs=defaultdict(set)
    for s,p in product(range(2),range(4)):
        arcs[s].add(((p,p),s,0))
        seen=set()
        todo=list(edges.get((p,s),()))
        while todo:
            a,b=todo.pop()
            if (a,b) in seen:continue
            seen.add((a,b))
            arcs[s].add(((p,a),b,(1<<a) if a<2 else 0))
            todo.extend(edges.get((a,b),()))
    todo=[(start,frozenset([start]),0)]
    seen=set()
    bad=set()
    while todo:
        s,t,m=todo.pop()
        if (s,t,m) in seen:continue
        seen.add((s,t,m))
        if not t:bad.add(m)
        for label,s1,r in arcs[s]:
            t1=frozenset(v for u in t for v in baseline.get((u,label),()))
            todo.append((s1,t1,m|r))
    return bad

counts=Counter(); complete=Counter(); mismatches=[]; check=0; alternatives=[]; nontrivial=[]
for ts in product(tuple(product(range(4),range(2))),repeat=4):
    table=dict(zip(product(range(2),range(2)),ts))
    _, baseline=block_automata(table,0)
    is_total=all(sum(len(baseline.get((s,(p,o)),())) for o in (2,3))==1 for s,p in product(range(2),repeat=2))
    good=[]
    badm=bad_endpoint_masks(table,0,baseline)|bad_endpoint_masks(table,1,baseline)
    for mask in range(4):
        ordinary,strict=block_automata(table,mask)
        assert strict==baseline, (ts,mask)
        ok=all(language_equal(ordinary,strict,s) for s in range(2))
        hit=all(bool(mask&m) for m in badm)
        if hit!=ok:mismatches.append((ts,mask,sorted(badm),ok,hit))
        if ok:good.append(mask)
        check+=1
    assert 3 in good
    if good==[1,2,3]: alternatives.append((ts,sorted(badm),is_total))
    if 3 in badm and not (1 in badm and 2 in badm): nontrivial.append((ts,sorted(badm),is_total))
    k=min(m.bit_count() for m in good)
    counts[k]+=1
    if is_total:complete[k]+=1
print(json.dumps({'tables':sum(counts.values()),'graph_mask_pairs':check,'counts':dict(sorted(counts.items())),'complete':dict(sorted(complete.items())),'bad_witness_hitting_mismatches':len(mismatches),'examples':mismatches[:3],'alternative_minimum':len(alternatives),'alternative_examples':alternatives[:3],'nontrivial_masks':len(nontrivial)},indent=2))
