"""Only reference TM: choose finite bounds before executing ideal routes."""
import json
from minsky import TABLE,encode
from terminal import compiled,H,B,C

def prospect():
    rules=compiled((C,C),True)
    indexed,head,q,_,_=encode(rules,(H,B))
    lo,hi=min(indexed),max(indexed)
    for step in range(60000):
        here=indexed.get(head,"0")
        code=TABLE[here][q-1]
        if code is None:
            return dict(initial_word=[H,B],target_output=[C],reference_steps=step,
                        reference_halt=[head,q,here],reference_extent=[lo,hi],
                        bounds=[lo-8,hi+8],leaf_cap=55_000_000,cpu_seconds_cap=300)
        indexed[head]=code[0]
        head+=(-1 if code[1]=="L" else 1)
        q=int(code[2])
        lo=min(lo,head)
        hi=max(hi,head)
    raise RuntimeError("reference scan cap")
if __name__=="__main__": print(json.dumps(prospect(),indent=2))
