import json, math
from pathlib import Path
a=json.loads(Path(__file__).with_name('dual-receipt.json').read_text())
r=a['rows'];assert len(r)==66 and len({(x['delay'],x['offset'],x['init']) for x in r})==66
for x in r:
 assert x['admitted']==(x['release']['distance']>=.022)
 if not x['admitted']:
  assert x['reason']=='overlapping insertion' and not x['pass'] and x['events']['b'] is None
  continue
 A,B=x['events']['a'],x['events']['b']
 expected= A and B and A['status']==B['status']=='exited' and [A['output'],B['output']]==x['targets'] and A['tick']<B['tick'] and x['lastStable']>=48
 assert x['pass']==bool(expected)
 assert x['targets'][0]!=x['targets'][1]
 assert x['minimumSeparation']>=0
 assert abs(x['end']['angle']-x['start']['angle'])<=.01 and x['end']['omega']<=.05
assert sum(x['admitted'] for x in r)==36
assert sum(x['pass'] for x in r)==36
assert sum(x['admitted'] and x['release']['firstEvent'] is None for x in r)==30
print('66 planned: 30 overlapping insertions rejected, 36 admitted and passed; 30 passed despite second release before first exit')
