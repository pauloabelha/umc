"""Exhaust the frozen pairwise coalescence neighborhood."""
from collections import Counter
from itertools import combinations, product
import json
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent.parent/'mutation-audit'))
from search import BASE, check, key, variants

def candidates():
    for a,b in [*combinations('LRX',2), ('C','H')]:
        w={p:o.replace(b,a) for p,o in BASE.items() if p!=b}
        dests=sorted(set(w)-{'S','T'} | set('012'))
        for x,y in product(dests, repeat=2):
            w[a]=x+y
            for desc,v in variants(dict(w)):
                if not desc.startswith(a+'['):
                    yield f'merge {b}>{a}; outlets={x}{y}; {desc}',v

def main():
    seen=set(); results=[]; duplicates=0
    for origin,w in candidates():
        k=key(w)
        if k in seen:
            duplicates+=1
            continue
        seen.add(k)
        results.append({'origin':origin,'wiring':w,**check(w)})
    accepted=[r for r in results if r['accepted']]
    print(json.dumps({'candidates':len(results),'duplicates':duplicates,
        'accepted':accepted,'rejected':len(results)-len(accepted),
        'reasons':dict(Counter(r['reason'] for r in results if not r['accepted'])),
        'witnesses':results},indent=2,sort_keys=True))

if __name__=='__main__':main()
