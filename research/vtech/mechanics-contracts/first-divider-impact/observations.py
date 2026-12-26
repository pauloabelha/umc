import json,hashlib
from pathlib import Path
p=Path(__file__).parent
src=p.parent/'ramp-lip/lip-receipt.json';data=src.read_bytes()
rows=json.loads(data)['rows']; out=[]
for row in rows:
    initial={'left':-.4,'right':.4}[row['case']['pose']]
    k=row['rock']['k']
    segment=[a for a in row['records'] if k<=a['k']<=k+3]
    assert [a['k'] for a in segment]==list(range(k,k+4))
    assert segment[0]['contacts']['gate/rocker']['solver']>0
    out.append({'case':row['case'],'k':k,'angle_at_first':segment[0]['angle'],
                'angle_departure_max_rad':max(abs(a['angle']-initial) for a in segment),
                'first_positive_impulse':segment[0]['contacts']['gate/rocker']['impulse']>0,
                'positive_impulse_in_prefix':any(a['contacts'].get('gate/rocker',{}).get('impulse',0)>0 for a in segment)})
stats={'cases':len(out),'within_0.01_rad_all_four_ticks':sum(r['angle_departure_max_rad']<=.01 for r in out),
       'positive_first_impulse':sum(r['first_positive_impulse'] for r in out),
       'any_positive_impulse_in_four_ticks':sum(r['positive_impulse_in_prefix'] for r in out),
       'max_departure_rad':max(r['angle_departure_max_rad'] for r in out)}
assert len(out)==42
(p/'observations.json').write_text(json.dumps({'origin_sha256':hashlib.sha256(data).hexdigest(),'stats':stats,'rows':out},indent=2)+'\n')
print(stats)
