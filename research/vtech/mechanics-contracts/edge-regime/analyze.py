import json,math,hashlib
from pathlib import Path
p=Path(__file__).parent
source=p.parent/'ramp-lip/lip-receipt.json'
data=source.read_bytes()
rows=json.loads(data)['rows']
assert len(rows)==42
s=math.sqrt(170)
# Actual top-face corner of 2 mm half-thickness rectangular floor.
edge_y=53+26/s
edge_z=65+2/s
def measure(t,r):
    y,z=t['p'][1]*1000-edge_y,t['p'][2]*1000-edge_z
    rho=math.hypot(y,z)
    return {'sin':z/rho,'radialErrorMm':rho-r,
            'slipMmS':(-t['v'][1]*z+t['v'][2]*y)*1000/rho-r*t['spin'][0]}
def impulse(t):
    return t['contacts'].get('gate/in-floor',{}).get('impulse',0)
out=[]
for row in rows:
    lip,rock=row['lip']['k'],row['rock']['k']
    prefix=[t for t in row['records'] if lip<=t['k']<rock]
    assert [t['k'] for t in prefix]==list(range(lip,rock))
    active=[t for t in prefix if t['contacts'].get('gate/in-floor',{}).get('solver',0)>0]
    positive=[t for t in prefix if impulse(t)>0]
    assert positive and active
    other=[t for t in prefix if any(a['solver']>0 for k,a in t['contacts'].items() if k!='gate/in-floor')]
    samples=[measure(t,row['case']['r']) for t in positive]
    out.append({'case':row['case'],'lip':lip,'rock':rock,
                'lastSolverBeforeRock':active[-1]['k'],'lastPositiveBeforeRock':positive[-1]['k'],
                'positiveSampleCount':len(positive),'solverSampleCount':len(active),
                'lastPositiveSample':samples[-1],
                'firstCompetingSolver':other[0]['k'] if other else None,
                'positiveRadialErrorMaxMm':max(abs(a['radialErrorMm']) for a in samples),
                'positiveTangentialSlipMaxMmS':max(abs(a['slipMmS']) for a in samples)})
def range_of(xs):return [min(xs),max(xs)]
stats={'positiveImpulseAfterLipTicks':range_of([r['lastPositiveBeforeRock']-r['lip'] for r in out]),
       'solverActiveAfterLipTicks':range_of([r['lastSolverBeforeRock']-r['lip'] for r in out]),
       'solverTailAfterLastPositiveTicks':range_of([r['lastSolverBeforeRock']-r['lastPositiveBeforeRock'] for r in out]),
       'lastPositiveSin':range_of([r['lastPositiveSample']['sin'] for r in out]),
       'maxAbsRadialErrorMm':max(r['positiveRadialErrorMaxMm'] for r in out),
       'maxAbsSlipMmS':max(r['positiveTangentialSlipMaxMmS'] for r in out),
       'casesWithCompetingSolver':sum(r['firstCompetingSolver'] is not None for r in out),
       'casesWithPositiveAfterLip':sum(r['lastPositiveBeforeRock']>r['lip'] for r in out)}
result={'sourceSha256':hashlib.sha256(data).hexdigest(),'cases':len(out),'stats':stats,'rows':out}
(p/'analysis.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(stats,indent=2))
