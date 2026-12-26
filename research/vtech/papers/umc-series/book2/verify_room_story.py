"""Independent replay in physical-pose coordinates, not a physics simulation."""
from pathlib import Path
from ast import literal_eval
import re
P = Path(__file__).parent
traces = [literal_eval(l) for l in re.findall(r"\[[^\]]*\]", (P/'room-story-lean.txt').read_text())]
def advance(s, who, phase=True):
    c,h,p,q,d = s
    if c == h == 'B': return 'X','X',p,q,d
    if who == 'c':
        if c == 'X': c = 'C'
        elif c == 'C':
            p = 1-p
            c = 'out2' if p else 'B'
        else: return None
    else:
        if h == 'X': h = 'H' if phase else 'D'
        elif h == 'H':
            q = 1-q
            h = 'B' if q else 'D'
        elif h == 'D':
            d = 1-d
            h = f'S{d}'
        elif h in ('S0','S1'): h = 'B'
        else: return None
    return c,h,p,q,d
def tick(s, priority, phase=True):
    return advance(s,priority,phase) or advance(s, 'h' if priority=='c' else 'c',phase)
def run(priority, phase=True):
    s = ('B','B',1,1,0)
    result = [s]
    while (s:=tick(s,priority,phase)) is not None:
        result.append(s)
        assert len(result)<30
    return result
for priority, rows in zip(('c','h'),traces):
    printed = [tuple(x.split(',')[:2]+list(map(int,x.split(',')[2:]))) for x in rows]
    actual = run(priority)
    assert printed == actual
    n = next(i for i,s in enumerate(actual) if s[0]=='out2')
    assert actual[n][4]==1 and len(actual)==13
    print(priority, 'first exit contacts',n,'remaining',12-n)
# Explicit counterexample: control completes first pass; helper completes both
# passes, including the second, before control is allowed to exit.
s=('B','B',1,1,0)
for w in 'ccchhh': s=advance(s,w,False); assert s
assert s==('B','B',0,1,1)
s=advance(s,'c',False)
assert s==('X','X',0,1,1)
for w in 'hhhcc': s=advance(s,w,False); assert s
assert s==('out2','B',1,1,0)
print('one-phase counterexample: normal exit, D=0 instead of 1')
