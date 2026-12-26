"""Recompute every milestone from the saved unmodified observations."""
import json,gzip,math,hashlib
from pathlib import Path
p=Path(__file__).parent
runs={}
hashes={}
for n in [480,960,1920,3840]:
    path=p.parent/'rocker-impulse/impulses.json.gz' if n==960 else p/f'impulses-{n}.json.gz'
    data=gzip.decompress(path.read_bytes()); hashes[str(n)]=hashlib.sha256(data).hexdigest()
    obj=json.loads(data)
    if n!=960: assert obj['denominator']==n
    rows=[r for r in obj['rows'] if r['case']['kind']=='nominal']
    assert len(rows)==10
    result=[]
    for r in rows:
        sign=-1 if r['case']['pose']=='left' else 1
        records=r['records']
        assert all(b['k']==a['k']+1 for a,b in zip(records,records[1:]))
        def impulses(a, threshold=0):
            return [(m,c) for m in a['manifolds'] for c in m['contacts'] if c['normalImpulse']>threshold]
        def first(pred):
            return next((a for a in records if pred(a)),None)
        def tick(a):
            return a['k'] if a else None
        solver=first(lambda a:a['contacts'].get('gate/rocker',{}).get('solver',0)>0)
        pos=first(lambda a:impulses(a))
        robust=first(lambda a:impulses(a,1e-8))
        board=first(lambda a:any(m['piece']['pieceIndex']==0 for m,c in impulses(a)))
        departure=first(lambda a:abs(a['angle']-.4*sign)>.01)
        zero=first(lambda a:sign*a['angle']<=0)
        times=dict(solver=solver,positive=pos,robust=robust,board=board,departure=departure,zero=zero)
        for key,field in [('solver','firstSolver'),('positive','firstPositive'),('robust','firstRobust'),('board','firstBoard'),('departure','departure'),('zero','zero')]:
            assert tick(times[key])==r[field]
        arms=[]
        for m,c in impulses(pos) if pos else []:
            q=[x+y for x,y in zip(c['q'],m['piece']['offset'])]
            normal=m['localNormal']
            arms.append(1000*sign*(q[1]*normal[0]-q[0]*normal[1]))
        event=r['event']; correct=bool(event and event['status']=='exited' and event['output']==r['case']['pose'])
        result.append(dict(case=r['case'],correct=correct,exitTime=event['time'] if event else None,
            firstPieces=r['firstPieces'],robustSameTick=tick(pos)==tick(robust),arms=arms,
            omega=sign*pos['omega'] if pos else None,
            departureVsBoard=(tick(departure)-tick(board))/n if departure and board else None,
            **{key:tick(a)/n if a else None for key,a in times.items()}))
    runs[n]=result
assert all([r['case'] for r in runs[n]]==[r['case'] for r in runs[960]] for n in runs)
def span(x):return [min(x),max(x)]
stats={}
for n,rows in runs.items():
    stats[n]=dict(correct=sum(r['correct'] for r in rows),
        firstDivider=sum(r['firstPieces']==[1] for r in rows),
        robustSameTick=sum(r['robustSameTick'] for r in rows),
        armMm=span([a for r in rows for a in r['arms']]),
        omegaAway=sum(r['omega']<0 for r in rows),
        departureBefore=sum(r['departureVsBoard']<0 for r in rows),
        departureSame=sum(r['departureVsBoard']==0 for r in rows),
        departureAfter=sum(r['departureVsBoard']>0 for r in rows))
comparisons=[]
for i,r in enumerate(runs[960]):
    rows=[runs[n][i] for n in runs]
    times={name:[x[name] for x in rows] for name in ['positive','board','departure','zero','exitTime']}
    comparisons.append(dict(case=r['case'],omegaSigns=[math.copysign(1,x['omega']) for x in rows],
        departureOrder=[(x['departureVsBoard']>0)-(x['departureVsBoard']<0) for x in rows],
        timeRangeMs={k:1000*(max(v)-min(v)) for k,v in times.items()},
        consecutiveAbsoluteTimeDiffMs={k:[1000*abs(a-b) for a,b in zip(v,v[1:])] for k,v in times.items()}))
summary=dict(resolutions=list(runs),rawSHA256=hashes,stats=stats,omegaSignChanges=sum(len(set(r['omegaSigns']))>1 for r in comparisons),
    departureOrderChanges=sum(len(set(r['departureOrder']))>1 for r in comparisons),
    maximumTimeRangeMs={k:max(r['timeRangeMs'][k] for r in comparisons) for k in comparisons[0]['timeRangeMs']},
    adjacentFinestExitDifferenceMs=max(r['consecutiveAbsoluteTimeDiffMs']['exitTime'][-1] for r in comparisons),
    runs=runs,comparisons=comparisons)
(p/'summary.json').write_text(json.dumps(summary,indent=2)+'\n')
print(json.dumps({k:v for k,v in summary.items() if k not in ['runs','comparisons']},indent=2))
