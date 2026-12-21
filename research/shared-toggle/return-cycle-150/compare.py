import json
import math
from pathlib import Path
from sys import argv

files = ("1920-0", "1920-1", "960-0", "960-1")
bad = []
maxima = [-math.inf, -math.inf]
counts = [0, 0]
def rows(root, group):
    return [json.loads(s) for s in (Path(root)/(group+'.jsonl')).read_text().splitlines()]
def project(call):
    return (call["label"],call["exit"],[(h['inlet'], h['flips'], [o['name'] for o in h['outs']],
            [a['dir'] for a in h['arms']]) for h in call['hits']])
for group in files:
    for base,new in zip(rows(argv[1],group),rows(argv[2],group),strict=True):
        for key in ('hz','bit','cut','word'):
            assert base[key]==new[key]
        if list(map(project,base['calls'])) != list(map(project,new['calls'])):
            bad.append([group, new['word'], new['cut']])
        for call in new['calls']:
            if new['cut'] or call["label"]!="T":
                continue
            if [h['inlet'] for h in call['hits'][:3]] != ['YA','ZB','YA']:
                continue
            for i,h in enumerate(call["hits"][:2]):
                assert len(h["outs"])==1 and h["outs"][0]['name']=='common'
                for y,v,w in h["outs"][0]['energy']:
                    maxima[i] = max(maxima[i],y+(sum(x*x for x in v)+.011**2*sum(x*x for x in w))/(2*9.81))
                counts[i]+=1
print(json.dumps({'mismatchedHistories':bad,'commonLegCounts':counts,'upperHeadM':maxima,
                  'minExternalHeadM':(.223-sum(maxima)) if not bad and counts==[128,128] else None},
                  indent=2,allow_nan=False))
