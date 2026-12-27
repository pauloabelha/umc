"""Replay every returned circuit independently of Z3's transition formulas."""
import pathlib,re,sys
N=int(sys.argv[1]); K=2*N; tag=sys.argv[2]
t=pathlib.Path(tag+'.model').read_text()
decode=lambda x:int(x[2:],16 if x[1]=='x' else 2)
v={k:decode(x) for k,x in re.findall(r'\((\w+) (#(?:x[0-9a-f]+|b[01]+))\)',t)}
enc=[v['e'+str(i)] for i in range(4)]
wire=[v['w'+str(i)] for i in range(3*N)]
assert len(set(enc))==4 and enc[0]==0
for n,s0 in enumerate(enc):
 for op in ['ip','dp']:
  p,s=v[op],s0;seen=set();trace=[]
  while p<K:
   assert (p,s) not in seen;seen.add((p,s));trace.append((p,s))
   i=p//2
   s^=1<<i
   p=wire[3*i+(2 if p%2 else (s>>i)&1)]
  target=(n+1)%4 if op=='ip' else max(n-1,0)
  label=K+(n==3) if op=='ip' else K+(2 if n==0 else 3)
  assert p==label and s==enc[target],(n,op,p,s,target,label)
  print(op,n,'visits',len(seen),'terminal',p,'state',s)
