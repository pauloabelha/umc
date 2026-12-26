"""Independent audit of the frozen diagnostic receipts and event summaries."""
import gzip,json,math
from pathlib import Path
assert __debug__
P=Path(__file__).resolve().parent
raw=json.load(gzip.open(P/'capture.json.gz'))
refs={(a['hz'],a['phase']):a for f in ('phase-receipt.json','followup-receipt.json') for a in json.loads((P.parent/'lift-convergence'/f).read_text())['runs']}
assert len(raw['rows'])==4
summaries=[]
def cross(a,b):
    return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
def canonical_pocket(e):
    # Exploratory: inverse observed orientation, then rotate by the closest
    # source pocket's index. No assertion of geometric capture or clearance.
    q=e['rotorRotation'];n=math.sqrt(sum(x*x for x in q));assert abs(n-1)<1e-5
    v=[-x/n for x in q[:3]]
    def inverse(d):
        t=[2*x for x in cross(v,d)]
        return [x+q[3]/n*y+z for x,y,z in zip(d,t,cross(v,t))]
    p=inverse([x-y for x,y in zip(e['p'],e['rotorPosition'])])
    j=min(range(8),key=lambda j:(p[0]-.055*math.sin(j*math.pi/4))**2+(p[1]+.055*math.cos(j*math.pi/4))**2)
    a=-j*math.pi/4
    def canonical(x):return [x[0]*math.cos(a)-x[1]*math.sin(a),x[0]*math.sin(a)+x[1]*math.cos(a),x[2]]
    xy=canonical(p)
    return dict(index=j,canonicalCenterMm=[x*1000 for x in xy],radialOffsetMm=1000*math.hypot(xy[0],xy[1]+.055))

for row in raw['rows']:
    hz,k=row['hz'],row['phase'];ref=refs[hz,k];records=row['records']
    assert row['matchesFrozen'] and row['status']==ref['status'] and row['output']==ref['output'] and row['tick']==ref['ticks']
    assert row['waitSteps']==ref['waitSteps'] and len(records)==row['tick']+1
    assert max(e['p'][1] for e in records)==ref['peakHeight']==row['peak']
    for s in ref['samples']:
        e=records[s['tick']];assert e['p']==s['position'] and e['v']==s['velocity']
    for i,e in enumerate(records):
        assert e['k']==i
        assert all(math.isfinite(v) for key in ('p','v','spin','rotorPosition','rotorRotation') for v in e[key])
        assert len({(c['body'],c['pieceIndex']) for c in e['contacts']})==len(e['contacts'])
        for c in e['contacts']:
            assert c['solver']>=0 and c['positive']>=0 and math.isfinite(c['impulse']) and c['impulse']>=0
            assert (c['positive']>0)==(c['impulse']>0)
            assert 0<=c['pieceIndex']<(184 if c['body'].endswith('/rotor') else 1)
    def positive(e,body,predicate=lambda c:True):
        return any(c['positive']>0 and c['body'].endswith('/'+body) and predicate(c) for c in e['contacts'])
    def event(test,last=False):
        hits=[e for e in records if test(e)]
        if not hits:return None
        e=hits[-1] if last else hits[0]
        return dict(tick=e['k'],seconds=e['k']/hz,position=e['p'],positive=[(c['body'],c['pieceIndex']) for c in e['contacts'] if c['positive']>0])
    events={
      'firstFloor':event(lambda e:positive(e,'in-floor')),
      'lastFloor':event(lambda e:positive(e,'in-floor'),True),
      'firstRotor':event(lambda e:positive(e,'rotor')),
      'lastRotor':event(lambda e:positive(e,'rotor'),True),
      'firstPocket':event(lambda e:positive(e,'rotor',lambda c:c['pieceIndex']<128)),
      'lastPocket':event(lambda e:positive(e,'rotor',lambda c:c['pieceIndex']<128),True),
      'first30mm':event(lambda e:e['p'][1]>=.03),
      'first60mm':event(lambda e:e['p'][1]>=.06),
      'firstOutFloor':event(lambda e:positive(e,'out-floor')),
      'lastPositiveAny':event(lambda e:any(c['positive']>0 for c in e['contacts']),True)}
    sequence=[]
    for e in records:
        ids=sorted({c['pieceIndex']//16 for c in e['contacts'] if c['body'].endswith('/rotor') and c['positive'] and c['pieceIndex']<128})
        if ids and (not sequence or ids!=sequence[-1]['ids']):
            sequence.append(dict(tick=e['k'],ids=ids))
    intervals={}
    if row['status']=='exited':
        assert all(events[x] for x in ('lastFloor','first30mm','first60mm','firstOutFloor'))
        for start,end in [('lastFloor','first30mm'),('first30mm','first60mm'),('first60mm','firstOutFloor')]:
            intervals[start+'To'+end]=(events[end]['tick']-events[start]['tick'])/hz
        intervals['first30mmToExit']=(row['tick']-events['first30mm']['tick'])/hz
        intervals['firstOutFloorToExit']=(row['tick']-events['firstOutFloor']['tick'])/hz
    canonical=(canonical_pocket(records[events['first30mm']['tick']]) if events['first30mm'] else None)
    summaries.append(dict(canonicalAtFirst30mm=canonical,hz=hz,phase=k,status=row['status'],elapsed=row['tick']/hz,events=events,positivePocketSequence=sequence,intervalsS=intervals,records=len(records)))
assert {(r['hz'],r['phase']) for r in summaries}=={(960,1),(1920,1),(3840,4),(7680,4)}
success=[r for r in summaries if r['status']=='exited']
ranges={key:[min(r['intervalsS'][key] for r in success),max(r['intervalsS'][key] for r in success)] for key in success[0]['intervalsS']}
print(json.dumps(dict(scope='Contact observations in approximate numerical model, not capture certificate',totalRecords=sum(r['records'] for r in summaries),matchesFrozen=4,successIntervalRangesS=ranges,rows=summaries),indent=2))
