"""Independent finite checks of the vector bound on the actual incumbent
and on the two-sorter tight witness. This is not a reachability theorem."""
from collections import Counter
from contextlib import redirect_stdout
from io import StringIO
with redirect_stdout(StringIO()):
    from traffic_replay import run, SORTERS

def positive(A,B):
    keys=set(A)|set(B)
    return sum(max(A[k]-B[k],0) for k in keys)

def effective(deps_a,deps_b,sorters):
    out={}
    for v,(c,h) in sorters.items():
        dc=deps_a[0][v]-deps_b[0][v]; dh=deps_a[1][v]-deps_b[1][v]
        out[v]=0 if c==h else max(dc,0)+max(dh,0)-max(dc+dh,0)
    return out
for n in [1,2,10,100,1000]:
    a,x,_,sa,ha=run('ST'*n);b,y,_,sb,hb=run('TS'*n)
    assert sa==sb and ha==hb
    costs=effective(a,b,SORTERS)
    dp=positive(x,y); dm=positive(y,x); d=sum(costs.values())
    assert dp==dm==n and dp<=d and dm<=d
    print(f'incumbent n={n}: positive={dp}, negative={dm}, L1={dp+dm}, budget={d}')
# One control and one helper in each experiment, initially at distinct sorters.
# Independent trace of the exact finite rule table, no hidden routing.
rules={0:(0,2),1:(1,3)}
A=[(0,0),(1,1)];B=[(0,1),(1,0)]
def witness(trace):
    deps=[Counter(),Counter()]; outputs=Counter()
    for place,material in trace:
        deps[material][place]+=1
        outputs[rules[place][material]]+=1
    return deps,outputs
a,x=witness(A);b,y=witness(B);d=sum(effective(a,b,rules).values())
assert [x[e]-y[e] for e in range(4)]==[1,-1,-1,1]
assert positive(x,y)==2==d and max(x[e]-y[e] for e in range(4))==1
assert [sum(v.values()) for v in a]==[sum(v.values()) for v in b]==[1,1]
print(f'tight witness: signed output={[x[e]-y[e] for e in range(4)]}, positive=2, budget={d}, individual maximum=1')
# Same arrivals and color discordance, but a coalesced sorter doesn't distinguish.
rules={0:(0,0),1:(1,1)}
a,x=witness(A);b,y=witness(B)
assert x==y and sum(effective(a,b,rules).values())==0
print('coalesced witness: identical outputs, effective budget=0')
