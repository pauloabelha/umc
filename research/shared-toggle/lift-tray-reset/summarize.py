import hashlib
import json
import sys
from pathlib import Path

raw = Path(sys.argv[1]).read_bytes()
rows = json.loads(raw)
empty = [r for r in rows if not r['lanes']]
active = [r for r in rows if r['lanes'] and not r['cut']]
cut = [r for r in rows if r['cut']]
assert (len(empty),len(active),len(cut)) == (2,6,6)
assert {(r['hz'],tuple(r['lanes'])) for r in active}=={
    (r['hz'],tuple(r['lanes'])) for r in cut}
bypass = []
for r,s in zip(active,cut,strict=True):
    assert r['lanes']==s['lanes'] and r['hz']==s['hz']
    assert len(r['records'])==len(s['records'])==2
    for a,b in zip(r['records'],s['records'],strict=True):
        assert a['release']==b['release'] and a['release']
        assert a['floor'] and a['out'] and not a['escape'] and not b['escape']
        assert a['release']['tick']<a['floor']['tick']<a['out']['tick']
        assert abs(a['out']['dx'])<.025
        assert b['floor'] is None
        bypass.append(b['out'])
assert all(r['overlap'] is None for r in rows)
out = [a['out'] for r in active for a in r['records']]
span = lambda v: [min(v),max(v)]
print(json.dumps(dict(rawSha256=hashlib.sha256(raw).hexdigest(),cases=len(rows),
  sampledEmptyIntersections=0,occupiedOutlets=len(out),rawCutCrossings=sum(x is not None for x in bypass),
  occupiedOutletHeight=span([x['y'] for x in out]),
  cutCrossingHeight=span([x['y'] for x in bypass if x]),maxOccupiedLateral=max(abs(x['dx']) for x in out)),indent=2))
