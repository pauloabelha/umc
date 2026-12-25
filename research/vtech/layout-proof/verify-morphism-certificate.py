"""Bind the exact Lean graph and depth certificates to source-model replay."""
import json, pathlib, re, sys
here = pathlib.Path(__file__).resolve().parent
data = json.loads(pathlib.Path(sys.argv[1]).read_text())
result = []
for r in data:
    width, E, V = r['width'], r['edges'], r['vertices']
    if width == 2:
        rename=lambda s:s.replace('-m03','').replace('dm0-t10','dt0').replace('im0-t10','it0').replace('im2-t10','it2')
        code=(here/'HeightBudget.lean').read_text()
        graph=code.split('def reduced :')[1].split('def depths')[0]
        listed=[(u,v,int(c)) for u,v,c in re.findall(r'e (\w+) (\w+) (\d+)',graph)]
        assert listed == [(rename(e['u']),rename(e['v']),e['weight']) for e in E]
        code=(here/'HeightMorphisms.lean').read_text()
        depths=dict((v,int(d)) for v,d in re.findall(r'\| (\w+) => (\d+)',code.split('def compactDepth :')[1].split('def tightGain')[0]))
        D={v:depths[rename(v)] for v in V}
        expected_budget,span=38,8
    else:
        assert width==3
        code=(here/'HeightThreeBit.lean').read_text()
        graph=code.split('def graph :')[1].split('def critical')[0]
        listed=[(int(u),int(v),int(c)) for u,v,c in re.findall(r'e3 (\d+) (\d+) (\d+)',graph)]
        assert listed == [(V.index(e['u']),V.index(e['v']),e['weight']) for e in E]
        depths=dict((int(v),int(d)) for v,d in re.findall(r'\| (\d+) => (\d+)',code.split('def compact :')[1].split('def gain')[0]))
        D={v:depths[i] for i,v in enumerate(V)}
        expected_budget,span=54,12
    G=[D[e['u']]+e['weight']-D[e['v']] for e in E]
    assert all(g>=0 and (not e['mate'] or g==0) for g,e in zip(G,E))
    assert sum(G)==expected_budget and max(D.values())-min(D.values())==span
    C=[sum(E[j]['weight'] for j in loop) for loop in r['loops']]
    assert max(C)==expected_budget
    visits={}; single=tight=0
    for run in r['runs']:
        assert run['decoded']==run['a']+run['b']
        path=[]
        for i in run['trace']:
            path.append(i)
            if E[i]['v']=='b0':
                assert path in r['loops']
                c=sum(E[j]['weight'] for j in path)
                assert sum(G[j] for j in path)==c
                visits[c]=visits.get(c,0)+1
                single+=expected_budget
                tight+=c
                path=[]
    assert len(r['runs'])==4**width
    result.append(dict(width=width,vertices=len(V),edges=len(E),inputPairs=len(r['runs']),graphCycles=len(C),cycleLossCounts=visits,
                       minInstalledGain=expected_budget,minComponentAnchorSpan=span,singleReturnClosedCycleGain=single,
                       tightClosedCycleGain=tight,compactDepths=D,compactEdgeGains=[dict(e,gain=g) for e,g in zip(E,G)]))
assert [(x['singleReturnClosedCycleGain'],x['tightClosedCycleGain']) for x in result]==[(912,776),(12096,9552)]
print(json.dumps(result,indent=2))
