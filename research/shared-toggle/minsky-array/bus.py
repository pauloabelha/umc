"""Shared cells with n nondestructive reads and k flip-only ports."""
from itertools import product
import json
from kernel import Network

def bus(g, name, initial, n, k):
    assert n >= 1 and k >= 0
    m = (n - 1) + 2*n + k
    copies = [g.group(f"{name}.{j}", initial, m) for j in range(n)]

    def chain(routes):
        assert routes
        for (_, outputs), (inlet, _) in zip(routes, routes[1:]):
            for out in outputs:
                g.join(out, inlet)
        return routes[0][0], routes[-1][1]

    reads = []
    for j, (branch, _) in enumerate(copies):
        # For each target copy i != j, map other-reader j to one private
        # mark line of that copy. Its switch is never used on this path.
        marks = [lines[j if j < i else j-1]
                 for i, (_, lines) in enumerate(copies) if i != j]
        entry, selected = chain(marks + [branch])
        public = []
        for bit, out in enumerate(selected):
            restore = chain([lines[n-1+2*j+bit] for _, lines in copies])
            g.join(out, restore[0])
            assert len(restore[1]) == 1
            public.extend(restore[1])
        reads.append((entry, tuple(public)))

    flips = [chain([lines[3*n-1+j] for _, lines in copies]) for j in range(k)]
    return reads, flips

def link(g, route, dest):
    for out in route[1]:
        g.join(out, dest)

def slice_graph(h, l):
    g = Network({}, {})
    high, hflip = bus(g,"H",h,2,1)
    low, lflip = bus(g,"L",l,4,4)
    for q, (entry, cases) in enumerate(high):
        for a, out in enumerate(cases):
            g.join(out, low[2*q+a][0])
    hwrite = hflip[0]
    link(g,hwrite,"R6")
    q20, q21, q31, q34 = lflip
    for route,dest in zip(lflip,("R2","L1","L3","L4")):
        link(g,route,dest)
    redirects = (
        (q20[0], q21[0]),
        (q20[0], hwrite[0]),
        ("halt", "L3"),
        (q31[0], q34[0]),
    )
    for (_, outs), ends in zip(low, redirects):
        for p,d in zip(outs,ends):
            g.join(p,d)
    assert len(g.wires) == 3*g.count
    return g, [t[0] for t in high]

TABLE = (
    {(0,0): ("R2",(0,1)), (0,1): ("L1",(0,0)),
     (1,0): ("R2",(1,1)), (1,1): ("R6",(0,1))},
    {(0,0): ("halt",(0,0)), (0,1): ("L3",(0,1)),
     (1,0): ("L3",(1,1)), (1,1): ("L4",(1,0))}
)

def screen_bus():
    rows = []
    for n, k in [(1,0),(1,2),(2,0),(3,1),(4,4)]:
        for b in (False,True):
            g = Network({}, {})
            reads, flips = bus(g,"B",b,n,k)
            cmds = [(f"R{i}",p,False) for i,p in enumerate(reads)]
            cmds += [(f"F{i}",p,True) for i,p in enumerate(flips)]
            for label, p, flip in cmds:
                if flip:
                    link(g,p,label)
                else:
                    for j,o in enumerate(p[1]):
                        g.join(o,f"{label}{j}")
            state = g.bits
            current = b
            for label,p,flip in cmds + list(reversed(cmds)):
                old = current
                out,state,trace = g.execute(p[0],state)
                assert out == (label if flip else f"{label}{int(old)}")
                current ^= flip
                expected = Network({}, {})
                bus(expected,"B",current,n,k)
                assert expected.bits == state
                rows.append(dict(reads=n,writes=k,start=b,cmd=label,
                                 before=old,after=current,ticks=len(trace)))
    return rows

def screen_slice():
    rows = []
    for h,l in product(range(2),repeat=2):
        start=h,l
        # Inventory the 8 independent table rows and stress mixed methods,
        # using one persistent state per word; halt is a terminal boundary.
        for word in [(0,), (1,), (0,1,0,1,0,1), (1,0,1,0,1,0), (1,1,0,0,1)]:
            g, entry = slice_graph(h,l)
            state = g.bits
            s = start
            for i,q in enumerate(word):
                out,state,trace = g.execute(entry[q],state)
                expect,n = TABLE[q][s]
                assert (out,state) == (expect,slice_graph(*n)[0].bits)
                rows.append(dict(start=start,word=word,index=i,
                                 q=q+2,old=s,exit=out,new=n,ticks=len(trace),
                                 trace=trace))
                s = n
                if out == "halt":
                    break
    return rows

if __name__ == "__main__":
    bundle = {"bus":screen_bus(),"slice":screen_slice()}
    graph, inlets = slice_graph(0,0)
    bundle["slice_wiring"] = {"ports":inlets,"state_00":graph.bits,
                               "wires":list(graph.wires.items())}
    for inlet in inlets:
        cut, ports = slice_graph(1,1)
        del cut.wires[(inlet[0],"L")]
        try:
            cut.execute(inlet,cut.bits)
        except KeyError as err:
            assert err.args == ((inlet[0],"L"),)
        else:
            raise AssertionError("cut wire did not stop the operation")
    bundle["input_cuts_rejected"] = len(inlets)
    print(json.dumps(bundle,separators=(",",":")))
