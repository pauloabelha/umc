"""Exact rational projection and frozen sampled-flight diagnostics."""
import hashlib
import json
from fractions import Fraction as Q
from pathlib import Path

assert __debug__
P = Path(__file__).resolve().parent
R = P.parent / 'rocker-readiness/readiness-receipt.json'
F = P / 'fixture.json'
data = json.loads(F.read_text(), parse_float=Q)
receipt = json.loads(R.read_text(), parse_float=Q)
assert data['marble']['radius'] == Q(11, 1000)
assert [p['position'][0] for p in data['ports']] == [0, Q(18,100)]
assert [p['normal'] for p in data['ports']] == [[-1,0,0],[1,0,0]]
# A normalized quaternion rotates a box into an AABB whose half-width
# is the sum of the absolute first-row coefficients times half sizes.
def x_bounds(b):
    x,y,z,w = map(Q,b['rotation'])
    n = x*x+y*y+z*z+w*w
    row = [1-2*(y*y+z*z)/n, 2*(x*y-z*w)/n, 2*(x*z+y*w)/n]
    reach = sum(abs(a)*s/2 for a,s in zip(row,b['shape']['size']))
    return [1000*(b['position'][0]-reach),1000*(b['position'][0]+reach)]

fixed = [b for b in data['bodies'] if b['motion']=='fixed']
dynamic = [b for b in data['bodies'] if b['motion']=='dynamic']
assert len(fixed)==7 and len(dynamic)==1
assert all(b['shape']['kind']=='box' for b in fixed)
assert dynamic[0]['id']=='gate/rocker' and dynamic[0]['hinge']['axis']==[0,0,1]
assert dynamic[0]['position'][0]==Q(9,100)
bounds = {b['id']:x_bounds(b) for b in fixed}
assert all(-1<=l<=h<=181 for l,h in bounds.values())
# Conditional fixed-hinge rocker bound already isolated in Isolation.lean.
assert -1<=44<=136<=181
rows=[]
for case in receipt['results']:
    left=case['observedOut']=='left'
    sign=-1 if left else 1
    samples=case['sampled']
    assert case['event']=='exited' and case['observedOut']==case['expectedOut']
    assert len(samples)==21
    def outward(s):
        return sign*s['velocity'][0]
    def clear(s):
        return (s['position'][0]<=Q(-13,1000) if left else
                s['position'][0]>=Q(193,1000))
    k=next(i for i,s in enumerate(samples) if clear(s) and outward(s)>0)
    start=samples[k]
    suffix=samples[k:]
    assert all(clear(s) and outward(s)>0 for s in suffix)
    def residual(s):
        dt=Q(s['tick']-start['tick'],960)
        expected=[start['position'][i]+start['velocity'][i]*dt
                  - (Q(981,200)*dt*dt if i==1 else 0) for i in range(3)]
        return [abs(1000*(a-b)) for a,b in zip(s['position'],expected)]
    errors=list(map(residual,suffix))
    rows.append({'offsetMm':str(case['offset']*1000),'initial':case['init'],'pass':case['pass'],
                 'firstClearSampleTick':start['tick'],
                 'suffixSamples':len(suffix),
                 'outwardSpeedAtClearMmS':float(1000*outward(start)),
                 'maxBallisticResidualMm':[float(max(e[i] for e in errors)) for i in range(3)],
                 'lastSampleYMetres':float(samples[-1]['position'][1])})
assert len(rows)==100 and len({(r['offsetMm'],r['initial'],r['pass']) for r in rows})==100
out={'scope':'Nominal isolated fixture projection and sampled trajectories, not validated physical flight or a receiver',
     'sourceGeometrySha256':'937977bb1394975eed66f171a37a713a2da28e746ab66b8d728260a358cc8640',
     'fixtureSha256':hashlib.sha256(F.read_bytes()).hexdigest(),
     'receiptSha256':hashlib.sha256(R.read_bytes()).hexdigest(),
     'fixedBodyXBoundsMm':{n:[float(l),float(h)] for n,(l,h) in bounds.items()},
     'conservativeFixtureXBoundsMm':[-1,181],
     'strictClearanceCenterMm':[-13,193],
     'runs':len(rows),'allClearSuffixSamples':sum(r['suffixSamples'] for r in rows),
     'clearSampleTicks':{str(t):sum(r['firstClearSampleTick']==t for r in rows) for t in sorted({r['firstClearSampleTick'] for r in rows})},
     'outwardSpeedAtClearMmS':[min(r['outwardSpeedAtClearMmS'] for r in rows),max(r['outwardSpeedAtClearMmS'] for r in rows)],
     'maxBallisticResidualMm':[max(r['maxBallisticResidualMm'][i] for r in rows) for i in range(3)],
     'lastSampleYMetres':[min(r['lastSampleYMetres'] for r in rows),max(r['lastSampleYMetres'] for r in rows)],
     'rows':rows}
print(json.dumps(out,indent=2))
