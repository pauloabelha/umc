from pathlib import Path
import gzip,json,itertools,math
p=Path(__file__).parent
with gzip.open(p/'freefall.jsonl.gz','rt') as f:
    rows=list(map(json.loads,f))
keys={(r['hz'],r['speed'],r['offset'],r['gap']) for r in rows}
assert keys==set(itertools.product([480,960,1920],[.25,.35,.45],[-.08,0,.08],[.05,.10,.20]))
assert len(rows)==len(keys)==81
assert all(r['removed']>0 and r['impulses']<=1e-9 and len(r['crossings'])==4 for r in rows)
assert all([c['y'] for c in r['crossings']]==[2.5,2.25,2,1.75] for r in rows)
errors=[]
for hz in (480,960,1920):
    err=max(abs(c['deltaX']) for r in rows if r['hz']==hz for c in r['crossings'])
    errors.append(err)
    print(f'{hz} Hz: max analytic x difference {err:.6f} cells')
assert errors[0]<.003 and errors[1]<.0015 and errors[2]<.00075
assert all(a>b for a,b in zip(errors,errors[1:]))
radius=14*3/154
for y in (2.5,2.25,2.0,1.75):
    cs=[c for r in rows for c in r['crossings'] if c['y']==y]
    assert len(cs)==81
    x0,x1=min(c['x'] for c in cs),max(c['x'] for c in cs)
    z0,z1=min(c['z'] for c in cs),max(c['z'] for c in cs)
    print(f'y={y:.2f}: x [{x0:.6f},{x1:.6f}], z [{z0:.6f},{z1:.6f}], projected full sphere footprint width {x1-x0+2*radius:.6f} x {z1-z0+2*radius:.6f} cells')
print('81/81 contact-free launches, 324 plane crossings. These are not successful sorter trials.')
