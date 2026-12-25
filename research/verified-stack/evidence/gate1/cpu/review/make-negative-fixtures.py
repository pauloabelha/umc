"""Produce regression fixtures from the worker's exact emitted artifact.
The large mutated chains are generated, not intended for Git.
Run audit.mjs first to generate the real capacity-overflow trace.
"""
from pathlib import Path
import json,sys
src=Path(sys.argv[1])
out=Path(sys.argv[2])
def emit(name,obj): (out/name).write_text(json.dumps(obj,separators=(',',':')))
l=json.loads((src/'layout.json').read_text())
last=json.loads((src/'receipt56.json').read_text())
used={e['site'] for e in last['events']}
owned=set()
for bases in l['regBases'].values():
 for base in bases: owned.update(range(base,base+16))
for word in l['memoryBitSites']:
 for base in word: owned.update(range(base,base+16))
for base in l['addressBitSites']: owned.update(range(base,base+16))
for q in l['rom']: owned.update(range(q['site'],q['site']+4))
i=next(i for i in range(len(l['template'])) if i not in owned and i not in used)
assert last['initial'][i]==last['expected'][i]==l['template'][i]
for a in [l['template'],last['initial'],last['expected']]: a[i]^=1
emit('bad-marker-layout.json',l)
emit('bad-marker-receipt.json',last)
l=json.loads((src/'layout.json').read_text())
r=json.loads((src/'receipts.json').read_text())
def flipcell(array,base):
 for i in [0,1,8,9,12,13]: array[base+i]^=1
flipcell(r[0]['initial'],l['regBases']['A'][0]);emit('bad-initial-chain.json',r);flipcell(r[0]['initial'],l['regBases']['A'][0])
flipcell(r[-1]['expected'],l['regBases']['B'][0]);emit('bad-final-chain.json',r);flipcell(r[-1]['expected'],l['regBases']['B'][0])
copies=[q for q in l['rom'] if q['pc']==15 and q['field']=='arg' and q['k']==7]
assert copies
for q in copies:
 for rr in r:
  for a in [rr['initial'],rr['expected']]:
   a[q['site']]^=1;a[q['site']+1]^=1
emit('bad-rom-chain.json',r)
emit('empty-chain.json',[])
print('marker:',i,'unused ROM copies:',len(copies))
