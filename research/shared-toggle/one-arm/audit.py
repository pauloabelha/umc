"""Score the bench independently of its netlist, against the four traces."""
from hashlib import sha256
from itertools import product
import json
import sys

words = [''.join(w) for w in product('ST', repeat=4)]
expected = set(product([960,1920], [0,1], words, [False]))
expected.update((hz, 0, 'S', True) for hz in [960,1920])
raw = sys.stdin.buffer.read()
report = dict(words=0, calls=0, contacts=0, controls=0, failed=[],
              sha256=sha256(raw).hexdigest())
paths = {('S',0): 'XA ZA YA ZB YB', ('S',1): 'XA',
         ('T',0): 'YA ZB YA XB ZA', ('T',1): 'YA ZB YA XB ZA'}

def position(angles):
    return [int(a > 0) if abs(a) >= .35 else None for a in angles]

def check(call, label, b, cut):
    seq = 'XA ZA YA ZB' if cut else paths[label,b]
    hits = call['hits']
    if call['label'] != label or [h['inlet'] for h in hits] != seq.split():
        return False
    bits = [b,0,0]
    for h in hits:
        gate,feed = h['inlet']
        j = 'XYZ'.index(gate)
        if (position(h['before']) != bits or
            h['flips'] != [int(i==j) for i in range(3)] or
            len(h['arms'])!=1 or len(h['outs'])!=1):
            return False
        arm,out = h['arms'][0],h['outs'][0]
        name = 'common' if not bits[j] else 'short' if feed=='A' or (cut and gate=='Z') else 'long'
        if not (arm['dir']==2*bits[j]-1 and out['name']==name and
                0 < arm['t'] < out['t'] <= 1.75 and 4 < out['height'] < 25 and
                abs(out['lateral']) < 19.5 and out['speed'] > 0):
            return False
        bits[j] ^= 1
        if position(h['after']) != bits:
            return False
    return bits==[1-b,int(cut),0] and call['exit']==('2' if cut or label=='T' else str(b))

for line in raw.splitlines():
    row=json.loads(line)
    key=tuple(row[k] for k in ('hz','bit','word','cut'))
    expected.remove(key)
    hz,bit,word,cut=key
    calls=row['calls']
    valid=len(calls)==len(word)
    for i,(call,label) in enumerate(zip(calls,word)):
        ok=check(call,label,bit^(i%2),cut)
        if not cut:
            report['calls']+=int(ok)
            report['contacts']+=len(call['hits'])
        valid = valid and ok
    if not valid:
        report['failed'].append(key)
    report['controls' if cut else 'words']+=int(valid)
if expected:
    raise ValueError(f'Missing runs {sorted(expected)}')
print(json.dumps(report,indent=2))
