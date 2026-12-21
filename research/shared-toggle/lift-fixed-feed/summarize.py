import hashlib
import json
import sys
from pathlib import Path

raw = Path(sys.argv[1]).read_bytes()
rows = json.loads(raw)
assert len(rows)==18
def summarize(rows):
    records=[r for x in rows for r in x["records"]]
    chronology=[r for r in records if all(r[k] for k in ('feed','carrier','release','floor','out'))
       and [r[k]['tick'] for k in ('feed','carrier','release','floor','out')]
           ==sorted({r[k]['tick'] for k in ('feed','carrier','release','floor','out')})
       and abs(r['out']['dx'])<.025 and .12<r['out']['y']<.15]
    return dict(recordCount=len(records),orderedDocked=len(chronology),
                strictPass=sum(r['escape'] is None for r in chronology),
                earlyFlagAtFirstCarrier=sum(bool(r['escape'] and r['escape']==r['carrier']) for r in chronology))
print(json.dumps(dict(rawSha256=hashlib.sha256(raw).hexdigest(),cases=len(rows),
    overlapCases=sum(x['overlap'] is not None for x in rows),
    nominal=summarize([x for x in rows if not x['cut'] and x['first']==0]),
    phase055=summarize([x for x in rows if x['first']==.55]),
    phase460=summarize([x for x in rows if x['first']==4.60]),
    sensorCut=summarize([x for x in rows if x['cut']])),indent=2))
