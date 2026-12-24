"""Concrete incumbent traffic counted from original local successor events.
The flow theorem is independent of this replay; examples check its applicability.
"""
from collections import Counter
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent.parent))
from replay import successors,LEVERS,SORTERS,ENTRIES
SITES=set('BXDCHLR')

def run(word):
    state='_B000'; dep=[Counter(),Counter()]; arrival=Counter(B=1); outputs=Counter(); supply=Counter(B=1)
    def tick(s):
        options=list(successors(s)); assert options,s
        t=options[0]
        if s[:2]=='BB':
            assert t[:2]=='XX';dep[0]['B']+=1;dep[1]['B']+=1;arrival['X']+=2
        else:
            who=[i for i in range(2) if s[i]!=t[i]]
            assert len(who)==1,(s,t);i=who[0];dep[i][s[i]]+=1;arrival[t[i]]+=1
        return t
    for command in word:
        assert state[0]=='_' and state[1]=='B'
        inlet=ENTRIES[command]; supply[inlet]+=1;arrival[inlet]+=1
        state=inlet+state[1:];visited=set()
        while state[0] in SITES:
            assert state not in visited;visited.add(state);state=tick(state)
        assert state[0] in '012' and state[1] in SITES
        outputs[state[0]]+=1;state='_'+state[1:]
        visited.clear()
        while state[1]!='B':
            assert state not in visited and state[1] in SITES;visited.add(state);state=tick(state)
    held=Counter(B=1)
    # Independent per-site count: supplies + arrivals from fixed departure
    # prefixes (neutral) or two color-specific streams (sorter).
    routes=Counter()
    for v in SITES:
        if v=='B':routes['X']+=dep[0][v]+dep[1][v]
        elif v in LEVERS:
            _,w=LEVERS[v];number=dep[0][v]+dep[1][v]
            routes[w[0]]+=(number+1)//2;routes[w[1]]+=number//2
        else:
            for i in range(2):routes[SORTERS[v][i]]+=dep[i][v]
    assert supply+routes==arrival
    for v in SITES:assert dep[0][v]+dep[1][v]+held[v]==arrival[v]
    assert all(routes[k]==outputs[k] for k in '012')
    return dep,outputs,state,supply,held

for n in [1,2,10,100,1000]:
    a,x,sa,supply_a,h_a=run('ST'*n);b,y,sb,supply_b,h_b=run('TS'*n)
    assert supply_a==supply_b and h_a==h_b and sa==sb=='_B000'
    assert x==Counter({'0':n,'2':n}) and y==Counter({'1':n,'2':n})
    dic={}
    for v in SORTERS:
        dc=a[0][v]-b[0][v];dh=a[1][v]-b[1][v]
        disc=min(max(0,dc),max(0,-dh))+min(max(0,dh),max(0,-dc))
        assert disc==max(0,dc)+max(0,dh)-max(0,dc+dh)
        dic[v]=(dc,dh,disc)
    d=sum(t[2] for t in dic.values());assert n<=d
    print(n, 'sorter (control delta,helper delta,discord)', dic,'sum',d,'exit excess',n)
