"""Validate sample predicates with exact rational arithmetic on recorded decimals."""
import json,hashlib
from fractions import Fraction as Q
from pathlib import Path
assert __debug__
P=Path(__file__).resolve().parent
receipt=P.parent/'rocker-readiness/readiness-receipt.json'
digest=hashlib.sha256(receipt.read_bytes()).hexdigest()
source_pin=(P.parent/'rocker-readiness/source.sha256').read_text()
d=json.loads((P.parent/'rocker-retention/derivation.json').read_text())
assert d['sourceSha256']+'  src/components/t-gate-mechanism.js' in source_pin
raw=json.loads(receipt.read_text(),parse_float=Q)
assert len(raw['results'])==100
rows=[]
for a in raw['results']:
    assert a['event']=='exited' and a['observedOut']==a['expectedOut']
    ss=a['sampled'];assert ss[0]['tick']==0 and len(ss)==21
    assert ss[0]['angle']==a['firstExit']['angle'] and ss[0]['omega']==a['firstExit']['omega'] and ss[0]['position']==a['firstExit']['position']
    left=a['observedOut']=='left'
    gap=lambda e: Q(44)-1000*e['position'][0]-11 if left else 1000*e['position'][0]-11-136
    bound=lambda e: Q(35,100)<=abs(e['angle'])<=Q(401,1000) and e['angle']*a['expectedAngle']>0 and 0<=e['omega']<=6
    assert all(q['tick']==24*i for i,q in enumerate(ss))
    rows.append({'offset_mm':str(a['offset']*1000),'init':a['init'],'pass':a['pass'],
      'initialGapMm':str(gap(ss[0])),'minSampleGapMm':str(min(map(gap,ss))),
      'allSampleSeparated':all(gap(q)>0 for q in ss),'initialEnergyEntry':bound(ss[0]),
      'allSampleEnergyEntry':all(map(bound,ss)),
      'outwardSampleMonotonic':all((y['position'][0]<=x['position'][0] if left else y['position'][0]>=x['position'][0]) for x,y in zip(ss,ss[1:])),
      'firstExitReady':a['firstExitReady']})
assert len({(r['offset_mm'],r['init'],r['pass']) for r in rows})==100
summary={'scope':'Frozen nominal-model samples, not continuous/stock isolation, readiness or validated energy conservation',
 'receiptSha256':digest,'sourceGeometrySha256':d['sourceSha256'],'runs':len(rows),'samples':sum(len(a['sampled']) for a in raw['results']),
 'minFirstExitSlabGapMm':float(min(Q(r['initialGapMm']) for r in rows)),
 'minSampleSlabGapMm':float(min(Q(r['minSampleGapMm']) for r in rows)),
 'maxFirstExitAbsOmegaRadS':float(max(a['firstExit']['omega'] for a in raw['results'])),
 'allSeparatedRuns':sum(r['allSampleSeparated'] for r in rows),
 'initialEnergyEntryRuns':sum(r['initialEnergyEntry'] for r in rows),
 'allSampleEnergyEntryRuns':sum(r['allSampleEnergyEntry'] for r in rows),
 'outwardSampleMonotonicRuns':sum(r['outwardSampleMonotonic'] for r in rows),
 'firstExitReadyRuns':sum(r['firstExitReady'] for r in rows),'rows':rows}
print(json.dumps(summary,indent=2))
