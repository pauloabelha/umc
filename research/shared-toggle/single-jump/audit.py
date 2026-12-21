"""Check coverage, flip, hold, receipt and the receiver-removal control."""
import itertools
import json
import sys
from collections import Counter

def check(condition, detail):
    if not condition:
        raise ValueError(detail)

def key(row):
    return (row['mode'], row['hz'], row['initial'], tuple(row['offset']), row['word'], row['index'])

def expected():
    starts = ['left', 'right']
    for hz, start in itertools.product([960, 1920], starts):
        for dx, i in itertools.product([-1, 0, 1], range(4)):
            for mode in ['pilot', 'ramp', 'shift']:
                yield (mode, hz, start, (dx, 0, 0), 'ABBA', i)
        for word, i in itertools.product(['ABBA', 'BAAB'], range(4)):
            yield ('cut', hz, start, (0, 0, 0), word, i)
            for offset in itertools.product([-1, 0, 1], repeat=3):
                yield ('intact', hz, start, offset, word, i)

def audit(row):
    mode, _, initial, _, word, i = key(row)
    direction = (1 if initial == 'right' else -1) * (-1)**i
    side = 'right' if direction == 1 else 'left'
    want = 'common' if side == 'left' else 'short' if mode == 'cut' or word[i]=='A' else 'long'
    check(row['expected']==side and row['input']==word[i] and row['want']==want, key(row))
    g = row['gate']
    interval = 2 if mode=='shift' else 1.5
    check(g['start']==i*interval and g['end']==(i+1)*interval, key(row))
    x = g['exit']
    out = row['outputs']
    passed = bool(x and g['initial']*direction >= .35 and g['flips']==1 and
                  x['side']==side and x['velocity'][0]*direction > 0 and
                  0 < x['mm'][1] < 50 and g['atExit']*direction < 0 and
                  g['final']*direction <= -.35 and len(out)==1 and
                  g['start'] < x['time'] < out[0]['time'] <= g['end']-.25 and
                  out[0]['name']==want and 4 < out[0]['height'] < 25 and
                  abs(out[0]['lateral']) < 19.5 and out[0]['speed'] > 0)
    check(passed==row['ok'], key(row))

def bounds(values):
    values = [v for v in values if v is not None]
    return [round(min(values), 4), round(max(values), 4)] if values else None

def summarize(rows):
    report = dict(passed=sum(r['ok'] for r in rows), total=len(rows),
                  failed=[key(r) for r in rows if not r['ok']])
    for side, feed in itertools.product(['left', 'right'], 'AB'):
        cases = [r for r in rows if r['expected']==side and r['input']==feed]
        report[f'{side}_{feed}'] = dict(
            passed=sum(r['ok'] for r in cases), total=len(cases),
            outputs=dict(Counter(','.join(o['name'] for o in r['outputs']) or 'miss' for r in cases)),
            speedX_m_s=bounds(abs(r['gate']['exit']['velocity'][0]) for r in cases if r['gate']['exit']),
            descentX_mm=bounds(r['range'] for r in cases))
    return report

rows = [json.loads(line) for line in sys.stdin]
check(Counter(map(key, rows)) == Counter(expected()), 'Incomplete or duplicate trial grid')
for row in rows:
    audit(row)
print(json.dumps({m:summarize([r for r in rows if r['mode']==m])
                  for m in ['pilot','intact','cut','ramp','shift']}, indent=2))
