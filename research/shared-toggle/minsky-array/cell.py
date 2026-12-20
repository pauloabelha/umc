"""Static compiler of one Minsky 7x4 cell, using the shared-bit bus."""
from itertools import product
import json
from bus import bus, link
from kernel import Network
from minsky import TABLE

ENC = {"0": (0,0), "y": (0,1), "1": (1,0), "A": (1,1)}
DEC = {bits:s for s,bits in ENC.items()}

# Independent expected arc table in the publication's symbol-major order;
# stored as state-major strings in this verification fixture, not read by build.
EXPECT = (
    ("L1/0","L1/0","L2/1","L1/1"),
    ("R2/y","L1/0","R2/A","R6/y"),
    ("halt/0","L3/y","L3/A","L4/1"),
    ("R5/y","L4/y","L7/1","L4/1"),
    ("L3/y","R5/y","R5/A","R5/1"),
    ("L3/A","R6/y","R6/A","R6/1"),
    ("R6/y","R7/0","R7/1","R2/0"),
)

def compiler(symbol):
    g = Network({}, {})
    h,l = ENC[symbol]
    updates = {}
    for q in range(1,8):
        for s,(old_hi, old_lo) in ENC.items():
            t = TABLE[s][q-1]
            if t is None:
                updates[q,s] = ("halt",False,False)
            else:
                new_hi,new_lo = ENC[t[0]]
                updates[q,s] = (t[1:], old_hi != new_hi, old_lo != new_lo)
    # A shared flip line may merge branches only when they need the same
    # bit update and remaining operation/output. At most one flip per bit.
    low_keys = sorted({e for e,_,fl in updates.values() if fl})
    high_keys = sorted({(e,fl) for e,fh,fl in updates.values() if fh})
    rh, wh = bus(g,"H",h,7,len(high_keys))
    rl, wl = bus(g,"L",l,14,len(low_keys))
    low = dict(zip(low_keys,wl))
    high = dict(zip(high_keys,wh))
    for e,p in low.items():
        link(g,p,e)
    for (e,fl),p in high.items():
        link(g,p,low[e][0] if fl else e)
    for q, (_, hcases) in enumerate(rh,1):
        for old_hi, port in enumerate(hcases):
            a = 2*(q-1)+old_hi
            g.join(port,rl[a][0])
            for old_lo, out in enumerate(rl[a][1]):
                e,fh,fl = updates[q,DEC[old_hi,old_lo]]
                g.join(out, high[e,fl][0] if fh else low[e][0] if fl else e)
    assert len(g.wires)==3*g.count
    return g,[r[0] for r in rh],high_keys,low_keys

def check():
    expected_state={s:compiler(s)[0].bits for s in ENC}
    results=[]
    static, arrivals, high_writes, low_writes=compiler("0")
    for s in ENC:
        assert compiler(s)[0].wires == static.wires  # initialization only
    # Exercise each arc, then mixed and reverse schedules; stop on halt.
    for s in ENC:
        for word in [(q,) for q in range(1,8)] + [
            (1,2,4,5,6,7,1,2,3,4,5,6,7), (7,6,5,4,3,2,1),
            (1,6,2,3,2,3,2,5,4,7,2,1,6)]:
            state=expected_state[s]
            current=s
            for q in word:
                e,new,trace=static.execute(arrivals[q-1],state)
                desired,put=EXPECT[q-1][list(ENC).index(current)].split("/")
                assert e==desired and new==expected_state[put],(q,current,e,desired,put)
                results.append(dict(start=s,word=word,q=q,old=current,new=put,
                                    exit=e,ticks=len(trace),trace=trace))
                state,current=new,put
                if e=="halt":
                    break
    for inlet in arrivals:
        source=(inlet[0],"L")
        cut=static.wires.pop(source)
        try:
            static.execute(inlet,static.bits)
        except KeyError as exc:
            assert exc.args == (source,)
        else:
            raise AssertionError("cut unexpectedly succeeded")
        finally:
            static.wires[source]=cut
    return dict(parts=static.count,wires=len(static.wires),
                inlets=arrivals, init_00=static.bits,
                wiring=list(static.wires.items()),
                high_write_ports=high_writes,low_write_ports=low_writes,
                inlet_cuts_rejected=len(arrivals),cases=results)

if __name__=="__main__":
    print(json.dumps(check(),separators=(",",":")))
