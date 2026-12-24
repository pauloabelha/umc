"""Finite, schedule-exhaustive local rewiring experiment; see PROTOCOL.md."""
from collections import Counter, deque
from dataclasses import dataclass
from itertools import product
import json

BASE = {'B':'X','D':'LR','C':'B2','H':'DB','X':'CH','L':'0B','R':'1B','S':'D','T':'B'}
BIT = {'D':2,'C':3,'H':4}
TERM = '012'

def key(w):
    return tuple(sorted(w.items()))

def variants(w):
    yield 'identity',w
    dests = sorted(set(w)-{'S','T'} | set(TERM))
    for p, outs in sorted(w.items()):
        for i,old in enumerate(outs):
            for new in dests:
                if new != old:
                    a=dict(w);a[p]=outs[:i]+new+outs[i+1:]
                    yield f'{p}[{i}]:{old}>{new}',a

def candidates():
    yield from variants(BASE)
    for p in 'CHXLR':
        for target in BASE[p]:
            w={s:o.replace(p,target) for s,o in BASE.items() if s!=p}
            for desc,a in variants(w):
                yield f'delete {p}>{target}; {desc}',a

def successors(w,s):
    if s[:2]=='BB':
        yield (w['B']*2+s[2:]),'tip'
        return
    for i,p in enumerate(s[:2]):
        if p in ('-','B') or p in TERM: continue
        if p not in w: raise AssertionError((w,s,p))
        t=list(s)
        if p in BIT:
            b=BIT[p]
            t[i]=w[p][int(s[b])]
            t[b]='10'[int(s[b])]
            event=('dc' if i==0 else 'dh') if p=='D' else 'other'
        else:
            t[i]=w[p][i]
            event='other'
        yield ''.join(t),event

@dataclass
class Failure(Exception):
    reason:str
    trail:list

def check(w):
    checkpoints=set()
    todo=deque()
    def boundary(s):
        assert s[0]=='-'
        if s not in checkpoints:
            checkpoints.add(s);todo.append(s)
    for b in '01':boundary('-B'+b+'00')
    max_steps=Counter();count=0

    def all_paths(s,kind,old):
        # graph keys retain exact relevant event counts; every possible edge
        # is evaluated, with memoized successful suffixes and recursion stack.
        active=set(); memo={}; path=[]
        expected={'S':(1,0,0),'T':(0,1,2),'-':(0,0,0)}[kind]
        def go(s,seen):
            nonlocal count
            node=(s,seen)
            path.append((s,seen))
            def fail(msg): raise Failure(msg,list(path))
            if node in active: fail('cycle')
            if s[1] in TERM: fail('helper escaped')
            if any(a>b for a,b in zip(seen,expected)): fail('wrong event count')
            if node in memo:
                path.pop();return memo[node]
            active.add(node);count+=1
            if s[0] in TERM:
                if kind=='-': fail('idle nevertheless exited')
                if s[0]!=(old if kind=='S' else '2'): fail('wrong exit')
                if s[2]==old or seen!=expected: fail('wrong completed state or events')
                boundary('-'+s[1:]);result=0
            else:
                if kind=='-':
                    boundary(s)
                    if s[2]!=old: fail('idle changed data')
                moves=list(successors(w,s))
                if not moves:
                    if kind!='-' or s[1]!='B':fail('deadlock')
                    result=0
                else:
                    result=0
                    for t,event in moves:
                        step=tuple(a+int(event==e) for a,e in zip(seen,('dc','dh','tip')))
                        result=max(result,1+go(t,step))
            active.remove(node);memo[node]=result;path.pop();return result
        return go(s,(0,0,0))
    while todo:
        s=todo.popleft()
        for kind in '-ST':
            initial=s if kind=='-' else w[kind]+s[1:]
            try:
                steps=all_paths(initial,kind,s[2])
                if kind!='-' and steps==0: raise Failure('zero-contact exit',[(initial,(0,0,0))])
                max_steps[kind]=max(max_steps[kind],steps)
            except Failure as e:
                return {'accepted':False,'reason':e.reason,'kind':kind,'boundary':s,'trail':e.trail}
    return {'accepted':True,'checkpoints':sorted(checkpoints),'max_steps':dict(max_steps),'explored':count}

def main():
    results=[]; seen=set();duplicates=0
    for origin,w in candidates():
        k=key(w)
        if k in seen:
            duplicates+=1;continue
        seen.add(k)
        r=check(w)
        results.append({'origin':origin,'wiring':w,**r})
    accepted=[r for r in results if r['accepted']]
    assert accepted and accepted[0]['wiring']==BASE
    assert len(accepted[0]['checkpoints'])==6 and accepted[0]['max_steps']['T']==14
    print(json.dumps({'candidates':len(results),'duplicates':duplicates,
        'accepted':accepted,'rejected':len(results)-len(accepted),
        'reasons':dict(Counter(r['reason'] for r in results if not r['accepted'])),
        'witnesses':results},indent=2,sort_keys=True))
if __name__=='__main__':main()
