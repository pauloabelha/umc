import json,gzip,math,hashlib,collections
from pathlib import Path
p=Path(__file__).parent
data=gzip.decompress((p/'impulses.json.gz').read_bytes())
rows=json.loads(data)['rows']
earlier=(p.parent/'ramp-lip/lip-receipt.json').read_bytes()
prior=json.loads(earlier)['rows']
assert len(rows)==len(prior)==42
summaries=[]
for r,old in zip(rows,prior):
    assert r['case']==old['case']
    records=r['records'];sign=-1 if r['case']['pose']=='left' else 1;initial=.4*sign
    assert [a['k'] for a in records]==list(range(records[0]['k'],records[-1]['k']+1))
    def positive(a,threshold=0):
        return [(m,c) for m in a['manifolds'] for c in m['contacts'] if c['normalImpulse']>threshold]
    sol=next(a for a in records if a['contacts'].get('gate/rocker',{}).get('solver',0)>0)
    assert sol['k']==r['firstSolver']==old['rock']['k']
    a=next(a for a in records if positive(a))
    strong=next(a for a in records if positive(a,1e-8))
    b=next(a for a in records if any(m['piece']['pieceIndex']==0 for m,c in positive(a)))
    dep=next(a for a in records if abs(a['angle']-initial)>.01)
    zero=next(a for a in records if sign*a['angle']<=0)
    assert (a['k'],strong['k'],b['k'],dep['k'],zero['k'])==(r['firstPositive'],r['firstRobust'],r['firstBoard'],r['departure'],r['zero'])
    assert a['k']==strong['k']
    prev=next(t for t in records if t['k']==a['k']-1)
    assert r['event']==old['event'] and r['event']['status']=='exited' and r['event']['output']==r['case']['pose']
    contacts=[]
    for m,c in positive(a):
        assert m['piece']['pieceIndex']==1
        q=[x+y for x,y in zip(c['q'],m['piece']['offset'])]
        n=m['localNormal']
        # Geometry check: outward normal agrees with the collider surface point.
        # For first divider contact all surfaces lie on one or more faces.
        half=[.002,.0125,.022]
        assert all(abs(x)<=h+1e-6 for x,h in zip(c['q'],half))
        assert abs(math.hypot(*n)-1)<1e-5
        assert sum(n[i]*c['q'][i] for i in range(3))>0
        assert abs(sum(abs(n[i])*(half[i]-abs(c['q'][i])) for i in range(3)))<1e-6
        arm=1000*sign*(q[1]*n[0]-q[0]*n[1])
        assert arm>0
        contacts.append(dict(normalMomentArmIntoStopMm=arm,normalImpulseNs=c['normalImpulse'],tangentImpulseMagnitudeNs=math.hypot(*c['tangentImpulse']),normalizedNormalMomentNsM=arm*c['normalImpulse']/1000))
    assert r['firstPieces']==[1]
    summaries.append(dict(case=r['case'],firstSolver=sol['k'],firstImpulse=a['k'],
        firstBoard=b['k'],departure=dep['k'],zero=zero['k'],contacts=contacts,
        omegaSignedIntoStop=sign*a['omega'],omegaChangeSignedIntoStop=sign*(a['omega']-prev['omega']),
        angleDeviationAtImpulse=abs(a['angle']-initial),
        otherSolverBodies=[k for k,v in a['contacts'].items() if k!='gate/rocker' and v['solver']>0],
        otherPositiveBodies=[k for k,v in a['contacts'].items() if k!='gate/rocker' and v['impulse']>0]))
def span(xs):return [min(xs),max(xs)]
contacts=[c for s in summaries for c in s['contacts']]
stats=dict(cases=len(summaries),firstPositiveDivider=sum(bool(s['contacts']) for s in summaries),solverToPositiveTicks=span([s['firstImpulse']-s['firstSolver'] for s in summaries]),positiveToBoardTicks=span([s['firstBoard']-s['firstImpulse'] for s in summaries]),positiveToDepartureTicks=span([s['departure']-s['firstImpulse'] for s in summaries]),positiveToZeroTicks=span([s['zero']-s['firstImpulse'] for s in summaries]),normalMomentArmIntoStopMm=span([c['normalMomentArmIntoStopMm'] for c in contacts]),normalImpulseNs=span([c['normalImpulseNs'] for c in contacts]),tangentImpulseNs=span([c['tangentImpulseMagnitudeNs'] for c in contacts]),firstSampleOmegaIntoStop=span([s['omegaSignedIntoStop'] for s in summaries]),firstSampleOmegaAwayFromStop=sum(s['omegaSignedIntoStop']<0 for s in summaries),departureBeforeBoard=sum(s['departure']<s['firstBoard'] for s in summaries),departureSameTickAsBoard=sum(s['departure']==s['firstBoard'] for s in summaries),otherSolverAtFirst=sum(bool(s['otherSolverBodies']) for s in summaries),otherPositiveAtFirst=sum(bool(s['otherPositiveBodies']) for s in summaries),maxAngleDeviationAtFirstImpulse=max(s['angleDeviationAtImpulse'] for s in summaries))
result={'receipt_sha256':hashlib.sha256(data).hexdigest(),'prior_receipt_sha256':hashlib.sha256(earlier).hexdigest(),'stats':stats,'rows':summaries}
(p/'summary.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(stats,indent=2))
