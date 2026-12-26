import json, math
from pathlib import Path
p=Path(__file__).parent
receipt=json.loads((p/'readiness-receipt.json').read_text())
rows=receipt['results'];dt=1/960
assert len(rows)==100
assert len({(r['offset'],r['init'],r['pass']) for r in rows})==100
for r in rows:
    assert r['event']=='exited' and r['observedOut']==r['expectedOut']
    w=r['readyWord'];assert len(w)==481 and set(w)<=set('01')
    assert w[0]=='0' and not r['firstExitReady']
    suffix=w.rfind('0')+1
    assert 480-suffix>=48 and math.isclose(r['readyDelay'],suffix*dt)
    assert r['passed']
    assert abs(r['firstExit']['angle']-r['expectedAngle'])<=.01
    assert r['firstExit']['omega']<=.05
    assert r['sampled'][0]['clearance']<.011
    for s in r['sampled']:
        ready=abs(s['angle']-r['expectedAngle'])<=.01 and s['omega']<=.05 and s['clearance']>=.011
        assert s['ready']==ready==(w[s['tick']]=='1')
assert min(r['readyWord'].rfind('0')+1 for r in rows)==17
assert max(r['readyWord'].rfind('0')+1 for r in rows)==23
print('100/100 receipts, 0/100 ready at exit, clearance-only failures; sampled stable suffix 17..23 ticks')
