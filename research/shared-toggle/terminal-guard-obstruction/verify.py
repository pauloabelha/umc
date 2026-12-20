import json,sys
from itertools import product
from pathlib import Path
from runpy import run_path
root=Path(sys.argv[1]).resolve()/'research/shared-toggle'
sys.argv[1]=str(Path(sys.argv[1]).resolve())
sys.path.insert(0,str(root/'minsky-array-terminal'))
from minsky import TABLE,encode
detect=run_path(str(root/'tag-cycle-invariant/verify.py'))['detect']
rows=json.loads((root/'tag-terminal-encoding/receipt.json').read_text())
rules=((0,1),(1,0,2),(0,),None)
def local(t,h,r):
    return ''.join(t.get(i,'0') for i in range(h-r,h+r+1))
def step(t,h,inst):
    sym,move,q=inst
    if sym=='0':t.pop(h,None)
    else:t[h]=sym
    return h+(1 if move=='R' else -1),int(q)
assert TABLE['0'][1]=='yR2'
bins=[{} for _ in range(17)]
for row in rows:
    t=dict(row['nonblank']); h=row['head']
    for dt in range(34):
        assert all(i<h for i in t)
        for r,b in enumerate(bins):
            b.setdefault(local(t,h,r),(row['letter'],dt))
        h,q=step(t,h,TABLE['0'][1]);assert q==2
hits=[None]*17
n_q2=0; runs=0
for k in range(2,5):
    for w in product(range(4),repeat=k):
        t,h,q,p,c=encode(rules,w);t={i:s for i,s in t.items() if s!='0'}
        provisional={}
        for tick in range(5001):
            ready=detect(t,h,q,p,c)
            if q==2:
                n_q2+=1
                for r,b in enumerate(bins):
                    if hits[r] is not None or r in provisional:continue
                    view=local(t,h,r)
                    if view in b:
                        provisional[r]=dict(word=w,tick=tick,head=h,view=view,ray=b[view])
            inst=TABLE[t.get(h,'0')][q-1]
            if (tick and ready is not None) or inst is None:
                if w[0]==3:assert inst is None
                else:assert ready==w[2:]+rules[w[0]]
                runs+=1
                for r,v in provisional.items():
                    hits[r]=dict(v,completed_tick=tick,completed_status='halt' if inst is None else 'ready')
                break
            h,q=step(t,h,inst)
        else:raise AssertionError(w)
print(json.dumps(dict(runs=runs,q2_samples=n_q2,first_collision_by_radius=hits),indent=2))
