from collections import Counter
from itertools import permutations, product
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(sys.argv[1]).resolve()))
import cell
from kernel import Network
from bus import bus, link

symbols = tuple(cell.ENC)
def updates(enc):
    for q, sym in product(range(1,8), symbols):
        row = cell.TABLE[sym][q-1]
        if row is None:
            yield q,sym,"halt",()
        else:
            writes = tuple(i for i in range(2) if enc[sym][i]!=enc[row[0]][i])
            yield q,sym,row[1:],writes

def search(enc):
    entries = list(updates(enc))
    double = sorted({dst for _,_,dst,bits in entries if len(bits)==2})
    # All double rows to same output can choose one common order:
    # using both orders for that output strictly adds distinct routes.
    best = None
    for order in product((False,True), repeat=len(double)):
        rev = set(dst for dst,v in zip(double,order) if v)
        rows = [(q,s,d,b[::-1] if len(b)==2 and d in rev else b) for q,s,d,b in entries]
        keys = [sorted({(d,b[j+1:]) for _,_,d,b in rows for j,i in enumerate(b) if i==bit})
                for bit in range(2)]
        size=7*2*(20+len(keys[0]))+14*2*(41+len(keys[1]))
        if best is None or size < best[0]:
            best=(size,order,rows,keys)
    return best

def build(enc, initial, rows, keys):
    g=Network({}, {})
    hi,lo=enc[initial]
    rh,wh=bus(g,"H",hi,7,len(keys[0]))
    rl,wl=bus(g,"L",lo,14,len(keys[1]))
    writers=[dict(zip(k,w)) for k,w in zip(keys,(wh,wl))]
    def target(d,b):
        return writers[b[0]][d,b[1:]][0] if b else d
    for options in writers:
        for (d,suffix),port in options.items():
            link(g,port,target(d,suffix))
    for q,s,d,b in rows:
        h,l=enc[s]
        g.join(rl[2*(q-1)+h][1][l],target(d,b))
    for q,(_,outputs) in enumerate(rh):
        for h,port in enumerate(outputs):
            g.join(port,rl[2*q+h][0])
    return g,[i for i,_ in rh]

def check(enc, size, rows, keys):
    g,ports=build(enc,"0",rows,keys)
    e={s:build(enc,s,rows,keys)[0] for s in symbols}
    assert len(g.wires)==3*g.count and g.count==size
    assert all(net.wires==g.wires for net in e.values())
    got=[]
    for r in baseline["cases"]:
        if not got or (r["start"],r["word"])!=(got[-1]["start"],got[-1]["word"]):
            state=e[r["start"]].bits
        dst,state,trace=g.execute(ports[r["q"]-1],state)
        assert dst==r["exit"] and state==e[r["new"]].bits
        got.append(dict(start=r["start"],word=r["word"],ticks=len(trace),trace=trace))
    for port in ports:
        cut=(port[0],"L")
        save=g.wires.pop(cut)
        try:
            g.execute(port,g.bits)
        except KeyError as exc:
            assert exc.args==(cut,)
        else:
            raise AssertionError(cut)
        finally:
            g.wires[cut]=save
    return got

baseline=cell.check()
assert baseline["parts"]==1666 and len(baseline["cases"])==132
all_enc=[]
for p in permutations(product(range(2),repeat=2)):
    e=dict(zip(symbols,p))
    size,order,rows,keys=search(e)
    all_enc.append((size,e,order,rows,keys))
size,e,order,rows,keys=min(all_enc,key=lambda r:r[0])
got=check(e,size,rows,keys)
def span(cases):
    t=[x["ticks"] for x in cases]
    return min(t),max(t),sum(t)
print(json.dumps(dict(sites=size,wires=3*size,encoding=e,orders=order,keys=keys,
    all_encodings=[(enc,z) for z,enc,*_ in all_enc],cases=len(got),cuts=7,
    baseline_tick_span_sum=span(baseline["cases"]),challenger_tick_span_sum=span(got)),indent=2))
