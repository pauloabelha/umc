"""Replay receipt arithmetic and compare the entire frozen resolution grid."""
import json,math
from fractions import Fraction
from pathlib import Path
p=Path(__file__).resolve().parent
assert __debug__, 'Do not disable receipt assertions'
groups=[(p.parent/'lift-phase/phase-receipt.json',(240,480),range(8)),
        (p/'phase-receipt.json',(960,1920),range(8)),
        (p/'followup-receipt.json',(3840,7680),(1,4))]
runs={}
for filename,hzs,phases in groups:
    raw=json.loads(filename.read_text())
    assert raw['commit']=='4fac0cf3b1f9212f0f02c173bac342e6f7508ca2'
    assert raw['rapier']=='0.20.0'
    assert {(a['hz'],a['phase']) for a in raw['runs']}=={(h,k) for h in hzs for k in phases}
    assert len(raw['runs'])==len(hzs)*len(phases)
    for a in raw['runs']:
        hz,k=a['hz'],a['phase']
        assert (hz,k) not in runs
        runs[hz,k]=a
        assert a['waitSteps']==k*9*hz//8 and a['waitSeconds']==k*9/8
        assert a['pocketPhase']==k/8
        s=a['samples'];assert s[0]['tick']==0 and s[-1]['tick']==a['ticks']
        assert all(x['tick']<y['tick'] for x,y in zip(s,s[1:]))
        assert all(x['tick']%(hz//10)==0 for x in s[:-1])
        assert all(math.isfinite(v) for x in s for v in x['position']+x['velocity'])
        assert all(abs(x-y)<1e-8 for x,y in zip(s[0]['position'],[.02,.012,0]))
        assert s[0]['velocity']==[0,0,0]
        x,y,z=s[-1]['position']
        assert abs(a['elapsed']-a['ticks']/hz)<1e-12
        assert a['ticks']<=20*hz+1
        assert a['peakHeight']>=max(x['position'][1] for x in s)-1e-12
        assert abs(a['potentialChangeJ']-.005*9.81*(y-s[0]['position'][1]))<1e-12
        assert abs(a['translationalKineticChangeJ']-.005/2*sum(v*v for v in s[-1]['velocity']))<1e-12
        if a['status']=='exited':
            assert x>=.18 and .011/3<y-.06<.06 and abs(z)<=.03-.011+.001
            assert a['output']=='out'
        elif a['status']=='escaped':
            assert a['output'] is None and y<-.25
        else:assert a['status']=='timeout' and a['elapsed']>=20
assert len(runs)==36
hzs=[240,480,960,1920,3840,7680]
rows=[]
for k in range(8):
    rows.append(dict(phase=k,waitSeconds=k*9/8,
       samples={str(h):{f:runs[h,k][f] for f in ('status','elapsed','peakHeight','potentialChangeJ','translationalKineticChangeJ')} for h in hzs if (h,k) in runs}))
pairs=[]
for lo,hi in zip(hzs,hzs[1:]):
    shared=[k for k in range(8) if (lo,k) in runs and (hi,k) in runs]
    common=[k for k in shared if runs[lo,k]['status']==runs[hi,k]['status']=='exited']
    delta={str(k):abs(runs[lo,k]['elapsed']-runs[hi,k]['elapsed']) for k in common}
    pairs.append(dict(lo=lo,hi=hi,outcomeChanges=[k for k in shared if runs[lo,k]['status']!=runs[hi,k]['status']],exitTimeDifferenceS=delta,over100ms=[int(k) for k,d in delta.items() if d>.1]))
success=[a for a in runs.values() if a['status']=='exited']
faults=[dict(hz=h,phase=k,elapsed=a['elapsed'],peakHeight=a['peakHeight'],terminal=a['samples'][-1]) for (h,k),a in runs.items() if a['status']!='exited']
summary=dict(scope='Approximate rigid-body numerical model; no continuous mechanics, stock qualification, readiness, or motor-work proof',runs=len(runs),successes=len(success),faults=faults,pairs=pairs,rows=rows,successPotentialJ=[min(a['potentialChangeJ'] for a in success),max(a['potentialChangeJ'] for a in success)],successTranslationalJ=[min(a['translationalKineticChangeJ'] for a in success),max(a['translationalKineticChangeJ'] for a in success)])
# Exploratory decomposition after the runs were frozen. Rotor is eight
# identical pockets, 8 s per revolution; the pocket-alignment period is 1 s.
# Use integer ticks to avoid round-off in modulo arithmetic.
exitPhases=[]
for a in success:
    t=Fraction(a['waitSteps']+a['ticks'],a['hz'])
    cycle=t.numerator//t.denominator
    residual=t-cycle
    exitPhases.append((a['hz'],a['phase'],cycle,residual))
low=min(x[3] for x in exitPhases);high=max(x[3] for x in exitPhases)
summary['exploratoryPocketClock']={
  'referencePeriodS':1,
  'instant':'elapsed since empty world start, not since release',
  'phaseRangeExactS':[str(low),str(high)],
  'phaseWidthExactS':str(high-low),
  'phaseWidthMilliseconds':float((high-low)*1000),
  'successfulExits':[{'hz':h,'releasePhase':k,'pocketIndex':i,'residualS':str(r)} for h,k,i,r in exitPhases],
  'scope':'Post hoc descriptive phase locking, not independently validated bound or identified capture mechanism'}
print(json.dumps(summary,indent=2))
