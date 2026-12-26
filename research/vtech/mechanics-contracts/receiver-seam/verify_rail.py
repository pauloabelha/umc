"""Observe the post-seam floor-only segment, not an independent simulator."""
import json,gzip,hashlib
from fractions import Fraction as Q
from pathlib import Path
P=Path(__file__).resolve().parent
assert __debug__
R=P/'seam-receipt.json.gz';data=json.loads(gzip.decompress(R.read_bytes()),parse_float=Q)['rows']
assert len(data)==20
rows=[];max_lo=max_hi=Q(0)
for r in data:
 sign=-1 if r['pose']=='left' else 1
 name='receiver-'+r['pose']+'/floor'
 a=r['records'];g=next(k for k in a if (k['p'][0]<=Q(-13,1000) if sign==-1 else k['p'][0]>=Q(193,1000)))
 seg=a[g['k']:]
 def vu(k):return sign*k['v'][0],-sign*Q(11,1000)*k['spin'][2]
 v,u=vu(g);lo=min(v,u);hi=max(v,u)
 assert lo>0
 for k in seg:
  assert list(k['contact'])==[name] and k['contact'][name]['impulse']>0 and k['contact'][name]['solver']>0
  assert all(lo<=q<=hi for q in vu(k))
 for p,q in zip(seg,seg[1:]):
  assert sign*q['p'][0]>=sign*p['p'][0]
  max_lo=max(max_lo,min(vu(p))-min(vu(q)))
  max_hi=max(max_hi,max(vu(q))-max(vu(p)))
 rows.append(dict(hz=r['hz'],x=r['x'],side=r['pose'],samples=len(seg),entryV=float(v),entryU=float(u),minObservedV=float(min(vu(k)[0] for k in seg)),minObservedU=float(min(vu(k)[1] for k in seg))))
res=dict(scope='Post-guard nominal floor-only sampled segment, not validated continuous Coulomb law',
   receiptSha256=hashlib.sha256(R.read_bytes()).hexdigest(),runs=len(rows),samples=sum(r['samples'] for r in rows),steps=sum(r['samples']-1 for r in rows),
   floorOnlyRuns=len(rows),initialEnvelopePreservedAtAllSamples=len(rows),outwardSampleMonotonicRuns=len(rows),entryVRange=[min(r['entryV'] for r in rows),max(r['entryV'] for r in rows)],entryURange=[min(r['entryU'] for r in rows),max(r['entryU'] for r in rows)],minObservedV=min(r['minObservedV'] for r in rows),minObservedU=min(r['minObservedU'] for r in rows),maxOneStepLowerHullDecreaseMps=float(max_lo),maxOneStepUpperHullIncreaseMps=float(max_hi),rows=rows)
print(json.dumps(res,indent=2))
