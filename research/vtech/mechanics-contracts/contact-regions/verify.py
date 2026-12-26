import json
from pathlib import Path
p=Path(__file__).parent
now=json.loads((p/'contact-receipt.json').read_text())['rows']
prior=json.loads((p.parent/'dual-release/dual-receipt.json').read_text())['rows']
base={(x['delay'],x['offset'],x['init']):x for x in prior if x['admitted']}
assert len(now)==len(base)==36
assert len({(x['delay'],x['offset'],x['init']) for x in now})==36
for x in now:
    r=base[(x['delay'],x['offset'],x['init'])]
    assert x['events']==r['events'] and x['end']==r['end']
    assert x['minSeparation']==r['minimumSeparation'] and x['same']
    a=x['pairTicks']['aR'];b=x['pairTicks']['bR']
    assert a and b and not x['pairTicks']['ab'] and not x['bothR']
    assert a==sorted(set(a)) and b==sorted(set(b))
    assert x['windows']=={'a':[a[0],a[-1]],'b':[b[0],b[-1]]}
    for t in a: assert 496<=t<=669
    for t in b: assert 496<=t-x['delay']<=669
    assert x['gap']==b[0]-a[-1]>=x['delay']-173>0
    for pair in ('aR','bR','ab'):
        assert all(t in x['pairTicks'][pair] and i>0 for t,i in x['impulses'][pair])
assert min(x['gap'] for x in now)==123 and max(x['gap'] for x in now)==646
r=next(x for x in now if x['delay']==288 and x['offset']==0 and x['init']=='left')
assert r['events']['a']['tick']==712 and r['windows']=={'a':[498,637],'b':[786,927]}
assert 927-288==639
print('36 exact baseline matches; 72 nonempty relative contact windows in [496,669]; disjoint 123..646 ticks; no solver-active ball-ball sample')
