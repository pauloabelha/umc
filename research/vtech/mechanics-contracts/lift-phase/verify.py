"""Independently recompute the terminal proof-scope facts from the receipt."""
import json,math
from pathlib import Path
p=Path(__file__).resolve().parent
r=json.loads((p/'phase-receipt.json').read_text())
assert len(r['runs'])==16
seen=set()
outcomes={}
successes=[]
for a in r['runs']:
    key=(a['hz'],a['phase']);assert key not in seen;seen.add(key)
    hz,k=key
    assert hz in (240,480) and 0<=k<8
    assert a['waitSteps']==k*9*hz//8 and a['pocketPhase']==k/8
    s=a['samples']
    assert s[0]['tick']==0 and s[-1]['tick']==a['ticks']
    assert all(x['tick']<y['tick'] for x,y in zip(s,s[1:]))
    assert all(math.isfinite(v) for x in s for v in x['position']+x['velocity'])
    assert all(abs(x-y)<1e-8 for x,y in zip(s[0]['position'],[.02,.012,0]))
    assert s[0]['velocity']==[0,0,0]
    x,y,z=s[-1]['position']
    assert abs(a['elapsed']-a['ticks']/hz)<1e-12
    assert abs(a['potentialChangeJ']-.005*9.81*(y-s[0]['position'][1]))<1e-12
    assert abs(a['translationalKineticChangeJ']-.005/2*sum(v*v for v in s[-1]['velocity']))<1e-12
    if a['status']=='exited':
        # Independent necessary source observer conditions at terminal sample.
        assert x>=.18 and .011/3<y-.06<.06 and abs(z)<=.03-.011+.001
        assert a['output']=='out'
        successes.append(a)
    elif a['status']=='escaped':
        assert a['output'] is None and y<-.25
    else:
        assert a['status']=='timeout' and a['elapsed']>=20
    outcomes[key]=a['status']
assert set(seen)=={(hz,k) for hz in (240,480) for k in range(8)}
assert [sum(outcomes[hz,k]=='exited' for k in range(8)) for hz in (240,480)]==[7,8]
assert outcomes[240,0]=='escaped' and outcomes[480,0]=='exited'
same_success=[k for k in range(8) if outcomes[240,k]==outcomes[480,k]=='exited']
s= {'successfulInletSamplesByHz':{'240':7,'480':8},
    'phase0OutcomeChanged':True,
    'maxCommonSuccessfulExitTimeDifferenceS':max(abs(next(x['elapsed'] for x in successes if (x['hz'],x['phase'])==(240,k))-next(x['elapsed'] for x in successes if (x['hz'],x['phase'])==(480,k))) for k in same_success),
    'successfulDelayRangeS':[min(a['elapsed'] for a in successes),max(a['elapsed'] for a in successes)],
    'terminalPotentialChangeJ':[min(a['potentialChangeJ'] for a in successes),max(a['potentialChangeJ'] for a in successes)],
    'terminalTranslationalKineticChangeJ':[min(a['translationalKineticChangeJ'] for a in successes),max(a['translationalKineticChangeJ'] for a in successes)],
    'scope':'Model outlet observation; not readiness, full energy, stock fit or solver convergence'}
print(json.dumps(s,indent=2))
