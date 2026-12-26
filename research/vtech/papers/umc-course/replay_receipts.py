"""Replay the exported switch-level records using only the initial state and wires."""
import json, hashlib, struct
from pathlib import Path
R=json.loads((Path(__file__).parent/'receipts.json').read_text())
for r in R:
 s=r['sample'];w=s['wire'];bits=s['initialBits'][:];pc=s['topology']['entries'][0]
 assert len(w)==3*len(bits)
 assert hashlib.sha256(b''.join(struct.pack('<i',d) for d in w)).hexdigest()==s['topology']['wireSha256']
 entries=s['topology']['entries'];lookup={e:i for i,e in enumerate(entries)};k=0
 dsites=s['dataSites']
 # A stored bit is represented by two equal copies at ready boundaries.
 bases={i:min(int(n) for n,j in dsites.items() if j==i) for i in range(r['architecture']['dataBits'])}
 last=0
 for i,e in enumerate(s['events'],1):
  assert pc>=0
  site,port=divmod(pc,2);old=bits[site];out=2 if port else old
  bits[site]=1-old;pc=w[site*3+out]
  assert e==dict(site=site,entrance='L' if port else 'S',old=old,out=out,next=pc,bit=bits[site])
  if pc in lookup or pc==-2:
   b=s['steps'][k];data=sum(bits[n]<<j for j,n in bases.items())
   assert all(bits[n]==bits[n+1] for n in bases.values())
   assert data==b['data'] and i-last==b['visits']
   assert b['next']==lookup.get(pc) and b['halt']==(pc==-2)
   k+=1;last=i
 assert pc==-2 and k==len(s['steps'])
 assert len({a['baseCost'] for a in s['receipts']})==1
 cost=sum(12 if e['entrance']=='L' else 2 for e in s['events'])
 assert all(a['baseCost']==cost==a['contacts']+a['debt'] for a in s['receipts'])
 e=next((e for e in s['dataVisits'] if e['entrance']=='S'),None)
 if e:
  native=next(n for n in s['nativeData'] if n['site']==e['site'] and n['who']=='control' and n['part'].startswith('D'))
  assert native['before']['bit']==e['old'] and native['room']['bit']==e['bit']
 print(r['id'],len(s['events']),'exact visits,',k,'instruction boundaries,',cost,'native budget')
