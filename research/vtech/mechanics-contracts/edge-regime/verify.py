import hashlib,json,math
from pathlib import Path
p=Path(__file__).parent
source=p.parent/'ramp-lip/lip-receipt.json'
data=source.read_bytes()
a=json.loads((p/'analysis.json').read_text())
assert hashlib.sha256(data).hexdigest()==a['sourceSha256']
rows=json.loads(data)['rows'];assert len(rows)==len(a['rows'])==42
for original,result in zip(rows,a['rows']):
    assert original['case']==result['case']
    selected=[t for t in original['records'] if original['lip']['k']<=t['k']<original['rock']['k']]
    floor=[t for t in selected if t['contacts'].get('gate/in-floor',{}).get('solver',0)]
    force=[t for t in selected if t['contacts'].get('gate/in-floor',{}).get('impulse',0)>0]
    assert result['lastSolverBeforeRock']==max(t['k'] for t in floor)
    assert result['lastPositiveBeforeRock']==max(t['k'] for t in force)>original['lip']['k']
    assert len(floor)==result['solverSampleCount'] and len(force)==result['positiveSampleCount']
    assert result['lastSolverBeforeRock']-result['lastPositiveBeforeRock']>=10
    assert math.isfinite(result['positiveTangentialSlipMaxMmS'])
assert a['stats']['casesWithPositiveAfterLip']==42
assert a['stats']['casesWithCompetingSolver']==16
assert a['stats']['positiveImpulseAfterLipTicks']==[5,24]
assert a['stats']['solverTailAfterLastPositiveTicks']==[10,41]
w=next(r for r in a['rows'] if r['case']=={'x':86,'y':73,'z':5,'r':11,'pose':'left','kind':'nominal'})
assert (w['lip'],w['lastPositiveBeforeRock'],w['rock'])==(459,465,510)
print('42/42 receipt witnesses checked: post-lip positive impulse; predictive solver tail distinguished.')
