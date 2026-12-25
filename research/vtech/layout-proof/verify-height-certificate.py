"""Check the concrete Lean height certificate against the model-derived receipt."""
import json
import pathlib
import re
import sys
here = pathlib.Path(__file__).resolve().parent
data = json.loads(pathlib.Path(sys.argv[1]).read_text())
r = next(x['reduced'] for x in data['receipts'] if x['gap'] == 2)
rename = lambda s: s.replace('-m03', '').replace('dm0-t10', 'dt0').replace('im0-t10', 'it0').replace('im2-t10','it2')
wire_list = [(rename(x['u']),rename(x['v']),x['weight']) for x in r['all']]
lean = (here/'HeightBudget.lean').read_text()
edges = lean.split('def reduced :')[1].split('def depths')[0]
listed = [(u,v,int(n)) for u,v,n in re.findall(r'e (\w+) (\w+) (\d+)',edges)]
assert wire_list == listed, (wire_list,listed)
assert len(listed) == 14 and len(set(listed)) == 14
depths = dict((x,int(n)) for x,n in re.findall(r'\| (\w+) => (\d+)',lean.split('def depths :')[1].split('def returnGain')[0]))
depths.pop("_",None)
assert {rename(k):v for k,v in r['depth'].items()} == depths
cycle = lean.split('def longestCycle :')[1].split('theorem longest_walk')[0]
listed_cycle = [(u,v,int(n)) for u,v,n in re.findall(r'e (\w+) (\w+) (\d+)',cycle)]
assert sum(n for _,_,n in listed_cycle) == r['minimumReturnGainCells'] == 38
assert all(x in listed for x in listed_cycle)
assert all(x[1] == y[0] for x,y in zip(listed_cycle,listed_cycle[1:]+listed_cycle[:1]))
assert [x[0] for x in listed_cycle] + [listed_cycle[-1][1]] == [rename(x) for x in r['criticalCycle']]
assert r['witness'] is not None
print('Source-derived graph, depth assignment, critical cycle and 38-cell gain match Lean.')
