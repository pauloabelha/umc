"""Independent integer-pose model; no invocation of the JS interpreter."""
import itertools
import json
from collections import Counter
from pathlib import Path

original = [7,-2,2,-5,5,0,9,-2,6,-5,11,4,-3,3,10,-4,11,8]
targets = [-5,-4,-3,-2,*range(12)]
requests = [(op,n) for op in ('inc','decjz') for n in range(4)]

def pose(n):
    return 3*(n%2)+12*(n//2)

def result(w, op, n):
    s, p = pose(n), 3 if op=='inc' else 1
    goal = pose((n+1)%4 if op=='inc' else max(n-1,0))
    destination = (-3 if n==3 else -2) if op=='inc' else (-4 if n==0 else -5)
    seen = set()
    while p >= 0:
        if (p,s) in seen:
            return 'cycle'
        seen.add((p,s))
        i, mode = divmod(p,2)
        s ^= 1<<i
        p = w[3*i+(2 if mode else (s>>i)&1)]
    if p != destination:
        return 'wrong exit'
    if s != goal:
        return 'wrong retained state'
    return 'pass'

assert all(result(original,*c)=='pass' for c in requests)
failures=Counter()
passed=[]
for i,j in itertools.combinations(range(18),2):
    for a,b in itertools.product(targets, repeat=2):
        if a==original[i] or b==original[j]:
            continue
        w=original.copy()
        w[i],w[j]=a,b
        rs=[result(w,*c) for c in requests]
        failure=next((r for r in rs if r!='pass'),None)
        if failure is None:
            passed.append(w)
        else:
            failures[failure]+=1
actual=json.loads((Path(__file__).parent/'results.json').read_text())
assert dict(failures)==actual['failures'] and not passed and not actual['pass']
assert sum(failures.values())==actual['tested']==34425
print('Independent integer-pose first-failure counts:',dict(failures))
print('All 34,425 distinct two-edge replacements fail; no timeout counted.')
print('Native sample:',actual['nativeFailures'])
