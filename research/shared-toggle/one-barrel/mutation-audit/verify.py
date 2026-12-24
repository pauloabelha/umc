"""Independently replay every rejection and check accepted graphs by BFS."""
import gzip,json
from collections import deque
from pathlib import Path
R=Path(__file__).resolve().parent
def moves(w,s,counts):
    c,h,d,a,b=s
    if c==h=='B':return [(w['B']*2+d+a+b,(counts[0],counts[1],counts[2]+1))]
    result=[]
    for j,node in enumerate((c,h)):
        if node in '-B012':continue
        x=list(s);n=list(counts)
        if node in 'DCH':
            k={'D':2,'C':3,'H':4}[node]; x[j]=w[node][int(x[k])];x[k]=str(1-int(x[k]))
            if node=='D':n[j]+=1
        else:x[j]=w[node][j]
        result.append((''.join(x),tuple(n)))
    return result
def reachable_boundary(w,target):
    # Unconstrained actual dynamics, with new calls admitted only while the
    # control is absent or after it reaches a terminal. No reference answer.
    seen=set()
    todo=deque(['-B000','-B100'])
    while todo:
        s=todo.popleft()
        if s==target:return True
        if s in seen or s[1] in '012':continue
        seen.add(s)
        if s[0] in '012':
            todo.append('-'+s[1:]);continue
        if s[0]=='-':
            todo.extend(w[k]+s[1:] for k in 'ST')
        todo.extend(t for t,_ in moves(w,s,(0,0,0)))
    return False

def verify_rejection(r):
    w=r['wiring'];kind=r['kind'];boundary=r['boundary'];old=boundary[2]
    assert reachable_boundary(w,boundary), (w,boundary)
    path=[(s,tuple(c)) for s,c in r['trail']];s,c=path[-1]
    assert path[0]==((boundary if kind=='-' else w[kind]+boundary[1:]),(0,0,0))
    for (p,q),(t,u) in zip(path,path[1:]):assert (t,u) in moves(w,p,q)
    e={'S':(1,0,0),'T':(0,1,2),'-':(0,0,0)}[kind]
    reason=r['reason']
    if reason=='cycle':assert path[-1] in path[:-1]
    elif reason=='helper escaped':assert s[1] in '012'
    elif reason=='wrong event count':assert any(a>b for a,b in zip(c,e))
    elif reason=='wrong exit':assert s[0] in '012' and s[0]!=(old if kind=='S' else '2')
    elif reason=='wrong completed state or events':assert s[0] in '012' and (s[2]==old or c!=e)
    elif reason=='deadlock':assert not moves(w,s,c)
    elif reason=='zero-contact exit':assert len(path)==1 and s[0] in '012'
    elif reason=='idle changed data':assert kind=='-' and s[2]!=old
    elif reason=='idle nevertheless exited':assert kind=='-' and s[0] in '012'
    else:raise ValueError(reason)
def verify_acceptance(r):
    w=r['wiring'];bounds={'-B000','-B100'};todo=deque(sorted(bounds));maxima={}
    while todo:
        checkpoint=todo.popleft();old=checkpoint[2]
        for kind in '-ST':
            start=(checkpoint if kind=='-' else w[kind]+checkpoint[1:],(0,0,0))
            expected={'S':(1,0,0),'T':(0,1,2),'-':(0,0,0)}[kind]
            graph={};pending=deque([start])
            while pending:
                k=pending.popleft()
                if k in graph:continue
                s,c=k;assert s[1] not in '012' and all(a<=b for a,b in zip(c,expected))
                boundary=None
                if s[0] in '012':
                    assert kind!='-' and s[0]==(old if kind=='S' else '2') and s[2]!=old and c==expected
                    boundary='-'+s[1:];children=[]
                else:
                    children=moves(w,s,c)
                    if kind=='-':
                        assert s[2]==old;boundary=s
                    if not children:assert kind=='-' and s[1]=='B'
                if boundary is not None and boundary not in bounds:
                    bounds.add(boundary);todo.append(boundary)
                graph[k]=children;pending.extend(children)
            # Iteratively eliminate sinks; if a cycle remains, the design fails.
            depth={}
            while len(depth)<len(graph):
                ready=[k for k,v in graph.items() if k not in depth and all(t in depth for t in v)]
                assert ready
                for k in ready:depth[k]=max((1+depth[t] for t in graph[k]),default=0)
            assert kind=='-' or depth[start]>0
            maxima[kind]=max(maxima.get(kind,0),depth[start])
    assert sorted(bounds)==r['checkpoints'] and maxima==r['max_steps']
def main():
    with gzip.open(R/'results.json.gz','rt') as f: report=json.load(f)
    for r in report['witnesses']:
        (verify_acceptance if r['accepted'] else verify_rejection)(r)
    # Independently construct the complete candidate set as a product of
    # per-edge destinations, filtering by Hamming distance at most one.
    # For deletion, splice only an original outlet; D and B are not removed.
    source={'S':'D','T':'B','X':'CH','C':'B2','H':'DB','D':'LR','L':'0B','R':'1B','B':'X'}
    expected=set()
    for core in [source]+[{p:''.join(o if o!=site else target for o in out)
        for p,out in source.items() if p!=site}
        for site in ['C','H','X','L','R'] for target in source[site]]:
        expected.add(tuple(sorted(core.items())))
        for p in core:
            for i in range(len(core[p])):
                for x in '012'+''.join(k for k in core if k not in 'ST'):
                    m=dict(core);m[p]=m[p][:i]+x+m[p][i+1:]
                    expected.add(tuple(sorted(m.items())))
    # Independent census and every result have an exact concrete netlist.
    keys={tuple(sorted(r['wiring'].items())) for r in report['witnesses']}
    assert keys==expected
    assert len(keys)==report['candidates']==1141
    assert sum(r['accepted'] for r in report['witnesses'])==5
    assert not any(r['accepted'] and len(r['wiring'])==8 for r in report['witnesses'])
    print(f"{report['rejected']} rejection traces replayed and {len(report['accepted'])} accepted graphs independently exhausted.")
if __name__=='__main__':main()
