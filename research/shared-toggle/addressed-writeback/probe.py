from bus import bus, link
from kernel import Network
from itertools import product
import hashlib
import json

def compile(word):
    g = Network({}, {})
    mem = [bus(g, f"M{a}", bit, 2, 2) for a, bit in enumerate(word)]
    tags = [g.group(f"T{c}{a}", False, 2) for c,a in product(range(2),repeat=2)]
    cuts = []
    for i, (route, (enter, skip)) in enumerate(tags):
        c,a = divmod(i,2)
        reads, writes = mem[a]
        link(g, enter, reads[c][0])
        # Both old-data channels reach the same continuation only after restoration.
        link(g, reads[c], tags[0][0][0])
        g.join(route[1][0],skip[0])
        link(g,skip,tags[i+1][0][0] if i+1<len(tags) else 'no-tag')
        g.join(route[1][1], writes[c][0])
        cuts.append(route[1][1])
        link(g,writes[c],f'caller{c}')
    return g,[lines[0][0] for _,lines in tags],tags[0][0][0],cuts

def at_checkpoint(graph, state, route):
    for site,port,old,out in route:
        assert int(state[site])==old
        state[site]=not state[site]
    return state

schedule = [0,0,3,2,2,1,0,3]
results=[]
for start in product(range(2),repeat=2):
    graph,inlets,common,cuts=compile(start)
    entry_state=graph.bits
    word=list(start)
    for cmd in schedule:
        c,a=divmod(cmd,2)
        out,final,trace=graph.execute(inlets[cmd], entry_state)
        k=next(i for i,row in enumerate(trace) if tuple(row[:2])==common)
        checkpoint=at_checkpoint(graph, dict(entry_state), trace[:k])
        assert all(checkpoint[n]==entry_state[n] for n in checkpoint if n.startswith('M'))
        assert {n[:3] for n in checkpoint if n.startswith('T') and checkpoint[n]!=entry_state[n]}=={f'T{c}{a}'}
        word[a]^=1
        assert final==compile(word)[0].bits and out==f'caller{c}'
        results.append(dict(start=start,command=cmd,common_tick=k,transits=len(trace),
                            outcome=out,word=list(word),trace=trace))
        entry_state=final
graph,inlets,common,cuts=compile((0,1))
assert len(graph.wires)==3*graph.count
cut=cuts[2]
del graph.wires[cut]
try:
    graph.execute(inlets[2], graph.bits)
except KeyError as e:
    assert e.args==(cut,)
else:
    raise AssertionError('cut did not stop path')
g,*_=compile((0,1))
wire_hash=hashlib.sha256(json.dumps(list(g.wires.items())).encode()).hexdigest()
print(json.dumps(dict(sites=g.count,wires=len(g.wires),wire_hash=wire_hash,
                      trials=results,cut=list(cut)),separators=(',',':')))
