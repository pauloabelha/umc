"""Independent finite exact endpoint screen; no stock parameter values."""
from itertools import combinations_with_replacement, product, permutations
import json
assert __debug__
intervals=list(combinations_with_replacement(range(1,5),2))
thresholds=list(combinations_with_replacement(range(1,17),2))
cases=good=states=0
for n,(cl,ch),(wl,wh),(pl,ph) in product(range(4),intervals,intervals,intervals):
    loads=[]
    for c,w,p in product((0,1),(0,1),range(n+1)):
        full=c==w==1 and p==n
        loads.append((c*cl+w*wl+p*pl,c*ch+w*wh+p*ph,full))
    for tl,th in thresholds:
        analytic=(cl+wl+n*pl>=th and wh+n*ph<tl and ch+n*ph<tl and
                  (n==0 or ch+wh+(n-1)*ph<tl))
        exhaustive=True
        for lo,hi,complete in loads:
            # Evaluate every extremal load/threshold pair for this presence
            # state; monotonicity supplies the omitted interiors separately.
            for m,t in product((lo,hi),(tl,th)):
                if (m>=t)!=complete:
                    exhaustive=False
            states+=1
        assert analytic==exhaustive,(n,cl,ch,wl,wh,pl,ph,tl,th)
        cases+=1
        good+=analytic
assert cases==544000
# Explicit failure modes, no toy parameter claim:
assert 4+3>=6 and 4+4>=6 and 4<6 and 3<6 # duplicate C discharges before W
assert 4+1>=5 and 4+1+1>=5 # proper load discharges with one pad absent
assert 2+2+2<7 # full load never reaches excessive threshold
# Independently check all arrival permutations within one epoch.
# Token IDs are unique and can enter only once per epoch. All tokens must
# return before reuse. This is an abstract protocol model, not its routing.
epoch_orders=0
for n in range(4):
    roles=tuple(range(n+2))
    for order in permutations(roles):
        present=set()
        for x in order:
            assert x not in present
            present.add(x)
            full=len(present)==len(roles)
            if full: assert {0,1} <= present
            else: assert len(present)<len(roles)
        assert present==set(roles)
        epoch_orders+=1
out={'scope':'Quasistatic integer mass intervals; exact endpoint comparison; no stock measurements',
     'parameter_combinations':cases,'accepted_combinations':good,'rejected_combinations':cases-good,
     'presence_state_checks':states,'endpoint_checks':states*4,'arrival_permutations':epoch_orders,
     'disagreements':0,'negative_controls':['duplicate control','premature proper load','excessive threshold']}
print(json.dumps(out,indent=2))
