"""Read-only instrumentation exact comparison and minimal extra receipt."""
from pathlib import Path
import sys,json,gzip,hashlib
assert __debug__
P=Path(__file__).resolve().parent
R=P.parent/'seam-receipt.json.gz'
bare=json.loads(gzip.decompress(R.read_bytes()))['rows']
new=json.loads(Path(sys.argv[1]).read_text())['rows'];assert len(bare)==len(new)==20
rows=[];compared=0
for a,b in zip(bare,new):
 assert {k:v for k,v in a.items() if k!='records'}=={k:v for k,v in b.items() if k!='records'}
 assert len(a['records'])==len(b['records'])
 for x,y in zip(a['records'],b['records']):
  assert x=={k:v for k,v in y.items() if k!='axial'},(a['hz'],a['x'],a['pose'],x['k'])
  compared+=1
 l=a['pose']=='left'
 cut=next(k for k in a['records'] if (k['p'][0]<=.032 if l else k['p'][0]>=.148))
 guard=next(k for k in a['records'] if (k['p'][0]<=-.013 if l else k['p'][0]>=.193))
 extra=[{'k':k['k'],'axial':k['axial']} for k in b['records'][cut['k']+1:guard['k']+1]]
 rows.append(dict(hz=a['hz'],x=a['x'],pose=a['pose'],cutTick=cut['k'],guardTick=guard['k'],records=extra))
out=dict(originalReceiptSha256=hashlib.sha256(R.read_bytes()).hexdigest(),comparedStateSamples=compared,rows=rows)
(P/'axial-seam.json.gz').write_bytes(gzip.compress((json.dumps(out,separators=(',',':'))+'\n').encode(),mtime=0))
print('exact original sample equality',compared,'extra records',sum(len(r['records']) for r in rows),'gzip bytes',(P/'axial-seam.json.gz').stat().st_size)
