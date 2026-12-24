"""Compare frozen side-profile diagnostic: only the closest-point projection changes."""
import collections, hashlib, json, math, sys
from pathlib import Path
old,new=map(Path,sys.argv[1:3])
a,b=(json.loads(p.read_text()) for p in (old,new))
assert len(a['rows'])==len(b['rows'])==96
for x,y in zip(a['rows'],b['rows'],strict=True):
    assert all(x[k]==y[k] for k in ['material','field','entrySpeed','lateral'])
    if x['material']=='ordinary' or x['field']==0:
        assert x==y, 'zero field negative control changed'
s=.35; x=1.5; y=.6-s*x-.30
near=max(0,min(3,(x+s*(.6-y))/(1+s*s)))
dx=near-x;dy=.6-s*near-y
assert abs(dx-s*dy)<1e-14
result={'scope':'uncalibrated side-profile only; a region crossing is not capture',
'unchanged_geometry_and_sweep':True,'old_sha256':hashlib.sha256(old.read_bytes()).hexdigest(),
'new_sha256':hashlib.sha256(new.read_bytes()).hexdigest(),
'trials':96,'orthogonal_tangent_dot':dx-s*dy,
'paired_transitions':[{'material':k[0],'old':k[1],'new':k[2],'n':v} for k,v in sorted(collections.Counter((x['material'],x['exit'],y['exit']) for x,y in zip(a['rows'],b['rows'])).items())],
'far_old':sum(x['exit']=='far-region' for x in a['rows']),'far_new':sum(x['exit']=='far-region' for x in b['rows']),
'old_matches_frozen_sha256':hashlib.sha256(old.read_bytes()).hexdigest()=='3bcb638f7731f5f72b1125ab431b0a481accd4b7600eb1907b172d2884ec07e9','new_results':[dict((k,v) for k,v in r.items() if k!='trajectory') for r in b['rows']]}
print(json.dumps(result,indent=2))
