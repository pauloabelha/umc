import json,math
from pathlib import Path
p=Path(__file__).parent
d=json.loads((p/'lip-receipt.json').read_text());rows=d['rows'];assert len(rows)==42
assert len({tuple(x['case'].values()) for x in rows})==42
s=math.sqrt(170)
def active(r,name):return r['contacts'].get(name,{}).get('solver',0)>0
overlap=flight=late=0
for x in rows:
 c=x['case'];lip=x['lip'];lf=x['lastFloor'];r=x['rock'];assert lip and lf and r
 q=lambda t:(-(t['p'][1]*1000-55.5)+13*(t['p'][2]*1000-32.5))/s
 assert q(lip)>=2.5*s and active(lf,'gate/in-floor') and active(r,'gate/rocker')
 assert lf['k']<=r['k'] and x['gap']==lf['k']-lip['k']>2
 prefix=[t for t in x['records'] if lip['k']<=t['k']<=r['k']]
 assert prefix[0]['k']==lip['k'] and prefix[-1]['k']==r['k']
 assert [t['k'] for t in prefix]==list(range(lip['k'],r['k']+1))
 assert lf['k']==max(t['k'] for t in prefix if active(t,'gate/in-floor'))
 assert r['k']==min(t['k'] for t in prefix if active(t,'gate/rocker'))
 late+=1
 overlap+=int(active(r,'gate/in-floor'))
 assert not any(t['contacts'].get('gate/in-floor',{}).get('impulse',0)>0 and t['contacts'].get('gate/rocker',{}).get('impulse',0)>0 for t in x['records'])
 error=x['error'];assert error['timeMs']<=2 and error['tangentMmS']<=5
 assert x['event']['status']=='exited' and x['event']['output']==c['pose']
 if x['flight']:
  ts=[t for t in prefix if lf['k']<t['k']<r['k']]
  assert len(ts)==x['flight']['samples'] and ts and not any(any(v['solver']>0 for v in t['contacts'].values()) for t in ts)
  flight+=1;assert x['flight']['pass']
assert (late,overlap,flight)==(42,24,18)
x=next(x for x in rows if x['case']=={'x':86,'y':73,'z':5,'r':11,'pose':'right','kind':'nominal'})
assert x['lip']['k']==459 and x['rock']['k']==492 and active(x['rock'],'gate/in-floor')
print('42/42 exact receipt lip witnesses, 24 simultaneous solver-active first-rocker contacts, 18 contact-free sampled intervals; zero joint positive impulses in stored prefix')
