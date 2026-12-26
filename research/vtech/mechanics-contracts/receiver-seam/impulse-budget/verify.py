"""Reconstruct exact conditional momentum budgets from archived observations."""
from pathlib import Path
import json,gzip,hashlib
from fractions import Fraction as Q
assert __debug__
P=Path(__file__).resolve().parent
R=P.parent/'seam-receipt.json.gz';A=P/'axial-seam.json.gz'
bare=json.loads(gzip.decompress(R.read_bytes()),parse_float=Q)['rows']
ax=json.loads(gzip.decompress(A.read_bytes()),parse_float=Q)
assert ax['originalReceiptSha256']==hashlib.sha256(R.read_bytes()).hexdigest()
assert ax['comparedStateSamples']==sum(len(b['records']) for b in bare)==37692
assert len(ax['rows'])==len(bare)==20
rows=[];global_max=Q(0);total_steps=violations=multi=0
for b,a in zip(bare,ax['rows']):
 assert (a['hz'],a['x'],a['pose'])==(b['hz'],b['x'],b['pose'])
 sign=-1 if b['pose']=='left' else 1
 cut=next(k for k in b['records'] if (k['p'][0]<=Q(32,1000) if sign<0 else k['p'][0]>=Q(148,1000)))
 guard=next(k for k in b['records'] if (k['p'][0]<=Q(-13,1000) if sign<0 else k['p'][0]>=Q(193,1000)))
 assert cut['k']==a['cutTick'] and guard['k']==a['guardTick']
 assert [k['k'] for k in a['records']]==list(range(cut['k']+1,guard['k']+1))
 momentum=Q(5,1000)*sign*cut['v'][0];assert momentum>0
 bound=Q(0);residual=Q(0);maxres=Q(0);bad=0;mult=0
 for k in a['records']:
  t=k['k'];old=b['records'][t];before=b['records'][t-1]
  contacts=k['axial']
  # Normal components are recorded floating-point; use decimal values,
  # bound the numerical unit-vector error rather than normalize it away.
  assert all(abs(c['nx'])<=Q(1000001,1000000) for c in contacts)
  perbody={}
  for c in contacts:
   perbody[c['name']]=perbody.get(c['name'],Q(0))+abs(c['jn'])
  assert all(abs(j-old['contact'].get(n,{}).get('impulse',0))<=Q(1,10**15) for n,j in perbody.items())
  assert all(abs(v['impulse']-perbody.get(n,Q(0)))<=Q(1,10**15) for n,v in old['contact'].items())
  j=sum(abs(c['nx'])*abs(c['jn'])+abs(c['jt1'])+abs(c['jt2']) for c in contacts)
  dp=Q(5,1000)*abs(old['v'][0]-before['v'][0]);err=max(Q(0),dp-j)
  bound+=j;residual+=err;maxres=max(maxres,err)
  bad+=err>0;mult+=len({c['name'] for c in contacts if c['jn']!=0})>1
  # Report the observed fact separately from the hypothesized law:
  assert Q(5,1000)*sign*old['v'][0]>=momentum-bound
 conservative=bound+len(a['records'])*maxres
 assert bound<momentum and conservative<momentum
 violations+=bad;total_steps+=len(a['records']);multi+=mult;global_max=max(global_max,maxres)
 rows.append(dict(hz=a['hz'],x=a['x'],side=a['pose'],steps=len(a['records']),startMomentumNs=float(momentum),storedAbsoluteImpulseBoundNs=float(bound),
   boundFraction=float(bound/momentum),observedPositiveResidualSumNs=float(residual),observedMaxStepResidualNs=float(maxres),
   exPostWorstPerStepResidualBudgetFraction=float(conservative/momentum),perStepBoundViolations=bad,simultaneousPositiveContactSteps=mult))
out=dict(scope='Conditional impulse budget from stored solver manifolds; observed residual is ex post, not certified error model',
 sourceReceiptSha256=ax['originalReceiptSha256'],extraReceiptSha256=hashlib.sha256(A.read_bytes()).hexdigest(),
 exactInstrumentedStateMatches=ax['comparedStateSamples'],runs=len(rows),steps=total_steps,simultaneousPositiveContactSteps=multi,
 storedBudgetFractionRange=[min(r['boundFraction'] for r in rows),max(r['boundFraction'] for r in rows)],
 perStepStoredBoundViolations=violations,maxObservedStepResidualNs=float(global_max),
 maxExPostWorstResidualBudgetFraction=max(r['exPostWorstPerStepResidualBudgetFraction'] for r in rows),rows=rows)
print(json.dumps(out,indent=2))
