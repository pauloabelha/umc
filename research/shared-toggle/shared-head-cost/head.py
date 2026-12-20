"""Two memory bits and one explicit shared head, with fixed wires only."""
from itertools import product
import json
from kernel import Network
from bus import bus,link

def compile_head(head, m0, m1):
    g=Network({}, {})
    read, flip=bus(g,"head",head,1,2)
    entry, exits=read[0]
    for address, old in enumerate((m0,m1)):
        site=g.part(f"memory{address}",old)
        g.join(exits[address], (site,"switch"))
        # Unused blind entrance has its own deliberately unconnected wire.
        g.join((site,"L"),"unreachable")
        for observed_bit in range(2):
            f=flip[observed_bit]
            g.join((site,observed_bit), f[0])
    for b, f in enumerate(flip):
        link(g,f,f"old:{b}")
    assert len(g.wires)==3*g.count
    return g,entry

def check():
    receipts=[]
    for orig in product(range(2),repeat=3):
        g,p=compile_head(*orig)
        h,*m=orig
        state=g.bits
        for attempt in range(4):
            old=m[h]
            result,next_state,trace=g.execute(p,state)
            target=[1-h,*[v^(i==h) for i,v in enumerate(m)]]
            assert result==f"old:{old}"
            assert next_state==compile_head(*target)[0].bits
            visited=[label for label,_,_,_ in trace if label.startswith("memory")]
            assert len(visited)==1 and visited[0].startswith(f"memory{h}.")
            receipts.append(dict(start=orig,attempt=attempt,old=[h,*m],
                                 new=target,output=result,steps=len(trace),trace=trace))
            h,*m=target
            state=next_state
    cut_cases=0
    for address,old in product(range(2),repeat=2):
        g,p=compile_head(address,old,old)
        site=next(s for s in g.bits if s.startswith(f"memory{address}."))
        del g.wires[site,old]
        try:
            g.execute(p,g.bits)
        except KeyError as ex:
            assert ex.args==((site,old),)
        else:
            raise AssertionError("cut return still advances")
        cut_cases+=1
    g,p=compile_head(0,0,0)
    print(json.dumps(dict(primitive_sites=g.count,fixed_wires=len(g.wires),
                         entry=p,wiring=list(g.wires.items()),initial=g.bits,
                         rejected_return_cuts=cut_cases,cases=receipts),
                     separators=(",",":")))
if __name__=="__main__":
    check()
